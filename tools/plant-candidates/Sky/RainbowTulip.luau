--!nonstrict
-- НЕБЕСНЫЕ ОСТРОВА · слот 4 · B · Rainbow Tulip · Uncommon
-- Замысел (docs/sky-cosmos.md): тюльпаны, каждый лепесток свой цвет
-- радуги.
--
-- Куртина из семи тюльпанов, двух бутонов и одного распахнутого цветка
-- в розетке сизых ремневидных листьев. Чаша — СЕМЬ лепестков по кругу,
-- красный → фиолетовый, каждый из трёх звеньев по дуге (крутое
-- основание, раструб, острый носик), внутри золотые тычинки неоном
-- и тёплый огонёк — чаша светится изнутри, как фонарик (свечение
-- материалом — биом 9). Бутоны сомкнуты и полосаты, как мяч;
-- распахнутый цветок лежит тарелкой к зрителю — радужный диск целиком.
-- Над куртиной РАДУГА: семь неоновых лент дугой между двумя парящими
-- облачками (парящее у неба — облачка; радуга без облаков висела бы
-- ниоткуда). В воздухе кружат сорванные лепестки семи цветов, на земле
-- опавшие, роса на листьях, облачка и камни у подножия.
--
-- Голова строится в ОДНОЙ раме `face` (+Y — ось чаши), наклонённой
-- по направлению своего стебля: рыскание снаружи, наклон внутри —
-- с любой стороны ближний тюльпан смотрит на зрителя (то же правило,
-- что у ромашек луга и Sky Daisy).
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, limb = Common.part, Common.tube, Common.limb
local mound, ring, speck, many = Common.mound, Common.ring, Common.speck, Common.many
local arc = Common.arc
local C = Common.C
local BALL = Common.BALL
local GRASS, PEBBLE, NEON, FABRIC = Common.GRASS, Common.PEBBLE, Common.NEON, Common.FABRIC
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local dewDrop, cloudPuff, domeY = Kit.dewDrop, Kit.cloudPuff, Kit.domeY

local UP = V3(0, 1, 0)
local WHITE = C(255, 255, 255)
-- семь красок радуги, по кругу чаши
local RAINBOW = {
	C(255, 84, 92), C(255, 152, 60), C(255, 222, 74), C(112, 222, 112),
	C(88, 172, 255), C(112, 96, 232), C(206, 112, 255),
}
local STEM, STEM_D = C(122, 182, 124), C(96, 154, 104)
local LEAF, LEAF_L = C(138, 192, 152), C(166, 214, 174)
local ANTHER, PISTIL, GLOW = C(255, 214, 90), C(236, 232, 190), C(255, 236, 190)
local SOIL, SOIL_D = C(160, 222, 132), C(128, 196, 108)
local MOSS, STONE, STONE_L = C(150, 214, 150), Kit.STONE, C(214, 210, 208)

local M = {}

-- ЧАША в раме `face` (+Y — ось). `s` — масштаб (чаша ~3.8·s в высоту),
-- `open` — раскрытие: 0 бутон, 1 обычная чаша, 2 распахнутая тарелкой.
-- Лепесток — два длинных звена и носик в раме pf (X — радиально
-- наружу, Y — ось, Z — касательная): звено лежит вдоль X, повёрнутое
-- вокруг Z на угол подъёма, нормаль пластины — его Y (внутрь-вверх),
-- ширина по Z. Первая сборка клала три коротких звена шириной с длину —
-- чаша читалась гроздью цветных шариков, не тюльпаном; лепесток
-- тюльпана вдвое длиннее своей ширины.
local function cup(m, face, s, open, phase)
	local e1, e2, e3
	if open <= 0 then
		e1, e2, e3 = 86, 80, 68
	elseif open >= 2 then
		e1, e2, e3 = 42, 16, 2
	else
		-- носики сходятся, а не растопырены: при 34° чаша читалась
		-- раструбом, тюльпан — яйцо с острыми кончиками
		e1, e2, e3 = 76, 62, 52
	end
	local segs = {
		{ math.rad(e1), 2.5 * s, 1.35 * s, 0.24 },
		{ math.rad(e2), 1.6 * s, 1.55 * s, 0.22 },
		{ math.rad(e3), 0.8 * s, 0.7 * s, 0.2 },
	}
	local n = many(7, 5)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2 + (phase or 0)
		local col = RAINBOW[(k % 7) + 1]
		local pf = face * CFrame.Angles(0, -a, 0)
		local x, y = 0.75 * s, -0.1 * s
		for i, seg in ipairs(segs) do
			local e, l, w, th = seg[1], seg[2], seg[3], seg[4]
			local cx, cy = x + math.cos(e) * l * 0.5, y + math.sin(e) * l * 0.5
			local tone = col
			if i == 1 then
				tone = col:Lerp(C(40, 20, 40), 0.1)
			elseif i == 3 then
				tone = col:Lerp(WHITE, 0.1)
			end
			-- звенья перекрываются на треть: при 1.16 стыки читались
			-- бусами одного цвета, а не одним лепестком
			part(m, BALL, V3(l * 1.34, th, w), pf * CFrame.new(cx, cy, 0) * CFrame.Angles(0, 0, e), tone, FABRIC)
			x, y = x + math.cos(e) * l, y + math.sin(e) * l
		end
	end
	-- ложе и огонёк внутри: тёплый эллипсоид неоном, полупрозрачный —
	-- чаша светится изнутри, у бутона огонёк меньше и глубже
	part(m, BALL, V3(1.7 * s, 0.7 * s, 1.7 * s), face * CFrame.new(0, -0.2 * s, 0), STEM_D, GRASS)
	local glow = part(m, BALL, V3(1.7 * s, 1.6 * s, 1.7 * s), face * CFrame.new(0, (open <= 0 and 0.7 or 1.3) * s, 0), GLOW, NEON)
	glow.Transparency = 0.4
	-- тычинки: шесть вокруг пестика, золотые пыльники неоном
	if open > 0 then
		local ns = many(6, 4)
		for k = 0, ns - 1 do
			local a = (k / ns) * math.pi * 2 + 0.4
			local foot = (face * CFrame.new(math.cos(a) * 0.3 * s, 0.1 * s, math.sin(a) * 0.3 * s)).Position
			local head = (face * CFrame.new(math.cos(a) * 0.7 * s, 2.1 * s, math.sin(a) * 0.7 * s)).Position
			limb(m, foot, head, 0.14, PISTIL, SP)
			part(m, BALL, V3(0.28 * s, 0.55 * s, 0.28 * s), CFrame.new(head) * CFrame.Angles(0, 0, 0.2), ANTHER, NEON)
		end
		limb(m, face.Position, (face * CFrame.new(0, 2.2 * s, 0)).Position, 0.22 * s, PISTIL, SP)
		part(m, BALL, V3(0.6 * s, 0.36 * s, 0.6 * s), face * CFrame.new(0, 2.3 * s, 0), GLOW, NEON)
	end
end

-- ЛИСТ: сизый ремень по дуге из розетки — цепочка плоских пластин
-- по точкам `arc`, каждая сложена желобом из двух половин; к кончику
-- уже. `Common.blade` тут не годится: его ламина 1.1 толщиной, и ремень
-- в 2.5 шириной читался сосиской.
local function strap(m, base, yaw, len, wid, rise, droop, bend)
	local pts = arc(base, yaw, len, rise, droop, 5, bend)
	local n = #pts
	local step = (pts[2] - pts[1]).Magnitude
	for i = 2, n do
		local t = (i - 1) / (n - 1)
		local w = wid * math.sin(t * math.pi * 0.9 + 0.2) ^ 0.5
		local at = pts[i]
		local ahead = (i < n) and pts[i + 1] or (at + (at - pts[i - 1]))
		local cf = CFrame.lookAt(at:Lerp(pts[i - 1], 0.5), ahead)
		for sd = -1, 1, 2 do
			part(m, BALL, V3(w * 0.56, 0.26, step * 1.25),
				cf * CFrame.new(sd * w * 0.24, 0, 0) * CFrame.Angles(0, 0, math.rad(sd * 28)),
				(i % 2 == 0) and LEAF or LEAF_L, GRASS)
		end
	end
	return pts
end

-- ОДИН ЛЕПЕСТОК в воздухе или на земле: пластина с носиком.
local function loosePetal(m, at, dir, col, s)
	local d = dir.Unit
	part(m, BALL, V3(1.3 * s, 0.26, 2.2 * s), CFrame.lookAt(at, at + d) * CFrame.Angles(0, 0, 0.5), col, FABRIC)
	part(m, BALL, V3(0.6 * s, 0.24, 0.9 * s), CFrame.lookAt(at + d * (1.3 * s), at + d * (2 * s)) * CFrame.Angles(0, 0, 0.5), col:Lerp(WHITE, 0.2), FABRIC)
end

function M.plant(m)
	local RX = 9.5
	-- земля сада ляжет на GroundY = 0.52·RX; всё, что ниже, тонет в грядке
	local G = RX * 0.52
	mound(m, RX, SOIL, SOIL_D, GRASS)
	ring(m, V3(0, domeY(RX, 5.2) - 0.4, 0), 5.2, 9, 1.4, { STONE, STONE_L, MOSS }, 4201, PEBBLE, 0.3, 0.55)
	ring(m, V3(0, domeY(RX, 7.6) - 0.5, 0), 7.6, 10, 1.2, { MOSS, SOIL_D, STONE_L }, 4202, GRASS, 0.3, 0.5)
	cloudPuff(m, V3(6.8, G + 0.8, 3.2), 1.5, Kit.CLOUD, 4211)
	cloudPuff(m, V3(-6.4, G + 0.7, -3.6), 1.3, Kit.CLOUD, 4212)
	local rng = Random.new(4205)

	-- розетка ремневидных листьев: снаружи длинные с изнанкой, внутри
	-- короче и круче
	local nl = many(12, 6)
	for k = 0, nl - 1 do
		local yaw = (k / nl) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local outer = k % 2 == 0
		local dir = V3(math.cos(yaw), 0, math.sin(yaw))
		local base = dir * (outer and 1.6 or 1.0) + V3(0, G + 0.3, 0)
		strap(m, base, yaw, outer and rng:NextNumber(9, 10.5) or rng:NextNumber(6.5, 8),
			outer and 2.8 or 2.3, outer and 3.6 or 4.6, outer and 3.4 or 1.4, rng:NextNumber(-0.5, 0.5))
	end

	-- ГОЛОВЫ: { рыскание, вынос, высота, масштаб, наклон, раскрытие }.
	-- Зритель на +Z (рыскание π/2). Самый высокий — сзади, ближние
	-- наклонены к зрителю сильнее: видно и чашу снаружи, и огонёк внутри
	-- Между центрами чаш не меньше 7: при выносе 4–5 семь голов
	-- слипались в пёструю массу
	local heads = {
		{ 1.57, 6.0, 13.0, 1.15, 36, 1 },
		{ 4.71, 4.6, 19.0, 1.25, 20, 1 },
		{ 0.35, 6.8, 15.5, 1.1, 30, 1 },
		{ 2.8, 6.8, 16.5, 1.05, 30, 1 },
		{ 1.1, 1.2, 19.5, 1.2, 12, 1 },
		{ 3.9, 6.0, 17.0, 1.0, 26, 1 },
		{ 5.55, 6.2, 14.5, 1.0, 28, 1 },
		{ 0.95, 8.6, 9.5, 1.0, 46, 2 },
		{ 2.2, 8.4, 11.0, 0.85, 20, 0 },
		{ 5.1, 8.2, 12.0, 0.8, 20, 0 },
	}
	for hi = 1, many(#heads, 5) do
		local h = heads[hi]
		local yaw, reach, lift, s, tilt, open = h[1], h[2], h[3], h[4], h[5], h[6]
		local dir = V3(math.cos(yaw), 0, math.sin(yaw))
		local side = V3(-dir.Z, 0, dir.X)
		local top = dir * reach + V3(0, lift, 0)
		local face = CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(math.rad(tilt), 0, 0)
		local nrm = face.UpVector
		local wob = side * rng:NextNumber(-1.2, 1.2)
		-- стебель: от подножия дугой к ложу чаши, входит по её оси
		local pts = {
			dir * 1.0 + V3(0, G - 0.6, 0),
			dir * (reach * 0.4) + V3(0, lift * 0.42, 0) + wob,
			top - nrm * 3.6,
			top - nrm * 0.9,
		}
		tube(m, pts, 0.62, 0.42, STEM, STEM_D, GRASS)
		cup(m, face, s, open, hi * 0.9)
		-- капля у ложа снаружи, на каждой второй
		if hi % 2 == 0 then
			dewDrop(m, top - nrm * 1.2 + side * (1.1 * s), 0.32)
		end
	end

	-- РАДУГА: семь лент дугой между двумя парящими облачками, лицом
	-- к зрителю (плоскость XY), поверх куртины
	local cA, cB = V3(-11.0, 14.5, -7.5), V3(10.5, 14.0, -8.0)
	cloudPuff(m, cA, 2.2, Kit.CLOUD, 4221)
	cloudPuff(m, cB, 2.0, Kit.CLOUD, 4222)
	local ctr = (cA + cB) * 0.5
	local span = (cB - cA)
	local half = span.Magnitude * 0.5
	local ax = span.Unit
	local npts = many(14, 8)
	local before = #m:GetChildren()
	for b = 1, #RAINBOW do
		local rr = half - 0.5 - (b - 1) * 0.42
		local pts = {}
		for k = 0, npts do
			local t = k / npts
			local a = math.pi * (1 - t)
			pts[k + 1] = ctr + ax * (math.cos(a) * rr) + UP * (math.sin(a) * rr * 0.72 + 0.4)
		end
		tube(m, pts, 0.34, 0.34, RAINBOW[b], RAINBOW[b], NEON)
	end
	-- ленты полупрозрачные: сплошной неон на фоне неба выбеливается
	-- (правило столба тени); tube своих деталей не отдаёт — берутся
	-- дети, добавленные после отметки
	local kids = m:GetChildren()
	for i = before + 1, #kids do
		if kids[i]:IsA("BasePart") then
			kids[i].Transparency = 0.22
		end
	end

	-- сорванные лепестки кружат под радугой, семь цветов
	local nlp = many(9, 4)
	for i = 1, nlp do
		local a = (i / nlp) * math.pi * 2 + 0.4
		local r = rng:NextNumber(6.5, 10.5)
		local at = V3(math.cos(a) * r, rng:NextNumber(9, 17), math.sin(a) * r * 0.8)
		local d = V3(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-1, 1)).Unit
		loosePetal(m, at, d, RAINBOW[(i % 7) + 1], 0.9)
	end
	-- опавшие на земле
	for i = 1, many(5, 3) do
		local a = i * 1.9 + 0.7
		local r = 5.4 + (i % 2) * 1.6
		local at = V3(math.cos(a) * r, domeY(RX, r) - 0.35, math.sin(a) * r)
		loosePetal(m, at, V3(math.cos(a + 1), 0.05, math.sin(a + 1)), RAINBOW[(i * 3) % 7 + 1], 0.8)
	end
	-- роса на листьях и пыльца
	for i = 1, many(4, 2) do
		local a = i * 1.5 + 0.2
		dewDrop(m, V3(math.cos(a) * 5.6, G + 2.6 + (i % 2) * 0.6, math.sin(a) * 5.6), 0.34)
	end
	speck(m, V3(0, 15, 0), 8, 5, 12, 0.4, { ANTHER, Kit.CREAM, C(206, 112, 255) }, 4230, NEON)
end

-- СЕМЕЧКО — луковица тюльпана в бурой бумажной кожуре, кожура лопнула
-- и отвернулась лоскутами, из макушки лезет остроконечный росток
-- в семь радужных полос с огоньком на носике; корешки от донца по
-- земле, капля росы. Стоит 16 студов.
function M.seed(m)
	local TUNIC, TUNIC_D, TUNIC_L = C(178, 122, 74), C(140, 92, 54), C(214, 166, 112)
	local FLESH, FLESH_L = C(246, 240, 214), C(255, 252, 236)
	local SHOOT, SHOOT_L = C(150, 210, 140), C(196, 236, 180)
	-- луковица: слегка приплюснутая, носом вверх; донце диском
	local cf = CFrame.new(0, 3.4, 0) * CFrame.Angles(0, 0.3, 0.06)
	Common.kernel(m, cf, 3.5, 3.4, 3.3, FLESH, FLESH:Lerp(TUNIC_L, 0.35), FLESH_L, FABRIC)
	part(m, BALL, V3(4.6, 0.8, 4.4), cf * CFrame.new(0, -3.1, 0), TUNIC_D, FABRIC)
	-- кожура: тунка обхватывает низ и бока, вверху лопнула — пять
	-- лоскутов, отогнутых наружу, между ними видна белая мякоть
	part(m, BALL, V3(7.3, 5.2, 6.9), cf * CFrame.new(0, -1.1, 0), TUNIC, FABRIC)
	local nf = many(5, 4)
	for k = 0, nf - 1 do
		local a = (k / nf) * math.pi * 2 + 0.5
		local foot = (cf * CFrame.new(math.cos(a) * 3.3, 0.8, math.sin(a) * 3.1)).Position
		local out = (cf * CFrame.new(math.cos(a) * 4.9, 3.6, math.sin(a) * 4.6)).Position
		local mid = foot:Lerp(out, 0.5)
		part(m, BALL, V3(2.6, 0.32, 3.6), CFrame.lookAt(mid, out) * CFrame.Angles(0, 0, 0.15), (k % 2 == 0) and TUNIC or TUNIC_L, FABRIC)
		part(m, BALL, V3(1.4, 0.3, 1.6), CFrame.lookAt(out - (out - foot).Unit * 0.6, out + (out - foot).Unit * 0.3), TUNIC_L, FABRIC)
	end
	-- прожилки-волокна на кожуре
	Common.freckle(m, cf * CFrame.new(0, -1.1, 0), 3.65, 2.6, 3.45, 10, 1.1, { TUNIC_D, TUNIC_L }, 4241, FABRIC, { -0.6, 0.3 })
	-- корешки от донца по земле
	for k = 1, many(6, 3) do
		local a = k * 1.05 + 0.2
		local from = (cf * CFrame.new(math.cos(a) * 1.6, -3.2, math.sin(a) * 1.5)).Position
		tube(m, { from, from + V3(math.cos(a) * 1.4, -0.15, math.sin(a) * 1.4), from + V3(math.cos(a) * 2.8 + math.sin(a) * 0.5, -0.2, math.sin(a) * 2.8) }, 0.3, 0.12, FLESH, FLESH_L, FABRIC)
	end

	-- РОСТОК: конус (tube с сужением) с острым носиком, наклонён
	-- к зрителю, по нему семь радужных рёбер снизу доверху и огонёк.
	-- Рёбра идут по радиусу самого конуса плюс десятая: у первой сборки
	-- росток был эллипсоидом, толстым посередине, и рёбра, посчитанные
	-- от основания, тонули в нём выше первой трети
	local sb = (cf * CFrame.new(0, 2.4, 0)).Position
	local d = V3(0.12, 0.93, 0.34).Unit
	local L = 9.4
	local function rad(t)
		return 1.5 * (1 - t) ^ 0.85 + 0.12
	end
	local spine = {}
	for j = 0, 5 do
		spine[j + 1] = sb + d * (j / 5 * L * 0.94)
	end
	tube(m, spine, rad(0) * 2, rad(0.9) * 2, SHOOT, SHOOT_L, FABRIC)
	part(m, BALL, V3(0.9, 0.9, 2.2), CFrame.lookAt(sb + d * (L * 0.9), sb + d * (L * 1.02)), SHOOT_L, FABRIC)
	local scf = CFrame.lookAt(sb, sb + d)
	local sd = scf.RightVector
	local su = scf.UpVector
	for k = 0, 6 do
		local a = (k / 7) * math.pi * 2 + 1.2
		local pts = {}
		for j = 0, 5 do
			local t = j / 5
			local rr = rad(t * 0.92) + 0.14
			pts[j + 1] = sb + d * (t * L * 0.9) + (sd * math.cos(a) + su * math.sin(a)) * rr
		end
		tube(m, pts, 0.34, 0.16, RAINBOW[k + 1], RAINBOW[k + 1], NEON)
	end
	local tip = part(m, BALL, V3(0.8, 0.8, 0.8), CFrame.new(sb + d * (L * 1.0)), GLOW, NEON)
	tip.Transparency = 0.1
	-- второй, младший росток сбоку, и капля
	local d2 = V3(-0.5, 0.8, 0.1).Unit
	local s2 = (cf * CFrame.new(-1.2, 2.2, -0.4)).Position
	part(m, BALL, V3(1.4, 1.4, 4.2), CFrame.lookAt(s2 + d2 * 2.1, s2 + d2 * 4.2), SHOOT, FABRIC)
	part(m, BALL, V3(0.8, 0.8, 2.4), CFrame.lookAt(s2 + d2 * 2.8, s2 + d2 * 4.6), SHOOT_L, FABRIC)
	dewDrop(m, (cf * CFrame.new(2.4, 1.2, 2.2)).Position, 0.5)
end

return M
