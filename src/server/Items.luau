--!nonstrict
-- Предметы в инвентаре. Каждое семечко и каждое собранное растение живёт
-- в профиле строкой, а в руках игрока — обычным роблоксовским Tool: его
-- видно в нижней панели, можно достать и убрать, как меч в любой другой игре.
--
-- Здесь только данные и Tool-ы. Геометрию в руках рисует клиент
-- (src/client/Held.luau): всё, что сервер вешает на персонажа, попадает
-- в его физическую сборку и ломает движение.
--
-- buildModel остался: им пользуется Digging, чтобы показать, как семечко
-- вылезает из норы. Та модель стоит в мире отдельно и персонажа не касается.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Plants = require(ReplicatedStorage.Shared.Plants)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Profile = require(script.Parent.Profile)

local Items = {}

local HELD_SIZE = { seed = 3.2, plant = 5.4 }   -- габарит предмета в руках
local HELD_DETAIL = 0.35                         -- крону в руках режем сильно
-- Потолок деталей в руках. Это не про красоту, а про физику: каждая деталь,
-- приваренная к персонажу, входит в его сборку и считается каждый кадр.
-- На сорока семи деталях персонаж проходил шестнадцать студов вместо
-- шестидесяти двух — то есть буквально вяз на месте. Двенадцать движок
-- не замечает, а силуэт предмета от них не страдает.
local HELD_PARTS = 12

----------------------------------------------------------------
-- Модель предмета в руках
----------------------------------------------------------------
local function speciesEntry(biome: number, slot: number)
	local set = Plants.biomes[biome]
	for _, e in ipairs(set and set.order or {}) do
		if e.slot == slot then return e end
	end
	return nil
end

-- Оставляет только самые крупные детали. Силуэт держится на них, а мелочь
-- в трёх студах всё равно не читается — зато каждая стоит кадра физики.
local function trim(model: Model, maxParts: number)
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	if #parts <= maxParts then return end
	table.sort(parts, function(a, b)
		return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
	end)
	for i = maxParts + 1, #parts do
		parts[i]:Destroy()
	end
end

function Items.buildModel(item, scaleTo: number?): Model?
	local spec = speciesEntry(item.biome, item.slot)
	if not spec then return nil end
	local prev = Plants.Common.detail
	Plants.Common.detail = HELD_DETAIL
	local ok, model = pcall(Plants.build, item.biome,
		item.kind == "plant" and "plants" or "seeds",
		item.kind == "plant" and spec.plant or spec.seed)
	Plants.Common.detail = prev
	if not ok or not model then return nil end
	trim(model, HELD_PARTS)

	local target = scaleTo or HELD_SIZE[item.kind] or 3.2
	local _, size = model:GetBoundingBox()
	local widest = math.max(size.X, size.Y, size.Z)
	if widest > 0.01 then
		model.Parent = workspace
		model:ScaleTo(target / widest)
		model.Parent = nil
	end
	return model
end

----------------------------------------------------------------
-- Инструменты в инвентаре
----------------------------------------------------------------
local function toolName(item): string
	local info = Seeds.info(item.biome, item.slot, item.mutation)
	local label = info and info.label or "Seed"
	local mut = (item.mutation and item.mutation ~= "none") and (" [" .. Seeds.mutation(item.mutation).label .. "]") or ""
	return (item.kind == "plant" and "🌿 " or "🌱 ") .. label .. mut
end

local function makeTool(player: Player, item): Tool
	local tool = Instance.new("Tool")
	tool.Name = toolName(item)
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool:SetAttribute("Uid", item.uid)
	tool:SetAttribute("Kind", item.kind)
	tool:SetAttribute("Biome", item.biome)
	tool:SetAttribute("Slot", item.slot)
	tool:SetAttribute("Mutation", item.mutation)

	-- Модель в руках рисует клиент по этим атрибутам. Сервер не строит
	-- геометрию на персонаже вообще: всё, что попадает в его физическую
	-- сборку, ломает движение.
	return tool
end

-- Инвентарь пересобирается целиком по списку из профиля. Точечная правка
-- разъезжается: игрок мог выбросить, умереть, перезайти, и Tool-ы перестают
-- соответствовать данным. Пересборка дешевле, чем ловить все эти случаи.
function Items.sync(player: Player)
	local data = Profile.get(player)
	if not data then return end
	local bag = player:FindFirstChildOfClass("Backpack")
	if not bag then return end

	local have = {}
	for _, tool in ipairs(bag:GetChildren()) do
		if tool:IsA("Tool") and tool:GetAttribute("Uid") then
			have[tool:GetAttribute("Uid")] = tool
		end
	end
	local character = player.Character
	local equipped = character and character:FindFirstChildOfClass("Tool")
	if equipped and equipped:GetAttribute("Uid") then
		have[equipped:GetAttribute("Uid")] = equipped
	end

	local want = {}
	for _, item in ipairs(data.items) do
		want[item.uid] = true
		if not have[item.uid] then
			makeTool(player, item).Parent = bag
		end
	end
	for uid, tool in pairs(have) do
		if not want[uid] then tool:Destroy() end
	end
end

----------------------------------------------------------------
-- Операции над списком
----------------------------------------------------------------
function Items.add(player: Player, item): boolean
	local data = Profile.get(player)
	if not data then return false end
	if #data.items >= data.bagSize then return false end
	item.uid = Profile.nextId()
	table.insert(data.items, item)
	Items.sync(player)
	Profile.push(player)
	return true
end

function Items.take(player: Player, uid: number)
	local data = Profile.get(player)
	if not data then return nil end
	for i, item in ipairs(data.items) do
		if item.uid == uid then
			table.remove(data.items, i)
			Items.sync(player)
			Profile.push(player)
			return item
		end
	end
	return nil
end

function Items.equipped(player: Player)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool then return nil end
	local uid = tool:GetAttribute("Uid")
	local data = Profile.get(player)
	if not uid or not data then return nil end
	for _, item in ipairs(data.items) do
		if item.uid == uid then return item end
	end
	return nil
end

function Items.count(player: Player, kind: string?): number
	local data = Profile.get(player)
	if not data then return 0 end
	if not kind then return #data.items end
	local n = 0
	for _, item in ipairs(data.items) do
		if item.kind == kind then n += 1 end
	end
	return n
end

function Items.start()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function()
			task.wait(0.6)
			Items.sync(player)
		end)
		task.spawn(function()
			Profile.wait(player, 12)
			Items.sync(player)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
end

return Items
