--!nonstrict
-- КОСМОС · слот 5 · A · Ringed Planet Tree · Rare
-- Замысел (docs/sky-cosmos.md): дерево, крона — планета с кольцом.
--
-- Растение — тёмное коряжистое дерево с бирюзовыми жилами по коре,
-- контрфорсными корнями в пыли и четырьмя ветвями-пальцами, которые
-- держат снизу КРОНУ-ПЛАНЕТУ: газовый гигант в широтных поясах
-- (пояса — сплюснутые эллипсоиды чуть шире шара, а не стопка дисков:
-- стопка читалась бы ульем), с бурей-оком на боку к зрителю (+Z: стенд
-- и камера миниатюр смотрят со стороны бо́льшего Z; первая сборка клала
-- око на −Z по ошибке дока — око и материки развёрнуты на π), полярными
-- шапками, атмосферной дымкой и МАТЕРИКАМИ ЛИСТВЫ — пятнами мятной
-- зелени с листочками по поверхности шара, по которым планета читается
-- ещё и кроной. Вокруг — ПЛОСКОЕ КОЛЬЦО: три прозрачных диска разного
-- радиуса стопкой (середина спрятана в теле планеты, сверху — полосы,
-- как круги на песке сакуры), неоновые обручи по кромкам и россыпь
-- камешков по плоскости кольца. Две луны на своих орбитах-обручах —
-- каменная в кратерах и светящаяся. На нижних ветвях — плоские
-- двухтонные листья с бирюзовой неоновой жилкой (первый заход делал
-- листья-полумесяцы сужающимися ДУГАМИ из tube — шары в стыках
-- читались когтями, а не листвой) и ПЛОДЫ-ЛУНОЧКИ на черенках, каждый
-- с собственным колечком, — они висят ниже кроны, снаружи неё. Вокруг
-- комля парят камешки пыли, поднятые к кольцу (осколки Kit.shard на ×2
-- стенда читались чёрными кирпичами — сняты). Ламп нет — Rare;
-- свечение материалом: жилы, обручи, буря, луна, звёзды.
--
-- Семечко — ПЛАНЕТНОЕ ЯЙЦО: метеорит в лиловых светящихся трещинах лежит
-- наискось в пыли, из расколотой макушки уже поднялся стебелёк с бутоном-
-- планеткой в крошечном кольце и двумя листьями; вокруг
-- метеорита — первый обруч-орбита с бусиной.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, limb, mound, ring, speck, rib, many, kernel, seam, freckle =
	Common.part, Common.tube, Common.limb, Common.mound, Common.ring, Common.speck, Common.rib, Common.many, Common.kernel, Common.seam, Common.freckle
local C = Common.C
local BALL, CYL = Common.BALL, Common.CYL
local NEON, SLATE, GRASS = Common.NEON, Common.SLATE, Common.GRASS
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local rad = math.rad
local domeY = Kit.domeY

local M = {}

local BARK, BARK_L, BARK_D = C(52, 48, 66), C(74, 70, 92), C(34, 32, 46)
local PLANET, BAND_A, BAND_B, BAND_C = Kit.VIOLET, Kit.VIOLET_L, C(86, 52, 168), C(196, 150, 240)
local CAP = C(236, 232, 255)
local LAND, LAND_L, LAND_D = C(72, 196, 160), C(120, 230, 190), C(46, 150, 122)
local LEAF, LEAF_L = C(60, 44, 120), C(96, 72, 172)

-- ОБРУЧ в заданной раме: кольцо радиуса r в плоскости XZ рамы cf из n
-- звеньев. Kit.orbit всегда кладёт 32 звена (64 детали) — семечку
-- с потолком в 130 деталей нужен обруч в 16.
local function hoop(m, cf, r, w, n, color, alpha)
	local pts = {}
	local k = many(n, 10)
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

-- Точка на ломаной pts по доле длины t (0…1): сегменты считаются по
-- своей длине, а не по номеру, — иначе на неровных звеньях трунка жила
-- ускорялась бы на коротких.
local function along(pts, t)
	local total = 0
	for i = 1, #pts - 1 do
		total += (pts[i + 1] - pts[i]).Magnitude
	end
	local want = math.clamp(t, 0, 1) * total
	for i = 1, #pts - 1 do
		local seg = (pts[i + 1] - pts[i]).Magnitude
		if want <= seg or i == #pts - 1 then
			return pts[i]:Lerp(pts[i + 1], math.clamp(want / seg, 0, 1))
		end
		want -= seg
	end
	return pts[#pts]
end

-- ЛИСТ: плоская пластина из точки `at` вдоль `dir` (уже с подъёмом),
-- поверх — светлая верхняя пластина поуже и неоновая жилка по середине.
-- Пластина, а не дуга: лист должен читаться листом с тридцати студов.
local function leaf(m, at, dir, len, wid, colA, colB, roll)
	local mid = at + dir * (len * 0.5)
	local cf = CFrame.lookAt(mid, mid + dir) * CFrame.Angles(0, 0, roll or 0)
	part(m, BALL, V3(wid, 0.3, len), cf, colA, SP)
	part(m, BALL, V3(wid * 0.68, 0.24, len * 0.74), cf * CFrame.new(0, 0.12, -len * 0.04), colB, SP)
	local v = rib(m, (cf * CFrame.new(0, 0.2, -len * 0.46)).Position, (cf * CFrame.new(0, 0.2, len * 0.36)).Position, 0.14, Kit.CYAN, NEON)
	if v then
		v.Transparency = 0.3
	end
end

-- ПЛОД-ЛУНОЧКА: шарик с тенью и бликом на черенке вниз от ветки, вокруг
-- него крошечное кольцо-диск под наклоном и обруч по кромке.
local function moonlet(m, from, r, seed)
	local rng = Random.new(seed)
	local at = from + V3(rng:NextNumber(-0.3, 0.3), -1.8 - r, rng:NextNumber(-0.3, 0.3))
	tube(m, { from, from:Lerp(at, 0.5) + V3(0.15, 0, 0), at + V3(0, r * 0.8, 0) }, 0.32, 0.22, BARK_L, BARK, SLATE)
	Common.fruit(m, at, r, r, r, PLANET, BAND_B, BAND_C, nil, nil, SP)
	local rot = CFrame.Angles(rad(rng:NextNumber(14, 34)), rng:NextNumber(0, math.pi), 0)
	local disc = part(m, CYL, V3(0.08, r * 3.4, r * 3.4), CFrame.new(at) * rot * CFrame.Angles(0, 0, rad(90)), Kit.STAR_W, SP)
	disc.Transparency = 0.5
	local rim = part(m, CYL, V3(0.14, r * 3.5, r * 3.5), CFrame.new(at) * rot * CFrame.Angles(0, 0, rad(90)), Kit.CYAN, NEON)
	rim.Transparency = 0.75
end

-- МАТЕРИК ЛИСТВЫ на шаре: пятно из перекрывающихся плоских эллипсоидов
-- по поверхности вокруг направления `n`, поверх — листочки со случайным
-- поворотом. Каждая деталь лежит по нормали к шару.
local function continent(m, pc, R, n, size, seed)
	local rng = Random.new(seed)
	local side = math.abs(n.Y) < 0.9 and n:Cross(V3(0, 1, 0)).Unit or n:Cross(V3(1, 0, 0)).Unit
	local fwd = n:Cross(side).Unit
	local np = many(7, 4)
	for i = 1, np do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = size * rng:NextNumber(0, 0.55)
		local dir = (n * R + side * (math.cos(a) * d) + fwd * (math.sin(a) * d)).Unit
		local pos = pc + dir * (R * 0.985)
		local w = size * rng:NextNumber(0.5, 0.9)
		part(m, BALL, V3(w, w * rng:NextNumber(0.7, 1.1), 0.7), CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi)),
			(i % 3 == 0) and LAND_L or ((i % 3 == 1) and LAND or LAND_D), GRASS)
	end
	local nl = many(8, 3)
	for i = 1, nl do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = size * rng:NextNumber(0.1, 0.62)
		local dir = (n * R + side * (math.cos(a) * d) + fwd * (math.sin(a) * d)).Unit
		local pos = pc + dir * (R * 1.03)
		part(m, BALL, V3(0.7, 1.3, 0.34), CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi)),
			(i % 2 == 0) and LAND_L or LAND, GRASS)
	end
end

function M.plant(m)
	local RX = 10
	local GROUND = RX * (0.57 - Common.PAD)
	local function groundAt(rr)
		return math.max(domeY(RX, rr), GROUND)
	end
	local rng = Random.new(5101)

	----------------------------------------------------------------
	-- Земля: пыль, кратеры, камешки, парящие осколки
	----------------------------------------------------------------
	mound(m, RX, Kit.DUST, Kit.INK_L, SLATE)
	ring(m, V3(0, GROUND, 0), 7.8, 14, 1.3, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 5102, SLATE, 0.4, 0.6)
	Kit.crater(m, V3(-5.6, GROUND, 3.4), 1.5, Kit.DUST_L, Kit.INK, 5103)
	Kit.crater(m, V3(5.8, GROUND, -2.6), 1.1, Kit.DUST_L, Kit.INK, 5104)
	Kit.crater(m, V3(0.8, GROUND, 7.0), 0.9, Kit.DUST_L, Kit.INK, 5105)
	-- камешки, поднятые в воздух: спираль от комля вверх к кольцу
	local nf = many(12, 5)
	for i = 1, nf do
		local t = (i - 0.5) / nf
		local a = t * math.pi * 3.2 + 0.6
		local d = 6.8 - t * 1.6
		local s = 0.55 + rng:NextNumber(0, 0.5) - t * 0.2
		part(m, BALL, V3(s * 1.3, s * 0.8, s), CFrame.new(V3(math.cos(a) * d, GROUND + 1.6 + t * 12, math.sin(a) * d)) * CFrame.Angles(a, t, a * 0.5),
			(i % 3 == 0) and Kit.IRON or Kit.DUST_L, SLATE)
		if i % 2 == 0 then
			part(m, BALL, V3(0.24, 0.24, 0.24), CFrame.new(V3(math.cos(a) * d, GROUND + 1.6 + t * 12 + s * 0.5, math.sin(a) * d)), Kit.CYAN, NEON)
		end
	end

	----------------------------------------------------------------
	-- Ствол: изгиб, кора с воротниками и бирюзовыми жилами
	----------------------------------------------------------------
	local TOP = V3(0.4, GROUND + 11.6, -0.3)
	local trunk = {
		V3(0, GROUND - 0.6, 0), V3(0.5, GROUND + 2.6, 0.3), V3(1.0, GROUND + 5.6, 0.1),
		V3(0.6, GROUND + 8.6, -0.4), TOP,
	}
	tube(m, trunk, 3.2, 1.6, BARK, BARK_L, SLATE)
	-- комель толще: вспученный воротник у земли и наплывы коры выше
	-- (эллипсоиды, не цилиндры: кольца-цилиндры читались муфтами станка)
	part(m, BALL, V3(4.2, 1.6, 4.2), CFrame.new(V3(0.1, GROUND + 0.4, 0.05)), BARK_D, SLATE)
	for i = 1, many(3, 2) do
		local t = 0.26 + i * 0.18
		local p = along(trunk, t)
		local d = 3.2 - 1.6 * t
		part(m, BALL, V3(d * 1.16, 1.1, d * 1.16), CFrame.new(p) * CFrame.Angles(0, i, rad(6)), BARK_D, SLATE)
	end
	-- жилы: пять ломаных по коре снизу вверх, светятся бирюзой
	local nv = many(5, 3)
	for k = 1, nv do
		local a = (k / nv) * math.pi * 2 + 0.4
		local prev
		local ns = many(4, 3)
		for i = 0, ns do
			local t = 0.06 + (i / ns) * 0.82
			local d = (3.2 - 1.6 * t) * 0.5 * 0.98
			local aa = a + i * 0.35
			local p = along(trunk, t) + V3(math.cos(aa) * d, 0, math.sin(aa) * d)
			if prev then
				local v = rib(m, prev, p, 0.2, (k % 2 == 0) and Kit.CYAN or Kit.VIOLET_L, NEON)
				if v then
					v.Transparency = 0.2
				end
			end
			prev = p
		end
	end
	-- наросты коры
	for _ = 1, many(6, 3) do
		local t = rng:NextNumber(0.1, 0.8)
		local a = rng:NextNumber(0, math.pi * 2)
		local d = (3.2 - 1.6 * t) * 0.5
		local p = along(trunk, t) + V3(math.cos(a) * d, 0, math.sin(a) * d)
		part(m, BALL, V3(0.9, 0.6, 1.3), CFrame.new(p) * CFrame.Angles(0, -a, 0), BARK_L, SLATE)
	end

	----------------------------------------------------------------
	-- Корни: шесть контрфорсов по склону насыпи
	----------------------------------------------------------------
	local nr = many(6, 4)
	for k = 1, nr do
		local a = (k / nr) * math.pi * 2 + 0.25
		local dir = V3(math.cos(a), 0, math.sin(a))
		local r1, r2, r3 = 1.3, 3.2, 5.0 + (k % 2) * 0.8
		tube(m, {
			dir * r1 + V3(0, GROUND + 2.2, 0),
			dir * r2 + V3(0, GROUND + 0.5, 0),
			dir * r3 + V3(0, groundAt(r3) - 0.15, 0),
		}, 1.25, 0.5, (k % 2 == 0) and BARK or BARK_L, BARK, SLATE)
		-- у корня пыль вспучена: комок
		part(m, BALL, V3(1.2, 0.5, 0.9), CFrame.new(dir * (r3 + 0.6) + V3(0, groundAt(r3 + 0.6) + 0.1, 0)) * CFrame.Angles(0, -a, 0), Kit.DUST_L, SLATE)
	end

	----------------------------------------------------------------
	-- Планета-крона и четыре ветви-пальца, которые её держат
	----------------------------------------------------------------
	local R = 6.0
	local PC = TOP + V3(0, R + 0.9, 0)
	local nb = many(4, 3)
	for k = 1, nb do
		local a = (k / nb) * math.pi * 2 + 0.55
		local ca, sa = math.cos(a), math.sin(a)
		local p1 = TOP + V3(ca * 1.5, 1.1, sa * 1.5)
		local p2 = TOP + V3(ca * 3.6, 3.2, sa * 3.6)
		local p3 = PC + V3(ca * R * 0.74, -R * 0.68, sa * R * 0.74)
		local p4 = PC + V3(ca * R * 0.93, -R * 0.42, sa * R * 0.93)
		tube(m, { TOP, p1, p2, p3, p4 }, 1.4, 0.7, BARK_L, BARK, SLATE)
		-- пальцы расходятся по поверхности шара
		for s = -1, 1, 2 do
			local aa = a + s * 0.34
			local tip = PC + V3(math.cos(aa) * R * 0.99, -R * 0.24, math.sin(aa) * R * 0.99)
			tube(m, { p4, p4:Lerp(tip, 0.5) + V3(0, 0.2, 0), tip }, 0.6, 0.28, BARK, BARK_L, SLATE)
			part(m, BALL, V3(0.5, 0.5, 0.5), CFrame.new(tip), Kit.CYAN, NEON)
			-- листок из-под кончика пальца, наружу и вниз от шара
			leaf(m, tip, V3(math.cos(aa), -0.45, math.sin(aa)).Unit, 2.4, 1.2, LEAF, LEAF_L, s * 0.5)
		end
	end

	-- шар планеты, дымка атмосферы
	part(m, BALL, V3(R * 2, R * 2, R * 2), CFrame.new(PC), PLANET, SP)
	local haze = part(m, BALL, V3(R * 2.2, R * 2.2, R * 2.2), CFrame.new(PC), Kit.VIOLET_L, SP)
	haze.Transparency = 0.78
	-- широтные пояса: сплюснутые эллипсоиды на 6 % шире шара
	local bands = { -0.66, -0.46, -0.24, 0.0, 0.22, 0.44, 0.64 }
	local nbd = many(#bands, 4)
	for i = 1, nbd do
		local t = bands[math.floor((i - 0.5) / nbd * #bands) + 1]
		local rr = R * math.sqrt(1 - t * t) * 1.045
		local tone = (i % 3 == 0) and BAND_A or ((i % 3 == 1) and BAND_B or BAND_C)
		part(m, BALL, V3(rr * 2, R * 0.3, rr * 2), CFrame.new(PC + V3(0, t * R, 0)), tone, SP)
	end
	-- полярные шапки: плоские, почти в теле шара (высокая южная шапка
	-- читалась белой чашей, в которой планета лежит)
	for s = -1, 1, 2 do
		part(m, BALL, V3(R * 0.84, R * 0.34, R * 0.84), CFrame.new(PC + V3(0, s * R * 0.9, 0)), CAP, SP)
	end
	-- вихревые прожилки светлых облаков вдоль поясов
	local nsw = many(10, 4)
	for i = 1, nsw do
		local t = rng:NextNumber(-0.6, 0.6)
		local a = rng:NextNumber(0, math.pi * 2)
		local rr = R * math.sqrt(1 - t * t)
		local n = V3(math.cos(a) * rr, t * R, math.sin(a) * rr).Unit
		local pos = PC + n * (R * 1.03)
		part(m, BALL, V3(rng:NextNumber(1.6, 3.0), 0.5, 0.5), CFrame.lookAt(pos, pos + n) * CFrame.Angles(0, 0, rng:NextNumber(-0.25, 0.25)),
			(i % 2 == 0) and BAND_C or CAP, SP)
	end
	-- буря-око на боку к зрителю (+Z): маджентовый овал, светлый вихрь, зрачок
	do
		local n = V3(0.35, 0.05, 1).Unit
		local pos = PC + n * (R * 1.0)
		local cf = CFrame.lookAt(pos, pos + n)
		part(m, BALL, V3(3.6, 2.2, 0.9), cf * CFrame.Angles(0, 0, rad(-18)), Kit.MAGENTA, SP)
		part(m, BALL, V3(2.6, 1.4, 0.9), cf * CFrame.new(0.2, 0.1, 0.25) * CFrame.Angles(0, 0, rad(-18)), C(255, 170, 240), SP)
		part(m, BALL, V3(1.1, 0.7, 0.8), cf * CFrame.new(0.3, 0.1, 0.55), Kit.STAR_W, NEON)
		-- завитки вихря
		for i = 1, many(3, 2) do
			local a = i * 1.9
			local p = cf * CFrame.new(math.cos(a) * 2.2, math.sin(a) * 1.2, 0.35)
			part(m, BALL, V3(1.4, 0.4, 0.5), p * CFrame.Angles(0, 0, a), C(255, 200, 250), SP)
		end
	end
	-- материки листвы: три пятна на разных боках (развёрнуты вместе с оком,
	-- чтобы ни один не лёг на него)
	continent(m, PC, R, V3(-0.7, 0.55, 0.5).Unit, 3.4, 5121)
	continent(m, PC, R, V3(0.8, 0.3, -0.5).Unit, 3.0, 5122)
	continent(m, PC, R, V3(-0.2, -0.3, -0.95).Unit, 2.6, 5123)
	-- полярное сияние: тонкие неоновые дуги над шапками
	for s = -1, 1, 2 do
		local pts = {}
		local n = many(6, 4)
		for i = 0, n do
			local a = (i / n) * math.pi * 1.4 + 0.4
			pts[i + 1] = PC + V3(math.cos(a) * R * 0.5, s * R * 0.92, math.sin(a) * R * 0.5)
		end
		local before = #m:GetChildren()
		tube(m, pts, 0.22, 0.14, Kit.CYAN, Kit.VIOLET_L, NEON)
		local kids = m:GetChildren()
		for i = before + 1, #kids do
			kids[i].Transparency = 0.4
		end
	end

	----------------------------------------------------------------
	-- Кольцо: три прозрачных диска стопкой, обручи по кромкам, камешки
	----------------------------------------------------------------
	local rot = CFrame.Angles(rad(22), 0, rad(-8))
	local discs = { { 11.2, Kit.STAR_W, 0.6 }, { 9.8, Kit.VIOLET_L, 0.5 }, { 8.4, Kit.CYAN, 0.55 } }
	for i, d in ipairs(discs) do
		local disc = part(m, CYL, V3(0.12 + i * 0.02, d[1] * 2, d[1] * 2),
			CFrame.new(PC + rot.UpVector * (0.04 * (i - 2))) * rot * CFrame.Angles(0, 0, rad(90)), d[2], SP)
		disc.Transparency = d[3]
	end
	Kit.orbit(m, PC, 11.3, rot, Kit.STAR_W, 0.3)
	Kit.orbit(m, PC, 7.3, rot, Kit.CYAN, 0.24)
	local np = many(96, 20)
	for i = 1, np do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = 7.2 + rng:NextNumber(0, 1) ^ 0.7 * 4.2
		local s = rng:NextNumber(0.34, 0.8)
		local pos = PC + rot:VectorToWorldSpace(V3(math.cos(a) * d, rng:NextNumber(-0.22, 0.22), math.sin(a) * d))
		part(m, BALL, V3(s, s * 0.7, s), CFrame.new(pos) * rot,
			(i % 3 == 0) and Kit.STAR or ((i % 3 == 1) and Kit.VIOLET_L or Kit.CYAN), (i % 2 == 0) and NEON or SP)
	end
	-- луночка-пастух на внешней кромке кольца
	do
		local pos = PC + rot:VectorToWorldSpace(V3(math.cos(0.9) * 11.3, 0, math.sin(0.9) * 11.3))
		part(m, BALL, V3(1.2, 1.2, 1.2), CFrame.new(pos), Kit.DUST_L, SLATE)
		part(m, BALL, V3(0.4, 0.4, 0.26), CFrame.new(pos + V3(0.3, 0.4, -0.45)), Kit.INK_L, SLATE)
	end

	----------------------------------------------------------------
	-- Луны на своих орбитах: каменная в кратерах и светящаяся
	----------------------------------------------------------------
	local rotA = Kit.orbit(m, PC, 13.4, CFrame.Angles(rad(-32), 0, rad(14)), Kit.MAGENTA, 0.3)
	do
		local phi = 2.3
		local pos = PC + rotA:VectorToWorldSpace(V3(math.cos(phi) * 13.4, 0, math.sin(phi) * 13.4))
		part(m, BALL, V3(2.2, 2.2, 2.2), CFrame.new(pos), Kit.DUST_L, SLATE)
		for i = 1, many(3, 2) do
			local n = V3(math.cos(i * 2.1) * 0.8, 0.5 - i * 0.3, math.sin(i * 2.1) * 0.8).Unit
			local p = pos + n * 1.02
			part(m, BALL, V3(0.7 - i * 0.1, 0.6 - i * 0.08, 0.36), CFrame.lookAt(p, p + n), Kit.INK_L, SLATE)
		end
		part(m, BALL, V3(0.3, 0.3, 0.3), CFrame.new(pos + V3(0.7, 0.6, -0.6)), Kit.CYAN, NEON)
	end
	local rotB = Kit.orbit(m, PC, 8.9, CFrame.Angles(rad(64), 0, rad(-20)), Kit.CYAN, 0.24)
	do
		local phi = 4.1
		local pos = PC + rotB:VectorToWorldSpace(V3(math.cos(phi) * 8.9, 0, math.sin(phi) * 8.9))
		part(m, BALL, V3(1.3, 1.3, 1.3), CFrame.new(pos), Kit.STAR_W, NEON)
		local h = part(m, BALL, V3(2.4, 2.4, 2.4), CFrame.new(pos), Kit.CYAN, SP)
		h.Transparency = 0.7
	end

	----------------------------------------------------------------
	-- Нижние ветви с листьями-полумесяцами и плодами-луночками
	----------------------------------------------------------------
	local limbs = { { 4.6, 0.9, 6.4 }, { 6.4, 3.1, 6.0 }, { 8.2, 5.0, 5.4 }, { 9.6, 2.0, 4.6 } }
	local nl = many(#limbs, 3)
	for k = 1, nl do
		local y, yaw, len = limbs[k][1] + GROUND, limbs[k][2], limbs[k][3]
		local dir = V3(math.cos(yaw), 0, math.sin(yaw))
		local across = V3(-dir.Z, 0, dir.X)
		local from = along(trunk, (y - GROUND) / 12.2) + dir * 0.7
		local mid = from + dir * (len * 0.5) + V3(0, 1.4, 0)
		local tip = from + dir * len + V3(0, 1.2, 0)
		tube(m, { from, mid, tip }, 1.1, 0.42, BARK, BARK_L, SLATE)
		local nleaf = many(10, 4)
		for i = 1, nleaf do
			local t = 0.2 + (i - 1) / nleaf * 0.78
			local on = along({ from, mid, tip }, t)
			local side = (i % 2 == 0) and 1 or -1
			local ldir = (dir * 0.55 + across * side + V3(0, 0.35 - t * 0.2, 0)).Unit
			leaf(m, on, ldir, 3.2 - t * 0.6, 1.5 - t * 0.3, (i % 3 == 0) and LEAF or LEAF_L, LEAF_L, side * 0.35)
		end
		-- лист на самом кончике, вперёд
		leaf(m, tip, (dir + V3(0, 0.5, 0)).Unit, 2.6, 1.3, LEAF_L, LEAF_L, 0)
		moonlet(m, along({ from, mid, tip }, 0.78), 0.9 + k * 0.08, 5140 + k)
		if k == 1 then
			moonlet(m, along({ from, mid, tip }, 0.42), 0.75, 5150)
		end
	end

	-- поросль у комля: три крошечных планетки на стебельках
	for i = 1, many(3, 2) do
		local a = i * 2.3 + 0.2
		local base = V3(math.cos(a) * 3.6, groundAt(3.6), math.sin(a) * 3.6)
		local top = base + V3(math.cos(a) * 0.4, 1.9 + i * 0.3, math.sin(a) * 0.4)
		tube(m, { base, top }, 0.36, 0.22, LEAF, LEAF_L, SP)
		part(m, BALL, V3(1.1, 1.1, 1.1), CFrame.new(top + V3(0, 0.5, 0)), BAND_B, SP)
		local d = part(m, CYL, V3(0.08, 2.0, 2.0), CFrame.new(top + V3(0, 0.5, 0)) * CFrame.Angles(rad(30), a, 0) * CFrame.Angles(0, 0, rad(90)), Kit.STAR_W, SP)
		d.Transparency = 0.5
		leaf(m, base + V3(0, 0.3, 0), V3(math.cos(a + 1.3), 0.4, math.sin(a + 1.3)).Unit, 1.8, 0.9, LEAF, LEAF_L, 0.3)
	end

	----------------------------------------------------------------
	-- Звёзды и пыль в воздухе
	----------------------------------------------------------------
	for i = 1, many(4, 2) do
		local a = i * 1.7 + 1.1
		Kit.star(m, PC + V3(math.cos(a) * 12.5, 5.5 - i * 2.6, math.sin(a) * 12.5), 0.3, (i % 2 == 0) and Kit.CYAN or Kit.STAR, 3)
	end
	speck(m, PC, 15, 9, many(30, 8), 0.34, { Kit.STAR, Kit.CYAN, Kit.VIOLET_L }, 5160, NEON)
	speck(m, V3(0, GROUND + 1.0, 0), 8.0, 0.8, many(8, 3), 0.5, { Kit.DUST_L, Kit.IRON }, 5161, SLATE)
end

function M.seed(m)
	local ROCK, ROCK_D, ROCK_L = C(58, 54, 72), C(36, 34, 48), C(96, 90, 118)
	local rng = Random.new(5201)
	-- пыль, в которой лежит метеорит: низкий язык, не поднос
	part(m, BALL, V3(10.5, 1.0, 9.5), CFrame.new(0, 0.3, 0), Kit.DUST, SLATE)
	part(m, BALL, V3(6.0, 0.8, 5.0), CFrame.new(2.4, 0.4, -1.6), Kit.INK_L, SLATE)
	ring(m, V3(0, 0.5, 0), 5.0, 7, 1.2, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 5202, SLATE, 0.3, 0.55)
	Kit.crater(m, V3(4.0, 0.5, 2.4), 0.9, Kit.DUST_L, Kit.INK, 5203)

	-- метеорит: угловатое зерно наискось, светящиеся трещины по швам —
	-- три шва через 120°, чтобы хоть один смотрел на зрителя с любой
	-- стороны (первый заход клал их в один сектор, и с −Z рок был глухим)
	local RX, RY, RZ = 4.6, 3.4, 3.6
	local cf = CFrame.new(-0.4, 3.9, 0.2) * CFrame.Angles(rad(-10), 0.7, rad(24))
	kernel(m, cf, RX, RY, RZ, ROCK, ROCK_D, ROCK_L, SLATE)
	freckle(m, cf, RX, RY, RZ, 8, 0.55, { ROCK_L, Kit.IRON, ROCK_D }, 5204, SLATE, { -0.7, 0.8 })
	-- вмятины-кратеры на коже
	freckle(m, cf, RX * 0.98, RY * 0.98, RZ * 0.98, 4, 1.3, { Kit.INK, ROCK_D }, 5207, SLATE, { -0.5, 0.7 })
	for k = 0, 2 do
		seam(m, cf, RX * 1.03, RY * 1.03, RZ * 1.03, k * 2.094 + 0.2, -0.85, 0.9, 5, 0.36, (k == 1) and Kit.CYAN or Kit.VIOLET_L, NEON)
	end
	-- светящаяся расселина на боку к зрителю (+Z)
	do
		local n = cf:VectorToWorldSpace(V3(0, 0.2, 1).Unit)
		local pos = cf.Position + n * RZ * 0.96
		local fis = part(m, BALL, V3(0.5, 2.6, 0.7), CFrame.lookAt(pos, pos + n) * CFrame.Angles(0, 0, rad(20)), Kit.VIOLET_L, NEON)
		fis.Transparency = 0.15
	end
	-- раскол на макушке: тёмная щель и свет из неё
	local top = cf * CFrame.new(0.2, RY * 0.9, -0.3)
	part(m, BALL, V3(2.6, 0.8, 1.6), top * CFrame.Angles(0, 0.4, 0), Kit.INK, SP)
	local glow = part(m, BALL, V3(1.8, 0.5, 1.0), top * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0.4, 0), Kit.VIOLET_L, NEON)
	glow.Transparency = 0.2
	-- стебелёк из щели с бутоном-планеткой и двумя полумесяцами
	local base = top.Position
	local stalk = { base, base + V3(0.3, 1.8, 0.2), base + V3(0.5, 3.8, 0.7), base + V3(0.4, 5.6, 1.0) }
	tube(m, stalk, 0.6, 0.32, C(60, 44, 120), C(96, 72, 172), SP)
	local bud = stalk[4] + V3(0, 1.3, 0)
	limb(m, stalk[4], bud, 0.28, C(96, 72, 172), SP)
	part(m, BALL, V3(2.6, 2.6, 2.6), CFrame.new(bud), PLANET, SP)
	part(m, BALL, V3(2.5, 0.5, 2.5), CFrame.new(bud + V3(0, 0.25, 0)), BAND_C, SP)
	part(m, BALL, V3(2.5, 0.5, 2.5), CFrame.new(bud + V3(0, -0.5, 0)), BAND_B, SP)
	part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(bud + V3(0.9, 0.4, -0.8)), Kit.STAR_W, NEON)
	local rot = CFrame.Angles(rad(26), 0.3, 0)
	local disc = part(m, CYL, V3(0.08, 5.0, 5.0), CFrame.new(bud) * rot * CFrame.Angles(0, 0, rad(90)), Kit.STAR_W, SP)
	disc.Transparency = 0.55
	local rim = part(m, CYL, V3(0.16, 5.2, 5.2), CFrame.new(bud) * rot * CFrame.Angles(0, 0, rad(90)), Kit.CYAN, NEON)
	rim.Transparency = 0.72
	for s = -1, 1, 2 do
		local from = stalk[3] + V3(0, 0.2, 0)
		leaf(m, from, V3(s, 0.35, -0.3).Unit, 2.8, 1.3, LEAF, LEAF_L, s * 0.3)
	end
	-- первая орбита вокруг метеорита с бусиной (обруч в 16 звеньев)
	local oc = cf.Position + V3(0, 0.8, 0)
	local orot = CFrame.Angles(rad(16), 0, rad(-12))
	hoop(m, CFrame.new(oc) * orot, 6.6, 0.28, 16, Kit.VIOLET_L, 0.28)
	local bp = oc + orot:VectorToWorldSpace(V3(math.cos(2.0) * 6.6, 0, math.sin(2.0) * 6.6))
	part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(bp), Kit.STAR_W, NEON)
	speck(m, cf.Position + V3(0, 3, 0), 5.0, 3.5, many(6, 3), 0.3, { Kit.STAR, Kit.CYAN, Kit.VIOLET_L }, 5206 + rng:NextInteger(0, 3), NEON)
end

return M
