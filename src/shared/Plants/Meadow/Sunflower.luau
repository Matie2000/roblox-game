--!nonstrict
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, limb = Common.part, Common.limb
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC = Common.GRASS, Common.WOOD, Common.FABRIC
local PEBBLE, SLATE, METAL = Common.PEBBLE, Common.SLATE, Common.METAL
local GLASS, NEON, SAND = Common.GLASS, Common.NEON, Common.SAND
local domeY, leafy, blossom, berryCone = Kit.domeY, Kit.leafy, Kit.blossom, Kit.berryCone

-- Sunflower — растение луга. Строит в модель m; см. Kit и Common.
--
-- Самое редкое растение луга: толстый стебель, сердцевидные листья
-- вперемежку по стеблю, большая голова, ПОВЁРНУТАЯ К ЗРИТЕЛЮ (−Z, туда
-- смотрит камера стенда и с той стороны подходит игрок), сбоку вторая
-- голова поменьше и нераскрывшийся бутон. Голова целиком строится
-- в ОДНОЙ раме `face`: локальный +Y — нормаль цветка, лепестки, обвёртка
-- и диск лежат в локальной XZ. Нормаль поднята на 28° над горизонтом
-- (pitch −62° от вертикали): с земли, где стоит персонаж, видно ЛИЦО
-- цветка, а не ребро тарелки. Семечки на диске — спираль Ферма
-- (угол i·137.5°, радиус ∝ √i), как у настоящего подсолнуха: крупнее
-- и темнее к краю, мельче и светлее к центру; по краю диска кольцо
-- оранжевых трубчатых цветков — то, по чему подсолнух узнаётся
-- с тридцати студов. Единственная лампа луга: тёплая, тусклая, в диске.
return function(m)
	local STALKC, STALK_D, STALK_L = C(88, 146, 62), C(64, 116, 48), C(126, 182, 86)
	local LEAF, LEAF_D, LEAF_L = C(76, 150, 64), C(52, 116, 52), C(116, 184, 88)
	local PET, PET_D, PET_L = C(250, 198, 42), C(216, 150, 24), C(254, 226, 96)
	local ORA, ORA_D = C(240, 150, 32), C(206, 112, 24)
	local DISC, DISC_D, DISC_L, DISC_C = C(92, 60, 34), C(58, 36, 22), C(132, 92, 50), C(124, 106, 56)
	local SEED, SEED_D, SEED_S = C(70, 46, 30), C(44, 30, 20), C(214, 196, 160)
	local RIB, POLLEN = C(46, 104, 46), C(252, 226, 120)
	local MOSS = C(96, 158, 70)
	local BEE, INK, WING = C(244, 196, 52), C(30, 26, 26), C(232, 240, 250)

	local RX = 10
	-- земля сада ляжет на GroundY = 0.52·RX; шайба видна до r ≈ 5, дальше
	-- купол уже в грядке — всё, что лежит на земле, держится внутри этого круга
	local G = RX * 0.52
	mound(m, RX, C(98, 76, 54), C(80, 62, 44), GRASS)
	ring(m, Vector3.new(0, G + 0.1, 0), 3.4, 12, 2.0, { MOSS, LEAF_D, LEAF }, 1701, GRASS, 0.9, 0.55)

	-- упавшие семечки: полосатые, лежат плашмя на шайбе у стебля
	local rr = Random.new(1702)
	local fallen = many(9, 4)
	for k = 1, fallen do
		local a = (k / fallen) * math.pi * 2 + rr:NextNumber(-0.4, 0.4)
		local r = rr:NextNumber(2.6, 4.7)
		local cf = CFrame.new(math.cos(a) * r, domeY(RX, r) + 0.35, math.sin(a) * r)
			* CFrame.Angles(0, rr:NextNumber(0, math.pi * 2), 0)
		part(m, BALL, Vector3.new(1.3, 0.8, 2.3), cf, (k % 2 == 0) and SEED or SEED_D, FABRIC)
		part(m, BALL, Vector3.new(0.5, 0.75, 2.1), cf * CFrame.new(0, 0.12, 0), SEED_S, FABRIC)
	end
	-- пара опавших лепестков
	for k = 1, many(4, 2) do
		local a = k * 1.7 + 0.5
		local r = 2.8 + (k % 2) * 0.8
		part(m, BALL, Vector3.new(2.4, 0.5, 4.8),
			CFrame.new(math.cos(a) * r, domeY(RX, r) + 0.2, math.sin(a) * r) * CFrame.Angles(0, -a + 0.4, 0),
			(k % 2 == 0) and PET or PET_D, FABRIC)
	end

	----------------------------------------------------------------
	-- Стебель: S-образный, чуть наклонён к зрителю (−Z)
	----------------------------------------------------------------
	local spine = {}
	local NS = 9
	for i = 0, NS do
		local t = i / NS
		spine[i + 1] = Vector3.new(2.6 * math.sin(t * 2.4) * (1 - t * 0.4), G - 1.5 + t * 60, -1.2 * t * t)
	end
	local D0, D1 = 5.2, 3.0
	tube(m, spine, D0, D1, STALKC, STALK_D, GRASS)
	local top = spine[NS + 1]
	local function stemT(y)
		return math.clamp((y - spine[1].Y) / (top.Y - spine[1].Y), 0, 1)
	end
	local function stemAt(y)
		local f = stemT(y) * NS
		local i = math.min(NS, math.floor(f) + 1)
		return spine[i]:Lerp(spine[math.min(NS + 1, i + 1)], f - (i - 1))
	end
	local function stemD(y)
		return D0 + (D1 - D0) * stemT(y)
	end
	-- освещённое ребро стебля: светлая полоса вдоль каждого звена, ворс
	-- на толстом стебле читается именно так — как блик, а не как щетина
	local step = (many(NS, 4) < NS) and 2 or 1
	for i = 1, NS, step do
		local a, b = spine[i], spine[i + 1]
		local mid = a:Lerp(b, 0.5)
		local d = D0 + (D1 - D0) * ((i - 0.5) / NS)
		local off = Vector3.new(0.72, 0, -0.7).Unit * (d * 0.36)
		part(m, BALL, Vector3.new(1.1, 1.1, (b - a).Magnitude * 0.8),
			CFrame.lookAt(mid + off, mid + off + (b - a)), STALK_L, GRASS)
	end

	----------------------------------------------------------------
	-- Лист: сердце с выемкой у черешка, острый кончик, зубчатый край
	----------------------------------------------------------------
	-- `cf` стоит у черешка, −Z смотрит к кончику, +Y — верх пластины.
	-- Две округлые доли по бокам черешка дают выемку сердца, узкий
	-- эллипсоид на конце — остриё; без них лист — зелёное весло
	local function heartLeaf(cf, len, wid, topC, under)
		part(m, BALL, Vector3.new(wid, 0.9, len * 0.82), cf * CFrame.new(0, 0, -len * 0.44), topC, GRASS)
		part(m, BALL, Vector3.new(wid * 0.74, 0.65, len * 0.72), cf * CFrame.new(0, -0.42, -len * 0.44), under, GRASS)
		part(m, BALL, Vector3.new(wid * 0.42, 0.8, len * 0.46), cf * CFrame.new(0, 0.02, -len * 0.78), topC, GRASS)
		for s = -1, 1, 2 do
			part(m, BALL, Vector3.new(wid * 0.56, 0.85, wid * 0.56), cf * CFrame.new(s * wid * 0.32, 0, -len * 0.13), topC, GRASS)
		end
		-- жилки: средняя и пары боковых, к краю и вперёд
		vein(m, (cf * CFrame.new(0, 0.5, -len * 0.02)).Position,
			(cf * CFrame.new(0.05, 0.5, -len * 0.96)).Position, 0.55, RIB)
		local nv = many(4, 2)
		for j = 1, nv do
			local t = 0.12 + (j - 1) / nv * 0.6
			local w = wid * 0.46 * math.sqrt(math.max(0.05, 1 - ((t + 0.1 - 0.44) / 0.42) ^ 2))
			for s = -1, 1, 2 do
				vein(m, (cf * CFrame.new(0, 0.55, -len * t)).Position,
					(cf * CFrame.new(s * w * 0.95, 0.55, -len * (t + 0.27))).Position, 0.36, RIB)
			end
		end
		-- зубчатый край: бугорки по эллипсу пластины, тёмные — край читается
		-- рваным и с расстояния
		local nt = many(6, 3)
		for j = 1, nt do
			local t = 0.2 + (j - 0.5) / nt * 0.66
			local zz = -len * t
			local u = (zz + len * 0.44) / (len * 0.41)
			local w = wid * 0.5 * math.sqrt(math.max(0, 1 - u * u))
			for s = -1, 1, 2 do
				part(m, BALL, Vector3.new(1.9, 0.6, 2.4),
					cf * CFrame.new(s * w, 0.05, zz) * CFrame.Angles(0, s * math.rad(-30), 0),
					(j % 2 == 0) and topC or under, GRASS)
			end
		end
	end

	-- листья вперемежку по стеблю: снизу крупные и висячие, к верху мельче
	-- и выше поднятые. Верхний — не выше 46, чтобы не лезть в голову
	local lr = Random.new(1703)
	local leaves = many(7, 4)
	for l = 0, leaves - 1 do
		local t = (l + 0.5) / leaves
		local y = G + 4 + t * 40
		local at = stemAt(y)
		local d = stemD(y)
		local yaw = 0.9 + l * 2.4 + lr:NextNumber(-0.2, 0.2)
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local len = 26 - t * 12
		local wid = len * 0.82
		-- узел: утолщение стебля, откуда растёт черешок
		part(m, BALL, Vector3.new(d + 0.9, 1.8, d + 0.9), CFrame.new(at), STALK_D, GRASS)
		local p1 = at + dir * (d * 0.4)
		local p2 = p1 + dir * 4.5 + Vector3.new(0, 2.8, 0)
		local p3 = p2 + dir * 4.0 + Vector3.new(0, 1.2, 0)
		tube(m, { p1, p2, p3 }, 1.9, 1.3, STALK_D, STALKC, GRASS)
		local tip = p3 + dir * len + Vector3.new(0, -len * (0.5 - t * 0.3), 0)
		local cf = CFrame.lookAt(p3, tip) * CFrame.Angles(0, 0, lr:NextNumber(-0.25, 0.25))
		heartLeaf(cf, len, wid, (l % 2 == 0) and LEAF or LEAF_L, LEAF_D)
	end

	----------------------------------------------------------------
	-- Голова. Строится в раме `face`: +Y — нормаль, XZ — плоскость диска
	----------------------------------------------------------------
	local lit = false
	local function head(face, s, withBee)
		-- ЗА ГОЛОВОЙ: зелёное цветоложе, купол затылка и два ряда обвёртки
		part(m, BALL, Vector3.new(21 * s, 5.5 * s, 21 * s), face * CFrame.new(0, -2.0 * s, 0), LEAF_D, GRASS)
		part(m, BALL, Vector3.new(13 * s, 6.5 * s, 13 * s), face * CFrame.new(0, -3.6 * s, 0), LEAF_D, GRASS)
		for rank = 0, 1 do
			local nb = many(20 - rank * 6, 8)
			local ln = (11 - rank * 2.5) * s
			for k = 0, nb - 1 do
				local a = (k / nb) * math.pi * 2 + rank * 0.22
				part(m, BALL, Vector3.new((4.6 - rank * 0.8) * s, 1.1, ln),
					face * CFrame.Angles(0, -a, 0) * CFrame.new(0, (-1.0 - rank * 0.9) * s, -(6.5 * s + ln * 0.5))
						* CFrame.Angles(math.rad(-16 - rank * 10), 0, 0),
					(k % 2 == 0) and LEAF or LEAF_L, GRASS)
			end
		end
		-- ЛЕПЕСТКИ: два слоя со сдвигом на полшага, внутренний короче,
		-- выше и сильнее загнут к зрителю. Лепесток — пластина, острый
		-- кончик и складка вдоль; без кончика он читался бы ложкой
		for layer = 0, 1 do
			local n = many(28 - layer * 4, 10)
			local ln = (12.5 - layer * 2.3) * s
			local wd = (4.6 - layer * 0.6) * s
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + layer * (math.pi / n) + 0.1
				local turn = face * CFrame.Angles(0, -a, 0)
				local lay = CFrame.new(0, (0.2 + layer * 1.0) * s, -(7.0 * s + ln * 0.5))
					* CFrame.Angles(math.rad(8 + layer * 10), 0, 0)
				local col = ((k + layer) % 3 == 0) and PET_L or PET
				part(m, BALL, Vector3.new(wd, 0.85, ln), turn * lay, col, FABRIC)
				part(m, BALL, Vector3.new(wd * 0.5, 0.75, ln * 0.5), turn * lay * CFrame.new(0, 0, -ln * 0.4), col, FABRIC)
				vein(m, (turn * lay * CFrame.new(0, 0.45, ln * 0.4)).Position,
					(turn * lay * CFrame.new(0.15 * s, 0.45, -ln * 0.5)).Position, 0.5 * s + 0.25, PET_D, FABRIC)
			end
		end
		-- ДИСК: купол, под ним тёмная кромка чуть шире — край диска обведён
		local dr, dt, y0 = 9.6 * s, 2.6 * s, 0.6 * s
		local disc = part(m, BALL, Vector3.new(dr * 2, dt * 2, dr * 2), face * CFrame.new(0, y0, 0), DISC, FABRIC)
		part(m, BALL, Vector3.new(dr * 2.04, dt * 1.2, dr * 2.04), face * CFrame.new(0, y0 - 0.3 * s, 0), DISC_D, FABRIC)
		local function surf(rad)
			return y0 + dt * math.sqrt(math.max(0, 1 - (rad / dr) ^ 2))
		end
		-- семечки по спирали Ферма: каждое сидит на куполе на высоте
		-- своего радиуса. К центру мельче и светлее (там цветки ещё
		-- не отцвели), к краю крупнее и темнее; каждое седьмое светлое —
		-- зёрнышко блестит, и диск не читается ровной коричневой краской
		local N = many(math.floor(176 * s + 0.5), 40)
		local rmax = 8.6 * s
		for i = 1, N do
			local u = i / N
			local rad = rmax * math.sqrt(u)
			local a = i * 2.39996
			local sz = (1.0 + u * 0.85) * s
			local col
			if u < 0.12 then
				col = DISC_C
			elseif i % 7 == 0 then
				col = DISC_L
			elseif i % 2 == 0 then
				col = SEED
			else
				col = SEED_D
			end
			part(m, BALL, Vector3.new(sz, sz * 0.8, sz),
				face * CFrame.new(math.cos(a) * rad, surf(rad) - sz * 0.15, math.sin(a) * rad), col, FABRIC)
		end
		-- кольцо трубчатых цветков по краю: оранжевые, стоймя, чуть
		-- отклонены наружу; второе, темнее и мельче, внутри
		for ri = 0, 1 do
			local rad = (8.3 - ri * 1.5) * s
			local nf = many(30 - ri * 8, 10)
			local h = (2.2 - ri * 0.6) * s
			for k = 1, nf do
				local a = (k / nf) * math.pi * 2 + ri * 0.15
				local col = (ri == 1) and ORA_D or ((k % 2 == 0) and ORA or PET_D)
				part(m, BALL, Vector3.new(1.5 * s, h, 1.5 * s),
					face * CFrame.new(math.cos(a) * rad, surf(rad) + h * 0.3, math.sin(a) * rad)
						* CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-28)),
					col, FABRIC)
			end
		end
		-- пчела на диске, ближе к нижнему краю (локальный −Z — к зрителю)
		if withBee then
			local bat = face * CFrame.new(-3.2 * s, surf(4.4 * s) + 1.0 * s, -3.0 * s) * CFrame.Angles(0, math.rad(35), 0)
			part(m, BALL, Vector3.new(2.0, 1.7, 3.2), bat, BEE, FABRIC)
			for k = -1, 1 do
				part(m, BALL, Vector3.new(2.08, 1.76, 0.55), bat * CFrame.new(0, 0, k * 0.85 + 0.1), INK, FABRIC)
			end
			part(m, BALL, Vector3.new(1.3, 1.3, 1.3), bat * CFrame.new(0, 0.1, -1.9), INK, FABRIC)
			for s2 = -1, 1, 2 do
				local w = part(m, BALL, Vector3.new(1.3, 0.25, 2.8),
					bat * CFrame.new(s2 * 1.0, 0.95, 0.5) * CFrame.Angles(0, s2 * math.rad(-28), s2 * math.rad(10)), WING)
				w.Transparency = 0.4
			end
		end
		-- единственная лампа луга: тёплая и тусклая, в самом диске
		if not lit then
			lit = true
			Common.glow(disc, C(255, 212, 128), 14, 0.5)
		end
	end

	-- главная голова: шея гнётся к зрителю, нормаль на 28° над горизонтом
	local H = top + Vector3.new(0, 3.4, -3.0)
	tube(m, { top, top + Vector3.new(0, 1.4, -0.6), top + Vector3.new(0, 2.4, -1.6) }, D1, 2.6, STALKC, STALK_D, GRASS)
	local face = CFrame.new(H) * CFrame.Angles(math.rad(-62), 0, 0)
	head(face, 1.0, true)
	-- пыльца в воздухе ПЕРЕД лицом: за головой она садилась точками на затылок
	speck(m, H + Vector3.new(0, 1, -7), 11, 4, 14, 0.7, { POLLEN, PET_L }, 1704)

	-- вторая голова поменьше на ветке вправо, повёрнута в сторону
	local b0 = stemAt(30)
	local branch = { b0, b0 + Vector3.new(3.5, 4.0, 0.2), b0 + Vector3.new(8.0, 9.0, 0.8),
		b0 + Vector3.new(13.0, 14.0, 1.6), b0 + Vector3.new(17.5, 18.5, 2.0) }
	tube(m, branch, 3.0, 2.0, STALKC, STALK_D, GRASS)
	local sTop = branch[#branch]
	local face2 = CFrame.new(sTop + Vector3.new(1.2, 1.4, -1.2))
		* CFrame.Angles(0, math.rad(-46), 0) * CFrame.Angles(math.rad(-58), 0, 0)
	head(face2, 0.56, false)

	-- бутон на ветке влево: зелёное яйцо в чешуях обвёртки по спирали,
	-- из макушки едва выглядывает жёлтое
	local c0 = stemAt(21)
	local bpts = { c0, c0 + Vector3.new(-3.5, 4, 1), c0 + Vector3.new(-7.5, 9, 2.2), c0 + Vector3.new(-10.5, 13.5, 3.5) }
	tube(m, bpts, 2.6, 1.8, STALKC, STALK_D, GRASS)
	local bt = bpts[4]
	local bcf = CFrame.new(bt + Vector3.new(-0.8, 1.6, 0.3)) * CFrame.Angles(0, 0, math.rad(24))
	part(m, BALL, Vector3.new(6.4, 7.5, 6.4), bcf, LEAF, GRASS)
	local nsc = many(14, 7)
	for k = 1, nsc do
		local a = k * 2.39996
		local t = (k - 1) / nsc
		local yy = -2.2 + t * 4.2
		local rad = 3.1 * math.sqrt(math.max(0.1, 1 - (yy / 3.75) ^ 2))
		part(m, BALL, Vector3.new(0.9, 5.6, 3.0),
			bcf * CFrame.new(math.cos(a) * rad, yy, math.sin(a) * rad) * CFrame.Angles(0, -a, 0)
				* CFrame.Angles(0, 0, math.rad(-22)),
			(k % 2 == 0) and LEAF_D or LEAF, GRASS)
	end
	local ny = many(5, 3)
	for k = 1, ny do
		local a = (k / ny) * math.pi * 2
		part(m, BALL, Vector3.new(1.6, 2.6, 1.6), bcf * CFrame.new(math.cos(a) * 1.2, 3.9, math.sin(a) * 1.2), PET_D, FABRIC)
	end
	part(m, BALL, Vector3.new(1.6, 2.2, 1.6), bcf * CFrame.new(0, 4.3, 0), PET, FABRIC)
end
