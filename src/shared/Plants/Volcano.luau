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

-- Scorched ground: black crust with lava showing through the cracks.
local function crustFloor(m, rx, seed, hot)
	mound(m, rx, STONE_D, STONE, SLATE)
	local r = Random.new(seed)
	for _ = 1, 16 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.2, rx * 0.95)
		local s = r:NextNumber(4, 10)
		part(m, BALL, Vector3.new(s, s * 0.55, s * 0.85),
			CFrame.new(math.cos(a) * d, rx * 0.32, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			(r:NextNumber() > 0.5) and STONE or STONE_D, SLATE)
	end
	-- lava runs in a crack that wanders, not in a painted stripe
	for k = 1, hot or 6 do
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
	end
end

-- A molten body wrapped in stone plates, seams left glowing between them.
local function crust(m, cx, cy, cz, rx, ry, rz, plates, seed, core, plateA, plateB)
	local c = part(m, BALL, Vector3.new(rx * 2, ry * 2, rz * 2), CFrame.new(cx, cy, cz), core or LAVA, NEON)
	c.Transparency = 0.1
	local r = Random.new(seed)
	for i = 1, plates do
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
	local bead = part(m, BALL, Vector3.new(dia * 0.9, dia * 1.5, dia * 0.9), CFrame.new(to), LAVA_H, NEON)
	bead.Transparency = 0.08
end

-- Embers lifting off a plant. Small, hot, never many enough to fog the model.
local function embers(m, rx, y0, y1, count, seed, colA, colB)
	local r = Random.new(seed)
	for i = 1, count do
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
	for i = 1, 12 do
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
		local n = math.max(5, math.floor(rad * 1.5))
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
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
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
	for _ = 1, 9 do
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
	for _ = 1, 7 do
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
	for i = 1, 22 do
		local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(-0.9, 1))
		local ce = math.cos(e)
		part(m, BALL, Vector3.new(4.2, 2.4, 4.2),
			CFrame.new(math.cos(a) * ce * 5.2, 8.4 + math.sin(e) * 7.2, math.sin(a) * ce * 5.2) * CFrame.Angles(e, -a, 0),
			(i % 3 == 0) and GOLD_D or GOLD, METAL)
	end
	-- the nest
	for k = 0, 13 do
		local a = (k / 14) * math.pi * 2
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
	for i = 1, 20 do
		local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(-1, 1))
		local ce = math.cos(e)
		local d = r:NextNumber(6.6, 8.0)
		part(m, BLOCK, Vector3.new(r:NextNumber(3.4, 5.4), r:NextNumber(1.4, 2.4), r:NextNumber(3.4, 5.4)),
			CFrame.new(math.cos(a) * ce * d, 7.6 + math.sin(e) * d * 1.05, math.sin(a) * ce * d)
			* CFrame.Angles(e, -a, r:NextNumber(-0.4, 0.4)), (i % 3 == 0) and PLATE_D or PLATE, SLATE)
	end
	local ring = part(m, CYL, Vector3.new(1.4, 21, 21), CFrame.new(0, 7.6, 0) * CFrame.Angles(0, 0, math.rad(90)), HOT, NEON)
	ring.Transparency = 0.5
	embers(m, 8.0, 16, 32, 14, 8802, WHITE, HOT)
end

----------------------------------------------------------------
-- Plants
----------------------------------------------------------------

function Volcano.plants.EmberShrub(m)
	crustFloor(m, 15, 8110, 7)
	-- a low charred bush; the fruit is what still glows
	local r = Random.new(8111)
	for b = 0, 6 do
		local a = (b / 7) * math.pi * 2
		local base = Vector3.new(math.cos(a) * 3, 3.4, math.sin(a) * 3)
		local top = base + Vector3.new(math.cos(a) * 8, r:NextNumber(14, 22), math.sin(a) * 8)
		limb(m, base, top, 3.0, (b % 2 == 0) and C(52, 42, 40) or C(34, 28, 28), WOOD)
		for tw = 0, 3 do
			local ta = a + (tw - 1.5) * 0.6
			local tip = top + Vector3.new(math.cos(ta) * 7, r:NextNumber(4, 9), math.sin(ta) * 7)
			limb(m, top, tip, 1.7, C(44, 36, 34), WOOD)
			local f = part(m, BALL, Vector3.new(5.4, 5.4, 5.4), CFrame.new(tip), LAVA, NEON)
			f.Transparency = 0.16
			part(m, BALL, Vector3.new(3.4, 3.0, 3.4), CFrame.new(tip + Vector3.new(0, 1.4, 0)), STONE, SLATE)
			part(m, BALL, Vector3.new(2.6, 2.4, 2.6), CFrame.new(tip + Vector3.new(1.2, -0.6, 1.0)), STONE_D, SLATE)
		end
	end
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.4
		drip(m, Vector3.new(math.cos(a) * 9, 20, math.sin(a) * 9), Vector3.new(math.cos(a) * 11, 5, math.sin(a) * 11), 2.2, 8113 + k)
	end
	embers(m, 16, 10, 42, 20, 8112)
end

function Volcano.plants.AshPalm(m)
	local BARK, BARK_D = C(112, 106, 104), C(72, 68, 70)
	local FROND, FROND_D = C(158, 150, 148), C(112, 106, 106)
	crustFloor(m, 15, 8210, 5)
	-- a grey palm with ash-caked fronds; a warm line runs up the trunk
	local h = 58
	local spine = {}
	for seg = 0, 9 do
		local t = seg / 9
		spine[seg + 1] = Vector3.new(math.sin(t * 1.6) * 5, 3 + t * h, math.sin(t * 1.1) * 3)
	end
	tube(m, spine, 10.4, 5.4, BARK, BARK_D, SLATE)
	-- the vein of lava spirals with the trunk; a straight slab reads as paint
	for i = 1, 9 do
		local a0, a1 = i * 0.9, (i + 1) * 0.9
		local w0 = (10.4 + (5.4 - 10.4) * ((i - 1) / 9)) * 0.5
		local w1 = (10.4 + (5.4 - 10.4) * (i / 9)) * 0.5
		local p0 = spine[i] + Vector3.new(math.cos(a0) * w0, 0, math.sin(a0) * w0)
		local p1 = spine[i + 1] + Vector3.new(math.cos(a1) * w1, 0, math.sin(a1) * w1)
		local seam = part(m, BALL, Vector3.new(2.4, 2.0, (p1 - p0).Magnitude + 1.6),
			CFrame.lookAt(p0:Lerp(p1, 0.5), p1), (i % 2 == 0) and LAVA_C or LAVA, NEON)
		seam.Transparency = 0.24
		local collar = part(m, BALL, Vector3.new(w0 * 2 + 1.6, 1.4, w0 * 2 + 1.6), CFrame.new(spine[i]), C(132, 126, 124), SLATE)
	end
	local crown = spine[10]
	part(m, BALL, Vector3.new(13, 9, 13), CFrame.new(crown), BARK_D, SLATE)
	for f = 0, 7 do
		local yaw = (f / 8) * math.pi * 2
		local pts = arc(crown, yaw, 32, 11, 26, 8, (f % 2 == 0) and 0.4 or -0.4)
		tube(m, pts, 2.8, 0.9, BARK, BARK_D, SLATE)
		leaflets(m, pts, yaw, 12, FROND, FROND_D, SLATE)
	end
	local r = Random.new(8211)
	for i = 1, 16 do
		local p = part(m, BALL, Vector3.new(r:NextNumber(1.6, 3.0), r:NextNumber(1.6, 3.0), r:NextNumber(1.6, 3.0)),
			CFrame.new(r:NextNumber(-24, 24), r:NextNumber(10, 56), r:NextNumber(-24, 24)), C(186, 180, 178), SLATE)
		p.Transparency = 0.4 + (i % 4) * 0.08
	end
end

function Volcano.plants.BasaltColumn(m)
	local A, B, D = C(56, 52, 62), C(76, 70, 84), C(36, 32, 40)
	crustFloor(m, 17, 8310, 8)
	-- hexagonal basalt columns of stepped height, lava in the joints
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
		end
		-- broken cap
		for k = 0, 2 do
			part(m, BLOCK, Vector3.new(rad * 1.7, 2.6, rad * 1.0),
				CFrame.new(x + (ci % 2) * 1.2, 3 + h + 1.3, z) * CFrame.Angles(0, (k / 3) * math.pi + ci * 0.35, math.rad(6)), D, SLATE)
		end
		local rr = Random.new(8320 + ci)
		for _ = 1, 8 do
			local ra, rd = rr:NextNumber(0, math.pi * 2), rr:NextNumber(rad * 0.9, rad * 2.0)
			local s = rr:NextNumber(4, 8)
			part(m, BALL, Vector3.new(s, s * 0.6, s * 0.9),
				CFrame.new(x + math.cos(ra) * rd, 5, z + math.sin(ra) * rd) * CFrame.Angles(0, rr:NextNumber(0, 3), 0),
				(rr:NextNumber() > 0.5) and D or A, SLATE)
		end
	end
	embers(m, 22, 12, 52, 20, 8311)
end

function Volcano.plants.CinderFlower(m)
	local PET, PET_D = C(102, 44, 44), C(64, 28, 32)
	local STEMC = C(58, 48, 46)
	crustFloor(m, 16, 8410, 7)
	-- three blooms of curled slag with a molten centre
	local blooms = { { 0, 0, 42, 1.0 }, { -15, 9, 29, 0.72 }, { 13, -12, 24, 0.6 }, { 5, 16, 18, 0.48 } }
	for bi, b in ipairs(blooms) do
		local x, z, h, s = b[1], b[2], b[3], b[4]
		for seg = 0, 4 do
			local t = seg / 5
			part(m, CYL, Vector3.new(h / 5.2, (4.4 - t * 1.4) * s, (4.4 - t * 1.4) * s),
				CFrame.new(x + math.sin(t * 2) * 2 * s, 3 + t * h + h / 10, z) * CFrame.Angles(0, 0, math.rad(90)),
				(seg % 2 == 0) and STEMC or C(42, 34, 34), SLATE)
		end
		local cy = 3 + h
		-- outer ring curls down, inner ring curls up
		for ring = 0, 2 do
			local n, len, tilt = 7 + ring * 2, (17 - ring * 4) * s, math.rad(56 - ring * 18)
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + ring * 0.4
				local p = part(m, BALL, Vector3.new(len, 2.0 * s, len * 0.5),
					CFrame.new(x + math.cos(a) * len * 0.48, cy + ring * 2.2, z + math.sin(a) * len * 0.48)
					* CFrame.Angles(0, -a, tilt), (k % 2 == 0) and PET or PET_D, SLATE)
				local lit = part(m, BALL, Vector3.new(len * 0.7, 0.9 * s, len * 0.3), p.CFrame * CFrame.new(-len * 0.14, -1.0 * s, 0), LAVA, NEON)
				lit.Transparency = 0.24
			end
		end
		local core = part(m, BALL, Vector3.new(11 * s, 8 * s, 11 * s), CFrame.new(x, cy + 3.4, z), LAVA_H, NEON)
		core.Transparency = 0.12
		local r = Random.new(8420 + bi)
		for _ = 1, 8 do
			local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 4 * s)
			part(m, BLOCK, Vector3.new(1.4 * s, 3.4 * s, 1.4 * s),
				CFrame.new(x + math.cos(a) * d, cy + 6.4 * s, z + math.sin(a) * d) * CFrame.Angles(0, -a, 0), STONE_D, SLATE)
		end
		embers(m, 10 * s, cy + 6, cy + 22, 6, 8430 + bi)
	end
end

function Volcano.plants.SulfurBloom(m)
	local A, B, CRUST = C(232, 206, 76), C(178, 150, 44), C(120, 100, 34)
	local GAS = C(186, 240, 108)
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
	end
	local vent = part(m, CYL, Vector3.new(3.0, 15, 15), CFrame.new(0, 32, 0) * CFrame.Angles(0, 0, math.rad(90)), C(64, 54, 20), SLATE)
	local hot = part(m, CYL, Vector3.new(2.2, 11, 11), CFrame.new(0, 32.6, 0) * CFrame.Angles(0, 0, math.rad(90)), LAVA_C, NEON)
	hot.Transparency = 0.24
	-- needles of sulphur crystal ringing the mouth
	local r = Random.new(8511)
	for k = 0, 19 do
		local a = (k / 20) * math.pi * 2
		local from = Vector3.new(math.cos(a) * 9.4, 33, math.sin(a) * 9.4)
		limb(m, from, from + Vector3.new(math.cos(a) * 3, r:NextNumber(6, 13), math.sin(a) * 3), r:NextNumber(1.6, 2.8), C(246, 228, 130), GLASS)
	end
	for k = 0, 13 do
		local a = (k / 14) * math.pi * 2 + 0.4
		local from = Vector3.new(math.cos(a) * 19, 6, math.sin(a) * 19)
		limb(m, from, from + Vector3.new(math.cos(a) * 4, r:NextNumber(7, 15), math.sin(a) * 4), r:NextNumber(1.8, 3.2), A, GLASS)
	end
	-- gas rolling out of the vent
	for i = 1, 16 do
		local d = r:NextNumber(4, 9)
		local p = part(m, BALL, Vector3.new(d, d * 0.8, d),
			CFrame.new(r:NextNumber(-7, 7), 36 + i * 2.6, r:NextNumber(-7, 7)), GAS, NEON)
		p.Transparency = 0.68 + math.min(0.28, i * 0.016)
	end
end

function Volcano.plants.MagmaVine(m)
	local BARK, BARK_D = C(46, 38, 40), C(28, 22, 24)
	crustFloor(m, 17, 8610, 9)
	-- a burnt trellis with lava running down it like sap
	for side = -1, 1, 2 do
		for seg = 0, 5 do
			part(m, CYL, Vector3.new(9.0, 4.4, 4.4), CFrame.new(side * 15, 4 + seg * 9, 0) * CFrame.Angles(0, 0, math.rad(90)),
				(seg % 2 == 0) and BARK or BARK_D, WOOD)
		end
	end
	for rung = 0, 4 do
		part(m, CYL, Vector3.new(30, 3.4, 3.4), CFrame.new(0, 12 + rung * 9, 0), BARK, WOOD)
	end
	local r = Random.new(8611)
	-- vines climbing the frame
	for v = 0, 5 do
		local x0 = (v % 2 == 0) and -15 or 15
		local prev = Vector3.new(x0, 5, 0)
		for s = 1, 7 do
			local nx = x0 * math.cos(s * 0.8) + r:NextNumber(-4, 4)
			local next_ = Vector3.new(nx, 5 + s * 7.4, math.sin(s * 0.9 + v) * 8)
			limb(m, prev, next_, 3.0 - s * 0.14, (s % 2 == 0) and BARK or BARK_D, WOOD)
			prev = next_
		end
	end
	-- lava fruit hanging in clusters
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
		end
	end
	-- lava dripping off the bottom rung into the crust
	for k = 0, 6 do
		local x = -15 + k * 5
		drip(m, Vector3.new(x, 12, 0), Vector3.new(x + (k % 2) * 2 - 1, 4, (k % 3) - 1), 2.0, 8620 + k)
	end
	embers(m, 22, 10, 58, 24, 8612)
end

function Volcano.plants.PhoenixTree(m)
	local BARK, BARK_D = C(92, 62, 40), C(58, 38, 26)
	local GOLD, GOLD_D = C(240, 182, 78), C(178, 122, 42)
	local FLAME, FLAME_H = C(255, 150, 54), C(255, 232, 168)
	crustFloor(m, 18, 8710, 7)
	-- charred trunk with gold banding, foliage made of flame
	trunk(m, 0, 0, 46, 9.4, 5.4, 0.14, BARK, BARK_D, WOOD)
	for b = 0, 4 do
		local band = part(m, CYL, Vector3.new(2.6, 18 - b * 2.0, 18 - b * 2.0),
			CFrame.new(math.sin(b * 0.3) * 2, 8 + b * 9, 0) * CFrame.Angles(0, 0, math.rad(90)), (b % 2 == 0) and GOLD or GOLD_D, METAL)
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
	end
	-- flame canopy: hot core, cooler shell, licks reaching up
	for _, tip in ipairs(tips) do
		local core = part(m, BALL, Vector3.new(19, 17, 19), CFrame.new(tip), FLAME, NEON)
		core.Transparency = 0.24
		local hot = part(m, BALL, Vector3.new(11, 10, 11), CFrame.new(tip + Vector3.new(0, 1.4, 0)), FLAME_H, NEON)
		hot.Transparency = 0.16
		for k = 0, 6 do
			local a = (k / 7) * math.pi * 2
			local lick = part(m, BALL, Vector3.new(4.4, 12, 4.4),
				CFrame.new(tip + Vector3.new(math.cos(a) * 6.4, 9.4, math.sin(a) * 6.4))
				* CFrame.Angles(math.cos(a) * 0.3, 0, math.sin(a) * -0.3), FLAME, NEON)
			lick.Transparency = 0.36
		end
		-- gold feathers hanging under each flame
		for k = 0, 5 do
			local a = (k / 6) * math.pi * 2 + 0.5
			part(m, BALL, Vector3.new(3.0, 9.4, 1.6), CFrame.new(tip + Vector3.new(math.cos(a) * 8.4, -8.4, math.sin(a) * 8.4))
				* CFrame.Angles(math.cos(a) * 0.24, -a, math.sin(a) * 0.24), (k % 2 == 0) and GOLD or GOLD_D, METAL)
		end
	end
	local top = part(m, BALL, Vector3.new(24, 22, 24), CFrame.new(crown + Vector3.new(0, 12, 0)), FLAME, NEON)
	top.Transparency = 0.26
	local topHot = part(m, BALL, Vector3.new(13, 13, 13), CFrame.new(crown + Vector3.new(0, 13, 0)), FLAME_H, NEON)
	topHot.Transparency = 0.14
	glow(topHot, FLAME_H, 40, 2.2)
	embers(m, 30, 20, 88, 36, 8712, FLAME_H, GOLD)
end

function Volcano.plants.HeartOfFire(m)
	-- the last plant in the game. Everything peaks here: most parts, widest
	-- material range, the strongest light on the map.
	local PLATE, PLATE_D, PLATE_L = C(40, 34, 42), C(22, 18, 24), C(64, 56, 68)
	local WHITE, HOT, DEEP = C(255, 246, 218), C(255, 152, 52), C(206, 62, 26)
	local GOLD, GOLD_D = C(240, 190, 92), C(172, 124, 48)
	crustFloor(m, 22, 8810, 14)

	-- a caldera of standing stones around the base
	for k = 0, 15 do
		local a = (k / 16) * math.pi * 2
		local h = 14 + (k % 4) * 7
		for s = 0, 2 do
			part(m, BLOCK, Vector3.new(7.4, h / 3, 6.0), CFrame.new(math.cos(a) * 27, 3 + s * h / 3 + h / 6, math.sin(a) * 27)
				* CFrame.Angles(0, -a, math.rad(-3)), ((k + s) % 2 == 0) and PLATE or PLATE_D, SLATE)
		end
		local vein = part(m, BLOCK, Vector3.new(1.2, h * 0.8, 5.4), CFrame.new(math.cos(a) * 24.4, 3 + h * 0.45, math.sin(a) * 24.4)
			* CFrame.Angles(0, -a, 0), HOT, NEON)
		vein.Transparency = 0.4
	end
	local lake = part(m, CYL, Vector3.new(2.2, 44, 44), CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, math.rad(90)), DEEP, NEON)
	lake.Transparency = 0.2

	-- a gold cradle lifting the heart off the lake
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		limb(m, Vector3.new(math.cos(a) * 17, 5, math.sin(a) * 17), Vector3.new(math.cos(a) * 7, 34, math.sin(a) * 7),
			4.4, (k % 2 == 0) and GOLD or GOLD_D, METAL)
		limb(m, Vector3.new(math.cos(a) * 7, 34, math.sin(a) * 7), Vector3.new(math.cos(a + 0.5) * 11, 46, math.sin(a + 0.5) * 11),
			3.0, GOLD_D, METAL)
	end
	part(m, CYL, Vector3.new(3.0, 30, 30), CFrame.new(0, 32, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD, METAL)

	-- the heart: white core, plates floating around it on open seams
	local heart = part(m, BALL, Vector3.new(30, 34, 30), CFrame.new(0, 52, 0), WHITE, NEON)
	heart.Transparency = 0.08
	glow(heart, HOT, 70, 4.0)
	local mid = part(m, BALL, Vector3.new(38, 42, 38), CFrame.new(0, 52, 0), HOT, NEON)
	mid.Transparency = 0.52

	local r = Random.new(8811)
	for i = 1, 64 do
		local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(-1, 1))
		local ce = math.cos(e)
		local d = r:NextNumber(19, 23)
		local pos = Vector3.new(math.cos(a) * ce * d, 52 + math.sin(e) * d * 1.1, math.sin(a) * ce * d)
		part(m, BLOCK, Vector3.new(r:NextNumber(6, 11), r:NextNumber(2.4, 4.4), r:NextNumber(6, 11)),
			CFrame.new(pos) * CFrame.Angles(e, -a, r:NextNumber(-0.3, 0.3)),
			(i % 4 == 0) and PLATE_L or ((i % 3 == 0) and PLATE_D or PLATE), SLATE)
	end
	-- three gold rings on different axes, the way an orrery is built
	local axes = { CFrame.Angles(0, 0, math.rad(90)), CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
		CFrame.Angles(0, math.rad(45), math.rad(50)) }
	for i, ax in ipairs(axes) do
		part(m, CYL, Vector3.new(2.2, 52 + i * 4, 52 + i * 4), CFrame.new(0, 52, 0) * ax, (i % 2 == 0) and GOLD or GOLD_D, METAL)
	end

	-- eruption plume above, cooling as it rises
	for i = 1, 14 do
		local t = i / 14
		local p = part(m, BALL, Vector3.new(26 - t * 10, 16, 26 - t * 10),
			CFrame.new(math.sin(i * 1.1) * 5, 80 + i * 10, math.cos(i * 1.1) * 5), (i < 4) and HOT or DEEP, NEON)
		p.Transparency = 0.34 + t * 0.34
	end
	for k = 0, 7 do
		local a = (k / 8) * math.pi * 2 + 0.2
		drip(m, Vector3.new(math.cos(a) * 15, 30, math.sin(a) * 15), Vector3.new(math.cos(a) * 19, 6, math.sin(a) * 19), 2.6, 8820 + k)
	end
	embers(m, 40, 14, 130, 54, 8812, WHITE, HOT)
end

return Volcano
