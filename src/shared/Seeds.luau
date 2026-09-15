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
-- Размер норы и есть редкость: крошечная — Common (слоты 1–2), малая —
-- Uncommon (3–4), средняя — Rare (5–6), крупная — Epic (7), колоссальная —
-- Legendary (8). Полосы НЕ перекрываются: владелец задал одну лестницу
-- на редкость и на размер (62.4 / 25 / 10 / 2.5 / 0.1 %), и при
-- перекрытии она не сходилась бы. Прежние полосы 1–3 / 2–5 / 4–6 / 6–7
-- давали «мелкая нора изредка радует» — снято.
Seeds.bands = {
	[1] = { 1, 2 },   -- tiny     -> Common
	[2] = { 3, 4 },   -- small    -> Uncommon
	[3] = { 5, 6 },   -- medium   -> Rare
	[4] = { 7, 7 },   -- large    -> Epic
	[5] = { 8, 8 },   -- colossal -> Legendary
}

Seeds.rarity = {
	[1] = "Common", [2] = "Common", [3] = "Uncommon", [4] = "Uncommon",
	[5] = "Rare", [6] = "Rare", [7] = "Epic", [8] = "Legendary",
	[9] = "Secret", [10] = "Secret",
}

-- СЕКРЕТЫ — слоты 9 и 10, только из колоссальной норы и из легендарного
-- события; сначала были «в пять раз реже легендарок» (1/6), с 15 сентября
-- 2026 по слову владельца — «когда прокает легендарка, с шансом 10 %
-- секретка, с 90 % легендарка»: второй бросок внутри события. Где секрета
-- два (кристаллы, вулкан), эта доля делится 2:1 — второй слот реже
-- первого. На лугу и в пустыне секретов нет, там всегда легендарка.
Seeds.secretShare = 0.10
Seeds.secretWeights = { 2, 1 }

-- Мутация решается при раскладке норы и больше не меняется. Множитель
-- идёт на доход и на цену продажи.
-- Шесть мутаций, Shadow — самая редкая и самая дорогая (×35); Electrified
-- снята владельцем. Старые записи с «electrified» в профиле читаются
-- как None: неизвестный id падает на none.
--
-- Бросок двухступенчатый по слову владельца: «с шансом … семечко
-- мутировавшее, а дальше уже шансами — какая мутация». Веса записаны
-- одной таблицей, но читаются так: none = 90 %, остальные десять делятся
-- в прежних пропорциях (золото 51.5 % мутаций, алмаз 25.8, плазма 11.9,
-- расплав 6.0, радиация 2.8, тень 2.0). Было 25.2 %, потом 20 %; владелец
-- (сентябрь 2026): «шанс мутации уменьшаем с 20 до 10 процентов».
Seeds.mutations = {
	{ id = "none",        label = "None",        weight = 180210, mult = 1,  color = Color3.fromRGB(196, 202, 214) },
	{ id = "golden",      label = "Golden",      weight =  10300, mult = 2,  color = Color3.fromRGB(250, 190,  56) },
	{ id = "diamond",     label = "Diamond",     weight =   5160, mult = 4,  color = Color3.fromRGB( 96, 210, 250) },
	{ id = "plasma",      label = "Plasma",      weight =   2380, mult = 6,  color = Color3.fromRGB(226,  86, 226) },
	{ id = "molten",      label = "Molten",      weight =   1190, mult = 10, color = Color3.fromRGB(250, 104,  52) },
	{ id = "radioactive", label = "Radioactive", weight =    560, mult = 20, color = Color3.fromRGB(186, 246,  74) },
	-- тень 0.205 % → 0.10 % (15 сентября 2026, владелец: «Shadow 0.21, а
	-- радиоактивная 0.28 — пусть тень 0.1»); разница ушла в none
	{ id = "shadow",      label = "Shadow",      weight =    200, mult = 35, color = Color3.fromRGB( 92,  84, 132) },
}
Seeds.mutationTotal = 200000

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
-- СРОК РОСТА — ПО РЕДКОСТИ, а не формулой от биома и слота. Владелец
-- (сентябрь 2026): «чем реже семечко, тем дольше рост: секретка до двух
-- часов, легендарка до часа, эпик тридцать минут, и так далее до самого
-- плохого за минуту». У тира две границы в секундах: нижняя — луг и
-- первый слот тира, верхняя — вулкан и второй слот; между ними линейно,
-- глубина весит 70 %, слот внутри тира 30 %. Тиры из одного слота (Epic,
-- Legendary) стоят посередине по слоту. Secret — задел под секретки:
-- их семечек пока нет. Прежняя формула `40 + биом·18 + слот·22` давала
-- 80…360 секунд и не различала редкость почти никак.
Seeds.growTiers = {
	Common    = { 60, 120 },
	Uncommon  = { 180, 300 },
	Rare      = { 480, 900 },
	Epic      = { 1200, 1800 },
	Legendary = { 2400, 3600 },
	Secret    = { 5400, 7200 },
}

----------------------------------------------------------------
-- Доход: ГЕОМЕТРИЯ, а не степень от номера
----------------------------------------------------------------
-- ПРАВИЛО, ИЗ КОТОРОГО ВЫВЕДЕНО ВСЁ ОСТАЛЬНОЕ: коммон следующей локации
-- приносит на 15% больше, чем РЕДКОЕ (тир Rare, слот 6) предыдущей.
-- Отсюда шаг локации обязан быть чуть больше, чем пять шагов слота:
--
--     incomeBiome = 1.15 * incomeSlot^5,   1.38^5 = 5.00,   5.00*1.15 = 5.75
--
-- Прежняя формула `0.55 * биом^1.35 * слот^1.5` этого не давала и близко:
-- луговой подсолнух приносил 12.45/с, а кокос из тропиков — 1.40/с, то есть
-- ВДЕВЯТЕРО МЕНЬШЕ. К джунглям разрыв рос до девятнадцати раз. Игрок бежал
-- вдвое дальше, рисковал ношей вдвое дольше — и приносил домой добычу
-- заведомо хуже той, что копал на первой локации. Глубина карты не значила
-- ничего, значила только редкость внутри локации, и весь коридор из восьми
-- локаций работал как одна.
--
-- ПОЧЕМУ ИМЕННО RARE, А НЕ LEGENDARY. Порог можно было поставить и по слоту 8,
-- тогда порядок был бы строгим: любой вид новой локации дороже любого вида
-- старой. Отвергнуто намеренно — при таком пороге разброс внутри локации
-- сжимается до ×4.8, и колоссальная нора перестаёт быть событием. С порогом
-- по Rare слоты 7 и 8 старой локации остаются ВЫШЕ коммонов новой: удачная
-- легендарка кормит ещё целую локацию, и бежать за дальней норой есть зачем.
--
--     биом 2 коммон 3.17/с  >  биом 1 Rare 2.75/с        (+15%, правило)
--     биом 1 Epic 3.80/с и Legendary 5.24/с  >  биом 2 коммон  (запас сверху)
--
-- Разброс внутри локации ×9.53, шаг локации ×5.75, весь размах игры ×2 004 984:
-- от 0.55/с у луговой яблони до 1 102 741/с у сердца огня.
-- 0.55 → 1.65 (15 сентября 2026; владелец: «с начальных деревьев по 0.5–0.6
-- в секунду — очень мало, денег очень мало, сделаем просто больше»): весь
-- ряд ×3, цены лестниц не тронуты — экономика едет втрое быстрее целиком.
Seeds.incomeScale = 1.65   -- денег в секунду у самого первого вида
Seeds.incomeBiome = 5.75   -- во столько раз дороже каждая следующая локация
Seeds.incomeSlot = 1.38    -- и каждый следующий слот внутри локации

-- Сколько секунд дохода стоит собранное растение.
--
-- ГЛАВНЫЕ ДЕНЬГИ — САД, А НЕ ПРОДАЖА. При 1800 секундах беготня с продажей
-- давала вчетверо больше денег, чем весь огород, и половина названия игры
-- («Grow a Garden») оказывалась экономически декоративной: выращивать было
-- незачем, выгоднее копать и сдавать. Пять минут дохода переворачивают это
-- обратно — замерено прогоном по всем восьми локациям:
--
--     сад из 3 мест  — 53-67% дохода,   сад из 8 мест — 70-81%
--
-- Продажа при этом не становится подачкой: лишнее семечко всё равно стоит
-- пяти минут работы грядки, а девать его больше некуда — мест в саду восемь,
-- а находок за час два с половиной десятка. Продают, чтобы освободить место,
-- и это ровно та роль, которая ей отведена.
Seeds.sellSeconds = 300

Seeds.meadowGrowMult = 0.5   -- луг: срок роста вдвое короче

function Seeds.growSeconds(biome: number, slot: number): number
	local rarity = Seeds.rarity[slot] or "Common"
	local tier = Seeds.growTiers[rarity] or Seeds.growTiers.Common
	-- второй слот тира (2, 4, 6) — верх по слоту; одиночные тиры — середина
	local inTier = (slot == 7 or slot == 8) and 0.5 or ((slot % 2 == 0) and 1 or 0)
	local u = 0.7 * (math.clamp(biome, 1, 8) - 1) / 7 + 0.3 * inTier
	local seconds = tier[1] + (tier[2] - tier[1]) * u
	-- ЛУГ РАСТЁТ ВДВОЕ БЫСТРЕЕ (15 сентября 2026; владелец: «с первой
	-- локации семечки в два раза быстрее, чтобы игрок без растений долго
	-- не сидел — завлечение»): яблоня 60 → 30 с, подсолнух 40 → 20 мин.
	if biome == 1 then seconds *= Seeds.meadowGrowMult end
	return math.floor(seconds)
end

function Seeds.income(biome: number, slot: number): number
	return Seeds.incomeScale
		* (Seeds.incomeBiome ^ (biome - 1))
		* (Seeds.incomeSlot ^ (slot - 1))
end

-- Доход в секунду одной строкой. Разброс огромный: 0.55 у луговой яблони,
-- 206 у сердца огня, 10 307 у него же под электризацией. Три значащих цифры
-- на весь разброс, чтобы подпись не прыгала в ширину при каждом такте,
-- и чтобы у раннего сада не выходил честный ноль от округления.
function Seeds.rate(n: number): string
	if n >= 1e12 then return ("%.1fT"):format(n / 1e12) end
	if n >= 1e9 then return ("%.1fB"):format(n / 1e9) end
	if n >= 1e6 then return ("%.1fM"):format(n / 1e6) end
	if n >= 1e3 then return ("%.1fK"):format(n / 1e3) end
	if n >= 100 then return ("%.0f"):format(n) end
	if n >= 10 then return ("%.1f"):format(n) end
	return ("%.2f"):format(n)
end

----------------------------------------------------------------
-- Как писать числа на экране
----------------------------------------------------------------
-- Одно место на весь проект. До перестройки экономики форматтер с запятыми
-- был скопирован СЕМЬ РАЗ — в Daily, Board, Carry, Codes, Shops, Held
-- и Panels, — и это сходило с рук ровно пока деньги влезали в семь знаков.
-- Теперь полное прохождение стоит около тридцати миллиардов, а сердце огня
-- под электризацией продаётся за 16 с половиной миллиардов: «16,537,110,000»
-- это тринадцать знаков, и в ячейке склада шириной с ноготь TextScaled ужмёт
-- их до нечитаемой полоски.
--
-- ДЕНЬГИ ПИШУТСЯ КАК ОЧКИ: целиком с запятыми до миллиарда, дальше «1.23B»,
-- «4.5T». Раньше деньги резались с десяти тысяч («$2.45M»), а очки шли
-- целиком, и владелец попросил один формат на оба: «точно так же, как
-- скорость — миллионы оставь, а дальше B и T». Цена этого — «$12,345,678»
-- в ячейке склада ужимается TextScaled; терпимо, выше миллиарда режется.
function Seeds.cash(n: number): string
	return Seeds.count(math.floor(math.max(n or 0, 0)))
end

-- Целое с запятыми: очки скорости, счётчики, мелкие деньги.
-- Целиком с запятыми до миллиарда, дальше — «1.23B», «4.5T»: владелец
-- увидел на счётчике «150,429,805,000» и попросил резать с миллиарда.
-- Ниже миллиарда каждый разряд остаётся — это всё ещё счётчик рекорда.
-- ОДИН ЗНАК ПОСЛЕ ТОЧКИ (владелец, сентябрь 2026: «2.4B, 82.5B —
-- после точки одна цифра»); было два, а у живого счётчика четыре.
function Seeds.count(n: number): string
	n = n or 0
	local sign = n < 0 and "-" or ""
	local a = math.abs(n)
	if a >= 1e12 then
		return sign .. (("%.1fT"):format(a / 1e12):gsub("%.?0+T$", "T"))
	elseif a >= 1e9 then
		return sign .. (("%.1fB"):format(a / 1e9):gsub("%.?0+B$", "B"))
	end
	local s = ("%d"):format(math.floor(a))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return sign .. (out:gsub("^,", ""))
end

-- ЖИВОЙ СЧЁТЧИК: то же, что count, но без обрезки нулей — «2.0B», чтобы
-- строка не прыгала в ширину. Одно время здесь стояли четыре знака
-- («150.5523B»: на «150.55B» число на велосипеде менялось раз в двадцать
-- секунд, и владелец решил, что велосипед даёт меньше обещанного), но
-- потом владелец попросил одну цифру после точки на всех трёх счётчиках
-- слева снизу; прибавку с велосипеда показывает «+N / s» над головой.
function Seeds.countLive(n: number): string
	n = n or 0
	local sign = n < 0 and "-" or ""
	local a = math.abs(n)
	if a >= 1e12 then
		return sign .. ("%.1fT"):format(a / 1e12)
	elseif a >= 1e9 then
		return sign .. ("%.1fB"):format(a / 1e9)
	end
	return Seeds.count(n)
end

-- РАЗМЕР НОРЫ МНОЖИТ ДОХОД (15 сентября 2026; владелец: «в size слишком
-- маленький x — колоссальная ×15, крупная ×10 и так до самой мелкой»):
-- Config.sizeMult, та же лестница на доход в саду и цену продажи.
-- Размер едет в записи (`size`), поэтому четвёртый аргумент необязателен:
-- без него — как за крошечную.
function Seeds.sizeMult(size: number?): number
	return Config.sizeMult[math.clamp(size or 1, 1, #Config.sizeMult)] or 1
end

function Seeds.sellValue(biome: number, slot: number, mutation: string?, size: number?): number
	local m = Seeds.mutation(mutation)
	return math.max(1, math.floor(Seeds.income(biome, slot) * m.mult * Seeds.sizeMult(size) * Seeds.sellSeconds))
end

-- Полная карточка вида. Всё, что нужно и серверу, и интерфейсу.
function Seeds.info(biome: number, slot: number, mutation: string?, size: number?)
	local entry = bySlot[biome] and bySlot[biome][slot]
	if not entry then return nil end
	local m = Seeds.mutation(mutation)
	local k = Seeds.sizeMult(size)
	return {
		biome = biome,
		slot = slot,
		seed = entry.seed,
		plant = entry.plant,
		label = entry.label or pretty(entry.plant),
		secret = entry.secret == true,
		biomeName = Plants.biomes[biome].name,
		rarity = Seeds.rarity[slot],
		mutation = m.id,
		mutationLabel = m.label,
		mutationColor = m.color,
		grow = Seeds.growSeconds(biome, slot),
		size = size,
		sizeMult = k,
		income = Seeds.income(biome, slot) * m.mult * k,
		sell = Seeds.sellValue(biome, slot, m.id, size),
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
-- Секреты биома (слоты 9+), отсортированные
local function secretsOf(biome: number): { number }
	local out = {}
	for _, slot in ipairs(slotsOf[biome] or {}) do
		if slot >= 9 then table.insert(out, slot) end
	end
	return out
end

function Seeds.rollSlot(biome: number, sizeIndex: number, rng: Random): number
	local band = Seeds.bands[math.clamp(sizeIndex, 1, 5)]
	-- колоссальная нора: сначала бросок «секрет или легендарка»
	if sizeIndex >= 5 then
		local secrets = secretsOf(biome)
		if #secrets > 0 and rng:NextNumber() < Seeds.secretShare then
			local total = 0
			for i in ipairs(secrets) do total += Seeds.secretWeights[i] or 1 end
			local pick = rng:NextNumber() * total
			for i, slot in ipairs(secrets) do
				pick -= Seeds.secretWeights[i] or 1
				if pick <= 0 then return slot end
			end
			return secrets[#secrets]
		end
	end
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
	local secrets = secretsOf(biome)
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
		-- Колоссальная — событие, а не бросок: её вес ноль, а шанс
		-- на ОДНУ нору считается от шанса события, делённого на среднее
		-- число нор раскладки — так карточка честно пишет «1 из N».
		local per = spec.weight / Config.spotTotalWeight
		if spec.weight == 0 and Config.legendary then
			local avg = 0
			for _, z in ipairs(Config.zones) do avg += (z.spots[1] + z.spots[2]) / 2 end
			per = Config.legendary.chance / math.max(1, avg)
		end
		if inside and pool > 0 then
			-- из колоссальной легендарка выпадает, только если не выпал секрет
			if i == 5 and #secrets > 0 then per *= (1 - Seeds.secretShare) end
			table.insert(rows, { size = i, chance = per / pool })
		elseif i == 5 and slot >= 9 then
			local total, mine = 0, 0
			for k, s in ipairs(secrets) do
				local w = Seeds.secretWeights[k] or 1
				total += w
				if s == slot then mine = w end
			end
			if mine > 0 then
				table.insert(rows, { size = 5, chance = per * Seeds.secretShare * mine / total })
			end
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

-- Шанс РОВНО ТАКОГО экземпляра: вид, размер норы и мутация вместе. Для
-- карточки на складе (владелец: «чтобы процент рассчитывался вместе
-- с мутацией и с размером»). Размер, который этот слот не даёт (старые
-- записи), считается по всем размерам.
function Seeds.oddsExact(biome: number, slot: number, mutation: string?, size: number?): number
	local total, exact = 0, nil
	for _, row in ipairs(Seeds.sizeOdds(biome, slot)) do
		total += row.chance
		if row.size == size then exact = row.chance end
	end
	local chance = exact or total
	local m = Seeds.mutation(mutation)
	return chance * ((m and m.weight or 0) / Seeds.mutationTotal)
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
-- Начинка ЛЕГЕНДАРНОЙ норы события: секрет (по secretShare) или легендарка
-- (слот 8) — независимо от размера норы. Владелец, сентябрь 2026:
-- «легендарная семечка не должна спауниться колоссальной сразу, с таким же
-- шансом большой и небольшой» — размер норы у события теперь случайный,
-- а редкость семечка внутри держится этим броском, а не размером.
function Seeds.rollTop(biome: number, rng: Random): number
	local secrets = secretsOf(biome)
	if #secrets > 0 and rng:NextNumber() < Seeds.secretShare then
		local total = 0
		for i in ipairs(secrets) do total += Seeds.secretWeights[i] or 1 end
		local pick = rng:NextNumber() * total
		for i, slot in ipairs(secrets) do
			pick -= Seeds.secretWeights[i] or 1
			if pick <= 0 then return slot end
		end
		return secrets[#secrets]
	end
	local best = 1
	for _, slot in ipairs(slotsOf[biome] or {}) do
		if slot <= 8 then best = math.max(best, slot) end
	end
	return best
end

-- Шансы LUCKY SEED (то же, что бросает rollTop) для локации: список
-- { slot, rarity, share } — легендарка и каждый секрет отдельно. Это
-- то, что по правилам Roblox о платных случайных предметах должно стоять
-- на карточке ДО покупки; считается здесь, чтобы карточка и бросок
-- никогда не разошлись.
function Seeds.luckyOdds(biome: number): { { slot: number, rarity: string, share: number } }
	local secrets = secretsOf(biome)
	local top = 1
	for _, slot in ipairs(slotsOf[biome] or {}) do
		if slot <= 8 then top = math.max(top, slot) end
	end
	local list = { { slot = top, rarity = Seeds.rarity[top] or "Legendary", share = 1 } }
	if #secrets == 0 then return list end
	list[1].share = 1 - Seeds.secretShare
	local total = 0
	for i in ipairs(secrets) do total += Seeds.secretWeights[i] or 1 end
	for i, slot in ipairs(secrets) do
		table.insert(list, { slot = slot, rarity = Seeds.rarity[slot] or "Secret", share = Seeds.secretShare * (Seeds.secretWeights[i] or 1) / total })
	end
	return list
end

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
