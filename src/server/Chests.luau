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
local Profile = require(script.Parent.Profile)
local Carry = require(script.Parent.Carry)

local Chests = {}

Chests.GROUP = 851572576   -- Garden Raiders
Chests.RADIUS = 7
-- Позиции — по бокам от досок (доски на ±74, Config.threshold − 11)
Chests.SPECS = {
	{ id = "group",   x = -118, title = "GROUP CHEST",   sub = "Join Garden Raiders to open",
	  money = 10000, points = 500000, color = Color3.fromRGB(52, 192, 246), glow = Color3.fromRGB(150, 230, 255) },
	{ id = "premium", x = 118,  title = "PREMIUM CHEST", sub = "Roblox Premium members only",
	  money = 20000, points = 1000000, color = Color3.fromRGB(246, 176, 28), glow = Color3.fromRGB(255, 230, 120) },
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
local WOOD, WOOD_D, GOLD, INK = Color3.fromRGB(150, 98, 54), Color3.fromRGB(110, 70, 38), Color3.fromRGB(240, 196, 60), Color3.fromRGB(28, 26, 34)

local function build(folder: Folder, spec)
	local z = Config.threshold - 11
	local y = groundY(spec.x, z)
	local model = Instance.new("Model")
	model.Name = "Chest_" .. spec.id
	-- лицом на −Z, к площади, как доски
	local cf = CFrame.new(spec.x, y, z) * CFrame.Angles(0, math.pi, 0)
	-- короб
	part(model, Vector3.new(7, 4, 4.6), cf * CFrame.new(0, 2, 0), WOOD, Enum.Material.Wood)
	for _, dx in ipairs({ -2.6, 0, 2.6 }) do
		part(model, Vector3.new(0.6, 4.2, 4.9), cf * CFrame.new(dx, 2, 0), GOLD, Enum.Material.Metal)
	end
	-- крышка: цилиндр лежит вдоль локальной X — то есть вдоль ширины
	-- сундука, без поворота; верхняя половина торчит куполом над коробом
	local lid = part(model, Vector3.new(7, 4.6, 4.6), cf * CFrame.new(0, 4, 0), WOOD_D, Enum.Material.Wood, Enum.PartType.Cylinder)
	lid.Name = "Lid"
	for _, dx in ipairs({ -2.6, 0, 2.6 }) do
		local band = part(model, Vector3.new(0.62, 4.9, 4.9), cf * CFrame.new(dx, 4, 0), GOLD, Enum.Material.Metal, Enum.PartType.Cylinder)
		band.Name = "Band"
	end
	-- заглушка снизу крышки, чтобы цилиндр не торчал из короба сзади и спереди
	part(model, Vector3.new(7.1, 0.3, 4.7), cf * CFrame.new(0, 4.05, 0), WOOD_D, Enum.Material.Wood)
	-- замок и щель со свечением
	part(model, Vector3.new(1.4, 1.6, 0.5), cf * CFrame.new(0, 3.2, -2.45), GOLD, Enum.Material.Metal)
	part(model, Vector3.new(0.5, 0.5, 0.3), cf * CFrame.new(0, 3.1, -2.72), INK)
	local glow = part(model, Vector3.new(6.6, 0.25, 4.3), cf * CFrame.new(0, 4.02, 0), spec.glow, Enum.Material.Neon)
	glow.Name = "Glow"
	glow.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = spec.glow
	light.Brightness = 1.2
	light.Range = 12
	light.Parent = glow
	-- искры из щели
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Sparkles"
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(spec.glow, Color3.new(1, 1, 1))
	pe.LightEmission = 0.9
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	pe.Lifetime = NumberRange.new(0.8, 1.4)
	pe.Rate = 6
	pe.Speed = NumberRange.new(2, 4)
	pe.SpreadAngle = Vector2.new(40, 40)
	pe.Acceleration = Vector3.new(0, -3, 0)
	pe.Parent = glow
	-- подпись
	local anchor = part(model, Vector3.new(1, 1, 1), cf * CFrame.new(0, 9, 0), INK)
	anchor.Transparency = 1
	anchor.CanCollide = false
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 70)
	gui.MaxDistance = 160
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
	row(spec.title, 0, 38, 30, spec.color)
	row(spec.sub, 38, 28, 20, Color3.fromRGB(230, 234, 240))
	-- круг перед сундуком, тот же, что у прилавков
	local ringZ = z - 9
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
								local glow = model:FindFirstChild("Glow")
								local pe = glow and glow:FindFirstChild("Sparkles")
								if pe then pe:Emit(60) end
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
