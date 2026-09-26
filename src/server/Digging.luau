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

local Audio = require(ReplicatedStorage.Shared.Audio)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Profile = require(script.Parent.Profile)
local Items = require(script.Parent.Items)
local Carry = require(script.Parent.Carry)

local Digging = {}

local map = workspace:WaitForChild("Map", 30)

local SIZE_LABEL = { "Tiny", "Small", "Medium", "Large", "Colossal" }
-- Две секунды — нижняя граница на любой размер: за меньшее время игрок
-- не успевает почувствовать, что он копает, а не просто нажал кнопку.
local HOLD = { 2.0, 2.5, 3.2, 4.0, 5.2 }
local EMERGE = 0.55         -- сколько семечко вылезает из норы

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

-- Семечко вылезает из норы: копия модели поднимается над жерлом и гаснет,
-- а настоящее в этот момент уже ложится в руки. Без этого выкапывание
-- выглядит так, будто нора просто исчезла.
local function emerge(at: Vector3, biome: number, slot: number)
	local model = Items.buildModel({ kind = "seed", biome = biome, slot = slot }, 3.0)
	if not model then return end
	model.Name = "Emerging"
	model.Parent = workspace
	model:PivotTo(CFrame.new(at + Vector3.new(0, -1.4, 0)))
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery = true, false, false
		end
	end
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < EMERGE and model.Parent do
			local t = (os.clock() - t0) / EMERGE
			model:PivotTo(CFrame.new(at + Vector3.new(0, -1.4 + t * 4.0, 0))
				* CFrame.Angles(0, t * 4.5, 0))
			task.wait()
		end
		model:Destroy()
	end)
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
	-- Имя, а не только ActionText: по нему клиент отличает удержание лопаты
	-- от любой другой подсказки и заводит петлю копания только здесь.
	prompt.Name = "Dig"
	prompt.ActionText = "Dig"
	prompt.ObjectText = (SIZE_LABEL[size] or "Seed") .. " Seed"
	prompt.HoldDuration = HOLD[size] or 1.0
	prompt.MaxActivationDistance = math.max(10, R * 3 + 9)
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor

	-- Жест копания: пока подсказка держится, на персонаже стоит атрибут
	-- Gesture «dig|время|x,y,z» — каждый клиент роет руками и сыплет
	-- землю из этой точки (Gestures.luau). Снимается на отпускании
	-- и на срабатывании.
	local function gesture(player: Player, on: boolean)
		local ch = player.Character
		if not ch then return end
		if on then
			local at = model:GetPivot().Position
			ch:SetAttribute("Gesture", ("dig|%.3f|%.1f,%.1f,%.1f"):format(workspace:GetServerTimeNow(), at.X, at.Y, at.Z))
		elseif tostring(ch:GetAttribute("Gesture") or ""):sub(1, 4) == "dig|" then
			ch:SetAttribute("Gesture", nil)
		end
	end
	prompt.PromptButtonHoldBegan:Connect(function(player) gesture(player, true) end)
	prompt.PromptButtonHoldEnded:Connect(function(player) gesture(player, false) end)
	prompt.Triggered:Connect(function(player)
		gesture(player, false)
		if not model.Parent then return end
		local char = player.Character
		if Carry.incapacitated(char) then
			notify(player, "You cannot move a finger", "bad")
			return
		end
		local data = Profile.get(player)
		if not data then return end
		if Carry.holding(player) then
			notify(player, "Your hands are full — take that one home first", "bad")
			return
		end
		if not Items.room(player, "seed") then
			notify(player, ("Backpack full — %d/%d seeds — plant one or buy room at UPGRADES"):format(
				Items.countKind(player, "seed"), Items.cap(data, "seed")), "bad")
			return
		end
		local slot = model:GetAttribute("Slot")
		local mutation = model:GetAttribute("Mutation")
		if not slot then return end

		-- Нора гаснет сразу: иначе двое дожимают её одновременно и получают
		-- по семечку с одного места. Подсказка отключается первой, чтобы
		-- модель успела доиграть выход семечка.
		prompt.Enabled = false
		-- выкопанная — не в пул переноса (Zones.scatter): её снесёт
		-- отложенный Destroy ниже, и переставленной норе он был бы смертью
		model:SetAttribute("Dug", true)
		local at = model:GetPivot().Position
		-- Высота тона называет размер норы, и это слышно раньше, чем видно:
		-- колоссальная должна доноситься из-за поворота коридора.
		Audio.world("dig_pop", at, {
			pitch = ({ 1.25, 1.10, 0.95, 0.80, 0.62 })[size] or 1,
			-- множитель, а не абсолют: громче с размером норы, но общая
			-- громкость всё равно живёт в одной строке Audio.ids
			volume = 0.63 + size * 0.14,
			rolloff = 40 + size * 36,
		})
		if mutation and mutation ~= "none" then
			Audio.world("mutation", at, { volume = 0.5 + Seeds.mutation(mutation).mult * 0.02 })
		end
		task.spawn(function()
			task.wait(EMERGE)
			if model.Parent then model:Destroy() end
		end)
		emerge(at, biome, slot)

		data.dug += 1
		local ok, msg = Carry.pickUp(player, {
			biome = biome, slot = slot, mutation = mutation, size = size,
		})
		Profile.push(player)
		local suffix = (mutation and mutation ~= "none") and (" · " .. Seeds.mutation(mutation).label) or ""
		-- Породу не называем НИКОГДА. Семечки неотличимы друг от друга,
		-- и открытая коллекция этого не меняет: узнать, что выкопал,
		-- можно только посадив. Тост говорит ровно то, что игрок видит
		-- своими глазами, — величину норы.
		local name = (SIZE_LABEL[size] or "Unknown") .. " seed"
		notify(player, ok
			and ("%s%s — %s"):format(name, suffix, msg)
			or msg, ok and "good" or "bad")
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
