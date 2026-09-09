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
Config.carryMargin = 15       -- секунд запаса в первой локации
Config.carryMarginDrop = 1.0  -- на столько меньше с каждой следующей
Config.carryMarginMin = 6

-- Zones -----------------------------------------------------------------
-- Z bounds match the corridor as it is built in the place. Spot counts climb
-- with depth: the first three zones stay sparse so the early run is short.
-- style — ключ венца из BurrowStyles. Базовая форма норы везде одна,
-- меняется только обод и то, что насыпано вокруг.
Config.zones = {
	{ id = 1, theme = "meadow",   z0 = 510,  z1 = 760,  spots = { 5, 7 },  style = "meadow_mole" },
	{ id = 2, theme = "tropics",  z0 = 760,  z1 = 1041, spots = { 5, 7 },  style = "tropics_woven" },
	{ id = 3, theme = "jungle",   z0 = 1041, z1 = 1360, spots = { 5, 7 },  style = "jungle_slab" },
	{ id = 4, theme = "ocean",    z0 = 1360, z1 = 1723, spots = { 8, 10 }, style = "ocean_coral" },
	{ id = 5, theme = "sakura",   z0 = 1723, z1 = 2129, spots = { 8, 10 }, style = "sakura_tsukubai" },
	{ id = 6, theme = "mushroom", z0 = 2129, z1 = 2591, spots = { 8, 10 }, style = "mushroom_ring" },
	{ id = 7, theme = "crystal",  z0 = 2591, z1 = 3116, spots = { 8, 10 }, style = "crystal_geode" },
	{ id = 8, theme = "volcano",  z0 = 3116, z1 = 3704, spots = { 8, 10 }, style = "volcano_columns" },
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
Config.spotSizes = {
	{ d = 3.9,  r = 1.43,  weight = 78899, label = "tiny",     pct = "78.899%" },
	{ d = 6.0,  r = 2.18,  weight = 20000, label = "small",    pct = "20%" },
	{ d = 12.0, r = 4.35,  weight = 1000,  label = "medium",   pct = "1%" },
	{ d = 24.0, r = 8.70,  weight = 100,   label = "large",    pct = "0.1%" },
	{ d = 45.0, r = 16.35, weight = 1,     label = "colossal", pct = "0.001%" },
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
