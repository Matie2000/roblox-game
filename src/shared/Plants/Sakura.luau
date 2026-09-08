--!nonstrict
-- Biome 5: sakura. The elegant biome — swept trunks, layered blossom, petals
-- on the ground, and the first use of gold trim. Restraint is the point: this
-- one should look expensive rather than loud.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, glow, canopy, petals, stem = Common.husk, Common.glow, Common.canopy, Common.petals, Common.stem
local C = Common.C
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC, GLASS, NEON, SLATE, METAL = Common.GRASS, Common.WOOD, Common.FABRIC, Common.GLASS, Common.NEON, Common.SLATE, Common.METAL

local Sakura = { seeds = {}, plants = {} }
Sakura.name = "Sakura"

Sakura.order = {
	{ slot = 1, seed = "PlumSeed",     plant = "PlumBlossom" },
	{ slot = 2, seed = "SakuraSeed",   plant = "SakuraTree" },
	{ slot = 3, seed = "MapleSeed",    plant = "MapleTree" },
	{ slot = 4, seed = "WisteriaSeed", plant = "Wisteria" },
	{ slot = 5, seed = "PeonySeed",    plant = "Peony" },
	{ slot = 6, seed = "LotusSeed",    plant = "Lotus" },
	{ slot = 7, seed = "BonsaiSeed",   plant = "BonsaiPine" },
	{ slot = 8, seed = "GoldenSeed",   plant = "GoldenSakura" },
}

local BARK, BARK_D = C(94, 72, 68), C(66, 48, 46)
local PINK, PINK_D, PINK_L = C(244, 172, 200), C(216, 130, 168), C(252, 218, 232)
local GOLD, GOLD_D = C(226, 186, 96), C(178, 138, 56)

-- Petals drifted on the ground. Every sakura plant gets a few: it is the
-- cheapest way to say the whole biome is shedding blossom.
local function drift(m, radius, tones, count, seed)
	local r = Random.new(seed)
	for _ = 1, count do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(radius * 0.3, radius)
		part(m, BALL, Vector3.new(2.4, 0.5, 3.4),
			CFrame.new(math.cos(a) * d, 0.5, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 6), 0),
			tones[r:NextInteger(1, #tones)], FABRIC)
	end
end

----------------------------------------------------------------
-- Seeds
----------------------------------------------------------------

function Sakura.seeds.PlumSeed(m)
	local A, B, GROOVE = C(196, 156, 124), C(148, 110, 82), C(112, 78, 58)
	part(m, BALL, Vector3.new(11, 13, 10), CFrame.new(0, 7, 0), B, FABRIC)
	husk(m, 7, 6.0, 5.0, 4.6, 7, 2.4, function(_, lit) return (lit > 0.3) and A or B end, 5101)
	-- the deep suture a stone fruit pit always carries
	for k = -3, 3 do
		part(m, BLOCK, Vector3.new(1.2, 2.4, 5.4), CFrame.new(0, 7 + k * 1.8, 0) * CFrame.Angles(0, 0, math.rad(k * 4)), GROOVE, FABRIC)
	end
end

function Sakura.seeds.SakuraSeed(m)
	local A, B = C(176, 108, 122), C(126, 68, 84)
	part(m, BALL, Vector3.new(9, 12, 9), CFrame.new(0, 6.6, 0), B, FABRIC)
	husk(m, 6.6, 5.4, 4.0, 4.0, 7, 2.2, function(t, lit)
		if t > 0.6 then return PINK end
		return (lit > 0.3) and A or B
	end, 5201)
	-- a single blossom already opening at the crown
	local face = CFrame.new(0, 13.4, 0) * CFrame.Angles(math.rad(-26), 0.4, 0)
	petals(m, face, 5, 6.4, 4.0, 1.2, PINK, PINK_L)
	part(m, BALL, Vector3.new(2.2, 1.6, 2.2), face, C(250, 232, 168), FABRIC)
end

function Sakura.seeds.MapleSeed(m)
	local A, B, WING = C(178, 96, 62), C(132, 62, 38), C(232, 176, 128)
	-- a samara: one heavy seed and one long papery wing
	part(m, BALL, Vector3.new(9, 9, 8), CFrame.new(0, 5, 0), B, FABRIC)
	husk(m, 5, 4.0, 4.0, 3.6, 5, 2.2, function(_, lit) return (lit > 0.3) and A or B end, 5301)
	for i = 0, 5 do
		local t = i / 5
		part(m, BALL, Vector3.new(4.4 - t * 1.6, 0.9, 5.4),
			CFrame.new(2.4 + t * 4.4, 8 + t * 7.4, 0) * CFrame.Angles(0, 0, math.rad(-34 - t * 8)),
			(i % 2 == 0) and WING or C(214, 152, 104), FABRIC)
	end
	for i = 0, 3 do
		part(m, BLOCK, Vector3.new(0.7, 3.4, 0.7), CFrame.new(3.4 + i * 1.6, 9.4 + i * 2.4, 0) * CFrame.Angles(0, 0, math.rad(-38)), A, FABRIC)
	end
end

function Sakura.seeds.WisteriaSeed(m)
	local POD, POD_D, BEAN = C(158, 152, 118), C(116, 110, 82), C(112, 96, 146)
	-- a velvety pod, split to show the beans inside
	part(m, BALL, Vector3.new(8, 16, 7), CFrame.new(0, 8.4, 0), POD_D, FABRIC)
	husk(m, 8.4, 7.4, 3.6, 3.2, 8, 2.1, function(_, lit) return (lit > 0.3) and POD or POD_D end, 5401)
	for i = -1, 1 do
		part(m, BALL, Vector3.new(4.4, 4.4, 4.4), CFrame.new(0, 8.4 + i * 4.4, 2.4), BEAN, FABRIC)
	end
	pixels(m, 0, 8.4, 0, 3.6, 7.0, 3.2, 12, 0.9, { C(196, 190, 158) }, 5402, FABRIC)
end

function Sakura.seeds.PeonySeed(m)
	local A, B, SHEEN = C(64, 44, 52), C(40, 26, 32), C(214, 118, 148)
	part(m, BALL, Vector3.new(11, 11, 11), CFrame.new(0, 6, 0), B, FABRIC)
	husk(m, 6, 5.0, 5.0, 5.0, 6, 2.5, function(_, lit) return (lit > 0.35) and A or B end, 5501)
	-- a peony seed is glossy near-black with a wine sheen
	pixels(m, 0, 6.4, 0, 4.8, 4.8, 4.8, 10, 1.6, { SHEEN, A }, 5502, FABRIC)
	local s = part(m, BALL, Vector3.new(6.4, 6.4, 6.4), CFrame.new(-1.4, 7.4, -1.4), SHEEN, FABRIC)
	s.Transparency = 0.55
end

function Sakura.seeds.LotusSeed(m)
	local POD, POD_D, SEED = C(126, 152, 92), C(92, 118, 64), C(84, 66, 48)
	-- the seed head: a flat pod with seeds sunk into wells
	part(m, CYL, Vector3.new(9, 15, 15), CFrame.new(0, 6, 0) * CFrame.Angles(0, 0, math.rad(90)), POD_D, GRASS)
	part(m, CYL, Vector3.new(2.4, 16, 16), CFrame.new(0, 10.6, 0) * CFrame.Angles(0, 0, math.rad(90)), POD, GRASS)
	for k = 0, 6 do
		local a = (k / 7) * math.pi * 2
		local d = (k == 6) and 0 or 4.6
		part(m, CYL, Vector3.new(2.6, 4.4, 4.4), CFrame.new(math.cos(a) * d, 11.2, math.sin(a) * d) * CFrame.Angles(0, 0, math.rad(90)), POD_D, GRASS)
		part(m, BALL, Vector3.new(3.4, 3.4, 3.4), CFrame.new(math.cos(a) * d, 12.4, math.sin(a) * d), SEED, FABRIC)
	end
	part(m, CYL, Vector3.new(6, 4.4, 4.4), CFrame.new(0, 2.4, 0) * CFrame.Angles(0, 0, math.rad(90)), POD_D, GRASS)
end

function Sakura.seeds.BonsaiSeed(m)
	local A, B, SCALE = C(112, 86, 58), C(78, 58, 38), C(150, 128, 92)
	-- a pine cone: overlapping scales all the way up
	part(m, BALL, Vector3.new(10, 17, 10), CFrame.new(0, 9, 0), B, WOOD)
	local r = Random.new(5701)
	for row = 0, 7 do
		local t = -0.85 + row * 0.24
		local f = math.sqrt(math.max(0.05, 1 - t * t))
		for k = 0, 5 do
			local a = (k / 6) * math.pi * 2 + row * 0.52
			local lit = -(math.cos(a) + math.sin(a)) * 0.7071
			part(m, BALL, Vector3.new(3.6, 1.8, 3.0),
				CFrame.new(math.cos(a) * f * 4.6, math.max(9 + t * 8, 1.6), math.sin(a) * f * 4.6)
					* CFrame.Angles(0, -a, math.rad(-24)),
				(lit > 0.35) and SCALE or ((row % 2 == 0) and A or B), WOOD)
		end
	end
	part(m, BLOCK, Vector3.new(1.4, 2.6, 1.4), CFrame.new(0, 18.4, 0), B, WOOD)
end

function Sakura.seeds.GoldenSeed(m)
	-- rarest of the biome: gilded, and the only sakura seed with a lit core
	part(m, BALL, Vector3.new(11, 14, 11), CFrame.new(0, 7.4, 0), GOLD_D, METAL)
	husk(m, 7.4, 6.2, 4.8, 4.8, 7, 2.4, function(t, lit)
		if t > 0.66 then return C(250, 230, 168) end
		return (lit > 0.3) and GOLD or GOLD_D
	end, 5801, METAL)
	local core = part(m, BALL, Vector3.new(5.4, 6.4, 5.4), CFrame.new(0, 7.4, 0), C(255, 226, 140), NEON)
	core.Transparency = 0.42
	-- filigree band around the middle
	for k = 0, 7 do
		local a = (k / 8) * math.pi * 2
		part(m, BLOCK, Vector3.new(1.6, 1.6, 1.6), CFrame.new(math.cos(a) * 5.2, 7.4, math.sin(a) * 5.2) * CFrame.Angles(0, -a, math.rad(45)), C(250, 234, 176), METAL)
	end
	local face = CFrame.new(0, 15.4, 0) * CFrame.Angles(math.rad(-24), 0.5, 0)
	petals(m, face, 5, 7.4, 4.4, 1.2, C(250, 226, 158), GOLD)
end

----------------------------------------------------------------
-- Plants
-----------------------------------------------------------------------------------------------------------------
-- Plants. Smooth language throughout. This biome's step up is petal work:
-- every flower here is built from individually placed petals rather than from
-- a blossom-coloured blob, and three of the eight drop petals on the ground.
----------------------------------------------------------------

-- Fallen petals, so a blossom tree stands in its own drift.
local function drift2(m, radius, tones, count, seed)
	local r = Random.new(seed)
	for i = 1, count do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(radius * 0.2, radius)
		local at = Vector3.new(math.cos(a) * d, 3.4, math.sin(a) * d)
		part(m, BALL, Vector3.new(3.0, 0.5, 4.0),
			CFrame.new(at) * CFrame.Angles(0, r:NextNumber(0, 3), math.rad(r:NextNumber(-8, 8))),
			tones[(i % #tones) + 1], FABRIC)
	end
end

-- A five petal blossom sitting flat on the wood, the way plum and cherry bloom.
local function blossom(m, at, face, s, colA, colB, colCore, stamens)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		part(m, BALL, Vector3.new(5.4 * s, 1.0, 6.4 * s),
			face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -3.4 * s) * CFrame.Angles(math.rad(-14), 0, 0),
			(k % 2 == 0) and colA or colB, FABRIC)
		-- the notch at the tip that makes a petal read as a petal
		part(m, BALL, Vector3.new(1.8 * s, 1.2, 2.2 * s),
			face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0.4, -6.4 * s) * CFrame.Angles(math.rad(-14), 0, 0), colB, FABRIC)
	end
	part(m, BALL, Vector3.new(2.6 * s, 2.0 * s, 2.6 * s), face * CFrame.new(0, 0, -0.4), colCore, FABRIC)
	if stamens then
		for k = 0, 5 do
			local a = (k / 6) * math.pi * 2
			part(m, BALL, Vector3.new(0.8, 0.8, 3.4 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -1.6 * s) * CFrame.Angles(math.rad(-38), 0, 0), colCore, FABRIC)
		end
	end
end

function Sakura.plants.PlumBlossom(m)
	-- plum blooms on bare wood, so the branches have to carry the flowers
	-- directly. The earlier version scattered a few dots and read as a dead tree.
	local BARK, BARK_D, BARK_L = C(62, 48, 46), C(40, 30, 30), C(92, 74, 70)
	local PET, PET_D, CORE = C(248, 208, 224), C(226, 168, 198), C(222, 92, 122)
	mound(m, 16, C(96, 88, 76), C(78, 70, 60), SLATE)
	local spine = {}
	for i = 0, 6 do
		local t = i / 6
		spine[i + 1] = Vector3.new(math.sin(t * 1.7) * 7, 3 + t * 18, math.sin(t * 0.9) * 3)
	end
	tube(m, spine, 11, 6.4, BARK, BARK_D, WOOD)
	local tips = {}
	local function twig(from, dir, len, dia, depth, seed)
		if depth > 2 then tips[#tips + 1] = from return end
		local to = from + dir * len
		tube(m, { from, to }, dia, dia * 0.7, (depth % 2 == 0) and BARK or BARK_L, BARK_D, WOOD)
		tips[#tips + 1] = to
		local r = Random.new(seed)
		for _, turn in ipairs({ -0.62, 0.5 }) do
			local nd = Vector3.new(dir.X * math.cos(turn) - dir.Z * math.sin(turn),
				dir.Y * r:NextNumber(0.6, 1.0) + 0.25,
				dir.X * math.sin(turn) + dir.Z * math.cos(turn)).Unit
			twig(to, nd, len * r:NextNumber(0.62, 0.76), dia * 0.72, depth + 1, seed + depth * 5 + 1)
		end
	end
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.4
		twig(spine[7], Vector3.new(math.cos(a) * 0.7, 1, math.sin(a) * 0.7).Unit, 17, 4.4, 0, 5110 + k * 13)
	end
	-- blossoms crowding the twigs, plus tight buds among them
	local r = Random.new(5120)
	for i, tip in ipairs(tips) do
		if i % 2 == 0 then
			local face = CFrame.new(tip) * CFrame.Angles(r:NextNumber(-1, 1), r:NextNumber(0, 6), 0)
			blossom(m, tip, face, r:NextNumber(0.85, 1.25), PET, PET_D, CORE, true)
		else
			part(m, BALL, Vector3.new(3.4, 4.0, 3.4), CFrame.new(tip), PET_D, FABRIC)
			part(m, BALL, Vector3.new(2.2, 2.6, 2.2), CFrame.new(tip + Vector3.new(0, 1.2, 0)), PET, FABRIC)
		end
	end
	drift2(m, 17, { PET, PET_D }, 20, 5130)
end

function Sakura.plants.SakuraTree(m)
	local BARK, BARK_D, BARK_L = C(88, 66, 62), C(62, 44, 42), C(120, 96, 90)
	local PET, PET_D, PET_L = C(248, 196, 218), C(230, 160, 192), C(254, 226, 238)
	local CORE = C(226, 122, 154)
	mound(m, 17, C(104, 148, 82), C(84, 124, 68), GRASS)
	local spine = {}
	for i = 0, 7 do
		local t = i / 7
		spine[i + 1] = Vector3.new(math.sin(t * 1.5) * 9, 3 + t * 26, math.sin(t * 0.7) * 4)
	end
	tube(m, spine, 13, 7.4, BARK, BARK_D, WOOD)
	for i = 2, 8 do
		local d = 13 + (7.4 - 13) * ((i - 1) / 7)
		part(m, BALL, Vector3.new(d + 1.0, 1.0, d + 1.0), CFrame.new(spine[i]), BARK_L, WOOD)
	end
	local fork = spine[8]
	local ends = {}
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.3
		local mid = fork + Vector3.new(math.cos(a) * 12, 9, math.sin(a) * 12)
		local tip = mid + Vector3.new(math.cos(a) * 13, 4, math.sin(a) * 13)
		tube(m, { fork, mid, tip }, 6.4, 2.6, BARK_D, BARK_L, WOOD)
		ends[#ends + 1] = tip
	end
	-- blossom in flat shelves rather than balls: that is the sakura silhouette
	for i, tip in ipairs(ends) do
		foliage(m, tip + Vector3.new(0, 3, 0), 16, 5.4, { PET, PET_L, PET_D }, 5, 12, 5.4, 5.0, 5210 + i * 7, FABRIC)
	end
	foliage(m, Vector3.new(0, 48, 0), 21, 6.4, { PET, PET_D, PET_L }, 6, 20, 5.4, 5.0, 5230, FABRIC)
	-- individual flowers on the outside of the canopy, where they can be seen
	local r = Random.new(5240)
	for _ = 1, 14 do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 0.9)
		local ce, rad = math.cos(e), r:NextNumber(20, 26)
		local at = Vector3.new(math.cos(a) * ce * rad, 42 + math.sin(e) * 12, math.sin(a) * ce * rad)
		blossom(m, at, CFrame.lookAt(at, at + Vector3.new(math.cos(a) * 4, math.sin(e) * 2 - 1, math.sin(a) * 4)),
			r:NextNumber(0.9, 1.4), PET_L, PET, CORE, true)
	end
	drift2(m, 19, { PET, PET_L, PET_D }, 26, 5250)
end

function Sakura.plants.MapleTree(m)
	local BARK, BARK_D = C(94, 68, 54), C(66, 46, 38)
	local RED, RED_D, ORANGE, GOLD = C(198, 62, 44), C(158, 34, 30), C(226, 118, 44), C(238, 178, 62)
	mound(m, 17, C(104, 132, 76), C(82, 108, 62), GRASS)
	local spine = {}
	for i = 0, 7 do
		local t = i / 7
		spine[i + 1] = Vector3.new(math.sin(t * 1.1) * 4, 3 + t * 24, math.sin(t * 0.6) * 3)
	end
	tube(m, spine, 12, 7.0, BARK, BARK_D, WOOD)
	local ends = {}
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.4
		local mid = spine[8] + Vector3.new(math.cos(a) * 10, 9, math.sin(a) * 10)
		local tip = mid + Vector3.new(math.cos(a) * 11, 7, math.sin(a) * 11)
		tube(m, { spine[8], mid, tip }, 6.0, 2.4, BARK_D, BARK, WOOD)
		ends[#ends + 1] = tip
	end
	for i, tip in ipairs(ends) do
		foliage(m, tip + Vector3.new(0, 3, 0), 13, 9, { RED, ORANGE, RED_D }, 4, 6, 7.4, 6.4, 5310 + i, FABRIC)
	end
	foliage(m, Vector3.new(0, 46, 0), 22, 14, { RED, RED_D, ORANGE }, 6, 8, 7.4, 6.4, 5320, FABRIC)

	-- and the thing that makes a maple a maple: five lobed leaves, placed one
	-- by one over the skin of the canopy
	local r = Random.new(5330)
	for _ = 1, 34 do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 1.0)
		local ce, rad = math.cos(e), r:NextNumber(20, 25)
		local at = Vector3.new(math.cos(a) * ce * rad, 44 + math.sin(e) * 14, math.sin(a) * ce * rad)
		local face = CFrame.lookAt(at, at + Vector3.new(math.cos(a) * 4, math.sin(e) * 2 - 1.2, math.sin(a) * 4))
		local tone = ({ RED, ORANGE, GOLD, RED_D })[r:NextInteger(1, 4)]
		for l = -2, 2 do
			local ll = 7.4 - math.abs(l) * 1.6
			part(m, BALL, Vector3.new(3.4 - math.abs(l) * 0.5, 0.9, ll),
				face * CFrame.Angles(0, 0, l * 0.6) * CFrame.new(0, 0, -ll * 0.5), tone, FABRIC)
		end
		part(m, BALL, Vector3.new(1.2, 1.0, 3.4), face * CFrame.new(0, 0, 1.4), BARK_D, WOOD)
	end
	-- winged seeds spinning off the branches
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		local at = Vector3.new(math.cos(a) * 17, 34 - (k % 3) * 5, math.sin(a) * 17)
		for s = -1, 1, 2 do
			part(m, BALL, Vector3.new(2.6, 0.8, 8.4),
				CFrame.new(at) * CFrame.Angles(0, -a, 0) * CFrame.new(s * 3.4, 0, 0) * CFrame.Angles(0, 0, math.rad(s * 26)), GOLD, FABRIC)
		end
		part(m, BALL, Vector3.new(2.4, 2.4, 2.4), CFrame.new(at), C(146, 92, 52), FABRIC)
	end
	drift2(m, 19, { RED, ORANGE, GOLD }, 24, 5340)
end

function Sakura.plants.Wisteria(m)
	local POST, POST_D = C(150, 118, 82), C(112, 86, 58)
	local VINE, VINE_D = C(92, 76, 58), C(66, 52, 40)
	local LEAF2, LEAF2_D = C(96, 156, 78), C(66, 122, 62)
	local V1, V2, V3 = C(158, 128, 220), C(128, 96, 196), C(196, 172, 240)
	mound(m, 18, C(104, 148, 82), C(84, 124, 68), GRASS)
	-- a pergola: wisteria is always trained on something
	for _, sx in ipairs({ -17, 17 }) do
		for _, sz in ipairs({ -11, 11 }) do
			tube(m, { Vector3.new(sx, 3, sz), Vector3.new(sx, 40, sz) }, 6.4, 5.4, POST, POST_D, WOOD)
		end
	end
	for _, sz in ipairs({ -11, 11 }) do
		tube(m, { Vector3.new(-20, 41, sz), Vector3.new(20, 41, sz) }, 4.4, 4.4, POST_D, POST, WOOD)
	end
	for b = -2, 2 do
		tube(m, { Vector3.new(b * 9, 44, -14), Vector3.new(b * 9, 44, 14) }, 3.4, 3.4, POST, POST_D, WOOD)
	end
	-- the twisted stems climbing the posts
	for _, sx in ipairs({ -17, 17 }) do
		for _, sz in ipairs({ -11, 11 }) do
			local pts = {}
			for i = 0, 9 do
				local t = i / 9
				local a = t * 7
				pts[i + 1] = Vector3.new(sx + math.cos(a) * 5.4, 3 + t * 40, sz + math.sin(a) * 5.4)
			end
			tube(m, pts, 3.0, 2.0, VINE, VINE_D, WOOD)
		end
	end
	local r = Random.new(5410)
	for _ = 1, 40 do
		local at = Vector3.new(r:NextNumber(-20, 20), r:NextNumber(41, 46), r:NextNumber(-14, 14))
		local a = r:NextNumber(0, math.pi * 2)
		local cf = CFrame.lookAt(at, at + Vector3.new(math.cos(a) * 4, -1.4, math.sin(a) * 4))
		part(m, BALL, Vector3.new(4.4, 1.0, 9.4), cf, (r:NextNumber() > 0.5) and LEAF2 or LEAF2_D, GRASS)
	end
	-- the racemes: long tapering strings of pea flowers, the whole point
	for k = 0, 7 do
		local x = -19 + k * 5.4
		local z = ((k % 3) - 1) * 8.4
		local drop = r:NextNumber(22, 40)
		local top = Vector3.new(x, 41, z)
		tube(m, { top, top + Vector3.new(0, -4, 0) }, 1.6, 1.2, VINE_D, VINE, WOOD)
		local rows = math.floor(drop / 6)
		for i = 0, rows do
			local t = i / rows
			local w = 5.4 * (1 - t * 0.72)
			local y = 37 - t * drop
			for f = 0, 3 do
				local fa = (f / 4) * math.pi * 2 + i * 0.8
				local at = Vector3.new(x + math.cos(fa) * w, y, z + math.sin(fa) * w)
				local tone = (i < 2) and V3 or ((i % 2 == 0) and V1 or V2)
				part(m, BALL, Vector3.new(3.4, 2.6, 3.4), CFrame.new(at), tone, FABRIC)
				part(m, BALL, Vector3.new(2.2, 3.4, 2.2),
					CFrame.new(at + Vector3.new(math.cos(fa) * 1.4, -1.4, math.sin(fa) * 1.4)) * CFrame.Angles(0, -fa, math.rad(24)), V2, FABRIC)
			end
			tube(m, { Vector3.new(x, y + 2, z), Vector3.new(x, y - 2, z) }, 1.2, 1.0, VINE_D, VINE_D, WOOD)
		end
		part(m, BALL, Vector3.new(2.6, 3.4, 2.6), CFrame.new(x, 37 - drop - 1.4, z), V3, FABRIC)
	end
	drift2(m, 19, { V1, V2, V3 }, 22, 5420)
end

function Sakura.plants.Peony(m)
	local STEMC, STEM_D = C(88, 130, 66), C(62, 100, 52)
	local LEAF2, LEAF2_D = C(74, 138, 66), C(50, 106, 54)
	local PET, PET_D, PET_L, HEART = C(238, 128, 168), C(214, 88, 140), C(250, 196, 216), C(250, 232, 160)
	mound(m, 16, C(96, 82, 62), C(76, 66, 50), GRASS)
	-- compound leaves first: a peony bush is mostly leaf
	for k = 0, 8 do
		local yaw = (k / 9) * math.pi * 2 + 0.2
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local hub = dir * 9 + Vector3.new(0, 12 + (k % 3) * 5, 0)
		tube(m, { Vector3.new(0, 3, 0), dir * 4 + Vector3.new(0, hub.Y * 0.6, 0), hub }, 2.6, 1.6, STEMC, STEM_D, GRASS)
		for l = -1, 1 do
			local ly = yaw + l * 0.66
			local pts = arc(hub, ly, 13, 3.4, 6.4, 3, 0)
			tube(m, pts, 1.2, 0.7, STEM_D, STEMC, GRASS)
			blade(m, pts, 7.4, 18, (l == 0) and LEAF2 or LEAF2_D, LEAF2_D, nil, GRASS)
		end
	end
	-- three blooms, each a deep bowl of ruffled petals in four ranks
	local blooms = { { 0, 0, 34, 1.15 }, { -13, 9, 26, 0.9 }, { 11, -11, 22, 0.75 } }
	for bi, b in ipairs(blooms) do
		local bx, bz, h, s = b[1], b[2], b[3], b[4]
		tube(m, { Vector3.new(bx * 0.2, 3, bz * 0.2), Vector3.new(bx * 0.7, h * 0.6, bz * 0.7), Vector3.new(bx, h, bz) },
			3.4 * s, 2.2 * s, STEMC, STEM_D, GRASS)
		local face = CFrame.new(bx, h, bz) * CFrame.Angles(math.rad(-64), bi * 1.7, 0)
		-- the green calyx cupping the flower
		for k = 0, 4 do
			local a = (k / 5) * math.pi * 2
			part(m, BALL, Vector3.new(6.4 * s, 1.6, 8.4 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -5.4 * s) * CFrame.Angles(math.rad(34), 0, 0), LEAF2_D, GRASS)
		end
		for ring = 0, 2 do
			local n = 11 - ring * 2
			local ln = (15 - ring * 3.4) * s
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + ring * 0.42
				local tilt = math.rad(-8 - ring * 15)
				part(m, BALL, Vector3.new((8.4 - ring * 1.4) * s, 1.5, ln),
					face * CFrame.Angles(0, -a, 0) * CFrame.new(0, ring * 1.2 * s, -ln * 0.52) * CFrame.Angles(tilt, 0, 0),
					(ring == 0) and PET_L or ((k % 2 == 0) and PET or PET_D), FABRIC)
				-- the ruffle: a smaller lobe riding on the petal edge
				part(m, BALL, Vector3.new((5.4 - ring) * s, 1.0, ln * 0.5),
					face * CFrame.Angles(0, -a, 0) * CFrame.new(0, ring * 1.2 * s + 0.8, -ln * 0.86) * CFrame.Angles(tilt, 0, 0),
					PET_L, FABRIC)
			end
		end
		part(m, BALL, Vector3.new(5.4 * s, 3.4 * s, 5.4 * s), face * CFrame.new(0, 5.4 * s, 0), HEART, FABRIC)
		for k = 0, 7 do
			local a = (k / 8) * math.pi * 2
			part(m, BALL, Vector3.new(1.0, 1.0, 4.4 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 4.4 * s, -2.2 * s) * CFrame.Angles(math.rad(-46), 0, 0), HEART, FABRIC)
		end
	end
	drift2(m, 17, { PET, PET_L }, 16, 5510)
end

function Sakura.plants.Lotus(m)
	local WATER, WATER_D = C(120, 176, 186), C(84, 140, 156)
	local PAD, PAD_D, PAD_L = C(72, 138, 82), C(48, 106, 62), C(120, 178, 108)
	local PET, PET_D, PET_L = C(250, 196, 214), C(232, 152, 184), C(254, 234, 240)
	local POD, SEEDC = C(146, 176, 96), C(90, 122, 62)
	mound(m, 17, C(96, 90, 74), C(78, 72, 58), SLATE)
	local water = part(m, CYL, Vector3.new(2.6, 40, 40), CFrame.new(0, 5.4, 0) * CFrame.Angles(0, 0, math.rad(90)), WATER, GLASS)
	water.Transparency, water.Reflectance = 0.42, 0.32
	part(m, CYL, Vector3.new(1.4, 43, 43), CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, math.rad(90)), WATER_D, SLATE)

	-- lily pads: a disc with a notch cut to the centre
	local r = Random.new(5610)
	for k = 0, 9 do
		local a = (k / 10) * math.pi * 2 + 0.3
		local d = r:NextNumber(8, 18)
		local at = Vector3.new(math.cos(a) * d, 6.8, math.sin(a) * d)
		local rad = r:NextNumber(7, 11)
		part(m, BALL, Vector3.new(rad * 2, 1.2, rad * 2), CFrame.new(at), (k % 2 == 0) and PAD or PAD_L, FABRIC)
		part(m, BALL, Vector3.new(rad * 1.5, 0.9, rad * 1.5), CFrame.new(at + Vector3.new(0, -0.6, 0)), PAD_D, FABRIC)
		-- the notch, and the radiating veins
		part(m, BALL, Vector3.new(rad * 0.6, 1.8, rad * 0.9),
			CFrame.new(at + Vector3.new(math.cos(a) * rad * 0.75, 0, math.sin(a) * rad * 0.75)) * CFrame.Angles(0, -a, 0), WATER, GLASS)
		for v = 0, 6 do
			local va = (v / 7) * math.pi * 2
			part(m, BALL, Vector3.new(0.9, 1.3, rad * 1.5),
				CFrame.new(at) * CFrame.Angles(0, -va, 0) * CFrame.new(0, 0.3, -rad * 0.5), PAD_D, FABRIC)
		end
	end
	-- three flowers: deep cups of pointed petals in three ranks
	local blooms = { { 0, 0, 24, 1.2 }, { -12, 8, 17, 0.9 }, { 10, -10, 14, 0.78 } }
	for bi, b in ipairs(blooms) do
		local bx, bz, h, s = b[1], b[2], b[3], b[4]
		tube(m, { Vector3.new(bx, 5, bz), Vector3.new(bx, h, bz) }, 2.6 * s, 2.0 * s, PAD_D, PAD, GRASS)
		local face = CFrame.new(bx, h, bz) * CFrame.Angles(math.rad(-84), bi * 1.3, 0)
		for ring = 0, 3 do
			local n = 11 - ring * 2
			local ln = (17 - ring * 3.0) * s
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + ring * 0.4
				part(m, BALL, Vector3.new(6.4 * s - ring, 1.4, ln),
					face * CFrame.Angles(0, -a, 0) * CFrame.new(0, ring * 1.6 * s, -ln * 0.5) * CFrame.Angles(math.rad(-26 + ring * 16), 0, 0),
					(ring == 2) and PET_L or ((k % 2 == 0) and PET or PET_D), FABRIC)
			end
		end
		-- the seed pod: a flat green disc pitted with holes
		part(m, CYL, Vector3.new(3.4 * s, 8.4 * s, 8.4 * s), face * CFrame.new(0, 4.4 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), POD, FABRIC)
		for k = 0, 6 do
			local a = (k / 7) * math.pi * 2
			part(m, BALL, Vector3.new(1.8 * s, 1.8 * s, 1.8 * s),
				face * CFrame.new(math.cos(a) * 2.6 * s, 6.0 * s, math.sin(a) * 2.6 * s), SEEDC, FABRIC)
		end
		part(m, BALL, Vector3.new(2.0 * s, 2.0 * s, 2.0 * s), face * CFrame.new(0, 6.0 * s, 0), SEEDC, FABRIC)
	end
	-- reeds at the edge of the pool, so the water has a bank
	for k = 0, 11 do
		local a = (k / 12) * math.pi * 2 + 0.2
		local d = r:NextNumber(17, 20)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(16, 30)
		local pts = arc(Vector3.new(x, 5, z), a, 5, h, h * 0.3, 4, 0)
		tube(m, pts, 1.6, 0.8, PAD_D, PAD, GRASS)
		blade(m, pts, 3.4, 22, PAD, PAD_D, nil, GRASS)
		if k % 3 == 0 then
			part(m, BALL, Vector3.new(3.0, 8.4, 3.0), CFrame.new(pts[5]), C(122, 92, 62), FABRIC)
		end
	end

	-- one bud still closed
	tube(m, { Vector3.new(14, 5, 9), Vector3.new(14, 21, 9) }, 2.2, 1.8, PAD_D, PAD, GRASS)
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		part(m, BALL, Vector3.new(3.4, 11, 3.4),
			CFrame.new(14 + math.cos(a) * 2.2, 25, 9 + math.sin(a) * 2.2) * CFrame.Angles(math.cos(a) * 0.16, -a, math.sin(a) * 0.16),
			(k % 2 == 0) and PET or PET_D, FABRIC)
	end
end

function Sakura.plants.BonsaiPine(m)
	local POT, POT_D, SOIL2 = C(96, 62, 58), C(70, 42, 40), C(66, 56, 46)
	local BARK, BARK_D, DEAD = C(104, 82, 66), C(74, 56, 44), C(212, 204, 186)
	local NEEDLE, NEEDLE_D, NEEDLE_L = C(48, 106, 62), C(32, 78, 50), C(88, 146, 80)
	local MOSS = C(96, 148, 76)
	-- the pot, which is half the object in a bonsai
	for i = 0, 3 do
		local t = i / 3
		local w = 44 - t * 5
		part(m, BALL, Vector3.new(w, 5.4, w * 0.72), CFrame.new(0, 3 + i * 4.0, 0), (i % 2 == 0) and POT or POT_D, SLATE)
	end
	part(m, BALL, Vector3.new(46, 3.4, 34), CFrame.new(0, 16, 0), POT_D, SLATE)
	part(m, BALL, Vector3.new(38, 3.0, 27), CFrame.new(0, 16.4, 0), SOIL2, SLATE)
	for _, fx in ipairs({ -15, 15 }) do
		for _, fz in ipairs({ -10, 10 }) do
			part(m, BALL, Vector3.new(7.4, 5.4, 7.4), CFrame.new(fx, 2.4, fz), POT_D, SLATE)
		end
	end
	local r = Random.new(5710)
	for _ = 1, 12 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 15)
		part(m, BALL, Vector3.new(r:NextNumber(4, 8), 2.0, r:NextNumber(4, 8)),
			CFrame.new(math.cos(a) * d, 17.4, math.sin(a) * d * 0.7), MOSS, GRASS)
	end
	-- the formal slant: one confident curve, nothing symmetric
	local spine = {
		Vector3.new(0, 17, 0), Vector3.new(-4, 25, 2), Vector3.new(-9, 33, 1),
		Vector3.new(-7, 41, -3), Vector3.new(-1, 47, -4), Vector3.new(6, 51, -1),
	}
	tube(m, spine, 11, 4.4, BARK, BARK_D, WOOD)
	-- exposed roots gripping the soil, and one bleached deadwood branch
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		tube(m, { Vector3.new(0, 18, 0), Vector3.new(math.cos(a) * 11, 17.4, math.sin(a) * 8) }, 4.4, 2.0, BARK, BARK_D, WOOD)
	end
	tube(m, { Vector3.new(-9, 33, 1), Vector3.new(-19, 36, 6), Vector3.new(-26, 33, 9) }, 3.4, 1.2, DEAD, C(190, 182, 164), WOOD)

	-- needle pads: flat, layered, with a clear gap of sky between them
	local pads = { { -14, 34, 5, 13, 1.0 }, { 4, 42, -8, 11, 0.85 }, { 10, 52, 0, 14, 1.15 },
		{ -4, 46, 8, 9, 0.7 }, { -17, 41, -4, 8, 0.65 }, { 13, 45, 7, 8, 0.6 } }
	for pi, p in ipairs(pads) do
		local px, py, pz, prad, ps = p[1], p[2], p[3], p[4], p[5]
		local from = spine[math.min(#spine, 2 + pi)]
		tube(m, { from, Vector3.new(px, py - 2, pz) }, 3.0 * ps, 1.6, BARK_D, BARK, WOOD)
		part(m, BALL, Vector3.new(prad * 2, 3.4, prad * 1.7), CFrame.new(px, py, pz), NEEDLE_D, GRASS)
		local rr = Random.new(5720 + pi)
		for _ = 1, 34 do
			local a, d = rr:NextNumber(0, math.pi * 2), rr:NextNumber(0, prad)
			local at = Vector3.new(px + math.cos(a) * d, py + rr:NextNumber(0.6, 2.6), pz + math.sin(a) * d * 0.85)
			local na = rr:NextNumber(0, math.pi * 2)
			part(m, BALL, Vector3.new(1.2, 1.0, 7.4),
				CFrame.lookAt(at, at + Vector3.new(math.cos(na) * 4, -0.6, math.sin(na) * 4)),
				(rr:NextNumber() > 0.5) and NEEDLE or NEEDLE_L, GRASS)
		end
	end
end

function Sakura.plants.GoldenSakura(m)
	-- rarest of the biome: the same tree, but every part of it turned up
	local BARK, BARK_D = C(78, 58, 52), C(52, 36, 34)
	local GOLD, GOLD_D, GOLD_L = C(232, 188, 96), C(176, 132, 52), C(250, 224, 158)
	local PET, PET_D, PET_L = C(250, 210, 224), C(232, 172, 200), C(255, 240, 246)
	local FLAME = C(255, 216, 140)
	mound(m, 18, C(104, 148, 82), C(84, 124, 68), GRASS)
	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 1.6) * 10, 3 + t * 30, math.sin(t * 0.8) * 5)
	end
	tube(m, spine, 14, 7.4, BARK, BARK_D, WOOD)
	-- gold bands wrapped round the trunk, thinning as they climb
	for i = 2, 9 do
		local d = 14 + (7.4 - 14) * ((i - 1) / 8)
		part(m, BALL, Vector3.new(d + 2.2, 2.4, d + 2.2), CFrame.new(spine[i]), (i % 2 == 0) and GOLD or GOLD_D, METAL)
	end
	local fork = spine[9]
	local ends = {}
	for k = 0, 6 do
		local a = (k / 7) * math.pi * 2 + 0.25
		local mid = fork + Vector3.new(math.cos(a) * 13, 10, math.sin(a) * 13)
		local tip = mid + Vector3.new(math.cos(a) * 14, 5, math.sin(a) * 14)
		tube(m, { fork, mid, tip }, 6.4, 2.6, BARK_D, GOLD_D, WOOD)
		ends[#ends + 1] = tip
	end
	for i, tip in ipairs(ends) do
		foliage(m, tip + Vector3.new(0, 3, 0), 16, 5.4, { PET, PET_L, GOLD_L }, 5, 12, 5.4, 5.0, 5810 + i * 7, FABRIC)
	end
	foliage(m, Vector3.new(0, 54, 0), 23, 7, { PET, PET_L, GOLD_L }, 7, 22, 5.4, 5.0, 5830, FABRIC)
	local r = Random.new(5840)
	for _ = 1, 16 do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 0.9)
		local ce, rad = math.cos(e), r:NextNumber(22, 28)
		local at = Vector3.new(math.cos(a) * ce * rad, 48 + math.sin(e) * 13, math.sin(a) * ce * rad)
		local face = CFrame.lookAt(at, at + Vector3.new(math.cos(a) * 4, math.sin(e) * 2 - 1, math.sin(a) * 4))
		blossom(m, at, face, r:NextNumber(1.0, 1.5), (r:NextNumber() > 0.7) and GOLD_L or PET_L, PET_D, GOLD, true)
	end

	-- a paper lantern hung from a bough, the only light in the biome
	local hang = Vector3.new(17, 40, 8)
	tube(m, { Vector3.new(13, 46, 6), hang + Vector3.new(0, 7, 0) }, 1.2, 1.0, GOLD_D, GOLD_D, METAL)
	part(m, CYL, Vector3.new(2.4, 12, 12), CFrame.new(hang + Vector3.new(0, 7.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD_D, METAL)
	for i = 0, 5 do
		local t = i / 5
		local w = 17 * math.sin((t * 0.82 + 0.16) * math.pi)
		local shell = part(m, BALL, Vector3.new(w, 3.4, w), CFrame.new(hang + Vector3.new(0, 4.4 - t * 13, 0)), C(250, 232, 208), FABRIC)
		shell.Transparency = 0.28
	end
	local flame = part(m, BALL, Vector3.new(8.4, 11, 8.4), CFrame.new(hang + Vector3.new(0, -1.4, 0)), FLAME, NEON)
	flame.Transparency = 0.3
	glow(flame, FLAME, 32, 2.1)
	part(m, CYL, Vector3.new(2.0, 10, 10), CFrame.new(hang + Vector3.new(0, -9.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD_D, METAL)
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		part(m, BALL, Vector3.new(1.2, 7.4, 1.2), CFrame.new(hang + Vector3.new(math.cos(a) * 2.6, -14, math.sin(a) * 2.6)), GOLD, METAL)
	end
	drift2(m, 20, { PET, PET_L, GOLD_L }, 28, 5850)
end

return Sakura
