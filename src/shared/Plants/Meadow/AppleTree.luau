--!nonstrict
local T = require(script.Parent.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL, CYL, BLOCK = T.BALL, T.CYL, T.BLOCK
local V3, rad = Vector3.new, math.rad

-- AppleTree — слот 1 луга, мультяшный, вариант B «Ярусы» (выбор владельца
-- 21 сентября 2026): три плоских яруса кроны один над другим. Третий проход
-- (26 сентября 2026; владелец: «больше деталей первым растениям — первое
-- впечатление»): ствол из четырёх звеньев с продольными пластинами коры,
-- корнями веером, сучками и дуплом к зрителю; суки к каждому ярусу видны
-- в просветах; у яруса тёмное подбрюшье, светлая макушка, зубчатая кромка
-- из комьев, бахрома листьев с жилкой по нижнему краю и листья по верху;
-- яблоки по кромке — ямка у черешка, блик, тень-пояс снизу, лист;
-- пара висит под ярусом. У комля — ящик из досок с яблоками, лестница
-- к нижнему ярусу, падалица (одно надкушено, из него выглядывает червячок),
-- травка и цветы.
return function(m)
	local BARK, BARK_D, BARK_L = C(146, 98, 62), C(108, 70, 44), C(178, 128, 86)
	local LEAF, LEAF_D, LEAF_L, LEAF_DD = C(84, 196, 60), C(56, 160, 52), C(124, 226, 96), C(44, 132, 50)
	local VEIN = C(170, 236, 130)
	local RED, RED_D, RED_L = C(236, 62, 58), C(170, 32, 40), C(255, 160, 140)
	local STEM = C(96, 66, 40)
	local WOOD, WOOD_D, WOOD_L = C(196, 150, 100), C(150, 108, 70), C(224, 184, 130)

	local G = T.mound(m, 10, T.GRASS, T.GRASS_D)
	local b = V3(0, G - 1, 0)

	T.barkTrunk(m, {
		b, b + V3(0.8, 8, 0.4), b + V3(-0.3, 17, -0.3), b + V3(0.4, 26, 0.2), b + V3(0, 34.5, 0),
	}, 8.2, 4.4, {
		col = BARK, colD = BARK_D, colL = BARK_L, roots = 6, rootReach = 7,
		bands = 7, plates = 10, knots = 2, hole = 0.17, moss = C(110, 190, 80),
	})

	-- яблоко: тело, ямка у черешка, жёлтый бочок, блик, черешок, лист
	local function apple(at, s, i, withLeaf)
		part(m, BALL, V3(s, s * 0.92, s), CFrame.new(at), (i % 4 == 0) and C(250, 92, 70) or RED)
		-- тень-пояс снизу: нижний эллипсоид чуть шире тела выглядывает
		-- тёмным ободом — яблоко круглое, а не плоский кружок
		part(m, BALL, V3(s * 0.97, s * 0.56, s * 0.97), CFrame.new(at - V3(0, s * 0.22, 0)), RED_D:Lerp(RED, 0.45))
		part(m, BALL, V3(s * 0.42, s * 0.2, s * 0.42), CFrame.new(at + V3(0, s * 0.42, 0)), RED_D)
		part(m, BALL, V3(s * 0.32, s * 0.24, s * 0.26), CFrame.new(at + V3(-s * 0.22, s * 0.24, s * 0.32)), RED_L)
		part(m, CYL, V3(s * 0.36, s * 0.1, s * 0.1), CFrame.new(at + V3(0.1, s * 0.55, 0)) * CFrame.Angles(0, 0, rad(78)), STEM)
		if withLeaf then
			local lf = CFrame.new(at + V3(0.15, s * 0.62, 0)) * CFrame.Angles(0, i * 1.9, 0) * CFrame.Angles(rad(22), 0, 0)
			T.leafy(m, lf, s * 0.7, s * 0.36, LEAF_L, VEIN)
		end
	end

	-- точка и нормаль на эллипсоиде (центр c, габарит sz) по направлению dir
	local function onEll(c, sz, dir)
		local a, bb, cc = sz.X / 2, sz.Y / 2, sz.Z / 2
		local t = 1 / math.sqrt((dir.X / a) ^ 2 + (dir.Y / bb) ^ 2 + (dir.Z / cc) ^ 2)
		local n = V3(dir.X / (a * a), dir.Y / (bb * bb), dir.Z / (cc * cc)).Unit
		return c + dir * t, n
	end

	local base = CFrame.new(b) * CFrame.Angles(rad(-2), 0, rad(4))
	local layers = {
		{ y = 16, w = 36, h = 13, col = LEAF_D, apples = 8, s = 5.4 },
		{ y = 26, w = 28, h = 12, col = LEAF, apples = 6, s = 5.0 },
		{ y = 35, w = 18, h = 10, col = LEAF_L, apples = 4, s = 4.6 },
	}
	local rng = Random.new(11)
	for k, L in ipairs(layers) do
		local c = (base * CFrame.new((k % 2 == 0) and 2 or -1.5, L.y, (k % 2 == 0) and -1.5 or 1)).Position
		local sz = V3(L.w, L.h, L.w * 0.94)
		local rot = CFrame.Angles(0, k * 0.7, rad((k % 2 == 0) and 3 or -3))
		-- подбрюшье, тело, светлая макушка
		part(m, BALL, V3(L.w * 0.84, L.h * 0.5, L.w * 0.8), CFrame.new(c - V3(0, L.h * 0.24, 0)) * rot, LEAF_DD)
		part(m, BALL, sz, CFrame.new(c) * rot, L.col)
		part(m, BALL, V3(L.w * 0.6, L.h * 0.55, L.w * 0.55), CFrame.new(c + V3(L.w * 0.12, L.h * 0.28, -L.w * 0.08)), (k == 3) and LEAF_L or L.col:Lerp(LEAF_L, 0.4))
		-- кромка: комья вокруг — край яруса неровный, как листва
		local nsc = many(14, 7)
		for i = 1, nsc do
			local a = i / nsc * math.pi * 2 + k
			local p = c + V3(math.cos(a) * L.w * 0.44, -L.h * 0.04, math.sin(a) * L.w * 0.44 * 0.94)
			part(m, BALL, V3(L.w * 0.18, L.h * (0.48 + (i % 3) * 0.08), L.w * 0.24), CFrame.new(p) * CFrame.Angles(0, -a, 0), (i % 2 == 0) and L.col or L.col:Lerp(LEAF_L, 0.3))
		end
		-- бахрома листьев по нижнему краю, наружу и вниз
		local nl = many(18, 7)
		for i = 1, nl do
			local a = i / nl * math.pi * 2 + k * 0.5 + 0.17
			local o = V3(math.cos(a), 0, math.sin(a) * 0.94)
			local p = c + o * L.w * 0.47 - V3(0, L.h * 0.14, 0)
			local lf = T.look(p, V3(o.X, -0.55 - (i % 3) * 0.12, o.Z)) * CFrame.Angles(0, 0, rng:NextNumber(-0.6, 0.6))
			T.leafy(m, lf, 4.6, 2.2, (i % 2 == 0) and L.col or LEAF_L, VEIN)
		end
		-- листья по верху
		for i = 1, many(12, 4) do
			local a = rng:NextNumber(0, math.pi * 2)
			local dir = T.dir(a, rng:NextNumber(0.35, 1.2))
			local p, n = onEll(c, sz, dir)
			local f = CFrame.lookAt(p, p + n) * CFrame.Angles(rad(-90), 0, 0) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
			part(m, BALL, V3(2.2, 0.5, 4.2), f, (i % 2 == 0) and LEAF_L or L.col:Lerp(LEAF_L, 0.6))
		end
		-- суки от ствола под ярус, в обе стороны
		for sd = -1, 1, 2 do
			local from = (base * CFrame.new(0, L.y - L.h * 0.6, 0)).Position
			local a = k * 1.3 + (sd > 0 and 0 or math.pi) + 0.4
			local o = V3(math.cos(a), 0, math.sin(a))
			local to = c + o * L.w * 0.3 - V3(0, L.h * 0.1, 0)
			T.branch(m, { from, from:Lerp(to, 0.5) + V3(0, 1.2, 0), to }, 2.8 - k * 0.3, 1.6, BARK, BARK_D)
		end
		-- яблоки по кромке: половину утопить в листву, другая наружу
		local n = many(L.apples, math.max(3, L.apples - 3))
		for i = 1, n do
			local a = i / n * math.pi * 2 + k * 0.9
			local r = L.w * 0.42
			apple(c + V3(math.cos(a) * r, L.h * 0.28, math.sin(a) * r * 0.94), L.s, i + k, i % 2 == 1)
		end
		-- висящие под ярусом
		if k < 3 then
			for i = 1, many(2, 1) do
				-- по бокам, не перед стволом: спереди висящее закрывало дупло
				local a = (i == 1) and (0.1 + k * 0.25) or (math.pi - 0.1 - k * 0.25)
				local root = c + V3(math.cos(a) * L.w * 0.36, -L.h * 0.26, math.sin(a) * L.w * 0.33)
				local at = root - V3(0, 3.2, 0)
				T.rod(m, root, at + V3(0, L.s * 0.4, 0), 0.4, STEM)
				apple(at, L.s * 0.92, i + k * 3, true)
			end
		end
	end

	-- ящик из досок с яблоками
	do
		local bc = CFrame.new(9.5, G, 4) * CFrame.Angles(0, rad(-20), 0)
		part(m, BLOCK, V3(6.4, 0.5, 5.0), bc * CFrame.new(0, 0.45, 0), WOOD_D)
		for sd = -1, 1, 2 do
			for j = 0, 2 do
				part(m, BLOCK, V3(7, 1.05, 0.45), bc * CFrame.new(0, 0.9 + j * 1.25, sd * 2.6), (j % 2 == 0) and WOOD or WOOD_L)
				part(m, BLOCK, V3(0.45, 1.05, 5.2), bc * CFrame.new(sd * 3.3, 0.9 + j * 1.25, 0), (j % 2 == 0) and WOOD_L or WOOD)
			end
			for sz = -1, 1, 2 do
				part(m, BLOCK, V3(0.8, 4.2, 0.8), bc * CFrame.new(sd * 3.2, 2.1, sz * 2.5), WOOD_D)
			end
		end
		for i, o in ipairs({ { -1.7, 0.9 }, { 1.5, -0.8 }, { 0, 1.1 }, { -0.6, -1.1 }, { 1.8, 1.2 } }) do
			if i <= many(5, 3) then
				apple((bc * CFrame.new(o[1], 4.2 + (i % 2) * 0.4, o[2])).Position, 2.9, i, false)
			end
		end
	end

	-- лестница, прислонённая к нижнему ярусу
	do
		local rails = {}
		for sd = -1, 1, 2 do
			local a = V3(-19.5, G - 0.3, 7 + sd * 1.7)
			local bTop = V3(-14.2, G + 10.5, 5.2 + sd * 1.7)
			T.rod(m, a, bTop, 0.75, WOOD, 0.3)
			rails[sd] = { a, bTop }
		end
		local nr = many(5, 3)
		for j = 1, nr do
			local t = j / (nr + 1)
			T.rod(m, rails[-1][1]:Lerp(rails[-1][2], t), rails[1][1]:Lerp(rails[1][2], t), 0.5, WOOD_D, 0.6)
		end
	end

	-- падалица; одно надкушено, из него выглядывает червячок
	T.scatter(m, G, 3, 6.5, 8.5, function(at, _, i)
		apple(at + V3(0, 1.4, 0), 3.0, i + 5, false)
	end, 2.2)
	do
		local at = V3(3.5, G + 1.6, 8.6)
		part(m, BALL, V3(3.4, 3.1, 3.4), CFrame.new(at), RED)
		part(m, BALL, V3(1.8, 2.2, 1.0), CFrame.new(at + V3(0.4, 0.1, 1.45)), C(250, 244, 214))
		part(m, BALL, V3(0.5, 0.6, 0.3), CFrame.new(at + V3(0.1, 0.3, 1.8)), C(110, 70, 40))
		local W = C(255, 150, 170)
		local pts = { at + V3(1.2, 0.8, 1.2), at + V3(2.0, 1.8, 1.6), at + V3(2.5, 2.6, 1.3) }
		T.taper(m, pts, 0.9, 0.8, W)
		part(m, BALL, V3(1.1, 1.1, 1.1), CFrame.new(pts[3] + V3(0.1, 0.4, 0)), W)
		for sd = -1, 1, 2 do
			part(m, BALL, V3(0.3, 0.3, 0.3), CFrame.new(pts[3] + V3(sd * 0.25, 0.6, 0.45)), T.INK)
		end
	end

	-- травка и цветы
	T.grassRing(m, G, 5, 7.5, 9.5, T.GRASS_D, T.LEAF_L, 0.9)
	T.scatter(m, G, 4, 8, 9.5, function(at, a, i)
		T.rod(m, at, at + V3(0, 2.6, 0), 0.3, T.GRASS_D)
		local face = CFrame.new(at + V3(0, 2.7, 0)) * CFrame.Angles(0, a, 0) * CFrame.Angles(rad(20), 0, 0)
		for p = 1, 5 do
			part(m, BALL, V3(0.8, 0.3, 1.2), face * CFrame.Angles(0, p * 1.257, 0) * CFrame.new(0, 0, -0.65), (i % 2 == 0) and T.WHITE or C(255, 210, 230))
		end
		part(m, BALL, V3(0.6, 0.4, 0.6), face * CFrame.new(0, 0.15, 0), C(255, 208, 60))
	end, 0.4)
end
