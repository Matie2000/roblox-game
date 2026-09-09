--!nonstrict
-- Выкапывание. На каждой норе висит ProximityPrompt: подошёл, зажал, семечко
-- у тебя в рюкзаке, нора погасла до следующей перекладки.
--
-- Почему встроенный prompt, а не своя полоска: он сам работает на мыши, тач-е
-- и геймпаде, сам рисует кольцо удержания и сам гаснет по расстоянию. Своя
-- реализация повторила бы всё это хуже.
--
-- Время удержания растёт с размером: колоссальную нору копаешь четыре секунды,
-- и всё это время стоишь на месте. Отсюда возьмётся риск, когда появится
-- воровство.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Profile = require(script.Parent.Profile)
local Carry = require(script.Parent.Carry)

local Digging = {}

local map = workspace:WaitForChild("Map", 30)

local SIZE_LABEL = { "Tiny", "Small", "Medium", "Large", "Colossal" }
local HOLD = { 0.8, 1.2, 2.0, 3.0, 4.2 }

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

-- Одна нора: невидимый якорь в центре и подсказка на нём. Якорь нужен потому,
-- что ProximityPrompt живёт только на детали, а венец у каждого биома свой
-- и цепляться к случайной его детали нельзя.
local function arm(model: Model)
	if model:FindFirstChild("Prompt") then return end
	local biome = model:GetAttribute("Zone")
	local size = model:GetAttribute("Size")
	if not biome or not size then return end

	local pivot = model:GetPivot().Position
	local anchor = Instance.new("Part")
	anchor.Name = "Prompt"
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(pivot + Vector3.new(0, 2.5, 0))
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery = true, false, false
	anchor.Transparency = 1
	anchor.Parent = model

	local R = model:GetAttribute("Radius") or 1.4
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Dig"
	prompt.ObjectText = (SIZE_LABEL[size] or "Seed") .. " Seed"
	prompt.HoldDuration = HOLD[size] or 1.0
	prompt.MaxActivationDistance = math.max(10, R * 3 + 9)
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor

	prompt.Triggered:Connect(function(player)
		if not model.Parent then return end
		local data = Profile.get(player)
		if not data then return end
		if #data.backpack >= data.bagSize then
			notify(player, "Backpack full", "bad")
			return
		end
		local slot = model:GetAttribute("Slot")
		local mutation = model:GetAttribute("Mutation")
		if not slot then return end

		-- нора гаснет сразу: иначе двое дожимают её одновременно и получают
		-- по семечку с одного места
		model:Destroy()

		table.insert(data.backpack, {
			biome = biome, slot = slot, mutation = mutation, size = size,
		})
		data.dug += 1
		local info = Seeds.info(biome, slot, mutation)
		Profile.push(player)
		Carry.refresh(player)
		local suffix = (mutation and mutation ~= "none") and (" · " .. Seeds.mutation(mutation).label) or ""
		notify(player, ("+ %s%s"):format(info and info.label or "Seed", suffix), "good")
	end)
end

function Digging.start()
	local spots = map:WaitForChild("DigSpots", 30)
	local function scan(folder: Instance)
		for _, m in ipairs(folder:GetChildren()) do
			if m:IsA("Model") then arm(m) end
		end
	end
	for _, zone in ipairs(spots:GetChildren()) do
		scan(zone)
		zone.ChildAdded:Connect(function(m) if m:IsA("Model") then task.defer(arm, m) end end)
	end
	spots.ChildAdded:Connect(function(zone)
		task.defer(function()
			scan(zone)
			zone.ChildAdded:Connect(function(m) if m:IsA("Model") then task.defer(arm, m) end end)
		end)
	end)
end

return Digging
