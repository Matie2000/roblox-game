--!nonstrict
-- Biome 7: crystal fields. The signature move is a real facet: three blocks
-- rotated 60 degrees apart make a hexagonal prism, so every crystal catches
-- light on flat faces instead of reading as a smooth pill. Reflectance and
-- glass are the new materials; shards float, tethered by beams so nothing
-- looks broken off.
--
-- Second-order detail here is never smoothing. A mineral is read by what sits
-- ON the facet: growth steps stacked up the barrel, a girdle where the barrel
-- stops and the point begins, a flaw wandering inside the body, druzy sugar on
-- the shoulders, and a litter of cleaved chips on the rock it grew out of.

local Common = require(script.Parent.Common)
local part, trunk, limb = Common.part, Common.trunk, Common.limb
local glow, petals, stem = Common.glow, Common.petals, Common.stem
local C = Common.C
local tube, arc, blade, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, GLASS, NEON, SLATE, METAL, PEBBLE = Common.GRASS, Common.WOOD, Common.GLASS, Common.NEON, Common.SLATE, Common.METAL, Common.PEBBLE

local Crystal = { seeds = {}, plants = {} }
Crystal.name = "Crystal"

-- Obsidian third and the sky tree fourth by the owner's call; geode, prism
-- and opal move up one each. Prices follow the slot, not the name.
Crystal.order = {
	{ slot = 1, seed = "QuartzSeed",   plant = "QuartzCluster" },
	{ slot = 2, seed = "AmethystSeed", plant = "AmethystSpire" },
	{ slot = 3, seed = "ObsidianSeed", plant = "ObsidianShard" },
	{ slot = 4, seed = "SkyshardSeed", plant = "SkyshardTree" },
	{ slot = 5, seed = "GeodeSeed",    plant = "GeodeBloom" },
	{ slot = 6, seed = "PrismSeed",    plant = "PrismFern" },
	{ slot = 7, seed = "OpalSeed",     plant = "OpalLotus" },
	{ slot = 8, seed = "DiamondSeed",  plant = "DiamondHeart" },
}

local ROCK, ROCK_D = C(112, 108, 124), C(78, 74, 92)
local ROCK_L = C(134, 130, 150)
local MOSS, MOSS_D = C(96, 152, 96), C(62, 108, 70)
local DUST = C(158, 154, 176)

-- Hexagonal prism with a pointed tip. Three blocks at 60 degrees make the
-- barrel; four shrinking layers make the point.
local function shard(m, cf, height, radius, colA, colB, transp, refl, mat)
	mat = mat or GLASS
	local barrel = height * 0.72
	for k = 0, 2 do
		local p = part(m, BLOCK, Vector3.new(radius * 2, barrel, radius * 1.16),
			cf * CFrame.new(0, barrel * 0.5, 0) * CFrame.Angles(0, (k / 3) * math.pi, 0),
			(k == 1) and colB or colA, mat)
		p.Transparency, p.Reflectance = transp or 0, refl or 0
	end
	local tipH = height * 0.28
	for i = 0, 2 do
		local t = i / 3
		local r = radius * (1 - t * 0.84)
		for k = 0, 2 do
			local p = part(m, BLOCK, Vector3.new(r * 2, tipH * 0.4, r * 1.16),
				cf * CFrame.new(0, barrel + tipH * (t + 0.16), 0) * CFrame.Angles(0, (k / 3) * math.pi, 0),
				(i % 2 == 0) and colB or colA, mat)
			p.Transparency, p.Reflectance = transp or 0, refl or 0
		end
	end
end

-- The same prism, plus everything a real specimen carries on top of the bare
-- form: growth steps riding the faces, a girdle at the shoulder, and a flaw
-- threading the body. Seeds never call this — their pixel language stands on
-- its own — so the extra parts land only where plants are.
--
-- The girdle is three blocks, never a hoop: a cylinder slid round a hexagon
-- reads as a ring somebody put there, not as the seam the crystal grew.
local function facetShard(m, cf, height, radius, colA, colB, transp, refl, seed, veinCol, mat)
	shard(m, cf, height, radius, colA, colB, transp, refl, mat)
	local r = Random.new(seed or 1)
	local barrel = height * 0.72
	for i = 1, many(radius >= 3 and 4 or 2, 1) do
		local a = r:NextNumber(0, math.pi * 2)
		local st = part(m, BLOCK,
			Vector3.new(radius * r:NextNumber(0.44, 0.9), height * r:NextNumber(0.03, 0.07), radius * 0.44),
			cf * CFrame.new(0, barrel * r:NextNumber(0.12, 0.88), 0) * CFrame.Angles(0, a, 0)
				* CFrame.new(0, 0, radius * 0.66),
			(i % 2 == 0) and colA or colB, mat or GLASS)
		st.Transparency, st.Reflectance = transp or 0, math.min(1, (refl or 0) + 0.1)
	end
	if radius >= 1.8 then
		for k = 0, 2 do
			local g = part(m, BLOCK, Vector3.new(radius * 2.08, height * 0.04, radius * 1.22),
				cf * CFrame.new(0, barrel, 0) * CFrame.Angles(0, (k / 3) * math.pi + 0.2, 0),
				colB, mat or GLASS)
			g.Transparency, g.Reflectance = transp or 0, math.min(1, (refl or 0) + 0.12)
		end
	end
	-- The flaw wanders. A straight thread down the axis reads as a wire
	-- somebody ran through the glass, which is the mistake the volcano's
	-- lava vein already made once.
	if veinCol then
		local n = many(3, 2)
		local prev = (cf * CFrame.new(0, height * 0.08, 0)).Position
		for i = 1, n do
			local t = i / n
			local nxt = (cf * CFrame.new(radius * r:NextNumber(-0.4, 0.4),
				height * (0.08 + t * 0.78), radius * r:NextNumber(-0.34, 0.34))).Position
			local v = vein(m, prev, nxt, radius * 0.4, veinCol, NEON)
			if v then v.Transparency = 0.36 end
			prev = nxt
		end
	end
end

-- Cheap crystal for interiors packed with dozens of gems: two parts instead of
-- twelve. Close-packed gems read as a mass, so the facet detail is wasted there.
local function spike(m, cf, height, radius, colA, colB, transp, refl)
	local a = part(m, BLOCK, Vector3.new(radius * 2, height * 0.7, radius * 1.3),
		cf * CFrame.new(0, height * 0.35, 0), colA, GLASS)
	a.Transparency, a.Reflectance = transp or 0, refl or 0
	local b = part(m, BLOCK, Vector3.new(radius * 1.1, height * 0.34, radius * 0.7),
		cf * CFrame.new(0, height * 0.8, 0), colB, GLASS)
	b.Transparency, b.Reflectance = transp or 0, refl or 0
end

-- Druzy: the sugar crust of tiny crystals that covers a real specimen. Cheap
-- per part and it is what separates a mineral from a lump of coloured glass.
-- Every fifth grain is a second-generation crystal several times the size, so
-- the crust is graded rather than one uniform sprinkle.
local function druzy(m, at, rx, ry, count, colA, colB, seed)
	count = many(count, 5)
	local r = Random.new(seed)
	for i = 1, count do
		local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(-0.7, 1))
		local ce = math.cos(e)
		local on = at + Vector3.new(math.cos(a) * ce * rx, math.sin(e) * ry, math.sin(a) * ce * rx)
		local out = (on - at).Unit
		local s = r:NextNumber(1.4, 3.4)
		local g = part(m, BLOCK, Vector3.new(s, s, s * 2.2), CFrame.lookAt(on, on + out),
			(r:NextNumber() > 0.5) and colA or colB, GLASS)
		g.Transparency, g.Reflectance = 0.24, 0.36
		if i % 5 == 0 then
			local b = part(m, BLOCK, Vector3.new(s * 0.62, s * 0.62, s * 3.8),
				CFrame.lookAt(on + out * s * 0.7, on + out * 4), colB, GLASS)
			b.Transparency, b.Reflectance = 0.18, 0.42
		end
	end
end

-- Motes of crystal dust hanging in the air around a specimen.
local function motes(m, rx, y0, y1, count, col, seed)
	local r = Random.new(seed)
	for _ = 1, many(count, 4) do
		local s = r:NextNumber(0.9, 2.0)
		local g = part(m, BLOCK, Vector3.new(s, s, s), CFrame.new(r:NextNumber(-rx, rx), r:NextNumber(y0, y1), r:NextNumber(-rx, rx))
			* CFrame.Angles(r:NextNumber(0, 3), r:NextNumber(0, 3), r:NextNumber(0, 3)), col, NEON)
		g.Transparency = r:NextNumber(0.38, 0.62)
	end
end

-- Cracked stone floor that the crystals grow out of. Rounded boulders, not
-- stepped voxels: the facet belongs to the crystal, never to the rock.
--
-- Everything past the boulders is what makes it ground rather than a poured
-- pedestal: cleaved chips half-buried at their own angles, hairline cracks
-- running out of the middle, lichen and gravel round the rim, seedling
-- crystals pushing up through it, and dust drifting just above.
local function bedrock(m, rx, seed, veinCol)
	mound(m, rx, ROCK, ROCK_D, SLATE)
	local r = Random.new(seed)
	for _ = 1, many(14, 6) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.25, rx * 0.95)
		local s = r:NextNumber(4, 9)
		part(m, BALL, Vector3.new(s, s * 0.55, s * 0.85),
			CFrame.new(math.cos(a) * d, rx * 0.32, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			(r:NextNumber() > 0.5) and ROCK_D or C(128, 124, 140), SLATE)
	end
	for _ = 1, many(8, 3) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.3, rx * 0.9)
		local s = r:NextNumber(2.4, 5.2)
		part(m, BLOCK, Vector3.new(s, s * 0.34, s * 0.7),
			CFrame.new(math.cos(a) * d, rx * 0.34, math.sin(a) * d)
				* CFrame.Angles(r:NextNumber(-0.3, 0.3), r:NextNumber(0, 3), r:NextNumber(-0.3, 0.3)),
			(r:NextNumber() > 0.5) and ROCK or ROCK_L, SLATE)
	end
	for k = 1, many(6, 3) do
		local a = k * 2.4 + r:NextNumber(-0.3, 0.3)
		local d0, d1 = rx * r:NextNumber(0.18, 0.4), rx * r:NextNumber(0.62, 0.86)
		vein(m, Vector3.new(math.cos(a) * d0, rx * 0.35, math.sin(a) * d0),
			Vector3.new(math.cos(a + 0.4) * d1, rx * 0.33, math.sin(a + 0.4) * d1),
			r:NextNumber(0.9, 1.8), ROCK_D, SLATE)
	end
	ring(m, Vector3.new(0, rx * 0.32, 0), rx * 0.78, 11, 3.4, { MOSS, MOSS_D, ROCK_L }, seed + 3, PEBBLE, 1.0, 0.42)
	ring(m, Vector3.new(0, rx * 0.28, 0), rx * 0.9, 9, 2.6, { ROCK, ROCK_D, DUST }, seed + 4, SLATE, 0.6, 0.6)
	for _ = 1, many(5, 2) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.4, rx * 0.86)
		spike(m, CFrame.new(math.cos(a) * d, rx * 0.32, math.sin(a) * d)
			* CFrame.Angles(r:NextNumber(-0.3, 0.3), r:NextNumber(0, 3), r:NextNumber(-0.3, 0.3)),
			r:NextNumber(2.4, 5.0), r:NextNumber(0.5, 1.0), C(214, 220, 232), C(176, 190, 208), 0.3, 0.34)
	end
	if veinCol then
		for k = 0, many(5, 3) - 1 do
			local a = k * 1.31
			local pts = {}
			for i = 0, 4 do
				local t = i / 4
				pts[i + 1] = Vector3.new(math.cos(a + t * 0.9) * rx * (0.15 + t * 0.72),
					rx * 0.46, math.sin(a + t * 0.9) * rx * (0.15 + t * 0.72))
			end
			for i = 1, 4 do
				local seg = part(m, BALL, Vector3.new(2.2, 1.2, (pts[i + 1] - pts[i]).Magnitude + 1.4),
					CFrame.lookAt(pts[i]:Lerp(pts[i + 1], 0.5), pts[i + 1]), veinCol, NEON)
				seg.Transparency = 0.32
			end
		end
	end
	speck(m, Vector3.new(0, rx * 0.62, 0), rx * 1.0, rx * 0.3, 7, 1.1, { DUST, C(202, 206, 220) }, seed + 5, GLASS)
end

----------------------------------------------------------------
-- Зёрна. Гладкая галька, из которой уже лезет камень: у каждой свой
-- способ — кварц из трещины, аметист из кармана, жеода расколота, опал
-- отполирован с одного бока, обсидиан сам себе галька. Огранка остаётся
-- у кристалла, галька — только эллипсоиды.
----------------------------------------------------------------

local kernel, seam, freckle = Common.kernel, Common.seam, Common.freckle

-- A rounded grey stone with lumps and a lichen spot: the matrix every gem
-- here grew in. `cf` is its frame; the lumps ride its skin.
local function pebble(m, cf, rx, ry, rz, seed)
	kernel(m, cf, rx, ry, rz, ROCK, ROCK_D, ROCK_L, SLATE)
	local r = Random.new(seed)
	for i = 1, many(8, 4) do
		local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(-0.7, 0.9))
		local ce = math.cos(e)
		local sz = r:NextNumber(1.8, 3.4)
		part(m, BALL, Vector3.new(sz, sz * 0.7, sz * 0.9),
			cf * CFrame.new(math.cos(a) * ce * rx * 0.92, math.sin(e) * ry * 0.92, math.sin(a) * ce * rz * 0.92) * CFrame.Angles(e, -a, 0),
			(i % 3 == 0) and ROCK_L or ((i % 2 == 0) and ROCK or ROCK_D), (i % 2 == 0) and PEBBLE or SLATE)
	end
	part(m, BALL, Vector3.new(3.0, 0.6, 2.6), cf * CFrame.new(-rx * 0.5, ry * 0.7, rz * 0.4) * CFrame.Angles(0.4, 0.6, -0.5), MOSS, PEBBLE)
	part(m, BALL, Vector3.new(1.8, 0.5, 1.6), cf * CFrame.new(rx * 0.6, ry * 0.4, -rz * 0.6) * CFrame.Angles(-0.4, 1.2, 0.5), MOSS_D, PEBBLE)
end

-- Cleaved chips of the same stone lying round the foot of the pebble
local function chips(m, seed, colA, colB, n)
	local r = Random.new(seed)
	for _ = 1, many(n or 5, 2) do
		local a = r:NextNumber(0, math.pi * 2)
		local d = r:NextNumber(5.0, 7.4)
		local sz = r:NextNumber(1.2, 2.2)
		local c = part(m, BLOCK, Vector3.new(sz, sz * 0.5, sz * 1.4),
			CFrame.new(math.cos(a) * d, 0.5, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), r:NextNumber(-0.2, 0.2)),
			(r:NextNumber() > 0.5) and colA or colB, GLASS)
		c.Transparency, c.Reflectance = 0.26, 0.34
	end
end

function Crystal.seeds.QuartzSeed(m)
	-- a pebble split across the top, a milky quartz point grown out of the
	-- split at an angle, druzy sugar in the crack round it
	local A, B, MILK = C(236, 240, 246), C(198, 210, 226), C(212, 222, 238)
	local cf = CFrame.new(0, 6.0, 0) * CFrame.Angles(0, 0.4, math.rad(6))
	pebble(m, cf, 6.4, 5.6, 5.8, 7101)
	local crack = vein(m, cf:PointToWorldSpace(Vector3.new(-5.4, 2.4, 1.0)), cf:PointToWorldSpace(Vector3.new(5.0, 3.0, -1.4)), 1.4, C(50, 48, 60), SLATE)
	facetShard(m, CFrame.new(0.4, 9.0, 0) * CFrame.Angles(math.rad(-14), 0.3, math.rad(18)), 11, 2.6, A, B, 0.3, 0.3, 7102, MILK)
	facetShard(m, CFrame.new(-2.8, 8.4, 1.0) * CFrame.Angles(math.rad(10), 1.4, math.rad(-32)), 6.4, 1.5, B, A, 0.28, 0.32, 7103)
	druzy(m, Vector3.new(0.4, 9.4, 0), 3.4, 1.4, 12, A, B, 7104)
	chips(m, 7105, A, MILK)
end

function Crystal.seeds.AmethystSeed(m)
	-- a pebble with a pocket in its face: a dark hollow packed with purple
	-- points growing toward the viewer, the rim of it chalky
	local A, B, DEEP, PALE = C(176, 126, 232), C(120, 74, 182), C(80, 44, 130), C(214, 182, 250)
	local cf = CFrame.new(0, 6.4, 0) * CFrame.Angles(math.rad(-16), 0.2, 0)
	pebble(m, cf, 6.6, 6.0, 5.8, 7201)
	local mouth = cf * CFrame.new(0, 0.8, 4.6)
	part(m, BALL, Vector3.new(7.4, 6.4, 3.0), mouth, C(36, 26, 52), SLATE)
	local g = Random.new(7202)
	for _ = 1, many(14, 7) do
		local u, v = g:NextNumber(-1, 1), g:NextNumber(-1, 1)
		if u * u + v * v < 0.8 then
			local deep = 1 - math.sqrt(u * u + v * v) / 0.9
			spike(m, mouth * CFrame.new(u * 2.8, v * 2.4, 0.4) * CFrame.Angles(math.rad(90) + g:NextNumber(-0.3, 0.3), 0, g:NextNumber(-0.3, 0.3)),
				2.4 + deep * 4.4, 0.8 + deep * 0.8, (g:NextNumber() > 0.5) and A or PALE, (g:NextNumber() > 0.5) and B or DEEP, 0.2, 0.36)
		end
	end
	ring(m, mouth.Position, 3.6, 9, 1.4, { C(206, 212, 218), ROCK_L }, 7203, PEBBLE, 0.2, 0.8)
	chips(m, 7204, A, PALE)
end

function Crystal.seeds.ObsidianSeed(m)
	-- volcanic glass is its own pebble: a black teardrop with a glassy
	-- skin (a mirror one reflected the sky and came out as a blue egg), a conchoidal chip out of one shoulder and a lit edge where the
	-- glass runs thinnest, two flakes of it at the foot
	local A, B, EDGE = C(28, 26, 38), C(56, 50, 74), C(146, 118, 196)
	local cf = CFrame.new(0, 7.4, 0) * CFrame.Angles(0, 0.5, math.rad(-10))
	kernel(m, cf, 5.0, 7.2, 4.4, A, C(18, 16, 26), C(96, 86, 128), GLASS)
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then p.Reflectance = 0.14 end
	end
	part(m, BALL, Vector3.new(2.2, 3.4, 2.0), cf * CFrame.new(0, 7.6, 0), A, GLASS).Reflectance = 0.14
	-- the chip: a shell-shaped scoop out of the shoulder with ripples in it
	local scoop = cf * CFrame.new(2.6, 2.4, 3.0) * CFrame.Angles(0.5, 0.6, 0)
	part(m, BALL, Vector3.new(4.0, 3.4, 1.6), scoop, B, GLASS).Reflectance = 0.18
	for i = 1, 3 do
		local rp = part(m, BALL, Vector3.new(3.4 - i * 0.7, 2.6 - i * 0.5, 0.5), scoop * CFrame.new(0, 0, 0.5 + i * 0.25), (i % 2 == 0) and A or C(76, 68, 100), GLASS)
		rp.Reflectance = 0.18
	end
	local e = part(m, BALL, Vector3.new(0.7, 9.0, 1.4), cf * CFrame.new(-4.6, 0.4, 0.8), EDGE, NEON)
	e.Transparency = 0.4
	for k = 1, 2 do
		local fl = part(m, BALL, Vector3.new(3.4, 0.6, 2.6), CFrame.new(3.8 - k * 6.8, 0.4, 3.2 + k * 0.6) * CFrame.Angles(0, k * 1.1, 0), A, GLASS)
		fl.Reflectance = 0.18
	end
	ring(m, Vector3.new(0, 0.5, 0), 5.0, 8, 1.2, { A, B, ROCK_D }, 7501, GLASS, 0.3, 0.4)
end

function Crystal.seeds.SkyshardSeed(m)
	-- a pebble frosted with cold, and above it a splinter of sky crystal
	-- hovering, held there by three threads of light with two motes of its
	-- own in orbit
	local A, B, LIGHT = C(156, 212, 250), C(98, 160, 224), C(200, 238, 255)
	local cf = CFrame.new(0, 5.4, 0) * CFrame.Angles(0, 0.3, 0)
	pebble(m, cf, 6.0, 4.8, 5.6, 7701)
	for k = 1, many(6, 3) do
		local a = k * 1.05
		local fr = part(m, BALL, Vector3.new(2.6, 0.6, 2.0), cf * CFrame.new(math.cos(a) * 4.6, 2.6 + (k % 2) * 0.8, math.sin(a) * 4.2) * CFrame.Angles(0.3, -a, 0), C(226, 240, 252), GLASS)
		fr.Transparency, fr.Reflectance = 0.3, 0.4
	end
	local top = Vector3.new(0, 15.4, 0)
	facetShard(m, CFrame.new(top) * CFrame.Angles(math.rad(180), 0.4, math.rad(8)), 8.4, 2.2, A, B, 0.26, 0.34, 7702, LIGHT)
	local knot = part(m, BALL, Vector3.new(2.4, 2.0, 2.4), CFrame.new(0, 9.4, 0), LIGHT, NEON)
	knot.Transparency = 0.4
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2 + 0.4
		local from = Vector3.new(math.cos(a) * 3.6, 9.4, math.sin(a) * 3.6)
		local to = top + Vector3.new(math.cos(a) * 1.0, -3.4, math.sin(a) * 1.0)
		local beam = part(m, CYL, Vector3.new((to - from).Magnitude, 0.6, 0.6), CFrame.lookAt(from:Lerp(to, 0.5), to) * CFrame.Angles(0, math.rad(90), 0), LIGHT, NEON)
		beam.Transparency = 0.5
		local root = part(m, BALL, Vector3.new(1.4, 1.2, 1.4), CFrame.new(from), LIGHT, NEON)
		root.Transparency = 0.4
	end
	for k = 1, 2 do
		local a = k * 2.2
		spike(m, CFrame.new(top + Vector3.new(math.cos(a) * 4.4, -1.0 + k * 1.6, math.sin(a) * 4.4)) * CFrame.Angles(a, 0.6, 0.4), 2.6, 0.7, A, LIGHT, 0.3, 0.4)
	end
	motes(m, 6, 8, 20, 6, LIGHT, 7703)
end

function Crystal.seeds.GeodeSeed(m)
	-- a nodule cracked clean in two and laid open, both halves lined with
	-- points, the smaller half tipped on its back
	local A, B = C(104, 214, 226), C(48, 152, 178)
	local halves = { { CFrame.new(-3.8, 4.6, 0) * CFrame.Angles(math.rad(-30), math.rad(-34), math.rad(-14)), 1.0 },
		{ CFrame.new(4.4, 3.6, 1.4) * CFrame.Angles(math.rad(-58), math.rad(40), math.rad(16)), 0.8 } }
	for hi, h in ipairs(halves) do
		local cf, sc = h[1], h[2]
		kernel(m, cf * CFrame.new(0, 0, -1.4 * sc), 5.0 * sc, 5.4 * sc, 3.2 * sc, ROCK_D, C(50, 46, 60), ROCK, SLATE)
		local r = Random.new(7300 + hi)
		for _ = 1, many(6, 3) do
			local u, v = r:NextNumber(-1, 1), r:NextNumber(-1, 1)
			local sz = r:NextNumber(1.8, 3.0) * sc
			part(m, BALL, Vector3.new(sz, sz * 0.8, sz * 0.9), cf * CFrame.new(u * 3.6 * sc, v * 4.0 * sc, -3.0 * sc), (r:NextNumber() > 0.5) and ROCK or ROCK_L, PEBBLE)
		end
		part(m, BALL, Vector3.new(8.8 * sc, 9.6 * sc, 1.6), cf * CFrame.new(0, 0, 0.4), C(96, 92, 108), SLATE)
		part(m, BALL, Vector3.new(6.8 * sc, 7.4 * sc, 1.4), cf * CFrame.new(0, 0, 0.9), C(30, 38, 50), SLATE)
		local g = Random.new(7310 + hi)
		for _ = 1, many(14, 7) do
			local u, v = g:NextNumber(-1, 1), g:NextNumber(-1, 1)
			if u * u + v * v < 0.85 then
				local deep = 1 - math.sqrt(u * u + v * v) / 0.95
				spike(m, cf * CFrame.new(u * 3.0 * sc, v * 3.4 * sc, 1.2) * CFrame.Angles(math.rad(90) + g:NextNumber(-0.3, 0.3), 0, g:NextNumber(-0.3, 0.3)),
					(1.6 + deep * 3.6) * sc, (0.6 + deep * 0.7) * sc, A, B, 0.2, 0.36)
			end
		end
		ring(m, (cf * CFrame.new(0, 0, 0.6)).Position, 4.2 * sc, 8, 1.2 * sc, { C(206, 212, 218), ROCK_L }, 7320 + hi, PEBBLE, 0, 0.8)
	end
	chips(m, 7330, A, ROCK_L, 4)
	local mote = part(m, BALL, Vector3.new(1.0, 1.0, 1.0), CFrame.new(0.4, 11, 1.4), A, NEON)
	mote.Transparency = 0.4
end

function Crystal.seeds.PrismSeed(m)
	-- a pebble with a clear point standing on it, and the colour the point
	-- splits thrown across the stone in six fans of light
	local CLEAR, CLEAR_D = C(238, 244, 252), C(202, 218, 238)
	local BAND = { C(238, 96, 96), C(244, 176, 84), C(240, 232, 110), C(126, 216, 132), C(110, 176, 244), C(168, 124, 228) }
	local cf = CFrame.new(0, 5.2, 0) * CFrame.Angles(0, 0.6, 0)
	pebble(m, cf, 6.4, 4.6, 6.0, 7401)
	facetShard(m, CFrame.new(0, 8.4, 0) * CFrame.Angles(math.rad(6), 0.2, math.rad(-8)), 12, 2.8, CLEAR, CLEAR_D, 0.44, 0.34, 7402, C(196, 216, 244))
	for i, col in ipairs(BAND) do
		local a = (i / 6) * math.pi * 2 + 0.3
		local fan = part(m, BALL, Vector3.new(2.6, 0.4, 6.4), CFrame.new(math.cos(a) * 5.4, 0.6, math.sin(a) * 5.4) * CFrame.Angles(0, -a + math.pi / 2, 0), col, NEON)
		fan.Transparency = 0.55
		-- and a slat of the same colour caught inside the crystal
		local sl = part(m, BLOCK, Vector3.new(2.0, 0.6, 1.4), CFrame.new(0, 9.6 + i * 1.2, 0) * CFrame.Angles(0, a, 0), col, NEON)
		sl.Transparency = 0.5
	end
	druzy(m, Vector3.new(0, 8.6, 0), 3.4, 1.4, 10, CLEAR, CLEAR_D, 7403)
	chips(m, 7404, CLEAR, CLEAR_D, 4)
end

function Crystal.seeds.OpalSeed(m)
	-- a white pebble polished flat on the face that looks at you, and in the
	-- polish the fire: patches of colour lying under the skin, a chip of cut
	-- opal on the crown
	local BODY, BODY_D = C(232, 236, 240), C(192, 206, 218)
	local FIRE = { C(126, 232, 208), C(160, 176, 250), C(250, 176, 214), C(250, 220, 150), C(180, 250, 176) }
	local cf = CFrame.new(0, 6.0, 0) * CFrame.Angles(math.rad(-12), 0.2, 0)
	kernel(m, cf, 6.2, 5.6, 5.4, C(206, 200, 196), C(150, 142, 140), C(236, 232, 228), SLATE)
	local r = Random.new(7601)
	for i = 1, many(6, 3) do
		local a, e = r:NextNumber(0, math.pi * 2), math.asin(r:NextNumber(-0.6, 0.9))
		local sz = r:NextNumber(1.8, 3.0)
		part(m, BALL, Vector3.new(sz, sz * 0.7, sz * 0.9), cf * CFrame.new(math.cos(a) * math.cos(e) * 5.6, math.sin(e) * 5.0, math.sin(a) * math.cos(e) * 4.9) * CFrame.Angles(e, -a, 0),
			(i % 2 == 0) and C(206, 200, 196) or C(176, 170, 168), PEBBLE)
	end
	-- the polished window: a flattened pale lens set into the front
	local win = cf * CFrame.new(0, 0.6, 4.6) * CFrame.Angles(math.rad(-10), 0, 0)
	local w = part(m, BALL, Vector3.new(8.4, 7.0, 2.6), win, BODY, GLASS)
	w.Transparency, w.Reflectance = 0.2, 0.36
	for i = 1, many(10, 5) do
		local u, v = r:NextNumber(-1, 1), r:NextNumber(-1, 1)
		if u * u + v * v < 0.85 then
			local f = part(m, BALL, Vector3.new(r:NextNumber(1.4, 2.6), r:NextNumber(1.0, 2.0), 0.7), win * CFrame.new(u * 3.0, v * 2.4, 1.0) * CFrame.Angles(0, 0, r:NextNumber(0, 3)), FIRE[i % 5 + 1], NEON)
			f.Transparency = 0.38
		end
	end
	facetShard(m, CFrame.new(-1.0, 11.0, -0.6) * CFrame.Angles(math.rad(12), 0.8, math.rad(-20)), 6.0, 1.6, BODY, C(240, 244, 248), 0.32, 0.4, 7602, C(198, 238, 244))
	motes(m, 5, 6, 16, 5, C(198, 238, 244), 7603)
	chips(m, 7604, BODY, BODY_D, 4)
end

function Crystal.seeds.DiamondSeed(m)
	-- rarest: a brilliant already cut, sitting in the gold-veined stone it
	-- came out of, a hoop of light round its girdle and sparkle off the crown
	local A, B, LIGHT, LIGHT_W = C(214, 232, 250), C(172, 204, 240), C(170, 236, 255), C(214, 240, 255)
	local GOLD, GOLD_D = C(226, 186, 108), C(168, 130, 66)
	local cf = CFrame.new(0, 4.8, 0) * CFrame.Angles(0, 0.3, 0)
	pebble(m, cf, 6.4, 4.4, 6.0, 7801)
	local r = Random.new(7802)
	for i = 1, many(6, 3) do
		local a = r:NextNumber(0, math.pi * 2)
		vein(m, cf:PointToWorldSpace(Vector3.new(math.cos(a) * 5.4, r:NextNumber(-2, 1), math.sin(a) * 5.0)),
			cf:PointToWorldSpace(Vector3.new(math.cos(a + 0.7) * 5.2, r:NextNumber(0, 3.4), math.sin(a + 0.7) * 4.8)), 0.8, (i % 2 == 0) and GOLD or GOLD_D, METAL)
	end
	-- prongs of gold holding the stone
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.4
		part(m, BALL, Vector3.new(1.6, 4.4, 1.6), CFrame.new(math.cos(a) * 4.6, 9.4, math.sin(a) * 4.6) * CFrame.Angles(math.cos(a) * -0.3, -a, math.sin(a) * -0.3), GOLD, METAL)
		part(m, BALL, Vector3.new(1.4, 1.4, 1.4), CFrame.new(math.cos(a) * 4.0, 11.6, math.sin(a) * 4.0), C(240, 214, 152), METAL)
	end
	-- pavilion: hexagon layers narrowing downward, then the crown above
	for i = 0, 4 do
		local t = i / 5
		local rad = 5.2 * (1 - t * 0.78)
		for k = 0, 2 do
			local p = part(m, BLOCK, Vector3.new(rad * 2, 1.7, rad * 1.16),
				CFrame.new(0, 11.0 - i * 1.5, 0) * CFrame.Angles(0, (k / 3) * math.pi + t, 0), (i % 2 == 0) and A or B, GLASS)
			p.Transparency, p.Reflectance = 0.24, 0.46
		end
	end
	for k = 0, 2 do
		local p = part(m, BLOCK, Vector3.new(12, 2.2, 7.0), CFrame.new(0, 12.6, 0) * CFrame.Angles(0, (k / 3) * math.pi, 0), A, GLASS)
		p.Transparency, p.Reflectance = 0.2, 0.5
	end
	for i = 0, 2 do
		local rad = 5.0 * (1 - i * 0.3)
		for k = 0, 2 do
			local p = part(m, BLOCK, Vector3.new(rad * 2, 1.4, rad * 1.16),
				CFrame.new(0, 14.2 + i * 1.2, 0) * CFrame.Angles(0, (k / 3) * math.pi + i * 0.4, 0), (i % 2 == 0) and B or A, GLASS)
			p.Transparency, p.Reflectance = 0.22, 0.48
		end
	end
	local tbl = part(m, CYL, Vector3.new(0.8, 5.4, 5.4), CFrame.new(0, 16.6, 0) * CFrame.Angles(0, 0, math.rad(90)), LIGHT_W, NEON)
	tbl.Transparency = 0.3
	for i = 1, many(6, 3) do
		local a = (i / 6) * math.pi * 2
		local v = vein(m, Vector3.new(math.cos(a) * 2.6, 16.4, math.sin(a) * 2.6), Vector3.new(math.cos(a) * 6.0, 12.8, math.sin(a) * 6.0), 0.5, LIGHT_W, NEON)
		if v then v.Transparency = 0.45 end
	end
	-- the hoop of light: a ring of beads, not a disc
	ring(m, Vector3.new(0, 12.6, 0), 7.6, 14, 0.9, { LIGHT, LIGHT_W }, 7803, NEON, 0, 1.0)
	-- sparkle: crossed slivers off the crown
	for i = 1, many(3, 2) do
		local a = i * 2.1
		local at = Vector3.new(math.cos(a) * 6.2, 15.4 + (i % 2) * 2, math.sin(a) * 6.2)
		for k = 0, 1 do
			local sl = part(m, BLOCK, Vector3.new(0.35, 2.6, 0.35), CFrame.new(at) * CFrame.Angles(0, -a, math.rad(45 + k * 90)), LIGHT_W, NEON)
			sl.Transparency = 0.25
		end
	end
	chips(m, 7804, A, LIGHT_W, 4)
end

----------------------------------------------------------------
-- Plants
----------------------------------------------------------------

function Crystal.plants.QuartzCluster(m)
	local A, B = C(236, 240, 246), C(198, 210, 226)
	local MILK = C(212, 222, 238)
	bedrock(m, 10, 7110)
	local r = Random.new(7111)
	local spots = { { 0, 0, 46, 6.4 }, { -8.5, 5, 32, 4.6 }, { 8, -6, 27, 4.0 }, { 4.5, 8.5, 21, 3.4 },
		{ -9.5, -5, 18, 3.0 }, { 2, -9.5, 14, 2.6 }, { 10, 4, 12, 2.2 }, { -4, 10, 10, 2.0 }, { 6, -10, 9, 1.8 } }
	for i = 1, many(#spots, 5) do
		local s = spots[i]
		local x, z, h, rad = s[1], s[2], s[3], s[4]
		local lean = r:NextNumber(-0.16, 0.16)
		facetShard(m, CFrame.new(x, 4, z) * CFrame.Angles(lean, r:NextNumber(0, 3), lean * 0.7),
			h, rad, A, B, 0.3, 0.3, 7150 + i, (i <= 4) and MILK or nil)
		if i <= 4 then druzy(m, Vector3.new(x, 4 + h * 0.3, z), rad * 1.5, h * 0.3, 14, A, B, 7130 + i) end
		-- rubble at the foot so it grows out of stone, not out of nothing
		local rr = Random.new(7120 + i)
		for _ = 1, many(6, 2) do
			local ra, rd = rr:NextNumber(0, math.pi * 2), rr:NextNumber(rad * 0.6, rad * 1.5)
			local sz = rr:NextNumber(3, 6)
			part(m, BALL, Vector3.new(sz, sz * 0.6, sz * 0.9),
				CFrame.new(x + math.cos(ra) * rd, 5, z + math.sin(ra) * rd) * CFrame.Angles(0, rr:NextNumber(0, 3), 0),
				(rr:NextNumber() > 0.5) and ROCK or ROCK_D, SLATE)
		end
		-- a companion toppled on its side at the foot. A cluster where every
		-- crystal stands upright reads as a row of teeth.
		if i <= 5 then
			local ca = rr:NextNumber(0, math.pi * 2)
			shard(m, CFrame.new(x + math.cos(ca) * rad * 2.3, 4.6, z + math.sin(ca) * rad * 2.3)
				* CFrame.Angles(math.rad(76), ca, 0), h * 0.3, rad * 0.5, B, A, 0.28, 0.32)
		end
	end
	-- cleaved flakes shed as the cluster grew, thickest at the middle
	ring(m, Vector3.new(0, 4.6, 0), 6, 14, 2.4, { A, B, MILK }, 7160, GLASS, 0.5, 0.34)
	ring(m, Vector3.new(1, 4.4, -2), 8.6, 11, 2.0, { B, MILK, ROCK }, 7161, GLASS, 0.4, 0.3)
	speck(m, Vector3.new(0, 20, 0), 12, 13, 16, 1.2, { A, MILK }, 7170, GLASS)
end

function Crystal.plants.QuartzClusterExtra() end

function Crystal.plants.AmethystSpire(m)
	local A, B, DEEP = C(176, 126, 232), C(120, 74, 182), C(80, 44, 130)
	local PALE = C(214, 182, 250)
	bedrock(m, 10, 7210, C(168, 118, 224))
	facetShard(m, CFrame.new(0, 4, 0), 68, 8.0, A, B, 0.26, 0.32, 7215, PALE)
	-- Phantoms: earlier, smaller crystals frozen inside the body. Amethyst is
	-- known for them, and they only show at all because the shell is glass.
	for i = 1, many(3, 1) do
		shard(m, CFrame.new(0, 4, 0), 68 * (0.28 + i * 0.2), 8.0 * (0.3 + i * 0.2), DEEP, B, 0.52, 0.2)
	end
	druzy(m, Vector3.new(0, 22, 0), 11, 20, 34, A, B, 7220)
	local r = Random.new(7211)
	-- The angle divides by the ACTUAL count, never by the literal. Divide by
	-- eleven and cut to six and the ring bunches into an arc down one side.
	local ns = many(11, 6)
	for k = 0, ns - 1 do
		local a = (k / ns) * math.pi * 2 + 0.3
		local d = r:NextNumber(6.5, 10)
		local h = r:NextNumber(16, 36)
		facetShard(m, CFrame.new(math.cos(a) * d, 4, math.sin(a) * d)
			* CFrame.Angles(math.sin(a) * 0.24, -a, math.cos(a) * -0.24),
			h, r:NextNumber(2.6, 4.4), A, B, 0.28, 0.3, 7240 + k, (k % 3 == 0) and PALE or nil)
	end
	motes(m, 14, 12, 70, 14, A, 7230)
	-- darker growths clinging to the main spire halfway up
	local ng = many(6, 3)
	for k = 0, ng - 1 do
		local a = (k / ng) * math.pi * 2
		facetShard(m, CFrame.new(math.cos(a) * 7.4, 22 + (k % 3) * 9, math.sin(a) * 7.4)
			* CFrame.Angles(math.sin(a) * 1.0, -a, math.cos(a) * -1.0), 13, 2.2, B, DEEP, 0.22, 0.34, 7260 + k)
	end
	-- A second spire off to one side, past its prime and blunter than the
	-- main one. Symmetry around a single axis is what makes a crystal read
	-- as a machined part.
	facetShard(m, CFrame.new(-7.5, 4, -8) * CFrame.Angles(0.12, 1.1, -0.08), 38, 5.0, B, A, 0.28, 0.32, 7270, PALE)
	druzy(m, Vector3.new(-7.5, 16, -8), 7, 12, 18, A, B, 7271)
	-- a beard of micro-crystals where the spire meets the rock
	local nbd = many(12, 7)
	for k = 1, nbd do
		local a = (k / nbd) * math.pi * 2 + 0.5
		local d = 8.4 + (k % 3) * 1.3
		spike(m, CFrame.new(math.cos(a) * d, 4.4, math.sin(a) * d)
			* CFrame.Angles(math.cos(a) * 0.5, -a, math.sin(a) * -0.5),
			4 + (k % 4) * 2.2, 1.0 + (k % 3) * 0.3, PALE, B, 0.26, 0.34)
	end
	ring(m, Vector3.new(0, 4.6, 0), 8.4, 13, 2.2, { A, B, DEEP }, 7280, GLASS, 0.6, 0.34)
	speck(m, Vector3.new(0, 30, 0), 14, 22, 14, 1.3, { PALE, A }, 7290, GLASS)
end

function Crystal.plants.GeodeBloom(m)
	local A, B = C(104, 214, 226), C(48, 152, 178)
	local A2, B2 = C(180, 244, 250), C(72, 190, 206)
	-- the layers a geode is cut to show, laid down oldest at the wall
	local BANDS = { C(122, 178, 192), C(70, 132, 158), C(152, 208, 216), C(56, 110, 140), C(178, 222, 228) }
	bedrock(m, 11, 7310, C(96, 202, 216))
	-- A boulder split in two and laid open like a book, both cut faces turned
	-- toward the viewer. The halves are ROCKS now, not eggs: the crust is a
	-- knobbly mass of lumps in three sizes, the rim of the cut is chipped and
	-- lumpy, and the two halves lean apart at their own angles. Cut clean
	-- and stacked with tidy bands they read as a pair of blue rings.
	for side = -1, 1, 2 do
		local lean = CFrame.new(side * 11.5, 14, -3 + side * 1.5)
			* CFrame.Angles(math.rad(-34 - side * 4), math.rad(side * 28), math.rad(side * 6))
		part(m, BALL, Vector3.new(26, 27, 17), lean, ROCK_D, SLATE)
		local r = Random.new(7320 + side)
		-- crust: big lumps, then a second grade of smaller ones over them
		for _ = 1, many(14, 6) do
			local u, v = r:NextNumber(-1, 1), r:NextNumber(-1, 1)
			local sz = r:NextNumber(6, 10)
			part(m, BALL, Vector3.new(sz, sz * r:NextNumber(0.7, 1.1), sz * 0.8),
				lean * CFrame.new(u * 11, v * 12, -6.4 - math.abs(u * v) * 2) * CFrame.Angles(r:NextNumber(0, 3), r:NextNumber(0, 3), 0),
				(r:NextNumber() > 0.5) and ROCK or ROCK_D, SLATE)
		end
		for _ = 1, many(16, 6) do
			local u, v = r:NextNumber(-1, 1), r:NextNumber(-1, 1)
			local sz = r:NextNumber(2.4, 4.4)
			part(m, BALL, Vector3.new(sz, sz * 0.8, sz),
				lean * CFrame.new(u * 12.5, v * 13.5, -7.4), (r:NextNumber() > 0.5) and ROCK_L or ROCK, PEBBLE)
		end
		-- lichen on the weathered outside, none on the fresh break
		for _ = 1, many(8, 3) do
			local u, v = r:NextNumber(-1, 1), r:NextNumber(-1, 1)
			local sz = r:NextNumber(3.0, 5.6)
			part(m, BALL, Vector3.new(sz, sz * 0.45, sz * 0.9),
				lean * CFrame.new(u * 11, v * 12, -9.4) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
				(r:NextNumber() > 0.5) and MOSS or MOSS_D, PEBBLE)
		end
		-- the hollow: a pale rim around a dark dish sunk into the cut face
		part(m, BALL, Vector3.new(25, 26, 5.4), lean * CFrame.new(0, 0, 6.6), C(96, 92, 108), SLATE)
		-- Agate banding, the thing a geode is cut open to show. A stack of
		-- discs, each narrower than the last and each a step nearer the
		-- viewer, so what reads from the front is concentric rings — but the
		-- discs are OFF-CENTRE and unequal, the way real banding wanders
		for b = 1, many(5, 3) do
			local w = 23.4 - b * 1.6
			part(m, BALL, Vector3.new(w * r:NextNumber(0.94, 1.02), w * 1.08, 2.6),
				lean * CFrame.new(r:NextNumber(-1.2, 1.2), r:NextNumber(-1.4, 1.0) - b * 0.3, 7.2 + b * 0.36), BANDS[b], SLATE)
		end
		part(m, BALL, Vector3.new(11.4, 12.4, 2.6), lean * CFrame.new(0.4, -1.2, 9.4), C(30, 38, 50), SLATE)
		-- gems grow along the face normal, not straight up; three sizes and
		-- two blues, tallest where the cavity was deepest. Dense enough that
		-- the hollow reads as a bowl of crystal, not a black hole in a ring
		local g = Random.new(7340 + side)
		for _ = 1, many(46, 16) do
			local u, v = g:NextNumber(-1, 1), g:NextNumber(-1, 1)
			if u * u + v * v < 0.9 then
				local deep = 1 - math.sqrt(u * u + v * v) / 0.95
				spike(m, lean * CFrame.new(u * 9.0, v * 10.0 - 1.2, 10.0)
					* CFrame.Angles(math.rad(90) + g:NextNumber(-0.3, 0.3), 0, g:NextNumber(-0.3, 0.3)),
					4 + deep * 11 + g:NextNumber(0, 3), 1.4 + deep * 2.0, (g:NextNumber() > 0.6) and A2 or A, (g:NextNumber() > 0.5) and B or B2, 0.18, 0.36)
			end
		end
		-- chalky lip where the crust breaks over onto the cut face: chipped,
		-- uneven, some lumps rolled over the edge
		local nl = many(15, 8)
		for k = 1, nl do
			local la = (k / nl) * math.pi * 2 + g:NextNumber(-0.1, 0.1)
			local sz = 2.2 + g:NextNumber(0, 2.4)
			part(m, BALL, Vector3.new(sz, sz * 0.8, sz * 1.3),
				lean * CFrame.new(math.cos(la) * (11.4 + g:NextNumber(-0.8, 0.8)), math.sin(la) * (12.4 + g:NextNumber(-0.8, 0.8)), 6.4 + g:NextNumber(-0.6, 1.2))
					* CFrame.Angles(g:NextNumber(-0.4, 0.4), 0, la),
				(k % 3 == 0) and C(206, 212, 218) or ((k % 3 == 1) and ROCK_L or ROCK), PEBBLE)
		end
	end
	-- rubble between the halves where they broke: the split had to leave chips
	local rb = Random.new(7331)
	for _ = 1, many(12, 5) do
		local sz = rb:NextNumber(1.6, 3.6)
		part(m, BLOCK, Vector3.new(sz, sz * 0.5, sz * 0.8),
			CFrame.new(rb:NextNumber(-6, 6), 4.6 + rb:NextNumber(0, 1.2), rb:NextNumber(-8, 6))
				* CFrame.Angles(rb:NextNumber(-0.4, 0.4), rb:NextNumber(0, 3), rb:NextNumber(-0.4, 0.4)),
			(rb:NextNumber() > 0.5) and ROCK or ROCK_L, SLATE)
	end
	for _ = 1, many(8, 3) do
		spike(m, CFrame.new(rb:NextNumber(-5, 5), 4.8, rb:NextNumber(-6, 5))
			* CFrame.Angles(rb:NextNumber(-0.5, 0.5), rb:NextNumber(0, 3), rb:NextNumber(-0.5, 0.5)),
			rb:NextNumber(2.4, 5.0), rb:NextNumber(0.7, 1.3), A2, B, 0.22, 0.36)
	end
	druzy(m, Vector3.new(0, 16, -2), 13, 12, 22, A, B, 7350)
	motes(m, 14, 10, 40, 12, A, 7360)
	-- a spray of full crystals rising out of the split
	local nsp = many(7, 4)
	for k = 0, nsp - 1 do
		local a = (k / nsp) * math.pi - math.pi * 0.5
		facetShard(m, CFrame.new(math.cos(a) * 2.6, 24, -3 + math.sin(a) * 4) * CFrame.Angles(a * 0.4, 0, math.sin(a) * 0.4),
			11 + (k % 2) * 6, 2.2, A, B, 0.26, 0.3, 7380 + k, (k % 2 == 0) and C(180, 244, 250) or nil)
	end
	-- a third fragment that broke off the same stone, small enough to be
	-- rubble but cracked open the same way, and a whole unbroken nodule
	-- beside it that has not been opened
	local frag = CFrame.new(1, 7.0, 10) * CFrame.Angles(math.rad(-34), 0.4, 0.2)
	part(m, BALL, Vector3.new(12, 11, 8), frag, ROCK_D, SLATE)
	for _ = 1, many(6, 3) do
		local sz = rb:NextNumber(2.6, 4.4)
		part(m, BALL, Vector3.new(sz, sz * 0.8, sz), frag * CFrame.new(rb:NextNumber(-4, 4), rb:NextNumber(-4, 4), -3.2), ROCK, SLATE)
	end
	part(m, BALL, Vector3.new(9, 8.4, 2.6), frag * CFrame.new(0, 0, 3.4), C(30, 38, 50), SLATE)
	local nfg = many(9, 4)
	for k = 1, nfg do
		local fa = (k / nfg) * math.pi * 2
		spike(m, frag * CFrame.new(math.cos(fa) * 2.8, math.sin(fa) * 2.6, 4.8) * CFrame.Angles(math.rad(90), 0, 0),
			3 + (k % 3) * 1.6, 0.9, A, B, 0.22, 0.34)
	end
	local nod = Vector3.new(-9, 6.6, 8)
	part(m, BALL, Vector3.new(8.4, 7.4, 7.4), CFrame.new(nod) * CFrame.Angles(0.3, 0.8, 0), ROCK_D, SLATE)
	for _ = 1, many(6, 3) do
		local sz = rb:NextNumber(2.2, 3.6)
		local a, e = rb:NextNumber(0, math.pi * 2), rb:NextNumber(-0.5, 1)
		part(m, BALL, Vector3.new(sz, sz * 0.7, sz), CFrame.new(nod + Vector3.new(math.cos(a) * math.cos(e) * 3.8, math.sin(e) * 3.4, math.sin(a) * math.cos(e) * 3.4)), ROCK, PEBBLE)
	end
	ring(m, Vector3.new(0, 4.8, 3), 8.4, 12, 2.4, { ROCK, ROCK_L, B }, 7390, SLATE, 0.6, 0.4)
	speck(m, Vector3.new(0, 22, 2), 14, 14, 12, 1.2, { A, C(180, 244, 250) }, 7395, GLASS)
end

function Crystal.plants.PrismFern(m)
	local CLEAR, CLEAR_D = C(238, 244, 252), C(202, 218, 238)
	local BAND = { C(238, 96, 96), C(244, 176, 84), C(240, 232, 110), C(126, 216, 132), C(110, 176, 244), C(168, 124, 228) }
	bedrock(m, 10, 7410)
	-- A fern, not a rack of shelves: each frond is a glass rachis that
	-- rises, arches over and droops at the tip, with paired glass leaflets
	-- fanning off it that shorten toward the tip and tilt up off the spine.
	-- Every leaflet carries a slat of one rainbow colour under it, so the
	-- frond throws a spectrum along its length. The second pass laid flat
	-- slats sideways off a nearly horizontal spine, and the plant was a
	-- pile of glass plates on the rock.
	local nf = many(8, 5)
	for f = 0, nf - 1 do
		local yaw = (f / nf) * math.pi * 2 + 0.2
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local perp = Vector3.new(-dir.Z, 0, dir.X)
		local len = 19 + (f % 3) * 3
		local pts = arc(Vector3.new(0, 5, 0) + dir * 1.5, yaw, len, 17 + (f % 2) * 3, 9, 6, (f % 2 == 0) and 0.2 or -0.2)
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local seg = part(m, CYL, Vector3.new((b - a).Magnitude + 0.5, 2.0 - i * 0.2, 2.0 - i * 0.2),
				CFrame.lookAt(a:Lerp(b, 0.5), b) * CFrame.Angles(0, math.rad(90), 0), CLEAR_D, GLASS)
			seg.Transparency, seg.Reflectance = 0.36, 0.3
			local joint = part(m, BALL, Vector3.new(2.0 - i * 0.2, 2.0 - i * 0.2, 2.0 - i * 0.2), CFrame.new(b), CLEAR_D, GLASS)
			joint.Transparency, joint.Reflectance = 0.36, 0.3
		end
		for st = 1, 6 do
			local t = st / 6
			local at = pts[st + 1]
			local along = (pts[math.min(st + 2, #pts)] - pts[st]).Unit
			local ll = 9 * math.sin(t * math.pi * 0.8 + 0.3) + 1.5
			for side = -1, 1, 2 do
				-- the leaflet sweeps forward a little and lifts off the spine
				local out = (perp * side * 0.86 + along * 0.3 + Vector3.new(0, 0.42, 0)).Unit
				local mid = at + out * (ll * 0.5)
				local leaf = part(m, BLOCK, Vector3.new(2.3, 0.5, ll), CFrame.lookAt(mid, at + out * ll), CLEAR, GLASS)
				leaf.Transparency, leaf.Reflectance = 0.4, 0.34
				local tint = part(m, BLOCK, Vector3.new(1.7, 0.35, ll * 0.82), leaf.CFrame * CFrame.new(0, -0.45, 0), BAND[(st + f) % 6 + 1], NEON)
				tint.Transparency = 0.45
				-- the point: leaflets end in a spear, not a bar
				local tip = part(m, BLOCK, Vector3.new(0.8, 0.4, 2.0), leaf.CFrame * CFrame.new(0, 0, -ll * 0.5 - 0.8) * CFrame.Angles(0, 0, math.rad(45)), CLEAR_D, GLASS)
				tip.Transparency, tip.Reflectance = 0.36, 0.4
			end
		end
		-- the tip of the frond: a last short pair and a bead of light
		local tipB = part(m, BALL, Vector3.new(1.6, 1.6, 1.6), CFrame.new(pts[#pts]), BAND[f % 6 + 1], NEON)
		tipB.Transparency = 0.3
	end
	-- the rootstock: a facet crystal the fronds rise from, with druzy sugar
	facetShard(m, CFrame.new(0, 4, 0), 14, 3.4, CLEAR, CLEAR_D, 0.44, 0.34, 7420, C(196, 216, 244))
	-- Young fronds still coiled. A fern whose every leaf is the same age reads
	-- as a manufactured part; the crozier is how the plant shows its clock.
	for f = 1, many(3, 1) do
		local yaw = 0.7 + f * 2.1
		local base = Vector3.new(math.cos(yaw) * 5, 4, math.sin(yaw) * 5)
		local pts = {}
		for st = 0, 7 do
			local t = st / 7
			local rad = 3.4 * t * t
			local ang = t * 5.6
			pts[st + 1] = base + Vector3.new(
				math.cos(yaw) * (t * 2.6 + math.sin(ang) * rad),
				1 + t * 11 - (1 - math.cos(ang)) * rad * 0.8,
				math.sin(yaw) * (t * 2.6 + math.sin(ang) * rad))
		end
		tube(m, pts, 2.3, 1.0, CLEAR_D, CLEAR, GLASS)
		-- the coil carries its own colour, faint, in the curl
		local cb = part(m, BALL, Vector3.new(2.6, 2.6, 2.6), CFrame.new(pts[#pts]), BAND[(f * 2) % 6 + 1], NEON)
		cb.Transparency = 0.5
	end
	druzy(m, Vector3.new(0, 7, 0), 5.4, 5, 16, CLEAR, CLEAR_D, 7440)
	motes(m, 14, 10, 40, 14, C(196, 216, 244), 7450)
	-- The light the crystal splits, thrown flat across the rock. It has a
	-- source directly above it, so nothing is floating.
	local nb = many(8, 4)
	for i = 1, nb do
		local a = i * 0.82
		local d = 5.4 + (i % 3) * 1.6
		local b = part(m, BALL, Vector3.new(3.0 + (i % 3) * 0.6, 0.4, 7 + (i % 2) * 2.4),
			CFrame.new(math.cos(a) * d, 4.6, math.sin(a) * d) * CFrame.Angles(0, -a, 0), BAND[i % 6 + 1], NEON)
		b.Transparency = 0.72
	end
	-- a few shed leaflets lying on the rock, each still holding its colour
	for k = 1, many(5, 2) do
		local a = k * 1.4 + 0.3
		local d = 6.4 + (k % 2) * 2.0
		local lf = part(m, BLOCK, Vector3.new(1.6, 0.4, 4.4), CFrame.new(math.cos(a) * d, 4.6, math.sin(a) * d) * CFrame.Angles(0, k * 1.1, math.rad(4)), CLEAR, GLASS)
		lf.Transparency, lf.Reflectance = 0.4, 0.34
		local lt = part(m, BLOCK, Vector3.new(1.1, 0.3, 3.6), lf.CFrame * CFrame.new(0, -0.3, 0), BAND[k % 6 + 1], NEON)
		lt.Transparency = 0.5
	end
	ring(m, Vector3.new(0, 4.8, 0), 8.0, 12, 2.0, { CLEAR, CLEAR_D, ROCK_L }, 7460, GLASS, 0.5, 0.34)
	speck(m, Vector3.new(0, 24, 0), 14, 14, 14, 1.2, { BAND[1], BAND[3], BAND[5], CLEAR }, 7470, GLASS)
end

function Crystal.plants.ObsidianShard(m)
	local A, B, EDGE = C(28, 26, 38), C(56, 50, 74), C(146, 118, 196)
	bedrock(m, 10, 7510, C(140, 110, 200))
	-- black glass blades, all leaning the same way like a shattered wave
	local blades = { { 0, 0, 64, 6.4, 0.10 }, { -10, 5, 44, 4.8, 0.22 }, { 9, -5.5, 38, 4.2, -0.18 },
		{ 4, 10, 30, 3.6, 0.28 }, { -7, -9, 26, 3.2, -0.26 }, { 12, 4, 20, 2.8, 0.32 },
		{ -12.5, 3, 16, 2.4, -0.3 }, { 3, -12.5, 14, 2.2, 0.24 }, { 8.5, 10.5, 11, 2.0, -0.2 } }
	for i = 1, many(#blades, 5) do
		local b = blades[i]
		local x, z, h, rad, lean = b[1], b[2], b[3], b[4], b[5]
		local base = CFrame.new(x, 4, z) * CFrame.Angles(lean, i * 0.9, lean * 0.6)
		facetShard(m, base, h, rad, A, B, 0.04, 0.55, 7540 + i, (i <= 3) and EDGE or nil)
		-- a lit edge where the glass is thinnest
		local e = part(m, BLOCK, Vector3.new(0.9, h * 0.7, rad * 0.5),
			base * CFrame.new(rad * 0.9, h * 0.36, 0), EDGE, NEON)
		e.Transparency = 0.4
		if i <= 5 then
			local e2 = part(m, BLOCK, Vector3.new(0.6, h * 0.5, rad * 0.4),
				base * CFrame.new(-rad * 0.86, h * 0.5, rad * 0.3), EDGE, NEON)
			e2.Transparency = 0.56
		end
		-- Conchoidal fracture: the shell-shaped ripples a struck glass carries.
		-- One part each and it is the single detail that says obsidian rather
		-- than dark plastic.
		local fr = Random.new(7560 + i)
		for k = 1, many(3, 1) do
			local y0 = h * (0.2 + k * 0.18)
			local w = rad * fr:NextNumber(0.7, 1.1)
			local rip = part(m, BALL, Vector3.new(w * 2, h * 0.1, rad * 0.3),
				base * CFrame.new(0, y0, rad * 0.62) * CFrame.Angles(fr:NextNumber(-0.3, 0.3), 0, fr:NextNumber(-0.2, 0.2)),
				(k % 2 == 0) and B or C(76, 68, 100), GLASS)
			rip.Transparency, rip.Reflectance = 0.1, 0.5
		end
		local rr = Random.new(7520 + i)
		for _ = 1, many(6, 2) do
			local ra, rd = rr:NextNumber(0, math.pi * 2), rr:NextNumber(rad * 0.6, rad * 1.6)
			local s = rr:NextNumber(3, 7)
			part(m, BALL, Vector3.new(s, s * 0.6, s * 0.9),
				CFrame.new(x + math.cos(ra) * rd, 5, z + math.sin(ra) * rd) * CFrame.Angles(0, rr:NextNumber(0, 3), 0),
				(rr:NextNumber() > 0.5) and A or ROCK_D, SLATE)
		end
	end
	-- blades that fell where they broke, so the standing ones read as survivors
	local fl = Random.new(7580)
	for i = 1, many(3, 1) do
		local a = i * 2.2 + 0.6
		local d = fl:NextNumber(9, 13)
		shard(m, CFrame.new(math.cos(a) * d, 5.2, math.sin(a) * d)
			* CFrame.Angles(math.rad(82), a, fl:NextNumber(-0.3, 0.3)), fl:NextNumber(9, 16), 1.8, A, B, 0.05, 0.55)
	end
	-- a little more and no more: this is slot three, and it must stay
	-- plainer than the sky tree beside it. Flakes struck off the big blade
	-- lying where they fell, a thread of the lit edge along two more blades,
	-- and a haze of dust
	for k = 1, many(6, 3) do
		local a = k * 1.1 + 0.4
		local fl = part(m, BLOCK, Vector3.new(1.6 + (k % 2), 0.5, 2.6), CFrame.new(math.cos(a) * (4 + k * 0.8), 4.7, math.sin(a) * (4 + k * 0.8)) * CFrame.Angles(0, k, 0), A, GLASS)
		fl.Transparency, fl.Reflectance = 0.06, 0.4
	end
	for i = 4, 5 do
		local b = blades[i]
		local base = CFrame.new(b[1], 4, b[2]) * CFrame.Angles(b[5], i * 0.9, b[5] * 0.6)
		local e = part(m, BLOCK, Vector3.new(0.6, b[3] * 0.5, b[4] * 0.4), base * CFrame.new(-b[4] * 0.86, b[3] * 0.4, b[4] * 0.3), EDGE, NEON)
		e.Transparency = 0.5
	end
	ring(m, Vector3.new(0, 4.8, 0), 7, 14, 2.6, { A, B, C(74, 66, 96) }, 7590, GLASS, 0.5, 0.3)
	ring(m, Vector3.new(-2, 4.6, 1.4), 9.6, 10, 2.0, { A, ROCK_D, B }, 7591, GLASS, 0.4, 0.28)
	speck(m, Vector3.new(0, 22, 0), 13, 16, 14, 1.2, { C(88, 78, 112), EDGE }, 7595, GLASS)
end

function Crystal.plants.OpalLotus(m)
	local BODY, BODY_D = C(232, 236, 240), C(192, 206, 218)
	local FIRE = { C(126, 232, 208), C(160, 176, 250), C(250, 176, 214), C(250, 220, 150), C(180, 250, 176) }
	bedrock(m, 11, 7610)
	-- A pool in a ring of boulders, not a wall of blocks: rounded stones of
	-- three sizes set unevenly round the water, moss in the joints, the
	-- smaller ones tumbled in front of the bigger. Sixteen identical blocks
	-- at one radius read as a kerb somebody laid.
	local sr = Random.new(7615)
	local nk = many(14, 9)
	for k = 0, nk - 1 do
		local a = (k / nk) * math.pi * 2 + sr:NextNumber(-0.1, 0.1)
		local d = 14.2 + sr:NextNumber(-1.0, 1.2)
		local sz = 5.4 + sr:NextNumber(0, 3.0)
		part(m, BALL, Vector3.new(sz, sz * sr:NextNumber(0.62, 0.9), sz * 0.8),
			CFrame.new(math.cos(a) * d, 5.4 + sz * 0.2, math.sin(a) * d) * CFrame.Angles(sr:NextNumber(-0.2, 0.2), -a + sr:NextNumber(-0.4, 0.4), sr:NextNumber(-0.2, 0.2)),
			(k % 3 == 0) and ROCK_L or ((k % 3 == 1) and ROCK or C(128, 124, 140)), SLATE)
		if k % 2 == 0 then
			local s2 = 2.6 + sr:NextNumber(0, 1.6)
			part(m, BALL, Vector3.new(s2, s2 * 0.7, s2 * 0.9),
				CFrame.new(math.cos(a + 0.18) * (d + 2.4), 4.9, math.sin(a + 0.18) * (d + 2.4)) * CFrame.Angles(0, sr:NextNumber(0, 3), 0),
				ROCK_L, PEBBLE)
		end
	end
	ring(m, Vector3.new(0, 6.4, 0), 14.0, 12, 2.8, { MOSS, MOSS_D }, 7621, GRASS, 0.8, 0.4)
	local pool = part(m, CYL, Vector3.new(1.6, 27, 27), CFrame.new(0, 6.6, 0) * CFrame.Angles(0, 0, math.rad(90)), C(160, 200, 216), GLASS)
	pool.Transparency, pool.Reflectance = 0.52, 0.4
	-- ripples spreading from the flower, thinning outward
	for i = 1, many(3, 2) do
		local rp = part(m, CYL, Vector3.new(0.5, 10 + i * 5, 10 + i * 5),
			CFrame.new(0, 7.1 + i * 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), C(198, 230, 240), GLASS)
		rp.Transparency, rp.Reflectance = 0.62 + i * 0.06, 0.4
	end
	-- glass lily pads on the water, a notch cut to the centre of each
	for k = 1, many(4, 2) do
		local a = k * 1.6 + 0.9
		local d = 8.4 + (k % 2) * 1.6
		local at = Vector3.new(math.cos(a) * d, 7.5, math.sin(a) * d)
		local rad = 3.4 + (k % 3) * 0.8
		local pad = part(m, BALL, Vector3.new(rad * 2, 0.7, rad * 2), CFrame.new(at), BODY, GLASS)
		pad.Transparency, pad.Reflectance = 0.3, 0.36
		part(m, BALL, Vector3.new(rad * 0.5, 0.9, rad * 0.8), CFrame.new(at + Vector3.new(math.cos(a) * rad * 0.7, 0, math.sin(a) * rad * 0.7)) * CFrame.Angles(0, -a, 0), C(160, 200, 216), GLASS)
		local ft = part(m, BALL, Vector3.new(rad * 1.2, 0.4, rad * 1.2), CFrame.new(at + Vector3.new(0, 0.3, 0)), FIRE[k % 5 + 1], NEON)
		ft.Transparency = 0.6
	end

	-- The flower: a CUP. The outer rank lies wide and nearly flat on the
	-- water, each rank inside it shorter, higher and steeper, so the bloom
	-- closes toward the heart. The second pass stacked the steepest ring
	-- lowest and the flattest highest, and what read from the front was a
	-- pile of glass leaves.
	local FY = 7.4
	local rings = { { 12, 15, 0.0, 0.16 }, { 10, 12, 1.4, 0.42 }, { 8, 9.4, 2.8, 0.74 }, { 6, 6.8, 4.0, 1.05 } }
	for ri, rg in ipairs(rings) do
		local n, len, y, tilt = rg[1], rg[2], rg[3], rg[4]
		local nn = many(n, math.min(n, 6))
		for k = 0, nn - 1 do
			local a = (k / nn) * math.pi * 2 + ri * 0.4
			-- the petal lies along its own +X; the tilt lifts the outer tip
			local pc = CFrame.new(0, FY + y, 0) * CFrame.Angles(0, -a, 0) * CFrame.new(len * 0.42 * math.cos(tilt), len * 0.42 * math.sin(tilt), 0) * CFrame.Angles(0, 0, tilt)
			local p = part(m, BALL, Vector3.new(len, 1.6, len * 0.48), pc, BODY, GLASS)
			p.Transparency, p.Reflectance = 0.3, 0.32
			local fire = part(m, BALL, Vector3.new(len * 0.72, 0.8, len * 0.3), pc * CFrame.new(0, 0.7, 0), FIRE[(k + ri) % 5 + 1], NEON)
			fire.Transparency = 0.42
			local rim = part(m, BALL, Vector3.new(len * 0.9, 1.0, len * 0.38), pc * CFrame.new(len * 0.12, -0.5, 0), BODY_D, GLASS)
			rim.Transparency, rim.Reflectance = 0.34, 0.3
			-- the midrib, running from throat to tip along the petal's own axis
			local v = vein(m, (pc * CFrame.new(-len * 0.42, 0.9, 0)).Position, (pc * CFrame.new(len * 0.44, 0.9, 0)).Position, 0.7, BODY_D, GLASS)
			if v then v.Reflectance = 0.36 end
			-- a dewdrop of crystal on every third petal
			if k % 3 == 0 then
				local dd = part(m, BALL, Vector3.new(1.3, 1.0, 1.3), pc * CFrame.new(len * 0.1, 1.2, len * 0.12), C(226, 246, 250), GLASS)
				dd.Transparency, dd.Reflectance = 0.2, 0.5
			end
		end
	end
	-- the heart: a facet crystal standing in the cup with a lit core, ringed
	-- by opal stamens
	facetShard(m, CFrame.new(0, FY + 3.0, 0), 11, 2.6, BODY, C(240, 244, 248), 0.32, 0.4, 7630, C(198, 238, 244))
	local core = part(m, BALL, Vector3.new(6.4, 6.4, 6.4), CFrame.new(0, FY + 8.0, 0), C(198, 238, 244), NEON)
	core.Transparency = 0.44
	for k = 0, many(10, 5) - 1 do
		local a = (k / 10) * math.pi * 2 + 0.2
		local sf = CFrame.new(0, FY + 4.4, 0) * CFrame.Angles(0, -a, 0) * CFrame.new(2.6, 0, 0) * CFrame.Angles(0, 0, math.rad(58))
		local st = part(m, BALL, Vector3.new(4.0, 0.7, 0.7), sf, BODY_D, GLASS)
		st.Transparency = 0.3
		local an = part(m, BALL, Vector3.new(1.1, 1.1, 1.1), sf * CFrame.new(2.2, 0, 0), FIRE[k % 5 + 1], NEON)
		an.Transparency = 0.3
	end
	-- A bud, a half-open one and a spent one beside the open flower. Three
	-- identical blooms read as a stamped part; a plant carries every age at once.
	for b = 1, many(3, 1) do
		local a = 1.1 + b * 2.0
		local h = 5 + (b % 2) * 4
		local at = Vector3.new(math.cos(a) * 9.5, 7.0 + h, math.sin(a) * 9.5)
		tube(m, { Vector3.new(math.cos(a) * 9.5, 6.4, math.sin(a) * 9.5), at }, 1.8, 1.3, BODY_D, BODY, GLASS)
		local open = (b == 2) and 0.55 or 0.12
		local np = many(5, 4)
		for k = 0, np - 1 do
			local pa = (k / np) * math.pi * 2
			local off = 1.1 + open * 2.6
			local p = part(m, BALL, Vector3.new(2.6, 5.6, 2.0),
				CFrame.new(at + Vector3.new(math.cos(pa) * off, 0, math.sin(pa) * off))
					* CFrame.Angles(0, -pa, open * 1.1), BODY, GLASS)
			p.Transparency, p.Reflectance = 0.3, 0.32
			local v = vein(m, at + Vector3.new(math.cos(pa) * 1.1, -2.2, math.sin(pa) * 1.1),
				at + Vector3.new(math.cos(pa) * (off + open * 1.2), 2.4, math.sin(pa) * (off + open * 1.2)),
				0.55, FIRE[(k + b) % 5 + 1], NEON)
			if v then v.Transparency = 0.42 end
		end
		local tip = part(m, BALL, Vector3.new(2.0, 2.8, 2.0), CFrame.new(at + Vector3.new(0, 2.2, 0)), C(198, 238, 244), NEON)
		tip.Transparency = 0.5
	end
	druzy(m, Vector3.new(0, 7, 0), 13.4, 3, 18, BODY, BODY_D, 7640)
	motes(m, 15, 10, 36, 12, C(198, 238, 244), 7650)
	-- shed petals floating on the water, flat and barely proud of it
	ring(m, Vector3.new(0, 7.6, 0), 10.5, 10, 3.0, { BODY, BODY_D, FIRE[3] }, 7660, GLASS, 0.2, 0.16)
	speck(m, Vector3.new(0, 18, 0), 13, 10, 12, 1.1, { FIRE[1], FIRE[2], BODY }, 7670, GLASS)
	-- a third larger all over, by the owner's eye, with nothing rearranged.
	-- Parts, not ScaleTo: the garden's ScaleTo is absolute and would have
	-- measured one size and scaled another.
	Common.enlarge(m, 1.3)
end

function Crystal.plants.SkyshardTree(m)
	local A, B, LIGHT = C(156, 212, 250), C(98, 160, 224), C(200, 238, 255)
	-- a foot of rock no wider than the trunk's own flare: the tree is the
	-- thing, and a lens of stone under it read as a plinth
	bedrock(m, 6, 7710, C(120, 190, 244))
	-- a crystal trunk in stacked hexagons, splinters orbiting it on beams
	local segs = { { 4, 9.0 }, { 16, 8.0 }, { 28, 6.8 }, { 40, 5.6 }, { 50, 4.4 } }
	local tr = Random.new(7714)
	for i, s in ipairs(segs) do
		local y, rad = s[1], s[2]
		for k = 0, 2 do
			local p = part(m, BLOCK, Vector3.new(rad * 2, 13, rad * 1.16),
				CFrame.new(0, y + 6.5, 0) * CFrame.Angles(0, (k / 3) * math.pi + i * 0.3, 0), (i % 2 == 0) and A or B, GLASS)
			p.Transparency, p.Reflectance = 0.3, 0.3
		end
		local band = part(m, CYL, Vector3.new(1.6, rad * 2.3, rad * 2.3), CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)), LIGHT, NEON)
		band.Transparency = 0.5
		-- growth steps on the trunk faces, the same read the shards carry
		for _ = 1, many(3, 1) do
			local sa = tr:NextNumber(0, math.pi * 2)
			local sp = part(m, BLOCK, Vector3.new(rad * tr:NextNumber(0.5, 0.9), tr:NextNumber(1.0, 2.2), rad * 0.4),
				CFrame.new(0, y + tr:NextNumber(1.5, 11.5), 0) * CFrame.Angles(0, sa, 0) * CFrame.new(0, 0, rad * 0.7),
				(i % 2 == 0) and B or A, GLASS)
			sp.Transparency, sp.Reflectance = 0.28, 0.34
		end
	end
	-- the light that feeds the floating shards, threading up inside the trunk
	local nth = many(6, 3)
	local prev = Vector3.new(0, 6, 0)
	for i = 1, nth do
		local t = i / nth
		local nxt = Vector3.new(tr:NextNumber(-2.4, 2.4), 6 + t * 50, tr:NextNumber(-2.4, 2.4))
		local v = vein(m, prev, nxt, 2.2, LIGHT, NEON)
		if v then v.Transparency = 0.42 end
		prev = nxt
	end
	facetShard(m, CFrame.new(0, 57, 0), 16, 4.0, A, B, 0.28, 0.34, 7720, LIGHT)
	druzy(m, Vector3.new(0, 30, 0), 10, 26, 30, A, B, 7740)
	motes(m, 22, 10, 74, 20, LIGHT, 7750)
	-- A canopy of glass leaves: thin slats hanging off short branches from
	-- the top three segments, each with a lit vein. A tree of the sky
	-- should carry something like foliage, and the shards alone read as
	-- a chandelier.
	local lr = Random.new(7716)
	for i = 1, many(14, 7) do
		local a = lr:NextNumber(0, math.pi * 2)
		local y = lr:NextNumber(36, 60)
		local rad = 9.0 - y * 0.09
		local from = Vector3.new(math.cos(a) * rad * 0.9, y, math.sin(a) * rad * 0.9)
		local reach = lr:NextNumber(5, 9)
		local to = from + Vector3.new(math.cos(a) * reach, lr:NextNumber(1, 4), math.sin(a) * reach)
		local br = part(m, CYL, Vector3.new((to - from).Magnitude, 1.2, 1.2), CFrame.lookAt(from:Lerp(to, 0.5), to) * CFrame.Angles(0, math.rad(90), 0), B, GLASS)
		br.Transparency, br.Reflectance = 0.28, 0.3
		for l = 1, many(3, 2) do
			local la = a + (l - 2) * 0.7
			local ldir = Vector3.new(math.cos(la), -0.55, math.sin(la)).Unit
			local ll = 5 + lr:NextNumber(0, 3)
			local leaf = part(m, BLOCK, Vector3.new(2.0, 0.5, ll), CFrame.lookAt(to + ldir * (ll * 0.5), to + ldir * ll), A, GLASS)
			leaf.Transparency, leaf.Reflectance = 0.34, 0.36
			local lv = part(m, BLOCK, Vector3.new(0.5, 0.35, ll * 0.8), leaf.CFrame * CFrame.new(0, 0.3, 0), LIGHT, NEON)
			lv.Transparency = 0.4
		end
	end
	-- frost at the foot of the trunk, where the cold of the crystal meets the rock
	for k = 1, many(8, 4) do
		local a = k * 0.8 + 0.3
		local d = 3.4 + (k % 3) * 1.2
		local fr = part(m, BALL, Vector3.new(3.0, 0.8, 2.4), CFrame.new(math.cos(a) * d, 3.2, math.sin(a) * d) * CFrame.Angles(0, -a, 0), C(226, 240, 252), GLASS)
		fr.Transparency, fr.Reflectance = 0.3, 0.4
	end

	-- Splinters still welded to the trunk, each on its own knot of crystal.
	-- Without them the orbiting shards read as decoration hung around the
	-- tree rather than as the same crystal come loose.
	local br = Random.new(7712)
	for i = 1, many(6, 3) do
		local a = br:NextNumber(0, math.pi * 2)
		local y = br:NextNumber(12, 48)
		local rad = 9.0 - y * 0.09
		facetShard(m, CFrame.new(math.cos(a) * rad * 0.8, y, math.sin(a) * rad * 0.8)
			* CFrame.Angles(0, -a, math.rad(-52)), br:NextNumber(7, 14), br:NextNumber(1.4, 2.4), A, B, 0.28, 0.32, 7790 + i)
		local knot = part(m, BALL, Vector3.new(4.4, 3.4, 4.4),
			CFrame.new(math.cos(a) * rad * 0.72, y, math.sin(a) * rad * 0.72), B, GLASS)
		knot.Transparency, knot.Reflectance = 0.3, 0.3
	end

	-- floating shards, each tethered by a beam so nothing looks broken off
	local r = Random.new(7711)
	local nsh = many(16, 7)
	for k = 0, nsh - 1 do
		local a = (k / nsh) * math.pi * 2 + 0.2
		local d = r:NextNumber(13, 24)
		local y = r:NextNumber(18, 58)
		local anchorY = math.clamp(y - 6, 8, 54)
		local from = Vector3.new(0, anchorY, 0)
		local to = Vector3.new(math.cos(a) * d, y, math.sin(a) * d)
		local beam = part(m, CYL, Vector3.new((to - from).Magnitude, 1.0, 1.0), CFrame.new(0, 0, 0), LIGHT, NEON)
		beam.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), to) * CFrame.Angles(0, math.rad(90), 0)
		beam.Transparency = 0.58
		-- the knot the beam leaves the trunk from, so the light has a source
		local root = part(m, BALL, Vector3.new(3.0, 2.4, 3.0), CFrame.new(from), LIGHT, NEON)
		root.Transparency = 0.46
		facetShard(m, CFrame.new(to) * CFrame.Angles(math.rad(180) + math.sin(a) * 0.5, a, math.cos(a) * 0.5),
			r:NextNumber(6, 12), r:NextNumber(1.4, 2.8), A, B, 0.26, 0.34, 7770 + k)
		-- every other shard tows a couple of splinters of its own
		if k % 2 == 0 then
			for j = 1, many(2, 1) do
				local off = Vector3.new(r:NextNumber(-3, 3), r:NextNumber(-3, 3), r:NextNumber(-3, 3))
				spike(m, CFrame.new(to + off) * CFrame.Angles(r:NextNumber(0, 3), r:NextNumber(0, 3), 0), r:NextNumber(2.4, 4.4), r:NextNumber(0.5, 0.9), A, LIGHT, 0.3, 0.4)
			end
		end
	end
	-- shards that came down and never lifted again
	ring(m, Vector3.new(0, 3.6, 0), 6.4, 13, 2.4, { A, B, LIGHT }, 7780, GLASS, 0.6, 0.34)
	speck(m, Vector3.new(0, 34, 0), 18, 26, 16, 1.3, { LIGHT, A }, 7785, GLASS)
end

function Crystal.plants.DiamondHeart(m)
	-- rarest of the fields: the only crystal that lights the ground around it
	-- a blue-white, not a white: with the bloom the near-white glass burned
	-- to one flat blot and the cut was gone
	local A, B = C(214, 232, 250), C(172, 204, 240)
	local LIGHT, LIGHT_W = C(170, 236, 255), C(214, 240, 255)
	local GOLD, GOLD_D, GOLD_L = C(226, 186, 108), C(168, 130, 66), C(246, 220, 156)
	local FIRE = { C(250, 120, 120), C(250, 202, 122), C(180, 250, 160), C(140, 200, 250), C(200, 150, 250) }
	-- THE PEDESTAL: not rock. A cushion of white crystal, druzy all over its
	-- dome, a gold hoop set with coloured stones round its foot, four gold
	-- scrolls climbing from the hoop to the setting, and the light the
	-- stone throws lying on the crystal in rays. The grey mound of the
	-- earlier passes was a plinth under a jewel; this is the jewel's own.
	local RX = 13
	part(m, BALL, Vector3.new(26, 6.4, 24), CFrame.new(0, 2.6, 0), A, GLASS).Transparency = 0.2
	part(m, BALL, Vector3.new(20, 5.0, 18), CFrame.new(0, 4.4, 0), B, GLASS).Transparency = 0.24
	druzy(m, Vector3.new(0, 2.0, 0), 12.4, 4.6, 46, A, LIGHT_W, 7808)
	local rb = Random.new(7809)
	for _ = 1, many(10, 5) do
		local a, d = rb:NextNumber(0, math.pi * 2), rb:NextNumber(3, 10)
		facetShard(m, CFrame.new(math.cos(a) * d, 4.6, math.sin(a) * d) * CFrame.Angles(rb:NextNumber(-0.4, 0.4), rb:NextNumber(0, 3), rb:NextNumber(-0.4, 0.4)),
			rb:NextNumber(4, 8), rb:NextNumber(1.0, 1.8), A, B, 0.24, 0.46, 7900 + math.floor(a * 10))
	end
	-- the hoop, its beads, and the coloured stones set round it
	local hoopPts = {}
	for i = 0, 28 do
		local a = (i / 28) * math.pi * 2
		hoopPts[i + 1] = Vector3.new(math.cos(a) * 13.2, 2.2, math.sin(a) * 13.2)
	end
	tube(m, hoopPts, 2.2, 2.2, GOLD, GOLD_D, METAL)
	ring(m, Vector3.new(0, 3.4, 0), 13.2, 20, 1.3, { GOLD_L, GOLD }, 7810, METAL, 0, 1.0)
	for k = 1, many(10, 5) do
		local a = (k / 10) * math.pi * 2 + 0.15
		spike(m, CFrame.new(math.cos(a) * 13.4, 3.4, math.sin(a) * 13.4) * CFrame.Angles(math.cos(a) * 0.5, -a, math.sin(a) * -0.5),
			2.8, 1.1, FIRE[k % 5 + 1], A, 0.2, 0.5)
	end
	-- four scrolls of gold climbing from the hoop to the band of the setting
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.4
		local ca, sa = math.cos(a), math.sin(a)
		tube(m, { Vector3.new(ca * 13, 2.6, sa * 13), Vector3.new(ca * 14.6, 8, sa * 14.6), Vector3.new(ca * 13.4, 12.4, sa * 13.4), Vector3.new(ca * 12.6, 15.4, sa * 12.6) },
			2.2, 1.4, GOLD, GOLD_D, METAL)
		-- the curl at the top of the scroll
		for j = 0, 3 do
			local t = j / 3
			local cr = 1.6
			part(m, BALL, Vector3.new(1.4, 1.4, 1.4), CFrame.new(ca * (12.6 - math.sin(t * 3.1) * cr) - sa * 0, 15.4 + (1 - math.cos(t * 3.1)) * cr, sa * (12.6 - math.sin(t * 3.1) * cr)), GOLD_L, METAL)
		end
		part(m, BALL, Vector3.new(2.2, 2.2, 2.2), CFrame.new(ca * 14.6, 8, sa * 14.6), GOLD_L, METAL)
	end
	-- the light the stone throws down, in rays across the cushion
	for k = 0, many(8, 4) - 1 do
		local a = (k / 8) * math.pi * 2 + 0.2
		local ray = part(m, BALL, Vector3.new(2.6 - (k % 2) * 0.8, 0.4, 10 + (k % 3) * 2), CFrame.new(math.cos(a) * 7.4, 5.7, math.sin(a) * 7.4) * CFrame.Angles(0, -a + math.pi / 2, 0), (k % 2 == 0) and LIGHT_W or FIRE[k % 5 + 1], NEON)
		ray.Transparency = 0.62
	end

	-- a gold setting the way a ring holds a stone
	local np = many(8, 7)
	for k = 0, np - 1 do
		local a = (k / np) * math.pi * 2
		local prong = CFrame.new(math.cos(a) * 12.4, 9, math.sin(a) * 12.4)
			* CFrame.Angles(math.cos(a) * -0.2, -a, math.sin(a) * -0.2)
		part(m, BLOCK, Vector3.new(5.4, 15, 4.0), prong, (k % 2 == 0) and GOLD or GOLD_D, METAL)
		-- the claw that folds over the girdle: a prong that stops flat under
		-- the stone is a post, not a setting
		part(m, BLOCK, Vector3.new(4.6, 2.6, 5.6), prong * CFrame.new(0, 8.2, 1.1) * CFrame.Angles(math.rad(28), 0, 0),
			GOLD, METAL)
	end
	part(m, CYL, Vector3.new(3.4, 28, 28), CFrame.new(0, 16, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD, METAL)
	part(m, CYL, Vector3.new(2.6, 24, 24), CFrame.new(0, 6.0, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD_D, METAL)
	-- the gallery under the band: gold arches between the prongs, so the
	-- setting is a piece of goldsmithing and not a ring of posts
	for k = 0, np - 1 do
		local a = ((k + 0.5) / np) * math.pi * 2
		part(m, BALL, Vector3.new(6.4, 3.0, 2.2), CFrame.new(math.cos(a) * 12.6, 12.4, math.sin(a) * 12.6) * CFrame.Angles(0, -a, 0), GOLD_D, METAL)
		part(m, BALL, Vector3.new(1.6, 1.6, 1.6), CFrame.new(math.cos(a) * 13.4, 12.4, math.sin(a) * 13.4), C(240, 214, 152), METAL)
	end
	-- beading and a halo of small brilliants set into the band, which is what
	-- a plain gold hoop is missing
	ring(m, Vector3.new(0, 17.6, 0), 13.4, 18, 2.0, { GOLD, GOLD_D, C(240, 214, 152) }, 7820, METAL, 0.4, 0.8)
	local nh = many(18, 9)
	for k = 1, nh do
		local a = (k / nh) * math.pi * 2 + 0.26
		spike(m, CFrame.new(math.cos(a) * 13.2, 16.4, math.sin(a) * 13.2)
			* CFrame.Angles(math.cos(a) * 0.4, -a, math.sin(a) * -0.4), 3.4, 1.2, A, LIGHT_W, 0.2, 0.5)
	end
	-- a second, lower halo of coloured stones round the foot of the band
	for k = 1, many(10, 5) do
		local a = (k / 10) * math.pi * 2 + 0.1
		spike(m, CFrame.new(math.cos(a) * 12.0, 5.6, math.sin(a) * 12.0)
			* CFrame.Angles(math.cos(a) * 0.5, -a, math.sin(a) * -0.5), 2.6, 1.0, FIRE[k % 5 + 1], A, 0.2, 0.5)
	end

	-- the brilliant cut itself: pavilion down, girdle, crown up
	for i = 0, 6 do
		local t = i / 7
		local rad = 12.4 * (1 - t * 0.86)
		for k = 0, 2 do
			local p = part(m, BLOCK, Vector3.new(rad * 2, 3.4, rad * 1.16),
				CFrame.new(0, 34 - i * 3.0, 0) * CFrame.Angles(0, (k / 3) * math.pi + t * 0.9, 0), (i % 2 == 0) and A or B, GLASS)
			p.Transparency, p.Reflectance = 0.22, 0.5
		end
	end
	for k = 0, 2 do
		local p = part(m, BLOCK, Vector3.new(29, 4.4, 16.8), CFrame.new(0, 37, 0) * CFrame.Angles(0, (k / 3) * math.pi, 0), A, GLASS)
		p.Transparency, p.Reflectance = 0.18, 0.55
	end
	for i = 0, 4 do
		local rad = 12.0 * (1 - i * 0.19)
		for k = 0, 2 do
			local p = part(m, BLOCK, Vector3.new(rad * 2, 2.8, rad * 1.16),
				CFrame.new(0, 40 + i * 2.6, 0) * CFrame.Angles(0, (k / 3) * math.pi + i * 0.5, 0), (i % 2 == 0) and B or A, GLASS)
			p.Transparency, p.Reflectance = 0.2, 0.52
		end
	end
	local table_ = part(m, CYL, Vector3.new(2.2, 12.6, 12.6), CFrame.new(0, 52.4, 0) * CFrame.Angles(0, 0, math.rad(90)), LIGHT_W, NEON)
	table_.Transparency = 0.3
	-- star facets round the table, and the girdle picked out in beads
	for k = 0, many(8, 4) - 1 do
		local a = (k / 8) * math.pi * 2 + 0.2
		local sf = part(m, BLOCK, Vector3.new(4.4, 0.8, 2.2), CFrame.new(math.cos(a) * 7.8, 51.6, math.sin(a) * 7.8) * CFrame.Angles(0, -a, math.rad(-22)), LIGHT_W, GLASS)
		sf.Transparency, sf.Reflectance = 0.2, 0.6
	end
	ring(m, Vector3.new(0, 37, 0), 14.4, 18, 1.4, { LIGHT_W, A }, 7821, GLASS, 0, 1.0)

	-- A brilliant is read by its EDGES. Without them the crown is a stack of
	-- discs, however many layers it has.
	local ne = many(14, 7)
	for i = 1, ne do
		local a = (i / ne) * math.pi * 2
		local v1 = vein(m, Vector3.new(math.cos(a) * 6.0, 51.5, math.sin(a) * 6.0),
			Vector3.new(math.cos(a) * 14.2, 38.5, math.sin(a) * 14.2), 1.0, LIGHT_W, NEON)
		if v1 then v1.Transparency = 0.46 end
		local b = a + math.pi / ne
		local v2 = vein(m, Vector3.new(math.cos(b) * 14.2, 35.5, math.sin(b) * 14.2),
			Vector3.new(math.cos(b) * 2.2, 15.5, math.sin(b) * 2.2), 1.0, LIGHT_W, NEON)
		if v2 then v2.Transparency = 0.5 end
	end
	-- fire: the colour a cut stone throws back out of itself
	for i = 1, many(10, 4) do
		local a = i * 0.67
		local f = part(m, BLOCK, Vector3.new(8 - (i % 4) * 0.8, 1.2, 3.0),
			CFrame.new(math.cos(a) * 4.8, 26 + i * 2.4, math.sin(a) * 4.8) * CFrame.Angles(0, -a, i * 0.2),
			FIRE[i % 5 + 1], NEON)
		f.Transparency = 0.55
	end
	-- sparkle: four-point stars off the crown, two crossed slivers each,
	-- and three thin rays standing up out of the table
	for i = 1, many(6, 3) do
		local a = i * 1.05 + 0.4
		local at = Vector3.new(math.cos(a) * 15, 40 + (i % 3) * 5.4, math.sin(a) * 15)
		for k = 0, 1 do
			local sl = part(m, BLOCK, Vector3.new(0.5, 4.4 - (i % 2), 0.5), CFrame.new(at) * CFrame.Angles(0, -a, math.rad(45 + k * 90)), LIGHT_W, NEON)
			sl.Transparency = 0.25
		end
	end
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2 + 0.6
		local ray = part(m, BLOCK, Vector3.new(0.7, 14, 0.7), CFrame.new(math.cos(a) * 2.4, 60, math.sin(a) * 2.4) * CFrame.Angles(math.cos(a) * 0.12, 0, math.sin(a) * 0.12), LIGHT_W, NEON)
		ray.Transparency = 0.55
	end

	local core = part(m, BALL, Vector3.new(12, 17, 12), CFrame.new(0, 38, 0), LIGHT, NEON)
	core.Transparency = 0.5
	glow(core, LIGHT_W, 36, 2.2)

	-- satellite shards on beams, and a slow snow of sparks
	local r = Random.new(7811)
	local nsat = many(14, 7)
	for k = 0, nsat - 1 do
		local a = (k / nsat) * math.pi * 2 + 0.3
		local d, y = r:NextNumber(18, 27), r:NextNumber(20, 60)
		local from, to = Vector3.new(0, 38, 0), Vector3.new(math.cos(a) * d, y, math.sin(a) * d)
		local beam = part(m, CYL, Vector3.new((to - from).Magnitude, 1.2, 1.2), CFrame.new(0, 0, 0), LIGHT_W, NEON)
		beam.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), to) * CFrame.Angles(0, math.rad(90), 0)
		beam.Transparency = 0.6
		facetShard(m, CFrame.new(to) * CFrame.Angles(math.rad(180) + math.sin(a) * 0.6, a, math.cos(a) * 0.6),
			r:NextNumber(8, 14), r:NextNumber(1.8, 3.2), A, B, 0.22, 0.44, 7840 + k)
	end
	druzy(m, Vector3.new(0, 38, 0), 19, 21, 40, A, B, 7860)
	for _ = 1, many(40, 12) do
		local d = r:NextNumber(1.2, 2.6)
		local p = part(m, BLOCK, Vector3.new(d, d, d),
			CFrame.new(r:NextNumber(-22, 22), r:NextNumber(8, 62), r:NextNumber(-22, 22))
			* CFrame.Angles(r:NextNumber(0, 3), r:NextNumber(0, 3), r:NextNumber(0, 3)), LIGHT_W, NEON)
		p.Transparency = 0.4
	end
	-- Brilliants standing in the cushion round the setting, out of the same
	-- seam as the big one: the heart alone on its pedestal reads as a trophy
	local br = Random.new(7870)
	local nbr = many(9, 5)
	for i = 1, nbr do
		local a = (i / nbr) * math.pi * 2 + math.pi / 8
		local d = br:NextNumber(9.0, 11.4)
		facetShard(m, CFrame.new(math.cos(a) * d, 4.8, math.sin(a) * d)
			* CFrame.Angles(br:NextNumber(-0.14, 0.14), a, br:NextNumber(-0.14, 0.14)),
			br:NextNumber(8, 15), br:NextNumber(1.8, 2.8), A, B, 0.24, 0.46, 7880 + i)
	end
	-- loose stones spilled round the foot of the hoop
	ring(m, Vector3.new(0, 1.0, 0), 15.4, 14, 2.0, { A, LIGHT_W, FIRE[2] }, 7890, GLASS, 0.3, 0.6)
	speck(m, Vector3.new(0, 30, 0), 20, 24, 22, 1.2, { LIGHT_W, FIRE[2], FIRE[4] }, 7895, GLASS)
end

return Crystal
