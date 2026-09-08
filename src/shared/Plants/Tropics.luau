--!nonstrict
-- Biome 2: tropics. A clear step up from the meadow — bolder fruit, richer
-- two-tone seeds, taller layered silhouettes, and the first translucent parts
-- in the game. The rarest slot is the only one allowed to glow.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC = Common.GRASS, Common.WOOD, Common.FABRIC
local SAND, GLASS, NEON, SLATE = Common.SAND, Common.GLASS, Common.NEON, Common.SLATE

local Tropics = { seeds = {}, plants = {} }

Tropics.name = "Tropics"

Tropics.order = {
	{ slot = 1, seed = "CoconutSeed",     plant = "CoconutPalm" },
	{ slot = 2, seed = "BananaSeed",      plant = "BananaTree" },
	{ slot = 3, seed = "PineappleCrown",  plant = "Pineapple" },
	{ slot = 4, seed = "MangoSeed",       plant = "MangoTree" },
	{ slot = 5, seed = "PapayaSeed",      plant = "PapayaTree" },
	{ slot = 6, seed = "HibiscusSeed",    plant = "HibiscusBush" },
	{ slot = 7, seed = "CocoaBean",       plant = "CocoaTree" },
	{ slot = 8, seed = "DragonfruitSeed", plant = "DragonfruitCactus" },
}

----------------------------------------------------------------
-- Seeds. Stepped blocks over a smooth core; tropics get a second
-- tone and a stronger lit flank than the meadow did.
----------------------------------------------------------------

-- Rings of cubes riding an egg profile. Radius shrinks with height so the
-- blocks hug the core instead of standing off it like a cage.
local function husk(m, cy, ry, rx, rz, rows, cube, colorAt, seed, mat)
	local r = Random.new(seed)
	for i = 0, rows - 1 do
		local t = -0.88 + (i / (rows - 1)) * 1.76
		local f = math.sqrt(math.max(0.04, 1 - t * t))
		local n = math.max(2, math.floor(3 + f * 3))
		local y = math.max(cy + t * ry, cube * 0.6)
		for k = 0, n - 1 do
			local a = i * 0.7 + (k / n) * math.pi * 2 + r:NextNumber(-0.18, 0.18)
			local d = cube * r:NextNumber(0.82, 1.18)
			local lit = -(math.cos(a) + math.sin(a)) * 0.7071
			part(m, BLOCK, Vector3.new(d, d * 0.94, d),
				CFrame.new(math.cos(a) * f * rx, y, math.sin(a) * f * rz)
					* CFrame.Angles(0, a * 0.4, 0),
				colorAt(t, lit), mat or FABRIC)
		end
	end
end

function Tropics.seeds.CoconutSeed(m)
	local FIBRE, FIBRE_D, FIBRE_L = C(126, 84, 52), C(86, 56, 34), C(168, 122, 78)
	part(m, BALL, Vector3.new(11, 12.5, 11), CFrame.new(0, 6.6, 0), FIBRE_D, FABRIC)
	husk(m, 6.6, 6.2, 5.4, 5.4, 7, 2.4, function(_, lit)
		if lit > 0.55 then return FIBRE_L end
		if lit > -0.1 then return FIBRE end
		return FIBRE_D
	end, 2101)
	-- the three eyes every coconut carries
	for k = 0, 2 do
		local a = k * (math.pi * 2 / 3) + 0.6
		part(m, BLOCK, Vector3.new(1.9, 1.5, 1.9),
			CFrame.new(math.cos(a) * 2.4, 12.4, math.sin(a) * 2.4), C(48, 30, 20), FABRIC)
	end
	-- loose fibre at the base
	pixels(m, 0, 2.2, 0, 5.0, 1.4, 5.0, 6, 1.3, { FIBRE_L, FIBRE }, 2102, FABRIC)
end

function Tropics.seeds.BananaSeed(m)
	local PEEL, PEEL_D, PEEL_L = C(238, 196, 54), C(196, 152, 30), C(252, 226, 128)
	local CORE = C(58, 44, 32)
	-- a curved wedge: the seed keeps the fruit's crescent
	part(m, BALL, Vector3.new(7.4, 13, 6.4), CFrame.new(0, 7.2, 0), PEEL_D, FABRIC)
	local r = Random.new(2201)
	for i = 0, 7 do
		local t = i / 7
		local y = 2.0 + t * 12.0
		local bend = math.sin(t * 2.6) * 2.2
		local w = 4.6 * math.sqrt(math.max(0.08, 1 - (t * 1.9 - 0.95) ^ 2))
		for k = 0, 3 do
			local a = k * (math.pi / 2) + i * 0.4
			local d = 2.3 * r:NextNumber(0.85, 1.15)
			local lit = -(math.cos(a) + math.sin(a)) * 0.7071
			part(m, BLOCK, Vector3.new(d, d, d),
				CFrame.new(bend + math.cos(a) * w, y, math.sin(a) * w * 0.8) * CFrame.Angles(0, a, 0),
				(lit > 0.4) and PEEL_L or ((lit > -0.2) and PEEL or PEEL_D), FABRIC)
		end
	end
	part(m, BLOCK, Vector3.new(2.2, 2.2, 2.2), CFrame.new(2.4, 15.4, 0), CORE, FABRIC)
	part(m, BLOCK, Vector3.new(1.7, 1.7, 1.7), CFrame.new(-0.6, 1.5, 0), CORE, FABRIC)
end

function Tropics.seeds.PineappleCrown(m)
	local RIND, RIND_D, RIND_L = C(216, 158, 46), C(168, 116, 26), C(246, 202, 92)
	local LEAF, LEAF_D = C(84, 158, 68), C(58, 122, 52)
	part(m, BALL, Vector3.new(9.5, 8.5, 9.5), CFrame.new(0, 4.6, 0), RIND_D, FABRIC)
	-- diamond scales, the pattern that makes a pineapple read instantly
	local r = Random.new(2301)
	for row = 0, 3 do
		local t = -0.8 + row * 0.5
		local f = math.sqrt(math.max(0.05, 1 - t * t))
		local n = 6
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + row * 0.52
			local lit = -(math.cos(a) + math.sin(a)) * 0.7071
			part(m, BLOCK, Vector3.new(2.7, 2.5, 2.7),
				CFrame.new(math.cos(a) * f * 4.4, math.max(4.6 + t * 4.1, 1.5), math.sin(a) * f * 4.4)
					* CFrame.Angles(0, a, math.rad(45)),
				(lit > 0.35) and RIND_L or RIND, FABRIC)
		end
	end
	-- crown of stiff leaves
	for k = 0, 6 do
		local a = (k / 7) * math.pi * 2
		local h = 6.5 + (k % 3) * 1.8
		part(m, BLOCK, Vector3.new(1.6, h, 2.6),
			CFrame.new(math.cos(a) * 1.9, 9.5 + h * 0.45, math.sin(a) * 1.9)
				* CFrame.Angles(math.cos(a) * 0.34, -a, math.sin(a) * 0.34),
			(k % 2 == 0) and LEAF or LEAF_D, GRASS)
	end
end

function Tropics.seeds.MangoSeed(m)
	local HUSK, HUSK_D, FIBRE = C(226, 210, 168), C(186, 166, 122), C(232, 148, 52)
	part(m, BALL, Vector3.new(12, 13, 5.4), CFrame.new(0, 7, 0), HUSK_D, FABRIC)
	husk(m, 7, 6.2, 5.6, 2.4, 7, 2.5, function(_, lit)
		return (lit > 0.3) and HUSK or HUSK_D
	end, 2401)
	-- orange fibres clinging to the flat husk
	local r = Random.new(2402)
	for i = 1, 9 do
		local y = r:NextNumber(2.5, 12)
		local x = r:NextNumber(-4.4, 4.4)
		part(m, BLOCK, Vector3.new(0.7, r:NextNumber(2.2, 4.4), 1.1),
			CFrame.new(x, y, 2.5) * CFrame.Angles(0, 0, r:NextNumber(-0.4, 0.4)), FIBRE, FABRIC)
	end
end

function Tropics.seeds.PapayaSeed(m)
	local CORE, CORE_L = C(38, 32, 40), C(72, 62, 72)
	-- the first translucent part in the game: papaya seeds sit in a jelly coat
	local coat = part(m, BALL, Vector3.new(13, 14, 13), CFrame.new(0, 7.4, 0), C(196, 232, 210), GLASS)
	coat.Transparency = 0.62
	coat.Reflectance = 0.12
	part(m, BALL, Vector3.new(8, 9, 8), CFrame.new(0, 7.0, 0), CORE, FABRIC)
	husk(m, 7.0, 4.4, 3.9, 3.9, 6, 2.1, function(_, lit)
		return (lit > 0.35) and CORE_L or CORE
	end, 2501)
	-- wrinkles: papaya seeds are famously crinkled
	local r = Random.new(2502)
	for i = 1, 7 do
		local a, b = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.6, 0.6)
		local f = math.sqrt(1 - b * b)
		part(m, BLOCK, Vector3.new(1.2, 1.2, 3.4),
			CFrame.new(math.cos(a) * f * 3.6, 7.0 + b * 4.0, math.sin(a) * f * 3.6) * CFrame.Angles(0, -a, 0),
			C(26, 22, 28), FABRIC)
	end
end

function Tropics.seeds.HibiscusSeed(m)
	local COAT, COAT_D, COAT_L = C(158, 92, 56), C(112, 62, 36), C(202, 134, 84)
	-- kidney shape: two overlapping masses, one smaller
	part(m, BALL, Vector3.new(9, 10, 8), CFrame.new(-1.4, 6.4, 0), COAT_D, FABRIC)
	part(m, BALL, Vector3.new(7, 8, 6.6), CFrame.new(2.6, 8.4, 0.4), COAT_D, FABRIC)
	husk(m, 6.4, 4.6, 4.2, 3.8, 6, 2.2, function(_, lit)
		return (lit > 0.4) and COAT_L or COAT
	end, 2601)
	husk(m, 8.6, 3.4, 3.2, 3.0, 4, 1.9, function(_, lit)
		return (lit > 0.4) and COAT_L or COAT
	end, 2602)
	-- fine hairs, the fuzz a hibiscus seed carries
	pixels(m, 0, 7.4, 0, 4.6, 4.6, 4.2, 14, 0.85, { C(232, 196, 160), COAT_L }, 2603, FABRIC)
end

function Tropics.seeds.CocoaBean(m)
	local BEAN, BEAN_D, BEAN_L = C(112, 62, 62), C(76, 40, 42), C(152, 96, 88)
	local BLOOM = C(206, 186, 172)
	part(m, BALL, Vector3.new(9, 14, 8), CFrame.new(0, 7.6, 0), BEAN_D, FABRIC)
	husk(m, 7.6, 6.6, 4.2, 3.8, 8, 2.3, function(t, lit)
		if t > 0.72 then return BEAN_L end
		return (lit > 0.35) and BEAN or BEAN_D
	end, 2701)
	-- ridges running the length of the bean
	for k = 0, 3 do
		local a = k * (math.pi / 2) + 0.4
		part(m, BLOCK, Vector3.new(1.1, 10, 1.1),
			CFrame.new(math.cos(a) * 3.8, 7.4, math.sin(a) * 3.4) * CFrame.Angles(0, -a, 0), BEAN_D, FABRIC)
	end
	-- pale bloom, the dusty film on a dried bean
	pixels(m, 0, 8.6, 0, 4.0, 4.6, 3.6, 9, 1.2, { BLOOM }, 2702, FABRIC)
end

function Tropics.seeds.DragonfruitSeed(m)
	-- the rarest slot: the only tropical seed allowed to glow
	local RIND, RIND_D = C(224, 46, 118), C(168, 24, 84)
	local SCALE = C(126, 214, 96)
	local FLESH = C(248, 240, 246)

	local flesh = part(m, BALL, Vector3.new(11, 13, 11), CFrame.new(0, 7.2, 0), FLESH, GLASS)
	flesh.Transparency = 0.42
	flesh.Reflectance = 0.16
	local glow = part(m, BALL, Vector3.new(5.4, 6.4, 5.4), CFrame.new(0, 7.2, 0), C(255, 120, 180), NEON)
	glow.Transparency = 0.45

	husk(m, 7.2, 6.2, 5.0, 5.0, 7, 2.5, function(t, lit)
		if t > 0.6 then return SCALE end
		return (lit > 0.3) and RIND or RIND_D
	end, 2801)

	-- green scale tips peeling off the rind
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.3
		part(m, BLOCK, Vector3.new(2.0, 1.4, 3.6),
			CFrame.new(math.cos(a) * 4.6, 10.6, math.sin(a) * 4.6) * CFrame.Angles(math.rad(-24), -a, 0),
			SCALE, GRASS)
	end
	-- black seeds suspended in the flesh
	local r = Random.new(2802)
	for i = 1, 10 do
		local a, b = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.7, 0.7)
		local f = math.sqrt(1 - b * b)
		part(m, BLOCK, Vector3.new(0.8, 0.8, 0.8),
			CFrame.new(math.cos(a) * f * 3.4, 7.2 + b * 4.0, math.sin(a) * f * 3.4), C(26, 24, 28), FABRIC)
	end
end

----------------------------------------------------------------
-- Plants. Smooth masses, chunky design language, cubes only where
-- angularity is natural. Taller and more layered than the meadow.
----------------------------------------------------------------

-- A drooping palm frond: segments bend further down as they go out, with
-- leaflets along both sides. Every segment overlaps the one before it.
local function frond(m, origin, yaw, len, droop, spine, leafA, leafB)
	local segs = 4
	local pos = origin
	local dir = Vector3.new(math.cos(yaw), 0.34, math.sin(yaw)).Unit
	for i = 1, segs do
		local step = len / segs
		local nxt = pos + dir * step
		limb(m, pos, nxt, 1.9 - i * 0.22, spine, GRASS)
		-- leaflets fan off both sides, shorter towards the tip
		local blade = (5.6 - i * 0.85)
		for _, side in ipairs({ -1, 1 }) do
			local mid = pos:Lerp(nxt, 0.55)
			local across = Vector3.new(-math.sin(yaw), 0, math.cos(yaw)) * side
			part(m, BALL, Vector3.new(blade * 1.5, 1.0, blade),
				CFrame.new(mid + across * blade * 0.5)
					* CFrame.Angles(0, -yaw, math.rad(side * -18)),
				(i % 2 == 0) and leafA or leafB, GRASS)
		end
		pos = nxt
		dir = (dir - Vector3.new(0, droop, 0)).Unit
	end
	return pos
end

function Tropics.plants.CoconutPalm(m)
	local BARK, BARK_D, BARK_L = C(158, 124, 84), C(120, 92, 60), C(196, 166, 122)
	local LEAF, LEAF_D = C(86, 168, 74), C(60, 134, 60)

	-- curved trunk: each segment leans a little further than the last
	local x, y = 0, 0
	for i = 0, 8 do
		local t = i / 8
		local h = 4.6
		x = t * t * 7.5
		y = 2.3 + i * 4.3
		part(m, CYL, Vector3.new(h + 1.4, 6.4 - t * 2.2, 6.4 - t * 2.2),
			CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(90 - t * 14)),
			(i % 2 == 0) and BARK or BARK_D, WOOD)
		-- the scar rings a palm carries all the way up
		if i % 2 == 1 then
			part(m, CYL, Vector3.new(1.0, 6.9 - t * 2.2, 6.9 - t * 2.2),
				CFrame.new(x, y + 2.0, 0) * CFrame.Angles(0, 0, math.rad(90 - t * 14)), BARK_L, WOOD)
		end
	end
	-- flared root base so the trunk is not a pipe stuck in the ground
	part(m, BALL, Vector3.new(11, 5, 11), CFrame.new(0, 2.0, 0), BARK_D, WOOD)
	pixels(m, 0, 2.2, 0, 5.0, 1.6, 5.0, 7, 2.0, { BARK, BARK_L }, 3101, WOOD)

	local crown = Vector3.new(x, y + 2, 0)
	part(m, BALL, Vector3.new(6.5, 5.5, 6.5), CFrame.new(crown), BARK_L, WOOD)
	for k = 0, 7 do
		frond(m, crown, (k / 8) * math.pi * 2, 22, 0.30, LEAF_D, LEAF, LEAF_D)
	end
	-- coconuts tucked under the crown, each touching it
	for k = 0, 2 do
		local a = k * (math.pi * 2 / 3) + 0.5
		part(m, BALL, Vector3.new(5.2, 5.0, 5.2),
			CFrame.new(crown + Vector3.new(math.cos(a) * 3.4, -3.4, math.sin(a) * 3.4)), BARK_D, FABRIC)
	end
end

function Tropics.plants.BananaTree(m)
	local STEM, STEM_D = C(126, 168, 88), C(96, 138, 68)
	local LEAF, LEAF_D, LEAF_L = C(76, 170, 78), C(52, 134, 62), C(122, 206, 104)
	local FRUIT, FRUIT_D = C(240, 198, 56), C(198, 152, 32)

	-- pseudostem: overlapping sheaths, thicker at the bottom
	for i = 0, 6 do
		local t = i / 6
		part(m, CYL, Vector3.new(5.4, 9.5 - t * 3.4, 9.5 - t * 3.4),
			CFrame.new(0, 2.6 + i * 4.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
			(i % 2 == 0) and STEM or STEM_D, GRASS)
	end
	part(m, BALL, Vector3.new(13, 5, 13), CFrame.new(0, 2.2, 0), STEM_D, GRASS)

	local top = Vector3.new(0, 32, 0)
	-- five huge paddle leaves, split at the edges the way banana leaves tear
	for k = 0, 4 do
		local yaw = (k / 5) * math.pi * 2 + 0.3
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local rise = 5 - k * 0.6
		limb(m, top, top + dir * 5 + Vector3.new(0, rise, 0), 1.8, STEM_D, GRASS)
		local mid = top + dir * 12 + Vector3.new(0, rise - 1.5, 0)
		part(m, BALL, Vector3.new(20, 1.9, 11), CFrame.new(mid) * CFrame.Angles(0, -yaw, math.rad(-14)), LEAF, GRASS)
		part(m, BALL, Vector3.new(13, 1.7, 8), CFrame.new(top + dir * 7.5 + Vector3.new(0, rise - 0.4, 0))
			* CFrame.Angles(0, -yaw, math.rad(-8)), LEAF_L, GRASS)
		-- torn edges
		pixels(m, mid.X, mid.Y, mid.Z, 9, 0.8, 5.4, 6, 2.2, { LEAF_D, LEAF_L }, 3200 + k, GRASS)
	end

	-- hanging bunch: three tiers of bananas plus the purple flower bud
	local bunch = Vector3.new(6, 24, 2)
	limb(m, top + Vector3.new(1, -1, 0), bunch, 2.2, STEM_D, GRASS)
	for tier = 0, 2 do
		local by = bunch.Y - tier * 3.6
		for k = 0, 4 do
			local a = (k / 5) * math.pi * 2 + tier * 0.4
			part(m, BALL, Vector3.new(2.6, 6.4, 2.6),
				CFrame.new(bunch.X + math.cos(a) * 3.0, by, bunch.Z + math.sin(a) * 3.0)
					* CFrame.Angles(math.rad(18), -a, math.rad(14)),
				(tier == 0) and FRUIT or FRUIT_D, FABRIC)
		end
	end
	part(m, BALL, Vector3.new(5.4, 8.6, 5.4), CFrame.new(bunch.X, bunch.Y - 12.5, bunch.Z), C(122, 46, 92), FABRIC)
	part(m, BALL, Vector3.new(3.4, 4.4, 3.4), CFrame.new(bunch.X, bunch.Y - 17, bunch.Z), C(92, 32, 70), FABRIC)
end

function Tropics.plants.Pineapple(m)
	local RIND, RIND_D, RIND_L = C(214, 154, 44), C(164, 112, 24), C(246, 200, 88)
	local LEAF, LEAF_D, LEAF_L = C(82, 156, 66), C(56, 118, 50), C(126, 196, 96)

	part(m, BALL, Vector3.new(19, 24, 19), CFrame.new(0, 12.5, 0), RIND_D, FABRIC)
	-- diamond scales in offset rows: this pattern is the whole read
	for row = 0, 6 do
		local t = -0.85 + row * 0.28
		local f = math.sqrt(math.max(0.06, 1 - t * t))
		for k = 0, 8 do
			local a = (k / 9) * math.pi * 2 + row * 0.36
			local lit = -(math.cos(a) + math.sin(a)) * 0.7071
			part(m, BLOCK, Vector3.new(3.4, 3.2, 3.4),
				CFrame.new(math.cos(a) * f * 8.6, math.max(12.5 + t * 11.5, 2.0), math.sin(a) * f * 8.6)
					* CFrame.Angles(0, -a, math.rad(45)),
				(lit > 0.4) and RIND_L or RIND, FABRIC)
		end
	end
	-- crown: stiff leaves, longest in the middle
	for k = 0, 11 do
		local a = (k / 12) * math.pi * 2
		local h = 12 + (k % 4) * 3.4
		local out = 2.6 + (k % 3) * 1.1
		part(m, BALL, Vector3.new(3.0, h, 4.4),
			CFrame.new(math.cos(a) * out, 24 + h * 0.42, math.sin(a) * out)
				* CFrame.Angles(math.cos(a) * 0.30, -a, math.sin(a) * 0.30),
			(k % 3 == 0) and LEAF_L or ((k % 3 == 1) and LEAF or LEAF_D), GRASS)
	end
end

function Tropics.plants.MangoTree(m)
	local BARK, BARK_D = C(118, 84, 58), C(88, 60, 40)
	local LEAF, LEAF_D, LEAF_L = C(60, 132, 62), C(42, 104, 52), C(102, 174, 84)
	local FRUIT, FRUIT_L = C(226, 118, 44), C(238, 176, 60)

	trunk(m, 0, 0, 20, 3.6, 2.4, 0.08, BARK, BARK_D)
	part(m, BALL, Vector3.new(12, 6, 12), CFrame.new(0, 2.2, 0), BARK_D, WOOD)
	for k = 0, 2 do
		local a = k * (math.pi * 2 / 3) + 0.4
		limb(m, Vector3.new(0, 17, 0), Vector3.new(math.cos(a) * 7, 24, math.sin(a) * 7), 2.6, BARK, WOOD)
	end
	-- dense canopy in three overlapping tiers
	for _, b in ipairs({ { 0, 30, 0, 24, 17 }, { -8, 26, 5, 16, 12 }, { 8, 27, -5, 17, 12 }, { 1, 36, 1, 17, 11 } }) do
		part(m, BALL, Vector3.new(b[4], b[5], b[4] * 0.92), CFrame.new(b[1], b[2], b[3]), LEAF, GRASS)
	end
	pixels(m, 0, 30, 0, 11.5, 8.5, 11, 14, 3.0, { LEAF_D, LEAF_L, LEAF }, 3401)
	-- mangoes hanging on short stems, each buried in the canopy
	local r = Random.new(3402)
	for i = 1, 6 do
		local a, b = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.55, 0.35)
		local f = math.sqrt(1 - b * b)
		local px, py, pz = math.cos(a) * f * 11, 30 + b * 8, math.sin(a) * f * 11
		part(m, BLOCK, Vector3.new(0.8, 2.6, 0.8), CFrame.new(px, py + 2.2, pz), BARK_D, WOOD)
		part(m, BALL, Vector3.new(5.0, 6.4, 4.6), CFrame.new(px, py, pz) * CFrame.Angles(0, 0, math.rad(16)), FRUIT, FABRIC)
		part(m, BALL, Vector3.new(2.8, 3.6, 2.6), CFrame.new(px - 1.1, py + 0.9, pz - 0.9), FRUIT_L, FABRIC)
	end
end

function Tropics.plants.PapayaTree(m)
	local BARK, BARK_D, RING = C(150, 140, 108), C(114, 106, 80), C(178, 170, 138)
	local LEAF, LEAF_D = C(64, 148, 68), C(44, 116, 56)
	local FRUIT, FRUIT_L = C(226, 172, 52), C(240, 206, 96)

	-- slender ringed trunk, no branches: papaya carries everything on top
	for i = 0, 8 do
		part(m, CYL, Vector3.new(4.6, 5.4 - i * 0.22, 5.4 - i * 0.22),
			CFrame.new(0, 2.4 + i * 4.0, 0) * CFrame.Angles(0, 0, math.rad(90)),
			(i % 2 == 0) and BARK or BARK_D, WOOD)
		part(m, CYL, Vector3.new(0.9, 5.9 - i * 0.22, 5.9 - i * 0.22),
			CFrame.new(0, 4.2 + i * 4.0, 0) * CFrame.Angles(0, 0, math.rad(90)), RING, WOOD)
	end
	part(m, BALL, Vector3.new(9, 4.4, 9), CFrame.new(0, 2.0, 0), BARK_D, WOOD)

	local top = Vector3.new(0, 38, 0)
	-- umbrella of palmate leaves on long stalks
	for k = 0, 6 do
		local yaw = (k / 7) * math.pi * 2
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local tip = top + dir * 11 + Vector3.new(0, 2.5 - (k % 2) * 1.4, 0)
		limb(m, top, tip, 1.5, LEAF_D, GRASS)
		-- each leaf is a set of lobes, not one disc
		for lobe = -2, 2 do
			local la = yaw + lobe * 0.30
			part(m, BALL, Vector3.new(9.5, 1.6, 5.4),
				CFrame.new(tip + Vector3.new(math.cos(la), 0, math.sin(la)) * 4.4)
					* CFrame.Angles(0, -la, math.rad(-10)),
				(lobe % 2 == 0) and LEAF or LEAF_D, GRASS)
		end
	end
	-- fruit clustered against the trunk right under the crown
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		local py = 30.5 + (k % 2) * 3.4
		part(m, BALL, Vector3.new(6.0, 7.4, 6.0),
			CFrame.new(math.cos(a) * 4.0, py, math.sin(a) * 4.0), FRUIT, FABRIC)
		part(m, BALL, Vector3.new(3.2, 4.0, 3.0),
			CFrame.new(math.cos(a) * 5.0, py + 1.2, math.sin(a) * 5.0), FRUIT_L, FABRIC)
	end
end

function Tropics.plants.HibiscusBush(m)
	local STEM, LEAF, LEAF_D, LEAF_L = C(96, 132, 66), C(58, 138, 62), C(40, 108, 50), C(102, 182, 82)
	local PETAL, PETAL_D, THROAT = C(226, 44, 62), C(184, 26, 48), C(250, 196, 72)

	part(m, BALL, Vector3.new(26, 17, 24), CFrame.new(0, 8, 0), LEAF, GRASS)
	part(m, BALL, Vector3.new(17, 13, 16), CFrame.new(5, 12, -3), LEAF_L, GRASS)
	part(m, BALL, Vector3.new(15, 12, 15), CFrame.new(-6, 11, 4), LEAF_D, GRASS)
	pixels(m, 0, 9, 0, 12.5, 7.5, 11.5, 22, 3.4, { LEAF, LEAF_D, LEAF_L }, 3601)

	-- four blooms, each on a stub that disappears into the bush
	local blooms = { { -9, 6, 15, 0.5 }, { 8, -5, 17, 2.1 }, { 2, 10, 14, 3.7 }, { -5, -9, 13, 5.1 } }
	for i, b in ipairs(blooms) do
		local cx, cz, cy, tilt = b[1], b[2], b[3], b[4]
		limb(m, Vector3.new(cx * 0.5, cy - 6, cz * 0.5), Vector3.new(cx, cy - 1.4, cz), 1.4, STEM, GRASS)
		local face = CFrame.new(cx, cy, cz) * CFrame.Angles(math.rad(-38), tilt, 0)
		-- five petals, overlapping at the throat
		for k = 0, 4 do
			local a = (k / 5) * math.pi * 2
			part(m, BALL, Vector3.new(7.4, 1.6, 8.6),
				face * CFrame.new(math.cos(a) * 3.9, 0, math.sin(a) * 3.9) * CFrame.Angles(0, -a, math.rad(-12)),
				(k % 2 == 0) and PETAL or PETAL_D, FABRIC)
		end
		part(m, BALL, Vector3.new(4.0, 2.2, 4.0), face, THROAT, FABRIC)
		-- the long stamen a hibiscus pushes out of its centre
		part(m, CYL, Vector3.new(7.0, 0.9, 0.9), face * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, math.rad(90)), THROAT, FABRIC)
		for k = 0, 3 do
			local a = (k / 4) * math.pi * 2
			part(m, BALL, Vector3.new(1.5, 1.5, 1.5),
				face * CFrame.new(math.cos(a) * 1.1, 6.4, math.sin(a) * 1.1), C(252, 226, 120), FABRIC)
		end
	end
end

function Tropics.plants.CocoaTree(m)
	local BARK, BARK_D = C(104, 76, 56), C(74, 52, 38)
	local LEAF, LEAF_D, LEAF_L = C(48, 116, 56), C(34, 90, 46), C(88, 158, 74)
	local POD, POD_D, POD_R = C(212, 148, 42), C(168, 106, 26), C(198, 66, 44)

	trunk(m, 0, 0, 22, 3.4, 2.4, 0.06, BARK, BARK_D)
	part(m, BALL, Vector3.new(11, 5.5, 11), CFrame.new(0, 2.2, 0), BARK_D, WOOD)
	for k = 0, 3 do
		local a = k * (math.pi / 2) + 0.4
		limb(m, Vector3.new(0, 19, 0), Vector3.new(math.cos(a) * 8, 26, math.sin(a) * 8), 2.2, BARK, WOOD)
	end
	for _, b in ipairs({ { 0, 31, 0, 22, 13 }, { -8, 28, 4, 15, 10 }, { 8, 28, -4, 15, 10 } }) do
		part(m, BALL, Vector3.new(b[4], b[5], b[4] * 0.9), CFrame.new(b[1], b[2], b[3]), LEAF, GRASS)
	end
	pixels(m, 0, 31, 0, 10.5, 6.5, 10, 14, 3.2, { LEAF_D, LEAF_L }, 3701)

	-- cauliflory: cocoa pods grow straight out of the trunk, not the branches.
	-- It is the one thing that makes this tree instantly recognisable.
	local pods = { { 8, 0.4 }, { 13, 2.3 }, { 11, 4.1 }, { 16, 5.4 }, { 6, 3.0 } }
	for i, p in ipairs(pods) do
		local py, a = p[1], p[2]
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		limb(m, Vector3.new(0, py, 0), Vector3.new(dir.X * 3.4, py + 0.6, dir.Z * 3.4), 1.2, BARK_D, WOOD)
		local c = Vector3.new(dir.X * 6.2, py - 1.0, dir.Z * 6.2)
		part(m, BALL, Vector3.new(5.0, 9.5, 5.0), CFrame.new(c) * CFrame.Angles(0, -a, math.rad(18)),
			(i % 2 == 0) and POD or POD_R, FABRIC)
		-- the deep ridges running down a cocoa pod
		for k = 0, 4 do
			local ra = (k / 5) * math.pi * 2
			part(m, BLOCK, Vector3.new(1.1, 8.0, 1.1),
				CFrame.new(c + Vector3.new(math.cos(ra) * 2.1, 0, math.sin(ra) * 2.1)) * CFrame.Angles(0, -a, math.rad(18)),
				POD_D, FABRIC)
		end
	end
end

function Tropics.plants.DragonfruitCactus(m)
	-- rarest of the biome, and the only tropical plant that emits light
	local FLESH, FLESH_D, EDGE = C(74, 150, 88), C(52, 116, 70), C(112, 190, 110)
	local RIND, RIND_D = C(226, 44, 116), C(176, 22, 84)
	local SCALE = C(126, 214, 96)
	local BLOOM = C(250, 246, 238)
	local POST = C(126, 96, 70)

	-- a mossy post for the cactus to climb, so nothing floats
	for i = 0, 5 do
		part(m, CYL, Vector3.new(6.0, 5.2, 5.2), CFrame.new(0, 3 + i * 5.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
			(i % 2 == 0) and POST or C(100, 76, 56), WOOD)
	end
	part(m, BALL, Vector3.new(10, 5, 10), CFrame.new(0, 2.4, 0), C(100, 76, 56), WOOD)

	-- three triangular columns spiralling up the post
	for col = 0, 2 do
		local base = col * (math.pi * 2 / 3)
		for i = 0, 7 do
			local t = i / 7
			local a = base + t * 1.5
			local y = 5 + i * 5.0
			local rad = 7.4
			local c = Vector3.new(math.cos(a) * rad, y, math.sin(a) * rad)
			part(m, BALL, Vector3.new(5.8, 5.4, 5.8), CFrame.new(c), FLESH, GRASS)
			-- the three ribs that give the stem its triangular section
			for k = 0, 2 do
				local ra = k * (math.pi * 2 / 3) + a
				part(m, BLOCK, Vector3.new(1.2, 4.6, 1.2),
					CFrame.new(c + Vector3.new(math.cos(ra) * 2.4, 0, math.sin(ra) * 2.4)) * CFrame.Angles(0, -ra, 0),
					(i % 2 == 0) and EDGE or FLESH_D, GRASS)
			end
		end
	end

	-- two fruit, glowing from inside
	for i, f in ipairs({ { 1.2, 26, 0.6 }, { 4.0, 17, 0.9 } }) do
		local a = f[1]
		local c = Vector3.new(math.cos(a) * 9.4, f[2], math.sin(a) * 9.4)
		part(m, BALL, Vector3.new(8.4, 9.6, 8.4), CFrame.new(c), RIND, FABRIC)
		local core = part(m, BALL, Vector3.new(5.0, 5.6, 5.0), CFrame.new(c), C(255, 108, 172), NEON)
		core.Transparency = 0.35
		if i == 1 then
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows = C(255, 110, 170), 22, 1.6, false
			light.Parent = core
		end
		for k = 0, 5 do
			local sa = (k / 6) * math.pi * 2
			part(m, BLOCK, Vector3.new(2.2, 1.5, 4.4),
				CFrame.new(c + Vector3.new(math.cos(sa) * 3.6, ((k % 2) - 0.5) * 3.2, math.sin(sa) * 3.6))
					* CFrame.Angles(math.rad(-26), -sa, 0),
				(k % 2 == 0) and SCALE or RIND_D, GRASS)
		end
	end

	-- one night bloom: a big white flower, open
	local bc = Vector3.new(math.cos(2.6) * 8.6, 39, math.sin(2.6) * 8.6)
	local face = CFrame.new(bc) * CFrame.Angles(math.rad(-32), 2.6, 0)
	for k = 0, 9 do
		local a = (k / 10) * math.pi * 2
		part(m, BALL, Vector3.new(5.6, 1.6, 14.0),
			face * CFrame.new(math.cos(a) * 6.2, 0, math.sin(a) * 6.2) * CFrame.Angles(0, -a, math.rad(-16)),
			(k % 2 == 0) and BLOOM or C(238, 232, 220), FABRIC)
	end
	for k = 0, 6 do
		local a = (k / 7) * math.pi * 2
		part(m, BALL, Vector3.new(4.0, 1.4, 8.0),
			face * CFrame.new(math.cos(a) * 4.0, 1.4, math.sin(a) * 4.0) * CFrame.Angles(0, -a, math.rad(-30)),
			C(246, 226, 140), FABRIC)
	end
	part(m, BALL, Vector3.new(5.4, 3.2, 5.4), face * CFrame.new(0, 2.0, 0), C(252, 236, 168), FABRIC)
end


return Tropics
