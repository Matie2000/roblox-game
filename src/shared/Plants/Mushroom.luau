--!nonstrict
-- Biome 6: mushroom grove. Bioluminescence becomes the theme rather than a
-- one-slot treat: most plants here carry some Neon. Only the rarest gets an
-- actual light source, so the biome still has a peak.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, glow, canopy, petals, stem = Common.husk, Common.glow, Common.canopy, Common.petals, Common.stem
local C = Common.C
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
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
-----------------------------------------------------------------------------------------------------------------
-- Plants. Smooth language throughout. The grove's step up is light: most of
-- these carry Neon somewhere, and the anatomy is pushed further than any
-- earlier biome — gills, rings, volvas and spore prints are all modelled.
----------------------------------------------------------------

-- Damp forest floor with moss cushions. Nothing here sprouts out of nothing.
local function floor3(m, rx, seed, mossy)
	mound(m, rx, LOAM, LOAM_D, SLATE)
	local r = Random.new(seed)
	for _ = 1, 12 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.25, rx * 0.95)
		local s = r:NextNumber(4, 9)
		part(m, BALL, Vector3.new(s, s * 0.5, s * 0.85),
			CFrame.new(math.cos(a) * d, rx * 0.32, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			mossy and ((r:NextNumber() > 0.5) and C(86, 128, 74) or C(64, 100, 60)) or LOAM_D, GRASS)
	end
end

-- A cap with real gills radiating underneath and a rolled margin.
local function cap2(m, x, y, z, dia, height, top, topD, gill, seed, spots)
	part(m, BALL, Vector3.new(dia, height, dia), CFrame.new(x, y, z), top, FABRIC)
	part(m, BALL, Vector3.new(dia * 0.74, height * 0.62, dia * 0.74), CFrame.new(x, y + height * 0.26, z), topD, FABRIC)
	-- the margin: a thin rim rolled under, which is what stops a cap reading as a ball
	part(m, BALL, Vector3.new(dia * 1.02, height * 0.34, dia * 1.02), CFrame.new(x, y - height * 0.2, z), topD, FABRIC)
	for k = 0, 19 do
		local a = (k / 20) * math.pi * 2
		part(m, BALL, Vector3.new(dia * 0.44, 1.0, 2.4),
			CFrame.new(x + math.cos(a) * dia * 0.26, y - height * 0.36, z + math.sin(a) * dia * 0.26) * CFrame.Angles(0, -a, 0),
			(k % 2 == 0) and gill or topD, FABRIC)
	end
	if spots then
		local r = Random.new(seed)
		for _ = 1, 9 do
			local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(1, dia * 0.34)
			local s = r:NextNumber(dia * 0.09, dia * 0.16)
			part(m, BALL, Vector3.new(s, s * 0.5, s), CFrame.new(x + math.cos(a) * d, y + height * 0.44, z + math.sin(a) * d), spots, FABRIC)
		end
	end
end

-- A stipe: swollen at the base, tapering to the cap, with an annulus.
local function stipe(m, x, z, h, r0, r1, colA, colB, ring, ringCol)
	local pts = {}
	for i = 0, 5 do
		local t = i / 5
		pts[i + 1] = Vector3.new(x + math.sin(t * 1.1) * r0 * 0.2, 3 + t * h, z)
	end
	tube(m, pts, r0 * 2, r1 * 2, colA, colB, FABRIC)
	part(m, BALL, Vector3.new(r0 * 3.0, r0 * 1.8, r0 * 3.0), CFrame.new(x, 3.4, z), colB, FABRIC)
	if ring then
		part(m, BALL, Vector3.new(r1 * 5.4, 2.2, r1 * 5.4), CFrame.new(x, 3 + h * 0.66, z), ringCol or colA, FABRIC)
		part(m, BALL, Vector3.new(r1 * 4.4, 1.4, r1 * 4.4), CFrame.new(x, 3 + h * 0.66 - 1.2, z), colB, FABRIC)
	end
	return pts[6]
end

function Mushroom.plants.ButtonCap(m)
	floor3(m, 16, 6110, true)
	local r = Random.new(6111)
	for i = 1, 9 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 10)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h, dia = r:NextNumber(9, 20), r:NextNumber(10, 17)
		local top = stipe(m, x, z, h, dia * 0.16, dia * 0.13, STEM_C, STEM_D, i % 3 == 0, C(238, 232, 220))
		cap2(m, top.X, top.Y + 1.4, top.Z, dia, dia * 0.62, C(228, 216, 198), C(196, 182, 164), GILL, 0)
	end
	-- a couple still buttoned up, and one knocked over showing its gills
	for k = 0, 2 do
		local a = k * 2.3 + 0.7
		local at = Vector3.new(math.cos(a) * 13, 5.4, math.sin(a) * 13)
		part(m, BALL, Vector3.new(7.4, 8.4, 7.4), CFrame.new(at), C(222, 210, 192), FABRIC)
		part(m, BALL, Vector3.new(5.0, 4.4, 5.0), CFrame.new(at + Vector3.new(0, -3, 0)), STEM_C, FABRIC)
	end
end

function Mushroom.plants.Toadstool(m)
	floor3(m, 17, 6210, true)
	local shrooms = { { 0, 0, 30, 26 }, { -13, 9, 20, 18 }, { 11, -10, 16, 15 }, { 7, 12, 12, 12 }, { -9, -13, 9, 10 } }
	for i, s in ipairs(shrooms) do
		local x, z, h, dia = s[1], s[2], s[3], s[4]
		local top = stipe(m, x, z, h, dia * 0.15, dia * 0.12, STEM_C, STEM_D, true, C(244, 238, 228))
		-- the volva: the ragged cup a fly agaric leaves at its foot
		for k = 0, 6 do
			local a = (k / 7) * math.pi * 2
			part(m, BALL, Vector3.new(3.4, 4.4, 3.4),
				CFrame.new(x + math.cos(a) * dia * 0.2, 5.4, z + math.sin(a) * dia * 0.2) * CFrame.Angles(math.cos(a) * 0.3, -a, math.sin(a) * 0.3),
				C(238, 232, 220), FABRIC)
		end
		cap2(m, top.X, top.Y + 1.4, top.Z, dia, dia * 0.66, C(202, 58, 56), C(166, 36, 40), GILL, 6220 + i, C(248, 242, 234))
	end
end

function Mushroom.plants.ShelfFungus(m)
	local A, B, EDGE = C(172, 130, 84), C(126, 90, 54), C(238, 226, 204)
	local WOODC, WOODC_D = C(96, 78, 62), C(70, 56, 44)
	floor3(m, 16, 6310, true)
	-- a rotting stump, split and softened at the top
	local pts = {}
	for i = 0, 5 do
		local t = i / 5
		pts[i + 1] = Vector3.new(math.sin(t * 0.7) * 2, 3 + t * 34, 0)
	end
	tube(m, pts, 19, 15, WOODC, WOODC_D, WOOD)
	part(m, BALL, Vector3.new(24, 8, 24), CFrame.new(0, 3.4, 0), WOODC_D, WOOD)
	part(m, BALL, Vector3.new(17, 7, 17), CFrame.new(1.4, 37, 0), C(72, 58, 46), WOOD)
	local r = Random.new(6311)
	for _ = 1, 10 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 7)
		part(m, BALL, Vector3.new(r:NextNumber(5, 9), 2.6, r:NextNumber(5, 9)),
			CFrame.new(math.cos(a) * d, 38.4, math.sin(a) * d), (r:NextNumber() > 0.5) and C(86, 128, 74) or C(64, 100, 60), GRASS)
	end
	-- brackets stepping up the trunk, each with growth bands and a pale rim
	for i = 1, 18 do
		local a = i * 1.42
		local y = 6 + i * 1.8
		local w = r:NextNumber(14, 24)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local c = dir * 8.4 + Vector3.new(0, y, 0)
		local cf = CFrame.new(c) * CFrame.Angles(0, -a, math.rad(-9))
		part(m, BALL, Vector3.new(w, 3.4, w * 0.72), cf, (i % 2 == 0) and A or B, FABRIC)
		for k = 1, 4 do
			part(m, BALL, Vector3.new(w - k * 2.8, 3.6, w * 0.72 - k * 1.8), cf * CFrame.new(0, 0.3, k * 0.8),
				(k % 2 == 0) and A or C(198, 160, 108), FABRIC)
		end
		part(m, BALL, Vector3.new(w * 0.96, 1.4, w * 0.64), cf * CFrame.new(0, -1.6, -1.4), EDGE, FABRIC)
		-- the pore surface underneath, which is what a bracket has instead of gills
		part(m, BALL, Vector3.new(w * 0.82, 1.0, w * 0.56), cf * CFrame.new(0, -2.2, 0), C(228, 214, 186), FABRIC)
	end
end

function Mushroom.plants.Puffball(m)
	local A, B, DUST = C(220, 212, 192), C(170, 162, 144), C(132, 122, 130)
	floor3(m, 17, 6410, true)
	local balls = { { 0, 0, 25, 1.0 }, { -15, 7, 17, 0.7 }, { 13, -12, 14, 0.58 }, { 7, 14, 11, 0.46 },
		{ -9, -14, 9, 0.4 }, { 17, 6, 8, 0.36 }, { -4, 17, 7, 0.32 } }
	for i, b in ipairs(balls) do
		local x, z, dia, s = b[1], b[2], b[3], b[4]
		part(m, BALL, Vector3.new(dia, dia * 0.94, dia), CFrame.new(x, dia * 0.48 + 3, z), A, FABRIC)
		part(m, BALL, Vector3.new(dia * 0.7, dia * 0.42, dia * 0.7), CFrame.new(x, 3.6, z), B, FABRIC)
		-- the warted skin, in rounded bosses rather than cubes
		local rr = Random.new(6420 + i)
		for _ = 1, 30 do
			local a, e = rr:NextNumber(0, math.pi * 2), math.asin(rr:NextNumber(-0.8, 1))
			local ce = math.cos(e)
			local ws = dia * rr:NextNumber(0.1, 0.17)
			part(m, BALL, Vector3.new(ws, ws * 0.6, ws),
				CFrame.new(x + math.cos(a) * ce * dia * 0.48, dia * 0.48 + 3 + math.sin(e) * dia * 0.46, z + math.sin(a) * ce * dia * 0.48),
				(rr:NextNumber() > 0.5) and B or C(238, 232, 216), FABRIC)
		end
		-- the biggest one has split open and is venting
		if i == 1 then
			part(m, BALL, Vector3.new(dia * 0.44, dia * 0.2, dia * 0.44), CFrame.new(x, dia * 0.94 + 3, z), C(96, 88, 84), FABRIC)
			local r2 = Random.new(6430)
			for k = 1, 18 do
				local d = r2:NextNumber(2.4, 6.4)
				local p = part(m, BALL, Vector3.new(d, d, d),
					CFrame.new(x + r2:NextNumber(-8, 8), dia + 5 + k * 2.6, z + r2:NextNumber(-8, 8)), DUST, FABRIC)
				p.Transparency = 0.3 + k * 0.035
			end
		end
	end
end

function Mushroom.plants.CoralFungus(m)
	local A, B, TIP = C(238, 186, 132), C(196, 138, 84), C(252, 226, 190)
	floor3(m, 16, 6510, true)
	local function fork(from, dir, len, dia, depth, seed)
		if depth > 4 or len < 2.5 then return end
		local to = from + dir * len
		tube(m, { from, to }, dia, dia * 0.82, (depth % 2 == 0) and A or B, TIP, FABRIC)
		if depth >= 3 then
			part(m, BALL, Vector3.new(dia * 1.4, dia * 2.4, dia * 1.4), CFrame.new(to), TIP, FABRIC)
		end
		local r = Random.new(seed)
		for _, turn in ipairs({ -0.44, 0.44 }) do
			local nd = Vector3.new(
				dir.X * math.cos(turn) - dir.Z * math.sin(turn),
				dir.Y * r:NextNumber(0.86, 1.0),
				dir.X * math.sin(turn) + dir.Z * math.cos(turn)).Unit
			fork(to, nd, len * 0.74, dia * 0.8, depth + 1, seed + depth + 1)
		end
	end
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		part(m, BALL, Vector3.new(9.4, 5.4, 9.4), CFrame.new(math.cos(a) * 5, 4, math.sin(a) * 5), B, FABRIC)
		fork(Vector3.new(math.cos(a) * 5, 5, math.sin(a) * 5),
			Vector3.new(math.cos(a) * 0.24, 1, math.sin(a) * 0.24).Unit, 11, 3.4, 0, 6520 + k * 17)
	end
end

function Mushroom.plants.GlowCap(m)
	local A, B = C(64, 148, 142), C(40, 104, 106)
	local LIGHT, GILLC = C(150, 250, 224), C(196, 250, 236)
	floor3(m, 17, 6610, true)
	local shrooms = { { 0, 0, 36, 27 }, { -15, 9, 25, 19 }, { 13, -12, 20, 16 }, { 9, 14, 15, 13 },
		{ -11, -13, 12, 11 }, { 18, 7, 10, 9 }, { -5, 18, 9, 8 } }
	for i, s in ipairs(shrooms) do
		local x, z, h, dia = s[1], s[2], s[3], s[4]
		local top = stipe(m, x, z, h, dia * 0.13, dia * 0.10, C(212, 232, 226), C(168, 196, 192), i % 2 == 0, LIGHT)
		part(m, BALL, Vector3.new(dia, dia * 0.6, dia), CFrame.new(top.X, top.Y + 1.4, top.Z), A, FABRIC)
		part(m, BALL, Vector3.new(dia * 0.72, dia * 0.4, dia * 0.72), CFrame.new(top.X, top.Y + 3.0, top.Z), B, FABRIC)
		part(m, BALL, Vector3.new(dia * 1.02, dia * 0.2, dia * 1.02), CFrame.new(top.X, top.Y - 0.6, top.Z), B, FABRIC)
		-- the gills are what light up, and they are the whole reason for the plant
		local ring = part(m, BALL, Vector3.new(dia * 0.9, 2.2, dia * 0.9), CFrame.new(top.X, top.Y - 1.6, top.Z), LIGHT, NEON)
		ring.Transparency = 0.32
		for k = 0, 19 do
			local a = (k / 20) * math.pi * 2
			part(m, BALL, Vector3.new(dia * 0.42, 1.0, 2.4),
				CFrame.new(top.X + math.cos(a) * dia * 0.24, top.Y - 1.9, top.Z + math.sin(a) * dia * 0.24) * CFrame.Angles(0, -a, 0),
				GILLC, NEON)
		end
	end
	local r = Random.new(6620)
	for i = 1, 16 do
		local d = r:NextNumber(1.4, 2.6)
		local p = part(m, BALL, Vector3.new(d, d, d),
			CFrame.new(r:NextNumber(-17, 17), r:NextNumber(8, 44), r:NextNumber(-17, 17)), LIGHT, NEON)
		p.Transparency = 0.35
	end
end

function Mushroom.plants.SporeTower(m)
	local A, B, RIM, LIGHT = C(134, 96, 172), C(94, 60, 126), C(206, 176, 232), C(212, 156, 250)
	floor3(m, 18, 6710, true)
	-- tiers stacked up one stalk, each smaller and each lit underneath
	local y = 3
	for tier = 0, 7 do
		local dia = 36 - tier * 4.0
		local hgt = 10 - tier * 0.8
		part(m, BALL, Vector3.new(dia * 0.3, hgt, dia * 0.3), CFrame.new(0, y + hgt * 0.5, 0), RIM, FABRIC)
		y = y + hgt
		part(m, BALL, Vector3.new(dia, dia * 0.36, dia), CFrame.new(0, y, 0), (tier % 2 == 0) and A or B, FABRIC)
		part(m, BALL, Vector3.new(dia * 0.7, dia * 0.24, dia * 0.7), CFrame.new(0, y + dia * 0.1, 0), RIM, FABRIC)
		part(m, BALL, Vector3.new(dia * 1.02, dia * 0.14, dia * 1.02), CFrame.new(0, y - dia * 0.08, 0), B, FABRIC)
		local ring = part(m, BALL, Vector3.new(dia * 0.86, 1.6, dia * 0.86), CFrame.new(0, y - dia * 0.13, 0), LIGHT, NEON)
		ring.Transparency = 0.42
		for k = 0, 19 do
			local a = (k / 20) * math.pi * 2
			part(m, BALL, Vector3.new(dia * 0.3, 1.0, 2.4),
				CFrame.new(math.cos(a) * dia * 0.28, y - dia * 0.15, math.sin(a) * dia * 0.28) * CFrame.Angles(0, -a, 0), C(226, 206, 244), FABRIC)
		end
		y = y + 1.6
	end
	part(m, BALL, Vector3.new(11, 11, 11), CFrame.new(0, y + 4, 0), RIM, FABRIC)
	part(m, BALL, Vector3.new(6.4, 6.4, 6.4), CFrame.new(0, y + 9, 0), LIGHT, NEON)
	local r = Random.new(6720)
	for i = 1, 20 do
		local d = r:NextNumber(1.4, 2.8)
		local p = part(m, BALL, Vector3.new(d, d, d),
			CFrame.new(r:NextNumber(-18, 18), r:NextNumber(10, 62), r:NextNumber(-18, 18)), LIGHT, NEON)
		p.Transparency = 0.45
	end
end

function Mushroom.plants.LanternShroom(m)
	-- rarest of the grove: the only one that actually lights the ground
	local STALKC, STALK_D = C(198, 220, 232), C(146, 176, 196)
	local CAPC, CAP_D = C(58, 82, 118), C(36, 54, 84)
	local LIGHT, LIGHT_W = C(150, 232, 255), C(206, 246, 255)
	floor3(m, 20, 6810)

	local pts = {}
	for i = 0, 7 do
		local t = i / 7
		pts[i + 1] = Vector3.new(math.sin(t * 1.1) * 4, 3 + t * 40, math.cos(t * 0.8) * 2)
	end
	tube(m, pts, 13, 8.4, STALKC, STALK_D, FABRIC)
	part(m, BALL, Vector3.new(26, 10, 26), CFrame.new(0, 4, 0), STALK_D, FABRIC)
	-- light bleeding out between the plates of the stalk
	for i = 2, 8 do
		local d = 13 + (8.4 - 13) * ((i - 1) / 7)
		local seam = part(m, BALL, Vector3.new(d + 1.6, 1.8, d + 1.6), CFrame.new(pts[i]), LIGHT, NEON)
		seam.Transparency = 0.38
	end
	local crown = pts[8]
	part(m, BALL, Vector3.new(21, 6.4, 21), CFrame.new(crown + Vector3.new(0, -2, 0)), LIGHT, NEON).Transparency = 0.44

	-- the cap: dark outside, a furnace underneath
	local capY = crown.Y + 5
	part(m, BALL, Vector3.new(46, 22, 46), CFrame.new(0, capY, 0), CAPC, FABRIC)
	part(m, BALL, Vector3.new(34, 14, 34), CFrame.new(0, capY + 5, 0), CAP_D, FABRIC)
	part(m, BALL, Vector3.new(47, 8, 47), CFrame.new(0, capY - 5.4, 0), CAP_D, FABRIC)
	local r = Random.new(6811)
	for _ = 1, 22 do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.2, 0.9)
		local ce = math.cos(e)
		local s = r:NextNumber(5, 10)
		part(m, BALL, Vector3.new(s, s * 0.5, s),
			CFrame.new(math.cos(a) * ce * 21, capY + math.sin(e) * 10, math.sin(a) * ce * 21), (r:NextNumber() > 0.5) and CAPC or CAP_D, FABRIC)
	end
	local under = part(m, BALL, Vector3.new(40, 9, 40), CFrame.new(0, capY - 7.4, 0), LIGHT, NEON)
	under.Transparency = 0.26
	glow(under, LIGHT_W, 52, 3.2)
	for k = 0, 25 do
		local a = (k / 26) * math.pi * 2
		part(m, BALL, Vector3.new(14, 1.4, 2.8),
			CFrame.new(math.cos(a) * 13, capY - 8.4, math.sin(a) * 13) * CFrame.Angles(0, -a, 0), LIGHT_W, NEON)
	end

	-- a ring of smaller lanterns at the foot
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.5
		local x, z = math.cos(a) * 20, math.sin(a) * 20
		local h = 13 + (k % 3) * 6
		tube(m, { Vector3.new(x, 3, z), Vector3.new(x, 3 + h, z) }, 5.4, 4.0, STALKC, STALK_D, FABRIC)
		part(m, BALL, Vector3.new(17, 8, 17), CFrame.new(x, 3 + h + 2, z), CAPC, FABRIC)
		local u = part(m, BALL, Vector3.new(14, 3.4, 14), CFrame.new(x, 3 + h - 0.4, z), LIGHT, NEON)
		u.Transparency = 0.28
		for j = 0, 11 do
			local ja = (j / 12) * math.pi * 2
			part(m, BALL, Vector3.new(5.4, 0.9, 1.8),
				CFrame.new(x + math.cos(ja) * 4.4, 3 + h - 1.2, z + math.sin(ja) * 4.4) * CFrame.Angles(0, -ja, 0), LIGHT_W, NEON)
		end
	end

	for i = 1, 26 do
		local d = r:NextNumber(1.4, 3.0)
		local p = part(m, BALL, Vector3.new(d, d, d),
			CFrame.new(r:NextNumber(-24, 24), r:NextNumber(8, 72), r:NextNumber(-24, 24)), LIGHT_W, NEON)
		p.Transparency = 0.42
	end
end

return Mushroom
