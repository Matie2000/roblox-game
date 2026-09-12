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
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, glow, canopy, petals, stem = Common.husk, Common.glow, Common.canopy, Common.petals, Common.stem
local C = Common.C
local tube, arc, blade, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, GLASS, NEON, SLATE, METAL, PEBBLE = Common.GRASS, Common.WOOD, Common.GLASS, Common.NEON, Common.SLATE, Common.METAL, Common.PEBBLE

local Crystal = { seeds = {}, plants = {} }
Crystal.name = "Crystal"

Crystal.order = {
	{ slot = 1, seed = "QuartzSeed",   plant = "QuartzCluster" },
	{ slot = 2, seed = "AmethystSeed", plant = "AmethystSpire" },
	{ slot = 3, seed = "GeodeSeed",    plant = "GeodeBloom" },
	{ slot = 4, seed = "PrismSeed",    plant = "PrismFern" },
	{ slot = 5, seed = "ObsidianSeed", plant = "ObsidianShard" },
	{ slot = 6, seed = "OpalSeed",     plant = "OpalLotus" },
	{ slot = 7, seed = "SkyshardSeed", plant = "SkyshardTree" },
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
-- Seeds. Rough stone outside, cut gem inside — every one is a
-- pebble that has already begun to crystallise.
----------------------------------------------------------------

local function gemSeed(m, gemA, gemB, transp, refl, seed, lit)
	part(m, BALL, Vector3.new(12, 13, 12), CFrame.new(0, 6.8, 0), ROCK_D, SLATE)
	husk(m, 6.8, 5.6, 5.2, 5.2, 7, 2.4, function(t, l)
		if t > 0.66 then return ROCK end
		return (l > 0.3) and C(126, 122, 138) or ROCK_D
	end, seed)
	-- the split down the middle where the gem shows through
	local slit = part(m, BLOCK, Vector3.new(3.4, 11, 13.2), CFrame.new(0, 6.8, 0), gemB, GLASS)
	slit.Transparency, slit.Reflectance = transp, refl
	shard(m, CFrame.new(0, 8.4, 0) * CFrame.Angles(0, 0, math.rad(-8)), 9, 2.2, gemA, gemB, transp, refl)
	shard(m, CFrame.new(2.6, 7.6, 1.4) * CFrame.Angles(0, 0.7, math.rad(16)), 6, 1.5, gemA, gemB, transp, refl)
	shard(m, CFrame.new(-2.4, 7.4, -1.2) * CFrame.Angles(0, -0.5, math.rad(-18)), 5, 1.3, gemB, gemA, transp, refl)
	-- a few loose grains stuck to the stone: the pixel language keeps its
	-- silhouette, this is only grit in the cracks
	local r = Random.new(seed + 9)
	for _ = 1, many(4, 2) do
		local a = r:NextNumber(0, math.pi * 2)
		local d = r:NextNumber(1.0, 1.9)
		part(m, BLOCK, Vector3.new(d, d, d),
			CFrame.new(math.cos(a) * 5.4, r:NextNumber(2.4, 9.6), math.sin(a) * 5.4)
				* CFrame.Angles(0, a, r:NextNumber(0, 3)), gemA, GLASS)
	end
	if lit then
		local core = part(m, BALL, Vector3.new(4.4, 5.0, 4.4), CFrame.new(0, 6.8, 0), lit, NEON)
		core.Transparency = 0.42
	end
end

function Crystal.seeds.QuartzSeed(m)
	gemSeed(m, C(232, 236, 244), C(196, 206, 222), 0.34, 0.28, 7101)
end

function Crystal.seeds.AmethystSeed(m)
	gemSeed(m, C(168, 118, 224), C(112, 68, 174), 0.3, 0.3, 7201)
end

function Crystal.seeds.GeodeSeed(m)
	-- a stone already cracked open, gems packed inside the hollow
	local A, B = C(96, 202, 216), C(52, 148, 172)
	part(m, BALL, Vector3.new(15, 14, 15), CFrame.new(0, 7.4, 0), ROCK_D, SLATE)
	pixels(m, 0, 7.4, 0, 7.0, 6.4, 7.0, 14, 3.4, { ROCK, ROCK_D }, 7301, SLATE)
	local hollow = part(m, BALL, Vector3.new(11, 10, 11), CFrame.new(0, 8.4, 2.2), C(38, 46, 58), SLATE)
	hollow.Transparency = 0
	local r = Random.new(7302)
	for _ = 1, many(13, 6) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 1.0)
		local d = 4.0
		local p = Vector3.new(math.cos(a) * math.cos(e) * d, 8.4 + math.sin(e) * d * 0.8, 2.2 + math.sin(a) * math.cos(e) * d)
		spike(m, CFrame.new(p) * CFrame.Angles(e * -0.9, a, 0) * CFrame.Angles(math.rad(-90), 0, 0),
			r:NextNumber(3, 6), r:NextNumber(0.9, 1.7), A, B, 0.24, 0.3)
	end
end

function Crystal.seeds.PrismSeed(m)
	-- clear glass that splits its own colour into bands
	local BAND = { C(238, 96, 96), C(244, 176, 84), C(240, 232, 110), C(126, 216, 132), C(110, 176, 244), C(168, 124, 228) }
	part(m, BALL, Vector3.new(11, 11, 11), CFrame.new(0, 5.8, 0), ROCK_D, SLATE)
	husk(m, 5.8, 4.6, 4.8, 4.8, 5, 2.4, function(_, l) return (l > 0.3) and ROCK or ROCK_D end, 7401)
	shard(m, CFrame.new(0, 7.4, 0), 14, 3.4, C(240, 244, 250), C(212, 224, 240), 0.5, 0.34)
	for i, col in ipairs(BAND) do
		local p = part(m, BLOCK, Vector3.new(6.6, 1.5, 6.6), CFrame.new(0, 8.6 + i * 1.7, 0), col, NEON)
		p.Transparency = 0.42
	end
end

function Crystal.seeds.ObsidianSeed(m)
	-- volcanic glass: near black, mirror finish, razor edges
	local A, B = C(30, 28, 40), C(58, 52, 76)
	part(m, BALL, Vector3.new(12, 12, 12), CFrame.new(0, 6.2, 0), C(44, 40, 54), SLATE)
	husk(m, 6.2, 5.0, 5.0, 5.0, 6, 2.4, function(t, l)
		if t > 0.7 then return C(72, 64, 92) end
		return (l > 0.3) and B or A
	end, 7501)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		shard(m, CFrame.new(math.cos(a) * 2.6, 8.0, math.sin(a) * 2.6)
			* CFrame.Angles(math.sin(a) * 0.34, -a, math.cos(a) * -0.34),
			8 - (k % 2) * 2.4, 1.7, A, B, 0.06, 0.5)
	end
end

function Crystal.seeds.OpalSeed(m)
	-- milky body with colour shifting across its faces
	local A, B = C(228, 232, 236), C(190, 206, 216)
	part(m, BALL, Vector3.new(12, 12, 12), CFrame.new(0, 6.2, 0), C(206, 200, 196), SLATE)
	husk(m, 6.2, 5.0, 5.0, 5.0, 6, 2.4, function(_, l) return (l > 0.3) and A or B end, 7601)
	local FIRE = { C(126, 232, 208), C(160, 176, 250), C(250, 176, 214), C(250, 220, 150) }
	local r = Random.new(7602)
	for i = 1, many(10, 5) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.4, 1.0)
		local p = part(m, BLOCK, Vector3.new(3.0, 0.8, 3.0),
			CFrame.new(math.cos(a) * math.cos(e) * 5.4, 6.2 + math.sin(e) * 5.0, math.sin(a) * math.cos(e) * 5.4)
			* CFrame.Angles(e, -a, 0), FIRE[(i - 1) % 4 + 1], NEON)
		p.Transparency = 0.36
	end
	shard(m, CFrame.new(0, 10.4, 0), 7, 2.2, A, C(236, 240, 244), 0.4, 0.36)
end

function Crystal.seeds.SkyshardSeed(m)
	-- one core with splinters held off it by light
	local A, B, LIGHT = C(150, 208, 250), C(94, 156, 220), C(196, 236, 255)
	part(m, BALL, Vector3.new(11, 11, 11), CFrame.new(0, 5.8, 0), ROCK_D, SLATE)
	husk(m, 5.8, 4.6, 4.6, 4.6, 5, 2.4, function(_, l) return (l > 0.3) and ROCK or ROCK_D end, 7701)
	shard(m, CFrame.new(0, 7.0, 0), 10, 2.6, A, B, 0.28, 0.32)
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.4
		local x, z, y = math.cos(a) * 6.4, math.sin(a) * 6.4, 11 + (k % 2) * 3
		local tether = part(m, CYL, Vector3.new(6.4, 0.7, 0.7),
			CFrame.new(x * 0.5, (y + 8) * 0.5, z * 0.5) * CFrame.new(0, 0, 0), LIGHT, NEON)
		tether.CFrame = CFrame.lookAt(Vector3.new(0, 8, 0), Vector3.new(x, y, z))
			* CFrame.new(0, 0, -(Vector3.new(x, y - 8, z).Magnitude) * 0.5) * CFrame.Angles(0, math.rad(90), 0)
		tether.Size = Vector3.new(Vector3.new(x, y - 8, z).Magnitude, 0.7, 0.7)
		tether.Transparency = 0.5
		shard(m, CFrame.new(x, y, z) * CFrame.Angles(math.rad(180) + math.sin(a), a, 0), 4.4, 1.2, A, B, 0.24, 0.34)
	end
end

function Crystal.seeds.DiamondSeed(m)
	-- rarest: a brilliant cut, held in a ring of light
	local A, B, LIGHT = C(244, 250, 255), C(206, 226, 248), C(180, 240, 255)
	part(m, BALL, Vector3.new(11, 10, 11), CFrame.new(0, 5.4, 0), ROCK_D, SLATE)
	husk(m, 5.4, 4.4, 4.4, 4.4, 5, 2.2, function(_, l) return (l > 0.3) and ROCK or ROCK_D end, 7801)
	-- pavilion: hexagon layers narrowing downward, then the crown above
	for i = 0, 4 do
		local t = i / 5
		local r = 5.6 * (1 - t * 0.78)
		for k = 0, 2 do
			local p = part(m, BLOCK, Vector3.new(r * 2, 1.7, r * 1.16),
				CFrame.new(0, 8.4 - i * 1.5, 0) * CFrame.Angles(0, (k / 3) * math.pi + t, 0), (i % 2 == 0) and A or B, GLASS)
			p.Transparency, p.Reflectance = 0.24, 0.46
		end
	end
	for k = 0, 2 do
		local p = part(m, BLOCK, Vector3.new(13, 2.2, 7.6), CFrame.new(0, 10.0, 0) * CFrame.Angles(0, (k / 3) * math.pi, 0), A, GLASS)
		p.Transparency, p.Reflectance = 0.2, 0.5
	end
	for i = 0, 2 do
		local r = 5.4 * (1 - i * 0.3)
		for k = 0, 2 do
			local p = part(m, BLOCK, Vector3.new(r * 2, 1.4, r * 1.16),
				CFrame.new(0, 11.6 + i * 1.2, 0) * CFrame.Angles(0, (k / 3) * math.pi + i * 0.4, 0), (i % 2 == 0) and B or A, GLASS)
			p.Transparency, p.Reflectance = 0.22, 0.48
		end
	end
	local halo = part(m, CYL, Vector3.new(0.8, 17, 17), CFrame.new(0, 10.0, 0) * CFrame.Angles(0, 0, math.rad(90)), LIGHT, NEON)
	halo.Transparency = 0.55
end

----------------------------------------------------------------
-- Plants
----------------------------------------------------------------

function Crystal.plants.QuartzCluster(m)
	local A, B = C(236, 240, 246), C(198, 210, 226)
	local MILK = C(212, 222, 238)
	bedrock(m, 15, 7110)
	local r = Random.new(7111)
	local spots = { { 0, 0, 46, 6.4 }, { -13, 8, 32, 4.6 }, { 12, -9, 27, 4.0 }, { 7, 13, 21, 3.4 },
		{ -15, -8, 18, 3.0 }, { 3, -15, 14, 2.6 }, { 16, 6, 12, 2.2 }, { -6, 16, 10, 2.0 }, { 9, -16, 9, 1.8 } }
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
	ring(m, Vector3.new(0, 4.6, 0), 9, 14, 2.6, { A, B, MILK }, 7160, GLASS, 0.5, 0.34)
	ring(m, Vector3.new(2, 4.6, -3), 13, 11, 2.0, { B, MILK, ROCK }, 7161, GLASS, 0.4, 0.3)
	speck(m, Vector3.new(0, 20, 0), 17, 13, 16, 1.2, { A, MILK }, 7170, GLASS)
end

function Crystal.plants.QuartzClusterExtra() end

function Crystal.plants.AmethystSpire(m)
	local A, B, DEEP = C(176, 126, 232), C(120, 74, 182), C(80, 44, 130)
	local PALE = C(214, 182, 250)
	bedrock(m, 16, 7210, C(168, 118, 224))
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
		local d = r:NextNumber(9, 16)
		local h = r:NextNumber(16, 36)
		facetShard(m, CFrame.new(math.cos(a) * d, 4, math.sin(a) * d)
			* CFrame.Angles(math.sin(a) * 0.24, -a, math.cos(a) * -0.24),
			h, r:NextNumber(2.6, 4.4), A, B, 0.28, 0.3, 7240 + k, (k % 3 == 0) and PALE or nil)
	end
	motes(m, 20, 12, 70, 14, A, 7230)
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
	facetShard(m, CFrame.new(-11, 4, -12) * CFrame.Angles(0.12, 1.1, -0.08), 38, 5.0, B, A, 0.28, 0.32, 7270, PALE)
	druzy(m, Vector3.new(-11, 16, -12), 7, 12, 18, A, B, 7271)
	-- a beard of micro-crystals where the spire meets the rock
	local nbd = many(12, 7)
	for k = 1, nbd do
		local a = (k / nbd) * math.pi * 2 + 0.5
		local d = 8.4 + (k % 3) * 1.3
		spike(m, CFrame.new(math.cos(a) * d, 4.4, math.sin(a) * d)
			* CFrame.Angles(math.cos(a) * 0.5, -a, math.sin(a) * -0.5),
			4 + (k % 4) * 2.2, 1.0 + (k % 3) * 0.3, PALE, B, 0.26, 0.34)
	end
	ring(m, Vector3.new(0, 4.8, 0), 12, 13, 2.4, { A, B, DEEP }, 7280, GLASS, 0.6, 0.34)
	speck(m, Vector3.new(0, 30, 0), 20, 22, 14, 1.3, { PALE, A }, 7290, GLASS)
end

function Crystal.plants.GeodeBloom(m)
	local A, B = C(104, 214, 226), C(48, 152, 178)
	-- the layers a geode is cut to show, laid down oldest at the wall
	local BANDS = { C(122, 178, 192), C(70, 132, 158), C(152, 208, 216), C(56, 110, 140), C(178, 222, 228) }
	bedrock(m, 17, 7310, C(96, 202, 216))
	-- a boulder split in two and laid open like a book, both cut faces turned
	-- toward the viewer. Facing them at each other hides every gem inside.
	for side = -1, 1, 2 do
		local lean = CFrame.new(side * 15, 18, -5) * CFrame.Angles(math.rad(-20), math.rad(side * 24), 0)
		part(m, BALL, Vector3.new(31, 33, 20), lean, ROCK_D, SLATE)
		-- rough crust on the outside only, so the cut face stays clean
		local r = Random.new(7320 + side)
		for _ = 1, many(16, 6) do
			local u, v = r:NextNumber(-1, 1), r:NextNumber(-1, 1)
			part(m, BALL, Vector3.new(r:NextNumber(5, 9), r:NextNumber(5, 9), r:NextNumber(4, 7)),
				lean * CFrame.new(u * 13, v * 14, -7.4), (r:NextNumber() > 0.5) and ROCK or ROCK_D, SLATE)
		end
		-- lichen on the weathered outside, none on the fresh break. Laid in the
		-- boulder's own frame: a world-horizontal ring round a stone tipped
		-- back twenty degrees hangs half of itself in the air.
		for _ = 1, many(9, 3) do
			local u, v = r:NextNumber(-1, 1), r:NextNumber(-1, 1)
			local s = r:NextNumber(3.4, 6.4)
			part(m, BALL, Vector3.new(s, s * 0.5, s * 0.9),
				lean * CFrame.new(u * 12, v * 13, -8.8) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
				(r:NextNumber() > 0.5) and MOSS or MOSS_D, PEBBLE)
		end
		-- the hollow: a pale rim around a dark dish sunk into the cut face
		part(m, BALL, Vector3.new(30, 32, 6), lean * CFrame.new(0, 0, 7.8), C(96, 92, 108), SLATE)
		-- Agate banding, the thing a geode is cut open to show. A stack of
		-- discs, each narrower than the last and each a step nearer the
		-- viewer, so what reads from the front is concentric rings — the same
		-- trick the sand circles on the map are built with.
		for b = 1, many(5, 3) do
			local w = 28.4 - b * 1.5
			part(m, BALL, Vector3.new(w, w * 1.07, 3.0),
				lean * CFrame.new(0, 0, 8.6 + b * 0.42), BANDS[b], SLATE)
		end
		part(m, BALL, Vector3.new(19.4, 21, 3.0), lean * CFrame.new(0, 0, 11.2), C(30, 38, 50), SLATE)
		-- gems grow along the face normal, not straight up
		local g = Random.new(7340 + side)
		for _ = 1, many(26, 10) do
			local u, v = g:NextNumber(-1, 1), g:NextNumber(-1, 1)
			if u * u + v * v < 0.85 then
				spike(m, lean * CFrame.new(u * 10.5, v * 11.5, 12.4)
					* CFrame.Angles(math.rad(90) + g:NextNumber(-0.28, 0.28), 0, g:NextNumber(-0.28, 0.28)),
					g:NextNumber(6, 13), g:NextNumber(1.6, 3.0), A, B, 0.2, 0.34)
			end
		end
		-- a taller second generation nearer the middle, where the cavity was
		-- deepest and the crystals had room
		for k = 1, many(6, 3) do
			local ga = k * 1.07
			spike(m, lean * CFrame.new(math.cos(ga) * 4.4, math.sin(ga) * 4.8, 12.4)
				* CFrame.Angles(math.rad(90) + g:NextNumber(-0.16, 0.16), 0, g:NextNumber(-0.16, 0.16)),
				g:NextNumber(13, 19), g:NextNumber(2.4, 3.6), A, B, 0.18, 0.4)
		end
		-- chalky lip where the crust breaks over onto the cut face
		local nl = many(13, 7)
		for k = 1, nl do
			local la = (k / nl) * math.pi * 2
			local s = 2.4 + (k % 3) * 0.9
			part(m, BALL, Vector3.new(s, s * 0.8, s * 1.3),
				lean * CFrame.new(math.cos(la) * 13.4, math.sin(la) * 14.4, 8.4) * CFrame.Angles(0, 0, la),
				(k % 2 == 0) and C(206, 212, 218) or ROCK_L, PEBBLE)
		end
	end
	druzy(m, Vector3.new(0, 20, -2), 17, 15, 26, A, B, 7350)
	motes(m, 20, 10, 44, 12, A, 7360)
	-- a spray of full crystals rising out of the split
	local nsp = many(7, 4)
	for k = 0, nsp - 1 do
		local a = (k / nsp) * math.pi - math.pi * 0.5
		facetShard(m, CFrame.new(math.cos(a) * 3, 30, math.sin(a) * 5) * CFrame.Angles(a * 0.4, 0, math.sin(a) * 0.4),
			11 + (k % 2) * 6, 2.2, A, B, 0.26, 0.3, 7380 + k, (k % 2 == 0) and C(180, 244, 250) or nil)
	end
	-- a third fragment that broke off the same stone, small enough to be
	-- rubble but cracked open the same way
	local frag = CFrame.new(1, 7.4, 13) * CFrame.Angles(math.rad(-34), 0.4, 0.2)
	part(m, BALL, Vector3.new(13, 12, 9), frag, ROCK_D, SLATE)
	part(m, BALL, Vector3.new(10, 9.4, 3.0), frag * CFrame.new(0, 0, 3.6), C(30, 38, 50), SLATE)
	local nfg = many(9, 4)
	for k = 1, nfg do
		local fa = (k / nfg) * math.pi * 2
		spike(m, frag * CFrame.new(math.cos(fa) * 3.0, math.sin(fa) * 2.8, 5.2) * CFrame.Angles(math.rad(90), 0, 0),
			3 + (k % 3) * 1.6, 0.9, A, B, 0.22, 0.34)
	end
	ring(m, Vector3.new(0, 4.8, 4), 12, 12, 2.6, { ROCK, ROCK_L, B }, 7390, SLATE, 0.6, 0.4)
	speck(m, Vector3.new(0, 22, 2), 20, 14, 12, 1.2, { A, C(180, 244, 250) }, 7395, GLASS)
end

function Crystal.plants.PrismFern(m)
	local CLEAR, CLEAR_D = C(238, 244, 252), C(202, 218, 238)
	local BAND = { C(238, 96, 96), C(244, 176, 84), C(240, 232, 110), C(126, 216, 132), C(110, 176, 244), C(168, 124, 228) }
	bedrock(m, 15, 7410)
	-- fronds made of glass slats, each slat casting a different colour
	local nf = many(8, 5)
	for f = 0, nf - 1 do
		local yaw = (f / nf) * math.pi * 2
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local spineTop = Vector3.new(0, 4, 0) + dir * 3
		local pts = {}
		for s = 0, 6 do
			local t = s / 6
			pts[s] = spineTop + dir * (t * 26) + Vector3.new(0, 30 * math.sin(t * 1.5) - t * t * 12, 0)
		end
		for s = 0, 5 do
			local p = part(m, CYL, Vector3.new((pts[s + 1] - pts[s]).Magnitude + 0.6, 2.0, 2.0), CFrame.new(0, 0, 0), CLEAR_D, GLASS)
			p.CFrame = CFrame.lookAt(pts[s]:Lerp(pts[s + 1], 0.5), pts[s + 1]) * CFrame.Angles(0, math.rad(90), 0)
			p.Transparency, p.Reflectance = 0.4, 0.3
		end
		-- the leaf stations hold the frond's silhouette, so they stay; the
		-- shaded underside is decoration and rides the detail lever
		local nback = many(5, 3)
		for s = 1, 5 do
			local t = s / 6
			local len = 15 * math.sin(t * math.pi * 0.9) + 3
			for side = -1, 1, 2 do
				local perp = Vector3.new(-dir.Z, 0, dir.X) * side
				local leaf = part(m, BLOCK, Vector3.new(len, 0.9, 4.4), CFrame.new(pts[s] + perp * (len * 0.5)), CLEAR, GLASS)
				leaf.CFrame = CFrame.new(pts[s] + perp * (len * 0.5) + Vector3.new(0, -1, 0))
					* CFrame.Angles(0, -yaw, math.rad(-14 * side))
				leaf.Transparency, leaf.Reflectance = 0.44, 0.32
				local tint = part(m, BLOCK, Vector3.new(len * 0.8, 0.5, 3.0), leaf.CFrame * CFrame.new(0, -0.9, 0),
					BAND[(s + f) % 6 + 1], NEON)
				tint.Transparency = 0.5
				-- midrib and a shaded underside. A glass slat with neither
				-- reads as a shelf; with them it reads as a leaf.
				local rib = part(m, BLOCK, Vector3.new(len * 0.94, 0.7, 0.9), leaf.CFrame * CFrame.new(0, 0.5, 0), CLEAR_D, GLASS)
				rib.Transparency, rib.Reflectance = 0.3, 0.42
				if s <= nback then
					local back = part(m, BLOCK, Vector3.new(len * 0.7, 0.4, 3.6),
						leaf.CFrame * CFrame.new(len * 0.06, -1.5, 0), CLEAR_D, GLASS)
					back.Transparency = 0.56
				end
			end
		end
	end
	facetShard(m, CFrame.new(0, 4, 0), 16, 3.4, CLEAR, CLEAR_D, 0.44, 0.34, 7420, C(196, 216, 244))
	-- Young fronds still coiled. A fern whose every leaf is the same age reads
	-- as a manufactured part; the crozier is how the plant shows its clock.
	for f = 1, many(3, 1) do
		local yaw = 0.7 + f * 2.1
		local base = Vector3.new(math.cos(yaw) * 6, 3, math.sin(yaw) * 6)
		local pts = {}
		for s = 0, 7 do
			local t = s / 7
			local rad = 3.4 * t * t
			local ang = t * 5.6
			pts[s + 1] = base + Vector3.new(
				math.cos(yaw) * (t * 2.6 + math.sin(ang) * rad),
				1 + t * 11 - (1 - math.cos(ang)) * rad * 0.8,
				math.sin(yaw) * (t * 2.6 + math.sin(ang) * rad))
		end
		tube(m, pts, 2.3, 1.0, CLEAR_D, CLEAR, GLASS)
	end
	druzy(m, Vector3.new(0, 8, 0), 6.4, 6, 16, CLEAR, CLEAR_D, 7440)
	motes(m, 22, 10, 52, 14, C(196, 216, 244), 7450)
	-- The light the crystal splits, thrown flat across the rock. It has a
	-- source directly above it, so nothing is floating.
	local nb = many(6, 3)
	for i = 1, nb do
		local a = i * 1.06
		local d = 5.4 + i * 0.9
		local b = part(m, BALL, Vector3.new(3.0 + i * 0.5, 0.4, 8 + i * 1.1),
			CFrame.new(math.cos(a) * d, 4.4, math.sin(a) * d) * CFrame.Angles(0, -a, 0), BAND[i % 6 + 1], NEON)
		b.Transparency = 0.74
	end
	ring(m, Vector3.new(0, 5.0, 0), 11, 12, 2.2, { CLEAR, CLEAR_D, ROCK_L }, 7460, GLASS, 0.5, 0.34)
	speck(m, Vector3.new(0, 24, 0), 20, 16, 14, 1.2, { BAND[1], BAND[3], BAND[5], CLEAR }, 7470, GLASS)
end

function Crystal.plants.ObsidianShard(m)
	local A, B, EDGE = C(28, 26, 38), C(56, 50, 74), C(146, 118, 196)
	bedrock(m, 16, 7510, C(140, 110, 200))
	-- black glass blades, all leaning the same way like a shattered wave
	local blades = { { 0, 0, 64, 6.4, 0.10 }, { -14, 7, 44, 4.8, 0.22 }, { 13, -8, 38, 4.2, -0.18 },
		{ 6, 14, 30, 3.6, 0.28 }, { -10, -13, 26, 3.2, -0.26 }, { 17, 6, 20, 2.8, 0.32 },
		{ -18, 4, 16, 2.4, -0.3 }, { 4, -18, 14, 2.2, 0.24 }, { 12, 15, 11, 2.0, -0.2 } }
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
		local d = fl:NextNumber(13, 20)
		shard(m, CFrame.new(math.cos(a) * d, 5.2, math.sin(a) * d)
			* CFrame.Angles(math.rad(82), a, fl:NextNumber(-0.3, 0.3)), fl:NextNumber(9, 16), 1.8, A, B, 0.05, 0.55)
	end
	ring(m, Vector3.new(0, 4.8, 0), 10, 14, 2.8, { A, B, C(74, 66, 96) }, 7590, GLASS, 0.5, 0.3)
	ring(m, Vector3.new(-3, 4.8, 2), 14, 10, 2.2, { A, ROCK_D, B }, 7591, GLASS, 0.4, 0.28)
	speck(m, Vector3.new(0, 22, 0), 19, 16, 12, 1.2, { C(88, 78, 112), EDGE }, 7595, GLASS)
end

function Crystal.plants.OpalLotus(m)
	local BODY, BODY_D = C(232, 236, 240), C(192, 206, 218)
	local FIRE = { C(126, 232, 208), C(160, 176, 250), C(250, 176, 214), C(250, 220, 150), C(180, 250, 176) }
	bedrock(m, 16, 7610)
	-- a stone basin holding a still pool
	local nk = many(16, 10)
	for k = 0, nk - 1 do
		local a = (k / nk) * math.pi * 2
		part(m, BLOCK, Vector3.new(7.4, 6.0, 4.4), CFrame.new(math.cos(a) * 19, 6.4, math.sin(a) * 19) * CFrame.Angles(0, -a, 0), ROCK, SLATE)
	end
	-- coping stones on the rim and moss in the joints: a basin with a clean
	-- top edge reads as a moulded bowl
	ring(m, Vector3.new(0, 9.4, 0), 19, 13, 3.6, { ROCK_L, ROCK, C(148, 144, 162) }, 7620, SLATE, 0.7, 0.55)
	ring(m, Vector3.new(0, 7.6, 0), 20.4, 9, 3.0, { MOSS, MOSS_D }, 7621, GRASS, 1.0, 0.4)
	local pool = part(m, CYL, Vector3.new(1.6, 34, 34), CFrame.new(0, 7.4, 0) * CFrame.Angles(0, 0, math.rad(90)), C(160, 200, 216), GLASS)
	pool.Transparency, pool.Reflectance = 0.52, 0.4
	-- ripples spreading from the flower, thinning outward
	for i = 1, many(3, 2) do
		local rp = part(m, CYL, Vector3.new(0.5, 14 + i * 7, 14 + i * 7),
			CFrame.new(0, 7.9 + i * 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), C(198, 230, 240), GLASS)
		rp.Transparency, rp.Reflectance = 0.62 + i * 0.06, 0.4
	end

	-- three rings of glass petals, opening outward as they go down
	local rings = { { 11, 22, 5.4, 0.85 }, { 9, 18, 8.4, 0.6 }, { 8, 14, 11.4, 0.35 }, { 6, 10, 14, 0.12 } }
	for ri, rg in ipairs(rings) do
		local n, len, y, tilt = rg[1], rg[2], rg[3], rg[4]
		local nn = many(n, math.min(n, 7))
		for k = 0, nn - 1 do
			local a = (k / nn) * math.pi * 2 + ri * 0.4
			local p = part(m, BALL, Vector3.new(len, 2.2, len * 0.52),
				CFrame.new(math.cos(a) * len * 0.5, y, math.sin(a) * len * 0.5) * CFrame.Angles(0, -a, tilt), BODY, GLASS)
			p.Transparency, p.Reflectance = 0.3, 0.32
			local fire = part(m, BALL, Vector3.new(len * 0.72, 1.0, len * 0.34),
				p.CFrame * CFrame.new(0, 0.9, 0), FIRE[(k + ri) % 5 + 1], NEON)
			fire.Transparency = 0.42
			local rim = part(m, BALL, Vector3.new(len * 0.9, 1.2, len * 0.4), p.CFrame * CFrame.new(len * 0.16, -0.6, 0), BODY_D, GLASS)
			rim.Transparency, rim.Reflectance = 0.34, 0.3
			-- the midrib, running from throat to tip along the petal's own axis
			local v = vein(m, (p.CFrame * CFrame.new(-len * 0.42, 1.1, 0)).Position,
				(p.CFrame * CFrame.new(len * 0.44, 1.1, 0)).Position, 0.8, BODY_D, GLASS)
			if v then v.Reflectance = 0.36 end
		end
	end
	-- A bud, a half-open one and a spent one beside the open flower. Three
	-- identical blooms read as a stamped part; a plant carries every age at once.
	for b = 1, many(3, 1) do
		local a = 1.1 + b * 2.0
		local h = 7 + (b % 2) * 4
		local at = Vector3.new(math.cos(a) * 12.5, 8.4 + h, math.sin(a) * 12.5)
		tube(m, { Vector3.new(math.cos(a) * 12.5, 7.2, math.sin(a) * 12.5), at }, 2.0, 1.4, BODY_D, BODY, GLASS)
		local open = (b == 2) and 0.55 or 0.12
		local np = many(5, 4)
		for k = 0, np - 1 do
			local pa = (k / np) * math.pi * 2
			local off = 1.2 + open * 3
			local p = part(m, BALL, Vector3.new(3.0, 6.4, 2.2),
				CFrame.new(at + Vector3.new(math.cos(pa) * off, 0, math.sin(pa) * off))
					* CFrame.Angles(0, -pa, open * 1.1), BODY, GLASS)
			p.Transparency, p.Reflectance = 0.3, 0.32
			local v = vein(m, at + Vector3.new(math.cos(pa) * 1.2, -2.6, math.sin(pa) * 1.2),
				at + Vector3.new(math.cos(pa) * (off + open * 1.4), 2.8, math.sin(pa) * (off + open * 1.4)),
				0.6, FIRE[(k + b) % 5 + 1], NEON)
			if v then v.Transparency = 0.42 end
		end
		local tip = part(m, BALL, Vector3.new(2.4, 3.2, 2.4), CFrame.new(at + Vector3.new(0, 2.6, 0)), C(198, 238, 244), NEON)
		tip.Transparency = 0.5
	end
	facetShard(m, CFrame.new(0, 13, 0), 12, 2.8, BODY, C(240, 244, 248), 0.32, 0.4, 7630, C(198, 238, 244))
	local core = part(m, BALL, Vector3.new(7.4, 7.4, 7.4), CFrame.new(0, 14.4, 0), C(198, 238, 244), NEON)
	core.Transparency = 0.44
	druzy(m, Vector3.new(0, 8, 0), 19, 4, 22, BODY, BODY_D, 7640)
	motes(m, 22, 10, 40, 12, C(198, 238, 244), 7650)
	-- shed petals floating on the water, flat and barely proud of it
	ring(m, Vector3.new(0, 8.1, 0), 13, 12, 3.4, { BODY, BODY_D, FIRE[3] }, 7660, GLASS, 0.2, 0.16)
	speck(m, Vector3.new(0, 18, 0), 18, 10, 12, 1.1, { FIRE[1], FIRE[2], BODY }, 7670, GLASS)
end

function Crystal.plants.SkyshardTree(m)
	local A, B, LIGHT = C(156, 212, 250), C(98, 160, 224), C(200, 238, 255)
	bedrock(m, 17, 7710, C(120, 190, 244))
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
	motes(m, 30, 10, 74, 20, LIGHT, 7750)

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
		local d = r:NextNumber(15, 30)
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
	end
	-- shards that came down and never lifted again
	ring(m, Vector3.new(0, 5.0, 0), 13, 13, 2.8, { A, B, LIGHT }, 7780, GLASS, 0.6, 0.34)
	speck(m, Vector3.new(0, 34, 0), 24, 26, 16, 1.3, { LIGHT, A }, 7785, GLASS)
end

function Crystal.plants.DiamondHeart(m)
	-- rarest of the fields: the only crystal that lights the ground around it
	local A, B = C(246, 251, 255), C(208, 228, 250)
	local LIGHT, LIGHT_W = C(170, 236, 255), C(228, 248, 255)
	local GOLD, GOLD_D = C(226, 186, 108), C(168, 130, 66)
	local FIRE = { C(250, 120, 120), C(250, 202, 122), C(180, 250, 160), C(140, 200, 250), C(200, 150, 250) }
	local RX = 23
	bedrock(m, RX, 7810, LIGHT)

	-- a gold setting the way a ring holds a stone
	local np = many(8, 7)
	for k = 0, np - 1 do
		local a = (k / np) * math.pi * 2
		local prong = CFrame.new(math.cos(a) * 15, 9, math.sin(a) * 15)
			* CFrame.Angles(math.cos(a) * -0.2, -a, math.sin(a) * -0.2)
		part(m, BLOCK, Vector3.new(5.4, 15, 4.0), prong, (k % 2 == 0) and GOLD or GOLD_D, METAL)
		-- the claw that folds over the girdle: a prong that stops flat under
		-- the stone is a post, not a setting
		part(m, BLOCK, Vector3.new(4.6, 2.6, 5.6), prong * CFrame.new(0, 8.2, 1.1) * CFrame.Angles(math.rad(28), 0, 0),
			GOLD, METAL)
	end
	part(m, CYL, Vector3.new(3.4, 34, 34), CFrame.new(0, 16, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD, METAL)
	part(m, CYL, Vector3.new(2.6, 30, 30), CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD_D, METAL)
	-- beading and a halo of small brilliants set into the band, which is what
	-- a plain gold hoop is missing
	ring(m, Vector3.new(0, 17.6, 0), 16.4, 16, 2.2, { GOLD, GOLD_D, C(240, 214, 152) }, 7820, METAL, 0.4, 0.8)
	local nh = many(12, 7)
	for k = 1, nh do
		local a = (k / nh) * math.pi * 2 + 0.26
		spike(m, CFrame.new(math.cos(a) * 16.0, 16.4, math.sin(a) * 16.0)
			* CFrame.Angles(math.cos(a) * 0.4, -a, math.sin(a) * -0.4), 3.4, 1.2, A, LIGHT_W, 0.2, 0.5)
	end

	-- the brilliant cut itself: pavilion down, girdle, crown up
	for i = 0, 6 do
		local t = i / 7
		local rad = 14.4 * (1 - t * 0.86)
		for k = 0, 2 do
			local p = part(m, BLOCK, Vector3.new(rad * 2, 3.4, rad * 1.16),
				CFrame.new(0, 34 - i * 3.0, 0) * CFrame.Angles(0, (k / 3) * math.pi + t * 0.9, 0), (i % 2 == 0) and A or B, GLASS)
			p.Transparency, p.Reflectance = 0.22, 0.5
		end
	end
	for k = 0, 2 do
		local p = part(m, BLOCK, Vector3.new(34, 4.4, 19.7), CFrame.new(0, 37, 0) * CFrame.Angles(0, (k / 3) * math.pi, 0), A, GLASS)
		p.Transparency, p.Reflectance = 0.18, 0.55
	end
	for i = 0, 4 do
		local rad = 14.0 * (1 - i * 0.19)
		for k = 0, 2 do
			local p = part(m, BLOCK, Vector3.new(rad * 2, 2.8, rad * 1.16),
				CFrame.new(0, 40 + i * 2.6, 0) * CFrame.Angles(0, (k / 3) * math.pi + i * 0.5, 0), (i % 2 == 0) and B or A, GLASS)
			p.Transparency, p.Reflectance = 0.2, 0.52
		end
	end
	local table_ = part(m, CYL, Vector3.new(2.2, 15, 15), CFrame.new(0, 52.4, 0) * CFrame.Angles(0, 0, math.rad(90)), LIGHT_W, NEON)
	table_.Transparency = 0.3

	-- A brilliant is read by its EDGES. Without them the crown is a stack of
	-- discs, however many layers it has.
	local ne = many(9, 5)
	for i = 1, ne do
		local a = (i / ne) * math.pi * 2
		local v1 = vein(m, Vector3.new(math.cos(a) * 6.5, 51.5, math.sin(a) * 6.5),
			Vector3.new(math.cos(a) * 16.5, 38.5, math.sin(a) * 16.5), 1.1, LIGHT_W, NEON)
		if v1 then v1.Transparency = 0.46 end
		local b = a + math.pi / ne
		local v2 = vein(m, Vector3.new(math.cos(b) * 16.5, 35.5, math.sin(b) * 16.5),
			Vector3.new(math.cos(b) * 2.5, 15.5, math.sin(b) * 2.5), 1.1, LIGHT_W, NEON)
		if v2 then v2.Transparency = 0.5 end
	end
	-- fire: the colour a cut stone throws back out of itself
	for i = 1, many(6, 3) do
		local a = i * 1.07
		local f = part(m, BLOCK, Vector3.new(9 - i * 0.6, 1.2, 3.4),
			CFrame.new(math.cos(a) * 5.2, 30 + i * 3.4, math.sin(a) * 5.2) * CFrame.Angles(0, -a, i * 0.2),
			FIRE[i % 5 + 1], NEON)
		f.Transparency = 0.55
	end

	local core = part(m, BALL, Vector3.new(15, 22, 15), CFrame.new(0, 38, 0), LIGHT, NEON)
	core.Transparency = 0.5
	glow(core, LIGHT_W, 52, 3.2)

	-- satellite shards on beams, and a slow snow of sparks
	local r = Random.new(7811)
	local nsat = many(14, 7)
	for k = 0, nsat - 1 do
		local a = (k / nsat) * math.pi * 2 + 0.3
		local d, y = r:NextNumber(24, 36), r:NextNumber(20, 60)
		local from, to = Vector3.new(0, 38, 0), Vector3.new(math.cos(a) * d, y, math.sin(a) * d)
		local beam = part(m, CYL, Vector3.new((to - from).Magnitude, 1.2, 1.2), CFrame.new(0, 0, 0), LIGHT_W, NEON)
		beam.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), to) * CFrame.Angles(0, math.rad(90), 0)
		beam.Transparency = 0.6
		facetShard(m, CFrame.new(to) * CFrame.Angles(math.rad(180) + math.sin(a) * 0.6, a, math.cos(a) * 0.6),
			r:NextNumber(8, 14), r:NextNumber(1.8, 3.2), A, B, 0.22, 0.44, 7840 + k)
	end
	druzy(m, Vector3.new(0, 38, 0), 24, 26, 40, A, B, 7860)
	for _ = 1, many(34, 10) do
		local d = r:NextNumber(1.2, 2.6)
		local p = part(m, BLOCK, Vector3.new(d, d, d),
			CFrame.new(r:NextNumber(-30, 30), r:NextNumber(8, 62), r:NextNumber(-30, 30))
			* CFrame.Angles(r:NextNumber(0, 3), r:NextNumber(0, 3), r:NextNumber(0, 3)), LIGHT_W, NEON)
		p.Transparency = 0.4
	end
	-- Small brilliants out of the same seam. The heart standing alone on bare
	-- rock reads as a trophy on a plinth rather than as something that grew.
	local br = Random.new(7870)
	local nbr = many(7, 4)
	for i = 1, nbr do
		local a = (i / nbr) * math.pi * 2 + math.pi / 8
		local d = br:NextNumber(19, 22)
		-- seated on the actual slope of the mound: a fixed height buries the
		-- inner ones and leaves the outer ones standing on air
		local y = RX * 0.22 + RX * 0.35 * math.sqrt(math.max(0, 1 - (d / RX) ^ 2)) - 2.2
		facetShard(m, CFrame.new(math.cos(a) * d, y, math.sin(a) * d)
			* CFrame.Angles(br:NextNumber(-0.14, 0.14), a, br:NextNumber(-0.14, 0.14)),
			br:NextNumber(9, 17), br:NextNumber(1.9, 3.0), A, B, 0.24, 0.46, 7880 + i)
	end
	ring(m, Vector3.new(0, 5.4, 0), 13, 13, 2.6, { A, B, LIGHT_W }, 7890, GLASS, 0.5, 0.34)
	speck(m, Vector3.new(0, 30, 0), 26, 24, 18, 1.2, { LIGHT_W, FIRE[2], FIRE[4] }, 7895, GLASS)
end

return Crystal
