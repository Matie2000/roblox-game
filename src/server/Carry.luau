--!nonstrict
-- Что игрок несёт в руках и как это на нём сказывается.
--
-- Видно только последнее выкопанное семечко: рюкзак может быть полным, но
-- в руке всегда одно. Так по бегущему игроку читается, стоит ли за ним гнаться,
-- а полтора десятка моделей на персонаже не собираются.
--
-- Скорость складывается здесь же, потому что она зависит и от купленной
-- ступени, и от того, сколько всего в рюкзаке.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Plants = require(ReplicatedStorage.Shared.Plants)
local Profile = require(script.Parent.Profile)

local Carry = {}

local BASE_SPEED = 16
local HAND_SIZE = 2.4          -- насколько крупным семечко висит в руке
local TIERS = { 2, 4, 8, 16, 32 }

local function hand(character: Model): BasePart?
	return (character:FindFirstChild("RightHand")
		or character:FindFirstChild("Right Arm")) :: BasePart?
end

local function clear(character: Model)
	local old = character:FindFirstChild("CarriedSeed")
	if old then old:Destroy() end
end

-- Модель семечка строится в игровом масштабе, а в руке нужна мельче: ставим
-- по габаритной коробке, а не по PrimaryPart, иначе повиснет мимо ладони.
local function attach(character: Model, biome: number, seedName: string)
	local h = hand(character)
	if not h then return end
	local model = Plants.build(biome, "seeds", seedName)
	if not model then return end
	model.Name = "CarriedSeed"

	local _, size = model:GetBoundingBox()
	local widest = math.max(size.X, size.Y, size.Z)
	if widest > 0.01 then
		model.Parent = workspace
		model:ScaleTo(HAND_SIZE / widest)
	end

	local anchorPart = model:FindFirstChildWhichIsA("BasePart", true)
	if not anchorPart then model:Destroy() return end
	model.PrimaryPart = anchorPart
	model:PivotTo(h.CFrame * CFrame.new(0, -1.2, 0))

	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = p
			weld.Part1 = h
			weld.Parent = p
		end
	end
	model.Parent = character
end

-- Скорость складывается из трёх слагаемых: множитель за Robux, уровни,
-- накрученные на велосипеде и купленные в лавке, и тормоз от рюкзака.
local PER_LEVEL = 0.04

function Carry.speed(data): number
	local mult = data.speedTier > 0 and TIERS[math.min(data.speedTier, #TIERS)] or 1
	mult *= 1 + (data.speedLevel or 0) * PER_LEVEL
	-- крупное семечко тянет вниз: каждое отнимает по своему размеру,
	-- но вместе не больше сорока процентов, иначе с полным рюкзаком не дойти
	local drag = 0
	for _, s in ipairs(data.backpack) do
		drag += (s.size or 1) * 0.02
	end
	drag = math.min(drag, 0.4)
	return BASE_SPEED * mult * (1 - drag)
end

function Carry.refresh(player: Player)
	local character = player.Character
	local data = Profile.get(player)
	if not character or not data then return end

	clear(character)
	local newest = data.backpack[#data.backpack]
	if newest then
		local set = Plants.biomes[newest.biome]
		local entry
		for _, e in ipairs(set and set.order or {}) do
			if e.slot == newest.slot then entry = e break end
		end
		if entry then
			local ok, err = pcall(attach, character, newest.biome, entry.seed)
			if not ok then warn("[Carry] " .. tostring(err)) end
		end
	end

	local hum = character:FindFirstChildWhichIsA("Humanoid")
	if hum then hum.WalkSpeed = Carry.speed(data) end
end

function Carry.start()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function()
			task.wait(0.4)
			Carry.refresh(player)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
end

return Carry
