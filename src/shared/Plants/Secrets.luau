--!nonstrict
-- СЕКРЕТНЫЕ РАСТЕНИЯ. Владелец (сентябрь 2026): «добавить секретные
-- растения, реже легендарных, с локации джунглей; с локации алмазов —
-- по два; на каждую что-то прям невероятно красивое, чтобы игрок сказал
-- „ничего себе"». Из шестнадцати кандидатов выбраны: джунгли — Идол
-- джунглей, океан — Медуза-корона, сакура — дракон (переделан золотым:
-- «выраженным и золотым, чтобы было видно, что это секретка»), кристаллы —
-- Упавшая звезда и Древо сияния, вулкан — Маленькое солнце (самый редкий)
-- и Череп дракона. Грибам ничего не зашло — два новых кандидата: Врата
-- спор и Светопад. Все выбранные прошли второй проход «намного больше
-- деталей»; отвергнутые (орхидея, клад, святилище, галактика, замок, яйцо,
-- олень, роза) удалены — в git до 86b1664.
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


-- Слой стеклянных «листьев»-лепестков по эллипсоиду: крона из плоских
-- полупрозрачных долек, положенных по нормали.
local function shell(m, at, rx, ry, n, size, cols, seed, mat, alpha)
	n = many(n, 6)
	local r = Random.new(seed)
	for i = 1, n do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 1.2)
		local ce = math.cos(e)
		local p = at + V3(math.cos(a) * ce * rx, math.sin(e) * ry, math.sin(a) * ce * rx)
		local nrm = V3(math.cos(a) * ce / rx, math.sin(e) / ry, math.sin(a) * ce / rx).Unit
		local s = size * r:NextNumber(0.7, 1.3)
		local pt = part(m, BALL, V3(s, s * 0.3, s * 1.3), CFrame.lookAt(p, p + nrm) * CFrame.Angles(rad(90), r:NextNumber(0, 3), 0), cols[r:NextInteger(1, #cols)], mat or GLASS)
		if alpha then pt.Transparency = alpha end
	end
end

----------------------------------------------------------------
-- 3 · ДЖУНГЛИ — Идол джунглей
----------------------------------------------------------------
-- Каменная голова идола на ступенях храма, из макушки растёт дерево
-- с контрфорсами и лианами, глаза и рот светятся золотом, реликвии
-- парят кольцом вокруг кроны. Второй проход: ступени с барельефами,
-- пруд с кувшинками, папоротники, обвившие голову корни, лозы с орхидеями
-- по лицу, ветвей больше, на ветвях бромелии и золотые плоды.
local function IdolTree(m)
	local STONE, STONE_D, STONE_L = C(96, 104, 92), C(62, 70, 60), C(128, 136, 118)
	local MOSS, MOSS_D = C(84, 150, 62), C(60, 116, 48)
	local GOLD, GOLD_L, GOLD_D = C(240, 190, 80), C(255, 228, 140), C(176, 126, 44)
	local JADE = C(70, 200, 140)
	local BARK, BARK_D = C(104, 74, 50), C(72, 50, 34)
	local LEAF, LEAF_D, LEAF_L = C(60, 150, 70), C(40, 110, 54), C(110, 196, 96)
	local VINE = C(70, 130, 56)
	local ORCH, ORCH_L = C(230, 90, 200), C(255, 180, 240)
	local WATER = C(40, 90, 110)

	-- СТУПЕНИ ХРАМА: три яруса каменных плит с мхом и барельефами
	mound(m, 16, C(92, 76, 52), C(112, 92, 62), Enum.Material.Ground)
	for i, w in ipairs({ 30, 24, 18 }) do
		local y = 1 + (i - 1) * 2.4
		part(m, BLOCK, V3(w, 2.4, w * 0.9), CFrame.new(0, y + 1.2, 1), (i % 2 == 0) and STONE_L or STONE, SLATE)
		part(m, BALL, V3(w + 1.5, 2.6, w * 0.9 + 1.5), CFrame.new(0, y + 1.2, 1), STONE_D, SLATE)
		-- барельефы по переднему торцу: ряд квадратов и «глаза»
		for k = -math.floor(w / 6), math.floor(w / 6) do
			part(m, BLOCK, V3(2.0, 1.4, 0.5), CFrame.new(k * 5, y + 1.2, 1 + w * 0.45 + 0.3), (k % 2 == 0) and STONE_L or STONE_D, SLATE)
		end
		-- мох по краям ступени
		for k = 0, many(6, 3) - 1 do
			local r = Random.new(300 + i * 10 + k)
			part(m, BALL, V3(r:NextNumber(3, 6), 1.2, r:NextNumber(2, 4)), CFrame.new(r:NextNumber(-w / 2, w / 2), y + 2.6, 1 + (k % 2 == 0 and 1 or -1) * w * 0.4), (k % 2 == 0) and MOSS or MOSS_D, GRASS)
		end
	end
	-- упавшие резные блоки и золотые монеты на ступенях
	for k = 0, many(5, 3) - 1 do
		local a = k * 1.3 + 0.4
		stone(m, CFrame.new(math.cos(a) * 17, 2.4, math.sin(a) * 15) * CFrame.Angles(rad(k * 20), a, rad(10)), V3(4.2, 3.2, 3.6), STONE_L, SLATE)
		part(m, BLOCK, V3(1.6, 1.6, 0.4), CFrame.new(math.cos(a) * 17, 2.6, math.sin(a) * 15 + 2) * CFrame.Angles(0, a, 0), STONE_D, SLATE)
	end
	for k = 1, many(14, 6) do
		local r = Random.new(320 + k)
		local a = r:NextNumber(0, math.pi * 2)
		part(m, CYL, V3(0.3, 1.4, 1.4), CFrame.new(math.cos(a) * r:NextNumber(6, 15), 1.2 + r:NextNumber(0, 5), math.sin(a) * r:NextNumber(6, 14) + 2) * CFrame.Angles(0, a, rad(90)), GOLD_L, METAL)
	end
	-- ПРУД с кувшинками у подножия ступеней спереди
	local pond = part(m, CYL, V3(0.5, 16, 16), CFrame.new(6, 1.0, 17) * CFrame.Angles(0, 0, rad(90)), WATER, GLASS)
	pond.Transparency = 0.3
	pond.Reflectance = 0.15
	ring(m, V3(6, 1.4, 17), 8.2, 12, 2.2, { STONE, STONE_D, MOSS_D }, 330, PEBBLE, 0.4, 0.5)
	for k = 1, many(5, 3) do
		local r = Random.new(340 + k)
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(1, 6)
		part(m, CYL, V3(0.3, r:NextNumber(2.4, 4), r:NextNumber(2.4, 4)), CFrame.new(6 + math.cos(a) * d, 1.35, 17 + math.sin(a) * d) * CFrame.Angles(0, 0, rad(90)), LEAF_D, GRASS)
		if k % 2 == 0 then
			petals(m, CFrame.new(6 + math.cos(a) * d, 1.9, 17 + math.sin(a) * d), 6, 1.6, 0.8, 0.3, ORCH_L, C(255, 255, 255), Enum.Material.SmoothPlastic)
			part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(6 + math.cos(a) * d, 2.2, 17 + math.sin(a) * d), GOLD_L, NEON)
		end
	end
	-- ПАПОРОТНИКИ и широкие листья вокруг
	for k = 0, many(9, 4) - 1 do
		local a = k * 0.72 + 0.3
		local base = V3(math.cos(a) * 15, 2.2, math.sin(a) * 14 + 1)
		for j = 0, 4 do
			local b = a + (j - 2) * 0.45
			leaf(m, base, V3(math.cos(b), 0.6, math.sin(b)), 8 + (j % 2) * 2, 2.6, (j % 2 == 0) and LEAF or LEAF_D)
		end
		leaf(m, base + V3(0, 0.5, 0), V3(math.cos(a), 0.5, math.sin(a)), 9, 6, LEAF_L, GRASS)
	end

	-- ГОЛОВА на верхней ступени, лицо на +Z (к зрителю)
	local head = CFrame.new(0, 19, 0) * CFrame.Angles(rad(-8), rad(6), rad(4))
	stone(m, head, V3(25, 23, 20), STONE, SLATE)
	for _, cr in ipairs({ { V3(-10, 8, 10), V3(-7, 3, 10.6), V3(-8, -2, 10.4) }, { V3(9, -4, 10.2), V3(11, -8, 9.6) }, { V3(3, 9, 9.8), V3(1, 12, 8.6) } }) do
		for j = 1, #cr - 1 do
			vein(m, (head * CFrame.new(cr[j])).Position, (head * CFrame.new(cr[j + 1])).Position, 0.7, STONE_D, SLATE)
		end
	end
	part(m, BALL, V3(20, 4.6, 6), head * CFrame.new(0, 5.2, 8), STONE_L, SLATE)
	part(m, BALL, V3(5.4, 8.6, 6), head * CFrame.new(0, 0.6, 9.6), STONE_L, SLATE)
	-- носовое кольцо
	hoop(m, (head * CFrame.new(0, -3.4, 12.4)).Position, 1.8, 0.7, GOLD, GOLD_L, METAL, CFrame.Angles(rad(90), 0, 0), 12)
	for _, s in ipairs({ -1, 1 }) do
		part(m, BALL, V3(7, 6, 5), head * CFrame.new(s * 7.4, -1.4, 8.2), STONE, SLATE)
		part(m, BALL, V3(6.2, 4.4, 3.2), head * CFrame.new(s * 5.4, 3.2, 9.4), STONE_D, SLATE)
		local eye = part(m, BALL, V3(3.6, 2.4, 1.6), head * CFrame.new(s * 5.4, 3.0, 10.6), GOLD_L, NEON)
		eye.Transparency = 0.08
		part(m, BALL, V3(1.0, 1.0, 0.8), head * CFrame.new(s * 5.4, 3.0, 11.3), C(30, 20, 10), Enum.Material.SmoothPlastic)
		hoop(m, (head * CFrame.new(s * 11.6, 0, 1)).Position, 3.6, 1.2, GOLD, GOLD_D, METAL, CFrame.Angles(0, 0, rad(90)), 16)
		part(m, CYL, V3(0.8, 4.4, 4.4), head * CFrame.new(s * 11.6, 0, 1), GOLD_D, METAL)
		part(m, BALL, V3(1.8, 1.8, 1.0), head * CFrame.new(s * 12.2, 0, 1), JADE, NEON)
	end
	part(m, BALL, V3(12, 4.2, 4), head * CFrame.new(0, -6.2, 9.2), STONE_D, SLATE)
	local mouth = part(m, BLOCK, V3(9.6, 2.2, 2.4), head * CFrame.new(0, -6.2, 9.8), GOLD, NEON)
	mouth.Transparency = 0.15
	for k = 0, many(6, 3) - 1 do
		part(m, BALL, V3(1.3, 1.9, 1.2), head * CFrame.new(-4.4 + k * 1.75, -5.2, 10.6), STONE_L, SLATE)
		part(m, BALL, V3(1.3, 1.6, 1.2), head * CFrame.new(-4.4 + k * 1.75, -7.3, 10.6), STONE_L, SLATE)
	end
	-- повязка с нефритами и золотой гребень
	for k = -3, 3 do
		part(m, BLOCK, V3(2.6, 2.0, 1.6), head * CFrame.new(k * 3.0, 7.6, 9.2 - math.abs(k) * 0.5) * CFrame.Angles(0, rad(k * 8), 0), (k % 2 == 0) and STONE_L or STONE_D, SLATE)
		if k % 2 == 0 then part(m, BALL, V3(1.4, 1.4, 0.8), head * CFrame.new(k * 3.0, 7.6, 10.1 - math.abs(k) * 0.5), JADE, NEON) end
	end
	for k = -2, 2 do
		local h = 4 + (2 - math.abs(k)) * 1.6
		part(m, BLOCK, V3(2.2, h, 1.4), head * CFrame.new(k * 3.2, 10 + h / 2, 5.5), (k % 2 == 0) and GOLD or GOLD_D, METAL)
		part(m, BALL, V3(1.6, 1.6, 1.6), head * CFrame.new(k * 3.2, 10 + h + 0.4, 5.5), GOLD_L, METAL)
	end
	for i = 1, many(9, 4) do
		local r = Random.new(310 + i)
		part(m, BALL, V3(r:NextNumber(4, 8), r:NextNumber(1.6, 3), r:NextNumber(4, 7)),
			head * CFrame.new(r:NextNumber(-9, 9), 9.4 + r:NextNumber(0, 1.5), r:NextNumber(-7, 7)), (i % 2 == 0) and MOSS or MOSS_D, GRASS)
	end
	-- лозы по лицу с орхидеями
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
		petals(m, CFrame.new(pts[4] + V3(s * 0.8, 0, 1.2)) * CFrame.Angles(rad(70), 0, 0), 5, 2.2, 1.2, 0.3, ORCH, ORCH_L, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(0.8, 0.8, 0.8), CFrame.new(pts[4] + V3(s * 0.8, 0.2, 1.6)), GOLD_L, NEON)
	end

	-- ДЕРЕВО из макушки: ствол с контрфорсами, пять ветвей с кронами,
	-- бромелии и золотые плоды на ветвях, лианы вниз
	local top = (head * CFrame.new(0, 10, -1)).Position
	local trunkPts = { top - V3(0, 2, 0), top + V3(1.5, 6, -0.5), top + V3(-1.0, 12, 0.8), top + V3(0.6, 18, -0.4), top + V3(0, 23, 0) }
	tube(m, trunkPts, 6.0, 3.0, BARK, BARK_D, WOOD)
	for k = 0, 4 do
		local a = k * 1.25 + 0.3
		local from = top + V3(math.cos(a) * 3, 0, math.sin(a) * 3)
		local to = (head * CFrame.new(math.cos(a) * 11, -3, math.sin(a) * 9)).Position
		tube(m, { from, from:Lerp(to, 0.4) + V3(math.cos(a) * 3, 2, math.sin(a) * 3), to, to + V3(math.cos(a) * 3, -6, math.sin(a) * 3) }, 2.6, 1.0, BARK, BARK_D, WOOD)
	end
	-- жилы коры
	for k = 0, 3 do
		local a = k * 1.57 + 0.2
		for i = 1, #trunkPts - 1 do
			local w = 2.6 - i * 0.35
			vein(m, trunkPts[i] + V3(math.cos(a + i * 0.5) * w, 0, math.sin(a + i * 0.5) * w), trunkPts[i + 1] + V3(math.cos(a + (i + 1) * 0.5) * (w - 0.3), 0, math.sin(a + (i + 1) * 0.5) * (w - 0.3)), 0.5, BARK_D, WOOD)
		end
	end
	local crownAt = top + V3(0, 26, 0)
	foliage(m, crownAt, 15, 8, { LEAF, LEAF_D, LEAF_L }, 9, 30, 6.5, 4.2, 321)
	for k = 0, 4 do
		local a = k * 1.26 + 0.4
		local i0 = 3 + (k % 2)
		local b = trunkPts[i0]
		local reach = 10 + (k % 2) * 4
		local e = b + V3(math.cos(a) * reach, 4 + (k % 3), math.sin(a) * reach)
		tube(m, { b, b:Lerp(e, 0.5) + V3(0, 1.8, 0), e }, 2.6, 1.3, BARK_D, BARK, WOOD)
		foliage(m, e + V3(0, 2, 0), 7, 4.5, { LEAF_D, LEAF, LEAF_L }, 5, 14, 5.5, 3.4, 330 + k)
		-- бромелия на середине ветви, золотые плоды под кроной
		local mid = b:Lerp(e, 0.55) + V3(0, 1.4, 0)
		for j = 0, many(6, 3) - 1 do
			local bb = j * 1.05
			leaf(m, mid, V3(math.cos(bb), 0.9, math.sin(bb)), 3.4, 1.4, (j % 2 == 0) and C(200, 60, 80) or C(120, 170, 70))
		end
		for j = 0, many(3, 2) - 1 do
			local q = e + V3(math.cos(a + j * 2) * 5.5, -2.5 - j * 0.6, math.sin(a + j * 2) * 5.5)
			limb(m, q + V3(0, 2.4, 0), q, 0.3, BARK_D, WOOD)
			part(m, BALL, V3(1.6, 2.2, 1.6), CFrame.new(q), GOLD, NEON).Transparency = 0.15
		end
		-- лиана свисает с ветви
		local vp = { e + V3(0, -0.5, 0) }
		for j = 1, 5 do vp[#vp + 1] = e + V3(math.sin(j * 1.1 + k) * 1.4, -j * 4.2, math.cos(j * 0.9 + k) * 1.4) end
		tube(m, vp, 0.7, 0.4, VINE, MOSS_D, GRASS)
		for j = 2, #vp do leaf(m, vp[j], V3(math.sin(j), -0.2, math.cos(j)), 2.4, 1.6, LEAF) end
	end
	-- РЕЛИКВИИ парят кольцом вокруг кроны
	orbit(m, crownAt + V3(0, 1, 0), 21, 9, 340, CFrame.Angles(rad(7), 0, rad(-5)), function(p, a, i)
		if i % 3 == 0 then
			hoop(m, p, 2.2, 0.8, GOLD, GOLD_L, METAL, CFrame.Angles(0, a, rad(90)), 14)
		elseif i % 3 == 1 then
			part(m, CYL, V3(0.9, 3.4, 3.4), CFrame.new(p) * CFrame.Angles(0, a, rad(90)), GOLD, METAL)
			part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(p), GOLD_L, NEON)
		else
			part(m, BALL, V3(2.6, 3.2, 1.4), CFrame.new(p) * CFrame.Angles(0, a, 0), GOLD_D, METAL)
			part(m, BALL, V3(1.0, 0.8, 0.6), CFrame.new(p + V3(0, 0.4, 0)), GOLD_L, NEON)
			part(m, BALL, V3(0.5, 0.5, 0.5), CFrame.new(p + V3(0.6, 0.6, 0.4)), JADE, NEON)
		end
	end)
	speck(m, crownAt, 22, 12, 22, 0.7, { GOLD_L, C(255, 246, 180) }, 351, NEON)
	speck(m, V3(0, 20, 8), 14, 8, 10, 0.6, { GOLD_L }, 352, NEON)
	glow(mouth, C(255, 210, 120), 28, 1.5)
end

Secrets.list[3] = {
	{ id = "IdolTree", name = "Idol of the Jungle", ru = "Идол джунглей", build = IdolTree },
}

----------------------------------------------------------------
-- 4 · ОКЕАН — Медуза-корона
----------------------------------------------------------------
-- Огромный стеклянный купол на коралловой скале, корона из шипов,
-- светящиеся щупальца до дна, пузыри. Второй проход («больше деталей
-- у головы»): меридианы света по куполу, пятна-иллюминаторы, второй
-- зонт-вуаль, корона из двенадцати шипов с бусами, самоцвет на макушке,
-- маленькие медузы-спутники, больше кораллов и актиний на скале.
local function AuroraJelly(m)
	local BELL, BELL_IN, RIM = C(150, 120, 255), C(255, 120, 200), C(120, 230, 255)
	local TENT, TENT_L = C(255, 150, 230), C(200, 240, 255)
	local ROCK, ROCK_D, ROCK_L = C(80, 92, 110), C(56, 64, 78), C(110, 124, 146)
	local CORAL, CORAL2, CORAL3 = C(255, 130, 140), C(255, 190, 90), C(180, 90, 220)
	local WHITE = C(255, 255, 255)

	mound(m, 14, C(196, 184, 150), C(214, 202, 168), SAND)
	stone(m, CFrame.new(0, 4.5, 0) * CFrame.Angles(0, rad(20), 0), V3(16, 9, 14), ROCK, SLATE)
	stone(m, CFrame.new(5, 10, -2) * CFrame.Angles(rad(8), rad(-15), 0), V3(10, 7, 9), ROCK_L, SLATE)
	stone(m, CFrame.new(-6, 9, 4) * CFrame.Angles(0, rad(40), rad(-6)), V3(9, 6, 8), ROCK_D, SLATE)
	ring(m, V3(0, 1.6, 0), 11, 16, 2.6, { ROCK_D, ROCK, CORAL2 }, 501, PEBBLE, 0.6, 0.6)
	-- кораллы: ветвистые, веерные, трубчатые, актинии
	for k = 1, many(8, 4) do
		local a = k * 0.8
		local base = V3(math.cos(a) * 10, 3.2, math.sin(a) * 10)
		local col = ({ CORAL, CORAL2, CORAL3 })[(k % 3) + 1]
		if k % 3 == 0 then
			-- веер
			for j = -2, 2 do
				local b = a + j * 0.25
				leaf(m, base, V3(math.cos(b) * 0.3, 1, math.sin(b) * 0.3), 5 + math.abs(j), 1.6, col, Enum.Material.SmoothPlastic)
			end
		elseif k % 3 == 1 then
			for j = 1, many(4, 2) do
				local b = a + j * 0.8
				tube(m, { base, base + V3(math.cos(b) * 1.2, 3 + j * 0.6, math.sin(b) * 1.2) }, 1.4, 1.0, col, col, Enum.Material.SmoothPlastic)
				part(m, BALL, V3(1.5, 0.6, 1.5), CFrame.new(base + V3(math.cos(b) * 1.2, 3.3 + j * 0.6, math.sin(b) * 1.2)), C(30, 40, 60), Enum.Material.SmoothPlastic)
			end
		else
			part(m, BALL, V3(3.6, 2.2, 3.6), CFrame.new(base), col, Enum.Material.SmoothPlastic)
			for j = 1, many(10, 5) do
				local b = j * 0.63
				tube(m, { base + V3(0, 0.8, 0), base + V3(math.cos(b) * 2.2, 2.4 + (j % 2), math.sin(b) * 2.2) }, 0.7, 0.4, col, TENT_L, NEON)
			end
		end
	end

	-- КУПОЛ: стекло снаружи, розовый свет внутри, тёмное ядро; меридианы
	-- света от макушки к кромке; пятна-иллюминаторы; вуаль поверх
	local bc = V3(0, 40, 0)
	local outer = part(m, BALL, V3(34, 26, 34), CFrame.new(bc), BELL, GLASS)
	outer.Transparency = 0.45
	outer.Reflectance = 0.05
	local veil = part(m, BALL, V3(37, 24, 37), CFrame.new(bc - V3(0, 1.5, 0)), RIM, GLASS)
	veil.Transparency = 0.82
	local inner = part(m, BALL, V3(27, 20, 27), CFrame.new(bc - V3(0, 1, 0)), BELL_IN, NEON)
	inner.Transparency = 0.55
	local core = part(m, BALL, V3(14, 10, 14), CFrame.new(bc - V3(0, 3, 0)), C(120, 40, 160), NEON)
	core.Transparency = 0.3
	for k = 0, many(12, 6) - 1 do
		local a = k / 12 * math.pi * 2
		local pts = {}
		for j = 0, 5 do
			local e = 1.35 - j * 0.28
			pts[#pts + 1] = bc + V3(math.cos(a) * math.cos(e) * 17.3, math.sin(e) * 13.2, math.sin(a) * math.cos(e) * 17.3)
		end
		for j = 1, #pts - 1 do
			local v = rib(m, pts[j], pts[j + 1], 0.5, (k % 2 == 0) and RIM or TENT_L, NEON)
			if v then v.Transparency = 0.25 end
		end
	end
	local r = Random.new(510)
	for i = 1, many(24, 10) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(0.15, 1.1)
		local p = bc + V3(math.cos(a) * math.cos(e) * 17.4, math.sin(e) * 13.3, math.sin(a) * math.cos(e) * 17.4)
		local nrm = (p - bc).Unit
		local sz = r:NextNumber(1.2, 2.6)
		local spot = part(m, BALL, V3(sz, sz, sz * 0.5), CFrame.lookAt(p, p + nrm), (i % 2 == 0) and WHITE or TENT, NEON)
		spot.Transparency = 0.2
	end
	for k = 0, 3 do
		local a = k * math.pi / 2 + 0.4
		hoop(m, bc + V3(math.cos(a) * 5, -2, math.sin(a) * 5), 3.2, 1.4, RIM, TENT, NEON, CFrame.Angles(rad(90), a, 0), 12)
	end
	-- БАХРОМА по кромке и обруч
	local n = many(32, 14)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		local p = bc + V3(math.cos(a) * 16.4, -9 + ((k % 2 == 0) and 0.8 or -0.4), math.sin(a) * 16.4)
		local fr = part(m, BALL, V3(4.4, 5.2, 2.6), CFrame.new(p) * CFrame.Angles(0, -a, rad(18)), (k % 2 == 0) and BELL or RIM, GLASS)
		fr.Transparency = 0.35
		if k % 2 == 0 then part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(p - V3(0, 3.2, 0)), WHITE, NEON) end
	end
	hoop(m, bc + V3(0, -10.2, 0), 15.6, 1.1, RIM, TENT_L, NEON, nil, 40)
	-- КОРОНА: двенадцать шипов с бусами, самоцвет на макушке в оправе
	for k = 0, many(12, 6) - 1 do
		local a = (k / 12) * math.pi * 2
		local h = 7 + ((k % 3 == 0) and 4 or 0)
		local base = bc + V3(math.cos(a) * 6, 11.4, math.sin(a) * 6)
		local tip = base + V3(math.cos(a) * 3.6, h, math.sin(a) * 3.6)
		tube(m, { base, tip }, 2.2, 0.6, RIM, TENT_L, NEON)
		part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(tip), WHITE, NEON)
		for j = 1, 2 do
			part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(base:Lerp(tip, j / 3)), (j == 1) and TENT or WHITE, NEON)
		end
	end
	hoop(m, bc + V3(0, 11.2, 0), 6.4, 1.0, TENT, RIM, NEON, nil, 20)
	part(m, BALL, V3(6, 4, 6), CFrame.new(bc + V3(0, 12.4, 0)), BELL_IN, NEON)
	local gem = part(m, BALL, V3(3.6, 4.6, 3.6), CFrame.new(bc + V3(0, 15.2, 0)), WHITE, NEON)
	hoop(m, bc + V3(0, 15.2, 0), 2.6, 0.7, RIM, TENT, NEON, CFrame.Angles(rad(90), 0, 0), 12)
	-- ЩУПАЛЬЦА до дна с бусинами, ротовые лопасти
	for k = 0, many(12, 6) - 1 do
		local a = (k / 12) * math.pi * 2 + 0.15
		local rr = Random.new(520 + k)
		local from = bc + V3(math.cos(a) * 13, -9, math.sin(a) * 13)
		local pts = { from }
		local x, z = from.X, from.Z
		for j = 1, 6 do
			x = x + math.sin(j * 1.1 + k) * 2.2 + math.cos(a) * 0.8
			z = z + math.cos(j * 0.8 + k) * 2.2 + math.sin(a) * 0.8
			pts[#pts + 1] = V3(x, from.Y - j * 5.2 + rr:NextNumber(-0.6, 0.6), z)
		end
		tube(m, pts, 1.3, 0.5, TENT, TENT_L, NEON)
		for j = 2, #pts do
			part(m, BALL, V3(1.3, 1.3, 1.3), CFrame.new(pts[j]), (j % 2 == 0) and RIM or WHITE, NEON).Transparency = 0.05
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
	-- МЕДУЗЫ-СПУТНИКИ: три маленьких вокруг большой
	orbit(m, bc + V3(0, -4, 0), 26, 3, 530, CFrame.Angles(rad(10), 0, rad(-12)), function(p, a, i)
		local b = part(m, BALL, V3(6, 4.4, 6), CFrame.new(p), BELL, GLASS)
		b.Transparency = 0.4
		part(m, BALL, V3(4, 2.8, 4), CFrame.new(p - V3(0, 0.3, 0)), BELL_IN, NEON).Transparency = 0.5
		for j = 0, 5 do
			local c = j * 1.05
			local from = p + V3(math.cos(c) * 2.4, -2, math.sin(c) * 2.4)
			tube(m, { from, from + V3(math.cos(c) * 0.6, -4, math.sin(c) * 0.6), from + V3(math.cos(c + 1) * 1.2, -7, math.sin(c + 1) * 1.2) }, 0.5, 0.25, TENT, TENT_L, NEON)
		end
	end)
	speck(m, bc + V3(0, 6, 0), 22, 16, 30, 1.1, { C(220, 240, 255) }, 531, GLASS)
	speck(m, bc - V3(0, 14, 0), 18, 12, 24, 0.5, { TENT_L, RIM }, 532, NEON)
	glow(core, C(220, 140, 255), 36, 1.7)
end

Secrets.list[4] = {
	{ id = "AuroraJelly", name = "Crown Jelly", ru = "Медуза-корона", build = AuroraJelly },
}

----------------------------------------------------------------
-- 5 · САКУРА — Золотой дракон
----------------------------------------------------------------
-- Золотой дракон обвивает цветущую сакуру: тело — витая золотая труба
-- в чешуе, брюшные пластины бледного золота, лапы с когтями, голова
-- с рогами, усами, красными глазами и жемчужиной в пасти, грива
-- и гребень из цветов, фонарики на рогах, красные ленты; под ним сад
-- камней с прудом и карпами. Владелец: «выраженным и золотым, чтобы
-- прям было видно, что это секретка».
local function GoldenDragon(m)
	local GOLD, GOLD_D, GOLD_L = C(240, 186, 70), C(184, 128, 40), C(255, 232, 150)
	local BELLY = C(250, 226, 170)
	local BARK, BARK_D = C(76, 56, 48), C(52, 38, 32)
	local PINK, PINK_D, PINK_L = C(255, 170, 200), C(232, 120, 168), C(255, 214, 230)
	local RED, RED_D = C(224, 60, 60), C(160, 30, 30)
	local EYE = C(255, 60, 60)
	local ROCK, ROCK_D = C(150, 146, 140), C(108, 104, 100)
	local WATER = C(60, 130, 170)
	local KOI, KOI2 = C(255, 130, 40), C(250, 240, 230)

	-- САД КАМНЕЙ: гравий кольцами, камни, пруд с карпами и кувшинками
	mound(m, 15, C(196, 176, 150), C(214, 196, 168), SAND)
	for i = 0, 4 do
		part(m, CYL, V3(0.14, 32 - i * 5, 32 - i * 5), CFrame.new(0, 0.9 + i * 0.05, 0) * CFrame.Angles(0, 0, rad(90)), (i % 2 == 0) and C(214, 206, 190) or C(198, 190, 172), SAND)
	end
	stone(m, CFrame.new(13, 3.2, 6) * CFrame.Angles(0, rad(30), rad(-8)), V3(6, 4.6, 5), ROCK, SLATE)
	stone(m, CFrame.new(-13, 2.6, 4) * CFrame.Angles(0, rad(-20), 0), V3(4.6, 3.4, 4), ROCK_D, SLATE)
	stone(m, CFrame.new(-8, 2.4, -12) * CFrame.Angles(0, rad(50), 0), V3(5, 3, 4), ROCK, SLATE)
	local pond = part(m, CYL, V3(0.5, 15, 15), CFrame.new(8, 1.1, 14) * CFrame.Angles(0, 0, rad(90)), WATER, GLASS)
	pond.Transparency = 0.3
	pond.Reflectance = 0.15
	ring(m, V3(8, 1.5, 14), 7.8, 12, 2.0, { ROCK, ROCK_D }, 500, PEBBLE, 0.4, 0.5)
	for k = 0, 2 do
		local a = k * 2.1 + 0.5
		local p = V3(8 + math.cos(a) * 3.5, 1.5, 14 + math.sin(a) * 3.5)
		local cf = CFrame.new(p) * CFrame.Angles(0, a, 0)
		part(m, BALL, V3(1.4, 0.7, 3.2), cf, (k == 1) and KOI2 or KOI, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(0.8, 0.4, 1.4), cf * CFrame.new(0, 0, 2.0), KOI, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(0.7, 0.5, 0.7), cf * CFrame.new(0, 0.2, -0.4), (k == 1) and KOI or KOI2, Enum.Material.SmoothPlastic)
	end
	for k = 1, many(4, 2) do
		local a = k * 1.4
		part(m, CYL, V3(0.3, 2.8, 2.8), CFrame.new(8 + math.cos(a) * 5, 1.4, 14 + math.sin(a) * 5) * CFrame.Angles(0, 0, rad(90)), C(60, 120, 60), GRASS)
	end
	for i = 1, many(16, 6) do
		local r = Random.new(540 + i)
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(4, 15)
		part(m, BALL, V3(1.6, 0.3, 1.1), CFrame.new(math.cos(a) * d, 1.35, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0), PINK, FABRIC)
	end

	-- САКУРА в центре: ствол, крона, ветви
	-- Крона нарочно скромная: дракон — главный, сакура — то, что он обвил.
	local tp = { V3(0, 2, 0), V3(1.2, 10, 0.5), V3(-0.8, 20, -0.5), V3(0.6, 30, 0.4), V3(0, 36, 0) }
	tube(m, tp, 6.4, 3.0, BARK, BARK_D, WOOD)
	foliage(m, tp[5] + V3(0, 4, 0), 9, 6, { PINK, PINK_L, PINK_D }, 7, 22, 3.0, 2.2, 550)
	for k = 0, 4 do
		local a = k * 1.26 + 0.3
		local from = tp[4]
		local tip = from + V3(math.cos(a) * 9, 3 + (k % 2) * 3, math.sin(a) * 9)
		tube(m, { from, from:Lerp(tip, 0.5) + V3(0, 2, 0), tip }, 2.4, 1.0, BARK_D, BARK, WOOD)
		foliage(m, tip, 4.5, 3.2, { PINK, PINK_L, PINK_D }, 4, 10, 2.6, 1.9, 560 + k)
	end

	-- ТЕЛО ДРАКОНА: спираль вокруг ствола СНАРУЖИ кроны, два оборота,
	-- поднимается выше кроны — голова над макушкой сакуры
	local body = {}
	local turns, n = 2.0, 32
	for i = 0, n do
		local t = i / n
		local a = t * turns * math.pi * 2 + 0.8
		local rr = 12.5 - t * 2.0
		body[#body + 1] = V3(math.cos(a) * rr, 3 + t * 43, math.sin(a) * rr)
	end
	tube(m, body, 7.6, 3.8, GOLD, GOLD_D, METAL)
	for i = 1, #body - 1 do
		local t = (i - 1) / (n - 1)
		local d = 7.6 - t * 3.8
		local p = body[i]:Lerp(body[i + 1], 0.5)
		local dir = (body[i + 1] - body[i]).Unit
		local inw = V3(-p.X, 0, -p.Z).Unit     -- к стволу: брюхо внутрь, хребет наружу
		part(m, BALL, V3(d * 0.7, d * 0.28, (body[i + 1] - body[i]).Magnitude * 1.1), CFrame.lookAt(p + inw * d * 0.36, p + inw * d * 0.36 + dir), BELLY, METAL)
		-- чешуя: три ряда полукруглых пластин по наружной стороне
		for k = -1, 1 do
			local sp = p - inw * d * 0.42 + V3(0, d * 0.12 * k, 0) + dir * (k * (body[i + 1] - body[i]).Magnitude * 0.3)
			local sc = part(m, BALL, V3(d * 0.36, d * 0.36, d * 0.16), CFrame.lookAt(sp, sp - inw) * CFrame.Angles(0, 0, rad(20)), (k == 0) and GOLD_L or GOLD, METAL)
			sc.Reflectance = 0.2
		end
		-- гребень: цветущие кисти торчат из хребта
		if i % 3 == 0 and i > 2 and i < #body - 3 then
			local top = p - inw * (d * 0.5) + V3(0, d * 0.35, 0)
			foliage(m, top - inw * 1.5, 2.8 + d * 0.15, 2.2 + d * 0.1, { PINK, PINK_D, PINK_L }, 3, 7, 2.2, 1.6, 570 + i)
		end
		-- плавники-лопасти по бокам через оборот
		if i % 8 == 4 then
			local side = dir:Cross(inw).Unit
			for _, sd in ipairs({ -1, 1 }) do
				for j = 0, 2 do
					leaf(m, p + side * sd * d * 0.4, side * sd + V3(0, 0.6 - j * 0.4, 0), 5 - j, 1.6, (j == 1) and RED or GOLD_D, METAL)
				end
			end
		end
	end
	-- ЛАПЫ: две у земли, две на середине, золотые с когтями
	for k, seg in ipairs({ 4, 7, 15, 18 }) do
		local p = body[seg]
		local side = (k % 2 == 0) and 1 or -1
		local out = V3(p.X, 0, p.Z).Unit
		local root = p + out * 2.4 + V3(0, -1, 0)
		local elbow = root + out * 4.4 + V3(0, -1.5, 0) + V3(-out.Z, 0, out.X) * side * 2.4
		local paw = elbow + out * 3 + V3(0, -4, 0)
		if seg <= 7 then paw = V3(paw.X, 2.6, paw.Z) end
		tube(m, { root, elbow, paw }, 3.4, 2.2, GOLD_D, GOLD, METAL)
		part(m, BALL, V3(3.4, 2.2, 3.6), CFrame.new(paw), GOLD, METAL)
		for c = -1, 1 do
			local claw = paw + out * 2.0 + V3(-out.Z, 0, out.X) * c * 1.3
			tube(m, { paw, claw + V3(0, -0.8, 0) }, 1.1, 0.3, C(240, 240, 250), C(220, 220, 230), METAL)
		end
	end
	-- ГОЛОВА над макушкой сакуры, смотрит вперёд-вниз (+Z)
	local neck = body[#body]
	local hp = neck + V3(-neck.X * 0.35, 5, 6)
	tube(m, { neck, neck:Lerp(hp, 0.5) + V3(0, 1, 0), hp - V3(0, 0, 3) }, 5.2, 4.6, GOLD, GOLD_D, METAL)
	local head = CFrame.new(hp) * CFrame.Angles(rad(-16), 0, 0)
	part(m, BALL, V3(9.6, 8, 12.5), head, GOLD, METAL)
	part(m, BALL, V3(6.8, 4.6, 9.4), head * CFrame.new(0, -1.2, 5.2), GOLD_L, METAL)
	part(m, BALL, V3(7.0, 2.4, 8.4), head * CFrame.new(0, -3.4, 4.8), BELLY, METAL)
	part(m, BALL, V3(4.4, 1.8, 4.4), head * CFrame.new(0, -2.2, 8.0), RED_D, Enum.Material.SmoothPlastic)
	-- жемчужина в пасти
	local pearl = part(m, BALL, V3(3.2, 3.2, 3.2), head * CFrame.new(0, -1.4, 10.4), C(250, 240, 255), NEON)
	pearl.Transparency = 0.1
	-- клыки
	for _, sd in ipairs({ -1, 1 }) do
		part(m, BALL, V3(0.8, 2.4, 0.8), head * CFrame.new(sd * 2.6, -2.6, 8.2) * CFrame.Angles(rad(10), 0, 0), C(240, 240, 250), METAL)
		part(m, BALL, V3(2.4, 2.2, 1.5), head * CFrame.new(sd * 3.0, 1.6, 4.8), EYE, NEON)
		part(m, BALL, V3(1.1, 1.3, 0.8), head * CFrame.new(sd * 3.0, 1.6, 5.5), C(20, 10, 10), Enum.Material.SmoothPlastic)
		part(m, BALL, V3(3.0, 1.6, 2.4), head * CFrame.new(sd * 3.2, 3.0, 4.2) * CFrame.Angles(0, 0, rad(-sd * 20)), GOLD_D, METAL) -- брови
		part(m, BALL, V3(1.3, 1.3, 1.3), head * CFrame.new(sd * 2.2, -1.0, 9.8), GOLD_D, METAL)
		-- рога ветвистые назад-вверх
		local h0 = (head * CFrame.new(sd * 3.2, 3.4, -1)).Position
		local h1 = h0 + V3(sd * 2.5, 5.5, -4)
		local h2 = h1 + V3(sd * 1.5, 6, -2.5)
		tube(m, { h0, h1, h2 }, 2.2, 0.8, GOLD_D, GOLD, METAL)
		tube(m, { h1, h1 + V3(sd * 3.8, 2.8, 1.8) }, 1.3, 0.5, GOLD_D, GOLD, METAL)
		tube(m, { h2 - V3(0, 2, 0), h2 + V3(-sd * 2.4, 2.6, 1.4) }, 1.0, 0.4, GOLD_D, GOLD, METAL)
		-- фонарик на кончике рога
		local lp = h2 + V3(0, -3.2, 0)
		limb(m, h2, lp + V3(0, 0.6, 0), 0.3, GOLD_D, METAL)
		part(m, BALL, V3(2.8, 3.6, 2.8), CFrame.new(lp - V3(0, 1.4, 0)), RED, NEON)
		part(m, CYL, V3(0.5, 2.2, 2.2), CFrame.new(lp + V3(0, 0.6, 0)) * CFrame.Angles(0, 0, rad(90)), GOLD, METAL)
		part(m, CYL, V3(0.5, 2.2, 2.2), CFrame.new(lp - V3(0, 3.4, 0)) * CFrame.Angles(0, 0, rad(90)), GOLD, METAL)
		-- усы волной вперёд
		local w0 = (head * CFrame.new(sd * 2.8, -1.4, 8.4)).Position
		tube(m, { w0, w0 + V3(sd * 4, -1, 4), w0 + V3(sd * 9, 1, 6), w0 + V3(sd * 14, -2, 5) }, 0.7, 0.3, GOLD_L, GOLD, METAL)
		-- красные ленты от рогов вниз
		local rb = { h1, h1 + V3(sd * 4, -3, 3), h1 + V3(sd * 6, -9, 1), h1 + V3(sd * 5, -15, 4) }
		for j = 1, #rb - 1 do
			part(m, BLOCK, V3(1.4, 0.15, (rb[j + 1] - rb[j]).Magnitude), CFrame.lookAt(rb[j]:Lerp(rb[j + 1], 0.5), rb[j + 1]) * CFrame.Angles(0, 0, rad(sd * 30)), (j % 2 == 0) and RED or RED_D, FABRIC)
		end
	end
	-- ГРИВА из цветов от затылка, воротник золотых шипов
	foliage(m, neck + V3(0, 3.5, -2), 8.5, 6, { PINK, PINK_L, PINK_D }, 8, 22, 3.0, 2.2, 580)
	for k = 0, many(7, 4) - 1 do
		local a = k * 0.9 - 2.7
		local base = (head * CFrame.new(math.cos(a) * 4.4, math.sin(a) * 3.8 + 0.5, -4)).Position
		tube(m, { base, base + V3(math.cos(a) * 3, math.sin(a) * 2.6, -3) }, 1.4, 0.4, GOLD_D, GOLD_L, METAL)
	end
	-- хвост: кисточка из цветов и золотые кольца по телу
	foliage(m, body[1] + V3(0, 1, 0), 4, 3, { PINK_D, PINK, PINK_L }, 3, 9, 2.4, 1.8, 590)
	for _, seg in ipairs({ 6, 12, 18, 24 }) do
		local p = body[seg]
		local dir = (body[seg + 1] - body[seg - 1]).Unit
		local d = 7.6 - (seg - 1) / (n - 1) * 3.8
		hoop(m, p, d * 0.56, 0.9, RED, RED_D, FABRIC, CFrame.lookAt(V3(), dir) * CFrame.Angles(rad(90), 0, 0), 16)
	end
	speck(m, V3(0, 28, 4), 24, 16, 32, 0.9, { PINK, PINK_L }, 531, FABRIC)
	speck(m, hp, 10, 6, 12, 0.6, { GOLD_L, C(255, 255, 255) }, 532, NEON)
	glow(pearl, C(255, 210, 220), 30, 1.4)
end

Secrets.list[5] = {
	{ id = "GoldenDragon", name = "Golden Dragon", ru = "Золотой дракон", build = GoldenDragon },
}

----------------------------------------------------------------
-- 6 · ГРИБЫ — два новых кандидата
----------------------------------------------------------------
-- A. Врата спор: два гигантских гриба склонились друг к другу и сомкнули
-- шляпки аркой, в арке стоит светящийся портал, споры спиралью втягиваются
-- в него, по земле к вратам бегут светящиеся нити мицелия.
local function SporeGate(m)
	local CAP, CAP_D, CAP_L = C(120, 60, 180), C(84, 40, 130), C(170, 110, 230)
	local STEM, STEM_D = C(230, 220, 236), C(190, 176, 200)
	local PORTAL, PORTAL_D, PORTAL_C = C(180, 120, 255), C(90, 40, 160), C(255, 240, 255)
	local MYC, MYC_L = C(120, 240, 200), C(220, 255, 240)
	local SOIL, MOSS = C(64, 48, 70), C(110, 90, 140)
	local SPOT = C(240, 230, 250)

	mound(m, 15, SOIL, C(80, 60, 88), Enum.Material.Ground)
	ring(m, V3(0, 2, 0), 12, 16, 2.4, { MOSS, C(90, 70, 110), SOIL }, 700, GRASS, 0.5, 0.5)
	-- НИТИ МИЦЕЛИЯ по земле к вратам, ветвятся
	for k = 0, many(9, 5) - 1 do
		local a = k * 0.7 + 0.2
		local pts = { V3(math.cos(a) * 17, 2.5, math.sin(a) * 17) }
		for j = 1, 4 do
			local aa = a + ((j % 2 == 0) and 0.12 or -0.1)
			pts[#pts + 1] = V3(math.cos(aa) * (17 - j * 3.6), 2.5, math.sin(aa) * (17 - j * 3.6))
		end
		for j = 1, #pts - 1 do
			local v = vein(m, pts[j], pts[j + 1], 0.8 - j * 0.1, (j > 2) and MYC_L or MYC, NEON)
			if v then v.Transparency = 0.2 end
		end
		part(m, BALL, V3(1.4, 0.8, 1.4), CFrame.new(pts[1]), MYC, NEON)
	end
	-- мелкие грибы вдоль нитей
	for k = 0, many(12, 6) - 1 do
		local r = Random.new(710 + k)
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(8, 16)
		local base = V3(math.cos(a) * d, 2.4, math.sin(a) * d)
		local h = r:NextNumber(1.6, 3.4)
		tube(m, { base, base + V3(0, h, 0) }, 0.9, 0.7, STEM, STEM_D, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(h * 1.1, h * 0.55, h * 1.1), CFrame.new(base + V3(0, h + 0.2, 0)), (k % 2 == 0) and CAP or CAP_L, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(h * 0.8, 0.3, h * 0.8), CFrame.new(base + V3(0, h - 0.1, 0)), MYC_L, NEON)
	end

	-- ДВА ГИГАНТА: ножки изгибаются навстречу, шляпки смыкаются сверху
	local function giant(sd, seed)
		local base = V3(sd * 14, 2, 0)
		local pts = { base, base + V3(-sd * 1, 10, 0), base + V3(-sd * 4, 20, 0), base + V3(-sd * 8, 28, 0), base + V3(-sd * 10, 32, 0) }
		tube(m, pts, 9.5, 6.5, STEM, STEM_D, Enum.Material.SmoothPlastic)
		-- кольцо-юбка на ножке, чешуйки
		part(m, CYL, V3(1.4, 11, 11), CFrame.new(pts[2] + V3(0, 3, 0)) * CFrame.Angles(0, 0, rad(90)), STEM_D, FABRIC)
		for k = 0, many(8, 4) - 1 do
			local a = k / 8 * math.pi * 2
			part(m, BALL, V3(2.6, 1.4, 2.8), CFrame.new(pts[2] + V3(math.cos(a) * 5.4, 2.4, math.sin(a) * 5.4)) * CFrame.Angles(0, -a, rad(-25)), STEM_D, FABRIC)
		end
		-- шляпка: половина купола, наклонена к середине
		local capAt = pts[5] + V3(-sd * 3, 4, 0)
		local capCF = CFrame.new(capAt) * CFrame.Angles(0, 0, rad(sd * 35))
		part(m, BALL, V3(26, 13, 26), capCF, CAP, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(23, 7, 23), capCF * CFrame.new(0, -3, 0), CAP_D, Enum.Material.SmoothPlastic)
		hoop(m, (capCF * CFrame.new(0, -1.5, 0)).Position, 12.6, 1.4, CAP_L, PORTAL, NEON, capCF.Rotation, 32)
		-- пятна и светящиеся пластинки
		ring(m, capAt, 7, 8, 3.2, { SPOT }, seed, Enum.Material.SmoothPlastic, 3.6, 0.35)
		for k = 0, many(20, 8) - 1 do
			local a = k / 20 * math.pi * 2
			local g = part(m, BLOCK, V3(0.4, 3.2, 10), capCF * CFrame.new(math.cos(a) * 6.4, -4.8, math.sin(a) * 6.4) * CFrame.Angles(0, -a + rad(90), 0), (k % 2 == 0) and PORTAL or CAP_L, NEON)
			g.Transparency = 0.3
		end
		return capAt
	end
	local cL, cR = giant(-1, 720), giant(1, 721)
	-- ПОРТАЛ в проёме: стоячий диск света, кольцо, спираль спор внутрь
	local pc = V3(0, 20, 0)
	local disk = part(m, CYL, V3(0.6, 22, 22), CFrame.new(pc) * CFrame.Angles(0, rad(90), 0), PORTAL, NEON)
	disk.Transparency = 0.35
	local disk2 = part(m, CYL, V3(0.8, 15, 15), CFrame.new(pc) * CFrame.Angles(0, rad(90), 0), PORTAL_C, NEON)
	disk2.Transparency = 0.5
	part(m, CYL, V3(1.0, 6, 6), CFrame.new(pc) * CFrame.Angles(0, rad(90), 0), C(255, 255, 255), NEON).Transparency = 0.2
	hoop(m, pc, 11.6, 1.6, PORTAL_D, PORTAL, NEON, CFrame.Angles(rad(90), 0, 0), 36)
	hoop(m, pc, 13.2, 0.7, MYC_L, MYC, NEON, CFrame.Angles(rad(90), 0, 0), 36)
	-- руны-камни по кольцу портала
	for k = 0, many(8, 4) - 1 do
		local a = k / 8 * math.pi * 2
		local p = pc + V3(0, math.sin(a) * 12.4, math.cos(a) * 12.4)
		part(m, BLOCK, V3(1.6, 2.6, 2.0), CFrame.new(p) * CFrame.Angles(a, 0, 0), C(90, 70, 110), SLATE)
		part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(p + V3(0.9, 0, 0)), MYC_L, NEON)
	end
	-- спираль спор с обеих сторон, втягивается в центр
	for _, sd in ipairs({ -1, 1 }) do
		for i = 0, many(30, 12) do
			local t = i / 30
			local a = t * 4.5 + sd
			local d = 2 + t * 12
			local p = pc + V3(sd * (2 + t * 10), math.sin(a) * d, math.cos(a) * d)
			local sz = 0.6 + t * 1.0
			part(m, BALL, V3(sz, sz, sz), CFrame.new(p), (i % 2 == 0) and PORTAL_C or MYC_L, NEON)
		end
	end
	speck(m, pc, 16, 12, 24, 0.5, { PORTAL_C, MYC_L, CAP_L }, 730, NEON)
	-- фонарики-споры на ножках подвешены
	for _, sd in ipairs({ -1, 1 }) do
		for j = 1, 3 do
			local at = V3(sd * (12 - j * 1.5), 8 + j * 5, sd * 4)
			limb(m, at + V3(0, 3, 0), at, 0.3, STEM_D, Enum.Material.SmoothPlastic)
			part(m, BALL, V3(1.8, 2.4, 1.8), CFrame.new(at - V3(0, 1.2, 0)), MYC_L, NEON).Transparency = 0.15
		end
	end
	glow(disk2, C(200, 150, 255), 36, 1.7)
end

-- B. Светопад: ярусный гриб-башня, с верхней шляпки по кромкам ярусов
-- льётся светящаяся слизь в сияющий пруд, брызги и пена, светлячки.
local function Glowfall(m)
	-- Шляпки тёмные, сине-зелёные, чтобы светящиеся потоки на них читались;
	-- первый заход с бирюзовыми шляпками выглядел свадебным тортом.
	local CAP, CAP_D, CAP_L = C(34, 84, 104), C(22, 56, 72), C(60, 120, 140)
	local STEM, STEM_D = C(236, 226, 210), C(196, 184, 166)
	local GLOW, GLOW_L, GLOW_D = C(120, 255, 200), C(230, 255, 245), C(60, 200, 150)
	local SOIL, MOSS = C(56, 52, 66), C(96, 150, 110)
	local SPOT = C(200, 230, 236)

	mound(m, 15, SOIL, C(72, 66, 84), Enum.Material.Ground)
	-- ПРУД у подножия с пенным кольцом и камнями
	local pool = part(m, CYL, V3(0.6, 30, 30), CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, rad(90)), GLOW, NEON)
	pool.Transparency = 0.35
	part(m, CYL, V3(0.7, 22, 22), CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, rad(90)), GLOW_L, NEON).Transparency = 0.55
	ring(m, V3(0, 1.8, 0), 15.6, 24, 2.4, { C(110, 108, 120), C(140, 138, 150), MOSS }, 750, PEBBLE, 0.5, 0.5)
	ring(m, V3(0, 1.9, 0), 11, 22, 1.8, { GLOW_L }, 751, NEON, 0.3, 0.3)
	-- мелкие грибы «пьют» у пруда, мох
	for k = 0, many(10, 5) - 1 do
		local r = Random.new(760 + k)
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(14, 18)
		local base = V3(math.cos(a) * d, 2.4, math.sin(a) * d)
		local h = r:NextNumber(1.6, 3.6)
		local lean = V3(-math.cos(a) * 0.4, 1, -math.sin(a) * 0.4).Unit
		tube(m, { base, base + lean * h }, 0.9, 0.7, STEM, STEM_D, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(h * 1.2, h * 0.6, h * 1.2), CFrame.new(base + lean * (h + 0.2)), (k % 2 == 0) and CAP or CAP_L, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(h * 0.9, 0.3, h * 0.9), CFrame.new(base + lean * (h - 0.2)), GLOW_L, NEON)
	end
	-- БАШНЯ: ножка и четыре яруса шляпок, каждая меньше предыдущей
	local tiers = { { y = 13, r = 18 }, { y = 26, r = 12.5 }, { y = 37, r = 8 } }
	tube(m, { V3(0, 1, 0), V3(0.5, 14, 0.3), V3(-0.4, 28, -0.3), V3(0, 42, 0) }, 8.5, 4.5, STEM, STEM_D, Enum.Material.SmoothPlastic)
	for i, t in ipairs(tiers) do
		part(m, BALL, V3(t.r * 2, t.r * 1.0, t.r * 2), CFrame.new(0, t.y + t.r * 0.1, 0), (i % 2 == 0) and CAP_L or CAP, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(t.r * 1.8, t.r * 0.35, t.r * 1.8), CFrame.new(0, t.y - t.r * 0.18, 0), CAP_D, Enum.Material.SmoothPlastic)
		ring(m, V3(0, t.y + t.r * 0.42, 0), t.r * 0.55, 8, t.r * 0.22, { SPOT }, 790 + i, Enum.Material.SmoothPlastic, t.r * 0.12, 0.35)
		-- светящиеся пластинки снизу
		for k = 0, many(16, 8) - 1 do
			local a = k / 16 * math.pi * 2
			local g = part(m, BLOCK, V3(0.35, 1.6, t.r * 0.8), CFrame.new(math.cos(a) * t.r * 0.55, t.y - t.r * 0.3, math.sin(a) * t.r * 0.55) * CFrame.Angles(0, -a + rad(90), 0), GLOW, NEON)
			g.Transparency = 0.3
		end
		-- лужа слизи на шляпке и ПОТОКИ через кромку: лист + пена
		part(m, BALL, V3(t.r * 1.5, 1.0, t.r * 1.5), CFrame.new(0, t.y + t.r * 0.3, 0), GLOW_L, NEON).Transparency = 0.3
		local falls = (i == 1) and 5 or 3
		for k = 0, many(falls, 2) - 1 do
			local a = k / falls * math.pi * 2 + i * 0.5
			local lipAt = V3(math.cos(a) * t.r * 0.92, t.y + t.r * 0.12, math.sin(a) * t.r * 0.92)
			local lower = tiers[i - 1]
			local floorY = lower and (lower.y + lower.r * 0.3) or 1.8
			local h = lipAt.Y - floorY
			-- губа, через которую переливается
			part(m, BALL, V3(3.4, 1.2, 2.2), CFrame.new(lipAt) * CFrame.Angles(0, -a, 0), GLOW_L, NEON)
			-- лист воды: два слоя разной ширины и прозрачности, слегка наружу
			local out = V3(math.cos(a), 0, math.sin(a))
			local mid = lipAt + out * 1.6 + V3(0, -h / 2, 0)
			local sheet = part(m, BLOCK, V3(2.8, h, 0.5), CFrame.lookAt(mid, mid + out) * CFrame.Angles(0, 0, 0), GLOW, NEON)
			sheet.Transparency = 0.35
			local sheet2 = part(m, BLOCK, V3(1.6, h * 0.9, 0.7), CFrame.lookAt(mid + out * 0.2, mid + out), GLOW_L, NEON)
			sheet2.Transparency = 0.2
			for j = 1, many(3, 2) do
				part(m, BALL, V3(1.0, h * 0.25, 0.6), CFrame.new(mid + out * 0.5 + V3(0, (j - 2) * h * 0.3, 0)), GLOW_L, NEON).Transparency = 0.1
			end
			-- всплеск внизу
			part(m, BALL, V3(4, 1.0, 3), CFrame.new(lipAt.X + out.X * 2.2, floorY + 0.4, lipAt.Z + out.Z * 2.2), GLOW_L, NEON).Transparency = 0.2
			for j = 0, many(4, 2) - 1 do
				local b = a + (j - 1.5) * 0.4
				part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(lipAt.X + math.cos(b) * 3.2, floorY + 1.2 + (j % 2), lipAt.Z + math.sin(b) * 3.2), GLOW_L, NEON)
			end
		end
	end
	-- макушка: маленький купол, из которого всё течёт, с сияющим родником
	part(m, BALL, V3(7, 4.4, 7), CFrame.new(0, 43, 0), CAP_D, Enum.Material.SmoothPlastic)
	local spring = part(m, BALL, V3(4.4, 3.2, 4.4), CFrame.new(0, 44.6, 0), GLOW_L, NEON)
	for k = 0, 5 do
		local a = k * 1.05
		part(m, BALL, V3(1.2, 0.9, 1.2), CFrame.new(math.cos(a) * 2.8, 45.4, math.sin(a) * 2.8), GLOW, NEON)
	end
	-- мох по ножке, лианы слизи, светлячки
	for i = 0, 6 do
		local a = i * 0.9
		part(m, BALL, V3(3.6, 2.0, 3.0), CFrame.new(math.cos(a) * 4.4, 3 + i * 5.2, math.sin(a) * 4.4) * CFrame.Angles(0, -a, 0), (i % 2 == 0) and MOSS or C(70, 120, 90), GRASS)
	end
	speck(m, V3(0, 20, 0), 22, 18, 30, 0.5, { GLOW_L, GLOW, C(255, 255, 220) }, 780, NEON)
	glow(spring, C(140, 255, 210), 34, 1.6)
end

Secrets.list[6] = {
	{ id = "SporeGate", name = "Spore Gate", ru = "Врата спор", build = SporeGate },
	{ id = "Glowfall", name = "Glowfall", ru = "Светопад", build = Glowfall },
}

----------------------------------------------------------------
-- 7 · КРИСТАЛЛЫ — Упавшая звезда и Древо сияния
----------------------------------------------------------------
-- Упавшая звезда. Второй проход («намного больше деталей и эффектов»):
-- вал кратера из вздыбленных плит, борозда падения позади с обломками
-- и тлеющей пылью, звезда крупнее и гранёнее с ореолом-обручем, дым,
-- три орбиты парящих глыб с кристаллами и светящимся низом, пять лучей
-- веером, кристаллы из трещин, звёздная пыль.
local function FallenStar(m)
	local ROCK, ROCK_D, ROCK_L = C(66, 62, 80), C(42, 40, 54), C(96, 92, 110)
	local HOT, HOT_L = C(255, 200, 90), C(255, 246, 210)
	local STAR = C(255, 236, 160)
	local CYAN = C(120, 220, 255)
	local SMOKE = C(120, 116, 130)

	mound(m, 17, ROCK_D, ROCK, SLATE)
	part(m, CYL, V3(0.8, 28, 28), CFrame.new(0, 3.4, 0) * CFrame.Angles(0, 0, rad(90)), ROCK_D, SLATE)
	-- ВАЛ: глыбы и вздыбленные плиты корки, отогнутые наружу
	local r = Random.new(950)
	for k = 0, many(20, 10) - 1 do
		local a = (k / 20) * math.pi * 2
		local d = 15 + r:NextNumber(-1, 1)
		local sz = r:NextNumber(5, 8.5)
		part(m, BALL, V3(sz, sz * 0.7, sz * 0.8), CFrame.new(math.cos(a) * d, 4 + sz * 0.2, math.sin(a) * d) * CFrame.Angles(0, -a, rad(r:NextNumber(-15, 15))), (k % 3 == 0) and ROCK_L or ROCK, SLATE)
		if k % 2 == 0 then
			local plate = part(m, BLOCK, V3(6, 1.2, 4.4), CFrame.new(math.cos(a) * (d + 3), 6.5, math.sin(a) * (d + 3)) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-35)), ROCK_L, SLATE)
			part(m, BALL, V3(6.4, 1.4, 4.8), plate.CFrame, ROCK, SLATE)
		end
	end
	ring(m, V3(0, 3.6, 0), 21, 18, 2.6, { ROCK, ROCK_D, ROCK_L }, 951, PEBBLE, 0.6, 0.6)
	-- БОРОЗДА падения позади (−Z): рытвина с обломками и тлеющей пылью
	for j = 0, many(7, 4) - 1 do
		local z = -16 - j * 3.2
		local w = 9 - j * 0.8
		part(m, BALL, V3(w, 2.2, 4.4), CFrame.new((j % 2 == 0) and 0.8 or -0.8, 2.8, z), ROCK_D, SLATE)
		part(m, BALL, V3(w * 0.5, 0.6, 3), CFrame.new(0, 3.5, z), HOT, NEON).Transparency = 0.4 + j * 0.06
		for k = 1, many(3, 2) do
			local sd = (k % 2 == 0) and 1 or -1
			part(m, BALL, V3(2.2, 1.6, 2.0), CFrame.new(sd * (w * 0.6 + 1), 3.4, z + k), (k % 2 == 0) and ROCK_L or ROCK, PEBBLE)
		end
	end
	-- трещины по дну, светятся от центра к валу
	for k = 0, many(11, 6) - 1 do
		local a = k * 0.57 + 0.2
		local pts = { V3(math.cos(a) * 2, 3.9, math.sin(a) * 2) }
		for j = 1, 3 do
			local aa = a + (j % 2 == 0 and 0.18 or -0.14)
			pts[#pts + 1] = V3(math.cos(aa) * (2 + j * 4.4), 3.9, math.sin(aa) * (2 + j * 4.4))
		end
		for j = 1, #pts - 1 do
			local v = vein(m, pts[j], pts[j + 1], 1.3 - j * 0.25, (j == 1) and HOT_L or HOT, NEON)
			if v then v.Transparency = 0.1 end
		end
		-- кристалл из трещины
		if k % 2 == 0 then
			crystal(m, pts[3], V3(math.cos(a) * 0.4, 1, math.sin(a) * 0.4), 3 + (k % 3), 1.2, (k % 4 == 0) and CYAN or STAR, GLASS)
		end
	end
	-- ЗВЕЗДА: ядро, пять больших лучей, пять малых, огранка — призмы
	local sc = V3(0, 11, 0)
	local star = CFrame.new(sc) * CFrame.Angles(rad(-35), rad(12), 0)
	local core = part(m, BALL, V3(9, 9, 9), star, HOT_L, NEON)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2 + rad(90)
		local dir = star:VectorToWorldSpace(V3(math.cos(a), math.sin(a), 0))
		crystal(m, sc + dir * 2, dir, 14, 5.0, STAR, NEON)
		-- рёбра луча
		for _, sd in ipairs({ -1, 1 }) do
			local side = star:VectorToWorldSpace(V3(-math.sin(a), math.cos(a), 0)) * sd
			local v = rib(m, sc + dir * 3 + side * 1.6, sc + dir * 13 + side * 0.4, 0.6, HOT_L, NEON)
			if v then v.Transparency = 0.1 end
		end
	end
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2 + rad(126)
		local dir = star:VectorToWorldSpace(V3(math.cos(a), math.sin(a), 0))
		crystal(m, sc + dir * 2.5, dir, 7, 2.4, HOT, NEON)
	end
	-- ореол: два обруча в плоскости звезды и наклонный, сияние
	hoop(m, sc, 12, 0.6, HOT_L, STAR, NEON, star.Rotation, 40)
	hoop(m, sc, 15, 0.35, CYAN, HOT_L, NEON, star.Rotation * CFrame.Angles(rad(25), 0, 0), 40)
	part(m, BALL, V3(22, 22, 22), star, HOT, NEON).Transparency = 0.82
	for j = 0, 2 do
		part(m, BALL, V3(5 - j, 24 + j * 10, 5 - j), CFrame.new(sc + V3(0, 13 + j * 7, 0)), HOT_L, NEON).Transparency = 0.6 + j * 0.12
	end
	-- пять ЛУЧЕЙ веером в небо
	for k = 0, many(5, 3) - 1 do
		local a = k / 5 * math.pi * 2 + 0.3
		local dir = V3(math.cos(a) * 0.35, 1, math.sin(a) * 0.35).Unit
		local b = part(m, BLOCK, V3(0.4, 30, 2.6), CFrame.lookAt(sc + dir * 18, sc + dir * 34) * CFrame.Angles(rad(90), 0, 0), (k % 2 == 0) and STAR or CYAN, NEON)
		b.Transparency = 0.5
	end
	-- ДЫМ над кратером: серые клубы, всё прозрачнее кверху
	for j = 0, many(6, 3) - 1 do
		local a = j * 1.1
		local s = 4 + j * 1.2
		part(m, BALL, V3(s, s * 0.8, s), CFrame.new(math.cos(a) * (3 + j), 8 + j * 4, math.sin(a) * (3 + j) - 4), SMOKE, Enum.Material.SmoothPlastic).Transparency = 0.45 + j * 0.08
	end
	-- ПАРЯЩИЕ ГЛЫБЫ: три орбиты
	local function boulder(p, sz, seed)
		local rr = Random.new(seed)
		part(m, BALL, V3(sz, sz * 0.8, sz * 0.9), CFrame.new(p) * CFrame.Angles(rr:NextNumber(0, 1), rr:NextNumber(0, 3), 0), ROCK, SLATE)
		part(m, BALL, V3(sz * 0.7, sz * 0.5, sz * 0.7), CFrame.new(p - V3(0, sz * 0.32, 0)), ROCK_D, SLATE)
		part(m, BALL, V3(sz * 0.55, sz * 0.2, sz * 0.55), CFrame.new(p - V3(0, sz * 0.46, 0)), HOT, NEON).Transparency = 0.3
		for j = 1, many(3, 2) do
			local a = rr:NextNumber(0, math.pi * 2)
			crystal(m, p + V3(math.cos(a) * sz * 0.3, sz * 0.25, math.sin(a) * sz * 0.3), V3(math.cos(a) * 0.3, 1, math.sin(a) * 0.3), rr:NextNumber(2, 4), rr:NextNumber(0.8, 1.4), (j % 2 == 0) and CYAN or STAR, GLASS)
		end
		for j = 1, many(5, 2) do
			local a = rr:NextNumber(0, math.pi * 2)
			local q = p + V3(math.cos(a) * sz * rr:NextNumber(0.5, 0.9), -sz * rr:NextNumber(0.4, 1.3), math.sin(a) * sz * rr:NextNumber(0.5, 0.9))
			part(m, BALL, V3(1.0, 0.8, 1.0), CFrame.new(q), ROCK_L, PEBBLE)
		end
	end
	orbit(m, V3(0, 22, 0), 18, 7, 960, CFrame.Angles(rad(12), 0, rad(-9)), function(p, a, i) boulder(p, 5.5 + (i % 3), 970 + i) end)
	orbit(m, V3(0, 31, 0), 12, 5, 961, CFrame.Angles(rad(-10), 0, rad(14)), function(p, a, i) boulder(p, 3.6 + (i % 2), 980 + i) end)
	orbit(m, V3(0, 40, 0), 7, 3, 962, CFrame.Angles(rad(20), 0, rad(-20)), function(p, a, i) boulder(p, 2.6, 990 + i) end)
	speck(m, V3(0, 20, 0), 17, 16, 40, 0.5, { HOT_L, STAR, CYAN }, 995, NEON)
	glow(core, C(255, 220, 150), 42, 1.9)
end

-- Древо сияния. Второй проход («намного больше деталей и объёма»):
-- корни чёрного кристалла со световыми жилами по земле, восемь ветвей
-- с плотными гроздьями призм, стеклянные листья-дольки по всей кроне
-- в градиенте, занавесы сияния — волнистые полупрозрачные полотна вокруг
-- кроны, лучи, парящие осколки.
local function AuroraTree(m)
	local OBS, OBS_L = C(26, 24, 34), C(56, 50, 70)
	local ROCK, ROCK_D = C(80, 80, 96), C(54, 54, 66)
	local GRADE = { C(80, 250, 160), C(80, 240, 230), C(90, 190, 255), C(160, 120, 255), C(240, 120, 230) }

	mound(m, 15, ROCK_D, ROCK, SLATE)
	ring(m, V3(0, 2, 0), 12, 14, 3.0, { ROCK, ROCK_D, OBS_L }, 850, PEBBLE, 0.6, 0.6)
	-- КОРНИ: шесть обсидиановых, расползаются по земле с жилами света
	for k = 0, 5 do
		local a = k * 1.05 + 0.2
		local pts = { V3(math.cos(a) * 2, 4, math.sin(a) * 2), V3(math.cos(a) * 7, 3, math.sin(a) * 7), V3(math.cos(a + 0.2) * 12, 2.4, math.sin(a + 0.2) * 12), V3(math.cos(a + 0.35) * 16, 2.2, math.sin(a + 0.35) * 16) }
		tube(m, pts, 4.0, 1.4, OBS, OBS_L, Enum.Material.SmoothPlastic)
		for j = 1, #pts - 1 do
			local v = vein(m, pts[j] + V3(0, 1.4 - j * 0.3, 0), pts[j + 1] + V3(0, 1.2 - j * 0.3, 0), 0.5, GRADE[(k % 3) + 1], NEON)
			if v then v.Transparency = 0.15 end
		end
		crystal(m, pts[4], V3(math.cos(a) * 0.3, 1, math.sin(a) * 0.3), 4 + (k % 2) * 2, 1.4, GRADE[(k % #GRADE) + 1], GLASS)
	end
	for k = 0, many(10, 5) - 1 do
		local a = k * 0.63 + 0.5
		crystal(m, V3(math.cos(a) * 10, 2, math.sin(a) * 10), V3(math.cos(a) * 0.3, 1, math.sin(a) * 0.3), 3 + (k % 3) * 1.5, 1.2, GRADE[(k % #GRADE) + 1], GLASS)
	end
	-- СТВОЛ: стопка обсидиановых призм, жилы света
	local trunk = { V3(0, 2, 0), V3(1.2, 10, 0.4), V3(-0.6, 19, -0.6), V3(0.8, 28, 0.4), V3(0, 35, 0) }
	for i = 1, #trunk - 1 do
		local a, b = trunk[i], trunk[i + 1]
		local mid = a:Lerp(b, 0.5)
		prism(m, CFrame.lookAt(mid, b) * CFrame.Angles(rad(90), 0, 0), 8 - i * 1.2, (b - a).Magnitude + 1.5, OBS, Enum.Material.SmoothPlastic)
	end
	for k = 0, 3 do
		local a = k * 1.57 + 0.4
		local pts = {}
		for i = 1, #trunk do
			local w = 4.1 - i * 0.55
			pts[#pts + 1] = trunk[i] + V3(math.cos(a + i * 0.3) * w, 0, math.sin(a + i * 0.3) * w)
		end
		for i = 1, #pts - 1 do
			local v = vein(m, pts[i], pts[i + 1], 0.55, GRADE[(k % 3) + 1], NEON)
			if v then v.Transparency = 0.15 end
		end
	end
	-- ВЕТВИ: восемь, две яруса, гроздья призм и стеклянные листья
	local function cluster(at, n, size, tier, seed)
		local r = Random.new(seed)
		for i = 1, many(n, 5) do
			local a = r:NextNumber(0, math.pi * 2)
			local e = r:NextNumber(-0.6, 1.2)
			local d = size * r:NextNumber(0.2, 1.0)
			local p = at + V3(math.cos(a) * math.cos(e) * d, math.sin(e) * d * 0.8, math.sin(a) * math.cos(e) * d)
			local col = GRADE[math.clamp(tier + r:NextInteger(-1, 1), 1, #GRADE)]
			local len = r:NextNumber(3.0, 6.5)
			local dir = (p - at + V3(0, 1.4, 0)).Unit
			crystal(m, p - dir * len * 0.3, dir, len, r:NextNumber(1.1, 2.0), col, GLASS)
		end
		shell(m, at, size * 1.1, size * 0.9, n * 2, 2.6, { GRADE[math.clamp(tier, 1, 5)], GRADE[math.clamp(tier + 1, 1, 5)], C(255, 255, 255) }, seed + 1, GLASS, 0.35)
	end
	for k = 0, 7 do
		local a = k * 0.785 + 0.5
		local i0 = 2 + (k % 3)
		local from = trunk[i0]
		local reach = 9 + (k % 2) * 5
		local tip = from + V3(math.cos(a) * reach, 5 + (k % 2) * 3, math.sin(a) * reach)
		local mid = from:Lerp(tip, 0.5) + V3(0, 2.5, 0)
		for _, seg in ipairs({ { from, mid }, { mid, tip } }) do
			local c = seg[1]:Lerp(seg[2], 0.5)
			prism(m, CFrame.lookAt(c, seg[2]) * CFrame.Angles(rad(90), 0, 0), 2.6, (seg[2] - seg[1]).Magnitude + 0.8, OBS_L, Enum.Material.SmoothPlastic)
		end
		local v = vein(m, from, tip, 0.4, GRADE[(k % #GRADE) + 1], NEON)
		if v then v.Transparency = 0.2 end
		local tier = 1 + math.floor((tip.Y - 10) / 8)
		cluster(tip, 12, 6, tier, 860 + k)
	end
	cluster(trunk[5] + V3(0, 4, 0), 20, 8.5, 4, 870)
	cluster(trunk[5] + V3(0, 10, 0), 10, 4.5, 5, 871)
	-- ЗАНАВЕСЫ СИЯНИЯ: волнистые полотна вокруг кроны, цвет плывёт
	for k = 0, many(6, 3) - 1 do
		local a0 = k * 1.05
		for j = 0, 5 do
			local a = a0 + j * 0.16
			local d = 19 + math.sin(j * 1.3 + k) * 2
			local p = V3(math.cos(a) * d, 36 + math.sin(j * 0.8 + k) * 3, math.sin(a) * d)
			local col = GRADE[((k + j) % #GRADE) + 1]
			local sheet = part(m, BLOCK, V3(3.6, 16 + (j % 2) * 4, 0.3), CFrame.new(p) * CFrame.Angles(0, -a + rad(90), rad(6)), col, NEON)
			sheet.Transparency = 0.6
		end
	end
	-- лучи из кроны и парящие осколки
	for k = 0, many(10, 5) - 1 do
		local a = k / 10 * math.pi * 2
		local top = trunk[5] + V3(0, 6, 0)
		local dir = V3(math.cos(a) * 0.55, 1, math.sin(a) * 0.55).Unit
		part(m, BLOCK, V3(0.35, 24, 2.2), CFrame.lookAt(top + dir * 12, top + dir * 24) * CFrame.Angles(rad(90), 0, 0), GRADE[(k % #GRADE) + 1], NEON).Transparency = 0.45
	end
	orbit(m, trunk[5] + V3(0, 2, 0), 24, 8, 880, CFrame.Angles(rad(15), 0, rad(-8)), function(p, a, i)
		crystal(m, p - V3(0, 2, 0), V3(math.cos(a) * 0.3, 1, math.sin(a) * 0.3), 4 + (i % 3), 1.3, GRADE[(i % #GRADE) + 1], GLASS)
	end)
	speck(m, trunk[5], 22, 16, 36, 0.5, GRADE, 890, NEON)
	local lamp = part(m, BALL, V3(1, 1, 1), CFrame.new(trunk[5] + V3(0, 6, 0)), GRADE[2], NEON)
	lamp.Transparency = 1
	glow(lamp, C(120, 240, 200), 36, 1.6)
end

Secrets.list[7] = {
	{ id = "FallenStar", name = "Fallen Star", ru = "Упавшая звезда", build = FallenStar },
	{ id = "AuroraTree", name = "Aurora Tree", ru = "Древо сияния", build = AuroraTree },
}

----------------------------------------------------------------
-- 8 · ВУЛКАН — Маленькое солнце и Череп дракона
----------------------------------------------------------------
local STONE, STONE_D, STONE_L = C(58, 52, 56), C(38, 34, 38), C(84, 76, 82)
local LAVA, LAVA_H, LAVA_C = C(255, 122, 40), C(255, 214, 120), C(198, 62, 30)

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

-- Маленькое солнце — САМЫЙ РЕДКИЙ секрет. Второй проход («в разы больше
-- деталей»): корона в три слоя и двадцать протуберанцев-петель, пятна
-- и волокна, солнечный ветер лучами, три орбиты планет с лунами и кольцами,
-- пояс астероидов, две кометы с хвостами, золотые листья с жилками,
-- стебель с золотыми обручами, обугленные камни и трещины у корня.
local function SolarBloom(m)
	local SUN, SUN_L, SUN_C = C(255, 200, 60), C(255, 250, 220), C(255, 140, 40)
	local STEM_, STEM_D = C(50, 42, 40), C(32, 26, 26)
	local GOLDL, GOLDD = C(240, 190, 80), C(184, 130, 40)
	local PLANET = { C(90, 150, 255), C(200, 90, 60), C(120, 200, 120), C(220, 200, 150), C(180, 120, 255), C(240, 240, 250) }
	local ICE = C(200, 240, 255)

	ashFloor(m, 14, 1300)
	for k = 0, many(8, 4) - 1 do
		local a = k * 0.8 + 0.3
		stone(m, CFrame.new(math.cos(a) * 12, 3.2, math.sin(a) * 12) * CFrame.Angles(0, a, rad(10)), V3(4.5, 3.2, 3.8), (k % 2 == 0) and STONE or STONE_D, Enum.Material.Basalt)
		part(m, BALL, V3(1.2, 0.8, 1.2), CFrame.new(math.cos(a) * 12, 4.6, math.sin(a) * 12), LAVA, NEON)
	end
	-- СТЕБЕЛЬ с золотыми обручами и шипами, листья с жилками
	local sp = { V3(0, 3, 0), V3(0, 12, 0.5), V3(0, 22, 1.5), V3(0, 30, 3) }
	tube(m, sp, 5.0, 2.6, STEM_, STEM_D, Enum.Material.Basalt)
	for _, t in ipairs({ 0.25, 0.5, 0.75 }) do
		local i = math.floor(t * 3) + 1
		local p = sp[i]:Lerp(sp[i + 1], t * 3 - (i - 1))
		hoop(m, p, 2.4 - t * 0.6, 0.7, GOLDL, GOLDD, METAL, nil, 16)
	end
	for k = 0, 4 do
		local a = k * 1.25 + 0.4
		local at = sp[2 + (k % 2)] + V3(0, (k % 3) * 1.5, 0)
		local dir = V3(math.cos(a), 0.3, math.sin(a))
		leaf(m, at, dir, 12, 6.5, GOLDL, METAL)
		leaf(m, at + V3(0, 0.6, 0), dir, 9, 4.5, GOLDD, METAL)
		local v = rib(m, at + dir.Unit * 1.5 + V3(0, 1.0, 0), at + dir.Unit * 10 + V3(0, 1.0, 0), 0.5, SUN_L, NEON)
		if v then v.Transparency = 0.2 end
		for j = 1, many(4, 2) do
			local q = at + dir.Unit * (2 + j * 2) + V3(0, 0.9, 0)
			local side = V3(-dir.Z, 0, dir.X).Unit
			rib(m, q, q + side * 2.2 + dir.Unit * 1.2, 0.3, SUN_C, NEON)
			rib(m, q, q - side * 2.2 + dir.Unit * 1.2, 0.3, SUN_C, NEON)
		end
	end
	-- СОЛНЦЕ: ядро и корона в три слоя, пятна, волокна, протуберанцы-петли
	local sc = sp[4] + V3(0, 8, 3)
	local core = part(m, BALL, V3(15, 15, 15), CFrame.new(sc), SUN_L, NEON)
	part(m, BALL, V3(19, 19, 19), CFrame.new(sc), SUN, NEON).Transparency = 0.45
	part(m, BALL, V3(24, 24, 24), CFrame.new(sc), SUN_C, NEON).Transparency = 0.75
	part(m, BALL, V3(30, 30, 30), CFrame.new(sc), SUN_C, NEON).Transparency = 0.9
	local r = Random.new(1320)
	for i = 1, many(16, 6) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-1, 1)
		local ce = math.cos(e)
		local p = sc + V3(math.cos(a) * ce * 7.4, math.sin(e) * 7.4, math.sin(a) * ce * 7.4)
		part(m, BALL, V3(2.4, 2.4, 1.2), CFrame.lookAt(p, sc), SUN_C, NEON)
		part(m, BALL, V3(1.2, 1.2, 0.8), CFrame.lookAt(p + (p - sc).Unit * 0.3, sc), C(200, 80, 30), NEON)
	end
	for k = 0, many(20, 10) - 1 do
		local a = k / 20 * math.pi * 2
		local e = ((k % 3) - 1) * 0.5
		local dir = V3(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
		local len = 8 + (k % 3) * 3
		local base = sc + dir * 7
		if k % 4 == 0 then
			-- петля-протуберанец: дуга от поверхности к поверхности
			local dir2 = V3(math.cos(a + 0.5) * math.cos(e), math.sin(e) + 0.2, math.sin(a + 0.5) * math.cos(e)).Unit
			local b2 = sc + dir2 * 7
			local apex = (base + b2) * 0.5 + (dir + dir2).Unit * 7
			tube(m, { base, base:Lerp(apex, 0.5) + dir * 2, apex, apex:Lerp(b2, 0.5) + dir2 * 2, b2 }, 1.6, 1.2, SUN, SUN_C, NEON)
		else
			local pts = { base, base + dir * len * 0.6 + V3(0, len * 0.25, 0), base + dir * len + V3(0, len * 0.1, 0) }
			tube(m, pts, 2.6, 0.5, (k % 2 == 0) and SUN or SUN_C, SUN_L, NEON)
			flame(m, pts[3] - V3(0, 1, 0), 4, 1.8, SUN_L, SUN_C, 1310 + k)
		end
	end
	-- солнечный ветер: тонкие лучи наружу
	for k = 0, many(24, 10) - 1 do
		local a = k / 24 * math.pi * 2
		local e = math.sin(k * 1.7) * 0.6
		local dir = V3(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
		local b = part(m, BLOCK, V3(0.25, 0.25, 12 + (k % 3) * 4), CFrame.lookAt(sc + dir * 20, sc + dir * 30), SUN_L, NEON)
		b.Transparency = 0.55
	end
	-- ПЛАНЕТЫ: три орбиты с лунами и кольцами, пояс астероидов, кометы
	for i, orb in ipairs({ { r = 18, tilt = CFrame.Angles(rad(20), 0, 0) }, { r = 25, tilt = CFrame.Angles(rad(-25), rad(30), 0) }, { r = 32, tilt = CFrame.Angles(rad(8), rad(-40), rad(15)) } }) do
		hoop(m, sc, orb.r, 0.35, GOLDD, GOLDL, METAL, orb.tilt, 44)
		orbit(m, sc, orb.r, 2 + i, 1330 + i, orb.tilt, function(p, a, j)
			local sz = 2.4 + (j % 3) * 0.9 + i * 0.4
			local col = PLANET[((i * 2 + j) % #PLANET) + 1]
			part(m, BALL, V3(sz, sz, sz), CFrame.new(p), col, Enum.Material.SmoothPlastic)
			part(m, BALL, V3(sz * 0.6, sz * 0.5, sz * 0.6), CFrame.new(p + V3(sz * 0.2, sz * 0.25, sz * 0.2)), col:Lerp(C(255, 255, 255), 0.35), Enum.Material.SmoothPlastic)
			part(m, BALL, V3(sz * 0.7, sz * 0.3, sz * 0.5), CFrame.new(p + V3(-sz * 0.15, -sz * 0.2, sz * 0.3)), col:Lerp(C(0, 0, 0), 0.25), Enum.Material.SmoothPlastic)
			if j == 2 then
				part(m, CYL, V3(0.25, sz * 2.4, sz * 2.4), CFrame.new(p) * CFrame.Angles(rad(70), rad(20), rad(90)), GOLDL, METAL)
				part(m, CYL, V3(0.2, sz * 1.9, sz * 1.9), CFrame.new(p) * CFrame.Angles(rad(70), rad(20), rad(90)), C(240, 220, 170), METAL)
			end
			if j % 2 == 1 then
				part(m, BALL, V3(sz * 0.4, sz * 0.4, sz * 0.4), CFrame.new(p + V3(sz * 0.9, sz * 0.3, 0)), ICE, Enum.Material.SmoothPlastic)
			end
		end)
	end
	local ab = Random.new(1350)
	for k = 1, many(36, 14) do
		local a = ab:NextNumber(0, math.pi * 2)
		local d = 28.5 + ab:NextNumber(-1.2, 1.2)
		local p = sc + CFrame.Angles(rad(8), rad(-40), rad(15)):VectorToWorldSpace(V3(math.cos(a) * d, ab:NextNumber(-0.8, 0.8), math.sin(a) * d))
		local sz = ab:NextNumber(0.5, 1.3)
		part(m, BALL, V3(sz, sz * 0.8, sz * 1.1), CFrame.new(p) * CFrame.Angles(a, 0, 0), (k % 3 == 0) and STONE_L or STONE, PEBBLE)
	end
	for _, cm in ipairs({ { a = 0.8, e = 0.5 }, { a = 3.6, e = -0.3 } }) do
		local dir = V3(math.cos(cm.a) * math.cos(cm.e), math.sin(cm.e), math.sin(cm.a) * math.cos(cm.e))
		local head = sc + dir * 36
		part(m, BALL, V3(2.0, 2.0, 2.0), CFrame.new(head), ICE, NEON)
		for j = 1, many(6, 3) do
			local q = head + dir * j * 2.2
			part(m, BALL, V3(1.6 - j * 0.15, 1.6 - j * 0.15, 2.4), CFrame.lookAt(q, q + dir), C(200, 240, 255), NEON).Transparency = 0.2 + j * 0.12
		end
	end
	speck(m, sc, 20, 18, 34, 0.5, { SUN_L, SUN, C(255, 255, 255) }, 1340, NEON)
	glow(core, C(255, 220, 130), 48, 2.2)
end

-- Череп дракона. Второй проход («максимально проработать»): череп
-- с надбровьями, скулами, носовым рогом, гребнем шипов по темени,
-- клыки двух рядов, рога с кольцами, трещины с лавой, лава в глазницах
-- и в пасти с каплями с клыков; позади из пепла — позвонки и рёбра,
-- рядом лапа с когтями; дерево из темени пышнее: пять ветвей, огненная
-- листва, жилы, угли, дым.
local function DragonSkull(m)
	local BONE, BONE_D, BONE_L = C(214, 202, 176), C(160, 148, 124), C(236, 228, 206)
	local BARK, BARK_D = C(40, 32, 34), C(24, 20, 22)
	local FIRE, FIRE_L = C(255, 120, 40), C(255, 220, 110)

	ashFloor(m, 17, 1000)
	-- ЧЕРЕП
	local sk = CFrame.new(0, 12, -2) * CFrame.Angles(rad(-6), 0, 0)
	part(m, BALL, V3(20, 15, 18), sk, BONE, Enum.Material.SmoothPlastic)
	part(m, BALL, V3(18, 10, 12), sk * CFrame.new(0, -2, 9), BONE_L, Enum.Material.SmoothPlastic)
	part(m, BALL, V3(14, 6, 9), sk * CFrame.new(0, -3.5, 15), BONE, Enum.Material.SmoothPlastic)
	-- носовой рог и гребень шипов по темени
	tube(m, { (sk * CFrame.new(0, 0, 16)).Position, (sk * CFrame.new(0, 5, 18)).Position }, 3.0, 0.6, BONE_D, BONE, Enum.Material.SmoothPlastic)
	for j = 0, many(6, 3) - 1 do
		local z = 4 - j * 2.2
		local h = 4 + (3 - math.abs(j - 2.5)) * 0.8
		tube(m, { (sk * CFrame.new(0, 6, z)).Position, (sk * CFrame.new(0, 6 + h, z - 1.5)).Position }, 2.0, 0.5, BONE_D, BONE, Enum.Material.SmoothPlastic)
	end
	for _, sd in ipairs({ -1, 1 }) do
		part(m, BALL, V3(9, 5, 8), sk * CFrame.new(sd * 7, 3.2, 6), BONE_L, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(6.6, 5.6, 5), sk * CFrame.new(sd * 6, 0.6, 8.6), BONE_D, Enum.Material.SmoothPlastic)
		local eye = part(m, BALL, V3(5, 4, 3), sk * CFrame.new(sd * 6, 0.4, 9.8), LAVA, NEON)
		eye.Transparency = 0.1
		part(m, BALL, V3(2, 1.6, 1.4), sk * CFrame.new(sd * 6, 0.6, 11.0), LAVA_H, NEON)
		part(m, BALL, V3(0.9, 1.6, 0.8), sk * CFrame.new(sd * 6, 0.6, 11.6), C(40, 10, 10), Enum.Material.SmoothPlastic)
		part(m, BALL, V3(2.4, 2.0, 2.4), sk * CFrame.new(sd * 3.2, -3.6, 18.4), BONE_D, Enum.Material.SmoothPlastic)
		tube(m, { (sk * CFrame.new(sd * 9.6, -2, 3)).Position, (sk * CFrame.new(sd * 9.8, -4, 8)).Position, (sk * CFrame.new(sd * 7.4, -4.6, 13)).Position }, 2.6, 1.8, BONE, BONE_D, Enum.Material.SmoothPlastic)
		-- шипы на скулах
		for j = 0, 2 do
			tube(m, { (sk * CFrame.new(sd * 9.5, 0, 1 - j * 3)).Position, (sk * CFrame.new(sd * 13, 1.5, 0 - j * 3.4)).Position }, 1.6, 0.4, BONE_D, BONE, Enum.Material.SmoothPlastic)
		end
		-- РОГА: назад и вверх, кольчатые, с трещинами
		local h0 = (sk * CFrame.new(sd * 8, 5, -3)).Position
		local h1 = h0 + V3(sd * 5, 6, -6)
		local h2 = h1 + V3(sd * 3, 9, -3)
		local h3 = h2 + V3(-sd * 1, 7, 2)
		tube(m, { h0, h1, h2, h3 }, 4.4, 1.2, BONE_D, BONE, Enum.Material.SmoothPlastic)
		for j = 1, many(8, 4) do
			local p = h0:Lerp(h2, j / 9)
			local dd = (j <= 4) and (h1 - h0) or (h2 - h1)
			hoop(m, p, 2.5 - j * 0.15, 0.6, BONE_L, BONE_L, Enum.Material.SmoothPlastic, CFrame.lookAt(V3(), dd) * CFrame.Angles(rad(90), 0, 0), 12)
		end
		local v = vein(m, h1 + V3(sd * 1.5, 0, 0), h2 + V3(sd * 0.6, -2, 0), 0.5, LAVA, NEON)
		if v then v.Transparency = 0.2 end
		-- ЗУБЫ верхней челюсти: клыки крупнее у передних
		for j = 0, many(7, 4) - 1 do
			local big = (j == 1) and 1.6 or 1
			part(m, BALL, V3(1.4 * big, 3.2 * big, 1.2 * big), sk * CFrame.new(sd * (2 + j * 1.2), -6.2 - (big - 1), 14.5 - j * 1.7) * CFrame.Angles(rad(8), 0, rad(-sd * 6)), BONE_L, Enum.Material.SmoothPlastic)
		end
	end
	-- трещины по черепу
	for _, cr in ipairs({ { V3(-4, 7, 3), V3(-6, 4, 7), V3(-5, 1, 9) }, { V3(5, 6, -2), V3(8, 3, 1) }, { V3(1, 5, 8), V3(3, 2, 11) } }) do
		for j = 1, #cr - 1 do
			local v = vein(m, (sk * CFrame.new(cr[j])).Position, (sk * CFrame.new(cr[j + 1])).Position, 0.5, LAVA, NEON)
			if v then v.Transparency = 0.25 end
		end
	end
	-- НИЖНЯЯ ЧЕЛЮСТЬ, лава в пасти, капли с клыков
	local jaw = sk * CFrame.new(0, -7, 6) * CFrame.Angles(rad(28), 0, 0)
	part(m, BALL, V3(15, 4.6, 17), jaw * CFrame.new(0, 0, 3), BONE_D, Enum.Material.SmoothPlastic)
	for _, sd in ipairs({ -1, 1 }) do
		tube(m, { (jaw * CFrame.new(sd * 7, 1, -4)).Position, (jaw * CFrame.new(sd * 6.5, 0.6, 5)).Position, (jaw * CFrame.new(sd * 3, 0.4, 11)).Position }, 3.4, 2.4, BONE, BONE_D, Enum.Material.SmoothPlastic)
		for j = 0, many(6, 3) - 1 do
			local big = (j == 1) and 1.5 or 1
			part(m, BALL, V3(1.3 * big, 3.0 * big, 1.1 * big), jaw * CFrame.new(sd * (2.4 + j * 1.2), 2.2 + (big - 1), 10 - j * 1.8) * CFrame.Angles(rad(-8), 0, 0), BONE_L, Enum.Material.SmoothPlastic)
		end
		-- капля лавы с клыка
		local tip = (jaw * CFrame.new(sd * 3.6, 0.2, 8.2)).Position
		part(m, BALL, V3(1.0, 2.2, 1.0), CFrame.new(tip - V3(0, 1.4, 0)), LAVA, NEON)
		part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(tip - V3(0, 3.2, 0)), LAVA_H, NEON)
	end
	local pool = part(m, BALL, V3(12, 2.4, 13), jaw * CFrame.new(0, 1.6, 3), LAVA, NEON)
	pool.Transparency = 0.1
	part(m, BALL, V3(5, 1.6, 6), jaw * CFrame.new(1, 2.4, 4), LAVA_H, NEON)
	for j = 1, many(5, 3) do
		local a = j * 1.2
		part(m, BALL, V3(1.4, 1.0, 1.4), jaw * CFrame.new(math.cos(a) * 3.5, 2.6, 3 + math.sin(a) * 3.5), LAVA_H, NEON).Transparency = 0.2
	end
	-- ПОЗВОНОЧНИК и рёбра позади из пепла, ЛАПА с когтями сбоку
	local spine = { (sk * CFrame.new(0, -2, -9)).Position, V3(2, 8, -15), V3(5, 5, -20), V3(9, 3, -25) }
	for i = 1, #spine - 1 do
		local a, b = spine[i], spine[i + 1]
		for t = 0, 0.75, 0.25 do
			local p = a:Lerp(b, t)
			local dir = (b - a).Unit
			part(m, BALL, V3(3.4, 3.4, 2.4), CFrame.lookAt(p, p + dir), (t == 0) and BONE_L or BONE, Enum.Material.SmoothPlastic)
			tube(m, { p, p + V3(0, 2.6, 0) }, 1.6, 0.5, BONE_D, BONE, Enum.Material.SmoothPlastic)
			if i == 1 then
				for _, sd in ipairs({ -1, 1 }) do
					local side = dir:Cross(V3(0, 1, 0)).Unit * sd
					tube(m, { p, p + side * 5 + V3(0, -1, 0), p + side * 8 + V3(0, -5, 0) }, 1.5, 0.7, BONE, BONE_D, Enum.Material.SmoothPlastic)
				end
			end
		end
	end
	local paw = V3(-15, 2.4, 8)
	part(m, BALL, V3(7, 3, 6), CFrame.new(paw), BONE, Enum.Material.SmoothPlastic)
	tube(m, { paw + V3(0, 1, -3), paw + V3(-4, 6, -8), paw + V3(-9, 4, -12) }, 3.2, 2.2, BONE, BONE_D, Enum.Material.SmoothPlastic)
	for c = -1, 1 do
		tube(m, { paw + V3(c * 2.2, 0.5, 2), paw + V3(c * 3, 0.2, 6) }, 1.6, 0.4, BONE_D, BONE_L, Enum.Material.SmoothPlastic)
	end
	-- ДЕРЕВО из темени: пять ветвей, огненная крона
	local top = (sk * CFrame.new(0, 7, -1)).Position
	local tp = { top - V3(0, 1, 0), top + V3(1, 6, 0.5), top + V3(-1.2, 12, -0.4), top + V3(0.4, 18, 0.6), top + V3(0, 23, 0) }
	tube(m, tp, 5.4, 2.4, BARK, BARK_D, SLATE)
	for k = 0, 4 do
		local a = k * 1.26 + 0.8
		local b = tp[2 + (k % 3)]
		local reach = 8 + (k % 2) * 3
		local e = b + V3(math.cos(a) * reach, 4 + (k % 2) * 2, math.sin(a) * reach)
		tube(m, { b, b:Lerp(e, 0.5) + V3(0, 1.5, 0), e }, 2.4, 1.0, BARK_D, BARK, SLATE)
		for j = 0, many(5, 3) do
			local q = e + V3(math.cos(a + j) * 2.8, j * 0.7, math.sin(a + j) * 2.8)
			flame(m, q, 5 + (j % 2) * 2, 2.6, FIRE, FIRE_L, 1010 + k * 6 + j)
		end
		local v = vein(m, b, e, 0.5, LAVA, NEON)
		if v then v.Transparency = 0.2 end
	end
	for j = 0, many(11, 6) - 1 do
		local a = j * 0.57
		local q = tp[5] + V3(math.cos(a) * 5, (j % 3), math.sin(a) * 5)
		flame(m, q, 7 + (j % 2) * 3, 3.4, FIRE, FIRE_L, 1030 + j)
	end
	flame(m, tp[5] + V3(0, 2, 0), 13, 4.6, FIRE_L, FIRE, 1040)
	for k = 0, 2 do
		local a = k * 2.1
		for i = 1, #tp - 1 do
			local w = 2.7 - i * 0.3
			local v = vein(m, tp[i] + V3(math.cos(a + i * 0.4) * w, 0, math.sin(a + i * 0.4) * w), tp[i + 1] + V3(math.cos(a + (i + 1) * 0.4) * (w - 0.3), 0, math.sin(a + (i + 1) * 0.4) * (w - 0.3)), 0.5, LAVA, NEON)
			if v then v.Transparency = 0.2 end
		end
	end
	-- дым от кроны, угли
	for j = 0, many(5, 3) - 1 do
		local s = 3 + j * 1.2
		part(m, BALL, V3(s, s * 0.8, s), CFrame.new(tp[5] + V3(math.cos(j) * 3, 12 + j * 4, math.sin(j) * 3)), C(90, 84, 90), Enum.Material.SmoothPlastic).Transparency = 0.5 + j * 0.09
	end
	embers(m, tp[4], 16, 14, 30, 1050)
	embers(m, V3(0, 8, 8), 12, 6, 14, 1051)
	-- обломки костей по пеплу
	for k = 0, many(6, 3) - 1 do
		local a = k * 1.05 + 1.2
		part(m, BALL, V3(3.2, 1.2, 1.4), CFrame.new(math.cos(a) * 14, 2.6, math.sin(a) * 13) * CFrame.Angles(0, a, 0), BONE_D, Enum.Material.SmoothPlastic)
		part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(math.cos(a) * 14 + 1.4, 2.7, math.sin(a) * 13), BONE, Enum.Material.SmoothPlastic)
	end
	glow(pool, C(255, 150, 60), 36, 1.7)
end

Secrets.list[8] = {
	{ id = "SolarBloom", name = "Little Sun", ru = "Маленькое солнце", build = SolarBloom },
	{ id = "DragonSkull", name = "Wyrm Skull", ru = "Череп дракона", build = DragonSkull },
}

return Secrets
