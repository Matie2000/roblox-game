--!nonstrict
local T = require(script.Parent.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL = T.BALL
local V3, rad = Vector3.new, math.rad

-- LuckyClover — слот 4 луга. Третий проход (26 сентября 2026; владелец:
-- «клеверу больше деталей — первое впечатление от игры»): доля-сердечко
-- (узкое тело и две лопасти с выемкой НАРУЖУ) несёт средний жилку и светлый
-- ШЕВРОН — белую «галочку», по которой клевер узнают; трилистники двумя
-- кольцами на изогнутых черешках, в центре золотистый четырёхлистник
-- с искрами; головки цветков — шар из трубчатых цветочков (розовые сверху,
-- тёмные отцветшие снизу) с парой прицветников; ползучие стебли по земле
-- с маленькими листиками; божья коровка на четырёхлистнике, пчела у цветка.
return function(m)
	local LEAF, LEAF_D, LEAF_L = C(70, 186, 64), C(48, 148, 54), C(112, 222, 92)
	local GOLD, STEM = C(96, 214, 70), C(96, 170, 70)
	local MARK, MARK_G = C(222, 248, 206), C(250, 250, 200)
	local PINK, PINK_L, PINK_D = C(255, 140, 190), C(255, 200, 224), C(196, 90, 140)

	local G = T.mound(m, 8, T.GRASS, T.GRASS_D)
	part(m, BALL, V3(8, 3.2, 7.5), CFrame.new(0, G + 1.2, 0), LEAF_D)

	-- доля-сердечко с жилкой и шевроном
	local function heart(f, s, col, mark)
		part(m, BALL, V3(1.5 * s, 0.7, 2.6 * s), f * CFrame.new(0, 0, -1.4 * s), col)
		for k = -1, 1, 2 do
			part(m, BALL, V3(2.0 * s, 0.75, 2.0 * s), f * CFrame.new(k * 0.95 * s, 0.05, -2.9 * s), col)
			-- плечо шеврона: от вершины у основания к лопасти
			part(m, BALL, V3(0.46 * s, 0.6, 1.5 * s), f * CFrame.new(k * 0.44 * s, 0.3, -2.3 * s) * CFrame.Angles(0, -k * rad(36), 0), mark)
		end
		part(m, BALL, V3(0.2 * s, 0.55, 3.0 * s), f * CFrame.new(0, 0.2, -1.8 * s), LEAF_D)
	end
	local function clover(at, yaw, s, lobes, col, tiltDeg, mark)
		local f = CFrame.new(at) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(tiltDeg), 0, 0)
		for k = 1, lobes do
			heart(f * CFrame.Angles(0, (k / lobes) * math.pi * 2, 0) * CFrame.Angles(rad(-10), 0, 0), s,
				(k % 2 == 0) and col or col:Lerp(LEAF_L, 0.35), mark or MARK)
		end
		part(m, BALL, V3(1.1 * s, 0.9, 1.1 * s), f, LEAF_D)
		return f
	end
	-- черешок дугой от кома до листа
	local function petiole(at, d)
		local base = V3(at.X * 0.25, G + 1.5, at.Z * 0.25)
		local mid = base:Lerp(at, 0.5) + V3(at.X * 0.08, 0.8, at.Z * 0.08)
		T.taper(m, { base, mid, at }, d or 0.65, (d or 0.65) * 0.8, STEM)
	end

	-- центральный четырёхлистник — самый крупный, выше всех, с искрами
	local top = V3(0.5, G + 10.5, -0.5)
	petiole(top, 0.75)
	local cf = clover(top, 0.4, 2.6, 4, GOLD, -14, MARK_G)
	-- на лопасти доли, что смотрит к зрителю (+Z)
	T.ladybug(m, cf * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(rad(-10), 0, 0) * CFrame.new(0.95 * 2.6, 0.9, -2.9 * 2.6) * CFrame.Angles(0, rad(150), 0), 1.1)
	for i = 1, many(3, 2) do
		local a = i * 2.1 + 0.5
		local p = top + V3(math.cos(a) * 6.2, 2.4 + (i % 2) * 1.6, math.sin(a) * 6.2)
		part(m, BALL, V3(0.35, 2.2, 0.35), CFrame.new(p), MARK_G)
		part(m, BALL, V3(2.2, 0.35, 0.35), CFrame.new(p), MARK_G)
		part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(p), C(255, 240, 150))
	end

	-- трилистники: внутреннее кольцо выше, внешнее ниже и шире
	local nIn = many(5, 3)
	for i = 1, nIn do
		local a = i / nIn * math.pi * 2 + 0.2
		local at = V3(math.cos(a) * 4.6, G + 7.4 + (i % 2) * 1.2, math.sin(a) * 4.6)
		petiole(at)
		clover(at, -a - math.pi / 2, 1.6 + (i % 2) * 0.15, 3, (i % 2 == 0) and LEAF or LEAF_L, -22)
	end
	local nOut = many(8, 4)
	for i = 1, nOut do
		local a = i / nOut * math.pi * 2 + 0.6
		local at = V3(math.cos(a) * 8.2, G + 4.2 + (i % 3) * 1.0, math.sin(a) * 8.2)
		petiole(at)
		clover(at, -a - math.pi / 2, 1.35 + (i % 2) * 0.2, 3, (i % 2 == 0) and LEAF_L or LEAF, -32)
	end

	-- головки цветков: шар трубчатых цветочков и два прицветника
	local nf = many(4, 2)
	for i = 1, nf do
		local a = i / nf * math.pi * 2 + 1.1
		local at = V3(math.cos(a) * 4.8, G + 13 + (i % 2) * 1.6, math.sin(a) * 4.8)
		petiole(at, 0.55)
		T.florets(m, at, 2.1, 30, PINK_L, PINK_D, PINK)
		for k = -1, 1, 2 do
			local lf = T.look(at - V3(0, 1.6, 0), V3(math.cos(a + k * 1.2), -0.2, math.sin(a + k * 1.2)))
			T.leafy(m, lf, 2.6, 1.5, LEAF_L, nil)
		end
		if i == 1 then
			T.bee(m, at + V3(math.cos(a) * 3.0, 1.4, math.sin(a) * 3.0 + 1.2), a + math.pi)
		end
	end

	-- ползучие стебли с листиками по земле
	for i = 1, many(3, 2) do
		local a = i * 2.1 + 0.9
		local o = V3(math.cos(a), 0, math.sin(a))
		local side = V3(-o.Z, 0, o.X)
		local pts = { o * 4 + V3(0, G + 0.6, 0), o * 7 + side * 1.2 + V3(0, G + 0.9, 0), o * 9.8 - side * 0.6 + V3(0, G + 0.5, 0) }
		T.taper(m, pts, 0.55, 0.4, STEM)
		clover(pts[3] + V3(0, 1.2, 0), a, 0.8, 3, LEAF_L, -12)
		T.rod(m, pts[3], pts[3] + V3(0, 1.2, 0), 0.3, STEM)
	end

	-- камешки и травка
	T.pebbles(m, G, 4, 7.4, 9.2, { T.ROCK, T.ROCK_D }, 0.3)
	T.grassRing(m, G, 4, 6.8, 8.6, T.GRASS_D, T.LEAF_L, 1.3)
end
