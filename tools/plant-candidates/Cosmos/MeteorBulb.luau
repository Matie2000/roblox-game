--!nonstrict
-- КОСМОС · слот 2 · B · Meteor Bulb · Common
-- Замысел (docs/sky-cosmos.md): луковица-метеорит в трещинах, из неё
-- бирюзовый росток.
--
-- Что построено (сентябрь 2026): ЛУКОВИЦА — метеорит формой луковицы,
-- на треть ушедший в звёздную пыль: широкое тело, сужающаяся шейка
-- и горлышко, кожа в регмаглиптах (вмятины-отпечатки, как на настоящих
-- железных метеоритах) и буграх; по коже сверху вниз расходятся
-- ТРЕЩИНЫ — тёмный разлом и в нём бирюзовый свет, — гуще у горлышка,
-- где скорлупа лопнула: пять отогнутых наружу обломков-лепестков, между
-- ними из горла бьёт свет. Из горла — БИРЮЗОВЫЙ РОСТОК ниже самой
-- луковицы ростом: толстый стебель с изгибом, девять гладких листьев
-- по дуге (Common.arc, плоские звенья) с круглой жилкой и светящейся
-- каплей на кончике, пять усиков-завитков со светящимися бусинами,
-- закрытый бутон в середине. Вокруг — вал пыли от удара, лучи
-- выброса, три отколовшихся куска с собственным ростком-крошкой, лунные
-- камешки, кратер, искры в воздухе. Ламп нет — Common.
--
-- Правила: всё через Common.part (эллипсоид — Block+Sphere), счётчики
-- через Common.many с полом, насыпь Common.mound (GroundY), ScaleTo
-- не зовётся, плод (капли) — снаружи листвы, ничего не висит без
-- источника. Точки на коже луковицы и нормали к ней считаются по
-- составному телу: у каждой из трёх частей своя рама.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, arc, rib, vein, ring, speck, many, mound, kernel =
	Common.part, Common.tube, Common.arc, Common.rib, Common.vein, Common.ring, Common.speck, Common.many, Common.mound, Common.kernel
local C = Common.C
local BALL = Common.BALL
local NEON, SLATE, GRASS = Common.NEON, Common.SLATE, Common.GRASS
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local domeY = Kit.domeY

-- метеоритное железо: тело, тень, блик
local IRON, IRON_D, IRON_L = C(74, 70, 92), C(50, 46, 64), C(110, 106, 132)
local CRACK = C(16, 14, 28)
-- бирюзовый росток: стебель, лист, изнанка листа, светлая кромка
-- бирюза глубже, чем хочется: на стенде лист 56,196,184 после подъёма
-- цвета сливался с неоновыми каплями, и росток читался одним пятном
local TURQ, TURQ_L = C(36, 142, 140), C(80, 188, 176)
local STEM, STEM_L = C(30, 118, 118), C(72, 176, 164)
local GLOW = Kit.CYAN
local INK_D = C(14, 14, 34)
-- камень серый с каплей синевы: насыщенность ниже 0.10, подъём цвета
-- его не трогает
local ROCK = { C(110, 110, 124), C(80, 80, 92), C(146, 146, 160) }

-- Точка на эллипсоиде (полуоси rx, ry, rz, рама cf) по азимуту `a`
-- и доле высоты `b` (−1…1) и нормаль в ней — в мировых осях.
local function onSkin(cf, rx, ry, rz, a, b)
	local s = math.sqrt(math.max(0, 1 - b * b))
	local lp = V3(math.cos(a) * s * rx, b * ry, math.sin(a) * s * rz)
	local nrm = V3(lp.X / (rx * rx), lp.Y / (ry * ry), lp.Z / (rz * rz)).Unit
	return cf:PointToWorldSpace(lp), cf:VectorToWorldSpace(nrm)
end

-- Регмаглипт: вдавленная по нормали тёмная линза.
local function dimple(m, at, nrm, s)
	local p = part(m, BALL, V3(s, s * 0.72, s * 0.5), CFrame.lookAt(at - nrm * s * 0.12, at + nrm), IRON_D, SLATE)
	return p
end

-- Трещина по коже: ломаная из `n` звеньев вниз по меридиану с рысканьем,
-- тёмный разлом и в нём бирюзовый свет, оба сужаются к концу.
local function fissure(m, cf, rx, ry, rz, a0, b0, b1, n, w, seed)
	local rng = Random.new(seed)
	n = many(n, 3)
	local prev, prevN, a = nil, nil, a0
	for i = 0, n do
		local t = i / n
		local b = b0 + (b1 - b0) * t
		local p, nrm = onSkin(cf, rx, ry, rz, a, b)
		if prev then
			local ww = w * (1 - t * 0.6)
			-- тёмный разлом — круглая жилка, утопленная в кожу на две трети
			-- (чёрные блоки поверх кожи читались наклеенной изолентой),
			-- свет — тонкая нить сверху
			local nm = (nrm + prevN).Unit
			rib(m, prev - nm * ww * 0.9, p - nm * ww * 0.9, ww * 2.4, CRACK, SLATE)
			local g = vein(m, prev + nm * ww * 0.1, p + nm * ww * 0.1, ww * 0.8, GLOW, NEON)
			if g then
				g.Transparency = 0.1
			end
		end
		prev, prevN = p, nrm
		a += rng:NextNumber(-0.32, 0.32)
	end
	-- светящаяся пора на конце трещины
	if prev then
		part(m, BALL, V3(w * 1.6, w * 1.6, w * 1.6), CFrame.new(prev + prevN * w * 0.3), GLOW, NEON)
	end
end

-- Лист ростка: дуга от `base` по рысканью (Common.arc), четыре плоских
-- звена-эллипсоида по касательной, широких в середине и острых
-- к концу, круглая жилка по хребту, капля на кончике. Common.blade
-- здесь не годится: его дольки по 1.1 в толщину на семи листьях
-- сливались в кочан капусты, а не в росток.
local function leaf(m, base, yaw, len, rise, droop, wid, k, tip, tone)
	local pts = arc(base, yaw, len, rise, droop, 5, k)
	local n = #pts
	for i = 2, n do
		local t = (i - 0.5) / (n - 1)
		local at, prev = pts[i], pts[i - 1]
		local dir = (i < n) and (pts[i + 1] - at) or (at - prev)
		local mid = prev:Lerp(at, 0.5)
		local seg = (at - prev).Magnitude
		-- широкий на двух пятых длины, острый к концу
		local w = wid * math.sin(math.clamp(t, 0, 1) ^ 0.75 * math.pi) ^ 0.5
		part(m, BALL, V3(math.max(0.5, w), 0.4, seg * 1.9), CFrame.lookAt(mid, mid + dir), tone or TURQ, SP)
	end
	rib(m, pts[1], pts[3], wid * 0.13, STEM_L, SP)
	rib(m, pts[3], pts[n], wid * 0.1, STEM_L, SP)
	if tip then
		local e = pts[n]
		part(m, BALL, V3(0.7, 0.9, 0.7), CFrame.new(e + V3(0, -0.5, 0)), GLOW, NEON)
		local h = part(m, BALL, V3(1.3, 1.5, 1.3), CFrame.new(e + V3(0, -0.5, 0)), GLOW, SP)
		h.Transparency = 0.72
	end
	return pts
end

-- Усик-завиток: спираль из семи точек, светящаяся бусина на конце.
local function tendril(m, base, yaw, h, r)
	local pts = {}
	local n = 7
	local dir = V3(math.cos(yaw), 0, math.sin(yaw))
	local side = V3(-dir.Z, 0, dir.X)
	for i = 0, n do
		local t = i / n
		local ang = t * math.pi * 1.7
		pts[i + 1] = base + dir * (t * r * 1.6 + math.sin(ang) * r * 0.5) + side * (math.cos(ang) * r * 0.4 - r * 0.4) + V3(0, t * h - math.sin(ang) * r * 0.25, 0)
	end
	tube(m, pts, 0.42, 0.18, STEM, STEM_L, SP)
	part(m, BALL, V3(0.6, 0.6, 0.6), CFrame.new(pts[n + 1]), GLOW, NEON)
end

-- Осколок метеорита в пыли: зерно с вмятинами, одна трещина света
-- и росток-крошка из неё.
local function chip(m, at, s, yaw, seed)
	local rng = Random.new(seed)
	local cf = CFrame.new(at) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), yaw, rng:NextNumber(-0.3, 0.3))
	kernel(m, cf, s * 1.3, s * 0.85, s, IRON, IRON_D, IRON_L, SLATE)
	for _ = 1, many(3, 2) do
		local p, nrm = onSkin(cf, s * 1.3, s * 0.85, s, rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.3, 0.7))
		dimple(m, p, nrm, s * rng:NextNumber(0.4, 0.6))
	end
	fissure(m, cf, s * 1.3, s * 0.85, s, rng:NextNumber(0, math.pi * 2), 0.9, 0.1, 3, 0.16, seed + 1)
	local top = cf:PointToWorldSpace(V3(0, s * 0.8, 0))
	local sp = { top, top + V3(0.2, s * 1.1, -0.1), top + V3(0.5, s * 2.0, -0.4) }
	tube(m, sp, 0.34, 0.2, STEM, STEM_L, SP)
	part(m, BALL, V3(0.9, 1.6, 0.5), CFrame.new(sp[3] + V3(0.1, 0.6, -0.2)) * CFrame.Angles(0.4, yaw, 0.3), TURQ, GRASS)
	part(m, BALL, V3(0.4, 0.4, 0.4), CFrame.new(sp[3] + V3(0.2, 1.3, -0.3)), GLOW, NEON)
end

local M = {}

function M.plant(m)
	local RX = 9
	local G = RX * 0.57 - RX * Common.PAD
	local function floorY(d)
		return math.max(domeY(RX, d), G)
	end
	mound(m, RX, Kit.DUST, Kit.INK_L, SLATE)
	local rng = Random.new(10501)

	-- ЛУКОВИЦА: тело, шейка, горлышко — три эллипсоида одной оси,
	-- чуть наклонённой к зрителю
	local tilt = CFrame.Angles(math.rad(-6), 0.4, math.rad(4))
	local bodyCF = CFrame.new(0, G + 3.2, 0) * tilt
	local BX, BY, BZ = 5.3, 4.9, 5.0
	part(m, BALL, V3(BX * 2, BY * 2, BZ * 2), bodyCF, IRON, SLATE)
	local neckCF = bodyCF * CFrame.new(0, 3.4, 0)
	local NX, NY, NZ = 3.5, 3.9, 3.4
	part(m, BALL, V3(NX * 2, NY * 2, NZ * 2), neckCF, IRON, SLATE)
	local throatCF = neckCF * CFrame.new(0, 2.9, 0)
	local TX, TY, TZ = 1.9, 2.2, 1.9
	part(m, BALL, V3(TX * 2, TY * 2, TZ * 2), throatCF, IRON_D, SLATE)
	-- освещённое плечо и тёмное подбрюшье тела
	part(m, BALL, V3(BX * 1.1, BY * 0.7, BZ * 0.9), bodyCF * CFrame.new(-BX * 0.28, BY * 0.5, -BZ * 0.3), IRON_L, SLATE)
	part(m, BALL, V3(BX * 1.7, BY * 1.2, BZ * 1.6), bodyCF * CFrame.new(0, -BY * 0.4, 0), IRON_D, SLATE)

	-- кожа: регмаглипты и бугры по телу и шейке
	local nd = many(30, 10)
	for i = 1, nd do
		local onNeck = i % 3 == 0
		local cf = onNeck and neckCF or bodyCF
		local rx, ry, rz = BX, BY, BZ
		if onNeck then
			rx, ry, rz = NX, NY, NZ
		end
		local p, nrm = onSkin(cf, rx, ry, rz, rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.25, 0.85))
		dimple(m, p, nrm, rng:NextNumber(1.1, 2.0) * (onNeck and 0.7 or 1))
	end
	local nb = many(9, 4)
	for _ = 1, nb do
		local p, nrm = onSkin(bodyCF, BX, BY, BZ, rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.1, 0.8))
		local s = rng:NextNumber(1.2, 2.2)
		part(m, BALL, V3(s, s * 0.8, s * 0.55), CFrame.lookAt(p - nrm * s * 0.1, p + nrm), IRON_L, SLATE)
	end

	-- трещины: от горлышка по шейке и телу вниз, гуще сверху
	local nf = many(14, 6)
	for i = 1, nf do
		local a = (i / nf) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		fissure(m, neckCF, NX, NY, NZ, a, 0.85, -0.6, 4, 0.3, 10520 + i)
		fissure(m, bodyCF, BX, BY, BZ, a + 0.15, 0.72, rng:NextNumber(-0.45, 0.05), 5, 0.28, 10540 + i)
	end

	-- лопнувшая макушка: пять обломков-лепестков отогнуты наружу,
	-- в горле — свет
	local mouth = throatCF * CFrame.new(0, TY * 0.55, 0)
	local np = many(5, 4)
	for i = 1, np do
		local a = (i / np) * math.pi * 2 + 0.3
		local out = throatCF:VectorToWorldSpace(V3(math.cos(a), 0, math.sin(a)))
		local up = throatCF:VectorToWorldSpace(V3(0, 1, 0))
		local at = mouth.Position + out * TX * 0.9 + up * 0.6
		local dir = (out * 0.55 + up * 0.85).Unit
		local cf = CFrame.lookAt(at, at + dir) * CFrame.Angles(math.pi / 2, 0, 0)
		part(m, BALL, V3(2.0, 3.2, 0.9), cf * CFrame.new(0, 1.2, 0), IRON_L, SLATE)
		part(m, BALL, V3(1.3, 2.2, 0.6), cf * CFrame.new(0, 1.4, -0.2), IRON, SLATE)
	end
	local glow = part(m, BALL, V3(3.2, 2.4, 3.2), mouth * CFrame.new(0, 0.3, 0), GLOW, NEON)
	glow.Transparency = 0.35
	local halo = part(m, BALL, V3(5.0, 3.6, 5.0), mouth * CFrame.new(0, 0.6, 0), GLOW, SP)
	halo.Transparency = 0.75

	-- РОСТОК: стебель из горла с изгибом к зрителю
	-- росток ниже луковицы ростом: первая версия в 14 студов над
	-- луковицей в 12 читалась деревом на камне, а не ростком из него
	local sb = mouth.Position + V3(0, 0.2, 0)
	local stem = { sb, sb + V3(0.3, 2.0, -0.3), sb + V3(0.4, 3.9, -0.9), sb + V3(0.1, 5.6, -1.4), sb + V3(-0.3, 7.0, -1.6) }
	tube(m, stem, 1.5, 0.8, STEM, STEM, SP)
	-- девять листьев веером от верхней половины стебля, самые большие
	-- ниже, верхние короче и прямее; два тона через один
	local nl = many(9, 5)
	for i = 1, nl do
		local t = 0.4 + 0.55 * (i - 1) / math.max(1, nl - 1)
		local idx = math.clamp(math.floor(t * 4) + 1, 1, 4)
		local base = stem[idx]:Lerp(stem[idx + 1], t * 4 - (idx - 1))
		local yaw = 1.2 + (i - 1) * 2.399
		local len = 7.4 - t * 3.2
		leaf(m, base, yaw, len, 2.4 - t * 1.2, 2.0 + t * 1.6, 3.2 - t * 1.2, ((i % 2 == 0) and 0.3 or -0.3), true,
			(i % 2 == 0) and TURQ_L or TURQ)
	end
	-- усики из узла под листьями
	local nt = many(5, 3)
	for i = 1, nt do
		tendril(m, stem[2] + V3(0, 0.6, 0), 0.6 + i * 1.3, 3.0, 1.8)
	end
	-- закрытый бутон на макушке: три створки, светящийся кончик
	local top = stem[#stem]
	for i = 1, 3 do
		local a = (i / 3) * math.pi * 2
		part(m, BALL, V3(1.4, 3.6, 1.2), CFrame.new(top + V3(math.cos(a) * 0.35, 1.5, math.sin(a) * 0.35)) * CFrame.Angles(math.sin(a) * 0.18, 0, -math.cos(a) * 0.18), (i == 2) and TURQ_L or TURQ, GRASS)
	end
	part(m, BALL, V3(0.8, 0.8, 0.8), CFrame.new(top + V3(0, 3.5, 0)), GLOW, NEON)
	local bh = part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(top + V3(0, 3.5, 0)), GLOW, SP)
	bh.Transparency = 0.72

	-- ВОКРУГ: вал пыли от удара и лучи выброса
	-- вал — мелкие плоские комья: крупные (1.7) читались кольцом яиц
	ring(m, V3(0, G + 0.2, 0), 6.8, many(26, 9), 1.1, { Kit.DUST_L, Kit.DUST, Kit.DUST }, 10560, SLATE, 0.2, 0.36)
	local ns = many(14, 6)
	for i = 1, ns do
		local a = (i / ns) * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local l = rng:NextNumber(2.4, 4.0)
		local d = 5.8 + l * 0.5
		local c = V3(math.cos(a) * d, floorY(d) + 0.12, math.sin(a) * d)
		part(m, BALL, V3(0.7, 0.24, l), CFrame.lookAt(c, c + V3(math.cos(a), 0, math.sin(a))), Kit.DUST_L, SLATE)
	end
	-- отколовшиеся куски с ростками-крошками
	local CH = { { 6.6, -3.4, 1.1 }, { -6.8, 1.6, 0.95 }, { 2.0, 7.2, 0.8 } }
	local nc = many(#CH, 2)
	for i = 1, nc do
		local ch = CH[i]
		local d = math.sqrt(ch[1] * ch[1] + ch[2] * ch[2])
		chip(m, V3(ch[1], floorY(d) + ch[3] * 0.5, ch[2]), ch[3], i * 1.9, 10570 + i * 3)
	end
	-- лунные камешки и кратер
	local nrk = many(7, 3)
	for i = 1, nrk do
		local a = (i / nrk) * math.pi * 2 + rng:NextNumber(-0.3, 0.3) + 1.1
		local d = rng:NextNumber(7.4, 8.6)
		local s = rng:NextNumber(0.7, 1.3)
		part(m, BALL, V3(s * 1.5, s * 0.9, s * 1.2), CFrame.new(math.cos(a) * d, floorY(d) + s * 0.2, math.sin(a) * d) * CFrame.Angles(0, a, 0),
			ROCK[(i % 3) + 1], SLATE)
	end
	Kit.crater(m, V3(-4.2, floorY(7.4) + 0.05, -6.0), 1.2, Kit.DUST_L, INK_D, 10590)
	-- искры из горла в воздухе над ростком
	speck(m, V3(0, 17, 0), 5, 5, many(20, 6), 0.3, { GLOW, Kit.STAR, TURQ_L }, 10595, NEON)
end

-- Семечко — МЕТЕОРИТ В ТРЕЩИНАХ: камень в пыли, только что упавший
-- (валик пыли и лучи выброса вокруг), по коже регмаглипты и трещины
-- с бирюзовым светом, макушка лопнула, и из неё на коротком стебле
-- вышел закрытый бирюзовый бутон с парой листочков и светящимся кончиком.
-- Насыпь крошечная (rx 3.2): нужна только за отметку GroundY.
function M.seed(m)
	local RX = 3.2
	local G = RX * 0.57 - RX * Common.PAD
	mound(m, RX, Kit.DUST, Kit.INK_L, SLATE)
	local rng = Random.new(10600)
	part(m, BALL, V3(7.6, 0.9, 7.0), CFrame.new(0, G + 0.05, 0), C(62, 62, 70), SLATE)
	ring(m, V3(0, G + 0.35, 0), 3.3, many(8, 4), 0.9, { Kit.DUST_L, ROCK[1], Kit.DUST }, 10601, SLATE, 0.3, 0.6)
	for i = 1, many(6, 3) do
		local a = (i / 6) * math.pi * 2 + 0.2
		local c = V3(math.cos(a) * 3.0, G + 0.1, math.sin(a) * 3.0)
		part(m, BALL, V3(0.5, 0.2, 1.8), CFrame.lookAt(c, c + V3(math.cos(a), 0, math.sin(a))), Kit.DUST_L, SLATE)
	end

	-- камень
	local RXk, RYk, RZk = 2.9, 2.5, 2.7
	local cf = CFrame.new(0.1, G + 1.9, 0) * CFrame.Angles(math.rad(-8), 0.5, math.rad(10))
	kernel(m, cf, RXk, RYk, RZk, IRON, IRON_D, IRON_L, SLATE)
	for _ = 1, many(7, 4) do
		local p, nrm = onSkin(cf, RXk, RYk, RZk, rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.4, 0.8))
		dimple(m, p, nrm, rng:NextNumber(0.7, 1.2))
	end
	local nf = many(5, 3)
	for i = 1, nf do
		fissure(m, cf, RXk, RYk, RZk, (i / nf) * math.pi * 2 + 0.3, 0.88, -0.35, 4, 0.22, 10610 + i)
	end
	-- лопнувшая макушка: три обломка, свет в щели
	local top = cf:PointToWorldSpace(V3(0, RYk * 0.86, 0))
	local up = cf:VectorToWorldSpace(V3(0, 1, 0))
	for i = 1, 3 do
		local a = (i / 3) * math.pi * 2 + 0.6
		local out = cf:VectorToWorldSpace(V3(math.cos(a), 0, math.sin(a)))
		local at = top + out * 1.1
		local dir = (out * 0.6 + up * 0.8).Unit
		part(m, BALL, V3(1.3, 2.0, 0.6), CFrame.lookAt(at, at + dir) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, 0.7, 0), IRON_L, SLATE)
	end
	local g = part(m, BALL, V3(2.0, 1.4, 2.0), CFrame.new(top + up * 0.3), GLOW, NEON)
	g.Transparency = 0.3
	-- стебель и бутон
	local sb = top + up * 0.2
	local stem = { sb, sb + V3(0.3, 2.0, -0.3), sb + V3(0.3, 4.0, -0.9) }
	tube(m, stem, 0.9, 0.55, STEM, STEM_L, SP)
	local bt = stem[3]
	for i = 1, 3 do
		local a = (i / 3) * math.pi * 2
		part(m, BALL, V3(1.5, 4.2, 1.3), CFrame.new(bt + V3(math.cos(a) * 0.4, 1.7, math.sin(a) * 0.4)) * CFrame.Angles(math.sin(a) * 0.2, 0, -math.cos(a) * 0.2), (i == 2) and TURQ_L or TURQ, GRASS)
	end
	part(m, BALL, V3(0.8, 0.8, 0.8), CFrame.new(bt + V3(0, 4.1, 0)), GLOW, NEON)
	local bh = part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(bt + V3(0, 4.1, 0)), GLOW, SP)
	bh.Transparency = 0.72
	-- пара листочков у основания бутона
	for i = 1, 2 do
		local yaw = (i == 1) and 2.4 or -0.6
		leaf(m, stem[2], yaw, 3.6, 1.2, 1.4, 1.5, 0.2, false, (i == 1) and TURQ or TURQ_L)
	end
	speck(m, V3(0, G + 8, 0), 3, 3, many(6, 3), 0.26, { GLOW, Kit.STAR }, 10620, NEON)
end

return M
