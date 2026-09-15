--!nonstrict
-- СУНДУКИ ЗА ГРУППУ И ЗА PREMIUM (сентябрь 2026). Владелец: «слева и справа
-- от досок — сундучок за вход в группу и сундучок за Roblox Premium; деньги
-- и немного скорости, для старта; такое же поле, как у киосков: заходишь —
-- тебе пишет, состоишь ли в группе / есть ли премиум, и забирает; если
-- нет — один раз сверху пишет, что не состоишь или нет премиума».
--
-- Сундук — из деталей (короб, крышка, обручи, замок, свечение в щели),
-- перед ним такой же неоновый круг, как у прилавков, над ним билборд
-- с условием. Вход в круг ловит СЕРВЕР (два сундука на шестерых, два раза
-- в секунду — дешевле ремоута): вошёл — проверка и выдача, вышел — сброс,
-- чтобы отказ писался один раз на заход. Условие: `Player:IsInGroup(GROUP)`
-- (веб-запрос с кешем, в pcall) и `MembershipType == Premium`. Награда
-- одноразовая — отметка `data.chests[id]` = когда забрал. Деньги в `earned`
-- не идут (подарок, как у кодов), очки — через Carry.refresh.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Config = require(ReplicatedStorage.Shared.Config)
local FX = require(ReplicatedStorage.Shared.FX)
local Profile = require(script.Parent.Profile)
local Carry = require(script.Parent.Carry)

local Chests = {}

Chests.GROUP = 851572576   -- Garden Raiders
Chests.RADIUS = 7
-- Позиции — по бокам от досок (доски на ±74, Config.threshold − 11)
Chests.SPECS = {
	-- Награды подняты 15 сентября 2026 вместе с кривой скорости (владелец:
	-- «500 тысяч скорости ничего не дают — пусть полтора миллиона, и премиум
	-- больше»): 1.5M очков на новой кривой — это 22 → 34, 3M — 38.
	{ id = "group",   x = -118, title = "GROUP CHEST",   sub = "Join Garden Raiders to open",
	  money = 15000, points = 1500000, color = Color3.fromRGB(52, 192, 246), glow = Color3.fromRGB(150, 230, 255) },
	{ id = "premium", x = 118,  title = "PREMIUM CHEST", sub = "Roblox Premium members only",
	  money = 30000, points = 3000000, color = Color3.fromRGB(246, 176, 28), glow = Color3.fromRGB(255, 230, 120) },
}

local map = workspace:WaitForChild("Map", 30)

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

local function part(parent, size, cf, color, material, shape)
	local p = Instance.new("Part")
	if shape then p.Shape = shape end
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CastShadow = true, true, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
local function groundY(x: number, z: number): number
	local ignore = {}
	for _, name in ipairs({ "Shops", "Boards", "Chests", "Scenery" }) do
		local f = map:FindFirstChild(name)
		if f then table.insert(ignore, f) end
	end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(ignore, pl.Character) end
	end
	groundParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -200, 0), groundParams)
	return hit and hit.Position.Y or 0
end

----------------------------------------------------------------
-- Модель
----------------------------------------------------------------
-- ВТОРОЙ ПРОХОД (владелец, сентябрь 2026: «больше деталей сундучку,
-- он плохо читается рядом с остальным на карте»). Сундук стал ЛАНДМАРКОМ:
-- каменный постамент в две ступени, короб из досок с железными обручами
-- на заклёпках и золотыми уголками, крышка-бочонок из клёпок ПРИОТКРЫТА
-- на двадцать четыре градуса — в щели светится золото и лежат монеты
-- с самоцветами, замок с замочной скважиной, два знамени на шестах
-- по бокам, ковровая дорожка от круга к ступеням, столб света в небо,
-- монеты и звёзды из щели, и билборд с наградой над макушкой.
-- Лицом на −Z мира, к площади (cf повёрнут на 180: локальный +Z — вперёд).
local WOOD, WOOD_D, GOLD, INK = Color3.fromRGB(150, 98, 54), Color3.fromRGB(104, 66, 36), Color3.fromRGB(240, 196, 60), Color3.fromRGB(28, 26, 34)
local IRON, STONE, STONE_D = Color3.fromRGB(70, 72, 84), Color3.fromRGB(126, 128, 140), Color3.fromRGB(96, 98, 110)
local GEMS = { Color3.fromRGB(230, 50, 70), Color3.fromRGB(60, 210, 120), Color3.fromRGB(70, 130, 255), Color3.fromRGB(240, 240, 250) }

local W, D, H = 9, 5, 4.2          -- короб: ширина по X, глубина по Z, высота
local R = 2.5                      -- радиус крышки-бочонка
local BASE = 1.6                   -- высота постамента (две ступени)
local OPEN = math.rad(-24)         -- крышка приоткрыта: минус поднимает перед

local function build(folder: Folder, spec)
	local z = Config.threshold - 11
	local y = groundY(spec.x, z)
	local model = Instance.new("Model")
	model.Name = "Chest_" .. spec.id
	local cf = CFrame.new(spec.x, y, z) * CFrame.Angles(0, math.pi, 0)
	local top = BASE + H                                -- верх короба
	local function deco(p) p.CanCollide = false; p.CanQuery = false; return p end

	-- постамент: две каменные ступени с фаской, по углам тумбы
	part(model, Vector3.new(W + 5, 0.9, D + 5), cf * CFrame.new(0, 0.45, 0), STONE, Enum.Material.Slate)
	part(model, Vector3.new(W + 3, 0.7, D + 3), cf * CFrame.new(0, 0.9 + 0.35, 0), STONE_D, Enum.Material.Slate)
	for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
		part(model, Vector3.new(1.4, 1.2, 1.4), cf * CFrame.new(sx * (W / 2 + 2.3), 0.6, sz * (D / 2 + 2.3)), STONE_D, Enum.Material.Slate)
		deco(part(model, Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(sx * (W / 2 + 2.3), 1.5, sz * (D / 2 + 2.3)), GOLD, Enum.Material.Metal, Enum.PartType.Ball))
	end end
	-- ковровая дорожка от ступеней к кругу
	deco(part(model, Vector3.new(3.4, 0.12, 8.5), cf * CFrame.new(0, 0.06, D / 2 + 2.5 + 4.2), spec.color, Enum.Material.Fabric))
	deco(part(model, Vector3.new(3.8, 0.1, 8.7), cf * CFrame.new(0, 0.04, D / 2 + 2.5 + 4.2), GOLD, Enum.Material.Fabric))

	-- короб: тёмное тело и доски поверх с зазорами
	part(model, Vector3.new(W, H, D), cf * CFrame.new(0, BASE + H / 2, 0), WOOD_D, Enum.Material.Wood)
	for i = 0, 5 do
		local px = -W / 2 + 0.75 + i * (W - 1.5) / 5
		for _, sz in ipairs({ -1, 1 }) do
			deco(part(model, Vector3.new(1.2, H - 0.3, 0.22), cf * CFrame.new(px, BASE + H / 2, sz * (D / 2 + 0.08)), WOOD, Enum.Material.Wood))
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		for k = 0, 3 do
			deco(part(model, Vector3.new(0.22, H - 0.3, 0.95), cf * CFrame.new(sx * (W / 2 + 0.08), BASE + H / 2, -D / 2 + 0.7 + k * (D - 1.4) / 3), WOOD, Enum.Material.Wood))
		end
	end
	-- железные обручи на заклёпках, золотые уголки на рёбрах
	for _, bx in ipairs({ -3.1, 0, 3.1 }) do
		deco(part(model, Vector3.new(0.7, H + 0.1, D + 0.5), cf * CFrame.new(bx, BASE + H / 2, 0), IRON, Enum.Material.Metal))
		for _, sz in ipairs({ -1, 1 }) do
			for _, ry in ipairs({ 0.6, H - 0.6 }) do
				deco(part(model, Vector3.new(0.3, 0.3, 0.3), cf * CFrame.new(bx, BASE + ry, sz * (D / 2 + 0.3)), GOLD, Enum.Material.Metal, Enum.PartType.Ball))
			end
		end
	end
	for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
		deco(part(model, Vector3.new(0.7, H + 0.2, 0.7), cf * CFrame.new(sx * (W / 2 - 0.05), BASE + H / 2, sz * (D / 2 - 0.05)), GOLD, Enum.Material.Metal))
	end end
	-- ручки по бокам
	for _, sx in ipairs({ -1, 1 }) do
		deco(part(model, Vector3.new(0.5, 1.6, 1.6), cf * CFrame.new(sx * (W / 2 + 0.5), BASE + H * 0.55, 0), IRON, Enum.Material.Metal, Enum.PartType.Cylinder))
		deco(part(model, Vector3.new(0.6, 1.0, 1.0), cf * CFrame.new(sx * (W / 2 + 0.5), BASE + H * 0.55, 0), WOOD_D, Enum.Material.Wood, Enum.PartType.Cylinder))
	end

	-- внутри: золотое свечение, монеты и самоцветы — видны в щели
	local glow = deco(part(model, Vector3.new(W - 0.6, 0.3, D - 0.6), cf * CFrame.new(0, top - 0.25, 0), spec.glow, Enum.Material.Neon))
	glow.Name = "Glow"
	local rng = Random.new(spec.x)
	for i = 1, 22 do
		local cx = rng:NextNumber(-W / 2 + 0.9, W / 2 - 0.9)
		local cz = rng:NextNumber(-D / 2 + 0.9, D / 2 - 0.5)
		local coin = deco(part(model, Vector3.new(0.14, 0.7, 0.7), cf * CFrame.new(cx, top - 0.05 + (i % 3) * 0.14, cz) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(90)), GOLD, Enum.Material.Metal, Enum.PartType.Cylinder))
		coin.Reflectance = 0.25
	end
	for i = 1, 5 do
		local g = deco(part(model, Vector3.new(0.55, 0.55, 0.55), cf * CFrame.new(rng:NextNumber(-3, 3), top + 0.15, rng:NextNumber(-1.5, 1.8)), GEMS[(i % #GEMS) + 1], Enum.Material.Glass, Enum.PartType.Ball))
		g.Reflectance = 0.15
	end
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = spec.glow, 1.4, 14, false
	light.Parent = glow

	-- крышка-бочонок из клёпок вокруг оси X на верхе короба, торцы-диски,
	-- три обруча; вся группа приоткрыта поворотом вокруг задней кромки
	local hinge = cf * CFrame.new(0, top, -D / 2)
	local lidCF = cf * CFrame.new(0, top, 0)
	local function lidPart(size, rel, color, material, shape)
		local world = lidCF * rel
		local h = hinge:ToObjectSpace(world)
		local p = part(model, size, hinge * CFrame.Angles(OPEN, 0, 0) * h, color, material, shape)
		p.Name = "Lid"
		return p
	end
	local staves = 9
	for i = 0, staves - 1 do
		-- дуга от задней кромки через макушку к передней: −90° … +90°
		local a = -math.pi / 2 + math.pi * (i + 0.5) / staves
		local w = 2 * R * math.sin(math.pi / staves / 2) * 1.12
		lidPart(Vector3.new(W, 0.32, w), CFrame.Angles(a, 0, 0) * CFrame.new(0, R, 0), (i % 2 == 0) and WOOD or WOOD:Lerp(WOOD_D, 0.4), Enum.Material.Wood)
	end
	for _, sx in ipairs({ -1, 1 }) do
		lidPart(Vector3.new(0.4, R * 2, R * 2), CFrame.new(sx * (W / 2 - 0.15), 0, 0), WOOD_D, Enum.Material.Wood, Enum.PartType.Cylinder)
	end
	for _, bx in ipairs({ -3.1, 0, 3.1 }) do
		lidPart(Vector3.new(0.7, R * 2 + 0.3, R * 2 + 0.3), CFrame.new(bx, 0, 0), IRON, Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	-- плита под клёпками: закрывает вид внутрь снизу крышки
	lidPart(Vector3.new(W - 0.2, 0.25, D), CFrame.new(0, 0.12, 0), WOOD_D, Enum.Material.Wood)
	-- золотой гребень по хребту и навершие
	lidPart(Vector3.new(W - 1.6, 0.35, 0.5), CFrame.new(0, R + 0.1, 0), GOLD, Enum.Material.Metal)
	lidPart(Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, R + 0.45, 0), GOLD, Enum.Material.Metal, Enum.PartType.Ball)
	-- петля-накладка и замок с замочной скважиной на фасаде
	lidPart(Vector3.new(1.8, 0.5, 1.4), CFrame.new(0, R * 0.55, D / 2 - 0.4) * CFrame.Angles(math.rad(-40), 0, 0), GOLD, Enum.Material.Metal)
	part(model, Vector3.new(1.8, 2.0, 0.45), cf * CFrame.new(0, top - 1.0, D / 2 + 0.25), GOLD, Enum.Material.Metal)
	deco(part(model, Vector3.new(0.5, 0.5, 0.2), cf * CFrame.new(0, top - 0.7, D / 2 + 0.5), INK, nil, Enum.PartType.Ball))
	deco(part(model, Vector3.new(0.22, 0.6, 0.2), cf * CFrame.new(0, top - 1.1, D / 2 + 0.5), INK))

	-- два знамени на шестах позади, с гербом на полотнище
	for _, sx in ipairs({ -1, 1 }) do
		local px = sx * (W / 2 + 2.3)
		part(model, Vector3.new(0.5, 13, 0.5), cf * CFrame.new(px, 6.5, -D / 2 - 2.3), WOOD_D, Enum.Material.Wood)
		deco(part(model, Vector3.new(0.7, 0.7, 0.7), cf * CFrame.new(px, 13.2, -D / 2 - 2.3), GOLD, Enum.Material.Metal, Enum.PartType.Ball))
		deco(part(model, Vector3.new(3.6, 0.35, 0.35), cf * CFrame.new(px, 12.6, -D / 2 - 2.3), GOLD, Enum.Material.Metal))
		local flag = deco(part(model, Vector3.new(3.2, 5.2, 0.16), cf * CFrame.new(px, 9.9, -D / 2 - 2.3 + 0.35), spec.color, Enum.Material.Fabric))
		deco(part(model, Vector3.new(3.3, 0.4, 0.2), cf * CFrame.new(px, 7.15, -D / 2 - 2.3 + 0.35), GOLD, Enum.Material.Fabric))
		local sg = Instance.new("SurfaceGui")
		-- лицом к площади: локальный −Z (Front) у повёрнутой рамы смотрит в стену
		sg.Face = Enum.NormalId.Back
		sg.CanvasSize = Vector2.new(320, 520)
		sg.LightInfluence = 0.6
		sg.Parent = flag
		if spec.id == "group" then
			local img = Instance.new("ImageLabel")
			img.Size = UDim2.fromScale(0.72, 0.44)
			img.Position = UDim2.fromScale(0.14, 0.12)
			img.BackgroundTransparency = 1
			img.Image = ("rbxthumb://type=GroupIcon&id=%d&w=150&h=150"):format(Chests.GROUP)
			img.Parent = sg
			local uc = Instance.new("UICorner"); uc.CornerRadius = UDim.new(0.2, 0); uc.Parent = img
		else
			local star = Instance.new("TextLabel")
			star.Size = UDim2.fromScale(1, 0.5); star.Position = UDim2.fromScale(0, 0.08)
			star.BackgroundTransparency = 1; star.Text = "★"; star.TextScaled = true
			star.Font = Enum.Font.FredokaOne; star.TextColor3 = Color3.new(1, 1, 1); star.Parent = sg
		end
		local word = Instance.new("TextLabel")
		word.Size = UDim2.fromScale(1, 0.22); word.Position = UDim2.fromScale(0, 0.62)
		word.BackgroundTransparency = 1; word.TextScaled = true; word.Font = Enum.Font.FredokaOne
		word.TextColor3 = Color3.new(1, 1, 1); word.Text = spec.id == "group" and "GROUP" or "PREMIUM"
		word.Parent = sg
		local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = INK; st.Parent = word
	end

	-- столб света в небо из щели и частицы: монеты и звёзды
	local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(0, 0.3, 0); a0.Parent = glow
	local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(0, 16, 0); a1.Parent = glow
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Width0, beam.Width1 = W - 1.5, 2.5
	beam.Color = ColorSequence.new(spec.glow, Color3.new(1, 1, 1))
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.8), NumberSequenceKeypoint.new(1, 1) })
	beam.LightEmission, beam.LightInfluence, beam.FaceCamera, beam.Brightness = 1, 0, true, 1.3
	beam.Parent = glow
	FX.emitter(a0, {
		Name = "Sparkles", Texture = FX.TEX.star4, Color = FX.cs(Color3.new(1, 1, 1), spec.glow),
		Size = { 0, 0.5, 0.4, 0.8, 1, 0 }, LightEmission = 1, Lifetime = { 0.9, 1.5 }, Rate = 7, Speed = { 2, 4 },
		SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -2, 0),
		RotSpeed = { -120, 120 }, Rotation = { 0, 360 }, Enabled = true,
	})
	FX.emitter(a0, {
		Name = "Coins", Texture = FX.TEX.glowBall, Color = FX.cs(Color3.fromRGB(255, 235, 150), GOLD),
		Size = { 0, 0.45, 1, 0.3 }, Transparency = { 0, 0.2, 0.8, 0.3, 1, 1 }, LightEmission = 0.8, Lifetime = { 1.2, 1.8 }, Rate = 3,
		Speed = { 3, 5 }, SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -5, 0),
		RotSpeed = { -200, 200 }, Enabled = true,
	})
	-- залп на открытие: включается сервером на треть секунды (Emit()
	-- с сервера не реплицируется)
	FX.emitter(a0, {
		Name = "Burst", Texture = FX.TEX.star4, Color = FX.cs(Color3.new(1, 1, 1), spec.glow),
		Size = { 0, 1.0, 1, 0 }, LightEmission = 1, Lifetime = { 0.6, 1.1 }, Rate = 220, Speed = { 8, 16 },
		SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -14, 0),
		Drag = 1.5, RotSpeed = { -300, 300 }, Enabled = false,
	})

	-- подпись над макушкой: условие и награда
	local anchor = part(model, Vector3.new(1, 1, 1), cf * CFrame.new(0, top + R + 5.5, 0), INK)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	local gui = Instance.new("BillboardGui")
	-- Мельче и ближе (владелец: «текст огромный и видно очень далеко»):
	-- билборд в пикселях с расстоянием не мельчает, поэтому дальность
	-- короткая — с площади у киосков его не видно, у сундука читается.
	gui.Size = UDim2.fromOffset(210, 74)
	gui.MaxDistance = 55
	gui.AlwaysOnTop = false
	gui.Parent = anchor
	local function row(text, yOff, h, size, color)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, h)
		lbl.Position = UDim2.fromOffset(0, yOff)
		lbl.BackgroundTransparency = 1
		lbl.TextScaled = true
		lbl.Font = Enum.Font.FredokaOne
		lbl.TextColor3 = color
		lbl.Text = text
		lbl.Parent = gui
		local cap = Instance.new("UITextSizeConstraint"); cap.MaxTextSize = size; cap.Parent = lbl
		local stroke = Instance.new("UIStroke"); stroke.Thickness = 3; stroke.Color = Color3.fromRGB(8, 12, 18); stroke.Parent = lbl
	end
	row(spec.title, 0, 28, 22, spec.color)
	row(spec.sub, 28, 22, 14, Color3.fromRGB(230, 234, 240))
	row(("$%s  +  %s SPEED"):format(Seeds.cash(spec.money), Seeds.count(spec.points)), 50, 22, 15, GOLD)

	-- круг перед сундуком, тот же, что у прилавков
	local ringZ = z - (D / 2 + 2.5 + 8.5 + 4)
	local ringY = groundY(spec.x, ringZ) + 0.12
	local ringCF = CFrame.new(spec.x, ringY, ringZ) * CFrame.Angles(0, 0, math.rad(90))
	for i, layer in ipairs({
		{ d = Chests.RADIUS * 2,       t = 0.22, c = spec.color,           a = 0.35 },
		{ d = Chests.RADIUS * 2 - 1.6, t = 0.26, c = Color3.new(1, 1, 1),  a = 0.62 },
		{ d = Chests.RADIUS * 2 - 5.0, t = 0.30, c = spec.color,           a = 0.5  },
	}) do
		local disc = part(model, Vector3.new(layer.t, layer.d, layer.d), ringCF * CFrame.new(i * 0.05, 0, 0), layer.c, Enum.Material.Neon, Enum.PartType.Cylinder)
		disc.Transparency = layer.a
		disc.CanCollide = false
		disc.CanQuery = false
	end
	model:SetAttribute("Spot", Vector3.new(spec.x, ringY, ringZ))
	model.Parent = folder
	return model
end

----------------------------------------------------------------
-- Проверка и выдача
----------------------------------------------------------------
local function eligible(player: Player, spec): (boolean, string?)
	if spec.id == "group" then
		local ok, inGroup = pcall(function() return player:IsInGroupAsync(Chests.GROUP) end)
		if not ok then return false, "Could not check the group right now — try again" end
		if not inGroup then return false, "Join our group Garden Raiders to open this chest" end
		return true
	elseif spec.id == "premium" then
		if player.MembershipType ~= Enum.MembershipType.Premium then return false, "This chest is for Roblox Premium members" end
		return true
	end
	return false, "Unknown chest"
end

local function claim(player: Player, spec): boolean
	local data = Profile.get(player)
	if not data then notify(player, "Loading", "bad"); return false end
	if type(data.chests) ~= "table" then data.chests = {} end
	if data.chests[spec.id] then
		notify(player, "You already opened this chest", "info")
		return false
	end
	local ok, why = eligible(player, spec)
	if not ok then
		notify(player, why or "Not now", "bad")
		return false
	end
	data.chests[spec.id] = os.time()
	-- подарок: в earned не идёт, как у кодов
	data.money = (data.money or 0) + spec.money
	data.speedPoints = (data.speedPoints or 0) + spec.points
	Carry.refresh(player)
	Profile.push(player)
	Profile.save(player)
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("%s opened: +$%s and +%s SPEED"):format(spec.title, Seeds.cash(spec.money), Seeds.count(spec.points)), "good")
	return true
end

function Chests.start()
	local old = map:FindFirstChild("Chests")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "Chests"
	folder.Parent = map
	local models = {}
	for _, spec in ipairs(Chests.SPECS) do
		models[spec.id] = build(folder, spec)
	end
	-- крышка ВСПЫХИВАЕТ и дышит у сундука, который игрок только что открыл:
	-- искры залпом. Сервер видит вход в круг сам: два сундука на шестерых.
	local inside: { [number]: { [string]: boolean } } = {}
	Players.PlayerRemoving:Connect(function(p) inside[p.UserId] = nil end)
	task.spawn(function()
		while true do
			for _, player in ipairs(Players:GetPlayers()) do
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local was = inside[player.UserId]
				if not was then was = {}; inside[player.UserId] = was end
				for _, spec in ipairs(Chests.SPECS) do
					local model = models[spec.id]
					local spot = model and model:GetAttribute("Spot")
					if hrp and spot then
						local flat = Vector3.new(hrp.Position.X - spot.X, 0, hrp.Position.Z - spot.Z)
						local edge = was[spec.id] and (Chests.RADIUS + 2.5) or Chests.RADIUS
						local now = flat.Magnitude <= edge
						if now and not was[spec.id] then
							was[spec.id] = true
							if claim(player, spec) then
								-- залп искр: свойство Enabled реплицируется, Emit() — нет
								local burst = model:FindFirstChild("Burst", true)
								if burst then
									burst.Enabled = true
									task.delay(0.35, function() burst.Enabled = false end)
								end
							end
						elseif not now and was[spec.id] then
							was[spec.id] = nil
						end
					end
				end
			end
			task.wait(0.5)
		end
	end)
end

return Chests
