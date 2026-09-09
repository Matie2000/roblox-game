--!nonstrict
-- Лавки на площади. Три прилавка между последним огородом и входом в коридор,
-- так что игрок проходит мимо них и туда, и обратно.
--
-- Геометрия строится кодом, а не руками в Studio: прилавки должны стоять на
-- фактической высоте площади, а она может поехать при правке уровня. Луч вниз
-- надёжнее записанной константы.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local ShopList = require(ReplicatedStorage.Shared.Shops)
local Profile = require(script.Parent.Profile)
local Carry = require(script.Parent.Carry)
local Bikes = require(script.Parent.Bikes)

local Shops = {}

local map = workspace:WaitForChild("Map", 30)

local INK = Color3.fromRGB(18, 22, 30)
local WOOD = Color3.fromRGB(112, 78, 50)
local WOOD_D = Color3.fromRGB(88, 60, 38)

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

local function money(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function part(parent, size, cf, color, material)
	local p = Instance.new("Part")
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
	local shops = map:FindFirstChild("Shops")
	if shops then table.insert(ignore, shops) end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(ignore, pl.Character) end
	end
	groundParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -200, 0), groundParams)
	return hit and hit.Position.Y or 0
end

----------------------------------------------------------------
-- Прилавок
----------------------------------------------------------------
local function sign(board: BasePart, title: string, sub: string, accent: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 26
	gui.Parent = board

	local t = Instance.new("TextLabel")
	t.Size, t.Position = UDim2.fromScale(1, 0.56), UDim2.fromScale(0, 0.06)
	t.BackgroundTransparency, t.TextScaled = 1, true
	t.Font, t.TextColor3, t.Text = Enum.Font.FredokaOne, Color3.new(1, 1, 1), title
	t.Parent = gui
	local st = Instance.new("UIStroke"); st.Thickness = 4; st.Color = INK; st.Parent = t

	local s = Instance.new("TextLabel")
	s.Size, s.Position = UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0.62)
	s.BackgroundTransparency, s.TextScaled = 1, true
	s.Font, s.TextColor3, s.Text = Enum.Font.FredokaOne, accent, sub
	s.Parent = gui
	local st2 = Instance.new("UIStroke"); st2.Thickness = 3; st2.Color = INK; st2.Parent = s
	return s
end

-- Прилавок стоит спиной к коридору и лицом к огородам: игрок выходит из своей
-- калитки и видит вывески, а не их изнанку.
local function buildStand(parent: Folder, spec)
	local y = groundY(spec.x, spec.z)
	local model = Instance.new("Model")
	model.Name = spec.id
	model.Parent = parent

	local face = CFrame.new(spec.x, y, spec.z) * CFrame.Angles(0, math.pi, 0)

	part(model, Vector3.new(26, 1.6, 10), face * CFrame.new(0, 5.0, 0), WOOD, Enum.Material.Wood)          -- столешница
	part(model, Vector3.new(24, 4.4, 8), face * CFrame.new(0, 2.2, 0), WOOD_D, Enum.Material.WoodPlanks)   -- тумба
	part(model, Vector3.new(26, 1.2, 9), face * CFrame.new(0, 5.9, 0), spec.accent)                        -- цветная кромка
	for side = -1, 1, 2 do
		part(model, Vector3.new(1.4, 12, 1.4), face * CFrame.new(side * 11.6, 6, -3.6), WOOD_D, Enum.Material.Wood)
	end
	part(model, Vector3.new(28, 1.4, 11), face * CFrame.new(0, 12.4, -1.6), spec.accent)                   -- козырёк
	part(model, Vector3.new(28, 0.6, 11), face * CFrame.new(0, 11.6, -1.6), INK)                           -- тень под козырьком
	local board = part(model, Vector3.new(24, 7.4, 0.8), face * CFrame.new(0, 16.6, -1.2), INK)
	part(model, Vector3.new(26, 9, 0.4), face * CFrame.new(0, 16.6, -1.7), spec.accent)                    -- рамка вывески

	local subLabel = sign(board, spec.title, spec.sub, spec.accent)

	local anchor = Instance.new("Part")
	anchor.Name = "Prompt"
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = face * CFrame.new(0, 6.4, 5)
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery = true, false, false
	anchor.Transparency = 1
	anchor.Parent = model

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = spec.action
	prompt.ObjectText = spec.title
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor

	return model, prompt, subLabel
end

----------------------------------------------------------------
-- Сделки
----------------------------------------------------------------
function Shops.sellAll(player: Player)
	local data = Profile.get(player)
	if not data then return end
	if #data.storage == 0 then
		notify(player, "Storage is empty", "bad")
		return
	end
	local total, count = 0, #data.storage
	for _, s in ipairs(data.storage) do
		local info = Seeds.info(s.biome, s.slot, s.mutation)
		total += info and info.sell or 0
	end
	table.clear(data.storage)
	data.money += total
	data.sold += count
	Profile.push(player)
	notify(player, ("Sold %d for $%s"):format(count, money(total)), "good")
end

function Shops.buySpeed(player: Player)
	local data = Profile.get(player)
	if not data then return end
	if data.speedLevel >= ShopList.speedMaxLevel then
		notify(player, "Speed is maxed", "bad")
		return
	end
	local cost = ShopList.speedCost(data.speedLevel)
	if data.money < cost then
		notify(player, ("Need $%s"):format(money(cost)), "bad")
		return
	end
	data.money -= cost
	data.speedLevel += 1
	Profile.push(player)
	Carry.refresh(player)
	notify(player, ("Speed level %d  (-$%s)"):format(data.speedLevel, money(cost)), "good")
end

function Shops.buyBike(player: Player)
	local data = Profile.get(player)
	if not data then return end
	local next = ShopList.nextBike(data.bike)
	if not next then
		notify(player, "You own the best bike", "bad")
		return
	end
	if data.money < next.cost then
		notify(player, ("Need $%s for the %s"):format(money(next.cost), next.name), "bad")
		return
	end
	data.money -= next.cost
	data.bike = next.id
	Profile.push(player)
	Bikes.give(player)
	notify(player, ("Bought the %s"):format(next.name), "good")
end

local HANDLERS = { market = Shops.sellAll, speed = Shops.buySpeed, bikes = Shops.buyBike }
local ACTION = { market = "Sell All", speed = "Buy Speed", bikes = "Buy Bike" }

function Shops.start()
	local old = map:FindFirstChild("Shops")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "Shops"
	folder.Parent = map

	for _, spec in ipairs(ShopList.stands) do
		spec.action = ACTION[spec.id]
		local _, prompt = buildStand(folder, spec)
		local handler = HANDLERS[spec.id]
		prompt.Triggered:Connect(function(player)
			local ok, err = pcall(handler, player)
			if not ok then warn("[Shops] " .. tostring(err)) end
		end)
	end
	print(("[Shops] прилавков на площади: %d"):format(#ShopList.stands))
end

return Shops
