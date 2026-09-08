--!nonstrict
-- Biome 3: jungle. Density is the theme — everything is layered, tangled or
-- hanging. Two carnivorous plants and one giant bloom carry the rarity end.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, frond, glow, canopy, petals, stem = Common.husk, Common.frond, Common.glow, Common.canopy, Common.petals, Common.stem
local wedge = Common.wedge
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC, GLASS, NEON, SLATE = Common.GRASS, Common.WOOD, Common.FABRIC, Common.GLASS, Common.NEON, Common.SLATE

local Jungle = { seeds = {}, plants = {} }
Jungle.name = "Jungle"

Jungle.order = {
	{ slot = 1, seed = "FernSpore",     plant = "GiantFern" },
	{ slot = 2, seed = "BambooNode",    plant = "BambooCluster" },
	{ slot = 3, seed = "VineSeed",      plant = "LianaVine" },
	{ slot = 4, seed = "OrchidSeed",    plant = "Orchid" },
	{ slot = 5, seed = "KapokSeed",     plant = "KapokTree" },
	{ slot = 6, seed = "PitcherSeed",   plant = "PitcherPlant" },
	{ slot = 7, seed = "FlytrapSeed",   plant = "VenusFlytrap" },
	{ slot = 8, seed = "RafflesiaSeed", plant = "Rafflesia" },
}

local LEAF, LEAF_D, LEAF_L = C(52, 124, 58), C(34, 94, 46), C(92, 168, 78)
local BARK, BARK_D = C(96, 74, 56), C(68, 50, 38)

----------------------------------------------------------------
-- Seeds
----------------------------------------------------------------

function Jungle.seeds.FernSpore(m)
	local A, B, L = C(94, 78, 46), C(64, 52, 30), C(140, 158, 96)
	part(m, BALL, Vector3.new(10, 11, 10), CFrame.new(0, 6, 0), B, FABRIC)
	husk(m, 6, 5.2, 4.6, 4.6, 6, 2.3, function(_, lit) return (lit > 0.35) and A or B end, 3101)
	-- a fern spore case is a cluster of tiny capsules
	pixels(m, 0, 7, 0, 4.6, 4.6, 4.6, 16, 1.3, { L, A }, 3102, FABRIC)
	part(m, BALL, Vector3.new(3.4, 3.0, 3.4), CFrame.new(0, 11.4, 0), L, GRASS)
end

function Jungle.seeds.BambooNode(m)
	local S, S_D, RING = C(146, 190, 96), C(112, 156, 72), C(214, 222, 168)
	part(m, CYL, Vector3.new(15, 8.4, 8.4), CFrame.new(0, 7.6, 0) * CFrame.Angles(0, 0, math.rad(90)), S_D, GRASS)
	for i = 0, 2 do
		part(m, CYL, Vector3.new(1.6, 9.2, 9.2), CFrame.new(0, 2.4 + i * 5.0, 0) * CFrame.Angles(0, 0, math.rad(90)), RING, GRASS)
	end
	husk(m, 7.6, 6.4, 4.1, 4.1, 6, 2.2, function(t, lit)
		if math.abs(t) > 0.7 then return RING end
		return (lit > 0.3) and S or S_D
	end, 3201, GRASS)
end

function Jungle.seeds.VineSeed(m)
	local A, B, HOOK = C(84, 118, 58), C(56, 86, 40), C(158, 122, 72)
	part(m, BALL, Vector3.new(11, 12, 8), CFrame.new(0, 6.4, 0), B, FABRIC)
	husk(m, 6.4, 5.6, 5.0, 3.6, 7, 2.4, function(_, lit) return (lit > 0.3) and A or B end, 3301)
	-- a curling tendril, the thing a vine seed is really for
	local prev = Vector3.new(0, 12, 0)
	for i = 1, 5 do
		local a = i * 1.1
		local nxt = Vector3.new(math.cos(a) * i * 0.9, 12 + i * 1.5, math.sin(a) * i * 0.9)
		limb(m, prev, nxt, 1.1, HOOK, WOOD)
		prev = nxt
	end
end

function Jungle.seeds.OrchidSeed(m)
	local A, B, DUST = C(206, 176, 214), C(158, 122, 172), C(240, 226, 244)
	-- orchid seeds are dust-fine: a husk that has half burst open
	part(m, BALL, Vector3.new(8, 15, 8), CFrame.new(0, 8, 0), B, FABRIC)
	husk(m, 8, 6.8, 3.6, 3.6, 7, 2.1, function(t, lit)
		if t > 0.5 then return DUST end
		return (lit > 0.35) and A or B
	end, 3401)
	for k = 0, 3 do
		local a = k * (math.pi / 2) + 0.5
		part(m, BALL, Vector3.new(2.4, 6.5, 1.4),
			CFrame.new(math.cos(a) * 3.4, 13.5, math.sin(a) * 3.4) * CFrame.Angles(math.rad(26), -a, 0), A, FABRIC)
	end
	pixels(m, 0, 15.5, 0, 3.0, 2.0, 3.0, 12, 0.8, { DUST }, 3402, FABRIC)
end

function Jungle.seeds.KapokSeed(m)
	local A, B, FLOSS = C(72, 62, 52), C(46, 40, 34), C(238, 232, 216)
	part(m, BALL, Vector3.new(9, 10, 9), CFrame.new(0, 5.6, 0), B, FABRIC)
	husk(m, 5.6, 4.6, 4.0, 4.0, 6, 2.2, function(_, lit) return (lit > 0.35) and A or B end, 3501)
	-- the silky floss kapok seeds travel on
	pixels(m, 0, 12, 0, 5.4, 4.4, 5.4, 22, 2.0, { FLOSS, C(214, 208, 192) }, 3502, FABRIC)
	part(m, BALL, Vector3.new(9, 7, 9), CFrame.new(0, 12.5, 0), FLOSS, FABRIC).Transparency = 0.25
end

function Jungle.seeds.PitcherSeed(m)
	local A, B, LIP = C(148, 88, 78), C(104, 56, 52), C(206, 142, 120)
	-- shaped like the trap it becomes: narrow foot, flared mouth
	part(m, BALL, Vector3.new(7, 9, 7), CFrame.new(0, 5, 0), B, FABRIC)
	part(m, BALL, Vector3.new(10, 8, 10), CFrame.new(0, 11.5, 0), B, FABRIC)
	husk(m, 5, 4.0, 3.0, 3.0, 5, 2.0, function(_, lit) return (lit > 0.3) and A or B end, 3601)
	husk(m, 11.5, 3.6, 4.4, 4.4, 5, 2.2, function(_, lit) return (lit > 0.3) and A or B end, 3602)
	part(m, CYL, Vector3.new(1.6, 10.5, 10.5), CFrame.new(0, 15.2, 0) * CFrame.Angles(0, 0, math.rad(90)), LIP, FABRIC)
end

function Jungle.seeds.FlytrapSeed(m)
	local A, B, TOOTH = C(58, 106, 52), C(38, 76, 40), C(216, 62, 58)
	part(m, BALL, Vector3.new(11, 11, 8), CFrame.new(0, 6, 0), B, FABRIC)
	husk(m, 6, 5.0, 5.0, 3.6, 6, 2.4, function(t, lit)
		if t > 0.55 then return TOOTH end
		return (lit > 0.3) and A or B
	end, 3701)
	-- interlocking teeth along the seam, the flytrap's signature
	for k = -3, 3 do
		part(m, BLOCK, Vector3.new(1.0, 2.6, 1.0),
			CFrame.new(k * 1.5, 11.6, 0) * CFrame.Angles(0, 0, math.rad(k * 9)), TOOTH, FABRIC)
	end
end

function Jungle.seeds.RafflesiaSeed(m)
	-- rarest of the jungle: the only seed here that carries any light
	local A, B, SPOT = C(168, 58, 46), C(118, 32, 28), C(244, 228, 206)
	part(m, BALL, Vector3.new(13, 11, 13), CFrame.new(0, 6, 0), B, FABRIC)
	husk(m, 6, 5.0, 5.8, 5.8, 6, 2.7, function(_, lit) return (lit > 0.3) and A or B end, 3801)
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		part(m, BLOCK, Vector3.new(2.2, 2.0, 2.2), CFrame.new(math.cos(a) * 4.2, 11.4, math.sin(a) * 4.2), SPOT, FABRIC)
	end
	local core = part(m, BALL, Vector3.new(5.4, 4.0, 5.4), CFrame.new(0, 11.4, 0), C(255, 156, 120), NEON)
	core.Transparency = 0.5
end

----------------------------------------------------------------
-- Plants. Smooth language throughout: no stepped cubes anywhere. The jungle
-- earns its step up from the tropics through layering — everything here sits
-- under something else, and two of the eight eat meat.
----------------------------------------------------------------

function Jungle.plants.GiantFern(m)
	local SOIL, MOSS = C(74, 62, 44), C(72, 118, 60)
	mound(m, 16, SOIL, C(58, 48, 34), WOOD)
	-- leaf litter, so the crown grows out of a forest floor
	local lit = Random.new(3401)
	for _ = 1, 14 do
		local a, d = lit:NextNumber(0, math.pi * 2), lit:NextNumber(6, 15)
		local at = Vector3.new(math.cos(a) * d, 3.4, math.sin(a) * d)
		part(m, BALL, Vector3.new(4.4, 0.8, 8.4), CFrame.lookAt(at, at + Vector3.new(math.cos(a + 1), 0, math.sin(a + 1))),
			(lit:NextNumber() > 0.5) and C(96, 78, 52) or MOSS, GRASS)
	end
	part(m, BALL, Vector3.new(15, 8, 15), CFrame.new(0, 4.4, 0), C(84, 70, 50), WOOD)

	local FR, N = 7, 8
	for k = 0, FR - 1 do
		local yaw = (k / FR) * math.pi * 2 + 0.25
		local pts, dir, side = arc(Vector3.new(0, 6, 0), yaw, 27, 28, 22, N, (k % 2 == 0) and 0.4 or -0.4)
		tube(m, pts, 2.8, 0.8, LEAF_D, LEAF, GRASS)
		-- pinnae: each one a little blade of its own, shrinking toward the tip
		for i = 2, N + 1 do
			local t = (i - 1) / N
			local pl = 13 * math.sin(t * math.pi * 0.95) + 2.5
			local at = pts[i]
			for s = -1, 1, 2 do
				local sweep = yaw + s * 1.24
				local d = Vector3.new(math.cos(sweep), -0.18 - t * 0.34, math.sin(sweep)).Unit
				local mid = at + d * (pl * 0.5)
				local cf = CFrame.lookAt(mid, at + d * pl)
				part(m, BALL, Vector3.new(4.0, 1.0, pl), cf, (i % 2 == 0) and LEAF or LEAF_L, GRASS)
				part(m, BALL, Vector3.new(2.6, 0.7, pl * 0.8), cf * CFrame.new(0, -0.7, 0), LEAF_D, GRASS)
				-- the toothed rim of a fern pinna
				part(m, BALL, Vector3.new(1.8, 0.8, pl * 0.55), cf * CFrame.new(s * 1.9, 0.2, 0), LEAF_L, GRASS)
			end
		end
	end
	-- fiddleheads still uncurling, the detail that says fern and nothing else
	for _, s in ipairs({ { 1.0, 1 }, { 4.0, -1 }, { 2.4, 1 } }) do
		local a = s[1]
		local base = Vector3.new(math.cos(a) * 5, 5, math.sin(a) * 5)
		local pts = {}
		for i = 0, 5 do
			local t = i / 5
			pts[i + 1] = base + Vector3.new(math.cos(a) * t * 6, t * 20, math.sin(a) * t * 6)
		end
		tube(m, pts, 2.4, 1.2, LEAF_D, LEAF, GRASS)
		local head = pts[6]
		for c = 0, 6 do
			local ca = c * 0.9
			local cr = 4.4 - c * 0.5
			part(m, BALL, Vector3.new(3.0, 3.0, 3.0),
				CFrame.new(head + Vector3.new(math.cos(ca) * cr * s[2], math.sin(ca) * cr, 0)), LEAF_L, GRASS)
		end
	end
end

function Jungle.plants.BambooCluster(m)
	local CULM, CULM_D, CULM_L = C(150, 190, 96), C(112, 156, 72), C(196, 218, 140)
	local NODE = C(214, 226, 176)
	mound(m, 16, C(84, 72, 52), C(66, 56, 40), WOOD)

	local r = Random.new(3210)
	for k = 1, 7 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 9)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(38, 62)
		local lean = r:NextNumber(-0.16, 0.16)
		local segs = math.floor(h / 8)
		local pts = {}
		for i = 0, segs do
			local t = i / segs
			pts[i + 1] = Vector3.new(x + lean * t * t * 12, 3 + t * h, z + lean * t * t * 5)
		end
		tube(m, pts, 5.4 - (k % 3) * 0.7, 3.0, CULM, CULM_D, GRASS)
		-- the node collars: a bamboo culm is nothing without them
		for i = 2, segs + 1 do
			local dd = 5.4 - (k % 3) * 0.7
			dd = dd + (3.0 - dd) * ((i - 1) / segs)
			part(m, BALL, Vector3.new(dd + 1.4, 1.6, dd + 1.4), CFrame.new(pts[i]), NODE, GRASS)
			part(m, BALL, Vector3.new(dd + 0.6, 3.4, dd + 0.6), CFrame.new(pts[i] + Vector3.new(0, 2.2, 0)), CULM_L, GRASS)
		end
		-- side branches with lance leaves, only on the upper third
		for i = math.max(2, segs - 2), segs + 1 do
			local ba = a + i * 1.7
			local from = pts[i]
			local to = from + Vector3.new(math.cos(ba) * 9, 5, math.sin(ba) * 9)
			tube(m, { from, to }, 1.6, 0.9, CULM_D, CULM, GRASS)
			for l = 0, 4 do
				local la = ba + (l - 2) * 0.34
				local at = to + Vector3.new(math.cos(la) * 5, r:NextNumber(-2, 3), math.sin(la) * 5)
				local cf = CFrame.lookAt(at, at + Vector3.new(math.cos(la) * 6, -3, math.sin(la) * 6))
				part(m, BALL, Vector3.new(3.4, 0.9, 15), cf, (l % 2 == 0) and LEAF or LEAF_L, GRASS)
				part(m, BALL, Vector3.new(2.2, 0.6, 12), cf * CFrame.new(0, -0.6, 0), LEAF_D, GRASS)
			end
		end
	end
	-- young shoots pushing out of the litter
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.7
		local at = Vector3.new(math.cos(a) * 12, 3, math.sin(a) * 12)
		for i = 0, 4 do
			local t = i / 5
			part(m, BALL, Vector3.new(6.4 - t * 4, 5.4, 6.4 - t * 4),
				CFrame.new(at + Vector3.new(0, 2 + t * 11, 0)), (i % 2 == 0) and CULM_D or C(96, 122, 66), GRASS)
		end
	end
end

function Jungle.plants.LianaVine(m)
	local BARK, BARK_D = C(88, 72, 56), C(62, 50, 40)
	local VINE, VINE_D = C(72, 132, 62), C(48, 100, 50)
	local HEART, HEART_D, HEART_L = C(58, 138, 66), C(38, 104, 54), C(104, 176, 84)
	local FLOWER = C(224, 132, 178)
	mound(m, 17, C(78, 66, 48), C(60, 50, 38), WOOD)

	-- the host tree, mostly bare: the liana is the subject
	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 0.7) * 3, 3 + t * 46, 0)
	end
	tube(m, spine, 10, 6.0, BARK, BARK_D, WOOD)
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.5
		tube(m, { spine[9], spine[9] + Vector3.new(math.cos(a) * 12, 8, math.sin(a) * 12) }, 4.0, 2.0, BARK_D, BARK, WOOD)
	end
	foliage(m, Vector3.new(0, 58, 0), 17, 10, { HEART_D, HEART, C(30, 84, 46) }, 5, 20, 9.4, 4.4, 3310)

	-- the liana itself, spiralling up and hanging back down in loops
	for s = 0, 1 do
		local phase = s * math.pi
		local pts = {}
		for i = 0, 16 do
			local t = i / 16
			local a = phase + t * 5.4
			pts[i + 1] = Vector3.new(math.cos(a) * (8.4 - t * 1.4), 4 + t * 48, math.sin(a) * (8.4 - t * 1.4))
		end
		tube(m, pts, 3.4, 2.4, VINE, VINE_D, GRASS)
		-- heart leaves clasping the trunk all the way up
		for i = 3, 16, 2 do
			local at = pts[i]
			local out = Vector3.new(at.X, 0, at.Z).Unit
			local cf = CFrame.lookAt(at + out * 5, at + out * 12 + Vector3.new(0, -2, 0))
			part(m, BALL, Vector3.new(11, 1.2, 12), cf, (i % 4 == 0) and HEART_L or HEART, GRASS)
			part(m, BALL, Vector3.new(8.4, 0.8, 9.4), cf * CFrame.new(0, -0.8, 0), HEART_D, GRASS)
			-- the notch that makes it a heart and not a disc
			part(m, BALL, Vector3.new(4.4, 1.6, 4.4), cf * CFrame.new(0, 0.3, 5.4), VINE_D, GRASS)
			tube(m, { at, at + out * 5 }, 1.2, 1.0, VINE_D, VINE, GRASS)
		end
		-- a loop of vine swinging free off the crown
		local top = pts[17]
		local loop = { top }
		for i = 1, 7 do
			local t = i / 7
			loop[i + 1] = top + Vector3.new(math.cos(phase + 1.2) * (14 * math.sin(t * 3.14)), -34 * t, math.sin(phase + 1.2) * (14 * math.sin(t * 3.14)))
		end
		tube(m, loop, 2.4, 1.4, VINE_D, VINE, GRASS)
		for i = 3, 8 do
			part(m, BALL, Vector3.new(5.4, 1.0, 6.4),
				CFrame.lookAt(loop[i], loop[i] + Vector3.new(1, -1, 0)), HEART_D, GRASS)
		end
	end
	-- a few flowers on the vine, so it is not only green
	for k = 0, 4 do
		local a = k * 1.3
		local at = Vector3.new(math.cos(a) * 11, 18 + k * 7, math.sin(a) * 11)
		for pi = 0, 4 do
			local pa = (pi / 5) * math.pi * 2
			part(m, BALL, Vector3.new(4.0, 0.9, 5.4),
				CFrame.lookAt(at, at + Vector3.new(math.cos(a), 0, math.sin(a))) * CFrame.Angles(0, 0, pa) * CFrame.new(0, 2.6, 0),
				FLOWER, FABRIC)
		end
		part(m, BALL, Vector3.new(2.6, 2.6, 2.6), CFrame.new(at), C(248, 226, 150), FABRIC)
	end
end

function Jungle.plants.Orchid(m)
	local LOG, LOG_D, MOSS = C(96, 76, 58), C(68, 52, 40), C(76, 128, 62)
	local LEAF2, LEAF2_D = C(56, 122, 66), C(38, 92, 54)
	local PET, PET_D, LIP, LIP_D = C(226, 168, 220), C(196, 128, 196), C(146, 62, 158), C(108, 40, 118)
	local THROAT, ROOT = C(248, 226, 140), C(196, 200, 176)
	mound(m, 16, C(74, 62, 46), C(58, 48, 36), WOOD)

	-- a fallen log, the way an epiphyte actually presents itself
	local log = { Vector3.new(-17, 8, -3), Vector3.new(-4, 9.4, 1), Vector3.new(10, 8.4, -2), Vector3.new(20, 6.4, 2) }
	tube(m, log, 15, 11, LOG, LOG_D, WOOD)
	part(m, BALL, Vector3.new(15, 15, 4), CFrame.lookAt(Vector3.new(-19, 8, -3.4), Vector3.new(-24, 8, -4)), C(58, 44, 34), WOOD)
	local r = Random.new(3410)
	for _ = 1, 18 do
		local t = r:NextNumber(0, 1)
		local at = log[1]:Lerp(log[4], t) + Vector3.new(0, 6.4, 0) + Vector3.new(r:NextNumber(-2, 2), r:NextNumber(-1, 1), r:NextNumber(-4, 4))
		part(m, BALL, Vector3.new(r:NextNumber(4, 8), 2.4, r:NextNumber(4, 8)), CFrame.new(at), MOSS, GRASS)
	end
	-- roots gripping the bark
	for k = 0, 6 do
		local t = 0.2 + k * 0.11
		local at = log[1]:Lerp(log[4], t) + Vector3.new(0, 2, 0)
		tube(m, { at, at + Vector3.new(r:NextNumber(-6, 6), -6, r:NextNumber(4, 9)) }, 1.6, 1.0, ROOT, C(168, 172, 150), FABRIC)
	end

	-- three plants along the log: strap leaves, then a raceme of flowers
	for pi, t in ipairs({ 0.24, 0.55, 0.82 }) do
		local base = log[1]:Lerp(log[4], t) + Vector3.new(0, 7.4, 0)
		part(m, BALL, Vector3.new(7.4, 6.4, 7.4), CFrame.new(base), LEAF2_D, GRASS)
		for l = 0, 4 do
			local la = pi * 1.7 + l * 1.26
			local pts = arc(base, la, 16, 7, 12, 4, (l % 2 == 0) and 0.4 or -0.4)
			tube(m, pts, 1.6, 0.8, LEAF2_D, LEAF2, GRASS)
			blade(m, pts, 7.4, 20, LEAF2, LEAF2_D, nil, GRASS)
		end
		-- the raceme: an arching spike carrying four flowers
		local spike = arc(base + Vector3.new(0, 2, 0), pi * 2.1, 24, 16, 10, 5, 0.5)
		tube(m, spike, 1.8, 1.0, LEAF2_D, LEAF2, GRASS)
		for fi = 2, 6 do
			local at = spike[fi]
			local face = CFrame.new(at) * CFrame.Angles(0, pi * 2.1 + fi, math.rad(-24))
			-- three sepals behind, two petals in front, one lip below
			for k = 0, 2 do
				local a = (k / 3) * math.pi * 2 + math.pi / 2
				part(m, BALL, Vector3.new(3.4, 0.9, 8.4),
					face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -4.0) * CFrame.Angles(math.rad(-8), 0, 0), PET_D, FABRIC)
			end
			for s = -1, 1, 2 do
				part(m, BALL, Vector3.new(7.4, 1.0, 7.4),
					face * CFrame.new(s * 3.4, 0.6, -3.0) * CFrame.Angles(math.rad(-10), 0, 0), PET, FABRIC)
			end
			part(m, BALL, Vector3.new(6.4, 1.4, 7.4), face * CFrame.new(0, -3.4, -3.4) * CFrame.Angles(math.rad(24), 0, 0), LIP, FABRIC)
			part(m, BALL, Vector3.new(4.0, 1.2, 4.4), face * CFrame.new(0, -4.4, -5.4) * CFrame.Angles(math.rad(34), 0, 0), LIP_D, FABRIC)
			part(m, BALL, Vector3.new(2.6, 2.6, 3.4), face * CFrame.new(0, -0.8, -1.4), THROAT, FABRIC)
			tube(m, { at, face:PointToWorldSpace(Vector3.new(0, 0, -1.4)) }, 1.0, 0.8, LEAF2_D, LEAF2, GRASS)
		end
	end
end

function Jungle.plants.KapokTree(m)
	-- buttress roots are what make a kapok read as jungle at a glance, and a
	-- buttress is a triangle: tall where it meets the trunk, tapering to nothing
	-- where it meets the ground.
	local W, W_D, W_L = C(158, 150, 132), C(122, 114, 98), C(186, 178, 160)
	mound(m, 19, C(74, 62, 46), C(58, 48, 36), WOOD)
	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 0.6) * 2, 3 + t * 40, 0)
	end
	tube(m, spine, 15, 8.4, W, W_D, WOOD)
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local REACH, TALL = 19, 22
		wedge(m, Vector3.new(4.4, TALL, REACH),
			CFrame.new(dir * (REACH * 0.5 + 3.4) + Vector3.new(0, TALL * 0.5, 0)) * CFrame.Angles(0, -a - math.pi / 2, 0),
			(k % 2 == 0) and W or W_D, WOOD)
		part(m, BALL, Vector3.new(9.4, TALL * 1.4, 9.4), CFrame.new(dir * 3.4 + Vector3.new(0, TALL * 0.5, 0)), W, WOOD)
		-- a smooth fillet where fin meets soil, so no hard edge shows
		part(m, BALL, Vector3.new(7.4, 4.4, REACH), CFrame.new(dir * (REACH * 0.5 + 3.4) + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, -a, 0), W_D, WOOD)
	end
	-- the conical thorns a young kapok carries on its bark
	local r = Random.new(3510)
	for _ = 1, 20 do
		local a, y = r:NextNumber(0, math.pi * 2), r:NextNumber(8, 34)
		local d = 13 - (y / 40) * 5
		local at = Vector3.new(math.cos(a) * d, y, math.sin(a) * d)
		part(m, BALL, Vector3.new(2.2, 2.2, 4.4), CFrame.lookAt(at, at + Vector3.new(math.cos(a), 0.3, math.sin(a))), W_D, WOOD)
	end

	local fork = spine[9]
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.4
		local mid = fork + Vector3.new(math.cos(a) * 13, 7, math.sin(a) * 13)
		local tip = mid + Vector3.new(math.cos(a) * 12, 4, math.sin(a) * 12)
		tube(m, { fork, mid, tip }, 6.4, 2.6, W_D, W_L, WOOD)
		foliage(m, tip + Vector3.new(0, 3, 0), 13, 7, { LEAF, LEAF_D, LEAF_L }, 4, 16, 9.4, 4.6, 3520 + k)
	end
	foliage(m, Vector3.new(0, 54, 0), 24, 9, { LEAF, LEAF_D, LEAF_L }, 7, 34, 10, 5.0, 3530)
	-- seed pods dangling under the crown, full of the kapok floss
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.9
		local from = Vector3.new(math.cos(a) * 18, 48, math.sin(a) * 18)
		local at = from + Vector3.new(0, -11, 0)
		tube(m, { from, at + Vector3.new(0, 4, 0) }, 1.4, 1.1, W_D, W_D, WOOD)
		part(m, BALL, Vector3.new(6.4, 12, 6.4), CFrame.new(at), C(126, 116, 88), FABRIC)
		part(m, BALL, Vector3.new(4.4, 8.4, 4.4), CFrame.new(at + Vector3.new(0, -1.4, 0)), C(96, 88, 66), FABRIC)
		if k % 2 == 0 then
			part(m, BALL, Vector3.new(7.4, 6.4, 7.4), CFrame.new(at + Vector3.new(0, -7, 0)), C(240, 238, 228), FABRIC)
		end
	end
end

function Jungle.plants.PitcherPlant(m)
	-- the silhouette is a jug: fat belly, pinched waist, narrow neck, a flared
	-- mouth ring and a lid held over it. A straight barrel reads as a drum.
	local JUG, JUG_D, LIP, VEIN = C(150, 86, 74), C(104, 54, 50), C(212, 148, 122), C(190, 66, 58)
	local SPOT = C(120, 34, 40)
	mound(m, 17, C(72, 60, 46), C(56, 46, 36), WOOD)
	part(m, BALL, Vector3.new(28, 9, 28), CFrame.new(0, 5, 0), LEAF_D, GRASS)

	local jugs = { { -10, 7, 22, 0.6, 1.05 }, { 11, -5, 27, 2.4, 1.2 }, { 4, 12, 18, 4.2, 0.86 }, { -6, -11, 15, 5.4, 0.74 } }
	for i, j in ipairs(jugs) do
		local x, z, h, a, s = j[1], j[2], j[3], j[4], j[5]
		local outward = Vector3.new(math.cos(a), 0, math.sin(a))
		local leafEnd = outward * 13
		local pts = arc(Vector3.new(0, 5.4, 0), a, 13, 2.4, 1.4, 3, 0)
		blade(m, pts, 8.4, 12, LEAF, LEAF_D, nil, GRASS)
		local prev = Vector3.new(leafEnd.X, 6, leafEnd.Z)
		local tendril = { prev }
		for st = 1, 4 do
			local tt = st / 4
			tendril[st + 1] = Vector3.new(x * tt + leafEnd.X * (1 - tt), 6 + (h + 8) * math.sin(tt * 1.5), z * tt + leafEnd.Z * (1 - tt))
		end
		tube(m, tendril, 1.8, 1.2, LEAF_D, LEAF, GRASS)

		local top = h
		-- belly, waist, shoulder, neck: stacked ellipsoids of falling width
		part(m, BALL, Vector3.new(12 * s, 12 * s, 12 * s), CFrame.new(x, top - 13 * s, z), JUG_D, FABRIC)
		part(m, BALL, Vector3.new(10 * s, 8 * s, 10 * s), CFrame.new(x, top - 7 * s, z), JUG, FABRIC)
		part(m, BALL, Vector3.new(8.8 * s, 6 * s, 8.8 * s), CFrame.new(x, top - 2.6 * s, z), JUG, FABRIC)
		part(m, CYL, Vector3.new(3.4 * s, 8.0 * s, 8.0 * s), CFrame.new(x, top, z) * CFrame.Angles(0, 0, math.rad(90)), JUG, FABRIC)
		-- the mottling every nepenthes carries
		local rr = Random.new(3610 + i)
		for _ = 1, 12 do
			local sa, sy = rr:NextNumber(0, math.pi * 2), rr:NextNumber(-15 * s, 0)
			local d = 5.6 * s
			part(m, BALL, Vector3.new(2.6 * s, 2.0 * s, 2.6 * s),
				CFrame.new(x + math.cos(sa) * d, top + sy, z + math.sin(sa) * d), SPOT, FABRIC)
		end
		-- two ribbed wings down the front
		for _, side in ipairs({ -1, 1 }) do
			part(m, BALL, Vector3.new(1.8 * s, 16 * s, 3.6 * s),
				CFrame.new(x + math.cos(a + side * 0.34) * 5.4 * s, top - 7 * s, z + math.sin(a + side * 0.34) * 5.4 * s), VEIN, FABRIC)
		end
		-- the peristome: a ribbed collar, then a dark throat sunk into it
		part(m, CYL, Vector3.new(2.2 * s, 12 * s, 12 * s), CFrame.new(x, top + 2.4 * s, z) * CFrame.Angles(0, 0, math.rad(90)), LIP, FABRIC)
		for k = 0, 15 do
			local ra = (k / 16) * math.pi * 2
			part(m, BALL, Vector3.new(1.4 * s, 1.8 * s, 3.4 * s),
				CFrame.new(x + math.cos(ra) * 5.2 * s, top + 3.0 * s, z + math.sin(ra) * 5.2 * s) * CFrame.Angles(0, -ra, 0),
				(k % 2 == 0) and VEIN or LIP, FABRIC)
		end
		part(m, CYL, Vector3.new(1.6 * s, 7.4 * s, 7.4 * s), CFrame.new(x, top + 3.2 * s, z) * CFrame.Angles(0, 0, math.rad(90)), C(52, 22, 24), FABRIC)
		-- the lid, hinged at the back and held out over the mouth
		local back = Vector3.new(x - math.cos(a) * 5.6 * s, top + 3.6 * s, z - math.sin(a) * 5.6 * s)
		tube(m, { back, back + Vector3.new(0, 3.4 * s, 0) }, 1.6 * s, 1.2 * s, JUG_D, JUG_D, FABRIC)
		part(m, BALL, Vector3.new(13 * s, 2.0 * s, 11 * s),
			CFrame.new(x - math.cos(a) * 1.4 * s, top + 7.0 * s, z - math.sin(a) * 1.4 * s) * CFrame.Angles(0, -a, math.rad(-26)), JUG, FABRIC)
		part(m, BALL, Vector3.new(9.4 * s, 1.2 * s, 8.0 * s),
			CFrame.new(x - math.cos(a) * 1.4 * s, top + 6.2 * s, z - math.sin(a) * 1.4 * s) * CFrame.Angles(0, -a, math.rad(-26)), VEIN, FABRIC)
	end
end

function Jungle.plants.VenusFlytrap(m)
	local TRAP, TRAP_D, TRAP_IN = C(72, 138, 60), C(48, 106, 48), C(196, 46, 52)
	local IN_D, TOOTH, STEMC = C(148, 22, 36), C(226, 206, 92), C(96, 158, 70)
	mound(m, 17, C(72, 66, 50), C(56, 50, 38), WOOD)
	part(m, BALL, Vector3.new(26, 9, 26), CFrame.new(0, 5, 0), C(96, 118, 70), GRASS)

	local traps = { { 0, 0, 22, 0.0, 1.35 }, { -12, 8, 17, 2.2, 1.05 }, { 10, -10, 18, 4.0, 1.1 }, { 7, 12, 13, 5.3, 0.85 } }
	for i, tr in ipairs(traps) do
		local x, z, h, a, s = tr[1], tr[2], tr[3], tr[4], tr[5]
		-- the winged petiole a flytrap actually grows the trap on
		local pts = arc(Vector3.new(x * 0.3, 5, z * 0.3), a, 12, h * 0.55, 2, 3, 0)
		tube(m, pts, 3.0, 2.0, STEMC, TRAP_D, GRASS)
		blade(m, pts, 7.4, 26, TRAP, TRAP_D, nil, GRASS)
		local hinge = CFrame.new(x, h, z) * CFrame.Angles(math.rad(-24), a, 0)
		for _, side in ipairs({ -1, 1 }) do
			local lobe = hinge * CFrame.Angles(0, 0, math.rad(side * 36))
			-- the lobe: a smooth shell, red inside, with a ribbed outer face
			part(m, BALL, Vector3.new(10 * s, 2.6 * s, 13 * s), lobe * CFrame.new(side * 4.8 * s, 0, 1.6 * s), TRAP, GRASS)
			part(m, BALL, Vector3.new(7.4 * s, 1.6 * s, 10 * s), lobe * CFrame.new(side * 4.6 * s, side * 1.2 * s, 1.6 * s), TRAP_IN, FABRIC)
			part(m, BALL, Vector3.new(4.4 * s, 1.2 * s, 6.4 * s), lobe * CFrame.new(side * 4.4 * s, side * 1.6 * s, 1.6 * s), IN_D, FABRIC)
			for v = -2, 2 do
				part(m, BALL, Vector3.new(1.2 * s, 1.4 * s, 11 * s),
					lobe * CFrame.new(side * (2.6 + math.abs(v) * 1.6) * s, -side * 0.9 * s, 1.6 * s), TRAP_D, GRASS)
			end
			-- the cilia: long tapered spines that interlock over the gap
			for k = -4, 4 do
				local t = k / 4
				local at = lobe * CFrame.new(side * 9.4 * s, side * 1.4 * s, (1.6 + t * 5.4) * s)
				local outv = (lobe * CFrame.new(side * 15 * s, side * 4.4 * s, (1.6 + t * 6.4) * s)).Position
				part(m, BALL, Vector3.new(1.4 * s, 1.4 * s, 7.4 * s), CFrame.lookAt(at.Position, outv), TOOTH, FABRIC)
			end
			-- the trigger hairs, three to a lobe
			for k = -1, 1 do
				part(m, BALL, Vector3.new(0.8 * s, 2.6 * s, 0.8 * s),
					lobe * CFrame.new(side * 4.4 * s, side * 2.6 * s, (1.6 + k * 3.0) * s), IN_D, FABRIC)
			end
		end
	end
	-- the flower stalk, held far above the traps so it does not catch its own pollinators
	local top = Vector3.new(3, 44, -2)
	tube(m, { Vector3.new(2, 6, -1), Vector3.new(2.6, 24, -1.4), top }, 2.6, 1.6, STEMC, TRAP_D, GRASS)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		local at = top + Vector3.new(math.cos(a) * 5.4, 1.4, math.sin(a) * 5.4)
		for pi = 0, 4 do
			local pa = (pi / 5) * math.pi * 2
			part(m, BALL, Vector3.new(4.4, 0.9, 5.4),
				CFrame.new(at + Vector3.new(math.cos(pa) * 2.4, 0, math.sin(pa) * 2.4)) * CFrame.Angles(0, -pa, math.rad(-14)),
				C(248, 248, 244), FABRIC)
		end
		part(m, BALL, Vector3.new(2.6, 2.0, 2.6), CFrame.new(at), C(226, 226, 200), FABRIC)
	end
end

function Jungle.plants.Rafflesia(m)
	-- rarest of the jungle: a metre-wide bloom with no stem and no leaves,
	-- the only jungle plant that glows
	local PETAL, PETAL_D, PETAL_L = C(178, 54, 42), C(126, 28, 24), C(212, 88, 66)
	local WART, PIT, RIM = C(246, 226, 202), C(78, 16, 16), C(148, 36, 30)
	mound(m, 19, C(78, 62, 46), C(60, 48, 36), WOOD)
	-- the host root it parasitises, and the bud beside it
	tube(m, { Vector3.new(-19, 4, 7), Vector3.new(-6, 5.4, 3), Vector3.new(11, 4.4, 6), Vector3.new(21, 3.4, 11) }, 7.4, 5.4, C(96, 76, 58), C(70, 54, 42), WOOD)
	for i = 0, 3 do
		part(m, BALL, Vector3.new(13 - i * 2, 11 - i * 2, 13 - i * 2), CFrame.new(19, 8 + i * 3.4, -13), (i % 2 == 0) and PETAL_D or C(104, 24, 22), FABRIC)
	end

	local face = CFrame.new(0, 11, 0) * CFrame.Angles(math.rad(-10), 0, 0)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		local lobe = face * CFrame.Angles(0, -a, 0)
		-- one thick fleshy petal, thinning toward its rim
		part(m, BALL, Vector3.new(22, 5.4, 26), lobe * CFrame.new(0, 0, -13) * CFrame.Angles(math.rad(-13), 0, 0), PETAL, FABRIC)
		part(m, BALL, Vector3.new(17, 3.4, 19), lobe * CFrame.new(0, 1.2, -16) * CFrame.Angles(math.rad(-13), 0, 0), PETAL_L, FABRIC)
		part(m, BALL, Vector3.new(19, 2.6, 15), lobe * CFrame.new(0, -1.4, -21) * CFrame.Angles(math.rad(-19), 0, 0), PETAL_D, FABRIC)
		local r = Random.new(3820 + k)
		for _ = 1, 11 do
			local u, v = r:NextNumber(-8, 8), r:NextNumber(-11, 6)
			part(m, BALL, Vector3.new(r:NextNumber(2.6, 4.4), 1.6, r:NextNumber(2.6, 4.4)),
				lobe * CFrame.new(u, 2.4, -13 + v), WART, FABRIC)
		end
	end
	-- the diaphragm, then the deep central pit
	part(m, BALL, Vector3.new(24, 7.4, 24), face * CFrame.new(0, 1.4, 0), RIM, FABRIC)
	part(m, BALL, Vector3.new(17, 5.4, 17), face * CFrame.new(0, 3.4, 0), PETAL_D, FABRIC)
	for k = 0, 11 do
		local a = (k / 12) * math.pi * 2
		part(m, BALL, Vector3.new(3.4, 3.4, 4.4), face * CFrame.new(math.cos(a) * 8.4, 4.4, math.sin(a) * 8.4), WART, FABRIC)
	end
	part(m, CYL, Vector3.new(9, 15, 15), face * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.rad(90)), PIT, FABRIC)
	local core = part(m, BALL, Vector3.new(11, 6.4, 11), face * CFrame.new(0, 1.6, 0), C(255, 132, 96), NEON)
	core.Transparency = 0.42
	glow(core, C(255, 140, 100), 26, 1.5)
	for k = 0, 8 do
		local a = (k / 9) * math.pi * 2
		part(m, BALL, Vector3.new(2.4, 6.4, 2.4),
			face * CFrame.new(math.cos(a) * 5.0, 4.4, math.sin(a) * 5.0) * CFrame.Angles(math.cos(a) * 0.2, -a, math.sin(a) * 0.2), PETAL_D, FABRIC)
	end
end

return Jungle
