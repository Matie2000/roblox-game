--!nonstrict
-- Biome 6: mushroom grove. Bioluminescence becomes the theme rather than a
-- one-slot treat: most plants here carry some Neon. Only the rarest gets an
-- actual light source, so the biome still has a peak.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, glow, canopy, petals, stem = Common.husk, Common.glow, Common.canopy, Common.petals, Common.stem
local C = Common.C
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

-- Damp forest floor. Every mushroom stands on one, so nothing sprouts from air.
local function loam(m, rx, seed, mossy)
	part(m, BALL, Vector3.new(rx * 2, rx * 0.7, rx * 1.9), CFrame.new(0, rx * 0.24, 0), LOAM, SLATE)
	pixels(m, 0, rx * 0.26, 0, rx * 0.9, rx * 0.18, rx * 0.9, 12, rx * 0.2,
		mossy and { LOAM_D, C(86, 118, 78) } or { LOAM_D, C(96, 82, 92) }, seed, SLATE)
end

-- Cap with gills underneath and a skirt where it meets the stem.
local function cap(m, x, y, z, dia, height, top, topD, spots, seed)
	part(m, BALL, Vector3.new(dia, height, dia), CFrame.new(x, y, z), top, FABRIC)
	part(m, BALL, Vector3.new(dia * 0.78, height * 0.55, dia * 0.78), CFrame.new(x, y + height * 0.28, z), topD, FABRIC)
	for k = 0, 11 do
		local a = (k / 12) * math.pi * 2
		part(m, BLOCK, Vector3.new(dia * 0.42, 0.8, 2.0),
			CFrame.new(x + math.cos(a) * dia * 0.26, y - height * 0.34, z + math.sin(a) * dia * 0.26) * CFrame.Angles(0, -a, 0),
			GILL, FABRIC)
	end
	if spots then
		local r = Random.new(seed)
		for _ = 1, 7 do
			local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(1, dia * 0.34)
			part(m, BALL, Vector3.new(dia * 0.13, height * 0.16, dia * 0.13),
				CFrame.new(x + math.cos(a) * d, y + height * 0.44, z + math.sin(a) * d), spots, FABRIC)
		end
	end
end

----------------------------------------------------------------
-- Seeds. Spore capsules: soft, damp, most of them faintly lit.
----------------------------------------------------------------

local function sporeSeed(m, base, baseD, accent, glowCol, seed, tuft)
	part(m, BALL, Vector3.new(10, 12, 10), CFrame.new(0, 6.4, 0), baseD, FABRIC)
	husk(m, 6.4, 5.4, 4.6, 4.6, 7, 2.3, function(t, lit)
		if t > 0.62 then return accent end
		return (lit > 0.3) and base or baseD
	end, seed)
	if glowCol then
		local core = part(m, BALL, Vector3.new(5.0, 5.4, 5.0), CFrame.new(0, 6.6, 0), glowCol, NEON)
		core.Transparency = 0.5
	end
	if tuft then
		pixels(m, 0, 12.6, 0, 3.4, 2.2, 3.4, 12, 1.2, { accent, base }, seed + 1, FABRIC)
	end
end

function Mushroom.seeds.ButtonSpore(m)
	sporeSeed(m, C(206, 190, 172), C(158, 142, 126), C(228, 216, 200), nil, 6101, true)
end

function Mushroom.seeds.ToadstoolSpore(m)
	sporeSeed(m, C(198, 62, 58), C(148, 36, 38), C(246, 236, 226), nil, 6201)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		part(m, BALL, Vector3.new(2.2, 1.6, 2.2), CFrame.new(math.cos(a) * 3.4, 11.6, math.sin(a) * 3.4), C(248, 240, 232), FABRIC)
	end
end

function Mushroom.seeds.ShelfSpore(m)
	local A, B = C(168, 128, 84), C(120, 86, 54)
	-- flat and layered, the way a bracket fungus grows
	for i = 0, 3 do
		part(m, BALL, Vector3.new(13 - i * 2.2, 2.8, 9 - i * 1.4), CFrame.new(0, 3 + i * 3.0, 0), (i % 2 == 0) and A or B, FABRIC)
		part(m, BALL, Vector3.new(11 - i * 2.0, 1.2, 7.4 - i * 1.2), CFrame.new(0, 2.2 + i * 3.0, 0), C(228, 216, 198), FABRIC)
	end
	pixels(m, 0, 8, 0, 5.4, 4.4, 4.0, 10, 1.4, { A, B }, 6301, FABRIC)
end

function Mushroom.seeds.PuffballSpore(m)
	local A, B, DUST = C(214, 206, 186), C(166, 158, 140), C(120, 110, 118)
	part(m, BALL, Vector3.new(13, 12, 13), CFrame.new(0, 6.4, 0), B, FABRIC)
	husk(m, 6.4, 5.0, 5.8, 5.8, 6, 2.6, function(_, lit) return (lit > 0.3) and A or B end, 6401)
	-- already venting spores from the crown
	part(m, CYL, Vector3.new(1.4, 4.4, 4.4), CFrame.new(0, 12.4, 0) * CFrame.Angles(0, 0, math.rad(90)), DUST, FABRIC)
	local r = Random.new(6402)
	for i = 1, 10 do
		local d = r:NextNumber(1.2, 2.6)
		local p = part(m, BALL, Vector3.new(d, d, d),
			CFrame.new(r:NextNumber(-3, 3), 13.4 + i * 0.9, r:NextNumber(-3, 3)), DUST, FABRIC)
		p.Transparency = 0.25 + i * 0.05
	end
end

function Mushroom.seeds.CoralSpore(m)
	local A, B = C(232, 178, 126), C(190, 132, 82)
	part(m, BALL, Vector3.new(9, 9, 9), CFrame.new(0, 4.6, 0), B, FABRIC)
	husk(m, 4.6, 3.6, 4.0, 4.0, 5, 2.2, function(_, lit) return (lit > 0.3) and A or B end, 6501)
	-- branching antlers already forming
	local function fork(from, dir, len, dia, depth)
		if depth > 3 then return end
		local to = from + dir * len
		limb(m, from, to, dia, (depth % 2 == 0) and A or B, FABRIC)
		for _, turn in ipairs({ -0.5, 0.5 }) do
			fork(to, Vector3.new(dir.X * math.cos(turn) - dir.Z * math.sin(turn), dir.Y * 0.92,
				dir.X * math.sin(turn) + dir.Z * math.cos(turn)).Unit, len * 0.7, dia * 0.75, depth + 1)
		end
	end
	fork(Vector3.new(0, 8, 0), Vector3.new(0.2, 1, 0).Unit, 4.4, 2.2, 0)
end

function Mushroom.seeds.GlowSpore(m)
	sporeSeed(m, C(96, 190, 176), C(58, 138, 132), C(178, 246, 226), C(140, 250, 220), 6601, true)
end

function Mushroom.seeds.TowerSpore(m)
	local A, B = C(146, 108, 178), C(102, 68, 132)
	-- a tall stacked capsule: this one grows into a tower
	for i = 0, 4 do
		local w = 11 - i * 1.5
		part(m, CYL, Vector3.new(4.0, w, w), CFrame.new(0, 2.4 + i * 3.6, 0) * CFrame.Angles(0, 0, math.rad(90)),
			(i % 2 == 0) and A or B, FABRIC)
	end
	husk(m, 10, 8.4, 4.4, 4.4, 8, 2.0, function(t, lit)
		if t > 0.7 then return C(206, 176, 232) end
		return (lit > 0.3) and A or B
	end, 6701)
	local core = part(m, BALL, Vector3.new(4.4, 12, 4.4), CFrame.new(0, 10, 0), C(212, 156, 250), NEON)
	core.Transparency = 0.58
end

function Mushroom.seeds.LanternSpore(m)
	-- rarest of the grove: a capsule that is already a lamp
	local A, B, LIGHT = C(78, 92, 126), C(48, 58, 88), C(160, 230, 255)
	local shell = part(m, BALL, Vector3.new(13, 15, 13), CFrame.new(0, 7.6, 0), C(150, 196, 236), GLASS)
	shell.Transparency, shell.Reflectance = 0.5, 0.24
	part(m, BALL, Vector3.new(7.4, 8.4, 7.4), CFrame.new(0, 7.4, 0), B, FABRIC)
	husk(m, 7.4, 5.4, 4.2, 4.2, 6, 2.2, function(_, lit) return (lit > 0.3) and A or B end, 6801)
	local core = part(m, BALL, Vector3.new(6.0, 6.4, 6.0), CFrame.new(0, 7.4, 0), LIGHT, NEON)
	core.Transparency = 0.26
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		part(m, BLOCK, Vector3.new(1.0, 6.4, 1.0), CFrame.new(math.cos(a) * 4.6, 14.4, math.sin(a) * 4.6)
			* CFrame.Angles(math.cos(a) * 0.26, -a, math.sin(a) * 0.26), A, FABRIC)
		part(m, BALL, Vector3.new(2.4, 2.4, 2.4), CFrame.new(math.cos(a) * 5.4, 17.6, math.sin(a) * 5.4), LIGHT, NEON)
	end
end

----------------------------------------------------------------
-- Plants
----------------------------------------------------------------

function Mushroom.plants.ButtonCap(m)
	loam(m, 12, 6110, true)
	local r = Random.new(6111)
	for i = 1, 7 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 8)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(8, 17)
		local dia = r:NextNumber(9, 15)
		part(m, CYL, Vector3.new(h, dia * 0.34, dia * 0.34), CFrame.new(x, h * 0.5 + 2, z) * CFrame.Angles(0, 0, math.rad(90)), STEM_C, FABRIC)
		part(m, BALL, Vector3.new(dia * 0.55, dia * 0.3, dia * 0.55), CFrame.new(x, 3.4, z), STEM_D, FABRIC)
		cap(m, x, h + 2, z, dia, dia * 0.62, C(224, 212, 194), C(196, 182, 164), nil, 0)
	end
end

function Mushroom.plants.Toadstool(m)
	loam(m, 13, 6210, true)
	local shrooms = { { 0, 0, 26, 22 }, { -10, 7, 17, 15 }, { 9, -8, 14, 12 }, { 6, 9, 11, 10 } }
	for i, s in ipairs(shrooms) do
		local x, z, h, dia = s[1], s[2], s[3], s[4]
		for seg = 0, 3 do
			part(m, CYL, Vector3.new(h / 3.4, dia * 0.3 - seg * 0.5, dia * 0.3 - seg * 0.5),
				CFrame.new(x, 2.4 + seg * h / 4, z) * CFrame.Angles(0, 0, math.rad(90)),
				(seg % 2 == 0) and STEM_C or STEM_D, FABRIC)
		end
		part(m, BALL, Vector3.new(dia * 0.62, dia * 0.26, dia * 0.62), CFrame.new(x, 3.4, z), STEM_D, FABRIC)
		-- the ring a toadstool leaves on its stem
		part(m, CYL, Vector3.new(1.4, dia * 0.46, dia * 0.46), CFrame.new(x, h * 0.66, z) * CFrame.Angles(0, 0, math.rad(90)), C(240, 232, 220), FABRIC)
		cap(m, x, h, z, dia, dia * 0.66, C(202, 58, 56), C(166, 36, 40), C(248, 242, 234), 6220 + i)
	end
end

function Mushroom.plants.ShelfFungus(m)
	local A, B, EDGE = C(172, 130, 84), C(126, 90, 54), C(232, 220, 198)
	-- a rotting stump, and brackets stepping up it
	for i = 0, 4 do
		part(m, CYL, Vector3.new(7.4, 15 - i * 0.9, 15 - i * 0.9), CFrame.new(0, 3.4 + i * 6.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
			(i % 2 == 0) and C(96, 78, 62) or C(72, 58, 46), WOOD)
	end
	part(m, BALL, Vector3.new(20, 7, 20), CFrame.new(0, 2.6, 0), C(72, 58, 46), WOOD)
	pixels(m, 0, 32, 0, 7.4, 2.0, 7.4, 10, 2.6, { C(86, 118, 78), C(96, 78, 62) }, 6310, GRASS)
	local r = Random.new(6311)
	for i = 1, 9 do
		local a = r:NextNumber(0, math.pi * 2)
		local y = r:NextNumber(6, 30)
		local w = r:NextNumber(9, 17)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local c = dir * 7.4 + Vector3.new(0, y, 0)
		part(m, BALL, Vector3.new(w, 2.8, w * 0.7), CFrame.new(c) * CFrame.Angles(0, -a, math.rad(-10)), (i % 2 == 0) and A or B, FABRIC)
		part(m, BALL, Vector3.new(w * 0.82, 1.2, w * 0.56), CFrame.new(c + Vector3.new(0, -1.6, 0)) * CFrame.Angles(0, -a, math.rad(-10)), EDGE, FABRIC)
		-- growth bands across the bracket
		for k = 1, 3 do
			part(m, BALL, Vector3.new(w - k * 2.4, 3.0, w * 0.7 - k * 1.6), CFrame.new(c + dir * (k * 0.8)) * CFrame.Angles(0, -a, math.rad(-10)),
				(k % 2 == 0) and A or C(198, 160, 108), FABRIC)
		end
	end
end

function Mushroom.plants.Puffball(m)
	local A, B, DUST = C(220, 212, 192), C(170, 162, 144), C(132, 122, 130)
	loam(m, 14, 6410, true)
	local balls = { { 0, 0, 20, 1.0 }, { -12, 6, 13, 0.68 }, { 10, -9, 11, 0.56 }, { 5, 11, 9, 0.46 } }
	for i, b in ipairs(balls) do
		local x, z, dia, s = b[1], b[2], b[3], b[4]
		part(m, BALL, Vector3.new(dia, dia * 0.92, dia), CFrame.new(x, dia * 0.46 + 2, z), A, FABRIC)
		part(m, BALL, Vector3.new(dia * 0.66, dia * 0.34, dia * 0.66), CFrame.new(x, 2.6, z), B, FABRIC)
		pixels(m, x, dia * 0.46 + 2, z, dia * 0.46, dia * 0.4, dia * 0.46, 12, dia * 0.1, { B, C(238, 232, 216) }, 6420 + i, FABRIC)
		-- the biggest one is venting
		if i == 1 then
			part(m, CYL, Vector3.new(2.0, 6.4, 6.4), CFrame.new(x, dia + 2, z) * CFrame.Angles(0, 0, math.rad(90)), DUST, FABRIC)
			local r = Random.new(6430)
			for k = 1, 14 do
				local d = r:NextNumber(2.2, 5.4)
				local p = part(m, BALL, Vector3.new(d, d, d),
					CFrame.new(x + r:NextNumber(-6, 6), dia + 4 + k * 2.2, z + r:NextNumber(-6, 6)), DUST, FABRIC)
				p.Transparency = 0.3 + k * 0.045
			end
		end
	end
end

function Mushroom.plants.CoralFungus(m)
	local A, B, TIP = C(238, 186, 132), C(196, 138, 84), C(252, 224, 186)
	loam(m, 13, 6510, true)
	local function fork(from, dir, len, dia, depth, seed)
		if depth > 4 or len < 2.5 then return end
		local to = from + dir * len
		limb(m, from, to, dia, (depth % 2 == 0) and A or B, FABRIC)
		if depth >= 3 then
			part(m, BALL, Vector3.new(dia * 1.5, dia * 2.0, dia * 1.5), CFrame.new(to), TIP, FABRIC)
		end
		local r = Random.new(seed)
		for _, turn in ipairs({ -0.46, 0.46 }) do
			local nd = Vector3.new(
				dir.X * math.cos(turn) - dir.Z * math.sin(turn),
				dir.Y * r:NextNumber(0.85, 1.0),
				dir.X * math.sin(turn) + dir.Z * math.cos(turn)).Unit
			fork(to, nd, len * 0.72, dia * 0.78, depth + 1, seed + depth + 1)
		end
	end
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2
		fork(Vector3.new(math.cos(a) * 4, 3, math.sin(a) * 4), Vector3.new(math.cos(a) * 0.25, 1, math.sin(a) * 0.25).Unit,
			9, 3.0, 0, 6520 + k * 17)
	end
end

function Mushroom.plants.GlowCap(m)
	local A, B, LIGHT, GILLC = C(64, 148, 142), C(40, 104, 106), C(150, 250, 224), C(196, 250, 236)
	loam(m, 14, 6610, true)
	local shrooms = { { 0, 0, 30, 24 }, { -12, 8, 20, 16 }, { 11, -9, 16, 13 }, { 7, 12, 12, 10 } }
	for i, s in ipairs(shrooms) do
		local x, z, h, dia = s[1], s[2], s[3], s[4]
		for seg = 0, 3 do
			part(m, CYL, Vector3.new(h / 3.4, dia * 0.26 - seg * 0.4, dia * 0.26 - seg * 0.4),
				CFrame.new(x, 2.4 + seg * h / 4, z) * CFrame.Angles(0, 0, math.rad(90)),
				(seg % 2 == 0) and C(212, 232, 226) or C(176, 200, 196), FABRIC)
		end
		part(m, BALL, Vector3.new(dia * 0.6, dia * 0.24, dia * 0.6), CFrame.new(x, 3.2, z), B, FABRIC)
		cap(m, x, h, z, dia, dia * 0.6, A, B, nil, 0)
		-- the gills are what light up
		local ring = part(m, CYL, Vector3.new(1.6, dia * 0.72, dia * 0.72),
			CFrame.new(x, h - dia * 0.2, z) * CFrame.Angles(0, 0, math.rad(90)), LIGHT, NEON)
		ring.Transparency = 0.35
		for k = 0, 9 do
			local a = (k / 10) * math.pi * 2
			part(m, BLOCK, Vector3.new(dia * 0.3, 0.9, 1.6),
				CFrame.new(x + math.cos(a) * dia * 0.26, h - dia * 0.22, z + math.sin(a) * dia * 0.26) * CFrame.Angles(0, -a, 0),
				GILLC, NEON)
		end
	end
	-- spores drifting up between the caps
	local r = Random.new(6620)
	for i = 1, 12 do
		local p = part(m, BALL, Vector3.new(1.6, 1.6, 1.6),
			CFrame.new(r:NextNumber(-14, 14), r:NextNumber(8, 36), r:NextNumber(-14, 14)), LIGHT, NEON)
		p.Transparency = 0.35
	end
end

function Mushroom.plants.SporeTower(m)
	local A, B, RIM, LIGHT = C(134, 96, 172), C(94, 60, 126), C(206, 176, 232), C(212, 156, 250)
	loam(m, 15, 6710, true)
	-- a stack of tiered caps, each smaller than the one below
	local y = 3
	for tier = 0, 5 do
		local dia = 30 - tier * 4.4
		local hgt = 9 - tier * 0.9
		part(m, CYL, Vector3.new(hgt, dia * 0.34, dia * 0.34), CFrame.new(0, y + hgt * 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
			(tier % 2 == 0) and RIM or C(178, 152, 200), FABRIC)
		y = y + hgt
		part(m, BALL, Vector3.new(dia, dia * 0.38, dia), CFrame.new(0, y, 0), (tier % 2 == 0) and A or B, FABRIC)
		part(m, BALL, Vector3.new(dia * 0.72, dia * 0.2, dia * 0.72), CFrame.new(0, y + dia * 0.12, 0), RIM, FABRIC)
		local ring = part(m, CYL, Vector3.new(1.2, dia * 0.82, dia * 0.82), CFrame.new(0, y - dia * 0.13, 0) * CFrame.Angles(0, 0, math.rad(90)), LIGHT, NEON)
		ring.Transparency = 0.45
		for k = 0, 11 do
			local a = (k / 12) * math.pi * 2
			part(m, BLOCK, Vector3.new(dia * 0.26, 0.9, 1.8),
				CFrame.new(math.cos(a) * dia * 0.3, y - dia * 0.14, math.sin(a) * dia * 0.3) * CFrame.Angles(0, -a, 0), C(226, 206, 244), FABRIC)
		end
		y = y + 1.4
	end
	part(m, BALL, Vector3.new(9, 9, 9), CFrame.new(0, y + 3, 0), RIM, FABRIC)
	local r = Random.new(6720)
	for i = 1, 16 do
		local p = part(m, BALL, Vector3.new(r:NextNumber(1.4, 2.6), r:NextNumber(1.4, 2.6), r:NextNumber(1.4, 2.6)),
			CFrame.new(r:NextNumber(-16, 16), r:NextNumber(10, 52), r:NextNumber(-16, 16)), LIGHT, NEON)
		p.Transparency = 0.45
	end
end

function Mushroom.plants.LanternShroom(m)
	-- rarest of the grove: the only one that actually lights the ground
	local STALKC, STALK_D = C(198, 220, 232), C(146, 176, 196)
	local CAPC, CAP_D = C(58, 82, 118), C(36, 54, 84)
	local LIGHT, LIGHT_W = C(150, 232, 255), C(206, 246, 255)
	loam(m, 16, 6810)

	-- a hollow stalk with light leaking through its seams
	for seg = 0, 5 do
		local w = 11 - seg * 0.7
		part(m, CYL, Vector3.new(6.4, w, w), CFrame.new(0, 3.4 + seg * 6.0, 0) * CFrame.Angles(0, 0, math.rad(90)),
			(seg % 2 == 0) and STALKC or STALK_D, FABRIC)
		local seam = part(m, CYL, Vector3.new(1.2, w + 0.8, w + 0.8), CFrame.new(0, 6.4 + seg * 6.0, 0) * CFrame.Angles(0, 0, math.rad(90)), LIGHT, NEON)
		seam.Transparency = 0.4
	end
	part(m, BALL, Vector3.new(22, 8, 22), CFrame.new(0, 3.0, 0), STALK_D, FABRIC)

	-- the cap: dark outside, a furnace underneath
	local capY = 42
	part(m, BALL, Vector3.new(40, 20, 40), CFrame.new(0, capY, 0), CAPC, FABRIC)
	part(m, BALL, Vector3.new(30, 12, 30), CFrame.new(0, capY + 4.4, 0), CAP_D, FABRIC)
	pixels(m, 0, capY + 2, 0, 19, 8.4, 19, 18, 4.0, { CAPC, CAP_D }, 6811, FABRIC)

	local under = part(m, BALL, Vector3.new(34, 8, 34), CFrame.new(0, capY - 5.4, 0), LIGHT, NEON)
	under.Transparency = 0.28
	glow(under, LIGHT, 46, 3.0)
	for k = 0, 17 do
		local a = (k / 18) * math.pi * 2
		part(m, BLOCK, Vector3.new(12, 1.4, 2.6),
			CFrame.new(math.cos(a) * 12, capY - 6.4, math.sin(a) * 12) * CFrame.Angles(0, -a, 0), LIGHT_W, NEON)
	end

	-- smaller lanterns clustered around the base
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.6
		local x, z = math.cos(a) * 17, math.sin(a) * 17
		local h = 12 + (k % 2) * 5
		part(m, CYL, Vector3.new(h, 4.4, 4.4), CFrame.new(x, h * 0.5 + 2, z) * CFrame.Angles(0, 0, math.rad(90)), STALKC, FABRIC)
		part(m, BALL, Vector3.new(14, 7, 14), CFrame.new(x, h + 2, z), CAPC, FABRIC)
		local u = part(m, BALL, Vector3.new(11, 3.0, 11), CFrame.new(x, h - 0.4, z), LIGHT, NEON)
		u.Transparency = 0.3
	end

	-- spores rising through the light
	local r = Random.new(6820)
	for i = 1, 22 do
		local p = part(m, BALL, Vector3.new(r:NextNumber(1.4, 3.0), r:NextNumber(1.4, 3.0), r:NextNumber(1.4, 3.0)),
			CFrame.new(r:NextNumber(-20, 20), r:NextNumber(8, 60), r:NextNumber(-20, 20)), LIGHT_W, NEON)
		p.Transparency = 0.42
	end
end

return Mushroom
