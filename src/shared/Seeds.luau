--!nonstrict
-- Каталог семечек и вся арифметика вокруг них: что выпадет из норы, сколько
-- растёт, сколько приносит и что стоит.
--
-- Ничего не забито таблицей на 64 строки. Вид задаётся парой «биом + слот»,
-- а числа выводятся из них формулой: биом отвечает за глубину карты, слот —
-- за редкость внутри биома. Так набор нельзя рассинхронизировать с моделями,
-- и добавить биом значит дописать одну строку в Plants.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Plants = require(ReplicatedStorage.Shared.Plants)

local Seeds = {}

----------------------------------------------------------------
-- Что выпадает из норы какого размера
----------------------------------------------------------------
-- Размер норы говорит о редкости: мелкая отдаёт обычное, колоссальная —
-- вершину биома. Полосы перекрываются, чтобы мелкая нора изредка радовала.
Seeds.bands = {
	[1] = { 1, 3 },   -- tiny
	[2] = { 2, 5 },   -- small
	[3] = { 4, 6 },   -- medium
	[4] = { 6, 7 },   -- large
	[5] = { 8, 8 },   -- colossal
}

Seeds.rarity = {
	[1] = "Common", [2] = "Common", [3] = "Uncommon", [4] = "Uncommon",
	[5] = "Rare", [6] = "Rare", [7] = "Epic", [8] = "Legendary",
}

-- Мутация решается в момент выкапывания и больше не меняется. Множитель
-- идёт на доход и на цену продажи.
Seeds.mutations = {
	{ id = "none",        label = "None",        weight = 78000, mult = 1,  color = Color3.fromRGB(196, 202, 214) },
	{ id = "golden",      label = "Golden",      weight = 12000, mult = 2,  color = Color3.fromRGB(250, 190,  56) },
	{ id = "diamond",     label = "Diamond",     weight =  6000, mult = 3,  color = Color3.fromRGB( 96, 210, 250) },
	{ id = "plasma",      label = "Plasma",      weight =  2400, mult = 5,  color = Color3.fromRGB(226,  86, 226) },
	{ id = "molten",      label = "Molten",      weight =  1000, mult = 8,  color = Color3.fromRGB(250, 104,  52) },
	{ id = "radioactive", label = "Radioactive", weight =   500, mult = 12, color = Color3.fromRGB(186, 246,  74) },
	{ id = "shadow",      label = "Shadow",      weight =    90, mult = 25, color = Color3.fromRGB( 92,  84, 132) },
	{ id = "electrified", label = "Electrified", weight =    10, mult = 50, color = Color3.fromRGB( 96, 226, 250) },
}
Seeds.mutationTotal = 100000

local mutById = {}
for _, m in ipairs(Seeds.mutations) do mutById[m.id] = m end
function Seeds.mutation(id: string?)
	return mutById[id or "none"] or mutById.none
end

----------------------------------------------------------------
-- Виды: пара «биом + слот» разворачивается в имена моделей
----------------------------------------------------------------
local bySlot = {}      -- bySlot[biome][slot] = { slot, seed, plant }
local slotsOf = {}     -- slotsOf[biome] = { 1, 2, 3, ... } только заполненные

for biome, set in pairs(Plants.biomes) do
	bySlot[biome] = {}
	slotsOf[biome] = {}
	for _, entry in ipairs(set.order) do
		bySlot[biome][entry.slot] = entry
		table.insert(slotsOf[biome], entry.slot)
	end
	table.sort(slotsOf[biome])
end

Seeds.biomeCount = 8

-- Человеческое имя вида берётся из имени модели растения: KapokTree -> Kapok Tree.
local function pretty(name: string): string
	local out = name:gsub("(%l)(%u)", "%1 %2")
	return out
end

----------------------------------------------------------------
-- Экономика
----------------------------------------------------------------
-- Всё выводится из биома и слота, потому что руками выставленные 64 числа
-- разъезжаются при первой же правке баланса.
Seeds.growBase = 40        -- секунд у самого первого вида
Seeds.growPerBiome = 18
Seeds.growPerSlot = 22
Seeds.incomeScale = 0.55   -- денег в секунду у самого первого вида
Seeds.sellSeconds = 90     -- сколько секунд дохода стоит собранное растение

function Seeds.growSeconds(biome: number, slot: number): number
	return math.floor(Seeds.growBase + biome * Seeds.growPerBiome + slot * Seeds.growPerSlot)
end

function Seeds.income(biome: number, slot: number): number
	return Seeds.incomeScale * (biome ^ 1.35) * (slot ^ 1.5)
end

function Seeds.sellValue(biome: number, slot: number, mutation: string?): number
	local m = Seeds.mutation(mutation)
	return math.max(1, math.floor(Seeds.income(biome, slot) * m.mult * Seeds.sellSeconds))
end

-- Полная карточка вида. Всё, что нужно и серверу, и интерфейсу.
function Seeds.info(biome: number, slot: number, mutation: string?)
	local entry = bySlot[biome] and bySlot[biome][slot]
	if not entry then return nil end
	local m = Seeds.mutation(mutation)
	return {
		biome = biome,
		slot = slot,
		seed = entry.seed,
		plant = entry.plant,
		label = pretty(entry.plant),
		biomeName = Plants.biomes[biome].name,
		rarity = Seeds.rarity[slot],
		mutation = m.id,
		mutationLabel = m.label,
		mutationColor = m.color,
		grow = Seeds.growSeconds(biome, slot),
		income = Seeds.income(biome, slot) * m.mult,
		sell = Seeds.sellValue(biome, slot, m.id),
	}
end

----------------------------------------------------------------
-- Броски
----------------------------------------------------------------
-- Слот в пределах полосы своего размера. Луг без пятого слота — поэтому
-- выбираем из фактически заполненных, а не из отрезка чисел.
function Seeds.rollSlot(biome: number, sizeIndex: number, rng: Random): number
	local band = Seeds.bands[math.clamp(sizeIndex, 1, 5)]
	local pool = {}
	for _, slot in ipairs(slotsOf[biome] or {}) do
		if slot >= band[1] and slot <= band[2] then table.insert(pool, slot) end
	end
	if #pool == 0 then
		-- полоса пустая: берём ближайший заполненный слот снизу
		local best = slotsOf[biome][1]
		for _, slot in ipairs(slotsOf[biome]) do
			if slot <= band[2] then best = slot end
		end
		return best
	end
	return pool[rng:NextInteger(1, #pool)]
end

function Seeds.rollMutation(rng: Random): string
	local roll = rng:NextInteger(1, Seeds.mutationTotal)
	local acc = 0
	for _, m in ipairs(Seeds.mutations) do
		acc += m.weight
		if roll <= acc then return m.id end
	end
	return "none"
end

-- Начинка норы целиком: вид и мутация решаются при раскладке, а не при
-- выкапывании, чтобы сервер оставался единственным источником правды.
function Seeds.roll(biome: number, sizeIndex: number, rng: Random)
	local slot = Seeds.rollSlot(biome, sizeIndex, rng)
	return {
		biome = biome,
		slot = slot,
		mutation = Seeds.rollMutation(rng),
		size = sizeIndex,
	}
end

return Seeds
