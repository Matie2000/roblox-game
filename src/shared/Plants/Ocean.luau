--!nonstrict
-- Biome 4: ocean. Translucency stops being a special effect and becomes the
-- material of the biome. Everything sways, drifts or filters light. Glow is
-- still reserved for the rarest slot.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, glow, canopy, petals, stem = Common.husk, Common.glow, Common.canopy, Common.petals, Common.stem
local C = Common.C
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
-- Second-order kit. `ring` is aliased away from its own name because
-- SeaAnemone already spends `ring` on a loop variable.
local vein, ringOf, motes, many = Common.vein, Common.ring, Common.speck, Common.many
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC, GLASS, NEON, SLATE, SAND = Common.GRASS, Common.WOOD, Common.FABRIC, Common.GLASS, Common.NEON, Common.SLATE, Common.SAND

local Ocean = { seeds = {}, plants = {} }
Ocean.name = "Ocean"

Ocean.order = {
	{ slot = 1, seed = "KelpSeed",     plant = "KelpFrond" },
	{ slot = 2, seed = "SeagrassSeed", plant = "SeagrassBed" },
	{ slot = 3, seed = "CoralSeed",    plant = "BrainCoral" },
	{ slot = 4, seed = "AnemoneSeed",  plant = "SeaAnemone" },
	{ slot = 5, seed = "BubbleSeed",   plant = "BubbleWeed" },
	{ slot = 6, seed = "FanSeed",      plant = "SeaFan" },
	{ slot = 7, seed = "ClamSeed",     plant = "GiantClam" },
	{ slot = 8, seed = "AbyssSeed",    plant = "AbyssBloom" },
}

local ROCK, ROCK_D = C(126, 130, 128), C(92, 96, 96)
local SANDC = C(224, 210, 176)
local SHELLC, SHELL_GRIT = C(238, 228, 210), C(206, 192, 158)
-- Turf algae. Every rock underwater is furred with it; bare stone reads dry.
local ALGAE, ALGAE_D, ALGAE_L = C(86, 128, 74), C(58, 94, 56), C(126, 170, 96)

-- Every ocean plant needs something to hold on to. A rock and a scatter of
-- shell grit reads as seabed and keeps nothing floating.
local function seabed(m, rx, tone, seed)
	part(m, BALL, Vector3.new(rx * 2, rx * 0.8, rx * 1.9), CFrame.new(0, rx * 0.28, 0), tone or ROCK, SLATE)
	pixels(m, 0, rx * 0.3, 0, rx * 0.9, rx * 0.22, rx * 0.9, 10, rx * 0.22, { ROCK_D, SANDC }, seed, SLATE)
end

local function jelly(p, tr, refl)
	p.Transparency = tr or 0.45
	p.Reflectance = refl or 0.18
	return p
end

----------------------------------------------------------------
-- Seeds
----------------------------------------------------------------

function Ocean.seeds.KelpSeed(m)
	local A, B, POD = C(96, 118, 62), C(66, 86, 44), C(178, 196, 118)
	part(m, BALL, Vector3.new(9, 14, 9), CFrame.new(0, 7.4, 0), B, FABRIC)
	husk(m, 7.4, 6.4, 4.0, 4.0, 7, 2.2, function(_, lit) return (lit > 0.3) and A or B end, 4101)
	-- the gas bladder that floats a kelp frond upright
	jelly(part(m, BALL, Vector3.new(7.4, 7.4, 7.4), CFrame.new(0, 16, 0), POD, GLASS), 0.4, 0.2)
	-- blocky nubs where the first blades will split off
	for k = 0, many(3, 2) - 1 do
		local a = (k / 3) * math.pi * 2 + 0.4
		part(m, BLOCK, Vector3.new(2.0, 2.0, 2.0), CFrame.new(math.cos(a) * 4.0, 15.4, math.sin(a) * 4.0)
			* CFrame.Angles(0, a, 0), A, FABRIC)
	end
end

function Ocean.seeds.SeagrassSeed(m)
	local A, B = C(110, 158, 96), C(74, 118, 66)
	part(m, BALL, Vector3.new(6, 16, 6), CFrame.new(0, 8.4, 0), B, FABRIC)
	husk(m, 8.4, 7.4, 2.8, 2.8, 8, 1.9, function(t, lit)
		if math.abs(t) > 0.72 then return C(196, 214, 160) end
		return (lit > 0.3) and A or B
	end, 4201)
	local n = many(4, 2)
	for k = 0, n - 1 do
		part(m, BLOCK, Vector3.new(0.9, 5.4, 0.9), CFrame.new(math.cos(k * 2.1) * 1.8, 18, math.sin(k * 2.1) * 1.8)
			* CFrame.Angles(math.rad(12), k * 2.1, 0), A, GRASS)
	end
end

function Ocean.seeds.CoralSeed(m)
	local A, B, TIP, BUD = C(232, 140, 148), C(186, 92, 104), C(250, 206, 206), C(252, 232, 232)
	part(m, BALL, Vector3.new(11, 11, 11), CFrame.new(0, 6, 0), B, SLATE)
	husk(m, 6, 5.0, 5.0, 5.0, 6, 2.5, function(_, lit) return (lit > 0.3) and A or B end, 4301, SLATE)
	-- coral polyps budding off the surface
	local n = many(7, 4)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		part(m, BALL, Vector3.new(3.0, 3.4, 3.0), CFrame.new(math.cos(a) * 4.4, 10.4, math.sin(a) * 4.4), TIP, SLATE)
		part(m, BLOCK, Vector3.new(1.4, 1.4, 1.4), CFrame.new(math.cos(a) * 4.4, 12.2, math.sin(a) * 4.4)
			* CFrame.Angles(0, a, 0), BUD, SLATE)
	end
end

function Ocean.seeds.AnemoneSeed(m)
	local A, B, TENT = C(216, 116, 176), C(164, 68, 128), C(246, 186, 216)
	part(m, BALL, Vector3.new(11, 10, 11), CFrame.new(0, 5.4, 0), B, FABRIC)
	husk(m, 5.4, 4.4, 5.0, 5.0, 5, 2.5, function(_, lit) return (lit > 0.3) and A or B end, 4401)
	-- a fringe of tentacles already showing
	local n = many(9, 5)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		part(m, BALL, Vector3.new(1.6, 5.4, 1.6), CFrame.new(math.cos(a) * 3.6, 11.4, math.sin(a) * 3.6)
			* CFrame.Angles(math.cos(a) * 0.4, -a, math.sin(a) * 0.4), TENT, FABRIC)
	end
end

function Ocean.seeds.BubbleSeed(m)
	local A, B = C(148, 208, 216), C(96, 164, 180)
	-- mostly hollow: a cluster of gas pods with a small dark kernel
	jelly(part(m, BALL, Vector3.new(14, 15, 14), CFrame.new(0, 7.6, 0), A, GLASS), 0.55, 0.24)
	part(m, BALL, Vector3.new(5.4, 5.4, 5.4), CFrame.new(0, 6.4, 0), C(48, 72, 78), FABRIC)
	husk(m, 6.4, 3.4, 3.0, 3.0, 5, 1.8, function(_, lit) return (lit > 0.3) and B or C(64, 106, 118) end, 4501)
	local r = Random.new(4502)
	for _ = 1, many(10, 4) do
		local a, b = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.6, 0.85)
		local f = math.sqrt(1 - b * b)
		local d = r:NextNumber(2.2, 4.4)
		jelly(part(m, BALL, Vector3.new(d, d, d),
			CFrame.new(math.cos(a) * f * 5.4, 7.6 + b * 6.0, math.sin(a) * f * 5.4), C(198, 236, 240), GLASS), 0.45, 0.3)
	end
end

function Ocean.seeds.FanSeed(m)
	local A, B, MESH = C(226, 118, 78), C(176, 74, 46), C(250, 178, 130)
	part(m, BALL, Vector3.new(13, 13, 5), CFrame.new(0, 7, 0), B, SLATE)
	husk(m, 7, 5.8, 6.0, 2.4, 7, 2.4, function(_, lit) return (lit > 0.3) and A or B end, 4601, SLATE)
	-- the lattice a sea fan is made of, already visible in the seed
	local up = many(5, 3)
	for i = 1, up do
		local k = -2 + (i - 1) * 4 / math.max(1, up - 1)
		part(m, BLOCK, Vector3.new(0.9, 11, 0.9), CFrame.new(k * 2.4, 7.4, 2.4) * CFrame.Angles(0, 0, math.rad(k * 8)), MESH, SLATE)
	end
	local across = many(3, 2)
	for i = 1, across do
		local k = -1 + (i - 1) * 2 / math.max(1, across - 1)
		part(m, BLOCK, Vector3.new(11, 0.9, 0.9), CFrame.new(0, 7.4 + k * 3.4, 2.4), MESH, SLATE)
	end
end

function Ocean.seeds.ClamSeed(m)
	local SHELL, SHELL_D, RIM = C(212, 208, 226), C(160, 158, 184), C(140, 196, 208)
	-- two ribbed halves with a sliver of pearl between them
	local ribs = many(7, 5)
	for _, side in ipairs({ -1, 1 }) do
		part(m, BALL, Vector3.new(12, 8, 11), CFrame.new(0, 7 + side * 2.6, 0) * CFrame.Angles(0, 0, math.rad(side * 10)), SHELL_D, SLATE)
		for i = 1, ribs do
			local k = -3 + (i - 1) * 6 / math.max(1, ribs - 1)
			part(m, BLOCK, Vector3.new(1.3, 2.4, 9),
				CFrame.new(k * 1.7, 7 + side * 3.6, 0) * CFrame.Angles(0, 0, math.rad(side * 10)), SHELL, SLATE)
		end
	end
	jelly(part(m, BALL, Vector3.new(5.4, 4.4, 5.4), CFrame.new(0, 7, 0), RIM, GLASS), 0.35, 0.4)
end

function Ocean.seeds.AbyssSeed(m)
	-- rarest of the ocean: the only seed here with light inside it
	local A, B = C(52, 62, 96), C(30, 38, 64)
	jelly(part(m, BALL, Vector3.new(13, 15, 13), CFrame.new(0, 7.6, 0), C(96, 132, 190), GLASS), 0.42, 0.26)
	part(m, BALL, Vector3.new(7, 8, 7), CFrame.new(0, 7.2, 0), B, FABRIC)
	husk(m, 7.2, 5.4, 4.0, 4.0, 6, 2.2, function(_, lit) return (lit > 0.3) and A or B end, 4801)
	local core = part(m, BALL, Vector3.new(5.0, 5.4, 5.0), CFrame.new(0, 7.4, 0), C(120, 220, 250), NEON)
	core.Transparency = 0.35
	-- filaments trailing off the shell, lit at the tips
	local n = many(6, 3)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		part(m, BLOCK, Vector3.new(0.7, 5.4, 0.7), CFrame.new(math.cos(a) * 4.4, 14.4, math.sin(a) * 4.4)
			* CFrame.Angles(math.cos(a) * 0.3, -a, math.sin(a) * 0.3), A, FABRIC)
		part(m, BALL, Vector3.new(1.8, 1.8, 1.8), CFrame.new(math.cos(a) * 5.2, 17.4, math.sin(a) * 5.2), C(150, 234, 250), NEON)
	end
end

----------------------------------------------------------------
-- Plants
----------------------------------------------------------------

----------------------------------------------------------------
-- Plants. Smooth language throughout. The ocean reads as a step up from the
-- jungle through translucency: glass and jelly appear here for the first time
-- in quantity, and every silhouette is soft because water has no hard edges.
----------------------------------------------------------------

-- Sea floor: sand with rounded stones pressed into it, shell grit washed up
-- against the mound and short turf algae filling the gaps. The turf is what
-- stops the ground reading as a bare grey pat under every plant.
local function floor2(m, rx, tone, tone2, seed)
	mound(m, rx, tone, tone2, SLATE)
	local r = Random.new(seed)
	for _ = 1, many(12, 4) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.35, rx * 0.92)
		local s = r:NextNumber(3, 7)
		local at = Vector3.new(math.cos(a) * d, rx * 0.34, math.sin(a) * d)
		part(m, BALL, Vector3.new(s, s * 0.6, s * 0.85), CFrame.new(at) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			(r:NextNumber() > 0.5) and ROCK or ROCK_D, SLATE)
		-- the bigger stones carry a film of algae: underwater rock is never bare
		if s > 4.8 then
			part(m, BALL, Vector3.new(s * 0.66, s * 0.3, s * 0.58),
				CFrame.new(at + Vector3.new(0, s * 0.2, 0)) * CFrame.Angles(0, r:NextNumber(0, 3), 0), ALGAE_L, SLATE)
		end
	end
	ringOf(m, Vector3.new(0, rx * 0.3, 0), rx * 0.84, 15, 2.0,
		{ SANDC, SHELLC, SHELL_GRIT, ROCK_D }, seed + 3, SLATE, 0.9, 0.5)
	for i = 1, many(10, 3) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.3, rx * 0.95)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(3.0, 6.5)
		tube(m, { Vector3.new(x, rx * 0.3, z),
			Vector3.new(x + r:NextNumber(-1.8, 1.8), rx * 0.3 + h, z + r:NextNumber(-1.8, 1.8)) },
			1.4, 0.5, (i % 2 == 0) and ALGAE or ALGAE_D, ALGAE_L, GRASS)
	end
end

-- Bubbles drifting off a plant, which is what tells the eye this is underwater.
-- Each one carries a highlight and a string of smaller ones below it: bubbles
-- rise in trains, and a lone glass ball reads as a marble.
local function bubbles(m, rx, y0, y1, count, seed)
	local r = Random.new(seed)
	for _ = 1, many(count, 3) do
		local x, z = r:NextNumber(-rx, rx), r:NextNumber(-rx, rx)
		local y = r:NextNumber(y0, y1)
		local d = r:NextNumber(1.6, 4.4)
		local b = part(m, BALL, Vector3.new(d, d, d), CFrame.new(x, y, z), C(214, 240, 250), GLASS)
		b.Transparency, b.Reflectance = 0.62, 0.2
		local hi = part(m, BALL, Vector3.new(d * 0.34, d * 0.3, d * 0.34),
			CFrame.new(x - d * 0.22, y + d * 0.26, z - d * 0.2), C(248, 255, 255), GLASS)
		hi.Transparency = 0.34
		for k = 1, many(2, 1) do
			local s = d * r:NextNumber(0.3, 0.5)
			local t = part(m, BALL, Vector3.new(s, s, s),
				CFrame.new(x + r:NextNumber(-2.2, 2.2), y - k * r:NextNumber(3, 6), z + r:NextNumber(-2.2, 2.2)),
				C(226, 246, 252), GLASS)
			t.Transparency, t.Reflectance = 0.66, 0.22
		end
	end
end

function Ocean.plants.KelpFrond(m)
	local A, B, L = C(88, 112, 58), C(62, 84, 42), C(140, 168, 88)
	local POD, POD_L = C(178, 198, 118), C(214, 230, 158)
	local BACK = C(116, 146, 74)
	floor2(m, 15, ROCK, ROCK_D, 4110)
	local r = Random.new(4111)
	for k = 1, 4 do
		local a = (k / 4) * math.pi * 2 + 0.3
		local x, z = math.cos(a) * r:NextNumber(3, 9), math.sin(a) * r:NextNumber(3, 9)
		local h = r:NextNumber(46, 64)
		-- the holdfast: a knot of roots gripping the rock
		part(m, BALL, Vector3.new(7.4, 5.0, 7.0), CFrame.new(x, 4.6, z), B, GRASS)
		local roots = many(8, 4)
		for hf = 1, roots do
			local ha = (hf / roots) * math.pi * 2 + r:NextNumber(-0.22, 0.22)
			local hr = r:NextNumber(5.0, 7.4)
			tube(m, { Vector3.new(x, 5, z), Vector3.new(x + math.cos(ha) * hr, 2.4, z + math.sin(ha) * hr) },
				2.2, 1.2, B, A, GRASS)
		end
		local pts = {}
		for i = 0, 9 do
			local t = i / 9
			pts[i + 1] = Vector3.new(x + math.sin(t * 3.4 + k) * 9, 4 + t * h, z + math.cos(t * 2.6 + k) * 6)
		end
		tube(m, pts, 3.0, 1.6, A, B, GRASS)
		-- growth collars: kelp leaves a ring scar where every blade split off
		local collars = many(8, 3)
		for c = 1, collars do
			local i = 2 + math.floor((c - 0.5) / collars * 8)
			local d = 3.0 + (1.6 - 3.0) * ((i - 1) / 8)
			part(m, BALL, Vector3.new(d + 1.0, 1.1, d + 1.0), CFrame.new(pts[i]), B, GRASS)
		end
		local whorls = many(4, 2)
		for w = 1, whorls do
			local i = 3 + math.floor((w - 0.5) / whorls * 7)
			local t = (i - 1) / 9
			local at = pts[i]
			-- gas bladder at the base of every blade, the way kelp floats
			local pod = part(m, BALL, Vector3.new(4.4, 5.4, 4.4), CFrame.new(at + Vector3.new(0, 1.4, 0)), POD, FABRIC)
			pod.Transparency = 0.15
			local lit = part(m, BALL, Vector3.new(2.8, 2.0, 2.8), CFrame.new(at + Vector3.new(0, 3.4, 0)), POD_L, FABRIC)
			lit.Transparency = 0.1
			part(m, BALL, Vector3.new(2.2, 1.7, 2.2), CFrame.new(at - Vector3.new(0, 1.2, 0)), B, GRASS)
			for s = -1, 1, 2 do
				local by = k + i * 0.7 + (s + 1) * 1.57
				local pts2 = arc(at, by, 22, 5, 15, 3, s * 0.5)
				tube(m, pts2, 1.4, 0.6, B, A, GRASS)
				blade(m, pts2, 10 * (0.5 + t * 0.6), 30, (i % 2 == 0) and A or L, B, BACK, GRASS)
				-- the midrib: without it a blade is two rows of green lozenges
				for v = 1, many(3, 1) do
					vein(m, pts2[v], pts2[v + 1], 1.1, L, GRASS)
				end
			end
		end
	end
	-- new growth: short blades sprouting from the rock beside the mature stipes
	for _ = 1, many(6, 2) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(9, 14)
		local base = Vector3.new(math.cos(a) * d, 4.8, math.sin(a) * d)
		local pts = arc(base, a, r:NextNumber(9, 15), 4, 5, 3, r:NextNumber(-0.4, 0.4))
		tube(m, pts, 1.4, 0.6, B, A, GRASS)
		blade(m, pts, 5.0, 26, L, A, nil, GRASS)
	end
	-- blades torn loose and settled on the seabed
	ringOf(m, Vector3.new(0, 5.0, 0), 11, 9, 4.4, { A, B, L }, 4113, GRASS, 0.6, 0.24)
	motes(m, Vector3.new(0, 34, 0), 17, 22, 14, 1.1, { C(210, 232, 196), C(180, 210, 170) }, 4114, GRASS)
	bubbles(m, 16, 20, 66, 12, 4112)
end

function Ocean.plants.SeagrassBed(m)
	local A, B, L = C(104, 154, 92), C(72, 118, 64), C(150, 194, 118)
	local SHELL, SHELL_D, PEARLY = C(238, 228, 210), C(206, 192, 168), C(246, 240, 232)
	local BLOOM = C(228, 234, 172)
	floor2(m, 16, SANDC, C(206, 192, 158), 4210)
	local r = Random.new(4211)
	-- clumps rather than an even scatter: seagrass grows in tufts
	for cl = 1, many(7, 3) do
		local ca, cd = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 11)
		local cx, cz = math.cos(ca) * cd, math.sin(ca) * cd
		-- the rhizome knot every tuft grows out of
		part(m, BALL, Vector3.new(5.4, 2.6, 5.0), CFrame.new(cx, 5.0, cz) * CFrame.Angles(0, ca, 0), B, GRASS)
		for _ = 1, many(8, 3) do
			local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 4.4)
			local x, z = cx + math.cos(a) * d, cz + math.sin(a) * d
			local h = r:NextNumber(20, 38)
			local sway = r:NextNumber(-0.5, 0.5)
			local pts = {}
			for i = 0, 4 do
				local t = i / 4
				pts[i + 1] = Vector3.new(x + sway * t * t * 13, 4 + t * h, z + sway * t * t * 6)
			end
			-- a ribbon blade: wide, thin, no midrib
			for i = 2, 5 do
				local t = (i - 1) / 4
				local at, ahead = pts[i], pts[math.min(i + 1, 5)]
				local cf = (ahead - at).Magnitude > 0.01 and CFrame.lookAt(at, ahead) or CFrame.new(at)
				part(m, BALL, Vector3.new(3.4 * (1.1 - t * 0.5), 1.0, h / 3.4), cf,
					({ A, B, L })[((i + cl) % 3) + 1], GRASS)
			end
			-- two pale ribs down the ribbon, the way a real blade is grained
			for v = 1, many(2, 1) do
				vein(m, pts[v + 1], pts[v + 2], 0.7, L, GRASS)
			end
		end
		-- every other tuft carries a flowering spike gone to seed
		if cl % 2 == 0 then
			local sa = r:NextNumber(0, math.pi * 2)
			local base = Vector3.new(cx + math.cos(sa) * 2.2, 5, cz + math.sin(sa) * 2.2)
			local top = base + Vector3.new(math.cos(sa) * 5, r:NextNumber(26, 34), math.sin(sa) * 5)
			tube(m, { base, base:Lerp(top, 0.55), top }, 1.6, 0.9, B, A, GRASS)
			for sd = 1, many(5, 2) do
				local t = 0.55 + sd * 0.08
				part(m, BALL, Vector3.new(2.4, 3.2, 2.4), CFrame.new(base:Lerp(top, t)), BLOOM, GRASS)
			end
		end
	end
	-- a couple of shells half buried in the sand
	for k = 0, 2 do
		local a = k * 2.1 + 0.4
		local at = Vector3.new(math.cos(a) * 13, 5, math.sin(a) * 13)
		local face = CFrame.new(at) * CFrame.Angles(0, -a, math.rad(14))
		part(m, BALL, Vector3.new(9.4, 3.4, 8.4), face, SHELL, SLATE)
		for rib = 1, many(7, 4) do
			local kx = -3 + (rib - 1) * 6 / 6
			part(m, BALL, Vector3.new(1.6, 2.6, 7.4), face * CFrame.new(kx * 1.3, 0.6, 0), SHELL_D, SLATE)
		end
		-- the thickened lip and the nacre showing inside it
		part(m, BALL, Vector3.new(9.8, 1.6, 2.4), face * CFrame.new(0, 0.4, 3.6), PEARLY, SLATE)
		part(m, BALL, Vector3.new(5.4, 1.2, 4.4), face * CFrame.new(0, 1.4, -0.6), PEARLY, SLATE)
	end
	ringOf(m, Vector3.new(0, 5.2, 0), 14.4, 10, 2.6, { SHELL, SHELL_D, SANDC }, 4213, SLATE, 0.7, 0.5)
	motes(m, Vector3.new(0, 22, 0), 16, 16, 12, 0.9, { C(226, 218, 186), C(198, 208, 172) }, 4214, GRASS)
	bubbles(m, 15, 12, 40, 8, 4212)
end

function Ocean.plants.BrainCoral(m)
	-- the whole model is one idea: a dome wearing meandering ridges. Get the
	-- meander right and nothing else matters.
	local A, B, GROOVE = C(226, 146, 158), C(190, 104, 124), C(140, 62, 88)
	local RIDGE_L, MOUTH = C(242, 184, 190), C(112, 44, 72)
	local CRUST = C(150, 134, 132)
	floor2(m, 16, ROCK, ROCK_D, 4310)
	-- the dead crust the living head is growing on top of
	part(m, BALL, Vector3.new(46, 12, 44), CFrame.new(0, 8, 0), CRUST, SLATE)
	part(m, BALL, Vector3.new(42, 34, 40), CFrame.new(0, 18, 0), B, SLATE)
	part(m, BALL, Vector3.new(34, 26, 33), CFrame.new(0, 22, 0), A, SLATE)
	local r = Random.new(4311)
	local lines = many(12, 5)
	for line = 0, lines - 1 do
		local phase = r:NextNumber(0, math.pi * 2)
		local lat = -0.25 + (line / lines) * 1.25
		local pts = {}
		for i = 0, 11 do
			local t = i / 11
			local a = phase + t * 3.1
			local e = lat + math.sin(t * 9 + phase) * 0.2
			local ce = math.cos(e)
			pts[i + 1] = Vector3.new(math.cos(a) * ce * 21, 18 + math.sin(e) * 17, math.sin(a) * ce * 20)
		end
		tube(m, pts, 4.4, 3.4, A, RIDGE_L, SLATE)
		tube(m, pts, 2.0, 1.6, GROOVE, GROOVE, SLATE)
		-- polyp mouths sunk along the valley: the ridges are the walls between them
		local mouths = many(6, 2)
		for p = 1, mouths do
			local at = pts[1 + math.floor((p - 0.5) / mouths * 11)]
			part(m, BALL, Vector3.new(1.6, 0.9, 1.6), CFrame.new(at + Vector3.new(0, 0.7, 0)), MOUTH, SLATE)
		end
	end
	-- a younger lobe budding off the side: a brain coral grows by splitting
	local bud = Vector3.new(21, 13, -13)
	part(m, BALL, Vector3.new(21, 17, 20), CFrame.new(bud), B, SLATE)
	part(m, BALL, Vector3.new(16, 12, 15), CFrame.new(bud + Vector3.new(0, 1.8, 0)), A, SLATE)
	local budLines = many(5, 2)
	for line = 0, budLines - 1 do
		local phase = r:NextNumber(0, math.pi * 2)
		local lat = -0.2 + (line / budLines) * 1.1
		local pts = {}
		for i = 0, 7 do
			local t = i / 7
			local a = phase + t * 3.0
			local e = lat + math.sin(t * 8 + phase) * 0.22
			local ce = math.cos(e)
			pts[i + 1] = bud + Vector3.new(math.cos(a) * ce * 9.4, math.sin(e) * 7.8, math.sin(a) * ce * 9.0)
		end
		tube(m, pts, 2.4, 1.8, A, RIDGE_L, SLATE)
		tube(m, pts, 1.1, 0.9, GROOVE, GROOVE, SLATE)
	end
	-- the encrusting skirt where the head has spread over the rock
	ringOf(m, Vector3.new(0, 7.4, 0), 22, 16, 5.4, { B, CRUST, GROOVE }, 4313, SLATE, 0.9, 0.36)
	motes(m, Vector3.new(0, 30, 0), 24, 16, 12, 1.0, { C(236, 196, 200), C(214, 176, 186) }, 4314, SLATE)
	bubbles(m, 17, 34, 54, 6, 4312)
end

function Ocean.plants.SeaAnemone(m)
	local COL, COL_D = C(186, 48, 122), C(140, 24, 92)
	local TENT, TENT_T, TENT_B = C(236, 132, 176), C(150, 232, 226), C(196, 74, 140)
	local FOOT, FOLD = C(224, 152, 190), C(150, 34, 92)
	floor2(m, 15, ROCK_D, ROCK, 4410)
	-- the pedal disc: the flat sucker an anemone grips the rock with
	part(m, BALL, Vector3.new(26, 4.4, 25), CFrame.new(0, 5.2, 0), FOOT, FABRIC)
	ringOf(m, Vector3.new(0, 5.6, 0), 12.4, 14, 3.0, { FOOT, COL_D }, 4413, FABRIC, 0.5, 0.44)
	-- the column: a smooth muscular stalk, widest at the foot
	for i = 0, 6 do
		local t = i / 6
		local w = 20 - t * 6
		part(m, BALL, Vector3.new(w, 7, w), CFrame.new(0, 5 + t * 20, 0), (i % 2 == 0) and COL or COL_D, FABRIC)
	end
	-- the longitudinal muscle grooves running the height of the column.
	-- Evenly spaced they read as the staves of a barrel, so angle, width and
	-- how far up each one runs all wander.
	local r = Random.new(4411)
	local grooves = many(10, 4)
	for g = 1, grooves do
		local a = (g / grooves) * math.pi * 2 + r:NextNumber(-0.16, 0.16)
		local top = r:NextNumber(21, 25.4)
		vein(m, Vector3.new(math.cos(a) * 9.6, r:NextNumber(6.0, 7.4), math.sin(a) * 9.6),
			Vector3.new(math.cos(a) * 7.4, top, math.sin(a) * 7.4), r:NextNumber(1.3, 2.0), COL_D, FABRIC)
	end
	-- the verrucae: sticky bumps that ring an anemone's column
	for v = 1, many(34, 10) do
		local a, y = r:NextNumber(0, math.pi * 2), r:NextNumber(6, 24)
		local d = (20 - (y - 5) / 20 * 6) * 0.5
		part(m, BALL, Vector3.new(3.4, 2.6, 3.4), CFrame.new(math.cos(a) * d, y, math.sin(a) * d), TENT_B, FABRIC)
		if v % 2 == 0 then
			-- the grit each sticky bump has picked up
			part(m, BALL, Vector3.new(1.7, 1.3, 1.7),
				CFrame.new(math.cos(a) * (d + 0.9), y + 0.4, math.sin(a) * (d + 0.9)), TENT, FABRIC)
		end
	end
	part(m, BALL, Vector3.new(26, 9, 26), CFrame.new(0, 27, 0), COL, FABRIC)
	part(m, BALL, Vector3.new(11, 5, 11), CFrame.new(0, 29, 0), C(96, 16, 62), FABRIC)
	-- the radial folds feeding into the mouth
	local folds = many(8, 4)
	for f = 1, folds do
		local a = (f / folds) * math.pi * 2
		vein(m, Vector3.new(math.cos(a) * 3.4, 30.6, math.sin(a) * 3.4),
			Vector3.new(math.cos(a) * 11, 29.6, math.sin(a) * 11), 1.5, FOLD, FABRIC)
	end
	-- tentacles in rings, longest at the rim, tipped a different colour
	for rg = 0, 3 do
		local n = many(20 - rg * 3, 6)
		local rad = 12.4 - rg * 2.4
		local len = 22 - rg * 3.2
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + rg * 0.3
			-- no two the same length: an even ring reads as a machined part
			local wob = 0.92 + (k % 3) * 0.09
			local base = Vector3.new(math.cos(a) * rad, 28 + rg * 0.9, math.sin(a) * rad)
			local pts = {}
			for i = 0, 4 do
				local t = i / 4
				pts[i + 1] = base + Vector3.new(math.cos(a) * t * len * wob * 0.62,
					t * len * 0.72 - t * t * len * 0.24, math.sin(a) * t * len * wob * 0.62)
			end
			tube(m, pts, 2.8, 1.2, (k % 2 == 0) and TENT or TENT_B, TENT, FABRIC)
			-- Fabric, not neon: glow belongs to slot 8, and 62 neon tips read as
			-- one white wall rather than as mint-tipped tentacles.
			part(m, BALL, Vector3.new(2.4, 3.4, 2.4), CFrame.new(pts[5]), TENT_T, FABRIC)
			if k % 2 == 0 then
				-- the stinging batteries banded along a tentacle
				for bd = 1, many(2, 1) do
					part(m, BALL, Vector3.new(1.6, 1.6, 1.6), CFrame.new(pts[2 + bd]), TENT_T, FABRIC)
				end
			end
		end
	end
	-- a clone budding off beside the parent: anemones split, and the small one
	-- is the cheapest way to show a stage rather than a specimen
	local bud = Vector3.new(15, 6.6, 11)
	part(m, BALL, Vector3.new(11, 9, 11), CFrame.new(bud), COL_D, FABRIC)
	part(m, BALL, Vector3.new(9, 4, 9), CFrame.new(bud + Vector3.new(0, 4.4, 0)), COL, FABRIC)
	local budTents = many(11, 5)
	for k = 1, budTents do
		local a = (k / budTents) * math.pi * 2
		local base = bud + Vector3.new(math.cos(a) * 3.8, 5.4, math.sin(a) * 3.8)
		tube(m, { base, base + Vector3.new(math.cos(a) * 4.6, 5.6, math.sin(a) * 4.6) }, 1.3, 0.7, TENT, TENT_B, FABRIC)
	end
	motes(m, Vector3.new(0, 36, 0), 18, 12, 12, 1.0, { C(244, 176, 208), C(196, 226, 224) }, 4414, FABRIC)
	bubbles(m, 16, 34, 52, 6, 4412)
end

function Ocean.plants.BubbleWeed(m)
	local A, B = C(96, 172, 146), C(64, 132, 116)
	local SKIN, SKIN_L, NECK = C(168, 232, 232), C(214, 246, 250), C(56, 116, 106)
	local BACK = C(126, 196, 168)
	floor2(m, 15, ROCK, SANDC, 4510)
	local r = Random.new(4511)
	for k = 1, 4 do
		local a = (k / 4) * math.pi * 2 + 0.4
		local x, z = math.cos(a) * r:NextNumber(3, 9), math.sin(a) * r:NextNumber(3, 9)
		local h = r:NextNumber(30, 48)
		local pts = {}
		for i = 0, 7 do
			local t = i / 7
			pts[i + 1] = Vector3.new(x + math.sin(t * 3 + k) * 7, 4 + t * h, z + math.cos(t * 2 + k) * 5)
		end
		tube(m, pts, 2.6, 1.4, B, A, GRASS)
		-- the bladders: translucent, each with a lighter cap where light passes
		local pods = many(4, 2)
		for w = 1, pods do
			local i = 2 + math.floor((w - 0.5) / pods * 7)
			local at = pts[i]
			local d = r:NextNumber(8, 13)
			local bl = part(m, BALL, Vector3.new(d, d * 1.1, d), CFrame.new(at), SKIN, GLASS)
			bl.Transparency, bl.Reflectance = 0.42, 0.22
			local cap = part(m, BALL, Vector3.new(d * 0.6, d * 0.5, d * 0.6), CFrame.new(at + Vector3.new(0, d * 0.28, 0)), SKIN_L, GLASS)
			cap.Transparency = 0.3
			-- the pinched neck it hangs off the stem by
			part(m, BALL, Vector3.new(d * 0.36, d * 0.32, d * 0.36), CFrame.new(at - Vector3.new(0, d * 0.5, 0)), NECK, GRASS)
			-- ribs over the skin: a bare glass ball reads as a marble
			local ribs = many(4, 2)
			for v = 1, ribs do
				local va = (v / ribs) * math.pi * 2
				vein(m, at + Vector3.new(math.cos(va) * d * 0.42, -d * 0.32, math.sin(va) * d * 0.42),
					at + Vector3.new(math.cos(va) * d * 0.28, d * 0.44, math.sin(va) * d * 0.28), d * 0.09, SKIN_L, GLASS)
			end
			for s = -1, 1, 2 do
				local pts2 = arc(at, k + i * 0.8 + (s + 1) * 1.57, 11, 3, 7, 3, 0)
				-- the stalk the leaflet hangs off: it used to start in mid-water
				tube(m, pts2, 1.2, 0.5, B, A, GRASS)
				blade(m, pts2, 5.4, 26, A, B, nil, GRASS)
				vein(m, pts2[1], pts2[3], 0.8, BACK, GRASS)
			end
		end
		-- young bladders still budding at the foot of the stem
		for j = 1, many(4, 2) do
			local ja, jd = r:NextNumber(0, math.pi * 2), r:NextNumber(2.4, 4.2)
			local bb = part(m, BALL, Vector3.new(jd, jd * 1.1, jd),
				CFrame.new(x + math.cos(ja) * 4.6, 6 + j * 1.6, z + math.sin(ja) * 4.6), SKIN, GLASS)
			bb.Transparency, bb.Reflectance = 0.46, 0.2
		end
	end
	motes(m, Vector3.new(0, 30, 0), 18, 22, 14, 1.0, { C(198, 240, 236), C(160, 214, 196) }, 4513, GRASS)
	bubbles(m, 16, 16, 56, 13, 4512)
end

function Ocean.plants.SeaFan(m)
	local A, B, TIP = C(226, 108, 72), C(184, 68, 46), C(248, 186, 150)
	local POLYP = C(252, 216, 188)
	floor2(m, 15, ROCK_D, ROCK, 4610)
	-- a gorgonian is a flat lattice: it branches in one plane and fuses again
	local nodes, tier = {}, {}
	local function branch(from, dir, len, dia, depth, seed)
		if depth > 5 or len < 2.5 then return end
		local to = from + dir * len
		tube(m, { from, to }, dia, dia * 0.8, (depth % 2 == 0) and A or B, TIP, FABRIC)
		nodes[#nodes + 1] = to
		tier[depth] = tier[depth] or {}
		table.insert(tier[depth], to)
		if depth == 5 then
			part(m, BALL, Vector3.new(dia * 1.6, dia * 2.2, dia * 1.6), CFrame.new(to), TIP, FABRIC)
			return
		end
		local r = Random.new(seed)
		for _, turn in ipairs({ -0.44, 0.44 }) do
			local nd = Vector3.new(dir.X * math.cos(turn) - dir.Y * math.sin(turn),
				dir.X * math.sin(turn) + dir.Y * math.cos(turn), dir.Z * 0.35).Unit
			branch(to, nd, len * r:NextNumber(0.66, 0.78), dia * 0.76, depth + 1, seed + depth * 7 + 3)
		end
	end
	part(m, BALL, Vector3.new(13, 7, 11), CFrame.new(0, 5, 0), B, SLATE)
	ringOf(m, Vector3.new(0, 5.4, 0), 7.4, 10, 3.4, { B, ROCK, C(214, 120, 96) }, 4614, SLATE, 0.8, 0.5)
	branch(Vector3.new(0, 6, 0), Vector3.new(0.04, 1, 0).Unit, 17, 4.4, 0, 4611)
	-- a second, younger fan off the same holdfast, leaning the other way
	part(m, BALL, Vector3.new(8, 5, 7), CFrame.new(-9, 5, 2), B, SLATE)
	branch(Vector3.new(-9, 6, 2), Vector3.new(-0.34, 1, 0.1).Unit, 11, 2.8, 2, 4615)
	-- the struts a gorgonian fuses between neighbouring branches. That mesh is
	-- the whole difference between a sea fan and a bush.
	local struts = {}
	for depth = 2, 4 do
		local row = tier[depth]
		if row then
			for i = 1, #row - 1 do
				if (row[i] - row[i + 1]).Magnitude < 13 then
					struts[#struts + 1] = { row[i], row[i + 1] }
				end
			end
		end
	end
	if #struts > 0 then
		local keep = many(#struts, 4)
		for i = 1, keep do
			local p = struts[1 + math.floor((i - 1) * #struts / keep)]
			tube(m, { p[1], p[2] }, 1.1, 1.1, B, A, FABRIC)
		end
	end
	-- polyps studded along every branch, the detail that says living coral
	local r = Random.new(4612)
	for _, n in ipairs(nodes) do
		for _ = 1, many(3, 1) do
			part(m, BALL, Vector3.new(2.0, 2.0, 2.0),
				CFrame.new(n + Vector3.new(r:NextNumber(-2, 2), r:NextNumber(-4, 4), r:NextNumber(-1.4, 1.4))), TIP, FABRIC)
		end
	end
	-- and a handful with their crown of tentacles out, so not every polyp is shut
	for i = 1, many(14, 4) do
		local n = nodes[((i * 5) % #nodes) + 1]
		ringOf(m, n + Vector3.new(0, 2.4, 0), 1.9, 6, 1.1, { POLYP, TIP }, 4616 + i, FABRIC, 0.7, 0.7)
	end
	motes(m, Vector3.new(0, 34, 0), 18, 20, 12, 1.0, { C(250, 200, 168), C(226, 168, 140) }, 4617, FABRIC)
	bubbles(m, 15, 26, 54, 7, 4613)
end

function Ocean.plants.GiantClam(m)
	local SHELL, SHELL_D, RIB = C(214, 208, 226), C(160, 156, 182), C(240, 238, 250)
	local MANTLE, MANTLE_L, MANTLE_D = C(64, 156, 176), C(126, 226, 230), C(28, 96, 128)
	local CRUST, EYE = C(146, 166, 148), C(16, 58, 84)
	floor2(m, 16, ROCK_D, SANDC, 4710)
	-- Anything meant to be seen on a valve has to RIDE ITS OUTER SURFACE. The
	-- valve is an ellipsoid of radii (18, 6.5, 15) about (0, side*6.4, 9) in
	-- the hinge frame; a rib written flat at the shell's own centre height
	-- sinks a good six studs inside that dome and never shows, which is how
	-- this biome's whole signature — the fluted tridacna — stayed invisible.
	local function onValve(side, dx, dz, lift)
		local q = math.clamp(1 - (dx / 18) ^ 2 - (dz / 15) ^ 2, 0, 1)
		return CFrame.new(dx, side * (6.4 + 6.5 * math.sqrt(q) + (lift or 0)), 9 + dz)
	end
	-- two ribbed halves gaping open, mantle showing between them
	for _, side in ipairs({ -1, 1 }) do
		local hinge = CFrame.new(0, 8, -9) * CFrame.Angles(math.rad(side * 24), 0, 0)
		part(m, BALL, Vector3.new(36, 13, 30), hinge * CFrame.new(0, side * 6.4, 9), SHELL_D, SLATE)
		part(m, BALL, Vector3.new(30, 9, 25), hinge * CFrame.new(0, side * 7.4, 9), SHELL, SLATE)
		-- radial ribs fanning from the hinge, and the scalloped rim they end in
		local ribs = many(11, 7)
		for ri = 1, ribs do
			local k = (ribs > 1) and (-5 + (ri - 1) * 10 / (ribs - 1)) or 0
			local a = k * 0.19
			local dir = Vector3.new(math.sin(a), 0, math.cos(a))
			for seg = 1, 4 do
				local t = seg / 4
				part(m, BALL, Vector3.new(5.0 - t, 3.8, 8.4),
					hinge * onValve(side, dir.X * 15 * t, dir.Z * 13 * t - 4, 0.6) * CFrame.Angles(0, -a, 0),
					(ri % 2 == 0) and RIB or SHELL, SLATE)
			end
			part(m, BALL, Vector3.new(6.4, 4.4, 5.4),
				hinge * CFrame.new(dir.X * 16, side * 5.4, 9 + dir.Z * 14) * CFrame.Angles(0, -a, 0), SHELL_D, SLATE)
		end
		-- growth bands: a tridacna's age reads as ridges parallel to the rim,
		-- crossing the flutes rather than running with them
		local bands = many(4, 2)
		for bd = 1, bands do
			local t = 0.34 + bd * 0.15
			local across = many(9, 5)
			for ri = 1, across do
				local a = ((across > 1) and (-5.5 + (ri - 1) * 11 / (across - 1)) or 0) * 0.19
				local dir = Vector3.new(math.sin(a), 0, math.cos(a))
				part(m, BALL, Vector3.new(3.6, 1.8, 2.8),
					hinge * onValve(side, dir.X * 15 * t, dir.Z * 13 * t - 4, 1.9) * CFrame.Angles(0, -a, 0),
					RIB, SLATE)
			end
		end
		-- algae and barnacles crusting the outside of an old valve
		local r2 = Random.new(4713 + side)
		for _ = 1, many(7, 3) do
			local a = r2:NextNumber(-1.0, 1.0)
			local dir = Vector3.new(math.sin(a), 0, math.cos(a))
			local t = r2:NextNumber(0.35, 0.95)
			local s = r2:NextNumber(2.4, 4.6)
			part(m, BALL, Vector3.new(s, s * 0.5, s * 0.8),
				hinge * onValve(side, dir.X * 15 * t, dir.Z * 13 * t - 4, 2.4) * CFrame.Angles(0, -a, 0),
				(r2:NextNumber() > 0.5) and CRUST or ALGAE_L, SLATE)
		end
	end
	-- the iridescent mantle, folded the way a tridacna's actually is
	part(m, BALL, Vector3.new(28, 8, 22), CFrame.new(0, 9, 1), MANTLE_D, FABRIC)
	local r = Random.new(4711)
	local rows, cols = many(5, 2), many(11, 5)
	for row = 0, rows - 1 do
		for c = 1, cols do
			local k = (cols > 1) and (-4 + (c - 1) * 8 / (cols - 1)) or 0
			local d = r:NextNumber(3.4, 6.4)
			local at = CFrame.new(k * 3.0 + r:NextNumber(-1, 1), 11 + row * 0.9, -4 + row * 3.4)
				* CFrame.Angles(0, r:NextNumber(0, 3), 0)
			part(m, BALL, Vector3.new(d, d * 0.7, d * 1.2), at, ((row + c) % 3 == 0) and MANTLE_L or MANTLE, FABRIC)
			-- the pale flecks scattered over a live mantle
			if (row + c) % 3 == 1 then
				part(m, BALL, Vector3.new(d * 0.4, d * 0.3, d * 0.5), at * CFrame.new(0, d * 0.34, 0), MANTLE_L, FABRIC)
			end
		end
	end
	-- the folds combed across the mantle, and the light-sensing eye spots on them
	local folds = many(9, 4)
	for f = 1, folds do
		local x = -11 + (f - 1) * 22 / math.max(1, folds - 1)
		vein(m, Vector3.new(x, 12.6, -5), Vector3.new(x * 0.7, 12.2, 9), 1.4, MANTLE_D, FABRIC)
	end
	for e = 1, many(10, 4) do
		local a = (e / 10) * math.pi * 2
		part(m, BALL, Vector3.new(1.1, 0.8, 1.1),
			CFrame.new(math.cos(a) * 11, 12.8, 1 + math.sin(a) * 7.4), EYE, FABRIC)
	end
	-- the two siphons: one draws water in, the other blows it back out
	part(m, BALL, Vector3.new(6.4, 4.4, 6.4), CFrame.new(-6, 13, 6), MANTLE_D, FABRIC)
	part(m, BALL, Vector3.new(4.4, 3.4, 4.4), CFrame.new(6.4, 13.4, 6.4), MANTLE_D, FABRIC)
	-- and the pearl it is guarding
	local pearl = part(m, BALL, Vector3.new(9, 9, 9), CFrame.new(0, 14, 1), C(250, 248, 252), FABRIC)
	pearl.Reflectance = 0.5
	for p = 1, many(2, 1) do
		local small = part(m, BALL, Vector3.new(3.4, 3.4, 3.4), CFrame.new(-5.4 + p * 10.4, 12.4, -1.4), C(244, 242, 250), FABRIC)
		small.Reflectance = 0.44
	end
	motes(m, Vector3.new(0, 22, 2), 18, 12, 12, 1.0, { C(190, 232, 236), C(226, 224, 240) }, 4714, FABRIC)
	bubbles(m, 16, 18, 40, 8, 4712)
end

function Ocean.plants.AbyssBloom(m)
	-- rarest of the ocean: the only one that lights the sea floor
	local STALKC, STALK_D = C(38, 52, 78), C(24, 34, 56)
	local BELL, BELL_D = C(56, 86, 132), C(32, 54, 92)
	local LIGHT, LIGHT_W = C(120, 226, 250), C(206, 246, 255)
	floor2(m, 18, ROCK_D, C(44, 52, 70), 4810)
	-- a collar of grit dragged into a ring by the stalk
	ringOf(m, Vector3.new(0, 5.6, 0), 9.4, 12, 2.8, { STALKC, BELL_D, BELL }, 4812, FABRIC, 0.9, 0.55)

	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 1.4) * 6, 4 + t * 44, math.cos(t * 1.1) * 4)
	end
	tube(m, spine, 9.4, 5.4, STALKC, STALK_D, FABRIC)
	-- light bleeding through the seams of the stalk
	local seams = many(8, 4)
	for s = 1, seams do
		local i = 2 + math.floor((s - 0.5) / seams * 8)
		local d = 9.4 + (5.4 - 9.4) * ((i - 1) / 8)
		local seam = part(m, BALL, Vector3.new(d + 1.4, 1.6, d + 1.4), CFrame.new(spine[i]), LIGHT, NEON)
		seam.Transparency = 0.42
	end
	-- and the knots of dead tissue between them, so the stalk is not a smooth pipe
	local knots = many(6, 3)
	for kn = 1, knots do
		local i = 2 + math.floor((kn - 0.5) / knots * 7)
		local d = 9.4 + (5.4 - 9.4) * ((i - 1) / 8)
		part(m, BALL, Vector3.new(d + 2.6, 3.2, d + 2.6), CFrame.new(spine[i] + Vector3.new(0, 1.6, 0)), STALK_D, FABRIC)
	end
	local crown = spine[9]

	-- the bell: a smooth dome, lit from underneath
	part(m, BALL, Vector3.new(38, 24, 38), CFrame.new(crown + Vector3.new(0, 6, 0)), BELL, FABRIC)
	part(m, BALL, Vector3.new(28, 16, 28), CFrame.new(crown + Vector3.new(0, 11, 0)), BELL_D, FABRIC)
	part(m, BALL, Vector3.new(19, 9, 19), CFrame.new(crown + Vector3.new(0, 15.4, 0)), BELL, FABRIC)
	local under = part(m, BALL, Vector3.new(32, 9, 32), CFrame.new(crown + Vector3.new(0, 1.4, 0)), LIGHT, NEON)
	under.Transparency = 0.3
	glow(under, LIGHT_W, 44, 2.8)
	-- The radial canals of the bell. They have to RIDE ITS SURFACE: a straight
	-- rib strung from apex to rim is a chord, and a chord under a dome this
	-- deep sinks a good two studs inside it and shows nothing.
	local ribs = many(10, 4)
	for v = 1, ribs do
		local a = (v / ribs) * math.pi * 2
		local pts = {}
		for i = 0, 3 do
			local rr = 3.4 + (i / 3) * 14.6
			pts[i + 1] = crown + Vector3.new(math.cos(a) * rr,
				6.8 + 12.4 * math.sqrt(math.max(0, 1 - (rr / 19) ^ 2)), math.sin(a) * rr)
		end
		tube(m, pts, 2.4, 1.4, BELL_D, BELL, FABRIC)
	end
	local spokes = many(20, 8)
	for k = 0, spokes - 1 do
		local a = (k / spokes) * math.pi * 2
		part(m, BALL, Vector3.new(3.4, 1.6, 13),
			CFrame.lookAt(crown + Vector3.new(math.cos(a) * 12, 0.6, math.sin(a) * 12),
				crown + Vector3.new(math.cos(a) * 20, -1.4, math.sin(a) * 20)), LIGHT_W, NEON)
	end
	-- a fringe of lit beads along the rim itself
	ringOf(m, crown + Vector3.new(0, 1.4, 0), 18.4, 16, 2.2, { LIGHT_W, LIGHT }, 4813, NEON, 0.9, 0.9)
	-- lanterns hanging off the rim on long threads
	local lamps = many(9, 4)
	for k = 0, lamps - 1 do
		local a = (k / lamps) * math.pi * 2 + 0.3
		local from = crown + Vector3.new(math.cos(a) * 17, 0, math.sin(a) * 17)
		local drop = 16 + (k % 3) * 9
		local pts = { from }
		for i = 1, 4 do
			local t = i / 4
			pts[i + 1] = from + Vector3.new(math.cos(a) * t * 5, -drop * t, math.sin(a) * t * 5)
		end
		tube(m, pts, 1.4, 0.9, STALK_D, STALKC, FABRIC)
		-- beads strung down the thread, brightening towards the lantern
		for bd = 1, many(3, 1) do
			part(m, BALL, Vector3.new(1.6, 1.6, 1.6), CFrame.new(pts[1 + bd]), BELL, FABRIC)
		end
		local lamp = part(m, BALL, Vector3.new(7.4, 9.4, 7.4), CFrame.new(pts[5]), LIGHT, NEON)
		lamp.Transparency = 0.24
		part(m, BALL, Vector3.new(9.4, 5.4, 9.4), CFrame.new(pts[5] + Vector3.new(0, 4.4, 0)), BELL_D, FABRIC)
	end
	-- and the tentacles trailing under the bell
	local trails = many(12, 5)
	for k = 0, trails - 1 do
		local a = (k / trails) * math.pi * 2 + 0.15
		local from = crown + Vector3.new(math.cos(a) * 9, -1.4, math.sin(a) * 9)
		local pts = { from }
		for i = 1, 5 do
			local t = i / 5
			pts[i + 1] = from + Vector3.new(math.cos(a + t * 1.4) * t * 11, -t * 30, math.sin(a + t * 1.4) * t * 11)
		end
		tube(m, pts, 2.2, 0.8, BELL, LIGHT, FABRIC)
		for bd = 1, many(3, 1) do
			part(m, BALL, Vector3.new(1.5, 1.5, 1.5), CFrame.new(pts[2 + bd]), LIGHT, FABRIC)
		end
	end
	-- plankton caught in the light. Neon is deliberate here and only here:
	-- this is the slot the whole biome's glow budget is spent on.
	motes(m, crown + Vector3.new(0, -12, 0), 26, 26, 16, 1.0, { LIGHT_W, LIGHT }, 4814, NEON)
	bubbles(m, 20, 20, 74, 16, 4811)
end

return Ocean
