--!nonstrict
-- Biome 4: ocean. Translucency stops being a special effect and becomes the
-- material of the biome. Everything sways, drifts or filters light. Glow is
-- still reserved for the rarest slot.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, glow, canopy, petals, stem = Common.husk, Common.glow, Common.canopy, Common.petals, Common.stem
local C = Common.C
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

function Ocean.plants.KelpFrond(m)
	local A, B, POD = C(88, 112, 58), C(62, 84, 42), C(172, 192, 112)
	seabed(m, 10, ROCK, 4110)
	local r = Random.new(4111)
	for k = 1, 4 do
		local a = (k / 4) * math.pi * 2
		local x, z = math.cos(a) * r:NextNumber(2, 5), math.sin(a) * r:NextNumber(2, 5)
		local prev = Vector3.new(x, 4, z)
		local h = r:NextNumber(34, 46)
		for i = 1, 8 do
			local t = i / 8
			local sway = math.sin(t * 3.4 + k) * 5
			local nxt = Vector3.new(x + sway, 4 + t * h, z + sway * 0.5)
			limb(m, prev, nxt, 2.4 - t * 0.9, (i % 2 == 0) and A or B, GRASS)
			-- blades on alternating sides, the way kelp grows
			for _, side in ipairs({ -1, 1 }) do
				part(m, BALL, Vector3.new(3.0, 1.0, 9),
					CFrame.new(nxt + Vector3.new(side * 3.4, 0, 0)) * CFrame.Angles(0, 0, math.rad(side * -22)),
					(i % 2 == 0) and A or B, GRASS)
			end
			if i % 3 == 0 then
				jelly(part(m, BALL, Vector3.new(4.4, 4.4, 4.4), CFrame.new(nxt + Vector3.new(0, 1.4, 2.2)), POD, GLASS), 0.35, 0.2)
			end
			prev = nxt
		end
	end
end

function Ocean.plants.SeagrassBed(m)
	local A, B, L = C(104, 154, 92), C(72, 118, 64), C(150, 194, 118)
	part(m, BALL, Vector3.new(30, 6, 28), CFrame.new(0, 2.4, 0), SANDC, SAND)
	pixels(m, 0, 2.6, 0, 13, 1.6, 12, 14, 2.6, { SANDC, C(198, 184, 150) }, 4210, SAND)
	local r = Random.new(4211)
	for i = 1, 26 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 12)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(12, 26)
		local lean = r:NextNumber(-0.22, 0.22)
		part(m, BALL, Vector3.new(2.6, h, 1.2),
			CFrame.new(x + lean * h * 0.4, 3 + h * 0.5, z) * CFrame.Angles(0, r:NextNumber(0, 3), math.rad(lean * 40)),
			({ A, B, L })[r:NextInteger(1, 3)], GRASS)
	end
end

function Ocean.plants.BrainCoral(m)
	local A, B, GROOVE = C(226, 152, 156), C(184, 106, 116), C(140, 66, 82)
	seabed(m, 12, ROCK_D, 4310)
	part(m, BALL, Vector3.new(30, 24, 28), CFrame.new(0, 15, 0), A, SLATE)
	-- the winding grooves that give brain coral its name
	local r = Random.new(4311)
	for band = 0, 6 do
		local ty = -0.75 + band * 0.25
		local f = math.sqrt(math.max(0.05, 1 - ty * ty))
		for k = 0, 15 do
			local a = (k / 16) * math.pi * 2 + band * 0.4 + math.sin(band * 2 + k * 0.7) * 0.2
			part(m, BLOCK, Vector3.new(2.6, 2.2, 2.6),
				CFrame.new(math.cos(a) * f * 14.4, 15 + ty * 11.5, math.sin(a) * f * 13.6) * CFrame.Angles(0, -a, 0),
				(k % 3 == 0) and GROOVE or B, SLATE)
		end
	end
	pixels(m, 0, 15, 0, 14, 11, 13, 14, 3.0, { A, B }, 4312, SLATE)
end

function Ocean.plants.SeaAnemone(m)
	local BODY, BODY_D = C(214, 104, 154), C(160, 58, 112)
	local TENT, TENT_L, TIP = C(238, 152, 196), C(250, 200, 224), C(160, 240, 226)
	seabed(m, 10, ROCK, 4410)
	part(m, BALL, Vector3.new(17, 16, 17), CFrame.new(0, 9, 0), BODY_D, FABRIC)
	part(m, BALL, Vector3.new(13, 8, 13), CFrame.new(0, 15, 0), BODY, FABRIC)
	pixels(m, 0, 10, 0, 8.4, 7.4, 8.4, 14, 2.6, { BODY, BODY_D }, 4411, FABRIC)
	-- three rings of tentacles, outer ones flopping further over
	for ring = 0, 2 do
		local n = 10 + ring * 4
		local rad = 3.4 + ring * 2.6
		local droop = 0.2 + ring * 0.30
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + ring * 0.3
			local base = Vector3.new(math.cos(a) * rad, 18, math.sin(a) * rad)
			local tip = base + Vector3.new(math.cos(a) * (5 + ring * 4), 7 - ring * 3.4, math.sin(a) * (5 + ring * 4))
			stem(m, base, tip, 1.7 - ring * 0.2, TENT, TENT_L, FABRIC, 3)
			part(m, BALL, Vector3.new(2.2, 2.2, 2.2), CFrame.new(tip), TIP, FABRIC)
		end
	end
end

function Ocean.plants.BubbleWeed(m)
	local A, B = C(84, 148, 128), C(58, 112, 100)
	seabed(m, 9, ROCK, 4510)
	local r = Random.new(4511)
	for k = 1, 5 do
		local a = (k / 5) * math.pi * 2
		local x, z = math.cos(a) * r:NextNumber(1.5, 4), math.sin(a) * r:NextNumber(1.5, 4)
		local prev = Vector3.new(x, 3.4, z)
		for i = 1, 7 do
			local t = i / 7
			local nxt = Vector3.new(x + math.sin(t * 4 + k) * 4.4, 3.4 + t * 30, z + math.cos(t * 3 + k) * 3.4)
			limb(m, prev, nxt, 1.7, (i % 2 == 0) and A or B, GRASS)
			-- clusters of gas bladders, the whole point of this plant
			local d = r:NextNumber(4.4, 7.4)
			jelly(part(m, BALL, Vector3.new(d, d, d), CFrame.new(nxt), C(178, 226, 232), GLASS), 0.48, 0.3)
			jelly(part(m, BALL, Vector3.new(d * 0.6, d * 0.6, d * 0.6),
				CFrame.new(nxt + Vector3.new(d * 0.4, d * 0.3, -d * 0.3)), C(212, 244, 246), GLASS), 0.4, 0.34)
			prev = nxt
		end
	end
end

function Ocean.plants.SeaFan(m)
	local A, B, POLYP = C(224, 108, 72), C(178, 66, 40), C(250, 186, 140)
	seabed(m, 11, ROCK_D, 4610)
	-- a flat branching lattice: sea fans grow across the current, not into it
	local function branch(from, dir, len, dia, depth)
		if depth > 4 or len < 3 then return end
		local to = from + dir * len
		limb(m, from, to, dia, (depth % 2 == 0) and A or B, SLATE)
		part(m, BALL, Vector3.new(dia * 1.4, dia * 1.4, dia * 1.4), CFrame.new(to), POLYP, SLATE)
		for _, turn in ipairs({ -0.42, 0.42 }) do
			local nd = Vector3.new(
				dir.X * math.cos(turn) - dir.Y * math.sin(turn),
				dir.X * math.sin(turn) + dir.Y * math.cos(turn), 0).Unit
			branch(to, nd, len * 0.74, dia * 0.78, depth + 1)
		end
	end
	branch(Vector3.new(0, 4, 0), Vector3.new(0, 1, 0), 12, 2.6, 0)
	-- polyps dusted along the whole lattice
	pixels(m, 0, 26, 0, 15, 13, 1.6, 22, 1.6, { POLYP, A }, 4611, SLATE)
end

function Ocean.plants.GiantClam(m)
	local SHELL, SHELL_D, RIB = C(206, 202, 222), C(152, 150, 178), C(238, 236, 248)
	local MANTLE, MANTLE_L = C(64, 156, 176), C(120, 220, 226)
	seabed(m, 13, ROCK_D, 4710)
	-- two ribbed halves gaping open, mantle showing between them
	for _, side in ipairs({ -1, 1 }) do
		local hinge = CFrame.new(0, 6, 0) * CFrame.Angles(math.rad(side * 26), 0, 0)
		part(m, BALL, Vector3.new(30, 11, 24), hinge * CFrame.new(0, side * 5.4, 0), SHELL_D, SLATE)
		for k = -5, 5 do
			part(m, BLOCK, Vector3.new(2.4, 3.4, 22),
				hinge * CFrame.new(k * 2.6, side * 6.4, 0) * CFrame.Angles(math.rad(k * 3), 0, 0),
				(k % 2 == 0) and SHELL or RIB, SLATE)
		end
		-- the wavy lip along the shell edge
		for k = -4, 4 do
			part(m, BALL, Vector3.new(4.4, 2.6, 4.4), hinge * CFrame.new(k * 3.2, side * 4.4, 11), SHELL, SLATE)
		end
	end
	-- iridescent mantle inside
	part(m, BALL, Vector3.new(22, 6, 16), CFrame.new(0, 6, 0), MANTLE, FABRIC)
	local r = Random.new(4711)
	for i = 1, 16 do
		local d = r:NextNumber(2.2, 4.4)
		part(m, BALL, Vector3.new(d, d * 0.6, d),
			CFrame.new(r:NextNumber(-9, 9), 7.6, r:NextNumber(-6, 6)), (i % 2 == 0) and MANTLE_L or MANTLE, FABRIC)
	end
	-- and the pearl it is guarding
	local pearl = part(m, BALL, Vector3.new(7, 7, 7), CFrame.new(0, 9.4, 0), C(248, 246, 250), FABRIC)
	pearl.Reflectance = 0.45
end

function Ocean.plants.AbyssBloom(m)
	-- rarest of the ocean: a deep-water bloom that makes its own light
	local STALK, STALK_D = C(42, 52, 84), C(26, 32, 58)
	local PETAL, PETAL_D = C(58, 78, 140), C(36, 50, 100)
	local LIGHT = C(120, 224, 250)
	seabed(m, 12, C(58, 62, 78), 4810)

	stem(m, Vector3.new(0, 4, 0), Vector3.new(0, 30, 0), 3.4, STALK, STALK_D, SLATE, 5)
	-- rings of hanging lanterns down the stalk
	for ring = 0, 2 do
		local y = 12 + ring * 7
		for k = 0, 3 do
			local a = (k / 4) * math.pi * 2 + ring * 0.6
			local at = Vector3.new(math.cos(a) * 8, y, math.sin(a) * 8)
			limb(m, Vector3.new(math.cos(a) * 2, y + 3, math.sin(a) * 2), at, 1.1, STALK_D, SLATE)
			local lamp = part(m, BALL, Vector3.new(4.4, 5.4, 4.4), CFrame.new(at), LIGHT, NEON)
			lamp.Transparency = 0.3
			jelly(part(m, BALL, Vector3.new(6.4, 7.4, 6.4), CFrame.new(at), C(140, 200, 240), GLASS), 0.6, 0.3)
		end
	end

	-- the crown: petals over a burning core
	local face = CFrame.new(0, 33, 0) * CFrame.Angles(math.rad(-24), 0, 0)
	petals(m, face, 8, 20, 8.4, 2.4, PETAL, PETAL_D)
	petals(m, face * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, math.rad(22), 0), 6, 13, 6.4, 2.0, PETAL_D, PETAL)
	local core = part(m, BALL, Vector3.new(10, 8, 10), face * CFrame.new(0, 2.4, 0), LIGHT, NEON)
	core.Transparency = 0.28
	glow(core, LIGHT, 34, 2.4)
	jelly(part(m, BALL, Vector3.new(15, 12, 15), face * CFrame.new(0, 2.4, 0), C(150, 210, 244), GLASS), 0.68, 0.3)
	for k = 0, 9 do
		local a = (k / 10) * math.pi * 2
		part(m, BLOCK, Vector3.new(1.2, 7.4, 1.2),
			face * CFrame.new(math.cos(a) * 4.4, 5.4, math.sin(a) * 4.4) * CFrame.Angles(0, -a, math.rad(10)), STALK, SLATE)
		part(m, BALL, Vector3.new(2.2, 2.2, 2.2), face * CFrame.new(math.cos(a) * 4.8, 9.4, math.sin(a) * 4.8), LIGHT, NEON)
	end
end

return Ocean
