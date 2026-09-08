--!nonstrict
-- Biome 2: tropics. A clear step up from the meadow — bolder fruit, richer
-- two-tone seeds, taller layered silhouettes, and the first translucent parts
-- in the game. The rarest slot is the only one allowed to glow.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, frond, glow = Common.husk, Common.frond, Common.glow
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
-- Plants. This row is deliberately built in a different language from the
-- rest of the map: no stepped cubes, no pixel accents, nothing angular.
-- Every form here is an ellipsoid or a tapered tube following a curve, and
-- the part budget is roughly double the neighbouring biomes.
----------------------------------------------------------------

-- A tapered tube through a list of points, with a ball at every joint so the
-- segments read as one continuous stroke instead of a chain of pipes.
local function tube(m, pts, d0, d1, colA, colB, mat)
	local n = #pts
	for i = 1, n - 1 do
		local t = (i - 1) / math.max(1, n - 2)
		local d = d0 + (d1 - d0) * t
		local a, b = pts[i], pts[i + 1]
		local mid = a:Lerp(b, 0.5)
		part(m, CYL, Vector3.new((b - a).Magnitude + d * 0.15, d, d),
			CFrame.lookAt(mid, b) * CFrame.Angles(0, math.rad(90), 0),
			(i % 2 == 0) and colB or colA, mat)
		part(m, BALL, Vector3.new(d, d, d), CFrame.new(b), (i % 2 == 0) and colB or colA, mat)
	end
end

-- The spine of a leaf or frond: rises off the base, arches over, droops at
-- the tip. Returns the point list so leaflets and laminae can hang off it.
local function arc(base, yaw, len, rise, droop, n, bend)
	local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local pts = {}
	for i = 0, n do
		local t = i / n
		pts[i + 1] = base + dir * (t * len)
			+ Vector3.new(0, rise * math.sin(t * 1.65) - droop * t * t * t, 0)
			+ side * ((bend or 0) * t * t * len * 0.2)
	end
	return pts, dir, side
end

-- A broad blade: two rows of laminae folded up along the spine, which is what
-- gives a banana or papaya leaf its channelled cross section.
local function blade(m, pts, wid, fold, colA, colB, colBack, mat)
	local n = #pts
	local step = (pts[2] - pts[1]).Magnitude * 2.2
	for i = 2, n do
		local t = (i - 1) / (n - 1)
		local w = wid * math.sin(t * math.pi * 0.94) ^ 0.55
		local ahead = pts[math.min(i + 1, n)]
		local at = pts[i]
		local cf = (ahead - at).Magnitude > 0.01 and CFrame.lookAt(at, ahead) or CFrame.new(at)
		for s = -1, 1, 2 do
			part(m, BALL, Vector3.new(w, 1.1, step),
				cf * CFrame.new(s * w * 0.27, 0, 0) * CFrame.Angles(0, 0, math.rad(s * fold)),
				(i % 2 == 0) and colA or colB, mat)
			if colBack then
				part(m, BALL, Vector3.new(w * 0.78, 0.7, step * 0.85),
					cf * CFrame.new(s * w * 0.27, -0.75, 0) * CFrame.Angles(0, 0, math.rad(s * fold)),
					colBack, mat)
			end
		end
	end
end

-- Palm leaflets: two ranks sweeping back off the spine and hanging down.
local function leaflets(m, pts, yaw, leafLen, colA, colB, mat)
	local n = #pts
	for i = 2, n do
		local t = (i - 1) / (n - 1)
		local ll = leafLen * math.sin(t * math.pi * 0.96) + 2.5
		local at = pts[i]
		for s = -1, 1, 2 do
			local sweep = yaw + s * 1.06
			local d = Vector3.new(math.cos(sweep), -0.40 - t * 0.34, math.sin(sweep)).Unit
			local mid = at + d * (ll * 0.5)
			part(m, BALL, Vector3.new(3.6, 1.1, ll), CFrame.lookAt(mid, at + d * ll),
				(i % 2 == 0) and colA or colB, mat)
		end
	end
end

-- Fruit with a lit shoulder and a stalk, so it reads as round rather than flat.
local function fruit(m, at, rx, ry, rz, body, shade, sheen, stalk, stalkTo, mat)
	part(m, BALL, Vector3.new(rx * 2, ry * 2, rz * 2), CFrame.new(at), body, mat)
	part(m, BALL, Vector3.new(rx * 1.5, ry * 1.4, rz * 1.5), CFrame.new(at + Vector3.new(0, -ry * 0.35, 0)), shade, mat)
	if sheen then
		part(m, BALL, Vector3.new(rx * 0.9, ry * 0.7, rz * 0.9),
			CFrame.new(at + Vector3.new(rx * 0.3, ry * 0.5, rz * 0.25)), sheen, mat)
	end
	if stalk and stalkTo then
		tube(m, { at + Vector3.new(0, ry * 0.7, 0), stalkTo }, 1.5, 1.1, stalk, stalk, GRASS)
	end
end

-- Smooth ground so nothing sprouts out of thin air.
local function mound(m, rx, tone, tone2)
	part(m, BALL, Vector3.new(rx * 2, rx * 0.7, rx * 1.85), CFrame.new(0, rx * 0.22, 0), tone, SAND)
	part(m, BALL, Vector3.new(rx * 1.45, rx * 0.5, rx * 1.3), CFrame.new(rx * 0.2, rx * 0.3, -rx * 0.15), tone2 or tone, SAND)
end

function Tropics.plants.CoconutPalm(m)
	local BARK, BARK_D, BARK_L = C(150, 122, 88), C(112, 88, 62), C(182, 156, 118)
	local LEAF, LEAF_D = C(78, 152, 72), C(50, 116, 56)
	local NUT, NUT_D, NUT_L = C(126, 92, 58), C(92, 64, 40), C(168, 132, 92)
	mound(m, 16, C(226, 208, 168), C(238, 224, 190))

	-- a leaning trunk swept as one curve, with smooth ring scars instead of steps
	local spine = {}
	for i = 0, 13 do
		local t = i / 13
		spine[i + 1] = Vector3.new(math.sin(t * 1.25) * 14, 4 + t * 62, math.sin(t * 0.8) * 4)
	end
	tube(m, spine, 10.4, 6.0, BARK, BARK_D, WOOD)
	for i = 2, 13 do
		local d = 10.4 + (6.0 - 10.4) * ((i - 1) / 12)
		part(m, BALL, Vector3.new(d + 1.1, 1.2, d + 1.1), CFrame.new(spine[i]), BARK_L, WOOD)
	end
	local crown = spine[14]
	part(m, BALL, Vector3.new(15, 11, 15), CFrame.new(crown), BARK_L, WOOD)

	for k = 0, 6 do
		local yaw = (k / 7) * math.pi * 2 + 0.3
		local pts = arc(crown, yaw, 42, 16, 38, 11, (k % 2 == 0) and 0.5 or -0.5)
		tube(m, pts, 3.2, 0.9, LEAF_D, LEAF, GRASS)
		leaflets(m, pts, yaw, 15, LEAF, LEAF_D, GRASS)
	end

	-- the nuts sit in the armpit of the crown, never floating beside it
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		fruit(m, crown + Vector3.new(math.cos(a) * 8.4, -6.4 - (k % 2) * 3, math.sin(a) * 8.4),
			4.6, 5.2, 4.6, NUT, NUT_D, NUT_L, LEAF_D, crown + Vector3.new(0, -2, 0), FABRIC)
	end
	for k = 0, 1 do
		local a = k * 2.6 + 1.1
		fruit(m, crown + Vector3.new(math.cos(a) * 10, -3.4, math.sin(a) * 10),
			5.4, 6.0, 5.4, C(146, 178, 92), C(108, 142, 66), C(178, 204, 122), LEAF_D, crown, FABRIC)
	end
end

function Tropics.plants.BananaTree(m)
	local SHEATH, SHEATH_D, SHEATH_L = C(126, 158, 84), C(92, 122, 62), C(164, 190, 118)
	local LEAF, LEAF_D, BACK = C(84, 162, 76), C(56, 124, 58), C(120, 178, 104)
	local FRUIT, FRUIT_D, FRUIT_L = C(232, 200, 76), C(190, 156, 48), C(248, 228, 140)
	mound(m, 16, C(122, 104, 78), C(96, 82, 62))

	-- a pseudostem is a bundle of leaf sheaths, so build it from nested tubes
	for s = 0, 4 do
		local off = Vector3.new(math.cos(s * 1.3) * (2.6 - s * 0.4), 0, math.sin(s * 1.3) * (2.6 - s * 0.4))
		local pts = {}
		for i = 0, 6 do
			local t = i / 6
			pts[i + 1] = off * (1 - t * 0.4) + Vector3.new(0, 3 + t * (34 - s * 3), 0)
		end
		tube(m, pts, 11 - s * 1.6, 6.4 - s * 1.0, (s % 2 == 0) and SHEATH or SHEATH_D, SHEATH_L, GRASS)
	end
	local crown = Vector3.new(0, 37, 0)
	part(m, BALL, Vector3.new(11, 8, 11), CFrame.new(crown), SHEATH_L, GRASS)

	-- six huge channelled blades, the tips torn the way real banana leaves are
	for k = 0, 5 do
		local yaw = (k / 6) * math.pi * 2 + 0.2
		local pts = arc(crown, yaw, 34, 17, 26, 6, (k % 2 == 0) and 0.35 or -0.35)
		tube(m, pts, 3.0, 1.0, LEAF_D, LEAF, GRASS)
		blade(m, pts, 18, 26, LEAF, LEAF_D, BACK, GRASS)
	end

	-- the bunch: three tiers of crescents, then the purple bell below it
	local hang = crown + Vector3.new(9, -6, 4)
	tube(m, { crown, crown + Vector3.new(6, -3, 3), hang }, 3.0, 2.4, SHEATH_D, SHEATH, GRASS)
	for tier = 0, 2 do
		local y = hang.Y - tier * 6.4
		for k = 0, 4 do
			local a = (k / 5) * math.pi * 2 + tier * 0.4
			local root = Vector3.new(hang.X + math.cos(a) * 3.4, y, hang.Z + math.sin(a) * 3.4)
			for b = 0, 3 do
				local bt = b / 3
				part(m, BALL, Vector3.new(3.0 - bt * 0.9, 3.4 - bt * 1.0, 3.0 - bt * 0.9),
					CFrame.new(root + Vector3.new(math.cos(a) * (2.2 + bt * 4.4), -bt * 3.0 - bt * bt * 1.6, math.sin(a) * (2.2 + bt * 4.4))),
					(b == 0) and FRUIT_D or FRUIT, FABRIC)
			end
			part(m, BALL, Vector3.new(2.2, 2.6, 2.2), CFrame.new(root + Vector3.new(math.cos(a) * 3.4, 0.8, math.sin(a) * 3.4)), FRUIT_L, FABRIC)
		end
	end
	local bell = hang + Vector3.new(0, -22, 0)
	for i = 0, 4 do
		local t = i / 5
		part(m, BALL, Vector3.new(9 - t * 5, 12 - t * 5, 9 - t * 5), CFrame.new(bell + Vector3.new(0, -t * 5, 0)),
			(i % 2 == 0) and C(126, 52, 92) or C(96, 34, 70), FABRIC)
	end
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2
		part(m, BALL, Vector3.new(5.4, 1.4, 11),
			CFrame.lookAt(bell + Vector3.new(math.cos(a) * 4.4, 1.4, math.sin(a) * 4.4),
				bell + Vector3.new(math.cos(a) * 12, -3.4, math.sin(a) * 12)), C(148, 62, 104), FABRIC)
	end
end

function Tropics.plants.Pineapple(m)
	local SKIN, SKIN_D, SKIN_L = C(214, 164, 52), C(168, 120, 34), C(238, 200, 96)
	local LEAF, LEAF_D, LEAF_L = C(96, 152, 78), C(64, 116, 60), C(140, 186, 104)
	mound(m, 15, C(150, 130, 96), C(122, 106, 78))

	-- a smooth barrel; the eyes are rounded bosses set in a spiral, not scales
	for i = 0, 8 do
		local t = i / 8
		local r = 13 * math.sin((t * 0.86 + 0.14) * math.pi) ^ 0.42
		part(m, BALL, Vector3.new(r * 2, 5.4, r * 2), CFrame.new(0, 5 + t * 30, 0),
			(i % 2 == 0) and SKIN or SKIN_D, FABRIC)
	end
	for i = 0, 6 do
		local t = i / 6
		local r = 13 * math.sin((t * 0.86 + 0.14) * math.pi) ^ 0.42
		local ring = math.max(5, math.floor(r * 0.66))
		for k = 0, ring - 1 do
			local a = (k / ring) * math.pi * 2 + i * 0.72
			part(m, BALL, Vector3.new(6.4, 5.4, 6.4),
				CFrame.new(math.cos(a) * r * 0.92, 5 + t * 30, math.sin(a) * r * 0.92),
				((i + k) % 3 == 0) and SKIN_L or SKIN, FABRIC)
		end
	end

	-- the crown: long blades curling out, longest at the outside
	local top = Vector3.new(0, 36, 0)
	for ring = 0, 2 do
		local n, ln, lift = 7 - ring * 2, 26 - ring * 7, 0.55 + ring * 0.5
		for k = 0, n - 1 do
			local yaw = (k / n) * math.pi * 2 + ring * 0.5
			local pts = arc(top + Vector3.new(0, ring * 2.4, 0), yaw, ln, ln * lift, ln * 0.42, 4, (k % 2 == 0) and 0.4 or -0.4)
			tube(m, pts, 2.4, 0.8, LEAF_D, LEAF, GRASS)
			blade(m, pts, 6.4, 34, LEAF, LEAF_D, nil, GRASS)
		end
	end
	-- and the rosette skirting the base
	for k = 0, 4 do
		local yaw = (k / 5) * math.pi * 2 + 0.3
		local pts = arc(Vector3.new(0, 4.4, 0), yaw, 21, 5, 4, 3, 0)
		blade(m, pts, 6.0, 26, LEAF_D, LEAF, nil, GRASS)
	end
end

function Tropics.plants.MangoTree(m)
	local BARK, BARK_D, BARK_L = C(112, 84, 62), C(80, 58, 42), C(142, 112, 84)
	local CAN, CAN_D, CAN_L = C(58, 120, 64), C(38, 92, 52), C(96, 158, 82)
	local MANGO, MANGO_D, BLUSH = C(230, 176, 62), C(190, 132, 40), C(214, 78, 54)
	mound(m, 17, C(112, 96, 72), C(88, 76, 58))

	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 1.1) * 5, 4 + t * 30, math.sin(t * 0.7) * 3)
	end
	tube(m, spine, 13, 8.4, BARK, BARK_D, WOOD)
	local fork = spine[9]
	local tips = {}
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.4
		local mid = fork + Vector3.new(math.cos(a) * 9, 8, math.sin(a) * 9)
		local tip = mid + Vector3.new(math.cos(a) * 11, 7, math.sin(a) * 11)
		tube(m, { fork, mid, tip }, 6.4, 3.0, BARK_D, BARK_L, WOOD)
		tips[#tips + 1] = tip
	end

	-- canopy masses first, then individual leaves on the skin of them
	local r = Random.new(2410)
	for _, tip in ipairs(tips) do
		part(m, BALL, Vector3.new(24, 18, 24), CFrame.new(tip + Vector3.new(0, 4, 0)), CAN, GRASS)
		part(m, BALL, Vector3.new(17, 13, 17), CFrame.new(tip + Vector3.new(r:NextNumber(-5, 5), 9, r:NextNumber(-5, 5))), CAN_D, GRASS)
	end
	part(m, BALL, Vector3.new(34, 22, 34), CFrame.new(0, 52, 0), CAN, GRASS)
	part(m, BALL, Vector3.new(24, 16, 24), CFrame.new(4, 58, -3), CAN_L, GRASS)
	for _ = 1, 78 do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 1.0)
		local rad = r:NextNumber(19, 28)
		local at = Vector3.new(math.cos(a) * math.cos(e) * rad, 50 + math.sin(e) * 16, math.sin(a) * math.cos(e) * rad)
		local out = Vector3.new(math.cos(a) * 6, r:NextNumber(-4, 1), math.sin(a) * 6)
		local cf = CFrame.lookAt(at, at + out)
		part(m, BALL, Vector3.new(3.6, 1.1, 13), cf, (r:NextNumber() > 0.5) and CAN_L or CAN, GRASS)
		part(m, BALL, Vector3.new(2.6, 0.7, 10), cf * CFrame.new(0, -0.8, 0), CAN_D, GRASS)
	end
	-- a few leaves on the lower boughs so the crown is not a floating ball
	for _ = 1, 22 do
		local a = r:NextNumber(0, math.pi * 2)
		local rad = r:NextNumber(11, 19)
		local at = Vector3.new(math.cos(a) * rad, r:NextNumber(34, 44), math.sin(a) * rad)
		part(m, BALL, Vector3.new(3.4, 1.0, 12), CFrame.lookAt(at, at + Vector3.new(math.cos(a) * 5, -4, math.sin(a) * 5)),
			(r:NextNumber() > 0.5) and CAN or CAN_D, GRASS)
	end

	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.5
		local hangFrom = Vector3.new(math.cos(a) * 20, 46, math.sin(a) * 20)
		local at = hangFrom + Vector3.new(0, -13 - (k % 2) * 4, 0)
		tube(m, { hangFrom, at + Vector3.new(0, 5, 0) }, 1.4, 1.1, CAN_D, CAN_D, GRASS)
		part(m, BALL, Vector3.new(9.4, 12, 8.0), CFrame.new(at) * CFrame.Angles(0, -a, math.rad(14)), MANGO, FABRIC)
		part(m, BALL, Vector3.new(7.4, 9.4, 6.4), CFrame.new(at + Vector3.new(0, -1.4, 0)) * CFrame.Angles(0, -a, math.rad(14)), MANGO_D, FABRIC)
		part(m, BALL, Vector3.new(6.0, 7.4, 5.0), CFrame.new(at + Vector3.new(math.cos(a) * 1.6, 2.2, math.sin(a) * 1.6)) * CFrame.Angles(0, -a, math.rad(14)), BLUSH, FABRIC)
	end
end

function Tropics.plants.PapayaTree(m)
	local TRUNK, TRUNK_D, SCAR = C(146, 152, 118), C(112, 118, 90), C(176, 180, 146)
	local LEAF, LEAF_D, STALKC = C(72, 146, 78), C(48, 110, 60), C(120, 154, 92)
	local PAP, PAP_D, PAP_L = C(190, 196, 96), C(150, 158, 68), C(232, 200, 96)
	mound(m, 15, C(118, 102, 78), C(94, 82, 62))

	-- a papaya trunk never branches; the leaf scars ring it all the way up
	local spine = {}
	for i = 0, 9 do
		local t = i / 9
		spine[i + 1] = Vector3.new(math.sin(t * 0.9) * 3, 4 + t * 42, 0)
	end
	tube(m, spine, 9.4, 6.0, TRUNK, TRUNK_D, WOOD)
	for i = 2, 10 do
		local d = 9.4 + (6.0 - 9.4) * ((i - 1) / 9)
		part(m, BALL, Vector3.new(d + 1.0, 0.9, d + 1.0), CFrame.new(spine[i]), SCAR, WOOD)
		-- the crescent left where a petiole dropped off, not a full collar
		part(m, BALL, Vector3.new(3.4, 1.6, 2.2),
			CFrame.new(spine[i] + Vector3.new(math.cos(i * 2.1) * d * 0.5, 0.6, math.sin(i * 2.1) * d * 0.5)), TRUNK_D, WOOD)
	end
	local crown = spine[10]
	part(m, BALL, Vector3.new(12, 8, 12), CFrame.new(crown), TRUNK, WOOD)

	-- palmate leaves: five lobes off a hub at the end of a long petiole
	for k = 0, 5 do
		local yaw = (k / 6) * math.pi * 2 + 0.2
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local hub = crown + dir * 17 + Vector3.new(0, 8 - (k % 2) * 4, 0)
		tube(m, { crown, crown + dir * 9 + Vector3.new(0, 6, 0), hub }, 2.4, 1.6, STALKC, LEAF_D, GRASS)
		part(m, BALL, Vector3.new(6.4, 1.6, 6.4), CFrame.new(hub), LEAF_D, GRASS)
		for l = -2, 2 do
			local ly = yaw + l * 0.42
			local pts = arc(hub, ly, 16 - math.abs(l) * 2.6, 2.4, 6.4, 3, 0)
			tube(m, pts, 1.6, 0.7, LEAF_D, LEAF, GRASS)
			blade(m, pts, 9.4 - math.abs(l) * 1.4, 16, LEAF, LEAF_D, nil, GRASS)
		end
	end

	-- fruit rings the trunk right under the crown, the way papayas actually grow
	for tier = 0, 1 do
		local n = 6 - tier
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + tier * 0.6
			local d = 7.4 - tier * 0.6
			local at = crown + Vector3.new(math.cos(a) * d, -8 - tier * 9, math.sin(a) * d)
			part(m, BALL, Vector3.new(7.4, 9.4, 7.4), CFrame.new(at), (tier == 0) and PAP_L or PAP, FABRIC)
			part(m, BALL, Vector3.new(5.8, 7.0, 5.8), CFrame.new(at + Vector3.new(0, -1.2, 0)), PAP_D, FABRIC)
			tube(m, { at + Vector3.new(0, 5, 0), crown + Vector3.new(math.cos(a) * 3, -5 - tier * 8, math.sin(a) * 3) }, 1.4, 1.2, STALKC, STALKC, GRASS)
		end
	end
end

function Tropics.plants.HibiscusBush(m)
	local WOODC, WOODC_D = C(104, 82, 62), C(76, 58, 44)
	local LEAF, LEAF_D, LEAF_L = C(46, 118, 58), C(30, 88, 46), C(88, 158, 78)
	local PET, PET_D, THROAT = C(226, 62, 74), C(182, 34, 52), C(248, 176, 96)
	local COL, ANTH = C(240, 118, 128), C(248, 220, 108)
	mound(m, 16, C(108, 94, 72), C(86, 74, 56))

	local tips = {}
	for b = 0, 4 do
		local a = (b / 5) * math.pi * 2 + 0.3
		local base = Vector3.new(math.cos(a) * 3, 4, math.sin(a) * 3)
		local mid = base + Vector3.new(math.cos(a) * 7, 12, math.sin(a) * 7)
		local tip = mid + Vector3.new(math.cos(a) * 8, 11, math.sin(a) * 8)
		tube(m, { base, mid, tip }, 4.4, 2.0, WOODC, WOODC_D, WOOD)
		tips[#tips + 1] = tip
		for s = 0, 1 do
			local sa = a + (s == 0 and 0.7 or -0.7)
			local t2 = mid + Vector3.new(math.cos(sa) * 9, 9, math.sin(sa) * 9)
			tube(m, { mid, t2 }, 2.4, 1.4, WOODC_D, WOODC, WOOD)
			tips[#tips + 1] = t2
		end
	end

	-- ovate leaves scattered over the crown, each one its own blade
	local r = Random.new(2610)
	for _ = 1, 44 do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.3, 1.0)
		local rad = r:NextNumber(9, 17)
		local at = Vector3.new(math.cos(a) * math.cos(e) * rad, 22 + math.sin(e) * 12, math.sin(a) * math.cos(e) * rad)
		local out = Vector3.new(math.cos(a) * 5, r:NextNumber(-2, 2), math.sin(a) * 5)
		part(m, BALL, Vector3.new(5.4, 1.1, 9.4), CFrame.lookAt(at, at + out),
			(r:NextNumber() > 0.5) and LEAF or LEAF_L, GRASS)
		part(m, BALL, Vector3.new(4.0, 0.7, 7.4), CFrame.lookAt(at + Vector3.new(0, -0.8, 0), at + out), LEAF_D, GRASS)
	end

	-- the flowers: five overlapping petals, a lit throat, and the long
	-- staminal column that no other flower on the map has
	for i, tip in ipairs(tips) do
		if i % 2 == 1 or i > 8 then
			local face = CFrame.new(tip) * CFrame.Angles(math.rad(-30), i * 1.1, 0)
			for k = 0, 4 do
				local a = (k / 5) * math.pi * 2
				part(m, BALL, Vector3.new(12, 1.6, 13),
					face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -6.4) * CFrame.Angles(math.rad(-14), 0, 0),
					(k % 2 == 0) and PET or PET_D, FABRIC)
				part(m, BALL, Vector3.new(7.4, 1.0, 8.4),
					face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0.7, -4.4) * CFrame.Angles(math.rad(-14), 0, 0),
					THROAT, FABRIC)
			end
			part(m, BALL, Vector3.new(5.4, 5.4, 5.4), face * CFrame.new(0, 0, 0.6), THROAT, FABRIC)
			local col = face * CFrame.new(0, 0, -0.4)
			tube(m, { col.Position, (face * CFrame.new(0, 0, -11)).Position }, 1.6, 1.2, COL, COL, FABRIC)
			for k = 0, 4 do
				local a = (k / 5) * math.pi * 2
				part(m, BALL, Vector3.new(2.2, 2.2, 2.2),
					face * CFrame.new(math.cos(a) * 1.8, math.sin(a) * 1.8, -11.4), ANTH, FABRIC)
			end
		end
	end
end

function Tropics.plants.CocoaTree(m)
	local BARK, BARK_D, BARK_L = C(92, 70, 54), C(64, 48, 38), C(122, 98, 76)
	local LEAF, LEAF_D, LEAF_N = C(44, 108, 56), C(28, 82, 44), C(126, 74, 62)
	local POD, POD_D, POD_L = C(206, 122, 44), C(160, 82, 30), C(238, 170, 78)
	mound(m, 16, C(96, 82, 62), C(74, 64, 48))

	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 0.8) * 3, 4 + t * 30, 0)
	end
	tube(m, spine, 10, 6.4, BARK, BARK_D, WOOD)
	local fork = spine[9]
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.4
		local mid = fork + Vector3.new(math.cos(a) * 8, 7, math.sin(a) * 8)
		local tip = mid + Vector3.new(math.cos(a) * 10, 5, math.sin(a) * 10)
		tube(m, { fork, mid, tip }, 5.0, 2.4, BARK_D, BARK_L, WOOD)
	end

	-- cocoa leaves are long and hang straight down; new ones flush red
	local r = Random.new(2710)
	for _ = 1, 40 do
		local a = r:NextNumber(0, math.pi * 2)
		local rad = r:NextNumber(9, 21)
		local at = Vector3.new(math.cos(a) * rad, r:NextNumber(36, 48), math.sin(a) * rad)
		local out = Vector3.new(math.cos(a) * 4, -9, math.sin(a) * 4)
		local tone = r:NextNumber()
		local cf = CFrame.lookAt(at, at + out)
		part(m, BALL, Vector3.new(8.4, 1.2, 18), cf,
			(tone > 0.85) and LEAF_N or ((tone > 0.5) and LEAF or LEAF_D), GRASS)
		part(m, BALL, Vector3.new(6.0, 0.7, 14), cf * CFrame.new(0, -0.8, 0), LEAF_D, GRASS)
	end

	-- cauliflory: the pods grow straight out of the trunk, and that is the
	-- single detail that makes a cocoa tree unmistakable
	for i = 0, 8 do
		local a = i * 1.32
		local y = 9 + i * 3.4
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local base = Vector3.new(dir.X * 4.4, y, dir.Z * 4.4)
		local at = base + dir * 7.4 + Vector3.new(0, -3.4, 0)
		tube(m, { base, at + Vector3.new(0, 4, 0) }, 2.2, 1.6, BARK_L, BARK_D, WOOD)
		local face = CFrame.lookAt(at, at + dir + Vector3.new(0, -0.9, 0))
		part(m, BALL, Vector3.new(5.4, 5.0, 11), face, (i % 3 == 0) and POD_D or POD, FABRIC)
		part(m, BALL, Vector3.new(4.0, 3.6, 8.0), face * CFrame.new(0, 0.6, 0), POD_L, FABRIC)
		-- the smooth ridges every cocoa pod carries
		for k = 0, 5 do
			local ra = (k / 6) * math.pi * 2
			part(m, BALL, Vector3.new(1.3, 1.3, 9.8),
				face * CFrame.new(math.cos(ra) * 2.3, math.sin(ra) * 2.1, 0), POD_D, FABRIC)
		end
		part(m, BALL, Vector3.new(1.8, 1.8, 2.6), face * CFrame.new(0, 0, -5.4), POD_D, FABRIC)
	end
	-- and the tiny flowers, also straight off the bark
	for i = 0, 9 do
		local a = i * 0.9 + 0.4
		local y = 7 + (i % 5) * 5
		local at = Vector3.new(math.cos(a) * 5.4, y, math.sin(a) * 5.4)
		for k = 0, 4 do
			local pa = (k / 5) * math.pi * 2
			part(m, BALL, Vector3.new(2.4, 0.7, 3.0),
				CFrame.lookAt(at, at + Vector3.new(math.cos(a), 0, math.sin(a))) * CFrame.Angles(0, 0, pa) * CFrame.new(0, 1.6, 0),
				C(248, 226, 200), FABRIC)
		end
		part(m, BALL, Vector3.new(1.6, 1.6, 1.6), CFrame.new(at + Vector3.new(math.cos(a) * 0.8, 0, math.sin(a) * 0.8)), C(226, 158, 96), FABRIC)
	end
end

function Tropics.plants.DragonfruitCactus(m)
	local POST, POST_D = C(122, 98, 74), C(92, 72, 54)
	local STEM, STEM_D, STEM_L = C(64, 138, 78), C(42, 106, 62), C(112, 178, 104)
	local SKIN, SKIN_D, SCALE = C(214, 44, 84), C(168, 24, 66), C(112, 190, 92)
	local GLOWC = C(255, 118, 158)
	mound(m, 17, C(150, 128, 96), C(122, 104, 78))

	-- a post to climb, since a dragonfruit cactus cannot hold itself up
	tube(m, { Vector3.new(0, 3, 0), Vector3.new(0, 26, 0), Vector3.new(0, 46, 0) }, 7.4, 6.4, POST, POST_D, WOOD)
	part(m, BALL, Vector3.new(10, 4.4, 10), CFrame.new(0, 46.6, 0), POST_D, WOOD)

	-- three stems spiralling up it, each a smooth three-ridged rope
	for s = 0, 2 do
		local phase = (s / 3) * math.pi * 2
		local pts = {}
		for i = 0, 12 do
			local t = i / 12
			local a = phase + t * 3.1
			local rad = 7.4 + math.sin(t * 5) * 0.9
			pts[i + 1] = Vector3.new(math.cos(a) * rad, 4 + t * 44, math.sin(a) * rad)
		end
		tube(m, pts, 6.4, 5.0, STEM, STEM_D, GRASS)
		for i = 2, 13 do
			local at = pts[i]
			local ahead = pts[math.min(i + 1, 13)]
			local cf = (ahead - at).Magnitude > 0.01 and CFrame.lookAt(at, ahead) or CFrame.new(at)
			for k = 0, 2 do
				local ra = (k / 3) * math.pi * 2 + i * 0.3
				part(m, BALL, Vector3.new(2.2, 2.2, 6.4), cf * CFrame.new(math.cos(ra) * 2.8, math.sin(ra) * 2.8, 0), STEM_L, GRASS)
			end
		end
		-- the arms that flop back over once a stem passes the top
		local top = pts[13]
		local droop = { top, top + Vector3.new(math.cos(phase) * 7, 4, math.sin(phase) * 7),
			top + Vector3.new(math.cos(phase) * 14, -4, math.sin(phase) * 14),
			top + Vector3.new(math.cos(phase) * 17, -15, math.sin(phase) * 17) }
		tube(m, droop, 5.4, 3.4, STEM, STEM_D, GRASS)
	end

	-- fruit: smooth body, scales that curl back off it, lit from inside
	local spots = { { 0.6, 40 }, { 2.7, 33 }, { 4.6, 44 }, { 5.6, 27 } }
	for i, sp in ipairs(spots) do
		local a, y = sp[1], sp[2]
		local at = Vector3.new(math.cos(a) * 15, y, math.sin(a) * 15)
		part(m, BALL, Vector3.new(12, 15, 12), CFrame.new(at), SKIN, FABRIC)
		part(m, BALL, Vector3.new(9.4, 11, 9.4), CFrame.new(at + Vector3.new(0, -1.6, 0)), SKIN_D, FABRIC)
		for k = 0, 8 do
			local sa = (k / 9) * math.pi * 2
			local e = (k % 3) * 0.55 - 0.5
			local dir = Vector3.new(math.cos(sa) * math.cos(e), math.sin(e), math.sin(sa) * math.cos(e))
			local root = at + dir * 5.4
			part(m, BALL, Vector3.new(3.4, 1.6, 9.4),
				CFrame.lookAt(root + dir * 3.4 + Vector3.new(0, 1.6, 0), root + dir * 8 + Vector3.new(0, 4.4, 0)),
				(k % 2 == 0) and SCALE or C(88, 162, 74), FABRIC)
		end
		if i == 1 then
			local core = part(m, BALL, Vector3.new(8.4, 10, 8.4), CFrame.new(at), GLOWC, NEON)
			core.Transparency = 0.42
			glow(core, GLOWC, 26, 1.5)
		end
	end

	-- the night bloom, the largest flower in the biome
	local bat = Vector3.new(math.cos(1.7) * 15, 47, math.sin(1.7) * 15)
	local face = CFrame.new(bat) * CFrame.Angles(math.rad(-38), 1.7, 0)
	for ring = 0, 1 do
		local n, ln, wd = 8 - ring * 2, 17 - ring * 4, 5.4 - ring * 1.4
		for k = 0, n - 1 do
			local pa = (k / n) * math.pi * 2 + ring * 0.4
			part(m, BALL, Vector3.new(wd, 1.4, ln),
				face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, ring * 1.4, -ln * 0.5) * CFrame.Angles(math.rad(-16 - ring * 10), 0, 0),
				(ring == 0) and C(238, 232, 206) or C(252, 250, 240), FABRIC)
		end
	end
	for k = 0, 11 do
		local pa = (k / 12) * math.pi * 2
		part(m, BALL, Vector3.new(1.2, 1.2, 7.4), face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -3.4) * CFrame.Angles(math.rad(-30), 0, 0), C(246, 226, 148), FABRIC)
	end
	part(m, BALL, Vector3.new(5.4, 5.4, 5.4), face * CFrame.new(0, 0, -1.4), C(250, 238, 190), FABRIC)
end

return Tropics
