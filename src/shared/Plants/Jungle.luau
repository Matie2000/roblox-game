--!nonstrict
-- Biome 3: jungle. Density is the theme — everything is layered, tangled or
-- hanging. Two carnivorous plants and one giant bloom carry the rarity end.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, frond, glow, canopy, petals, stem = Common.husk, Common.frond, Common.glow, Common.canopy, Common.petals, Common.stem
local wedge = Common.wedge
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
-- Plants
----------------------------------------------------------------

function Jungle.plants.GiantFern(m)
	-- what makes a fern read as a fern is the leaflet: dozens of small blades
	-- stepping down both sides of an arching spine.
	part(m, BALL, Vector3.new(15, 8, 15), CFrame.new(0, 3.2, 0), C(74, 62, 44), WOOD)
	pixels(m, 0, 4.0, 0, 6.4, 2.2, 6.4, 10, 2.4, { C(88, 74, 52), LEAF_D }, 3410, WOOD)
	local FR, N = 7, 7
	for k = 0, FR - 1 do
		local yaw = (k / FR) * math.pi * 2 + 0.25
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local perp = Vector3.new(-dir.Z, 0, dir.X)
		local pts = {}
		for s = 0, N do
			local t = s / N
			-- climbs fast, then arches over and droops at the tip
			pts[s] = Vector3.new(0, 5, 0) + dir * (t * 25)
				+ Vector3.new(0, 27 * math.sin(t * 1.75) - t * t * t * 20, 0)
		end
		for s = 0, N - 1 do
			limb(m, pts[s], pts[s + 1], 2.4 - s * 0.22, (s % 2 == 0) and LEAF_D or LEAF, GRASS)
		end
		for s = 1, N do
			local t = s / N
			local len = 12 * math.sin(t * math.pi * 0.95) + 2.5
			for side = -1, 1, 2 do
				local at = pts[s] + perp * (side * len * 0.5)
				part(m, BALL, Vector3.new(4.2, 1.0, len),
					CFrame.lookAt(at, at + perp * side) * CFrame.Angles(math.rad(14), 0, 0),
					(s % 2 == 0) and LEAF or LEAF_L, GRASS)
			end
		end
	end
	-- two fiddleheads still uncurling, the detail that says fern
	for _, s in ipairs({ { 1.0, 1 }, { 4.0, -1 } }) do
		local a = s[1]
		local base = Vector3.new(math.cos(a) * 4, 5, math.sin(a) * 4)
		local prev = base
		for i = 1, 5 do
			local nxt = base + Vector3.new(math.cos(a) * i * 1.1, i * 3.2, math.sin(a) * i * 1.1)
			limb(m, prev, nxt, 1.8 - i * 0.14, LEAF_D, GRASS)
			prev = nxt
		end
		part(m, BALL, Vector3.new(5.0, 5.0, 5.0), CFrame.new(prev), LEAF_L, GRASS)
		part(m, BALL, Vector3.new(3.0, 3.0, 3.0), CFrame.new(prev + Vector3.new(s[2] * 1.7, 1.2, 0)), LEAF, GRASS)
	end
end

function Jungle.plants.BambooCluster(m)
	local S, S_D, RING = C(140, 186, 92), C(104, 150, 68), C(206, 216, 160)
	local r = Random.new(3210)
	for k = 1, 6 do
		local a = (k / 6) * math.pi * 2
		local d = r:NextNumber(3, 8)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(30, 46)
		local lean = r:NextNumber(-0.05, 0.05)
		local segs = math.floor(h / 6)
		for i = 0, segs - 1 do
			local y = 3 + i * 6
			part(m, CYL, Vector3.new(6.6, 4.4, 4.4), CFrame.new(x + lean * y, y, z) * CFrame.Angles(0, 0, math.rad(90)),
				(i % 2 == 0) and S or S_D, GRASS)
			part(m, CYL, Vector3.new(1.1, 5.0, 5.0), CFrame.new(x + lean * y, y + 3, z) * CFrame.Angles(0, 0, math.rad(90)), RING, GRASS)
		end
		-- narrow leaves clustered near the top
		for j = 0, 3 do
			local la = a + j * 1.4
			local ly = 3 + (segs - 1) * 6 - j * 3
			part(m, BALL, Vector3.new(11, 0.9, 3.0),
				CFrame.new(x + lean * ly + math.cos(la) * 5, ly, z + math.sin(la) * 5) * CFrame.Angles(0, -la, math.rad(-18)),
				(j % 2 == 0) and LEAF_L or LEAF, GRASS)
		end
	end
end

function Jungle.plants.LianaVine(m)
	local ROPE, ROPE_D = C(112, 88, 58), C(80, 62, 40)
	-- a dead trunk for the liana to climb: nothing hangs from nothing
	trunk(m, 0, 0, 40, 3.4, 2.4, 0.03, BARK, BARK_D)
	part(m, BALL, Vector3.new(11, 5, 11), CFrame.new(0, 2.2, 0), BARK_D, WOOD)
	for strand = 0, 2 do
		local base = strand * 2.1
		local prev = Vector3.new(math.cos(base) * 3.4, 40, math.sin(base) * 3.4)
		for i = 1, 9 do
			local a = base + i * 0.55
			local rad = 3.4 + i * 0.9
			local nxt = Vector3.new(math.cos(a) * rad, 40 - i * 4.2, math.sin(a) * rad)
			limb(m, prev, nxt, 2.0, (i % 2 == 0) and ROPE or ROPE_D, WOOD)
			if i % 2 == 0 then
				part(m, BALL, Vector3.new(7, 1.2, 4.4), CFrame.new(nxt) * CFrame.Angles(0, -a, math.rad(-20)), LEAF, GRASS)
			end
			prev = nxt
		end
		part(m, BALL, Vector3.new(4.4, 4.4, 4.4), CFrame.new(prev), LEAF_D, GRASS)
	end
	canopy(m, 0, 43, 0, 12, 7, { LEAF, LEAF_D, LEAF_L }, 4, 3310)
end

function Jungle.plants.Orchid(m)
	local PETAL, PETAL_D, LIP, THROAT = C(226, 176, 232), C(190, 128, 202), C(160, 76, 176), C(250, 226, 140)
	-- an epiphyte: it grows on a mossy log, not in soil
	part(m, CYL, Vector3.new(26, 9, 9), CFrame.new(0, 5, 0) * CFrame.Angles(0, math.rad(90), 0), BARK_D, WOOD)
	pixels(m, 0, 7.5, 0, 8, 3.0, 4.4, 14, 2.6, { LEAF_D, LEAF }, 3410)
	for k = 0, 3 do
		local a = k * 1.6
		part(m, BALL, Vector3.new(5, 1.6, 15), CFrame.new(math.cos(a) * 4, 9, math.sin(a) * 3) * CFrame.Angles(0, -a, math.rad(-26)), LEAF, GRASS)
	end
	-- an arching spray of blooms
	local prev = Vector3.new(0, 10, 0)
	for i = 1, 4 do
		local nxt = Vector3.new(i * 2.6, 10 + i * 5.5 - i * i * 0.5, i * 1.4)
		stem(m, prev, nxt, 1.5, C(96, 148, 74), C(76, 124, 60), GRASS, 2)
		local face = CFrame.new(nxt) * CFrame.Angles(math.rad(-40), i * 1.2, 0)
		petals(m, face, 5, 9, 5.4, 1.5, PETAL, PETAL_D)
		part(m, BALL, Vector3.new(4.6, 1.8, 6.4), face * CFrame.new(0, -0.4, 3.4), LIP, FABRIC)
		part(m, BALL, Vector3.new(2.6, 1.8, 2.6), face, THROAT, FABRIC)
		prev = nxt
	end
end

function Jungle.plants.KapokTree(m)
	-- buttress roots are what make a kapok read as jungle at a glance, and a
	-- buttress is a triangle: tall where it meets the trunk, tapering to nothing
	-- where it meets the ground.
	local W, W_D = C(158, 150, 132), C(122, 114, 98)
	trunk(m, 0, 0, 36, 7.0, 4.4, 0.04, W, W_D)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local REACH, TALL = 17, 20
		-- the wedge is tall on its +Z face, so +Z has to point back at the trunk
		wedge(m, Vector3.new(4.0, TALL, REACH),
			CFrame.new(dir * (REACH * 0.5 + 2.4) + Vector3.new(0, TALL * 0.5, 0)) * CFrame.Angles(0, -a - math.pi / 2, 0),
			(k % 2 == 0) and W or W_D, WOOD)
		-- a flare where the fin meets the trunk
		part(m, BALL, Vector3.new(8.4, TALL * 1.4, 8.4), CFrame.new(dir * 2.6 + Vector3.new(0, TALL * 0.5, 0)), W, WOOD)
	end
	part(m, BALL, Vector3.new(26, 6, 26), CFrame.new(0, 1.6, 0), C(74, 62, 44), WOOD)
	for k = 0, 3 do
		local a = k * (math.pi / 2) + 0.3
		limb(m, Vector3.new(0, 32, 0), Vector3.new(math.cos(a) * 14, 43, math.sin(a) * 14), 3.0, W_D, WOOD)
	end
	canopy(m, 0, 48, 0, 23, 9, { LEAF, LEAF_D, LEAF_L }, 6, 3510)
	canopy(m, -13, 44, 7, 12, 6, { LEAF_D, LEAF }, 3, 3512)
	canopy(m, 13, 45, -7, 12, 6, { LEAF, LEAF_L }, 3, 3514)
end

function Jungle.plants.PitcherPlant(m)
	-- the silhouette is a jug: fat belly, pinched waist, narrow neck, a flared
	-- mouth ring and a lid held over it. A straight barrel reads as a drum.
	local JUG, JUG_D, LIP, VEIN = C(150, 86, 74), C(104, 54, 50), C(212, 148, 122), C(190, 66, 58)
	part(m, BALL, Vector3.new(24, 9, 24), CFrame.new(0, 4, 0), LEAF_D, GRASS)
	pixels(m, 0, 4.5, 0, 11, 3.4, 11, 16, 3.0, { LEAF, LEAF_L }, 3610)
	-- a rosette of flat leaves, each ending in the tendril that carries a jug
	local jugs = { { -9, 6, 20, 0.6, 1.0 }, { 10, -4, 25, 2.4, 1.15 }, { 3, 11, 16, 4.2, 0.82 }, { -5, -10, 13, 5.4, 0.7 } }
	for i, j in ipairs(jugs) do
		local x, z, h, a, s = j[1], j[2], j[3], j[4], j[5]
		local outward = Vector3.new(math.cos(a), 0, math.sin(a))
		local leafEnd = outward * 11
		part(m, BALL, Vector3.new(6.4, 1.4, 13),
			CFrame.lookAt(Vector3.new(leafEnd.X * 0.5, 5.4, leafEnd.Z * 0.5), Vector3.new(leafEnd.X, 5.4, leafEnd.Z)),
			LEAF, GRASS)
		-- tendril arcs up from the leaf tip and the jug hangs off its end
		local prev = Vector3.new(leafEnd.X, 5.6, leafEnd.Z)
		for st = 1, 4 do
			local tt = st / 4
			local nxt = Vector3.new(x * tt + leafEnd.X * (1 - tt), 5.6 + (h + 6) * math.sin(tt * 1.5) / 1.0, z * tt + leafEnd.Z * (1 - tt))
			limb(m, prev, nxt, 1.4, LEAF_D, GRASS)
			prev = nxt
		end
		local top = h
		-- belly, waist, shoulder, neck: four stacked ellipsoids of falling width
		part(m, BALL, Vector3.new(11 * s, 11 * s, 11 * s), CFrame.new(x, top - 12 * s, z), JUG_D, FABRIC)
		part(m, BALL, Vector3.new(9.4 * s, 7 * s, 9.4 * s), CFrame.new(x, top - 6.4 * s, z), JUG, FABRIC)
		part(m, BALL, Vector3.new(8.4 * s, 6 * s, 8.4 * s), CFrame.new(x, top - 2.6 * s, z), JUG, FABRIC)
		part(m, CYL, Vector3.new(3.4 * s, 7.6 * s, 7.6 * s), CFrame.new(x, top, z) * CFrame.Angles(0, 0, math.rad(90)), JUG, FABRIC)
		-- two ribbed wings run down the front, the way a nepenthes is built
		for _, side in ipairs({ -1, 1 }) do
			part(m, BALL, Vector3.new(1.6 * s, 15 * s, 3.4 * s),
				CFrame.new(x + math.cos(a + side * 0.34) * 5.0 * s, top - 6.4 * s, z + math.sin(a + side * 0.34) * 5.0 * s), VEIN, FABRIC)
		end
		-- flared mouth with a dark throat sunk into it
		part(m, CYL, Vector3.new(2.0 * s, 11 * s, 11 * s), CFrame.new(x, top + 2.2 * s, z) * CFrame.Angles(0, 0, math.rad(90)), LIP, FABRIC)
		part(m, CYL, Vector3.new(1.4 * s, 7.4 * s, 7.4 * s), CFrame.new(x, top + 2.9 * s, z) * CFrame.Angles(0, 0, math.rad(90)), C(56, 24, 24), FABRIC)
		-- the lid, hinged at the back and held out over the mouth
		local back = Vector3.new(x - math.cos(a) * 5.4 * s, top + 3.4 * s, z - math.sin(a) * 5.4 * s)
		part(m, BLOCK, Vector3.new(1.4 * s, 3.4 * s, 1.4 * s), CFrame.new(back) * CFrame.Angles(0, -a, 0), JUG_D, FABRIC)
		part(m, BALL, Vector3.new(12 * s, 1.8 * s, 10 * s),
			CFrame.new(x - math.cos(a) * 1.4 * s, top + 6.4 * s, z - math.sin(a) * 1.4 * s) * CFrame.Angles(0, -a, math.rad(-24)),
			JUG, FABRIC)
		part(m, BALL, Vector3.new(9 * s, 1.0 * s, 7.4 * s),
			CFrame.new(x - math.cos(a) * 1.4 * s, top + 5.8 * s, z - math.sin(a) * 1.4 * s) * CFrame.Angles(0, -a, math.rad(-24)),
			VEIN, FABRIC)
	end
end

function Jungle.plants.VenusFlytrap(m)
	local TRAP, TRAP_IN, TOOTH = C(72, 138, 60), C(196, 46, 52), C(226, 206, 92)
	part(m, BALL, Vector3.new(20, 8, 20), CFrame.new(0, 3.6, 0), LEAF_D, GRASS)
	pixels(m, 0, 4, 0, 9.5, 3.0, 9.5, 14, 2.8, { LEAF, LEAF_L }, 3710)
	local traps = { { 0, 0, 20, 0.0, 1.15 }, { -8, 6, 15, 2.2, 0.9 }, { 7, -7, 16, 4.0, 0.95 }, { 5, 8, 12, 5.3, 0.8 } }
	for i, tr in ipairs(traps) do
		local x, z, h, a, s = tr[1], tr[2], tr[3], tr[4], tr[5]
		stem(m, Vector3.new(x * 0.4, 4, z * 0.4), Vector3.new(x, h - 4, z), 2.2, TRAP, LEAF_D, GRASS, 3)
		local hinge = CFrame.new(x, h, z) * CFrame.Angles(math.rad(-26), a, 0)
		-- two lobes hinged open, red inside
		for _, side in ipairs({ -1, 1 }) do
			local lobe = hinge * CFrame.Angles(0, 0, math.rad(side * 34))
			part(m, BALL, Vector3.new(9 * s, 2.0 * s, 11 * s), lobe * CFrame.new(side * 4.2 * s, 0, 1.5 * s), TRAP, GRASS)
			part(m, BALL, Vector3.new(6.4 * s, 1.2 * s, 8 * s), lobe * CFrame.new(side * 4.0 * s, side * 0.9 * s, 1.5 * s), TRAP_IN, FABRIC)
			for k = -3, 3 do
				part(m, BLOCK, Vector3.new(0.9 * s, 3.4 * s, 0.9 * s),
					lobe * CFrame.new(side * 8.4 * s, side * 1.2 * s, k * 1.5 * s) * CFrame.Angles(0, 0, math.rad(side * 30)), TOOTH, FABRIC)
			end
		end
	end
end

function Jungle.plants.Rafflesia(m)
	-- rarest of the jungle: a metre-wide bloom with no stem and no leaves,
	-- the only jungle plant that glows
	local PETAL, PETAL_D, WART, PIT = C(178, 54, 42), C(126, 28, 24), C(246, 226, 202), C(92, 20, 18)
	part(m, BALL, Vector3.new(20, 7, 20), CFrame.new(0, 3, 0), C(78, 62, 46), WOOD)
	pixels(m, 0, 3.4, 0, 9.5, 2.4, 9.5, 12, 2.6, { C(96, 78, 58), LEAF_D }, 3810, WOOD)

	local face = CFrame.new(0, 9, 0) * CFrame.Angles(math.rad(-14), 0, 0)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		local p = part(m, BALL, Vector3.new(18, 3.4, 22),
			face * CFrame.new(math.cos(a) * 11, 0, math.sin(a) * 11) * CFrame.Angles(0, -a, math.rad(-16)), PETAL, FABRIC)
		-- pale warts, the marking that makes a rafflesia unmistakable
		local r = Random.new(3820 + k)
		for w = 1, 7 do
			part(m, BALL, Vector3.new(2.6, 1.4, 2.6),
				face * CFrame.new(math.cos(a) * r:NextNumber(6, 15) + r:NextNumber(-3, 3), 1.6,
					math.sin(a) * r:NextNumber(6, 15) + r:NextNumber(-3, 3)), WART, FABRIC)
		end
	end
	-- the deep central pit
	part(m, CYL, Vector3.new(5, 15, 15), face * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.rad(90)), PETAL_D, FABRIC)
	part(m, CYL, Vector3.new(4, 11, 11), face * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, math.rad(90)), PIT, FABRIC)
	local core = part(m, BALL, Vector3.new(8, 4, 8), face * CFrame.new(0, 1.2, 0), C(255, 132, 96), NEON)
	core.Transparency = 0.45
	glow(core, C(255, 140, 100), 24, 1.4)
	for k = 0, 7 do
		local a = (k / 8) * math.pi * 2
		part(m, BLOCK, Vector3.new(1.6, 4.4, 1.6),
			face * CFrame.new(math.cos(a) * 4.4, 3.4, math.sin(a) * 4.4) * CFrame.Angles(0, -a, math.rad(12)), PETAL_D, FABRIC)
	end
end

return Jungle
