--!nonstrict
-- НЕБЕСНЫЕ ОСТРОВА · слот 5 · B · Angel Lily · Rare
-- Замысел (docs/sky-cosmos.md): белая лилия с двумя крыльями-листьями
-- и золотой пыльцой.
--
-- Что видно с тридцати студов: над бледным стеблем с мутовками
-- ланцетных листьев раскрыта белая ТРУБА лилии, лицом к зрителю
-- (+Z: на стенде смотрят со стороны бо́льшего Z), а из-за неё в стороны
-- расправлены два КРЫЛА из настоящих перьев — это и есть листья
-- растения: белые с мятной изнанкой, лазурные острия, золотые стержни.
-- В горловине шесть тычинок с золотыми неоновыми пыльниками и золотой
-- туман пыльцы, пыльца сыплется вниз и лежит на земле. Ниже — лилия
-- поменьше, повёрнутая вбок, и два бутона с золотыми швами. Под
-- кустом облачка сидят на насыпи, два парят рядом (небу источник
-- не нужен), на насыпи лежит опавшее перо. Лампы нет: Rare.
--
-- Крыло собрано своей рамой: Kit.feather кладёт бородки плашмя
-- (тонкая ось — мировая Y, перо лежит на земле), а перо крыла
-- должно быть плашмя К ЗРИТЕЛЮ; отсюда `wingFeather` в раме `pf`
-- (−Z к острию, +Y — нормаль опахала), общая с лепестком-пером
-- SkyDaisy по духу. Все счётчики через Common.many: на грядке (0.4)
-- перьев в крыле четыре вместо семи, но крыло остаётся крылом.
--
-- Семечко — крылатая луковица: белая чешуйчатая луковица стоит носом
-- вверх на облачной подушке, из-под чешуй два сложенных пёрышка-крыла,
-- на носу золотая капля пыльцы. Зачаток лилии узнаётся по крыльям.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, mound = Common.part, Common.tube, Common.mound
local arc, blade, rib, ring, speck, tuft, many = Common.arc, Common.blade, Common.rib, Common.ring, Common.speck, Common.tuft, Common.many
local kernel, seam = Common.kernel, Common.seam
local C = Common.C
local V3 = Vector3.new
local BALL = Common.BALL
local GRASS, FABRIC, NEON, PEBBLE = Common.GRASS, Common.FABRIC, Common.NEON, Common.PEBBLE
local SP = Enum.Material.SmoothPlastic
local domeY, cloudPuff = Kit.domeY, Kit.cloudPuff

local M = {}

-- Палитра: лепесток белый с кремовой кромкой, горловина в бледное
-- золото, крылья — белое с мятной изнанкой (крыло-лист), стебель
-- бледно-зелёный, листья мятные с лазурной изнанкой.
local PET, PET_E, PET_T = C(252, 252, 250), C(246, 240, 226), C(244, 234, 212)
local THROAT, RIBC = C(250, 226, 150), C(236, 204, 110)
local FRECK = C(240, 160, 176)
local WING, WING_U, WING_T, QUILL = Kit.CLOUD, C(214, 240, 226), Kit.AZURE, Kit.GOLD_D
local STEM, STEM_D = C(150, 208, 130), C(112, 176, 104)
local LEAF, LEAF_L, LEAF_U = C(126, 206, 134), C(160, 226, 156), C(154, 214, 206)
local GOLD, GOLD_D, GOLD_L = Kit.GOLD, Kit.GOLD_D, C(255, 236, 160)
local CREAM, CLOUD = Kit.CREAM, Kit.CLOUD
local STONE, STONE_L = Kit.STONE, C(214, 214, 220)

-- ПЕРО КРЫЛА в раме `pf`: начало у очина, −Z к острию, +Y — нормаль
-- опахала (к зрителю). ПЛАСТИНА одним плоским эллипсоидом (без неё
-- перо из одних бородок читалось гребёнкой с просветами), золотой
-- стержень тремя звеньями поверх, бородки парами ПО КРОМКЕ под 50°,
-- зачёсаны к острию и выступают за край — зубчатый контур пера, —
-- лазурное острие. Так же собран лепесток-перо SkyDaisy.
local function wingFeather(m, pf, len, wid, colA, colB, tipCol)
	part(m, BALL, V3(wid * 0.9, 0.36, len * 0.98), pf * CFrame.new(0, 0, -len * 0.5), colA, FABRIC)
	local pts = {}
	for i = 0, 2 do
		pts[i + 1] = (pf * CFrame.new(0, 0.2, -i / 2 * len)).Position
	end
	tube(m, pts, wid * 0.1, wid * 0.045, QUILL, QUILL, SP)
	local n = many(4, 2)
	for j = 1, n do
		local t = 0.18 + 0.72 * (j - 0.5) / n
		local hw = wid * 0.45 * math.sin(t * math.pi * 0.92) ^ 0.5
		local col = (j % 2 == 0) and colB or colA
		for s = -1, 1, 2 do
			-- бородка лежит на пластине и выступает за кромку на десятую:
			-- длиннее — и перо читалось листом папоротника
			part(m, BALL, V3(wid * 0.16, 0.3, hw * 0.7),
				pf * CFrame.new(s * hw * 0.72, 0.1, -t * len) * CFrame.Angles(0, -s * math.rad(50), 0) * CFrame.new(0, 0, -hw * 0.22),
				col, FABRIC)
		end
	end
	part(m, BALL, V3(wid * 0.44, 0.4, wid * 0.5), pf * CFrame.new(0, 0.06, -len * 0.95), tipCol, FABRIC)
end

-- Рама пера из точки, направления и желаемой нормали: Z = −dir,
-- Y — нормаль, ортогонализованная к Z, X = Y × Z (правая тройка).
local function wingFrame(at, dir, nrm)
	local z = -dir.Unit
	local y = (nrm - z * nrm:Dot(z)).Unit
	return CFrame.fromMatrix(at, y:Cross(z), y, z)
end

-- Точка на ломаной по доле её длины.
local function along(poly, t)
	local total = 0
	for i = 1, #poly - 1 do
		total += (poly[i + 1] - poly[i]).Magnitude
	end
	local want = math.clamp(t, 0, 1) * total
	for i = 1, #poly - 1 do
		local seg = (poly[i + 1] - poly[i]).Magnitude
		if want <= seg or i == #poly - 1 then
			return poly[i]:Lerp(poly[i + 1], math.clamp(want / seg, 0, 1))
		end
		want -= seg
	end
	return poly[#poly]
end

-- КРЫЛО стороны `s` от плеча `sh`: кость-дуга плечо → локоть → запястье
-- → кончик, маховые перья по ней от тела к кончику (у тела висят вниз,
-- к кончику разворачиваются наружу, самые длинные у запястья), поверх
-- ряд кроющих покороче, у плеча пуховое пёрышко и пух. Нормаль
-- опахала — к зрителю, у внешних перьев чуть наружу: крыло чашей,
-- а не доской. `k` — масштаб; размах крыла ≈ 1.1 высоты растения —
-- при 1.6 крылья читались навесом, а лилия под ними терялась.
local function wing(m, sh, s, k)
	-- кость идёт круто вверх: при пологой дуге перья ложились веером
	-- вбок, и крылья читались навесом, а не крыльями за спиной
	local bone = {
		sh,
		sh + V3(s * 4.6 * k, 6.2 * k, -0.5),
		sh + V3(s * 9.6 * k, 10.4 * k, -1.1),
		sh + V3(s * 14.0 * k, 12.2 * k, -1.8),
	}
	tube(m, bone, 1.25 * k, 0.5 * k, PET_E, PET, FABRIC)
	-- плечо: пуховая подушка
	part(m, BALL, V3(3.2 * k, 2.6 * k, 2.2 * k), CFrame.new(sh + V3(s * 0.6 * k, 0.4 * k, 0)), CLOUD, FABRIC)
	part(m, BALL, V3(2.4 * k, 2.0 * k, 1.8 * k), CFrame.new(sh + V3(s * 2.4 * k, 1.6 * k, 0.4)), WING_U, FABRIC)
	-- маховые
	local n = many(7, 4)
	for i = 1, n do
		local t = (i - 0.5) / n
		local phi = math.rad(-6 + 70 * t)
		local dir = V3(s * math.sin(phi), -math.cos(phi), -0.12 * t)
		local len = (8.6 + 6.0 * math.sin(math.min(1, t / 0.8) * math.pi * 0.5) - 2.0 * math.max(0, t - 0.8)) * k
		local at = along(bone, t)
		local pf = wingFrame(at, dir, V3(s * 0.32 * t, 0.12, 1))
		wingFeather(m, pf, len, (3.2 + 0.6 * math.sin(t * math.pi)) * k, WING, WING_U, WING_T)
	end
	-- кроющие: короче, чуть ближе к зрителю и чуть круче вниз
	local nc = many(4, 3)
	for i = 1, nc do
		local t = 0.08 + 0.78 * (i - 0.5) / nc
		local phi = math.rad(-2 + 62 * t)
		local dir = V3(s * math.sin(phi), -math.cos(phi), -0.06)
		local at = along(bone, t) + V3(0, -0.2, 0.55)
		local pf = wingFrame(at, dir, V3(s * 0.28 * t, 0.16, 1))
		wingFeather(m, pf, (4.8 + 2.6 * math.sin(t * math.pi)) * k, 2.5 * k, PET_E, WING_U, WING_T)
	end
	-- пуховое у плеча: короткое перо вниз-внутрь
	local at = sh + V3(s * 2.2 * k, -0.4 * k, 0.7)
	wingFeather(m, wingFrame(at, V3(-s * 0.22, -1, 0.1), V3(0, 0.2, 1)), 4.2 * k, 2.2 * k, CLOUD, WING_U, WING_T)
end

-- ЛЕПЕСТОК лилии в раме `face` (+Y — нормаль): профиль трубы от
-- горловины к острию (радиус, высота), звенья — центр и две кромки;
-- у горловины кромки чашей (+12°), к острию отогнуты назад (−22°) —
-- лилия трубой с отвёрнутыми концами. Золотая жилка по внутренней
-- стороне, розовый крап у горловины. `k` — масштаб.
local PROF = { { 1.0, 0.0 }, { 2.2, 2.6 }, { 3.9, 4.8 }, { 5.9, 6.2 }, { 7.9, 6.9 }, { 9.6, 6.5 } }
local WIDS = { 1.3, 2.1, 2.8, 3.0, 2.5, 1.4 }
local function lilyPetal(m, face, a, k, seed, spots)
	local r = Random.new(seed)
	local rad = V3(math.cos(a), 0, math.sin(a))
	local up = face.UpVector
	local pts = {}
	for i, p in ipairs(PROF) do
		pts[i] = (face * CFrame.new(rad * (p[1] * k) + V3(0, p[2] * k, 0))).Position
	end
	local segs = #PROF - 1
	for i = 1, segs do
		local p0, p1 = pts[i], pts[i + 1]
		local len = (p1 - p0).Magnitude
		local w = (WIDS[i] + WIDS[i + 1]) * 0.5 * k
		local cf = CFrame.lookAt(p0:Lerp(p1, 0.5), p1, up)
		local roll = math.rad(12 - 34 * (i - 1) / (segs - 1))
		-- звенья перекрываются на треть и все одного тона: чередование
		-- тонов по звеньям полосило лепесток, как сосиску
		-- на грядке (detail 0.4) кромок нет, центр шире: силуэт трубы
		-- держится и без них, а это треть деталей цветка
		local edges = many(2, 1) == 2
		part(m, BALL, V3(w * (edges and 0.66 or 0.92), 0.5, len * 1.36), cf, PET, FABRIC)
		if edges then
			for e = -1, 1, 2 do
				part(m, BALL, V3(w * 0.5, 0.42, len * 1.24),
					cf * CFrame.new(e * w * 0.3, -0.1, 0) * CFrame.Angles(0, 0, e * roll), PET_E, FABRIC)
			end
		end
		if i <= 3 then
			-- горловина тёплая: золотистый налёт с внутренней стороны
			if i == 1 then
				part(m, BALL, V3(w * 0.5, 0.3, len * 0.9), cf * CFrame.new(0, 0.2, 0), THROAT, FABRIC)
			end
			if spots then
				for _ = 1, many(2, 1) do
					part(m, BALL, V3(0.42 * k, 0.16, 0.6 * k),
						cf * CFrame.new(r:NextNumber(-w * 0.28, w * 0.28), 0.32, r:NextNumber(-len * 0.4, len * 0.4)), FRECK, FABRIC)
				end
			end
		end
	end
	for i = 1, segs do
		rib(m, pts[i] + up * 0.3, pts[i + 1] + up * 0.3, 0.26 * k + 0.08, RIBC, SP)
	end
	-- остриё: узкий эллипсоид за последней точкой, лепесток кончается
	-- носиком, а не обрубком
	local d = (pts[#pts] - pts[#pts - 1]).Unit
	part(m, BALL, V3(WIDS[#WIDS] * 0.7 * k, 0.4, 2.6 * k), CFrame.lookAt(pts[#pts] + d * 0.9 * k, pts[#pts] + d * 3 * k, up), PET, FABRIC)
end

-- ЦВЕТОК в раме `face`: цветоложе и чашелистики, шесть лепестков,
-- пестик с трёхлопастным рыльцем, шесть тычинок с золотыми неоновыми
-- пыльниками, золотой туман пыльцы в горловине. `k` — масштаб.
local function lily(m, face, k, seed)
	local r = Random.new(seed)
	part(m, BALL, V3(3.2 * k, 1.8 * k, 3.2 * k), face * CFrame.new(0, -0.7 * k, 0), STEM_D, GRASS)
	for i = 0, 2 do
		local a = i * 2.094 + 0.5
		part(m, BALL, V3(1.2 * k, 0.4, 3.0 * k),
			face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -0.6 * k, -2.2 * k) * CFrame.Angles(math.rad(-30), 0, 0), STEM, GRASS)
	end
	-- шесть лепестков: три наружных чуть ниже, три внутренних выше
	local n = many(6, 6)
	for i = 0, n - 1 do
		local a = (i / n) * math.pi * 2 + math.pi / 6
		local inner = (i % 2 == 0)
		local f = face * CFrame.new(0, inner and 0.35 * k or 0, 0)
		lilyPetal(m, f, a + r:NextNumber(-0.04, 0.04), k * (inner and 0.96 or 1.02), seed + i, k >= 0.8)
	end
	-- чаша горловины: без неё труба просвечивала между лепестками
	part(m, BALL, V3(4.4 * k, 3.0 * k, 4.4 * k), face * CFrame.new(0, 1.1 * k, 0), PET_T, FABRIC)
	-- горловина светится золотой пыльцой: тёмное золото неоном
	-- на прозрачности — светлый неон выбеливается в белый шар
	local glow = part(m, BALL, V3(2.8 * k, 2.0 * k, 2.8 * k), face * CFrame.new(0, 2.8 * k, 0), GOLD_D, NEON)
	glow.Transparency = 0.45
	-- пестик по нормали, рыльце из трёх долек
	local pist = { (face * CFrame.new(0, 0.4 * k, 0)).Position, (face * CFrame.new(0.2 * k, 3.6 * k, 0.1 * k)).Position,
		(face * CFrame.new(0.4 * k, 6.4 * k, 0.2 * k)).Position }
	tube(m, pist, 0.5 * k, 0.4 * k, PET_T, PET_E, SP)
	for i = 0, 2 do
		local a = i * 2.094
		part(m, BALL, V3(0.7 * k, 0.55 * k, 0.7 * k), CFrame.new(pist[3] + V3(math.cos(a) * 0.35 * k, 0.2 * k, math.sin(a) * 0.35 * k)), THROAT, SP)
	end
	-- тычинки: нить дугой наружу, пыльник поперёк нити — золотой неон
	local ns = many(6, 4)
	for i = 0, ns - 1 do
		local a = (i / ns) * math.pi * 2 + 0.3
		local ra = V3(math.cos(a), 0, math.sin(a))
		local p0 = (face * CFrame.new(ra * 0.5 * k + V3(0, 0.3 * k, 0))).Position
		local p1 = (face * CFrame.new(ra * 1.6 * k + V3(0, 3.0 * k, 0))).Position
		local p2 = (face * CFrame.new(ra * 2.8 * k + V3(0, 5.2 * k, 0))).Position
		tube(m, { p0, p1, p2 }, 0.32 * k, 0.26 * k, PET_E, PET_T, SP)
		local tang = face:VectorToWorldSpace(V3(-ra.Z, 0, ra.X))
		part(m, BALL, V3(0.5 * k, 0.5 * k, 1.5 * k), CFrame.lookAt(p2, p2 + tang), GOLD_D, NEON)
		part(m, BALL, V3(0.4 * k, 0.4 * k, 0.4 * k), CFrame.new(p2 + face.UpVector * 0.3 * k), GOLD_L, NEON)
	end
	-- пыльца: золотой туман у пыльников и осыпь вниз по нормали
	local core = (face * CFrame.new(0, 4.2 * k, 0)).Position
	speck(m, core, 3.0 * k, 1.6 * k, 14, 0.3 * k, { GOLD, GOLD_L }, seed + 20, NEON)
	local below = core - V3(0, 3.5 * k, 0) + face.UpVector * 2.0 * k
	speck(m, below, 2.6 * k, 2.4 * k, 8, 0.24 * k, { GOLD, GOLD_L, CREAM }, seed + 21, NEON)
end

-- БУТОН: удлинённая луковка на короткой ножке от точки `from`,
-- три золотых шва по меридианам, нос в золото.
local function bud(m, from, to, k, seed)
	local d = (to - from).Unit
	tube(m, { from, from:Lerp(to, 0.5) + V3(0.3, 0.2, 0), to }, 0.7 * k, 0.5 * k, STEM, STEM_D, GRASS)
	-- +Y зерна на ось ножки: Angles(−90°) кладёт +Y на LookVector (−Z);
	-- с +90° луковка смотрела бы назад, к стеблю
	local cf = CFrame.lookAt(to + d * 2.4 * k, to + d * 6 * k) * CFrame.Angles(math.rad(-90), 0, 0)
	kernel(m, cf, 1.5 * k, 2.9 * k, 1.5 * k, PET, PET_E, nil, FABRIC)
	part(m, BALL, V3(2.2 * k, 2.6 * k, 2.2 * k), cf * CFrame.new(0, -1.4 * k, 0), STEM_D, GRASS)
	for i = 0, 2 do
		seam(m, cf, 1.55 * k, 2.95 * k, 1.55 * k, i * 2.094 + seed * 0.1, -0.3, 0.92, 4, 0.22 * k, RIBC, SP)
	end
	part(m, BALL, V3(0.8 * k, 0.9 * k, 0.8 * k), cf * CFrame.new(0, 2.9 * k, 0), GOLD, NEON)
end

-- ЛАНЦЕТНЫЙ ЛИСТ: дуга от `base` по рысканию `yaw`, пластина желобом
-- с лазурной изнанкой, жилка сверху.
local function leaf(m, base, yaw, len, wid, seed)
	local r = Random.new(seed)
	local pts = arc(base, yaw, len, len * 0.28, len * 0.34, 4, r:NextNumber(-0.3, 0.3))
	blade(m, pts, wid, 14, LEAF, LEAF_L, LEAF_U, GRASS)
	for i = 1, #pts - 1 do
		rib(m, pts[i] + V3(0, 0.35, 0), pts[i + 1] + V3(0, 0.35, 0), 0.28, STEM_D, SP)
	end
end

function M.plant(m)
	local RX = 9.5
	mound(m, RX, Kit.GRASS, Kit.GRASS_D, GRASS)
	-- видимая земля: макушка купола минус шайба (см. Common.mound)
	local G = RX * (0.57 - Common.PAD)
	local rng = Random.new(9700)

	----------------------------------------------------------------
	-- Земля: галька, пыльца на траве, облачка на насыпи, пучки, перо
	----------------------------------------------------------------
	ring(m, V3(0, G - 0.4, 0), 7.6, 10, 1.6, { STONE_L, STONE, LEAF_U }, 9701, PEBBLE, 0.3, 0.6)
	speck(m, V3(0, G + 0.3, 3), 6.5, 0.2, 12, 0.34, { GOLD, GOLD_L }, 9702, NEON)
	for k = 1, many(4, 2) do
		local a = k * 1.55 + 0.4
		local dd = rng:NextNumber(4.5, 6.5)
		tuft(m, V3(math.cos(a) * dd, G - 0.2, math.sin(a) * dd), V3(math.cos(a) * 0.25, 1, math.sin(a) * 0.25),
			5, 2.4, 0.3, 0.7, { LEAF_L, LEAF }, 9710 + k, GRASS)
	end
	for k = 1, many(3, 2) do
		local a = k * 2.1 + 0.9
		local dd = 6.8 + (k % 2) * 1.2
		cloudPuff(m, V3(math.cos(a) * dd, domeY(RX, dd) + 0.8, math.sin(a) * dd), 1.9 + (k % 2) * 0.4, CLOUD, 9720 + k)
	end
	-- опавшее перо на насыпи, к зрителю
	Kit.feather(m, V3(-4.6, domeY(RX, 6.2) - 0.7, 4.2), V3(-0.6, 0.22, 0.75), 6.6, 2.6, CLOUD, CREAM, WING_T, QUILL)

	----------------------------------------------------------------
	-- Главный стебель к голове, лицом к зрителю (+Z) и вверх
	----------------------------------------------------------------
	local top = V3(0, 24.5, 2.4)
	local yaw, pitch = math.pi / 2, math.rad(44)
	local face = CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local nrm = face.UpVector
	local stem = {
		V3(0, G - 0.8, 0), V3(0.5, 6.5, 0.3), V3(-0.4, 12.5, 0.7), V3(0.2, 18.5, 1.4),
		top - nrm * 4.2, top - nrm * 1.2,
	}
	tube(m, stem, 1.7, 1.0, STEM, STEM_D, GRASS)
	-- точка на стебле по высоте: лист выходит из коры, а не из оси
	local function stemAt(y)
		for i = 1, #stem - 1 do
			local a, b = stem[i], stem[i + 1]
			if y <= b.Y or i == #stem - 1 then
				return a:Lerp(b, math.clamp((y - a.Y) / math.max(0.01, b.Y - a.Y), 0, 1))
			end
		end
		return stem[#stem]
	end
	-- мутовки ланцетных листьев по стеблю
	local whorls = { { 5.0, 4, 8.0, 2.6 }, { 10.5, 3, 7.0, 2.3 }, { 15.5, 3, 5.6, 2.0 } }
	for wi, w in ipairs(whorls) do
		local y, cnt, len, wid = w[1], w[2], w[3], w[4]
		local n = many(cnt, 2)
		for i = 0, n - 1 do
			local a = (i / n) * math.pi * 2 + wi * 0.8
			local base = stemAt(y) + V3(math.cos(a) * 0.6, 0, math.sin(a) * 0.6)
			leaf(m, base, a, len * rng:NextNumber(0.9, 1.1), wid, 9730 + wi * 10 + i)
		end
	end

	----------------------------------------------------------------
	-- Голова: лилия и два крыла за ней
	----------------------------------------------------------------
	lily(m, face, 1.0, 9740)
	local shoulder = top - nrm * 1.6 - V3(0, 0.2, 0)
	for s = -1, 1, 2 do
		wing(m, shoulder + V3(s * 1.4, 0, -0.4), s, 0.78)
	end

	----------------------------------------------------------------
	-- Вторая лилия поменьше, вбок и к зрителю; два бутона
	----------------------------------------------------------------
	local top2 = V3(8.6, 15.2, 4.2)
	local yaw2 = 0.55
	local face2 = CFrame.new(top2) * CFrame.Angles(0, math.pi / 2 - yaw2, 0) * CFrame.Angles(math.rad(48), 0, 0)
	local nrm2 = face2.UpVector
	tube(m, { V3(0.3, 7.5, 0.4), V3(3.2, 10.5, 1.6), V3(6.4, 13.4, 3.0), top2 - nrm2 * 2.6, top2 - nrm2 * 0.9 }, 1.1, 0.7, STEM, STEM_D, GRASS)
	leaf(m, V3(3.4, 10.8, 1.8), 1.3, 4.6, 1.8, 9751)
	lily(m, face2, 0.62, 9760)
	bud(m, V3(-0.3, 13.0, 0.8), V3(-5.2, 16.6, -1.6), 1.0, 9770)
	bud(m, V3(0.1, 9.0, 0.5), V3(-4.4, 11.4, 3.6), 0.8, 9771)

	----------------------------------------------------------------
	-- Парящее: два облачка у крыльев, перо в воздухе, пыльца
	----------------------------------------------------------------
	for k = 1, many(2, 1) do
		local s = (k == 1) and -1 or 1
		cloudPuff(m, V3(s * 17.5, 14 + k * 2.5, -2 + k), 2.2, CLOUD, 9780 + k)
	end
	speck(m, V3(0, 22, 4), 9, 5, 12, 0.32, { GOLD, GOLD_L }, 9790, NEON)
end

-- СЕМЕЧКО: крылатая луковица. Белая луковица носом вверх на облачной
-- подушке, чешуи внахлёст по спирали, три золотых шва, из-под чешуй
-- два сложенных пёрышка вверх и наружу — крылья ещё не расправлены, —
-- на носу золотая капля пыльцы и золотая пыльца вокруг. 15–18 в высоту.
function M.seed(m)
	local BULB, BULB_D, BULB_L = C(248, 244, 232), C(214, 206, 190), C(255, 253, 246)
	local SCALE_C = C(236, 226, 204)
	-- облачная подушка: лежит на земле, луковица на ней
	cloudPuff(m, V3(0, 1.6, 0), 3.0, CLOUD, 9801)
	part(m, BALL, V3(7.6, 1.6, 7.0), CFrame.new(0, 1.2, 0.2), Kit.CLOUD_D, SP)
	local base = CFrame.new(0.2, 7.4, 0) * CFrame.Angles(math.rad(-4), math.rad(18), math.rad(6))
	kernel(m, base, 3.6, 4.6, 3.6, BULB, BULB_D, BULB_L, FABRIC)
	-- нос луковицы: сужение вверх
	part(m, BALL, V3(4.4, 4.2, 4.4), base * CFrame.new(0, 2.6, 0), BULB, FABRIC)
	part(m, BALL, V3(2.2, 2.8, 2.2), base * CFrame.new(0, 4.6, 0), BULB_L, FABRIC)
	-- чешуи по спирали, внахлёст, кромкой вверх
	local nsc = many(10, 5)
	for k = 1, nsc do
		local a = k * 2.39996
		local t = (k - 1) / nsc
		local yy = -2.6 + t * 4.4
		-- чешуя на самой коже: радиусом внутри луковицы (3.5) она тонула
		-- в теле, и луковица читалась гладким яйцом
		local rad = 3.85 * math.sqrt(math.max(0.1, 1 - ((yy + 0.6) / 4.4) ^ 2))
		part(m, BALL, V3(2.2, 0.5, 2.6),
			base * CFrame.new(math.cos(a) * rad, yy, math.sin(a) * rad) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(-58), 0, 0),
			(k % 2 == 0) and SCALE_C or BULB_D, FABRIC)
	end
	for i = 0, 2 do
		seam(m, base, 3.7, 4.7, 3.7, i * 2.094 + 0.4, -0.5, 0.85, 5, 0.24, RIBC, SP)
	end
	-- два сложенных крыла: пёрышки из-под чешуй вверх и наружу,
	-- опахалом к зрителю (+Z)
	-- крылья ЗА луковицей и снаружи её радиуса: при ±2.4 очин сидел
	-- в теле, и из-за яйца торчали одни острия
	for s = -1, 1, 2 do
		for j = 1, many(2, 2) do
			local at = (base * CFrame.new(s * 3.4, -0.6 + j * 1.2, -1.0)).Position
			local dir = V3(s * (0.5 + j * 0.16), 1, -0.1 + j * 0.05)
			wingFeather(m, wingFrame(at, dir, V3(s * 0.3, 0, 1)), 7.0 - j * 0.8, 2.9 - j * 0.3, WING, WING_U, WING_T)
		end
	end
	-- золотая капля пыльцы на носу и пыльца вокруг
	part(m, BALL, V3(1.5, 1.8, 1.5), base * CFrame.new(0, 6.2, 0), GOLD_D, NEON)
	part(m, BALL, V3(0.7, 0.7, 0.7), base * CFrame.new(0.2, 7.2, -0.1), GOLD_L, NEON)
	speck(m, V3(0.2, 13, 0), 3.6, 2.2, 8, 0.3, { GOLD, GOLD_L }, 9802, NEON)
end

return M
