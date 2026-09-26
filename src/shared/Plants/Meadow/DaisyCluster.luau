--!nonstrict
local T = require(script.Parent.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL = T.BALL
local V3, rad = Vector3.new, math.rad

-- DaisyCluster — слот 7 луга. Третий проход (26 сентября 2026; владелец:
-- «ромашкам больше деталей — первое впечатление от игры»): семь ромашек
-- на изогнутых стеблях, головки лицом к зрителю и врозь; у головки ДВА
-- ряда лепестков (внешний длинный, внутренний короче, со сдвигом
-- и розоватым отливом), зелёная обёртка сзади, жёлтая сердцевина-купол
-- с тёмным центром и кольцами бугорков-цветочков; бутоны — закрытый,
-- с белыми кончиками, и полураскрытый; прикорневая розетка лопатчатых
-- листьев с зубчиками и жилкой; божья коровка на центральной ромашке,
-- бабочка на соседней, травка и камешки.
return function(m)
	local PET, PET_D, PET_P = C(255, 252, 250), C(238, 232, 236), C(255, 232, 242)
	local CORE, CORE_D, CORE_L = C(255, 200, 50), C(236, 150, 40), C(255, 232, 110)
	local STEM, LEAF, LEAF_L, VEIN = C(88, 170, 70), C(80, 190, 66), C(120, 224, 96), C(170, 236, 140)
	local CUP = C(96, 176, 76)

	local G = T.mound(m, 8, T.GRASS, T.GRASS_D)
	part(m, BALL, V3(7, 3, 6.5), CFrame.new(0, G + 1.2, 0), LEAF)

	-- прикорневая розетка: лопатчатые листья с зубчиками
	local nl = many(9, 5)
	for i = 1, nl do
		local a = i / nl * math.pi * 2 + 0.4
		local o = V3(math.cos(a), 0, math.sin(a))
		local lf = T.look(o * 2.4 + V3(0, G + 1.3, 0), o) * CFrame.Angles(rad(8 + (i % 3) * 7), 0, 0)
		T.leafy(m, lf, 6.6 + (i % 2) * 0.8, 2.8, (i % 2 == 0) and LEAF or LEAF_L, VEIN, 3)
	end

	local function daisy(base, top, yaw, pitch, s)
		local o = V3(top.X - base.X, 0, top.Z - base.Z)
		local mid = base:Lerp(top, 0.55) + ((o.Magnitude > 0.01) and o.Unit * -0.4 or V3()) + V3(0, 0.3, 0)
		T.taper(m, { base, mid, top - V3(0, 0.6 * s, 0) }, 0.8 * s, 0.7 * s, STEM)
		local face = CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(pitch, 0, 0)
		-- обёртка сзади
		part(m, BALL, V3(4.4 * s, 1.5 * s, 4.4 * s), face * CFrame.new(0, -0.75 * s, 0), CUP)
		-- внешний ряд — длинные лепестки
		local no = many(16, 10)
		for p = 1, no do
			local pa = (p / no) * math.pi * 2
			part(m, BALL, V3(1.8 * s, 0.55, 4.2 * s), face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -3.3 * s) * CFrame.Angles(rad(-8), 0, 0), (p % 2 == 0) and PET or PET_D)
		end
		-- внутренний ряд — короче, со сдвигом, розоватый отлив
		local ni = many(12, 7)
		for p = 1, ni do
			local pa = (p / ni) * math.pi * 2 + math.pi / ni
			part(m, BALL, V3(1.6 * s, 0.5, 3.0 * s), face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0.25 * s, -2.6 * s) * CFrame.Angles(rad(-4), 0, 0), PET_P)
		end
		-- сердцевина: купол, тёмный центр, кольца бугорков
		part(m, BALL, V3(3.4 * s, 1.9 * s, 3.4 * s), face * CFrame.new(0, 0.45 * s, 0), CORE)
		part(m, BALL, V3(1.5 * s, 0.9 * s, 1.5 * s), face * CFrame.new(0, 1.15 * s, 0), CORE_D)
		for _, ring in ipairs({ { 1.25, 0.95, 12, 5 }, { 0.72, 1.22, 7, 3 } }) do
			local nr = many(ring[3], ring[4])
			for k = 1, nr do
				local ka = k / nr * math.pi * 2 + ring[1]
				part(m, BALL, V3(0.5 * s, 0.4 * s, 0.5 * s), face * CFrame.new(math.cos(ka) * ring[1] * s, ring[2] * s, math.sin(ka) * ring[1] * s), CORE_L)
			end
		end
		return face
	end

	local heads = {}
	local n = many(7, 5)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.5
		local r = (i == 1) and 0 or 3.4 + (i % 2) * 1.6
		local h = (i == 1) and 15 or 9.5 + (i % 3) * 2.2
		local base = V3(math.cos(a) * r * 0.4, G + 1, math.sin(a) * r * 0.4)
		local top = V3(math.cos(a) * r, G + h, math.sin(a) * r)
		local yaw = (i == 1) and rad(90) or a -- центральная — лицом к +Z (зритель и камера миниатюры)
		heads[i] = daisy(base, top, yaw, rad(58), 1.0 + ((i == 1) and 0.35 or (i % 2) * 0.12))
		-- листик на стебле у высоких
		if i <= 3 then
			local q = base:Lerp(top, 0.45)
			local lf = T.look(q, V3(math.cos(a + 0.8), 0.45, math.sin(a + 0.8)))
			T.leafy(m, lf, 3.4, 1.4, LEAF_L, VEIN)
		end
	end

	-- бутоны: закрытый (белые кончики из зелёной чашечки) и полураскрытый
	local nb = many(3, 2)
	for i = 1, nb do
		local a = i * 2.1 + 1.3
		local top = V3(math.cos(a) * 5.6, G + 7.5 + i * 0.8, math.sin(a) * 5.6)
		T.taper(m, { V3(math.cos(a) * 1.5, G + 1, math.sin(a) * 1.5), V3(math.cos(a) * 3.8, G + 4.5, math.sin(a) * 3.8), top }, 0.55, 0.5, STEM)
		part(m, BALL, V3(2.2, 2.4, 2.2), CFrame.new(top + V3(0, 0.6, 0)), CUP)
		if i == 2 then
			local face = CFrame.new(top + V3(0, 1.3, 0)) * CFrame.Angles(0, a, 0)
			for p = 1, many(8, 5) do
				part(m, BALL, V3(0.9, 0.4, 2.2), face * CFrame.Angles(0, p * 0.785, 0) * CFrame.new(0, 0.4, -0.9) * CFrame.Angles(rad(52), 0, 0), PET)
			end
			part(m, BALL, V3(1.3, 0.8, 1.3), face * CFrame.new(0, 0.6, 0), CORE)
		else
			part(m, BALL, V3(1.5, 1.6, 1.5), CFrame.new(top + V3(0, 1.9, 0)), PET)
			for k = 1, 4 do
				local ka = k * 1.571 + 0.4
				part(m, BALL, V3(0.7, 1.6, 0.5), CFrame.new(top + V3(math.cos(ka) * 0.9, 1.0, math.sin(ka) * 0.9)) * CFrame.Angles(0, -ka, rad(-10)), CUP:Lerp(LEAF_L, 0.4))
			end
		end
	end

	-- божья коровка на лепестке центральной ромашки, бабочка на соседней
	T.ladybug(m, heads[1] * CFrame.new(0, 0.55, -3.9) * CFrame.Angles(0, rad(20), 0), 1.0)
	if heads[2] then
		local f = heads[2] * CFrame.new(0.4, 2.3, 0.2)
		T.butterfly(m, f.Position, rad(-30), C(255, 170, 60), C(255, 120, 150))
	end

	T.grassRing(m, G, 5, 6.4, 8.4, T.GRASS_D, T.LEAF_L, 0.6)
	T.pebbles(m, G, 3, 7, 8.6, { T.ROCK, T.ROCK_D }, 1.9)
end
