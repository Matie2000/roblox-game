--!nonstrict
-- СЕКРЕТНЫЕ РАСТЕНИЯ — кандидаты. Владелец (сентябрь 2026): «добавить
-- секретные растения, реже легендарных, с локации джунглей; с локации
-- алмазов — по два; на каждую что-то прям невероятно красивое, чтобы игрок
-- сказал „ничего себе"; на платформе по два варианта, где две секретки —
-- четыре, я выберу». Здесь ВСЕ кандидаты: по два на джунгли, океан,
-- сакуру и грибы, по четыре на кристаллы и вулкан — шестнадцать моделей.
-- После выбора победители переедут в файлы биомов девятым (и десятым)
-- слотом, а проигравшие отсюда удалятся; семечки строятся только
-- победителям.
--
-- ЧЕМ СЕКРЕТ ОТЛИЧАЕТСЯ ОТ ЛЕГЕНДАРКИ. Легендарка биома — самое пышное
-- растение своего набора. Секрет — не растение вовсе, а СЮЖЕТ: идол,
-- в котором проросло дерево; сокровище на дне; дракон, ставший сакурой;
-- замок из грибов; яйцо дракона; упавшая звезда; спящий голем; маленькое
-- солнце. Каждый — одна крупная узнаваемая масса плюс то, чего в биоме
-- ещё не было (золото, стекло, лампы), и ОБЯЗАТЕЛЬНО что-то в воздухе:
-- парящие реликвии, осколки, огоньки, планеты. Язык тот же: эллипсоиды
-- и трубки из Common, ни одного ступенчатого куба, кроме огранки.
--
-- Строятся вокруг нуля, низ на y≈0, высота 45–70 в собственном масштабе —
-- как легендарки; сад всё равно ведёт по лестнице высот. Счётчики
-- повторов идут через Common.many.

local Common = require(script.Parent.Common)
local part, tube, limb, glow, ring, speck, many, wedge, mound, foliage, petals, rib, vein =
	Common.part, Common.tube, Common.limb, Common.glow, Common.ring, Common.speck, Common.many,
	Common.wedge, Common.mound, Common.foliage, Common.petals, Common.rib, Common.vein
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, GLASS, NEON, SLATE, METAL, PEBBLE, SAND, FABRIC =
	Common.GRASS, Common.WOOD, Common.GLASS, Common.NEON, Common.SLATE, Common.METAL, Common.PEBBLE, Common.SAND, Common.FABRIC
local V3 = Vector3.new
local rad = math.rad

local Secrets = { list = {} }

----------------------------------------------------------------
-- Кирпичики секретов
----------------------------------------------------------------
-- Обруч из трубки: цилиндр — сплошной диск, а обруч только так.
local function hoop(m, center, radius, dia, colA, colB, mat, rot, n)
	n = many(n or 24, 10)
	local pts = {}
	for i = 0, n do
		local a = (i / n) * math.pi * 2
		local p = V3(math.cos(a) * radius, 0, math.sin(a) * radius)
		if rot then p = rot:VectorToWorldSpace(p) end
		pts[i + 1] = center + p
	end
	tube(m, pts, dia, dia, colA, colB or colA, mat)
end

-- Шестигранная призма из трёх повёрнутых блоков: огранка кристалла —
-- единственная угловатость, оставленная намеренно.
local function prism(m, cf, w, h, col, mat)
	for k = 0, 2 do
		local p = part(m, BLOCK, V3(w, h, w * 0.58), cf * CFrame.Angles(0, rad(60 * k), 0), col, mat or GLASS)
		p.Transparency = (mat == NEON) and 0.1 or 0.28
		p.Reflectance = 0.06
	end
end

-- Кристалл с остриём: призма-тело и призма-кончик уже и короче.
local function crystal(m, base, dir, len, w, col, mat)
	local up = dir.Unit
	local look = CFrame.lookAt(base, base + up) * CFrame.Angles(rad(90), 0, 0)
	prism(m, look * CFrame.new(0, len * 0.36, 0), w, len * 0.72, col, mat)
	prism(m, look * CFrame.new(0, len * 0.82, 0), w * 0.55, len * 0.36, col, mat)
	part(m, BALL, V3(w * 0.4, w * 0.4, w * 0.4), look * CFrame.new(0, len, 0), col, NEON)
end

-- Язык огня: стопка эллипсоидов, сужается кверху, верх ярче.
local function flame(m, at, h, w, colA, colB, seed)
	local r = Random.new(seed or 1)
	local n = many(5, 3)
	for i = 0, n - 1 do
		local t = i / n
		local sw = w * (1 - t * 0.7)
		local p = part(m, BALL, V3(sw, h / n * 1.6, sw),
			CFrame.new(at + V3(r:NextNumber(-w, w) * 0.15 * t, h * (t + 0.5 / n), r:NextNumber(-w, w) * 0.15 * t)),
			(i % 2 == 0) and colA or colB, NEON)
		p.Transparency = 0.1 + t * 0.35
	end
end

-- Искра: три тонких крестика, читается звёздочкой с любой стороны.
local function sparkle(m, at, size, col)
	part(m, BLOCK, V3(size, size * 0.18, size * 0.18), CFrame.new(at), col, NEON)
	part(m, BLOCK, V3(size * 0.18, size, size * 0.18), CFrame.new(at), col, NEON)
	part(m, BLOCK, V3(size * 0.18, size * 0.18, size), CFrame.new(at) * CFrame.Angles(0, rad(45), 0), col, NEON)
end

-- Парящее кольцо предметов вокруг центра, наклонённое. Радиус и высота
-- гуляют — ровное кольцо читается шестерёнкой.
local function orbit(m, center, radius, n, seed, tilt, fn)
	n = many(n, 4)
	local r = Random.new(seed or 9)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + r:NextNumber(-0.25, 0.25)
		local d = radius * r:NextNumber(0.9, 1.1)
		local p = V3(math.cos(a) * d, 0, math.sin(a) * d)
		if tilt then p = tilt:VectorToWorldSpace(p) end
		fn(center + p, a, i)
	end
end

-- Плоский лист по направлению: эллипсоид, положенный вдоль dir.
local function leaf(m, at, dir, len, wid, col, mat, roll)
	local d = dir.Unit
	local cf = CFrame.lookAt(at + d * (len * 0.5), at + d * len)
	if roll then cf = cf * CFrame.Angles(0, 0, roll) end
	return part(m, BALL, V3(wid, wid * 0.22, len), cf, col, mat or GRASS)
end

-- Каменный блок с округлыми рёбрами: сам блок и четыре эллипсоида-скола.
local function stone(m, cf, size, col, mat)
	part(m, BALL, size, cf, col, mat or SLATE)
	part(m, BLOCK, size * 0.78, cf, col, mat or SLATE)
end

----------------------------------------------------------------
-- 3 · ДЖУНГЛИ
----------------------------------------------------------------
-- A. Идол джунглей: каменная голова в мху, из макушки растёт дерево,
-- глаза и рот светятся золотом, реликвии парят кольцом над кроной.
local function IdolTree(m)
	local STONE, STONE_D, STONE_L = C(96, 104, 92), C(62, 70, 60), C(128, 136, 118)
	local MOSS, MOSS_D = C(84, 150, 62), C(60, 116, 48)
	local GOLD, GOLD_L, GOLD_D = C(240, 190, 80), C(255, 228, 140), C(176, 126, 44)
	local BARK, BARK_D = C(104, 74, 50), C(72, 50, 34)
	local LEAF, LEAF_D, LEAF_L = C(60, 150, 70), C(40, 110, 54), C(110, 196, 96)
	local VINE = C(70, 130, 56)

	mound(m, 14, C(92, 76, 52), C(112, 92, 62), Enum.Material.Ground)
	ring(m, V3(0, 2.4, 0), 12.5, 14, 2.6, { STONE_D, STONE, MOSS_D }, 301, PEBBLE, 0.6, 0.6)

	-- ГОЛОВА: наклонённый каменный блок с округлыми рёбрами, наполовину
	-- вросший в землю. Лицо смотрит на +Z (к зрителю).
	local head = CFrame.new(0, 13, 0) * CFrame.Angles(rad(-8), rad(6), rad(4))
	stone(m, head, V3(25, 23, 20), STONE, SLATE)
	-- трещины по лицу и скуле тёмными жилками
	for _, cr in ipairs({ { V3(-10, 8, 10), V3(-7, 3, 10.6), V3(-8, -2, 10.4) }, { V3(9, -4, 10.2), V3(11, -8, 9.6) }, { V3(3, 9, 9.8), V3(1, 12, 8.6) } }) do
		for j = 1, #cr - 1 do
			vein(m, (head * CFrame.new(cr[j])).Position, (head * CFrame.new(cr[j + 1])).Position, 0.7, STONE_D, SLATE)
		end
	end
	-- надбровье, нос, скулы — массы поверх лица
	part(m, BALL, V3(20, 4.6, 6), head * CFrame.new(0, 5.2, 8), STONE_L, SLATE)
	part(m, BALL, V3(5.4, 8.6, 6), head * CFrame.new(0, 0.6, 9.6), STONE_L, SLATE)
	for _, s in ipairs({ -1, 1 }) do
		part(m, BALL, V3(7, 6, 5), head * CFrame.new(s * 7.4, -1.4, 8.2), STONE, SLATE)
		-- глазницы и золотые глаза
		part(m, BALL, V3(6.2, 4.4, 3.2), head * CFrame.new(s * 5.4, 3.2, 9.4), STONE_D, SLATE)
		local eye = part(m, BALL, V3(3.6, 2.4, 1.6), head * CFrame.new(s * 5.4, 3.0, 10.6), GOLD_L, NEON)
		eye.Transparency = 0.08
		-- ушные диски — золотые кольца
		hoop(m, (head * CFrame.new(s * 11.6, 0, 1)).Position, 3.6, 1.2, GOLD, GOLD_D, METAL, CFrame.Angles(0, 0, rad(90)), 16)
		part(m, CYL, V3(0.8, 4.4, 4.4), head * CFrame.new(s * 11.6, 0, 1), GOLD_D, METAL)
	end
	-- рот: тёмная щель с зубами и светом внутри
	part(m, BALL, V3(12, 4.2, 4), head * CFrame.new(0, -6.2, 9.2), STONE_D, SLATE)
	local mouth = part(m, BLOCK, V3(9.6, 2.2, 2.4), head * CFrame.new(0, -6.2, 9.8), GOLD, NEON)
	mouth.Transparency = 0.15
	for k = 0, many(5, 3) - 1 do
		part(m, BALL, V3(1.4, 1.8, 1.2), head * CFrame.new(-4 + k * 2, -5.2, 10.6), STONE_L, SLATE)
	end
	-- корона-гребень из золота по верху лба
	for k = -2, 2 do
		local h = 4 + (2 - math.abs(k)) * 1.6
		part(m, BLOCK, V3(2.2, h, 1.4), head * CFrame.new(k * 3.2, 10 + h / 2, 5.5), (k % 2 == 0) and GOLD or GOLD_D, METAL)
		part(m, BALL, V3(1.6, 1.6, 1.6), head * CFrame.new(k * 3.2, 10 + h + 0.4, 5.5), GOLD_L, METAL)
	end
	-- мох по макушке и плечам, лозы по лицу
	for i = 1, many(9, 4) do
		local r = Random.new(310 + i)
		part(m, BALL, V3(r:NextNumber(4, 8), r:NextNumber(1.6, 3), r:NextNumber(4, 7)),
			head * CFrame.new(r:NextNumber(-9, 9), 9.4 + r:NextNumber(0, 1.5), r:NextNumber(-7, 7)), (i % 2 == 0) and MOSS or MOSS_D, GRASS)
	end
	for _, s in ipairs({ -1, 1 }) do
		local pts = {}
		for i = 0, 6 do
			local t = i / 6
			pts[#pts + 1] = (head * CFrame.new(s * (9.5 - t * 3), 9 - t * 18, 9.8 + math.sin(t * 6) * 0.6)).Position
		end
		tube(m, pts, 1.1, 0.7, VINE, MOSS_D, GRASS)
		for i = 2, #pts, 2 do
			leaf(m, pts[i], V3(s, -0.3, 0.6), 3.2, 2.2, (i % 4 == 0) and LEAF or LEAF_D)
		end
	end

	-- ДЕРЕВО из макушки: витой ствол, три ветви, крона широкими листьями.
	local top = (head * CFrame.new(0, 10, -1)).Position
	local trunkPts = { top - V3(0, 2, 0), top + V3(1.5, 6, -0.5), top + V3(-1.0, 12, 0.8), top + V3(0.6, 18, -0.4), top + V3(0, 23, 0) }
	tube(m, trunkPts, 5.2, 2.6, BARK, BARK_D, WOOD)
	local crownAt = top + V3(0, 26, 0)
	foliage(m, crownAt, 15, 8, { LEAF, LEAF_D, LEAF_L }, 9, 26, 6.5, 4.2, 321)
	for k = 0, 2 do
		local a = k * 2.1 + 0.4
		local b = trunkPts[4]
		local e = b + V3(math.cos(a) * 11, 5, math.sin(a) * 11)
		tube(m, { b, b:Lerp(e, 0.5) + V3(0, 1.5, 0), e }, 2.4, 1.3, BARK_D, BARK, WOOD)
		foliage(m, e + V3(0, 2, 0), 7, 4.5, { LEAF_D, LEAF, LEAF_L }, 5, 12, 5.5, 3.4, 330 + k)
	end
	-- корни-лапы обхватывают голову
	for k = 0, 4 do
		local a = k * 1.25 + 0.3
		local from = top + V3(math.cos(a) * 3, 0, math.sin(a) * 3)
		local to = (head * CFrame.new(math.cos(a) * 11, -3, math.sin(a) * 9)).Position
		tube(m, { from, from:Lerp(to, 0.4) + V3(math.cos(a) * 3, 2, math.sin(a) * 3), to }, 2.2, 1.2, BARK, BARK_D, WOOD)
	end

	-- каменная лента-повязка с резными зубцами по лбу, папоротники у ног
	for k = -3, 3 do
		part(m, BLOCK, V3(2.6, 2.0, 1.6), head * CFrame.new(k * 3.0, 7.6, 9.2 - math.abs(k) * 0.5) * CFrame.Angles(0, rad(k * 8), 0), (k % 2 == 0) and STONE_L or STONE_D, SLATE)
	end
	for k = 0, many(6, 3) - 1 do
		local a = k * 1.05 + 0.5
		local base = V3(math.cos(a) * 13, 2.2, math.sin(a) * 13)
		for j = 0, 3 do
			local b = a + (j - 1.5) * 0.5
			leaf(m, base, V3(math.cos(b), 0.55, math.sin(b)), 7.5, 2.4, (j % 2 == 0) and LEAF or LEAF_D)
		end
	end
	-- РЕЛИКВИИ парят кольцом вокруг кроны: диски, маски, кольца
	orbit(m, crownAt + V3(0, 1, 0), 21, 9, 340, CFrame.Angles(rad(7), 0, rad(-5)), function(p, a, i)
		if i % 3 == 0 then
			hoop(m, p, 2.2, 0.8, GOLD, GOLD_L, METAL, CFrame.Angles(0, a, rad(90)), 14)
		elseif i % 3 == 1 then
			part(m, CYL, V3(0.9, 3.4, 3.4), CFrame.new(p) * CFrame.Angles(0, a, rad(90)), GOLD, METAL)
			part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(p), GOLD_L, NEON)
		else
			part(m, BALL, V3(2.6, 3.2, 1.4), CFrame.new(p) * CFrame.Angles(0, a, 0), GOLD_D, METAL)
			part(m, BALL, V3(1.0, 0.8, 0.6), CFrame.new(p + V3(0, 0.4, 0)), GOLD_L, NEON)
		end
	end)
	-- светляки
	speck(m, crownAt, 20, 10, 18, 0.7, { GOLD_L, C(255, 246, 180) }, 351, NEON)
	speck(m, V3(0, 14, 8), 12, 6, 8, 0.6, { GOLD_L }, 352, NEON)
	glow(mouth, C(255, 210, 120), 26, 1.4)
end

-- B. Лунная орхидея: гигантский светящийся цветок над тёмным прудом,
-- с него свисают нити-огоньки, вокруг парят споры.
local function MoonOrchid(m)
	local LEAF, LEAF_D, LEAF_V = C(30, 64, 54), C(20, 44, 40), C(96, 230, 220)
	local STEM, STEM_D = C(58, 110, 92), C(40, 80, 66)
	local PET, PET_L, PET_T = C(212, 246, 255), C(255, 255, 255), C(255, 96, 200)
	local CYAN, CYAN_D = C(120, 240, 255), C(60, 190, 230)
	local WATER = C(20, 34, 60)

	-- пруд: тёмное стекло с кольцом камней и светящейся кромкой тумана
	local pool = part(m, CYL, V3(0.8, 34, 34), CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, rad(90)), WATER, GLASS)
	pool.Transparency = 0.25
	pool.Reflectance = 0.1
	ring(m, V3(0, 1.0, 0), 17.4, 22, 3.0, { C(70, 78, 86), C(52, 58, 66), C(88, 96, 104) }, 401, PEBBLE, 0.4, 0.55)
	for i = 1, many(10, 4) do
		local r = Random.new(410 + i)
		local a = r:NextNumber(0, math.pi * 2)
		local d = r:NextNumber(6, 15)
		local pad = part(m, CYL, V3(0.4, r:NextNumber(3, 6), r:NextNumber(3, 6)), CFrame.new(math.cos(a) * d, 0.9, math.sin(a) * d) * CFrame.Angles(0, 0, rad(90)), LEAF_D, GRASS)
		pad.Transparency = 0
	end
	local mist = part(m, CYL, V3(0.6, 30, 30), CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, rad(90)), CYAN, NEON)
	mist.Transparency = 0.82

	-- РОЗЕТКА широких тёмных листьев с бирюзовыми жилками
	mound(m, 6, C(44, 40, 48), C(56, 52, 60), Enum.Material.Ground)
	local leaves = many(9, 5)
	for k = 0, leaves - 1 do
		local a = (k / leaves) * math.pi * 2
		local d = V3(math.cos(a), 0.35, math.sin(a))
		local pts = { V3(0, 3, 0), V3(math.cos(a) * 7, 6.5, math.sin(a) * 7), V3(math.cos(a) * 13, 6.8, math.sin(a) * 13), V3(math.cos(a) * 17, 4.6, math.sin(a) * 17) }
		for i = 1, 3 do
			local w = 6.5 - i * 1.4
			leaf(m, pts[i], pts[i + 1] - pts[i], (pts[i + 1] - pts[i]).Magnitude * 1.15, w, (k % 2 == 0) and LEAF or LEAF_D, GRASS)
		end
		for i = 1, 3 do
			local v = vein(m, pts[i] + V3(0, 0.7, 0), pts[i + 1] + V3(0, 0.7, 0), 0.5, LEAF_V, NEON)
			if v then v.Transparency = 0.2 end
		end
	end

	-- СТЕБЕЛЬ выгибается вперёд и вверх, на конце — цветок лицом к зрителю
	local stemPts = { V3(0, 3, 0), V3(0.5, 12, 1), V3(-0.5, 22, 4), V3(0.5, 31, 9), V3(0, 36, 13) }
	tube(m, stemPts, 3.0, 1.6, STEM, STEM_D, GRASS)
	-- бутоны по стеблю на коротких ножках
	for i = 2, 4 do
		local at = stemPts[i]
		local side = V3((i % 2 == 0) and 4 or -4, 1, 1)
		limb(m, at, at + side, 0.9, STEM_D, GRASS)
		local bud = part(m, BALL, V3(2.2, 3.6, 2.2), CFrame.new(at + side + V3(0, 1.4, 0)), PET, NEON)
		bud.Transparency = 0.2
		part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(at + side + V3(0, 0.2, 0)), STEM, GRASS)
	end

	-- ЦВЕТОК: одна рама, нормаль — локальный +Y, лицом вперёд-вверх
	local face = CFrame.new(stemPts[5] + V3(0, 1, 1)) * CFrame.Angles(rad(48), 0, 0)
	part(m, BALL, V3(4.6, 3.2, 4.6), face * CFrame.new(0, -1, 0), STEM, GRASS)
	-- три больших лепестка сверху, два боковых, губа снизу
	local function petal(ang, len, wid, col, dip)
		local p = part(m, BALL, V3(wid, 1.1, len), face * CFrame.Angles(0, -ang, rad(dip or -12)) * CFrame.new(0, 0, -len * 0.45), col, NEON)
		p.Transparency = 0.32
		local g = part(m, BALL, V3(wid * 0.92, 0.7, len * 0.92), face * CFrame.Angles(0, -ang, rad(dip or -12)) * CFrame.new(0, -0.5, -len * 0.45), CYAN_D, GLASS)
		g.Transparency = 0.55
		local v = rib(m, (face * CFrame.Angles(0, -ang, 0) * CFrame.new(0, 0.6, -len * 0.15)).Position,
			(face * CFrame.Angles(0, -ang, 0) * CFrame.new(0, 0.8, -len * 0.85)).Position, 0.5, CYAN, NEON)
		if v then v.Transparency = 0.1 end
	end
	petal(rad(90), 14, 8, PET, -16)
	petal(rad(30), 13, 7.2, PET_L, -12)
	petal(rad(150), 13, 7.2, PET_L, -12)
	petal(rad(-25), 12, 6.6, PET, -8)
	petal(rad(205), 12, 6.6, PET, -8)
	-- губа: розовая, чашей, с бахромой
	local lip = part(m, BALL, V3(7, 3.2, 9), face * CFrame.new(0, 0.6, 6.2) * CFrame.Angles(rad(22), 0, 0), PET_T, NEON)
	lip.Transparency = 0.1
	for k = -2, 2 do
		part(m, BALL, V3(1.4, 0.8, 3.0), face * CFrame.new(k * 1.6, 1.4, 9.8) * CFrame.Angles(rad(30), 0, 0), PET_T, NEON)
	end
	-- колонка и пыльца в горле
	part(m, BALL, V3(2.4, 2.4, 3.6), face * CFrame.new(0, 1.2, 0.8), C(255, 220, 90), NEON)
	speck(m, face.Position, 5, 3, 12, 0.5, { C(255, 240, 160), PET_L }, 421, NEON)

	-- НИТИ-ОГОНЬКИ свисают с цветка к воде, на концах капли света
	for k = 0, many(10, 5) - 1 do
		local a = k * 0.63
		local from = (face * CFrame.new(math.cos(a) * 5.5, -0.4, math.sin(a) * 5.5 + 1)).Position
		local len = 18 + (k % 3) * 5
		local pts = { from, from + V3(math.cos(a) * 1.5, -len * 0.5, math.sin(a) * 1.5 + 0.5), from + V3(math.cos(a) * 1.0, -len, math.sin(a) * 2.5) }
		tube(m, pts, 0.42, 0.32, CYAN_D, CYAN, NEON)
		for j = 1, many(4, 2) do
			local t = j / 4
			local b = part(m, BALL, V3(0.9, 1.3, 0.9), CFrame.new(pts[1]:Lerp(pts[3], t) + V3(0, -0.2, 0)), CYAN, NEON)
			b.Transparency = 0.1
		end
		part(m, BALL, V3(1.8, 2.6, 1.8), CFrame.new(pts[3] + V3(0, -1, 0)), PET_L, NEON)
	end
	-- СПОРЫ в воздухе и глубокий бирюзовый свет
	speck(m, V3(0, 24, 8), 16, 12, 26, 0.55, { CYAN, PET_L, PET_T }, 431, NEON)
	glow(lip, C(150, 240, 255), 30, 1.5)
end

Secrets.list[3] = {
	{ id = "IdolTree", name = "Idol of the Jungle", ru = "Идол джунглей", build = IdolTree },
	{ id = "MoonOrchid", name = "Moon Orchid", ru = "Лунная орхидея", build = MoonOrchid },
}

----------------------------------------------------------------
-- 4 · ОКЕАН
----------------------------------------------------------------
-- A. Клад кракена: раскрытый сундук в кораллах, золото и самоцветы
-- сыплются наружу, щупальце обвивает сундук, рядом якорь на цепи.
local function SunkenTreasure(m)
	local WOOD_, WOOD_D = C(96, 66, 42), C(66, 44, 30)
	local GOLD, GOLD_L, GOLD_D = C(244, 196, 80), C(255, 232, 150), C(180, 132, 46)
	local CORAL, CORAL2, CORAL3 = C(250, 110, 120), C(255, 160, 80), C(190, 90, 220)
	local TENT, TENT_D, SUCK = C(96, 40, 110), C(66, 26, 80), C(236, 200, 220)
	local IRON, IRON_D = C(74, 80, 92), C(48, 52, 62)
	local SANDC, SANDD = C(214, 196, 150), C(186, 168, 124)
	local GEM = { C(90, 220, 255), C(255, 90, 120), C(120, 255, 140), C(200, 120, 255) }

	mound(m, 15, SANDC, SANDD, SAND)
	ring(m, V3(0, 1.6, 0), 13, 16, 2.2, { C(150, 146, 140), C(184, 180, 170) }, 451, PEBBLE, 0.4, 0.5)

	-- СУНДУК: крупный, наклонён к зрителю, крышка откинута назад,
	-- кованые полосы, замок; вырос в полтора раза после первого взгляда —
	-- на насыпи в тридцать студов он читался шкатулкой.
	local box = CFrame.new(0, 9, 0) * CFrame.Angles(rad(6), rad(-12), rad(3))
	part(m, BLOCK, V3(24, 13, 15), box, WOOD_, WOOD)
	part(m, BALL, V3(24.8, 13.6, 15.8), box, WOOD_D, WOOD)
	for k = -1, 1 do
		part(m, BLOCK, V3(2.0, 13.8, 15.8), box * CFrame.new(k * 8.4, 0, 0), GOLD_D, METAL)
		for j = -1, 1, 2 do
			part(m, BALL, V3(1.4, 1.4, 0.9), box * CFrame.new(k * 8.4, j * 4.4, 8.0), GOLD_L, METAL)
		end
	end
	part(m, BLOCK, V3(24.8, 1.8, 15.8), box * CFrame.new(0, -6.0, 0), GOLD_D, METAL)
	part(m, BLOCK, V3(4.2, 4.2, 1.4), box * CFrame.new(0, 1.0, 8.2), GOLD, METAL)
	part(m, BALL, V3(2.0, 2.4, 1.2), box * CFrame.new(0, 0.4, 9.0), IRON_D, METAL)
	-- крышка: полубочка, откинута назад на 115°
	local lid = box * CFrame.new(0, 6.5, -7.5) * CFrame.Angles(rad(-115), 0, 0) * CFrame.new(0, 0, -7.5)
	part(m, CYL, V3(24, 15, 15), lid * CFrame.Angles(0, 0, rad(90)), WOOD_, WOOD)
	part(m, BLOCK, V3(24.4, 7.6, 15.4), lid * CFrame.new(0, -3.8, 0), WOOD_D, WOOD)
	for k = -1, 1 do
		part(m, CYL, V3(2.0, 15.6, 15.6), lid * CFrame.new(k * 8.4, 0, 0) * CFrame.Angles(0, 0, rad(90)), GOLD_D, METAL)
	end
	-- ЗОЛОТО: горка монет внутри, россыпь наружу, кубки и корона
	local r = Random.new(460)
	part(m, BALL, V3(20, 8, 12.6), box * CFrame.new(0, 5.4, 0), GOLD, METAL)
	part(m, BALL, V3(13, 6, 9), box * CFrame.new(2, 8.6, 0.6), GOLD_L, METAL)
	part(m, BALL, V3(9, 4.6, 7), box * CFrame.new(-6, 7.4, 2), GOLD, METAL)
	-- ЖЕМЧУЖИНА в раскрытой раковине рядом с сундуком
	local clam = CFrame.new(16, 4, 9) * CFrame.Angles(0, rad(-40), 0)
	part(m, BALL, V3(11, 4, 9), clam * CFrame.new(0, 0, 0), C(230, 216, 200), Enum.Material.SmoothPlastic)
	part(m, BALL, V3(11, 4, 9), clam * CFrame.new(0, 3.2, -3.4) * CFrame.Angles(rad(-55), 0, 0), C(244, 232, 220), Enum.Material.SmoothPlastic)
	for j = -2, 2 do
		rib(m, (clam * CFrame.new(j * 1.8, 1.6, 0.5)).Position, (clam * CFrame.new(j * 2.3, 2.2, 4.2)).Position, 0.6, C(210, 196, 180), Enum.Material.SmoothPlastic)
	end
	local pearl = part(m, BALL, V3(4.6, 4.6, 4.6), clam * CFrame.new(0, 3.4, 0.8), C(250, 240, 250), Enum.Material.SmoothPlastic)
	pearl.Reflectance = 0.25
	part(m, BALL, V3(1.4, 1.0, 1.4), clam * CFrame.new(-0.9, 5.2, 0.2), C(255, 255, 255), NEON)
	for i = 1, many(48, 16) do
		local a = r:NextNumber(0, math.pi * 2)
		local d = r:NextNumber(0, 1)
		local inside = i <= 24
		local p
		if inside then
			p = box * CFrame.new(math.cos(a) * d * 9, 8.6 + r:NextNumber(0, 2.8), math.sin(a) * d * 6)
		else
			p = CFrame.new(math.cos(a) * (13 + d * 7), 2.2 + r:NextNumber(0, 0.6), math.sin(a) * (10 + d * 7))
		end
		part(m, CYL, V3(0.35, 1.6, 1.6), p * CFrame.Angles(r:NextNumber(0, 1), r:NextNumber(0, 3), rad(90) + r:NextNumber(-0.6, 0.6)), (i % 3 == 0) and GOLD_L or GOLD, METAL)
	end
	for i = 1, many(10, 5) do
		local a = r:NextNumber(0, math.pi * 2)
		local p = V3(math.cos(a) * r:NextNumber(9, 16), 2.6, math.sin(a) * r:NextNumber(7, 14))
		crystal(m, p, V3(r:NextNumber(-0.4, 0.4), 1, r:NextNumber(-0.4, 0.4)), r:NextNumber(2.4, 4.4), r:NextNumber(1.0, 1.8), GEM[(i % #GEM) + 1], GLASS)
	end
	-- кубок и корона на золоте
	part(m, CYL, V3(0.8, 4.2, 4.2), box * CFrame.new(-6, 10.0, 2) * CFrame.Angles(0, 0, rad(90)), GOLD_D, METAL)
	part(m, CYL, V3(4.0, 1.2, 1.2), box * CFrame.new(-6, 12.4, 2) * CFrame.Angles(0, 0, rad(90)), GOLD, METAL)
	part(m, BALL, V3(4.4, 3.6, 4.4), box * CFrame.new(-6, 15.0, 2), GOLD_L, METAL)
	hoop(m, (box * CFrame.new(6, 12.4, -1)).Position, 3.2, 1.4, GOLD, GOLD_L, METAL, nil, 16)
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		part(m, BALL, V3(1.2, 3.0, 1.2), box * CFrame.new(6 + math.cos(a) * 3.2, 13.9, -1 + math.sin(a) * 3.2), GOLD, METAL)
		part(m, BALL, V3(1.0, 1.0, 1.0), box * CFrame.new(6 + math.cos(a) * 3.2, 15.5, -1 + math.sin(a) * 3.2), GEM[(k % #GEM) + 1], NEON)
	end
	-- ЩУПАЛЬЦЕ КРАКЕНА из песка обвивает сундук: тёмно-лиловое, толстое
	-- у корня, крупные бледные присоски двумя рядами по брюшной стороне
	local tp = { V3(20, 1, 12), V3(17, 5, 7), V3(12, 11, 3), V3(6, 18, -2), V3(-2, 23, -5), V3(-10, 21, -2), V3(-16, 15, 4), V3(-19, 8, 11), V3(-18, 3, 17) }
	tube(m, tp, 8.4, 2.0, TENT_D, TENT, Enum.Material.SmoothPlastic)
	for i = 1, #tp - 1 do
		local d = 8.4 - (i - 1) / (#tp - 2) * 6.0
		for j = 0, many(3, 2) - 1 do
			local t = (j + 0.5) / 3
			local p = tp[i]:Lerp(tp[i + 1], t)
			local dir = (tp[i + 1] - tp[i]).Unit
			local out = V3(-p.X, 0.3, -p.Z).Unit   -- присоски внутрь, к сундуку
			local side = dir:Cross(out).Unit
			for _, sd in ipairs({ -1, 1 }) do
				local q = p + out * d * 0.42 + side * sd * d * 0.22
				part(m, BALL, V3(d * 0.34, d * 0.34, d * 0.16), CFrame.lookAt(q, q + out), SUCK, Enum.Material.SmoothPlastic)
				part(m, BALL, V3(d * 0.18, d * 0.18, d * 0.1), CFrame.lookAt(q + out * d * 0.06, q + out), TENT_D, Enum.Material.SmoothPlastic)
			end
		end
	end
	-- ЯКОРЬ на цепи, наполовину в песке
	local anc = CFrame.new(-16, 4, -6) * CFrame.Angles(rad(20), rad(30), rad(-70))
	part(m, CYL, V3(12, 1.8, 1.8), anc * CFrame.Angles(0, 0, rad(90)), IRON, METAL)
	part(m, CYL, V3(9, 1.6, 1.6), anc * CFrame.new(0, -5, 0), IRON, METAL)
	for _, s in ipairs({ -1, 1 }) do
		tube(m, { (anc * CFrame.new(0, -5, 0)).Position, (anc * CFrame.new(s * 3.5, -4.2, 0)).Position, (anc * CFrame.new(s * 4.6, -1.5, 0)).Position }, 1.6, 1.0, IRON_D, IRON, METAL)
	end
	hoop(m, (anc * CFrame.new(0, 6.6, 0)).Position, 1.6, 0.8, IRON, IRON_D, METAL, anc.Rotation * CFrame.Angles(rad(90), 0, 0), 12)
	for i = 0, many(9, 4) do
		local p = (anc * CFrame.new(0, 7.4, 0)).Position:Lerp(V3(-8, 6.6, -14), i / 9)
		hoop(m, p, 0.9, 0.5, IRON_D, IRON, METAL, CFrame.Angles(rad(90 * (i % 2)), rad(35), 0), 10)
	end
	-- КОРАЛЛЫ и водоросли по бортам и вокруг
	local function branchCoral(at, col, h, seed)
		local rr = Random.new(seed)
		for k = 1, many(5, 3) do
			local a = rr:NextNumber(0, math.pi * 2)
			local top = at + V3(math.cos(a) * rr:NextNumber(1, 3), h * rr:NextNumber(0.6, 1), math.sin(a) * rr:NextNumber(1, 3))
			tube(m, { at, at:Lerp(top, 0.5) + V3(rr:NextNumber(-1, 1), 0, rr:NextNumber(-1, 1)), top }, 1.4, 0.7, col, col, Enum.Material.SmoothPlastic)
			part(m, BALL, V3(1.2, 1.2, 1.2), CFrame.new(top), col, Enum.Material.SmoothPlastic)
		end
	end
	branchCoral(V3(11, 2, -6), CORAL, 7, 470)
	branchCoral(V3(-7, 2, 9), CORAL2, 6, 471)
	branchCoral(V3(-14, 2, 2), CORAL3, 5, 472)
	branchCoral(V3(6, 12, -6), CORAL, 4, 473)
	for i = 1, many(7, 3) do
		local rr = Random.new(480 + i)
		local a = rr:NextNumber(0, math.pi * 2)
		local base = V3(math.cos(a) * rr:NextNumber(12, 16), 1.5, math.sin(a) * rr:NextNumber(12, 16))
		local pts = { base }
		for j = 1, 4 do pts[#pts + 1] = base + V3(math.sin(j * 1.3 + i) * 1.6, j * 4.2, math.cos(j * 0.9 + i) * 1.4) end
		tube(m, pts, 1.6, 0.9, C(40, 120, 80), C(60, 150, 96), GRASS)
	end
	-- пузыри и мерцание монет
	speck(m, V3(0, 18, 0), 14, 12, 22, 0.8, { C(210, 240, 255) }, 491, GLASS)
	speck(m, V3(0, 8, 2), 10, 5, 10, 0.6, { GOLD_L }, 492, NEON)
	local lamp = part(m, BALL, V3(2, 2, 2), box * CFrame.new(0, 6, 0), GOLD_L, NEON)
	glow(lamp, C(255, 214, 120), 28, 1.5)
end

-- B. Медуза-корона: огромный стеклянный купол над коралловой скалой,
-- светящиеся щупальца до дна, корона из шипов, пузыри.
local function AuroraJelly(m)
	local BELL, BELL_IN, RIM = C(150, 120, 255), C(255, 120, 200), C(120, 230, 255)
	local TENT, TENT_L = C(255, 150, 230), C(200, 240, 255)
	local ROCK, ROCK_D, ROCK_L = C(80, 92, 110), C(56, 64, 78), C(110, 124, 146)
	local CORAL, CORAL2 = C(255, 130, 140), C(255, 190, 90)

	mound(m, 13, C(196, 184, 150), C(214, 202, 168), SAND)
	-- СКАЛА, за которую медуза «зацепилась»: три валуна ступенями
	stone(m, CFrame.new(0, 4.5, 0) * CFrame.Angles(0, rad(20), 0), V3(16, 9, 14), ROCK, SLATE)
	stone(m, CFrame.new(5, 10, -2) * CFrame.Angles(rad(8), rad(-15), 0), V3(10, 7, 9), ROCK_L, SLATE)
	stone(m, CFrame.new(-6, 9, 4) * CFrame.Angles(0, rad(40), rad(-6)), V3(9, 6, 8), ROCK_D, SLATE)
	ring(m, V3(0, 1.6, 0), 11, 14, 2.6, { ROCK_D, ROCK, CORAL2 }, 501, PEBBLE, 0.6, 0.6)
	for k = 1, many(6, 3) do
		local a = k * 1.05
		part(m, BALL, V3(3.2, 2.6, 3.2), CFrame.new(math.cos(a) * 9.5, 3.4, math.sin(a) * 9.5), (k % 2 == 0) and CORAL or CORAL2, Enum.Material.SmoothPlastic)
		for j = 1, many(4, 2) do
			local b = a + j * 0.7
			part(m, BALL, V3(0.9, 2.6, 0.9), CFrame.new(math.cos(a) * 9.5 + math.cos(b) * 1.2, 5.2, math.sin(a) * 9.5 + math.sin(b) * 1.2), (k % 2 == 0) and CORAL or CORAL2, Enum.Material.SmoothPlastic)
		end
	end

	-- КУПОЛ: три вложенных полусферы — стекло снаружи, розовый свет
	-- внутри, тёмный «желудок» в середине
	local bc = V3(0, 40, 0)
	local outer = part(m, BALL, V3(34, 26, 34), CFrame.new(bc), BELL, GLASS)
	outer.Transparency = 0.45
	outer.Reflectance = 0.05
	local inner = part(m, BALL, V3(27, 20, 27), CFrame.new(bc - V3(0, 1, 0)), BELL_IN, NEON)
	inner.Transparency = 0.55
	local core = part(m, BALL, V3(14, 10, 14), CFrame.new(bc - V3(0, 3, 0)), C(120, 40, 160), NEON)
	core.Transparency = 0.3
	-- четыре «подковы» гонад, как у настоящей медузы
	for k = 0, 3 do
		local a = k * math.pi / 2 + 0.4
		hoop(m, bc + V3(math.cos(a) * 5, -2, math.sin(a) * 5), 3.2, 1.4, RIM, TENT, NEON, CFrame.Angles(rad(90), a, 0), 12)
	end
	-- БАХРОМА по кромке купола: волнистая юбка из долек, бирюзовая кромка
	local n = many(28, 12)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		local d = 16.4
		local p = bc + V3(math.cos(a) * d, -9 + ((k % 2 == 0) and 0.8 or -0.4), math.sin(a) * d)
		local fr = part(m, BALL, V3(4.4, 5.2, 2.6), CFrame.new(p) * CFrame.Angles(0, -a, rad(18)), (k % 2 == 0) and BELL or RIM, GLASS)
		fr.Transparency = 0.35
	end
	hoop(m, bc + V3(0, -10.2, 0), 15.6, 1.1, RIM, TENT_L, NEON, nil, 36)
	-- КОРОНА из светящихся шипов на макушке
	for k = 0, many(8, 5) - 1 do
		local a = (k / 8) * math.pi * 2
		local base = bc + V3(math.cos(a) * 6, 11.4, math.sin(a) * 6)
		local tip = base + V3(math.cos(a) * 3.6, 7 + (k % 2) * 2.4, math.sin(a) * 3.6)
		tube(m, { base, tip }, 2.2, 0.6, RIM, TENT_L, NEON)
		part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(tip), C(255, 255, 255), NEON)
	end
	part(m, BALL, V3(6, 4, 6), CFrame.new(bc + V3(0, 12.4, 0)), BELL_IN, NEON)
	-- ЩУПАЛЬЦА: восемь длинных до дна с бусинами света, четыре ротовых
	-- лопасти толще и рифлёные
	for k = 0, many(10, 6) - 1 do
		local a = (k / 10) * math.pi * 2 + 0.15
		local r = Random.new(520 + k)
		local from = bc + V3(math.cos(a) * 13, -9, math.sin(a) * 13)
		local pts = { from }
		local x, z = from.X, from.Z
		for j = 1, 6 do
			x = x + math.sin(j * 1.1 + k) * 2.2 + math.cos(a) * 0.8
			z = z + math.cos(j * 0.8 + k) * 2.2 + math.sin(a) * 0.8
			pts[#pts + 1] = V3(x, from.Y - j * 5.2 + r:NextNumber(-0.6, 0.6), z)
		end
		tube(m, pts, 1.3, 0.5, TENT, TENT_L, NEON)
		for j = 2, #pts do
			local b = part(m, BALL, V3(1.3, 1.3, 1.3), CFrame.new(pts[j]), (j % 2 == 0) and RIM or C(255, 255, 255), NEON)
			b.Transparency = 0.05
		end
	end
	for k = 0, 3 do
		local a = k * math.pi / 2 + 0.8
		local from = bc + V3(math.cos(a) * 5, -10, math.sin(a) * 5)
		local pts = { from, from + V3(math.cos(a) * 3, -7, math.sin(a) * 3), from + V3(math.cos(a) * 2, -15, math.sin(a) * 5), from + V3(math.cos(a) * 5, -21, math.sin(a) * 3) }
		tube(m, pts, 3.4, 1.4, BELL_IN, TENT, NEON)
		for j = 1, 3 do
			for t = 0.2, 0.8, 0.3 do
				local p = pts[j]:Lerp(pts[j + 1], t)
				local fr = part(m, BALL, V3(3.0, 1.2, 2.0), CFrame.new(p + V3(math.cos(a + j) * 1.4, 0, math.sin(a + j) * 1.4)) * CFrame.Angles(0, a + j, rad(25)), TENT, NEON)
				fr.Transparency = 0.25
			end
		end
	end
	-- ПУЗЫРИ поднимаются из-под купола, мелкие светлячки-планктон
	speck(m, bc + V3(0, 6, 0), 20, 14, 24, 1.1, { C(220, 240, 255) }, 531, GLASS)
	speck(m, bc - V3(0, 14, 0), 18, 12, 20, 0.5, { TENT_L, RIM }, 532, NEON)
	glow(core, C(220, 140, 255), 34, 1.6)
end

Secrets.list[4] = {
	{ id = "SunkenTreasure", name = "Kraken's Hoard", ru = "Клад кракена", build = SunkenTreasure },
	{ id = "AuroraJelly", name = "Crown Jelly", ru = "Медуза-корона", build = AuroraJelly },
}

----------------------------------------------------------------
-- 5 · САКУРА
----------------------------------------------------------------
-- A. Драконья сакура: ствол — тело дракона, коль­цами поднимающееся
-- вверх, голова с рогами и усами на вершине, грива и хребет из цветов,
-- фонарики на рогах, лепестки в воздухе.
local function DragonSakura(m)
	local SCALE, SCALE_D, SCALE_L = C(84, 56, 44), C(58, 38, 30), C(120, 84, 60)
	local BELLY = C(196, 170, 130)
	local PINK, PINK_D, PINK_L = C(255, 170, 200), C(232, 120, 168), C(255, 214, 230)
	local GOLD, RED = C(250, 200, 90), C(224, 60, 60)
	local EYE = C(255, 236, 120)
	local ROCK, ROCK_D = C(150, 146, 140), C(108, 104, 100)

	mound(m, 13, C(196, 176, 150), C(214, 196, 168), SAND)
	-- сад камней: гравий кольцами и три камня
	for i = 0, 4 do
		part(m, CYL, V3(0.14, 30 - i * 5, 30 - i * 5), CFrame.new(0, 0.9 + i * 0.05, 0) * CFrame.Angles(0, 0, rad(90)), (i % 2 == 0) and C(214, 206, 190) or C(198, 190, 172), SAND)
	end
	stone(m, CFrame.new(11, 3.2, 8) * CFrame.Angles(0, rad(30), rad(-8)), V3(6, 4.6, 5), ROCK, SLATE)
	stone(m, CFrame.new(-12, 2.6, 6) * CFrame.Angles(0, rad(-20), 0), V3(4.6, 3.4, 4), ROCK_D, SLATE)

	-- ТЕЛО: спираль вверх, полтора оборота, толще у земли
	local body = {}
	local turns, n = 1.6, 22
	for i = 0, n do
		local t = i / n
		local a = t * turns * math.pi * 2 + 1.2
		local rr = 9 - t * 6.5
		body[#body + 1] = V3(math.cos(a) * rr, 2 + t * 40, math.sin(a) * rr)
	end
	tube(m, body, 8.4, 3.6, SCALE, SCALE_D, Enum.Material.SmoothPlastic)
	-- брюшные пластины и чешуя по спине
	for i = 1, #body - 1 do
		local t = (i - 1) / (n - 1)
		local d = 8.4 - t * 4.8
		local p = body[i]:Lerp(body[i + 1], 0.5)
		local dir = (body[i + 1] - body[i]).Unit
		local out = V3(-p.X, 0, -p.Z).Unit   -- к оси спирали — брюхо внутрь, хребет наружу
		local plate = part(m, BALL, V3(d * 0.7, d * 0.28, (body[i + 1] - body[i]).Magnitude * 1.1), CFrame.lookAt(p + out * d * 0.36, p + out * d * 0.36 + dir), BELLY, Enum.Material.SmoothPlastic)
		if i % 2 == 0 then
			for k = -1, 1 do
				local sp = p - out * d * 0.4 + V3(0, d * 0.1, 0) + dir * (k * (body[i + 1] - body[i]).Magnitude * 0.3)
				part(m, BALL, V3(d * 0.34, d * 0.34, d * 0.2), CFrame.lookAt(sp, sp - out) * CFrame.Angles(0, 0, rad(30)), SCALE_L, Enum.Material.SmoothPlastic)
			end
		end
		-- хребет: цветущие кисти торчат наружу, как гребень
		if i % 3 == 0 and i > 2 then
			local top = p - out * (d * 0.5) + V3(0, d * 0.3, 0)
			foliage(m, top - out * 1.5, 3.2 + d * 0.15, 2.4 + d * 0.1, { PINK, PINK_D, PINK_L }, 3, 7, 2.2, 1.6, 500 + i)
		end
	end
	-- четыре лапы с когтями: две у земли, две на середине
	for k, seg in ipairs({ 3, 5, 11, 13 }) do
		local p = body[seg]
		local side = (k % 2 == 0) and 1 or -1
		local out = V3(p.X, 0, p.Z).Unit
		local root = p + out * 2 + V3(0, -1, 0)
		local elbow = root + out * 4 + V3(0, -1.5, 0) + V3(-out.Z, 0, out.X) * side * 2
		local paw = elbow + out * 3 + V3(0, -3.5, 0)
		if seg <= 5 then paw = V3(paw.X, 2.6, paw.Z) end
		tube(m, { root, elbow, paw }, 3.2, 2.0, SCALE_D, SCALE, Enum.Material.SmoothPlastic)
		for c = -1, 1 do
			local claw = paw + out * 1.6 + V3(-out.Z, 0, out.X) * c * 1.1
			tube(m, { paw, claw + V3(0, -0.6, 0) }, 1.0, 0.3, GOLD, GOLD, METAL)
		end
	end
	-- ГОЛОВА на вершине, смотрит вперёд (+Z) и чуть вниз
	local neck = body[#body]
	local hp = neck + V3(0, 3, 4)
	local head = CFrame.new(hp) * CFrame.Angles(rad(-14), 0, 0)
	part(m, BALL, V3(9, 7.5, 12), head, SCALE, Enum.Material.SmoothPlastic)
	part(m, BALL, V3(6.4, 4.4, 9), head * CFrame.new(0, -1.2, 5), SCALE_L, Enum.Material.SmoothPlastic)   -- морда
	part(m, BALL, V3(6.6, 2.2, 8), head * CFrame.new(0, -3.2, 4.6), BELLY, Enum.Material.SmoothPlastic)     -- нижняя челюсть
	part(m, BALL, V3(4, 1.6, 4), head * CFrame.new(0, -2.0, 7.6), C(200, 60, 80), Enum.Material.SmoothPlastic) -- язык/пасть
	for _, sd in ipairs({ -1, 1 }) do
		part(m, BALL, V3(2.2, 2.0, 1.4), head * CFrame.new(sd * 2.8, 1.6, 4.6), EYE, NEON)
		part(m, BALL, V3(1.0, 1.2, 0.8), head * CFrame.new(sd * 2.8, 1.6, 5.3), C(20, 16, 20), Enum.Material.SmoothPlastic)
		part(m, BALL, V3(1.2, 1.2, 1.2), head * CFrame.new(sd * 2.2, -1.0, 9.4), SCALE_D, Enum.Material.SmoothPlastic) -- ноздри
		-- рога назад-вверх, ветвистые, как у оленя
		local h0 = (head * CFrame.new(sd * 3, 3.2, -1)).Position
		local h1 = h0 + V3(sd * 2.5, 5, -4)
		local h2 = h1 + V3(sd * 1.5, 5.5, -2)
		tube(m, { h0, h1, h2 }, 2.0, 0.8, SCALE_D, SCALE, Enum.Material.SmoothPlastic)
		tube(m, { h1, h1 + V3(sd * 3.5, 2.5, 1.5) }, 1.2, 0.5, SCALE_D, SCALE, Enum.Material.SmoothPlastic)
		-- фонарик на кончике рога
		local lp = h2 + V3(0, -3, 0)
		limb(m, h2, lp + V3(0, 0.6, 0), 0.3, GOLD, METAL)
		part(m, BALL, V3(2.8, 3.6, 2.8), CFrame.new(lp - V3(0, 1.4, 0)), RED, NEON)
		part(m, CYL, V3(0.5, 2.2, 2.2), CFrame.new(lp + V3(0, 0.6, 0)) * CFrame.Angles(0, 0, rad(90)), GOLD, METAL)
		part(m, CYL, V3(0.5, 2.2, 2.2), CFrame.new(lp - V3(0, 3.4, 0)) * CFrame.Angles(0, 0, rad(90)), GOLD, METAL)
		-- усы: длинные, волной вперёд
		local w0 = (head * CFrame.new(sd * 2.6, -1.4, 7.6)).Position
		tube(m, { w0, w0 + V3(sd * 4, -1, 4), w0 + V3(sd * 9, 1, 6), w0 + V3(sd * 13, -2, 5) }, 0.7, 0.3, GOLD, GOLD, METAL)
	end
	-- ГРИВА: облако цветов от затылка по шее
	foliage(m, neck + V3(0, 3.5, -2), 9, 6, { PINK, PINK_L, PINK_D }, 8, 22, 3.0, 2.2, 520)
	foliage(m, body[#body - 3] + V3(0, 3, 0), 7, 4.5, { PINK_D, PINK, PINK_L }, 6, 16, 2.8, 2.0, 521)
	-- лепестки в воздухе и на гравии
	speck(m, V3(0, 26, 4), 22, 16, 30, 0.9, { PINK, PINK_L }, 531, FABRIC)
	for i = 1, many(14, 6) do
		local r = Random.new(540 + i)
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(4, 15)
		part(m, BALL, V3(1.6, 0.3, 1.1), CFrame.new(math.cos(a) * d, 1.35, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0), PINK, FABRIC)
	end
	local lamp = part(m, BALL, V3(1, 1, 1), head * CFrame.new(0, -1, 6), RED, NEON)
	lamp.Transparency = 1
	glow(lamp, C(255, 170, 200), 26, 1.2)
end

-- B. Святилище кицунэ: плакучая сакура над красным святилищем, тории,
-- две каменные лисы, каменные фонари и синие огни-кицунэби в воздухе.
local function FoxShrine(m)
	local RED, RED_D = C(196, 40, 40), C(140, 26, 26)
	local BLACK = C(34, 30, 34)
	local STONE_, STONE_D = C(160, 158, 150), C(112, 110, 104)
	local BARK, BARK_D = C(76, 56, 48), C(52, 38, 32)
	local PINK, PINK_D, PINK_L = C(255, 178, 204), C(236, 128, 170), C(255, 220, 236)
	local FOX = C(210, 226, 236)
	local FIRE, FIRE_C = C(100, 200, 255), C(220, 248, 255)
	local PAPER, ROPE = C(250, 246, 232), C(220, 196, 140)

	mound(m, 14, C(180, 170, 150), C(200, 190, 168), SAND)
	-- каменные плиты дорожки к святилищу
	for i = 0, 4 do
		part(m, BLOCK, V3(4.6, 0.5, 3.4), CFrame.new(0, 1.2, 14 - i * 3.6) * CFrame.Angles(0, rad((i % 2) * 6 - 3), 0), (i % 2 == 0) and STONE_ or STONE_D, SLATE)
	end
	-- ТОРИИ: два столба, две перекладины, верхняя с загнутыми концами
	for _, sd in ipairs({ -1, 1 }) do
		part(m, CYL, V3(17, 2.2, 2.2), CFrame.new(sd * 6.5, 9.5, 12) * CFrame.Angles(0, 0, rad(90)), RED, Enum.Material.SmoothPlastic)
		part(m, CYL, V3(1.2, 3.0, 3.0), CFrame.new(sd * 6.5, 1.6, 12) * CFrame.Angles(0, 0, rad(90)), BLACK, SLATE)
	end
	part(m, BLOCK, V3(16, 1.2, 1.6), CFrame.new(0, 15.4, 12), RED, Enum.Material.SmoothPlastic)
	part(m, BLOCK, V3(19, 1.6, 2.0), CFrame.new(0, 18, 12), BLACK, Enum.Material.SmoothPlastic)
	for _, sd in ipairs({ -1, 1 }) do
		part(m, BLOCK, V3(3.2, 1.6, 2.0), CFrame.new(sd * 10.4, 18.6, 12) * CFrame.Angles(0, 0, rad(sd * 16)), BLACK, Enum.Material.SmoothPlastic)
	end
	part(m, BLOCK, V3(2.2, 2.6, 0.8), CFrame.new(0, 16.8, 12), BLACK, Enum.Material.SmoothPlastic)
	-- симэнава с бумажными зигзагами между столбами
	tube(m, { V3(-6.5, 14.4, 12.8), V3(-3, 13.6, 12.8), V3(0, 13.4, 12.8), V3(3, 13.6, 12.8), V3(6.5, 14.4, 12.8) }, 1.0, 1.0, ROPE, C(200, 176, 120), Enum.Material.SmoothPlastic)
	for k = -2, 2 do
		part(m, BLOCK, V3(1.2, 2.6, 0.2), CFrame.new(k * 2.6, 12.2, 12.9) * CFrame.Angles(0, 0, rad(k * 6)), PAPER, Enum.Material.SmoothPlastic)
	end
	-- СВЯТИЛИЩЕ: красный домик на каменном постаменте с изогнутой крышей
	part(m, BLOCK, V3(12, 2.2, 9), CFrame.new(0, 2.6, -2), STONE_, SLATE)
	part(m, BLOCK, V3(8, 6, 6), CFrame.new(0, 6.7, -2), RED, Enum.Material.SmoothPlastic)
	part(m, BLOCK, V3(2.6, 3.6, 0.4), CFrame.new(0, 6.2, 1.1), BLACK, Enum.Material.SmoothPlastic)
	part(m, BLOCK, V3(9.4, 0.8, 7.4), CFrame.new(0, 9.9, -2), BLACK, Enum.Material.SmoothPlastic)
	for _, sd in ipairs({ -1, 1 }) do
		part(m, BLOCK, V3(6.6, 0.8, 9.2), CFrame.new(sd * 3.2, 12.0, -2) * CFrame.Angles(0, 0, rad(-sd * 34)), RED_D, Enum.Material.SmoothPlastic)
		part(m, BLOCK, V3(1.6, 0.9, 9.6), CFrame.new(sd * 6.6, 10.4, -2) * CFrame.Angles(0, 0, rad(sd * 10)), BLACK, Enum.Material.SmoothPlastic)
	end
	part(m, BLOCK, V3(1.2, 1.0, 9.8), CFrame.new(0, 13.9, -2), BLACK, Enum.Material.SmoothPlastic)
	-- две ЛИСЫ на пьедесталах по бокам дорожки, красные ошейники
	for _, sd in ipairs({ -1, 1 }) do
		local base = CFrame.new(sd * 6.5, 0, 5)
		part(m, BLOCK, V3(3.6, 2.4, 3.6), base * CFrame.new(0, 2.4, 0), STONE_D, SLATE)
		part(m, BALL, V3(2.4, 3.4, 3.2), base * CFrame.new(0, 5.2, 0.2), FOX, Enum.Material.SmoothPlastic)    -- туловище сидя
		part(m, BALL, V3(2.0, 2.0, 2.4), base * CFrame.new(0, 7.4, 0.8), FOX, Enum.Material.SmoothPlastic)    -- голова
		part(m, BALL, V3(1.1, 0.9, 1.6), base * CFrame.new(0, 7.0, 2.0), FOX, Enum.Material.SmoothPlastic)    -- морда
		for _, e in ipairs({ -1, 1 }) do
			part(m, BALL, V3(0.7, 1.3, 0.5), base * CFrame.new(e * 0.7, 8.6, 0.6) * CFrame.Angles(0, 0, rad(-e * 15)), FOX, Enum.Material.SmoothPlastic)
			part(m, BALL, V3(0.35, 0.35, 0.35), base * CFrame.new(e * 0.5, 7.6, 1.8), BLACK, Enum.Material.SmoothPlastic)
		end
		part(m, BALL, V3(2.2, 0.8, 0.9), base * CFrame.new(0, 6.5, 1.2), RED, FABRIC)                              -- ошейник
		part(m, BALL, V3(1.2, 1.2, 3.6), base * CFrame.new(sd * 0.9, 4.4, -1.2) * CFrame.Angles(rad(30), 0, 0), FOX, Enum.Material.SmoothPlastic) -- хвост
	end
	-- каменные ФОНАРИ с горящими окнами по обе стороны тории
	for _, sd in ipairs({ -1, 1 }) do
		local b = CFrame.new(sd * 12, 0, 10)
		part(m, BLOCK, V3(3.4, 1.4, 3.4), b * CFrame.new(0, 1.9, 0), STONE_D, SLATE)
		part(m, CYL, V3(6, 1.6, 1.6), b * CFrame.new(0, 5.6, 0) * CFrame.Angles(0, 0, rad(90)), STONE_, SLATE)
		part(m, BLOCK, V3(3.0, 3.0, 3.0), b * CFrame.new(0, 10.1, 0), STONE_, SLATE)
		local win = part(m, BLOCK, V3(3.2, 1.8, 3.2), b * CFrame.new(0, 10.1, 0), C(255, 220, 140), NEON)
		win.Transparency = 0.15
		part(m, BLOCK, V3(4.6, 0.8, 4.6), b * CFrame.new(0, 12.0, 0), STONE_D, SLATE)
		part(m, BALL, V3(1.4, 1.4, 1.4), b * CFrame.new(0, 12.9, 0), STONE_, SLATE)
	end
	-- ПЛАКУЧАЯ САКУРА позади святилища: кривой ствол, ветви вверх и вниз
	local tp = { V3(0, 2, -9), V3(1.5, 10, -9), V3(-1, 19, -8), V3(1, 27, -7), V3(0, 31, -6) }
	tube(m, tp, 6.4, 3.0, BARK, BARK_D, WOOD)
	for k = 0, 6 do
		local a = k * 0.9 + 0.2
		local from = tp[4]
		local reach = 11 + (k % 2) * 3
		local tip = from + V3(math.cos(a) * reach, 5, math.sin(a) * reach)
		local drop = tip + V3(math.cos(a) * 3, -12 - (k % 3) * 4, math.sin(a) * 3)
		tube(m, { from, from:Lerp(tip, 0.5) + V3(0, 3, 0), tip, tip:Lerp(drop, 0.5) + V3(math.cos(a) * 1.5, -1, math.sin(a) * 1.5), drop }, 2.6, 0.8, BARK_D, BARK, WOOD)
		foliage(m, tip, 5.5, 3.6, { PINK, PINK_L, PINK_D }, 5, 12, 2.6, 1.9, 560 + k)
		for j = 1, 3 do
			local at = tip:Lerp(drop, j / 3.4)
			foliage(m, at, 3.4, 2.4, { PINK_D, PINK, PINK_L }, 3, 8, 2.2, 1.6, 570 + k * 3 + j)
		end
	end
	foliage(m, tp[5] + V3(0, 3, 0), 9, 6, { PINK, PINK_L, PINK_D }, 8, 20, 3.0, 2.2, 580)
	-- КИЦУНЭБИ: синие огни парят вокруг святилища на разной высоте
	orbit(m, V3(0, 14, 4), 15, 7, 590, CFrame.Angles(rad(15), 0, rad(8)), function(p, a, i)
		flame(m, p - V3(0, 2, 0), 5 + (i % 2) * 2, 2.2, FIRE, FIRE_C, 600 + i)
	end)
	flame(m, V3(0, 4, 1), 4, 1.8, FIRE, FIRE_C, 611)
	speck(m, V3(0, 20, 0), 20, 12, 22, 0.7, { PINK_L, PINK }, 612, FABRIC)
	local lamp = part(m, BALL, V3(1, 1, 1), CFrame.new(0, 12, 6), FIRE, NEON)
	lamp.Transparency = 1
	glow(lamp, C(120, 200, 255), 30, 1.4)
end

Secrets.list[5] = {
	{ id = "DragonSakura", name = "Dragon Sakura", ru = "Драконья сакура", build = DragonSakura },
	{ id = "FoxShrine", name = "Foxfire Shrine", ru = "Святилище кицунэ", build = FoxShrine },
}

----------------------------------------------------------------
-- 6 · ГРИБЫ
----------------------------------------------------------------
-- A. Гриб-галактика: одна огромная шляпка — ночное небо со спиралью
-- звёзд, светящиеся пластинки снизу, спутники-грибочки на орбите.
local function GalaxyCap(m)
	local CAP, CAP_D, CAP_E = C(38, 30, 84), C(22, 16, 52), C(88, 60, 160)
	local STAR, STAR2, STAR3 = C(255, 255, 255), C(180, 220, 255), C(255, 220, 160)
	local GILL, GILL_L = C(150, 90, 255), C(210, 170, 255)
	local STEM, STEM_D = C(226, 216, 236), C(184, 170, 200)
	local SOIL, MOSS = C(70, 50, 74), C(120, 96, 150)

	mound(m, 12, SOIL, C(84, 62, 90), Enum.Material.Ground)
	ring(m, V3(0, 2, 0), 10, 14, 2.4, { MOSS, C(90, 70, 110) }, 701, GRASS, 0.5, 0.5)
	-- НОЖКА: толстая, слегка изогнутая, с кольцом-юбкой
	tube(m, { V3(0, 1, 0), V3(0.6, 10, 0.3), V3(-0.4, 20, -0.4), V3(0, 28, 0) }, 10, 7, STEM, STEM_D, Enum.Material.SmoothPlastic)
	part(m, CYL, V3(1.6, 12, 12), CFrame.new(0, 21, 0) * CFrame.Angles(0, 0, rad(90)), STEM_D, FABRIC)
	for k = 0, many(12, 6) - 1 do
		local a = k / 12 * math.pi * 2
		part(m, BALL, V3(3, 1.6, 3.2), CFrame.new(math.cos(a) * 6.6, 20.2, math.sin(a) * 6.6) * CFrame.Angles(0, -a, rad(-25)), STEM_D, FABRIC)
	end
	-- ШЛЯПКА: купол и подшляпочный слой с пластинками
	local cy = 30
	part(m, BALL, V3(46, 22, 46), CFrame.new(0, cy, 0), CAP, Enum.Material.SmoothPlastic)
	part(m, BALL, V3(40, 12, 40), CFrame.new(0, cy - 4, 0), GILL, Enum.Material.SmoothPlastic)  -- низ
	hoop(m, V3(0, cy - 1.4, 0), 22.6, 1.8, CAP_E, CAP_D, NEON, nil, 40)
	for k = 0, many(36, 14) - 1 do
		local a = k / 36 * math.pi * 2
		local g = part(m, BLOCK, V3(0.5, 4.6, 18), CFrame.new(math.cos(a) * 11.5, cy - 5.6, math.sin(a) * 11.5) * CFrame.Angles(0, -a + rad(90), 0), (k % 2 == 0) and GILL_L or GILL, NEON)
		g.Transparency = 0.25
	end
	-- НЕБО на шляпке: звёзды россыпью по куполу и спираль галактики
	local r = Random.new(720)
	for i = 1, many(70, 20) do
		local a = r:NextNumber(0, math.pi * 2)
		local e = r:NextNumber(0.2, 1.4)
		local ce = math.cos(e)
		local p = V3(math.cos(a) * ce * 23, cy + math.sin(e) * 11, math.sin(a) * ce * 23)
		local sz = r:NextNumber(0.5, 1.3)
		part(m, BALL, V3(sz, sz, sz), CFrame.new(p), (i % 3 == 0) and STAR2 or ((i % 5 == 0) and STAR3 or STAR), NEON)
	end
	for arm = 0, 1 do
		for i = 0, many(26, 10) do
			local t = i / 26
			local a = arm * math.pi + t * 3.6
			local d = 3 + t * 19
			local e = math.acos(math.clamp(d / 23, 0, 1))
			local p = V3(math.cos(a) * d, cy + math.sin(e) * 11.2, math.sin(a) * d)
			local sz = 1.6 - t * 0.9
			part(m, BALL, V3(sz * 1.6, sz * 0.5, sz * 1.6), CFrame.new(p), (i % 2 == 0) and C(200, 160, 255) or C(255, 200, 230), NEON)
		end
	end
	local coreG = part(m, BALL, V3(6, 3.2, 6), CFrame.new(0, cy + 10.6, 0), C(255, 236, 255), NEON)
	part(m, BALL, V3(11, 2.2, 11), CFrame.new(0, cy + 10.2, 0), C(200, 140, 255), NEON).Transparency = 0.5
	-- СПУТНИКИ: грибочки на парящих камешках вокруг шляпки
	orbit(m, V3(0, cy + 2, 0), 31, 6, 730, CFrame.Angles(rad(10), 0, rad(-6)), function(p, a, i)
		part(m, BALL, V3(3.4, 2.4, 3.2), CFrame.new(p), SOIL, PEBBLE)
		tube(m, { p + V3(0, 0.8, 0), p + V3(0, 3.6, 0) }, 1.2, 0.9, STEM, STEM_D, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(4, 2.2, 4), CFrame.new(p + V3(0, 4.2, 0)), (i % 2 == 0) and CAP_E or CAP, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(p + V3(0.8, 5.2, 0.4)), STAR, NEON)
		hoop(m, p + V3(0, 1.2, 0), 3.0, 0.4, GILL_L, GILL, NEON, CFrame.Angles(rad(20 * i), 0, 0), 12)
	end)
	-- споры-звёзды в воздухе
	speck(m, V3(0, cy - 8, 0), 26, 8, 24, 0.55, { STAR, GILL_L }, 740, NEON)
	glow(coreG, C(200, 160, 255), 34, 1.5)
end

-- B. Грибной замок: башня-гриб с окнами и дверью, две башенки, мостики,
-- винтовая лестница, флаги, ров со светящейся водой.
local function MushroomKeep(m)
	local CAP, CAP_D, CAP_L = C(214, 60, 70), C(160, 40, 50), C(240, 120, 120)
	local SPOT = C(250, 240, 220)
	local STEM, STEM_D = C(236, 224, 200), C(196, 180, 150)
	local WOOD_, WOOD_D = C(140, 96, 60), C(96, 64, 40)
	local WIN = C(255, 214, 120)
	local WATER = C(96, 220, 240)
	local MOSS, MOSS_D = C(96, 170, 74), C(64, 130, 56)
	local FLAG = C(90, 140, 240)

	mound(m, 14, C(86, 70, 54), C(104, 86, 66), Enum.Material.Ground)
	-- РОВ: кольцо светящейся воды и каменный мостик к двери
	local moat = part(m, CYL, V3(0.6, 30, 30), CFrame.new(0, 1.0, 0) * CFrame.Angles(0, 0, rad(90)), WATER, NEON)
	moat.Transparency = 0.45
	part(m, CYL, V3(0.8, 18, 18), CFrame.new(0, 1.1, 0) * CFrame.Angles(0, 0, rad(90)), C(86, 70, 54), Enum.Material.Ground)
	ring(m, V3(0, 1.4, 0), 15.6, 24, 2.2, { C(120, 116, 110), C(150, 146, 140) }, 751, PEBBLE, 0.4, 0.5)
	part(m, BLOCK, V3(5, 1.0, 9), CFrame.new(0, 1.6, 12), WOOD_, WOOD)
	for k = 0, 4 do part(m, BLOCK, V3(5.4, 0.4, 1.2), CFrame.new(0, 2.2, 8.4 + k * 1.8), WOOD_D, WOOD) end

	-- ГЛАВНАЯ БАШНЯ: толстая ножка, дверь, окна, винтовая лестница, шляпка
	local h = 30
	tube(m, { V3(0, 1, 0), V3(0, h * 0.5, 0), V3(0, h, 0) }, 12, 9, STEM, STEM_D, Enum.Material.SmoothPlastic)
	-- дверь арочная
	part(m, BLOCK, V3(3.6, 4.6, 0.8), CFrame.new(0, 4.3, 6.1), WOOD_D, WOOD)
	part(m, CYL, V3(0.8, 3.6, 3.6), CFrame.new(0, 6.6, 6.1) * CFrame.Angles(0, rad(90), 0), WOOD_D, WOOD)
	part(m, BALL, V3(0.6, 0.6, 0.6), CFrame.new(1.2, 4.2, 6.6), WIN, METAL)
	-- окна по спирали вместе с лестницей
	for i = 0, many(9, 5) - 1 do
		local a = i * 0.7 + 1.5
		local y = 6 + i * 2.4
		local rr = 6.2 - (i / 9) * 1.4
		local p = V3(math.cos(a) * rr, y, math.sin(a) * rr)
		part(m, BLOCK, V3(3.2, 0.5, 2.0), CFrame.new(p + V3(0, 0, 0)) * CFrame.Angles(0, -a, 0), WOOD_, WOOD)   -- ступень
		part(m, BLOCK, V3(0.3, 1.6, 0.3), CFrame.new(p + V3(math.cos(a) * 1.7, 1.0, math.sin(a) * 1.7)), WOOD_D, WOOD) -- балясина
		if i % 3 == 1 then
			local wa = a + 1.2
			local w = part(m, BALL, V3(1.8, 2.4, 0.8), CFrame.new(math.cos(wa) * (rr - 0.2), y + 3.4, math.sin(wa) * (rr - 0.2)) * CFrame.Angles(0, -wa + rad(90), 0), WIN, NEON)
			w.Transparency = 0.1
		end
	end
	-- шляпка: красная с кремовыми пятнами, свисающая кромка, флаг
	part(m, BALL, V3(34, 15, 34), CFrame.new(0, h + 3, 0), CAP, Enum.Material.SmoothPlastic)
	part(m, BALL, V3(30, 7, 30), CFrame.new(0, h - 1, 0), C(240, 226, 200), Enum.Material.SmoothPlastic)
	ring(m, V3(0, h + 6, 0), 9, 10, 4.0, { SPOT }, 761, Enum.Material.SmoothPlastic, 2.6, 0.35)
	ring(m, V3(0, h + 3.8, 0), 14.5, 12, 3.0, { SPOT }, 762, Enum.Material.SmoothPlastic, 1.2, 0.35)
	-- окна в шляпке-мансарде
	for k = 0, 3 do
		local a = k * math.pi / 2 + 0.6
		local w = part(m, BALL, V3(2.4, 2.8, 1.2), CFrame.new(math.cos(a) * 15.4, h + 4.4, math.sin(a) * 15.4) * CFrame.Angles(0, -a + rad(90), 0), WIN, NEON)
		w.Transparency = 0.1
		part(m, BALL, V3(4.4, 2.4, 3.6), CFrame.new(math.cos(a) * 15.6, h + 6.6, math.sin(a) * 15.6) * CFrame.Angles(0, -a, 0), CAP_D, Enum.Material.SmoothPlastic)
	end
	tube(m, { V3(0, h + 9, 0), V3(0, h + 17, 0) }, 0.7, 0.5, WOOD_D, WOOD_, WOOD)
	part(m, BLOCK, V3(6, 3.4, 0.3), CFrame.new(3, h + 15.4, 0), FLAG, FABRIC)
	part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(0, h + 17.4, 0), WIN, METAL)

	-- ДВЕ БАШЕНКИ по бокам, ниже, с мостиками к главной
	for _, t in ipairs({ { x = 15, z = -4, h = 17, a = 0 }, { x = -13, z = 6, h = 14, a = 1 } }) do
		local base = V3(t.x, 1, t.z)
		tube(m, { base, base + V3(0, t.h, 0) }, 6.4, 5.0, STEM, STEM_D, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(16, 8, 16), CFrame.new(base + V3(0, t.h + 2, 0)), (t.a == 0) and CAP or C(230, 150, 60), Enum.Material.SmoothPlastic)
		part(m, BALL, V3(4, 5, 4), CFrame.new(base + V3(0, t.h + 7.5, 0)), (t.a == 0) and CAP_D or C(190, 110, 40), Enum.Material.SmoothPlastic)
		ring(m, base + V3(0, t.h + 3.6, 0), 6, 6, 2.4, { SPOT }, 770 + t.a, Enum.Material.SmoothPlastic, 1.4, 0.35)
		local w = part(m, BALL, V3(1.8, 2.2, 0.9), CFrame.new(base + V3(0, t.h * 0.55, 3.2)), WIN, NEON)
		w.Transparency = 0.1
		part(m, BLOCK, V3(3.6, 0.3, 0.3), CFrame.new(base + V3(0, t.h + 9.5, 0)) * CFrame.Angles(0, 0, rad(90)), WOOD_D, WOOD)
		part(m, BLOCK, V3(3.6, 2.2, 0.3), CFrame.new(base + V3(1.8, t.h + 10.4, 0)), C(240, 200, 80), FABRIC)
		-- мостик: две доски с перилами от башенки к главной ножке
		local from = base + V3(0, t.h * 0.75, 0)
		local to = V3(from.X * 0.35, from.Y + 1.5, from.Z * 0.35)
		local dir = (to - from).Unit
		local side = V3(-dir.Z, 0, dir.X)
		for sd = -1, 1, 2 do
			limb(m, from + side * sd * 1.2, to + side * sd * 1.2, 1.0, WOOD_, WOOD)
			limb(m, from + side * sd * 1.4 + V3(0, 2.2, 0), to + side * sd * 1.4 + V3(0, 2.2, 0), 0.5, WOOD_D, WOOD)
			for j = 1, 3 do
				local q = from:Lerp(to, j / 4)
				limb(m, q + side * sd * 1.4, q + side * sd * 1.4 + V3(0, 2.2, 0), 0.4, WOOD_D, WOOD)
			end
		end
		for j = 0, 6 do
			local q = from:Lerp(to, j / 6)
			part(m, BLOCK, V3(3.2, 0.4, 1.0), CFrame.lookAt(q, q + dir), WOOD_, WOOD)
		end
	end
	-- плющ по ножке, мох у подножия, фонарики у двери
	for _, sd in ipairs({ -1, 1 }) do
		tube(m, { V3(sd * 2.6, 2.4, 6.2), V3(sd * 2.8, 6, 6.4) }, 0.4, 0.4, WOOD_D, WOOD_D, WOOD)
		local l = part(m, BALL, V3(1.4, 1.8, 1.4), CFrame.new(sd * 2.8, 5.4, 6.8), WIN, NEON)
		l.Transparency = 0.1
	end
	local pts = {}
	for i = 0, 8 do pts[#pts + 1] = V3(math.cos(i * 0.6 + 2) * 6.3, 2 + i * 3.1, math.sin(i * 0.6 + 2) * 6.3) end
	tube(m, pts, 0.9, 0.6, MOSS_D, MOSS, GRASS)
	for i = 2, #pts do leaf(m, pts[i], V3(math.cos(i * 0.6 + 2), 0.2, math.sin(i * 0.6 + 2)), 2.6, 2.0, (i % 2 == 0) and MOSS or MOSS_D) end
	ring(m, V3(0, 1.8, 0), 7.4, 12, 2.6, { MOSS, MOSS_D }, 781, GRASS, 0.6, 0.5)
	-- светлячки у окон и над рвом
	speck(m, V3(0, 12, 0), 16, 8, 16, 0.5, { WIN, C(255, 240, 200) }, 782, NEON)
	local lamp = part(m, BALL, V3(1, 1, 1), CFrame.new(0, 9, 7), WIN, NEON)
	lamp.Transparency = 1
	glow(lamp, C(255, 214, 130), 30, 1.3)
end

Secrets.list[6] = {
	{ id = "GalaxyCap", name = "Galaxy Cap", ru = "Гриб-галактика", build = GalaxyCap },
	{ id = "MushroomKeep", name = "Toadstool Keep", ru = "Грибной замок", build = MushroomKeep },
}

----------------------------------------------------------------
-- 7 · КРИСТАЛЛЫ (два секрета — четыре кандидата)
----------------------------------------------------------------
-- A. Яйцо дракона: огромное яйцо в чешуе из тёмного кристалла, трещины
-- светятся, из расколотой макушки бьёт свет, вокруг парят осколки.
local function DragonEgg(m)
	local SHELL, SHELL_D, SHELL_L = C(44, 34, 70), C(28, 20, 46), C(88, 66, 128)
	local CRACK, CORE = C(255, 208, 90), C(255, 246, 200)
	local CYAN = C(110, 230, 255)
	local ROCK, ROCK_D = C(70, 66, 84), C(48, 44, 60)

	mound(m, 14, ROCK_D, ROCK, SLATE)
	-- ГНЕЗДО из кристаллов, наклонённых к яйцу, и каменных обломков
	for k = 0, many(14, 7) - 1 do
		local a = (k / 14) * math.pi * 2
		local r = Random.new(800 + k)
		local d = 12 + r:NextNumber(-1, 1.5)
		local base = V3(math.cos(a) * d, 2, math.sin(a) * d)
		crystal(m, base, V3(-math.cos(a) * 0.35, 1, -math.sin(a) * 0.35), 8 + (k % 3) * 3, 2.4 + (k % 2), (k % 3 == 0) and CYAN or SHELL_L, GLASS)
		part(m, BALL, V3(4, 2.6, 3.4), CFrame.new(math.cos(a) * (d + 3), 2.6, math.sin(a) * (d + 3)) * CFrame.Angles(0, a, 0), (k % 2 == 0) and ROCK or ROCK_D, PEBBLE)
	end
	-- ЯЙЦО: эллипсоид с чешуйчатой бронёй по спирали, макушка расколота
	local ec = V3(0, 22, 0)
	local EX, EY = 15, 21
	part(m, BALL, V3(EX * 2, EY * 2, EX * 2), CFrame.new(ec), SHELL_D, GLASS).Transparency = 0.1
	local r = Random.new(810)
	for i = 0, many(110, 40) do
		local t = i / 110
		local e = -1 + t * 1.75              -- снизу до плеч; макушка открыта
		local a = t * 22 * math.pi / 3 + r:NextNumber(-0.15, 0.15)
		local el = math.asin(math.clamp(e, -0.97, 0.97))
		local ce = math.cos(el)
		local p = ec + V3(math.cos(a) * ce * EX, math.sin(el) * EY, math.sin(a) * ce * EX)
		local nrm = V3(math.cos(a) * ce / EX, math.sin(el) / EY, math.sin(a) * ce / EX).Unit
		local sz = 4.2 + r:NextNumber(-0.6, 0.6)
		local sc = part(m, BALL, V3(sz, sz * 0.9, sz * 0.4), CFrame.lookAt(p + nrm * 0.6, p + nrm * 3) * CFrame.Angles(0, 0, rad(20)), (i % 3 == 0) and SHELL_L or SHELL, GLASS)
		sc.Transparency = 0.08
		sc.Reflectance = 0.08
	end
	-- трещины: светящиеся жилки от плеч к макушке
	for k = 0, 6 do
		local a = k * 0.9 + 0.3
		local pts = {}
		for j = 0, 4 do
			local e = 0.55 + j * 0.1
			local el = math.asin(math.clamp(e, -0.97, 0.97))
			local ce = math.cos(el)
			local aa = a + (j % 2) * 0.12
			pts[#pts + 1] = ec + V3(math.cos(aa) * ce * (EX + 0.4), math.sin(el) * (EY + 0.4), math.sin(aa) * ce * (EX + 0.4))
		end
		for j = 1, #pts - 1 do
			local v = vein(m, pts[j], pts[j + 1], 0.9 - j * 0.12, CRACK, NEON)
			if v then v.Transparency = 0.1 end
		end
	end
	-- расколотая макушка: зубцы скорлупы вокруг сияющего ядра
	for k = 0, many(9, 5) - 1 do
		local a = k / 9 * math.pi * 2
		local rr = 8 - (k % 2) * 1.5
		local p = ec + V3(math.cos(a) * rr, EY - 1.5, math.sin(a) * rr)
		part(m, BALL, V3(4.4, 5.6 + (k % 3) * 1.5, 2.2), CFrame.new(p) * CFrame.Angles(rad(-25), -a, 0), SHELL, GLASS).Transparency = 0.1
	end
	local core = part(m, BALL, V3(9, 9, 9), CFrame.new(ec + V3(0, EY - 3, 0)), CORE, NEON)
	part(m, BALL, V3(14, 6, 14), CFrame.new(ec + V3(0, EY - 2, 0)), CRACK, NEON).Transparency = 0.6
	-- столб света вверх: три сужающихся полупрозрачных конуса-эллипсоида
	for j = 0, 2 do
		local beam = part(m, BALL, V3(6 - j * 1.4, 16 + j * 8, 6 - j * 1.4), CFrame.new(ec + V3(0, EY + 4 + j * 6, 0)), CORE, NEON)
		beam.Transparency = 0.55 + j * 0.15
	end
	-- парящие ОСКОЛКИ скорлупы и кристаллов по орбитам
	orbit(m, ec + V3(0, 6, 0), 23, 10, 820, CFrame.Angles(rad(18), 0, rad(-10)), function(p, a, i)
		if i % 2 == 0 then
			crystal(m, p - V3(0, 2, 0), V3(math.cos(a) * 0.4, 1, math.sin(a) * 0.4), 5 + (i % 3), 1.6, (i % 4 == 0) and CYAN or SHELL_L, GLASS)
		else
			part(m, BALL, V3(3.6, 3.2, 1.4), CFrame.new(p) * CFrame.Angles(rad(i * 30), a, 0), SHELL, GLASS).Transparency = 0.1
		end
	end)
	orbit(m, ec + V3(0, 16, 0), 15, 6, 821, CFrame.Angles(rad(-14), 0, rad(6)), function(p, a, i)
		part(m, BALL, V3(1.8, 1.8, 1.8), CFrame.new(p), CRACK, NEON)
	end)
	speck(m, ec, 22, 18, 26, 0.6, { CORE, CYAN }, 830, NEON)
	glow(core, C(255, 220, 140), 36, 1.6)
end

-- B. Древо северного сияния: ствол чёрного кристалла, крона из
-- стеклянных призм, цвет которых плывёт от зелёного к фиолетовому
-- с высотой, из кроны веером бьют лучи.
local function AuroraTree(m)
	local OBS, OBS_L = C(26, 24, 34), C(56, 50, 70)
	local ROCK, ROCK_D = C(80, 80, 96), C(54, 54, 66)
	local GRADE = { C(80, 250, 160), C(80, 240, 230), C(90, 190, 255), C(160, 120, 255), C(240, 120, 230) }

	mound(m, 13, ROCK_D, ROCK, SLATE)
	ring(m, V3(0, 2, 0), 11, 12, 3.0, { ROCK, ROCK_D, OBS_L }, 850, PEBBLE, 0.6, 0.6)
	for k = 0, many(8, 4) - 1 do
		local a = k * 0.8 + 0.2
		crystal(m, V3(math.cos(a) * 9, 2, math.sin(a) * 9), V3(math.cos(a) * 0.3, 1, math.sin(a) * 0.3), 4 + (k % 3) * 2, 1.6, GRADE[(k % #GRADE) + 1], GLASS)
	end
	-- СТВОЛ: стопка обсидиановых призм с наклоном, сужается кверху
	local trunk = { V3(0, 1, 0), V3(1.2, 9, 0.4), V3(-0.6, 18, -0.6), V3(0.8, 27, 0.4), V3(0, 34, 0) }
	for i = 1, #trunk - 1 do
		local a, b = trunk[i], trunk[i + 1]
		local mid = a:Lerp(b, 0.5)
		local look = CFrame.lookAt(mid, b) * CFrame.Angles(rad(90), 0, 0)
		local w = 7.5 - i * 1.2
		prism(m, look, w, (b - a).Magnitude + 1.5, OBS, Enum.Material.SmoothPlastic)
		for _, p in ipairs(m:GetChildren()) do end
	end
	-- жилы света по стволу
	for k = 0, 3 do
		local a = k * 1.57 + 0.4
		local pts = {}
		for i = 1, #trunk do
			local w = 3.9 - i * 0.55
			pts[#pts + 1] = trunk[i] + V3(math.cos(a + i * 0.3) * w, 0, math.sin(a + i * 0.3) * w)
		end
		for i = 1, #pts - 1 do
			local v = vein(m, pts[i], pts[i + 1], 0.55, GRADE[(k % 3) + 1], NEON)
			if v then v.Transparency = 0.15 end
		end
	end
	-- ВЕТВИ: шесть обсидиановых, каждая заканчивается гроздью призм-листьев,
	-- цвет по высоте
	local function cluster(at, n, size, tier, seed)
		local r = Random.new(seed)
		for i = 1, many(n, 4) do
			local a = r:NextNumber(0, math.pi * 2)
			local e = r:NextNumber(-0.6, 1.2)
			local d = size * r:NextNumber(0.2, 1.0)
			local p = at + V3(math.cos(a) * math.cos(e) * d, math.sin(e) * d * 0.8, math.sin(a) * math.cos(e) * d)
			local col = GRADE[math.clamp(tier + r:NextInteger(-1, 1), 1, #GRADE)]
			local len = r:NextNumber(3.0, 6.0)
			local dir = (p - at + V3(0, 1.4, 0)).Unit
			crystal(m, p - dir * len * 0.3, dir, len, r:NextNumber(1.1, 1.9), col, GLASS)
		end
	end
	for k = 0, 5 do
		local a = k * 1.05 + 0.5
		local i0 = 2 + (k % 3)
		local from = trunk[i0]
		local reach = 9 + (k % 2) * 4
		local tip = from + V3(math.cos(a) * reach, 5 + (k % 2) * 3, math.sin(a) * reach)
		local mid = from:Lerp(tip, 0.5) + V3(0, 2.5, 0)
		for _, seg in ipairs({ { from, mid }, { mid, tip } }) do
			local c = seg[1]:Lerp(seg[2], 0.5)
			prism(m, CFrame.lookAt(c, seg[2]) * CFrame.Angles(rad(90), 0, 0), 2.6, (seg[2] - seg[1]).Magnitude + 0.8, OBS_L, Enum.Material.SmoothPlastic)
		end
		local tier = 1 + math.floor((tip.Y - 10) / 8)
		cluster(tip, 11, 5.5, tier, 860 + k)
	end
	cluster(trunk[5] + V3(0, 4, 0), 18, 8, 4, 870)
	cluster(trunk[5] + V3(0, 9, 0), 9, 4, 5, 871)
	-- ЛУЧИ из кроны веером: тонкие полупрозрачные плоскости
	for k = 0, many(10, 5) - 1 do
		local a = k / 10 * math.pi * 2
		local top = trunk[5] + V3(0, 6, 0)
		local len = 22
		local dir = V3(math.cos(a) * 0.55, 1, math.sin(a) * 0.55).Unit
		local b = part(m, BLOCK, V3(0.35, len, 2.2), CFrame.lookAt(top + dir * len * 0.5, top + dir * len) * CFrame.Angles(rad(90), 0, 0), GRADE[(k % #GRADE) + 1], NEON)
		b.Transparency = 0.45
	end
	-- пыль-искры вокруг кроны
	speck(m, trunk[5], 20, 14, 30, 0.5, GRADE, 880, NEON)
	local lamp = part(m, BALL, V3(1, 1, 1), CFrame.new(trunk[5] + V3(0, 6, 0)), GRADE[2], NEON)
	lamp.Transparency = 1
	glow(lamp, C(120, 240, 200), 34, 1.5)
end

-- C. Хрустальный олень: статуя из полупрозрачного кристалла, рога —
-- ветвистые светящиеся кристаллы, под копытами кристальный сад.
local function CrystalStag(m)
	local BODY, BODY_D, BODY_L = C(200, 226, 255), C(150, 180, 230), C(236, 246, 255)
	local ANT, ANT_L = C(120, 230, 255), C(220, 250, 255)
	local ROCK, ROCK_D = C(74, 78, 96), C(50, 52, 66)
	local GEM = { C(120, 230, 255), C(180, 150, 255), C(255, 180, 230) }

	mound(m, 13, ROCK_D, ROCK, SLATE)
	ring(m, V3(0, 2, 0), 11, 14, 2.8, { ROCK, ROCK_D }, 900, PEBBLE, 0.5, 0.6)
	for k = 0, many(12, 6) - 1 do
		local a = k * 0.55 + 0.3
		local r = Random.new(905 + k)
		crystal(m, V3(math.cos(a) * r:NextNumber(6, 12), 2, math.sin(a) * r:NextNumber(6, 12)), V3(r:NextNumber(-0.3, 0.3), 1, r:NextNumber(-0.3, 0.3)), r:NextNumber(3, 7), r:NextNumber(1.2, 2.2), GEM[(k % #GEM) + 1], GLASS)
	end
	-- КАМЕНЬ-ПОСТАМЕНТ, на котором стоит олень
	stone(m, CFrame.new(0, 5, 0), V3(20, 6, 12), ROCK, SLATE)
	-- ТЕЛО: грудь и круп — эллипсоиды, шея вверх, голова вперёд (+Z)
	local function glass(size, cf, col)
		local p = part(m, BALL, size, cf, col or BODY, GLASS)
		p.Transparency = 0.22
		p.Reflectance = 0.06
		return p
	end
	local hip = V3(0, 20, -6)
	local chest = V3(0, 21, 5)
	glass(V3(9, 9, 12), CFrame.new(hip))
	glass(V3(9.4, 9.6, 12), CFrame.new(chest), BODY_L)
	glass(V3(8.6, 7.6, 12), CFrame.new(hip:Lerp(chest, 0.5) + V3(0, 0.6, 0)))
	-- шея и голова
	local neck0, neck1 = chest + V3(0, 3, 4), V3(0, 33, 10)
	tube(m, { neck0, neck0:Lerp(neck1, 0.5) + V3(0, 0.5, 1), neck1 }, 5.6, 4.0, BODY, BODY_L, GLASS)
	local head = CFrame.new(neck1 + V3(0, 1.5, 2)) * CFrame.Angles(rad(-18), 0, 0)
	glass(V3(4.6, 4.6, 7), head)
	glass(V3(3.4, 3.0, 5), head * CFrame.new(0, -0.8, 4.4), BODY_L)
	part(m, BALL, V3(1.6, 1.4, 1.4), head * CFrame.new(0, -0.9, 6.9), C(40, 50, 80), Enum.Material.SmoothPlastic)
	for _, sd in ipairs({ -1, 1 }) do
		part(m, BALL, V3(1.0, 1.0, 0.9), head * CFrame.new(sd * 1.9, 0.6, 2.4), ANT, NEON)               -- глаза
		glass(V3(1.2, 3.0, 1.6), head * CFrame.new(sd * 1.8, 2.6, -0.4) * CFrame.Angles(0, 0, rad(-sd * 20)))  -- уши
	end
	-- РОГА: ветвятся трижды, каждый отросток — кристалл
	for _, sd in ipairs({ -1, 1 }) do
		local r0 = (head * CFrame.new(sd * 1.6, 2.6, -1.2)).Position
		local r1 = r0 + V3(sd * 3, 6, -3)
		local r2 = r1 + V3(sd * 2.5, 7, -1.5)
		local r3 = r2 + V3(sd * 1.5, 6, 2)
		tube(m, { r0, r1, r2, r3 }, 2.2, 0.9, ANT, ANT_L, NEON)
		crystal(m, r3, V3(sd * 0.3, 1, 0.4), 4.5, 1.2, ANT_L, NEON)
		for j, seg in ipairs({ { r1, V3(-sd * 0.2, 0.6, 1.2) }, { r1, V3(sd * 1.2, 0.5, -0.8) }, { r2, V3(sd * 0.9, 0.7, 0.9) }, { r2, V3(-sd * 0.6, 0.9, -0.3) } }) do
			local dir = seg[2].Unit
			tube(m, { seg[1], seg[1] + dir * 4 }, 1.3, 0.6, ANT, ANT_L, NEON)
			crystal(m, seg[1] + dir * 4, dir, 3.6 + (j % 2), 1.0, ANT_L, NEON)
		end
	end
	-- НОГИ: четыре, из призм, копыта тёмные; передняя левая поднята
	local legs = { { x = -3, z = 6, lift = 5 }, { x = 3, z = 6, lift = 0 }, { x = -3, z = -7, lift = 0 }, { x = 3, z = -7, lift = 0 } }
	for i, l in ipairs(legs) do
		local top = V3(l.x, 17.5, l.z)
		local knee = V3(l.x * 1.1, 12.5, l.z + ((l.z > 0) and 1.2 or -1.5))
		local hoof = V3(l.x * 1.1, 8.4 + l.lift, l.z + ((l.z > 0 and l.lift > 0) and 3.2 or 0))
		tube(m, { top, knee, hoof }, 3.0, 1.8, BODY, BODY_D, GLASS)
		part(m, BALL, V3(2.4, 1.6, 2.6), CFrame.new(hoof - V3(0, 0.6, 0)), C(60, 70, 100), Enum.Material.SmoothPlastic)
	end
	-- хвост и грива из мелких кристаллов по загривку
	glass(V3(2, 3.6, 2.4), CFrame.new(hip + V3(0, 2.6, -6.2)) * CFrame.Angles(rad(30), 0, 0))
	for j = 0, many(7, 4) - 1 do
		local p = neck0:Lerp(neck1, j / 7) + V3(0, 2.6, -1.2)
		crystal(m, p, V3(0, 1, -0.5), 2.6 + (j % 2), 0.8, ANT_L, NEON)
	end
	-- туман у копыт и искры
	local mist = part(m, CYL, V3(1.2, 26, 26), CFrame.new(0, 8.4, 0) * CFrame.Angles(0, 0, rad(90)), ANT_L, NEON)
	mist.Transparency = 0.82
	speck(m, V3(0, 28, 4), 16, 12, 24, 0.55, { ANT_L, BODY_L }, 920, NEON)
	local lamp = part(m, BALL, V3(1, 1, 1), CFrame.new(neck1 + V3(0, 8, 0)), ANT, NEON)
	lamp.Transparency = 1
	glow(lamp, C(160, 230, 255), 32, 1.4)
end

-- D. Упавшая звезда: кратер с раскалёнными трещинами, в нём
-- звезда-кристалл, вокруг парят оторванные глыбы с кристаллами,
-- вверх бьют лучи.
local function FallenStar(m)
	local ROCK, ROCK_D, ROCK_L = C(66, 62, 80), C(42, 40, 54), C(96, 92, 110)
	local HOT, HOT_L = C(255, 200, 90), C(255, 246, 210)
	local STAR = C(255, 236, 160)
	local CYAN = C(120, 220, 255)

	-- КРАТЕР: широкая чаша — вал из глыб, дно ниже земли не бывает,
	-- поэтому чаша — кольцо вала вокруг плоского светящегося дна
	mound(m, 16, ROCK_D, ROCK, SLATE)
	local floor = part(m, CYL, V3(0.8, 26, 26), CFrame.new(0, 3.4, 0) * CFrame.Angles(0, 0, rad(90)), ROCK_D, SLATE)
	local r = Random.new(950)
	for k = 0, many(18, 9) - 1 do
		local a = (k / 18) * math.pi * 2
		local d = 14 + r:NextNumber(-1, 1)
		local sz = r:NextNumber(5, 8.5)
		part(m, BALL, V3(sz, sz * 0.7, sz * 0.8), CFrame.new(math.cos(a) * d, 4 + sz * 0.2, math.sin(a) * d) * CFrame.Angles(0, -a, rad(r:NextNumber(-15, 15))), (k % 3 == 0) and ROCK_L or ROCK, SLATE)
	end
	ring(m, V3(0, 3.6, 0), 19.5, 16, 2.6, { ROCK, ROCK_D, ROCK_L }, 951, PEBBLE, 0.6, 0.6)
	-- трещины по дну, светятся от центра к валу
	for k = 0, many(9, 5) - 1 do
		local a = k * 0.7 + 0.2
		local pts = { V3(math.cos(a) * 2, 3.9, math.sin(a) * 2) }
		for j = 1, 3 do
			local aa = a + (j % 2 == 0 and 0.18 or -0.14)
			pts[#pts + 1] = V3(math.cos(aa) * (2 + j * 4), 3.9, math.sin(aa) * (2 + j * 4))
		end
		for j = 1, #pts - 1 do
			local v = vein(m, pts[j], pts[j + 1], 1.3 - j * 0.25, (j == 1) and HOT_L or HOT, NEON)
			if v then v.Transparency = 0.1 end
		end
	end
	-- ЗВЕЗДА: пять лучей-кристаллов из общего сияющего ядра, наклонена
	-- к зрителю, наполовину вошла в дно
	local sc = V3(0, 10, 0)
	local star = CFrame.new(sc) * CFrame.Angles(rad(-30), rad(15), 0)
	local core = part(m, BALL, V3(8, 8, 8), star, HOT_L, NEON)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2 + rad(90)
		local dir = star:VectorToWorldSpace(V3(math.cos(a), math.sin(a), 0))
		crystal(m, sc + dir * 2, dir, 12, 4.2, STAR, NEON)
	end
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2 + rad(126)
		local dir = star:VectorToWorldSpace(V3(math.cos(a), math.sin(a), 0))
		crystal(m, sc + dir * 2.5, dir, 6, 2.2, HOT, NEON)
	end
	-- ореол и лучи вверх
	part(m, BALL, V3(20, 20, 20), star, HOT, NEON).Transparency = 0.8
	for j = 0, 2 do
		local b = part(m, BALL, V3(5 - j, 22 + j * 10, 5 - j), CFrame.new(sc + V3(0, 12 + j * 7, 0)), HOT_L, NEON)
		b.Transparency = 0.6 + j * 0.12
	end
	-- ПАРЯЩИЕ ГЛЫБЫ: две орбиты, каждая глыба с кристаллами и светящейся
	-- нижней стороной — их оторвало от кратера
	local function boulder(p, sz, seed)
		local rr = Random.new(seed)
		part(m, BALL, V3(sz, sz * 0.8, sz * 0.9), CFrame.new(p) * CFrame.Angles(rr:NextNumber(0, 1), rr:NextNumber(0, 3), 0), ROCK, SLATE)
		part(m, BALL, V3(sz * 0.7, sz * 0.5, sz * 0.7), CFrame.new(p - V3(0, sz * 0.32, 0)), ROCK_D, SLATE)
		part(m, BALL, V3(sz * 0.55, sz * 0.2, sz * 0.55), CFrame.new(p - V3(0, sz * 0.46, 0)), HOT, NEON).Transparency = 0.3
		for j = 1, many(3, 2) do
			local a = rr:NextNumber(0, math.pi * 2)
			crystal(m, p + V3(math.cos(a) * sz * 0.3, sz * 0.25, math.sin(a) * sz * 0.3), V3(math.cos(a) * 0.3, 1, math.sin(a) * 0.3), rr:NextNumber(2, 4), rr:NextNumber(0.8, 1.4), (j % 2 == 0) and CYAN or STAR, GLASS)
		end
		for j = 1, many(4, 2) do
			local a = rr:NextNumber(0, math.pi * 2)
			local q = p + V3(math.cos(a) * sz * rr:NextNumber(0.5, 0.9), -sz * rr:NextNumber(0.4, 1.2), math.sin(a) * sz * rr:NextNumber(0.5, 0.9))
			part(m, BALL, V3(1.0, 0.8, 1.0), CFrame.new(q), ROCK_L, PEBBLE)
		end
	end
	orbit(m, V3(0, 22, 0), 17, 6, 960, CFrame.Angles(rad(12), 0, rad(-9)), function(p, a, i) boulder(p, 5.5 + (i % 3), 970 + i) end)
	orbit(m, V3(0, 33, 0), 11, 4, 961, CFrame.Angles(rad(-10), 0, rad(14)), function(p, a, i) boulder(p, 3.6 + (i % 2), 980 + i) end)
	-- пыль и искры, поднимающиеся из кратера
	speck(m, V3(0, 18, 0), 15, 14, 30, 0.55, { HOT_L, STAR, CYAN }, 990, NEON)
	glow(core, C(255, 220, 150), 40, 1.8)
end

Secrets.list[7] = {
	{ id = "DragonEgg", name = "Dragon Egg", ru = "Яйцо дракона", build = DragonEgg },
	{ id = "AuroraTree", name = "Aurora Tree", ru = "Древо сияния", build = AuroraTree },
	{ id = "CrystalStag", name = "Crystal Stag", ru = "Хрустальный олень", build = CrystalStag },
	{ id = "FallenStar", name = "Fallen Star", ru = "Упавшая звезда", build = FallenStar },
}

----------------------------------------------------------------
-- 8 · ВУЛКАН (два секрета — четыре кандидата)
----------------------------------------------------------------
local STONE, STONE_D, STONE_L = C(58, 52, 56), C(38, 34, 38), C(84, 76, 82)
local LAVA, LAVA_H, LAVA_C = C(255, 122, 40), C(255, 214, 120), C(198, 62, 30)

-- Пепельный пол с лавовыми трещинами — общий для четырёх вулканных.
local function ashFloor(m, rx, seed)
	mound(m, rx, STONE_D, STONE, SLATE)
	local r = Random.new(seed)
	for k = 0, many(7, 4) - 1 do
		local a = r:NextNumber(0, math.pi * 2)
		local pts = { V3(math.cos(a) * 3, 2.6, math.sin(a) * 3) }
		for j = 1, 3 do
			local aa = a + r:NextNumber(-0.25, 0.25)
			pts[#pts + 1] = V3(math.cos(aa) * (3 + j * rx * 0.25), 2.6 + (j == 3 and -0.4 or 0), math.sin(aa) * (3 + j * rx * 0.25))
		end
		for j = 1, #pts - 1 do
			local v = vein(m, pts[j], pts[j + 1], 1.0 - j * 0.2, (j == 1) and LAVA_H or LAVA, NEON)
			if v then v.Transparency = 0.15 end
		end
	end
	ring(m, V3(0, 2.4, 0), rx * 0.85, 14, 2.6, { STONE, STONE_D, STONE_L }, seed + 1, PEBBLE, 0.6, 0.6)
end

local function embers(m, at, rx, ry, n, seed)
	speck(m, at, rx, ry, n, 0.6, { LAVA_H, LAVA, C(255, 170, 70) }, seed, NEON)
end

-- A. Череп дракона: огромный череп с лавой в глазницах и пасти,
-- рога назад, из темени растёт огненное дерево.
local function DragonSkull(m)
	local BONE, BONE_D, BONE_L = C(214, 202, 176), C(160, 148, 124), C(236, 228, 206)
	local BARK, BARK_D = C(40, 32, 34), C(24, 20, 22)
	local FIRE, FIRE_L = C(255, 120, 40), C(255, 220, 110)

	ashFloor(m, 15, 1000)
	-- ЧЕРЕП: мозговая коробка, надбровья, морда вперёд (+Z), нижняя
	-- челюсть раскрыта, в пасти лава
	local sk = CFrame.new(0, 12, -2) * CFrame.Angles(rad(-6), 0, 0)
	part(m, BALL, V3(20, 15, 18), sk, BONE, Enum.Material.SmoothPlastic)
	part(m, BALL, V3(18, 10, 12), sk * CFrame.new(0, -2, 9), BONE_L, Enum.Material.SmoothPlastic)   -- морда
	part(m, BALL, V3(14, 6, 9), sk * CFrame.new(0, -3.5, 15), BONE, Enum.Material.SmoothPlastic)    -- нос
	for _, sd in ipairs({ -1, 1 }) do
		part(m, BALL, V3(9, 5, 8), sk * CFrame.new(sd * 7, 3.2, 6), BONE_L, Enum.Material.SmoothPlastic)   -- надбровья
		part(m, BALL, V3(6.6, 5.6, 5), sk * CFrame.new(sd * 6, 0.6, 8.6), BONE_D, Enum.Material.SmoothPlastic) -- глазница
		local eye = part(m, BALL, V3(5, 4, 3), sk * CFrame.new(sd * 6, 0.4, 9.8), LAVA, NEON)
		eye.Transparency = 0.1
		part(m, BALL, V3(2, 1.6, 1.4), sk * CFrame.new(sd * 6, 0.6, 11.0), LAVA_H, NEON)
		part(m, BALL, V3(2.4, 2.0, 2.4), sk * CFrame.new(sd * 3.2, -3.6, 18.4), BONE_D, Enum.Material.SmoothPlastic) -- ноздри
		-- скуловая дуга
		tube(m, { (sk * CFrame.new(sd * 9.6, -2, 3)).Position, (sk * CFrame.new(sd * 9.8, -4, 8)).Position, (sk * CFrame.new(sd * 7.4, -4.6, 13)).Position }, 2.6, 1.8, BONE, BONE_D, Enum.Material.SmoothPlastic)
		-- РОГА: назад и вверх, кольчатые
		local h0 = (sk * CFrame.new(sd * 8, 5, -3)).Position
		local h1 = h0 + V3(sd * 5, 6, -6)
		local h2 = h1 + V3(sd * 3, 9, -3)
		local h3 = h2 + V3(-sd * 1, 7, 2)
		tube(m, { h0, h1, h2, h3 }, 4.4, 1.2, BONE_D, BONE, Enum.Material.SmoothPlastic)
		for j = 1, many(6, 3) do
			local p = h0:Lerp(h1, j / 6)
			hoop(m, p, 2.4 - j * 0.15, 0.6, BONE_L, BONE_L, Enum.Material.SmoothPlastic, CFrame.lookAt(V3(), h1 - h0) * CFrame.Angles(rad(90), 0, 0), 12)
		end
		-- зубы верхней челюсти
		for j = 0, many(6, 3) - 1 do
			part(m, BALL, V3(1.4, 3.2, 1.2), sk * CFrame.new(sd * (2 + j * 1.3), -6.2, 14.5 - j * 1.6) * CFrame.Angles(rad(8), 0, rad(-sd * 6)), BONE_L, Enum.Material.SmoothPlastic)
		end
	end
	-- нижняя челюсть, раскрытая, лава в пасти
	local jaw = sk * CFrame.new(0, -7, 6) * CFrame.Angles(rad(28), 0, 0)
	part(m, BALL, V3(15, 4.6, 17), jaw * CFrame.new(0, 0, 3), BONE_D, Enum.Material.SmoothPlastic)
	for _, sd in ipairs({ -1, 1 }) do
		tube(m, { (jaw * CFrame.new(sd * 7, 1, -4)).Position, (jaw * CFrame.new(sd * 6.5, 0.6, 5)).Position, (jaw * CFrame.new(sd * 3, 0.4, 11)).Position }, 3.4, 2.4, BONE, BONE_D, Enum.Material.SmoothPlastic)
		for j = 0, many(5, 3) - 1 do
			part(m, BALL, V3(1.3, 3.0, 1.1), jaw * CFrame.new(sd * (2.4 + j * 1.2), 2.2, 10 - j * 1.8) * CFrame.Angles(rad(-8), 0, 0), BONE_L, Enum.Material.SmoothPlastic)
		end
	end
	local pool = part(m, BALL, V3(12, 2.4, 13), jaw * CFrame.new(0, 1.6, 3), LAVA, NEON)
	pool.Transparency = 0.1
	part(m, BALL, V3(5, 1.6, 6), jaw * CFrame.new(1, 2.4, 4), LAVA_H, NEON)
	-- капли лавы с зубов и трещины на кости
	for k = 0, 3 do
		local a = k * 1.4 + 0.3
		local p = (sk * CFrame.new(math.cos(a) * 8, 3, math.sin(a) * 6 - 1)).Position
		local v = vein(m, p, p + V3(math.cos(a) * 2, -5, math.sin(a) * 2), 0.6, LAVA, NEON)
		if v then v.Transparency = 0.2 end
	end
	-- ДЕРЕВО из темени: чёрный витой ствол, крона из огня
	local top = (sk * CFrame.new(0, 7, -1)).Position
	local tp = { top - V3(0, 1, 0), top + V3(1, 6, 0.5), top + V3(-1.2, 12, -0.4), top + V3(0.4, 17, 0.6), top + V3(0, 21, 0) }
	tube(m, tp, 5.0, 2.4, BARK, BARK_D, SLATE)
	for k = 0, 2 do
		local a = k * 2.1 + 0.8
		local b = tp[3]
		local e = b + V3(math.cos(a) * 9, 5, math.sin(a) * 9)
		tube(m, { b, b:Lerp(e, 0.5) + V3(0, 1.5, 0), e }, 2.2, 1.0, BARK_D, BARK, SLATE)
		for j = 0, many(4, 2) do
			local q = e + V3(math.cos(a + j) * 2.5, j * 0.8, math.sin(a + j) * 2.5)
			flame(m, q, 5 + (j % 2) * 2, 2.6, FIRE, FIRE_L, 1010 + k * 5 + j)
		end
	end
	for j = 0, many(9, 5) - 1 do
		local a = j * 0.7
		local q = tp[5] + V3(math.cos(a) * 4.5, (j % 3), math.sin(a) * 4.5)
		flame(m, q, 7 + (j % 2) * 3, 3.4, FIRE, FIRE_L, 1030 + j)
	end
	flame(m, tp[5] + V3(0, 2, 0), 12, 4.4, FIRE_L, FIRE, 1040)
	-- жилы огня по стволу
	for k = 0, 2 do
		local a = k * 2.1
		for i = 1, #tp - 1 do
			local w = 2.5 - i * 0.3
			local v = vein(m, tp[i] + V3(math.cos(a + i * 0.4) * w, 0, math.sin(a + i * 0.4) * w), tp[i + 1] + V3(math.cos(a + (i + 1) * 0.4) * (w - 0.3), 0, math.sin(a + (i + 1) * 0.4) * (w - 0.3)), 0.5, LAVA, NEON)
			if v then v.Transparency = 0.2 end
		end
	end
	embers(m, tp[4], 16, 14, 26, 1050)
	embers(m, V3(0, 8, 8), 12, 6, 12, 1051)
	glow(pool, C(255, 150, 60), 34, 1.6)
end

-- B. Спящий голем: сидящая фигура из базальтовых глыб с лавовыми швами,
-- на плече растёт дерево, глаза тлеют.
local function MagmaGolem(m)
	local BARK, BARK_D = C(44, 34, 36), C(26, 20, 22)
	local LEAF, LEAF_L = C(255, 120, 40), C(255, 200, 90)

	ashFloor(m, 16, 1100)
	-- глыба с лавовым швом: тёмный камень, под ним чуть больший светящийся
	local function boulder(cf, size, hot)
		if hot then
			part(m, BALL, V3(size.X * 1.06, size.Y * 0.92, size.Z * 1.06), cf, LAVA, NEON).Transparency = 0.2
		end
		stone(m, cf, size, STONE, Enum.Material.Basalt)
	end
	-- ТУЛОВИЩЕ: сидит, спиной к −Z, лицом к зрителю (+Z)
	boulder(CFrame.new(0, 12, -2) * CFrame.Angles(rad(8), 0, 0), V3(20, 16, 14), true)      -- живот/грудь
	boulder(CFrame.new(0, 22, -3) * CFrame.Angles(rad(12), 0, 0), V3(22, 10, 12), true)      -- плечи
	boulder(CFrame.new(0, 7, 2), V3(22, 8, 14), true)                                         -- таз
	for _, sd in ipairs({ -1, 1 }) do
		-- плечо, предплечье, кулак на земле
		boulder(CFrame.new(sd * 13, 21, -2), V3(8, 8, 8), true)
		boulder(CFrame.new(sd * 16, 13, 2) * CFrame.Angles(rad(-20), 0, rad(sd * 15)), V3(6.5, 12, 6.5), true)
		boulder(CFrame.new(sd * 17, 5, 7), V3(8, 6, 7), true)
		for j = 0, 2 do
			part(m, BALL, V3(2.2, 2.4, 2.6), CFrame.new(sd * (14.5 + j * 2.2), 4.6, 10.6), STONE_D, Enum.Material.Basalt)
		end
		-- бедро и голень, согнутые
		boulder(CFrame.new(sd * 8, 6, 9) * CFrame.Angles(rad(-25), 0, 0), V3(8, 6, 12), true)
		boulder(CFrame.new(sd * 8, 4, 15), V3(7, 5, 7), false)
	end
	-- ГОЛОВА: наклонена вперёд, будто спит; глаза — щели с тлеющим светом
	local head = CFrame.new(0, 31, 1) * CFrame.Angles(rad(22), 0, 0)
	boulder(head, V3(11, 10, 10), true)
	part(m, BALL, V3(8, 3, 4), head * CFrame.new(0, 3.2, 3.6), STONE_L, Enum.Material.Basalt)   -- бровь
	for _, sd in ipairs({ -1, 1 }) do
		local eye = part(m, BALL, V3(3.0, 0.9, 1.2), head * CFrame.new(sd * 2.6, 1.0, 4.8), LAVA_H, NEON)
		eye.Transparency = 0.15
	end
	part(m, BALL, V3(5, 1.2, 1.4), head * CFrame.new(0, -2.4, 4.6), LAVA, NEON).Transparency = 0.3 -- рот-щель
	-- лавовые швы-жилы между глыбами и подтёки
	for k = 0, many(10, 5) - 1 do
		local a = k * 0.65
		local p0 = V3(math.cos(a) * 9, 14 + (k % 3) * 3, math.sin(a) * 6 - 2)
		local p1 = p0 + V3(math.cos(a) * 2, -6, math.sin(a) * 2)
		local v = vein(m, p0, p1, 0.8, LAVA, NEON)
		if v then v.Transparency = 0.2 end
		part(m, BALL, V3(1.4, 2.0, 1.2), CFrame.new(p1), LAVA_H, NEON)
	end
	-- вентиляционные жерла на спине и плечах дымятся
	for _, q in ipairs({ V3(-6, 27, -6), V3(6, 27, -6), V3(0, 18, -9) }) do
		part(m, BALL, V3(3.4, 2.0, 3.4), CFrame.new(q), STONE_D, Enum.Material.Basalt)
		part(m, BALL, V3(2.0, 1.0, 2.0), CFrame.new(q + V3(0, 0.6, 0)), LAVA, NEON)
		for j = 1, 3 do
			local sm = part(m, BALL, V3(2 + j, 1.6 + j * 0.5, 2 + j), CFrame.new(q + V3(j * 0.6, 2 + j * 2.2, -j * 0.4)), C(90, 84, 90), Enum.Material.SmoothPlastic)
			sm.Transparency = 0.45 + j * 0.15
		end
	end
	-- ДЕРЕВО на правом плече: ствол из трещины, крона огненной листвы
	local base = V3(11, 25, -2)
	local tp = { base, base + V3(2, 6, 0), base + V3(1, 12, 1), base + V3(2.5, 17, 0) }
	tube(m, tp, 3.6, 1.6, BARK, BARK_D, Enum.Material.Basalt)
	foliage(m, tp[4] + V3(0, 3, 0), 9, 6, { LEAF, LEAF_L, LAVA_C }, 7, 18, 3.4, 2.4, 1110, NEON)
	for k = 0, 2 do
		local a = k * 2.0 + 0.6
		local e = tp[3] + V3(math.cos(a) * 6, 3, math.sin(a) * 6)
		tube(m, { tp[3], e }, 1.6, 0.8, BARK_D, BARK, Enum.Material.Basalt)
		foliage(m, e + V3(0, 1.5, 0), 4.5, 3, { LEAF_L, LEAF, LAVA_C }, 4, 10, 2.8, 2.0, 1120 + k, NEON)
	end
	-- мох из тлеющих углей у ног, угли в воздухе
	ring(m, V3(0, 3.2, 12), 10, 12, 1.6, { LAVA, LAVA_C, STONE_D }, 1130, NEON, 0.4, 0.5)
	embers(m, V3(8, 34, 0), 14, 10, 20, 1140)
	embers(m, V3(0, 20, 4), 18, 12, 14, 1141)
	local lamp = part(m, BALL, V3(1, 1, 1), head * CFrame.new(0, 0, 4), LAVA, NEON)
	lamp.Transparency = 1
	glow(lamp, C(255, 140, 60), 34, 1.5)
end

-- C. Адская роза: гигантская роза из обсидиановых лепестков с лавовой
-- каймой, шипастый стебель, листья-плиты, угли, лужа лавы у корня.
local function InfernoRose(m)
	local OBS, OBS_L = C(30, 26, 32), C(60, 52, 60)
	local STEM_, STEM_D = C(48, 40, 44), C(30, 24, 26)

	ashFloor(m, 13, 1200)
	local pool = part(m, CYL, V3(1.4, 18, 18), CFrame.new(0, 3.0, 0) * CFrame.Angles(0, 0, rad(90)), LAVA_C, NEON)
	pool.Transparency = 0.15
	for i = 1, many(6, 3) do
		local r = Random.new(1205 + i)
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(2, 7)
		part(m, BALL, V3(r:NextNumber(2, 4), 1.2, r:NextNumber(2, 4)), CFrame.new(math.cos(a) * d, 3.9, math.sin(a) * d), LAVA_H, NEON).Transparency = 0.2
	end
	-- СТЕБЕЛЬ: толстый, изгибом, с шипами, светящимися у основания
	local sp = { V3(0, 3, 0), V3(1.5, 12, 1), V3(-1, 22, 3), V3(1, 31, 4), V3(0, 37, 3) }
	tube(m, sp, 5.0, 2.6, STEM_, STEM_D, Enum.Material.Basalt)
	for k = 0, many(16, 8) - 1 do
		local i = 1 + (k % 4)
		local t = (k % 5) / 5
		local p = sp[i]:Lerp(sp[i + 1], t)
		local a = k * 1.3
		local dir = V3(math.cos(a), 0.6, math.sin(a)).Unit
		local base = p + dir * 1.6
		tube(m, { base, base + dir * 3.2 }, 1.4, 0.3, OBS_L, OBS, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(base + dir * 3.2), LAVA_H, NEON)
	end
	-- ЛИСТЬЯ: обсидиановые плиты с лавовой жилкой, зубчатый край — точки
	for k = 0, 4 do
		local i = 2 + (k % 3)
		local a = k * 1.4 + 0.5
		local at = sp[i]
		local dir = V3(math.cos(a), 0.25, math.sin(a))
		local len = 11
		local lf = leaf(m, at, dir, len, 6, OBS, Enum.Material.SmoothPlastic)
		local v = rib(m, at + dir.Unit * 1.5 + V3(0, 0.8, 0), at + dir.Unit * (len * 0.9) + V3(0, 0.8, 0), 0.6, LAVA, NEON)
		if v then v.Transparency = 0.15 end
		for j = 1, many(5, 3) do
			local q = at + dir.Unit * (len * j / 6) + V3(-dir.Z, 0, dir.X).Unit * 2.6 * ((j % 2 == 0) and 1 or -1) + V3(0, 0.4, 0)
			part(m, BALL, V3(0.8, 0.5, 0.8), CFrame.new(q), LAVA_H, NEON)
		end
	end
	-- ЦВЕТОК: чашелистики, три круга лепестков (наружные раскрыты,
	-- внутренние сомкнуты), у каждого лавовая кайма — ребро по кромке
	local face = CFrame.new(sp[5] + V3(0, 1.5, 1)) * CFrame.Angles(rad(35), 0, 0)
	part(m, BALL, V3(7, 4, 7), face * CFrame.new(0, -1.5, 0), STEM_D, Enum.Material.Basalt)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		part(m, BALL, V3(3, 0.9, 9), face * CFrame.Angles(0, -a, rad(-22)) * CFrame.new(0, -1, -4.5), STEM_, Enum.Material.Basalt)
	end
	local function petalRing(n, len, wid, lift, dip, rr, seed)
		n = many(n, 4)
		for k = 0, n - 1 do
			local a = k / n * math.pi * 2 + seed * 0.3
			local cf = face * CFrame.Angles(0, -a, rad(dip)) * CFrame.new(0, lift, -rr)
			local pt = part(m, BALL, V3(wid, 1.0, len), cf, (k % 2 == 0) and OBS or OBS_L, Enum.Material.SmoothPlastic)
			pt.Reflectance = 0.04
			-- кайма: три жилки по дальней кромке лепестка
			local edge = {}
			for j = -1, 1 do
				edge[#edge + 1] = (cf * CFrame.new(j * wid * 0.36, 0.55, -len * 0.42 + math.abs(j) * len * 0.12)).Position
			end
			for j = 1, #edge - 1 do
				local v = rib(m, edge[j], edge[j + 1], 0.55, LAVA, NEON)
				if v then v.Transparency = 0.1 end
			end
			part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(edge[2]), LAVA_H, NEON)
		end
	end
	petalRing(9, 15, 8.5, 0, -30, 6.0, 1)
	petalRing(7, 12, 7, 1.4, -8, 4.2, 2)
	petalRing(6, 9, 5.4, 2.6, 24, 2.4, 3)
	petalRing(5, 6.5, 4, 3.6, 48, 1.2, 4)
	local heart = part(m, BALL, V3(5, 5, 5), face * CFrame.new(0, 3.6, 0), LAVA_H, NEON)
	-- искры-пыльца над цветком, угли вокруг
	speck(m, face.Position + V3(0, 5, 0), 9, 5, 16, 0.5, { LAVA_H, C(255, 240, 200) }, 1230, NEON)
	embers(m, V3(0, 22, 2), 14, 14, 22, 1231)
	glow(heart, C(255, 130, 50), 32, 1.5)
end

-- D. Маленькое солнце: цветок, чья головка — солнце с короной пламени,
-- вокруг на орбитах маленькие планеты, стебель тёмный, листья золотые.
local function SolarBloom(m)
	local SUN, SUN_L, SUN_C = C(255, 200, 60), C(255, 250, 220), C(255, 140, 40)
	local STEM_, STEM_D = C(50, 42, 40), C(32, 26, 26)
	local GOLDL, GOLDD = C(240, 190, 80), C(184, 130, 40)
	local PLANET = { C(90, 150, 255), C(200, 90, 60), C(120, 200, 120), C(220, 200, 150), C(180, 120, 255) }

	ashFloor(m, 13, 1300)
	-- СТЕБЕЛЬ прямой и толстый, чуть наклонён к зрителю
	local sp = { V3(0, 3, 0), V3(0, 12, 0.5), V3(0, 22, 1.5), V3(0, 30, 3) }
	tube(m, sp, 4.6, 2.4, STEM_, STEM_D, Enum.Material.Basalt)
	for k = 0, 3 do
		local a = k * 1.6 + 0.4
		local at = sp[2 + (k % 2)]
		local dir = V3(math.cos(a), 0.3, math.sin(a))
		leaf(m, at, dir, 12, 6.5, GOLDL, METAL)
		leaf(m, at + V3(0, 0.6, 0), dir, 9, 4.5, GOLDD, METAL)
		local v = rib(m, at + dir.Unit * 1.5 + V3(0, 1.0, 0), at + dir.Unit * 10 + V3(0, 1.0, 0), 0.5, SUN_L, NEON)
		if v then v.Transparency = 0.2 end
	end
	-- СОЛНЦЕ: ядро, корона слоями, вспышки-протуберанцы по кругу
	local sc = sp[4] + V3(0, 8, 3)
	local core = part(m, BALL, V3(15, 15, 15), CFrame.new(sc), SUN_L, NEON)
	part(m, BALL, V3(19, 19, 19), CFrame.new(sc), SUN, NEON).Transparency = 0.45
	part(m, BALL, V3(25, 25, 25), CFrame.new(sc), SUN_C, NEON).Transparency = 0.8
	for k = 0, many(14, 8) - 1 do
		local a = k / 14 * math.pi * 2
		local e = ((k % 3) - 1) * 0.5
		local dir = V3(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
		local len = 8 + (k % 3) * 3
		local base = sc + dir * 7
		local pts = { base, base + dir * len * 0.6 + V3(0, len * 0.25, 0), base + dir * len + V3(0, len * 0.1, 0) }
		tube(m, pts, 2.6, 0.5, (k % 2 == 0) and SUN or SUN_C, SUN_L, NEON)
		flame(m, pts[3] - V3(0, 1, 0), 4, 1.8, SUN_L, SUN_C, 1310 + k)
	end
	-- пятна и волокна на поверхности
	for i = 1, many(10, 4) do
		local r = Random.new(1320 + i)
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-1, 1)
		local ce = math.cos(e)
		local p = sc + V3(math.cos(a) * ce * 7.4, math.sin(e) * 7.4, math.sin(a) * ce * 7.4)
		part(m, BALL, V3(2.4, 2.4, 1.2), CFrame.lookAt(p, sc), SUN_C, NEON)
	end
	-- ПЛАНЕТЫ на трёх орбитах-обручах вокруг солнца
	for i, orb in ipairs({ { r = 17, tilt = CFrame.Angles(rad(20), 0, 0) }, { r = 23, tilt = CFrame.Angles(rad(-25), rad(30), 0) }, { r = 29, tilt = CFrame.Angles(rad(8), rad(-40), rad(15)) } }) do
		hoop(m, sc, orb.r, 0.35, GOLDD, GOLDL, METAL, orb.tilt, 40)
		orbit(m, sc, orb.r, 2 + i, 1330 + i, orb.tilt, function(p, a, j)
			local sz = 2.4 + (j % 3) * 0.9 + i * 0.4
			local col = PLANET[((i * 2 + j) % #PLANET) + 1]
			part(m, BALL, V3(sz, sz, sz), CFrame.new(p), col, Enum.Material.SmoothPlastic)
			part(m, BALL, V3(sz * 0.6, sz * 0.5, sz * 0.6), CFrame.new(p + V3(sz * 0.2, sz * 0.25, sz * 0.2)), col:Lerp(C(255, 255, 255), 0.35), Enum.Material.SmoothPlastic)
			if j == 2 then
				part(m, CYL, V3(0.25, sz * 2.2, sz * 2.2), CFrame.new(p) * CFrame.Angles(rad(70), rad(20), rad(90)), GOLDL, METAL)
			end
			if i == 3 and j == 3 then
				part(m, BALL, V3(sz * 0.4, sz * 0.4, sz * 0.4), CFrame.new(p + V3(sz * 0.9, sz * 0.3, 0)), C(220, 220, 230), Enum.Material.SmoothPlastic)
			end
		end)
	end
	-- жар: искры и марево вокруг
	speck(m, sc, 18, 16, 28, 0.5, { SUN_L, SUN, C(255, 255, 255) }, 1340, NEON)
	glow(core, C(255, 220, 130), 44, 2.0)
end

Secrets.list[8] = {
	{ id = "DragonSkull", name = "Wyrm Skull", ru = "Череп дракона", build = DragonSkull },
	{ id = "MagmaGolem", name = "Sleeping Golem", ru = "Спящий голем", build = MagmaGolem },
	{ id = "InfernoRose", name = "Inferno Rose", ru = "Адская роза", build = InfernoRose },
	{ id = "SolarBloom", name = "Little Sun", ru = "Маленькое солнце", build = SolarBloom },
}

return Secrets
