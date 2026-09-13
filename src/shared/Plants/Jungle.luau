--!nonstrict
-- Biome 3: jungle. Density is the theme — everything is layered, tangled or
-- hanging. Two carnivorous plants and one giant bloom carry the rarity end.
--
-- Second-order detail is what earns the step up from the tropics here: veins
-- and midribs on every lamina, spore cases under the fern, node sheaths on the
-- bamboo, mottling and nectar on the traps, and litter, moss and insects at
-- every foot. Every repeat count of an ornament goes through Common.many, so
-- the garden build actually sheds the weight the showcase carries.

local Common = require(script.Parent.Common)
local part, trunk, limb = Common.part, Common.trunk, Common.limb
local frond, glow, petals, stem = Common.frond, Common.glow, Common.petals, Common.stem
local wedge = Common.wedge
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local vein, ring, speck, many, rib = Common.vein, Common.ring, Common.speck, Common.many, Common.rib
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC, GLASS, NEON, SLATE = Common.GRASS, Common.WOOD, Common.FABRIC, Common.GLASS, Common.NEON, Common.SLATE

local Jungle = { seeds = {}, plants = {} }
Jungle.name = "Jungle"

Jungle.order = {
	{ slot = 1, seed = "FernSpore",     plant = "GiantFern" },
	{ slot = 2, seed = "BambooNode",    plant = "BambooCluster" },
	{ slot = 3, seed = "VineSeed",      plant = "LianaVine" },
	{ slot = 4, seed = "OrchidSeed",    plant = "Orchid" },
	{ slot = 5, seed = "KapokSeed",     plant = "KapokTree" },
	{ slot = 6, seed = "PitcherSeed",   plant = "PitcherPlant" },
	{ slot = 7, seed = "FlytrapSeed",   plant = "VenusFlytrap" },
	{ slot = 8, seed = "RafflesiaSeed", plant = "Rafflesia" },
}

local LEAF, LEAF_D, LEAF_L = C(52, 124, 58), C(34, 94, 46), C(92, 168, 78)
local BARK, BARK_D = C(96, 74, 56), C(68, 50, 38)

-- Where the soil actually is. Common.mound builds a lens, not a flat pad: its
-- crown stands rx*0.57 above zero and falls to rx*0.22 at the rim. Litter laid
-- at y=3 or 4 therefore ends up INSIDE the soil ellipsoid and is never seen —
-- moss, pebbles and fallen leaves have to take their height from the surface
-- they are supposed to be lying on. Matches mound's primary ellipsoid.
local function soilTop(rx: number, r: number): number
	return rx * 0.22 + rx * 0.35 * math.sqrt(math.max(0, 1 - (math.min(r, rx) / rx) ^ 2))
end

----------------------------------------------------------------
-- Семечки. Гладкие, тем же языком, что растения. У джунглей семечко —
-- это чаще не зерно, а зачаток: улитка папоротника, черенок бамбука,
-- кувшинчик, захлопнутая ловушка, бутон раффлезии.
----------------------------------------------------------------

local kernel, seam, freckle, tuft = Common.kernel, Common.seam, Common.freckle, Common.tuft

function Jungle.seeds.FernSpore(m)
	local STEM, STEM_D, FUZZ, FUZZ_D = C(96, 150, 74), C(66, 116, 56), C(150, 108, 62), C(104, 72, 42)
	local RHIZ = C(84, 62, 40)
	-- улитка папоротника: стебель дугой, на конце спираль в два оборота
	local pts = {}
	local n = 14
	for i = 0, n do
		local t = i / n
		if t < 0.4 then
			pts[i + 1] = Vector3.new(-1.2 + t * 2, 2.4 + t * 22, 0)
		else
			local u = (t - 0.4) / 0.6
			local a = u * math.pi * 2 * 1.75
			local r = 4.6 - u * 3.2
			pts[i + 1] = Vector3.new(-0.4 + math.sin(a) * r, 11.2 + 4.8 - math.cos(a) * r, 0)
		end
	end
	tube(m, pts, 2.6, 1.2, STEM, STEM_D, GRASS)
	-- рыжий пух по всей улитке
	for i = 2, n, 2 do
		local at = pts[i]
		tuft(m, at, Vector3.new((i % 4 == 0) and 1 or -1, 0.4, 0.6), 4, 1.6, 0.28, 0.9, { FUZZ, FUZZ_D }, 3100 + i, FABRIC)
	end
	-- два первых пера, ещё сложенных, у основания дуги
	for _, sx in ipairs({ -1, 1 }) do
		local at = pts[4] + Vector3.new(sx * 0.8, 0, 0.4)
		local d = Vector3.new(sx * 0.7, 0.8, 0.3).Unit
		part(m, BALL, Vector3.new(1.8, 0.8, 4.0), CFrame.lookAt(at + d * 1.6, at + d * 4.4), STEM_D, GRASS)
		part(m, BALL, Vector3.new(1.1, 0.6, 2.4), CFrame.lookAt(at + d * 3.4, at + d * 5.4), STEM, GRASS)
	end
	-- корневище, из которого всё растёт
	part(m, BALL, Vector3.new(7.4, 3.6, 5.4), CFrame.new(0, 1.6, 0) * CFrame.Angles(0, 0.3, 0), RHIZ, WOOD)
	freckle(m, CFrame.new(0, 1.6, 0), 3.7, 1.8, 2.7, 7, 1.0, { FUZZ_D, C(112, 84, 52) }, 3105, FABRIC, { -0.2, 0.9 })
	tuft(m, Vector3.new(2.4, 1.2, 1.6), Vector3.new(1, 0.4, 0.5), 5, 2.6, 0.3, 0.8, { FUZZ_D, RHIZ }, 3106, WOOD)
end

function Jungle.seeds.BambooNode(m)
	local S, S_D, S_L, RING = C(146, 190, 96), C(112, 156, 72), C(184, 214, 130), C(216, 224, 172)
	local LEAF, LEAF_D, ROOT = C(84, 150, 66), C(58, 118, 52), C(196, 186, 140)
	-- черенок бамбука стоит торчком: два узла, из верхнего бьёт почка,
	-- из нижнего корешки
	local up = CFrame.Angles(0, 0, math.rad(90))
	local base = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(4))
	part(m, CYL, Vector3.new(14.0, 6.8, 6.8), base * CFrame.new(0, 8.0, 0) * up, S_D, GRASS)
	part(m, CYL, Vector3.new(6.2, 6.5, 6.5), base * CFrame.new(0, 11.6, 0) * up, S, GRASS)
	part(m, CYL, Vector3.new(1.6, 7.6, 7.6), base * CFrame.new(0, 5.4, 0) * up, RING, GRASS)
	part(m, CYL, Vector3.new(1.6, 7.6, 7.6), base * CFrame.new(0, 11.0, 0) * up, RING, GRASS)
	-- срез сверху: светлый диск с тёмной сердцевиной
	part(m, CYL, Vector3.new(0.4, 6.6, 6.6), base * CFrame.new(0, 15.0, 0) * up, S_L, GRASS)
	part(m, CYL, Vector3.new(0.5, 4.2, 4.2), base * CFrame.new(0, 15.1, 0) * up, C(232, 236, 200), GRASS)
	-- полосы вдоль междоузлия
	for k = 0, 4 do
		local a = k * 1.26 + 0.3
		vein(m, (base * CFrame.new(math.cos(a) * 3.35, 6.2, math.sin(a) * 3.35)).Position,
			(base * CFrame.new(math.cos(a + 0.08) * 3.35, 10.4, math.sin(a + 0.08) * 3.35)).Position, 0.5, (k % 2 == 0) and S_L or S_D, GRASS)
	end
	-- почка из верхнего узла с двумя листьями
	local budAt = (base * CFrame.new(3.2, 11.4, 0.8)).Position
	local bd = Vector3.new(0.8, 0.9, 0.25).Unit
	part(m, BALL, Vector3.new(2.2, 2.2, 5.0), CFrame.lookAt(budAt + bd * 2.0, budAt + bd * 5), S, GRASS)
	for i, o in ipairs({ { 0.9, 0.6, -0.4 }, { 0.4, 0.5, 0.9 } }) do
		local d = Vector3.new(o[1], o[2], o[3]).Unit
		local from = budAt + bd * 3.2
		part(m, BALL, Vector3.new(1.8, 0.7, 6.4), CFrame.lookAt(from + d * 2.6, from + d * 6.4), (i == 1) and LEAF or LEAF_D, GRASS)
		vein(m, from + d * 0.6, from + d * 5.6, 0.35, C(196, 224, 150), GRASS)
	end
	-- корешки из нижнего узла
	for k = 0, 4 do
		local a = k * 1.26 + 0.9
		local from = (base * CFrame.new(math.cos(a) * 3.0, 5.0, math.sin(a) * 3.0)).Position
		tube(m, { from, from + Vector3.new(math.cos(a) * 2.2, -2.6, math.sin(a) * 2.2), from + Vector3.new(math.cos(a) * 3.4, -4.6, math.sin(a) * 3.4) }, 0.7, 0.35, ROOT, C(168, 156, 112), FABRIC)
	end
end

function Jungle.seeds.VineSeed(m)
	local POD, POD_D, POD_L = C(94, 124, 62), C(60, 88, 44), C(136, 166, 92)
	local HOOK, HOOK_D, LEAF = C(160, 124, 74), C(120, 88, 52), C(72, 138, 62)
	-- стручок лежит на боку, из его носа выкручивается усик. Ровно 90°,
	-- не 78: габаритная коробка считается по невидимому блоку эллипсоида,
	-- и у длинного зерна, положенного наискось, углы блока уходят под
	-- видимое тело — семечко висело над постаментом на пять студов
	local base = CFrame.new(0, 3.3, 0) * CFrame.Angles(0, math.rad(25), math.rad(90))
	kernel(m, base, 3.2, 7.0, 3.0, POD, POD_D, POD_L, FABRIC)
	part(m, BALL, Vector3.new(6.8, 8.0, 6.2), base * CFrame.new(0, -2.0, 0), POD, FABRIC)
	seam(m, base, 3.25, 7.05, 3.05, math.rad(90), -0.9, 0.9, 7, 0.7, POD_D, FABRIC)
	seam(m, base, 3.25, 7.05, 3.05, math.rad(-90), -0.9, 0.9, 7, 0.7, POD_D, FABRIC)
	-- бугорки семян сквозь стенку стручка
	for i = -1, 1 do
		part(m, BALL, Vector3.new(3.4, 3.0, 3.4), base * CFrame.new(0, i * 3.4, 0), POD, FABRIC)
	end
	-- усик: спираль в полтора оборота, поднимающаяся от носа стручка
	local nose = (base * CFrame.new(0, 7.2, 0)).Position
	local pts = { nose }
	local n = 16
	for i = 1, n do
		local t = i / n
		local a = t * math.pi * 2 * 1.6
		local r = 1.0 + t * 3.4
		pts[i + 1] = nose + Vector3.new(math.cos(a) * r, 1.4 + t * 11, math.sin(a) * r)
	end
	tube(m, pts, 1.3, 0.5, HOOK, HOOK_D, WOOD)
	-- один молодой листок у основания усика
	local lf = pts[3]
	local d = Vector3.new(-0.6, 0.7, 0.5).Unit
	part(m, BALL, Vector3.new(3.0, 0.8, 4.4), CFrame.lookAt(lf + d * 2.0, lf + d * 5), LEAF, GRASS)
	part(m, BALL, Vector3.new(1.4, 0.9, 1.4), CFrame.new(lf + d * 4.6), POD_D, GRASS)
end

function Jungle.seeds.OrchidSeed(m)
	local CAP, CAP_D, CAP_L = C(150, 172, 96), C(104, 128, 66), C(196, 210, 132)
	local SLIT, DUST, STEM = C(70, 88, 46), C(240, 226, 244), C(120, 146, 76)
	-- ребристая коробочка стоит на сухой цветоножке, три щели раскрыты,
	-- из них сыплется пыль — семена орхидеи и есть пыль
	local base = CFrame.new(0.4, 9.6, 0) * CFrame.Angles(math.rad(6), math.rad(10), math.rad(-8))
	kernel(m, base, 3.8, 6.8, 3.8, CAP, CAP_D, CAP_L, FABRIC)
	part(m, BALL, Vector3.new(6.4, 9.0, 6.4), base * CFrame.new(0, 1.2, 0), CAP, FABRIC)
	local n = many(6, 6)
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		seam(m, base, 3.9, 6.9, 3.9, a, -0.85, 0.85, 7, (i % 2 == 0) and 0.9 or 0.6, (i % 2 == 0) and CAP_L or SLIT, FABRIC)
	end
	-- три щели-раскрытия: тёмные пластины между рёбрами, верх отогнут
	for i = 1, 3 do
		local a = (i / 3) * math.pi * 2 + 0.5
		local el = 0.45
		local ce = math.cos(el)
		local at = (base * CFrame.new(math.cos(a) * ce * 3.6, math.sin(el) * 6.6, math.sin(a) * ce * 3.6)).Position
		local nrm = base:VectorToWorldSpace(Vector3.new(math.cos(a) * ce, math.sin(el), math.sin(a) * ce))
		part(m, BALL, Vector3.new(1.4, 4.6, 0.9), CFrame.lookAt(at, at + nrm) * CFrame.Angles(0, 0, 0), SLIT, FABRIC)
		part(m, BALL, Vector3.new(2.2, 1.0, 3.4), CFrame.lookAt(at + nrm * 0.6 + base.UpVector * 2.0, at + nrm * 4 + base.UpVector * 4.4), CAP_L, FABRIC)
	end
	-- шапочка засохшего цветка на макушке и цветоножка снизу
	part(m, BALL, Vector3.new(2.6, 1.6, 2.6), base * CFrame.new(0, 7.0, 0), C(196, 176, 148), FABRIC)
	tuft(m, (base * CFrame.new(0, 7.2, 0)).Position, base.UpVector, 5, 2.2, 0.3, 0.9, { C(176, 156, 128), C(204, 186, 160) }, 3401, FABRIC)
	tube(m, { Vector3.new(0.3, 0.4, 0.2), Vector3.new(0.3, 2.6, 0.1), (base * CFrame.new(0, -6.4, 0)).Position }, 1.4, 1.0, STEM, C(96, 118, 60), GRASS)
	-- пыль
	speck(m, (base * CFrame.new(0, 3.0, 0)).Position, 5.6, 4.0, 14, 0.42, { DUST, C(226, 214, 190) }, 3402, FABRIC)
end

function Jungle.seeds.KapokSeed(m)
	local FLOSS, FLOSS_D, FLOSS_L = C(238, 232, 216), C(206, 198, 180), C(250, 248, 240)
	local SEED, SEED_D, POD, POD_D = C(70, 60, 50), C(44, 38, 32), C(126, 108, 78), C(92, 78, 54)
	-- половинка коробочки-лодочки, из неё вываливается ком пуха с семенами
	local pod = CFrame.new(0, 2.8, 0) * CFrame.Angles(math.rad(-14), math.rad(20), 0)
	part(m, BALL, Vector3.new(9.4, 4.0, 15.0), pod, POD, WOOD)
	part(m, BALL, Vector3.new(7.4, 3.0, 12.4), pod * CFrame.new(0, 1.2, 0), POD_D, WOOD)
	vein(m, (pod * CFrame.new(0, -1.6, -7.0)).Position, (pod * CFrame.new(0, -1.6, 7.0)).Position, 0.8, POD_D, WOOD)
	-- пух: россыпь перекрывающихся шариков, тон гуляет
	local r = Random.new(3501)
	local at = Vector3.new(0, 7.6, 0)
	part(m, BALL, Vector3.new(10.4, 8.4, 9.4), CFrame.new(at), FLOSS, FABRIC)
	for i = 1, many(16, 8) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 1.2)
		local ce = math.cos(e)
		local d = r:NextNumber(3.6, 5.2)
		local sz = r:NextNumber(2.6, 4.4)
		part(m, BALL, Vector3.new(sz, sz * 0.85, sz),
			CFrame.new(at + Vector3.new(math.cos(a) * ce * d, math.sin(e) * d * 0.8, math.sin(a) * ce * d)),
			(i % 3 == 0) and FLOSS_D or ((i % 2 == 0) and FLOSS or FLOSS_L), FABRIC)
	end
	-- отдельные волокна, торчащие из кома
	for i = 1, many(8, 4) do
		local a = i * 0.8
		local d = Vector3.new(math.cos(a), r:NextNumber(-0.2, 0.9), math.sin(a)).Unit
		tuft(m, at + d * 4.6, d, 3, 3.0, 0.22, 0.5, { FLOSS_L, FLOSS }, 3510 + i, FABRIC)
	end
	-- семена, застрявшие в пуху
	for i, o in ipairs({ { 2.6, 1.4, 3.2 }, { -3.4, 2.6, 1.6 }, { 0.6, 4.4, -3.8 }, { -1.6, -1.2, 3.4 } }) do
		local sb = CFrame.new(at + Vector3.new(o[1], o[2], o[3])) * CFrame.Angles(i, i * 0.7, 0)
		kernel(m, sb, 1.3, 1.5, 1.2, SEED, SEED_D, C(104, 92, 80), FABRIC)
	end
end

function Jungle.seeds.PitcherSeed(m)
	local JUG, JUG_D, JUG_L, LIP = C(150, 88, 76), C(104, 56, 52), C(190, 126, 106), C(212, 150, 122)
	local SPOT, TEND, LEAF = C(112, 32, 40), C(120, 150, 78), C(84, 140, 66)
	-- кувшинчик размером с семечко: узкая ножка, брюхо, шейка, обод и крышка
	local base = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(-6))
	local function L(y)
		return base * CFrame.new(0, y, 0)
	end
	part(m, BALL, Vector3.new(4.6, 5.0, 4.4), L(3.6), JUG_D, FABRIC)
	kernel(m, L(7.6), 4.3, 4.4, 4.1, JUG, JUG_D, JUG_L, FABRIC)
	part(m, BALL, Vector3.new(6.4, 5.4, 6.0), L(10.6), JUG, FABRIC)
	part(m, BALL, Vector3.new(5.0, 3.4, 4.8), L(13.4), JUG_L, FABRIC)
	-- обод: кольцо валиков, и крышка над горлом
	ring(m, L(15.0).Position, 2.7, 9, 1.5, { LIP, JUG_L }, 3601, FABRIC, 0.2, 0.7)
	part(m, CYL, Vector3.new(0.7, 5.6, 5.6), L(15.1) * CFrame.Angles(0, 0, math.rad(90)), SPOT, FABRIC)
	local lid = L(16.2) * CFrame.new(0, 0.6, -1.4) * CFrame.Angles(math.rad(-28), 0, 0)
	part(m, BALL, Vector3.new(5.6, 1.1, 6.0), lid, JUG, FABRIC)
	part(m, BALL, Vector3.new(4.0, 0.7, 4.4), lid * CFrame.new(0, -0.5, 0), JUG_D, FABRIC)
	vein(m, (lid * CFrame.new(0, 0.6, -2.6)).Position, (lid * CFrame.new(0, 0.6, 2.4)).Position, 0.5, LIP, FABRIC)
	-- крапины и два крыла-гребня по передней стенке
	freckle(m, L(9.4), 3.0, 3.6, 2.9, 10, 1.1, { SPOT, C(140, 52, 56) }, 3602, FABRIC)
	for _, sx in ipairs({ -1, 1 }) do
		seam(m, L(9.4), 3.05, 3.7, 3.0, math.rad(90 + sx * 14), -0.9, 0.75, 6, 0.7, JUG_L, FABRIC)
	end
	-- усик, на котором кувшин висит, и краешек листа у ножки
	tube(m, { L(0.6).Position + Vector3.new(0.3, 0, 0.2), Vector3.new(3.0, 0.8, 2.4), Vector3.new(6.4, 1.6, 3.2) }, 1.0, 0.6, TEND, C(96, 124, 62), GRASS)
	part(m, BALL, Vector3.new(3.4, 0.8, 5.0), CFrame.lookAt(Vector3.new(7.6, 1.6, 3.6), Vector3.new(10, 1.4, 4.6)), LEAF, GRASS)
end

function Jungle.seeds.FlytrapSeed(m)
	local TRAP, TRAP_D, TRAP_IN = C(72, 138, 60), C(48, 106, 48), C(196, 46, 52)
	local TOOTH, STEMC, SEED = C(226, 206, 92), C(96, 158, 70), C(34, 30, 34)
	-- захлопнутая ловушка на коротком черешке, зубцы сцеплены; у подножия
	-- три чёрных семечка — это и есть семена, ловушка лишь говорит, чьи
	local pet = { Vector3.new(0, 0.6, 0), Vector3.new(0.6, 4.0, 0.4), Vector3.new(1.4, 7.0, 0.8) }
	tube(m, pet, 2.4, 1.6, STEMC, TRAP_D, GRASS)
	part(m, BALL, Vector3.new(4.4, 0.9, 6.0), CFrame.lookAt(pet[2] + Vector3.new(0, 0, 0), pet[3]) * CFrame.new(0, 0, 0), TRAP, GRASS)
	local hinge = CFrame.new(pet[3] + Vector3.new(0.6, 1.4, 0)) * CFrame.Angles(math.rad(-18), math.rad(30), 0)
	for _, side in ipairs({ -1, 1 }) do
		local lobe = hinge * CFrame.Angles(0, 0, math.rad(side * 10))
		part(m, BALL, Vector3.new(5.4, 2.4, 7.4), lobe * CFrame.new(side * 2.6, 0, 0), TRAP, GRASS)
		part(m, BALL, Vector3.new(4.0, 1.6, 5.6), lobe * CFrame.new(side * 2.4, side * 0.9, 0), TRAP_IN, FABRIC)
		-- рёбра по спинке
		for v = -1, 1 do
			part(m, BALL, Vector3.new(0.7, 0.9, 6.4), lobe * CFrame.new(side * (1.6 + math.abs(v) * 1.2), -side * 0.7, 0), TRAP_D, GRASS)
		end
		-- зубцы: по семь на створку, сцеплены через один
		local nc = many(7, 5)
		for k = 1, nc do
			local t = (k - (nc + 1) * 0.5) / ((nc - 1) * 0.5)
			local at = (lobe * CFrame.new(side * 5.0, side * 0.9, t * 3.0)).Position
			local outv = (lobe * CFrame.new(side * 7.6, -side * 1.4, t * 3.6)).Position
			part(m, BALL, Vector3.new(0.7, 0.7, 3.4), CFrame.lookAt(at, outv), TOOTH, FABRIC)
		end
	end
	-- семена у подножия черешка
	for i, o in ipairs({ { 2.8, 0.9, 1.6 }, { -2.2, 0.8, 2.4 }, { 0.4, 0.8, -2.8 } }) do
		local sb = CFrame.new(o[1], o[2], o[3]) * CFrame.Angles(0, i * 1.1, 0.3)
		kernel(m, sb, 1.4, 1.1, 1.0, SEED, C(16, 14, 16), C(80, 74, 80), FABRIC)
	end
	ring(m, Vector3.new(0, 0.3, 0), 3.0, 6, 0.9, { C(110, 128, 64), C(84, 100, 52) }, 3701, GRASS, 0.2, 0.6)
end

function Jungle.seeds.RafflesiaSeed(m)
	-- редчайший в джунглях: бутон-кочан, единственное семечко ряда со светом
	local BRACT, BRACT_D, BRACT_L = C(118, 34, 30), C(78, 18, 18), C(168, 58, 46)
	local WART, ROOT = C(244, 228, 206), C(96, 76, 58)
	-- корешок-хозяин снизу, из него вылез бутон
	tube(m, { Vector3.new(-7, 1.4, 1.6), Vector3.new(0, 2.0, 0.4), Vector3.new(7, 1.4, -1.8) }, 3.2, 2.4, ROOT, C(70, 54, 42), WOOD)
	local at = Vector3.new(0, 6.6, 0)
	part(m, BALL, Vector3.new(10.4, 9.6, 10.4), CFrame.new(at), BRACT_D, FABRIC)
	part(m, BALL, Vector3.new(6.4, 5.4, 6.4), CFrame.new(at + Vector3.new(0, 3.8, 0)), C(96, 22, 20), FABRIC)
	-- чешуи-прицветники в три ряда, каждый ряд плотнее прижат к макушке
	for row = 0, 2 do
		local n = many(7 - row, 4)
		local el = -0.35 + row * 0.55
		for k = 1, n do
			local a = (k / n) * math.pi * 2 + row * 0.5
			local ce = math.cos(el)
			local root = at + Vector3.new(math.cos(a) * ce * 5.0, math.sin(el) * 4.6, math.sin(a) * ce * 5.0)
			local nrm = Vector3.new(math.cos(a) * ce, math.sin(el) * 0.9, math.sin(a) * ce).Unit
			local up = (Vector3.yAxis - nrm * nrm.Y).Unit
			local along = (up * 0.8 + nrm * 0.45).Unit
			local cf = CFrame.lookAt(root + along * 2.4, root + along * 7)
			part(m, BALL, Vector3.new(4.6 - row * 0.6, 1.4, 6.4 - row * 0.8), cf, (k % 2 == 0) and BRACT or BRACT_L, FABRIC)
			vein(m, (cf * CFrame.new(0, 0.75, 2.4)).Position, (cf * CFrame.new(0, 0.75, -2.4)).Position, 0.5, BRACT_D, FABRIC)
			if (k + row) % 3 == 0 then
				part(m, BALL, Vector3.new(1.4, 0.8, 1.4), cf * CFrame.new(0.8, 0.8, -0.6), WART, FABRIC)
			end
		end
	end
	-- макушка приоткрыта, изнутри свет
	local core = part(m, BALL, Vector3.new(4.4, 3.0, 4.4), CFrame.new(at + Vector3.new(0, 6.8, 0)), C(255, 150, 112), NEON)
	core.Transparency = 0.45
	ring(m, at + Vector3.new(0, 7.2, 0), 2.4, 7, 1.2, { WART, BRACT_L }, 3801, FABRIC, 0.4, 0.8)
	-- мухи уже слетелись
	speck(m, at + Vector3.new(0, 6, 0), 6.4, 3.0, 6, 0.5, { C(30, 28, 32), C(60, 54, 50) }, 3802, FABRIC)
end

----------------------------------------------------------------
-- Plants. Smooth language throughout: no stepped cubes anywhere. The jungle
-- earns its step up from the tropics through layering — everything here sits
-- under something else, and two of the eight eat meat.
----------------------------------------------------------------

function Jungle.plants.GiantFern(m)
	local SOIL, MOSS = C(74, 62, 44), C(72, 118, 60)
	local SORI, SCALE, SCALE_D = C(198, 134, 62), C(132, 96, 56), C(96, 68, 40)
	-- A midrib has to be PALER than the lamina. Painted in the leaf's own shade
	-- it reads as a slot cut through the pinna, not as a rib standing on it.
	local RIB = C(126, 190, 98)
	-- A TREE fern: a short fibrous trunk lifts the crown off the soil.
	-- The first pass spread the fronds straight out of a brown ball on a
	-- sixteen-stud mound, and the foot read as broken — fronds, scales and
	-- soil all fighting for the same three studs. Mound 16 → 9.5.
	mound(m, 9.5, SOIL, C(58, 48, 34), WOOD)
	local lit = Random.new(3401)
	for _ = 1, many(14, 5) do
		local a, d = lit:NextNumber(0, math.pi * 2), lit:NextNumber(4, 9.5)
		local at = Vector3.new(math.cos(a) * d, soilTop(9.5, d) - 0.3, math.sin(a) * d)
		part(m, BALL, Vector3.new(3.6, 0.8, 6.4), CFrame.lookAt(at, at + Vector3.new(math.cos(a + 1), 0, math.sin(a + 1))),
			(lit:NextNumber() > 0.5) and C(96, 78, 52) or MOSS, GRASS)
	end
	ring(m, Vector3.new(0, soilTop(9.5, 8.2) - 0.8, 0), 8.2, 14, 3.0, { MOSS, C(56, 98, 50), C(104, 90, 60) }, 3403, GRASS, 1.2, 0.5)
	local TRUNK_H = 13
	tube(m, { Vector3.new(0, 2, 0), Vector3.new(0.4, TRUNK_H * 0.5, 0.2), Vector3.new(0.2, TRUNK_H + 2, 0) }, 7.4, 6.2, C(84, 70, 50), C(66, 54, 40), WOOD)
	-- the fibrous coat: old leaf bases and root fibre running down the trunk
	local nfb = many(16, 6)
	for i = 1, nfb do
		local a = (i / nfb) * math.pi * 2 + (i % 2) * 0.2
		local y0 = 3 + (i % 4) * 2.4
		vein(m, Vector3.new(math.cos(a) * 3.5, y0, math.sin(a) * 3.5),
			Vector3.new(math.cos(a + 0.15) * 3.4, y0 + 6.0, math.sin(a + 0.15) * 3.4), 0.8, (i % 2 == 0) and SCALE_D or C(74, 60, 44), WOOD)
	end
	local nlb = many(9, 4)
	for i = 1, nlb do
		local a = (i / nlb) * math.pi * 2 + 0.3
		local y = 4 + (i % 3) * 3.4
		part(m, BALL, Vector3.new(2.6, 2.0, 3.0), CFrame.new(math.cos(a) * 3.8, y, math.sin(a) * 3.8) * CFrame.Angles(0, -a, 0), SCALE, FABRIC)
	end
	local CROWN = Vector3.new(0.2, TRUNK_H + 2, 0)
	part(m, BALL, Vector3.new(11, 7, 11), CFrame.new(CROWN), C(84, 70, 50), WOOD)
	-- the crown of a tree fern is wrapped in papery scales, and they are what
	-- keeps the top of the trunk from reading as a plain brown ball
	-- soft papery scales, each an ellipsoid leaning out from the crown with
	-- a curled tip: the wedges of the second pass were the last cubes on the
	-- plant and read as cardboard tabs round the fronds
	local nsc = many(13, 5)
	for k = 1, nsc do
		local a = (k / nsc) * math.pi * 2 + 0.4
		local cf = CFrame.new(CROWN + Vector3.new(math.cos(a) * 5.0, 1.8, math.sin(a) * 5.0)) * CFrame.Angles(0, -a, math.rad(-34))
		part(m, BALL, Vector3.new(1.4, 6.0, 3.0), cf, (k % 2 == 0) and SCALE or SCALE_D, FABRIC)
		part(m, BALL, Vector3.new(1.0, 2.4, 1.8), cf * CFrame.new(0.8, 3.2, 0) * CFrame.Angles(0, 0, math.rad(-30)), SCALE, FABRIC)
	end

	-- One frond, spine to spore cases. Kept as a local so the short inner rank
	-- is the same plant and not a second set of numbers drifting from the first.
	local function frondAt(base, yaw, len, rise, droop, n, bend, span, withSori)
		local pts = arc(base, yaw, len, rise, droop, n, bend)
		tube(m, pts, 2.8 * span, 0.8 * span, LEAF_D, LEAF, GRASS)
		for i = 2, n + 1 do
			local t = (i - 1) / n
			local pl = (13 * math.sin(t * math.pi * 0.95) + 2.5) * span
			local at = pts[i]
			for s = -1, 1, 2 do
				-- the sweep wanders per rank, so the two sides never mirror exactly
				local sweep = yaw + s * (1.24 + ((i + s) % 3) * 0.07)
				local d = Vector3.new(math.cos(sweep), -0.18 - t * 0.34, math.sin(sweep)).Unit
				local mid = at + d * (pl * 0.5)
				local cf = CFrame.lookAt(mid, at + d * pl)
				part(m, BALL, Vector3.new(3.2 * span, 1.0, pl), cf, (i % 2 == 0) and LEAF or LEAF_L, GRASS)
				part(m, BALL, Vector3.new(2.2 * span, 0.7, pl * 0.8), cf * CFrame.new(0, -0.7, 0), LEAF_D, GRASS)
				-- the toothed rim of a fern pinna
				part(m, BALL, Vector3.new(1.5 * span, 0.8, pl * 0.55), cf * CFrame.new(s * 1.6 * span, 0.2, 0), LEAF_L, GRASS)
				vein(m, (cf * CFrame.new(0, 0.5, -pl * 0.44)).Position,
					(cf * CFrame.new(0, 0.5, pl * 0.42)).Position, 0.6 * span, RIB, GRASS)
				if withSori then
					-- spore cases sit under the pinna, in two files either side of the rib
					local nso = many(2, 1)
					for q = 1, nso do
						part(m, BALL, Vector3.new(1.3, 0.8, 1.3),
							cf * CFrame.new(s * 1.3 * span, -0.95, (q / (nso + 1) * 2 - 1) * pl * 0.3), SORI, FABRIC)
					end
				end
			end
		end
		return pts
	end

	for k = 0, 7 do
		frondAt(CROWN + Vector3.new(0, 1.5, 0), (k / 8) * math.pi * 2 + 0.25, 26, 24, 26, 9, (k % 2 == 0) and 0.4 or -0.4, 1, true)
	end
	-- a shorter inner rank: a fern crown is never one flat wheel of fronds
	local nin = many(4, 2)
	for k = 0, nin - 1 do
		frondAt(CROWN + Vector3.new(0, 3.0, 0), (k / nin) * math.pi * 2 + 1.3, 15, 18, 10, 5, (k % 2 == 0) and -0.35 or 0.35, 0.72, false)
	end
	-- two spent fronds hanging down the trunk, the way a tree fern keeps its
	-- old leaves as a skirt
	for k = 0, 1 do
		local a = k * 2.9 + 0.8
		local pts = arc(CROWN + Vector3.new(0, -1.0, 0), a, 12, -2, 16, 5, (k == 0) and 0.3 or -0.3)
		tube(m, pts, 1.8, 0.6, SCALE_D, SCALE, WOOD)
		for i = 2, 5 do
			local at = pts[i]
			for sd = -1, 1, 2 do
				local sweep = a + sd * 1.2
				local d = Vector3.new(math.cos(sweep), -0.5, math.sin(sweep)).Unit
				part(m, BALL, Vector3.new(2.0, 0.8, 5.4), CFrame.lookAt(at + d * 2.8, at + d * 6), (i % 2 == 0) and SCALE or C(150, 118, 70), FABRIC)
			end
		end
	end

	-- fiddleheads still uncurling, the detail that says fern and nothing else
	local croziers = { { 1.0, 1 }, { 4.0, -1 }, { 2.4, 1 }, { 5.6, -1 }, { 0.1, 1 } }
	for ci = 1, many(#croziers, 3) do
		local s = croziers[ci]
		local a = s[1]
		local base = CROWN + Vector3.new(math.cos(a) * 3.4, 2.0, math.sin(a) * 3.4)
		local pts = {}
		for i = 0, 5 do
			local t = i / 5
			pts[i + 1] = base + Vector3.new(math.cos(a) * t * 5, t * (14 + ci), math.sin(a) * t * 5)
		end
		tube(m, pts, 2.4, 1.2, LEAF_D, LEAF, GRASS)
		local head = pts[6]
		local nc = many(7, 4)
		for c = 0, nc - 1 do
			local ca = c * (6.3 / nc)
			local cr = 4.4 - c * (4.4 / nc) * 0.8
			part(m, BALL, Vector3.new(3.0, 3.0, 3.0),
				CFrame.new(head + Vector3.new(math.cos(ca) * cr * s[2], math.sin(ca) * cr, 0)), LEAF_L, GRASS)
		end
		-- brown fuzz along the crook: a crozier is furred, not bare
		local nfz = many(6, 2)
		for f = 1, nfz do
			local t = f / (nfz + 1)
			local at = pts[1]:Lerp(head, t)
			part(m, BALL, Vector3.new(1.4, 1.4, 2.6),
				CFrame.new(at + Vector3.new(math.cos(a + f) * 1.6, 0, math.sin(a + f) * 1.6))
					* CFrame.Angles(0, -a - f, math.rad(30)), SCALE, FABRIC)
		end
	end
	-- spores drifting out of the crown
	speck(m, CROWN + Vector3.new(0, 14, 0), 22, 12, 16, 0.9, { SORI, C(216, 198, 128), C(150, 190, 124) }, 3405, FABRIC)
end

function Jungle.plants.BambooCluster(m)
	local CULM, CULM_D, CULM_L = C(150, 190, 96), C(112, 156, 72), C(196, 218, 140)
	local NODE = C(214, 226, 176)
	local SHEATH_D = C(142, 124, 76)
	local LITTER, DRY = C(160, 150, 94), C(180, 170, 106)
	mound(m, 9.5, C(84, 72, 52), C(66, 56, 40), WOOD)
	-- bamboo sheds litter constantly: dry leaves and old sheaths ring the clump
	ring(m, Vector3.new(0, soilTop(9.5, 8) - 0.7, 0), 8, 15, 3.6, { LITTER, C(126, 132, 78), C(96, 82, 56) }, 3211, GRASS, 0.8, 0.3)

	-- A GROVE, not a bundle: the culms stand in a ring round an open middle,
	-- two taller ones inside it, the way a clumping bamboo actually spreads
	-- from its rhizome. The first pass dropped seven at random inside a
	-- six-stud circle and they read as one thick stalk; the papery sheaths
	-- wedged round the feet read as blocks and are gone.
	local r = Random.new(3210)
	local culms = {}
	local ringN = many(9, 6)
	for k = 1, ringN do
		local a = (k / ringN) * math.pi * 2 + r:NextNumber(-0.16, 0.16)
		local d = r:NextNumber(5.4, 7.2)
		culms[#culms + 1] = { math.cos(a) * d, math.sin(a) * d, r:NextNumber(34, 50), a, 0.20 }
	end
	culms[#culms + 1] = { 1.4, -1.0, 62, 0.9, 0.06 }
	culms[#culms + 1] = { -1.8, 1.6, 56, 3.6, -0.08 }
	for k, c in ipairs(culms) do
		local x, z, h, a, leanAmt = c[1], c[2], c[3], c[4], c[5]
		-- the ring leans outward, away from the crowded middle
		local lx, lz = math.cos(a) * leanAmt, math.sin(a) * leanAmt
		local segs = math.floor(h / 8)
		local pts = {}
		for i = 0, segs do
			local t = i / segs
			pts[i + 1] = Vector3.new(x + lx * t * t * h * 0.5, 3 + t * h, z + lz * t * t * h * 0.5)
		end
		local d0 = 4.6 - (k % 3) * 0.5
		tube(m, pts, d0, 2.6, CULM, CULM_D, GRASS)
		-- the node collars: a bamboo culm is nothing without them
		for i = 2, segs + 1 do
			local dd = d0 + (2.6 - d0) * ((i - 1) / segs)
			part(m, BALL, Vector3.new(dd + 1.3, 1.5, dd + 1.3), CFrame.new(pts[i]), NODE, GRASS)
			part(m, BALL, Vector3.new(dd + 0.5, 3.0, dd + 0.5), CFrame.new(pts[i] + Vector3.new(0, 2.0, 0)), CULM_L, GRASS)
			-- the scar ring under the collar, one stroke that reads as a joint
			vein(m, pts[i] + Vector3.new(dd * 0.52, -1.0, -dd * 0.3),
				pts[i] + Vector3.new(-dd * 0.52, -1.0, dd * 0.3), 0.7, CULM_D, GRASS)
		end
		-- a sheath still clinging at the second node, a soft curl of paper,
		-- not a wedge
		if k % 3 == 0 and segs >= 3 then
			local sa = a + 1.3
			part(m, BALL, Vector3.new(2.2, 6.4, 1.2),
				CFrame.new(pts[2] + Vector3.new(math.cos(sa) * (d0 * 0.5 + 0.4), 2.6, math.sin(sa) * (d0 * 0.5 + 0.4)))
					* CFrame.Angles(0, -sa, math.rad(-22)), SHEATH_D, FABRIC)
		end
		-- side branches with lance leaves at the upper nodes: every culm
		-- carries them now, two or three nodes deep, so the grove has a
		-- canopy instead of a few flags
		local nbr = many(2, 1)
		for i = math.max(2, segs + 2 - nbr), segs + 1 do
			for side = 0, (i == segs + 1) and 1 or 0 do
				local ba = a + i * 1.7 + side * 2.4
				local from = pts[i]
				local reach = 7 + (i % 2) * 3
				local to = from + Vector3.new(math.cos(ba) * reach, 4 + side, math.sin(ba) * reach)
				tube(m, { from, from:Lerp(to, 0.5) + Vector3.new(0, 1.0, 0), to }, 1.4, 0.8, CULM_D, CULM, GRASS)
				local nl = many(3, 2)
				for l = 0, nl - 1 do
					local la = ba + (l - (nl - 1) * 0.5) * 0.5
					local at = to + Vector3.new(math.cos(la) * 4.4, r:NextNumber(-2.4, 2.4), math.sin(la) * 4.4)
					local cf = CFrame.lookAt(at, at + Vector3.new(math.cos(la) * 6, -2.6, math.sin(la) * 6))
					part(m, BALL, Vector3.new(3.0, 0.8, 13), cf, (l % 2 == 0) and LEAF or LEAF_L, GRASS)
					part(m, BALL, Vector3.new(2.0, 0.6, 10.4), cf * CFrame.new(0, -0.55, 0), LEAF_D, GRASS)
					-- bamboo leaves are parallel-veined, and that is the whole read
					vein(m, (cf * CFrame.new(0, 0.5, -5.6)).Position, (cf * CFrame.new(0, 0.5, 5.6)).Position, 0.45, CULM_L, GRASS)
					vein(m, (cf * CFrame.new(0.9, 0.45, -3.8)).Position, (cf * CFrame.new(0.7, 0.45, 4.6)).Position, 0.3, LEAF_D, GRASS)
				end
			end
		end
	end

	-- one culm has come down and lies drying across the foot of the grove
	local fell = { Vector3.new(-11, 4.4, 8), Vector3.new(-2, 5.4, 4), Vector3.new(8, 4.2, 0) }
	tube(m, fell, 4.0, 2.8, C(150, 142, 92), C(126, 116, 70), WOOD)
	local nfn = many(4, 2)
	for i = 1, nfn do
		local at = fell[1]:Lerp(fell[3], i / (nfn + 1))
		part(m, BALL, Vector3.new(5.0, 1.4, 5.0), CFrame.new(at), C(176, 168, 122), WOOD)
	end

	-- young shoots pushing out of the litter: a smooth cone of overlapping
	-- scales, tapering to a point. The wedge sheaths are what read as figures
	local nsp = many(5, 3)
	for k = 0, nsp - 1 do
		local a = (k / nsp) * math.pi * 2 + 0.7
		local dd = 8.4 + (k % 2) * 1.2
		local at = Vector3.new(math.cos(a) * dd, soilTop(9.5, dd) - 1.2, math.sin(a) * dd)
		local hh = 8 + (k % 3) * 3
		for i = 0, 4 do
			local t = i / 5
			part(m, BALL, Vector3.new(4.6 - t * 3.2, 4.4, 4.6 - t * 3.2),
				CFrame.new(at + Vector3.new(0, 1.6 + t * hh, 0)), (i % 2 == 0) and CULM_D or C(96, 122, 66), GRASS)
		end
		part(m, BALL, Vector3.new(1.4, 3.4, 1.4), CFrame.new(at + Vector3.new(0, hh + 2.8, 0)), CULM_L, GRASS)
		-- scale tips peeling off the cone in a spiral
		for i = 1, many(4, 2) do
			local sa = a + i * 1.9
			local sy = 2.0 + i * (hh / 5)
			local sr = 2.3 - i * 0.3
			part(m, BALL, Vector3.new(1.6, 3.4, 0.9),
				CFrame.new(at + Vector3.new(math.cos(sa) * sr, sy, math.sin(sa) * sr)) * CFrame.Angles(0, -sa, math.rad(-18)),
				SHEATH_D, FABRIC)
		end
	end
	-- stubby aerial rootlets at the feet of the culms
	ring(m, Vector3.new(0, soilTop(9.5, 6.4) - 1.0, 0), 6.4, 12, 2.0, { C(126, 108, 70), C(96, 82, 54) }, 3213, WOOD, 1.4, 1.0)
	-- midges over the leaf litter
	speck(m, Vector3.new(0, 14, 0), 20, 10, 14, 0.7, { C(52, 48, 40), C(84, 78, 58) }, 3214, FABRIC)
end

function Jungle.plants.LianaVine(m)
	local BARK, BARK_D = C(88, 72, 56), C(62, 50, 40)
	local VINE, VINE_D = C(72, 132, 62), C(48, 100, 50)
	local HEART, HEART_D, HEART_L = C(58, 138, 66), C(38, 104, 54), C(104, 176, 84)
	local HEART_RIB = C(132, 194, 104)
	local FLOWER, FLOWER_D, FLOWER_L = C(224, 132, 178), C(186, 88, 142), C(246, 190, 214)
	local ROOTLET = C(150, 128, 92)
	mound(m, 10, C(78, 66, 48), C(60, 50, 38), WOOD)
	ring(m, Vector3.new(0, soilTop(10, 8.4) - 0.8, 0), 8.4, 14, 3.4, { C(92, 78, 52), C(66, 108, 54), C(120, 100, 66) }, 3315, GRASS, 1.0, 0.4)

	-- the host tree, mostly bare: the liana is the subject
	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 0.7) * 3, 3 + t * 46, 0)
	end
	tube(m, spine, 10, 6.0, BARK, BARK_D, WOOD)
	-- furrows in the bark, laid on a slow spiral so no stroke runs dead vertical
	local nfr = many(12, 4)
	for i = 1, nfr do
		local t = (i - 1) / nfr
		local ang = t * 7.4
		local at = spine[1]:Lerp(spine[9], t)
		local rr = 4.6 - t * 1.6
		vein(m, at + Vector3.new(math.cos(ang) * rr, 0, math.sin(ang) * rr),
			at + Vector3.new(math.cos(ang + 0.5) * rr, 5.4, math.sin(ang + 0.5) * rr), 1.1, BARK_D, WOOD)
	end
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.5
		tube(m, { spine[9], spine[9] + Vector3.new(math.cos(a) * 12, 8, math.sin(a) * 12) }, 4.0, 2.0, BARK_D, BARK, WOOD)
	end
	foliage(m, Vector3.new(0, 58, 0), 17, 10, { HEART_D, HEART, C(30, 84, 46) }, 5, 20, 9.4, 4.4, 3310)

	-- the liana itself: three strands spiralling up and hanging back down in
	-- loops. Two read as a decoration, three read as a tangle.
	for s = 0, 2 do
		local phase = s * (math.pi * 2 / 3)
		local pts = {}
		for i = 0, 16 do
			local t = i / 16
			local a = phase + t * 5.4
			pts[i + 1] = Vector3.new(math.cos(a) * (8.4 - t * 1.4), 4 + t * 48, math.sin(a) * (8.4 - t * 1.4))
		end
		tube(m, pts, 3.4, 2.4, VINE, VINE_D, GRASS)
		-- Heart leaves HANGING off the strand, tips down. The first pass held
		-- them out flat on five-stud stalks, and each read as a green plate
		-- nailed to the trunk. A liana leaf droops from a short petiole with
		-- the notch at the top, and it is smaller than the strand is long
		local nhl = many(9, 5)
		for q = 1, nhl do
			local i = 2 + math.floor((q - 1) * (14 / nhl))
			local at = pts[i]
			local out = Vector3.new(at.X, 0, at.Z).Unit
			local side = Vector3.new(-out.Z, 0, out.X) * ((q % 2 == 0) and 1 or -1)
			local hang = (out * 0.55 + side * 0.3 + Vector3.new(0, -1, 0)).Unit
			local from = at + out * 1.2 + side * 0.6
			local cf = CFrame.lookAt(from + hang * 4.4, from + hang * 9)
			part(m, BALL, Vector3.new(7.0, 1.1, 8.0), cf, (i % 4 == 0) and HEART_L or HEART, GRASS)
			part(m, BALL, Vector3.new(5.4, 0.7, 6.2), cf * CFrame.new(0, -0.7, 0), HEART_D, GRASS)
			-- the notch that makes it a heart and not a disc: two shoulders
			-- either side of the petiole
			for sd = -1, 1, 2 do
				part(m, BALL, Vector3.new(3.4, 1.0, 3.6), cf * CFrame.new(sd * 1.7, 0.1, 3.0), (i % 4 == 0) and HEART_L or HEART, GRASS)
			end
			tube(m, { at, from + hang * 0.6 }, 1.1, 0.8, VINE_D, VINE, GRASS)
			-- midrib and two laterals: a heart leaf without veins is a green plate
			vein(m, (cf * CFrame.new(0, 0.55, 3.2)).Position, (cf * CFrame.new(0, 0.55, -3.6)).Position, 0.7, HEART_RIB, GRASS)
			for sd = -1, 1, 2 do
				vein(m, (cf * CFrame.new(0, 0.55, 1.6)).Position,
					(cf * CFrame.new(sd * 2.8, 0.55, -2.0)).Position, 0.45, HEART_RIB, GRASS)
			end
		end
		-- a loop of vine swinging free off the crown
		local top = pts[17]
		local loop = { top }
		for i = 1, 7 do
			local t = i / 7
			loop[i + 1] = top + Vector3.new(math.cos(phase + 1.2) * (14 * math.sin(t * 3.14)), -34 * t, math.sin(phase + 1.2) * (14 * math.sin(t * 3.14)))
		end
		tube(m, loop, 2.4, 1.4, VINE_D, VINE, GRASS)
		local nll = many(6, 3)
		for q = 1, nll do
			local at = loop[3 + math.floor((q - 1) * (5 / nll))]
			part(m, BALL, Vector3.new(5.4, 1.0, 6.4),
				CFrame.lookAt(at, at + Vector3.new(1, -1, 0)), HEART_D, GRASS)
		end
		-- grasping tendrils off the strand: this is how a liana actually holds on
		local ntd = many(4, 2)
		for i = 1, ntd do
			local at = pts[2 + i * 3]
			local ta = phase + i * 1.7
			local coil = {}
			for q = 0, 4 do
				local t = q / 4
				coil[q + 1] = at + Vector3.new(math.cos(ta + t * 4.2) * (1.4 + t * 3.4), t * 4.4 - 1.4, math.sin(ta + t * 4.2) * (1.4 + t * 3.4))
			end
			tube(m, coil, 1.2, 0.5, VINE_D, VINE, GRASS)
		end
		-- an aerial root dropping free from the loop, thinning as it falls
		local anchor = loop[3]
		tube(m, { anchor, anchor + Vector3.new(1.4, -12, -0.8), anchor + Vector3.new(2.2, -22, 0.6) }, 1.4, 0.6, ROOTLET, C(120, 102, 74), WOOD)
	end

	-- flowers at three ages on one vine: tight bud, half open, fully out
	local nfl = many(7, 3)
	for k = 0, nfl - 1 do
		local a = k * 1.3
		-- each flower grows off the STRAND, on a short stalk, not off the air
		-- beside the trunk: the stalk starts at the vine's own radius
		local at = Vector3.new(math.cos(a) * 11, 15 + k * 5.4, math.sin(a) * 11)
		local outw = Vector3.new(math.cos(a), 0, math.sin(a))
		local face = CFrame.lookAt(at, at + outw)
		tube(m, { outw * 6.8 + Vector3.new(0, at.Y - 0.6, 0), at }, 1.3, 0.9, VINE_D, VINE, GRASS)
		local stage = k % 3
		if stage == 0 then
			part(m, BALL, Vector3.new(3.6, 5.0, 3.6), CFrame.new(at), FLOWER_D, FABRIC)
			part(m, BALL, Vector3.new(2.6, 2.6, 2.6), CFrame.new(at + Vector3.new(0, 2.4, 0)), FLOWER, FABRIC)
			ring(m, at + Vector3.new(0, -1.8, 0), 2.0, 7, 1.8, { VINE_D, VINE }, 3320 + k, GRASS, 0.4, 0.9)
		else
			-- an outer whorl and, once open, a shorter inner one at a steeper tilt
			local rows = (stage == 1) and 1 or 2
			for row = 1, rows do
				local np = many(6, 4)
				for pi = 0, np - 1 do
					local pa = (pi / np) * math.pi * 2 + row * 0.52
					local ln = (row == 1) and 5.4 or 3.4
					local pcf = face * CFrame.Angles(0, 0, pa) * CFrame.new(0, 2.2 + row * 0.2, 0)
						* CFrame.Angles(math.rad(row == 1 and -8 or -26), 0, 0)
					part(m, BALL, Vector3.new(4.0 - row * 0.8, 0.9, ln), pcf,
						(row == 1) and ((pi % 2 == 0) and FLOWER or FLOWER_L) or FLOWER_D, FABRIC)
					if row == 1 then
						vein(m, (pcf * CFrame.new(0, 0.5, -ln * 0.42)).Position,
							(pcf * CFrame.new(0, 0.5, ln * 0.42)).Position, 0.4, FLOWER_D, FABRIC)
					end
				end
			end
			part(m, BALL, Vector3.new(2.6, 2.6, 2.6), CFrame.new(at), C(248, 226, 150), FABRIC)
			-- the anthers standing out of the throat
			ring(m, at + Vector3.new(0, 1.0, 0), 1.3, 7, 1.0, { C(252, 240, 176), C(226, 190, 96) }, 3330 + k, FABRIC, 0.8, 1.0)
		end
	end
	-- pollen drifting around the flowering side of the trunk
	speck(m, Vector3.new(6, 30, 4), 16, 15, 16, 0.7, { C(252, 234, 160), C(236, 200, 210) }, 3335, FABRIC)
	-- fallen petals under it, so the bloom has a history
	ring(m, Vector3.new(1, soilTop(10, 6.6) - 0.5, 1), 6.6, 9, 2.4, { FLOWER, FLOWER_L, FLOWER_D }, 3336, FABRIC, 0.3, 0.28)
end

function Jungle.plants.Orchid(m)
	local LOG, LOG_D, MOSS, MOSS_L = C(96, 76, 58), C(68, 52, 40), C(76, 128, 62), C(118, 172, 82)
	local LEAF2, LEAF2_D = C(56, 122, 66), C(38, 92, 54)
	local PET, PET_D, LIP, LIP_D = C(226, 168, 220), C(196, 128, 196), C(146, 62, 158), C(108, 40, 118)
	local THROAT, ROOT, ROOT_TIP = C(248, 226, 140), C(196, 200, 176), C(150, 186, 140)
	local SHELF, SHELF_D = C(216, 196, 158), C(160, 134, 96)
	mound(m, 10, C(74, 62, 46), C(58, 48, 36), WOOD)

	-- a fallen log, the way an epiphyte actually presents itself. Shorter
	-- and lower than the first pass: on a ten-stud mound the old log's ends
	-- hung three studs over the plot
	-- Slimmer than the second pass too: a thirteen-stud log under a plant
	-- this size was the object, and the orchid was something on it
	local log = { Vector3.new(-13, 5.6, -2), Vector3.new(-3, 6.4, 1), Vector3.new(8, 6.0, -2), Vector3.new(15, 4.8, 2) }
	tube(m, log, 9.4, 7.0, LOG, LOG_D, WOOD)
	part(m, BALL, Vector3.new(9.4, 9.4, 3.4), CFrame.lookAt(Vector3.new(-14.4, 5.6, -2.4), Vector3.new(-20, 5.6, -3)), C(58, 44, 34), WOOD)
	-- growth rings on the cut end: a stack of discs, each smaller and a hair
	-- further out. Coplanar discs would fight for the same pixels.
	local nrg = many(3, 2)
	for i = 1, nrg do
		part(m, CYL, Vector3.new(0.6, 7.6 - i * 1.9, 7.6 - i * 1.9), CFrame.new(-16.0 - i * 0.12, 5.6, -2.5),
			(i % 2 == 0) and C(84, 66, 50) or C(48, 36, 28), WOOD)
	end
	-- split bark down the flank
	local nbk = many(10, 4)
	for i = 1, nbk do
		local t = (i - 1) / nbk
		local at = log[1]:Lerp(log[4], t + 0.03)
		local ang = 1.2 + t * 3.4
		vein(m, at + Vector3.new(-3.0, math.sin(ang) * 3.9, math.cos(ang) * 3.9),
			at + Vector3.new(3.8, math.sin(ang + 0.4) * 3.9, math.cos(ang + 0.4) * 3.9), 1.0, LOG_D, WOOD)
	end
	local r = Random.new(3410)
	for _ = 1, many(26, 8) do
		local t = r:NextNumber(0, 1)
		local at = log[1]:Lerp(log[4], t) + Vector3.new(0, 4.0, 0) + Vector3.new(r:NextNumber(-2, 2), r:NextNumber(-0.8, 0.8), r:NextNumber(-2.6, 2.6))
		part(m, BALL, Vector3.new(r:NextNumber(3.0, 5.6), 2.0, r:NextNumber(3.0, 5.6)), CFrame.new(at),
			(r:NextNumber() > 0.7) and MOSS_L or MOSS, GRASS)
	end
	-- bracket fungus stepping up the shaded flank
	for _, br in ipairs({ { -9, 0.8 }, { 1, 1.0 }, { 10, 0.7 } }) do
		local bx, bs = br[1], br[2]
		local at = Vector3.new(bx, 7.8, -4.4)
		part(m, BALL, Vector3.new(11 * bs, 2.2 * bs, 8 * bs), CFrame.new(at) * CFrame.Angles(math.rad(-12), 0, 0), SHELF, FABRIC)
		part(m, BALL, Vector3.new(8.4 * bs, 1.4 * bs, 6.4 * bs), CFrame.new(at + Vector3.new(0, -1.4 * bs, -0.8)) * CFrame.Angles(math.rad(-12), 0, 0), SHELF_D, FABRIC)
		local ngl = many(5, 3)
		for g = 1, ngl do
			vein(m, at + Vector3.new(-4.4 * bs + g * (8.8 * bs / (ngl + 1)), -2.0 * bs, -0.4),
				at + Vector3.new(-4.4 * bs + g * (8.8 * bs / (ngl + 1)) + 0.4, -2.0 * bs, -4.4 * bs), 0.7, C(122, 100, 72), FABRIC)
		end
	end
	-- roots gripping the bark, green at the growing tip
	local nrt = many(10, 4)
	for k = 0, nrt - 1 do
		local t = 0.16 + k * (0.7 / nrt)
		local at = log[1]:Lerp(log[4], t) + Vector3.new(0, 1.2, 0)
		local to = at + Vector3.new(r:NextNumber(-4, 4), -4.0, r:NextNumber(3.0, 6.4))
		tube(m, { at, to }, 1.6, 1.0, ROOT, C(168, 172, 150), FABRIC)
		part(m, BALL, Vector3.new(1.8, 1.8, 2.6), CFrame.lookAt(to, to + Vector3.new(0, -2, 1)), ROOT_TIP, FABRIC)
	end

	-- four plants along the log: strap leaves, then a raceme of flowers
	for pi, t in ipairs({ 0.16, 0.42, 0.66, 0.88 }) do
		local base = log[1]:Lerp(log[4], t) + Vector3.new(0, 4.6, 0)
		part(m, BALL, Vector3.new(6.4, 5.4, 6.4), CFrame.new(base), LEAF2_D, GRASS)
		-- pseudobulbs at the foot of the leaves: the swollen stems an orchid
		-- stores water in, and the one thing that says orchid before it blooms
		for pb = 1, many(3, 2) do
			local pa = pi * 1.7 + pb * 2.1
			part(m, BALL, Vector3.new(2.6, 4.4, 2.2),
				CFrame.new(base + Vector3.new(math.cos(pa) * 2.6, 0.6, math.sin(pa) * 2.6)) * CFrame.Angles(0, -pa, math.rad(-14)),
				(pb % 2 == 0) and C(120, 160, 90) or LEAF2, GRASS)
		end
		-- strap leaves: each ONE thick lamina in three overlapping pieces
		-- along its arc, with a pale midrib. The channelled `blade` split
		-- every leaf into pads that did not meet each other or the base.
		local nlf = many(5, 3)
		for l = 0, nlf - 1 do
			local la = pi * 1.7 + l * (6.3 / nlf)
			local pts = arc(base, la, 12, 4.4, 7, 3, (l % 2 == 0) and 0.3 or -0.3)
			for i = 1, 3 do
				local t = (i - 0.5) / 3
				local w = 5.4 * math.sin(t * math.pi * 0.9 + 0.2)
				local a, bb = pts[i], pts[i + 1]
				local cf = CFrame.lookAt(a:Lerp(bb, 0.5), bb)
				part(m, BALL, Vector3.new(w, 1.3, (bb - a).Magnitude * 1.6), cf, (l % 2 == 0) and LEAF2 or LEAF2_D, GRASS)
				part(m, BALL, Vector3.new(w * 0.7, 0.8, (bb - a).Magnitude * 1.3), cf * CFrame.new(0, -0.6, 0), LEAF2_D, GRASS)
			end
			vein(m, pts[1] + Vector3.new(0, 0.9, 0), pts[4] + Vector3.new(0, 0.7, 0), 0.7, C(96, 156, 92), GRASS)
		end
		-- the raceme: an arching spike carrying flowers, buds still shut at the tip
		-- The flowers at two thirds of the first size. Twenty blooms of
		-- twelve studs on a plant this size piled into one purple heap and
		-- no single orchid could be picked out of it
		local spike = arc(base + Vector3.new(0, 2, 0), pi * 2.1, 22, 15, 9, 6, 0.5)
		tube(m, spike, 1.7, 0.9, LEAF2_D, LEAF2, GRASS)
		local nfw = many(5, 3)
		for fi = 2, 1 + nfw do
			local at = spike[fi]
			-- Each flower faces OUT along its spike and a little up: one frame,
			-- normal on local +Y, yaw outside the pitch. The old frame rolled the
			-- flower about Z and left it lying face-up on the raceme.
			local fyaw = pi * 2.1 + (fi - 3) * 0.5
			local face = CFrame.new(at) * CFrame.Angles(0, math.pi / 2 - fyaw, 0) * CFrame.Angles(math.rad(48 + (fi % 2) * 14), 0, 0)
			-- three sepals behind, two petals in front, one lip below. Every
			-- part overlaps the throat: pushed out to their own radius they
			-- left a hole in the middle and the flower came apart into discs
			part(m, BALL, Vector3.new(4.4, 0.9, 4.4), face * CFrame.new(0, -0.2, 0), PET_D, FABRIC)
			for k = 0, 2 do
				local a = (k / 3) * math.pi * 2 + math.pi / 2
				local sep = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -2.8) * CFrame.Angles(math.rad(-6), 0, 0)
				part(m, BALL, Vector3.new(2.6, 0.8, 6.0), sep, PET_D, FABRIC)
				vein(m, (sep * CFrame.new(0, 0.45, -2.2)).Position, (sep * CFrame.new(0, 0.45, 2.2)).Position, 0.35, PET, FABRIC)
			end
			for s = -1, 1, 2 do
				local pet = face * CFrame.new(s * 2.0, 0.4, -1.4) * CFrame.Angles(math.rad(-8), 0, 0)
				part(m, BALL, Vector3.new(5.0, 0.9, 5.0), pet, PET, FABRIC)
				-- three veins fanning out of the base of each petal
				local nvn = many(3, 1)
				for v = 1, nvn do
					local off = (v - (nvn + 1) * 0.5) * 1.4
					vein(m, (pet * CFrame.new(-s * 1.8, 0.5, 0)).Position,
						(pet * CFrame.new(s * 2.0, 0.5, off)).Position, 0.35, PET_D, FABRIC)
				end
			end
			local lipCf = face * CFrame.new(0, -2.4, -2.4) * CFrame.Angles(math.rad(24), 0, 0)
			part(m, BALL, Vector3.new(4.4, 1.2, 5.0), lipCf, LIP, FABRIC)
			part(m, BALL, Vector3.new(2.8, 1.0, 3.0), face * CFrame.new(0, -3.2, -3.8) * CFrame.Angles(math.rad(34), 0, 0), LIP_D, FABRIC)
			-- the streaked throat markings that guide the pollinator in
			local nst = many(4, 2)
			for v = 1, nst do
				local off = (v - (nst + 1) * 0.5) * 1.0
				vein(m, (lipCf * CFrame.new(off * 0.4, 0.7, -2.0)).Position,
					(lipCf * CFrame.new(off, 0.7, 1.8)).Position, 0.4, LIP_D, FABRIC)
			end
			part(m, BALL, Vector3.new(1.9, 1.9, 2.4), face * CFrame.new(0, -0.6, -1.0), THROAT, FABRIC)
			-- the column, with two pollinia capped on its face
			part(m, BALL, Vector3.new(1.4, 1.4, 3.0), face * CFrame.new(0, -0.7, -2.1) * CFrame.Angles(math.rad(14), 0, 0), C(238, 214, 232), FABRIC)
			for s = -1, 1, 2 do
				part(m, BALL, Vector3.new(0.8, 0.8, 0.8), face * CFrame.new(s * 0.5, -1.0, -3.5), C(250, 214, 96), FABRIC)
			end
			tube(m, { at, face:PointToWorldSpace(Vector3.new(0, 0, -1.4)) }, 1.0, 0.8, LEAF2_D, LEAF2, GRASS)
		end
		-- unopened buds crowding the tip: the raceme opens from the bottom up
		local nbd = many(3, 2)
		for bi = 1, nbd do
			local at = spike[math.min(#spike, 2 + nfw + bi - 1)]
			part(m, BALL, Vector3.new(2.2, 2.2, 4.0), CFrame.new(at) * CFrame.Angles(math.rad(-30), pi * 2.1 + bi, 0),
				(bi == 1) and PET or PET_D, FABRIC)
			part(m, BALL, Vector3.new(1.5, 1.5, 2.0), CFrame.new(at + Vector3.new(0, -1.2, 0)), LEAF2, GRASS)
		end
		-- a keiki: the plantlet an orchid throws off a spent spike, hanging
		-- on its own little roots. Every second plant carries one
		if pi % 2 == 0 then
			local ka = pi * 2.1 + 2.6
			local kat = base + Vector3.new(math.cos(ka) * 6.4, 1.4, math.sin(ka) * 6.4)
			tube(m, { base + Vector3.new(0, 1.6, 0), kat }, 1.1, 0.8, C(150, 130, 90), C(120, 100, 70), GRASS)
			for l = 0, many(3, 2) - 1 do
				local la = ka + l * 2.1
				part(m, BALL, Vector3.new(2.2, 0.7, 5.4), CFrame.lookAt(kat, kat + Vector3.new(math.cos(la) * 4, 1.2, math.sin(la) * 4)) * CFrame.new(0, 0, -2.6),
					(l % 2 == 0) and LEAF2 or LEAF2_D, GRASS)
			end
			for rt = 1, many(3, 2) do
				local ra = ka + rt * 2.0
				tube(m, { kat, kat + Vector3.new(math.cos(ra) * 2.4, -3.4, math.sin(ra) * 2.4) }, 0.9, 0.6, ROOT, ROOT_TIP, FABRIC)
			end
		end
	end
	-- a snail on the log, the way there always is one, and lichen dots on the bark
	local snail = log[2] + Vector3.new(4.0, 3.4, 3.6)
	part(m, BALL, Vector3.new(3.0, 2.8, 2.6), CFrame.new(snail) * CFrame.Angles(0, 0.5, math.rad(20)), C(170, 130, 82), FABRIC)
	part(m, BALL, Vector3.new(2.0, 1.9, 1.7), CFrame.new(snail + Vector3.new(0.3, 0.4, 0.2)) * CFrame.Angles(0, 0.5, math.rad(20)), C(122, 88, 56), FABRIC)
	part(m, BALL, Vector3.new(1.4, 0.9, 3.6), CFrame.new(snail + Vector3.new(0.8, -1.1, 1.4)) * CFrame.Angles(0, 0.4, 0), C(150, 150, 110), FABRIC)
	for hn = -1, 1, 2 do
		part(m, BALL, Vector3.new(0.4, 0.4, 1.6), CFrame.new(snail + Vector3.new(1.4 + hn * 0.4, -0.4, 3.0)) * CFrame.Angles(math.rad(-40), 0, 0), C(150, 150, 110), FABRIC)
	end
	for li = 1, many(8, 3) do
		local t = (li - 0.5) / 8
		local at = log[1]:Lerp(log[4], t) + Vector3.new(0, 1.4, (li % 2 == 0) and 4.4 or -4.4)
		part(m, BALL, Vector3.new(1.6, 0.5, 1.4), CFrame.new(at) * CFrame.Angles(math.rad((li % 2 == 0) and 60 or -60), 0, 0),
			(li % 3 == 0) and C(196, 200, 168) or C(170, 176, 140), FABRIC)
	end
	-- fallen petals on the soil under the log, and gnats over the moss
	ring(m, Vector3.new(0, soilTop(10, 7.4) - 0.5, 1), 7.4, 12, 2.2, { PET, PET_D, C(210, 190, 150) }, 3418, FABRIC, 0.3, 0.3)
	ring(m, Vector3.new(0, soilTop(10, 5.0) - 0.4, 0), 5.0, 9, 2.6, { MOSS, MOSS_L, C(96, 84, 60) }, 3420, GRASS, 0.8, 0.5)
	speck(m, Vector3.new(0, 16, 0), 20, 9, 14, 0.65, { C(60, 52, 46), C(220, 210, 180) }, 3419, FABRIC)
end

function Jungle.plants.KapokTree(m)
	-- buttress roots are what make a kapok read as jungle at a glance, and a
	-- buttress is a triangle: tall where it meets the trunk, tapering to nothing
	-- where it meets the ground.
	local W, W_D, W_L = C(158, 150, 132), C(122, 114, 98), C(186, 178, 160)
	local BROM, BROM_D = C(96, 150, 96), C(58, 112, 78)
	local BLOOM, BLOOM_D = C(244, 232, 198), C(206, 186, 138)
	local POD, POD_D, FLOSS = C(126, 116, 88), C(96, 88, 66), C(240, 238, 228)
	mound(m, 11, C(74, 62, 46), C(58, 48, 36), WOOD)
	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 0.6) * 2, 3 + t * 40, 0)
	end
	tube(m, spine, 15, 8.4, W, W_D, WOOD)
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		-- Two thirds of the second-pass fin. At nineteen out and twenty-two
		-- up the six fins were sails, and the tree stood inside a tent
		local REACH, TALL = 12, 15
		wedge(m, Vector3.new(3.4, TALL, REACH),
			CFrame.new(dir * (REACH * 0.5 + 3.4) + Vector3.new(0, TALL * 0.5, 0)) * CFrame.Angles(0, -a - math.pi / 2, 0),
			(k % 2 == 0) and W or W_D, WOOD)
		-- the swelling where fin meets trunk. Its foot is pinned level with the
		-- underside of the mound: hanging any lower, it becomes the lowest part
		-- of the model and seats the whole tree with the soil off the ground.
		local FOOT, CREST = -2.4, 19.4
		part(m, BALL, Vector3.new(7.4, CREST - FOOT, 7.4),
			CFrame.new(dir * 3.4 + Vector3.new(0, (CREST + FOOT) * 0.5, 0)), W, WOOD)
		-- a smooth fillet where fin meets soil, so no hard edge shows
		part(m, BALL, Vector3.new(5.6, 3.6, REACH), CFrame.new(dir * (REACH * 0.5 + 3.4) + Vector3.new(0, 1.8, 0)) * CFrame.Angles(0, -a, 0), W_D, WOOD)
		-- a rounded crest along the top of the fin, so the wedge's knife edge
		-- reads as a root and not as a sheet of card
		tube(m, { dir * 4.2 + Vector3.new(0, TALL * 0.9, 0), dir * (REACH * 0.5 + 3.4) + Vector3.new(0, TALL * 0.5, 0),
			dir * (REACH + 3.0) + Vector3.new(0, 2.2, 0) }, 3.6, 2.2, W, W_D, WOOD)
		-- the ridge along the crest of the fin. The slope was measured against
		-- the wedge, not guessed: y=20 where it meets the trunk, y=1.6 at the tip.
		vein(m, dir * 4.6 + Vector3.new(0, TALL * 0.86, 0), dir * (REACH + 2.0) + Vector3.new(0, 1.9, 0), 1.2, W_L, WOOD)
		-- moss on the shaded flank of every fin
		part(m, BALL, Vector3.new(3.4, 1.4, 5.4), CFrame.new(dir * 8.4 + Vector3.new(-dir.Z, 0, dir.X) * 2.0 + Vector3.new(0, 5.4, 0)) * CFrame.Angles(0, -a, math.rad(70)), C(84, 132, 74), GRASS)
		-- a surface root snaking over the soil BETWEEN two fins, which is where
		-- a root actually runs. Carried on past the fin tip it hangs in the air.
		local rd = Vector3.new(math.cos(a + math.pi / 6), 0, math.sin(a + math.pi / 6))
		tube(m, { rd * 5.4 + Vector3.new(0, 7.2, 0), rd * 8.4 + Vector3.new(0, 5.6, 0), rd * 11 + Vector3.new(0, 3.4, 0) },
			3.8, 1.6, W_D, W, WOOD)
	end
	-- Anything sitting on the bark has to follow the taper. The trunk is 15
	-- across at the foot and 8.4 at the fork, so a fixed radius leaves thorns
	-- standing off it in mid-air by the time they are halfway up.
	local function barkR(y)
		local t = math.clamp((y - 3) / 40, 0, 1)
		return (15 + (8.4 - 15) * t) * 0.5
	end
	-- the conical thorns a young kapok carries on its bark
	local r = Random.new(3510)
	for _ = 1, many(30, 10) do
		local a, y = r:NextNumber(0, math.pi * 2), r:NextNumber(8, 34)
		local d = barkR(y) * 0.86
		local at = Vector3.new(math.cos(a) * d, y, math.sin(a) * d)
		part(m, BALL, Vector3.new(2.2, 2.2, 4.4), CFrame.lookAt(at, at + Vector3.new(math.cos(a), 0.3, math.sin(a))), W_D, WOOD)
	end
	-- shallow furrows between the thorns, spiralling with the grain
	local nbf = many(14, 5)
	for i = 1, nbf do
		local t = (i - 1) / nbf
		local ang = t * 9.4
		local y0 = 6 + t * 30
		local rr = barkR(y0 + 3) * 0.96
		vein(m, Vector3.new(math.cos(ang) * rr, y0, math.sin(ang) * rr),
			Vector3.new(math.cos(ang + 0.34) * rr, y0 + 6, math.sin(ang + 0.34) * rr), 1.3, W_D, WOOD)
	end

	local fork = spine[9]
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.4
		local mid = fork + Vector3.new(math.cos(a) * 13, 7, math.sin(a) * 13)
		local tip = mid + Vector3.new(math.cos(a) * 12, 4, math.sin(a) * 12)
		tube(m, { fork, mid, tip }, 6.4, 2.6, W_D, W_L, WOOD)
		foliage(m, tip + Vector3.new(0, 3, 0), 13, 7, { LEAF, LEAF_D, LEAF_L }, 4, 16, 9.4, 4.6, 3520 + k)
		-- a sub-branch off the elbow, with its own smaller mass: one bare limb
		-- carrying one ball of leaves reads as a lollipop
		local sub = mid + Vector3.new(math.cos(a + 0.9) * 10, 8, math.sin(a + 0.9) * 10)
		tube(m, { mid, sub }, 3.4, 1.6, W_D, W_L, WOOD)
		foliage(m, sub + Vector3.new(0, 2.4, 0), 8, 5, { LEAF_D, LEAF, LEAF_L }, 3, 10, 7.4, 3.6, 3540 + k)
		-- a bromeliad wedged in the fork, the way epiphytes ride a kapok
		if k % 2 == 0 then
			local at = mid + Vector3.new(0, 3.4, 0)
			part(m, BALL, Vector3.new(5.4, 3.4, 5.4), CFrame.new(at), BROM_D, GRASS)
			local nbl = many(8, 4)
			for b = 1, nbl do
				local ba = (b / nbl) * math.pi * 2
				part(m, BALL, Vector3.new(2.2, 1.0, 9.4),
					CFrame.new(at + Vector3.new(math.cos(ba) * 3.4, 2.2, math.sin(ba) * 3.4))
						* CFrame.Angles(0, -ba + math.pi / 2, math.rad(28)), (b % 2 == 0) and BROM or BROM_D, GRASS)
			end
			part(m, BALL, Vector3.new(2.2, 2.2, 2.2), CFrame.new(at + Vector3.new(0, 3.4, 0)), C(216, 82, 66), FABRIC)
		end
		-- cream kapok flowers on the outer twigs
		if k % 2 == 1 then
			local at = tip + Vector3.new(math.cos(a) * 4.4, 1.4, math.sin(a) * 4.4)
			local npt = many(6, 4)
			for p = 0, npt - 1 do
				local pa = (p / npt) * math.pi * 2
				part(m, BALL, Vector3.new(3.0, 0.9, 5.4),
					CFrame.new(at + Vector3.new(math.cos(pa) * 2.4, 0, math.sin(pa) * 2.4)) * CFrame.Angles(0, -pa, math.rad(-18)),
					(p % 2 == 0) and BLOOM or BLOOM_D, FABRIC)
			end
			part(m, BALL, Vector3.new(2.2, 2.2, 2.2), CFrame.new(at + Vector3.new(0, 0.8, 0)), C(226, 176, 88), FABRIC)
		end
	end
	foliage(m, Vector3.new(0, 54, 0), 24, 9, { LEAF, LEAF_D, LEAF_L }, 7, 34, 10, 5.0, 3530)
	-- lianas hanging out of the crown: nothing in this biome stands alone
	local nhg = many(5, 2)
	for k = 1, nhg do
		local a = (k / nhg) * math.pi * 2 + 1.1
		local from = Vector3.new(math.cos(a) * 20, 49, math.sin(a) * 20)
		local pts = {}
		for i = 0, 4 do
			local t = i / 4
			pts[i + 1] = from + Vector3.new(math.sin(t * 3.4) * 3, -t * 30, math.cos(t * 2.6) * 3 - 3)
		end
		tube(m, pts, 1.8, 0.9, C(70, 120, 60), C(48, 92, 48), GRASS)
		local nlf = many(3, 1)
		for i = 1, nlf do
			local at = pts[1 + i]
			part(m, BALL, Vector3.new(5.4, 1.0, 6.4), CFrame.lookAt(at, at + Vector3.new(1, -1.4, 0.4)), LEAF_D, GRASS)
		end
	end
	-- seed pods dangling under the crown, full of the kapok floss
	-- Pods hang from the branch elbows on their own stalks: strung from a
	-- fixed ring in the air they hung off nothing. The seam is a round rib,
	-- and the floss bursts OUT of the split pod rather than drifting under it.
	local npd = many(6, 3)
	for k = 0, npd - 1 do
		local a = (k / npd) * math.pi * 2 + 0.4
		local from = fork + Vector3.new(math.cos(a) * 13, 7, math.sin(a) * 13)
		local at = from + Vector3.new(math.cos(a) * 1.6, -9.4, math.sin(a) * 1.6)
		tube(m, { from, from:Lerp(at, 0.5) + Vector3.new(0, -0.4, 0), at + Vector3.new(0, 5.4, 0) }, 1.4, 1.0, W_D, W_D, WOOD)
		local pc = CFrame.new(at) * CFrame.Angles(0, -a, math.rad(6))
		part(m, BALL, Vector3.new(6.0, 11, 6.0), pc, POD, FABRIC)
		part(m, BALL, Vector3.new(4.2, 8.0, 4.2), pc * CFrame.new(0, -1.2, 0), POD_D, FABRIC)
		for sg = -1, 1, 2 do
			rib(m, (pc * CFrame.new(sg * 2.6, 4.4, 1.0)).Position, (pc * CFrame.new(sg * 2.6, -4.4, -0.8)).Position, 0.9, POD_D, FABRIC)
		end
		part(m, BALL, Vector3.new(1.6, 2.0, 1.6), pc * CFrame.new(0, -5.8, 0), POD_D, FABRIC)
		if k % 2 == 0 then
			-- a ripe one split open, the floss pushing out of the seam
			part(m, BALL, Vector3.new(4.4, 6.4, 3.0), pc * CFrame.new(0, -0.6, 2.8), FLOSS, FABRIC)
			part(m, BALL, Vector3.new(5.4, 4.4, 4.0), pc * CFrame.new(0.4, -3.4, 3.4), FLOSS, FABRIC)
			for j = 1, many(4, 2) do
				part(m, BALL, Vector3.new(1.4, 1.2, 1.4), pc * CFrame.new(math.cos(j * 1.9) * 1.6, -4.6 - j * 1.2, 4.0 + math.sin(j * 1.9) * 1.0), C(220, 216, 204), FABRIC)
			end
		end
	end
	-- floss and fallen pods drifted against the buttresses
	ring(m, Vector3.new(0, soilTop(11, 8.6) - 0.8, 0), 8.6, 13, 3.0, { FLOSS, POD_D, C(104, 88, 62) }, 3560, FABRIC, 0.8, 0.42)
	ring(m, Vector3.new(0, 1.2, 0), 12.0, 10, 3.6, { C(92, 78, 52), LEAF_D, C(120, 100, 66) }, 3561, GRASS, 0.4, 0.3)
end

function Jungle.plants.PitcherPlant(m)
	-- the silhouette is a jug: fat belly, pinched waist, narrow neck, a flared
	-- mouth ring and a lid held over it. A straight barrel reads as a drum.
	local JUG, JUG_D, LIP, VEIN = C(150, 86, 74), C(104, 54, 50), C(212, 148, 122), C(190, 66, 58)
	local SPOT, NECTAR, YOUNG = C(120, 34, 40), C(226, 238, 224), C(112, 158, 82)
	mound(m, 10, C(72, 60, 46), C(56, 46, 36), WOOD)
	part(m, BALL, Vector3.new(18, 8, 18), CFrame.new(0, 5, 0), LEAF_D, GRASS)
	-- the flat rosette the traps actually hang off, leaves veined and splayed
	local nro = many(7, 4)
	for k = 1, nro do
		local a = (k / nro) * math.pi * 2 + 0.4
		-- the tips stay inside the mound: a leaf reaching past it cantilevers
		-- out over nothing once the plant is seated on a plot
		local at = Vector3.new(math.cos(a) * 7, 6.2, math.sin(a) * 7)
		local cf = CFrame.lookAt(at, at + Vector3.new(math.cos(a), -0.22, math.sin(a)))
		part(m, BALL, Vector3.new(7.0, 1.2, 12), cf, (k % 2 == 0) and LEAF or LEAF_L, GRASS)
		part(m, BALL, Vector3.new(5.0, 0.8, 9.4), cf * CFrame.new(0, -0.8, 0), LEAF_D, GRASS)
		vein(m, (cf * CFrame.new(0, 0.75, -5.2)).Position, (cf * CFrame.new(0, 0.75, 5.2)).Position, 0.7, LEAF_L, GRASS)
	end

	local jugs = { { -10, 7, 22, 0.6, 1.05 }, { 11, -5, 27, 2.4, 1.2 }, { 4, 12, 18, 4.2, 0.86 }, { -6, -11, 15, 5.4, 0.74 }, { 13, 9, 12, 1.5, 0.62 } }
	for i, j in ipairs(jugs) do
		local x, z, h, a, s = j[1], j[2], j[3], j[4], j[5]
		local outward = Vector3.new(math.cos(a), 0, math.sin(a))
		local leafEnd = outward * 13
		local pts = arc(Vector3.new(0, 5.4, 0), a, 13, 2.4, 1.4, 3, 0)
		blade(m, pts, 8.4, 12, LEAF, LEAF_D, nil, GRASS)
		local prev = Vector3.new(leafEnd.X, 6, leafEnd.Z)
		local tendril = { prev }
		for st = 1, 4 do
			local tt = st / 4
			tendril[st + 1] = Vector3.new(x * tt + leafEnd.X * (1 - tt), 6 + (h + 8) * math.sin(tt * 1.5), z * tt + leafEnd.Z * (1 - tt))
		end
		tube(m, tendril, 1.8, 1.2, LEAF_D, LEAF, GRASS)

		local top = h
		-- belly, waist, shoulder, neck: stacked ellipsoids of falling width
		part(m, BALL, Vector3.new(12 * s, 12 * s, 12 * s), CFrame.new(x, top - 13 * s, z), JUG_D, FABRIC)
		part(m, BALL, Vector3.new(10 * s, 8 * s, 10 * s), CFrame.new(x, top - 7 * s, z), JUG, FABRIC)
		part(m, BALL, Vector3.new(8.8 * s, 6 * s, 8.8 * s), CFrame.new(x, top - 2.6 * s, z), JUG, FABRIC)
		part(m, CYL, Vector3.new(3.4 * s, 8.0 * s, 8.0 * s), CFrame.new(x, top, z) * CFrame.Angles(0, 0, math.rad(90)), JUG, FABRIC)
		-- the mottling every nepenthes carries
		local rr = Random.new(3610 + i)
		for _ = 1, many(17, 6) do
			local sa, sy = rr:NextNumber(0, math.pi * 2), rr:NextNumber(-15 * s, 0)
			local d = 5.6 * s
			part(m, BALL, Vector3.new(2.6 * s, 2.0 * s, 2.6 * s),
				CFrame.new(x + math.cos(sa) * d, top + sy, z + math.sin(sa) * d), SPOT, FABRIC)
		end
		-- two ribbed wings down the front, each cross-barred like the real thing
		for _, side in ipairs({ -1, 1 }) do
			local wa = a + side * 0.34
			part(m, BALL, Vector3.new(1.8 * s, 16 * s, 3.6 * s),
				CFrame.new(x + math.cos(wa) * 5.4 * s, top - 7 * s, z + math.sin(wa) * 5.4 * s), VEIN, FABRIC)
			local nwr = many(6, 3)
			for w = 1, nwr do
				local wy = top - (1.4 + w * (13 / nwr)) * s
				local from = Vector3.new(x + math.cos(wa) * 6.4 * s, wy, z + math.sin(wa) * 6.4 * s)
				vein(m, from, from + Vector3.new(math.cos(wa) * 2.4 * s, -1.4 * s, math.sin(wa) * 2.4 * s), 1.0 * s, LIP, FABRIC)
			end
		end
		-- the peristome: a ribbed collar, then a dark throat sunk into it
		part(m, CYL, Vector3.new(2.2 * s, 12 * s, 12 * s), CFrame.new(x, top + 2.4 * s, z) * CFrame.Angles(0, 0, math.rad(90)), LIP, FABRIC)
		local nrb = many(20, 8)
		for k = 0, nrb - 1 do
			local ra = (k / nrb) * math.pi * 2
			part(m, BALL, Vector3.new(1.4 * s, 1.8 * s, 3.4 * s),
				CFrame.new(x + math.cos(ra) * 5.2 * s, top + 3.0 * s, z + math.sin(ra) * 5.2 * s) * CFrame.Angles(0, -ra, 0),
				(k % 2 == 0) and VEIN or LIP, FABRIC)
		end
		part(m, CYL, Vector3.new(1.6 * s, 7.4 * s, 7.4 * s), CFrame.new(x, top + 3.2 * s, z) * CFrame.Angles(0, 0, math.rad(90)), C(52, 22, 24), FABRIC)
		-- nectar beading on the collar: this is the bait, and it should glint
		local nnc = many(8, 3)
		for k = 1, nnc do
			local na = (k / nnc) * math.pi * 2 + 0.3
			local drop = part(m, BALL, Vector3.new(1.3 * s, 1.3 * s, 1.3 * s),
				CFrame.new(x + math.cos(na) * 5.6 * s, top + 4.0 * s, z + math.sin(na) * 5.6 * s), NECTAR, GLASS)
			drop.Transparency = 0.35
		end
		-- The lid: hinged on the back of the rim and lifted forty degrees
		-- over the mouth, its hinge end ON the collar. The old one floated
		-- three studs above a stick that propped nothing.
		local back = Vector3.new(x - math.cos(a) * 5.2 * s, top + 3.8 * s, z - math.sin(a) * 5.2 * s)
		part(m, BALL, Vector3.new(2.6 * s, 2.2 * s, 2.6 * s), CFrame.new(back), JUG_D, FABRIC)
		local LIFT = math.rad(40)
		local lidCentre = back + Vector3.new(math.cos(a) * 5.6 * s * math.cos(LIFT), 5.6 * s * math.sin(LIFT), math.sin(a) * 5.6 * s * math.cos(LIFT))
		local lidCf = CFrame.new(lidCentre) * CFrame.Angles(0, -a, LIFT)
		part(m, BALL, Vector3.new(13 * s, 2.0 * s, 11 * s), lidCf, JUG, FABRIC)
		part(m, BALL, Vector3.new(9.4 * s, 1.2 * s, 8.0 * s), lidCf * CFrame.new(0, -0.8 * s, 0), VEIN, FABRIC)
		-- veins fan from the hinge, but the lid is an ellipsoid: carried out to
		-- its full half-width they leave the surface and hang past the rim
		local nlv = many(7, 3)
		for k = 1, nlv do
			local u = (k - (nlv + 1) * 0.5) / nlv * 2
			vein(m, (lidCf * CFrame.new(u * 1.2 * s, 0.85 * s, 4.0 * s)).Position,
				(lidCf * CFrame.new(u * 4.4 * s, 0.85 * s, -3.6 * s)).Position, 0.7 * s, JUG_D, FABRIC)
		end
	end
	-- two juvenile pitchers, still green and still shut: the same plant, younger
	for _, y in ipairs({ { 15, 4, 1.1 }, { -13, -6, 2.9 } }) do
		local yx, yz, ya = y[1], y[2], y[3]
		tube(m, { Vector3.new(yx * 0.4, 6, yz * 0.4), Vector3.new(yx * 0.8, 8.4, yz * 0.8), Vector3.new(yx, 9, yz) }, 1.4, 1.0, LEAF_D, LEAF, GRASS)
		part(m, BALL, Vector3.new(5.4, 6.4, 5.4), CFrame.new(yx, 11, yz), YOUNG, FABRIC)
		part(m, BALL, Vector3.new(4.0, 3.4, 4.0), CFrame.new(yx, 14.4, yz), YOUNG, FABRIC)
		part(m, CYL, Vector3.new(1.0, 4.4, 4.4), CFrame.new(yx, 16.0, yz) * CFrame.Angles(0, 0, math.rad(90)), C(150, 186, 96), FABRIC)
		part(m, BALL, Vector3.new(5.4, 1.4, 4.4), CFrame.new(yx - math.cos(ya) * 0.6, 17.0, yz - math.sin(ya) * 0.6) * CFrame.Angles(0, -ya, math.rad(-8)), YOUNG, FABRIC)
		local nsp = many(6, 2)
		for k = 1, nsp do
			local sa = (k / nsp) * math.pi * 2
			part(m, BALL, Vector3.new(1.8, 1.4, 1.8), CFrame.new(yx + math.cos(sa) * 2.4, 11 - k * 0.6, yz + math.sin(sa) * 2.4), C(84, 118, 60), FABRIC)
		end
	end
	-- litter round the rosette, and the flies the traps are advertising to
	ring(m, Vector3.new(0, soilTop(10, 8.6) - 0.7, 0), 8.6, 13, 3.0, { C(92, 78, 52), C(66, 104, 52), C(126, 106, 70) }, 3620, GRASS, 0.6, 0.36)
	speck(m, Vector3.new(0, 20, 0), 19, 11, 16, 0.75, { C(38, 36, 40), C(70, 66, 58) }, 3621, FABRIC)
end

function Jungle.plants.VenusFlytrap(m)
	local TRAP, TRAP_D, TRAP_IN = C(72, 138, 60), C(48, 106, 48), C(196, 46, 52)
	local IN_D, TOOTH, STEMC = C(148, 22, 36), C(226, 206, 92), C(96, 158, 70)
	local GLAND, FLY = C(226, 66, 74), C(36, 34, 38)
	mound(m, 10, C(72, 66, 50), C(56, 50, 38), WOOD)
	-- the crown the petioles fan out of, low and small. The green dome that
	-- stood here before hid the whole base and read as a moss ball wearing
	-- traps for a hat
	part(m, BALL, Vector3.new(7.4, 3.6, 7.4), CFrame.new(0, 5.4, 0), C(120, 70, 60), GRASS)
	part(m, BALL, Vector3.new(4.4, 2.6, 4.4), CFrame.new(0, 6.6, 0), TRAP_IN, FABRIC)
	ring(m, Vector3.new(0, soilTop(10, 8.6) - 0.8, 0), 8.6, 13, 3.0, { C(96, 128, 66), C(74, 96, 54), C(120, 100, 66) }, 3720, GRASS, 0.8, 0.42)
	-- a wet bog under the traps: moss cushions and standing water in the
	-- hollows, the way a flytrap actually grows
	for k = 1, many(5, 3) do
		local a = k * 1.3 + 0.4
		local d = 4.0 + (k % 2) * 3.0
		local at = Vector3.new(math.cos(a) * d, soilTop(10, d) - 0.6, math.sin(a) * d)
		part(m, BALL, Vector3.new(4.4, 1.2, 3.6), CFrame.new(at) * CFrame.Angles(0, a, 0), C(150, 190, 128), GRASS)
		part(m, BALL, Vector3.new(3.0, 0.6, 2.6), CFrame.new(at + Vector3.new(1.4, 0.3, 1.0)), C(196, 216, 168), GRASS)
	end
	for k = 1, many(3, 2) do
		local a = k * 2.1 + 1.0
		local at = Vector3.new(math.cos(a) * 6.4, soilTop(10, 6.4) - 0.5, math.sin(a) * 6.4)
		part(m, BALL, Vector3.new(4.6, 0.5, 3.4), CFrame.new(at) * CFrame.Angles(0, a, 0), C(110, 140, 130), GLASS).Transparency = 0.35
	end

	-- A rosette: seven petioles fan out from the crown, each carrying its
	-- trap at the end, spread over a nine-to-twelve stud ring at three
	-- heights. Five traps piled over the centre at ten to twenty studs were
	-- one green mass; spread out, every trap is its own mouth.
	-- { bearing, reach, height, scale }
	local traps = { { 0.2, 11.5, 13, 1.15 }, { 1.1, 9.5, 9, 0.9 }, { 2.0, 12, 11, 1.0 }, { 2.9, 9, 14, 0.85 },
		{ 3.8, 11, 8.5, 1.05 }, { 4.7, 10, 12, 0.95 }, { 5.6, 9.5, 10, 0.7 } }
	for i, tr in ipairs(traps) do
		local a, reach, h, s = tr[1], tr[2], tr[3], tr[4]
		local x, z = math.cos(a) * reach, math.sin(a) * reach
		-- the winged petiole a flytrap actually grows the trap on
		local pts = arc(Vector3.new(0, 5.4, 0), a, reach, (h - 5.4) + 2.6, 2.6, 3, 0)
		tube(m, pts, 2.6, 1.8, STEMC, TRAP_D, GRASS)
		blade(m, pts, 4.6, 24, TRAP, TRAP_D, nil, GRASS)
		vein(m, pts[2] + Vector3.new(0, 1.0, 0), pts[4] + Vector3.new(0, 0.8, 0), 0.7, C(140, 190, 90), GRASS)
		-- the last trap in the row is shut on something, so the plant reads as alive
		local shut = (i == #traps)
		-- The trap: the hinge (local Z, the lobes' long axis) runs on
		-- radially as the midrib of the petiole, the lobes V-open upward, and
		-- the whole thing pitches so the mouth faces up AND out — the traps
		-- nearest the viewer show their open mouths head-on
		local hinge = CFrame.new(x, h, z) * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(math.rad(16 + (i % 3) * 6), 0, 0)
		for _, side in ipairs({ -1, 1 }) do
			local lobe = hinge * CFrame.Angles(0, 0, math.rad(side * (shut and 8 or 36)))
			-- the lobe: a smooth shell, red inside, with a ribbed outer face
			part(m, BALL, Vector3.new(10 * s, 2.6 * s, 13 * s), lobe * CFrame.new(side * 4.8 * s, 0, 1.6 * s), TRAP, GRASS)
			part(m, BALL, Vector3.new(7.4 * s, 1.6 * s, 10 * s), lobe * CFrame.new(side * 4.6 * s, side * 1.2 * s, 1.6 * s), TRAP_IN, FABRIC)
			part(m, BALL, Vector3.new(4.4 * s, 1.2 * s, 6.4 * s), lobe * CFrame.new(side * 4.4 * s, side * 1.6 * s, 1.6 * s), IN_D, FABRIC)
			local nrb = many(7, 3)
			for v = 1, nrb do
				local u = v - (nrb + 1) * 0.5
				part(m, BALL, Vector3.new(1.2 * s, 1.4 * s, 11 * s),
					lobe * CFrame.new(side * (2.6 + math.abs(u) * 1.6) * s, -side * 0.9 * s, 1.6 * s), TRAP_D, GRASS)
			end
			-- the digestive glands stippling the inner face, dense and irregular
			local ng = many(9, 3)
			local gr = Random.new(3730 + i * 7 + (side + 1))
			for _ = 1, ng do
				local u, v = gr:NextNumber(-2.6, 2.6), gr:NextNumber(-4.4, 4.4)
				local d = gr:NextNumber(0.7, 1.3) * s
				part(m, BALL, Vector3.new(d, d * 0.6, d),
					lobe * CFrame.new(side * (4.4 + u * 0.6) * s, side * 1.9 * s, (1.6 + v) * s), GLAND, FABRIC)
			end
			-- veins running out to the rim from the midline
			local nv = many(4, 2)
			for v = 1, nv do
				local u = (v - (nv + 1) * 0.5) / nv * 8.4
				vein(m, (lobe * CFrame.new(side * 1.6 * s, side * 1.3 * s, 1.6 * s)).Position,
					(lobe * CFrame.new(side * 8.4 * s, side * 1.3 * s, (1.6 + u) * s)).Position, 0.6 * s, IN_D, FABRIC)
			end
			-- the cilia: long tapered spines that interlock over the gap
			local nc = many(11, 5)
			for k = 1, nc do
				local t = (k - (nc + 1) * 0.5) / ((nc - 1) * 0.5)
				local at = lobe * CFrame.new(side * 9.4 * s, side * 1.4 * s, (1.6 + t * 5.4) * s)
				local outv = (lobe * CFrame.new(side * 15 * s, side * 4.4 * s, (1.6 + t * 6.4) * s)).Position
				part(m, BALL, Vector3.new(1.4 * s, 1.4 * s, 7.4 * s), CFrame.lookAt(at.Position, outv), TOOTH, FABRIC)
			end
			-- the trigger hairs, three to a lobe
			local nth = many(3, 1)
			for k = 1, nth do
				part(m, BALL, Vector3.new(0.8 * s, 2.6 * s, 0.8 * s),
					lobe * CFrame.new(side * 4.4 * s, side * 2.6 * s, (1.6 + (k - (nth + 1) * 0.5) * 3.0) * s), IN_D, FABRIC)
			end
			-- dew on the outer face: a bog plant is never dry
			if not shut then
				for k = 1, many(3, 1) do
					local dd = (0.9 + (k % 2) * 0.5) * s
					local drop = part(m, BALL, Vector3.new(dd, dd * 0.8, dd),
						lobe * CFrame.new(side * (3.0 + k * 1.6) * s, -side * 1.5 * s, (1.6 + (k - 2) * 3.2) * s), C(214, 236, 240), GLASS)
					drop.Transparency = 0.3
					drop.Reflectance = 0.2
				end
			end
		end
		if shut then
			-- a leg still sticking out of the seam, which is the whole story
			local leg = hinge * CFrame.new(0, 2.4 * s, 7.4 * s)
			part(m, BALL, Vector3.new(0.7, 0.7, 4.4), leg * CFrame.Angles(math.rad(-40), 0.4, 0), FLY, FABRIC)
			part(m, BALL, Vector3.new(0.6, 0.6, 3.4), leg * CFrame.new(0.8, -0.4, 0.6) * CFrame.Angles(math.rad(-24), -0.6, 0), FLY, FABRIC)
		end
	end
	-- the flower stalk, held far above the traps so it does not catch its own pollinators
	local top = Vector3.new(3, 40, -2)
	tube(m, { Vector3.new(1, 6, -1), Vector3.new(2.6, 22, -1.4), top }, 2.4, 1.5, STEMC, TRAP_D, GRASS)
	local nfw = many(6, 3)
	for k = 0, nfw - 1 do
		local a = (k / nfw) * math.pi * 2
		local at = top + Vector3.new(math.cos(a) * 5.4, 1.4, math.sin(a) * 5.4)
		tube(m, { top, at }, 1.2, 0.8, STEMC, TRAP_D, GRASS)
		local npt = many(5, 4)
		for pi = 0, npt - 1 do
			local pa = (pi / npt) * math.pi * 2
			local pcf = CFrame.new(at + Vector3.new(math.cos(pa) * 2.4, 0, math.sin(pa) * 2.4)) * CFrame.Angles(0, -pa, math.rad(-14))
			part(m, BALL, Vector3.new(4.4, 0.9, 5.4), pcf, C(248, 248, 244), FABRIC)
			-- the green midline every white petal here carries
			vein(m, (pcf * CFrame.new(0, 0.5, -2.2)).Position, (pcf * CFrame.new(0, 0.5, 2.2)).Position, 0.4, C(184, 214, 176), FABRIC)
		end
		part(m, BALL, Vector3.new(2.6, 2.0, 2.6), CFrame.new(at), C(226, 226, 200), FABRIC)
		ring(m, at + Vector3.new(0, -1.2, 0), 2.2, 7, 1.3, { C(120, 170, 90), C(88, 140, 72) }, 3740 + k, GRASS, 0.3, 0.8)
	end
	-- buds still shut at the crown of the stalk
	local nbd = many(4, 2)
	for k = 1, nbd do
		local a = (k / nbd) * math.pi * 2 + 0.6
		local at = top + Vector3.new(math.cos(a) * 2.4, 4.4, math.sin(a) * 2.4)
		part(m, BALL, Vector3.new(2.4, 3.6, 2.4), CFrame.new(at), C(214, 224, 196), FABRIC)
		part(m, BALL, Vector3.new(1.8, 1.6, 1.8), CFrame.new(at + Vector3.new(0, -1.8, 0)), STEMC, GRASS)
	end
	-- flies working the rosette, which is exactly what the red is advertising for
	speck(m, Vector3.new(0, 22, 0), 16, 12, 15, 0.75, { FLY, C(74, 70, 60) }, 3745, FABRIC)
	-- and one on final approach to the biggest trap, wings out
	local fly = Vector3.new(12.4, 19.5, 3.2)
	part(m, BALL, Vector3.new(1.4, 1.1, 2.2), CFrame.new(fly) * CFrame.Angles(0, 0.6, 0), FLY, FABRIC)
	part(m, BALL, Vector3.new(0.9, 0.9, 0.9), CFrame.new(fly + Vector3.new(-0.6, 0.2, 0.9)), C(60, 56, 60), FABRIC)
	for sd = -1, 1, 2 do
		local wing = part(m, BALL, Vector3.new(2.6, 0.2, 1.2), CFrame.new(fly + Vector3.new(sd * 1.4, 0.5, -0.2)) * CFrame.Angles(0, 0.6, sd * 0.3), C(226, 232, 240), GLASS)
		wing.Transparency = 0.4
	end
end

function Jungle.plants.Rafflesia(m)
	-- rarest of the jungle: a metre-wide bloom with no stem and no leaves,
	-- the only jungle plant that glows. Every ornament here has to carry the
	-- carrion story — warts, blotches, torn host bark, and flies.
	local PETAL, PETAL_D, PETAL_L = C(178, 54, 42), C(126, 28, 24), C(212, 88, 66)
	local WART, PIT, RIM = C(246, 226, 202), C(78, 16, 16), C(148, 36, 30)
	local BLOTCH, BRACT, BRACT_D = C(96, 20, 20), C(92, 32, 28), C(56, 18, 16)
	local ROOT, ROOT_D, FLY = C(96, 76, 58), C(70, 54, 42), C(30, 28, 32)
	mound(m, 12, C(78, 62, 46), C(60, 48, 36), WOOD)

	-- the host root it parasitises, split open where the bud broke out
	local host = { Vector3.new(-13, 4.4, 5), Vector3.new(-5, 5.4, 2.6), Vector3.new(9, 4.4, 5), Vector3.new(14, 3.6, 7) }
	tube(m, host, 7.4, 5.4, ROOT, ROOT_D, WOOD)
	local nhf = many(11, 4)
	for i = 1, nhf do
		local t = (i - 1) / nhf
		local ang = 0.8 + t * 6.4
		local at = host[1]:Lerp(host[4], t)
		vein(m, at + Vector3.new(-2.6, math.sin(ang) * 3.2, math.cos(ang) * 3.2),
			at + Vector3.new(3.4, math.sin(ang + 0.5) * 3.2, math.cos(ang + 0.5) * 3.2), 1.0, ROOT_D, WOOD)
	end
	-- two side roots riding the surface of the mound: laid any lower they are
	-- inside the soil lens, carried any further out they are in open air
	tube(m, { Vector3.new(-5, 8.0, 2.6), Vector3.new(-7.4, 6.8, -4.6), Vector3.new(-10, 4.4, -9) }, 4.0, 1.8, ROOT_D, ROOT, WOOD)
	tube(m, { Vector3.new(9, 7.0, 5), Vector3.new(10.6, 5.6, 8), Vector3.new(11.6, 3.8, 10) }, 3.6, 1.6, ROOT_D, ROOT, WOOD)
	-- the torn bark round the eruption point
	ring(m, Vector3.new(0, soilTop(12, 8.4) - 1.0, 0), 8.4, 11, 3.4, { ROOT_D, C(84, 62, 44), BRACT_D }, 3810, WOOD, 1.2, 0.5)
	-- fungus and moss on the host root: it is a dead-looking thing being eaten
	for k = 1, many(4, 2) do
		local t = 0.15 + k * 0.18
		local at = host[1]:Lerp(host[4], t) + Vector3.new(0, 2.6, (k % 2 == 0) and 1.6 or -1.6)
		part(m, BALL, Vector3.new(2.4, 1.0, 2.0), CFrame.new(at), C(214, 196, 160), FABRIC)
		part(m, BALL, Vector3.new(0.8, 1.4, 0.8), CFrame.new(at + Vector3.new(0, -0.6, 0)), C(190, 172, 140), FABRIC)
	end
	for k = 1, many(6, 3) do
		local t = 0.05 + k * 0.15
		local at = host[1]:Lerp(host[4], t) + Vector3.new(0, 1.6, (k % 2 == 0) and 2.8 or -2.8)
		part(m, BALL, Vector3.new(3.2, 1.4, 2.6), CFrame.new(at), C(72, 118, 60), GRASS)
	end

	-- three ages side by side. A single open bloom is a prop; a bud, a bloom
	-- and last season's collapse is a plant with a life.
	local function bud(at, s, open)
		part(m, BALL, Vector3.new(13 * s, 11 * s, 13 * s), CFrame.new(at + Vector3.new(0, 4.4 * s, 0)), PETAL_D, FABRIC)
		part(m, BALL, Vector3.new(9.4 * s, 7.4 * s, 9.4 * s), CFrame.new(at + Vector3.new(0, 9.4 * s, 0)), C(104, 24, 22), FABRIC)
		local nb = many(7, 4)
		for k = 1, nb do
			local a = (k / nb) * math.pi * 2 + s
			-- the bract's LENGTH has to run outward. Yawed by -a it runs along the
			-- tangent instead, and seven of them make a brim, not a bud.
			local tilt = open and math.rad(16) or math.rad(-54)
			local ln = (open and 13 or 10) * s
			local bcf = CFrame.new(at + Vector3.new(math.cos(a) * 5.4 * s, 8.4 * s, math.sin(a) * 5.4 * s))
				* CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(tilt, 0, 0)
			part(m, BALL, Vector3.new(9.4 * s, 3.0 * s, ln), bcf, (k % 2 == 0) and BRACT or BRACT_D, FABRIC)
			vein(m, (bcf * CFrame.new(0, 1.4 * s, ln * 0.36)).Position,
				(bcf * CFrame.new(0, 1.4 * s, -ln * 0.36)).Position, 0.9 * s, BRACT_D, FABRIC)
		end
		if open then
			part(m, BALL, Vector3.new(7.4 * s, 3.4 * s, 7.4 * s), CFrame.new(at + Vector3.new(0, 11 * s, 0)), RIM, FABRIC)
			ring(m, at + Vector3.new(0, 12.4 * s, 0), 3.0 * s, 8, 1.8 * s, { WART, PETAL_L }, 3812, FABRIC, 0.6, 0.9)
		end
	end
	-- Each satellite needs soil of its own. Out past the rim of the mound the
	-- ground stops, and a bud standing there hangs seven studs over the plot.
	local function hummock(x, z, w, h)
		part(m, BALL, Vector3.new(w, h, w * 0.9), CFrame.new(x, -2.4 + h * 0.5, z), C(78, 62, 46), WOOD)
		part(m, BALL, Vector3.new(w * 0.66, h * 0.8, w * 0.6),
			CFrame.new(x + w * 0.1, -2.4 + h * 0.56, z - w * 0.08), C(60, 48, 36), WOOD)
	end
	-- the satellites sit closer in on smaller hummocks: the old ones stood
	-- twenty-three studs out on ten-stud cushions of their own soil, and the
	-- three of them read as one plate the size of the whole plot
	hummock(17, -12, 14, 7.0)
	bud(Vector3.new(17, 4.0, -12), 0.8, false)
	hummock(-16, -10, 12, 6.2)
	bud(Vector3.new(-16, 3.6, -10), 0.5, true)
	-- and last season's bloom, collapsed and blackening on its own hummock
	hummock(-14, 14, 13, 6.4)
	part(m, BALL, Vector3.new(13, 2.2, 13), CFrame.new(-14, 4.8, 14) * CFrame.Angles(0, 0.6, 0), BRACT_D, FABRIC)
	local nsp = many(6, 3)
	for k = 1, nsp do
		local a = (k / nsp) * math.pi * 2
		part(m, BALL, Vector3.new(7.4, 1.4, 5.6),
			CFrame.new(-14 + math.cos(a) * 4.4, 5.1, 14 + math.sin(a) * 4.4) * CFrame.Angles(0, -a, math.rad(8)), C(64, 24, 22), FABRIC)
	end

	local face = CFrame.new(0, 10, 0) * CFrame.Angles(math.rad(-10), 0, 0)
	-- a leathery collar of bracts under the bloom, where it meets the root
	ring(m, Vector3.new(0, 7.6, 0), 12, 10, 5.6, { BRACT, BRACT_D, PETAL_D }, 3815, FABRIC, 1.0, 0.4)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		local lobe = face * CFrame.Angles(0, -a, 0)
		-- one thick fleshy petal, thinning toward its rim. Everything laid on it
		-- works in the PETAL's own frame: the lobe is pitched over, so a wart or
		-- a rib placed in the lobe frame stands clear of the surface at the rim.
		local skin = lobe * CFrame.new(0, 0, -13) * CFrame.Angles(math.rad(-13), 0, 0)
		part(m, BALL, Vector3.new(22, 5.4, 26), skin, PETAL, FABRIC)
		part(m, BALL, Vector3.new(17, 3.4, 19), lobe * CFrame.new(0, 1.2, -16) * CFrame.Angles(math.rad(-13), 0, 0), PETAL_L, FABRIC)
		part(m, BALL, Vector3.new(19, 2.6, 15), lobe * CFrame.new(0, -1.4, -21) * CFrame.Angles(math.rad(-19), 0, 0), PETAL_D, FABRIC)
		-- The ribs running the length of the lobe. The petal is an ellipsoid, so
		-- a rib laid at one constant height is buried at the crown and floating
		-- at the rim; each one follows the dome, in two spans so the chord of a
		-- straight bar never sinks out of sight in the middle.
		local function domeY(u, z)
			return 2.7 * math.sqrt(math.max(0.05, 1 - (u / 11) ^ 2 - (z / 13.4) ^ 2))
		end
		local nrv = many(5, 2)
		for v = 1, nrv do
			local u = (v - (nrv + 1) * 0.5) * 3.6
			for _, span in ipairs({ { 9.4, 0.35, 0.6, 0.68 }, { 0.6, 0.68, -9.4, 1.0 } }) do
				local z0, k0, z1, k1 = span[1], span[2], span[3], span[4]
				vein(m, (skin * CFrame.new(u * k0, domeY(u * k0, z0) - 0.1, z0)).Position,
					(skin * CFrame.new(u * k1, domeY(u * k1, z1) - 0.1, z1)).Position, 0.9, PETAL_D, FABRIC)
			end
		end
		local nbl = many(4, 2)
		for v = 1, nbl do
			local u = (v - (nbl + 1) * 0.5) * 5.4
			part(m, BALL, Vector3.new(5.4, 1.4, 7.4), skin * CFrame.new(u, 2.3, -4 + math.abs(u) * 0.4), BLOTCH, FABRIC)
		end
		-- the pale warts that cover a rafflesia lobe, scattered then ringed
		local r = Random.new(3820 + k)
		for _ = 1, many(18, 6) do
			local u, v = r:NextNumber(-8, 8), r:NextNumber(-11, 6)
			part(m, BALL, Vector3.new(r:NextNumber(2.6, 4.4), 1.6, r:NextNumber(2.6, 4.4)),
				skin * CFrame.new(u, 2.3, v), WART, FABRIC)
		end
		local nrw = many(9, 4)
		for v = 1, nrw do
			local u = (v - (nrw + 1) * 0.5) / nrw * 17
			local d = r:NextNumber(1.6, 2.8)
			part(m, BALL, Vector3.new(d, 1.1, d), skin * CFrame.new(u, 2.1, -9 + math.abs(u) * 0.22), WART, FABRIC)
		end
	end
	-- the diaphragm, then the deep central pit
	part(m, BALL, Vector3.new(24, 7.4, 24), face * CFrame.new(0, 1.4, 0), RIM, FABRIC)
	part(m, BALL, Vector3.new(17, 5.4, 17), face * CFrame.new(0, 3.4, 0), PETAL_D, FABRIC)
	local nrd = many(16, 6)
	for k = 0, nrd - 1 do
		local a = (k / nrd) * math.pi * 2
		part(m, BALL, Vector3.new(3.4, 3.4, 4.4), face * CFrame.new(math.cos(a) * 8.4, 4.4, math.sin(a) * 8.4), WART, FABRIC)
	end
	local nrd2 = many(11, 4)
	for k = 0, nrd2 - 1 do
		local a = (k / nrd2) * math.pi * 2 + 0.28
		part(m, BALL, Vector3.new(2.0, 2.0, 2.6), face * CFrame.new(math.cos(a) * 11.4, 3.6, math.sin(a) * 11.4), C(232, 200, 170), FABRIC)
	end
	part(m, CYL, Vector3.new(9, 15, 15), face * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.rad(90)), PIT, FABRIC)
	local core = part(m, BALL, Vector3.new(11, 6.4, 11), face * CFrame.new(0, 1.6, 0), C(255, 132, 96), NEON)
	core.Transparency = 0.42
	glow(core, C(255, 140, 100), 26, 1.5)
	-- the ramenta: two ranks of processes standing in the well, tall then short
	local nrm = many(13, 6)
	for k = 0, nrm - 1 do
		local a = (k / nrm) * math.pi * 2
		part(m, BALL, Vector3.new(2.4, 6.4, 2.4),
			face * CFrame.new(math.cos(a) * 5.0, 4.4, math.sin(a) * 5.0) * CFrame.Angles(math.cos(a) * 0.2, -a, math.sin(a) * 0.2), PETAL_D, FABRIC)
	end
	local nrm2 = many(10, 4)
	for k = 0, nrm2 - 1 do
		local a = (k / nrm2) * math.pi * 2 + 0.3
		part(m, BALL, Vector3.new(1.8, 3.4, 1.8),
			face * CFrame.new(math.cos(a) * 2.6, 3.6, math.sin(a) * 2.6) * CFrame.Angles(math.cos(a) * 0.3, -a, math.sin(a) * 0.3), C(148, 40, 34), FABRIC)
	end
	-- flies: the whole flower is an advertisement aimed at them, and without
	-- them a carrion bloom is just a big red plate
	speck(m, Vector3.new(0, 18, 0), 22, 10, 22, 0.62, { FLY, C(52, 46, 44), C(70, 60, 54) }, 3830, FABRIC)
	-- flies that have landed: five on the lobes, wings folded
	local fr = Random.new(3832)
	for k = 1, many(5, 2) do
		local a = (k / 5) * math.pi * 2 + 0.3
		local lobe = face * CFrame.Angles(0, -a, 0)
		local fcf = lobe * CFrame.new(fr:NextNumber(-5, 5), 2.9 + 2.7 * 0.8, -12 - fr:NextNumber(0, 6)) * CFrame.Angles(0, fr:NextNumber(0, 6), 0)
		part(m, BALL, Vector3.new(1.3, 1.0, 2.0), fcf, FLY, FABRIC)
		part(m, BALL, Vector3.new(0.8, 0.8, 0.8), fcf * CFrame.new(0, 0.2, -1.1), C(58, 54, 60), FABRIC)
		local wing = part(m, BALL, Vector3.new(1.6, 0.16, 2.2), fcf * CFrame.new(0, 0.55, 0.5), C(226, 232, 240), GLASS)
		wing.Transparency = 0.4
	end
	-- litter and shed bracts drifted round the whole thing
	ring(m, Vector3.new(0, 1.2, 0), 13, 15, 3.8, { C(92, 76, 50), BRACT_D, C(120, 98, 62) }, 3831, GRASS, 0.6, 0.32)
end

return Jungle
