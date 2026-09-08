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
end

function Ocean.seeds.SeagrassSeed(m)
	local A, B = C(110, 158, 96), C(74, 118, 66)
	part(m, BALL, Vector3.new(6, 16, 6), CFrame.new(0, 8.4, 0), B, FABRIC)
	husk(m, 8.4, 7.4, 2.8, 2.8, 8, 1.9, function(t, lit)
		if math.abs(t) > 0.72 then return C(196, 214, 160) end
		return (lit > 0.3) and A or B
	end, 4201)
	for k = 0, 2 do
		part(m, BLOCK, Vector3.new(0.9, 5.4, 0.9), CFrame.new(math.cos(k * 2.1) * 1.8, 18, math.sin(k * 2.1) * 1.8)
			* CFrame.Angles(math.rad(12), k * 2.1, 0), A, GRASS)
	end
end

function Ocean.seeds.CoralSeed(m)
	local A, B, TIP = C(232, 140, 148), C(186, 92, 104), C(250, 206, 206)
	part(m, BALL, Vector3.new(11, 11, 11), CFrame.new(0, 6, 0), B, SLATE)
	husk(m, 6, 5.0, 5.0, 5.0, 6, 2.5, function(_, lit) return (lit > 0.3) and A or B end, 4301, SLATE)
	-- coral polyps budding off the surface
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		part(m, BALL, Vector3.new(3.0, 3.4, 3.0), CFrame.new(math.cos(a) * 4.4, 10.4, math.sin(a) * 4.4), TIP, SLATE)
	end
end

function Ocean.seeds.AnemoneSeed(m)
	local A, B, TENT = C(216, 116, 176), C(164, 68, 128), C(246, 186, 216)
	part(m, BALL, Vector3.new(11, 10, 11), CFrame.new(0, 5.4, 0), B, FABRIC)
	husk(m, 5.4, 4.4, 5.0, 5.0, 5, 2.5, function(_, lit) return (lit > 0.3) and A or B end, 4401)
	-- a fringe of tentacles already showing
	for k = 0, 8 do
		local a = (k / 9) * math.pi * 2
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
	for i = 1, 9 do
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
	for k = -2, 2 do
		part(m, BLOCK, Vector3.new(0.9, 11, 0.9), CFrame.new(k * 2.4, 7.4, 2.4) * CFrame.Angles(0, 0, math.rad(k * 8)), MESH, SLATE)
	end
	for k = -1, 1 do
		part(m, BLOCK, Vector3.new(11, 0.9, 0.9), CFrame.new(0, 7.4 + k * 3.4, 2.4), MESH, SLATE)
	end
end

function Ocean.seeds.ClamSeed(m)
	local SHELL, SHELL_D, RIM = C(212, 208, 226), C(160, 158, 184), C(140, 196, 208)
	-- two ribbed halves with a sliver of pearl between them
	for _, side in ipairs({ -1, 1 }) do
		part(m, BALL, Vector3.new(12, 8, 11), CFrame.new(0, 7 + side * 2.6, 0) * CFrame.Angles(0, 0, math.rad(side * 10)), SHELL_D, SLATE)
		for k = -3, 3 do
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
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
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

-- Sea floor: sand with rounded stones pressed into it.
local function floor2(m, rx, tone, tone2, seed)
	mound(m, rx, tone, tone2, SLATE)
	local r = Random.new(seed)
	for _ = 1, 9 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.35, rx * 0.92)
		local s = r:NextNumber(3, 7)
		part(m, BALL, Vector3.new(s, s * 0.6, s * 0.85),
			CFrame.new(math.cos(a) * d, rx * 0.34, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			(r:NextNumber() > 0.5) and ROCK or ROCK_D, SLATE)
	end
end

-- Bubbles drifting off a plant, which is what tells the eye this is underwater.
local function bubbles(m, rx, y0, y1, count, seed)
	local r = Random.new(seed)
	for i = 1, count do
		local d = r:NextNumber(1.6, 4.4)
		local b = part(m, BALL, Vector3.new(d, d, d),
			CFrame.new(r:NextNumber(-rx, rx), r:NextNumber(y0, y1), r:NextNumber(-rx, rx)), C(214, 240, 250), GLASS)
		b.Transparency, b.Reflectance = 0.62, 0.2
	end
end

function Ocean.plants.KelpFrond(m)
	local A, B, L = C(88, 112, 58), C(62, 84, 42), C(140, 168, 88)
	local POD = C(178, 198, 118)
	floor2(m, 15, ROCK, ROCK_D, 4110)
	local r = Random.new(4111)
	for k = 1, 4 do
		local a = (k / 4) * math.pi * 2 + 0.3
		local x, z = math.cos(a) * r:NextNumber(3, 9), math.sin(a) * r:NextNumber(3, 9)
		local h = r:NextNumber(46, 64)
		-- the holdfast: a knot of roots gripping the rock
		for hf = 0, 4 do
			local ha = (hf / 5) * math.pi * 2
			tube(m, { Vector3.new(x, 5, z), Vector3.new(x + math.cos(ha) * 6, 2.4, z + math.sin(ha) * 6) }, 2.2, 1.2, B, A, GRASS)
		end
		local pts = {}
		for i = 0, 9 do
			local t = i / 9
			pts[i + 1] = Vector3.new(x + math.sin(t * 3.4 + k) * 9, 4 + t * h, z + math.cos(t * 2.6 + k) * 6)
		end
		tube(m, pts, 3.0, 1.6, A, B, GRASS)
		for i = 3, 10, 2 do
			local t = (i - 1) / 9
			local at = pts[i]
			-- gas bladder at the base of every blade, the way kelp floats
			local pod = part(m, BALL, Vector3.new(4.4, 5.4, 4.4), CFrame.new(at + Vector3.new(0, 1.4, 0)), POD, FABRIC)
			pod.Transparency = 0.15
			for s = -1, 1, 2 do
				local by = k + i * 0.7 + (s + 1) * 1.57
				local pts2 = arc(at, by, 22, 5, 15, 3, s * 0.5)
				tube(m, pts2, 1.4, 0.6, B, A, GRASS)
				blade(m, pts2, 10 * (0.5 + t * 0.6), 30, (i % 2 == 0) and A or L, B, nil, GRASS)
			end
		end
	end
	bubbles(m, 16, 20, 66, 12, 4112)
end

function Ocean.plants.SeagrassBed(m)
	local A, B, L = C(104, 154, 92), C(72, 118, 64), C(150, 194, 118)
	local SHELL = C(238, 228, 210)
	floor2(m, 16, SANDC, C(206, 192, 158), 4210)
	local r = Random.new(4211)
	-- clumps rather than an even scatter: seagrass grows in tufts
	for cl = 1, 7 do
		local ca, cd = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 11)
		local cx, cz = math.cos(ca) * cd, math.sin(ca) * cd
		for _ = 1, 7 do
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
		end
	end
	-- a couple of shells half buried in the sand
	for k = 0, 2 do
		local a = k * 2.1 + 0.4
		local at = Vector3.new(math.cos(a) * 13, 5, math.sin(a) * 13)
		part(m, BALL, Vector3.new(9.4, 3.4, 8.4), CFrame.new(at) * CFrame.Angles(0, -a, math.rad(14)), SHELL, SLATE)
		for rib = -3, 3 do
			part(m, BALL, Vector3.new(1.6, 2.6, 7.4),
				CFrame.new(at) * CFrame.Angles(0, -a, math.rad(14)) * CFrame.new(rib * 1.3, 0.6, 0), C(214, 202, 182), SLATE)
		end
	end
	bubbles(m, 15, 12, 40, 8, 4212)
end

function Ocean.plants.BrainCoral(m)
	-- the whole model is one idea: a dome wearing meandering ridges. Get the
	-- meander right and nothing else matters.
	local A, B, GROOVE = C(226, 146, 158), C(190, 104, 124), C(140, 62, 88)
	floor2(m, 16, ROCK, ROCK_D, 4310)
	part(m, BALL, Vector3.new(42, 34, 40), CFrame.new(0, 18, 0), B, SLATE)
	part(m, BALL, Vector3.new(34, 26, 33), CFrame.new(0, 22, 0), A, SLATE)
	local r = Random.new(4311)
	for line = 0, 8 do
		local phase = r:NextNumber(0, math.pi * 2)
		local lat = -0.25 + (line / 8) * 1.25
		local pts = {}
		for i = 0, 11 do
			local t = i / 11
			local a = phase + t * 3.1
			local e = lat + math.sin(t * 9 + phase) * 0.2
			local ce = math.cos(e)
			pts[i + 1] = Vector3.new(math.cos(a) * ce * 21, 18 + math.sin(e) * 17, math.sin(a) * ce * 20)
		end
		tube(m, pts, 4.4, 3.4, A, C(238, 172, 180), SLATE)
		tube(m, pts, 2.0, 1.6, GROOVE, GROOVE, SLATE)
	end
	bubbles(m, 17, 34, 54, 6, 4312)
end

function Ocean.plants.SeaAnemone(m)
	local COL, COL_D = C(186, 48, 122), C(140, 24, 92)
	local TENT, TENT_T, TENT_B = C(236, 132, 176), C(150, 232, 226), C(196, 74, 140)
	floor2(m, 15, ROCK_D, ROCK, 4410)
	-- the column: a smooth muscular stalk, widest at the foot
	for i = 0, 6 do
		local t = i / 6
		local w = 20 - t * 6
		part(m, BALL, Vector3.new(w, 7, w), CFrame.new(0, 5 + t * 20, 0), (i % 2 == 0) and COL or COL_D, FABRIC)
	end
	-- the verrucae: sticky bumps that ring an anemone's column
	local r = Random.new(4411)
	for _ = 1, 26 do
		local a, y = r:NextNumber(0, math.pi * 2), r:NextNumber(6, 24)
		local d = (20 - (y - 5) / 20 * 6) * 0.5
		part(m, BALL, Vector3.new(3.4, 2.6, 3.4), CFrame.new(math.cos(a) * d, y, math.sin(a) * d), TENT_B, FABRIC)
	end
	part(m, BALL, Vector3.new(26, 9, 26), CFrame.new(0, 27, 0), COL, FABRIC)
	part(m, BALL, Vector3.new(11, 5, 11), CFrame.new(0, 29, 0), C(96, 16, 62), FABRIC)
	-- tentacles in rings, longest at the rim, tipped a different colour
	for ring = 0, 2 do
		local n = 18 - ring * 3
		local rad = 12 - ring * 2.6
		local len = 21 - ring * 3.4
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + ring * 0.3
			local base = Vector3.new(math.cos(a) * rad, 28 + ring * 0.9, math.sin(a) * rad)
			local pts = {}
			for i = 0, 4 do
				local t = i / 4
				pts[i + 1] = base + Vector3.new(math.cos(a) * t * len * 0.62, t * len * 0.72 - t * t * len * 0.24, math.sin(a) * t * len * 0.62)
			end
			tube(m, pts, 2.8, 1.2, (k % 2 == 0) and TENT or TENT_B, TENT, FABRIC)
			part(m, BALL, Vector3.new(2.4, 3.4, 2.4), CFrame.new(pts[5]), TENT_T, NEON)
		end
	end
	bubbles(m, 16, 34, 52, 6, 4412)
end

function Ocean.plants.BubbleWeed(m)
	local A, B = C(96, 172, 146), C(64, 132, 116)
	local SKIN, SKIN_L = C(168, 232, 232), C(214, 246, 250)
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
		for i = 2, 8, 2 do
			local at = pts[i]
			local d = r:NextNumber(8, 13)
			local bl = part(m, BALL, Vector3.new(d, d * 1.1, d), CFrame.new(at), SKIN, GLASS)
			bl.Transparency, bl.Reflectance = 0.42, 0.22
			local cap = part(m, BALL, Vector3.new(d * 0.6, d * 0.5, d * 0.6), CFrame.new(at + Vector3.new(0, d * 0.28, 0)), SKIN_L, GLASS)
			cap.Transparency = 0.3
			for s = -1, 1, 2 do
				local pts2 = arc(at, k + i * 0.8 + (s + 1) * 1.57, 11, 3, 7, 3, 0)
				blade(m, pts2, 5.4, 26, A, B, nil, GRASS)
			end
		end
	end
	bubbles(m, 16, 16, 56, 16, 4512)
end

function Ocean.plants.SeaFan(m)
	local A, B, TIP = C(226, 108, 72), C(184, 68, 46), C(248, 186, 150)
	floor2(m, 15, ROCK_D, ROCK, 4610)
	-- a gorgonian is a flat lattice: it branches in one plane and fuses again
	local nodes = {}
	local function branch(from, dir, len, dia, depth, seed)
		if depth > 5 or len < 2.5 then return end
		local to = from + dir * len
		tube(m, { from, to }, dia, dia * 0.8, (depth % 2 == 0) and A or B, TIP, FABRIC)
		nodes[#nodes + 1] = to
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
	branch(Vector3.new(0, 6, 0), Vector3.new(0.04, 1, 0).Unit, 17, 4.4, 0, 4611)
	-- polyps studded along every branch, the detail that says living coral
	local r = Random.new(4612)
	for _, n in ipairs(nodes) do
		for _ = 1, 2 do
			part(m, BALL, Vector3.new(2.0, 2.0, 2.0),
				CFrame.new(n + Vector3.new(r:NextNumber(-2, 2), r:NextNumber(-4, 4), r:NextNumber(-1.4, 1.4))), TIP, FABRIC)
		end
	end
	bubbles(m, 15, 26, 54, 7, 4613)
end

function Ocean.plants.GiantClam(m)
	local SHELL, SHELL_D, RIB = C(214, 208, 226), C(160, 156, 182), C(240, 238, 250)
	local MANTLE, MANTLE_L, MANTLE_D = C(64, 156, 176), C(126, 226, 230), C(28, 96, 128)
	floor2(m, 16, ROCK_D, SANDC, 4710)
	-- two ribbed halves gaping open, mantle showing between them
	for _, side in ipairs({ -1, 1 }) do
		local hinge = CFrame.new(0, 8, -9) * CFrame.Angles(math.rad(side * 24), 0, 0)
		part(m, BALL, Vector3.new(36, 13, 30), hinge * CFrame.new(0, side * 6.4, 9), SHELL_D, SLATE)
		part(m, BALL, Vector3.new(30, 9, 25), hinge * CFrame.new(0, side * 7.4, 9), SHELL, SLATE)
		-- radial ribs fanning from the hinge, and the scalloped rim they end in
		for k = -5, 5 do
			local a = k * 0.19
			local dir = Vector3.new(math.sin(a), 0, math.cos(a))
			for seg = 1, 4 do
				local t = seg / 4
				part(m, BALL, Vector3.new(4.4 - t, 3.4, 8.4),
					hinge * CFrame.new(dir.X * 15 * t, side * (6.4 + 1.6 * (1 - t)), 9 + dir.Z * 13 * t - 4)
						* CFrame.Angles(0, -a, 0),
					(k % 2 == 0) and RIB or SHELL, SLATE)
			end
			part(m, BALL, Vector3.new(6.4, 4.4, 5.4),
				hinge * CFrame.new(dir.X * 16, side * 5.4, 9 + dir.Z * 14) * CFrame.Angles(0, -a, 0), SHELL_D, SLATE)
		end
	end
	-- the iridescent mantle, folded the way a tridacna's actually is
	part(m, BALL, Vector3.new(28, 8, 22), CFrame.new(0, 9, 1), MANTLE_D, FABRIC)
	local r = Random.new(4711)
	for row = 0, 3 do
		for k = -4, 4 do
			local d = r:NextNumber(3.4, 6.4)
			part(m, BALL, Vector3.new(d, d * 0.7, d * 1.2),
				CFrame.new(k * 3.0 + r:NextNumber(-1, 1), 11 + row * 0.9, -4 + row * 3.4) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
				((row + k) % 3 == 0) and MANTLE_L or MANTLE, FABRIC)
		end
	end
	-- and the pearl it is guarding
	local pearl = part(m, BALL, Vector3.new(9, 9, 9), CFrame.new(0, 14, 1), C(250, 248, 252), FABRIC)
	pearl.Reflectance = 0.5
	bubbles(m, 16, 18, 40, 8, 4712)
end

function Ocean.plants.AbyssBloom(m)
	-- rarest of the ocean: the only one that lights the sea floor
	local STALKC, STALK_D = C(38, 52, 78), C(24, 34, 56)
	local BELL, BELL_D = C(56, 86, 132), C(32, 54, 92)
	local LIGHT, LIGHT_W = C(120, 226, 250), C(206, 246, 255)
	floor2(m, 18, ROCK_D, C(44, 52, 70), 4810)

	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 1.4) * 6, 4 + t * 44, math.cos(t * 1.1) * 4)
	end
	tube(m, spine, 9.4, 5.4, STALKC, STALK_D, FABRIC)
	-- light bleeding through the seams of the stalk
	for i = 2, 9 do
		local d = 9.4 + (5.4 - 9.4) * ((i - 1) / 8)
		local seam = part(m, BALL, Vector3.new(d + 1.4, 1.6, d + 1.4), CFrame.new(spine[i]), LIGHT, NEON)
		seam.Transparency = 0.42
	end
	local crown = spine[9]

	-- the bell: a smooth dome, lit from underneath
	part(m, BALL, Vector3.new(38, 24, 38), CFrame.new(crown + Vector3.new(0, 6, 0)), BELL, FABRIC)
	part(m, BALL, Vector3.new(28, 16, 28), CFrame.new(crown + Vector3.new(0, 11, 0)), BELL_D, FABRIC)
	local under = part(m, BALL, Vector3.new(32, 9, 32), CFrame.new(crown + Vector3.new(0, 1.4, 0)), LIGHT, NEON)
	under.Transparency = 0.3
	glow(under, LIGHT_W, 44, 2.8)
	for k = 0, 17 do
		local a = (k / 18) * math.pi * 2
		part(m, BALL, Vector3.new(3.4, 1.6, 13),
			CFrame.lookAt(crown + Vector3.new(math.cos(a) * 12, 0.6, math.sin(a) * 12),
				crown + Vector3.new(math.cos(a) * 20, -1.4, math.sin(a) * 20)), LIGHT_W, NEON)
	end
	-- lanterns hanging off the rim on long threads
	for k = 0, 7 do
		local a = (k / 8) * math.pi * 2 + 0.3
		local from = crown + Vector3.new(math.cos(a) * 17, 0, math.sin(a) * 17)
		local drop = 16 + (k % 3) * 9
		local pts = { from }
		for i = 1, 4 do
			local t = i / 4
			pts[i + 1] = from + Vector3.new(math.cos(a) * t * 5, -drop * t, math.sin(a) * t * 5)
		end
		tube(m, pts, 1.4, 0.9, STALK_D, STALKC, FABRIC)
		local lamp = part(m, BALL, Vector3.new(7.4, 9.4, 7.4), CFrame.new(pts[5]), LIGHT, NEON)
		lamp.Transparency = 0.24
		part(m, BALL, Vector3.new(9.4, 5.4, 9.4), CFrame.new(pts[5] + Vector3.new(0, 4.4, 0)), BELL_D, FABRIC)
	end
	-- and the tentacles trailing under the bell
	for k = 0, 9 do
		local a = (k / 10) * math.pi * 2 + 0.15
		local from = crown + Vector3.new(math.cos(a) * 9, -1.4, math.sin(a) * 9)
		local pts = { from }
		for i = 1, 5 do
			local t = i / 5
			pts[i + 1] = from + Vector3.new(math.cos(a + t * 1.4) * t * 11, -t * 30, math.sin(a + t * 1.4) * t * 11)
		end
		tube(m, pts, 2.2, 0.8, BELL, LIGHT, FABRIC)
	end
	bubbles(m, 20, 20, 74, 16, 4811)
end

return Ocean
