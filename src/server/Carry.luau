--!nonstrict
-- Перенос семечка из коридора домой. Это самая рискованная часть цикла.
--
-- Выкопанное семечко ложится в руки, а не в инвентарь: пока ты его несёшь,
-- оно прорастает, и если проросло по дороге — пропало. Времени тем меньше,
-- чем глубже биом: на луг запас десятикратный, на вулкан полуторный. Именно
-- поэтому за скорость платят.
--
-- Порог базы (вход в коридор) — точка спасения. Пересёк его — семечко само
-- уходит из рук в инвентарь обычным Tool-ом и больше не прорастает.
--
-- В руках всегда одно семечко. Это и делает вылазку вылазкой: набить рюкзак
-- за один заход нельзя, за каждым надо бежать отдельно.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Shops = require(ReplicatedStorage.Shared.Shops)
local Profile = require(script.Parent.Profile)
local Items = require(script.Parent.Items)

local Carry = {}

local TICK = 0.2
local BASE_SPEED = 16
local TIERS = { 2, 4, 8, 16, 32 }
local PER_LEVEL = Shops.speedPerLevel

-- userId -> { biome, slot, mutation, size, bornAt, sproutAt, model, shoot, gui }
local carried: { [number]: any } = {}

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

----------------------------------------------------------------
-- Сколько времени есть на дорогу
----------------------------------------------------------------
-- Считается от фактического пути до порога, а не от номера биома: коридор
-- расширяется неравномерно, и вулкан вдвое дальше сакуры при разнице в три
-- биома. Запас тает с глубиной, поэтому дальнее семечко нести труднее вдвойне.
function Carry.sproutSeconds(biome: number): number
	local zone = Config.zoneById(biome)
	local centre = zone and (zone.z0 + zone.z1) / 2 or 700
	local run = math.max(0, centre - Config.threshold) / BASE_SPEED
	local margin = math.max(1.2, Config.carryMargin - biome * Config.carryMarginDrop)
	return (Config.carryBase + run) * margin
end

----------------------------------------------------------------
-- Что видно в руках
----------------------------------------------------------------
local function show(player: Player, slot)
	local character = player.Character
	if not character then return end
	local old = character:FindFirstChild("CarriedSeed")
	if old then old:Destroy() end

	local model = Items.buildModel({ kind = "seed", biome = slot.biome, slot = slot.slot }, 3.4)
	if not model then return end
	model.Name = "CarriedSeed"
	Items.attach(character, model)
	Items.pose(character, true)
	slot.model = model

	-- Росток, который лезет из семечка: пока он короткий — всё в порядке,
	-- вымахал в полный рост — семечко пропало. Часы видно без интерфейса.
	local anchor = model:FindFirstChildWhichIsA("BasePart", true)
	if anchor then
		local shoot = Instance.new("Part")
		shoot.Name = "Shoot"
		shoot.Size = Vector3.new(0.22, 0.4, 0.22)
		shoot.Color = Color3.fromRGB(126, 208, 96)
		shoot.Material = Enum.Material.Grass
		shoot.Anchored, shoot.CanCollide, shoot.CanQuery, shoot.Massless = false, false, false, true
		shoot.CFrame = anchor.CFrame * CFrame.new(0, 1.8, 0)
		shoot.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = shoot, anchor
		weld.Parent = shoot
		slot.shoot = shoot
		slot.shootBase = anchor
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "CarryClock"
	gui.Size = UDim2.fromOffset(170, 40)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 120
	gui.Adornee = character:FindFirstChild("HumanoidRootPart")
	gui.Parent = character
	local lbl = Instance.new("TextLabel")
	lbl.Size, lbl.BackgroundTransparency, lbl.TextScaled = UDim2.fromScale(1, 1), 1, true
	lbl.Font, lbl.TextColor3 = Enum.Font.FredokaOne, Color3.new(1, 1, 1)
	lbl.Parent = gui
	local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = Color3.fromRGB(8, 12, 18); st.Parent = lbl
	slot.gui, slot.label = gui, lbl
end

local function clearVisual(player: Player, slot)
	local character = player.Character
	if slot and slot.model then slot.model:Destroy() end
	if slot and slot.gui then slot.gui:Destroy() end
	if character then
		local old = character:FindFirstChild("CarriedSeed")
		if old then old:Destroy() end
		local clock = character:FindFirstChild("CarryClock")
		if clock then clock:Destroy() end
		if not character:FindFirstChildOfClass("Tool") then
			Items.pose(character, false)
		end
	end
end

----------------------------------------------------------------
-- Взять и донести
----------------------------------------------------------------
function Carry.holding(player: Player)
	return carried[player.UserId]
end

function Carry.pickUp(player: Player, seed): (boolean, string)
	if carried[player.UserId] then return false, "Your hands are full" end
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	if #data.items >= data.bagSize then return false, "Backpack full" end

	local life = Carry.sproutSeconds(seed.biome)
	local slot = {
		biome = seed.biome, slot = seed.slot, mutation = seed.mutation, size = seed.size,
		bornAt = os.clock(), sproutAt = os.clock() + life, life = life,
	}
	carried[player.UserId] = slot
	show(player, slot)
	Carry.refresh(player)
	return true, ("Carry it home — %ds"):format(math.floor(life))
end

-- Порог: коридор начинается на Config.threshold, всё что ближе — уже база.
local function crossed(player: Player): boolean
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and hrp.Position.Z < Config.threshold - 4
end

local function stow(player: Player, slot)
	local info = Seeds.info(slot.biome, slot.slot, slot.mutation)
	clearVisual(player, slot)
	carried[player.UserId] = nil
	local ok = Items.add(player, {
		kind = "seed", biome = slot.biome, slot = slot.slot, mutation = slot.mutation,
	})
	Carry.refresh(player)
	if ok then
		notify(player, ("%s is safe — check your backpack"):format(info and info.label or "Seed"), "good")
	else
		notify(player, "Backpack full — the seed was lost", "bad")
	end
end

local function sprouted(player: Player, slot)
	local info = Seeds.info(slot.biome, slot.slot, slot.mutation)
	clearVisual(player, slot)
	carried[player.UserId] = nil
	Carry.refresh(player)
	notify(player, ("%s sprouted in your hands"):format(info and info.label or "The seed"), "bad")
end

function Carry.drop(player: Player)
	local slot = carried[player.UserId]
	if not slot then return end
	clearVisual(player, slot)
	carried[player.UserId] = nil
	Carry.refresh(player)
end

----------------------------------------------------------------
-- Скорость
----------------------------------------------------------------
-- Тормозит только то, что в руках: сложенное в инвентарь уже не мешает бежать.
-- Иначе полный рюкзак делал бы игру неиграбельной, а риск должен быть в
-- дороге домой, а не в накоплениях.
function Carry.speed(data, player: Player?): number
	local mult = data.speedTier > 0 and TIERS[math.min(data.speedTier, #TIERS)] or 1
	mult *= 1 + (data.speedLevel or 0) * PER_LEVEL
	local drag = 0
	if player then
		local slot = carried[player.UserId]
		if slot then drag = math.min(0.35, (slot.size or 1) * 0.05) end
	end
	return BASE_SPEED * mult * (1 - drag)
end

function Carry.refresh(player: Player)
	local data = Profile.get(player)
	local character = player.Character
	if not data or not character then return end
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	if hum then hum.WalkSpeed = Carry.speed(data, player) end
end

----------------------------------------------------------------
local function tick()
	for _, player in ipairs(Players:GetPlayers()) do
		local slot = carried[player.UserId]
		if slot then
			local character = player.Character
			if not character or not character:FindFirstChild("HumanoidRootPart") then
				carried[player.UserId] = nil
			elseif crossed(player) then
				stow(player, slot)
			elseif os.clock() >= slot.sproutAt then
				sprouted(player, slot)
			else
				local left = slot.sproutAt - os.clock()
				local t = 1 - left / slot.life
				if slot.shoot and slot.shootBase then
					local h = 0.4 + t * 3.2
					slot.shoot.Size = Vector3.new(0.22 + t * 0.16, h, 0.22 + t * 0.16)
					slot.shoot.CFrame = slot.shootBase.CFrame * CFrame.new(0, 1.5 + h / 2, 0)
				end
				if slot.label then
					local s = math.floor(left)
					slot.label.Text = s >= 60 and ("%dm %02ds"):format(s // 60, s % 60) or ("%ds"):format(s)
					slot.label.TextColor3 = left < slot.life * 0.25
						and Color3.fromRGB(238, 110, 110) or Color3.new(1, 1, 1)
				end
			end
		end
	end
end

function Carry.start()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function()
			-- Умер с семечком в руках — семечко потеряно. Это и есть цена риска.
			local slot = carried[player.UserId]
			if slot then
				carried[player.UserId] = nil
				task.wait(0.6)
				notify(player, "You dropped the seed", "bad")
			end
			task.wait(0.4)
			Carry.refresh(player)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(player) carried[player.UserId] = nil end)

	task.spawn(function()
		while true do
			task.wait(TICK)
			local ok, err = pcall(tick)
			if not ok then warn("[Carry] " .. tostring(err)) end
		end
	end)
end

return Carry
