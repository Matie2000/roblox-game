--!nonstrict
-- СУНДУКИ ЗА ГРУППУ И ЗА PREMIUM (сентябрь 2026). Владелец: «слева и справа
-- от досок — сундучок за вход в группу и сундучок за Roblox Premium; деньги
-- и немного скорости, для старта; такое же поле, как у киосков: заходишь —
-- тебе пишет, состоишь ли в группе / есть ли премиум, и забирает; если
-- нет — один раз сверху пишет, что не состоишь или нет премиума».
--
-- Сундук — из скруглённых деталей (короб, купол-крышка, золотые пояса,
-- замок, свечение в щели), перед ним такой же неоновый круг, как
-- у прилавков, над ним билборд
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
-- Позиции — уголок в правом заднем углу площади (см. Chests.Z ниже);
-- `yaw` — лёгкий разворот навстречу друг другу, чтобы пара не стояла в линейку
Chests.SPECS = {
	-- Награды подняты 15 сентября 2026 вместе с кривой скорости (владелец:
	-- «500 тысяч скорости ничего не дают — пусть полтора миллиона, и премиум
	-- больше»): 1.5M очков на той кривой — это 22 → 41, 3M — 44.
	-- ПЕРЕСЧЁТ ПОД КРИВУЮ 3.7e5/0.30 (16 сентября 2026, вечер; владелец:
	-- «пересчитай»): 1.5M → 225k, 3M → 375k — те же 22 → 41 и 44 студа
	-- в секунду; без пересчёта сундук группы давал бы 55, почти океан даром.
	{ id = "group",   x = 120, yaw = 7,  title = "GROUP CHEST",   sub = "Join Garden Raiders to open",
	  money = 15000, points = 225000, color = Color3.fromRGB(52, 192, 246), glow = Color3.fromRGB(150, 230, 255) },
	{ id = "premium", x = 166, yaw = -6, title = "PREMIUM CHEST", sub = "Roblox Premium members only",
	  money = 30000, points = 375000, color = Color3.fromRGB(246, 176, 28), glow = Color3.fromRGB(255, 230, 120) },
}

local map = workspace:WaitForChild("Map", 30)

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

-- Мультяшный стиль: фактурных материалов нет — только плоский цвет и неон
local function part(parent, size, cf, color, material, shape)
	local p = Instance.new("Part")
	if shape then p.Shape = shape end
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = (material == Enum.Material.Neon) and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CastShadow = true, true, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Скруглённые меши из ServerStorage.CartoonMeshes (bevel — фаска, blob — ком),
-- как у киосков; без шаблонов — обычная деталь той же формы
local ServerStorage = game:GetService("ServerStorage")
local function rounded(kind, parent, size, cf, color, material)
	local store = ServerStorage:FindFirstChild("CartoonMeshes")
	local tmpl = store and store:FindFirstChild(kind)
	if not tmpl then return part(parent, size, cf, color, material) end
	local p = tmpl:Clone()
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = (material == Enum.Material.Neon) and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CastShadow = true, true, false
	p.Parent = parent
	return p
end
local function bevel(parent, size, cf, color, material) return rounded("bevel", parent, size, cf, color, material) end
local function blob(parent, size, cf, color, material) return rounded("blob", parent, size, cf, color, material) end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
local function groundY(x: number, z: number): number
	local ignore = {}
	for _, name in ipairs({ "Shops", "Boards", "Chests", "Scenery" }) do
		local f = map:FindFirstChild(name)
		if f then table.insert(ignore, f) end
	end
	-- превью в Edit лежит не в Map: иначе плита уголка считалась бы землёй
	local preview = workspace:FindFirstChild("ChestsPreview")
	if preview then table.insert(ignore, preview) end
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
-- МУЛЬТЯШНЫЙ СУНДУК (21 сентября 2026; владелец: «измени дизайн сундука,
-- чтобы красивее выглядело и под наш дизайн подходило; сделай вокруг него
-- что-то; убери эту полоску»). Прежний ландмарк из досок, обручей
-- и клёпок (второй проход, сентябрь 2026) снят вместе с ковровой дорожкой —
-- она и была «полоской». Теперь всё в языке Pet Simulator (docs/cartoon-
-- style.md): скруглённые меши, плоский цвет, SmoothPlastic и неон. Короб —
-- скруглённый брусок с двумя золотыми поясами и золотым ободом понизу,
-- на четырёх круглых ножках и скруглённом постаменте; крышка — плита
-- с золотым ободом и КУПОЛОМ-комом сверху, пояса на ней тоже комья
-- (коробочный пояс торчал бы углами из купола), золотая шишка на макушке,
-- приоткрыта поворотом вокруг задней кромки; замок — золотая скруглённая
-- пластина с тёмной скважиной; внутри неоновая плита и крупные монеты
-- с самоцветами; по бокам знамёна на кремовых столбиках (герб группы /
-- звезда), столб света, искры и билборд с наградой. Лицом на +Z рамы;
-- `spec.yaw` — лёгкий разворот, чтобы пара не стояла в линейку.
--
-- УГОЛОК (`nook`): оба сундука стоят на общей песочной скруглённой плите
-- в правом заднем углу площади, куда владелец показал стрелкой, у кромки
-- газона; вокруг — кусты и цветы на траве позади, два фонаря по передним
-- углам плиты (те же, что вдоль аллеи), монеты и самоцветы, рассыпанные
-- по плите. Круг подхода — перед каждым сундуком на площади, за плитой.
local WOOD, WOOD_D = Color3.fromRGB(176, 118, 68), Color3.fromRGB(124, 80, 46)
local GOLD, GOLD_D, INK = Color3.fromRGB(246, 202, 64), Color3.fromRGB(206, 158, 44), Color3.fromRGB(28, 26, 34)
local CREAM, SAND, SAND_D = Color3.fromRGB(244, 238, 222), Color3.fromRGB(214, 178, 122), Color3.fromRGB(178, 142, 92)
local IRON = Color3.fromRGB(72, 78, 104)
local LEAF = { Color3.fromRGB(90, 204, 68), Color3.fromRGB(120, 226, 92), Color3.fromRGB(84, 196, 60) }
local FLOWER = { Color3.fromRGB(255, 118, 168), Color3.fromRGB(255, 220, 84), Color3.fromRGB(250, 250, 250), Color3.fromRGB(150, 190, 255) }
local GEMS = { Color3.fromRGB(230, 50, 70), Color3.fromRGB(60, 210, 120), Color3.fromRGB(70, 130, 255), Color3.fromRGB(240, 240, 250) }

local W, D, H = 9, 5.6, 4.4        -- короб: ширина по X, глубина по Z, высота
local LID = 3.2                    -- высота крышки от верха короба до макушки купола
local PED = 0.6                    -- постамент
local BASE = PED + 0.4             -- низ короба: постамент плюс ножки
local OPEN = math.rad(-24)         -- крышка приоткрыта: минус поднимает перед
local NOOK_H = 0.5                 -- плита уголка под сундуками

-- Сундуки стояли у передней стены по бокам от досок (±118, порог − 11),
-- потом у входа на площадь с аллеи (±44, z 436). С 21 сентября 2026 —
-- В ПРАВОМ ЗАДНЕМ УГЛУ ПЛОЩАДИ у кромки газона (владелец стрелкой: «вот
-- туда перемести сундучок»): x 120 / 166, z 439 — плита уголка 427…451,
-- пунктир площади на 426 остаётся снаружи; круг подхода на ~460.
Chests.Z = 439
Chests.NOOK = { x = 143, z = 439, w = 70, d = 24 }

local function build(folder: Folder, spec)
	local z = Chests.Z
	local y = groundY(spec.x, z) + NOOK_H
	local model = Instance.new("Model")
	model.Name = "Chest_" .. spec.id
	-- перёд (+Z) смотрит на площадь, лёгкий разворот навстречу соседу
	local cf = CFrame.new(spec.x, y, z) * CFrame.Angles(0, math.rad(spec.yaw or 0), 0)
	local top = BASE + H                                -- верх короба
	local function deco(p) p.CanCollide = false; p.CanQuery = false; return p end
	local rng = Random.new(spec.x)

	-- постамент и ножки
	bevel(model, Vector3.new(W + 3, PED, D + 3), cf * CFrame.new(0, PED / 2, 0), SAND_D)
	for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
		deco(blob(model, Vector3.new(1.4, 1.0, 1.4), cf * CFrame.new(sx * (W / 2 - 1.0), PED + 0.4, sz * (D / 2 - 0.9)), WOOD_D))
	end end

	-- короб: скруглённый брусок, золотой обод понизу, два золотых пояса
	bevel(model, Vector3.new(W, H, D), cf * CFrame.new(0, BASE + H / 2, 0), WOOD)
	deco(bevel(model, Vector3.new(W + 0.5, 0.6, D + 0.5), cf * CFrame.new(0, BASE + 0.3, 0), GOLD_D))
	for _, bx in ipairs({ -2.9, 2.9 }) do
		deco(bevel(model, Vector3.new(1.1, H + 0.1, D + 0.5), cf * CFrame.new(bx, BASE + H / 2, 0), GOLD))
	end
	-- ручки по бокам — золотые комья
	for _, sx in ipairs({ -1, 1 }) do
		deco(blob(model, Vector3.new(0.8, 1.3, 1.8), cf * CFrame.new(sx * (W / 2 + 0.25), BASE + H * 0.55, 0), GOLD))
	end
	-- замок на фасаде: золотая пластина и тёмная скважина
	deco(bevel(model, Vector3.new(2.0, 2.2, 0.6), cf * CFrame.new(0, top - 1.1, D / 2 + 0.3), GOLD))
	deco(blob(model, Vector3.new(0.6, 0.6, 0.3), cf * CFrame.new(0, top - 0.75, D / 2 + 0.62), INK))
	deco(part(model, Vector3.new(0.24, 0.6, 0.2), cf * CFrame.new(0, top - 1.25, D / 2 + 0.62), INK))

	-- внутри: неоновая плита, крупные монеты и самоцветы — видны в щели
	local glow = deco(part(model, Vector3.new(W - 0.6, 0.3, D - 0.6), cf * CFrame.new(0, top - 0.25, 0), spec.glow, Enum.Material.Neon))
	glow.Name = "Glow"
	for i = 1, 10 do
		local cx = rng:NextNumber(-W / 2 + 1.0, W / 2 - 1.0)
		local cz = rng:NextNumber(-D / 2 + 1.0, D / 2 - 0.8)
		deco(part(model, Vector3.new(0.3, 1.0, 1.0), cf * CFrame.new(cx, top + 0.05 + (i % 3) * 0.16, cz) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(90)), GOLD, nil, Enum.PartType.Cylinder))
	end
	for i = 1, 4 do
		deco(blob(model, Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(rng:NextNumber(-3, 3), top + 0.45, rng:NextNumber(-1.4, 1.6)), GEMS[(i % #GEMS) + 1]))
	end
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = spec.glow, 1.4, 14, false
	light.Parent = glow

	-- крышка: плита с золотым ободом и купол-ком сверху, комья-пояса, шишка;
	-- вся группа приоткрыта поворотом вокруг задней кромки
	local hinge = cf * CFrame.new(0, top, -D / 2)
	local lidCF = cf * CFrame.new(0, top, 0)
	local function lidPart(maker, size, rel, color, material)
		local h = hinge:ToObjectSpace(lidCF * rel)
		local p = maker(model, size, hinge * CFrame.Angles(OPEN, 0, 0) * h, color, material)
		p.Name = "Lid"
		return p
	end
	lidPart(bevel, Vector3.new(W + 0.2, 1.2, D + 0.2), CFrame.new(0, 0.6, 0), WOOD)
	deco(lidPart(bevel, Vector3.new(W + 0.5, 0.4, D + 0.5), CFrame.new(0, 0.2, 0), GOLD_D))
	lidPart(blob, Vector3.new(W, 3.0, D), CFrame.new(0, 1.7, 0), WOOD)
	for _, bx in ipairs({ -2.9, 2.9 }) do
		deco(lidPart(blob, Vector3.new(1.1, 3.3, D + 0.5), CFrame.new(bx, 1.65, 0), GOLD))
	end
	deco(lidPart(blob, Vector3.new(1.5, 1.0, 1.5), CFrame.new(0, LID + 0.15, 0), GOLD))
	-- петля-накладка над замком
	deco(lidPart(bevel, Vector3.new(1.8, 0.7, 1.2), CFrame.new(0, 0.9, D / 2 - 0.1) * CFrame.Angles(math.rad(-35), 0, 0), GOLD))

	-- два знамени на кремовых столбиках позади, с гербом на полотнище
	for _, sx in ipairs({ -1, 1 }) do
		local px, pz = sx * (W / 2 + 2.6), -D / 2 - 2.2
		local post = part(model, Vector3.new(11, 0.6, 0.6), cf * CFrame.new(px, PED + 5.5, pz) * CFrame.Angles(0, 0, math.rad(90)), CREAM, nil, Enum.PartType.Cylinder)
		post.CanQuery = false
		deco(blob(model, Vector3.new(1.0, 1.0, 1.0), cf * CFrame.new(px, PED + 11.2, pz), GOLD))
		deco(bevel(model, Vector3.new(3.8, 0.4, 0.4), cf * CFrame.new(px, PED + 10.6, pz), GOLD))
		local flag = deco(bevel(model, Vector3.new(3.2, 5.0, 0.3), cf * CFrame.new(px, PED + 7.9, pz + 0.4), spec.color))
		deco(bevel(model, Vector3.new(3.3, 0.45, 0.35), cf * CFrame.new(px, PED + 5.3, pz + 0.4), GOLD))
		local sg = Instance.new("SurfaceGui")
		-- лицом к площади: у неповёрнутой детали +Z — это её Back
		sg.Face = Enum.NormalId.Back
		sg.CanvasSize = Vector2.new(320, 500)
		sg.LightInfluence = 0.6
		sg.Parent = flag
		if spec.id == "group" then
			local img = Instance.new("ImageLabel")
			img.Size = UDim2.fromScale(0.72, 0.46)
			img.Position = UDim2.fromScale(0.14, 0.1)
			img.BackgroundTransparency = 1
			img.Image = ("rbxthumb://type=GroupIcon&id=%d&w=150&h=150"):format(Chests.GROUP)
			img.Parent = sg
			local uc = Instance.new("UICorner"); uc.CornerRadius = UDim.new(0.2, 0); uc.Parent = img
		else
			local star = Instance.new("TextLabel")
			star.Size = UDim2.fromScale(1, 0.5); star.Position = UDim2.fromScale(0, 0.06)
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
	local anchor = part(model, Vector3.new(1, 1, 1), cf * CFrame.new(0, top + LID + 5.0, 0), INK)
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

	-- круг перед сундуком, тот же, что у прилавков: по местному +Z, ЦЕЛИКОМ
	-- за плитой уголка (её обод кончается на N.z + d/2 + 1; владелец по кадру
	-- сверху: «кружочки не видно наполовину» — они заезжали под плиту)
	local ringAt = (cf * CFrame.new(0, 0, (Chests.NOOK.z + Chests.NOOK.d / 2 + 1 - z) + Chests.RADIUS + 1.5)).Position
	local ringY = groundY(ringAt.X, ringAt.Z) + 0.2
	local ringCF = CFrame.new(ringAt.X, ringY, ringAt.Z) * CFrame.Angles(0, 0, math.rad(90))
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
	model:SetAttribute("Spot", Vector3.new(ringAt.X, ringY, ringAt.Z))
	model.Parent = folder
	return model
end

-- Уголок вокруг сундуков: песочная плита, фонари, кусты и цветы на траве
-- позади, монеты и самоцветы по плите. Ничего не зеркально.
local function nook(folder: Folder)
	local N = Chests.NOOK
	local m = Instance.new("Model")
	m.Name = "Nook"
	local g = groundY(N.x, N.z)
	local rng = Random.new(4391)
	local function deco(p) p.CanCollide = false; p.CanQuery = false; return p end
	-- плита с тёмным ободом-подложкой (обод ниже и шире — грани не совпадают)
	deco(bevel(m, Vector3.new(N.w + 2, 0.35, N.d + 2), CFrame.new(N.x, g + 0.12, N.z), SAND_D))
	bevel(m, Vector3.new(N.w, NOOK_H, N.d), CFrame.new(N.x, g + NOOK_H / 2 + 0.05, N.z), SAND)
	-- фонари по передним углам плиты, рожком к сундукам
	for _, side in ipairs({ -1, 1 }) do
		local lx, lz = N.x + side * (N.w / 2 + 3), N.z + N.d / 2 - 4
		local ly = groundY(lx, lz)
		local pos = Vector3.new(lx, ly, lz)
		local h = 9
		deco(part(m, Vector3.new(0.8, 2.2, 2.2), CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), IRON, nil, Enum.PartType.Cylinder))
		deco(part(m, Vector3.new(h, 1.0, 1.0), CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), IRON, nil, Enum.PartType.Cylinder))
		deco(blob(m, Vector3.new(3.2, 0.7, 0.7), CFrame.new(pos + Vector3.new(-side * 1.3, h - 0.3, 0)), IRON))
		deco(blob(m, Vector3.new(2.4, 1.0, 2.4), CFrame.new(pos + Vector3.new(-side * 2.4, h - 0.9, 0)), IRON))
		deco(blob(m, Vector3.new(2.0, 2.0, 2.0), CFrame.new(pos + Vector3.new(-side * 2.4, h - 1.9, 0)), Color3.fromRGB(255, 236, 170), Enum.Material.Neon))
	end
	-- кусты и цветы на траве позади плиты (у кромки газона), разного размера
	local function tilt(deg)
		return CFrame.Angles(math.rad(rng:NextNumber(-deg, deg)), rng:NextNumber(0, math.pi * 2), math.rad(rng:NextNumber(-deg, deg)))
	end
	for _, b in ipairs({ { N.x - 36, N.z - 24, 6.5, 3 }, { N.x + 1, N.z - 26, 7.5, 3 }, { N.x + 34, N.z - 23, 5.5, 2 }, { N.x + 18, N.z - 27, 4.2, 2 } }) do
		local by = groundY(b[1], b[2])
		for i = 1, b[4] do
			local d = b[3] * (i == 1 and 1 or rng:NextNumber(0.55, 0.8))
			local a = rng:NextNumber(0, math.pi * 2)
			local r = (i == 1) and 0 or b[3] * 0.4
			deco(blob(m, Vector3.new(d, d * 0.75, d), CFrame.new(b[1] + math.cos(a) * r, by + d * 0.75 / 2 - 0.3, b[2] + math.sin(a) * r) * tilt(10), LEAF[rng:NextInteger(1, #LEAF)]))
		end
	end
	for _, f in ipairs({ { N.x - 16, N.z - 22 }, { N.x + 16, N.z - 21 } }) do
		local fy = groundY(f[1], f[2])
		local col = FLOWER[rng:NextInteger(1, #FLOWER)]
		for i = 1, 5 do
			local a = i / 5 * math.pi * 2 + rng:NextNumber(0, 0.6)
			local r = rng:NextNumber(0.8, 2.4)
			local d = rng:NextNumber(1.1, 1.5)
			local cx, cz = f[1] + math.cos(a) * r, f[2] + math.sin(a) * r
			deco(part(m, Vector3.new(1.3, 0.36, 0.36), CFrame.new(cx, fy + 0.45, cz) * CFrame.Angles(0, 0, math.rad(90)), LEAF[2], nil, Enum.PartType.Cylinder))
			deco(blob(m, Vector3.new(d, d * 0.8, d), CFrame.new(cx, fy + 1.2, cz), (rng:NextNumber() < 0.75) and col or FLOWER[rng:NextInteger(1, #FLOWER)]))
		end
	end
	-- монеты и самоцветы, рассыпанные по плите между сундуками и по краям
	local ptop = g + NOOK_H + 0.05
	for _, c in ipairs({ { -6, 4 }, { -2, -3 }, { 3, 6 }, { 6, -1 }, { 0, 2 }, { -30, -6 }, { -32, 5 }, { 31, -4 }, { 29, 6 }, { 8, -6 } }) do
		local coin = deco(part(m, Vector3.new(0.3, 1.3, 1.3), CFrame.new(N.x + c[1], ptop + 0.15, N.z + c[2]) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(90)), GOLD, nil, Enum.PartType.Cylinder))
		coin.CanQuery = false
	end
	for i, c in ipairs({ { -4, 0 }, { 4, -5 }, { 33, 1 }, { -28, 0 } }) do
		deco(blob(m, Vector3.new(0.9, 0.8, 0.9), CFrame.new(N.x + c[1], ptop + 0.4, N.z + c[2]) * tilt(15), GEMS[(i % #GEMS) + 1]))
	end
	m.Parent = folder
	return m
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

-- Превью для Edit (как Board.preview): те же два сундука в workspace.ChestsPreview,
-- без цикла кругов — владелец смотрит расстановку без Play; сервер при
-- старте копию сносит.
function Chests.preview(parent: Instance?)
	local host = parent or workspace
	local old = host:FindFirstChild("ChestsPreview")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "ChestsPreview"
	folder.Parent = host
	nook(folder)
	for _, spec in ipairs(Chests.SPECS) do
		build(folder, spec)
	end
	return folder
end

function Chests.start()
	local old = map:FindFirstChild("Chests")
	if old then old:Destroy() end
	local preview = workspace:FindFirstChild("ChestsPreview")
	if preview then preview:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "Chests"
	folder.Parent = map
	nook(folder)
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
