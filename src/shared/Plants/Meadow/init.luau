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
-- Растения — по своему файлу на вид (сентябрь 2026, второй проход
-- детализации луга: первая локация даёт первое впечатление об игре).
-- Общие кирпичики набора — Kit.
----------------------------------------------------------------
for _, name in ipairs({ "AppleTree", "CherryTree", "StrawberryBush", "LuckyClover", "WheatStalk", "DaisyCluster", "Sunflower" }) do
	Meadow.plants[name] = require(script:WaitForChild(name))
end

return Meadow
