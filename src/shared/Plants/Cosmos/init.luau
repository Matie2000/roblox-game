--!nonstrict
-- Biome 9: COSMOS — за вулканом дорога уходит в звёздное ничто
-- (docs/sky-cosmos.md; владелец поменял порядок: сначала космос,
-- потом небесные острова). Тёмно-синий, фиолет, бирюза,
-- маджента, звёздно-белый; свечение материалом везде, лампы —
-- у легендарки и у секретов.
--
-- КАНДИДАТЫ, А НЕ НАБОР — то же устройство, что у Sky/init.luau:
-- по файлу `Cosmos/<Ключ>.luau` на кандидата ({ plant, seed }),
-- `plants`/`seeds` под ключами `<Ключ>` и `<Ключ>Seed`; `order` —
-- выбранная восьмёрка (ниже), в реестр Plants/init.luau вписан биомом 9. Кандидаты грузятся поодиночке через
-- pcall: один сломанный файл посреди правки не роняет остальные.

local Cosmos = { seeds = {}, plants = {} }

Cosmos.name = "Cosmos"

local CANDIDATES = {
	{ slot = 1, side = "A", key = "MoonMoss",           label = "Moon Moss",           rarity = "Common" },
	{ slot = 1, side = "B", key = "StarSprout",         label = "Star Sprout",         rarity = "Common" },
	{ slot = 2, side = "A", key = "CometGrass",         label = "Comet Grass",         rarity = "Common" },
	{ slot = 2, side = "B", key = "MeteorBulb",         label = "Meteor Bulb",         rarity = "Common" },
	{ slot = 3, side = "A", key = "NebulaBush",         label = "Nebula Bush",         rarity = "Uncommon" },
	{ slot = 3, side = "B", key = "SatelliteFlower",    label = "Satellite Flower",    rarity = "Uncommon" },
	{ slot = 4, side = "A", key = "CraterCactus",       label = "Crater Cactus",       rarity = "Uncommon" },
	{ slot = 4, side = "B", key = "RocketReed",         label = "Rocket Reed",         rarity = "Uncommon" },
	{ slot = 5, side = "A", key = "RingedPlanetTree",   label = "Ringed Planet Tree",  rarity = "Rare" },
	{ slot = 5, side = "B", key = "BlackHolePoppy",     label = "Black Hole Poppy",    rarity = "Rare" },
	{ slot = 6, side = "A", key = "SolarFlareVine",     label = "Solar Flare Vine",    rarity = "Rare" },
	{ slot = 6, side = "B", key = "AsteroidBloom",      label = "Asteroid Bloom",      rarity = "Rare" },
	{ slot = 7, side = "A", key = "GalaxyWillow",       label = "Galaxy Willow",       rarity = "Epic" },
	{ slot = 7, side = "B", key = "SupernovaSunflower", label = "Supernova Sunflower", rarity = "Epic" },
	{ slot = 8, side = "A", key = "CosmicTree",         label = "Cosmic Tree",         rarity = "Legendary" },
	{ slot = 8, side = "B", key = "PulsarHeart",        label = "Pulsar Heart",        rarity = "Legendary" },
}
Cosmos.candidates = CANDIDATES

-- Пусто, пока владелец не выбрал восьмёрку (см. Sky/init.luau).
-- ВОСЬМЁРКА ВЫБРАНА (20 сентября 2026, владелец по стенду): Star Sprout,
-- Comet Grass; Nebula Bush, Crater Cactus; Asteroid Bloom и Black Hole
-- Poppy — владелец поменял их редкости местами (мак реже астероида);
-- эпик — Galaxy Willow; легендарка — Cosmic Tree. Moon Moss, Meteor Bulb,
-- Satellite Flower, Rocket Reed, Ringed Planet Tree, Solar Flare Vine,
-- Supernova Sunflower и Pulsar Heart остались кандидатами на стенде.
Cosmos.order = {
	{ slot = 1, seed = "StarSproutSeed",    plant = "StarSprout",    label = "Star Sprout" },
	{ slot = 2, seed = "CometGrassSeed",    plant = "CometGrass",    label = "Comet Grass" },
	{ slot = 3, seed = "NebulaBushSeed",    plant = "NebulaBush",    label = "Nebula Bush" },
	{ slot = 4, seed = "CraterCactusSeed",  plant = "CraterCactus",  label = "Crater Cactus" },
	{ slot = 5, seed = "AsteroidBloomSeed", plant = "AsteroidBloom", label = "Asteroid Bloom" },
	{ slot = 6, seed = "BlackHolePoppySeed",plant = "BlackHolePoppy",label = "Black Hole Poppy" },
	{ slot = 7, seed = "GalaxyWillowSeed",  plant = "GalaxyWillow",  label = "Galaxy Willow" },
	{ slot = 8, seed = "CosmicTreeSeed",    plant = "CosmicTree",    label = "Cosmic Tree" },
}

-- Грузятся ТОЛЬКО выбранные (те, что в `order`): файлы остальных восьми
-- кандидатов вынесены из игры в `tools/plant-candidates/Cosmos/` (20 сентября
-- 2026, перед публикацией: стенд снесён, а модули в ReplicatedStorage
-- ехали бы каждому игроку). Вернуть кандидата — положить файл обратно
-- и вписать в `order`.
local chosen = {}
for _, o in ipairs(Cosmos.order) do chosen[o.plant] = true end
for _, c in ipairs(CANDIDATES) do
	if chosen[c.key] then
		local file = script:FindFirstChild(c.key)
		local ok, mod = false, "no file " .. c.key
		if file then
			ok, mod = pcall(require, file)
		end
		if ok and type(mod) == "table" and mod.plant and mod.seed then
			Cosmos.plants[c.key] = mod.plant
			Cosmos.seeds[c.key .. "Seed"] = mod.seed
		else
			warn(("Cosmos candidate %s did not load: %s"):format(c.key, tostring(mod)))
		end
	end
end

return Cosmos
