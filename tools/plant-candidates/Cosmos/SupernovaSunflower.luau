--!nonstrict
-- КОСМОС · слот 7 · B · Supernova Sunflower · Epic
-- Замысел (docs/sky-cosmos.md): подсолнух, диск — сверхновая,
-- кольцо-ударная волна.
--
-- Что построено (сентябрь 2026). Толстый сине-фиолетовый стебель
-- с узлами, шесть сердцевидных листьев вперемежку (Common.arc + blade,
-- по хребту и двум боковым жилкам светящиеся бирюзовые жилы), шея
-- гнётся к зрителю, и ГОЛОВА целиком в ОДНОЙ раме `F`: локальный +Y —
-- нормаль, поднята на 26° над горизонтом и смотрит на +Z (стенд смотрят
-- со стороны большего Z, как у SatelliteFlower; в саду растение стоит
-- без поворота, калитка сбоку по X — стороны равноправны). Диск —
-- СВЕРХНОВАЯ: тёмное цветоложе, белое неоновое ядро в бирюзовом ореоле,
-- по диску спираль Ферма (угол i·137.5°, радиус ∝ √i) из двухсот
-- искр — раскалённо-белые в центре, бирюзовые в середине, маджентовые
-- и лиловые к краю, — и два тонких неоновых кольца по диску. Лепестки
-- в три ряда: передний лиловый с бирюзовой светящейся полосой по
-- середине, второй маджентовый с белой полосой, задний тёмный
-- (обвёртка) — острие каждого вторым, меньшим эллипсоидом. Вокруг
-- головы в её же плоскости — УДАРНАЯ ВОЛНА: два неоновых обруча
-- (бирюзовый и, дальше и бледнее, маджентовый), между лепестками
-- и обручами — выброшенное вещество: сотня радиальных штрихов-искр
-- и восемь коротких лучей-шипов. На боковых ветках два БУТОНА-
-- предсверхновые: тёмный шар в маджентовых трещинах света с искрой
-- на макушке и чашечкой из чешуй. Ламп нет — Epic; всё свечение —
-- материалом. Насыпь Common.mound 9.5, кратеры, парящие осколки.
--
-- Семечко — ЗВЁЗДНОЕ ЗЕРНО: полосатое, как настоящее семя подсолнуха
-- (чёрное с белыми меридианами), стоит на острие в пыли, чуть наклонено
-- к зрителю; макушка треснула — из щели бирюзовые трещины и белое ядро
-- в ореоле, вверх летят искры; вокруг талии два обруча первой ударной
-- волны.
--
-- Правила: голова одной рамой; лепестки, диск, кольца и обручи — в её
-- локальной XZ, сдвиги по Y; Ball только равносторонний, эллипсоид —
-- Block+Sphere через Common.part; счётчики через Common.many с полом
-- (лепестков в ряду не меньше восьми, искр диска не меньше семидесяти —
-- на грядке при 0.4 диск остаётся спиралью); ScaleTo не зовётся.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, mound, ring, speck, rib, many, kernel, seam =
	Common.part, Common.tube, Common.mound, Common.ring, Common.speck, Common.rib, Common.many, Common.kernel, Common.seam
local C = Common.C
local BALL = Common.BALL
local NEON, SLATE = Common.NEON, Common.SLATE
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local rad = math.rad
local M = {}

local STEM, STEM_L, STEM_D = C(52, 58, 128), C(78, 86, 170), C(36, 40, 90)
local LEAF, LEAF_L = C(60, 48, 138), C(92, 78, 186)
local PET, PET_2, PET_D = C(190, 110, 245), C(236, 96, 214), C(96, 56, 180)
local RECEPT, SEPAL = C(22, 20, 44), C(48, 40, 104)
local HUSK, HUSK_D, STRIPE = C(20, 20, 38), C(12, 12, 24), C(236, 236, 248)

-- ОБРУЧ в плоскости XZ рамы cf: n звеньев неоновой трубки, прозрачность
-- alpha — обруч должен сквозить линией света, а не трубой.
local function hoop(m, cf, r, w, n, color, alpha)
	local pts = {}
	local k = many(n, 12)
	for i = 0, k do
		local a = (i / k) * math.pi * 2
		pts[i + 1] = (cf * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)).Position
	end
	local before = #m:GetChildren()
	tube(m, pts, w, w, color, color, NEON)
	local kids = m:GetChildren()
	for i = before + 1, #kids do
		kids[i].Transparency = alpha or 0.3
	end
end

-- ЛИСТ: черешок от стебля наружу-вверх, пластина СЕРДЦЕМ из двух
-- плоских половин — прикорневая поднимается на 12° с двумя лопастями
-- по бокам, концевая никнет на 22° и кончается острием; по хребту
-- светящаяся жила, от неё пять пар боковых. Первый заход брал
-- Common.blade (два ряда долек желобом): на тёмной пластине в семь
-- студов дольки толщиной 1.1 читались гроздью синих комьев, а не
-- листом — цельная плоская пластина с жилками читается с тридцати.
local function leaf(m, from, yaw, len, wid, seed)
	local rng = Random.new(seed)
	local up = V3(0, 1, 0)
	local dir = V3(math.cos(yaw), 0, math.sin(yaw))
	local base = from + dir * 1.6 + up * 0.8
	tube(m, { from, from + dir * 0.9 + up * 0.5, base }, 0.5, 0.34, STEM_L, STEM, SP)
	local a1, a2 = rad(12 + rng:NextNumber(-4, 4)), rad(-22 + rng:NextNumber(-6, 6))
	local d1 = (dir * math.cos(a1) + up * math.sin(a1)).Unit
	local c1 = base + d1 * (len * 0.28)
	local cf1 = CFrame.lookAt(c1, c1 + d1)
	part(m, BALL, V3(wid, 0.36, len * 0.6), cf1, LEAF, SP)
	for s = -1, 1, 2 do
		part(m, BALL, V3(wid * 0.6, 0.34, len * 0.42), cf1 * CFrame.new(s * wid * 0.24, 0.02, len * 0.12), LEAF_L, SP)
	end
	local mid = base + d1 * (len * 0.52)
	local d2 = (dir * math.cos(a2) + up * math.sin(a2)).Unit
	local c2 = mid + d2 * (len * 0.26)
	local cf2 = CFrame.lookAt(c2, c2 + d2)
	part(m, BALL, V3(wid * 0.82, 0.34, len * 0.58), cf2, LEAF, SP)
	part(m, BALL, V3(wid * 0.36, 0.3, len * 0.32), cf2 * CFrame.new(0, 0, -len * 0.3), LEAF_L, SP)
	local tip = mid + d2 * (len * 0.5)
	-- жилы: хребет двумя звеньями по верхней грани и боковые ёлочкой
	for _, seg in ipairs({ { base, mid }, { mid, tip } }) do
		local v = rib(m, seg[1] + up * 0.2, seg[2] + up * 0.2, 0.18, Kit.CYAN, NEON)
		if v then
			v.Transparency = 0.3
		end
	end
	local side = V3(-dir.Z, 0, dir.X)
	local nv = many(5, 3)
	for i = 1, nv do
		local t = 0.12 + (i - 1) / nv * 0.7
		local on = (t < 0.52) and (base + d1 * (len * t)) or (mid + d2 * (len * (t - 0.52)))
		local dd = (t < 0.52) and d1 or d2
		local reach = wid * 0.42 * math.sin(math.min(1, t / 0.6) * math.pi * 0.5) * (1 - t * 0.5)
		for s = -1, 1, 2 do
			local w = rib(m, on + up * 0.2, on + up * 0.15 + side * (s * reach) + dd * (len * 0.14), 0.12, Kit.CYAN, NEON)
			if w then
				w.Transparency = 0.45
			end
		end
	end
end

-- БУТОН-ПРЕДСВЕРХНОВАЯ на боковой ветке: тёмный шар в маджентовых
-- трещинах света, искра на макушке, чашечка из чешуй в раме ветки.
local function bud(m, from, dir, r, seed)
	local rng = Random.new(seed)
	local at = from + dir * (r + 1.4)
	tube(m, { from, from + dir * 0.7 + V3(0, 0.2, 0), at - dir * (r * 0.7) }, 0.56, 0.38, STEM, STEM_L, SP)
	part(m, BALL, V3(r * 2, r * 2, r * 2), CFrame.new(at), RECEPT, SLATE)
	for _ = 1, many(4, 3) do
		local n0 = V3(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 1), rng:NextNumber(-0.2, 1)).Unit
		local n1 = (n0 + V3(rng:NextNumber(-0.7, 0.7), rng:NextNumber(-0.7, 0.7), rng:NextNumber(-0.7, 0.7))).Unit
		local v = rib(m, at + n0 * r, at + n1 * r, 0.2, Kit.MAGENTA, NEON)
		if v then
			v.Transparency = 0.15
		end
	end
	part(m, BALL, V3(r * 0.5, r * 0.5, r * 0.5), CFrame.new(at + dir * (r * 0.92)), Kit.STAR_W, NEON)
	local bf = CFrame.lookAt(at, at + dir) * CFrame.Angles(rad(-90), 0, 0)
	local ns = many(8, 5)
	for i = 1, ns do
		local a = (i / ns) * math.pi * 2
		part(m, BALL, V3(0.55, 0.24, r * 1.5),
			bf * CFrame.Angles(0, -a, 0) * CFrame.new(0, -r * 0.45, -r * 0.55) * CFrame.Angles(rad(-42), 0, 0) * CFrame.new(0, 0, -r * 0.6),
			(i % 2 == 0) and SEPAL or STEM_D, SP)
	end
end

function M.plant(m)
	local RX = 9.5
	local GROUND = RX * (0.57 - Common.PAD)
	local rng = Random.new(7501)

	----------------------------------------------------------------
	-- Земля: пыль, галька, кратер, парящие осколки
	----------------------------------------------------------------
	mound(m, RX, Kit.DUST, Kit.INK_L, SLATE)
	ring(m, V3(0, GROUND, 0), 7.2, 13, 1.2, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 7502, SLATE, 0.4, 0.6)
	Kit.crater(m, V3(-5.4, GROUND, 2.6), 1.3, Kit.DUST_L, Kit.INK, 7503)
	Kit.crater(m, V3(5.0, GROUND, -3.4), 0.9, Kit.DUST_L, Kit.INK, 7504)
	for i = 1, many(2, 2) do
		local a = i * 2.6 + 0.9
		Kit.shard(m, V3(math.cos(a) * 8.0, GROUND + 3.0 + i * 1.8, math.sin(a) * 7.6), 2.6 + i * 0.4, 0.8,
			Kit.OBSIDIAN, (i % 2 == 0) and Kit.MAGENTA or Kit.CYAN, nil, 7505 + i)
	end

	----------------------------------------------------------------
	-- Голова: рама лицом к зрителю (+Z), нормаль на 26° над горизонтом
	----------------------------------------------------------------
	-- голова выше, чем просит пропорция подсолнуха: с крыльца её нижний
	-- край должен быть выше листьев, иначе диск в двадцать студов
	-- закрывает и стебель, и листву
	local HEAD = V3(0, GROUND + 18.0, 2.6)
	local F = CFrame.new(HEAD) * CFrame.Angles(rad(64), 0, 0)
	local normal = F.UpVector
	local neck = HEAD - normal * 1.6

	----------------------------------------------------------------
	-- Стебель: узлы, шея к голове, листья, бутоны
	----------------------------------------------------------------
	local stem = {
		V3(0, GROUND - 0.6, 0), V3(0.2, GROUND + 4.5, -0.3), V3(0.35, GROUND + 9.0, -0.35),
		V3(0.25, GROUND + 13.2, -0.2), neck - normal * 2.0 + V3(0, -0.4, 0), neck,
	}
	tube(m, stem, 2.2, 1.1, STEM, STEM_L, SP)
	-- узлы: воротники по стеблю
	local nodes = { 0.2, 0.36, 0.52, 0.66 }
	for i = 1, many(#nodes, 3) do
		local t = nodes[i]
		local p = stem[1]:Lerp(stem[4], t)
		local d = 2.2 - 1.0 * t
		part(m, BALL, V3(d * 1.25, 0.7, d * 1.25), CFrame.new(p), STEM_D, SP)
	end
	-- листья вперемежку по стеблю: снизу крупные, к шее мельче
	local leaves = {
		{ 0.12, 0.4, 8.6, 5.6 }, { 0.22, 2.7, 8.2, 5.4 }, { 0.33, 4.6, 7.6, 5.0 }, { 0.44, 1.5, 7.0, 4.6 },
		{ 0.55, 3.7, 6.2, 4.1 }, { 0.65, 5.6, 5.4, 3.6 }, { 0.74, 0.9, 4.6, 3.1 }, { 0.83, 3.1, 3.8, 2.6 },
	}
	for i = 1, many(#leaves, 5) do
		local l = leaves[i]
		local p = stem[1]:Lerp(stem[4], l[1]) + V3(math.cos(l[2]) * 0.6, 0, math.sin(l[2]) * 0.6)
		leaf(m, p, l[2] + rng:NextNumber(-0.15, 0.15), l[3], l[4], 7510 + i)
	end
	-- бутоны-предсверхновые на боковых ветках
	bud(m, stem[1]:Lerp(stem[4], 0.62) + V3(0.5, 0, 0), V3(0.8, 0.55, 0.3).Unit, 1.5, 7520)
	bud(m, stem[1]:Lerp(stem[4], 0.42) + V3(-0.5, 0, 0), V3(-0.85, 0.4, 0.35).Unit, 1.15, 7521)

	----------------------------------------------------------------
	-- Диск-сверхновая: цветоложе, ядро, спираль Ферма, кольца по диску
	----------------------------------------------------------------
	local RD = 4.2
	part(m, BALL, V3(RD * 2.1, 1.8, RD * 2.1), F, RECEPT, SLATE)
	part(m, BALL, V3(RD * 1.7, 2.6, RD * 1.7), F * CFrame.new(0, -0.9, 0), SEPAL, SP)
	part(m, BALL, V3(2.4, 2.4, 2.4), F * CFrame.new(0, 0.9, 0), Kit.STAR_W, NEON)
	local haloCore = part(m, BALL, V3(4.4, 4.4, 4.4), F * CFrame.new(0, 0.9, 0), Kit.CYAN, SP)
	haloCore.Transparency = 0.62
	local nsp = many(200, 70)
	for i = 1, nsp do
		local t = i / nsp
		local r = RD * 0.94 * math.sqrt(t)
		local th = i * 2.39996
		local s = 0.30 + 0.22 * (1 - t) + ((i % 5 == 0) and 0.12 or 0)
		local color, mat
		if t < 0.16 then
			color, mat = Kit.STAR, NEON
		elseif t < 0.5 then
			color, mat = Kit.CYAN, (i % 2 == 0) and NEON or SP
		else
			color, mat = (i % 2 == 0) and Kit.MAGENTA or Kit.VIOLET_L, (i % 4 == 0) and NEON or SP
		end
		part(m, BALL, V3(s, s, s), F * CFrame.new(math.cos(th) * r, 0.86 + 0.3 * (1 - t) * (1 - t), math.sin(th) * r), color, mat)
	end
	hoop(m, F * CFrame.new(0, 0.95, 0), RD * 0.56, 0.14, 24, Kit.MAGENTA, 0.35)
	hoop(m, F * CFrame.new(0, 0.9, 0), RD * 0.86, 0.16, 28, Kit.CYAN, 0.4)
	-- кайма трубчатых цветков по краю диска — как у настоящего подсолнуха,
	-- только это протуберанцы: неоновые язычки наружу
	local nc = many(26, 10)
	for i = 1, nc do
		local a = (i / nc) * math.pi * 2 + 0.1
		local fl = part(m, BALL, V3(0.5, 0.36, 1.3), F * CFrame.new(math.cos(a) * RD * 0.98, 0.8, math.sin(a) * RD * 0.98) * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(rad(-25), 0, 0),
			(i % 2 == 0) and Kit.MAGENTA or C(255, 170, 240), NEON)
		fl.Transparency = 0.2
	end

	----------------------------------------------------------------
	-- Лепестки: три ряда, каждый с острием и светящейся полосой
	----------------------------------------------------------------
	local function petalRow(np, len, wid, yoff, tilt, body, streak, phase)
		local n = many(np, 8)
		local r0 = RD * 0.84
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + phase
			local base = F * CFrame.Angles(0, -a, 0) * CFrame.new(0, yoff, -r0) * CFrame.Angles(rad(tilt), 0, 0)
			part(m, BALL, V3(wid, 0.34, len), base * CFrame.new(0, 0, -len * 0.5), body, SP)
			part(m, BALL, V3(wid * 0.52, 0.3, len * 0.42), base * CFrame.new(0, 0.02, -len * 0.9), body, SP)
			if streak then
				local st = part(m, BALL, V3(wid * 0.24, 0.42, len * 0.62), base * CFrame.new(0, 0.12, -len * 0.44), streak, NEON)
				st.Transparency = 0.25
			end
		end
	end
	petalRow(20, 5.0, 1.4, 0.3, 8, PET, Kit.CYAN, 0)
	petalRow(17, 4.5, 1.6, -0.2, -6, PET_2, Kit.STAR_W, 0.19)
	petalRow(14, 3.7, 1.8, -0.7, -20, PET_D, nil, 0.31)
	-- обвёртка: тёмные чешуи за головой
	petalRow(12, 2.6, 1.3, -1.3, -46, STEM_D, nil, 0.45)

	----------------------------------------------------------------
	-- Ударная волна: два обруча в плоскости головы, выброс, лучи-шипы
	----------------------------------------------------------------
	hoop(m, F, 11.4, 0.5, 40, Kit.CYAN, 0.28)
	hoop(m, F * CFrame.new(0, -0.5, 0), 13.2, 0.32, 40, Kit.MAGENTA, 0.5)
	local nd = many(150, 40)
	for i = 1, nd do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = 8.8 + rng:NextNumber(0, 1) ^ 0.8 * 4.0
		local y = rng:NextNumber(-0.6, 0.6)
		local len = rng:NextNumber(0.8, 1.8)
		local w = rng:NextNumber(0.18, 0.3)
		local k = i % 3
		part(m, BALL, V3(w, w, len), F * CFrame.new(math.cos(a) * r, y, math.sin(a) * r) * CFrame.Angles(0, math.pi / 2 - a, 0),
			(k == 0) and Kit.STAR or ((k == 1) and Kit.CYAN or Kit.MAGENTA), (k == 2) and SP or NEON)
	end
	for i = 1, many(10, 5) do
		local a = (i / 10) * math.pi * 2 + 0.2
		local ray = part(m, BALL, V3(0.3, 0.3, 3.8), F * CFrame.new(math.cos(a) * 10.3, 0.1, math.sin(a) * 10.3) * CFrame.Angles(0, math.pi / 2 - a, 0), Kit.STAR_W, NEON)
		ray.Transparency = 0.4
	end
	-- клубы выброса: крупнее и прозрачнее, между обручами
	for i = 1, many(6, 3) do
		local a = i * 1.05 + 0.4
		local p = part(m, BALL, V3(1.6, 0.6, 1.0), F * CFrame.new(math.cos(a) * 12.2, -0.2, math.sin(a) * 12.2) * CFrame.Angles(0, math.pi / 2 - a, 0), (i % 2 == 0) and Kit.MAGENTA or Kit.VIOLET_L, SP)
		p.Transparency = 0.55
	end

	----------------------------------------------------------------
	-- Звёзды и искры в воздухе
	----------------------------------------------------------------
	for i = 1, many(3, 2) do
		local a = i * 2.0 + 0.6
		Kit.star(m, HEAD + V3(math.cos(a) * 12.5, 2.0 - i * 3.0, math.sin(a) * 6.0 - 3.0), 0.3, (i % 2 == 0) and Kit.CYAN or Kit.STAR, 3)
	end
	speck(m, HEAD + V3(0, 0, 3), 12, 6, many(24, 6), 0.32, { Kit.STAR, Kit.CYAN, Kit.MAGENTA }, 7530, NEON)
	-- пыльца перед лицом: за головой она садилась бы точками на затылок
	speck(m, HEAD + normal * 5, 5, 3, many(18, 6), 0.26, { Kit.STAR_W, Kit.CYAN }, 7532, NEON)
	speck(m, V3(0, GROUND + 1.0, 0), 7.5, 0.8, many(8, 3), 0.5, { Kit.DUST_L, Kit.IRON }, 7531, SLATE)
end

function M.seed(m)
	-- пыль, в которой стоит зерно
	part(m, BALL, V3(12, 1.4, 11), CFrame.new(0, 0.4, 0), Kit.DUST, SLATE)
	ring(m, V3(0, 0.6, 0), 5.0, 7, 1.2, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 7602, SLATE, 0.3, 0.55)
	Kit.crater(m, V3(4.4, 0.55, 2.2), 0.9, Kit.DUST_L, Kit.INK, 7603)

	-- зерно стоит на острие, макушкой к зрителю (+Z): полосатое, как семя
	-- подсолнуха — тёмная шелуха и белые меридианы
	local RXs, RYs, RZs = 3.4, 5.6, 2.2
	local cf = CFrame.new(0, 7.0, 0) * CFrame.Angles(rad(12), 0.4, rad(-6))
	kernel(m, cf, RXs, RYs, RZs, HUSK, HUSK_D, C(60, 60, 90), SP)
	part(m, BALL, V3(4.0, 5.6, 2.8), cf * CFrame.new(0, -3.6, 0), HUSK, SP)
	part(m, BALL, V3(1.6, 2.4, 1.2), cf * CFrame.new(0, -5.6, 0), HUSK_D, SP)
	local nst = many(7, 5)
	for k = 0, nst - 1 do
		local a = (k / nst) * math.pi * 2 + 0.2
		seam(m, cf, RXs * 1.03, RYs * 1.02, RZs * 1.03, a, -0.7, 0.86, 5, 0.44, STRIPE, SP)
	end
	-- треснувшая макушка: трещины света, ядро в ореоле, искры вверх
	local apex = cf * CFrame.new(0, RYs * 0.96, 0)
	for k = 0, 2 do
		local a = k * 2.1 + 0.5
		local p0 = (cf * CFrame.new(math.cos(a) * RXs * 0.28, RYs * 0.95, math.sin(a) * RZs * 0.28)).Position
		local p1 = (cf * CFrame.new(math.cos(a) * RXs * 0.72, RYs * 0.68, math.sin(a) * RZs * 0.72)).Position
		local v = rib(m, p0, p1, 0.3, Kit.CYAN, NEON)
		if v then
			v.Transparency = 0.1
		end
	end
	part(m, BALL, V3(1.3, 1.3, 1.3), apex * CFrame.new(0, 0.3, 0), Kit.STAR_W, NEON)
	local halo = part(m, BALL, V3(2.6, 2.6, 2.6), apex * CFrame.new(0, 0.3, 0), Kit.CYAN, SP)
	halo.Transparency = 0.62
	speck(m, apex.Position + V3(0, 1.6, 0), 1.6, 1.4, many(10, 4), 0.3, { Kit.STAR, Kit.CYAN, Kit.MAGENTA }, 7604, NEON)
	-- первая ударная волна: два обруча вокруг талии
	hoop(m, cf * CFrame.new(0, 1.0, 0), 5.2, 0.3, 12, Kit.CYAN, 0.4)
	hoop(m, cf * CFrame.new(0, 0.4, 0), 6.8, 0.22, 12, Kit.MAGENTA, 0.55)
end

return M
