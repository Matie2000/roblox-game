--!nonstrict
-- Biome 10: SKY ISLANDS — последняя локация, после космоса (владелец
-- поменял порядок: сначала космос, потом небо) дорога выходит
-- на парящие острова над облаками (docs/sky-cosmos.md). Самый светлый
-- биом: белый, кремовый, лазурь, золото; свечение материалом — золото
-- и лазурь, лампа только у легендарки.
--
-- КАНДИДАТЫ, А НЕ НАБОР (сентябрь 2026). Владелец выбирает по одному
-- из каждой пары A/B — шестнадцать растений на восемь слотов, — поэтому
-- у каждого кандидата свой файл `Sky/<Ключ>.luau`, отдающий
-- { plant = function(m), seed = function(m) }, а этот модуль собирает
-- их в `plants`/`seeds` под ключами `<Ключ>` и `<Ключ>Seed`. `order`
-- ПУСТ НАМЕРЕННО и в реестр Plants/init.luau набор НЕ вписан: Config,
-- Seeds и индекс знают восемь локаций, и пока восьмёрка не выбрана,
-- в игру ничего не едет. Стенд (tools/build-showcase.lua) идёт по
-- `candidates`.
--
-- Кандидаты грузятся ПООДИНОЧКЕ через pcall: десять агентов правят
-- эти файлы параллельно, и один файл с ошибкой посреди правки не должен
-- ронять весь набор — без него стенд просто скажет, кого не собрать.

local Sky = { seeds = {}, plants = {} }

Sky.name = "Sky Islands"

-- slot — место в лестнице редкости, side — половина пары, key — ключ
-- строителя и имя файла, label — подпись на стенде и в игре.
local CANDIDATES = {
	{ slot = 1, side = "A", key = "CloudPuff",          label = "Cloud Puff",           rarity = "Common" },
	{ slot = 1, side = "B", key = "SkyDaisy",           label = "Sky Daisy",            rarity = "Common" },
	{ slot = 2, side = "A", key = "WindGrass",          label = "Wind Grass",           rarity = "Common" },
	{ slot = 2, side = "B", key = "DewBell",            label = "Dew Bell",             rarity = "Common" },
	{ slot = 3, side = "A", key = "FeatherFern",        label = "Feather Fern",         rarity = "Uncommon" },
	{ slot = 3, side = "B", key = "BalloonBerry",       label = "Balloon Berry",        rarity = "Uncommon" },
	{ slot = 4, side = "A", key = "KiteVine",           label = "Kite Vine",            rarity = "Uncommon" },
	{ slot = 4, side = "B", key = "RainbowTulip",       label = "Rainbow Tulip",        rarity = "Uncommon" },
	{ slot = 5, side = "A", key = "HaloTree",           label = "Halo Tree",            rarity = "Rare" },
	{ slot = 5, side = "B", key = "AngelLily",          label = "Angel Lily",           rarity = "Rare" },
	{ slot = 6, side = "A", key = "ThunderBlossom",     label = "Thunder Blossom",      rarity = "Rare" },
	{ slot = 6, side = "B", key = "StarfruitCloudTree", label = "Starfruit Cloud Tree", rarity = "Rare" },
	{ slot = 7, side = "A", key = "SunrisePalm",        label = "Sunrise Palm",         rarity = "Epic" },
	{ slot = 7, side = "B", key = "ZephyrWillow",       label = "Zephyr Willow",        rarity = "Epic" },
	{ slot = 8, side = "A", key = "TreeOfLife",         label = "Tree of Life",         rarity = "Legendary" },
	{ slot = 8, side = "B", key = "AuroraLotus",        label = "Aurora Lotus",         rarity = "Legendary" },
}
Sky.candidates = CANDIDATES

-- ВОСЬМЁРКА ВЫБРАНА (20 сентября 2026, владелец по стенду): самое
-- обычное — Dew Bell, потом Wind Grass; Balloon Berry, Kite Vine;
-- Halo Tree, Starfruit Cloud Tree; эпик — Zephyr Willow; легендарка —
-- Tree of Life. Cloud Puff, Sky Daisy, Feather Fern, Rainbow Tulip,
-- Angel Lily, Thunder Blossom, Sunrise Palm и Aurora Lotus остались
-- кандидатами: файлы и стенд живут, в игру не едут.
-- label — как на стенде («Tree of Life», не «Tree Of Life» из pretty()).
Sky.order = {
	{ slot = 1, seed = "DewBellSeed",            plant = "DewBell",            label = "Dew Bell" },
	{ slot = 2, seed = "WindGrassSeed",          plant = "WindGrass",          label = "Wind Grass" },
	{ slot = 3, seed = "BalloonBerrySeed",       plant = "BalloonBerry",       label = "Balloon Berry" },
	{ slot = 4, seed = "KiteVineSeed",           plant = "KiteVine",           label = "Kite Vine" },
	{ slot = 5, seed = "HaloTreeSeed",           plant = "HaloTree",           label = "Halo Tree" },
	{ slot = 6, seed = "StarfruitCloudTreeSeed", plant = "StarfruitCloudTree", label = "Starfruit Cloud Tree" },
	{ slot = 7, seed = "ZephyrWillowSeed",       plant = "ZephyrWillow",       label = "Zephyr Willow" },
	{ slot = 8, seed = "TreeOfLifeSeed",         plant = "TreeOfLife",         label = "Tree of Life" },
}

-- Грузятся ТОЛЬКО выбранные (те, что в `order`): файлы остальных восьми
-- кандидатов вынесены из игры в `tools/plant-candidates/Sky/` (20 сентября
-- 2026, перед публикацией: стенд снесён, а модули в ReplicatedStorage
-- ехали бы каждому игроку). Вернуть кандидата — положить файл обратно
-- и вписать в `order`.
local chosen = {}
for _, o in ipairs(Sky.order) do chosen[o.plant] = true end
for _, c in ipairs(CANDIDATES) do
	if chosen[c.key] then
		local file = script:FindFirstChild(c.key)
		local ok, mod = false, "no file " .. c.key
		if file then
			ok, mod = pcall(require, file)
		end
		if ok and type(mod) == "table" and mod.plant and mod.seed then
			Sky.plants[c.key] = mod.plant
			Sky.seeds[c.key .. "Seed"] = mod.seed
		else
			warn(("Sky candidate %s did not load: %s"):format(c.key, tostring(mod)))
		end
	end
end

return Sky
