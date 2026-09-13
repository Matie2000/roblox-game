--!nonstrict
-- Biome 6: mushroom grove. Bioluminescence becomes the theme rather than a
-- one-slot treat: most plants here carry some Neon. Only the rarest gets an
-- actual light source, so the biome still has a peak.
--
-- Anatomy is what this row trades on. Seen from above a mushroom is a smooth
-- dome and nothing more; everything that reads as fungus lives underneath and
-- around the foot — gills with the short gills between them, the ring and the
-- torn veil hanging off it, the volva, the mycelium fanning into the loam, and
-- the spores drifting off the whole clump.

local Common = require(script.Parent.Common)
local part, trunk, limb = Common.part, Common.trunk, Common.limb
local glow, petals, stem = Common.glow, Common.petals, Common.stem
local C = Common.C
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC, GLASS, NEON, SLATE = Common.GRASS, Common.WOOD, Common.FABRIC, Common.GLASS, Common.NEON, Common.SLATE

local Mushroom = { seeds = {}, plants = {} }
Mushroom.name = "Mushroom"

Mushroom.order = {
	{ slot = 1, seed = "ButtonSpore",    plant = "ButtonCap" },
	{ slot = 2, seed = "ToadstoolSpore", plant = "Toadstool" },
	{ slot = 3, seed = "ShelfSpore",     plant = "ShelfFungus" },
	{ slot = 4, seed = "PuffballSpore",  plant = "Puffball" },
	{ slot = 5, seed = "CoralSpore",     plant = "CoralFungus" },
	{ slot = 6, seed = "GlowSpore",      plant = "GlowCap" },
	{ slot = 7, seed = "TowerSpore",     plant = "SporeTower" },
	{ slot = 8, seed = "LanternSpore",   plant = "LanternShroom" },
}

local LOAM, LOAM_D = C(74, 62, 74), C(52, 42, 54)
local STEM_C, STEM_D = C(228, 220, 206), C(188, 178, 166)
local GILL = C(206, 190, 186)
local MOSS, MOSS_D = C(86, 128, 74), C(64, 100, 60)
local STONE, STONE_D = C(118, 112, 116), C(88, 82, 90)
local LITTER = C(126, 96, 66)
local THREAD = C(216, 210, 198)

----------------------------------------------------------------
-- Plants. Smooth language throughout. The grove's step up is light: most of
-- these carry Neon somewhere, and the anatomy is pushed further than any
-- earlier biome — gills, lamellulae, rings, volvas, pore surfaces, mycelium
-- and spore prints are all modelled.
----------------------------------------------------------------

-- Damp forest floor: moss cushions, pebbles on the outer slope, leaf litter
-- inside them, and pinheads of the same species a week younger. The pinheads
-- are what say these grew here rather than being placed here.
local function floor3(m, rx, seed, mossy)
	mound(m, rx, LOAM, LOAM_D, SLATE)
	local r = Random.new(seed)
	for _ = 1, many(12, 4) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.25, rx * 0.95)
		local s = r:NextNumber(4, 9)
		part(m, BALL, Vector3.new(s, s * 0.5, s * 0.85),
			CFrame.new(math.cos(a) * d, rx * 0.32, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			mossy and ((r:NextNumber() > 0.5) and MOSS or MOSS_D) or LOAM_D, GRASS)
	end
	-- two rings rather than one even sprinkle: stone reads far, litter reads near
	ring(m, Vector3.new(0, rx * 0.30, 0), rx * 0.92, 14, rx * 0.11,
		{ STONE, STONE_D, LOAM_D }, seed + 3, SLATE, rx * 0.05, 0.62)
	ring(m, Vector3.new(0, rx * 0.34, 0), rx * 0.58, 11, rx * 0.13,
		mossy and { LITTER, MOSS_D, LOAM_D } or { LITTER, LOAM_D }, seed + 4, FABRIC, rx * 0.03, 0.34)
	for _ = 1, many(5, 2) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.4, rx * 0.92)
		local px, pz = math.cos(a) * d, math.sin(a) * d
		local ph = r:NextNumber(2.0, 4.2)
		part(m, CYL, Vector3.new(ph, 1.5, 1.5),
			CFrame.new(px, rx * 0.3 + ph * 0.5, pz) * CFrame.Angles(0, 0, math.rad(90)), STEM_D, FABRIC)
		part(m, BALL, Vector3.new(3.4, 2.6, 3.4), CFrame.new(px, rx * 0.3 + ph + 0.7, pz), STEM_C, FABRIC)
	end
	-- mycelium crawling out from under the mound: one part per strand
	local threads = many(6, 2)
	for i = 1, threads do
		local a = (i / threads) * math.pi * 2 + r:NextNumber(-0.35, 0.35)
		local d0, d1 = rx * 0.45, rx * r:NextNumber(0.82, 1.04)
		vein(m, Vector3.new(math.cos(a) * d0, rx * 0.33, math.sin(a) * d0),
			Vector3.new(math.cos(a + 0.4) * d1, rx * 0.30, math.sin(a + 0.4) * d1), 0.9, THREAD, FABRIC)
	end
end

-- A point on the skin of a cap, at radius `r` and bearing `a`. A cap here is
-- two stacked domes, and whichever of them is on top at that radius is the one
-- a rib has to ride: interpolate straight between two radii instead and the
-- stroke cuts a chord under the flesh, where none of it is ever seen.
local function skin(cx, cy, cz, a, r, domes)
	local top = -math.huge
	for _, d in ipairs(domes) do
		local t = math.min(1, r / d[3])
		top = math.max(top, d[1] + d[2] * math.sqrt(math.max(0, 1 - t * t)))
	end
	return Vector3.new(cx + math.cos(a) * r, cy + top, cz + math.sin(a) * r)
end

-- A cap with real gills radiating underneath and a rolled margin. Short gills
-- run between the long ones and stop short of the stem, the way an agaric's
-- lamellulae do — that alternation is the whole difference between an
-- underside and a fan.
local function cap2(m, x, y, z, dia, height, top, topD, gill, seed, spots)
	seed = seed or 0
	part(m, BALL, Vector3.new(dia, height, dia), CFrame.new(x, y, z), top, FABRIC)
	part(m, BALL, Vector3.new(dia * 0.74, height * 0.62, dia * 0.74), CFrame.new(x, y + height * 0.26, z), topD, FABRIC)
	-- the margin: a thin rim rolled under, which is what stops a cap reading as a ball
	part(m, BALL, Vector3.new(dia * 1.02, height * 0.34, dia * 1.02), CFrame.new(x, y - height * 0.2, z), topD, FABRIC)
	local ng = many(20, 8)
	for k = 0, ng - 1 do
		local a = (k / ng) * math.pi * 2
		part(m, BALL, Vector3.new(dia * 0.44, 1.0, 2.4),
			CFrame.new(x + math.cos(a) * dia * 0.26, y - height * 0.36, z + math.sin(a) * dia * 0.26) * CFrame.Angles(0, -a, 0),
			(k % 2 == 0) and gill or topD, FABRIC)
	end
	local ns = many(14, 6)
	for k = 0, ns - 1 do
		local a = ((k + 0.5) / ns) * math.pi * 2
		part(m, BALL, Vector3.new(dia * 0.26, 0.9, 2.0),
			CFrame.new(x + math.cos(a) * dia * 0.37, y - height * 0.34, z + math.sin(a) * dia * 0.37) * CFrame.Angles(0, -a, 0),
			gill, FABRIC)
	end
	-- ribs pressed into the skin, in two strokes so they follow its curve.
	-- Lengths wander, or the top reads as a wheel.
	local domes = { { 0, height * 0.52, dia * 0.5 }, { height * 0.26, height * 0.33, dia * 0.37 } }
	local rv = Random.new(seed + 91)
	local nv = many(8, 3)
	for k = 0, nv - 1 do
		local a = (k / nv) * math.pi * 2 + rv:NextNumber(-0.16, 0.16)
		local rEnd = dia * rv:NextNumber(0.38, 0.48)
		local p0 = skin(x, y, z, a, dia * 0.07, domes)
		local p1 = skin(x, y, z, a, rEnd * 0.55, domes)
		vein(m, p0, p1, dia * 0.038, topD, FABRIC)
		vein(m, p1, skin(x, y, z, a, rEnd, domes), dia * 0.033, topD, FABRIC)
	end
	if spots then
		local r = Random.new(seed)
		for _ = 1, many(9, 4) do
			local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(1, dia * 0.34)
			local s = r:NextNumber(dia * 0.09, dia * 0.16)
			part(m, BALL, Vector3.new(s, s * 0.5, s), CFrame.new(x + math.cos(a) * d, y + height * 0.44, z + math.sin(a) * d), spots, FABRIC)
		end
	end
end

-- A stipe: swollen at the base, tapering to the cap, fibrous along its length,
-- with an annulus and the veil torn away from it in scraps.
local function stipe(m, x, z, h, r0, r1, colA, colB, annulus, ringCol, seed)
	seed = seed or 1
	local pts = {}
	for i = 0, 5 do
		local t = i / 5
		pts[i + 1] = Vector3.new(x + math.sin(t * 1.1) * r0 * 0.2, 3 + t * h, z)
	end
	tube(m, pts, r0 * 2, r1 * 2, colA, colB, FABRIC)
	part(m, BALL, Vector3.new(r0 * 3.0, r0 * 1.8, r0 * 3.0), CFrame.new(x, 3.4, z), colB, FABRIC)
	-- fibres wound up the stipe. They spiral on purpose: two points on the same
	-- vertical line give lookAt nothing to orient against.
	local rs = Random.new(seed)
	local fib = many(6, 3)
	for k = 1, fib do
		local a = (k / fib) * math.pi * 2 + rs:NextNumber(-0.2, 0.2)
		local t0, t1 = rs:NextNumber(0.04, 0.28), rs:NextNumber(0.62, 0.98)
		local rr0, rr1 = (r0 + (r1 - r0) * t0) * 0.94, (r0 + (r1 - r0) * t1) * 0.94
		vein(m, pts[1]:Lerp(pts[6], t0) + Vector3.new(math.cos(a) * rr0, 0, math.sin(a) * rr0),
			pts[1]:Lerp(pts[6], t1) + Vector3.new(math.cos(a + 0.5) * rr1, 0, math.sin(a + 0.5) * rr1),
			r0 * 0.24, colB, FABRIC)
	end
	-- the foot fanning into the loam, so the stipe is joined and not planted
	ring(m, Vector3.new(x, 3.2, z), r0 * 2.2, 7, r0 * 0.5, { colA, THREAD }, seed + 5, FABRIC, r0 * 0.25, 0.5)
	if annulus then
		part(m, BALL, Vector3.new(r1 * 5.4, 2.2, r1 * 5.4), CFrame.new(x, 3 + h * 0.66, z), ringCol or colA, FABRIC)
		part(m, BALL, Vector3.new(r1 * 4.4, 1.4, r1 * 4.4), CFrame.new(x, 3 + h * 0.66 - 1.2, z), colB, FABRIC)
		-- negative rise: the scraps hang below the ring rather than sit on it
		ring(m, Vector3.new(x, 3 + h * 0.66 - 2.0, z), r1 * 2.4, 9, r1 * 1.05,
			{ ringCol or colA, colB }, seed + 11, FABRIC, -r1 * 0.7, 1.5)
	end
	return pts[6]
end

----------------------------------------------------------------
-- Споры. Гладкие, тем же языком, что грибы. Спора здесь — зачаток:
-- булавка шампиньона в грибнице, яйцо мухомора с прорезавшейся шляпкой,
-- дождевик-крошка, почка рогатика, светящийся мешочек. Лежат ПОСЛЕ
-- помощников, потому что берут `cap2` и `stipe` у самих грибов.
----------------------------------------------------------------

local kernel, seam, freckle, tuft = Common.kernel, Common.seam, Common.freckle, Common.tuft

-- A lump of loam with mycelium fanning out of it: the ground every spore
-- stands in. Threads on the soil, and a fuzz of them climbing the lump.
local function bed(m, seed, w)
	w = w or 10
	part(m, BALL, Vector3.new(w, 3.2, w * 0.86), CFrame.new(0, 1.4, 0), LOAM, SLATE)
	part(m, BALL, Vector3.new(w * 0.7, 2.4, w * 0.6), CFrame.new(w * 0.12, 2.0, -w * 0.1), LOAM_D, SLATE)
	local r = Random.new(seed)
	for i = 1, many(6, 3) do
		local a = (i / 6) * math.pi * 2 + r:NextNumber(-0.3, 0.3)
		vein(m, Vector3.new(math.cos(a) * w * 0.3, 1.6, math.sin(a) * w * 0.28),
			Vector3.new(math.cos(a + 0.4) * w * 0.62, 0.6, math.sin(a + 0.4) * w * 0.58), 0.7, THREAD, FABRIC)
	end
	tuft(m, Vector3.new(-w * 0.28, 2.6, w * 0.18), Vector3.new(-0.4, 1, 0.3), 5, 2.6, 0.4, 0.9, { THREAD, C(236, 232, 222) }, seed + 1, FABRIC)
end

function Mushroom.seeds.ButtonSpore(m)
	-- a pin: the first button pushing up out of its mycelium, cap still
	-- domed over the stem, and two smaller pins behind it
	bed(m, 6101)
	local top = stipe(m, 0, 0, 7, 1.5, 1.2, STEM_C, STEM_D, false, nil, 6102)
	cap2(m, top.X, top.Y + 1.0, top.Z, 8.4, 5.0, C(228, 216, 198), C(196, 182, 164), GILL, 6103)
	for k = 1, 2 do
		local a = 1.4 + k * 1.9
		local px, pz = math.cos(a) * 3.6, math.sin(a) * 3.6
		local h = 2.6 + k * 0.6
		part(m, CYL, Vector3.new(h, 1.6, 1.6), CFrame.new(px, 2.4 + h * 0.5, pz) * CFrame.Angles(0, 0, math.rad(90)), STEM_D, FABRIC)
		part(m, BALL, Vector3.new(3.4, 2.6, 3.4), CFrame.new(px, 2.4 + h + 0.8, pz), STEM_C, FABRIC)
		part(m, BALL, Vector3.new(2.6, 1.6, 2.6), CFrame.new(px, 2.4 + h + 1.4, pz), C(222, 210, 192), FABRIC)
	end
	-- the veil still stretched from cap to stem, and dew on the crown
	ring(m, top + Vector3.new(0, -0.4, 0), 2.6, 7, 1.4, { C(240, 234, 224), STEM_D }, 6104, FABRIC, 0.6, 0.8)
	local drop = part(m, BALL, Vector3.new(1.2, 1.0, 1.2), CFrame.new(top.X + 1.6, top.Y + 3.4, top.Z + 1.2), C(226, 236, 240), GLASS)
	drop.Transparency = 0.3
end

function Mushroom.seeds.ToadstoolSpore(m)
	-- the egg stage of a fly agaric: a white veil egg splitting at the top
	-- with the red cap already pushing through, warts of the veil left on it
	bed(m, 6201)
	local cf = CFrame.new(0, 7.6, 0) * CFrame.Angles(0, 0, math.rad(4))
	kernel(m, cf, 5.4, 6.4, 5.2, C(238, 232, 220), C(196, 188, 176), C(250, 246, 240), FABRIC)
	freckle(m, cf, 5.5, 6.5, 5.3, 12, 1.0, { C(222, 214, 200), C(206, 196, 184) }, 6202, FABRIC, { -0.8, 0.3 })
	-- the cap breaking out: a red dome through a torn collar of veil
	part(m, BALL, Vector3.new(7.4, 4.0, 7.4), CFrame.new(0, 13.0, 0), C(202, 58, 56), FABRIC)
	part(m, BALL, Vector3.new(5.0, 2.4, 5.0), CFrame.new(0, 14.4, 0), C(166, 36, 40), FABRIC)
	freckle(m, CFrame.new(0, 13.0, 0), 3.7, 2.0, 3.7, 9, 1.1, { C(248, 242, 234) }, 6203, FABRIC, { 0.2, 1 })
	for k = 0, many(7, 4) - 1 do
		local a = (k / 7) * math.pi * 2 + 0.2
		part(m, BALL, Vector3.new(2.6, 1.2, 2.0),
			CFrame.new(math.cos(a) * 4.4, 12.2, math.sin(a) * 4.4) * CFrame.Angles(0, -a, math.rad(-28)), C(240, 234, 222), FABRIC)
	end
	-- a flake of veil already on the ground
	part(m, BALL, Vector3.new(2.4, 0.6, 2.0), CFrame.new(5.6, 0.5, 2.4) * CFrame.Angles(0, 0.6, 0), C(240, 234, 222), FABRIC)
end

function Mushroom.seeds.ShelfSpore(m)
	-- a chip of bark with the first brackets on it: three shelves stepping
	-- up the chip, pore faces underneath, mycelium fanning into the wood
	local A, B, EDGE, PORE = C(172, 130, 84), C(126, 90, 54), C(238, 226, 204), C(228, 214, 186)
	local WOODC, WOODC_D = C(96, 78, 62), C(70, 56, 44)
	local chip = CFrame.new(0, 3.6, 0) * CFrame.Angles(0, 0.5, math.rad(24))
	part(m, BALL, Vector3.new(13, 6.4, 8.4), chip, WOODC, WOOD)
	part(m, BALL, Vector3.new(9.4, 4.4, 6.4), chip * CFrame.new(1.4, 1.6, 0), WOODC_D, WOOD)
	for k = 1, many(5, 3) do
		local t = (k - 0.5) / 5
		vein(m, chip:PointToWorldSpace(Vector3.new(-6 + t * 12, 2.4, -2.4)), chip:PointToWorldSpace(Vector3.new(-5.4 + t * 12, 2.8, 2.4)), 0.8, WOODC_D, WOOD)
	end
	for i = 0, 2 do
		local sh = chip * CFrame.new(-2.4 + i * 1.6, 1.2 + i * 2.6, 3.4) * CFrame.Angles(math.rad(-8), 0, 0)
		local w = 8.4 - i * 1.6
		part(m, BALL, Vector3.new(w, 2.2, w * 0.7), sh, (i % 2 == 0) and A or B, FABRIC)
		part(m, BALL, Vector3.new(w * 0.9, 1.0, w * 0.6), sh * CFrame.new(0, -1.2, 0.4), PORE, FABRIC)
		part(m, BALL, Vector3.new(w * 0.94, 1.0, w * 0.62), sh * CFrame.new(0, -0.8, -0.8), EDGE, FABRIC)
		vein(m, (sh * CFrame.new(-w * 0.36, 1.1, 0.4)).Position, (sh * CFrame.new(w * 0.36, 1.1, 0.4)).Position, 0.6, C(198, 160, 108), FABRIC)
	end
	tuft(m, chip:PointToWorldSpace(Vector3.new(-5.4, -1.6, 0)), Vector3.new(-1, -0.2, 0.2), 6, 3.4, 0.4, 0.8, { THREAD, C(236, 232, 222) }, 6301, FABRIC)
	part(m, BALL, Vector3.new(3.4, 1.4, 2.8), chip * CFrame.new(3.4, 2.6, -1.4), MOSS, GRASS)
	part(m, BALL, Vector3.new(2.4, 1.0, 2.0), chip * CFrame.new(-4.4, 1.4, -2.0), MOSS_D, GRASS)
end

function Mushroom.seeds.PuffballSpore(m)
	-- a puffball the size of a fist, warted, its crown split and venting
	-- the first spores, two pinhead puffballs at its foot
	local A, B, DUST = C(214, 206, 186), C(166, 158, 140), C(132, 122, 130)
	bed(m, 6401)
	local cf = CFrame.new(0, 7.4, 0)
	kernel(m, cf, 5.6, 5.2, 5.4, A, B, C(238, 232, 216), FABRIC)
	freckle(m, cf, 5.7, 5.3, 5.5, 22, 1.2, { B, C(238, 232, 216) }, 6402, FABRIC, { -0.6, 1 })
	part(m, BALL, Vector3.new(3.4, 1.4, 3.4), CFrame.new(0, 12.4, 0), C(96, 88, 84), FABRIC)
	ring(m, Vector3.new(0, 12.3, 0), 2.0, 7, 1.2, { A, B }, 6403, FABRIC, 0.5, 1.2)
	local r = Random.new(6404)
	for i = 1, many(9, 4) do
		local d = r:NextNumber(1.2, 2.6)
		local p = part(m, BALL, Vector3.new(d, d, d), CFrame.new(r:NextNumber(-2.6, 2.6), 13.4 + i * 0.9, r:NextNumber(-2.6, 2.6)), DUST, FABRIC)
		p.Transparency = 0.25 + i * 0.06
	end
	for k = 1, 2 do
		local a = 0.8 + k * 2.2
		local at = Vector3.new(math.cos(a) * 5.2, 2.6, math.sin(a) * 5.2)
		part(m, BALL, Vector3.new(3.0, 2.8, 3.0), CFrame.new(at), A, FABRIC)
		part(m, BALL, Vector3.new(2.0, 1.4, 2.0), CFrame.new(at + Vector3.new(0, -1.2, 0)), B, FABRIC)
		freckle(m, CFrame.new(at), 1.5, 1.4, 1.5, 5, 0.6, { B }, 6410 + k, FABRIC, { 0, 1 })
	end
end

function Mushroom.seeds.CoralSpore(m)
	-- the bud of a coral fungus: a swollen apricot nub on a scrap of wood,
	-- the first antlers forking out of it with their tips still pale
	local A, B, TIP = C(238, 186, 132), C(196, 138, 84), C(252, 226, 190)
	part(m, BALL, Vector3.new(11, 3.4, 7.4), CFrame.new(0, 1.6, 0) * CFrame.Angles(0, 0.4, 0), C(96, 78, 62), WOOD)
	part(m, BALL, Vector3.new(6.4, 4.4, 6.0), CFrame.new(0, 4.0, 0), B, FABRIC)
	ring(m, Vector3.new(0, 4.4, 0), 3.0, 7, 1.6, { A, B, MOSS_D }, 6501, FABRIC, 0.8, 0.8)
	local function fork(from, dir, len, dia, depth, seed)
		if depth > 2 or len < 1.2 then return end
		local to = from + dir * len
		tube(m, { from, to }, dia, dia * 0.8, (depth % 2 == 0) and A or B, TIP, FABRIC)
		if depth == 2 then
			part(m, BALL, Vector3.new(dia * 1.3, dia * 2.0, dia * 1.3), CFrame.new(to), TIP, FABRIC)
		else
			ring(m, to, dia * 0.7, 4, dia * 0.5, { A, B }, seed + 3, FABRIC, dia * 0.3, 0.9)
		end
		local r = Random.new(seed)
		for _, turn in ipairs({ -0.5, 0.5 }) do
			local nd = Vector3.new(dir.X * math.cos(turn) - dir.Z * math.sin(turn), dir.Y * r:NextNumber(0.86, 1.0),
				dir.X * math.sin(turn) + dir.Z * math.cos(turn)).Unit
			fork(to, nd, len * 0.72, dia * 0.78, depth + 1, seed + depth + 1)
		end
	end
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2 + 0.4
		fork(Vector3.new(math.cos(a) * 1.4, 5.6, math.sin(a) * 1.4), Vector3.new(math.cos(a) * 0.3, 1, math.sin(a) * 0.3).Unit, 4.2, 2.0, 0, 6510 + k * 13)
	end
	tuft(m, Vector3.new(-3.4, 2.6, 2.4), Vector3.new(-0.6, 0.8, 0.4), 5, 2.4, 0.4, 0.9, { THREAD }, 6520, FABRIC)
end

function Mushroom.seeds.GlowSpore(m)
	-- a spore sac: a teal glass bladder on a stalk, the spores inside it
	-- already alight, a ring of them spilled round the foot
	local A, B, LIGHT = C(96, 190, 176), C(58, 138, 132), C(140, 250, 220)
	bed(m, 6601, 9)
	tube(m, { Vector3.new(0, 1.6, 0), Vector3.new(0.4, 5.0, 0.2), Vector3.new(0.2, 8.0, 0) }, 2.6, 2.0, B, A, FABRIC)
	local sac = part(m, BALL, Vector3.new(10.4, 12.4, 10.4), CFrame.new(0, 13.0, 0), A, GLASS)
	sac.Transparency, sac.Reflectance = 0.42, 0.2
	part(m, BALL, Vector3.new(6.4, 3.0, 6.4), CFrame.new(0, 8.2, 0), B, FABRIC)
	local r = Random.new(6602)
	for _ = 1, many(9, 5) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.8, 0.8)
		local d = r:NextNumber(1.0, 3.4)
		local sz = r:NextNumber(1.2, 2.2)
		local dot = part(m, BALL, Vector3.new(sz, sz, sz), CFrame.new(math.cos(a) * math.cos(e) * d, 13.0 + math.sin(e) * d * 1.2, math.sin(a) * math.cos(e) * d), LIGHT, NEON)
		dot.Transparency = 0.15
	end
	-- the pore at the top, and the light leaking out of it
	part(m, BALL, Vector3.new(2.6, 1.4, 2.6), CFrame.new(0, 19.0, 0), B, FABRIC)
	local leak = part(m, BALL, Vector3.new(1.6, 2.4, 1.6), CFrame.new(0, 20.0, 0), LIGHT, NEON)
	leak.Transparency = 0.3
	ring(m, Vector3.new(0, 2.2, 0), 4.6, 8, 1.1, { LIGHT, C(196, 250, 236) }, 6603, NEON, 0.4, 0.8)
	speck(m, Vector3.new(0, 16, 0), 8, 5, 6, 0.7, { LIGHT }, 6604, NEON)
end

function Mushroom.seeds.TowerSpore(m)
	-- a spore tower the size of a hand: two tiers on one stalk, lit under
	-- each, and the bud of the third still shut on top
	local A, B, RIM, LIGHT = C(134, 96, 172), C(94, 60, 126), C(206, 176, 232), C(212, 156, 250)
	bed(m, 6701, 9)
	tube(m, { Vector3.new(0, 1.6, 0), Vector3.new(0.3, 7.0, 0.2), Vector3.new(0, 13.0, 0) }, 3.4, 2.2, RIM, A, FABRIC)
	for i, tier in ipairs({ { 6.4, 10.4 }, { 11.0, 7.4 } }) do
		local y, dia = tier[1], tier[2]
		part(m, BALL, Vector3.new(dia, dia * 0.36, dia), CFrame.new(0, y, 0), (i == 1) and A or B, FABRIC)
		part(m, BALL, Vector3.new(dia * 0.7, dia * 0.24, dia * 0.7), CFrame.new(0, y + dia * 0.1, 0), RIM, FABRIC)
		local halo = part(m, BALL, Vector3.new(dia * 0.86, 1.2, dia * 0.86), CFrame.new(0, y - dia * 0.13, 0), LIGHT, NEON)
		halo.Transparency = 0.4
		for k = 0, many(9, 5) - 1 do
			local a = (k / 9) * math.pi * 2
			part(m, BALL, Vector3.new(dia * 0.3, 0.7, 1.4),
				CFrame.new(math.cos(a) * dia * 0.28, y - dia * 0.15, math.sin(a) * dia * 0.28) * CFrame.Angles(0, -a, 0), C(226, 206, 244), FABRIC)
		end
		ring(m, Vector3.new(0, y - dia * 0.05, 0), dia * 0.48, 8, dia * 0.12, { A, B, RIM }, 6710 + i, FABRIC, 0.2, 0.6)
	end
	part(m, BALL, Vector3.new(4.4, 4.8, 4.4), CFrame.new(0, 15.0, 0), RIM, FABRIC)
	part(m, BALL, Vector3.new(2.4, 2.4, 2.4), CFrame.new(0, 17.4, 0), LIGHT, NEON)
	ring(m, Vector3.new(0, 15.2, 0), 2.4, 6, 1.4, { A, RIM }, 6712, FABRIC, 1.0, 0.9)
	speck(m, Vector3.new(0, 12, 0), 7, 6, 6, 0.8, { LIGHT }, 6713, NEON)
end

function Mushroom.seeds.LanternSpore(m)
	-- rarest of the grove: a lantern bud, the cap already dark on top and
	-- lit underneath, veil threads hanging off its rim with a bead of
	-- light on each, spores alight where they fell
	local STALKC, STALK_D = C(198, 220, 232), C(146, 176, 196)
	local CAPC, CAP_D = C(58, 82, 118), C(36, 54, 84)
	local LIGHT, LIGHT_W = C(150, 232, 255), C(206, 246, 255)
	bed(m, 6801, 11)
	tube(m, { Vector3.new(0, 1.6, 0), Vector3.new(0.4, 5.4, 0.2), Vector3.new(0.2, 9.4, 0) }, 3.6, 2.6, STALKC, STALK_D, FABRIC)
	for i = 1, many(4, 2) do
		local sm = part(m, BALL, Vector3.new(3.6 - i * 0.2, 0.9, 3.6 - i * 0.2), CFrame.new(0.2, 2.4 + i * 1.7, 0), LIGHT, NEON)
		sm.Transparency = 0.4
	end
	part(m, BALL, Vector3.new(11.4, 6.0, 11.4), CFrame.new(0, 12.0, 0), CAPC, FABRIC)
	part(m, BALL, Vector3.new(8.0, 4.0, 8.0), CFrame.new(0, 13.6, 0), CAP_D, FABRIC)
	part(m, BALL, Vector3.new(11.8, 2.0, 11.8), CFrame.new(0, 10.6, 0), CAP_D, FABRIC)
	freckle(m, CFrame.new(0, 12.0, 0), 5.7, 3.0, 5.7, 8, 1.4, { CAP_D, C(70, 96, 134) }, 6802, FABRIC, { 0.3, 1 })
	local under = part(m, BALL, Vector3.new(10, 2.4, 10), CFrame.new(0, 10.0, 0), LIGHT, NEON)
	under.Transparency = 0.26
	for k = 0, many(12, 6) - 1 do
		local a = (k / 12) * math.pi * 2
		part(m, BALL, Vector3.new(3.6, 0.7, 1.2), CFrame.new(math.cos(a) * 3.2, 9.6, math.sin(a) * 3.2) * CFrame.Angles(0, -a, 0), LIGHT_W, NEON)
	end
	for k = 0, many(6, 3) - 1 do
		local a = (k / 6) * math.pi * 2 + 0.3
		local at = Vector3.new(math.cos(a) * 5.4, 10.4, math.sin(a) * 5.4)
		vein(m, at, at + Vector3.new(math.cos(a) * 0.6, -3.0 - (k % 2) * 1.4, math.sin(a) * 0.6), 0.6, STALK_D, FABRIC)
		local bead = part(m, BALL, Vector3.new(1.3, 1.5, 1.3), CFrame.new(at + Vector3.new(math.cos(a) * 0.7, -3.6 - (k % 2) * 1.4, math.sin(a) * 0.7)), LIGHT, NEON)
		bead.Transparency = 0.2
	end
	local boss = part(m, BALL, Vector3.new(2.6, 1.6, 2.6), CFrame.new(0, 15.4, 0), LIGHT, NEON)
	boss.Transparency = 0.3
	ring(m, Vector3.new(0, 2.4, 0), 5.6, 9, 1.2, { LIGHT, LIGHT_W }, 6803, NEON, 0.5, 0.7)
	speck(m, Vector3.new(0, 14, 0), 8, 6, 8, 0.8, { LIGHT_W }, 6804, NEON)
end

function Mushroom.plants.ButtonCap(m)
	floor3(m, 10, 6110, true)
	local r = Random.new(6111)
	for i = 1, 9 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 7)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h, dia = r:NextNumber(9, 20), r:NextNumber(10, 17)
		local top = stipe(m, x, z, h, dia * 0.16, dia * 0.13, STEM_C, STEM_D, i % 3 == 0, C(238, 232, 220), 6120 + i)
		cap2(m, top.X, top.Y + 1.4, top.Z, dia, dia * 0.62, C(228, 216, 198), C(196, 182, 164), GILL, 6130 + i)
		-- dew standing on the caps: a button mushroom is a damp thing
		for k = 1, many(2, 1) do
			local da = i * 1.3 + k * 2.2
			local drop = part(m, BALL, Vector3.new(1.1, 0.9, 1.1),
				CFrame.new(top.X + math.cos(da) * dia * 0.24, top.Y + 1.4 + dia * 0.62 * 0.44, top.Z + math.sin(da) * dia * 0.24), C(226, 236, 240), GLASS)
			drop.Transparency = 0.3
		end
	end
	-- a slug on the biggest cap, and tufts of grass between the stipes
	local slug = Vector3.new(2.4, 21.4, -1.6)
	part(m, BALL, Vector3.new(1.6, 1.2, 4.4), CFrame.new(slug) * CFrame.Angles(0, 0.7, 0), C(150, 118, 76), FABRIC)
	part(m, BALL, Vector3.new(1.2, 1.0, 1.4), CFrame.new(slug + Vector3.new(0.4, 0.5, 1.6)), C(170, 136, 90), FABRIC)
	for hn = -1, 1, 2 do
		part(m, BALL, Vector3.new(0.3, 0.3, 1.2), CFrame.new(slug + Vector3.new(0.4 + hn * 0.4, 1.1, 2.4)) * CFrame.Angles(math.rad(-45), 0, 0), C(170, 136, 90), FABRIC)
	end
	for k = 1, many(5, 3) do
		local a = k * 1.25 + 0.3
		local d = 4 + (k % 2) * 3.4
		Common.tuft(m, Vector3.new(math.cos(a) * d, 10 * 0.22 + 10 * 0.35 * math.sqrt(1 - (d / 10) ^ 2) + 0.2, math.sin(a) * d),
			Vector3.new(0, 1, 0), 6, 4.4, 0.6, 0.7, { MOSS, C(120, 160, 96), MOSS_D }, 6160 + k, GRASS)
	end
	-- three ages of the same mushroom in one clump: still buttoned up, the veil
	-- unbroken and stretched over the shoulder of the cap
	for k = 0, 2 do
		local a = k * 2.3 + 0.7
		local at = Vector3.new(math.cos(a) * 8.6, 6.0, math.sin(a) * 8.6)
		part(m, BALL, Vector3.new(7.4, 8.4, 7.4), CFrame.new(at), C(222, 210, 192), FABRIC)
		part(m, BALL, Vector3.new(5.0, 4.4, 5.0), CFrame.new(at + Vector3.new(0, -3, 0)), STEM_C, FABRIC)
		ring(m, at + Vector3.new(0, -1.6, 0), 3.6, 8, 1.7, { C(240, 234, 224), STEM_D }, 6140 + k, FABRIC, 1.4, 0.9)
		local nv = many(5, 2)
		for j = 1, nv do
			local va = (j / nv) * math.pi * 2
			vein(m, at + Vector3.new(math.cos(va) * 0.7, 3.9, math.sin(va) * 0.7),
				at + Vector3.new(math.cos(va + 0.3) * 3.5, 0.4, math.sin(va + 0.3) * 3.5), 0.55, C(206, 192, 172), FABRIC)
		end
	end
	speck(m, Vector3.new(0, 21, 0), 13, 10, 18, 0.7, { C(238, 232, 220), GILL }, 6150, FABRIC)
end

function Mushroom.plants.Toadstool(m)
	floor3(m, 10, 6210, true)
	local shrooms = { { 0, 0, 30, 26 }, { -9, 6, 20, 17 }, { 8, -7, 16, 14 }, { 5, 8.5, 12, 11 }, { -6.5, -9, 9, 9 } }
	for i, s in ipairs(shrooms) do
		local x, z, h, dia = s[1], s[2], s[3], s[4]
		local top = stipe(m, x, z, h, dia * 0.15, dia * 0.12, STEM_C, STEM_D, true, C(244, 238, 228), 6240 + i * 7)
		-- the volva: the ragged cup a fly agaric leaves at its foot
		local nv = many(7, 4)
		for k = 0, nv - 1 do
			local a = (k / nv) * math.pi * 2
			part(m, BALL, Vector3.new(3.4, 4.4, 3.4),
				CFrame.new(x + math.cos(a) * dia * 0.2, 5.4, z + math.sin(a) * dia * 0.2) * CFrame.Angles(math.cos(a) * 0.3, -a, math.sin(a) * 0.3),
				C(238, 232, 220), FABRIC)
		end
		cap2(m, top.X, top.Y + 1.4, top.Z, dia, dia * 0.66, C(202, 58, 56), C(166, 36, 40), GILL, 6220 + i, C(248, 242, 234))
		-- shreds of the veil still hanging off the margin of the cap
		for k = 1, many(6, 3) do
			local va = (k / 6) * math.pi * 2 + i
			part(m, BALL, Vector3.new(1.8, 2.6, 1.2),
				CFrame.new(top.X + math.cos(va) * dia * 0.48, top.Y + 1.4 - dia * 0.18, top.Z + math.sin(va) * dia * 0.48) * CFrame.Angles(0, -va, 0),
				C(244, 238, 228), FABRIC)
		end
	end
	-- flakes shed off the caps, lying where they fell
	ring(m, Vector3.new(0, 4.6, 0), 9.4, 14, 2.0, { C(244, 238, 228), C(226, 218, 206) }, 6230, FABRIC, 0.6, 0.4)
	-- and one that has not opened at all yet, its veil still whole
	part(m, BALL, Vector3.new(8, 9, 8), CFrame.new(2.6, 7.8, -9.2), C(198, 64, 60), FABRIC)
	part(m, BALL, Vector3.new(5.6, 5.0, 5.6), CFrame.new(2.6, 4.0, -9.2), STEM_C, FABRIC)
	ring(m, Vector3.new(2.6, 9.8, -9.2), 2.8, 9, 1.8, { C(248, 242, 234) }, 6231, FABRIC, 1.2, 0.7)
	speck(m, Vector3.new(0, 26, 0), 14, 12, 16, 0.8, { C(248, 242, 234), C(214, 198, 192) }, 6232, FABRIC)
end

function Mushroom.plants.ShelfFungus(m)
	local A, B, EDGE = C(172, 130, 84), C(126, 90, 54), C(238, 226, 204)
	local WOODC, WOODC_D = C(96, 78, 62), C(70, 56, 44)
	local BAND, PORE = C(198, 160, 108), C(228, 214, 186)
	floor3(m, 9, 6310, false)
	-- a rotting stump, split and softened at the top
	local pts = {}
	for i = 0, 5 do
		local t = i / 5
		pts[i + 1] = Vector3.new(math.sin(t * 0.7) * 2, 3 + t * 34, 0)
	end
	tube(m, pts, 19, 15, WOODC, WOODC_D, WOOD)
	part(m, BALL, Vector3.new(21, 7, 21), CFrame.new(0, 3.6, 0), WOODC_D, WOOD)
	-- roots running off the foot of the stump into the loam
	for k = 0, many(5, 3) - 1 do
		local a = (k / 5) * math.pi * 2 + 0.6
		tube(m, { Vector3.new(math.cos(a) * 8, 5.4, math.sin(a) * 8), Vector3.new(math.cos(a) * 11.4, 3.4, math.sin(a) * 11.4) }, 3.6, 1.6, WOODC, WOODC_D, WOOD)
	end
	part(m, BALL, Vector3.new(17, 7, 17), CFrame.new(1.4, 37, 0), C(72, 58, 46), WOOD)
	local r = Random.new(6311)
	-- bark: long grooves twisting up the stump, and the moss that always takes
	-- the damp side of a dead trunk
	local grooves = many(12, 5)
	for k = 1, grooves do
		local a = (k / grooves) * math.pi * 2 + r:NextNumber(-0.18, 0.18)
		local y0, y1 = r:NextNumber(4, 12), r:NextNumber(24, 36)
		vein(m, Vector3.new(math.cos(a) * 9.0, y0, math.sin(a) * 9.0),
			Vector3.new(math.cos(a + 0.22) * 8.2, y1, math.sin(a + 0.22) * 8.2), 1.6, WOODC_D, WOOD)
	end
	-- bark flakes and punk wood round the foot instead of moss: the owner
	-- wanted the green off this one, and a dead stump is brown anyway
	ring(m, Vector3.new(0, 6.5, 0), 9.8, 13, 4.2, { WOODC_D, C(112, 90, 70), C(84, 66, 52) }, 6312, WOOD, 3.0, 0.6)
	for _ = 1, many(10, 4) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 7)
		part(m, BALL, Vector3.new(r:NextNumber(5, 9), 2.6, r:NextNumber(5, 9)),
			CFrame.new(math.cos(a) * d, 38.4, math.sin(a) * d), (r:NextNumber() > 0.5) and C(84, 66, 52) or C(66, 52, 40), WOOD)
	end
	-- brackets stepping up the trunk. The count is taken from the lever but the
	-- spiral is rebuilt from a fraction, so a lighter build gets the same column
	-- height and the same number of turns, just fewer shelves on it.
	local nb = many(18, 10)
	for i = 1, nb do
		local t = i / nb
		local a = t * 18 * 1.42
		local y = 6 + t * 32
		local w = r:NextNumber(14, 24)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local c = dir * 8.4 + Vector3.new(0, y, 0)
		local cf = CFrame.new(c) * CFrame.Angles(0, -a, math.rad(-9))
		part(m, BALL, Vector3.new(w, 3.4, w * 0.72), cf, (i % 2 == 0) and A or B, FABRIC)
		for k = 1, many(4, 2) do
			part(m, BALL, Vector3.new(w - k * 2.8, 3.6, w * 0.72 - k * 1.8), cf * CFrame.new(0, 0.3, k * 0.8),
				(k % 2 == 0) and A or BAND, FABRIC)
		end
		part(m, BALL, Vector3.new(w * 0.96, 1.4, w * 0.64), cf * CFrame.new(0, -1.6, -1.4), EDGE, FABRIC)
		-- the pore surface underneath, which is what a bracket has instead of gills
		part(m, BALL, Vector3.new(w * 0.82, 1.0, w * 0.56), cf * CFrame.new(0, -2.2, 0), PORE, FABRIC)
		-- zone lines: one ridge per season the shelf has been growing
		for k = 1, many(3, 1) do
			local zw = w * (0.9 - k * 0.16)
			vein(m, cf * Vector3.new(-zw * 0.42, 1.8, -w * 0.06 + k * 1.7),
				cf * Vector3.new(zw * 0.42, 1.8, -w * 0.06 + k * 1.7), 1.1, BAND, FABRIC)
		end
		local pores = many(4, 2)
		for k = 1, pores do
			local px = (k / (pores + 1) - 0.5) * w * 0.7
			part(m, BALL, Vector3.new(w * 0.2, 0.7, w * 0.34),
				cf * CFrame.new(px, -2.8, r:NextNumber(-1.4, 1.4)), C(240, 230, 208), FABRIC)
		end
		-- guttation: a young margin sweats, and the drop hangs off the lip it
		-- came from rather than out of the air
		if i % 3 == 0 then
			part(m, BALL, Vector3.new(1.8, 2.6, 1.8),
				cf * CFrame.new(r:NextNumber(-w * 0.2, w * 0.2), -3.4, -w * 0.3), C(246, 240, 224), GLASS)
		end
	end
	-- a woodpecker's hole high on the stump, a line of ants climbing to it,
	-- and a fern sprouting from the rot at the foot
	part(m, BALL, Vector3.new(4.0, 5.0, 2.6), CFrame.new(0, 27, 9.6), C(30, 24, 20), WOOD)
	for k = 1, many(6, 3) do
		local t = k / 7
		part(m, BALL, Vector3.new(0.7, 0.6, 1.1), CFrame.new(math.sin(t * 2.4) * 3.0, 8 + t * 18, 9.2 + 0.4 * math.cos(t * 3)) * CFrame.Angles(0, 0, math.rad(60)), C(46, 36, 30), FABRIC)
	end
	-- a few baby brackets low on the stump, and one fallen shelf in the litter
	for k = 1, many(4, 2) do
		local fa = 2.2 + k * 0.7
		local at = Vector3.new(math.cos(fa) * 9.2, 7 + k * 1.4, math.sin(fa) * 9.2)
		local cf = CFrame.new(at) * CFrame.Angles(0, -fa, math.rad(-8))
		part(m, BALL, Vector3.new(5.4, 1.6, 4.0), cf, (k % 2 == 0) and A or B, FABRIC)
		part(m, BALL, Vector3.new(4.4, 0.8, 3.2), cf * CFrame.new(0, -1.0, 0), PORE, FABRIC)
	end
	local fs = CFrame.new(-8, 4.6, 8) * CFrame.Angles(0, 0.6, math.rad(160))
	part(m, BALL, Vector3.new(9, 2.6, 6.4), fs, B, FABRIC)
	part(m, BALL, Vector3.new(7.4, 1.2, 5.0), fs * CFrame.new(0, -1.4, 0), PORE, FABRIC)
	speck(m, Vector3.new(0, 22, 0), 14, 14, 14, 0.7, { PORE, EDGE }, 6330, FABRIC)
end

function Mushroom.plants.Puffball(m)
	local A, B, DUST = C(220, 212, 192), C(170, 162, 144), C(132, 122, 130)
	floor3(m, 8, 6410, true)
	-- the family drawn in tight round the big one: at fifteen studs out the
	-- small ones stood on bare pad
	local balls = { { 0, 0, 25, 1.0 }, { -11, 5, 15, 0.7 }, { 10, -8.5, 12, 0.58 }, { 5, 10.5, 10, 0.46 },
		{ -6.5, -10, 8, 0.4 }, { 12, 4, 7, 0.36 }, { -3, 12, 6, 0.32 } }
	for i, b in ipairs(balls) do
		local x, z, dia = b[1], b[2], b[3]
		local cy, R = dia * 0.48 + 3, dia * 0.5
		part(m, BALL, Vector3.new(dia, dia * 0.94, dia), CFrame.new(x, cy, z), A, FABRIC)
		part(m, BALL, Vector3.new(dia * 0.7, dia * 0.42, dia * 0.7), CFrame.new(x, 3.6, z), B, FABRIC)
		local function surf(a, e, k)
			local ce = math.cos(e)
			return Vector3.new(x + math.cos(a) * ce * R * k, cy + math.sin(e) * R * 0.94 * k, z + math.sin(a) * ce * R * k)
		end
		-- the warted skin, in rounded bosses rather than cubes
		local rr = Random.new(6420 + i)
		for _ = 1, many(30, 10) do
			local a, e = rr:NextNumber(0, math.pi * 2), math.asin(rr:NextNumber(-0.8, 1))
			local ws = dia * rr:NextNumber(0.1, 0.17)
			part(m, BALL, Vector3.new(ws, ws * 0.6, ws), CFrame.new(surf(a, e, 0.97)),
				(rr:NextNumber() > 0.5) and B or C(238, 232, 216), FABRIC)
		end
		-- a finer stipple in the gaps: at this scale it is the difference
		-- between warty skin and a golf ball
		for _ = 1, many(14, 5) do
			local a, e = rr:NextNumber(0, math.pi * 2), math.asin(rr:NextNumber(-0.7, 1))
			local ws = dia * rr:NextNumber(0.04, 0.075)
			part(m, BALL, Vector3.new(ws, ws * 0.7, ws), CFrame.new(surf(a, e, 1.0)), C(244, 238, 224), FABRIC)
		end
		-- drying cracks, split in two so the stroke follows the curve instead
		-- of cutting a chord through it
		local cracks = many(5, 2)
		for k = 1, cracks do
			local a = (k / cracks) * math.pi * 2 + rr:NextNumber(-0.3, 0.3)
			vein(m, surf(a, 0.88, 1.02), surf(a + 0.1, 0.46, 1.02), dia * 0.05, B, FABRIC)
			vein(m, surf(a + 0.1, 0.46, 1.02), surf(a + 0.16, 0.06, 1.02), dia * 0.045, B, FABRIC)
		end
		ring(m, Vector3.new(x, 3.4, z), dia * 0.5, 9, dia * 0.11, { B, C(238, 232, 216), LOAM_D }, 6440 + i, FABRIC, 1.0, 0.5)
		-- the biggest one has split open and is venting
		if i == 1 then
			part(m, BALL, Vector3.new(dia * 0.44, dia * 0.2, dia * 0.44), CFrame.new(x, dia * 0.94 + 3, z), C(96, 88, 84), FABRIC)
			ring(m, Vector3.new(x, dia * 0.92 + 3, z), dia * 0.26, 9, dia * 0.13, { A, B }, 6431, FABRIC, dia * 0.06, 1.2)
			local r2 = Random.new(6430)
			for k = 1, many(18, 6) do
				local d = r2:NextNumber(2.4, 6.4)
				local p = part(m, BALL, Vector3.new(d, d, d),
					CFrame.new(x + r2:NextNumber(-8, 8), dia + 5 + k * 2.6, z + r2:NextNumber(-8, 8)), DUST, FABRIC)
				p.Transparency = 0.3 + k * 0.035
			end
			speck(m, Vector3.new(x, dia + 26, z), 16, 14, 16, 1.3, { DUST, C(160, 150, 156) }, 6432, FABRIC)
		end
	end
end

function Mushroom.plants.CoralFungus(m)
	local A, B, TIP = C(238, 186, 132), C(196, 138, 84), C(252, 226, 190)
	local BLOOM = C(255, 238, 208)
	floor3(m, 10, 6510, true)
	local function fork(from, dir, len, dia, depth, seed)
		if depth > 4 or len < 2.5 then return end
		local to = from + dir * len
		tube(m, { from, to }, dia, dia * 0.82, (depth % 2 == 0) and A or B, TIP, FABRIC)
		if depth >= 3 then
			part(m, BALL, Vector3.new(dia * 1.4, dia * 2.4, dia * 1.4), CFrame.new(to), TIP, FABRIC)
		end
		-- a coral fungus branches out of a swollen node, not off a bare bend:
		-- without the collar of buds the antlers read as bent wire
		if depth <= 2 then
			ring(m, to, dia * 0.85, 6, dia * 0.6, { A, B, TIP }, seed + 3, FABRIC, dia * 0.3, 0.9)
		end
		-- only the outermost tips carry the grove's light, and faintly: this is
		-- slot 5, so the glow is material and never a lamp
		if depth == 4 then
			for j = 1, many(2, 1) do
				local bs = dia * (1.6 - j * 0.3)
				local p = part(m, BALL, Vector3.new(bs, bs * 1.5, bs), CFrame.new(from:Lerp(to, 0.7 + j * 0.15)), BLOOM, NEON)
				p.Transparency = 0.36 + j * 0.1
			end
		end
		local r = Random.new(seed)
		for _, turn in ipairs({ -0.44, 0.44 }) do
			local nd = Vector3.new(
				dir.X * math.cos(turn) - dir.Z * math.sin(turn),
				dir.Y * r:NextNumber(0.86, 1.0),
				dir.X * math.sin(turn) + dir.Z * math.cos(turn)).Unit
			fork(to, nd, len * 0.74, dia * 0.8, depth + 1, seed + depth + 1)
		end
	end
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		local bx, bz = math.cos(a) * 5, math.sin(a) * 5
		part(m, BALL, Vector3.new(9.4, 5.4, 9.4), CFrame.new(bx, 4.4, bz), B, FABRIC)
		ring(m, Vector3.new(bx, 4.8, bz), 5.4, 8, 2.6, { B, MOSS_D, LOAM_D }, 6560 + k, FABRIC, 1.2, 0.7)
		fork(Vector3.new(bx, 5.4, bz), Vector3.new(math.cos(a) * 0.24, 1, math.sin(a) * 0.24).Unit, 11, 3.4, 0, 6520 + k * 17)
	end
	-- a second, paler colony at the edge, younger and shorter
	for k = 0, 1 do
		local bx, bz = 7.4 + k * 1.6, -4 - k * 2.6
		part(m, BALL, Vector3.new(5.4, 3.4, 5.4), CFrame.new(bx, 4.4, bz), C(226, 214, 196), FABRIC)
		fork(Vector3.new(bx, 5.0, bz), Vector3.new(0.2 * k, 1, -0.2).Unit, 6, 2.2, 1, 6580 + k * 11)
	end
	-- a slug grazing the loam
	part(m, BALL, Vector3.new(1.8, 1.3, 4.6), CFrame.new(-7, 5.4, 4.4) * CFrame.Angles(0, 0.4, 0), C(112, 88, 60), FABRIC)
	part(m, BALL, Vector3.new(1.3, 1.1, 1.5), CFrame.new(-6.4, 5.8, 6.2), C(130, 104, 72), FABRIC)
	speck(m, Vector3.new(0, 24, 0), 14, 13, 20, 0.9, { TIP, BLOOM }, 6570, FABRIC)
end

function Mushroom.plants.GlowCap(m)
	local A, B = C(64, 148, 142), C(40, 104, 106)
	local LIGHT, GILLC = C(150, 250, 224), C(196, 250, 236)
	floor3(m, 10, 6610, true)
	-- the ring of small caps pulled in and shrunk: the plant is the big one,
	-- and its family used to stand as tall as it out on the rim
	local shrooms = { { 0, 0, 36, 27 }, { -10, 6, 20, 15 }, { 9, -8, 16, 13 }, { 6, 9.5, 12, 10 },
		{ -7.5, -9, 10, 9 }, { 12, 5, 8, 7 }, { -3.5, 12, 7, 6 } }
	for i, s in ipairs(shrooms) do
		local x, z, h, dia = s[1], s[2], s[3], s[4]
		local top = stipe(m, x, z, h, dia * 0.13, dia * 0.10, C(212, 232, 226), C(168, 196, 192), i % 2 == 0, LIGHT, 6630 + i * 5)
		part(m, BALL, Vector3.new(dia, dia * 0.6, dia), CFrame.new(top.X, top.Y + 1.4, top.Z), A, FABRIC)
		part(m, BALL, Vector3.new(dia * 0.72, dia * 0.4, dia * 0.72), CFrame.new(top.X, top.Y + 3.0, top.Z), B, FABRIC)
		part(m, BALL, Vector3.new(dia * 1.02, dia * 0.2, dia * 1.02), CFrame.new(top.X, top.Y - 0.6, top.Z), B, FABRIC)
		-- the gills are what light up, and they are the whole reason for the plant
		local halo = part(m, BALL, Vector3.new(dia * 0.9, 2.2, dia * 0.9), CFrame.new(top.X, top.Y - 1.6, top.Z), LIGHT, NEON)
		halo.Transparency = 0.32
		local ng = many(20, 8)
		for k = 0, ng - 1 do
			local a = (k / ng) * math.pi * 2
			part(m, BALL, Vector3.new(dia * 0.42, 1.0, 2.4),
				CFrame.new(top.X + math.cos(a) * dia * 0.24, top.Y - 1.9, top.Z + math.sin(a) * dia * 0.24) * CFrame.Angles(0, -a, 0),
				GILLC, NEON)
		end
		local ns = many(12, 5)
		for k = 0, ns - 1 do
			local a = ((k + 0.5) / ns) * math.pi * 2
			part(m, BALL, Vector3.new(dia * 0.24, 0.9, 2.0),
				CFrame.new(top.X + math.cos(a) * dia * 0.36, top.Y - 1.8, top.Z + math.sin(a) * dia * 0.36) * CFrame.Angles(0, -a, 0),
				GILLC, NEON)
		end
		-- the light bleeds up through the flesh along the ribs of the cap
		-- the big cap carries a crown: a ring of lit warts round its apex, a
		-- second smaller cap budding off its shoulder, and spore-drip threads
		-- hanging lit from the margin
		if i == 1 then
			for k = 0, many(10, 5) - 1 do
				local wa = (k / 10) * math.pi * 2 + 0.3
				local wr = dia * (0.12 + (k % 2) * 0.1)
				local wy = top.Y + 3.0 + dia * 0.2 * math.sqrt(math.max(0, 1 - (wr / (dia * 0.36)) ^ 2))
				local w = part(m, BALL, Vector3.new(2.2, 1.6, 2.2), CFrame.new(top.X + math.cos(wa) * wr, wy + 0.4, top.Z + math.sin(wa) * wr), LIGHT, NEON)
				w.Transparency = 0.24
			end
			local budAt = Vector3.new(top.X + dia * 0.3, top.Y + 1.4 + dia * 0.22, top.Z - dia * 0.14)
			tube(m, { budAt + Vector3.new(0, -2.0, 0), budAt + Vector3.new(0.8, 3.0, -0.4) }, 2.6, 2.0, C(212, 232, 226), C(168, 196, 192), FABRIC)
			part(m, BALL, Vector3.new(7.4, 4.4, 7.4), CFrame.new(budAt + Vector3.new(0.8, 4.0, -0.4)), A, FABRIC)
			part(m, BALL, Vector3.new(5.4, 3.0, 5.4), CFrame.new(budAt + Vector3.new(0.8, 5.0, -0.4)), B, FABRIC)
			local bh = part(m, BALL, Vector3.new(6.2, 1.4, 6.2), CFrame.new(budAt + Vector3.new(0.8, 2.6, -0.4)), LIGHT, NEON)
			bh.Transparency = 0.3
			for k = 1, many(7, 3) do
				local ta = (k / 7) * math.pi * 2 + 0.5
				local from = Vector3.new(top.X + math.cos(ta) * dia * 0.5, top.Y - 0.2, top.Z + math.sin(ta) * dia * 0.5)
				local v = vein(m, from, from + Vector3.new(math.cos(ta) * 0.6, -(3 + (k % 3) * 2.2), math.sin(ta) * 0.6), 0.7, LIGHT, NEON)
				if v then v.Transparency = 0.3 end
				local bead = part(m, BALL, Vector3.new(1.4, 1.6, 1.4), CFrame.new(from + Vector3.new(math.cos(ta) * 0.7, -(3.6 + (k % 3) * 2.2), math.sin(ta) * 0.7)), LIGHT, NEON)
				bead.Transparency = 0.2
			end
		end
		local domes = { { 1.4, dia * 0.31, dia * 0.5 }, { 3.0, dia * 0.21, dia * 0.36 } }
		local rv = Random.new(6650 + i)
		local nv = many(8, 3)
		for k = 0, nv - 1 do
			local a = (k / nv) * math.pi * 2 + rv:NextNumber(-0.18, 0.18)
			local rEnd = dia * rv:NextNumber(0.36, 0.47)
			local p0 = skin(top.X, top.Y, top.Z, a, dia * 0.08, domes)
			local p1 = skin(top.X, top.Y, top.Z, a, rEnd * 0.55, domes)
			local v1 = vein(m, p0, p1, dia * 0.042, LIGHT, NEON)
			local v2 = vein(m, p1, skin(top.X, top.Y, top.Z, a, rEnd, domes), dia * 0.036, LIGHT, NEON)
			if v1 then v1.Transparency = 0.45 end
			if v2 then v2.Transparency = 0.45 end
		end
	end
	-- spores that have already fallen and are still alight on the loam
	ring(m, Vector3.new(0, 5.4, 0), 9.4, 12, 1.5, { LIGHT, GILLC }, 6621, NEON, 0.8, 0.7)
	-- pinheads of the next flush, already lit, pushing up through the moss
	for k = 1, many(5, 3) do
		local a = k * 1.3 + 0.2
		local d = 5.4 + (k % 2) * 2.8
		local at = Vector3.new(math.cos(a) * d, 10 * 0.22 + 10 * 0.35 * math.sqrt(1 - (d / 10) ^ 2), math.sin(a) * d)
		tube(m, { at, at + Vector3.new(0, 2.4, 0) }, 1.0, 0.8, C(212, 232, 226), C(168, 196, 192), FABRIC)
		part(m, BALL, Vector3.new(2.4, 1.6, 2.4), CFrame.new(at + Vector3.new(0, 2.8, 0)), A, FABRIC)
		local g = part(m, BALL, Vector3.new(1.6, 0.6, 1.6), CFrame.new(at + Vector3.new(0, 2.2, 0)), LIGHT, NEON)
		g.Transparency = 0.3
	end
	local r = Random.new(6620)
	for _ = 1, many(16, 5) do
		local d = r:NextNumber(1.4, 2.6)
		local p = part(m, BALL, Vector3.new(d, d, d),
			CFrame.new(r:NextNumber(-13, 13), r:NextNumber(8, 44), r:NextNumber(-13, 13)), LIGHT, NEON)
		p.Transparency = 0.35
	end
end

function Mushroom.plants.SporeTower(m)
	local A, B, RIM, LIGHT = C(134, 96, 172), C(94, 60, 126), C(206, 176, 232), C(212, 156, 250)
	local GILLC = C(226, 206, 244)
	floor3(m, 11, 6710, true)
	-- Tiers stacked up one stalk, each smaller and each lit underneath.
	-- Seven of them now with more stalk between: eight tight tiers read as
	-- a pagoda roof, and the stalk between them is where the plant shows
	local y = 3
	for tier = 0, 6 do
		local dia = 34 - tier * 4.2
		local hgt = 11 - tier * 0.7
		part(m, BALL, Vector3.new(dia * 0.3, hgt, dia * 0.3), CFrame.new(0, y + hgt * 0.5, 0), RIM, FABRIC)
		local y0 = y
		y = y + hgt
		-- the stalk between tiers is plated, and the light escapes at the seams
		local rs = Random.new(6740 + tier)
		local seams = many(6, 2)
		for k = 1, seams do
			local a = (k / seams) * math.pi * 2 + rs:NextNumber(-0.2, 0.2)
			local rr = dia * 0.15
			vein(m, Vector3.new(math.cos(a) * rr, y0 + hgt * 0.12, math.sin(a) * rr),
				Vector3.new(math.cos(a + 0.45) * rr, y - hgt * 0.12, math.sin(a + 0.45) * rr), dia * 0.03, B, FABRIC)
		end
		part(m, BALL, Vector3.new(dia, dia * 0.36, dia), CFrame.new(0, y, 0), (tier % 2 == 0) and A or B, FABRIC)
		part(m, BALL, Vector3.new(dia * 0.7, dia * 0.24, dia * 0.7), CFrame.new(0, y + dia * 0.1, 0), RIM, FABRIC)
		part(m, BALL, Vector3.new(dia * 1.02, dia * 0.14, dia * 1.02), CFrame.new(0, y - dia * 0.08, 0), B, FABRIC)
		local halo = part(m, BALL, Vector3.new(dia * 0.86, 1.6, dia * 0.86), CFrame.new(0, y - dia * 0.13, 0), LIGHT, NEON)
		halo.Transparency = 0.42
		local ng = many(20, 8)
		for k = 0, ng - 1 do
			local a = (k / ng) * math.pi * 2
			part(m, BALL, Vector3.new(dia * 0.3, 1.0, 2.4),
				CFrame.new(math.cos(a) * dia * 0.28, y - dia * 0.15, math.sin(a) * dia * 0.28) * CFrame.Angles(0, -a, 0), GILLC, FABRIC)
		end
		local ns = many(14, 5)
		for k = 0, ns - 1 do
			local a = ((k + 0.5) / ns) * math.pi * 2
			part(m, BALL, Vector3.new(dia * 0.18, 0.9, 2.0),
				CFrame.new(math.cos(a) * dia * 0.4, y - dia * 0.14, math.sin(a) * dia * 0.4) * CFrame.Angles(0, -a, 0), GILLC, FABRIC)
		end
		-- threads of spore trailing off the rim of every tier, hanging from the
		-- lip they came off rather than out of the air
		local drips = many(5, 2)
		for k = 1, drips do
			local a = (k / drips) * math.pi * 2 + tier * 0.4
			local rr = dia * 0.48
			vein(m, Vector3.new(math.cos(a) * rr, y - dia * 0.1, math.sin(a) * rr),
				Vector3.new(math.cos(a + 0.12) * rr * 1.05, y - dia * 0.1 - rs:NextNumber(3, 7), math.sin(a + 0.12) * rr * 1.05),
				1.1, RIM, FABRIC)
		end
		-- the rim itself, scalloped so the tier is not a plate
		ring(m, Vector3.new(0, y - dia * 0.06, 0), dia * 0.49, 11, dia * 0.11, { A, B, RIM }, 6750 + tier, FABRIC, dia * 0.02, 0.6)
		-- buds on the upper face of every tier, the next ring of caps
		-- forming, and moss taking the oldest tiers at the bottom
		for k = 1, many(4, 2) do
			local ba = (k / 4) * math.pi * 2 + tier * 0.7
			local bd = dia * 0.34
			part(m, BALL, Vector3.new(2.4, 1.6, 2.4), CFrame.new(math.cos(ba) * bd, y + dia * 0.1 + 0.4, math.sin(ba) * bd), (k % 2 == 0) and RIM or A, FABRIC)
		end
		if tier <= 1 then
			for k = 1, many(4, 2) do
				local ma = (k / 4) * math.pi * 2 + 0.4 + tier
				part(m, BALL, Vector3.new(4.4, 1.4, 3.4), CFrame.new(math.cos(ma) * dia * 0.4, y + dia * 0.12, math.sin(ma) * dia * 0.4) * CFrame.Angles(0, -ma, 0),
					(k % 2 == 0) and MOSS or MOSS_D, GRASS)
			end
		end
		-- small caps climbing the stalk between this tier and the next
		if tier < 6 then
			for k = 1, many(2, 1) do
				local ca = tier * 1.9 + k * 2.4
				local cr = (dia - 4.2) * 0.15 + 0.4
				local cat = Vector3.new(math.cos(ca) * cr, y + 3.0 + k * 2.2, math.sin(ca) * cr)
				tube(m, { cat, cat + Vector3.new(math.cos(ca) * 2.6, 0.8, math.sin(ca) * 2.6) }, 1.2, 0.9, RIM, A, FABRIC)
				part(m, BALL, Vector3.new(3.4, 1.8, 3.4), CFrame.new(cat + Vector3.new(math.cos(ca) * 2.8, 1.6, math.sin(ca) * 2.8)), (k % 2 == 0) and A or B, FABRIC)
				local lit = part(m, BALL, Vector3.new(2.6, 0.7, 2.6), CFrame.new(cat + Vector3.new(math.cos(ca) * 2.8, 0.9, math.sin(ca) * 2.8)), LIGHT, NEON)
				lit.Transparency = 0.4
			end
		end
		y = y + 2.6
	end
	part(m, BALL, Vector3.new(11, 11, 11), CFrame.new(0, y + 4, 0), RIM, FABRIC)
	part(m, BALL, Vector3.new(6.4, 6.4, 6.4), CFrame.new(0, y + 9, 0), LIGHT, NEON)
	ring(m, Vector3.new(0, y + 4, 0), 5.6, 9, 2.6, { RIM, A, LIGHT }, 6760, FABRIC, 2.4, 0.9)
	ring(m, Vector3.new(0, 5.8, 0), 10, 12, 1.7, { LIGHT, GILLC }, 6761, NEON, 0.9, 0.7)
	-- pins at the foot, the tower's own next generation
	for k = 1, many(6, 3) do
		local a = k * 1.05 + 0.4
		local d = 5.8 + (k % 2) * 3.0
		local at = Vector3.new(math.cos(a) * d, 11 * 0.22 + 11 * 0.35 * math.sqrt(1 - (d / 11) ^ 2), math.sin(a) * d)
		local ph = 2.0 + (k % 3) * 1.2
		tube(m, { at, at + Vector3.new(0, ph, 0) }, 1.2, 0.9, RIM, A, FABRIC)
		part(m, BALL, Vector3.new(3.0, 1.6, 3.0), CFrame.new(at + Vector3.new(0, ph + 0.4, 0)), (k % 2 == 0) and A or B, FABRIC)
		part(m, BALL, Vector3.new(2.0, 1.0, 2.0), CFrame.new(at + Vector3.new(0, ph + 1.0, 0)), RIM, FABRIC)
	end
	local r = Random.new(6720)
	for _ = 1, many(20, 6) do
		local d = r:NextNumber(1.4, 2.8)
		local p = part(m, BALL, Vector3.new(d, d, d),
			CFrame.new(r:NextNumber(-14, 14), r:NextNumber(10, 62), r:NextNumber(-14, 14)), LIGHT, NEON)
		p.Transparency = 0.45
	end
end

function Mushroom.plants.LanternShroom(m)
	-- rarest of the grove: the only one that actually lights the ground
	local STALKC, STALK_D = C(198, 220, 232), C(146, 176, 196)
	local CAPC, CAP_D = C(58, 82, 118), C(36, 54, 84)
	local LIGHT, LIGHT_W = C(150, 232, 255), C(206, 246, 255)
	floor3(m, 12, 6810)

	local pts = {}
	for i = 0, 7 do
		local t = i / 7
		pts[i + 1] = Vector3.new(math.sin(t * 1.1) * 4, 3 + t * 40, math.cos(t * 0.8) * 2)
	end
	tube(m, pts, 13, 8.4, STALKC, STALK_D, FABRIC)
	part(m, BALL, Vector3.new(22, 9, 22), CFrame.new(0, 4.4, 0), STALK_D, FABRIC)
	-- light bleeding out between the plates of the stalk
	for i = 2, 8 do
		local d = 13 + (8.4 - 13) * ((i - 1) / 7)
		local seam = part(m, BALL, Vector3.new(d + 1.6, 1.8, d + 1.6), CFrame.new(pts[i]), LIGHT, NEON)
		seam.Transparency = 0.38
	end
	-- the plates themselves, wound up the stalk between the seams
	local rp = Random.new(6812)
	local plates = many(12, 4)
	for k = 1, plates do
		local a = (k / plates) * math.pi * 2 + rp:NextNumber(-0.2, 0.2)
		local t0, t1 = rp:NextNumber(0.06, 0.3), rp:NextNumber(0.6, 0.95)
		local d0, d1 = (13 + (8.4 - 13) * t0) * 0.48, (13 + (8.4 - 13) * t1) * 0.48
		vein(m, pts[1]:Lerp(pts[8], t0) + Vector3.new(math.cos(a) * d0, 0, math.sin(a) * d0),
			pts[1]:Lerp(pts[8], t1) + Vector3.new(math.cos(a + 0.55) * d1, 0, math.sin(a + 0.55) * d1),
			1.7, STALK_D, FABRIC)
	end
	local crown = pts[8]
	part(m, BALL, Vector3.new(21, 6.4, 21), CFrame.new(crown + Vector3.new(0, -2, 0)), LIGHT, NEON).Transparency = 0.44

	-- the cap: dark outside, a furnace underneath
	local capY = crown.Y + 5
	part(m, BALL, Vector3.new(46, 22, 46), CFrame.new(0, capY, 0), CAPC, FABRIC)
	part(m, BALL, Vector3.new(34, 14, 34), CFrame.new(0, capY + 5, 0), CAP_D, FABRIC)
	part(m, BALL, Vector3.new(47, 8, 47), CFrame.new(0, capY - 5.4, 0), CAP_D, FABRIC)
	local r = Random.new(6811)
	for _ = 1, many(22, 8) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.2, 0.9)
		local ce = math.cos(e)
		local s = r:NextNumber(5, 10)
		part(m, BALL, Vector3.new(s, s * 0.5, s),
			CFrame.new(math.cos(a) * ce * 21, capY + math.sin(e) * 10, math.sin(a) * ce * 21), (r:NextNumber() > 0.5) and CAPC or CAP_D, FABRIC)
	end
	-- ridges running down the shell, with the furnace showing through the deepest
	local nr = many(12, 4)
	for k = 0, nr - 1 do
		local a = (k / nr) * math.pi * 2 + r:NextNumber(-0.12, 0.12)
		vein(m, Vector3.new(math.cos(a) * 5, capY + 10.4, math.sin(a) * 5),
			Vector3.new(math.cos(a) * 22, capY - 2.4, math.sin(a) * 22), 2.2, CAP_D, FABRIC)
		if k % 3 == 0 then
			local v = vein(m, Vector3.new(math.cos(a) * 9, capY + 7.4, math.sin(a) * 9),
				Vector3.new(math.cos(a) * 21, capY - 2.8, math.sin(a) * 21), 1.0, LIGHT, NEON)
			if v then v.Transparency = 0.4 end
		end
	end
	local under = part(m, BALL, Vector3.new(40, 9, 40), CFrame.new(0, capY - 7.4, 0), LIGHT, NEON)
	under.Transparency = 0.26
	glow(under, LIGHT_W, 44, 2.4)
	-- The top of the cap, which is what the tag makes you look at: a lit
	-- boss at the apex with a ring of pinhead caps round it, photophores
	-- along the ridges, and a snail with a lit shell grazing the shoulder
	local apexY = capY + 11
	local boss = part(m, BALL, Vector3.new(7.4, 4.4, 7.4), CFrame.new(0, apexY - 0.6, 0), LIGHT, NEON)
	boss.Transparency = 0.24
	part(m, BALL, Vector3.new(9.4, 2.6, 9.4), CFrame.new(0, apexY - 2.0, 0), CAP_D, FABRIC)
	for k = 0, many(6, 3) - 1 do
		local a = (k / 6) * math.pi * 2 + 0.2
		local at = Vector3.new(math.cos(a) * 5.6, apexY - 1.4, math.sin(a) * 5.6)
		tube(m, { at, at + Vector3.new(math.cos(a) * 0.8, 2.6, math.sin(a) * 0.8) }, 1.3, 1.0, STALKC, STALK_D, FABRIC)
		part(m, BALL, Vector3.new(3.4, 2.0, 3.4), CFrame.new(at + Vector3.new(math.cos(a) * 0.8, 3.2, math.sin(a) * 0.8)), CAPC, FABRIC)
		local u2 = part(m, BALL, Vector3.new(2.8, 0.8, 2.8), CFrame.new(at + Vector3.new(math.cos(a) * 0.8, 2.5, math.sin(a) * 0.8)), LIGHT_W, NEON)
		u2.Transparency = 0.3
	end
	for k = 0, nr - 1 do
		local a = (k / nr) * math.pi * 2 + r:NextNumber(-0.12, 0.12)
		for i = 1, many(3, 1) do
			local rr = 4 + i * 5.2
			local yy = capY + 11 * math.sqrt(math.max(0, 1 - (rr / 23) ^ 2))
			local ph = part(m, BALL, Vector3.new(1.8, 1.3, 1.8), CFrame.new(math.cos(a) * rr, yy + 0.5, math.sin(a) * rr), (i % 2 == 0) and LIGHT or LIGHT_W, NEON)
			ph.Transparency = 0.2
		end
	end
	-- Windows: lit panels of thin flesh between the ridges, low on the
	-- cap's flank, so the cap reads as a paper lantern with a candle in it
	-- and not a dark helmet over a light
	for k = 0, many(8, 4) - 1 do
		local a = (k / 8) * math.pi * 2 + 0.2
		local rr = 19.5
		local yy = capY + 11 * math.sqrt(math.max(0, 1 - (rr / 23) ^ 2)) - 5.4
		local win = part(m, BALL, Vector3.new(6.4, 7.4, 2.4), CFrame.new(math.cos(a) * rr, yy, math.sin(a) * rr) * CFrame.Angles(0, -a + math.pi / 2, math.rad(18)), LIGHT, NEON)
		win.Transparency = 0.34
	end
	-- the rim of the cap picked out in light, and a veil skirt of glass
	-- hanging under it
	ring(m, Vector3.new(0, capY - 6.6, 0), 22.6, many(22, 10), 1.6, { LIGHT_W, LIGHT }, 6815, NEON, 0.3, 0.8)
	local skirt = part(m, CYL, Vector3.new(4.4, 44, 44), CFrame.new(0, capY - 9.6, 0) * CFrame.Angles(0, 0, math.rad(90)), LIGHT, GLASS)
	skirt.Transparency = 0.72
	-- a spiral of small lanterns climbing the stalk, each a cap with a lit
	-- underside, the way the big one's own spores took root on it
	for k = 1, many(8, 4) do
		local t = 0.12 + k * 0.1
		local a = k * 1.35
		local i = 1 + math.floor(t * 7)
		local at = pts[i]:Lerp(pts[math.min(8, i + 1)], (t * 7) % 1)
		local w = (13 + (8.4 - 13) * t) * 0.5
		local base = at + Vector3.new(math.cos(a) * w, 0, math.sin(a) * w)
		local tip = base + Vector3.new(math.cos(a) * 3.4, 1.6, math.sin(a) * 3.4)
		tube(m, { base, tip }, 1.6, 1.2, STALKC, STALK_D, FABRIC)
		part(m, BALL, Vector3.new(5.0, 2.4, 5.0), CFrame.new(tip + Vector3.new(0, 1.2, 0)), CAPC, FABRIC)
		local u = part(m, BALL, Vector3.new(4.0, 1.0, 4.0), CFrame.new(tip + Vector3.new(0, 0.3, 0)), LIGHT_W, NEON)
		u.Transparency = 0.25
	end
	-- the light pooling on the loam under the cap
	local pool = part(m, CYL, Vector3.new(0.6, 28, 28), CFrame.new(0, 3.9, 0) * CFrame.Angles(0, 0, math.rad(90)), LIGHT, NEON)
	pool.Transparency = 0.78
	local sn = Vector3.new(11, capY + 8.6, -9)
	part(m, BALL, Vector3.new(3.4, 3.0, 2.8), CFrame.new(sn) * CFrame.Angles(0, 0.8, math.rad(16)), STALK_D, FABRIC)
	local shell = part(m, BALL, Vector3.new(2.2, 1.9, 1.8), CFrame.new(sn + Vector3.new(0.3, 0.5, 0.2)) * CFrame.Angles(0, 0.8, math.rad(16)), LIGHT, NEON)
	shell.Transparency = 0.3
	part(m, BALL, Vector3.new(1.6, 1.0, 4.0), CFrame.new(sn + Vector3.new(1.0, -1.2, 1.6)) * CFrame.Angles(0, 0.6, 0), C(150, 150, 130), FABRIC)
	local ng = many(26, 10)
	for k = 0, ng - 1 do
		local a = (k / ng) * math.pi * 2
		part(m, BALL, Vector3.new(14, 1.4, 2.8),
			CFrame.new(math.cos(a) * 13, capY - 8.4, math.sin(a) * 13) * CFrame.Angles(0, -a, 0), LIGHT_W, NEON)
	end
	local ns = many(20, 8)
	for k = 0, ns - 1 do
		local a = ((k + 0.5) / ns) * math.pi * 2
		part(m, BALL, Vector3.new(8, 1.1, 2.2),
			CFrame.new(math.cos(a) * 17.4, capY - 8.0, math.sin(a) * 17.4) * CFrame.Angles(0, -a, 0), LIGHT_W, NEON)
	end
	-- strands of veil hanging off the rim, each one rooted in the lip above it
	local strands = many(16, 6)
	for k = 1, strands do
		local a = (k / strands) * math.pi * 2 + 0.3
		local hang = r:NextNumber(5, 13)
		local at = Vector3.new(math.cos(a) * 21.5, capY - 7.6, math.sin(a) * 21.5)
		vein(m, at, at + Vector3.new(math.cos(a) * 1.2, -hang, math.sin(a) * 1.2), 1.4, STALK_D, FABRIC)
		local bead = part(m, BALL, Vector3.new(2.4, 2.8, 2.4), CFrame.new(at + Vector3.new(math.cos(a) * 1.3, -hang - 1.0, math.sin(a) * 1.3)), LIGHT, NEON)
		bead.Transparency = 0.3
	end

	-- a ring of smaller lanterns at the foot, at two thirds the old size and
	-- pulled in under the big cap: at twenty studs out on seventeen-stud
	-- caps they were a second plant standing round the first
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.5
		local x, z = math.cos(a) * 12.4, math.sin(a) * 12.4
		local h = 9 + (k % 3) * 4
		local ls = 0.66
		tube(m, { Vector3.new(x, 3, z), Vector3.new(x, 3 + h, z) }, 5.4 * ls, 4.0 * ls, STALKC, STALK_D, FABRIC)
		part(m, BALL, Vector3.new(17 * ls, 8 * ls, 17 * ls), CFrame.new(x, 3 + h + 2 * ls, z), CAPC, FABRIC)
		local u = part(m, BALL, Vector3.new(14 * ls, 3.4 * ls, 14 * ls), CFrame.new(x, 3 + h - 0.3, z), LIGHT, NEON)
		u.Transparency = 0.28
		local nj = many(12, 6)
		for j = 0, nj - 1 do
			local ja = (j / nj) * math.pi * 2
			part(m, BALL, Vector3.new(5.4 * ls, 0.9, 1.8 * ls),
				CFrame.new(x + math.cos(ja) * 4.4 * ls, 3 + h - 0.8, z + math.sin(ja) * 4.4 * ls) * CFrame.Angles(0, -ja, 0), LIGHT_W, NEON)
		end
		local nk = many(8, 3)
		for j = 0, nk - 1 do
			local ja = ((j + 0.5) / nk) * math.pi * 2
			part(m, BALL, Vector3.new(3.2 * ls, 0.8, 1.5 * ls),
				CFrame.new(x + math.cos(ja) * 6.2 * ls, 3 + h - 0.7, z + math.sin(ja) * 6.2 * ls) * CFrame.Angles(0, -ja, 0), LIGHT_W, NEON)
		end
		ring(m, Vector3.new(x, 3 + h + 4.2 * ls, z), 6.4 * ls, 7, 3.0 * ls, { CAPC, CAP_D }, 6820 + k, FABRIC, 1.6 * ls, 0.7)
		local vn = many(4, 2)
		for j = 1, vn do
			local ja = (j / vn) * math.pi * 2
			vein(m, Vector3.new(x + math.cos(ja) * 1.6, 5.0, z + math.sin(ja) * 1.6),
				Vector3.new(x + math.cos(ja + 0.5) * 1.3, 3 + h - 2.0, z + math.sin(ja + 0.5) * 1.3), 0.8, STALK_D, FABRIC)
		end
	end

	-- spores that fell and are still alight where they landed
	ring(m, Vector3.new(0, 6.0, 0), 13.6, 14, 1.8, { LIGHT, LIGHT_W }, 6830, NEON, 1.0, 0.7)
	for _ = 1, many(36, 10) do
		local d = r:NextNumber(1.2, 2.8)
		local p = part(m, BALL, Vector3.new(d, d, d),
			CFrame.new(r:NextNumber(-22, 22), r:NextNumber(8, 74), r:NextNumber(-22, 22)), (r:NextNumber() > 0.6) and LIGHT or LIGHT_W, NEON)
		p.Transparency = 0.42
	end
end

return Mushroom
