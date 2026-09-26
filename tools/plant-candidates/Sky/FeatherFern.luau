--!nonstrict
-- НЕБЕСНЫЕ ОСТРОВА · слот 3 · A · Feather Fern · Uncommon
-- Замысел (docs/sky-cosmos.md): папоротник из настоящих перьев, белых
-- с лазурью.
--
-- Розетка из двенадцати вай, и каждая вайя — ПЕРО: золотой стержень
-- по пологой дуге, белое опахало из бородок, зачёсанных к острию,
-- последние бородки лазурные и светятся неоном (лазурь — свечение
-- этого биома). Наружное кольцо стелется и провисает, внутреннее
-- стоит круче — так розетка читается чашей, а не тарелкой. Между
-- вайями пух — короткие перья-подпушь; в середине три УЛИТКИ
-- (молодые вайи, свёрнутые спиралью) в пуху и каплях; вокруг в воздухе
-- сорванные пёрышки, которые ветер ещё не унёс. На земле три облачка,
-- прибившихся к комлю, бледные камни и мох.
--
-- Перо строится своим `plume`, а не Kit.feather: тому же рисунку нужны
-- число бородок (у подпуши семь, а не тринадцать), изгиб покруче
-- (0.22: вайя ПАПОРОТНИКА арками, перо птицы почти прямое) и неон
-- на кончике.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, limb, tube = Common.part, Common.limb, Common.tube
local mound, ring, speck, many = Common.mound, Common.ring, Common.speck, Common.many
local C = Common.C
local BALL = Common.BALL
local GRASS, PEBBLE, NEON, FABRIC = Common.GRASS, Common.PEBBLE, Common.NEON, Common.FABRIC
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local dewDrop, cloudPuff = Kit.dewDrop, Kit.cloudPuff

local VANE, VANE_B, VANE_S, VANE_AZ = C(250, 251, 255), C(244, 245, 252), C(226, 230, 244), C(206, 230, 255)
local TIP, TIP_GLOW = Kit.AZURE, C(160, 222, 255)
local QUILL, QUILL_L = C(224, 186, 100), C(242, 210, 128)
local DOWN, DOWN_D = Kit.CREAM, C(236, 222, 190)
local SOIL, SOIL_D = C(160, 222, 132), C(128, 196, 108)
local MOSS, STONE, STONE_L = C(150, 214, 150), Kit.STONE, C(214, 210, 208)

local M = {}

-- ПЕРО. `base` — очин, `dir` — куда растёт, `len` — длина, `wid` — полная
-- ширина опахала, `nb` — бородок на сторону, `bend` — доля провисания
-- (кончик уходит вниз на bend·len), `glowTips` — светящиеся лазурные
-- кончики, `segs` — звеньев стержня. Опахало — ЛИСТ и бородки поверх:
-- одни бородки (первая сборка) читались двумя рядами белых яиц вдоль
-- стержня, а не пером; теперь на каждую сторону два тонких листа по
-- половинам дуги, а бородки — матовые полосы по ним, под 58° к стержню,
-- и только они рисуют «перистость». Возвращает точки стержня.
local function plume(m, base, dir, len, wid, nb, bend, glowTips, segs, rng)
	local d = dir.Unit
	local up = V3(0, 1, 0)
	local bendAxis = up - d * up:Dot(d)
	if bendAxis.Magnitude < 0.2 then
		bendAxis = V3(1, 0, 0) - d * d.X
	end
	bendAxis = bendAxis.Unit
	local side = d:Cross(bendAxis).Unit
	local function at(t)
		return base + d * (t * len) - bendAxis * (t * t * len * bend)
	end
	segs = segs or 5
	local pts = {}
	for i = 0, segs do
		pts[i + 1] = at(i / segs)
	end
	tube(m, pts, wid * 0.13, wid * 0.05, QUILL, QUILL_L, SP)
	-- листы опахала: по два на сторону, по дуге стержня
	for _, seg in ipairs({ { 0.1, 0.56 }, { 0.54, 0.99 } }) do
		local a, b = at(seg[1]), at(seg[2])
		local tm = (seg[1] + seg[2]) * 0.5
		local w = wid * 0.5 * math.sin(tm * math.pi * 0.92) ^ 0.5 + wid * 0.06
		local mid = a:Lerp(b, 0.5)
		for s = -1, 1, 2 do
			local ctr = mid + side * (s * w * 0.42)
			part(m, BALL, V3(w * 0.98, 0.16, (b - a).Magnitude * 1.06),
				CFrame.lookAt(ctr, ctr + (b - a)), (seg[1] < 0.3) and VANE or VANE_B, FABRIC)
		end
	end
	local n = many(nb, math.max(4, math.floor(nb * 0.45)))
	for i = 1, n do
		local t = 0.16 + 0.82 * (i - 0.5) / n
		local p0 = at(t) + bendAxis * 0.1
		local along = (d - bendAxis * (2 * t * bend)).Unit
		local bl = wid * 0.5 * math.sin(t * math.pi * 0.92) ^ 0.5 + wid * 0.06
		-- каждая четвёртая бородка с лазурным налётом: перо в полоску,
		-- как у сойки, а не сплошной белый лист
		local col = (i % 4 == 0) and VANE_AZ or VANE_S
		local mat = FABRIC
		if i > n - 2 then
			col, mat = (glowTips and TIP_GLOW or TIP), (glowTips and NEON or FABRIC)
		end
		for s = -1, 1, 2 do
			local bd = (along * 0.62 + side * s).Unit
			local mid = p0 + bd * (bl * 0.5)
			local p = part(m, BALL, V3(bl * 0.34, 0.24, bl),
				CFrame.lookAt(mid, p0 + bd * bl), col, mat)
			if mat == NEON then
				p.Transparency = 0.2
			end
		end
	end
	-- пух у очина
	for i = 1, many(3, 2) do
		local a = (i - 2) * 0.5 + (rng and rng:NextNumber(-0.2, 0.2) or 0)
		local bd = (d * 0.3 + side * math.sin(a) + bendAxis * math.cos(a) * 0.4).Unit
		limb(m, base + d * (len * 0.06), base + d * (len * 0.06) + bd * (wid * 0.22), wid * 0.05 + 0.1, DOWN, SP)
	end
	return pts
end

-- УЛИТКА: стебель вверх и спираль в два оборота, свёрнутая внутрь
-- к центру (`c`), в пуху и с каплями. Спираль логарифмическая: центр
-- один, радиус тает — так виток входит в виток, а не гуляет.
local function crosier(m, yaw, h, R0)
	local dir = V3(math.cos(yaw), 0, math.sin(yaw))
	local up = V3(0, 1, 0)
	local foot = V3(math.cos(yaw) * 1.2, 5.6, math.sin(yaw) * 1.2)
	local top = foot + up * h + dir * 0.8
	local c = top + dir * R0
	-- стебель с лёгким изгибом от центра: прямой столбик читался трубой
	local pts = { foot, foot:Lerp(top, 0.35) - dir * 0.9, foot:Lerp(top, 0.7) - dir * 0.6 }
	local turns = 1.9
	-- десять точек на оборот: при шести спираль читалась золотым
	-- восьмиугольником, а не завитком
	local nk = 19
	for k = 0, nk do
		local th = k / nk * turns * math.pi * 2
		local r = R0 * (1 - 0.74 * k / nk)
		pts[#pts + 1] = c + (up * math.sin(th) - dir * math.cos(th)) * r
	end
	tube(m, pts, 0.9, 0.36, QUILL, QUILL_L, SP)
	-- пух: короткие бородки по спирали через точку, наружу от центра,
	-- и белые шарики-комочки, в которые она одета
	for k = 4, #pts - 1, 2 do
		local p = pts[k]
		local out = p - c
		if out.Magnitude < 0.3 then
			out = up
		end
		out = out.Unit
		local t = (k - 4) / (#pts - 5)
		local l = 1.7 - t * 0.9
		for s = -1, 1, 2 do
			local bd = (out * 0.75 + up:Cross(dir) * s * 0.6 + up * 0.15).Unit
			part(m, BALL, V3(l * 0.45, 0.28, l), CFrame.lookAt(p + bd * (l * 0.5), p + bd * l),
				(k % 6 == 0) and VANE_AZ or VANE, SP)
		end
		if k % 4 == 0 then
			local s = 1.3 - t * 0.5
			part(m, BALL, V3(s, s * 0.8, s), CFrame.new(p + out * 0.3 + V3(0, 0.2, 0)), DOWN, SP)
		end
	end
	-- капля на макушке витка и лазурный кончик в самом центре
	dewDrop(m, pts[#pts - 10] + up * 0.9, 0.55)
	local core = part(m, BALL, V3(1.1, 1.1, 1.1), CFrame.new(pts[#pts]), TIP_GLOW, NEON)
	core.Transparency = 0.15
	-- пара чешуек у подножия стебля
	for s = -1, 1, 2 do
		part(m, BALL, V3(1.4, 0.5, 2.6),
			CFrame.lookAt(foot + V3(0, 0.6, 0) + up:Cross(dir) * s * 0.7, foot + V3(0, 1.4, 0) + up:Cross(dir) * s * 2.2 + dir * 0.6),
			DOWN_D, SP)
	end
end

function M.plant(m)
	local RX = 10
	-- земля сада ляжет на GroundY = 0.52·RX; всё, что ниже, тонет в грядке
	local G = RX * 0.52
	mound(m, RX, SOIL, SOIL_D, GRASS)
	ring(m, V3(0, G + 0.15, 0), 4.4, 10, 1.5, { STONE, STONE_L, MOSS }, 3301, PEBBLE, 0.4, 0.55)
	ring(m, V3(0, G + 0.05, 0), 6.6, 12, 1.3, { MOSS, SOIL_D, STONE_L }, 3302, GRASS, 0.3, 0.5)
	-- три облачка, прибившихся к комлю: небо и есть земля этой локации
	for i, at in ipairs({ V3(6.4, G + 0.9, -3.6), V3(-6.8, G + 0.8, 2.2), V3(1.8, G + 0.7, 6.8) }) do
		cloudPuff(m, at, 1.7 - i * 0.15, Kit.CLOUD, 3310 + i)
	end
	-- комель: подушка пуха, из которой растут вайи
	part(m, BALL, V3(6.4, 3.4, 6.2), CFrame.new(0, G + 0.5, 0), DOWN, SP)
	part(m, BALL, V3(4.2, 2.4, 4.0), CFrame.new(0.4, G + 1.6, -0.3), DOWN_D, SP)
	local rng = Random.new(3305)
	-- пуховые чешуйки по комлю
	local nd = many(10, 5)
	for i = 1, nd do
		local a = (i / nd) * math.pi * 2 + 0.3
		local at = V3(math.cos(a) * 2.4, G + 1.2, math.sin(a) * 2.4)
		part(m, BALL, V3(1.1, 0.6, 2.2), CFrame.lookAt(at, at + V3(math.cos(a), 0.8, math.sin(a))), (i % 2 == 0) and VANE_B or DOWN, SP)
	end

	-- ВАЙИ: наружное кольцо (нечётные) поднято на 46°, внутреннее
	-- (чётные) стоит на 66°; чередование по кругу, чтобы на грядочной
	-- плотности (5 из 10) остались оба кольца. Вынос наружных не дальше
	-- тринадцати студов: на стенде семечко стоит в двадцати, и первая
	-- сборка (21 в длину, 30°) накрывала его вайей. На 38° с провисом
	-- 0.24 розетка лежала блином — с тридцати студов читалась белым
	-- пятном на земле, а не кустом; поднятая, она встаёт чашей и выше
	local n = many(10, 5)
	local spines = {}
	for i = 1, n do
		local outer = i % 2 == 1
		local yaw = (i / n) * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local el = math.rad(outer and 46 or 66) + rng:NextNumber(-0.06, 0.06)
		local len = outer and rng:NextNumber(16.5, 18.5) or rng:NextNumber(13, 15)
		local d = V3(math.cos(yaw) * math.cos(el), math.sin(el), math.sin(yaw) * math.cos(el))
		local base = V3(math.cos(yaw) * 1.6, G + 1.0, math.sin(yaw) * 1.6)
		-- опахало в треть длины: при 0.38 перо читалось широким листом
		spines[#spines + 1] = plume(m, base, d, len, len * 0.33, 11, outer and 0.2 or 0.16, true, 5, rng)
		if outer then
			-- подпушь: короткое перо за наружной вайей, стоит почти торчком
			local ya = yaw + math.pi / n
			local dd = V3(math.cos(ya) * 0.36, 0.93, math.sin(ya) * 0.36).Unit
			plume(m, V3(math.cos(ya) * 1.1, G + 1.3, math.sin(ya) * 1.1), dd, 6.5 + rng:NextNumber(-0.6, 0.8), 3.2, 6, 0.12, false, 3, rng)
		end
	end
	-- капли на стержнях: на каждой второй вайе, ближе к кончику
	for i = 1, #spines, 2 do
		local pts = spines[i]
		local at = pts[4]:Lerp(pts[5], 0.4) + V3(0, 0.45, 0)
		dewDrop(m, at, 0.5 + (i % 3) * 0.08)
	end

	-- улитки в середине розетки
	crosier(m, 0.5, 12.0, 2.7)
	crosier(m, 2.6, 10.0, 2.3)
	crosier(m, 4.5, 13.5, 2.5)

	-- сорванные пёрышки в воздухе: маленькие, наклонённые, плывут
	-- вокруг куста не выше его макушки (выше — коробка модели раздулась бы,
	-- и сад посадил бы папоротник мельче)
	local loose = many(6, 3)
	for i = 1, loose do
		local a = (i / loose) * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
		local r = rng:NextNumber(6.5, 10)
		local at = V3(math.cos(a) * r, rng:NextNumber(10, 18), math.sin(a) * r)
		local dd = V3(rng:NextNumber(-1, 1), rng:NextNumber(0.15, 0.7), rng:NextNumber(-1, 1)).Unit
		plume(m, at, dd, rng:NextNumber(3.6, 4.8), 2.2, 5, 0.08, i % 2 == 0, 2, rng)
		if i % 2 == 1 then
			-- комочек пуха, оторвавшийся вместе с пером
			part(m, BALL, V3(0.9, 0.7, 0.9), CFrame.new(at + V3(rng:NextNumber(-1.5, 1.5), 1.2, rng:NextNumber(-1.5, 1.5))), VANE, SP)
		end
	end
	-- золотая пыльца
	speck(m, V3(0, 13, 0), 12, 6, 12, 0.5, { QUILL_L, Kit.CREAM }, 3330, NEON)
end

-- СЕМЕЧКО — зачаток той же вайи: улитка, свёрнутая в пуху, на облачной
-- подушке. Стержень золотой, витки в белых бородках, капля на макушке,
-- лазурный огонёк в центре спирали. Стоит 18 студов и читается «пером»,
-- а не зерном — имя семечка игрок всё равно не видит.
function M.seed(m)
	-- облачная подушка, на которой семечко лежит (ноша в руках — в воздухе,
	-- и облако под ней уместно)
	cloudPuff(m, V3(0, 1.6, 0), 2.6, Kit.CLOUD, 3341)
	part(m, BALL, V3(7.4, 1.6, 6.6), CFrame.new(0, 1.0, 0), Kit.CLOUD_D, SP)
	-- стебель и спираль
	-- спираль в плоскости XY: лицом к зрителю (−Z); в плоскости YZ она
	-- видна ребром и читается палкой
	local up = V3(0, 1, 0)
	local dir = V3(1, 0, 0)
	local foot = V3(-1.2, 2.2, 0)
	local top = foot + V3(-0.6, 8.6, 0.2)
	local R0 = 3.6
	local c = top + dir * R0
	local pts = { foot, foot:Lerp(top, 0.3) + V3(0.9, 0, 0.1), foot:Lerp(top, 0.65) + V3(0.5, 0, 0.2) }
	-- 22 точки на два оборота — одиннадцать на оборот: при пятнадцати
	-- спираль читалась восьмиугольником (правило кольца лозы — от семи
	-- точек на оборот, и то на тонкой трубке; толстый золотой стержень
	-- просит больше)
	local nk = 22
	for k = 0, nk do
		local th = k / nk * 2.05 * math.pi * 2
		local r = R0 * (1 - 0.76 * k / nk)
		pts[#pts + 1] = c + (up * math.sin(th) - dir * math.cos(th)) * r
	end
	tube(m, pts, 1.2, 0.45, QUILL, QUILL_L, SP)
	-- бородки по спирали, всё крупнее к стеблю; кончики витка лазурные.
	-- Первая сборка с тонкими бородками на толстом стержне читалась
	-- золотым крюком — стержень ужат, опахало вдвое шире
	local nb = #pts - 1
	-- бородки через точку (стало вдвое больше точек), покороче: при 3.6
	-- они читались лепестками вокруг спирали, а не опахалом
	for k = 4, nb, 2 do
		local p = pts[k]
		local out = p - c
		if out.Magnitude < 0.3 then
			out = up
		end
		out = out.Unit
		local t = (k - 4) / (nb - 4)
		local l = 3.0 - t * 1.6
		for s = -1, 1, 2 do
			local bd = (out * 0.7 + V3(0, 0, s) * 0.65 + up * 0.1).Unit
			local col = (k % 4 == 0) and VANE_AZ or VANE
			local mat = SP
			if k >= nb - 2 then
				col, mat = TIP_GLOW, NEON
			end
			local b = part(m, BALL, V3(l * 0.5, 0.3, l), CFrame.lookAt(p + bd * (l * 0.5), p + bd * l), col, mat)
			if mat == NEON then
				b.Transparency = 0.2
			end
		end
		if k % 4 == 0 then
			local s = 1.7 - t * 0.7
			part(m, BALL, V3(s, s * 0.8, s), CFrame.new(p + out * 0.5), (k % 8 == 0) and DOWN or VANE, SP)
		end
	end
	-- капли: одна на макушке витка, две на стебле
	dewDrop(m, pts[8] + up * 1.2, 0.7)
	dewDrop(m, pts[3] + V3(-0.4, 0.3, -0.9), 0.5)
	dewDrop(m, foot:Lerp(top, 0.7) + V3(-0.2, 0, -0.8), 0.45)
	-- огонёк в центре спирали и чешуйки у подножия
	local core = part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(pts[#pts]), TIP_GLOW, NEON)
	core.Transparency = 0.12
	for s = -1, 1, 2 do
		part(m, BALL, V3(1.6, 0.6, 3.2),
			CFrame.lookAt(foot + V3(0, 0.5, s * 0.8), foot + V3(-0.6, 1.8, s * 2.6)), DOWN_D, SP)
	end
	-- пёрышко, лежащее рядом на подушке
	local fb = V3(2.2, 2.4, 2.0)
	local fd = V3(0.8, 0.12, -0.55).Unit
	tube(m, { fb, fb + fd * 2.2, fb + fd * 4.4 }, 0.36, 0.16, QUILL, QUILL_L, SP)
	for i = 1, many(6, 3) do
		local t = 0.2 + 0.75 * (i - 0.5) / 6
		local at = fb + fd * (t * 4.4)
		local bl = 1.4 * math.sin(t * math.pi * 0.92) ^ 0.5 + 0.2
		local side = fd:Cross(up).Unit
		for s = -1, 1, 2 do
			local bd = (fd * 0.62 + side * s).Unit
			part(m, BALL, V3(bl * 0.5, 0.2, bl), CFrame.lookAt(at + bd * (bl * 0.5), at + bd * bl), (i > 4) and TIP or VANE, SP)
		end
	end
end

return M
