--!nonstrict
-- Biome 5: sakura. The elegant biome — swept trunks, layered blossom, petals
-- on the ground, and the first use of gold trim. Restraint is the point: this
-- one should look expensive rather than loud.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, glow, canopy, petals, stem = Common.husk, Common.glow, Common.canopy, Common.petals, Common.stem
local C = Common.C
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
----------------------------------------------------------------

function Sakura.plants.PlumBlossom(m)
	local FLOWER, FLOWER_D = C(248, 200, 214), C(226, 152, 182)
	trunk(m, 0, 0, 16, 3.0, 2.0, 0.24, BARK, BARK_D)
	part(m, BALL, Vector3.new(10, 5, 10), CFrame.new(0, 2.0, 0), BARK_D, WOOD)
	-- plum branches are angular, almost zigzag: that is the plum read
	local tips = {}
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		local p1 = Vector3.new(math.cos(a) * 4, 17, math.sin(a) * 4)
		local p2 = p1 + Vector3.new(math.cos(a) * 7, 6, math.sin(a) * 7)
		local p3 = p2 + Vector3.new(math.cos(a + 0.7) * 6, 5, math.sin(a + 0.7) * 6)
		limb(m, Vector3.new(0, 14, 0), p1, 2.4, BARK, WOOD)
		limb(m, p1, p2, 2.0, BARK_D, WOOD)
		limb(m, p2, p3, 1.6, BARK, WOOD)
		table.insert(tips, p2); table.insert(tips, p3)
	end
	for i, t in ipairs(tips) do
		local face = CFrame.new(t) * CFrame.Angles(math.rad(-30), i * 0.9, 0)
		petals(m, face, 5, 6.4, 4.0, 1.2, FLOWER, FLOWER_D)
		part(m, BALL, Vector3.new(2.0, 1.4, 2.0), face, C(250, 232, 168), FABRIC)
	end
	drift(m, 15, { FLOWER, FLOWER_D }, 12, 5110)
end

function Sakura.plants.SakuraTree(m)
	-- a swept trunk and layered blossom shelves, not one round ball
	local x, y = 0, 0
	for i = 0, 6 do
		local t = i / 6
		x = t * t * 9
		y = 2.6 + i * 4.4
		part(m, CYL, Vector3.new(5.2, 6.4 - t * 2.6, 6.4 - t * 2.6),
			CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(90 - t * 20)),
			(i % 2 == 0) and BARK or BARK_D, WOOD)
	end
	part(m, BALL, Vector3.new(12, 6, 12), CFrame.new(0, 2.4, 0), BARK_D, WOOD)
	local crown = Vector3.new(x, y, 0)
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.4
		limb(m, crown, crown + Vector3.new(math.cos(a) * 12, 5, math.sin(a) * 12), 2.4, BARK, WOOD)
	end
	-- three flat shelves of blossom, the layered look of a cultivated sakura
	for shelf = 0, 2 do
		local sy = crown.Y + 4 + shelf * 6
		local rad = 20 - shelf * 4
		for k = 0, 5 do
			local a = (k / 6) * math.pi * 2 + shelf * 0.5
			part(m, BALL, Vector3.new(rad * 0.75, 6, rad * 0.75),
				CFrame.new(crown.X + math.cos(a) * rad * 0.55, sy, math.sin(a) * rad * 0.55),
				({ PINK, PINK_D, PINK_L })[(k % 3) + 1], GRASS)
		end
		pixels(m, crown.X, sy, 0, rad * 0.9, 3.0, rad * 0.9, 12, 3.4, { PINK, PINK_L, PINK_D }, 5210 + shelf)
	end
	drift(m, 22, { PINK, PINK_L }, 18, 5220)
end

function Sakura.plants.MapleTree(m)
	local RED, RED_D, ORANGE = C(200, 62, 52), C(152, 34, 34), C(232, 118, 48)
	trunk(m, 0, 0, 22, 3.6, 2.4, 0.06, C(104, 82, 70), C(74, 56, 48))
	part(m, BALL, Vector3.new(12, 6, 12), CFrame.new(0, 2.4, 0), C(74, 56, 48), WOOD)
	for k = 0, 3 do
		local a = k * (math.pi / 2) + 0.4
		limb(m, Vector3.new(0, 19, 0), Vector3.new(math.cos(a) * 10, 28, math.sin(a) * 10), 2.4, C(104, 82, 70), WOOD)
	end
	canopy(m, 0, 34, 0, 20, 9, { RED, RED_D, ORANGE }, 6, 5310)
	canopy(m, -11, 30, 5, 10, 5, { RED_D, RED }, 3, 5312)
	canopy(m, 11, 31, -5, 10, 5, { ORANGE, RED }, 3, 5314)
	-- a few loose leaves still falling
	local r = Random.new(5316)
	for i = 1, 8 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(8, 18)
		part(m, BALL, Vector3.new(3.4, 0.7, 4.4),
			CFrame.new(math.cos(a) * d, r:NextNumber(6, 22), math.sin(a) * d) * CFrame.Angles(r:NextNumber(0, 1), r:NextNumber(0, 6), 0),
			(i % 2 == 0) and RED or ORANGE, FABRIC)
	end
	drift(m, 20, { RED, ORANGE, RED_D }, 16, 5318)
end

function Sakura.plants.Wisteria(m)
	local VINE, VINE_D = C(112, 92, 72), C(80, 64, 50)
	local BLOOM, BLOOM_D, BLOOM_L = C(154, 132, 208), C(116, 96, 176), C(196, 180, 232)
	-- a pergola: wisteria needs a frame, and the frame makes the silhouette
	for _, sx in ipairs({ -12, 12 }) do
		for _, sz in ipairs({ -6, 6 }) do
			part(m, CYL, Vector3.new(26, 3.4, 3.4), CFrame.new(sx, 13, sz) * CFrame.Angles(0, 0, math.rad(90)), VINE_D, WOOD)
		end
	end
	for _, sz in ipairs({ -6, 6 }) do
		part(m, CYL, Vector3.new(28, 3.0, 3.0), CFrame.new(0, 26, sz) * CFrame.Angles(0, math.rad(90), 0), VINE, WOOD)
	end
	for k = -2, 2 do
		part(m, CYL, Vector3.new(14, 2.4, 2.4), CFrame.new(k * 5.4, 27, 0), VINE, WOOD)
	end
	-- the vine itself twisting up one post
	local prev = Vector3.new(-12, 1, -6)
	for i = 1, 8 do
		local a = i * 0.8
		local nxt = Vector3.new(-12 + math.cos(a) * 3.0, i * 3.4, -6 + math.sin(a) * 3.0)
		limb(m, prev, nxt, 2.2, (i % 2 == 0) and VINE or VINE_D, WOOD)
		prev = nxt
	end
	-- hanging racemes, longest in the middle
	local r = Random.new(5410)
	for gx = -2, 2 do
		for gz = -1, 1 do
			local len = 12 + (2 - math.abs(gx)) * 5 + r:NextNumber(0, 4)
			local x, z = gx * 5.4 + r:NextNumber(-1, 1), gz * 5.0
			for i = 0, math.floor(len / 3) do
				local t = i / (len / 3)
				local d = (3.4 - t * 2.2) * r:NextNumber(0.85, 1.15)
				part(m, BALL, Vector3.new(d, d, d), CFrame.new(x + math.sin(i) * 0.8, 26 - i * 3, z),
					({ BLOOM, BLOOM_D, BLOOM_L })[(i % 3) + 1], FABRIC)
			end
		end
	end
	drift(m, 18, { BLOOM, BLOOM_L }, 14, 5412)
end

function Sakura.plants.Peony(m)
	local LEAF, LEAF_D = C(64, 118, 66), C(44, 92, 52)
	local P, P_D, P_L = C(232, 96, 140), C(196, 58, 106), C(250, 172, 200)
	part(m, BALL, Vector3.new(24, 12, 24), CFrame.new(0, 5.4, 0), LEAF, GRASS)
	pixels(m, 0, 6, 0, 11.5, 5.4, 11.5, 20, 3.2, { LEAF, LEAF_D }, 5510)
	local heads = { { 0, 0, 26, 1.10 }, { -9, 6, 21, 0.92 }, { 8, -6, 22, 0.96 }, { 4, 9, 17, 0.82 } }
	for i, h in ipairs(heads) do
		local x, z, hy, s = h[1], h[2], h[3], h[4]
		stem(m, Vector3.new(x * 0.4, 6, z * 0.4), Vector3.new(x, hy - 5, z), 2.0, LEAF, LEAF_D, GRASS, 3)
		local face = CFrame.new(x, hy, z) * CFrame.Angles(math.rad(-22), i * 1.3, 0)
		-- a peony is many rings of petals, tightening toward the middle
		for ring = 0, 3 do
			local n = 9 - ring * 2
			local len = (14 - ring * 3) * s
			petals(m, face * CFrame.new(0, ring * 1.3, 0) * CFrame.Angles(0, ring * 0.4, math.rad(ring * 8)),
				n, len, len * 0.62, 1.8 * s, (ring % 2 == 0) and P or P_D, P_L)
		end
		part(m, BALL, Vector3.new(4.4 * s, 3.0 * s, 4.4 * s), face * CFrame.new(0, 5.4 * s, 0), C(250, 226, 152), FABRIC)
	end
	drift(m, 18, { P, P_L }, 12, 5512)
end

function Sakura.plants.Lotus(m)
	local PAD, PAD_D = C(76, 138, 82), C(52, 108, 64)
	local P, P_D, P_L = C(248, 186, 206), C(224, 140, 174), C(252, 226, 234)
	-- still water for the lotus to sit on
	local water = part(m, CYL, Vector3.new(1.6, 40, 40), CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.rad(90)), C(96, 156, 168), GLASS)
	water.Transparency, water.Reflectance = 0.5, 0.32
	part(m, CYL, Vector3.new(1.2, 44, 44), CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), C(72, 88, 84), SLATE)
	local r = Random.new(5610)
	for i = 1, 5 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(6, 16)
		local x, z = math.cos(a) * d, math.sin(a) * d
		part(m, CYL, Vector3.new(1.1, r:NextNumber(9, 14), r:NextNumber(9, 14)),
			CFrame.new(x, 2.4, z) * CFrame.Angles(0, 0, math.rad(90)), (i % 2 == 0) and PAD or PAD_D, GRASS)
		-- the notch every lily pad has
		part(m, BLOCK, Vector3.new(3.4, 1.4, 6.4), CFrame.new(x + math.cos(a) * 4.4, 2.4, z + math.sin(a) * 4.4) * CFrame.Angles(0, -a, 0), C(96, 156, 168), GLASS).Transparency = 0.5
	end
	for i, b in ipairs({ { 0, 0, 1.15 }, { -8, 7, 0.8 }, { 9, -5, 0.72 } }) do
		local x, z, s = b[1], b[2], b[3]
		stem(m, Vector3.new(x, 1.5, z), Vector3.new(x, 8 + 6 * s, z), 1.6, PAD, PAD_D, GRASS, 2)
		local face = CFrame.new(x, 9 + 6 * s, z) * CFrame.Angles(math.rad(-16), i * 1.1, 0)
		for ring = 0, 2 do
			petals(m, face * CFrame.new(0, ring * 1.6, 0) * CFrame.Angles(0, ring * 0.5, math.rad(ring * 12)),
				8 - ring, (16 - ring * 4) * s, (7 - ring * 1.4) * s, 1.6 * s,
				(ring == 0) and P_D or P, P_L)
		end
		part(m, CYL, Vector3.new(3.0 * s, 6.4 * s, 6.4 * s), face * CFrame.new(0, 4.4 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), C(226, 206, 120), FABRIC)
	end
end

function Sakura.plants.BonsaiPine(m)
	local POT, POT_D, SOIL = C(126, 74, 62), C(94, 52, 44), C(64, 52, 42)
	local NEEDLE, NEEDLE_D = C(56, 108, 62), C(38, 82, 50)
	-- the pot is half the read of a bonsai
	part(m, CYL, Vector3.new(11, 30, 30), CFrame.new(0, 5.5, 0) * CFrame.Angles(0, 0, math.rad(90)), POT, SLATE)
	part(m, CYL, Vector3.new(2.4, 33, 33), CFrame.new(0, 10.4, 0) * CFrame.Angles(0, 0, math.rad(90)), POT_D, SLATE)
	part(m, CYL, Vector3.new(2.4, 26, 26), CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), POT_D, SLATE)
	part(m, CYL, Vector3.new(1.6, 27, 27), CFrame.new(0, 11.4, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL, SLATE)
	pixels(m, 0, 11.6, 0, 12, 0.8, 12, 12, 2.2, { SOIL, C(88, 74, 58) }, 5710, SLATE)

	-- a trunk that leans hard and doubles back: formal slant style
	local pts = {
		Vector3.new(0, 12, 0), Vector3.new(-4, 20, 2), Vector3.new(-9, 26, -1),
		Vector3.new(-6, 32, -4), Vector3.new(0, 36, -3),
	}
	for i = 1, #pts - 1 do
		limb(m, pts[i], pts[i + 1], 5.4 - i * 0.7, (i % 2 == 0) and C(122, 96, 78) or C(90, 70, 56), WOOD)
	end
	-- flat needle pads, the shelves a bonsai is trained into
	local pads = { { -10, 26, -2, 11 }, { -2, 31, 4, 9 }, { 2, 37, -3, 12 }, { -8, 33, 4, 7 } }
	for i, p in ipairs(pads) do
		part(m, BALL, Vector3.new(p[4] * 2, 4.4, p[4] * 1.7), CFrame.new(p[1], p[2], p[3]), NEEDLE, GRASS)
		pixels(m, p[1], p[2], p[3], p[4], 1.8, p[4] * 0.85, 10, 2.6, { NEEDLE, NEEDLE_D }, 5720 + i)
	end
	-- one deadwood branch, stripped white: the mark of an old bonsai
	limb(m, Vector3.new(-6, 28, 0), Vector3.new(6, 33, 3), 1.8, C(216, 210, 196), WOOD)
end

function Sakura.plants.GoldenSakura(m)
	-- rarest of the biome. Gold leaf, a lantern in the crown, and the only
	-- sakura that lights the ground under it.
	local x, y = 0, 0
	for i = 0, 7 do
		local t = i / 7
		x = t * t * 10
		y = 2.6 + i * 4.6
		part(m, CYL, Vector3.new(5.4, 7.0 - t * 2.8, 7.0 - t * 2.8),
			CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(90 - t * 22)),
			(i % 2 == 0) and C(84, 66, 62) or C(58, 44, 42), WOOD)
		if i % 2 == 1 then
			part(m, CYL, Vector3.new(1.1, 7.6 - t * 2.8, 7.6 - t * 2.8),
				CFrame.new(x, y + 2.2, 0) * CFrame.Angles(0, 0, math.rad(90 - t * 22)), GOLD_D, METAL)
		end
	end
	part(m, BALL, Vector3.new(14, 7, 14), CFrame.new(0, 2.6, 0), C(58, 44, 42), WOOD)
	pixels(m, 0, 3, 0, 6.4, 2.0, 6.4, 8, 2.4, { GOLD_D, GOLD }, 5810, METAL)

	local crown = Vector3.new(x, y, 0)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.3
		limb(m, crown, crown + Vector3.new(math.cos(a) * 14, 6, math.sin(a) * 14), 2.6, C(84, 66, 62), WOOD)
	end
	-- four shelves, gold deepening toward the top
	for shelf = 0, 3 do
		local sy = crown.Y + 4 + shelf * 6.5
		local rad = 24 - shelf * 4.5
		for k = 0, 6 do
			local a = (k / 7) * math.pi * 2 + shelf * 0.42
			part(m, BALL, Vector3.new(rad * 0.72, 6.4, rad * 0.72),
				CFrame.new(crown.X + math.cos(a) * rad * 0.55, sy, math.sin(a) * rad * 0.55),
				({ C(250, 226, 168), GOLD, C(252, 240, 206) })[(k % 3) + 1], GRASS)
		end
		pixels(m, crown.X, sy, 0, rad * 0.9, 3.2, rad * 0.9, 12, 3.4, { GOLD, C(252, 238, 196), GOLD_D }, 5820 + shelf, METAL)
	end
	-- a hanging lantern under the crown
	local lz = Vector3.new(crown.X + 9, crown.Y + 3, 4)
	limb(m, crown + Vector3.new(6, 6, 3), lz, 1.0, GOLD_D, METAL)
	part(m, CYL, Vector3.new(9, 8, 8), CFrame.new(lz) * CFrame.Angles(0, 0, math.rad(90)), C(248, 236, 208), FABRIC)
	local flame = part(m, BALL, Vector3.new(5.4, 6.4, 5.4), CFrame.new(lz), C(255, 214, 130), NEON)
	flame.Transparency = 0.32
	glow(flame, C(255, 216, 140), 30, 2.0)
	for _, dy in ipairs({ -5.0, 5.0 }) do
		part(m, CYL, Vector3.new(1.6, 10, 10), CFrame.new(lz + Vector3.new(0, dy, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD, METAL)
	end
	drift(m, 26, { GOLD, C(252, 238, 196), C(250, 226, 168) }, 22, 5830)
end

return Sakura
