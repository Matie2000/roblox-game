--!nonstrict
-- НЕБЕСНЫЕ ОСТРОВА · слот 7 · A · Sunrise Palm · Epic
-- Замысел (docs/sky-cosmos.md): пальма, между листьями диск восхода
-- с лучами.
--
-- Что построено (сентябрь 2026). Пальма растёт из облачной отмели:
-- насыпь обложена низкими облачками, золотой галькой и лазурной травой.
-- Ствол — тёплая слоновая кость с кольцевыми рубцами, тёмными бороздами
-- волокна и раструбом у земли, по нему вьётся лоза с розовыми цветками
-- и лазурными листочками. Крона — восемь вай по дуге (Common.arc), у
-- каждой своя пластина: мятная у черешка, светлеющая к середине и
-- розовеющая к кончику — рассвет ложится на листья; ЗАДНИЕ ваи подняты,
-- ПЕРЕДНИЕ (к зрителю, +Z) провисают — так между ними виден ДИСК
-- ВОСХОДА: золотой неоновый диск лицом к зрителю, наклонён на 12° к небу,
-- с кремовым ядром, мягким ореолом позади и шестнадцатью лучами —
-- длинный через короткий — в плоскости диска; нижний край диска
-- прячет облачная гряда — солнце ВСХОДИТ из-за облаков, а не висит
-- шаром. Три сухих ваи под кроной золотые (на небе и сухое золотится),
-- под кроной, СНАРУЖИ листвы, две грозди рассветных плодов —
-- оранжево-золотые ягоды на черенках. Парящее: три облачка, два
-- пёрышка, золотая пыльца вокруг кроны. Лампы нет — Epic.
--
-- Семечко — РАССВЕТНЫЙ ОРЕХ: волокнистый орех на облачной подушке,
-- три «глазка», из трещины на макушке выглядывает крошечный золотой
-- диск с лучами и первая пара листочков; пыльца вокруг. 15–20 студов.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, limb, vein, ring, speck, many, mound, arc, tuft, freckle =
	Common.part, Common.tube, Common.limb, Common.vein, Common.ring, Common.speck, Common.many, Common.mound, Common.arc, Common.tuft, Common.freckle
local C = Common.C
local BALL, CYL = Common.BALL, Common.CYL
local NEON, FABRIC, WOOD, PEBBLE, GRASSM = Common.NEON, Common.FABRIC, Common.WOOD, Common.PEBBLE, Common.GRASS
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local rad = math.rad

local BARK, BARK_D, BARK_L = C(222, 196, 150), C(184, 152, 108), C(244, 226, 190)
local LEAF, LEAF_D, LEAF_L = C(128, 214, 160), C(88, 176, 130), C(196, 242, 204)
local TIP = C(255, 186, 200)
local DRY, DRY_D = C(236, 200, 122), C(200, 160, 92)
local SUN, SUN_L, SUN_D = C(255, 198, 66), C(255, 242, 196), C(255, 160, 60)
local FRUIT, FRUIT_D, FRUIT_L = C(255, 150, 70), C(214, 108, 48), C(255, 214, 150)
local VINE, BLOOM = C(150, 214, 200), C(255, 170, 196)

-- Пластина ваи: два ряда листочков по хребту, зачёсанных назад и вниз,
-- как у Common.leaflets, но с ЦВЕТОМ ПО ДЛИНЕ — у черешка тёмная мята,
-- к середине светлая, кончик розовый — и с лёгкой полоской света
-- поверх каждого листочка: рассвет читается на самой листве.
local function plume(m, pts, yaw, leafLen, colA, colB, colTip, stripe)
	local n = #pts
	for i = 2, n do
		local t = (i - 1) / (n - 1)
		local ll = leafLen * math.sin(t * math.pi * 0.96) + 2.2
		local at = pts[i]
		local col
		if t < 0.55 then
			col = colA:Lerp(colB, t / 0.55)
		else
			col = colB:Lerp(colTip, (t - 0.55) / 0.45)
		end
		for s = -1, 1, 2 do
			local sweep = yaw + s * 1.06
			local d = V3(math.cos(sweep), -0.40 - t * 0.34, math.sin(sweep)).Unit
			local mid = at + d * (ll * 0.5)
			local cf = CFrame.lookAt(mid, at + d * ll)
			part(m, BALL, V3(3.4, 1.0, ll), cf, col, FABRIC)
			if stripe then
				part(m, BALL, V3(1.1, 1.05, ll * 0.78), cf * CFrame.new(0, 0.12, 0), col:Lerp(C(255, 255, 255), 0.35), FABRIC)
			end
		end
	end
end

-- Луч солнца в плоскости диска: остроконечный эллипсоид от кромки
-- наружу; длинный луч получает вторую, светлую сердцевину.
local function sunRay(m, sunCF, a, r0, len, w, bright)
	local cf = sunCF * CFrame.Angles(0, 0, a) * CFrame.new(0, r0 + len * 0.5, 0)
	local ray = part(m, BALL, V3(w, len, 0.6), cf, SUN, NEON)
	ray.Transparency = 0.12
	if bright then
		part(m, BALL, V3(w * 0.45, len * 0.7, 0.7), cf * CFrame.new(0, -len * 0.08, 0), SUN_L, NEON).Transparency = 0.1
	end
	return (cf * CFrame.new(0, len * 0.5, 0)).Position
end

local M = {}

function M.plant(m)
	local RX = 10
	mound(m, RX, C(236, 220, 182), C(246, 236, 206))
	local G = RX * (0.57 - Common.PAD)

	----------------------------------------------------------------
	-- Облачная отмель у подножия
	----------------------------------------------------------------
	ring(m, V3(0, G + 0.3, 0), 8.2, 12, 1.5, { Kit.GOLD, C(236, 214, 160), Kit.CREAM }, 7101, PEBBLE, 0.3, 0.55)
	local gr = Random.new(7102)
	for _ = 1, many(16, 8) do
		local a = gr:NextNumber(0, math.pi * 2)
		local d = gr:NextNumber(4.5, 9)
		local base = V3(math.cos(a) * d, G, math.sin(a) * d)
		local lean = V3(gr:NextNumber(-0.5, 0.5), 1, gr:NextNumber(-0.5, 0.5)).Unit
		limb(m, base, base + lean * gr:NextNumber(1.6, 2.8), 0.42, (gr:NextNumber() > 0.5) and Kit.AZURE:Lerp(LEAF, 0.5) or LEAF_D, GRASSM)
	end
	for i = 1, many(4, 3) do
		local a = i * 1.62 + 0.35
		Kit.cloudPuff(m, V3(math.cos(a) * 9.2, G + 0.9, math.sin(a) * 8.6), 2.2 + (i % 2) * 0.5, Kit.CLOUD, 7110 + i)
	end
	-- два опавших золотых листочка на отмели
	for i = 1, many(2, 1) do
		local a = i * 2.6 + 1.1
		part(m, BALL, V3(1.6, 0.5, 5.2), CFrame.new(math.cos(a) * 6.4, G + 0.35, math.sin(a) * 6.2) * CFrame.Angles(0, a + 0.7, rad(6)), DRY, FABRIC)
	end

	----------------------------------------------------------------
	-- Ствол
	----------------------------------------------------------------
	local H = 44
	local spine = {}
	for i = 0, 12 do
		local t = i / 12
		spine[i + 1] = V3(math.sin(t * 1.2) * 9, G - 0.5 + t * H, math.sin(t * 0.8) * 2.4 + t * 1.5)
	end
	local D0, D1 = 8.8, 5.0
	tube(m, spine, D0, D1, BARK, BARK_D, WOOD)
	-- кольцевые рубцы от опавших вай: светлые полосы, не ступени
	for i = 2, 12 do
		local d = D0 + (D1 - D0) * ((i - 1) / 12)
		part(m, BALL, V3(d + 1.0, 1.1, d + 1.0), CFrame.new(spine[i]), BARK_L, WOOD)
	end
	local function trunkAt(t)
		local f = t * 12
		local i = math.clamp(math.floor(f), 0, 11)
		return spine[i + 1]:Lerp(spine[i + 2], f - i), (D0 + (D1 - D0) * t) * 0.5
	end
	-- борозды волокна: тёмные и тонкие, иначе ствол читается лестницей
	local grv = Random.new(7120)
	for i = 1, many(20, 8) do
		local t = (i - 0.5) / 20
		local at, r = trunkAt(t)
		local a = grv:NextNumber(0, math.pi * 2)
		local off = V3(math.cos(a) * r * 0.94, 0, math.sin(a) * r * 0.94)
		local tilt = V3(math.cos(a + 1.4) * 0.5, 0, math.sin(a + 1.4) * 0.5)
		vein(m, at + off - tilt - V3(0, 2.6, 0), at + off + tilt + V3(0, 2.6, 0), grv:NextNumber(0.5, 0.9), BARK_D, WOOD)
	end
	-- раструб у земли
	local flare = many(7, 5)
	for k = 1, flare do
		local a = (k / flare) * math.pi * 2 + 0.4
		part(m, BALL, V3(4.0, 6.2, 4.8), CFrame.new(math.cos(a) * 4.6, G + 2.6, math.sin(a) * 4.6) * CFrame.Angles(0, -a, rad(14)), BARK_D, WOOD)
	end
	-- лоза по стволу: спираль с цветками и листочками
	local vp = {}
	local vn = many(22, 10)
	for i = 0, vn do
		local t = 0.08 + (i / vn) * 0.7
		local at, r = trunkAt(t)
		local a = t * 13 + 0.6
		vp[i + 1] = at + V3(math.cos(a) * (r + 0.35), 0, math.sin(a) * (r + 0.35))
	end
	tube(m, vp, 0.55, 0.4, VINE, VINE, FABRIC)
	for i = 2, #vp do
		local at = vp[i]
		local out = V3(at.X - trunkAt(0.08 + ((i - 1) / vn) * 0.7).X, 0, at.Z - trunkAt(0.08 + ((i - 1) / vn) * 0.7).Z).Unit
		if i % 3 == 0 then
			part(m, BALL, V3(1.4, 0.7, 1.4), CFrame.new(at + out * 0.6) * CFrame.Angles(rad(-20), 0, 0), BLOOM, FABRIC)
			part(m, BALL, V3(0.45, 0.45, 0.45), CFrame.new(at + out * 0.75 + V3(0, 0.25, 0)), Kit.GOLD, NEON)
		else
			part(m, BALL, V3(0.9, 0.35, 2.0), CFrame.lookAt(at + out * 0.9, at + out * 3 - V3(0, 0.6, 0)), Kit.AZURE:Lerp(LEAF, 0.4), FABRIC)
		end
	end
	local crown = spine[13]
	part(m, BALL, V3(12, 8.5, 12), CFrame.new(crown), BARK_L, WOOD)

	----------------------------------------------------------------
	-- Крона: задние ваи подняты, передние провисают — диск между ними
	----------------------------------------------------------------
	local nf = many(8, 6)
	for k = 0, nf - 1 do
		local yaw = (k / nf) * math.pi * 2 + 0.2
		local front = math.sin(yaw) -- +1 к зрителю, −1 от него
		-- передние ваи почти не поднимаются: с земли, с тридцати студов,
		-- луч зрения к диску идёт над ними — при подъёме в 9 занавес
		-- листочков закрывал солнце целиком, и с тропы пальма стояла
		-- без восхода
		local rise = 12 - 8 * front
		local droop = 30 + 10 * front
		local pts = arc(crown + V3(0, 1.5, 0), yaw, 34 + (k % 2) * 3, rise, droop, 12, (k % 2 == 0) and 0.45 or -0.45)
		tube(m, pts, 3.0, 0.8, LEAF_D, LEAF, GRASSM)
		plume(m, pts, yaw, 13, LEAF_D, LEAF_L, TIP, true)
		local ribs = many(8, 3)
		for i = 1, ribs do
			local a = pts[1 + math.floor((i - 1) / ribs * (#pts - 1))]
			local b = pts[1 + math.floor(i / ribs * (#pts - 1))]
			vein(m, a + V3(0, 0.9, 0), b + V3(0, 0.9, 0), 1.0, Kit.GOLD:Lerp(LEAF_L, 0.4), GRASSM)
		end
	end
	-- сухие золотые ваи под кроной
	for k = 0, many(3, 2) - 1 do
		local yaw = k * 2.05 + 1.3
		local pts = arc(crown + V3(0, -2.2, 0), yaw, 24 - k * 2, 2, 28, 8, (k % 2 == 0) and 0.4 or -0.4)
		tube(m, pts, 2.2, 0.7, DRY_D, DRY, WOOD)
		plume(m, pts, yaw, 8, DRY_D, DRY, DRY, false)
	end

	----------------------------------------------------------------
	-- Диск восхода
	----------------------------------------------------------------
	-- диск стоит НАД кроной: задние ваи поднимаются до +13, диск от +4
	-- до +18 — снизу его подпирает облачная гряда, сзади обрамляют ваи
	local sunAt = crown + V3(0, 11, -0.5)
	local sunCF = CFrame.new(sunAt) * CFrame.Angles(rad(-12), 0, 0)
	local R = 7.0
	-- ореол позади, оранжевый обод (это ВОСХОД, а не полдень), сам диск,
	-- кремовое ядро, блик
	part(m, CYL, V3(0.5, R * 2.9, R * 2.9), sunCF * CFrame.new(0, 0, -0.7) * CFrame.Angles(0, rad(90), 0), SUN_D, NEON).Transparency = 0.72
	part(m, CYL, V3(0.9, R * 2.6, R * 2.6), sunCF * CFrame.new(0, 0, -0.35) * CFrame.Angles(0, rad(90), 0), SUN, NEON).Transparency = 0.55
	-- оранжевый обод НЕ прячется за золотом: диск чуть меньше обода, и
	-- кольцо восхода видно с тридцати студов (при равных радиусах неон
	-- золота съедал его целиком, и солнце читалось полуденным шаром)
	part(m, CYL, V3(1.1, R * 2.16, R * 2.16), sunCF * CFrame.new(0, 0, -0.1) * CFrame.Angles(0, rad(90), 0), SUN_D, NEON).Transparency = 0.04
	local disk = part(m, CYL, V3(1.3, R * 1.8, R * 1.8), sunCF * CFrame.Angles(0, rad(90), 0), SUN, NEON)
	disk.Transparency = 0.04
	part(m, CYL, V3(1.5, R * 1.15, R * 1.15), sunCF * CFrame.Angles(0, rad(90), 0), SUN_L, NEON).Transparency = 0.08
	part(m, BALL, V3(R * 0.5, R * 0.3, 0.9), sunCF * CFrame.new(-R * 0.3, R * 0.45, 0.9) * CFrame.Angles(0, 0, rad(30)), C(255, 255, 255), NEON).Transparency = 0.2
	-- лучи: длинный через короткий, на конце длинного бусина
	local nr = many(16, 8)
	for i = 0, nr - 1 do
		local a = (i / nr) * math.pi * 2 + rad(11)
		local long = i % 2 == 0
		local tip = sunRay(m, sunCF, a, R + 0.3, long and 10.0 or 6.0, long and 2.2 or 1.5, long)
		if long then
			part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(tip), SUN_L, NEON)
		end
	end
	-- облачная гряда по нижнему краю: солнце всходит из-за неё
	for i = 1, many(3, 2) do
		local x = (i - 2) * 4.6
		Kit.cloudPuff(m, sunAt + V3(x, -R * 0.62 + math.abs(i - 2) * 0.6, 2.4 + (i % 2) * 0.6), 2.3, Kit.CLOUD, 7130 + i)
	end

	----------------------------------------------------------------
	-- Плоды: рассветные ягоды под кроной, снаружи листвы
	----------------------------------------------------------------
	local fr = Random.new(7140)
	for c = 1, 2 do
		local a = (c == 1) and 0.9 or 3.9
		local base = crown + V3(math.cos(a) * 5.5, -2.4, math.sin(a) * 5.5)
		local hang = base + V3(math.cos(a) * 6.5, -7.5, math.sin(a) * 6.5)
		tube(m, { base, base:Lerp(hang, 0.5) + V3(0, 1.0, 0), hang }, 1.6, 0.9, DRY_D, DRY, WOOD)
		for i = 1, many(6, 4) do
			local fa = fr:NextNumber(0, math.pi * 2)
			local at = hang + V3(math.cos(fa) * 1.9, -1.2 - (i % 3) * 1.4, math.sin(fa) * 1.9)
			Common.fruit(m, at, 1.05, 1.25, 1.05, FRUIT, FRUIT_D, FRUIT_L, DRY_D, hang, FABRIC)
			part(m, BALL, V3(0.5, 0.5, 0.5), CFrame.new(at + V3(0.3, 0.55, 0.4)), Kit.GOLD, NEON)
		end
	end

	----------------------------------------------------------------
	-- Парящее: облачка, пёрышки, пыльца
	----------------------------------------------------------------
	for i = 1, many(3, 2) do
		local a = i * 2.1 + 0.6
		Kit.cloudPuff(m, V3(math.cos(a) * 19, 12 + i * 11, math.sin(a) * 17), 2.4 + (i % 2) * 0.4, Kit.CLOUD, 7150 + i)
	end
	for i = 1, many(2, 1) do
		local a = i * 2.6 + 0.3
		local at = V3(math.cos(a) * 15, 30 + i * 7, math.sin(a) * 14)
		Kit.feather(m, at, V3(math.cos(a + 1.3), 0.3, math.sin(a + 1.3)), 5.2, 2.2, Kit.CLOUD, Kit.CREAM, TIP, Kit.GOLD_D)
	end
	speck(m, sunAt, 16, 9, 26, 0.5, { Kit.GOLD, SUN_L, C(255, 255, 255) }, 7160, NEON)
	speck(m, V3(0, G + 3, 0), 11, 2, 8, 0.42, { Kit.AZURE, C(255, 255, 255) }, 7161, NEON)
end

function M.seed(m)
	-- облачная подушка
	part(m, BALL, V3(11, 2.4, 10), CFrame.new(0, 1.0, 0), Kit.CLOUD, SP)
	part(m, BALL, V3(8, 1.8, 7.5), CFrame.new(0, 0.3, 0), Kit.CLOUD_D, SP)
	for i = 1, 3 do
		local a = i * 2.1 + 0.5
		Kit.cloudPuff(m, V3(math.cos(a) * 3.8, 1.4, math.sin(a) * 3.6), 1.9, Kit.CLOUD, 7170 + i)
	end
	-- орех: волокнистое зерно, чуть наклонённое к зрителю
	local RXn, RYn = 4.4, 6.0
	local cy = 2.2 + RYn
	local cf = CFrame.new(0, cy, 0) * CFrame.Angles(rad(14), 0, 0)
	Common.kernel(m, cf, RXn, RYn, RXn * 0.95, C(214, 178, 118), C(172, 136, 88), C(244, 222, 180), FABRIC)
	-- волокна шелухи: швы по меридианам (плоские пятна читались
	-- крапом на картофелине) и пучок, торчащий у макушки
	for i = 0, many(8, 5) - 1 do
		local a = (i / 8) * math.pi * 2 + 0.2
		Common.seam(m, cf, RXn * 1.02, RYn * 1.02, RXn * 0.97, a, -0.82, 0.78, 6, 0.42, (i % 2 == 0) and C(190, 150, 96) or C(206, 166, 108), FABRIC)
	end
	freckle(m, cf, RXn, RYn, RXn * 0.95, 8, 0.9, { C(196, 158, 100) }, 7171, FABRIC, { -0.6, 0.5 })
	tuft(m, (cf * CFrame.new(0, RYn * 0.86, 0)).Position, cf.UpVector, 12, 2.2, 0.28, 0.9, { C(226, 196, 140), C(200, 164, 108) }, 7172, FABRIC)
	-- три глазка кокоса на стороне зрителя
	for i = 0, 2 do
		local a = rad(90) + (i - 1) * 0.55
		local p = cf * CFrame.new(math.cos(a) * RXn * 0.82, -RYn * 0.45, math.sin(a) * RXn * 0.78)
		part(m, BALL, V3(1.1, 1.1, 0.7), CFrame.new(p.Position) * CFrame.Angles(0, 0, 0), C(96, 72, 46), FABRIC)
	end
	-- трещина на макушке и из неё — крошечный диск восхода с лучами
	local topP = (cf * CFrame.new(0, RYn * 0.92, 0)).Position
	vein(m, topP + V3(-2.2, -0.9, 0.3), topP + V3(2.0, -0.6, 0.5), 0.5, C(80, 58, 36), FABRIC)
	local sunAt = topP + V3(0, 2.6, 0.6)
	local sunCF = CFrame.new(sunAt) * CFrame.Angles(rad(-14), 0, 0)
	part(m, CYL, V3(0.6, 6.2, 6.2), sunCF * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, rad(90), 0), SUN, NEON).Transparency = 0.6
	part(m, CYL, V3(0.9, 4.6, 4.6), sunCF * CFrame.Angles(0, rad(90), 0), SUN, NEON).Transparency = 0.04
	part(m, CYL, V3(1.0, 2.8, 2.8), sunCF * CFrame.Angles(0, rad(90), 0), SUN_L, NEON).Transparency = 0.1
	for i = 0, many(10, 6) - 1 do
		local a = (i / 10) * math.pi * 2 + rad(9)
		sunRay(m, sunCF, a, 2.5, (i % 2 == 0) and 2.6 or 1.5, (i % 2 == 0) and 0.9 or 0.6, false)
	end
	-- первая пара листочков из той же трещины: вперёд и в стороны, ниже
	-- диска — за ним они пропадали
	for s = -1, 1, 2 do
		local from = topP + V3(s * 0.8, -0.6, 1.0)
		local pts = { from, from + V3(s * 1.8, 1.4, 1.4), from + V3(s * 3.8, 1.8, 2.2), from + V3(s * 5.6, 0.9, 2.8) }
		tube(m, pts, 0.55, 0.28, LEAF_D, LEAF, GRASSM)
		for i = 2, 4 do
			local at = pts[i]
			local d = V3(s * 0.7, -0.45, 0.6).Unit
			part(m, BALL, V3(1.5, 0.4, 2.8), CFrame.lookAt(at + d * 1.2, at + d * 3.5), (i % 2 == 0) and LEAF_L or LEAF, FABRIC)
		end
	end
	speck(m, sunAt, 5, 4, 12, 0.4, { Kit.GOLD, SUN_L, C(255, 255, 255) }, 7175, NEON)
end

return M
