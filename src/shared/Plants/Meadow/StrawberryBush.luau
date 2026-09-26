--!nonstrict
local T = require(script.Parent.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL, CYL = T.BALL, T.CYL
local V3, rad = Vector3.new, math.rad

-- StrawberryBush — слот 3 луга. Третий проход (26 сентября 2026; владелец:
-- «клубнике больше деталей — первое впечатление от игры»): куст на подстилке
-- из соломы (так клубнику и растят); тройчатые листья на изогнутых черешках,
-- у каждой дольки ЗУБЧИКИ по краю, средняя и боковые жилки; ягоды-конусы
-- лежат на соломе на дугах цветоносов — семянки рядами по коже, звезда
-- чашелистиков с бугорком черешка, блик; есть незрелые (бело-зелёные)
-- и полузрелые (розовые); пятилепестковые белые цветы с жёлтой серединой
-- и кольцом тычинок; два уса с дочерними розетками; божья коровка на листе,
-- улитка на соломе.
return function(m)
	local LEAF, LEAF_D, LEAF_L, VEIN = C(76, 190, 62), C(52, 150, 52), C(116, 222, 92), C(168, 236, 132)
	local RED, RED_L, SEED, SEED_D = C(240, 50, 58), C(255, 150, 150), C(255, 226, 120), C(230, 180, 70)
	local HALF, UNRIPE, UNRIPE_S = C(255, 138, 118), C(222, 240, 176), C(150, 196, 96)
	local SEP, STEM, PET, PET_D, POLL = C(60, 170, 70), C(96, 164, 70), C(255, 250, 248), C(242, 236, 240), C(255, 206, 70)
	local STRAW, STRAW_D, STRAW_L = C(236, 204, 112), C(206, 168, 80), C(250, 228, 150)

	local G = T.mound(m, 8.5, T.GRASS, T.GRASS_D)
	local rng = Random.new(31)

	-- подстилка из соломы: плоская лежанка и соломинки поверх
	part(m, BALL, V3(18.5, 0.7, 17.5), CFrame.new(0, G + 0.05, 0), STRAW_D)
	part(m, BALL, V3(14, 0.6, 13), CFrame.new(0.6, G + 0.2, 0.4), STRAW)
	for i = 1, many(40, 14) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(2.5, 8.6)
		part(m, BALL, V3(0.6, 0.45, rng:NextNumber(3.0, 4.8)),
			CFrame.new(math.cos(a) * r, G + 0.45 + (i % 3) * 0.07, math.sin(a) * r) * CFrame.Angles(0, rng:NextNumber(0, math.pi), rad(rng:NextNumber(-6, 6))),
			(i % 3 == 0) and STRAW_D or ((i % 3 == 1) and STRAW or STRAW_L))
	end

	-- сердце куста
	part(m, BALL, V3(11, 5, 10), CFrame.new(0, G + 2.2, 0), LEAF_D)
	part(m, BALL, V3(7, 4, 7), CFrame.new(0.8, G + 4.4, -0.6), LEAF)

	-- тройчатые листья на изогнутых черешках
	local nl = many(11, 6)
	for i = 1, nl do
		local a = i / nl * math.pi * 2 + 0.3
		local o = V3(math.cos(a), 0, math.sin(a))
		local r = 3.6 + (i % 3) * 1.1
		local y = G + 7.4 + (i % 2) * 2.4 + (i % 3) * 0.7
		local p0 = V3(0, G + 3, 0) + o * 1.1
		local p2 = V3(0, y, 0) + o * r
		local p1 = p0:Lerp(p2, 0.5) + V3(0, 1.4, 0) - o * 0.3
		T.taper(m, { p0, p1, p2 }, 0.75, 0.55, STEM)
		local s = 1.0 + (i % 3) * 0.1
		local lf0 = T.look(p2, o) * CFrame.Angles(rad(-10 - (i % 2) * 12), 0, 0)
		for k = -1, 1 do
			local lf = lf0 * CFrame.Angles(0, k * rad(44), 0) * CFrame.Angles(0, 0, k * rad(8)) * CFrame.new(0, k == 0 and 0.15 or 0, -0.4)
			T.leafy(m, lf, 5.4 * s, 3.8 * s, (k == 0) and ((i % 2 == 0) and LEAF or LEAF_L) or LEAF, VEIN, 4, 2)
			if i == 2 and k == 0 then
				T.ladybug(m, lf * CFrame.new(0.6, 0.75, -3.0 * s) * CFrame.Angles(0, rad(30), 0), 1.0)
			end
		end
	end

	-- ягода: ось от кончика к чашечке; тело-конус из трёх эллипсоидов,
	-- семянки рядами по коже, чашелистики звездой, блик
	local function berry(tip, calyx, s, body, seedCol)
		local bf = T.segFrame(tip, calyx)
		local L = (calyx - tip).Magnitude / 5.4
		s = s * L
		part(m, BALL, V3(4.2 * s, 5.2 * s, 4.2 * s), bf * CFrame.new(0, 2.8 * s, 0), body)
		part(m, BALL, V3(4.5 * s, 2.4 * s, 4.5 * s), bf * CFrame.new(0, 4.4 * s, 0), body)
		part(m, BALL, V3(2.2 * s, 2.6 * s, 2.2 * s), bf * CFrame.new(0, 1.1 * s, 0), body)
		part(m, BALL, V3(1.0 * s, 1.8 * s, 0.7 * s), bf * CFrame.new(-1.2 * s, 3.4 * s, 1.35 * s) * CFrame.Angles(0, rad(-40), 0), RED_L:Lerp(body, (body == RED) and 0 or 0.6))
		local rows = many(6, 3)
		local per = many(8, 4)
		for j = 1, rows do
			local v = -0.76 + 1.08 * (j - 0.5) / rows
			local el = math.asin(v)
			local rr, y = 2.1 * s * math.cos(el), 2.8 * s + 2.6 * s * v
			for q = 1, per do
				local th = q / per * math.pi * 2 + j * math.pi / per
				local p = bf * CFrame.new(math.cos(th) * rr, y, math.sin(th) * rr)
				local nrm = (bf * CFrame.new(math.cos(th) * rr * 2, y + 1.2 * s * v, math.sin(th) * rr * 2)).Position - p.Position
				part(m, BALL, V3(0.42 * s, 0.5 * s, 0.34 * s), T.look(p.Position, nrm), (q % 3 == 0) and SEED_D or seedCol)
			end
		end
		local ns = many(7, 5)
		for k = 1, ns do
			local th = k / ns * math.pi * 2
			part(m, BALL, V3(1.15 * s, 0.35, 2.7 * s), bf * CFrame.new(0, 5.35 * s, 0) * CFrame.Angles(0, -th, 0) * CFrame.new(0, 0, -1.35 * s) * CFrame.Angles(rad(-24), 0, 0), (k % 2 == 0) and SEP or LEAF)
		end
		part(m, BALL, V3(1.3 * s, 1.0 * s, 1.3 * s), bf * CFrame.new(0, 5.7 * s, 0), SEP)
	end
	local nb = many(9, 5)
	for i = 1, nb do
		local a = i / nb * math.pi * 2 + 0.9
		local o = V3(math.cos(a), 0, math.sin(a))
		local calyx = V3(0, G + 4.6 + (i % 3) * 0.5, 0) + o * (5.8 + (i % 2) * 1.4)
		local axis = (o * 0.78 + V3(0, -0.62, 0)).Unit
		local s = 0.92 + (i % 3) * 0.1
		local tip = calyx + axis * 5.4 * s
		local pk = i % 5
		local body = (pk == 0) and UNRIPE or ((pk == 3) and HALF or RED)
		local seedCol = (pk == 0) and UNRIPE_S or SEED
		-- цветонос дугой от сердца куста
		local p0 = V3(0, G + 3.5, 0) + o * 1.4
		local p1 = V3(0, G + 7.2, 0) + o * 3.6
		T.taper(m, { p0, p1, calyx + V3(0, 0.6, 0) }, 0.6, 0.45, STEM)
		berry(tip, calyx, 1, body, seedCol)
	end

	-- цветы: пять лепестков, жёлтая середина, кольцо тычинок
	local nf = many(4, 2)
	for i = 1, nf do
		local a = i / nf * math.pi * 2 + 1.7
		local o = V3(math.cos(a), 0, math.sin(a))
		local top = V3(0, G + 12.5 + (i % 2) * 1.2, 0) + o * 3.2
		T.taper(m, { V3(0, G + 4, 0) + o * 0.8, V3(0, G + 9, 0) + o * 2.2, top }, 0.55, 0.45, STEM)
		local face = CFrame.new(top + V3(0, 0.3, 0)) * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(rad(38), 0, 0)
		for p = 1, 5 do
			local pa = p / 5 * math.pi * 2
			part(m, BALL, V3(2.6, 0.55, 2.9), face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -1.8) * CFrame.Angles(rad(-8), 0, 0), (p % 2 == 0) and PET or PET_D)
		end
		for p = 1, many(5, 3) do
			local pa = p / 5 * math.pi * 2 + 0.6
			part(m, BALL, V3(0.9, 0.4, 1.6), face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, -0.35, -1.9) * CFrame.Angles(rad(10), 0, 0), SEP)
		end
		part(m, BALL, V3(1.8, 1.0, 1.8), face * CFrame.new(0, 0.35, 0), POLL)
		local nst = many(8, 4)
		for k = 1, nst do
			local ka = k / nst * math.pi * 2
			part(m, BALL, V3(0.42, 0.7, 0.42), face * CFrame.new(math.cos(ka) * 1.15, 0.55, math.sin(ka) * 1.15), C(255, 180, 40))
		end
	end

	-- усы с дочерними розетками
	for i = 1, 2 do
		local a = (i == 1) and 0.25 or 2.9
		local o = V3(math.cos(a), 0, math.sin(a))
		local pts = { V3(0, G + 2.5, 0) + o * 3.5, V3(0, G + 3.4, 0) + o * 6.4, V3(0, G + 1.4, 0) + o * 8.6, V3(0, G + 0.4, 0) + o * 9.8 }
		T.taper(m, pts, 0.45, 0.35, STEM)
		local c = pts[4]
		for k = 1, 3 do
			local lf = CFrame.new(c + V3(0, 0.3, 0)) * CFrame.Angles(0, k * 2.09 + a, 0) * CFrame.Angles(rad(20), 0, 0)
			T.leafy(m, lf, 2.6, 1.9, LEAF_L, VEIN, 2)
		end
	end

	-- улитка на соломе
	T.snail(m, CFrame.new(-6.5, G + 0.3, 6.6) * CFrame.Angles(0, rad(-60), 0), 0.8)
end
