--!nonstrict
-- Registry of biome plant sets. Each biome module exposes:
--   .name    display name
--   .order   { { slot, seed, plant }, ... }, left to right by rarity
--   .seeds   builder functions keyed by name
--   .plants  builder functions keyed by name
--
-- Biomes get visibly richer as the number rises: more parts, bolder colour,
-- translucency and glow reserved for the later ones. A player walking the map
-- should be able to tell how deep they are from the plants alone.

local Common = require(script.Common)

local Plants = {}

Plants.Common = Common
Plants.seat = Common.seat

Plants.biomes = {
	[1] = require(script.Meadow),
	[2] = require(script.Tropics),
	[3] = require(script.Jungle),
	[4] = require(script.Ocean),
	[5] = require(script.Sakura),
	[6] = require(script.Mushroom),
	[7] = require(script.Crystal),
	[8] = require(script.Volcano),
	-- ЛОКАЦИИ 9 И 10 (20 сентября 2026): космос, потом небесные острова —
	-- порядок владельца. Наборы — из кандидатов стенда (Cosmos/init,
	-- Sky/init: `order` — выбранная восьмёрка, остальные файлы остаются
	-- кандидатами и в игру не едут).
	[9] = require(script.Cosmos),
	[10] = require(script.Sky),
}

-- СЕКРЕТЫ — слоты 9 и 10 своего биома (сентябрь 2026, владелец: «добавь
-- секретки, в пять раз реже легендарок»). Растение строит Secrets,
-- семечко у каждого СВОЁ, тематическое — SecretSeeds по id (22 сентября
-- 2026; владелец: «секретки с яиц вылупляются — такое себе, сделай для
-- каждого тематичное семечко»); нет своего — прежнее яйцо с трещинами
-- в цвет локации (Secrets.seed). Вписываются в тот же order, что
-- и обычные виды: Seeds считает доход и срок от номера слота, индекс
-- и рюкзак ничего про секреты не знают.
local Secrets = require(script.Secrets)
local SecretSeeds = require(script.SecretSeeds)
Plants.Secrets = Secrets
for biome, list in pairs(Secrets.list) do
	local set = Plants.biomes[biome]
	if set then
		for i, entry in ipairs(list) do
			local seedName = "Secret" .. entry.id
			set.plants[entry.id] = entry.build
			local own = SecretSeeds[entry.id]
			set.seeds[seedName] = own or function(m) Secrets.seed(m, biome, i) end
			table.insert(set.order, { slot = 8 + i, seed = seedName, plant = entry.id, label = entry.name, secret = true })
		end
	end
end

-- Секреты космоса и неба лежат своими модулями (CosmosSecrets, SkySecrets:
-- по четыре кандидата и одно яйцо на локацию, `seed(m, index)`); в игру
-- идут ДВА из четырёх — выбор владельца 20 сентября 2026: космос — UFO
-- Garden (слот 9), Wormhole (10, реже); небо — Castle in the Clouds (9),
-- Sky Whale (10, реже). Остальные два кандидата каждой локации остаются
-- на стенде. Порядок в `chosen` = порядок слотов (второй реже, 2:1).
local EXTRA_SECRETS = {
	{ biome = 9,  module = script.CosmosSecrets, chosen = { "UFOGarden", "Wormhole" } },
	{ biome = 10, module = script.SkySecrets,    chosen = { "CastleInTheClouds", "SkyWhale" } },
}
for _, x in ipairs(EXTRA_SECRETS) do
	local set = Plants.biomes[x.biome]
	local mod = require(x.module)
	local byId = {}
	for _, entry in ipairs(mod.list) do byId[entry.id] = entry end
	for i, id in ipairs(x.chosen) do
		local entry = byId[id]
		if entry then
			local seedName = "Secret" .. entry.id
			set.plants[entry.id] = entry.build
			local own = SecretSeeds[entry.id]
			set.seeds[seedName] = own or function(m) mod.seed(m, i) end
			table.insert(set.order, { slot = 8 + i, seed = seedName, plant = entry.id, label = entry.name, secret = true })
		else
			warn(("secret %s not in list of biome %d"):format(id, x.biome))
		end
	end
end

-- МУЛЬТЯШНАЯ ОТДЕЛКА (22 сентября 2026; владелец: «поменять текстуру, чтобы
-- была как у карты, но деталей оставить — не делать их намного меньше»):
-- модели остаются прежними, детализированными, а материал у КАЖДОЙ детали
-- становится SmoothPlastic, как на карте (docs/cartoon-style.md); Grass,
-- Fabric, Pebble, Slate, Sand, Metal, Glass — фактуры Roblox, которые рядом
-- с плоским цветом карты читались «другой игрой». Неон остаётся неоном
-- (свечение по лестнице биомов), прозрачность и цвет не трогаются,
-- отражение снимается (SmoothPlastic с отражением ловит небо). Одно место
-- на все 126 моделей, секреты и кандидатов: всё идёт через Plants.build.
function Plants.finish(model: Instance)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			if d.Material ~= Enum.Material.Neon then
				d.Material = Enum.Material.SmoothPlastic
			end
			d.Reflectance = 0
		end
	end
end

-- kind is "seeds" or "plants"
function Plants.build(biome: number, kind: string, name: string)
	local set = Plants.biomes[biome]
	if not set then
		return nil, string.format("no biome %s", tostring(biome))
	end
	local fn = set[kind] and set[kind][name]
	if not fn then
		return nil, string.format("no builder for biome %d %s.%s", biome, tostring(kind), tostring(name))
	end
	local model = Instance.new("Model")
	model.Name = (kind == "seeds" and "Seed_" or "Plant_") .. name
	local ok, err = pcall(fn, model)
	if not ok then
		model:Destroy()
		return nil, err
	end
	Plants.finish(model)
	-- Pin the pivot: world axes, centre of the axis-aligned box. A model with
	-- no PrimaryPart takes an automatic pivot, and Roblox orients it however
	-- it likes — the heart of fire came out with its pivot tilted to one of
	-- its orrery rings, and GetBoundingBox, which follows the pivot's
	-- orientation, reported a box twice the model's size; the lotus took the
	-- tilt of a lily pad and PivotTo in the garden stood the whole pond on
	-- its edge. Everything that seats a plant (the testbed, the garden, the
	-- thumbnail, the hands) reads that box or moves the pivot, so the pivot
	-- has to be upright AND sit where the garden expects it: at the centre
	-- of the box, so that PivotTo(soil + height/2) lands the model on the
	-- soil and ScaleTo grows it about its own middle.
	model.WorldPivot = CFrame.new()
	local box, boxSize = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(box.Position)
	-- На сколько модель тонет в землю при посадке: от низа коробки до
	-- отметки земли, которую записала насыпь (Common.mound, GroundY).
	-- Без насыпи — ноль, сажают по низу коробки, как раньше.
	local ground = model:GetAttribute("GroundY")
	local bottom = box.Position.Y - boxSize.Y / 2
	model:SetAttribute("Sink", ground and math.max(0, ground - bottom) or 0)
	return model
end

return Plants
