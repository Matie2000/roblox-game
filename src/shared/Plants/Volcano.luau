--!nonstrict
-- Biome 8: the volcano. Signature move is crust — a glowing core wrapped in
-- dark stone plates with lit seams showing between them. Everything here runs
-- hot: embers rise off every plant, and the last two carry real light.
-- This is the end of the ladder, so it gets the highest part counts, the most
-- materials, and the strongest glow in the game.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, glow, canopy, petals, stem = Common.husk, Common.glow, Common.canopy, Common.petals, Common.stem
local C = Common.C
local tube, arc, blade, leaflets, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.leaflets, Common.mound, Common.foliage
local vein, ring, speck, many, wedge = Common.vein, Common.ring, Common.speck, Common.many, Common.wedge
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, GLASS, NEON, SLATE, METAL, PEBBLE = Common.GRASS, Common.WOOD, Common.GLASS, Common.NEON, Common.SLATE, Common.METAL, Common.PEBBLE

local Volcano = { seeds = {}, plants = {} }
Volcano.name = "Volcano"

Volcano.order = {
	{ slot = 1, seed = "EmberSeed",   plant = "EmberShrub" },
	{ slot = 2, seed = "AshSeed",     plant = "AshPalm" },
	{ slot = 3, seed = "BasaltSeed",  plant = "BasaltColumn" },
	{ slot = 4, seed = "CinderSeed",  plant = "CinderFlower" },
	{ slot = 5, seed = "SulfurSeed",  plant = "SulfurBloom" },
	{ slot = 6, seed = "MagmaSeed",   plant = "MagmaVine" },
	{ slot = 7, seed = "PhoenixSeed", plant = "PhoenixTree" },
	{ slot = 8, seed = "CoreSeed",    plant = "HeartOfFire" },
}

local STONE, STONE_D, STONE_L = C(58, 52, 56), C(38, 34, 38), C(84, 76, 82)
local LAVA, LAVA_H, LAVA_C = C(255, 122, 40), C(255, 214, 120), C(198, 62, 30)
local ASH_L, ASH_M = C(186, 180, 178), C(132, 126, 126)
local OUT = C(96, 40, 26) -- a coal that has gone out: still red, no longer lit

-- Scorched ground: black crust with lava showing through the cracks.
local function crustFloor(m, rx, seed, hot)
	mound(m, rx, STONE_D, STONE, SLATE)
	local r = Random.new(seed)
	for _ = 1, many(16, 6) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.2, rx * 0.95)
		local s = r:NextNumber(4, 10)
		part(m, BALL, Vector3.new(s, s * 0.55, s * 0.85),
			CFrame.new(math.cos(a) * d, rx * 0.32, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			(r:NextNumber() > 0.5) and STONE or STONE_D, SLATE)
	end
	-- A second, finer tier of rubble. Crust breaks down into grit before it
	-- reaches the lava, and one single size of chunk reads as moulded scenery.
	for _ = 1, many(12, 4) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.25, rx * 1.0)
		local s = r:NextNumber(1.6, 3.6)
		part(m, BALL, Vector3.new(s, s * 0.6, s * 0.8),
			CFrame.new(math.cos(a) * d, rx * 0.36, math.sin(a) * d)
				* CFrame.Angles(r:NextNumber(-0.3, 0.3), r:NextNumber(0, 3), r:NextNumber(-0.3, 0.3)),
			(r:NextNumber() > 0.4) and STONE_L or STONE, PEBBLE)
	end
	-- lava runs in a crack that wanders, not in a painted stripe
	for _ = 1, many(hot or 6, 3) do
		local a = r:NextNumber(0, math.pi * 2)
		local pts = {}
		for i = 0, 4 do
			local tt = i / 4
			pts[i + 1] = Vector3.new(math.cos(a + tt * 1.1) * rx * (0.12 + tt * 0.8), rx * 0.46,
				math.sin(a + tt * 1.1) * rx * (0.12 + tt * 0.8))
		end
		for i = 1, 4 do
			local seg = part(m, BALL, Vector3.new(r:NextNumber(2.0, 3.4), 1.2, (pts[i + 1] - pts[i]).Magnitude + 1.6),
				CFrame.lookAt(pts[i]:Lerp(pts[i + 1], 0.5), pts[i + 1]), (i % 2 == 0) and LAVA or LAVA_H, NEON)
			seg.Transparency = 0.12
		end
		-- hairlines forking off the main crack: a crack that never branches
		-- reads as a drawn line
		for i = 1, many(2, 1) do
			local at = pts[i + 1]
			local off = Vector3.new(r:NextNumber(-1, 1), 0, r:NextNumber(-1, 1)).Unit * rx * r:NextNumber(0.12, 0.26)
			local v = vein(m, at, at + off, 1.1, LAVA_C, NEON)
			if v then v.Transparency = 0.3 end
		end
	end
	-- pools where the crack widens, with crust floating on them as dark scum
	for _ = 1, many(3, 1) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.3, rx * 0.8)
		local s = r:NextNumber(4.5, 8)
		local pool = part(m, BALL, Vector3.new(s, 1.0, s * 0.8),
			CFrame.new(math.cos(a) * d, rx * 0.44, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0), LAVA_H, NEON)
		pool.Transparency = 0.1
		part(m, BALL, Vector3.new(s * 0.5, 0.9, s * 0.4),
			CFrame.new(math.cos(a) * d + 1.2, rx * 0.48, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0), STONE_D, SLATE)
	end
	-- clinker thrown out around the rim, and ash still hanging over it
	ring(m, Vector3.new(0, rx * 0.30, 0), rx * 0.88, many(14, 5), rx * 0.13,
		{ STONE, STONE_D, STONE_L }, seed + 41, PEBBLE, rx * 0.06, 0.66)
	speck(m, Vector3.new(0, rx * 0.62, 0), rx * 0.9, rx * 0.22, many(8, 3), 1.2,
		{ ASH_L, ASH_M }, seed + 43, SLATE)
end

-- A molten body wrapped in stone plates, seams left glowing between them.
local function crust(m, cx, cy, cz, rx, ry, rz, plates, seed, core, plateA, plateB)
	local c = part(m, BALL, Vector3.new(rx * 2, ry * 2, rz * 2), CFrame.new(cx, cy, cz), core or LAVA, NEON)
	c.Transparency = 0.1
	local r = Random.new(seed)
	for i = 1, many(plates, 6) do
		local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(-1, 1))
		local ce = math.cos(e)
		local pos = Vector3.new(cx + math.cos(a) * ce * rx * 0.94, cy + math.sin(e) * ry * 0.94, cz + math.sin(a) * ce * rz * 0.94)
		local sz = r:NextNumber(0.42, 0.72)
		part(m, BALL, Vector3.new(rx * sz, ry * sz * 0.7, rz * sz),
			CFrame.new(pos) * CFrame.Angles(e, -a, 0), (i % 3 == 0) and (plateB or STONE_D) or (plateA or STONE), SLATE)
	end
	return c
end

-- Lava running down a surface and dripping off it.
local function drip(m, from, to, dia, seed)
	local pts = { from }
	local r = Random.new(seed)
	for i = 1, 4 do
		local tt = i / 4
		pts[i + 1] = from:Lerp(to, tt) + Vector3.new(r:NextNumber(-1.4, 1.4), 0, r:NextNumber(-1.4, 1.4))
	end
	tube(m, pts, dia, dia * 0.55, LAVA, LAVA_H, NEON)
	-- a lip to pour over: nothing in this project comes out of thin air
	part(m, BALL, Vector3.new(dia * 2.3, dia * 0.9, dia * 1.8),
		CFrame.new(from + Vector3.new(0, dia * 0.35, 0)), STONE_D, SLATE)
	local bead = part(m, BALL, Vector3.new(dia * 0.9, dia * 1.5, dia * 0.9), CFrame.new(to), LAVA_H, NEON)
	bead.Transparency = 0.08
	-- splash where it lands, cooling to clinker one ring further out
	ring(m, to, dia * 1.5, many(5, 3), dia * 0.55, { LAVA, LAVA_H, LAVA_C }, seed + 5, NEON, dia * 0.2, 0.55)
	ring(m, to, dia * 2.5, many(4, 2), dia * 0.5, { STONE_D, STONE }, seed + 6, PEBBLE, 0, 0.5)
end

-- Embers lifting off a plant. Small, hot, never many enough to fog the model.
local function embers(m, rx, y0, y1, count, seed, colA, colB)
	local r = Random.new(seed)
	for i = 1, many(count, 5) do
		local d = r:NextNumber(1.0, 2.4)
		local p = part(m, BALL, Vector3.new(d, d * 1.5, d),
			CFrame.new(r:NextNumber(-rx, rx), r:NextNumber(y0, y1), r:NextNumber(-rx, rx))
			* CFrame.Angles(r:NextNumber(-0.4, 0.4), r:NextNumber(0, 3), r:NextNumber(-0.4, 0.4)),
			(i % 2 == 0) and (colA or LAVA_H) or (colB or LAVA), NEON)
		p.Transparency = 0.28 + (i % 4) * 0.09
	end
end

----------------------------------------------------------------
-- Seeds. Each one is a coal that has not gone out.
----------------------------------------------------------------

local function coalSeed(m, coreCol, plateA, plateB, seed, sparks)
	crust(m, 0, 6.8, 0, 6.2, 6.8, 6.2, 16, seed, coreCol, plateA, plateB)
	husk(m, 6.8, 5.4, 5.4, 5.4, 6, 2.4, function(t, l)
		if t > 0.72 then return plateB or STONE_D end
		return (l > 0.3) and (plateA or STONE) or (plateB or STONE_D)
	end, seed + 3)
	-- a few cubes of the seam left uncovered: the pixel language keeps its
	-- stepped edge, it just gets one hot accent
	local r = Random.new(seed + 9)
	for _ = 1, many(4, 2) do
		local a = r:NextNumber(0, math.pi * 2)
		local lit = part(m, BLOCK, Vector3.new(2.0, 1.6, 2.0),
			CFrame.new(math.cos(a) * 5.6, 4.4 + r:NextNumber(0, 5), math.sin(a) * 5.6) * CFrame.Angles(0, -a, 0),
			coreCol or LAVA, NEON)
		lit.Transparency = 0.18
	end
	if sparks then embers(m, 5.4, 13, 22, sparks, seed + 5) end
end

function Volcano.seeds.EmberSeed(m)
	coalSeed(m, LAVA, STONE, STONE_D, 8101, 5)
end

function Volcano.seeds.AshSeed(m)
	-- gone grey on the outside, still warm underneath
	local ASH, ASH_D = C(150, 142, 140), C(104, 98, 100)
	coalSeed(m, C(224, 108, 56), ASH, ASH_D, 8201)
	local r = Random.new(8202)
	for i = 1, many(12, 5) do
		local p = part(m, BALL, Vector3.new(r:NextNumber(1.4, 2.6), r:NextNumber(1.4, 2.6), r:NextNumber(1.4, 2.6)),
			CFrame.new(r:NextNumber(-5, 5), 13 + i * 1.2, r:NextNumber(-5, 5)), C(178, 172, 170), SLATE)
		p.Transparency = 0.3 + i * 0.04
	end
end

function Volcano.seeds.BasaltSeed(m)
	-- basalt cracks into hexagons; the seed already shows the pattern
	local A, B = C(48, 46, 54), C(70, 66, 78)
	local core = part(m, BALL, Vector3.new(9, 10, 9), CFrame.new(0, 6.0, 0), LAVA_C, NEON)
	core.Transparency = 0.2
	for row = 0, 3 do
		local y = 2.6 + row * 3.0
		local rad = 6.6 * math.sqrt(math.max(0.08, 1 - ((y - 6.4) / 6.4) ^ 2))
		local n = many(math.max(5, math.floor(rad * 1.5)), 5)
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + row * 0.4
			part(m, BLOCK, Vector3.new(3.2, 3.0, 2.4), CFrame.new(math.cos(a) * rad, y, math.sin(a) * rad)
				* CFrame.Angles(0, -a, 0), ((k + row) % 2 == 0) and A or B, SLATE)
		end
	end
	part(m, BLOCK, Vector3.new(7.4, 2.2, 6.4), CFrame.new(0, 14.0, 0) * CFrame.Angles(0, 0.5, 0), A, SLATE)
	part(m, BLOCK, Vector3.new(6.0, 1.8, 5.2), CFrame.new(0, 15.4, 0) * CFrame.Angles(0, 1.1, 0), B, SLATE)
end

function Volcano.seeds.CinderSeed(m)
	-- petals of cooled slag already curling off it
	local A, B = C(96, 44, 44), C(62, 30, 34)
	coalSeed(m, C(255, 148, 68), A, B, 8401, 4)
	local n = many(6, 4)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		local p = part(m, BALL, Vector3.new(6.4, 1.6, 3.4), CFrame.new(math.cos(a) * 4.4, 11.4, math.sin(a) * 4.4)
			* CFrame.Angles(0, -a, math.rad(38)), (k % 2 == 0) and A or B, SLATE)
		local lit = part(m, BALL, Vector3.new(4.6, 0.8, 2.2), p.CFrame * CFrame.new(-0.6, -0.8, 0), LAVA, NEON)
		lit.Transparency = 0.28
	end
end

function Volcano.seeds.SulfurSeed(m)
	-- sulphur yellow, crusted, with a sour green core
	local A, B, CORE = C(226, 200, 68), C(168, 142, 40), C(178, 236, 96)
	crust(m, 0, 6.6, 0, 6.0, 6.6, 6.0, 18, 8501, CORE, A, B)
	husk(m, 6.6, 5.2, 5.2, 5.2, 6, 2.4, function(t, l)
		if t > 0.7 then return C(244, 226, 128) end
		return (l > 0.3) and A or B
	end, 8502)
	-- crystalline sulphur needles on the crown
	local r = Random.new(8503)
	for _ = 1, many(9, 4) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(0.1, 1.2)
		local d = 5.0
		local from = Vector3.new(math.cos(a) * math.cos(e) * d, 6.6 + math.sin(e) * d, math.sin(a) * math.cos(e) * d)
		limb(m, from, from * 1.5 + Vector3.new(0, 1.6, 0), r:NextNumber(1.0, 1.8), C(244, 226, 128), GLASS)
	end
end

function Volcano.seeds.MagmaSeed(m)
	-- barely holding together: more lava than stone
	local core = crust(m, 0, 7.0, 0, 6.4, 7.0, 6.4, 9, 8601, LAVA_H, STONE, STONE_D)
	core.Transparency = 0.05
	local r = Random.new(8602)
	for _ = 1, many(7, 3) do
		local a = r:NextNumber(0, math.pi * 2)
		-- lava running down the outside
		local from = Vector3.new(math.cos(a) * 5.0, 12.4, math.sin(a) * 5.0)
		limb(m, from, Vector3.new(math.cos(a) * 6.6, r:NextNumber(1.4, 4.4), math.sin(a) * 6.6), r:NextNumber(1.6, 2.6), LAVA, NEON)
	end
	part(m, BALL, Vector3.new(15, 3.0, 15), CFrame.new(0, 1.4, 0), LAVA_C, NEON)
	embers(m, 6.0, 14, 26, 8, 8603)
end

function Volcano.seeds.PhoenixSeed(m)
	-- an egg in a nest of embers; gold plates over white heat
	local GOLD, GOLD_D, WHITE = C(238, 176, 72), C(176, 118, 38), C(255, 238, 190)
	local core = part(m, BALL, Vector3.new(11, 15, 11), CFrame.new(0, 8.4, 0), WHITE, NEON)
	core.Transparency = 0.14
	local r = Random.new(8701)
	for i = 1, many(22, 9) do
		local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(-0.9, 1))
		local ce = math.cos(e)
		part(m, BALL, Vector3.new(4.2, 2.4, 4.2),
			CFrame.new(math.cos(a) * ce * 5.2, 8.4 + math.sin(e) * 7.2, math.sin(a) * ce * 5.2) * CFrame.Angles(e, -a, 0),
			(i % 3 == 0) and GOLD_D or GOLD, METAL)
	end
	-- the nest
	local n = many(14, 8)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		limb(m, Vector3.new(math.cos(a) * 8.4, 1.2, math.sin(a) * 8.4),
			Vector3.new(math.cos(a + 1.1) * 8.4, 3.4, math.sin(a + 1.1) * 8.4), 1.6, (k % 2 == 0) and C(88, 62, 44) or C(58, 40, 30), WOOD)
	end
	embers(m, 6.4, 16, 28, 10, 8702, C(255, 226, 150), LAVA_H)
end

function Volcano.seeds.CoreSeed(m)
	-- rarest in the game: a piece of the mountain's heart, and it burns
	local PLATE, PLATE_D = C(42, 36, 44), C(24, 20, 26)
	local WHITE, HOT = C(255, 244, 214), C(255, 158, 60)
	local core = part(m, BALL, Vector3.new(12, 14, 12), CFrame.new(0, 7.6, 0), WHITE, NEON)
	core.Transparency = 0.06
	glow(core, HOT, 26, 1.8)
	-- floating plates held apart by the heat, seams wide open
	local r = Random.new(8801)
	for i = 1, many(20, 8) do
		local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(-1, 1))
		local ce = math.cos(e)
		local d = r:NextNumber(6.6, 8.0)
		part(m, BLOCK, Vector3.new(r:NextNumber(3.4, 5.4), r:NextNumber(1.4, 2.4), r:NextNumber(3.4, 5.4)),
			CFrame.new(math.cos(a) * ce * d, 7.6 + math.sin(e) * d * 1.05, math.sin(a) * ce * d)
			* CFrame.Angles(e, -a, r:NextNumber(-0.4, 0.4)), (i % 3 == 0) and PLATE_D or PLATE, SLATE)
	end
	local ring1 = part(m, CYL, Vector3.new(1.4, 21, 21), CFrame.new(0, 7.6, 0) * CFrame.Angles(0, 0, math.rad(90)), HOT, NEON)
	ring1.Transparency = 0.5
	embers(m, 8.0, 16, 32, 14, 8802, WHITE, HOT)
end

----------------------------------------------------------------
-- Plants
----------------------------------------------------------------

function Volcano.plants.EmberShrub(m)
	local WOODC, WOODC_D = C(52, 42, 40), C(34, 28, 28)
	local SCALE, SCALE_D = C(58, 44, 40), C(38, 30, 28)
	crustFloor(m, 15, 8110, 7)
	-- a low charred bush; the fruit is what still glows
	local r = Random.new(8111)
	for b = 0, 6 do
		local a = (b / 7) * math.pi * 2
		local base = Vector3.new(math.cos(a) * 3, 3.4, math.sin(a) * 3)
		local top = base + Vector3.new(math.cos(a) * 8, r:NextNumber(14, 22), math.sin(a) * 8)
		limb(m, base, top, 3.0, (b % 2 == 0) and WOODC or WOODC_D, WOOD)
		-- the char has split along the branch and the wood still glows in it
		local across = Vector3.new(math.cos(a + 1.57), 0, math.sin(a + 1.57)) * 1.3
		for g = 1, many(2, 1) do
			local v = vein(m, base:Lerp(top, 0.14 + g * 0.22) + across, base:Lerp(top, 0.40 + g * 0.24) + across,
				1.1, (g % 2 == 0) and LAVA_C or OUT, NEON)
			if v then v.Transparency = 0.26 end
		end
		part(m, BALL, Vector3.new(4.8, 3.8, 4.4), CFrame.new(base:Lerp(top, 0.34)) * CFrame.Angles(0, a, 0), C(46, 38, 36), SLATE)
		for tw = 0, 3 do
			local ta = a + (tw - 1.5) * 0.6
			local tip = top + Vector3.new(math.cos(ta) * 7, r:NextNumber(4, 9), math.sin(ta) * 7)
			limb(m, top, tip, 1.7, C(44, 36, 34), WOOD)
			local f = part(m, BALL, Vector3.new(5.4, 5.4, 5.4), CFrame.new(tip), LAVA, NEON)
			f.Transparency = 0.16
			-- three plates over the fruit, and the seam left between them: the
			-- biome's whole idea is a lit core showing through broken stone
			part(m, BALL, Vector3.new(3.4, 3.0, 3.4), CFrame.new(tip + Vector3.new(0, 1.4, 0)), STONE, SLATE)
			part(m, BALL, Vector3.new(2.6, 2.4, 2.6), CFrame.new(tip + Vector3.new(1.2, -0.6, 1.0)), STONE_D, SLATE)
			part(m, BALL, Vector3.new(2.8, 2.2, 2.4), CFrame.new(tip + Vector3.new(-1.3, 0.4, -0.9)) * CFrame.Angles(0, ta, 0), STONE, SLATE)
			local seam = vein(m, tip + Vector3.new(-1.9, 1.9, 0.5), tip + Vector3.new(1.9, 0.5, 1.6), 0.9, LAVA_H, NEON)
			if seam then seam.Transparency = 0.1 end
			-- charred leaf scales down the twig
			for lf = 1, many(2, 1) do
				local la = ta + (lf - 1.5) * 1.1
				local at = top:Lerp(tip, 0.36 + lf * 0.2)
				part(m, BALL, Vector3.new(2.2, 0.8, 4.4),
					CFrame.new(at + Vector3.new(math.cos(la) * 2.2, -0.6, math.sin(la) * 2.2)) * CFrame.Angles(0, -la, math.rad(24)),
					(lf % 2 == 0) and SCALE or SCALE_D, SLATE)
			end
			-- every other twig carries a bud that has not lit yet: one age of
			-- fruit on a bush reads as a prop
			if tw % 2 == 0 then
				part(m, BALL, Vector3.new(2.8, 3.4, 2.8), CFrame.new(top:Lerp(tip, 0.62) + Vector3.new(0, -1.4, 0)), C(72, 36, 30), SLATE)
			end
		end
	end
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.4
		drip(m, Vector3.new(math.cos(a) * 9, 20, math.sin(a) * 9), Vector3.new(math.cos(a) * 11, 5, math.sin(a) * 11), 2.2, 8113 + k)
	end
	-- coals the bush has already dropped, and sparks going the other way
	ring(m, Vector3.new(0, 4.6, 0), 12, many(11, 4), 2.6, { LAVA_C, STONE_D, OUT }, 8114, PEBBLE, 0.8, 0.6)
	speck(m, Vector3.new(0, 26, 0), 15, 10, many(12, 4), 1.0, { LAVA_H, LAVA }, 8115, NEON)
	embers(m, 16, 10, 42, 20, 8112)
end

function Volcano.plants.AshPalm(m)
	local BARK, BARK_D = C(112, 106, 104), C(72, 68, 70)
	local FROND, FROND_D = C(158, 150, 148), C(112, 106, 106)
	local SCAR = C(132, 126, 124)
	crustFloor(m, 15, 8210, 5)
	-- a grey palm with ash-caked fronds, and lava running the trunk
	local h = 58
	local spine = {}
	for seg = 0, 9 do
		local t = seg / 9
		spine[seg + 1] = Vector3.new(math.sin(t * 1.6) * 5, 3 + t * h, math.sin(t * 1.1) * 3)
	end
	tube(m, spine, 10.4, 5.4, BARK, BARK_D, SLATE)
	local r = Random.new(8211)

	-- The trunk's centre and half-width at a fractional height. Everything that
	-- sits on the bark is placed through this, so nothing sinks into the trunk
	-- where it narrows or floats off it where it swells.
	local function trunkAt(fi)
		local i = math.clamp(fi, 1, 10)
		local lo = math.floor(i)
		local hi = math.min(10, lo + 1)
		return spine[lo]:Lerp(spine[hi], i - lo), (10.4 + (5.4 - 10.4) * ((i - 1) / 9)) * 0.5
	end
	local function onTrunk(fi, a)
		local base, w = trunkAt(fi)
		return base + Vector3.new(math.cos(a) * w, 0, math.sin(a) * w)
	end

	-- THE LAVA IS A NETWORK, NOT A STRIPE. One straight slab up the trunk read
	-- as paint. Now a main vein spirals with the trunk and its width breathes
	-- along the run; short forks peel off it downhill and end in pools, and the
	-- lowest pools spill over and drip to the ground.
	local main = {}
	for i = 1, 10 do
		main[i] = onTrunk(i, i * 0.86 + math.sin(i * 1.7) * 0.26)
	end
	for i = 1, 9 do
		local wid = 3.4 - i * 0.14 + math.sin(i * 2.3) * 1.0
		local seg = part(m, BALL, Vector3.new(wid, 1.9, (main[i + 1] - main[i]).Magnitude + 1.6),
			CFrame.lookAt(main[i]:Lerp(main[i + 1], 0.5), main[i + 1]), (i % 2 == 0) and LAVA_C or LAVA, NEON)
		seg.Transparency = 0.2
		local core = part(m, BALL, Vector3.new(wid * 0.4, 1.5, seg.Size.Z * 0.88), seg.CFrame, LAVA_H, NEON)
		core.Transparency = 0.04
	end
	local pools = {}
	for k = 1, many(5, 2) do
		local i0 = 2 + k
		local dir = (k % 2 == 0) and 1 or -1
		local prev = main[i0]
		for s = 1, many(3, 2) do
			local nxt = onTrunk(i0 - s * 0.42, i0 * 0.86 + dir * s * 0.44)
			local seg = part(m, BALL, Vector3.new(2.4 - s * 0.4, 1.3, (nxt - prev).Magnitude + 1.1),
				CFrame.lookAt(prev:Lerp(nxt, 0.5), nxt), LAVA, NEON)
			seg.Transparency = 0.26
			prev = nxt
		end
		local pool = part(m, BALL, Vector3.new(6.6, 2.2, 4.6),
			CFrame.new(prev) * CFrame.Angles(0, r:NextNumber(0, 3), 0), LAVA_H, NEON)
		pool.Transparency = 0.08
		pools[#pools + 1] = prev
	end
	for k = 1, math.min(2, #pools) do
		local at = pools[k]
		drip(m, at + Vector3.new(0, -1.0, 0), Vector3.new(at.X * 1.35, 5, at.Z * 1.35), 1.9, 8215 + k)
	end
	-- crust plates lapping over the vein: bare lava on bare bark shows the core
	-- without the broken stone that makes it this biome
	for i = 1, many(12, 5) do
		local fi = 1 + (i / 12) * 8.6
		local a = fi * 0.86 + ((i % 2 == 0) and 1.6 or -1.6) + r:NextNumber(-0.4, 0.4)
		part(m, BALL, Vector3.new(r:NextNumber(3.6, 6.2), r:NextNumber(1.5, 2.6), r:NextNumber(3.6, 6.2)),
			CFrame.new(onTrunk(fi, a)) * CFrame.Angles(0, -a, r:NextNumber(-0.2, 0.2)),
			(i % 3 == 0) and STONE_D or BARK_D, SLATE)
	end
	-- palm fibre, running a little around the trunk the way real fibre does
	for i = 1, many(14, 5) do
		local fi = 1 + r:NextNumber(0, 8.2)
		local a = r:NextNumber(0, math.pi * 2)
		vein(m, onTrunk(fi, a), onTrunk(fi + 0.7, a + 0.6), r:NextNumber(0.7, 1.5), (i % 2 == 0) and SCAR or BARK_D, SLATE)
	end
	-- the ringed leaf scars this palm is known for
	local scars = many(9, 5)
	for i = 1, scars do
		local fi = 1 + (i - 1) / math.max(1, scars - 1) * 8.4
		local at, w = trunkAt(fi)
		part(m, BALL, Vector3.new(w * 2 + 1.7, 1.5, w * 2 + 1.7), CFrame.new(at), SCAR, SLATE)
	end

	local crown = spine[10]
	part(m, BALL, Vector3.new(13, 9, 13), CFrame.new(crown), BARK_D, SLATE)
	part(m, BALL, Vector3.new(9.6, 7.4, 9.6), CFrame.new(crown + Vector3.new(0, 3.2, 0)), BARK, SLATE)
	-- the boot: stubs of last season's fronds still clasping the crown
	ring(m, crown + Vector3.new(0, -2.6, 0), 7.2, many(9, 5), 4.4, { BARK_D, BARK, SCAR }, 8214, SLATE, 2.2, 0.7)

	for f = 0, 7 do
		local yaw = (f / 8) * math.pi * 2
		local pts = arc(crown, yaw, 32, 11, 26, 8, (f % 2 == 0) and 0.4 or -0.4)
		tube(m, pts, 2.8, 0.9, BARK, BARK_D, SLATE)
		leaflets(m, pts, yaw, 12, FROND, FROND_D, SLATE)
		-- a second, shorter rank tight to the rachis: one rank on its own
		-- leaves a palm reading as a feather duster
		for i = 1, many(6, 2) do
			local at = pts[math.min(#pts, i + 1)]
			for s = -1, 1, 2 do
				local sweep = yaw + s * 0.74
				local d = Vector3.new(math.cos(sweep), -0.24 - i * 0.05, math.sin(sweep)).Unit
				local ll = 10.5 - i * 0.7
				part(m, BALL, Vector3.new(2.8, 0.9, ll), CFrame.lookAt(at + d * (ll * 0.5), at + d * ll),
					(i % 2 == 0) and FROND_D or FROND, SLATE)
			end
		end
		-- ash caked along the rib, heaviest where the frond flattens out
		for i = 1, many(4, 2) do
			local at = pts[math.min(#pts, i * 2 + 1)]
			part(m, BALL, Vector3.new(3.0, 1.2, 3.6), CFrame.new(at + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, -yaw, 0), ASH_L, SLATE)
		end
	end

	-- the spear: next season's frond, still rolled shut
	local spear = { crown, crown + Vector3.new(1.0, 9, 0.6), crown + Vector3.new(1.8, 17, 1.2), crown + Vector3.new(2.2, 23, 1.6) }
	tube(m, spear, 3.4, 0.9, FROND_D, BARK_D, SLATE)
	for i = 1, many(4, 2) do
		local at = spear[2]:Lerp(spear[4], i / 5)
		part(m, BALL, Vector3.new(2.4, 3.0, 2.0), CFrame.new(at) * CFrame.Angles(0, i * 1.2, 0), (i % 2 == 0) and FROND or FROND_D, SLATE)
	end

	-- clusters of hot seed hanging under the crown, clear of the fronds
	for c = 1, many(3, 2) do
		local a = (c / 3) * math.pi * 2 + 0.4
		local hang = crown + Vector3.new(math.cos(a) * 9, -6, math.sin(a) * 9)
		limb(m, crown + Vector3.new(math.cos(a) * 3, -1, math.sin(a) * 3), hang, 1.6, BARK_D, WOOD)
		for k = 1, many(6, 3) do
			local ka = a + k * 1.9
			local at = hang + Vector3.new(math.cos(ka) * 2.4, -k * 1.5, math.sin(ka) * 2.4)
			local d = part(m, BALL, Vector3.new(3.0, 3.6, 3.0), CFrame.new(at),
				(k % 3 == 0) and STONE_D or LAVA_C, (k % 3 == 0) and SLATE or NEON)
			if k % 3 ~= 0 then d.Transparency = 0.16 end
		end
	end

	-- what the palm has already shed, and the ash it is still shedding
	ring(m, Vector3.new(0, 4.4, 0), 13, many(9, 4), 3.4, { ASH_M, BARK_D, SCAR }, 8216, PEBBLE, 0.8, 0.5)
	for i = 1, many(16, 6) do
		local p = part(m, BALL, Vector3.new(r:NextNumber(1.6, 3.0), r:NextNumber(1.6, 3.0), r:NextNumber(1.6, 3.0)),
			CFrame.new(r:NextNumber(-24, 24), r:NextNumber(10, 56), r:NextNumber(-24, 24)), ASH_L, SLATE)
		p.Transparency = 0.4 + (i % 4) * 0.08
	end
	speck(m, Vector3.new(0, 40, 0), 20, 16, many(12, 4), 1.1, { ASH_L, LAVA_H }, 8218, SLATE)
end

function Volcano.plants.BasaltColumn(m)
	local A, B, D = C(56, 52, 62), C(76, 70, 84), C(36, 32, 40)
	local STAIN, STAIN_D = C(196, 184, 132), C(150, 140, 104)
	crustFloor(m, 17, 8310, 8)
	-- Hexagonal basalt columns of stepped height, lava in the joints. Columnar
	-- jointing is a legitimate exception to the smooth language, the same way a
	-- crystal's facets are: rounded off, this is a heap of pebbles.
	local cols = { { 0, 0, 64, 8.4 }, { -16, 9, 48, 7.2 }, { 15, -10, 54, 7.6 }, { 8, 16, 36, 6.0 },
		{ -13, -14, 40, 6.4 }, { 20, 7, 28, 5.2 }, { -21, -3, 24, 4.8 }, { 6, -20, 20, 4.4 },
		{ -7, 21, 17, 4.0 }, { 23, -14, 14, 3.6 }, { -24, 12, 12, 3.4 } }
	for ci, cl in ipairs(cols) do
		local x, z, h, rad = cl[1], cl[2], cl[3], cl[4]
		local segs = math.floor(h / 8)
		for s = 0, segs - 1 do
			local y = 3 + s * (h / segs)
			for k = 0, 2 do
				part(m, BLOCK, Vector3.new(rad * 2, h / segs - 0.7, rad * 1.16),
					CFrame.new(x, y + h / segs * 0.5, z) * CFrame.Angles(0, (k / 3) * math.pi + ci * 0.35, 0),
					((s + ci) % 2 == 0) and A or B, SLATE)
			end
			local joint = part(m, CYL, Vector3.new(0.8, rad * 2.1, rad * 2.1), CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90)), LAVA_C, NEON)
			joint.Transparency = 0.5
			-- a cold lip riding the hot joint, so the seam has an edge to it
			part(m, CYL, Vector3.new(0.6, rad * 2.24, rad * 2.24), CFrame.new(x, y + 1.0, z) * CFrame.Angles(0, 0, math.rad(90)), D, SLATE)
		end
		-- flutes down the faces: a bare prism reads as a moulded toy
		for g = 1, many(3, 2) do
			local ga = (g / 3) * math.pi * 2 + ci * 0.35 + 0.5
			part(m, BLOCK, Vector3.new(rad * 0.34, h - 5, rad * 0.34),
				CFrame.new(x + math.cos(ga) * rad, 3 + (h - 5) * 0.5, z + math.sin(ga) * rad) * CFrame.Angles(0, -ga, 0), D, SLATE)
		end
		local rr = Random.new(8320 + ci)
		-- sulphur staining where steam has come up the joints
		for g = 1, many(4, 2) do
			local ga = rr:NextNumber(0, math.pi * 2)
			part(m, BALL, Vector3.new(rad * 0.9, 1.0, rad * 0.7),
				CFrame.new(x + math.cos(ga) * rad * 1.02, 3 + rr:NextNumber(2, math.max(3, h - 3)), z + math.sin(ga) * rad * 1.02)
					* CFrame.Angles(0, -ga, rr:NextNumber(-0.3, 0.3)), (g % 2 == 0) and STAIN or STAIN_D, SLATE)
		end
		-- broken cap, with the crack across it still lit
		for k = 0, 2 do
			part(m, BLOCK, Vector3.new(rad * 1.7, 2.6, rad * 1.0),
				CFrame.new(x + (ci % 2) * 1.2, 3 + h + 1.3, z) * CFrame.Angles(0, (k / 3) * math.pi + ci * 0.35, math.rad(6)), D, SLATE)
		end
		local capSeam = part(m, BALL, Vector3.new(rad * 1.5, 0.7, rad * 0.4),
			CFrame.new(x, 3 + h + 2.6, z) * CFrame.Angles(0, ci * 0.9, 0), LAVA_C, NEON)
		capSeam.Transparency = 0.4
		for _ = 1, many(8, 3) do
			local ra, rd = rr:NextNumber(0, math.pi * 2), rr:NextNumber(rad * 0.9, rad * 2.0)
			local s = rr:NextNumber(4, 8)
			part(m, BALL, Vector3.new(s, s * 0.6, s * 0.9),
				CFrame.new(x + math.cos(ra) * rd, 5, z + math.sin(ra) * rd) * CFrame.Angles(0, rr:NextNumber(0, 3), 0),
				(rr:NextNumber() > 0.5) and D or A, SLATE)
		end
		-- chips, and shards that came off the column and stayed leaning on it
		for _ = 1, many(5, 2) do
			local ra, rd = rr:NextNumber(0, math.pi * 2), rr:NextNumber(rad * 1.0, rad * 2.4)
			local s = rr:NextNumber(1.4, 3.2)
			part(m, BLOCK, Vector3.new(s, s * 0.8, s * 1.2),
				CFrame.new(x + math.cos(ra) * rd, 4.4, z + math.sin(ra) * rd)
					* CFrame.Angles(rr:NextNumber(-0.4, 0.4), rr:NextNumber(0, 3), rr:NextNumber(-0.4, 0.4)),
				(rr:NextNumber() > 0.5) and B or D, SLATE)
		end
		for _ = 1, many(3, 1) do
			local ra = rr:NextNumber(0, math.pi * 2)
			wedge(m, Vector3.new(rr:NextNumber(2.4, 4.4), rr:NextNumber(5, 11), rr:NextNumber(2.6, 5.0)),
				CFrame.new(x + math.cos(ra) * rad * 1.35, 6.5, z + math.sin(ra) * rad * 1.35)
					* CFrame.Angles(0, -ra, rr:NextNumber(0.15, 0.4)), (rr:NextNumber() > 0.5) and A or D, SLATE)
		end
	end
	-- drums that toppled, lying radially with their hot faces showing
	for d2 = 1, many(3, 1) do
		local a = d2 * 2.1
		local px, pz = math.cos(a) * 30, math.sin(a) * 30
		for k = 0, 2 do
			part(m, BLOCK, Vector3.new(10.0, 11.0, 5.8), CFrame.new(px, 6.0, pz)
				* CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, (k / 3) * math.pi, 0),
				(k % 2 == 0) and A or B, SLATE)
		end
		local face = part(m, CYL, Vector3.new(0.8, 10.0, 10.0),
			CFrame.new(px + math.cos(a) * 5.4, 6.0, pz + math.sin(a) * 5.4) * CFrame.Angles(0, -a, 0), LAVA_C, NEON)
		face.Transparency = 0.45
	end
	-- talus around the whole group, and steam standing between the columns
	ring(m, Vector3.new(0, 4.6, 0), 27, many(14, 5), 3.6, { A, B, D }, 8313, PEBBLE, 1.2, 0.7)
	speck(m, Vector3.new(0, 26, 0), 24, 18, many(14, 5), 1.3, { ASH_L, LAVA_H }, 8314, SLATE)
	embers(m, 22, 12, 52, 20, 8311)
end

function Volcano.plants.CinderFlower(m)
	local PET, PET_D, PET_L = C(102, 44, 44), C(64, 28, 32), C(146, 66, 54)
	local STEMC, STEMC_D = C(58, 48, 46), C(42, 34, 34)
	local LEAF, LEAF_D = C(56, 40, 36), C(38, 28, 26)
	crustFloor(m, 16, 8410, 7)
	-- blooms of curled slag with a molten centre, four of them at four ages
	local blooms = { { 0, 0, 42, 1.0 }, { -15, 9, 29, 0.72 }, { 13, -12, 24, 0.6 }, { 5, 16, 18, 0.48 } }
	for bi, b in ipairs(blooms) do
		local x, z, h, s = b[1], b[2], b[3], b[4]
		for seg = 0, 4 do
			local t = seg / 5
			part(m, CYL, Vector3.new(h / 5.2, (4.4 - t * 1.4) * s, (4.4 - t * 1.4) * s),
				CFrame.new(x + math.sin(t * 2) * 2 * s, 3 + t * h + h / 10, z) * CFrame.Angles(0, 0, math.rad(90)),
				(seg % 2 == 0) and STEMC or STEMC_D, SLATE)
		end
		-- the stalk is ribbed, and throws charred leaves with a hot midrib
		for g = 1, many(3, 2) do
			local a0 = g * 2.1 + bi
			local t0, t1 = 0.18 + g * 0.16, 0.42 + g * 0.16
			vein(m, Vector3.new(x + math.cos(a0) * 2.4 * s, 3 + t0 * h, z + math.sin(a0) * 2.4 * s),
				Vector3.new(x + math.cos(a0 + 1.5) * 2.4 * s, 3 + t1 * h, z + math.sin(a0 + 1.5) * 2.4 * s),
				1.1 * s, STEMC_D, SLATE)
		end
		for g = 1, many(3, 2) do
			local a0 = g * 2.4 + bi
			local t = 0.22 + g * 0.18
			local at = Vector3.new(x + math.sin(t * 2) * 2 * s, 3 + t * h, z)
			local d = Vector3.new(math.cos(a0), -0.3, math.sin(a0)).Unit
			part(m, BALL, Vector3.new(4.0 * s, 1.0 * s, 8.4 * s),
				CFrame.lookAt(at + d * (4.2 * s), at + d * (9 * s)), (g % 2 == 0) and LEAF or LEAF_D, SLATE)
			local v = vein(m, at + d * (1.2 * s), at + d * (8.0 * s), 0.8 * s, LAVA_C, NEON)
			if v then v.Transparency = 0.34 end
		end

		local cy = 3 + h
		-- a collar of sepals under the head, so the flower has something to sit on
		ring(m, Vector3.new(x, cy - 1.2, z), 5.4 * s, many(8, 4), 3.6 * s, { PET_D, STEMC, STEMC_D }, 8450 + bi, SLATE, 1.0 * s, 0.55)
		-- outer ring curls down, inner rings curl up; length and angle wander,
		-- because an even ring of identical petals reads as machined
		for rgi = 0, 2 do
			local n, len, tilt = many(7 + rgi * 2, 5), (17 - rgi * 4) * s, math.rad(56 - rgi * 18)
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + rgi * 0.4 + (k % 3) * 0.09
				local ln = len * (0.86 + (k % 3) * 0.1)
				local p = part(m, BALL, Vector3.new(ln, 2.0 * s, ln * 0.5),
					CFrame.new(x + math.cos(a) * len * 0.48, cy + rgi * 2.2, z + math.sin(a) * len * 0.48)
					* CFrame.Angles(0, -a, tilt), (k % 2 == 0) and PET or PET_D, SLATE)
				local lit = part(m, BALL, Vector3.new(ln * 0.7, 0.9 * s, ln * 0.3), p.CFrame * CFrame.new(-ln * 0.14, -1.0 * s, 0), LAVA, NEON)
				lit.Transparency = 0.24
				if rgi == 0 then
					vein(m, (p.CFrame * CFrame.new(-ln * 0.40, 1.0 * s, 0)).Position,
						(p.CFrame * CFrame.new(ln * 0.42, 1.0 * s, 0)).Position, 1.2 * s, PET_L, SLATE)
				end
			end
		end
		-- a fourth rank at the throat, small and barely opened
		local inner = many(9, 5)
		for k = 0, inner - 1 do
			local a = (k / inner) * math.pi * 2 + 0.7
			local ln = 6.0 * s
			part(m, BALL, Vector3.new(ln, 1.5 * s, ln * 0.45),
				CFrame.new(x + math.cos(a) * ln * 0.34, cy + 6.2 * s, z + math.sin(a) * ln * 0.34)
					* CFrame.Angles(0, -a, math.rad(-52)), (k % 2 == 0) and PET_L or PET, SLATE)
		end
		local core = part(m, BALL, Vector3.new(11 * s, 8 * s, 11 * s), CFrame.new(x, cy + 3.4, z), LAVA_H, NEON)
		core.Transparency = 0.12
		local r = Random.new(8420 + bi)
		for _ = 1, many(8, 4) do
			local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 4 * s)
			local at = Vector3.new(x + math.cos(a) * d, cy + 6.4 * s, z + math.sin(a) * d)
			part(m, BLOCK, Vector3.new(1.4 * s, 3.4 * s, 1.4 * s), CFrame.new(at) * CFrame.Angles(0, -a, 0), STONE_D, SLATE)
			local anther = part(m, BALL, Vector3.new(2.0 * s, 2.0 * s, 2.0 * s), CFrame.new(at + Vector3.new(0, 2.0 * s, 0)), LAVA_H, NEON)
			anther.Transparency = 0.1
		end

		-- a bud alongside, still shut
		local ba = bi * 1.7
		local bx, bz = x + math.cos(ba) * 7 * s, z + math.sin(ba) * 7 * s
		local btop = Vector3.new(bx + math.cos(ba) * 3, 3 + h * 0.62, bz + math.sin(ba) * 3)
		stem(m, Vector3.new(bx, 3, bz), btop, 3.0 * s, STEMC, STEMC_D, SLATE, 3)
		part(m, BALL, Vector3.new(7.4 * s, 10.4 * s, 7.4 * s), CFrame.new(btop + Vector3.new(0, 3.4 * s, 0)), PET_D, SLATE)
		local scales = many(6, 4)
		for k = 0, scales - 1 do
			local a = (k / scales) * math.pi * 2
			part(m, BALL, Vector3.new(3.0 * s, 9.0 * s, 2.4 * s),
				CFrame.new(btop + Vector3.new(math.cos(a) * 2.6 * s, 3.6 * s, math.sin(a) * 2.6 * s))
					* CFrame.Angles(0, -a, math.rad(6)), (k % 2 == 0) and PET or PET_D, SLATE)
		end
		local budTip = part(m, BALL, Vector3.new(2.6 * s, 2.6 * s, 2.6 * s), CFrame.new(btop + Vector3.new(0, 9.4 * s, 0)), LAVA_C, NEON)
		budTip.Transparency = 0.3

		-- petals it has already dropped, and sparks it has not
		ring(m, Vector3.new(x, 4.6, z), 9 * s + 3, many(7, 3), 3.0 * s, { PET_D, PET, STONE_D }, 8460 + bi, PEBBLE, 0.6, 0.45)
		speck(m, Vector3.new(x, cy + 8, z), 11 * s, 7, many(8, 3), 1.1 * s, { LAVA_H, LAVA }, 8470 + bi, NEON)
		embers(m, 10 * s, cy + 6, cy + 22, 6, 8430 + bi)
	end
end

function Volcano.plants.SulfurBloom(m)
	local A, B, CRUST = C(232, 206, 76), C(178, 150, 44), C(120, 100, 34)
	local GAS = C(186, 240, 108)
	local NEEDLE, NEEDLE_L = C(246, 228, 130), C(252, 244, 190)
	crustFloor(m, 16, 8510, 4)
	-- a fumarole: a sulphur cone venting gas, crystal needles around the rim
	for row = 0, 5 do
		local t = row / 6
		local rad = 20 - t * 12
		local n = math.max(8, math.floor(rad))
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + row * 0.3
			part(m, BLOCK, Vector3.new(rad * 0.5, 5.4, 4.4), CFrame.new(math.cos(a) * rad, 3 + row * 5.0, math.sin(a) * rad)
				* CFrame.Angles(0, -a, math.rad(-8)), ((k + row) % 3 == 0) and CRUST or ((k % 2 == 0) and A or B), SLATE)
		end
		-- knobbly deposits growing over the courses, and stain running down
		-- from the course above: a clean cone reads as turned on a lathe
		local rd = Random.new(8520 + row)
		for k = 1, many(4, 2) do
			local a = rd:NextNumber(0, math.pi * 2)
			local s = rd:NextNumber(2.4, 4.6)
			part(m, BALL, Vector3.new(s, s * 0.8, s * 0.9),
				CFrame.new(math.cos(a) * rad * 1.06, 3 + row * 5.0 + rd:NextNumber(-1.5, 1.5), math.sin(a) * rad * 1.06)
					* CFrame.Angles(0, -a, 0), (k % 2 == 0) and A or CRUST, SLATE)
		end
		for k = 1, many(3, 1) do
			local a = rd:NextNumber(0, math.pi * 2)
			vein(m, Vector3.new(math.cos(a) * rad * 1.04, 3 + row * 5.0 + 2.4, math.sin(a) * rad * 1.04),
				Vector3.new(math.cos(a + 0.34) * (rad + 1.6), 3 + row * 5.0 - 2.6, math.sin(a + 0.34) * (rad + 1.6)),
				1.4, (k % 2 == 0) and C(214, 190, 60) or C(150, 176, 60), SLATE)
		end
	end
	part(m, CYL, Vector3.new(3.0, 15, 15), CFrame.new(0, 32, 0) * CFrame.Angles(0, 0, math.rad(90)), C(64, 54, 20), SLATE)
	local hot = part(m, CYL, Vector3.new(2.2, 11, 11), CFrame.new(0, 32.6, 0) * CFrame.Angles(0, 0, math.rad(90)), LAVA_C, NEON)
	hot.Transparency = 0.24
	ring(m, Vector3.new(0, 33.4, 0), 8.0, many(10, 5), 3.4, { CRUST, B, A }, 8512, SLATE, 1.2, 0.7)

	-- needles of sulphur crystal ringing the mouth, every other one tipped
	local r = Random.new(8511)
	local needles = many(20, 8)
	for k = 0, needles - 1 do
		local a = (k / needles) * math.pi * 2
		local from = Vector3.new(math.cos(a) * 9.4, 33, math.sin(a) * 9.4)
		local to = from + Vector3.new(math.cos(a) * 3, r:NextNumber(6, 13), math.sin(a) * 3)
		limb(m, from, to, r:NextNumber(1.6, 2.8), NEEDLE, GLASS)
		if k % 2 == 0 then
			part(m, BALL, Vector3.new(2.0, 2.6, 2.0), CFrame.new(to), NEEDLE_L, GLASS)
		end
	end
	local skirt = many(14, 6)
	for k = 0, skirt - 1 do
		local a = (k / skirt) * math.pi * 2 + 0.4
		local from = Vector3.new(math.cos(a) * 19, 6, math.sin(a) * 19)
		local to = from + Vector3.new(math.cos(a) * 4, r:NextNumber(7, 15), math.sin(a) * 4)
		limb(m, from, to, r:NextNumber(1.8, 3.2), A, GLASS)
		if k % 2 == 0 then
			part(m, BALL, Vector3.new(2.4, 3.0, 2.4), CFrame.new(to), NEEDLE, GLASS)
		end
	end

	-- a second, smaller vent off to one side: a lone cone reads as a model
	local sx, sz = 24, -13
	for row = 0, 2 do
		local rad = 9 - row * 2.6
		local n = many(math.max(7, math.floor(rad * 1.4)), 6)
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + row * 0.4
			part(m, BLOCK, Vector3.new(rad * 0.6, 4.0, 3.0), CFrame.new(sx + math.cos(a) * rad, 3 + row * 3.6, sz + math.sin(a) * rad)
				* CFrame.Angles(0, -a, math.rad(-9)), ((k + row) % 3 == 0) and CRUST or ((k % 2 == 0) and A or B), SLATE)
		end
	end
	local sHot = part(m, CYL, Vector3.new(1.6, 6.4, 6.4), CFrame.new(sx, 14.0, sz) * CFrame.Angles(0, 0, math.rad(90)), LAVA_C, NEON)
	sHot.Transparency = 0.3
	for i = 1, many(7, 3) do
		local p = part(m, BALL, Vector3.new(r:NextNumber(3, 6), r:NextNumber(2.4, 5), r:NextNumber(3, 6)),
			CFrame.new(sx + r:NextNumber(-4, 4), 16 + i * 3.0, sz + r:NextNumber(-4, 4)), GAS, NEON)
		p.Transparency = 0.7 + math.min(0.24, i * 0.03)
	end

	-- a boiling pool at the foot: ground this hot does not stay dry
	part(m, BALL, Vector3.new(20, 1.6, 15), CFrame.new(-18, 4.2, 12), C(126, 112, 52), SLATE)
	for i = 1, many(6, 3) do
		local a = i * 1.9
		local bub = part(m, BALL, Vector3.new(r:NextNumber(2.4, 5), r:NextNumber(2.0, 4.2), r:NextNumber(2.4, 5)),
			CFrame.new(-18 + math.cos(a) * 6, 4.8, 12 + math.sin(a) * 4.4), C(158, 142, 62), SLATE)
		bub.Transparency = 0.1
	end
	ring(m, Vector3.new(-18, 4.6, 12), 11, many(10, 4), 2.8, { CRUST, C(150, 132, 54), STONE_D }, 8513, PEBBLE, 0.6, 0.6)

	-- gas rolling out of the vent, and a lower layer hanging over the ground
	for i = 1, many(16, 6) do
		local d = r:NextNumber(4, 9)
		local p = part(m, BALL, Vector3.new(d, d * 0.8, d),
			CFrame.new(r:NextNumber(-7, 7), 36 + i * 2.6, r:NextNumber(-7, 7)), GAS, NEON)
		p.Transparency = 0.68 + math.min(0.28, i * 0.016)
	end
	for i = 1, many(8, 3) do
		local a = i * 2.3
		local p = part(m, BALL, Vector3.new(r:NextNumber(6, 11), r:NextNumber(3, 6), r:NextNumber(6, 11)),
			CFrame.new(math.cos(a) * (14 + i), 8 + (i % 3) * 3, math.sin(a) * (14 + i)), GAS, NEON)
		p.Transparency = 0.78
	end
	ring(m, Vector3.new(0, 4.6, 0), 23, many(12, 5), 3.0, { A, B, CRUST }, 8514, PEBBLE, 0.8, 0.6)
	speck(m, Vector3.new(0, 30, 0), 22, 14, many(10, 4), 1.2, { NEEDLE, GAS }, 8515, SLATE)
end

function Volcano.plants.MagmaVine(m)
	local BARK, BARK_D = C(46, 38, 40), C(28, 22, 24)
	local LEAF, LEAF_D = C(74, 40, 34), C(48, 26, 24)
	crustFloor(m, 17, 8610, 9)
	-- a burnt trellis with lava running down it like sap
	for side = -1, 1, 2 do
		for seg = 0, 5 do
			part(m, CYL, Vector3.new(9.0, 4.4, 4.4), CFrame.new(side * 15, 4 + seg * 9, 0) * CFrame.Angles(0, 0, math.rad(90)),
				(seg % 2 == 0) and BARK or BARK_D, WOOD)
		end
		-- roots gripping the crust at the foot of each post
		for k = 1, many(4, 2) do
			local a = k * 1.6 + side
			limb(m, Vector3.new(side * 15, 5.4, 0),
				Vector3.new(side * 15 + math.cos(a) * 7, 3.8, math.sin(a) * 7), 2.2, BARK_D, WOOD)
		end
	end
	for rung = 0, 4 do
		part(m, CYL, Vector3.new(30, 3.4, 3.4), CFrame.new(0, 12 + rung * 9, 0), BARK, WOOD)
		-- lashings where the rung meets the post
		for side = -1, 1, 2 do
			part(m, CYL, Vector3.new(2.6, 5.0, 5.0), CFrame.new(side * 13.4, 12 + rung * 9, 0), C(62, 52, 44), WOOD)
		end
	end
	-- the char has split along the grain of the frame
	local rg = Random.new(8613)
	for i = 1, many(10, 4) do
		local side = (i % 2 == 0) and 1 or -1
		local y0 = 6 + rg:NextNumber(0, 40)
		local v = vein(m, Vector3.new(side * 17, y0, -1.4), Vector3.new(side * 17, y0 + 6.4, 2.6), 1.2, LAVA_C, NEON)
		if v then v.Transparency = 0.3 end
	end

	local r = Random.new(8611)
	-- vines climbing the frame, throwing leaves and curling tendrils
	for v = 0, 5 do
		local x0 = (v % 2 == 0) and -15 or 15
		local prev = Vector3.new(x0, 5, 0)
		for s = 1, 7 do
			local nx = x0 * math.cos(s * 0.8) + r:NextNumber(-4, 4)
			local next_ = Vector3.new(nx, 5 + s * 7.4, math.sin(s * 0.9 + v) * 8)
			limb(m, prev, next_, 3.0 - s * 0.14, (s % 2 == 0) and BARK or BARK_D, WOOD)
			if s % 2 == 0 then
				for lf = 1, many(2, 1) do
					local la = s * 1.3 + lf * 2.4 + v
					local d = Vector3.new(math.cos(la), -0.28, math.sin(la)).Unit
					part(m, BALL, Vector3.new(5.0, 1.1, 7.4), CFrame.lookAt(next_ + d * 3.7, next_ + d * 8),
						(lf % 2 == 0) and LEAF or LEAF_D, SLATE)
					local lv = vein(m, next_ + d * 1.0, next_ + d * 7.0, 0.9, LAVA_C, NEON)
					if lv then lv.Transparency = 0.32 end
				end
			end
			prev = next_
		end
		-- a tendril coiling off the vine: a vine that only climbs reads as rope
		local base = Vector3.new(x0 * 0.6, 30 + v * 3, math.sin(v) * 6)
		for c = 1, many(4, 2) do
			local a0 = v * 1.05 + c * 1.3
			part(m, CYL, Vector3.new(4.2, 1.4, 1.4),
				CFrame.new(base + Vector3.new(math.cos(a0) * 2.6, -c * 1.4, math.sin(a0) * 2.6)) * CFrame.Angles(0, -a0, 0), BARK_D, WOOD)
		end
	end

	-- lava fruit hanging in clusters, each on its own stalk and each cracked
	for c = 0, 9 do
		local a = (c / 10) * math.pi * 2
		local hang = Vector3.new(math.cos(a) * 13, 44 - (c % 3) * 8, math.sin(a) * 7)
		limb(m, hang + Vector3.new(0, 5, 0), hang, 1.6, BARK_D, WOOD)
		for f = 0, 2 do
			local fp = hang + Vector3.new(math.cos(f * 2.1) * 3.4, -f * 4.4, math.sin(f * 2.1) * 3.4)
			local fruit = part(m, BALL, Vector3.new(7.4 - f, 8.4 - f, 7.4 - f), CFrame.new(fp), LAVA, NEON)
			fruit.Transparency = 0.14
			part(m, BALL, Vector3.new(4.4, 3.4, 4.4), CFrame.new(fp + Vector3.new(0, 1.6, 0)), STONE, SLATE)
			part(m, BALL, Vector3.new(3.4, 2.8, 3.4), CFrame.new(fp + Vector3.new(1.4, -1.4, 1.0)), STONE_D, SLATE)
			local seam = vein(m, fp + Vector3.new(-2.6, 1.4, 1.0), fp + Vector3.new(2.6, -0.6, -1.2), 1.0, LAVA_H, NEON)
			if seam then seam.Transparency = 0.08 end
			limb(m, fp + Vector3.new(0.4, 3.6, 0.3), fp + Vector3.new(0, 1.2, 0), 1.0, BARK_D, WOOD)
		end
		-- an ovary that has not set yet: cooled, sitting next to the ripe ones
		local ov = hang + Vector3.new(-2.6, -1.4, 2.2)
		part(m, BALL, Vector3.new(3.6, 4.2, 3.6), CFrame.new(ov), C(78, 40, 32), SLATE)
		part(m, BALL, Vector3.new(2.2, 1.8, 2.2), CFrame.new(ov + Vector3.new(0, 2.0, 0)), STONE_D, SLATE)
	end

	-- lava dripping off the bottom rung into the crust
	for k = 0, 6 do
		local x = -15 + k * 5
		drip(m, Vector3.new(x, 12, 0), Vector3.new(x + (k % 2) * 2 - 1, 4, (k % 3) - 1), 2.0, 8620 + k)
	end
	ring(m, Vector3.new(0, 4.6, 0), 19, many(11, 4), 3.0, { STONE_D, LAVA_C, BARK_D }, 8614, PEBBLE, 0.8, 0.55)
	speck(m, Vector3.new(0, 34, 0), 22, 20, many(14, 5), 1.2, { LAVA_H, LAVA }, 8615, NEON)
	embers(m, 22, 10, 58, 24, 8612)
end

function Volcano.plants.PhoenixTree(m)
	local BARK, BARK_D, BARK_C = C(92, 62, 40), C(58, 38, 26), C(40, 28, 22)
	local GOLD, GOLD_D = C(240, 182, 78), C(178, 122, 42)
	local FLAME, FLAME_H, FLAME_M = C(255, 150, 54), C(255, 232, 168), C(220, 100, 42)
	crustFloor(m, 18, 8710, 7)
	-- charred trunk with gold banding, foliage made of flame
	trunk(m, 0, 0, 46, 9.4, 5.4, 0.14, BARK, BARK_D, WOOD)
	-- root flare, tapered with tubes: a stack of shrinking blocks reads as stairs
	for k = 1, many(6, 3) do
		local a = (k / 6) * math.pi * 2 + 0.3
		tube(m, { Vector3.new(math.cos(a) * 14, 3.6, math.sin(a) * 14),
			Vector3.new(math.cos(a) * 9, 5.4, math.sin(a) * 9),
			Vector3.new(math.cos(a) * 4.4, 10.4, math.sin(a) * 4.4) }, 2.6, 6.0, BARK_D, BARK_C, WOOD)
	end
	-- charred plates over the trunk, with the heat still showing between them
	local rb = Random.new(8713)
	for i = 1, many(12, 5) do
		local a = rb:NextNumber(0, math.pi * 2)
		local y = 6 + rb:NextNumber(0, 36)
		local w = (9.4 + (5.4 - 9.4) * (y / 46)) * 0.92
		part(m, BALL, Vector3.new(rb:NextNumber(3.4, 5.6), rb:NextNumber(2.4, 4.4), rb:NextNumber(3.0, 4.6)),
			CFrame.new(math.cos(a) * w, y, math.sin(a) * w) * CFrame.Angles(0, -a, rb:NextNumber(-0.2, 0.2)),
			(i % 3 == 0) and BARK_C or BARK_D, WOOD)
	end
	for i = 1, many(6, 3) do
		local a = rb:NextNumber(0, math.pi * 2)
		local y = 8 + rb:NextNumber(0, 30)
		local w = (9.4 + (5.4 - 9.4) * (y / 46)) * 0.95
		local v = vein(m, Vector3.new(math.cos(a) * w, y, math.sin(a) * w),
			Vector3.new(math.cos(a + 0.7) * w, y + 5.4, math.sin(a + 0.7) * w), 1.3, LAVA, NEON)
		if v then v.Transparency = 0.24 end
	end
	for b = 0, 4 do
		local dia = 18 - b * 2.0
		part(m, CYL, Vector3.new(2.6, dia, dia),
			CFrame.new(math.sin(b * 0.3) * 2, 8 + b * 9, 0) * CFrame.Angles(0, 0, math.rad(90)), (b % 2 == 0) and GOLD or GOLD_D, METAL)
		ring(m, Vector3.new(math.sin(b * 0.3) * 2, 8 + b * 9, 0), dia * 0.48, many(7, 4), 1.9, { GOLD_D, GOLD }, 8714 + b, METAL, 0, 1)
	end

	local crown = Vector3.new(math.sin(1.4) * 5, 48, 0)
	local r = Random.new(8711)
	local tips = {}
	for b = 0, 7 do
		local a = (b / 8) * math.pi * 2 + 0.3
		local mid = crown + Vector3.new(math.cos(a) * 12, r:NextNumber(6, 11), math.sin(a) * 12)
		local tip = mid + Vector3.new(math.cos(a) * 13, r:NextNumber(3, 9), math.sin(a) * 13)
		limb(m, crown, mid, 5.0, BARK, WOOD)
		limb(m, mid, tip, 3.0, BARK_D, WOOD)
		tips[#tips + 1] = tip
		-- a twig off the elbow with a flame of its own, so the crown is not
		-- eight identical lamps on eight identical arms
		if b % 2 == 0 then
			local ta = a + 0.8
			local twig = mid + Vector3.new(math.cos(ta) * 8, r:NextNumber(-2, 3), math.sin(ta) * 8)
			limb(m, mid, twig, 1.8, BARK_D, WOOD)
			local sm = part(m, BALL, Vector3.new(8.4, 7.4, 8.4), CFrame.new(twig), FLAME, NEON)
			sm.Transparency = 0.3
			local smh = part(m, BALL, Vector3.new(4.4, 4.0, 4.4), CFrame.new(twig + Vector3.new(0, 0.8, 0)), FLAME_H, NEON)
			smh.Transparency = 0.18
		end
	end
	-- flame canopy: three shells, licks reaching up, gold feathers hanging under
	for ti, tip in ipairs(tips) do
		local shell = part(m, BALL, Vector3.new(25, 21, 25), CFrame.new(tip + Vector3.new(0, -1.4, 0)), FLAME_M, NEON)
		shell.Transparency = 0.52
		local core = part(m, BALL, Vector3.new(19, 17, 19), CFrame.new(tip), FLAME, NEON)
		core.Transparency = 0.24
		local hot = part(m, BALL, Vector3.new(11, 10, 11), CFrame.new(tip + Vector3.new(0, 1.4, 0)), FLAME_H, NEON)
		hot.Transparency = 0.16
		local licks = many(7, 4)
		for k = 0, licks - 1 do
			local a = (k / licks) * math.pi * 2
			local lick = part(m, BALL, Vector3.new(4.4, 12 - (k % 3) * 2.4, 4.4),
				CFrame.new(tip + Vector3.new(math.cos(a) * 6.4, 9.4 - (k % 3) * 1.2, math.sin(a) * 6.4))
				* CFrame.Angles(math.cos(a) * 0.3, 0, math.sin(a) * -0.3), FLAME, NEON)
			lick.Transparency = 0.36
		end
		local fn = many(6, 3)
		for k = 0, fn - 1 do
			local a = (k / fn) * math.pi * 2 + 0.5
			local at = tip + Vector3.new(math.cos(a) * 8.4, -8.4, math.sin(a) * 8.4)
			part(m, BALL, Vector3.new(3.0, 9.4, 1.6), CFrame.new(at) * CFrame.Angles(math.cos(a) * 0.24, -a, math.sin(a) * 0.24),
				(k % 2 == 0) and GOLD or GOLD_D, METAL)
			vein(m, at + Vector3.new(math.cos(a) * -1.2, 4.2, math.sin(a) * -1.2),
				at + Vector3.new(math.cos(a) * 2.4, -4.6, math.sin(a) * 2.4), 0.9, GOLD_D, METAL)
		end
		speck(m, tip + Vector3.new(0, 8, 0), 12, 9, many(5, 2), 1.4, { FLAME_H, GOLD }, 8720 + ti, NEON)
	end
	local topMid = part(m, BALL, Vector3.new(31, 28, 31), CFrame.new(crown + Vector3.new(0, 12, 0)), FLAME_M, NEON)
	topMid.Transparency = 0.56
	local top = part(m, BALL, Vector3.new(24, 22, 24), CFrame.new(crown + Vector3.new(0, 12, 0)), FLAME, NEON)
	top.Transparency = 0.26
	local topHot = part(m, BALL, Vector3.new(13, 13, 13), CFrame.new(crown + Vector3.new(0, 13, 0)), FLAME_H, NEON)
	topHot.Transparency = 0.14
	glow(topHot, FLAME_H, 40, 2.2)
	-- feathers still falling out of the crown, and the ones already on the ground
	for k = 1, many(5, 2) do
		local a = k * 1.4
		local from = crown + Vector3.new(math.cos(a) * 14, 2, math.sin(a) * 14)
		tube(m, { from, from + Vector3.new(math.cos(a) * 2, -9, math.sin(a) * 2),
			from + Vector3.new(math.cos(a) * 4.4, -17, math.sin(a) * 4.4) }, 2.2, 0.9, GOLD, GOLD_D, METAL)
	end
	ring(m, Vector3.new(0, 4.6, 0), 15, many(12, 5), 3.6, { GOLD_D, GOLD, BARK_D }, 8715, METAL, 0.8, 0.5)
	embers(m, 30, 20, 88, 36, 8712, FLAME_H, GOLD)
end

function Volcano.plants.HeartOfFire(m)
	-- the last plant in the game. Everything peaks here: most parts, widest
	-- material range, the strongest light on the map.
	local PLATE, PLATE_D, PLATE_L = C(40, 34, 42), C(22, 18, 24), C(64, 56, 68)
	local WHITE, HOT, DEEP = C(255, 246, 218), C(255, 152, 52), C(206, 62, 26)
	local GOLD, GOLD_D = C(240, 190, 92), C(172, 124, 48)
	crustFloor(m, 22, 8810, 14)

	-- a caldera of standing stones around the base, each capped and veined
	for k = 0, 15 do
		local a = (k / 16) * math.pi * 2
		local h = 14 + (k % 4) * 7
		for s = 0, 2 do
			part(m, BLOCK, Vector3.new(7.4, h / 3, 6.0), CFrame.new(math.cos(a) * 27, 3 + s * h / 3 + h / 6, math.sin(a) * 27)
				* CFrame.Angles(0, -a, math.rad(-3)), ((k + s) % 2 == 0) and PLATE or PLATE_D, SLATE)
		end
		local vn = part(m, BLOCK, Vector3.new(1.2, h * 0.8, 5.4), CFrame.new(math.cos(a) * 24.4, 3 + h * 0.45, math.sin(a) * 24.4)
			* CFrame.Angles(0, -a, 0), HOT, NEON)
		vn.Transparency = 0.4
		part(m, BLOCK, Vector3.new(8.6, 2.2, 7.0), CFrame.new(math.cos(a) * 27, 3 + h + 1.1, math.sin(a) * 27)
			* CFrame.Angles(0, -a, math.rad(2)), PLATE_L, SLATE)
	end
	-- an outer, lower course: one ring of stones alone reads as a fence
	local outer = many(10, 5)
	for k = 0, outer - 1 do
		local a = (k / outer) * math.pi * 2 + 0.3
		local h = 8 + (k % 3) * 4
		for s = 0, 1 do
			part(m, BLOCK, Vector3.new(6.0, h / 2, 5.0), CFrame.new(math.cos(a) * 38, 3 + s * h / 2 + h / 4, math.sin(a) * 38)
				* CFrame.Angles(0, -a, math.rad(4)), ((k + s) % 2 == 0) and PLATE_D or PLATE, SLATE)
		end
	end
	local lake = part(m, CYL, Vector3.new(2.2, 44, 44), CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, math.rad(90)), DEEP, NEON)
	lake.Transparency = 0.2
	-- rafts of cooled crust drifting on the lake, bursts coming up between them
	local rl = Random.new(8813)
	for i = 1, many(12, 5) do
		local a, d = rl:NextNumber(0, math.pi * 2), rl:NextNumber(6, 21)
		local s = rl:NextNumber(5, 10)
		part(m, BALL, Vector3.new(s, 1.2, s * 0.8), CFrame.new(math.cos(a) * d, 5.5, math.sin(a) * d)
			* CFrame.Angles(0, rl:NextNumber(0, 3), 0), (i % 3 == 0) and PLATE_D or PLATE, SLATE)
	end
	for _ = 1, many(8, 3) do
		local a, d = rl:NextNumber(0, math.pi * 2), rl:NextNumber(5, 20)
		local bub = part(m, BALL, Vector3.new(rl:NextNumber(2.4, 5), rl:NextNumber(1.6, 3.4), rl:NextNumber(2.4, 5)),
			CFrame.new(math.cos(a) * d, 5.8, math.sin(a) * d), HOT, NEON)
		bub.Transparency = 0.14
	end
	ring(m, Vector3.new(0, 5.0, 0), 22.5, many(16, 6), 3.6, { PLATE, PLATE_D, PLATE_L }, 8814, PEBBLE, 0.8, 0.6)

	-- a gold cradle lifting the heart off the lake
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		limb(m, Vector3.new(math.cos(a) * 17, 5, math.sin(a) * 17), Vector3.new(math.cos(a) * 7, 34, math.sin(a) * 7),
			4.4, (k % 2 == 0) and GOLD or GOLD_D, METAL)
		limb(m, Vector3.new(math.cos(a) * 7, 34, math.sin(a) * 7), Vector3.new(math.cos(a + 0.5) * 11, 46, math.sin(a + 0.5) * 11),
			3.0, GOLD_D, METAL)
		vein(m, Vector3.new(math.cos(a) * 15.4, 8, math.sin(a) * 15.4), Vector3.new(math.cos(a) * 8.4, 30, math.sin(a) * 8.4),
			1.5, GOLD_D, METAL)
		part(m, BALL, Vector3.new(3.6, 5.4, 3.6), CFrame.new(math.cos(a + 0.5) * 11, 47, math.sin(a + 0.5) * 11), GOLD, METAL)
	end
	part(m, CYL, Vector3.new(3.0, 30, 30), CFrame.new(0, 32, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD, METAL)

	-- the heart: white core, plates floating around it on open seams
	local heart = part(m, BALL, Vector3.new(30, 34, 30), CFrame.new(0, 52, 0), WHITE, NEON)
	heart.Transparency = 0.08
	glow(heart, HOT, 70, 4.0)
	local kernel = part(m, BALL, Vector3.new(19, 21, 19), CFrame.new(0, 52, 0), C(255, 255, 244), NEON)
	kernel.Transparency = 0.02
	local mid = part(m, BALL, Vector3.new(38, 42, 38), CFrame.new(0, 52, 0), HOT, NEON)
	mid.Transparency = 0.52

	local r = Random.new(8811)
	for i = 1, many(64, 24) do
		local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(-1, 1))
		local ce = math.cos(e)
		local d = r:NextNumber(19, 23)
		local pos = Vector3.new(math.cos(a) * ce * d, 52 + math.sin(e) * d * 1.1, math.sin(a) * ce * d)
		part(m, BLOCK, Vector3.new(r:NextNumber(6, 11), r:NextNumber(2.4, 4.4), r:NextNumber(6, 11)),
			CFrame.new(pos) * CFrame.Angles(e, -a, r:NextNumber(-0.3, 0.3)),
			(i % 4 == 0) and PLATE_L or ((i % 3 == 0) and PLATE_D or PLATE), SLATE)
	end
	-- the seams themselves, lit: without them the plates read as a pile of slate
	for _ = 1, many(20, 8) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-1, 1)
		local ce, d = math.cos(e), 18.6
		local y = 52 + math.sin(e) * d * 1.1
		local v = vein(m, Vector3.new(math.cos(a) * ce * d, y, math.sin(a) * ce * d),
			Vector3.new(math.cos(a + 0.42) * ce * d, y + r:NextNumber(-4, 4), math.sin(a + 0.42) * ce * d), 1.7, HOT, NEON)
		if v then v.Transparency = 0.2 end
	end
	-- three gold rings on different axes, the way an orrery is built
	local axes = { CFrame.Angles(0, 0, math.rad(90)), CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
		CFrame.Angles(0, math.rad(45), math.rad(50)) }
	for i, ax in ipairs(axes) do
		local dia = 52 + i * 4
		part(m, CYL, Vector3.new(2.2, dia, dia), CFrame.new(0, 52, 0) * ax, (i % 2 == 0) and GOLD or GOLD_D, METAL)
		-- shards riding the ring, the way an orrery carries its planets
		local sn = many(9, 4)
		for k = 0, sn - 1 do
			local a = (k / sn) * math.pi * 2 + i
			local at = (CFrame.new(0, 52, 0) * ax * CFrame.new(0, math.cos(a) * dia * 0.5, math.sin(a) * dia * 0.5)).Position
			part(m, BLOCK, Vector3.new(3.4, 3.0, 3.4), CFrame.new(at) * CFrame.Angles(a, a * 0.7, 0),
				(k % 2 == 0) and GOLD or PLATE_D, METAL)
		end
	end

	-- eruption plume above, cooling as it rises and rolling off at the sides
	for i = 1, many(14, 6) do
		local t = i / 14
		local p = part(m, BALL, Vector3.new(26 - t * 10, 16, 26 - t * 10),
			CFrame.new(math.sin(i * 1.1) * 5, 80 + i * 10, math.cos(i * 1.1) * 5), (i < 4) and HOT or DEEP, NEON)
		p.Transparency = 0.34 + t * 0.34
		if i % 2 == 0 then
			local puff = part(m, BALL, Vector3.new(14 - t * 5, 10, 14 - t * 5),
				CFrame.new(math.sin(i * 1.1) * 5 + math.cos(i * 2.0) * (13 + t * 8), 80 + i * 10,
					math.cos(i * 1.1) * 5 + math.sin(i * 2.0) * (13 + t * 8)), (i < 6) and HOT or DEEP, NEON)
			puff.Transparency = 0.5 + t * 0.3
		end
	end
	speck(m, Vector3.new(0, 120, 0), 40, 40, many(16, 6), 1.6, { PLATE, PLATE_L, HOT }, 8815, SLATE)
	for k = 0, 7 do
		local a = (k / 8) * math.pi * 2 + 0.2
		drip(m, Vector3.new(math.cos(a) * 15, 30, math.sin(a) * 15), Vector3.new(math.cos(a) * 19, 6, math.sin(a) * 19), 2.6, 8820 + k)
	end
	-- steam vents out on the crust, and obsidian standing in it
	for k = 1, many(4, 2) do
		local a = k * 1.6
		local at = Vector3.new(math.cos(a) * 33, 4.4, math.sin(a) * 33)
		part(m, BALL, Vector3.new(7.4, 2.0, 6.4), CFrame.new(at) * CFrame.Angles(0, -a, 0), PLATE_D, SLATE)
		for i = 1, many(3, 2) do
			local st = part(m, BALL, Vector3.new(4 + i, 3 + i, 4 + i), CFrame.new(at + Vector3.new(0, 3 + i * 4, 0)), C(198, 190, 186), SLATE)
			st.Transparency = 0.62 + i * 0.08
		end
	end
	ring(m, Vector3.new(0, 5.2, 0), 44, many(14, 5), 4.6, { PLATE_D, PLATE, C(30, 26, 34) }, 8816, SLATE, 2.4, 0.8)
	embers(m, 40, 14, 130, 54, 8812, WHITE, HOT)
end

return Volcano
