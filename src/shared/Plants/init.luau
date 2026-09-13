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
}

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
	-- Pin the pivot to world axes. A model with no PrimaryPart takes an
	-- automatic pivot, and Roblox orients it however it likes — the heart
	-- of fire came out with its pivot tilted to one of its orrery rings, and
	-- GetBoundingBox, which follows the pivot's orientation, reported a box
	-- twice the model's size. Everything that seats a plant (the testbed,
	-- the garden, the thumbnail) reads that box, so it has to be axis-aligned.
	model.WorldPivot = CFrame.new()
	return model
end

return Plants
