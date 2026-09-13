--!nonstrict
-- Biome 8: the volcano. Signature move is crust — a glowing core wrapped in
-- dark stone plates with lit seams showing between them. Everything here runs
-- hot: embers rise off every plant, and the last two carry real light.
-- This is the end of the ladder, so it gets the highest part counts, the most
-- materials, and the strongest glow in the game.

local Common = require(script.Parent.Common)
local part, trunk, limb = Common.part, Common.trunk, Common.limb
local glow, petals, stem = Common.glow, Common.petals, Common.stem
local C = Common.C
local tube, arc, blade, leaflets, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.leaflets, Common.mound, Common.foliage
local vein, ring, speck, many, wedge, rib = Common.vein, Common.ring, Common.speck, Common.many, Common.wedge, Common.rib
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
-- Семечки. Каждое — уголь, который не погас: гладкий ком с светящимися
-- трещинами, орех в пепле, столбик базальта, бутон шлака, серный
-- самородок, лавовый плод, яйцо феникса, осколок сердца. Гладкое всё,
-- кроме базальта: столбчатая отдельность — та же оговорка, что у огранки.
----------------------------------------------------------------

local kernel, seam, freckle, tuft = Common.kernel, Common.seam, Common.freckle, Common.tuft

-- A wisp of smoke standing off a coal: three grey puffs, thinner as they rise
local function smoke(m, at, seed)
	local r = Random.new(seed)
	for i = 1, many(4, 2) do
		local sz = 1.6 + i * 0.7
		local p = part(m, BALL, Vector3.new(sz, sz * 0.9, sz), CFrame.new(at + Vector3.new(r:NextNumber(-0.8, 0.8) * i, i * 2.2, r:NextNumber(-0.8, 0.8) * i)), ASH_L, SLATE)
		p.Transparency = 0.45 + i * 0.1
	end
end

function Volcano.seeds.EmberSeed(m)
	-- a coal: a black lump, cracked, the fire still in the cracks, one
	-- corner burned through to the glow, smoke off the top and ash round it
	local cf = CFrame.new(0, 5.6, 0) * CFrame.Angles(0, 0.4, math.rad(8))
	kernel(m, cf, 6.0, 5.2, 5.4, STONE, STONE_D, STONE_L, SLATE)
	for k = 1, 3 do
		local a = k * 2.1
		part(m, BALL, Vector3.new(4.4, 3.0, 3.8), cf * CFrame.new(math.cos(a) * 3.6, 1.6 + (k % 2), math.sin(a) * 3.4) * CFrame.Angles(0, -a, 0), (k % 2 == 0) and STONE_D or STONE, SLATE)
	end
	-- the cracks: veins of fire wandering over the skin
	local r = Random.new(8101)
	for k = 1, many(6, 3) do
		local a = r:NextNumber(0, math.pi * 2)
		local e0 = r:NextNumber(-0.5, 0.5)
		local v = vein(m, cf:PointToWorldSpace(Vector3.new(math.cos(a) * 5.4, e0 * 4.4, math.sin(a) * 4.8)),
			cf:PointToWorldSpace(Vector3.new(math.cos(a + 0.6) * 5.2, (e0 + r:NextNumber(0.2, 0.6)) * 4.4, math.sin(a + 0.6) * 4.6)), 1.0, (k % 2 == 0) and LAVA or LAVA_H, NEON)
		if v then v.Transparency = 0.2 end
	end
	-- the corner burned through
	local hot = part(m, BALL, Vector3.new(4.0, 3.4, 3.6), cf * CFrame.new(3.6, -1.4, 3.2), LAVA_H, NEON)
	hot.Transparency = 0.1
	part(m, BALL, Vector3.new(2.6, 2.0, 2.4), cf * CFrame.new(4.6, -0.4, 4.0), STONE_D, SLATE)
	smoke(m, cf:PointToWorldSpace(Vector3.new(-1.0, 5.0, 0)), 8102)
	ring(m, Vector3.new(0, 0.6, 0), 6.4, 9, 1.4, { ASH_L, ASH_M, STONE_D }, 8103, SLATE, 0.3, 0.5)
	embers(m, 4.4, 9, 16, 5, 8104)
end

function Volcano.seeds.AshSeed(m)
	-- a palm nut gone grey in the ash, the fibre of its husk still on it,
	-- and one crack showing it is warm underneath
	local ASH, ASH_D, FIBRE = C(150, 142, 140), C(104, 98, 100), C(120, 112, 104)
	local cf = CFrame.new(0, 7.0, 0) * CFrame.Angles(math.rad(-8), 0.5, math.rad(-14))
	kernel(m, cf, 4.8, 6.6, 4.6, ASH, ASH_D, C(186, 180, 178), SLATE)
	-- three germination eyes at the base, the way a coconut carries them
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2
		part(m, BALL, Vector3.new(1.6, 1.4, 1.6), cf * CFrame.new(math.cos(a) * 1.4, -6.2, math.sin(a) * 1.4), ASH_D, SLATE)
	end
	-- the husk fibre, matted round the shoulders and fraying at the top
	freckle(m, cf, 4.9, 6.7, 4.7, 12, 1.4, { FIBRE, ASH_D }, 8201, SLATE, { -0.3, 0.8 })
	tuft(m, cf:PointToWorldSpace(Vector3.new(0, 6.2, 0)), cf:VectorToWorldSpace(Vector3.new(0, 1, 0)), 8, 3.4, 0.4, 0.8, { FIBRE, C(140, 132, 126) }, 8202, SLATE)
	for k = 1, many(5, 2) do
		local a = k * 1.3
		local from = cf:PointToWorldSpace(Vector3.new(math.cos(a) * 4.4, 3.0, math.sin(a) * 4.2))
		limb(m, from, from + cf:VectorToWorldSpace(Vector3.new(math.cos(a) * 1.6, 2.4, math.sin(a) * 1.6)), 0.5, FIBRE, SLATE)
	end
	-- the crack, and the heat in it
	seam(m, cf, 4.9, 6.7, 4.7, math.pi * 0.5, -0.4, 0.5, 5, 0.9, LAVA_C, NEON)
	local warm = part(m, BALL, Vector3.new(1.6, 3.0, 1.2), cf * CFrame.new(0, 0.2, 4.4), LAVA, NEON)
	warm.Transparency = 0.2
	-- ash it lies in, drifting off it
	part(m, BALL, Vector3.new(12, 2.0, 10), CFrame.new(0, 0.8, 0), ASH_M, SLATE)
	ring(m, Vector3.new(0, 1.4, 0), 5.0, 9, 1.6, { ASH_L, ASH_M }, 8203, SLATE, 0.3, 0.5)
	local r = Random.new(8204)
	for i = 1, many(8, 4) do
		local p = part(m, BALL, Vector3.new(r:NextNumber(1.0, 1.8), r:NextNumber(1.0, 1.8), r:NextNumber(1.0, 1.8)),
			CFrame.new(r:NextNumber(-4, 4), 12 + i * 1.1, r:NextNumber(-4, 4)), ASH_L, SLATE)
		p.Transparency = 0.35 + i * 0.05
	end
end

function Volcano.seeds.BasaltSeed(m)
	-- a drum of a basalt column, the hexagon already in it, lava in the
	-- joint across its middle and a second smaller drum leaning on it.
	-- Columnar jointing keeps its facets, like the crystal keeps its cut.
	local A, B, D = C(56, 52, 62), C(76, 70, 84), C(36, 32, 40)
	local function drum(cf, rad, h, seedA)
		for sgm = 0, 1 do
			for k = 0, 2 do
				part(m, BLOCK, Vector3.new(rad * 2, h * 0.5 - 0.5, rad * 1.16),
					cf * CFrame.new(0, -h * 0.25 + sgm * h * 0.5, 0) * CFrame.Angles(0, (k / 3) * math.pi + seedA, 0), ((sgm + k) % 2 == 0) and A or B, SLATE)
			end
		end
		local joint = part(m, CYL, Vector3.new(0.7, rad * 2.1, rad * 2.1), cf * CFrame.Angles(0, 0, math.rad(90)), LAVA_C, NEON)
		joint.Transparency = 0.4
		part(m, CYL, Vector3.new(0.5, rad * 2.2, rad * 2.2), cf * CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)), D, SLATE)
		for g = 1, many(3, 2) do
			local ga = (g / 3) * math.pi * 2 + seedA + 0.5
			part(m, BLOCK, Vector3.new(rad * 0.3, h - 1.6, rad * 0.3), cf * CFrame.new(math.cos(ga) * rad, 0, math.sin(ga) * rad) * CFrame.Angles(0, -ga, 0), D, SLATE)
		end
	end
	drum(CFrame.new(0, 7.4, 0) * CFrame.Angles(0, 0.2, math.rad(4)), 4.4, 13, 0.2)
	drum(CFrame.new(6.4, 3.2, 2.4) * CFrame.Angles(math.rad(70), 0.9, math.rad(20)), 2.8, 7, 0.9)
	-- the broken top, and the crack across it still lit
	for k = 0, 2 do
		part(m, BLOCK, Vector3.new(6.4, 2.0, 4.0), CFrame.new(0.6, 14.6, 0) * CFrame.Angles(0, (k / 3) * math.pi + 0.2, math.rad(6)), D, SLATE)
	end
	local capSeam = part(m, BALL, Vector3.new(5.4, 0.7, 1.6), CFrame.new(0, 15.6, 0) * CFrame.Angles(0, 0.9, 0), LAVA_C, NEON)
	capSeam.Transparency = 0.4
	-- sulphur staining down one face, olivine in the joint, chips at the foot
	part(m, BALL, Vector3.new(3.4, 4.4, 1.0), CFrame.new(-4.4, 9.0, 1.6) * CFrame.Angles(0, 0.5, 0), C(196, 184, 132), SLATE)
	local ol = part(m, BALL, Vector3.new(1.2, 0.9, 1.4), CFrame.new(4.4, 7.6, 1.2) * CFrame.Angles(0, 0.3, 0), C(150, 196, 96), GLASS)
	ol.Transparency, ol.Reflectance = 0.2, 0.3
	local r = Random.new(8301)
	for _ = 1, many(6, 3) do
		local ra, rd = r:NextNumber(0, math.pi * 2), r:NextNumber(5.4, 7.4)
		local sz = r:NextNumber(1.2, 2.4)
		part(m, BLOCK, Vector3.new(sz, sz * 0.7, sz * 1.2), CFrame.new(math.cos(ra) * rd, 0.6, math.sin(ra) * rd) * CFrame.Angles(r:NextNumber(-0.3, 0.3), r:NextNumber(0, 3), 0), (r:NextNumber() > 0.5) and B or D, SLATE)
	end
	embers(m, 5, 10, 18, 4, 8302)
end

function Volcano.seeds.CinderSeed(m)
	-- a bud of slag: dark red petal-scales wrapped round a molten centre,
	-- the seams between them lit, the tip already glowing through, on a
	-- charred stalk stub
	local PET, PET_D, PET_L = C(102, 44, 44), C(64, 28, 32), C(146, 66, 54)
	tube(m, { Vector3.new(0, 0.6, 0), Vector3.new(0.4, 3.0, 0.2), Vector3.new(0.2, 5.4, 0) }, 2.6, 3.2, C(58, 48, 46), C(42, 34, 34), SLATE)
	local core = part(m, BALL, Vector3.new(7.0, 9.4, 7.0), CFrame.new(0, 10.0, 0), LAVA, NEON)
	core.Transparency = 0.1
	for rank = 0, 1 do
		local n = many(6, 4)
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + rank * 0.5
			local rr = 3.4 - rank * 1.0
			local lean = 12 + rank * 16
			local p = part(m, BALL, Vector3.new(1.4, 9.4 - rank * 2.0, 3.8 - rank * 0.6),
				CFrame.new(math.cos(a) * rr, 9.0 + rank * 1.8, math.sin(a) * rr) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-lean)),
				(k % 2 == 0) and PET or PET_D, SLATE)
			vein(m, (p.CFrame * CFrame.new(0.7, -3.4, 0)).Position, (p.CFrame * CFrame.new(0.7, 3.6, 0)).Position, 0.6, PET_L, SLATE)
			if rank == 0 then
				local lit = part(m, BALL, Vector3.new(0.5, 6.4, 1.2), p.CFrame * CFrame.new(-0.6, 0, 1.6), LAVA_H, NEON)
				lit.Transparency = 0.25
			end
		end
	end
	local tip = part(m, BALL, Vector3.new(3.0, 4.4, 3.0), CFrame.new(0, 15.6, 0), LAVA_H, NEON)
	tip.Transparency = 0.1
	part(m, BALL, Vector3.new(2.0, 2.6, 2.0), CFrame.new(0, 17.6, 0), LAVA_H, NEON)
	-- the sepals, charred, and cinders dropped round the stalk
	ring(m, Vector3.new(0, 5.6, 0), 3.4, 6, 2.4, { PET_D, C(58, 48, 46) }, 8401, SLATE, 0.6, 0.7)
	ring(m, Vector3.new(0, 0.6, 0), 5.4, 8, 1.4, { PET_D, STONE_D, OUT }, 8402, PEBBLE, 0.3, 0.6)
	embers(m, 4.4, 12, 22, 5, 8403)
end

function Volcano.seeds.SulfurSeed(m)
	-- a sulphur nugget: a yellow lump, crusted, with needles already
	-- sprouting from its crown and the sour gas leaking out between them
	local A, B, CRUST = C(232, 206, 76), C(178, 150, 44), C(120, 100, 34)
	local NEEDLE, NEEDLE_L, GAS = C(246, 228, 130), C(252, 244, 190), C(186, 240, 108)
	local cf = CFrame.new(0, 5.8, 0) * CFrame.Angles(0, 0.3, math.rad(6))
	kernel(m, cf, 6.2, 5.0, 5.6, A, B, C(244, 226, 128), SLATE)
	for k = 1, 4 do
		local a = k * 1.6
		part(m, BALL, Vector3.new(3.6, 2.6, 3.2), cf * CFrame.new(math.cos(a) * 4.0, 1.0 + (k % 2) * 1.2, math.sin(a) * 3.6) * CFrame.Angles(0, -a, 0), (k % 2 == 0) and B or CRUST, SLATE)
	end
	freckle(m, cf, 6.3, 5.1, 5.7, 12, 1.0, { CRUST, B }, 8501, SLATE, { -0.5, 0.6 })
	-- the needles: tapering tubes fanning off the crown, pale tips
	local r = Random.new(8502)
	for k = 0, many(8, 5) - 1 do
		local a = (k / 8) * math.pi * 2 + r:NextNumber(-0.2, 0.2)
		local el = r:NextNumber(0.5, 1.2)
		local len = r:NextNumber(4.4, 7.4)
		local dir = Vector3.new(math.cos(a) * math.cos(el), math.sin(el), math.sin(a) * math.cos(el))
		local from = cf:PointToWorldSpace(Vector3.new(math.cos(a) * 2.6, 3.4, math.sin(a) * 2.4))
		tube(m, { from, from + dir * (len * 0.55), from + dir * len }, 1.6, 0.6, NEEDLE, A, GLASS)
		part(m, BALL, Vector3.new(0.7, 0.7, 1.6), CFrame.lookAt(from + dir * (len + 0.5), from + dir * (len + 2)), NEEDLE_L, GLASS)
	end
	-- green stain running down from the crown, and gas above it
	for k = 1, many(3, 2) do
		local a = k * 2.0 + 0.4
		vein(m, cf:PointToWorldSpace(Vector3.new(math.cos(a) * 3.0, 3.6, math.sin(a) * 2.8)), cf:PointToWorldSpace(Vector3.new(math.cos(a + 0.2) * 6.0, -0.4, math.sin(a + 0.2) * 5.4)), 0.8, C(150, 176, 60), SLATE)
	end
	for i = 1, many(4, 2) do
		local p = part(m, BALL, Vector3.new(2.0 + i * 0.6, 1.8 + i * 0.5, 2.0 + i * 0.6), CFrame.new(r:NextNumber(-1.5, 1.5), 12 + i * 2.2, r:NextNumber(-1.5, 1.5)), GAS, NEON)
		p.Transparency = 0.66 + i * 0.06
	end
	ring(m, Vector3.new(0, 0.6, 0), 6.2, 9, 1.6, { B, CRUST, STONE_D }, 8503, PEBBLE, 0.3, 0.6)
end

function Volcano.seeds.MagmaSeed(m)
	-- a lava fruit: more lava than stone, three plates of crust floating on
	-- the glow with the seams wide open, the stalk it hung by charred to a
	-- stub, and a drip already running off it to a pool
	local core = part(m, BALL, Vector3.new(11, 12.4, 11), CFrame.new(0, 7.4, 0), LAVA, NEON)
	core.Transparency = 0.08
	local hotc = part(m, BALL, Vector3.new(6.4, 7.4, 6.4), CFrame.new(0, 7.4, 0), LAVA_H, NEON)
	hotc.Transparency = 0.05
	local r = Random.new(8601)
	for i = 1, many(9, 5) do
		local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(-0.8, 0.9))
		local ce = math.cos(e)
		local sz = r:NextNumber(3.6, 5.4)
		part(m, BALL, Vector3.new(sz, sz * 0.5, sz * 0.9),
			CFrame.new(math.cos(a) * ce * 5.4, 7.4 + math.sin(e) * 6.0, math.sin(a) * ce * 5.4) * CFrame.Angles(e, -a, r:NextNumber(-0.3, 0.3)),
			(i % 3 == 0) and STONE_D or STONE, SLATE)
	end
	for _ = 1, many(6, 3) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.6, 0.7)
		local ce = math.cos(e)
		local v = vein(m, Vector3.new(math.cos(a) * ce * 5.5, 7.4 + math.sin(e) * 6.1, math.sin(a) * ce * 5.5),
			Vector3.new(math.cos(a + 0.5) * ce * 5.5, 7.4 + math.sin(e) * 6.1 + r:NextNumber(-1.5, 1.5), math.sin(a + 0.5) * ce * 5.5), 0.9, LAVA_H, NEON)
		if v then v.Transparency = 0.1 end
	end
	tube(m, { Vector3.new(0, 13.0, 0), Vector3.new(0.6, 15.4, 0.4), Vector3.new(1.8, 17.0, 1.0) }, 1.8, 1.0, C(46, 38, 40), C(28, 22, 24), WOOD)
	part(m, BALL, Vector3.new(3.4, 1.6, 3.4), CFrame.new(0, 13.2, 0), STONE_D, SLATE)
	drip(m, Vector3.new(4.4, 6.0, 3.0), Vector3.new(6.4, 0.8, 4.4), 1.4, 8602)
	ring(m, Vector3.new(0, 0.6, 0), 5.8, 8, 1.6, { STONE_D, LAVA_C, OUT }, 8603, PEBBLE, 0.3, 0.6)
	embers(m, 5.0, 12, 22, 7, 8604)
end

function Volcano.seeds.PhoenixSeed(m)
	-- the egg: gold, in a nest of charred twigs, cracks of fire across the
	-- shell and the white heat showing at the widest one; three feathers the
	-- parent left, gold with a lit quill
	local GOLD, GOLD_D, GOLD_L, WHITE = C(238, 176, 72), C(176, 118, 38), C(250, 224, 158), C(255, 238, 190)
	-- the nest first: twigs laid round in a ring, two layers
	for layer = 0, 1 do
		local n = many(12, 7)
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + layer * 0.3
			local from = Vector3.new(math.cos(a) * 7.0, 1.2 + layer * 1.6, math.sin(a) * 7.0)
			local to = Vector3.new(math.cos(a + 1.0) * 7.2, 1.8 + layer * 1.6, math.sin(a + 1.0) * 7.2)
			tube(m, { from, from:Lerp(to, 0.5) + Vector3.new(0, 0.6, 0), to }, 1.5, 1.1, (k % 2 == 0) and C(88, 62, 44) or C(58, 40, 30), C(46, 34, 28), WOOD)
		end
	end
	part(m, BALL, Vector3.new(10, 2.4, 10), CFrame.new(0, 1.8, 0), C(58, 40, 30), WOOD)
	local cf = CFrame.new(0, 9.0, 0) * CFrame.Angles(0, 0.4, math.rad(6))
	kernel(m, cf, 5.0, 6.8, 5.0, GOLD, GOLD_D, GOLD_L, METAL)
	-- the cracks, and the heat behind the widest
	local r = Random.new(8701)
	for k = 1, many(5, 3) do
		local a = r:NextNumber(0, math.pi * 2)
		local e0 = r:NextNumber(-0.4, 0.4)
		local v = vein(m, cf:PointToWorldSpace(Vector3.new(math.cos(a) * 4.8, e0 * 6.4, math.sin(a) * 4.8)),
			cf:PointToWorldSpace(Vector3.new(math.cos(a + 0.5) * 4.6, (e0 + r:NextNumber(0.25, 0.5)) * 6.4, math.sin(a + 0.5) * 4.6)), 0.7, LAVA_H, NEON)
		if v then v.Transparency = 0.15 end
	end
	local heat = part(m, BALL, Vector3.new(2.4, 3.4, 1.4), cf * CFrame.new(1.4, 1.0, 4.6) * CFrame.Angles(0, 0, 0.5), WHITE, NEON)
	heat.Transparency = 0.1
	-- feathers against the nest
	for k = 1, 3 do
		local a = k * 2.0 + 0.6
		local fe = CFrame.new(math.cos(a) * 6.6, 3.6, math.sin(a) * 6.6) * CFrame.Angles(0, -a, math.rad(-50)) * CFrame.Angles(math.rad(10), 0, 0)
		part(m, BALL, Vector3.new(0.6, 7.4, 2.4), fe, (k % 2 == 0) and GOLD or GOLD_L, METAL)
		vein(m, (fe * CFrame.new(0.35, -3.4, 0)).Position, (fe * CFrame.new(0.35, 3.2, 0)).Position, 0.4, LAVA_H, NEON)
		for b = 1, many(4, 2) do
			local t = (b - 0.5) / 4
			part(m, BALL, Vector3.new(0.4, 0.4, 2.2), fe * CFrame.new(0.3, -2.6 + t * 5.4, 0) * CFrame.Angles(math.rad(-30 + t * 20), 0, 0), GOLD_D, METAL)
		end
	end
	embers(m, 5.4, 14, 24, 8, 8702, C(255, 226, 150), LAVA_H)
end

function Volcano.seeds.CoreSeed(m)
	-- rarest in the game: a shard of the mountain's heart, shaped like one —
	-- two lobes and a point — white inside, crust on it in plates with the
	-- seams alight, a hoop of gold round it, and it burns
	local PLATE, PLATE_D, PLATE_L = C(42, 36, 44), C(24, 20, 26), C(64, 56, 68)
	local WHITE, HOT = C(255, 236, 190), C(255, 152, 52)
	local GOLD, GOLD_D = C(240, 190, 92), C(172, 124, 48)
	local HC = Vector3.new(0, 9.4, 0)
	local body = part(m, BALL, Vector3.new(8.4, 9.0, 7.4), CFrame.new(HC), LAVA, NEON)
	body.Transparency = 0.1
	for sd = -1, 1, 2 do
		local lobe = part(m, BALL, Vector3.new(5.4, 5.4, 4.8), CFrame.new(HC + Vector3.new(sd * 2.6, 3.0, 0)), HOT, NEON)
		lobe.Transparency = 0.1
	end
	local pt = part(m, BALL, Vector3.new(4.8, 5.0, 4.2), CFrame.new(HC + Vector3.new(0, -3.4, 0)), LAVA, NEON)
	pt.Transparency = 0.1
	local pt2 = part(m, BALL, Vector3.new(2.4, 3.2, 2.2), CFrame.new(HC + Vector3.new(0, -6.2, 0)), WHITE, NEON)
	pt2.Transparency = 0.1
	local kern = part(m, BALL, Vector3.new(3.6, 4.4, 3.2), CFrame.new(HC), WHITE, NEON)
	kern.Transparency = 0.05
	-- the one lamp a seed in this game carries, and it is a small one
	glow(kern, HOT, 14, 0.8)
	local r = Random.new(8801)
	local function plates(cen, rx, ry, rz, count, band)
		for i = 1, many(count, math.floor(count * 0.5)) do
			local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(band[1], band[2]))
			local ce = math.cos(e)
			local sz = r:NextNumber(0.4, 0.62)
			part(m, BALL, Vector3.new(rx * sz * 1.4, ry * sz * 0.5, rz * sz * 1.4),
				CFrame.new(cen + Vector3.new(math.cos(a) * ce * rx, math.sin(e) * ry, math.sin(a) * ce * rz)) * CFrame.Angles(e, -a, r:NextNumber(-0.3, 0.3)),
				(i % 4 == 0) and PLATE_L or ((i % 3 == 0) and PLATE_D or PLATE), SLATE)
		end
	end
	plates(HC, 4.3, 4.6, 3.8, 12, { -0.5, 0.5 })
	plates(HC + Vector3.new(2.6, 3.0, 0), 2.8, 2.8, 2.5, 5, { -0.2, 1 })
	plates(HC + Vector3.new(-2.6, 3.0, 0), 2.8, 2.8, 2.5, 5, { -0.2, 1 })
	plates(HC + Vector3.new(0, -3.4, 0), 2.5, 2.6, 2.2, 4, { -1, 0.3 })
	for _ = 1, many(8, 4) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.6, 0.5)
		local ce = math.cos(e)
		local v = vein(m, Vector3.new(math.cos(a) * ce * 4.2, HC.Y + math.sin(e) * 4.5, math.sin(a) * ce * 3.7),
			Vector3.new(math.cos(a + 0.5) * ce * 4.2, HC.Y + math.sin(e) * 4.5 + r:NextNumber(-1.2, 1.2), math.sin(a + 0.5) * ce * 3.7), 0.7, LAVA_H, NEON)
		if v then v.Transparency = 0.15 end
	end
	-- flames out of the cleft
	for k = 0, many(4, 2) - 1 do
		local a = (k / 4) * math.pi * 2
		local base = HC + Vector3.new(math.cos(a) * 0.8, 4.4, math.sin(a) * 0.8)
		local d = Vector3.new(math.cos(a) * 0.3, 1, math.sin(a) * 0.3).Unit
		local lick = part(m, BALL, Vector3.new(1.2, 1.2, 3.4), CFrame.lookAt(base + d * 1.7, base + d * 3.4), (k % 2 == 0) and HOT or LAVA_H, NEON)
		lick.Transparency = 0.24
	end
	-- the hoop of gold, tilted, built as a loop of tube (a cylinder is a disc)
	local ax = CFrame.Angles(0, math.rad(30), math.rad(62))
	local pts = {}
	for i = 0, 20 do
		local a = (i / 20) * math.pi * 2
		pts[i + 1] = (CFrame.new(HC) * ax * CFrame.new(0, math.cos(a) * 8.0, math.sin(a) * 8.0)).Position
	end
	tube(m, pts, 1.1, 1.1, GOLD, GOLD_D, METAL)
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2 + 0.5
		local at = (CFrame.new(HC) * ax * CFrame.new(0, math.cos(a) * 8.0, math.sin(a) * 8.0)).Position
		part(m, BALL, Vector3.new(1.6, 1.9, 1.4), CFrame.new(at) * CFrame.Angles(a, 0.5, 0), (k == 1) and GOLD or PLATE_D, (k == 1) and METAL or SLATE)
	end
	-- the crust it lies on, cracked, and embers
	part(m, BALL, Vector3.new(11, 2.2, 10), CFrame.new(0, 0.9, 0), PLATE_D, SLATE)
	ring(m, Vector3.new(0, 1.4, 0), 4.6, 8, 1.5, { PLATE, PLATE_L, HOT }, 8802, PEBBLE, 0.3, 0.6)
	embers(m, 6.0, 14, 24, 10, 8803, WHITE, HOT)
end

----------------------------------------------------------------
-- Plants
----------------------------------------------------------------

function Volcano.plants.EmberShrub(m)
	local WOODC, WOODC_D = C(52, 42, 40), C(34, 28, 28)
	local SCALE, SCALE_D = C(58, 44, 40), C(38, 30, 28)
	crustFloor(m, 10, 8110, 7)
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
			-- charred leaf scales down the twig, four to a twig: two left
			-- the bush a rack of bare sticks with lamps on
			for lf = 1, many(4, 2) do
				local la = ta + (lf - 2.5) * 0.9
				local at = top:Lerp(tip, 0.16 + lf * 0.18)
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
		drip(m, Vector3.new(math.cos(a) * 7.4, 20, math.sin(a) * 7.4), Vector3.new(math.cos(a) * 8.8, 5, math.sin(a) * 8.8), 2.0, 8113 + k)
	end
	-- leaves the bush has already dropped, charred at the edges and still
	-- lit along the midrib, and the coals with them
	for k = 1, many(7, 3) do
		local a = k * 1.75 + 0.3
		local d = 4.4 + (k % 3) * 1.8
		local at = Vector3.new(math.cos(a) * d, 10 * 0.22 + 10 * 0.35 * math.sqrt(1 - (d / 10) ^ 2) + 0.3, math.sin(a) * d)
		local cf = CFrame.new(at) * CFrame.Angles(0, k * 1.3, math.rad((k % 2) * 8 - 4))
		part(m, BALL, Vector3.new(2.4, 0.7, 4.4), cf, (k % 2 == 0) and SCALE or SCALE_D, SLATE)
		local v = vein(m, (cf * CFrame.new(0, 0.4, 1.8)).Position, (cf * CFrame.new(0, 0.4, -1.8)).Position, 0.5, LAVA_C, NEON)
		if v then v.Transparency = 0.3 end
	end
	-- a beetle with a hot shell walking the crust, which is what lives here
	local bt = Vector3.new(6.4, 5.6, -3.4)
	part(m, BALL, Vector3.new(2.2, 1.4, 3.0), CFrame.new(bt) * CFrame.Angles(0, 0.5, 0), STONE_D, SLATE)
	local bs = part(m, BALL, Vector3.new(1.4, 0.9, 2.0), CFrame.new(bt + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0.5, 0), LAVA_C, NEON)
	bs.Transparency = 0.2
	ring(m, Vector3.new(0, 4.6, 0), 8.4, many(11, 4), 2.4, { LAVA_C, STONE_D, OUT }, 8114, PEBBLE, 0.8, 0.6)
	speck(m, Vector3.new(0, 26, 0), 11, 10, many(12, 4), 1.0, { LAVA_H, LAVA }, 8115, NEON)
	embers(m, 12, 10, 42, 20, 8112)
end

function Volcano.plants.AshPalm(m)
	local BARK, BARK_D = C(112, 106, 104), C(72, 68, 70)
	local FROND, FROND_D = C(158, 150, 148), C(112, 106, 106)
	local SCAR = C(132, 126, 124)
	crustFloor(m, 10, 8210, 5)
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

	-- the root boss: a palm stands on a mat of cord roots, and a trunk that
	-- meets the crust as a pipe reads as a post
	part(m, BALL, Vector3.new(14, 6, 14), CFrame.new(0, 4.2, 0), BARK_D, SLATE)
	for k = 0, many(12, 6) - 1 do
		local a = (k / 12) * math.pi * 2 + 0.2
		local d = 5.4 + (k % 3) * 1.6
		tube(m, { Vector3.new(math.cos(a) * 4.4, 6.2, math.sin(a) * 4.4), Vector3.new(math.cos(a) * d, 4.6, math.sin(a) * d), Vector3.new(math.cos(a) * (d + 2.4), 3.4, math.sin(a) * (d + 2.4)) },
			1.8, 0.9, (k % 2 == 0) and BARK or BARK_D, SCAR, SLATE)
	end
	local crown = spine[10]
	part(m, BALL, Vector3.new(13, 9, 13), CFrame.new(crown), BARK_D, SLATE)
	part(m, BALL, Vector3.new(9.6, 7.4, 9.6), CFrame.new(crown + Vector3.new(0, 3.2, 0)), BARK, SLATE)
	-- the boot: stubs of last season's fronds still clasping the crown
	ring(m, crown + Vector3.new(0, -2.6, 0), 7.2, many(9, 5), 4.4, { BARK_D, BARK, SCAR }, 8214, SLATE, 2.2, 0.7)

	for f = 0, 8 do
		local yaw = (f / 9) * math.pi * 2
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

	-- dead fronds hanging down the trunk under the crown: a palm keeps its
	-- last season's leaves as a brown skirt before they drop
	for f = 1, many(4, 2) do
		local yaw = f * 1.6 + 0.4
		local from = crown + Vector3.new(math.cos(yaw) * 5.4, -3.0, math.sin(yaw) * 5.4)
		local pts = { from, from + Vector3.new(math.cos(yaw) * 5, -7, math.sin(yaw) * 5), from + Vector3.new(math.cos(yaw) * 6, -17, math.sin(yaw) * 6) }
		tube(m, pts, 2.2, 0.8, C(96, 84, 72), C(76, 66, 58), SLATE)
		for i = 1, many(4, 2) do
			local at = pts[2]:Lerp(pts[3], i / 5)
			for sd = -1, 1, 2 do
				local d = Vector3.new(math.cos(yaw + sd * 0.9), -0.7, math.sin(yaw + sd * 0.9)).Unit
				part(m, BALL, Vector3.new(2.2, 0.7, 6.4), CFrame.lookAt(at + d * 3.2, at + d * 6.4), (i % 2 == 0) and C(112, 98, 84) or C(92, 80, 68), SLATE)
			end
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
	ring(m, Vector3.new(0, 4.4, 0), 8.8, many(9, 4), 3.0, { ASH_M, BARK_D, SCAR }, 8216, PEBBLE, 0.8, 0.5)
	-- a fallen seed cluster gone cold, and drifts of ash banked against the roots
	for k = 1, many(4, 2) do
		part(m, BALL, Vector3.new(2.8, 3.2, 2.8), CFrame.new(7.4 + (k % 2) * 1.6, 5.0, 4 + k * 1.2), (k % 2 == 0) and STONE_D or OUT, SLATE)
	end
	for k = 1, many(5, 3) do
		local a = k * 1.25 + 0.6
		local d = 6.4 + (k % 2) * 1.8
		part(m, BALL, Vector3.new(4.4, 1.2, 3.4), CFrame.new(math.cos(a) * d, 10 * 0.22 + 10 * 0.35 * math.sqrt(1 - (d / 10) ^ 2) + 0.2, math.sin(a) * d) * CFrame.Angles(0, -a, 0), ASH_L, SLATE)
	end
	for i = 1, many(16, 6) do
		local p = part(m, BALL, Vector3.new(r:NextNumber(1.6, 3.0), r:NextNumber(1.6, 3.0), r:NextNumber(1.6, 3.0)),
			CFrame.new(r:NextNumber(-18, 18), r:NextNumber(10, 56), r:NextNumber(-18, 18)), ASH_L, SLATE)
		p.Transparency = 0.4 + (i % 4) * 0.08
	end
	speck(m, Vector3.new(0, 40, 0), 20, 16, many(12, 4), 1.1, { ASH_L, LAVA_H }, 8218, SLATE)
end

function Volcano.plants.BasaltColumn(m)
	local A, B, D = C(56, 52, 62), C(76, 70, 84), C(36, 32, 40)
	local STAIN, STAIN_D = C(196, 184, 132), C(150, 140, 104)
	crustFloor(m, 14, 8310, 8)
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
	-- olivine: green glass crystals in the joints of the three biggest
	-- columns, the one colour basalt actually carries
	for ci = 1, 3 do
		local cl = cols[ci]
		local x, z, rad = cl[1], cl[2], cl[4]
		for k = 1, many(4, 2) do
			local ga = k * 1.6 + ci
			local gy = 3 + 8 * (1 + (k % 2)) + 0.4
			local gl = part(m, BALL, Vector3.new(1.4, 1.0, 1.6), CFrame.new(x + math.cos(ga) * rad * 1.02, gy, z + math.sin(ga) * rad * 1.02) * CFrame.Angles(0, -ga, 0), C(150, 196, 96), GLASS)
			gl.Transparency, gl.Reflectance = 0.2, 0.3
		end
	end
	-- a salamander on the warm stone, black with the lit stripe its kind wears
	local sal = CFrame.new(cols[2][1] + 2, 3 + cols[2][3] + 2.6 + 1.0, cols[2][2] - 1) * CFrame.Angles(0, 0.7, 0)
	part(m, BALL, Vector3.new(6.4, 1.6, 2.2), sal, C(30, 26, 30), SLATE)
	part(m, BALL, Vector3.new(2.2, 1.4, 1.8), sal * CFrame.new(3.6, 0.2, 0), C(30, 26, 30), SLATE)
	part(m, BALL, Vector3.new(4.0, 0.9, 0.9), sal * CFrame.new(-5.0, 0, 0.4) * CFrame.Angles(0, 0.3, 0), C(30, 26, 30), SLATE)
	local stripe = part(m, BALL, Vector3.new(5.4, 0.6, 0.8), sal * CFrame.new(0, 0.7, 0), LAVA_H, NEON)
	stripe.Transparency = 0.2
	for sd = -1, 1, 2 do
		for lg = -1, 1, 2 do
			part(m, BALL, Vector3.new(0.7, 0.7, 2.2), sal * CFrame.new(lg * 1.8, -0.6, sd * 1.4) * CFrame.Angles(0, sd * 0.6, 0), C(30, 26, 30), SLATE)
		end
	end
	-- a trickle of lava between the two tallest columns, pooling in the joint
	drip(m, Vector3.new(6, 30, -4), Vector3.new(7.4, 6, -5), 1.8, 8330)
	-- drums that toppled, lying radially with their hot faces showing
	for d2 = 1, many(3, 1) do
		local a = d2 * 2.1
		local px, pz = math.cos(a) * 24, math.sin(a) * 24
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
	ring(m, Vector3.new(0, 4.6, 0), 21, many(16, 6), 3.4, { A, B, D }, 8313, PEBBLE, 1.2, 0.7)
	speck(m, Vector3.new(0, 26, 0), 20, 18, many(14, 5), 1.3, { ASH_L, LAVA_H }, 8314, SLATE)
	embers(m, 20, 12, 52, 20, 8311)
end

function Volcano.plants.CinderFlower(m)
	local PET, PET_D, PET_L = C(102, 44, 44), C(64, 28, 32), C(146, 66, 54)
	local STEMC, STEMC_D = C(58, 48, 46), C(42, 34, 34)
	local LEAF, LEAF_D = C(56, 40, 36), C(38, 28, 26)
	crustFloor(m, 11.5, 8410, 7)
	-- blooms of curled slag with a molten centre, four of them at four ages,
	-- the small ones drawn in onto the crust itself: at ten and eleven out
	-- on a ten-stud floor they stood on the pad, not the rock
	local blooms = { { 0, 0, 42, 1.0 }, { -7.4, 4.6, 29, 0.72 }, { 6.6, -5.8, 24, 0.6 }, { 2.6, 7.8, 18, 0.48 } }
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
		for g = 1, many(5, 3) do
			local a0 = g * 2.4 + bi
			local t = 0.16 + g * 0.13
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
		local bx, bz = x + math.cos(ba) * 4.4 * s, z + math.sin(ba) * 4.4 * s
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
		ring(m, Vector3.new(x, 4.6, z), 6 * s + 2, many(7, 3), 2.6 * s, { PET_D, PET, STONE_D }, 8460 + bi, PEBBLE, 0.6, 0.45)
		-- ash on the upper petals, where it settles out of the air
		if bi <= 2 then
			for k = 1, many(4, 2) do
				local aa = k * 1.5 + bi
				part(m, BALL, Vector3.new(2.4 * s, 0.6, 1.8 * s), CFrame.new(x + math.cos(aa) * 6 * s, cy + 3.6, z + math.sin(aa) * 6 * s) * CFrame.Angles(0, -aa, math.rad(-20)), ASH_L, SLATE)
			end
		end
		speck(m, Vector3.new(x, cy + 8, z), 11 * s, 7, many(8, 3), 1.1 * s, { LAVA_H, LAVA }, 8470 + bi, NEON)
		embers(m, 10 * s, cy + 6, cy + 22, 6, 8430 + bi)
	end
end

function Volcano.plants.SulfurBloom(m)
	local A, B, CRUST = C(232, 206, 76), C(178, 150, 44), C(120, 100, 34)
	local A_L = C(246, 228, 120)
	local GAS = C(186, 240, 108)
	local NEEDLE, NEEDLE_L, NEEDLE_D = C(246, 228, 130), C(252, 244, 190), C(214, 190, 88)
	crustFloor(m, 10, 8510, 4)
	-- A sulphur FLOWER: a low fumarole cone of rounded, terraced deposits,
	-- and out of its mouth a rosette of crystal needles opening like petals
	-- — the bloom. Everything is a rounded mass or a tapering needle now;
	-- the second pass built the cone from courses of blocks and stuck the
	-- needles straight up out of it, and it read as a heap of cheese with
	-- chips in it.
	local r = Random.new(8511)
	local H = 4
	for row = 0, 4 do
		local t = row / 4
		local rad = 12.4 - t * 7.6
		local y = 4 + row * 3.4
		-- a filled lens first, so the terrace has no holes, then the lumps
		part(m, BALL, Vector3.new(rad * 2 + 2.4, 4.0, rad * 2 + 2.4), CFrame.new(0, y - 0.4, 0), B, SLATE)
		local n = many(math.max(6, math.floor(rad * 0.95)), 5)
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + row * 0.5 + r:NextNumber(-0.12, 0.12)
			local sz = 5.6 - t * 1.8 + r:NextNumber(0, 1.8)
			part(m, BALL, Vector3.new(sz, sz * 0.62, sz * 0.9),
				CFrame.new(math.cos(a) * rad, y, math.sin(a) * rad) * CFrame.Angles(0, -a, r:NextNumber(-0.2, 0.2)),
				((k + row) % 3 == 0) and CRUST or ((k % 2 == 0) and A or B), SLATE)
		end
		H = y
	end
	-- stains running down the cone from the mouth, yellow and the acid green
	-- of the gas, and small needles sprouting from the terraces all over
	for k = 1, many(9, 4) do
		local a = (k / 9) * math.pi * 2 + 0.3
		local r0, r1 = 4.6, 12.0 - (k % 3) * 1.4
		vein(m, Vector3.new(math.cos(a) * r0, H + 1.6, math.sin(a) * r0),
			Vector3.new(math.cos(a + 0.16) * r1, 5.4 + (k % 3) * 2.2, math.sin(a + 0.16) * r1),
			1.1 + (k % 2) * 0.5, (k % 2 == 0) and C(214, 190, 60) or C(150, 176, 60), SLATE)
	end
	for _ = 1, many(22, 8) do
		local a = r:NextNumber(0, math.pi * 2)
		local row = r:NextInteger(0, 3)
		local rad = 12.4 - (row / 4) * 7.6 + r:NextNumber(-1.5, 1.5)
		local at = Vector3.new(math.cos(a) * rad, 4 + row * 3.4 + 1.4, math.sin(a) * rad)
		local d = Vector3.new(math.cos(a) * 0.5, 1, math.sin(a) * 0.5).Unit
		limb(m, at, at + d * r:NextNumber(1.6, 3.4), r:NextNumber(0.6, 1.1), (r:NextNumber() > 0.5) and NEEDLE or NEEDLE_D, GLASS)
	end
	-- the mouth: a dark throat with the heat showing, and a rim of crust
	local MY = H + 2.2
	part(m, CYL, Vector3.new(2.6, 11, 11), CFrame.new(0, MY, 0) * CFrame.Angles(0, 0, math.rad(90)), C(64, 54, 20), SLATE)
	local hot = part(m, CYL, Vector3.new(2.0, 7.8, 7.8), CFrame.new(0, MY + 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), LAVA_C, NEON)
	hot.Transparency = 0.24
	ring(m, Vector3.new(0, MY + 1.0, 0), 6.2, many(10, 5), 2.8, { CRUST, B, A }, 8512, SLATE, 1.0, 0.7)

	-- THE BLOOM: three ranks of needles fanning out of the mouth like the
	-- petals of a flower — the outer rank leaning out low, the inner rank
	-- standing nearly upright — each needle a tapering tube ending in a
	-- pale tip, some with a second needle branching off them
	local ranks = { { 15, 13, 0.32 }, { 11, 10, 0.72 }, { 7, 7.4, 1.12 } }
	for ri, rk in ipairs(ranks) do
		local n = many(rk[1], 6)
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + ri * 0.45
			local el = rk[3] + r:NextNumber(-0.12, 0.12)
			local len = rk[2] * r:NextNumber(0.85, 1.15)
			local dir = Vector3.new(math.cos(a) * math.cos(el), math.sin(el), math.sin(a) * math.cos(el))
			local from = Vector3.new(math.cos(a) * (4.2 - ri * 0.9), MY + 0.6 + ri * 0.5, math.sin(a) * (4.2 - ri * 0.9))
			local dia = 2.4 - ri * 0.4
			tube(m, { from, from + dir * (len * 0.55), from + dir * len }, dia, dia * 0.45, NEEDLE, A, GLASS)
			part(m, BALL, Vector3.new(dia * 0.5, dia * 0.5, 2.6), CFrame.lookAt(from + dir * (len + 0.8), from + dir * (len + 3)), NEEDLE_L, GLASS)
			-- a facet flash down the needle's lit side
			part(m, BALL, Vector3.new(dia * 0.3, dia * 0.3, len * 0.5), CFrame.lookAt(from + dir * (len * 0.5) + Vector3.new(0, dia * 0.35, 0), from + dir * len + Vector3.new(0, dia * 0.35, 0)), NEEDLE_L, GLASS)
			if k % 3 == 0 then
				local bp = from + dir * (len * 0.55)
				local bd = (dir + Vector3.new(math.cos(a + 1.3) * 0.5, 0.35, math.sin(a + 1.3) * 0.5)).Unit
				tube(m, { bp, bp + bd * (len * 0.4) }, dia * 0.55, dia * 0.3, NEEDLE_D, NEEDLE, GLASS)
			end
		end
	end
	-- the heart of the bloom: a lit knob of molten sulphur in the throat
	local heart = part(m, BALL, Vector3.new(4.4, 3.4, 4.4), CFrame.new(0, MY + 1.8, 0), LAVA_H, NEON)
	heart.Transparency = 0.15

	-- a second, smaller vent at the edge, the same cone in miniature, and a
	-- boiling mud pool on the other side: ground this hot does not stay dry
	local sx, sz = 8.4, -6.4
	for row = 0, 2 do
		local rad = 4.4 - row * 1.3
		part(m, BALL, Vector3.new(rad * 2 + 1.6, 2.6, rad * 2 + 1.6), CFrame.new(sx, 4.4 + row * 2.2, sz), B, SLATE)
		for k = 0, many(6, 4) - 1 do
			local a = (k / 6) * math.pi * 2 + row * 0.7
			part(m, BALL, Vector3.new(2.6, 1.6, 2.2), CFrame.new(sx + math.cos(a) * rad, 4.8 + row * 2.2, sz + math.sin(a) * rad) * CFrame.Angles(0, -a, 0),
				((k + row) % 3 == 0) and CRUST or A, SLATE)
		end
	end
	local sHot = part(m, CYL, Vector3.new(1.6, 4.4, 4.4), CFrame.new(sx, 10.4, sz) * CFrame.Angles(0, 0, math.rad(90)), LAVA_C, NEON)
	sHot.Transparency = 0.3
	for k = 0, many(6, 4) - 1 do
		local a = (k / 6) * math.pi * 2
		local d = Vector3.new(math.cos(a) * 0.6, 1, math.sin(a) * 0.6).Unit
		local from = Vector3.new(sx + math.cos(a) * 1.8, 10.4, sz + math.sin(a) * 1.8)
		tube(m, { from, from + d * 4.4 }, 1.2, 0.5, NEEDLE, A, GLASS)
	end
	for i = 1, many(5, 2) do
		local p = part(m, BALL, Vector3.new(r:NextNumber(2.4, 4.4), r:NextNumber(2.0, 3.6), r:NextNumber(2.4, 4.4)),
			CFrame.new(sx + r:NextNumber(-2, 2), 12 + i * 2.4, sz + r:NextNumber(-2, 2)), GAS, NEON)
		p.Transparency = 0.7 + math.min(0.24, i * 0.04)
	end
	part(m, BALL, Vector3.new(12, 1.6, 9.4), CFrame.new(-8.4, 4.6, 6.4), C(126, 112, 52), SLATE)
	for i = 1, many(6, 3) do
		local a = i * 1.9
		local bub = part(m, BALL, Vector3.new(r:NextNumber(1.8, 3.6), r:NextNumber(1.4, 3.0), r:NextNumber(1.8, 3.6)),
			CFrame.new(-8.4 + math.cos(a) * 3.6, 5.0, 6.4 + math.sin(a) * 2.8), C(158, 142, 62), SLATE)
		bub.Transparency = 0.1
	end
	ring(m, Vector3.new(-8.4, 4.8, 6.4), 6.4, many(9, 4), 2.2, { CRUST, C(150, 132, 54), STONE_D }, 8513, PEBBLE, 0.6, 0.6)

	-- gas rolling out of the vent between the needles, and a lower layer
	-- hanging over the ground
	for i = 1, many(14, 6) do
		local d = r:NextNumber(3.4, 7.4)
		local p = part(m, BALL, Vector3.new(d, d * 0.8, d),
			CFrame.new(r:NextNumber(-5, 5), MY + 8 + i * 2.4, r:NextNumber(-5, 5)), GAS, NEON)
		p.Transparency = 0.7 + math.min(0.26, i * 0.018)
	end
	for i = 1, many(6, 3) do
		local a = i * 2.3
		local p = part(m, BALL, Vector3.new(r:NextNumber(5, 8), r:NextNumber(2.4, 4.4), r:NextNumber(5, 8)),
			CFrame.new(math.cos(a) * (9 + i * 0.6), 7 + (i % 3) * 2.4, math.sin(a) * (9 + i * 0.6)), GAS, NEON)
		p.Transparency = 0.78
	end
	ring(m, Vector3.new(0, 4.6, 0), 9.4, many(12, 5), 2.6, { A, B, CRUST }, 8514, PEBBLE, 0.8, 0.6)
	speck(m, Vector3.new(0, 30, 0), 13, 14, many(10, 4), 1.2, { NEEDLE, GAS }, 8515, SLATE)
end

function Volcano.plants.MagmaVine(m)
	local BARK, BARK_D, BARK_L = C(46, 38, 40), C(28, 22, 24), C(72, 60, 58)
	local LEAF, LEAF_D, LEAF_V = C(74, 40, 34), C(48, 26, 24), C(98, 56, 44)
	local ROCK2, ROCK2_D, ROCK2_L = C(44, 40, 48), C(28, 24, 30), C(68, 62, 72)
	crustFloor(m, 12, 8610, 9)
	-- A crag of black rock with a vent near its top, lava pouring from the
	-- vent down a channel on its face into a pool at its foot, and the vine
	-- wound up the crag in three strands, drinking from the lava: heart
	-- leaves with fire in their veins, tendrils, six clusters of lava fruit
	-- hanging where the strands cross, drips off the lowest into the pool.
	-- Slot six of the last biome, and it should look it.
	local crag = { Vector3.new(0, 3, 0), Vector3.new(1.6, 12, -1), Vector3.new(3.6, 22, -2.6), Vector3.new(4.6, 33, -3), Vector3.new(5.2, 42, -2.2), Vector3.new(5.0, 49, -1.4) }
	tube(m, crag, 15, 6.0, ROCK2, ROCK2_D, SLATE)
	local function cragAt(t)
		local f = t * 5
		local i = math.clamp(math.floor(f), 0, 4)
		return crag[i + 1]:Lerp(crag[i + 2], f - i), (15 + (6.0 - 15) * t) * 0.5
	end
	-- the rock in lumps, so the spire is stone and not a pipe
	local rg = Random.new(8613)
	for i = 1, many(22, 9) do
		local t = rg:NextNumber(0.02, 0.96)
		local a = rg:NextNumber(0, math.pi * 2)
		local c, w = cragAt(t)
		local sz = rg:NextNumber(4.4, 7.4)
		part(m, BALL, Vector3.new(sz, sz * rg:NextNumber(0.6, 0.9), sz * 0.8),
			CFrame.new(c + Vector3.new(math.cos(a) * w * 0.9, 0, math.sin(a) * w * 0.9)) * CFrame.Angles(0, -a, rg:NextNumber(-0.3, 0.3)),
			(i % 3 == 0) and ROCK2_L or ((i % 2 == 0) and ROCK2 or ROCK2_D), SLATE)
	end
	-- the crown: a jagged top with the vent glowing in it
	local topC = crag[6]
	for k = 0, many(6, 3) - 1 do
		local a = (k / 6) * math.pi * 2
		part(m, BALL, Vector3.new(3.0, 5 + (k % 3) * 2, 2.6),
			CFrame.new(topC + Vector3.new(math.cos(a) * 3.0, 2 + (k % 3), math.sin(a) * 3.0)) * CFrame.Angles(0, -a, math.rad((k % 2 == 0) and 12 or -12)), ROCK2_D, SLATE)
	end
	local vent = part(m, BALL, Vector3.new(6.4, 4.4, 6.4), CFrame.new(topC + Vector3.new(0, 1.4, 0)), LAVA_H, NEON)
	vent.Transparency = 0.1
	-- THE LAVA FALL: out of the vent, over the lip, down the face that looks
	-- at the viewer, widening into a pool at the foot
	local fall = {}
	for i = 0, 6 do
		local t = i / 6
		local c, w = cragAt(0.96 - t * 0.93)
		fall[i + 1] = c + Vector3.new(0.6 + math.sin(t * 5) * 0.8, 0, w * 0.96 + 0.4)
	end
	fall[1] = topC + Vector3.new(0.4, 2.4, 1.6)
	tube(m, fall, 3.8, 2.6, LAVA, LAVA_C, NEON)
	for i = 1, 6 do
		local a, b = fall[i], fall[i + 1]
		local seg = part(m, BALL, Vector3.new(1.6, 1.2, (b - a).Magnitude * 0.9), CFrame.lookAt(a:Lerp(b, 0.5), b) * CFrame.new(0, 0, 0) * CFrame.new(0, 0.9, 0), LAVA_H, NEON)
		seg.Transparency = 0.06
	end
	part(m, BALL, Vector3.new(6.4, 2.0, 5.0), CFrame.new(topC + Vector3.new(0.4, 2.6, 2.0)), ROCK2_D, SLATE)
	local pool = part(m, BALL, Vector3.new(16, 1.6, 12), CFrame.new(3.6, 4.0, 10.4), LAVA_H, NEON)
	pool.Transparency = 0.06
	part(m, BALL, Vector3.new(19, 1.0, 14.4), CFrame.new(3.6, 3.4, 10.4), LAVA_C, NEON).Transparency = 0.2
	for k = 1, many(5, 2) do
		local a = k * 1.3
		part(m, BALL, Vector3.new(3.4 + (k % 2), 1.0, 2.8), CFrame.new(3.6 + math.cos(a) * 5, 4.6, 10.4 + math.sin(a) * 3.4) * CFrame.Angles(0, a, 0), STONE_D, SLATE)
		local bub = part(m, BALL, Vector3.new(1.8, 1.4, 1.8), CFrame.new(3.6 + math.cos(a + 0.9) * 3.4, 4.9, 10.4 + math.sin(a + 0.9) * 2.6), LAVA_H, NEON)
		bub.Transparency = 0.1
	end
	-- seeps: three thin veins of lava out of cracks on the other faces
	for k = 1, many(3, 2) do
		local a = 2.4 + k * 1.3
		local c0, w0 = cragAt(0.3 + k * 0.15)
		local c1, w1 = cragAt(0.12 + k * 0.1)
		local v = vein(m, c0 + Vector3.new(math.cos(a) * w0, 0, math.sin(a) * w0), c1 + Vector3.new(math.cos(a + 0.3) * w1, 0, math.sin(a + 0.3) * w1), 1.2, LAVA_C, NEON)
		if v then v.Transparency = 0.24 end
	end
	-- the foot of the crag gripped by roots of the vine
	for k = 0, many(6, 3) - 1 do
		local a = (k / 6) * math.pi * 2 + 0.4
		tube(m, { Vector3.new(math.cos(a) * 5.4, 6.4, math.sin(a) * 5.4), Vector3.new(math.cos(a) * 8.4, 4.6, math.sin(a) * 8.4), Vector3.new(math.cos(a) * 11, 3.4, math.sin(a) * 11) },
			2.6, 1.2, (k % 2 == 0) and BARK or BARK_D, BARK_D, WOOD)
	end

	-- THE VINE: three strands spiralling up the crag, lava in their splits
	local leafSites, crossings = {}, {}
	for v = 0, 2 do
		local pts = {}
		for i = 0, 15 do
			local t = i / 15
			local c, w = cragAt(t * 0.94)
			local a = t * 6.2 + v * (math.pi * 2 / 3) + 0.4
			pts[i + 1] = c + Vector3.new(math.cos(a) * (w + 1.6), 0, math.sin(a) * (w + 1.6))
		end
		tube(m, pts, 3.4, 1.8, BARK_L, BARK, WOOD)
		for i = 2, 14, 2 do
			local a, b = pts[i], pts[i + 1]
			local seg = part(m, BALL, Vector3.new(1.4, 1.1, (b - a).Magnitude * 0.7), CFrame.lookAt(a:Lerp(b, 0.5), b) * CFrame.new(0, 0.9, 0), LAVA, NEON)
			seg.Transparency = 0.12
		end
		for i = 3, 15, 2 do
			local c = cragAt((i - 1) / 15 * 0.94)
			local out = Vector3.new(pts[i].X - c.X, 0, pts[i].Z - c.Z).Unit
			leafSites[#leafSites + 1] = { pts[i], out, i + v * 7 }
		end
		for i = 5, 13, 4 do
			local c = cragAt((i - 1) / 15 * 0.94)
			local out = Vector3.new(pts[i].X - c.X, 0, pts[i].Z - c.Z).Unit
			crossings[#crossings + 1] = pts[i] + out * 2.0
			local side = Vector3.new(-out.Z, 0, out.X)
			local tp = {}
			for j = 0, 6 do
				local t = j / 6
				tp[j + 1] = pts[i] + out * (t * 4.4) + side * (math.sin(t * 5) * 1.6) + Vector3.new(0, math.sin(t * 4) * 1.2 - t * 2.2, 0)
			end
			tube(m, tp, 1.1, 0.4, BARK_L, BARK, WOOD)
		end
	end
	-- heart leaves off the vine, charred, the midrib and the veins still lit
	for k, site in ipairs(leafSites) do
		if k % 2 == 1 or many(2, 1) == 2 then
			local at, out, seed = site[1], site[2], site[3]
			local d = (out + Vector3.new(0, -0.35, 0)).Unit
			local cf = CFrame.lookAt(at + d * 3.8, at + d * 8)
			part(m, BALL, Vector3.new(5.4, 0.9, 6.4), cf, (seed % 2 == 0) and LEAF or LEAF_D, SLATE)
			for sd = -1, 1, 2 do
				part(m, BALL, Vector3.new(3.2, 0.9, 3.4), cf * CFrame.new(sd * 1.7, 0.05, 2.1), (seed % 2 == 0) and LEAF or LEAF_D, SLATE)
			end
			part(m, BALL, Vector3.new(1.2, 0.7, 2.6), cf * CFrame.new(0, 0, -3.8), LEAF_V, SLATE)
			local lv = vein(m, (cf * CFrame.new(0, 0.5, 2.8)).Position, (cf * CFrame.new(0, 0.5, -3.0)).Position, 0.7, LAVA_C, NEON)
			if lv then lv.Transparency = 0.3 end
			for sd = -1, 1, 2 do
				local sv = vein(m, (cf * CFrame.new(0, 0.5, 0.6)).Position, (cf * CFrame.new(sd * 2.2, 0.5, -1.6)).Position, 0.45, LAVA_C, NEON)
				if sv then sv.Transparency = 0.4 end
			end
			tube(m, { at, at + d * 1.9 }, 1.0, 0.8, BARK_L, BARK, WOOD)
		end
	end

	-- lava fruit hanging in clusters where the strands cross, each cracked
	-- with the seams lit, one ovary in each cluster still cold
	local function cluster(hang, n, seed)
		limb(m, hang + Vector3.new(0, 3.4, 0), hang, 1.4, BARK_D, WOOD)
		for f = 0, n - 1 do
			local fp = hang + Vector3.new(math.cos(f * 2.1 + seed) * 3.0, -f * 3.4, math.sin(f * 2.1 + seed) * 3.0)
			local fs = 6.6 - f * 0.7
			local fruit = part(m, BALL, Vector3.new(fs, fs * 1.12, fs), CFrame.new(fp), LAVA, NEON)
			fruit.Transparency = 0.12
			part(m, BALL, Vector3.new(fs * 0.6, fs * 0.46, fs * 0.6), CFrame.new(fp + Vector3.new(0, fs * 0.24, 0)), STONE, SLATE)
			part(m, BALL, Vector3.new(fs * 0.46, fs * 0.38, fs * 0.46), CFrame.new(fp + Vector3.new(fs * 0.2, -fs * 0.2, fs * 0.14)), STONE_D, SLATE)
			part(m, BALL, Vector3.new(fs * 0.4, fs * 0.34, fs * 0.42), CFrame.new(fp + Vector3.new(-fs * 0.22, 0, -fs * 0.12)), STONE, SLATE)
			local seam = vein(m, fp + Vector3.new(-fs * 0.36, fs * 0.2, fs * 0.14), fp + Vector3.new(fs * 0.36, -fs * 0.08, -fs * 0.16), 0.9, LAVA_H, NEON)
			if seam then seam.Transparency = 0.08 end
			limb(m, hang + Vector3.new(0, -f * 3.4 + 1.2, 0), fp + Vector3.new(0, fs * 0.5, 0), 0.9, BARK_D, WOOD)
		end
		local ov = hang + Vector3.new(-2.4, -1.2, 2.0)
		part(m, BALL, Vector3.new(3.2, 3.8, 3.2), CFrame.new(ov), C(78, 40, 32), SLATE)
		part(m, BALL, Vector3.new(2.0, 1.6, 2.0), CFrame.new(ov + Vector3.new(0, 1.8, 0)), STONE_D, SLATE)
	end
	for k, hang in ipairs(crossings) do
		if k <= many(#crossings, 4) then
			cluster(hang + Vector3.new(0, -2.0, 0), 2 + (k % 2), 8630 + k)
		end
	end
	-- drips off the lowest fruit, and the glow the whole crag stands in
	if crossings[1] then
		drip(m, crossings[1] + Vector3.new(0, -12, 0), Vector3.new(crossings[1].X * 1.2, 4.6, crossings[1].Z * 1.2), 1.6, 8620)
	end
	ring(m, Vector3.new(0, 4.6, 0), 10.4, many(12, 5), 2.6, { STONE_D, LAVA_C, BARK_D }, 8614, PEBBLE, 0.8, 0.55)
	speck(m, Vector3.new(0, 34, 0), 15, 20, many(16, 6), 1.2, { LAVA_H, LAVA }, 8615, NEON)
	embers(m, 15, 10, 60, 26, 8612)
end

function Volcano.plants.PhoenixTree(m)
	local BARK, BARK_D, BARK_C = C(92, 62, 40), C(58, 38, 26), C(40, 28, 22)
	local GOLD, GOLD_D = C(240, 182, 78), C(178, 122, 42)
	local FLAME, FLAME_H, FLAME_M = C(255, 150, 54), C(255, 232, 168), C(220, 100, 42)
	crustFloor(m, 11, 8710, 7)
	-- THE TRUNK: one curved, tapering tube — not the stack of drums the
	-- `trunk` helper builds, which read as a pile of tyres with plates
	-- between them — with charred bark plates over it, heat in the splits,
	-- and gold bands that follow its taper as hoops, not discs.
	local spine = {}
	for i = 0, 6 do
		local t = i / 6
		spine[i + 1] = Vector3.new(math.sin(t * 1.4) * 5, 3 + t * 45, math.sin(t * 0.9) * 2)
	end
	tube(m, spine, 10.4, 5.4, BARK, BARK_D, WOOD)
	local function trunkAt(t)
		local f = t * 6
		local i = math.clamp(math.floor(f), 0, 5)
		return spine[i + 1]:Lerp(spine[i + 2], f - i), (10.4 + (5.4 - 10.4) * t) * 0.5
	end
	-- root flare, tapered with tubes
	for k = 1, many(7, 4) do
		local a = (k / 7) * math.pi * 2 + 0.3
		tube(m, { Vector3.new(math.cos(a) * 10.4, 3.4, math.sin(a) * 10.4),
			Vector3.new(math.cos(a) * 7.4, 4.6, math.sin(a) * 7.4),
			Vector3.new(math.cos(a) * 4.0, 9.4, math.sin(a) * 4.0) }, 2.6, 5.6, BARK_D, BARK_C, WOOD)
	end
	-- charred plates over the trunk, with the heat still showing between them
	local rb = Random.new(8713)
	for i = 1, many(16, 6) do
		local t = rb:NextNumber(0.06, 0.94)
		local a = rb:NextNumber(0, math.pi * 2)
		local c, w = trunkAt(t)
		part(m, BALL, Vector3.new(rb:NextNumber(3.4, 5.6), rb:NextNumber(2.4, 4.4), rb:NextNumber(2.4, 3.6)),
			CFrame.new(c + Vector3.new(math.cos(a) * w * 0.94, 0, math.sin(a) * w * 0.94)) * CFrame.Angles(0, -a, rb:NextNumber(-0.2, 0.2)),
			(i % 3 == 0) and BARK_C or BARK_D, WOOD)
	end
	for i = 1, many(8, 4) do
		local t = rb:NextNumber(0.08, 0.86)
		local a = rb:NextNumber(0, math.pi * 2)
		local c0, w0 = trunkAt(t)
		local c1, w1 = trunkAt(t + 0.1)
		local v = vein(m, c0 + Vector3.new(math.cos(a) * w0, 0, math.sin(a) * w0),
			c1 + Vector3.new(math.cos(a + 0.6) * w1, 0, math.sin(a + 0.6) * w1), 1.3, LAVA, NEON)
		if v then v.Transparency = 0.24 end
	end
	for b = 0, 4 do
		local t = 0.14 + b * 0.18
		local c, w = trunkAt(t)
		local hoop = {}
		for i = 0, 18 do
			local a = (i / 18) * math.pi * 2
			hoop[i + 1] = c + Vector3.new(math.cos(a) * (w + 0.9), 0, math.sin(a) * (w + 0.9))
		end
		tube(m, hoop, 2.0, 2.0, (b % 2 == 0) and GOLD or GOLD_D, GOLD_D, METAL)
		ring(m, c + Vector3.new(0, 1.2, 0), w + 1.1, many(7, 4), 1.4, { GOLD_D, GOLD }, 8714 + b, METAL, 0, 1)
	end

	local crown = spine[7]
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
	-- Flame canopy: a smaller core, and the flame built as PLUMAGE — every
	-- tuft is a fan of feather-shaped tongues standing up and out of the
	-- core, deep orange at the root and yellow-white at the tip, the way a
	-- phoenix's crest is drawn. The three nested balls of the second pass
	-- were lamps, and eight lamps lit the whole garden.
	for ti, tip in ipairs(tips) do
		local shell = part(m, BALL, Vector3.new(19, 15, 19), CFrame.new(tip + Vector3.new(0, -1.0, 0)), FLAME_M, NEON)
		shell.Transparency = 0.64
		local core = part(m, BALL, Vector3.new(13, 12, 13), CFrame.new(tip), FLAME, NEON)
		core.Transparency = 0.3
		local hot = part(m, BALL, Vector3.new(7, 6.4, 7), CFrame.new(tip + Vector3.new(0, 1.0, 0)), FLAME_H, NEON)
		hot.Transparency = 0.2
		local feathers = many(9, 5)
		for k = 0, feathers - 1 do
			local a = (k / feathers) * math.pi * 2 + ti * 0.4
			local lean = 0.35 + (k % 3) * 0.14
			local d = Vector3.new(math.cos(a) * lean, 1, math.sin(a) * lean).Unit
			local ln = 10 - (k % 3) * 1.6
			local base = tip + Vector3.new(math.cos(a) * 4.4, 1.0, math.sin(a) * 4.4)
			local f1 = part(m, BALL, Vector3.new(2.6, 1.0, ln), CFrame.lookAt(base + d * (ln * 0.5), base + d * ln), FLAME, NEON)
			f1.Transparency = 0.22
			local f2 = part(m, BALL, Vector3.new(1.5, 0.8, ln * 0.62), CFrame.lookAt(base + d * (ln * 0.62), base + d * ln), FLAME_H, NEON)
			f2.Transparency = 0.12
			-- the barbs: three short slivers fanning off the tip of every feather
			for b = -1, 1 do
				local bd = (d + Vector3.new(math.cos(a + 1.57) * b * 0.25, 0.1, math.sin(a + 1.57) * b * 0.25)).Unit
				local barb = part(m, BALL, Vector3.new(0.9, 0.7, 3.4), CFrame.lookAt(base + d * (ln * 0.92) + bd * 1.6, base + d * (ln * 0.92) + bd * 4), FLAME_H, NEON)
				barb.Transparency = 0.2
			end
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
	-- THE FRUIT: pears of gold with a flame for a stalk, hanging under the
	-- crown on their own twigs, the ripe ones split to the white heat inside
	local fr = Random.new(8716)
	for k = 1, many(10, 5) do
		local a = (k / 10) * math.pi * 2 + 0.2
		local from = crown + Vector3.new(math.cos(a) * 12, fr:NextNumber(2, 7), math.sin(a) * 12)
		local at = from + Vector3.new(math.cos(a) * 3.4, -7.4 - (k % 2) * 2.4, math.sin(a) * 3.4)
		tube(m, { from, from:Lerp(at, 0.5) + Vector3.new(0, -0.6, 0), at + Vector3.new(0, 3.6, 0) }, 1.3, 0.9, BARK_D, BARK_C, WOOD)
		part(m, BALL, Vector3.new(4.8, 6.0, 4.8), CFrame.new(at), GOLD, METAL)
		part(m, BALL, Vector3.new(3.6, 3.8, 3.6), CFrame.new(at + Vector3.new(0, 2.6, 0)), GOLD_D, METAL)
		part(m, BALL, Vector3.new(2.0, 1.6, 2.0), CFrame.new(at + Vector3.new(0.8, 1.4, 0.7)), C(252, 226, 150), METAL)
		if k % 3 == 0 then
			local heat = part(m, BALL, Vector3.new(2.2, 3.4, 1.2), CFrame.new(at + Vector3.new(0, -0.6, 2.2)) * CFrame.Angles(0, 0, 0.4), FLAME_H, NEON)
			heat.Transparency = 0.1
			rib(m, at + Vector3.new(-1.4, 1.6, 2.0), at + Vector3.new(1.4, -2.0, 1.8), 0.6, GOLD_D, METAL)
		end
		-- the flame it burns with at its foot, like a wick
		local wick = part(m, BALL, Vector3.new(1.6, 3.0, 1.6), CFrame.new(at + Vector3.new(0, -3.8, 0)), FLAME, NEON)
		wick.Transparency = 0.3
		part(m, BALL, Vector3.new(0.9, 1.6, 0.9), CFrame.new(at + Vector3.new(0, -4.8, 0)), FLAME_H, NEON).Transparency = 0.2
	end
	local topMid = part(m, BALL, Vector3.new(24, 20, 24), CFrame.new(crown + Vector3.new(0, 11, 0)), FLAME_M, NEON)
	topMid.Transparency = 0.66
	local top = part(m, BALL, Vector3.new(16, 15, 16), CFrame.new(crown + Vector3.new(0, 11, 0)), FLAME, NEON)
	top.Transparency = 0.3
	local topHot = part(m, BALL, Vector3.new(8, 8, 8), CFrame.new(crown + Vector3.new(0, 12, 0)), FLAME_H, NEON)
	topHot.Transparency = 0.2
	-- the lamp at a third of its old strength: it lit the neighbours' beds
	glow(topHot, FLAME_H, 22, 0.8)
	-- the crest: tall feathers standing up out of the crown flame
	for k = 0, many(11, 6) - 1 do
		local a = (k / 11) * math.pi * 2
		local d = Vector3.new(math.cos(a) * 0.3, 1, math.sin(a) * 0.3).Unit
		local ln = 14 - (k % 3) * 3
		local base = crown + Vector3.new(math.cos(a) * 5.4, 12, math.sin(a) * 5.4)
		local f1 = part(m, BALL, Vector3.new(3.0, 1.1, ln), CFrame.lookAt(base + d * (ln * 0.5), base + d * ln), FLAME, NEON)
		f1.Transparency = 0.22
		local f2 = part(m, BALL, Vector3.new(1.6, 0.9, ln * 0.6), CFrame.lookAt(base + d * (ln * 0.65), base + d * ln), FLAME_H, NEON)
		f2.Transparency = 0.1
	end
	-- the nest in the crown, with the egg in it: a phoenix tree grows from
	-- one, and carries the next
	local nest = crown + Vector3.new(0, 4.4, 0)
	for k = 0, many(14, 7) - 1 do
		local a = (k / 14) * math.pi * 2
		part(m, BALL, Vector3.new(1.4, 1.2, 6.4), CFrame.new(nest + Vector3.new(math.cos(a) * 5.4, (k % 2) * 0.8, math.sin(a) * 5.4)) * CFrame.Angles(0, -a + 1.2, math.rad(10)),
			(k % 2 == 0) and BARK_D or BARK_C, WOOD)
	end
	part(m, BALL, Vector3.new(9, 2.4, 9), CFrame.new(nest), BARK_C, WOOD)
	local egg = part(m, BALL, Vector3.new(4.4, 5.6, 4.4), CFrame.new(nest + Vector3.new(0, 2.6, 0)), GOLD, METAL)
	local eggHot = part(m, BALL, Vector3.new(2.6, 3.4, 2.6), CFrame.new(nest + Vector3.new(0, 2.8, 0)), FLAME_H, NEON)
	eggHot.Transparency = 0.2
	for k = 1, many(5, 3) do
		local a = k * 1.3
		part(m, BALL, Vector3.new(1.0, 0.7, 1.4), CFrame.new(nest + Vector3.new(math.cos(a) * 2.0, 2.6 + math.sin(k) * 1.4, math.sin(a) * 2.0)) * CFrame.Angles(0, -a, 0), GOLD_D, METAL)
	end
	-- feathers still falling out of the crown, and the ones already on the ground
	for k = 1, many(5, 2) do
		local a = k * 1.4
		local from = crown + Vector3.new(math.cos(a) * 14, 2, math.sin(a) * 14)
		tube(m, { from, from + Vector3.new(math.cos(a) * 2, -9, math.sin(a) * 2),
			from + Vector3.new(math.cos(a) * 4.4, -17, math.sin(a) * 4.4) }, 2.2, 0.9, GOLD, GOLD_D, METAL)
	end
	ring(m, Vector3.new(0, 4.6, 0), 9.4, many(12, 5), 3.2, { GOLD_D, GOLD, BARK_D }, 8715, METAL, 0.8, 0.5)
	-- a bird's own feather lying in the crust, gold vane and a lit quill
	local fe = CFrame.new(6.4, 5.2, 5.4) * CFrame.Angles(0, 0.6, math.rad(8))
	part(m, BALL, Vector3.new(2.6, 0.6, 8.4), fe, GOLD, METAL)
	vein(m, (fe * CFrame.new(0, 0.4, 4.6)).Position, (fe * CFrame.new(0, 0.4, -4.2)).Position, 0.5, FLAME_H, NEON)
	embers(m, 22, 20, 88, 36, 8712, FLAME_H, GOLD)
end

function Volcano.plants.HeartOfFire(m)
	-- The last plant in the game. Everything peaks here: most parts, widest
	-- material range — but NOT the strongest lamp. The second pass lit the
	-- whole garden from one white ball and the model itself was a blot in
	-- its own light; the light is a third of that now and the detail is
	-- where the drama lives.
	local PLATE, PLATE_D, PLATE_L = C(40, 34, 42), C(22, 18, 24), C(64, 56, 68)
	local WHITE, HOT, DEEP = C(255, 236, 190), C(255, 152, 52), C(206, 62, 26)
	local GOLD, GOLD_D, GOLD_L = C(240, 190, 92), C(172, 124, 48), C(252, 226, 150)
	crustFloor(m, 13, 8810, 12)

	-- THE CALDERA: a ring of stone spires round a lava lake, tapering to a
	-- point, no two the same height, each split by a lit crack and standing
	-- in its own rubble. Rounded stone that narrows as it rises — the
	-- standing bricks of the second pass were a Stonehenge built of blocks.
	local sr = Random.new(8813)
	local spires = 14
	for k = 0, spires - 1 do
		local a = (k / spires) * math.pi * 2 + sr:NextNumber(-0.1, 0.1)
		local d = 17 + sr:NextNumber(-1.2, 1.2)
		local h = 12 + (k % 4) * 5 + sr:NextNumber(0, 3)
		local base = Vector3.new(math.cos(a) * d, 3.4, math.sin(a) * d)
		local top = base + Vector3.new(math.cos(a) * 1.6, h, math.sin(a) * 1.6)
		local side = Vector3.new(math.cos(a + 1.57), 0, math.sin(a + 1.57)) * sr:NextNumber(-1.0, 1.0)
		tube(m, { base, base:Lerp(top, 0.5) + side, top }, 7.4 - (k % 3) * 0.7, 2.2, (k % 2 == 0) and PLATE or PLATE_D, PLATE_D, SLATE)
		part(m, BALL, Vector3.new(2.4, 3.0, 2.4), CFrame.new(top + Vector3.new(0, 0.8, 0)), PLATE_L, SLATE)
		-- the crack, on the face that looks into the lake
		local inw = Vector3.new(-math.cos(a), 0, -math.sin(a))
		local c0 = base + inw * 3.2 + Vector3.new(0, 2.0, 0)
		local c1 = base:Lerp(top, 0.62) + inw * 2.0
		local v = vein(m, c0, c0:Lerp(c1, 0.5) + side * 0.4, 1.3, HOT, NEON)
		if v then v.Transparency = 0.26 end
		local v2 = vein(m, c0:Lerp(c1, 0.5) + side * 0.4, c1, 1.0, LAVA_H, NEON)
		if v2 then v2.Transparency = 0.2 end
		-- a shoulder lump and rubble at the foot, and two lit slits on the
		-- outer face, windows onto the fire inside the stone
		part(m, BALL, Vector3.new(4.4, 3.4, 4.0), CFrame.new(base:Lerp(top, 0.35) + Vector3.new(math.cos(a) * 3.0, 0, math.sin(a) * 3.0)), PLATE_L, SLATE)
		for j = 1, 2 do
			local sp = base:Lerp(top, 0.3 + j * 0.22)
			local w = (7.4 - (k % 3) * 0.7) * 0.5 * (1 - (0.3 + j * 0.22) * 0.65)
			local sl = part(m, BALL, Vector3.new(0.9, 2.8, 1.2), CFrame.new(sp + Vector3.new(math.cos(a) * w, 0, math.sin(a) * w)), LAVA_H, NEON)
			sl.Transparency = 0.2
		end
		for j = 1, many(3, 2) do
			local ra = a + sr:NextNumber(-0.5, 0.5)
			local sz = sr:NextNumber(2.0, 4.0)
			part(m, BALL, Vector3.new(sz, sz * 0.6, sz * 0.8), CFrame.new(math.cos(ra) * (d + sr:NextNumber(2, 5)), 4.4, math.sin(ra) * (d + sr:NextNumber(2, 5))) * CFrame.Angles(0, ra, 0),
				(j % 2 == 0) and PLATE_L or PLATE, PEBBLE)
		end
	end
	-- an outer, lower ring of crust hummocks with lava seams between them:
	-- one ring of stones alone reads as a fence
	local outer = many(10, 5)
	for k = 0, outer - 1 do
		local a = (k / outer) * math.pi * 2 + 0.3
		part(m, BALL, Vector3.new(7.4, 4.4, 6.0), CFrame.new(math.cos(a) * 24, 4.6, math.sin(a) * 24) * CFrame.Angles(0, -a, 0), (k % 2 == 0) and PLATE_D or PLATE, SLATE)
		local sv = vein(m, Vector3.new(math.cos(a + 0.14) * 22, 4.8, math.sin(a + 0.14) * 22), Vector3.new(math.cos(a + 0.3) * 25.4, 4.6, math.sin(a + 0.3) * 25.4), 1.2, HOT, NEON)
		if sv then sv.Transparency = 0.3 end
	end
	-- THE LAKE, and what floats on it
	local lake = part(m, CYL, Vector3.new(2.2, 30, 30), CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, math.rad(90)), DEEP, NEON)
	lake.Transparency = 0.2
	local rl = Random.new(8813)
	for i = 1, many(12, 5) do
		local a, d = rl:NextNumber(0, math.pi * 2), rl:NextNumber(4, 13)
		local sz = rl:NextNumber(4, 8)
		part(m, BALL, Vector3.new(sz, 1.2, sz * 0.8), CFrame.new(math.cos(a) * d, 5.5, math.sin(a) * d)
			* CFrame.Angles(0, rl:NextNumber(0, 3), 0), (i % 3 == 0) and PLATE_D or PLATE, SLATE)
	end
	for _ = 1, many(8, 3) do
		local a, d = rl:NextNumber(0, math.pi * 2), rl:NextNumber(4, 13)
		local bub = part(m, BALL, Vector3.new(rl:NextNumber(2.0, 4.4), rl:NextNumber(1.4, 3.0), rl:NextNumber(2.0, 4.4)),
			CFrame.new(math.cos(a) * d, 5.8, math.sin(a) * d), HOT, NEON)
		bub.Transparency = 0.14
	end
	ring(m, Vector3.new(0, 5.0, 0), 15.4, many(16, 6), 3.2, { PLATE, PLATE_D, PLATE_L }, 8814, PEBBLE, 0.8, 0.6)

	-- THE CRADLE: six gold arms curving up out of the lake rim, each ending
	-- in a claw that grips the heart, joined by a ring under it and by
	-- filigree between them. Goldsmithing, not scaffolding.
	local HC = Vector3.new(0, 52, 0)
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		local ca, sa = math.cos(a), math.sin(a)
		local pts = { Vector3.new(ca * 13.4, 5, sa * 13.4), Vector3.new(ca * 11, 20, sa * 11), Vector3.new(ca * 6.4, 34, sa * 6.4), Vector3.new(ca * 9.4, 44, sa * 9.4), Vector3.new(ca * 12.4, 52, sa * 12.4) }
		tube(m, pts, 4.6, 2.4, (k % 2 == 0) and GOLD or GOLD_D, GOLD_D, METAL)
		-- the claw: a knuckle and a curl over the girdle of the heart
		part(m, BALL, Vector3.new(4.0, 4.4, 4.0), CFrame.new(pts[5]), GOLD, METAL)
		tube(m, { pts[5], pts[5] + Vector3.new(-ca * 2.4, 3.4, -sa * 2.4), pts[5] + Vector3.new(-ca * 3.4, 6.0, -sa * 3.4) }, 2.6, 1.4, GOLD_D, GOLD, METAL)
		part(m, BALL, Vector3.new(1.6, 1.6, 1.6), CFrame.new(pts[5] + Vector3.new(-ca * 3.6, 6.6, -sa * 3.6)), GOLD_L, METAL)
		-- filigree: a curl of thinner gold between this arm and the next
		local b = a + math.pi / 6
		local cb, sb = math.cos(b), math.sin(b)
		tube(m, { pts[2], Vector3.new(cb * 12.4, 27, sb * 12.4), pts[3] + Vector3.new(cb * 2, 4, sb * 2) }, 1.6, 1.0, GOLD_D, GOLD_D, METAL)
		part(m, BALL, Vector3.new(2.2, 2.2, 2.2), CFrame.new(cb * 12.4, 27, sb * 12.4), GOLD_L, METAL)
		-- beads down the arm
		for j = 1, many(4, 2) do
			part(m, BALL, Vector3.new(1.4, 1.4, 1.4), CFrame.new(pts[1]:Lerp(pts[2], j / 5) + Vector3.new(ca * 2.6, 0, sa * 2.6)), GOLD_L, METAL)
		end
	end
	-- A hoop, built as a loop of tube: a cylinder part is a solid DISC, and
	-- the "rings" of the second pass were three gold plates that hid the
	-- heart from every side but one
	local function hoop(center, ax, radius, dia, colA, colB)
		local pts = {}
		for i = 0, 24 do
			local a = (i / 24) * math.pi * 2
			pts[i + 1] = (CFrame.new(center) * ax * CFrame.new(0, math.cos(a) * radius, math.sin(a) * radius)).Position
		end
		tube(m, pts, dia, dia, colA, colB, METAL)
	end
	hoop(Vector3.new(0, 30, 0), CFrame.Angles(0, 0, math.rad(90)), 13, 3.0, GOLD, GOLD_D)
	ring(m, Vector3.new(0, 31.8, 0), 12.6, many(14, 7), 2.0, { GOLD_L, GOLD, GOLD_D }, 8817, METAL, 0, 0.9)

	-- THE HEART: a heart, not a ball. Two lobes above, tapering to a point
	-- below, a white kernel inside, crust plates floating over it on lit
	-- seams, and lava VESSELS wrapping it the way arteries wrap the real
	-- thing. Flame licks up out of the cleft between the lobes.
	-- The silhouette first, and it is a HEART: two full lobes standing up
	-- over the body, the body drawing in to a point, the whole thing
	-- turned a little toward the viewer. Then the crust over it in fewer,
	-- bigger plates, kept off the front so the shape shows; the white
	-- heat as cracks across the face; the vessels wrapping it.
	local tilt = CFrame.new(HC) * CFrame.Angles(math.rad(12), 0, 0)
	-- the body a step deeper than the lobes, so the heart shades from the
	-- white point up through orange to the yellow lobes and reads as one
	-- shape with light inside it, not one flat yellow blot
	local body = part(m, BALL, Vector3.new(26, 24, 21), tilt, C(236, 96, 36), NEON)
	body.Transparency = 0.12
	for sd = -1, 1, 2 do
		local lobe = part(m, BALL, Vector3.new(17, 17, 15), tilt * CFrame.new(sd * 7.8, 9.4, 0), HOT, NEON)
		lobe.Transparency = 0.1
		local lobeHot = part(m, BALL, Vector3.new(9, 9, 8), tilt * CFrame.new(sd * 8.4, 11.0, 2.4), LAVA_H, NEON)
		lobeHot.Transparency = 0.1
	end
	local pt1 = part(m, BALL, Vector3.new(16, 15, 13), tilt * CFrame.new(0, -8, 0), C(226, 84, 32), NEON)
	pt1.Transparency = 0.12
	local pt2 = part(m, BALL, Vector3.new(9, 11, 8), tilt * CFrame.new(0, -16.4, 0), LAVA_H, NEON)
	pt2.Transparency = 0.1
	local pt3 = part(m, BALL, Vector3.new(3.8, 6.4, 3.4), tilt * CFrame.new(0, -22.0, 0), WHITE, NEON)
	pt3.Transparency = 0.1
	local kernel = part(m, BALL, Vector3.new(10, 12, 9), CFrame.new(HC), WHITE, NEON)
	kernel.Transparency = 0.05
	glow(kernel, HOT, 30, 1.3)
	-- white-hot cracks across the face of the heart, where the crust has
	-- come off: this is what makes it burn instead of glow
	local cr = Random.new(8819)
	for _ = 1, many(9, 4) do
		local a = cr:NextNumber(-1.1, 1.1)
		local e = cr:NextNumber(-0.4, 0.6)
		local from = tilt * CFrame.new(math.sin(a) * 12.4, e * 11, math.cos(a) * 10.2 * math.cos(e) + 0.6)
		local to = tilt * CFrame.new(math.sin(a + cr:NextNumber(-0.4, 0.4)) * 12.4, (e + cr:NextNumber(0.15, 0.35)) * 11, math.cos(a) * 10.2 * math.cos(e) + 0.6)
		local v = vein(m, from.Position, to.Position, cr:NextNumber(1.0, 1.8), WHITE, NEON)
		if v then v.Transparency = 0.06 end
	end
	-- plates: over the body, both lobes and the point, each laid on its
	-- own ellipsoid so it sits on the skin
	local pr = Random.new(8811)
	local function plates(cen, rx, ry, rz, count, band)
		for i = 1, many(count, math.floor(count * 0.4)) do
			local a, e = pr:NextNumber(0, math.pi * 2), math.asin(pr:NextNumber(band and band[1] or -1, band and band[2] or 1))
			local ce = math.cos(e)
			local pos = cen + Vector3.new(math.cos(a) * ce * rx, math.sin(e) * ry, math.sin(a) * ce * rz)
			local sz = pr:NextNumber(0.34, 0.6)
			part(m, BALL, Vector3.new(rx * sz * 1.4, ry * sz * 0.5, rz * sz * 1.4),
				CFrame.new(pos) * CFrame.Angles(e, -a, pr:NextNumber(-0.3, 0.3)),
				(i % 4 == 0) and PLATE_L or ((i % 3 == 0) and PLATE_D or PLATE), SLATE)
		end
	end
	plates(HC, 13.2, 12.2, 10.6, 18, { -0.5, 0.45 })
	plates(HC + Vector3.new(7.8, 9.4, 0), 8.6, 8.6, 7.6, 9, { 0.1, 1 })
	plates(HC + Vector3.new(-7.8, 9.4, 0), 8.6, 8.6, 7.6, 9, { 0.1, 1 })
	plates(HC + Vector3.new(0, -8, 0), 8.0, 7.6, 6.6, 7, { -1, 0.2 })
	-- the seams themselves, lit: without them the plates read as a pile of slate
	for _ = 1, many(22, 8) do
		local a, e = pr:NextNumber(0, math.pi * 2), pr:NextNumber(-0.7, 0.6)
		local ce, d = math.cos(e), 12.0
		local y = HC.Y + math.sin(e) * 13
		local v = vein(m, Vector3.new(math.cos(a) * ce * d, y, math.sin(a) * ce * d * 0.9),
			Vector3.new(math.cos(a + 0.4) * ce * d, y + pr:NextNumber(-4, 4), math.sin(a + 0.4) * ce * d * 0.9), 1.6, LAVA_H, NEON)
		if v then v.Transparency = 0.18 end
	end
	-- vessels: five lava tubes climbing out of the point, wrapping the body
	-- and ending in the cleft between the lobes
	for k = 0, many(5, 3) - 1 do
		local a0 = (k / 5) * math.pi * 2 + 0.4
		local pts = {}
		for i = 0, 6 do
			local t = i / 6
			local e = -1.2 + t * 2.1
			local a = a0 + t * 2.2
			local ce = math.cos(e)
			pts[i + 1] = HC + Vector3.new(math.cos(a) * ce * 12.8, math.sin(e) * 13.6, math.sin(a) * ce * 11.2)
		end
		tube(m, pts, 3.0, 1.4, LAVA, LAVA_H, NEON)
		-- a bead where the vessel goes under a plate
		part(m, BALL, Vector3.new(3.4, 3.4, 3.4), CFrame.new(pts[4]), LAVA_H, NEON)
	end
	-- lava running off the point of the heart down into the lake, and the
	-- splash where it lands
	drip(m, HC + Vector3.new(0, -24.4, 4.6), Vector3.new(0.8, 6.0, 5.4), 2.4, 8830)
	-- flames out of the cleft
	for k = 0, many(7, 4) - 1 do
		local a = (k / 7) * math.pi * 2
		local base = HC + Vector3.new(math.cos(a) * 2.6, 15.4, math.sin(a) * 2.6)
		local d = Vector3.new(math.cos(a) * 0.3, 1, math.sin(a) * 0.3).Unit
		local ln = 9 - (k % 3) * 2
		local lick = part(m, BALL, Vector3.new(3.0, 3.0, ln), CFrame.lookAt(base + d * (ln * 0.5), base + d * ln), (k % 2 == 0) and HOT or LAVA_H, NEON)
		lick.Transparency = 0.24
		local tipp = part(m, BALL, Vector3.new(1.4, 1.4, ln * 0.5), CFrame.lookAt(base + d * (ln * 0.85), base + d * (ln * 1.2)), WHITE, NEON)
		tipp.Transparency = 0.2
	end
	-- three gold rings on different axes, the way an orrery is built, shards
	-- riding them, and a lit bead where each ring crosses the next
	local axes = { CFrame.Angles(0, 0, math.rad(90)), CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
		CFrame.Angles(0, math.rad(45), math.rad(50)) }
	for i, ax in ipairs(axes) do
		local dia = 44 + i * 4
		hoop(HC, ax, dia * 0.5, 2.0, (i % 2 == 0) and GOLD or GOLD_D, (i % 2 == 0) and GOLD_D or GOLD)
		local sn = many(9, 4)
		for k = 0, sn - 1 do
			local a = (k / sn) * math.pi * 2 + i
			local at = (CFrame.new(HC) * ax * CFrame.new(0, math.cos(a) * dia * 0.5, math.sin(a) * dia * 0.5)).Position
			part(m, BALL, Vector3.new(3.0, 3.6, 2.6), CFrame.new(at) * CFrame.Angles(a, a * 0.7, 0),
				(k % 2 == 0) and PLATE_D or GOLD, (k % 2 == 0) and SLATE or METAL)
			if k % 3 == 0 then
				local sp = part(m, BALL, Vector3.new(1.6, 1.6, 1.6), CFrame.new(at + Vector3.new(0, 2.2, 0)), LAVA_H, NEON)
				sp.Transparency = 0.2
			end
		end
	end

	-- obsidian shards floating between the hoops, each on a thread of heat,
	-- and chains of gold beads hung from the hoops
	local fs = Random.new(8821)
	for k = 1, many(8, 4) do
		local a = (k / 8) * math.pi * 2 + 0.3
		local d = fs:NextNumber(19, 23)
		local y = HC.Y + fs:NextNumber(-14, 16)
		local at = Vector3.new(math.cos(a) * d, y, math.sin(a) * d)
		local sh = part(m, BALL, Vector3.new(1.8, 4.4 + (k % 3), 1.4), CFrame.new(at) * CFrame.Angles(fs:NextNumber(-0.5, 0.5), a, fs:NextNumber(-0.4, 0.4)), C(24, 20, 28), GLASS)
		sh.Reflectance = 0.3
		local th = vein(m, at, at + Vector3.new(-math.cos(a) * 3.4, -1.0, -math.sin(a) * 3.4), 0.5, HOT, NEON)
		if th then th.Transparency = 0.5 end
	end
	for k = 1, many(6, 3) do
		local a = (k / 6) * math.pi * 2 + 0.15
		local top = Vector3.new(math.cos(a) * 24, HC.Y - 4, math.sin(a) * 24)
		for j = 1, many(5, 3) do
			part(m, BALL, Vector3.new(1.3, 1.6, 1.3), CFrame.new(top + Vector3.new(math.cos(a) * j * 0.3, -j * 2.0, math.sin(a) * j * 0.3)), (j % 2 == 0) and GOLD or GOLD_L, METAL)
		end
	end
	-- fire flowers on the crust round the lake: small blooms of slag with a
	-- lit centre, the heart's own seedlings
	for k = 1, many(6, 3) do
		local a = (k / 6) * math.pi * 2 + 0.5
		local at = Vector3.new(math.cos(a) * 21, 5.4, math.sin(a) * 21)
		tube(m, { at, at + Vector3.new(0, 4.4, 0) }, 1.6, 1.0, PLATE, PLATE_D, SLATE)
		for p = 0, many(6, 4) - 1 do
			local pa = (p / 6) * math.pi * 2
			part(m, BALL, Vector3.new(1.2, 4.0, 2.2), CFrame.new(at + Vector3.new(math.cos(pa) * 1.8, 5.4, math.sin(pa) * 1.8)) * CFrame.Angles(0, -pa, math.rad(-38)), (p % 2 == 0) and C(102, 44, 44) or C(64, 28, 32), SLATE)
		end
		local core = part(m, BALL, Vector3.new(2.4, 2.0, 2.4), CFrame.new(at + Vector3.new(0, 5.8, 0)), LAVA_H, NEON)
		core.Transparency = 0.1
	end
	-- eruption plume above, shorter than before, cooling as it rises
	for i = 1, many(9, 4) do
		local t = i / 9
		local p = part(m, BALL, Vector3.new(16 - t * 6, 11, 16 - t * 6),
			CFrame.new(math.sin(i * 1.1) * 3, HC.Y + 26 + i * 6, math.cos(i * 1.1) * 3), (i < 3) and HOT or DEEP, NEON)
		p.Transparency = 0.4 + t * 0.34
		if i % 2 == 0 then
			local puff = part(m, BALL, Vector3.new(9 - t * 3, 7, 9 - t * 3),
				CFrame.new(math.sin(i * 1.1) * 3 + math.cos(i * 2.0) * (8 + t * 5), HC.Y + 26 + i * 6,
					math.cos(i * 1.1) * 3 + math.sin(i * 2.0) * (8 + t * 5)), (i < 5) and HOT or DEEP, NEON)
			puff.Transparency = 0.55 + t * 0.3
		end
	end
	speck(m, Vector3.new(0, HC.Y + 40, 0), 24, 24, many(14, 6), 1.5, { PLATE, PLATE_L, HOT }, 8815, SLATE)
	-- lava running down the cradle arms into the lake
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.2
		drip(m, Vector3.new(math.cos(a) * 9.4, 30, math.sin(a) * 9.4), Vector3.new(math.cos(a) * 12.4, 6, math.sin(a) * 12.4), 2.2, 8820 + k)
	end
	-- steam vents out on the crust, and obsidian standing in it
	for k = 1, many(4, 2) do
		local a = k * 1.6
		local at = Vector3.new(math.cos(a) * 21.4, 4.4, math.sin(a) * 21.4)
		part(m, BALL, Vector3.new(6.4, 2.0, 5.4), CFrame.new(at) * CFrame.Angles(0, -a, 0), PLATE_D, SLATE)
		for i = 1, many(3, 2) do
			local st = part(m, BALL, Vector3.new(3.4 + i, 2.6 + i, 3.4 + i), CFrame.new(at + Vector3.new(0, 3 + i * 3.4, 0)), C(198, 190, 186), SLATE)
			st.Transparency = 0.62 + i * 0.08
		end
		local ob = part(m, BALL, Vector3.new(2.2, 6.4, 1.8), CFrame.new(at + Vector3.new(2.6, 3.4, 1.4)) * CFrame.Angles(0, a, math.rad(12)), C(24, 20, 28), GLASS)
		ob.Reflectance = 0.4
	end
	ring(m, Vector3.new(0, 5.2, 0), 26, many(14, 5), 4.2, { PLATE_D, PLATE, C(30, 26, 34) }, 8816, SLATE, 2.0, 0.8)
	embers(m, 28, 14, 110, 54, 8812, WHITE, HOT)
end

return Volcano
