--!nonstrict
-- Каталог семечек и вся арифметика вокруг них: что выпадет из норы, сколько
-- растёт, сколько приносит и что стоит.
--
-- Ничего не забито таблицей на 64 строки. Вид задаётся парой «биом + слот»,
-- а числа выводятся из них формулой: биом отвечает за глубину карты, слот —
-- за редкость внутри биома. Так набор нельзя рассинхронизировать с моделями,
-- и добавить биом значит дописать одну строку в Plants.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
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
-- Сколько секунд дохода стоит собранное растение. Девяноста было мало:
-- созревшее растение платит вечно, окупало продажу за полторы минуты и
-- продавать не имело смысла ни разу. Полчаса дохода — это уже выбор: взять
-- кучу сейчас или оставить грядку работать. Место в саду всё равно дороже
-- денег, слотов всего три.
Seeds.sellSeconds = 1800

function Seeds.growSeconds(biome: number, slot: number): number
	return math.floor(Seeds.growBase + biome * Seeds.growPerBiome + slot * Seeds.growPerSlot)
end

function Seeds.income(biome: number, slot: number): number
	return Seeds.incomeScale * (biome ^ 1.35) * (slot ^ 1.5)
end

-- Доход в секунду одной строкой. Разброс огромный: 0.55 у луговой яблони,
-- 206 у сердца огня, 10 307 у него же под электризацией. Три значащих цифры
-- на весь разброс, чтобы подпись не прыгала в ширину при каждом такте,
-- и чтобы у раннего сада не выходил честный ноль от округления.
function Seeds.rate(n: number): string
	if n >= 1e6 then return ("%.1fM"):format(n / 1e6) end
	if n >= 1e3 then return ("%.1fK"):format(n / 1e3) end
	if n >= 100 then return ("%.0f"):format(n) end
	if n >= 10 then return ("%.1f"):format(n) end
	return ("%.2f"):format(n)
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

-- Как называть предмет игроку вслух. ЕДИНСТВЕННОЕ место в проекте, где
-- решается, произносить породу или нет.
--
-- Растение — по имени, семечко — НИКОГДА. Семечки друг от друга неотличимы,
-- пока не прорастут: узнать породу можно только посадив её. Открытая
-- коллекция этого не меняет — индекс про ПОРОДЫ, а не про экземпляры,
-- и найденное в поле семечко остаётся загадкой, сколько бы таких же
-- ни прошло через руки.
--
-- Собрано в одну функцию потому, что породу называли семь разных мест:
-- тост выкапывания, тост доставки, имя Tool в хотбаре, две подписи Items,
-- подпись над грядкой и тост посадки. Разъехаться им нельзя — достаточно
-- одного забытого места, и «???» на карточке становится украшением.
function Seeds.callIt(kind: string?, info): string
	if kind == "plant" then return info and info.label or "Plant" end
	return "Seed"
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

----------------------------------------------------------------
-- Шансы
----------------------------------------------------------------
-- Полосы размеров ПЕРЕКРЫВАЮТСЯ: слот 2 отдаёт и крошечная нора, и малая,
-- слот 6 — сразу три размера. Поэтому шанс вида это СУММА по всем размерам,
-- которые его дают, а не один множитель. Внутри полосы слоты равновероятны,
-- и делить надо на число заполненных слотов биома в этой полосе — у луга
-- пятый слот пуст, и без этого арифметика врёт.
function Seeds.sizeOdds(biome: number, slot: number): { { size: number, chance: number } }
	local rows = {}
	for i, spec in ipairs(Config.spotSizes) do
		local band = Seeds.bands[i]
		local pool = 0
		local inside = false
		for _, s in ipairs(slotsOf[biome] or {}) do
			if s >= band[1] and s <= band[2] then
				pool += 1
				if s == slot then inside = true end
			end
		end
		if inside and pool > 0 then
			table.insert(rows, {
				size = i,
				chance = (spec.weight / Config.spotTotalWeight) / pool,
			})
		end
	end
	return rows
end

-- Итоговый шанс вида, при желании с конкретной мутацией.
function Seeds.odds(biome: number, slot: number, mutation: string?): number
	local total = 0
	for _, row in ipairs(Seeds.sizeOdds(biome, slot)) do total += row.chance end
	if mutation then
		local m = Seeds.mutation(mutation)
		total *= (m and m.weight or 0) / Seeds.mutationTotal
	end
	return total
end

-- «1 из 4 200» читается человеком, «0.000238» — нет.
function Seeds.oddsText(chance: number): string
	if chance <= 0 then return "never" end
	local one = 1 / chance
	if one < 10 then return ("1 in %.1f"):format(one) end
	local s = ("%d"):format(math.floor(one + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return "1 in " .. (out:gsub("^,", ""))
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
