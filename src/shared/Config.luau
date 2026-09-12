--!strict
-- Every tunable number in the game lives here. Nothing else hardcodes a
-- duration, a chance or a size: balancing means editing this file only.

local Config = {}

-- Zone cycle ------------------------------------------------------------
-- A zone refills on a fixed cycle. The HUD timer reads the same number, so
-- every client shows the same countdown without a single network message.
Config.zoneCycle = 300
Config.zoneCloseSeconds = 5

-- Порог базы: всё, что ближе этого Z, уже дом. Пересёк его с семечком
-- в руках — оно спасено и само уходит в инвентарь.
Config.threshold = 510

-- Сколько времени даётся на дорогу с семечком в руках.
--
-- Дорога считается от дальнего края локации до порога на базовой скорости:
-- лунка может лечь где угодно, и мерить надо худший случай. Сверху кладётся
-- запас, и вот он тает с глубиной — на лугу пятнадцать секунд, на вулкане
-- восемь. Именно поэтому за скорость платят: чем глубже, тем меньше права
-- на заминку.
-- Запас времени на дорогу домой. Раньше он был плоским — пятнадцать секунд
-- на лугу, шесть на вулкане, — а дорога считалась по той же базовой скорости,
-- с какой игрок и бежит. Из-за этого запас всюду равнялся ровно margin:
-- 91% на лугу против 3% на вулкане, обрыв вместо кривой, и любая купленная
-- скорость превращалась в чистый излишек.
--
-- Теперь у каждой локации своя ОПОРНАЯ скорость (`ref` в Config.zones):
-- та, на которой её проходят с одинаковым запасом. Пришёл медленнее —
-- честно не доносишь; быстрее — можешь рискнуть биомом глубже.
--
-- Опорные скорости — прежняя лестница 16…54, поднятая в 1.375 раза вместе
-- с базой (22 вместо 16): 22 / 25 / 29 / 34.5 / 41 / 49.5 / 60.5 / 74.
-- Луг обязан идти на базе — новичок должен доносить с первой попытки.
--
-- Запас ужат: было 20% и 8 секунд, стало 15% и 4. На старой базе 16 это
-- давало лугу 52%; на новой дорога луга — 17 секунд, и те же плоские
-- восемь дали бы 67% — семечко доносилось бы задом наперёд, а глубже
-- океана разница между локациями сводилась к одному проценту. Теперь
-- на лугу 37% (мелкое семечко, с тормозом ноши), дальше запас тает к 21%
-- на вулкане: заминка глубже океана стоит семечка, а каждая купленная
-- скорость возвращает запас — это и есть «с прокачкой всё легче».
Config.carrySlack = 1.15      -- пятнадцать процентов сверх дороги на опорной
Config.carryFlat = 4          -- и четыре секунды на подход к норе

-- Оборона огорода ---------------------------------------------------------
-- Лазеры на калитке ДЕРЖАТСЯ, а не стоят вечно. Кнопка в глубине огорода
-- включает их на `seconds`; когда срок вышел, калитка открыта, и закрыть её
-- можно только вернувшись домой и встав на кнопку снова. Это и есть риск:
-- пока ты в коридоре дольше срока, дом открыт.
--
-- Исключение одно, и оно записано в тике Defense: если срок вышел, пока
-- владелец НЕСЁТ семечко из коридора, калитка остаётся закрытой до доставки.
-- Иначе забег в вулкан — двести секунд в одну сторону — гарантированно
-- оставлял бы дом нараспашку, и глубокие локации стали бы наказанием.
--
-- 90 секунд — это луговой круг с запасом и половина океанского. Джунгли
-- и глубже уже не влезают: там надо выбирать, бежать или охранять,
-- или звать в сад друга. Число одно, крутить здесь.
Config.lock = {
	seconds = 90,      -- сколько держатся лазеры после нажатия
	joinGrace = 90,    -- с таким же запасом игрок входит в игру
	padRadius = 9.0,   -- радиус круга кнопки в глубине огорода
}

-- Ежедневные награды ----------------------------------------------------
-- Плоская таблица «день 1 = $500» ломается с двух концов: новичку с садом
-- в 5 $/с это подарок на полдня, старожилу с 1400 $/с — три секунды дохода.
-- Поэтому награда ВЫВОДИТСЯ от самого игрока, как и вся остальная
-- арифметика проекта: деньги считаются от дохода его сада, очки и семечко —
-- от самого глубокого биома, из которого он УЖЕ доносил добычу.
--
-- ПРАВИЛО, КОТОРОЕ НЕЛЬЗЯ НАРУШАТЬ: вся неделя наград стоит меньше ЧАСА
-- беготни на любой глубине. Проверка (беготня считается по ~15 доставок
-- в час — намеренно скупо, на опорной скорости луга их 75):
--   луг      2 520 000 очков за неделю против 2 700 000 за час = 56 минут
--   джунгли  51 699 220 против 55 392 021                      = 56 минут
--   вулкан   767 181 294 против 821 979 958                    = 56 минут
-- Число одно и то же на всех восьми биомах, потому что и награда, и беготня
-- масштабируются одним deliverPoints. Если правка ладдера поднимает его
-- выше шестидесяти минут — правка неверна.
--
-- pol — плоский пол в деньгах, sec — сколько секунд дохода сада. Берётся
-- большее из двух: пол обслуживает того, у кого сада ещё нет, и молча
-- уходит со сцены при доходе выше 25 $/с.
Config.daily = {
	money = {
		[1] = { pol = 1500, sec = 60 },
		[2] = { pol = 2500, sec = 90 },
		[4] = { pol = 3000, sec = 150 },
		[7] = { pol = 5000, sec = 300 },
	},
	-- множитель к очкам за одну МЕЛКУЮ доставку из своего глубочайшего биома
	points = { [3] = 4, [6] = 10 },
	-- полоса размера норы: 3 — средняя (слоты 4-6), 5 — колоссальная (слот 8)
	seed = { [5] = 3, [7] = 5 },
}
-- Семечко — главный приз, и это не вкусовщина: семечки НЕ ПРОДАЮТСЯ нигде,
-- их единственный источник — нора. Значит это единственная награда, которую
-- нельзя купить. Биом при этом берётся из пройденного игроком: подарок
-- никогда не перепрыгивает локацию, пропускается только ЛОТЕРЕЯ РАЗМЕРА —
-- колоссальная нора выпадает раз на сто тысяч.

-- Zones -----------------------------------------------------------------
-- Z bounds match the corridor as it is built in the place. Spot counts climb
-- with depth: the first three zones stay sparse so the early run is short.
-- style — ключ венца из BurrowStyles. Базовая форма норы везде одна,
-- меняется только обод и то, что насыпано вокруг.
-- КОРИДОР РАСТЯНУТ ВТОРОЙ РАЗ, теперь в 1.5 от порога: 510 + (z − 510)·1.5.
-- Первый раз был 1.25, итого от исходной длины ×1.875. Дорога за семечком
-- должна быть длинной — это единственное, что делает скорость воротами
-- и оправдывает цену велосипеда. Границы ниже — результат ремапа, не круглые
-- и не должны ими быть: они обязаны совпадать с геометрией стен в месте.
Config.zones = {
	{ id = 1, theme = "meadow",   z0 = 510,    z1 = 885,    spots = { 5, 7 },  ref = 22,   style = "meadow_mole" },
	{ id = 2, theme = "tropics",  z0 = 885,    z1 = 1306.5, spots = { 5, 7 },  ref = 25,   style = "tropics_woven" },
	{ id = 3, theme = "jungle",   z0 = 1306.5, z1 = 1785,   spots = { 5, 7 },  ref = 29,   style = "jungle_slab" },
	{ id = 4, theme = "ocean",    z0 = 1785,   z1 = 2329.5, spots = { 8, 10 }, ref = 34.5, style = "ocean_coral" },
	{ id = 5, theme = "sakura",   z0 = 2329.5, z1 = 2938.5, spots = { 8, 10 }, ref = 41,   style = "sakura_tsukubai" },
	{ id = 6, theme = "mushroom", z0 = 2938.5, z1 = 3631.5, spots = { 8, 10 }, ref = 49.5, style = "mushroom_ring" },
	{ id = 7, theme = "crystal",  z0 = 3631.5, z1 = 4419,   spots = { 8, 10 }, ref = 60.5, style = "crystal_geode" },
	{ id = 8, theme = "volcano",  z0 = 4419,   z1 = 5301,   spots = { 8, 10 }, ref = 74,   style = "volcano_columns" },
}

-- Burrow sizes ----------------------------------------------------------
-- The size of the crack tells you how big the seed under it is. The mutation
-- stays hidden until you dig it out, so size is the only thing worth running
-- across the map for.
-- Sizes are given as the outer diameter in studs, measured against the
-- character: a Roblox body is about 4 wide. The smallest burrow is about a
-- body wide, and from there each step roughly doubles.
-- Half a body is the floor: below that the burrow stops reading as a hole
-- you can dig and turns into a pebble you run past without seeing.
-- The builder works in radius, so r is just d divided by the 2.7 the model
-- spreads to.
--
-- Weights are out of a hundred thousand so the rarest tier can sit at a
-- thousandth of a percent without rounding away.
-- carry — габарит семечка В РУКАХ по наибольшей стороне. Размер норы обязан
-- быть виден на самом семечке: иначе бежать через полкарты за колоссальной
-- лункой незачем, добыча выглядит так же, как из мелкой. Растёт не как
-- диаметр норы (там разброс в двенадцать раз), а мягко: семь студов — это
-- уже выше персонажа, дальше ноша закрывает обзор и не пролезает в дверь.
Config.spotSizes = {
	{ d = 3.9,  r = 1.43,  carry = 2.4, weight = 78899, label = "tiny",     pct = "78.899%" },
	{ d = 6.0,  r = 2.18,  carry = 3.2, weight = 20000, label = "small",    pct = "20%" },
	{ d = 12.0, r = 4.35,  carry = 4.2, weight = 1000,  label = "medium",   pct = "1%" },
	{ d = 24.0, r = 8.70,  carry = 5.4, weight = 100,   label = "large",    pct = "0.1%" },
	{ d = 45.0, r = 16.35, carry = 7.0, weight = 1,     label = "colossal", pct = "0.001%" },
}
Config.spotTotalWeight = 100000

-- Scatter ---------------------------------------------------------------
-- Gap is measured between the rims, so two big burrows still stand well
-- apart. Thirty was too greedy for the meadow: the narrow early zones could
-- not fit their quota and came out short.
Config.scatter = {
	wallMargin = 18,       -- keep clear of the corridor walls
	edgeMargin = 24,       -- and of the zone seams
	minGap = 22,           -- between two burrow rims
	tries = 140,           -- attempts before giving up on one spot
}

Config.themeSoil = {
	meadow   = { Color3.fromRGB( 66,  46,  34), Color3.fromRGB( 46,  32,  24) },
	tropics  = { Color3.fromRGB(122,  98,  66), Color3.fromRGB( 92,  72,  48) },
	jungle   = { Color3.fromRGB( 54,  42,  30), Color3.fromRGB( 36,  28,  20) },
	ocean    = { Color3.fromRGB( 96,  92,  76), Color3.fromRGB( 68,  66,  56) },
	sakura   = { Color3.fromRGB( 88,  74,  70), Color3.fromRGB( 62,  50,  48) },
	mushroom = { Color3.fromRGB( 62,  48,  62), Color3.fromRGB( 42,  32,  44) },
	crystal  = { Color3.fromRGB( 74,  72,  88), Color3.fromRGB( 52,  50,  64) },
	volcano  = { Color3.fromRGB( 48,  40,  40), Color3.fromRGB( 30,  24,  24) },
}

-- Helpers ---------------------------------------------------------------

function Config.zoneById(id: number)
	for _, z in ipairs(Config.zones) do
		if z.id == id then return z end
	end
	return nil
end

-- Rolls one burrow size against the table above.
-- Бросок размера. Отдаёт всю запись вместе с её номером: по номеру
-- решается, какой редкости семечко лежит в норе, поэтому одного радиуса мало.
function Config.rollSpot(rng: Random)
	local roll = rng:NextNumber(0, Config.spotTotalWeight)
	local acc = 0
	for i, s in ipairs(Config.spotSizes) do
		acc += s.weight
		if roll <= acc then return s, i end
	end
	return Config.spotSizes[1], 1
end

function Config.rollSize(rng: Random): number
	local s = Config.rollSpot(rng)
	return s.r
end

return Config
