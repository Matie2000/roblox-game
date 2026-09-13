--!nonstrict
-- Biome 1: meadow. Deliberately the plainest set — every later biome has to
-- read as a step up from this one.

local Common = require(script.Parent.Common)
local part, limb = Common.part, Common.limb
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC = Common.GRASS, Common.WOOD, Common.FABRIC
local PEBBLE, SLATE, METAL = Common.PEBBLE, Common.SLATE, Common.METAL

local Meadow = { seeds = {}, plants = {} }

Meadow.name = "Meadow"

-- Slots run from common on the left to rarest on the right.
Meadow.order = {
	{ slot = 1, seed = "AppleSeed",      plant = "AppleTree" },
	{ slot = 2, seed = "CherrySeed",     plant = "CherryTree" },
	{ slot = 3, seed = "StrawberrySeed", plant = "StrawberryBush" },
	{ slot = 4, seed = "CloverSeed",     plant = "LuckyClover" },
	-- slot 5 deliberately empty: room for one more common meadow plant
	{ slot = 6, seed = "WheatGrain",     plant = "WheatStalk" },
	{ slot = 7, seed = "DaisySeed",      plant = "DaisyCluster" },
	{ slot = 8, seed = "SunflowerSeed",  plant = "Sunflower" },
}

----------------------------------------------------------------
-- Семечки. Гладкие, как и растения: эллипсоид-зерно, шов по меридиану,
-- крап по коже, где надо — хохолок или чашечка. Пиксельные версии сняты
-- по просьбе владельца: рядом с гладкими растениями они читались другой
-- игрой. Каждое семечко 15–18 студов в высоту, как и было: ноша в руках
-- и постамент стенда меряют по высоте.
----------------------------------------------------------------

local kernel, seam, freckle, tuft = Common.kernel, Common.seam, Common.freckle, Common.tuft

function Meadow.seeds.AppleSeed(m)
	local HUSK, HUSK_D, HUSK_L = C(122, 52, 34), C(74, 28, 20), C(184, 100, 62)
	local GRAIN, CREAM, CREAM_D = C(52, 20, 14), C(240, 226, 194), C(206, 178, 138)
	-- стоит на тупом конце, чуть завалено набок; нос наверху
	local base = CFrame.new(0.4, 7.2, 0) * CFrame.Angles(0, 0, math.rad(-8))
	kernel(m, base, 5.0, 7.0, 3.7, HUSK, HUSK_D, HUSK_L, FABRIC)
	-- сужение к носу: эллипсоид уже и выше, потом сам нос
	part(m, BALL, Vector3.new(6.8, 8.6, 5.0), base * CFrame.new(0, 3.6, 0), HUSK, FABRIC)
	part(m, BALL, Vector3.new(3.8, 5.4, 2.9), base * CFrame.new(0.2, 7.4, 0), HUSK_L, FABRIC)
	part(m, BALL, Vector3.new(1.9, 2.8, 1.5), base * CFrame.new(0.4, 9.7, 0.1), CREAM, FABRIC)
	-- шов по меридиану к зрителю и два волокна рядом
	seam(m, base, 5.0, 7.0, 3.7, math.rad(90), -0.9, 0.7, 6, 0.75, GRAIN, FABRIC)
	seam(m, base, 5.0, 7.0, 3.7, math.rad(62), -0.6, 0.5, 4, 0.45, HUSK_D, FABRIC)
	seam(m, base, 5.0, 7.0, 3.7, math.rad(118), -0.5, 0.4, 4, 0.45, HUSK_D, FABRIC)
	-- рубчик: светлая отметина у тупого конца, там, где семечко крепилось
	part(m, BALL, Vector3.new(2.2, 1.4, 1.8),
		base * CFrame.new(0, -6.4, 1.4) * CFrame.Angles(math.rad(-34), 0, 0), CREAM_D, FABRIC)
	freckle(m, base, 5.0, 7.0, 3.7, 10, 1.0, { GRAIN, HUSK_D, C(150, 66, 42) }, 913, FABRIC)
	-- блик-полоса вдоль плеча
	part(m, BALL, Vector3.new(1.3, 5.2, 0.9),
		base * CFrame.new(-2.8, 1.6, 2.4) * CFrame.Angles(0, 0, math.rad(8)), HUSK_L, FABRIC)
end

function Meadow.seeds.CherrySeed(m)
	local BASE, SHADE, LIGHT = C(226, 196, 148), C(178, 144, 100), C(246, 226, 188)
	local DEEP, SEAM, PIT = C(142, 108, 70), C(118, 88, 56), C(160, 128, 88)
	-- косточка стоит на носу, гребень по бокам, чтобы читался в силуэте
	local base = CFrame.new(0, 7.6, 0) * CFrame.Angles(math.rad(6), math.rad(20), math.rad(-5))
	kernel(m, base, 5.2, 6.8, 4.6, BASE, SHADE, LIGHT, PEBBLE)
	part(m, BALL, Vector3.new(4.0, 4.0, 3.6), base * CFrame.new(0, 5.6, 0), BASE, PEBBLE)
	part(m, BALL, Vector3.new(2.0, 2.2, 1.8), base * CFrame.new(0, 7.6, 0), DEEP, PEBBLE)
	part(m, BALL, Vector3.new(3.2, 2.6, 2.8), base * CFrame.new(0, -6.6, 0), SHADE, PEBBLE)
	-- гребень: бугорки цепочкой по левому и правому меридиану
	for _, a in ipairs({ 0, math.pi }) do
		local n = many(7, 4)
		for i = 0, n do
			local e = -0.8 + 1.6 * i / n
			local el = math.asin(e)
			local ce = math.cos(el)
			part(m, BALL, Vector3.new(2.0, 2.4, 1.6),
				base * CFrame.new(math.cos(a) * ce * 5.3, math.sin(el) * 6.9, math.sin(a) * ce * 4.7) * CFrame.Angles(0, -a, 0),
				(i % 2 == 0) and DEEP or SEAM, PEBBLE)
		end
		seam(m, base, 5.2, 6.8, 4.6, a, -0.85, 0.85, 7, 0.6, SEAM, PEBBLE)
	end
	-- ямки: косточка изрыта, а не отполирована
	freckle(m, base, 5.2, 6.8, 4.6, 16, 1.1, { PIT, SHADE, DEEP }, 90218, PEBBLE)
end

function Meadow.seeds.SunflowerSeed(m)
	local INK, INK_D, INK_L = C(58, 52, 50), C(30, 26, 26), C(96, 90, 86)
	local STRIPE, STRIPE_D, TIP = C(232, 226, 210), C(196, 188, 170), C(214, 200, 170)
	-- плоская капля стоит на широком конце, носом вверх, чуть повёрнута
	local base = CFrame.new(0.3, 8.0, 0) * CFrame.Angles(0, math.rad(-14), math.rad(-6))
	kernel(m, base, 4.6, 8.0, 2.4, INK, INK_D, INK_L, FABRIC)
	part(m, BALL, Vector3.new(6.4, 8.0, 3.6), base * CFrame.new(0, 3.0, 0), INK, FABRIC)
	part(m, BALL, Vector3.new(3.2, 4.6, 2.2), base * CFrame.new(0.1, 7.2, 0), INK_L, FABRIC)
	part(m, BALL, Vector3.new(1.6, 2.2, 1.3), base * CFrame.new(0.2, 9.2, 0), TIP, FABRIC)
	-- полосы: белые меридианы спереди и сзади, тёмный шов между ними
	for _, side in ipairs({ math.rad(90), math.rad(-90) }) do
		local n = many(5, 3)
		for i = 1, n do
			local a = side + (i - (n + 1) / 2) * math.rad(24)
			seam(m, base, 4.7, 8.1, 2.5, a, -0.88, 0.62, 7, (i % 2 == 0) and 0.9 or 0.7,
				(i % 2 == 0) and STRIPE or STRIPE_D, FABRIC)
		end
	end
	-- кромка: тонкий светлый кант по ребру капли
	seam(m, base, 4.7, 8.1, 2.5, 0, -0.9, 0.5, 6, 0.5, INK_L, FABRIC)
	seam(m, base, 4.7, 8.1, 2.5, math.pi, -0.9, 0.5, 6, 0.5, INK_L, FABRIC)
	-- кусочек соцветия у основания: коричневая чешуйка, из которой семечко вынули
	part(m, BALL, Vector3.new(6.0, 1.6, 5.0), CFrame.new(0.4, 0.8, 0.4) * CFrame.Angles(0, 0.4, 0), C(112, 78, 44), FABRIC)
	part(m, BALL, Vector3.new(3.6, 1.2, 3.0), CFrame.new(-1.2, 1.2, -1.0), C(140, 100, 56), FABRIC)
end

function Meadow.seeds.WheatGrain(m)
	local GRAIN, GRAIN_D, GRAIN_L = C(228, 188, 84), C(184, 142, 52), C(248, 222, 136)
	local CREASE, GERM = C(150, 110, 40), C(206, 166, 76)
	local CHAFF, CHAFF_D, HAIR = C(240, 224, 168), C(214, 194, 132), C(250, 242, 212)
	-- зерно стоит торчком, бороздкой к зрителю, в двух половинках чешуи
	local base = CFrame.new(0, 8.4, 0) * CFrame.Angles(math.rad(4), 0, math.rad(6))
	kernel(m, base, 3.7, 7.6, 3.2, GRAIN, GRAIN_D, GRAIN_L, FABRIC)
	part(m, BALL, Vector3.new(6.0, 7.0, 5.2), base * CFrame.new(0, 2.6, 0), GRAIN, FABRIC)
	-- бороздка по всей длине, с двумя валиками по краям
	seam(m, base, 3.75, 7.65, 3.25, math.rad(90), -0.85, 0.85, 7, 0.9, CREASE, FABRIC)
	seam(m, base, 3.75, 7.65, 3.25, math.rad(74), -0.7, 0.8, 6, 0.6, GRAIN_L, FABRIC)
	seam(m, base, 3.75, 7.65, 3.25, math.rad(106), -0.7, 0.8, 6, 0.6, GRAIN_L, FABRIC)
	-- зародыш внизу: овальная вмятина потемнее
	part(m, BALL, Vector3.new(2.4, 3.0, 1.2), base * CFrame.new(0, -5.4, 3.0) * CFrame.Angles(math.rad(-30), 0, 0), GERM, FABRIC)
	-- хохолок на макушке
	tuft(m, (base * CFrame.new(0, 7.4, 0)).Position, base.UpVector, 9, 3.2, 0.32, 0.55, { HAIR, CHAFF }, 1501, GRASS)
	-- две чешуи-колосковые, обнимающие зерно снизу, с остью у каждой
	for _, sx in ipairs({ -1, 1 }) do
		local cf = base * CFrame.new(sx * 3.4, -1.8, -0.8) * CFrame.Angles(0, 0, sx * math.rad(-16))
		part(m, BALL, Vector3.new(3.6, 10.0, 2.6), cf, (sx > 0) and CHAFF or CHAFF_D, FABRIC)
		part(m, BALL, Vector3.new(2.2, 7.0, 1.6), cf * CFrame.new(sx * 0.6, 0.4, 0.9), CHAFF_D, FABRIC)
		local tip = (cf * CFrame.new(0, 5.0, 0)).Position
		limb(m, tip, tip + Vector3.new(sx * 1.4, 7.4, -0.6), 0.45, CHAFF, GRASS)
	end
	-- пара зёрен, высыпавшихся к подножию
	part(m, BALL, Vector3.new(3.4, 2.2, 2.6), CFrame.new(4.8, 1.1, 1.6) * CFrame.Angles(0, 0.7, 0.3), GRAIN_D, FABRIC)
	part(m, BALL, Vector3.new(3.2, 2.0, 2.4), CFrame.new(-4.6, 1.0, 2.4) * CFrame.Angles(0, -0.5, -0.2), GRAIN, FABRIC)
end

function Meadow.seeds.StrawberrySeed(m)
	local FLESH, FLESH_D, FLESH_L = C(216, 46, 54), C(168, 24, 38), C(244, 108, 98)
	local ACH, ACH_D, ACH_L = C(226, 190, 96), C(178, 140, 60), C(246, 222, 150)
	local LEAF, LEAF_D = C(84, 150, 66), C(58, 116, 52)
	-- ломтик мякоти внизу: на нём семянка, ради которой всё
	local cup = CFrame.new(0, 3.0, 0)
	part(m, BALL, Vector3.new(13.0, 6.0, 12.0), cup, FLESH, FABRIC)
	part(m, BALL, Vector3.new(9.6, 4.4, 8.8), cup * CFrame.new(0, -1.2, 0), FLESH_D, FABRIC)
	part(m, BALL, Vector3.new(5.0, 2.2, 4.4), cup * CFrame.new(-2.6, 2.1, 2.2), FLESH_L, FABRIC)
	-- соседние семянки, утопленные в кожу ломтика
	freckle(m, cup, 6.5, 3.0, 6.0, 12, 1.5, { ACH, ACH_L, ACH_D }, 1302, FABRIC, { 0.05, 0.8 })
	-- чашелистики: три листочка, прилипшие к ломтику сбоку
	for i = 1, many(3, 2) do
		local a = 2.2 + i * 1.1
		local at = Vector3.new(math.cos(a) * 5.6, 4.2, math.sin(a) * 5.6)
		part(m, BALL, Vector3.new(3.0, 0.9, 5.4),
			CFrame.lookAt(at, at + Vector3.new(math.cos(a) * 4, -0.6, math.sin(a) * 4)), (i % 2 == 0) and LEAF or LEAF_D, GRASS)
	end
	-- сама семянка: капля стоит на ломтике, чуть завалена
	local base = CFrame.new(0.6, 10.2, 0.4) * CFrame.Angles(math.rad(8), math.rad(30), math.rad(-14))
	kernel(m, base, 4.0, 5.6, 3.4, ACH, ACH_D, ACH_L, FABRIC)
	part(m, BALL, Vector3.new(4.6, 5.0, 3.8), base * CFrame.new(0, 3.0, 0), ACH, FABRIC)
	part(m, BALL, Vector3.new(2.0, 2.6, 1.7), base * CFrame.new(0.2, 6.2, 0), ACH_D, FABRIC)
	seam(m, base, 4.05, 5.65, 3.45, math.rad(90), -0.8, 0.8, 6, 0.6, ACH_D, FABRIC)
	seam(m, base, 4.05, 5.65, 3.45, math.rad(-90), -0.8, 0.8, 6, 0.6, ACH_D, FABRIC)
	freckle(m, base, 4.0, 5.6, 3.4, 6, 0.8, { ACH_D, C(150, 112, 46) }, 1303, FABRIC)
end

function Meadow.seeds.CloverSeed(m)
	local SEED, SEED_D, SEED_L = C(214, 172, 74), C(160, 118, 44), C(240, 210, 128)
	local HILUM, STEMC, LEAF, LEAF_D = C(120, 84, 34), C(120, 178, 82), C(112, 194, 82), C(80, 150, 62)
	-- почка-фасолина лежит на боку: две доли с перехватом, рубчик во впадине
	local base = CFrame.new(0, 5.2, 0) * CFrame.Angles(math.rad(10), math.rad(24), math.rad(18))
	for _, sx in ipairs({ -1, 1 }) do
		local lobe = base * CFrame.new(sx * 3.4, 0, 0) * CFrame.Angles(0, 0, sx * math.rad(-12))
		kernel(m, lobe, 4.4, 4.6, 4.0, SEED, SEED_D, (sx > 0) and SEED_L or nil, FABRIC)
	end
	part(m, BALL, Vector3.new(6.6, 7.4, 6.8), base * CFrame.new(0, -0.9, 0), SEED, FABRIC)
	part(m, BALL, Vector3.new(4.0, 2.4, 2.6), base * CFrame.new(0, 3.5, 0), SEED_D, FABRIC)
	part(m, BALL, Vector3.new(2.2, 1.4, 1.6), base * CFrame.new(0, 3.9, 0.2), HILUM, FABRIC)
	freckle(m, base, 7.6, 4.6, 4.2, 8, 0.9, { SEED_D, C(184, 138, 50) }, 1401, FABRIC)
	-- росток из рубчика: стебелёк дугой и первый трёхдольный листик
	local p0 = (base * CFrame.new(0, 3.6, 0.4)).Position
	local p1 = p0 + Vector3.new(0.6, 3.2, 1.2)
	local p2 = p1 + Vector3.new(0.4, 3.4, 0.4)
	tube(m, { p0, p1, p2 }, 1.3, 0.9, STEMC, LEAF_D, GRASS)
	for i = 0, 2 do
		local la = i * 2.1 + 0.6
		local face = CFrame.new(p2) * CFrame.Angles(0, -la, 0) * CFrame.Angles(math.rad(-30), 0, 0)
		part(m, BALL, Vector3.new(2.8, 0.9, 3.4), face * CFrame.new(0, 0, -2.0), (i % 2 == 0) and LEAF or LEAF_D, GRASS)
		part(m, BALL, Vector3.new(1.4, 0.8, 1.4), face * CFrame.new(0, 0.2, -3.2), LEAF_D, GRASS)
	end
end

function Meadow.seeds.DaisySeed(m)
	local ACH, ACH_D, ACH_L = C(122, 114, 100), C(84, 78, 68), C(160, 152, 136)
	local RIB, HAIR, HAIR_D, CAP = C(70, 64, 56), C(250, 248, 240), C(224, 220, 208), C(190, 176, 120)
	-- ребристая семянка стоит с наклоном, на макушке хохолок-парашют
	local base = CFrame.new(0.2, 6.6, 0) * CFrame.Angles(math.rad(-6), math.rad(10), math.rad(-14))
	kernel(m, base, 3.0, 6.0, 3.0, ACH, ACH_D, ACH_L, FABRIC)
	part(m, BALL, Vector3.new(4.6, 5.6, 4.6), base * CFrame.new(0, 2.0, 0), ACH, FABRIC)
	part(m, BALL, Vector3.new(2.6, 2.4, 2.6), base * CFrame.new(0, -5.2, 0), ACH_D, FABRIC)
	local ribs = many(8, 4)
	for i = 1, ribs do
		local a = (i / ribs) * math.pi * 2
		seam(m, base, 3.1, 6.1, 3.1, a, -0.75, 0.82, 6, (i % 2 == 0) and 0.55 or 0.4, (i % 2 == 0) and RIB or ACH_L, FABRIC)
	end
	-- воротничок и хохолок: щетинки веером, как парашют, чуть растрёпанный
	local top = (base * CFrame.new(0, 6.0, 0)).Position
	part(m, BALL, Vector3.new(2.6, 1.2, 2.6), base * CFrame.new(0, 6.0, 0), CAP, FABRIC)
	tuft(m, top, base.UpVector, 16, 6.4, 0.34, 0.95, { HAIR, HAIR_D }, 1601, GRASS)
	tuft(m, top, base.UpVector, 8, 4.8, 0.28, 1.25, { HAIR_D, HAIR }, 1602, GRASS)
	-- пара семянок, выпавших из корзинки, у подножия
	part(m, BALL, Vector3.new(2.0, 3.6, 2.0), CFrame.new(4.4, 1.2, 1.0) * CFrame.Angles(0.3, 0.6, math.rad(80)), ACH_D, FABRIC)
	part(m, BALL, Vector3.new(1.8, 3.2, 1.8), CFrame.new(-3.8, 1.1, 2.2) * CFrame.Angles(-0.2, -0.4, math.rad(84)), ACH, FABRIC)
end

----------------------------------------------------------------
-- Plants. Smooth language: ellipsoids and tapered tubes only, no stepped
-- cubes. The meadow still has to read as the plainest set on the map, so it
-- earns its detail from leaf count and colour depth rather than from silhouette.
--
-- Second order detail rides on three shared bricks: `vein` for ribs, furrows
-- and seams, `ring` for what collects at the foot of a plant, `speck` for what
-- drifts around it. `ring`, `speck`, `foliage` and `petals` run their
-- own counts through `Common.many` already, so those calls keep a plain
-- literal; every loop written out here has to pass its own count through
-- `many` instead, or the garden build saves nothing.
----------------------------------------------------------------

-- Height of Common.mound's dome at a given radius. Ground clutter dropped at
-- one flat height either floats off the slope or sinks inside it.
local function domeY(rx, r)
	local t = math.clamp(r / rx, 0, 1)
	return rx * 0.22 + rx * 0.35 * math.sqrt(1 - t * t)
end

-- One leaf: the lamina, a darker underside so the blade has thickness, a
-- midrib and a few side veins. `face` looks along its own -Z, and that is
-- where the tip goes.
--
-- Every vein is given a sideways component on purpose. CFrame.lookAt along the
-- world up vector has no valid right vector and comes back NaN, and a NaN
-- CFrame throws the moment it is assigned to a part.
local function leafy(m, face, len, wid, top, under, ribCol, ribs)
	part(m, BALL, Vector3.new(wid, 1.0, len), face, top, GRASS)
	part(m, BALL, Vector3.new(wid * 0.72, 0.7, len * 0.84),
		face * CFrame.new(0, -0.5, 0), under, GRASS)
	vein(m, (face * CFrame.new(0, 0.55, len * 0.42)).Position,
		(face * CFrame.new(wid * 0.06, 0.55, -len * 0.44)).Position, 0.8, ribCol)
	local n = many(ribs or 3, 1)
	for i = 1, n do
		local t = (i - 0.3) / n
		local s = (i % 2 == 0) and 1 or -1
		vein(m, (face * CFrame.new(0, 0.6, len * (0.36 - t * 0.66))).Position,
			(face * CFrame.new(s * wid * 0.40, 0.6, len * (0.20 - t * 0.66))).Position, 0.5, ribCol)
	end
end

-- Apple, cherry and strawberry are the same flower, so they share one builder:
-- five petals, a throat, stamens, and optionally the bud beside it that dates
-- the branch. Without the stamens the head reads as a paper disc.
local function blossom(m, at, yaw, s, colA, colB, budCol, coreCol, budAt)
	local face = CFrame.new(at) * CFrame.Angles(math.rad(-64), yaw, 0)
	-- five is not a count to economise on: fewer and it stops being a blossom
	local n = many(5, 5)
	for p = 1, n do
		local pa = (p / n) * math.pi * 2
		part(m, BALL, Vector3.new(3.4 * s, 0.8, 3.8 * s),
			face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -2.2 * s) * CFrame.Angles(math.rad(-14), 0, 0),
			(p % 2 == 0) and colA or colB, FABRIC)
	end
	part(m, BALL, Vector3.new(2.0 * s, 1.2 * s, 2.0 * s), face * CFrame.new(0, 0, -0.3 * s), coreCol, FABRIC)
	local st = many(4, 2)
	for p = 1, st do
		local pa = p * 1.9
		part(m, BALL, Vector3.new(0.7 * s, 0.7 * s, 0.7 * s),
			face * CFrame.new(math.cos(pa) * 1.5 * s, math.sin(pa) * 1.5 * s, -1.4 * s), coreCol, FABRIC)
	end
	if budAt then
		part(m, BALL, Vector3.new(2.2 * s, 2.8 * s, 2.2 * s), CFrame.new(budAt), budCol, FABRIC)
		part(m, BALL, Vector3.new(1.7 * s, 1.3 * s, 1.7 * s),
			CFrame.new(budAt - Vector3.new(0, 1.4 * s, 0)), C(96, 150, 72), GRASS)
	end
end

-- A strawberry: a cone of ellipsoids with achenes pressed into the skin and a
-- collar of sepals over the shoulder. Unripe berries reuse it with pale tones.
local function berryCone(m, top, body, shade, sheen, seedCol, sepal, scale)
	-- the cone: shoulder at depth 0, tip at depth 4.4·scale, radius falling
	-- with depth. One function for both the body and the achenes, so the
	-- seeds sit ON the skin: before, their rows were spaced by a number the
	-- body did not know, and the lower rows floated under the berry
	local function radAt(depth)
		local t = math.clamp(depth / (4.4 * scale), 0, 1)
		return 3.2 * scale * (1 - t * 0.78)
	end
	for i = 0, 4 do
		local depth = 0.6 + i * 1.0 * scale
		local w = radAt(depth) * 2
		part(m, BALL, Vector3.new(w, 3.0 * scale, w),
			CFrame.new(top + Vector3.new(0, -depth - 0.6, 0)),
			(i % 2 == 0) and body or shade, FABRIC)
	end
	part(m, BALL, Vector3.new(1.8 * scale, 2.4 * scale, 1.8 * scale), CFrame.new(top + Vector3.new(0, -5.6 * scale - 0.4, 0)), shade, FABRIC)
	part(m, BALL, Vector3.new(3.6 * scale, 2.6 * scale, 3.6 * scale),
		CFrame.new(top + Vector3.new(0.8, -2.0, 0.7)), sheen, FABRIC)
	local n = many(16, 8)
	for si = 0, n - 1 do
		local depth = (0.8 + (si % 4) * 1.1) * scale
		local sa = si * 1.9 + (si % 4) * 0.4
		local sr = radAt(depth) * 0.96
		local sy = -depth - 0.6
		part(m, BALL, Vector3.new(0.8, 0.55, 0.8),
			CFrame.new(top + Vector3.new(math.cos(sa) * sr, sy, math.sin(sa) * sr)), seedCol, FABRIC)
	end
	local ns = many(6, 4)
	for si = 0, ns - 1 do
		local sa = (si / ns) * math.pi * 2
		part(m, BALL, Vector3.new(4.4 * scale, 0.8, 3.4 * scale),
			CFrame.new(top + Vector3.new(math.cos(sa) * 2.4, -0.4, math.sin(sa) * 2.4))
				* CFrame.Angles(0, -sa, math.rad(22)), sepal, GRASS)
	end
end

function Meadow.plants.AppleTree(m)
	local BARK, BARK_D, BARK_L = C(112, 82, 58), C(82, 58, 40), C(142, 108, 78)
	local FURROW = C(64, 44, 30)
	local LEAF, LEAF_D, LEAF_L = C(70, 142, 66), C(46, 108, 52), C(112, 176, 84)
	local RED, RED_D, RED_L = C(206, 54, 52), C(158, 30, 36), C(238, 108, 88)
	local UNRIPE, UNRIPE_D = C(152, 182, 78), C(112, 148, 58)
	local MOSS, LICHEN, STONE = C(96, 158, 70), C(164, 190, 152), C(146, 144, 136)
	local PET, PET_D, POLLEN = C(250, 240, 242), C(232, 198, 212), C(248, 216, 116)
	-- Насыпь ужата с 15 до 9: под деревом в 60 студов она читалась
	-- курганом, а на грядке съедала половину участка. Всё, что лежит
	-- на земле, пересчитано на новый радиус.
	mound(m, 9, C(104, 152, 74), C(84, 130, 62), GRASS)

	-- the ground under an orchard tree: turf at the collar, windfall leaves
	-- further out, stones half buried at the rim where the grass gives up
	ring(m, Vector3.new(0, domeY(9, 4.0) - 0.9, 0), 4.0, 11, 2.4, { MOSS, LEAF_D }, 1101, GRASS, 1.5, 0.65)
	ring(m, Vector3.new(0, domeY(9, 7.2) - 0.6, 0), 7.2, 13, 2.6, { LEAF, LEAF_D, C(172, 134, 64) }, 1102, GRASS, 0.5, 0.28)
	ring(m, Vector3.new(0, 1.0, 0), 10.4, 7, 2.4, { STONE, C(118, 116, 110) }, 1103, PEBBLE, 0.5, 0.7)

	local spine = {}
	for i = 0, 7 do
		local t = i / 7
		spine[i + 1] = Vector3.new(math.sin(t * 1.0) * 3.4, 3 + t * 22, math.sin(t * 0.6) * 2)
	end
	tube(m, spine, 11, 6.4, BARK, BARK_D, WOOD)

	-- a point on the bark at height fraction t and angle a. 0.48 of the
	-- diameter instead of 0.5, so every furrow bites into the trunk
	local function bark(t, a)
		local d = (11 + (6.4 - 11) * t) * 0.48
		return Vector3.new(math.sin(t * 1.0) * 3.4 + math.cos(a) * d, 3 + t * 22,
			math.sin(t * 0.6) * 2 + math.sin(a) * d)
	end
	-- furrows running up the bark, each spiralling a little: a vein whose
	-- direction is the world up vector comes back NaN from CFrame.lookAt
	local br = Random.new(1104)
	local furrows = many(9, 3)
	for k = 1, furrows do
		local a0 = (k / furrows) * math.pi * 2 + br:NextNumber(-0.22, 0.22)
		local t0 = br:NextNumber(0.02, 0.22)
		local span = br:NextNumber(0.45, 0.72)
		local segs = many(4, 2)
		for s = 0, segs - 1 do
			local ta = t0 + (s / segs) * span
			local tb = t0 + ((s + 1) / segs) * span
			vein(m, bark(ta, a0 + ta * 1.2), bark(tb, a0 + tb * 1.2), 1.6,
				(s % 2 == 0) and FURROW or BARK_D, WOOD)
		end
	end
	-- a burl, and the lichen that always takes the shaded flank
	part(m, BALL, Vector3.new(5.6, 4.4, 4.8), CFrame.new(3.8, 12.5, 2.2), BARK_L, WOOD)
	part(m, BALL, Vector3.new(3.0, 2.2, 2.4), CFrame.new(4.4, 12.9, 2.8), BARK_D, WOOD)
	for k = 1, many(8, 3) do
		local t, a = br:NextNumber(0.08, 0.72), br:NextNumber(1.2, 3.6)
		local s = br:NextNumber(1.8, 3.6)
		part(m, BALL, Vector3.new(s, s * 0.5, s * 0.8),
			CFrame.new(bark(t, a)) * CFrame.Angles(0, -a, 0),
			(k % 2 == 0) and LICHEN or MOSS, GRASS)
	end

	-- a root flare, so the trunk grows out of the ground rather than sitting on it
	local flares = many(7, 4)
	for k = 0, flares - 1 do
		local a = (k / flares) * math.pi * 2 + br:NextNumber(-0.15, 0.15)
		local w = br:NextNumber(0.85, 1.2)
		part(m, BALL, Vector3.new(4.6 * w, 4.0 * w, 8.0 * w),
			CFrame.lookAt(Vector3.new(math.cos(a) * 3.8, 3.4, math.sin(a) * 3.8),
				Vector3.new(math.cos(a) * 9.5, 1.2, math.sin(a) * 9.5)), BARK_D, WOOD)
	end

	local fork = spine[8]
	local tips = {}
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.35
		local mid = fork + Vector3.new(math.cos(a) * 7, 7, math.sin(a) * 7)
		local tip = mid + Vector3.new(math.cos(a) * 8, 6, math.sin(a) * 8)
		tube(m, { fork, mid, tip }, 5.4, 2.4, BARK_D, BARK_L, WOOD)
		tips[#tips + 1] = tip
		-- twigs off the limb, each ending in a small spray of leaves. Without
		-- them the canopy meets the branch as a hard edge
		local twigs = many(3, 1)
		for j = 1, twigs do
			local ja = a + (j - (twigs + 1) * 0.5) * 0.5
			local from = mid:Lerp(tip, 0.2 + 0.7 * (j / (twigs + 1)))
			-- the twig droops outward past the canopy skin: a spray buried
			-- inside the leaf mass is swallowed the same way fruit is
			local to = from + Vector3.new(math.cos(ja) * 7.5, -1.0, math.sin(ja) * 7.5)
			tube(m, { from, to }, 1.7, 0.9, BARK_D, BARK_L, WOOD)
			for l = 1, many(2, 1) do
				local la = ja + (l * 2 - 3) * 0.8
				local at = to + Vector3.new(math.cos(la) * 3.4, 0.4, math.sin(la) * 3.4)
				leafy(m, CFrame.lookAt(at, at + Vector3.new(math.cos(la) * 5, -1.6, math.sin(la) * 5)),
					7.6, 4.2, (l % 2 == 0) and LEAF or LEAF_L, LEAF_D, LEAF_D, 2)
			end
		end
	end

	foliage(m, Vector3.new(0, 42, 0), 20, 14, { LEAF, LEAF_D, LEAF_L }, 7, 34, 8.4, 5.4, 1110)
	for i, tip in ipairs(tips) do
		foliage(m, tip + Vector3.new(0, 3, 0), 11, 8, { LEAF, LEAF_L, LEAF_D }, 3, 14, 7.4, 4.6, 1120 + i)
	end
	-- smaller masses wedged between the big ones: a canopy stays one lump
	-- until it has more than one edge and a gap between them
	for i = 1, many(4, 1) do
		local a = i * 1.9
		foliage(m, Vector3.new(math.cos(a) * 13, 33 + (i % 2) * 7, math.sin(a) * 13),
			7.4, 6.0, { LEAF_D, LEAF, LEAF_L }, 2, 7, 6.4, 4.0, 1140 + i)
	end

	-- fruit has to hang outside the canopy: at the radius the leaves occupy it
	-- is simply swallowed, and the tree reads as a plain green ball
	local r = Random.new(1130)
	local apples = many(8, 4)
	for k = 0, apples - 1 do
		local a = (k / apples) * math.pi * 2 + 0.4
		local d = r:NextNumber(19, 23)
		local hangFrom = Vector3.new(math.cos(a) * d, 38 + r:NextNumber(-5, 3), math.sin(a) * d)
		local at = hangFrom + Vector3.new(0, -9, 0)
		fruit(m, at, 4.0, 3.8, 4.0, RED, RED_D, RED_L, LEAF_D, hangFrom)
		-- the dry calyx an apple keeps at its bottom, and the blush band
		part(m, BALL, Vector3.new(1.6, 1.2, 1.6), CFrame.new(at + Vector3.new(0, -3.7, 0)), C(120, 88, 58), FABRIC)
		part(m, BALL, Vector3.new(3.4, 3.0, 1.6), CFrame.new(at + Vector3.new(-1.6, 0.4, 2.6)), RED_L, FABRIC)
		part(m, BALL, Vector3.new(4.4, 1.0, 6.4),
			CFrame.lookAt(at + Vector3.new(0, 4.0, 0), at + Vector3.new(math.cos(a) * 5, 5.4, math.sin(a) * 5)), LEAF_D, GRASS)
	end
	-- the same tree carries fruit at every age: hard green ovaries where the
	-- blossom has just dropped, and flowers that have not set at all
	for k = 1, many(5, 2) do
		local a = k * 1.27 + 0.2
		local d = r:NextNumber(16, 21)
		local hangFrom = Vector3.new(math.cos(a) * d, 34 + r:NextNumber(-3, 6), math.sin(a) * d)
		fruit(m, hangFrom + Vector3.new(0, -5.4, 0), 2.2, 2.2, 2.2, UNRIPE, UNRIPE_D, nil, LEAF_D, hangFrom)
	end
	for k = 1, many(3, 1) do
		local a = k * 2.1 + 1.1
		local d = r:NextNumber(17, 22)
		local at = Vector3.new(math.cos(a) * d, 36 + r:NextNumber(-4, 4), math.sin(a) * d)
		tube(m, { at + Vector3.new(0, 4.4, 0), at }, 1.2, 0.9, LEAF_D, LEAF_D, GRASS)
		blossom(m, at, a, 1.0, PET, PET_D, PET_D, POLLEN, at + Vector3.new(2.6, 1.4, 1.2))
	end

	-- windfalls in the grass, each with a leaf blown down beside it
	for k = 1, many(3, 1) do
		local a = k * 2.3
		local d = r:NextNumber(5.5, 8.5)
		local at = Vector3.new(math.cos(a) * d, domeY(9, d) + 2.6, math.sin(a) * d)
		fruit(m, at, 3.4, 3.2, 3.4, (k % 2 == 0) and RED or RED_D, C(132, 24, 30), RED_L, nil, nil)
		part(m, BALL, Vector3.new(3.4, 0.8, 5.0),
			CFrame.new(at + Vector3.new(2.4, -1.9, 1.6)) * CFrame.Angles(0, a, 0), LEAF_D, GRASS)
	end
	-- gnats over the crown
	speck(m, Vector3.new(0, 40, 0), 24, 10, 16, 0.8, { POLLEN, PET, LEAF_L }, 1160)
end

function Meadow.plants.CherryTree(m)
	local BARK, BARK_D, BARK_L = C(96, 68, 62), C(68, 46, 44), C(126, 96, 88)
	local PINK, PINK_D, PINK_L = C(238, 176, 200), C(214, 140, 176), C(250, 214, 228)
	local LEAF, LEAF_D, LEAF_L = C(96, 152, 82), C(66, 118, 62), C(138, 190, 104)
	local CH, CH_D, CH_L = C(198, 40, 62), C(150, 22, 46), C(232, 92, 104)
	local UNRIPE, UNRIPE_D = C(212, 186, 92), C(168, 146, 62)
	local POLLEN, MOSS, STONE = C(250, 226, 130), C(96, 158, 70), C(146, 144, 136)
	mound(m, 9, C(104, 152, 74), C(84, 130, 62), GRASS)

	-- the drift of spent blossom a cherry always stands in
	ring(m, Vector3.new(0, domeY(9, 4.2) - 0.7, 0), 4.2, 12, 2.2, { PINK_L, PINK, MOSS }, 1201, GRASS, 1.2, 0.4)
	ring(m, Vector3.new(0, domeY(9, 7.4) - 0.5, 0), 7.4, 14, 2.4, { PINK_L, PINK_D, LEAF_D }, 1202, GRASS, 0.5, 0.28)
	ring(m, Vector3.new(0, 1.0, 0), 10.4, 8, 2.2, { STONE, MOSS }, 1203, PEBBLE, 0.5, 0.7)

	local spine = {}
	for i = 0, 6 do
		local t = i / 6
		spine[i + 1] = Vector3.new(math.sin(t * 1.4) * 5, 3 + t * 19, math.sin(t * 0.5) * 2)
	end
	tube(m, spine, 9.4, 5.4, BARK, BARK_D, WOOD)
	-- the horizontal lenticel bands a cherry trunk always shows. A loop over
	-- spine nodes has no count to hand `many`, so the lever moves the step
	local band = (many(6, 3) < 6) and 2 or 1
	for i = 2, 7, band do
		local d = 9.4 + (5.4 - 9.4) * ((i - 1) / 6)
		part(m, BALL, Vector3.new(d + 0.9, 0.9, d + 0.9), CFrame.new(spine[i]), BARK_L, WOOD)
	end
	-- and the dashes that break those bands up when you stand under the tree
	local br = Random.new(1204)
	local dashes = many(14, 5)
	for k = 1, dashes do
		local i = 2 + (k % 6)
		local d = (9.4 + (5.4 - 9.4) * ((i - 1) / 6)) * 0.48
		local a = br:NextNumber(0, math.pi * 2)
		local c = spine[i] + Vector3.new(0, br:NextNumber(-1.6, 1.6), 0)
		vein(m, c + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d),
			c + Vector3.new(math.cos(a + 0.55) * d, 0.35, math.sin(a + 0.55) * d), 1.1, BARK_D, WOOD)
	end

	local fork = spine[7]
	local tips = {}
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.3
		local mid = fork + Vector3.new(math.cos(a) * 8, 8, math.sin(a) * 8)
		local tip = mid + Vector3.new(math.cos(a) * 9, 5, math.sin(a) * 9)
		tube(m, { fork, mid, tip }, 4.6, 2.0, BARK_D, BARK_L, WOOD)
		tips[#tips + 1] = tip
		-- flowering spurs: cherry blossom comes off short twigs on the wood,
		-- not off the tips, and that is what keeps the tree from reading as candy floss
		local spurs = many(2, 1)
		for j = 1, spurs do
			local ja = a + (j - (spurs + 1) * 0.5) * 1.1
			local from = mid:Lerp(tip, 0.25 + 0.6 * (j / (spurs + 1)))
			-- pushed out past the blossom mass: a flower inside it is
			-- swallowed exactly the way fruit inside a canopy is
			local to = from + Vector3.new(math.cos(ja) * 8.0, -0.5, math.sin(ja) * 8.0)
			tube(m, { from, to }, 1.5, 0.8, BARK_D, BARK_L, WOOD)
			blossom(m, to, ja, 1.0, PINK_L, PINK, PINK_D, POLLEN, to + Vector3.new(2.4, 1.6, 1.4))
		end
	end

	for i, tip in ipairs(tips) do
		foliage(m, tip + Vector3.new(0, 3.4, 0), 12, 8, { PINK, PINK_L, PINK_D }, 4, 16, 6.4, 5.4, 1210 + i, FABRIC)
	end
	foliage(m, Vector3.new(0, 40, 0), 17, 11, { PINK, PINK_D, PINK_L }, 6, 26, 6.0, 5.0, 1230, FABRIC)

	-- single flowers over the skin of the mass: a pink cloud reads as cotton
	-- wool until something in it has petals you can count
	local fr = Random.new(1250)
	for _ = 1, many(8, 3) do
		local a, e = fr:NextNumber(0, math.pi * 2), fr:NextNumber(-0.35, 0.8)
		local ce = math.cos(e)
		local at = Vector3.new(math.cos(a) * ce * 18, 40 + math.sin(e) * 12, math.sin(a) * ce * 18)
		blossom(m, at, a, 0.9, PINK_L, PINK, PINK_D, POLLEN, nil)
	end

	-- green leaves showing through the blossom, ribbed so they are not chips
	local r = Random.new(1240)
	for _ = 1, many(14, 5) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.3, 0.9)
		local ce, rad = math.cos(e), r:NextNumber(13, 19)
		local on = Vector3.new(math.cos(a) * ce * rad, 38 + math.sin(e) * 11, math.sin(a) * ce * rad)
		leafy(m, CFrame.lookAt(on, on + Vector3.new(math.cos(a) * 5, -2, math.sin(a) * 5)),
			8.4, 3.6, (r:NextNumber() > 0.5) and LEAF or LEAF_L, LEAF_D, LEAF_D, 1)
	end

	-- cherries in pairs, the way they hang off one spur, with a green one
	-- ripening beside every ripe pair
	local bunches = many(8, 4)
	for k = 0, bunches - 1 do
		local a = (k / bunches) * math.pi * 2 + 0.5
		local d = r:NextNumber(16, 21)
		local hangFrom = Vector3.new(math.cos(a) * d, 34, math.sin(a) * d)
		for s = -1, 1, 2 do
			local at = hangFrom + Vector3.new(s * 2.6, -10 - (s + 1) * 2, 0)
			tube(m, { hangFrom, at + Vector3.new(0, 2.2, 0) }, 1.1, 0.9, LEAF_D, LEAF_D, GRASS)
			part(m, BALL, Vector3.new(5.0, 5.0, 5.0), CFrame.new(at), CH, FABRIC)
			part(m, BALL, Vector3.new(3.6, 3.2, 3.6), CFrame.new(at + Vector3.new(0, -0.8, 0)), CH_D, FABRIC)
			part(m, BALL, Vector3.new(2.2, 1.8, 2.2), CFrame.new(at + Vector3.new(1.2, 1.4, 1.0)), CH_L, FABRIC)
		end
		local green = hangFrom + Vector3.new(0, -6.4, 2.8)
		tube(m, { hangFrom, green + Vector3.new(0, 1.8, 0) }, 1.0, 0.8, LEAF_D, LEAF_D, GRASS)
		part(m, BALL, Vector3.new(3.4, 3.4, 3.4), CFrame.new(green), UNRIPE, FABRIC)
		part(m, BALL, Vector3.new(2.4, 2.2, 2.4), CFrame.new(green + Vector3.new(0, -0.6, 0)), UNRIPE_D, FABRIC)
		leafy(m, CFrame.lookAt(hangFrom, hangFrom + Vector3.new(math.cos(a) * 5, -1.4, math.sin(a) * 5)),
			7.4, 3.2, LEAF, LEAF_D, LEAF_D, 1)
	end
	-- petals coming off the tree
	speck(m, Vector3.new(0, 34, 0), 22, 14, 18, 0.9, { PINK_L, PINK, POLLEN }, 1260)
end

function Meadow.plants.StrawberryBush(m)
	local LEAF, LEAF_D, LEAF_L = C(64, 138, 62), C(42, 104, 50), C(104, 176, 84)
	local STEMC = C(96, 152, 72)
	local BERRY, BERRY_D, BERRY_L = C(214, 44, 52), C(166, 22, 38), C(244, 104, 96)
	local UNRIPE, UNRIPE_D, UNRIPE_L = C(228, 226, 178), C(160, 186, 100), C(242, 244, 208)
	local SEEDC, PET, PET_D, CORE = C(248, 226, 150), C(250, 250, 246), C(228, 232, 236), C(248, 214, 96)
	local RIB, MOSS, STONE = C(46, 96, 46), C(96, 158, 70), C(146, 144, 136)
	mound(m, 7.5, C(96, 72, 54), C(78, 58, 44), GRASS)
	ring(m, Vector3.new(0, domeY(7.5, 4.2) - 0.8, 0), 4.2, 10, 2.2, { MOSS, LEAF_D }, 1301, GRASS, 1.2, 0.6)
	ring(m, Vector3.new(0, 1.0, 0), 8.6, 8, 2.0, { STONE, C(120, 118, 112), MOSS }, 1302, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 13, 0), 14, 6, 10, 0.7, { PET, CORE, LEAF_L }, 1303)

	-- A low rosette of trifoliate leaves: a petiole from the crown to a hub,
	-- and three leaflets off the hub, each ONE oval lamina with a midrib,
	-- side veins and a toothed rim. The channelled `blade` used before
	-- split every leaflet into two rows of laminae, and eighteen of those
	-- on one bush read as a heap of green pads.
	local r = Random.new(1310)
	local hubs = many(7, 5)
	for k = 0, hubs - 1 do
		local yaw = (k / hubs) * math.pi * 2 + 0.2
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local reach = 4.4 + (k % 2) * 1.8
		local lift = 6.6 + (k % 3) * 1.8
		local hub = dir * reach + Vector3.new(0, lift, 0)
		tube(m, { Vector3.new(0, 3, 0), dir * (reach * 0.5) + Vector3.new(0, lift * 0.75, 0), hub }, 1.5, 1.0, STEMC, LEAF_D, GRASS)
		part(m, BALL, Vector3.new(1.8, 1.4, 1.8), CFrame.new(hub), STEMC, GRASS)
		for l = -1, 1 do
			local ly = yaw + l * 0.78
			local ldir = Vector3.new(math.cos(ly), 0, math.sin(ly))
			local ll = 5.6 - math.abs(l) * 0.6
			-- the leaflet lies out from the hub, tilted down at the tip a
			-- little and cupped up at the sides
			local at = hub + ldir * (ll * 0.5 + 0.6) + Vector3.new(0, -0.3, 0)
			local face = CFrame.lookAt(at, at + ldir * 4 + Vector3.new(0, -0.9, 0))
			leafy(m, face, ll, 4.4, (k % 2 == 0) and LEAF or LEAF_L, LEAF_D, RIB, 3)
			-- the rounded teeth a strawberry leaflet is edged with
			local nt = many(3, 2)
			for j = 1, nt do
				local tt = (j - 0.5) / nt
				local w = 2.2 * math.sin(tt * math.pi) + 0.3
				for sg = -1, 1, 2 do
					part(m, BALL, Vector3.new(1.1, 0.7, 1.3), face * CFrame.new(sg * w, 0.1, ll * 0.5 - tt * ll), LEAF_D, GRASS)
				end
			end
		end
	end

	-- runners crawling out over the soil, each ending in a daughter plant.
	-- That is how a strawberry actually spreads, and it gives the clump an age
	local runs = many(4, 2)
	for k = 0, runs - 1 do
		local a = (k / runs) * math.pi * 2 + 0.8
		local endAt = Vector3.new(math.cos(a) * 11, 1.6, math.sin(a) * 11)
		tube(m, { Vector3.new(0, 3.4, 0), Vector3.new(math.cos(a) * 5.5, domeY(7.5, 5.5) + 0.8, math.sin(a) * 5.5), endAt },
			1.3, 0.9, STEMC, LEAF_D, GRASS)
		part(m, BALL, Vector3.new(2.6, 1.8, 2.6), CFrame.new(endAt), STEMC, GRASS)
		for l = 1, many(3, 2) do
			local la = a + (l - 2) * 1.1
			local at = endAt + Vector3.new(math.cos(la) * 2.6, 1.2, math.sin(la) * 2.6)
			leafy(m, CFrame.lookAt(at, at + Vector3.new(math.cos(la) * 4, -0.5, math.sin(la) * 4)),
				4.8, 3.8, LEAF_L, LEAF_D, RIB, 1)
		end
	end

	-- the berries hang past the skirt of the leaves on their own stalks,
	-- arching out of the crown and down, the fruit just clear of the soil
	local berries = many(9, 5)
	for k = 0, berries - 1 do
		local a = (k / berries) * math.pi * 2 + 0.4
		local d = r:NextNumber(9.5, 12)
		local top = Vector3.new(math.cos(a) * d, r:NextNumber(5.4, 7.4), math.sin(a) * d)
		tube(m, { Vector3.new(math.cos(a) * 1.6, 3.4, math.sin(a) * 1.6),
			Vector3.new(math.cos(a) * d * 0.55, 8.6, math.sin(a) * d * 0.55), top + Vector3.new(0, 2.2, 0) },
			1.3, 0.9, STEMC, LEAF_D, GRASS)
		if k % 4 == 2 then
			-- a flower where a berry has not set yet, and the bud behind it
			blossom(m, top, a, 1.15, PET, PET_D, PET_D, CORE, top + Vector3.new(math.cos(a) * 3.0, 1.2, math.sin(a) * 3.0))
		elseif k % 4 == 3 then
			-- one still ripening: white shoulders, green tip, seeds already dark
			berryCone(m, top, UNRIPE, UNRIPE_D, UNRIPE_L, LEAF_D, LEAF_D, 0.86)
		else
			berryCone(m, top, BERRY, BERRY_D, BERRY_L, SEEDC, LEAF_D, 1.0)
		end
	end
end

function Meadow.plants.LuckyClover(m)
	-- The one model on the map that had to be rebuilt three times, and the
	-- reason was the same every time: a clover leaflet drawn as one lump reads
	-- as a green clot. It is TWO round lobes meeting at a throat, the notch
	-- between them faces AWAY from the stem, and that notch is the silhouette.
	local STEMC, STEM_D = C(88, 158, 62), C(66, 128, 50)
	local LEAF, LEAF_D, LEAF_L = C(104, 190, 76), C(74, 150, 58), C(148, 218, 110)
	local BAND, RIB = C(198, 240, 156), C(60, 122, 48)
	local PET, PET_D, CORE = C(250, 250, 248), C(226, 232, 236), C(246, 216, 128)
	local BROWN, MOSS, STONE = C(196, 172, 108), C(88, 152, 64), C(146, 144, 136)
	mound(m, 7, C(92, 148, 66), C(74, 124, 56), GRASS)
	ring(m, Vector3.new(0, domeY(7, 3.8) - 0.8, 0), 3.8, 12, 2.2, { MOSS, LEAF_D, LEAF }, 1401, GRASS, 1.4, 0.6)
	ring(m, Vector3.new(0, 1.0, 0), 8.0, 9, 1.9, { STONE, MOSS }, 1402, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 18, 0), 14, 8, 10, 0.7, { CORE, PET, LEAF_L }, 1403)

	-- One leaflet. The lobes are splayed 31 degrees off the petiole axis: any
	-- less and their outer ends touch, the notch closes and the heart is a blob
	-- again. `face` looks along its own -Z, which is the way the leaflet points.
	local function leaflet(face, len, tone, under)
		part(m, BALL, Vector3.new(len * 0.52, 1.3, len * 0.46), face * CFrame.new(0, 0, -len * 0.12), under, GRASS)
		for s = -1, 1, 2 do
			local lobe = face * CFrame.Angles(0, -s * math.rad(31), 0) * CFrame.new(0, 0, -len * 0.56)
			part(m, BALL, Vector3.new(len * 0.74, 1.3, len * 1.02), lobe, tone, GRASS)
			part(m, BALL, Vector3.new(len * 0.60, 0.9, len * 0.82), lobe * CFrame.new(0, -0.7, 0), under, GRASS)
			-- the outer shoulder is rounder than an ellipse gets on its own
			part(m, BALL, Vector3.new(len * 0.58, 1.2, len * 0.54),
				lobe * CFrame.new(s * len * 0.10, 0.05, -len * 0.30), tone, GRASS)
			vein(m, (face * CFrame.new(0, 0.78, -len * 0.10)).Position,
				(lobe * CFrame.new(0, 0.78, -len * 0.34)).Position, 0.7, RIB)
			-- the pale chevron, laid as an arc across the lobe. A straight bar
			-- across both lobes bridges the notch and undoes the whole shape
			local nb = many(3, 2)
			for j = 1, nb do
				local t = (j - 0.5) / nb
				part(m, BALL, Vector3.new(len * 0.30, 0.9, len * 0.20),
					lobe * CFrame.new(s * len * (0.26 - t * 0.34), 0.66, len * (0.18 - t * 0.30))
						* CFrame.Angles(0, s * 0.6, 0), BAND, GRASS)
			end
		end
	end

	-- Six heads on a smaller footprint. Four big ones on 8.4-stud reaches
	-- tilted up to 38 degrees stood the leaflets on edge and left the two
	-- halves of a lobe crossing each other: the head read as broken. The
	-- tilt now stays under 24 degrees, the leaflets are shorter than the
	-- petiole is tall, and each head faces its own way.
	-- Leaf heads lower and wider than the flowers: the flower heads used to
	-- sit inside the leaf dome at the same heights and came out with
	-- leaflets through them. Leaves 9 to 17 up, flowers 22 and over.
	local heads = {
		{ yaw = 0.4, reach = 6.4, lift = 15, tilt = 18, s = 1.0 },
		{ yaw = 1.5, reach = 8.0, lift = 11, tilt = 24, s = 0.86 },
		{ yaw = 2.6, reach = 5.6, lift = 17, tilt = 14, s = 0.94 },
		{ yaw = 3.7, reach = 8.2, lift = 9, tilt = 22, s = 0.80 },
		{ yaw = 4.8, reach = 6.8, lift = 13, tilt = 20, s = 0.9 },
		{ yaw = 5.8, reach = 7.6, lift = 10, tilt = 24, s = 0.78 },
	}
	for hi = 1, many(#heads, 4) do
		local h = heads[hi]
		local dir = Vector3.new(math.cos(h.yaw), 0, math.sin(h.yaw))
		local hub = dir * h.reach + Vector3.new(0, h.lift, 0)
		tube(m, { Vector3.new(0, 2.4, 0), dir * (h.reach * 0.35) + Vector3.new(0, h.lift * 0.55, 0), hub },
			2.0, 1.4, STEMC, STEM_D, GRASS)
		part(m, BALL, Vector3.new(2.4, 1.7, 2.4), CFrame.new(hub), STEM_D, GRASS)
		-- the stipules at the foot of the petiole, where it clasps the stolon
		part(m, BALL, Vector3.new(2.0, 2.8, 1.3),
			CFrame.new(dir * 1.6 + Vector3.new(0, 4.0, 0)) * CFrame.Angles(0, -h.yaw, math.rad(14)), STEM_D, GRASS)
		-- four leaflets, each a pair of lobes with a notch between them
		for l = 0, 3 do
			local la = h.yaw + (l / 4) * math.pi * 2 + 0.4
			local face = CFrame.new(hub) * CFrame.Angles(0, -la, 0) * CFrame.Angles(math.rad(-h.tilt), 0, 0)
			local reach = 6.6 * h.s
			tube(m, { hub, (face * CFrame.new(0, 0, -reach * 0.42)).Position }, 1.1, 0.9, STEM_D, LEAF_D, GRASS)
			leaflet(face * CFrame.new(0, 0, -reach * 0.42), 6.2 * h.s, (l % 2 == 0) and LEAF or LEAF_L, LEAF_D)
		end
	end

	-- a young head that has not unfolded: the leaflets are still pinched
	-- together and pointing up, which is what a clover shoot looks like
	do
		local dir = Vector3.new(math.cos(3.2), 0, math.sin(3.2))
		local hub = dir * 3.2 + Vector3.new(0, 20, 0)
		tube(m, { Vector3.new(0, 2.4, 0), dir * 2.0 + Vector3.new(0, 13, 0), hub }, 1.8, 1.2, STEMC, STEM_D, GRASS)
		local nl = many(4, 3)
		for l = 1, nl do
			local la = 2.6 + (l / nl) * math.pi * 2
			part(m, BALL, Vector3.new(2.6, 5.4, 1.8),
				CFrame.new(hub + Vector3.new(math.cos(la) * 1.3, 2.4, math.sin(la) * 1.3))
					* CFrame.Angles(0, -la, math.rad(12)), (l % 2 == 0) and LEAF_L or LEAF, GRASS)
		end
		part(m, BALL, Vector3.new(2.2, 1.6, 2.2), CFrame.new(hub), STEM_D, GRASS)
	end

	-- three flower heads: a ball of tiny florets, not a daisy. The lowest ring
	-- of florets browns off and turns down first, and that is what dates a head
	-- four flower heads on the tallest stems, clear above the leaves: a ball
	-- of tiny florets on a pink-tinged core, the lowest ring browned off
	local yaws = { 1.1, 4.3, 2.9, 5.6 }
	for fi = 1, many(4, 3) do
		local fy = yaws[fi]
		local dir = Vector3.new(math.cos(fy), 0, math.sin(fy))
		local top = dir * (5.0 + (fi % 2) * 2.0) + Vector3.new(0, 29 - fi * 2.2, 0)
		tube(m, { Vector3.new(0, 2.4, 0), dir * 2.2 + Vector3.new(0, top.Y * 0.6, 0), top }, 1.7, 1.2, STEMC, STEM_D, GRASS)
		local r = Random.new(1410 + fi)
		local florets = many(28, 10)
		for _ = 1, florets do
			local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.6, 1.1)
			local ce = math.cos(e)
			local at = top + Vector3.new(math.cos(a) * ce * 2.6, math.sin(e) * 3.0, math.sin(a) * ce * 2.6)
			part(m, BALL, Vector3.new(1.3, 2.6, 1.3), CFrame.lookAt(at, at + (at - top)),
				(r:NextNumber() > 0.35) and PET or ((r:NextNumber() > 0.5) and PET_D or C(240, 214, 226)), FABRIC)
		end
		part(m, BALL, Vector3.new(3.2, 3.0, 3.2), CFrame.new(top), CORE, FABRIC)
		-- the spent ring hanging under the head, plus the green collar it sits in
		ring(m, top - Vector3.new(0, 2.6, 0), 2.6, 8, 1.6, { BROWN, PET_D }, 1420 + fi, FABRIC, 0.6, 1.4)
		ring(m, top - Vector3.new(0, 3.5, 0), 2.1, 7, 1.5, { LEAF_D, STEM_D }, 1430 + fi, GRASS, 0.5, 0.7)
		-- a bee on the biggest head
		if fi == 1 then
			local bee = top + Vector3.new(2.0, 3.2, 1.4)
			part(m, BALL, Vector3.new(1.4, 1.2, 2.0), CFrame.new(bee) * CFrame.Angles(0, 0.6, 0), C(240, 200, 70), FABRIC)
			part(m, BALL, Vector3.new(1.5, 1.0, 0.5), CFrame.new(bee) * CFrame.Angles(0, 0.6, 0) * CFrame.new(0, 0.1, 0.1), C(40, 34, 30), FABRIC)
			part(m, BALL, Vector3.new(1.0, 0.9, 1.0), CFrame.new(bee + Vector3.new(0.6, 0.2, 1.0)), C(40, 34, 30), FABRIC)
			for sd = -1, 1, 2 do
				local wing = part(m, BALL, Vector3.new(1.4, 0.15, 0.8), CFrame.new(bee + Vector3.new(sd * 0.9, 0.7, 0)) * CFrame.Angles(0, 0.6, sd * 0.3), C(226, 236, 248), GLASS)
				wing.Transparency = 0.4
			end
		end
	end
	-- dew on two leaflets, and a snail come for the shade
	for k = 1, many(4, 2) do
		local h = heads[(k % #heads) + 1]
		local at = Vector3.new(math.cos(h.yaw) * (h.reach + 3.0), h.lift + 0.9, math.sin(h.yaw) * (h.reach + 3.0))
		local drop = part(m, BALL, Vector3.new(1.0, 0.8, 1.0), CFrame.new(at), C(214, 236, 240), GLASS)
		drop.Transparency = 0.3
	end
	local sn = Vector3.new(4.6, domeY(7, 5.0) + 0.6, 4.4)
	part(m, BALL, Vector3.new(2.4, 2.2, 2.0), CFrame.new(sn) * CFrame.Angles(0, 0.7, math.rad(18)), C(176, 136, 88), FABRIC)
	part(m, BALL, Vector3.new(1.1, 0.7, 2.8), CFrame.new(sn + Vector3.new(0.6, -0.9, 1.1)) * CFrame.Angles(0, 0.5, 0), C(150, 150, 110), FABRIC)
end

function Meadow.plants.WheatStalk(m)
	local STALKC, STALK_D, STALK_L = C(206, 184, 96), C(170, 146, 66), C(232, 214, 138)
	local GRAIN, GRAIN_D, GRAIN_L = C(226, 186, 78), C(186, 146, 48), C(246, 220, 130)
	-- Blades in ripe-straw tones, not spring green: the green ones sat on
	-- golden culms like a different plant. The ripe field is one colour
	-- family, blades a shade duller than the stems
	local BLADE, BLADE_D, RIB = C(196, 178, 94), C(158, 140, 70), C(140, 122, 54)
	local CHAFF, STONE = C(238, 220, 160), C(146, 144, 136)
	mound(m, 9, C(112, 96, 62), C(92, 78, 52), GRASS)
	-- straw litter at the foot, stones at the rim, chaff in the air
	ring(m, Vector3.new(0, domeY(9, 5.0) - 0.7, 0), 5.0, 12, 2.2, { STALK_D, BLADE_D, GRAIN_D }, 1501, GRASS, 1.0, 0.4)
	ring(m, Vector3.new(0, 1.0, 0), 10.2, 8, 2.0, { STONE, C(120, 118, 112) }, 1502, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 30, 0), 14, 14, 12, 0.7, { CHAFF, GRAIN_L, STALK_L }, 1503)

	-- Seven culms on a ring, not scattered at random: two ears seven studs
	-- wide inside a nine-stud circle cannot help crossing, and the random
	-- draw put three of them through one another. Each culm rises from the
	-- dome height at its own radius, so the foot sits IN the soil instead
	-- of on a flat plane three studs up, and leans outward, away from its
	-- neighbours
	local r = Random.new(1510)
	local stalks = many(7, 4)
	for k = 1, stalks do
		local a = (k / stalks) * math.pi * 2 + r:NextNumber(-0.2, 0.2)
		local d = (k == stalks) and 0 or r:NextNumber(4.2, 6.0)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(30, 42)
		local lean = (d > 0) and r:NextNumber(0.10, 0.22) or 0.04
		local y0 = domeY(9, d) - 0.6
		local spine = {}
		for i = 0, 5 do
			local t = i / 5
			spine[i + 1] = Vector3.new(x + math.cos(a) * lean * t * t * 14, y0 + t * h, z + math.sin(a) * lean * t * t * 14)
		end
		tube(m, spine, 2.0, 1.3, STALKC, STALK_D, GRASS)
		-- the swollen node a culm carries at every joint
		for i = 2, 4 do
			part(m, BALL, Vector3.new(3.0, 1.4, 3.0), CFrame.new(spine[i]), STALK_D, GRASS)
		end
		-- the leaf blades that sheath a wheat culm
		local blades = many(3, 2)
		for s = 0, blades - 1 do
			local at = spine[2 + (s % 3)]
			local by = a + s * 2.4
			local pts = arc(at, by, 15, 6, 12, 4, 0)
			blade(m, pts, 3.4, 14, (s % 2 == 0) and BLADE or BLADE_D, STALK_D, nil, GRASS)
			-- parallel veins: that is the whole difference between a grass
			-- blade and a leaf, and it costs one part a stroke
			for j = 1, many(3, 1) do
				local off = (j - 2) * 0.9
				vein(m, pts[1] + Vector3.new(off, 0.5, 0), pts[5] + Vector3.new(off * 0.4, 0.5, 0), 0.45, RIB)
			end
		end
		-- the ear: grain in four ranks, each with its own awn
		local top = spine[6]
		local rows = many(6, 3)
		local ranks = many(4, 3)
		for i = 0, rows - 1 do
			local t = i / rows
			local y = top.Y + t * 13
			local w = 3.4 * (1 - t * 0.42)
			for s = 0, ranks - 1 do
				local sa = (s / ranks) * math.pi * 2 + i * 0.5
				local at = Vector3.new(top.X + lean * 2 + math.cos(sa) * w, y, top.Z + math.sin(sa) * w)
				part(m, BALL, Vector3.new(3.0, 4.0, 3.0), CFrame.new(at) * CFrame.Angles(0, -sa, math.rad(16)),
					((i + s) % 3 == 0) and GRAIN_L or GRAIN, FABRIC)
				part(m, BALL, Vector3.new(2.0, 2.6, 2.0), CFrame.new(at + Vector3.new(0, -0.8, 0)), GRAIN_D, FABRIC)
				-- the glume: the husk half that wraps each grain and catches the light
				if (i + s) % 2 == 0 then
					part(m, BALL, Vector3.new(2.2, 3.0, 1.4),
						CFrame.new(at + Vector3.new(math.cos(sa) * 1.2, 0.3, math.sin(sa) * 1.2))
							* CFrame.Angles(0, -sa, math.rad(10)), STALK_L, FABRIC)
				end
				-- every grain carries an awn. The rank facing out gets the long
				-- tapered pair, the rest a single fine bristle: one part each,
				-- and it is the awns that make an ear read as wheat at all
				if s == 0 then
					tube(m, { at, at + Vector3.new(math.cos(sa) * 2.4, 10 + t * 5, math.sin(sa) * 2.4) },
						0.8, 0.4, STALK_L, STALK_L, GRASS)
				else
					limb(m, at, at + Vector3.new(math.cos(sa) * 2.0, 7.5 + t * 4, math.sin(sa) * 2.0), 0.55,
						(s % 2 == 0) and STALK_L or GRAIN_L, GRASS)
				end
			end
		end
		part(m, BALL, Vector3.new(2.6, 3.4, 2.6), CFrame.new(top + Vector3.new(lean * 2, 13.4, 0)), GRAIN_L, FABRIC)
		-- the sheath where the culm leaves the ground: a pale collar of dry
		-- leaf base, so the stem does not just pierce the soil
		part(m, BALL, Vector3.new(3.6, 3.0, 3.6), CFrame.new(spine[1] + Vector3.new(0, 0.8, 0)), BLADE_D, GRASS)
	end
end

function Meadow.plants.DaisyCluster(m)
	local STEMC, STEM_D = C(92, 158, 66), C(68, 126, 52)
	local LEAF, LEAF_D, LEAF_L = C(84, 162, 70), C(58, 124, 56), C(124, 194, 92)
	local PET, PET_D, PET_W = C(252, 252, 250), C(228, 234, 238), C(244, 246, 250)
	local BLUSH = C(244, 200, 210)
	local CORE, CORE_D, CORE_L = C(248, 206, 76), C(214, 164, 44), C(252, 232, 132)
	local RIB, MOSS, STONE = C(52, 112, 52), C(96, 158, 70), C(146, 144, 136)
	mound(m, 7.5, C(96, 148, 68), C(78, 126, 58), GRASS)
	ring(m, Vector3.new(0, domeY(7.5, 4.2) - 0.8, 0), 4.2, 12, 2.2, { MOSS, LEAF_D }, 1601, GRASS, 1.3, 0.6)
	ring(m, Vector3.new(0, 1.0, 0), 8.6, 9, 2.0, { STONE, MOSS, PET_D }, 1602, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 24, 0), 18, 10, 12, 0.7, { CORE_L, PET, LEAF_L }, 1603)

	-- a basal rosette, so the stems rise out of leaves and not out of soil
	local rosette = many(11, 5)
	for k = 0, rosette - 1 do
		local yaw = (k / rosette) * math.pi * 2 + 0.3
		local pts = arc(Vector3.new(0, 3.0, 0), yaw, 11, 3.0, 3.6, 3, 0)
		blade(m, pts, 5.0, 20, (k % 2 == 0) and LEAF or LEAF_D, LEAF_D, nil, GRASS)
		vein(m, pts[1] + Vector3.new(0, 0.6, 0), pts[4] + Vector3.new(0, 0.6, 0), 0.7, RIB)
		-- the rounded teeth a daisy leaf is scalloped with
		for j = 1, many(2, 1) do
			for s = -1, 1, 2 do
				local at = pts[j + 1]
				part(m, BALL, Vector3.new(2.6, 0.9, 2.6),
					CFrame.new(at + Vector3.new(-math.sin(yaw) * s * 2.4, 0.2, math.cos(yaw) * s * 2.4)), LEAF_D, GRASS)
			end
		end
	end

	-- Heads spread over a wider ring than before: eight heads twenty studs
	-- across inside a twelve-stud circle stacked three deep and the clump
	-- read as one white lump. Reach 9-15 and staggered heights keep every
	-- head its own flower.
	local heads = {
		{ 0.3, 12, 30, 1.1 }, { 1.4, 14, 24, 0.95 }, { 2.5, 9, 34, 1.05 },
		{ 3.6, 15, 21, 0.85 }, { 4.7, 12, 27, 1.0 }, { 5.6, 15, 17, 0.75 },
		{ 1.95, 6, 22, 0.9 }, { 4.15, 5, 31, 0.8 },
	}
	for hi = 1, many(#heads, 4) do
		local h = heads[hi]
		local yaw, reach, lift, s = h[1], h[2], h[3], h[4]
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local top = dir * reach + Vector3.new(0, lift, 0)
		tube(m, { Vector3.new(0, 3, 0), dir * (reach * 0.4) + Vector3.new(0, lift * 0.55, 0), top }, 1.8, 1.3, STEMC, STEM_D, GRASS)
		-- a couple of small leaves clasping the stem
		for l = 0, many(3, 2) - 1 do
			local at = Vector3.new(dir.X * reach * 0.4, lift * (0.3 + l * 0.2), dir.Z * reach * 0.4)
			part(m, BALL, Vector3.new(2.6, 0.9, 7.4),
				CFrame.lookAt(at, at + Vector3.new(math.cos(yaw + l * 2.2) * 4, 1.4, math.sin(yaw + l * 2.2) * 4)), LEAF_D, GRASS)
		end
		-- ONE frame for the whole head, normal on local +Y, tilted outward
		-- along the stem's own direction and up toward the light. The old
		-- head put the rays in local XZ and the disc florets in local XY —
		-- two perpendicular planes — the same bug the sunflower once had:
		-- the yellow centre stood edge-on to its own petals.
		-- Yaw first, then pitch: with pitch inside the yaw the normal never
		-- moves and every head faces the same way whatever its stem does.
		local face = CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - yaw, 0)
			* CFrame.Angles(math.rad(34 + (hi % 3) * 8), 0, 0)
		for rank = 0, 2 do
			local n = many(13 - rank * 3, 6)
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + rank * 0.24
				local ln = (9.4 - rank * 2.2) * s
				local turn = face * CFrame.Angles(0, -a, 0)
				-- positive pitch lifts the tip (local -Z) toward the normal:
				-- the inner ranks cup up, the outer rank lies nearly flat
				part(m, BALL, Vector3.new(3.0 * s, 0.9, ln),
					turn * CFrame.new(0, rank * 0.7, -ln * 0.62) * CFrame.Angles(math.rad(4 + rank * 9), 0, 0),
					((k + rank) % 3 == 0) and PET_W or PET, FABRIC)
				if rank == 0 then
					part(m, BALL, Vector3.new(2.2 * s, 0.6, ln * 0.8),
						turn * CFrame.new(0, -0.6, -ln * 0.62) * CFrame.Angles(math.rad(4), 0, 0), PET_D, FABRIC)
					-- the pink flush on the back of the outer rays, which is
					-- the one thing that keeps a white flower from reading as paper
					if k % 3 == 0 then
						part(m, BALL, Vector3.new(1.6 * s, 0.7, ln * 0.46),
							turn * CFrame.new(0, -0.9, -ln * 0.86) * CFrame.Angles(math.rad(4), 0, 0), BLUSH, FABRIC)
					end
				end
			end
		end
		part(m, BALL, Vector3.new(7.4 * s, 3.4 * s, 7.4 * s), face * CFrame.new(0, 0.6, 0), CORE, FABRIC)
		local r = Random.new(1610 + hi)
		for _ = 1, many(12, 5) do
			local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 2.8 * s)
			part(m, BALL, Vector3.new(1.6, 1.6, 1.6), face * CFrame.new(math.cos(a) * d, 1.9 * s, math.sin(a) * d), CORE_D, FABRIC)
		end
		-- the rim of disc florets that have actually opened: a daisy centre
		-- opens from the outside in, and the ring of them is what shows it
		local nd = many(9, 5)
		for k = 1, nd do
			local a = (k / nd) * math.pi * 2 + 0.3
			part(m, BALL, Vector3.new(1.3 * s, 1.3 * s, 1.3 * s),
				face * CFrame.new(math.cos(a) * 3.2 * s, 1.5 * s, math.sin(a) * 3.2 * s), CORE_L, FABRIC)
		end
		-- the green cup under the head, and the bracts fanning off it; both
		-- sit BEHIND the disc, down the normal, not beside it
		part(m, BALL, Vector3.new(6.4 * s, 2.6 * s, 6.4 * s), face * CFrame.new(0, -1.6, 0), LEAF_D, GRASS)
		local nbr = many(7, 4)
		for k = 0, nbr - 1 do
			local a = (k / nbr) * math.pi * 2 + hi * 0.3
			part(m, BALL, Vector3.new(2.0 * s, 0.8, 3.6 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -1.9, -3.4 * s) * CFrame.Angles(math.rad(-18), 0, 0), LEAF_D, GRASS)
		end
	end

	-- buds at three ages: a clump of daisies never opens all at once
	local buds = many(3, 1)
	for b = 1, buds do
		local yaw = 0.9 + b * 2.0
		local reach, lift = 5 + b * 2, 14 + b * 3
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local top = dir * reach + Vector3.new(0, lift, 0)
		tube(m, { Vector3.new(0, 3, 0), dir * (reach * 0.4) + Vector3.new(0, lift * 0.55, 0), top }, 1.6, 1.1, STEMC, STEM_D, GRASS)
		part(m, BALL, Vector3.new(4.6, 4.2, 4.6), CFrame.new(top), LEAF_D, GRASS)
		ring(m, top + Vector3.new(0, 0.6, 0), 2.2, 7, 1.8, { LEAF_D, LEAF }, 1640 + b, GRASS, 0.8, 0.9)
		if b == buds then
			-- one of them is half open, the outer rays already out of the cup
			local nk = many(7, 4)
			for k = 1, nk do
				local a = (k / nk) * math.pi * 2
				part(m, BALL, Vector3.new(2.2, 0.8, 5.4),
					CFrame.new(top + Vector3.new(math.cos(a) * 1.6, 3.0, math.sin(a) * 1.6))
						* CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(58), 0, 0), PET, FABRIC)
			end
			part(m, BALL, Vector3.new(3.4, 2.0, 3.4), CFrame.new(top + Vector3.new(0, 3.4, 0)), CORE, FABRIC)
		end
	end
end

function Meadow.plants.Sunflower(m)
	-- the rarest of the meadow, so it gets the tallest silhouette and the
	-- deepest colour layering, but still no glow: that belongs to later biomes
	local STALKC, STALK_D, STALK_L = C(86, 142, 60), C(62, 112, 46), C(122, 176, 82)
	local LEAF, LEAF_D, LEAF_L = C(74, 146, 62), C(50, 112, 50), C(112, 180, 84)
	local PET, PET_D, PET_L = C(248, 194, 44), C(212, 150, 24), C(252, 226, 122)
	local DISC, DISC_D, DISC_L = C(96, 62, 34), C(66, 40, 22), C(140, 96, 48)
	local RIB, POLLEN = C(44, 100, 44), C(250, 222, 108)
	local MOSS, STONE = C(96, 158, 70), C(146, 144, 136)
	mound(m, 9.5, C(96, 74, 54), C(78, 60, 44), GRASS)
	-- turf at the collar, dropped petals further out, stones at the rim
	ring(m, Vector3.new(0, domeY(9.5, 5.0) - 0.8, 0), 5.0, 12, 2.4, { MOSS, LEAF_D, C(150, 120, 60) }, 1701, GRASS, 1.3, 0.6)
	ring(m, Vector3.new(0, domeY(9.5, 7.8) - 0.5, 0), 7.8, 11, 2.2, { PET_D, LEAF_D, PET }, 1702, GRASS, 0.5, 0.3)
	ring(m, Vector3.new(0, 1.0, 0), 10.8, 8, 2.2, { STONE, MOSS }, 1703, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 46, 0), 22, 16, 16, 0.8, { POLLEN, PET_L, LEAF_L }, 1704)

	local heads = { { 0, 0, 58, 1.0 }, { -12, 9, 38, 0.66 } }
	for hi, hd in ipairs(heads) do
		local ox, oz, h, s = hd[1], hd[2], hd[3], hd[4]
		local spine = {}
		for i = 0, 6 do
			local t = i / 6
			spine[i + 1] = Vector3.new(ox + math.sin(t * 0.9) * 3 * s, 3 + t * h, oz + math.sin(t * 0.5) * 2 * s)
		end
		tube(m, spine, 5.4 * s, 3.0 * s, STALKC, STALK_D, GRASS)
		-- the fine hairs that make a sunflower stalk look coarse up close
		local hair = (many(6, 3) < 6) and 2 or 1
		for i = 2, 7, hair do
			local d = (5.4 + (3.0 - 5.4) * ((i - 1) / 6)) * s
			part(m, BALL, Vector3.new(d + 0.7, 1.6, d + 0.7), CFrame.new(spine[i]), STALK_L, GRASS)
		end

		local leaves = many(6, 3)
		for l = 0, leaves - 1 do
			local ly = l * 1.35 + hi
			local at = spine[2 + (l % 4)]
			local pts = arc(at, ly, 19 * s, 5 * s, 13 * s, 4, (l % 2 == 0) and 0.4 or -0.4)
			tube(m, pts, 1.8 * s, 0.9, STALK_D, STALKC, GRASS)
			blade(m, pts, 15 * s, 20, (l % 2 == 0) and LEAF or LEAF_L, LEAF_D, LEAF_D, GRASS)
			-- a sunflower leaf is coarse: heavy side veins off the midrib and
			-- a rim of blunt teeth. Without them it is a green paddle
			for j = 1, many(3, 1) do
				local base = pts[math.min(j + 1, 5)]
				local sg = (j % 2 == 0) and 1 or -1
				vein(m, base + Vector3.new(0, 0.8, 0),
					base + Vector3.new(-math.sin(ly) * sg * 6.4 * s, 1.0, math.cos(ly) * sg * 6.4 * s), 0.8, RIB)
			end
			for j = 1, many(2, 1) do
				for sg = -1, 1, 2 do
					local at2 = pts[j + 2]
					part(m, BALL, Vector3.new(4.0 * s, 0.9, 4.0 * s),
						CFrame.new(at2 + Vector3.new(-math.sin(ly) * sg * 7.0 * s, 0.1, math.cos(ly) * sg * 7.0 * s)),
						LEAF_D, GRASS)
				end
			end
		end

		local top = spine[7]
		-- THE HEAD FRAME: local +Y is the flower's normal, the petals and
		-- the disc lie in local XZ. The first version laid the disc in XZ
		-- but the seed spiral and the pollen ring in XY — a plane at right
		-- angles to the flower — so the seeds showed as one vertical strip
		-- down the middle and the bract disc, offset sideways instead of
		-- backwards, peeked out as a green half-moon. Pitch first, then yaw
		-- about the world axis: the yaw turns where the head looks, not
		-- just how the petals are phased. The big head faces the viewer
		-- side (+Z) and up, the small one turns off to the side
		local face = CFrame.new(top + Vector3.new(0, 3 * s, 0))
			* CFrame.Angles(0, (hi - 1) * 0.9, 0) * CFrame.Angles(math.rad(64), 0, 0)
		-- from the back forward: the bract disc, the bracts, three ranks of
		-- ray florets, the seed disc, the seeds on its dome, pollen at the rim
		part(m, BALL, Vector3.new(20 * s, 5 * s, 20 * s), face * CFrame.new(0, -1.8 * s, 0), LEAF_D, GRASS)
		local bracts = many(18, 7)
		for k = 0, bracts - 1 do
			local a = (k / bracts) * math.pi * 2
			part(m, BALL, Vector3.new(4.4 * s, 1.2, 9.4 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -0.6 * s, -9.4 * s) * CFrame.Angles(math.rad(-22), 0, 0), LEAF, GRASS)
		end
		for rank = 0, 2 do
			local n = many(15 - rank * 4, 6)
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + rank * 0.2
				local ln = (17 - rank * 4) * s
				local turn = face * CFrame.Angles(0, -a, 0)
				local lay = CFrame.new(0, rank * 0.9, -ln * 0.62) * CFrame.Angles(math.rad(13 + rank * 9), 0, 0)
				part(m, BALL, Vector3.new(6.0 * s, 1.3, ln), turn * lay,
					((k + rank) % 3 == 0) and PET_L or PET, FABRIC)
				part(m, BALL, Vector3.new(4.4 * s, 0.8, ln * 0.8),
					turn * CFrame.new(0, rank * 0.9 - 0.8, -ln * 0.62) * CFrame.Angles(math.rad(13 + rank * 9), 0, 0),
					PET_D, FABRIC)
				-- the crease down a ray floret. A petal without one is a shard
				if rank < 2 then
					vein(m, (turn * lay * CFrame.new(0, 0.75, ln * 0.42)).Position,
						(turn * lay * CFrame.new(0.2 * s, 0.75, -ln * 0.42)).Position, 0.9, PET_D, FABRIC)
				end
			end
		end
		-- the disc: seeds packed in a spiral, which is the detail everybody
		-- knows. Each sits ON the dome of the disc at the surface height for
		-- its radius, poking out by two thirds. Dark seeds, dense spiral,
		-- the light ones rare: pale seeds all over read as a plate of gravel
		local dr, dt = 9.5 * s, 2.4 * s
		part(m, BALL, Vector3.new(dr * 2, dt * 2, dr * 2), face * CFrame.new(0, 1.0 * s, 0), DISC, FABRIC)
		part(m, BALL, Vector3.new(15 * s, 4 * s, 15 * s), face * CFrame.new(0, 1.5 * s, 0), DISC_D, FABRIC)
		local seeds = many(math.floor(110 * s), 24)
		for i = 1, seeds do
			local t = i / seeds
			local rad = 8.8 * s * math.sqrt(t)
			local a = i * 2.39996
			local lift = 1.0 * s + dt * math.sqrt(math.max(0, 1 - (rad / dr) ^ 2)) - 0.25 * s
			local sz = 1.5 * s
			part(m, BALL, Vector3.new(sz, sz * 0.9, sz),
				face * CFrame.new(math.cos(a) * rad, lift, math.sin(a) * rad),
				(i % 9 == 0) and DISC_L or ((i % 2 == 0) and DISC_D or C(78, 50, 28)), FABRIC)
		end
		-- the ring of disc florets in flower at the rim, where the pollen is
		local nf = many(18, 7)
		for k = 1, nf do
			local a = (k / nf) * math.pi * 2 + 0.4
			part(m, BALL, Vector3.new(1.7 * s, 2.2 * s, 1.7 * s),
				face * CFrame.new(math.cos(a) * 9.0 * s, 1.9 * s, math.sin(a) * 9.0 * s), POLLEN, FABRIC)
		end
	end

	-- a bud that has not opened, so the plant carries more than one age
	local budTop = Vector3.new(11, 30, -7)
	tube(m, { Vector3.new(9, 3, -5), Vector3.new(10, 16, -6), budTop }, 3.4, 2.2, STALKC, STALK_D, GRASS)
	part(m, BALL, Vector3.new(9, 8, 9), CFrame.new(budTop), LEAF, GRASS)
	local nb = many(10, 5)
	for k = 1, nb do
		local a = (k / nb) * math.pi * 2
		part(m, BALL, Vector3.new(3.4, 1.2, 7.4),
			CFrame.new(budTop + Vector3.new(math.cos(a) * 3.4, 2.0, math.sin(a) * 3.4))
				* CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(52), 0, 0),
			(k % 2 == 0) and LEAF_D or LEAF, GRASS)
	end
	part(m, BALL, Vector3.new(4.4, 3.0, 4.4), CFrame.new(budTop + Vector3.new(0, 3.6, 0)), PET_D, FABRIC)
end

return Meadow
