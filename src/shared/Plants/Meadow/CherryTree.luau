--!nonstrict
local T = require(script.Parent.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL, CYL = T.BALL, T.CYL
local V3, rad = Vector3.new, math.rad

-- CherryTree — слот 2 луга, мультяшный, вариант A «В цвету» (выбор
-- владельца 21 сентября 2026). Третий проход (26 сентября 2026; владелец:
-- «проработай ствол вишни — первое впечатление от игры»): ствол С-изгибом
-- из четырёх звеньев, корни веером в насыпь, поперечные чечевички вишнёвой
-- коры в два тона, сучки, дупло лицом к зрителю, мох у комля; развилка
-- на четыре сука (один к зрителю) с веточками, видимыми под кроной;
-- крона из девяти масс (тёмное подбрюшье, светлые макушки), по коже —
-- пятилепестковые цветы и розовые бутоны, вишни ПАРАМИ на длинных
-- черешках с листом и ямкой у черешка; птичка у корзинки; под
-- деревом опавшие лепестки, вишни и корзинка.
return function(m)
	local BARK, BARK_D, BARK_L = C(128, 80, 58), C(92, 56, 40), C(176, 128, 104)
	local LENT = C(196, 160, 132)
	local PK, PK_D, PK_L, PK_DD = C(244, 150, 190), C(226, 116, 164), C(255, 196, 220), C(206, 96, 146)
	local PET, PET_P, CORE = C(255, 236, 244), C(255, 186, 214), C(250, 96, 140)
	local CHER, CHER_D, CHER_L, STEM = C(214, 30, 62), C(160, 16, 44), C(255, 150, 160), C(96, 150, 60)
	local LEAF, LEAF_L, VEIN = C(84, 190, 70), C(124, 222, 96), C(170, 236, 140)

	local G = T.mound(m, 9.5, T.GRASS, T.GRASS_D)
	local b = V3(0, G - 1, 0)

	-- ствол: С-изгиб, вишнёвая кора — поперечные чечевички
	T.barkTrunk(m, {
		b, b + V3(0.8, 6, 0.4), b + V3(-0.5, 12, -0.2), b + V3(0.5, 17.5, 0.2), b + V3(0, 21.5, 0),
	}, 6.6, 4.6, {
		col = BARK, colD = BARK_D, colL = LENT, roots = 6, rootReach = 6.5,
		bands = 7, dashes = 7, knots = 2, hole = 0.36, moss = C(110, 190, 80),
	})

	-- суки: три в стороны и один к зрителю, у каждого веточки в крону
	local top = b + V3(0, 20.5, 0)
	local limbs = {
		{ top + V3(0, -1.5, 0), top + V3(6, 4, 2), top + V3(11, 9, 3), top + V3(14, 13, 2) },
		{ top + V3(0, -1, 0), top + V3(-6, 4.5, -2), top + V3(-11, 9, -3), top + V3(-14, 12.5, -5) },
		{ top, top + V3(1, 5, -5), top + V3(2, 10, -9), top + V3(1, 13.5, -12) },
		{ top + V3(0, -2, 0), top + V3(-1.5, 3, 5), top + V3(-3, 7.5, 9), top + V3(-4, 11.5, 11) },
	}
	for i, L in ipairs(limbs) do
		T.branch(m, L, 3.6, 1.8, BARK, BARK_D)
		local tip = L[#L]
		local d = (L[#L] - L[#L - 1]).Unit
		for k = -1, 1, 2 do
			if k == 1 or many(2, 1) > 1 then
				local side = V3(-d.Z, 0, d.X) * k
				T.branch(m, { L[3], L[3] + side * 3.5 + V3(0, 5, 0), L[3] + side * 6 + V3(0, 8.5, 0) }, 1.6, 0.9, BARK)
			end
		end
		part(m, BALL, V3(2.2, 2.2, 2.2), CFrame.new(tip), BARK)
		-- чечевички и на суках
		for k = 1, many(2, 1) do
			local F = T.segFrame(L[1], L[2])
			part(m, BALL, V3(0.3, 0.26, 0.9), T.surf(F, 1.62, (L[2] - L[1]).Magnitude * (0.3 + k * 0.25), rad(60 + i * 70 + k * 90)), LENT)
		end
	end

	-- крона: подбрюшье темнее, макушки светлее
	local cy = G + 37
	local cc = V3(0, cy, 0)
	local skin = T.crown(m, cc, {
		{ 0, 0, 0, 30, 18, 28, PK },
		{ 10, 3, 6, 21, 15, 19, PK_L },
		{ -11, 2, -4, 22, 15, 20, PK_D },
		{ 2, -2, -11, 20, 13, 18, PK },
		{ -1, 8, 1, 21, 12, 19, PK_L },
		{ 6, -2, 10, 19, 12, 17, PK_D },
		{ -8, -2, 8, 17, 11, 16, PK },
		{ 0, -6, 1, 25, 8, 23, PK_DD },
		{ 5, 10, -4, 13, 8, 12, PK_L },
	}, 0, 0, PK, PK)

	-- цветы по коже: пять лепестков, розовое сердечко; между ними бутоны
	local rng = Random.new(21)
	-- равномерно по площади (синус высоты), а не по углу: иначе цветы
	-- сбиваются на макушку, а бок к зрителю голый
	-- цветок: ровно пять лепестков при любой плотности (четыре — крестик),
	-- тычинки только на витрине
	local function blossom(face, s)
		for p = 1, 5 do
			local pa = p / 5 * math.pi * 2
			part(m, BALL, V3(2.4 * s, 0.55, 2.9 * s), face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -1.6 * s) * CFrame.Angles(rad(-10), 0, 0), (p % 2 == 0) and PET or PET_P)
		end
		part(m, BALL, V3(1.4 * s, 0.8 * s, 1.4 * s), face * CFrame.new(0, 0.25, 0), CORE)
		local ns = many(3, 1)
		for k = 1, ns do
			local a = k / ns * math.pi * 2 + 0.4
			part(m, BALL, V3(0.5 * s, 0.5 * s, 0.5 * s), face * CFrame.new(math.cos(a) * 0.55 * s, 0.75 * s, math.sin(a) * 0.55 * s), C(255, 226, 120))
		end
	end
	local nf = many(78, 44)
	for i = 1, nf do
		local a = (i * 2.39996) % (math.pi * 2)
		local e = math.asin(-0.3 + 1.28 * ((i - 0.5) / nf) ^ 0.9)
		local dir = T.dir(a + rng:NextNumber(-0.2, 0.2), math.min(1.45, e))
		local at = cc + dir * (skin(dir) - 0.45)
		blossom(T.faceAlong(at, dir), 0.9 + rng:NextNumber(0, 0.35))
	end
	for i = 1, many(22, 8) do
		local a = rng:NextNumber(0, math.pi * 2)
		local dir = T.dir(a, rng:NextNumber(-0.1, 1.2))
		local at = cc + dir * (skin(dir) - 0.1)
		part(m, BALL, V3(1.5, 1.9, 1.5), T.look(at, dir) * CFrame.Angles(rad(90), 0, 0), (i % 2 == 0) and PK_DD or CORE)
	end

	-- вишни парами из-под кроны: черешок, развилка, две ягоды с ямкой
	-- и бликом, лист с жилкой
	local n = many(13, 6)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.5
		local e = -0.62 + (i % 3) * 0.13
		local dir = T.dir(a, e)
		local root = cc + dir * (skin(dir) - 0.8)
		local fork = root + V3(dir.X * 1.4, -3.4 - (i % 2) * 1.2, dir.Z * 1.4)
		T.rod(m, root, fork, 0.5, STEM, 0.3)
		local side = V3(-dir.Z, 0, dir.X).Unit
		for s2 = -1, 1, 2 do
			local at = fork + side * s2 * 1.8 - V3(0, 2.3 + (s2 > 0 and 0.4 or 0), 0)
			T.rod(m, fork, at + V3(0, 1.3, 0), 0.38, STEM, 0.2)
			local d = 3.2
			local col = (i % 4 == 0 and s2 < 0) and C(236, 70, 70) or CHER
			part(m, BALL, V3(d, d * 0.94, d), CFrame.new(at), col)
			part(m, BALL, V3(d * 0.5, d * 0.34, d * 0.5), CFrame.new(at + V3(0, d * 0.34, 0)), CHER_D)
			part(m, BALL, V3(d * 0.36, d * 0.26, d * 0.3), CFrame.new(at + V3(-d * 0.22, d * 0.14, d * 0.3)), CHER_L)
		end
		local lf = T.look(fork, V3(dir.X, 0.25, dir.Z)) * CFrame.Angles(0, 0, rad(i * 40))
		T.leafy(m, lf, 4.6, 2.2, (i % 2 == 0) and LEAF or LEAF_L, VEIN, 0, 2)
	end

	-- птичка на земле у корзинки клюёт вишню, лицом к зрителю
	do
		local f = CFrame.new(3.8, G, 7.6) * CFrame.Angles(0, rad(-25), 0)
		local BODY, BELLY, WING = C(120, 150, 210), C(255, 214, 150), C(80, 110, 180)
		part(m, BALL, V3(2.6, 2.4, 3.0), f * CFrame.new(0, 2.0, 0), BODY)
		part(m, BALL, V3(2.0, 1.8, 1.6), f * CFrame.new(0, 1.7, 0.8), BELLY)
		part(m, BALL, V3(1.9, 1.9, 1.9), f * CFrame.new(0, 3.4, 0.9), BODY)
		part(m, BALL, V3(0.7, 0.5, 1.1), f * CFrame.new(0, 3.2, 2.0) * CFrame.Angles(rad(-12), 0, 0), C(255, 176, 60))
		for k = -1, 1, 2 do
			part(m, BALL, V3(0.45, 0.45, 0.45), f * CFrame.new(k * 0.62, 3.75, 1.62), T.INK)
			part(m, BALL, V3(0.6, 1.6, 2.4), f * CFrame.new(k * 1.2, 2.2, -0.2) * CFrame.Angles(rad(-15), 0, k * rad(12)), WING)
			part(m, CYL, V3(1.2, 0.25, 0.25), f * CFrame.new(k * 0.5, 0.6, 0.2) * CFrame.Angles(0, 0, rad(90)), C(255, 176, 60))
		end
		part(m, BALL, V3(1.4, 0.4, 2.6), f * CFrame.new(0, 2.5, -2.2) * CFrame.Angles(rad(-25), 0, 0), WING)
	end

	-- у комля: опавшие лепестки, вишни, травка, корзинка с вишнями
	T.litter(m, G + 0.05, 20, 4.5, 9.5, { PK_L, PET, PK }, 0.2, 1.8)
	T.scatter(m, G, 4, 6, 8.5, function(at, _, i)
		part(m, BALL, V3(2.6, 2.4, 2.6), CFrame.new(at + V3(0, 1.0, 0)), (i % 2 == 0) and CHER or C(236, 70, 70))
		part(m, BALL, V3(0.9, 0.6, 0.8), CFrame.new(at + V3(-0.5, 1.8, 0.5)), CHER_L)
		T.rod(m, at + V3(0, 2.1, 0), at + V3(0.8, 3.4, -0.3), 0.3, STEM)
	end, 1.1)
	T.grassRing(m, G, 5, 7, 9, T.GRASS_D, T.LEAF_L, 0.7)
	do
		local bc = V3(-6.5, G, 6.5)
		local W, W_D = C(214, 164, 100), C(170, 120, 70)
		part(m, CYL, V3(3.2, 6, 6), CFrame.new(bc + V3(0, 1.5, 0)) * CFrame.Angles(0, 0, rad(90)), W)
		for k = 1, many(3, 2) do
			part(m, CYL, V3(0.5, 6.3, 6.3), CFrame.new(bc + V3(0, 0.4 + k * 0.95, 0)) * CFrame.Angles(0, 0, rad(90)), W_D)
		end
		for k = 0, many(6, 4) - 1 do
			local a = k * 1.05
			part(m, BALL, V3(2.1, 2.0, 2.1), CFrame.new(bc + V3(math.cos(a) * 1.4, 3.4, math.sin(a) * 1.4)), (k % 2 == 0) and CHER or C(236, 70, 70))
		end
		T.rope(m, { bc + V3(-2.9, 3, 0), bc + V3(-2.4, 6.2, 0), bc + V3(0, 7.6, 0), bc + V3(2.4, 6.2, 0), bc + V3(2.9, 3, 0) }, 0.55, 0.55, W_D, W)
	end
end
