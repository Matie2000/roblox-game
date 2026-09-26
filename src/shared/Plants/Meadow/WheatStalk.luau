--!nonstrict
local T = require(script.Parent.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL, CYL = T.BALL, T.CYL
local V3, rad = Vector3.new, math.rad

-- WheatStalk — слот 6 луга. Третий проход (26 сентября 2026; владелец:
-- «пшенице больше деталей — первое впечатление от игры»): сноп из тринадцати
-- стеблей, перевязанный бечёвкой с бантом спереди; стебель гнётся — колос
-- кивает наружу, на стебле два узла-колечка и лист-сабля с изломом; колос
-- из колосков ёлочкой по обе стороны стержня (по два зерна на колосок —
-- спереди и сзади, к макушке мельче) и длинные ОСТИ веером — главная
-- примета пшеницы; у снопа красные маки и синие васильки, полевая мышка
-- с зёрнышком, упавший колос и рассыпанные зёрна.
return function(m)
	local STALK, STALK_D, STALK_L = C(232, 196, 86), C(196, 156, 60), C(248, 222, 128)
	local EAR, GRAIN, GRAIN_D, AWN = C(246, 210, 92), C(255, 228, 124), C(226, 180, 72), C(246, 222, 140)
	local LEAF, LEAF_L = C(150, 200, 80), C(190, 222, 100)
	local TWINE, TWINE_D = C(186, 128, 76), C(146, 96, 56)

	local G = T.mound(m, 8, T.GRASS, T.GRASS_D)

	-- колос: +Y рамы вдоль стебля; колоски ёлочкой, ости веером вверх
	local function ear(at, up, s)
		local f = T.segFrame(at, at + up)
		T.rod(m, at - up * 0.4, at + up * 8.4 * s, 0.5 * s, STALK_D)
		local levels = many(8, 4)
		for k = 1, levels do
			local w = 1 - ((k - 1) / levels) * 0.38
			local y = 0.6 * s + (k - 1) * (7.0 * s / levels)
			for q = -1, 1, 2 do
				local sf = f * CFrame.new(q * 0.72 * s * w, y + ((q > 0) and 0.45 * s or 0), 0) * CFrame.Angles(0, 0, -q * rad(26))
				part(m, BALL, V3(1.3 * s * w, 2.0 * s * w, 1.1 * s * w), sf * CFrame.new(0, 0, 0.45 * s * w), GRAIN)
				part(m, BALL, V3(1.2 * s * w, 1.9 * s * w, 1.0 * s * w), sf * CFrame.new(0, 0.1 * s, -0.45 * s * w), (k % 2 == 0) and EAR or GRAIN_D)
				local a0 = (sf * CFrame.new(0, 0.8 * s * w, 0)).Position
				local dir = (f.UpVector * 1.0 + f.RightVector * q * (0.2 + k * 0.02)).Unit
				T.rod(m, a0, a0 + dir * (4.6 + (k % 3) * 0.6) * s, 0.22, AWN)
			end
		end
		local tipAt = (f * CFrame.new(0, 7.9 * s, 0)).Position
		part(m, BALL, V3(1.0 * s, 1.8 * s, 0.9 * s), CFrame.new(tipAt) * f.Rotation, GRAIN)
		T.rod(m, tipAt, tipAt + f.UpVector * 5.2 * s, 0.22, AWN)
	end

	local n = many(13, 7)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.4
		local o = V3(math.cos(a), 0, math.sin(a))
		local r = (i % 3 == 0) and 1.0 or 2.5
		local h = 13.5 + (i % 4) * 2.2
		local p0 = V3(0, G - 0.5, 0) + o * r
		local lean = (V3(0, 1, 0) + o * 0.2).Unit
		local p1 = p0 + lean * h * 0.55
		local p2 = p1 + (lean + o * 0.3).Unit * h * 0.45
		local col = (i % 2 == 0) and STALK or STALK_D
		T.taper(m, { p0, p1, p2 }, 0.95, 0.72, col)
		-- узлы-колечки
		for _, t in ipairs({ 0.3, 0.55 }) do
			local q = (t < 0.55) and p0:Lerp(p1, t / 0.55) or p1
			part(m, BALL, V3(1.3, 0.55, 1.3), CFrame.new(q) * T.segFrame(p0, p1).Rotation, STALK_L)
		end
		-- лист-сабля от нижнего узла: вверх-наружу и надломленный вниз
		if i % 2 == 1 or many(2, 1) > 1 then
			local q = p0:Lerp(p1, 0.3 / 0.55)
			local side = V3(-o.Z, 0, o.X) * ((i % 2 == 0) and 1 or -1)
			local d1 = (o + side * 0.6 + V3(0, 1.1, 0)).Unit
			local mid = q + d1 * 4.2
			part(m, BALL, V3(1.5, 0.35, 5.2), T.look(q:Lerp(mid, 0.5), d1), (i % 2 == 0) and LEAF or LEAF_L)
			local d2 = (o + side * 0.7 - V3(0, 0.5, 0)).Unit
			part(m, BALL, V3(1.2, 0.3, 4.2), T.look(mid + d2 * 1.7, d2), LEAF_L)
		end
		ear(p2, (p2 - p1).Unit, 0.82 + (i % 3) * 0.1)
	end

	-- бечёвка с бантом спереди
	T.hoop(m, CFrame.new(0, G + 4.3, 0), 3.55, many(18, 10), 0.9, TWINE, 0.8)
	do
		local k = V3(0, G + 4.3, 3.7)
		part(m, BALL, V3(1.1, 1.1, 1.0), CFrame.new(k), TWINE_D)
		for sd = -1, 1, 2 do
			part(m, BALL, V3(2.4, 1.3, 0.55), CFrame.new(k + V3(sd * 1.3, 0.35, 0.1)) * CFrame.Angles(0, 0, sd * rad(20)), TWINE)
			T.rod(m, k, k + V3(sd * 0.9, -2.6, 0.5), 0.45, TWINE_D)
		end
	end

	-- мак: чашка из четырёх лепестков, тёмная середина, тычинки
	local function poppy(at, a)
		local top = at + V3(0, 8.5 + (a % 1) * 1.5, 0)
		T.taper(m, { at, at + V3(0.4, 4.5, 0.2), top }, 0.4, 0.35, C(110, 170, 70))
		local face = CFrame.new(top) * CFrame.Angles(0, a, 0) * CFrame.Angles(rad(16), 0, 0)
		for p = 1, 4 do
			part(m, BALL, V3(2.9, 0.5, 2.6), face * CFrame.Angles(0, p * math.pi / 2 + 0.3, 0) * CFrame.new(0, 0.9, -1.2) * CFrame.Angles(rad(38), 0, 0), (p % 2 == 0) and C(236, 40, 40) or C(250, 70, 60))
		end
		part(m, BALL, V3(1.4, 1.0, 1.4), face * CFrame.new(0, 0.6, 0), C(40, 30, 40))
		part(m, BALL, V3(0.8, 0.6, 0.8), face * CFrame.new(0, 1.2, 0), C(120, 150, 80))
		for k = 1, many(6, 3) do
			local ka = k / 6 * math.pi * 2
			part(m, BALL, V3(0.35, 0.8, 0.35), face * CFrame.new(math.cos(ka) * 0.9, 1.0, math.sin(ka) * 0.9), C(50, 40, 60))
		end
	end
	-- василёк: венчик из трубчатых цветочков, тёмная середина, чашечка
	local function cornflower(at, a)
		local top = at + V3(0, 7.5 + (a % 1) * 1.2, 0)
		T.taper(m, { at, at + V3(-0.3, 4, 0.2), top }, 0.35, 0.3, C(120, 170, 110))
		local face = CFrame.new(top) * CFrame.Angles(0, a, 0) * CFrame.Angles(rad(20), 0, 0)
		part(m, BALL, V3(1.4, 1.6, 1.4), face * CFrame.new(0, -0.5, 0), C(110, 160, 100))
		for p = 1, many(8, 5) do
			local pa = p / 8 * math.pi * 2
			part(m, BALL, V3(0.9, 0.7, 1.8), face * CFrame.Angles(0, pa, 0) * CFrame.new(0, 0.4, -1.1) * CFrame.Angles(rad(22), 0, 0), (p % 2 == 0) and C(70, 110, 240) or C(100, 140, 255))
		end
		part(m, BALL, V3(1.0, 0.8, 1.0), face * CFrame.new(0, 0.6, 0), C(70, 50, 150))
	end
	poppy(V3(6.4, G - 0.2, 3.2), 0.3)
	poppy(V3(-5.8, G - 0.2, -3.8), 2.6)
	cornflower(V3(-6.2, G - 0.2, 3.6), 1.4)
	if many(2, 1) > 1 then
		cornflower(V3(5.2, G - 0.2, -5.2), 4.1)
	end

	-- полевая мышка с зёрнышком, лицом к зрителю
	do
		local f = CFrame.new(3.4, G, 7.8) * CFrame.Angles(0, rad(-20), 0)
		local FUR, FUR_L, PINKY = C(176, 146, 126), C(236, 218, 200), C(255, 170, 180)
		part(m, BALL, V3(2.6, 2.4, 3.2), f * CFrame.new(0, 1.3, -0.3), FUR)
		part(m, BALL, V3(1.8, 1.6, 1.4), f * CFrame.new(0, 1.3, 0.6), FUR_L)
		part(m, BALL, V3(2.0, 1.9, 2.0), f * CFrame.new(0, 2.8, 0.9), FUR)
		part(m, BALL, V3(0.9, 0.8, 1.2), f * CFrame.new(0, 2.6, 1.9), FUR_L)
		part(m, BALL, V3(0.45, 0.45, 0.45), f * CFrame.new(0, 2.75, 2.5), PINKY)
		for sd = -1, 1, 2 do
			part(m, BALL, V3(1.5, 1.5, 0.4), f * CFrame.new(sd * 0.9, 3.9, 0.6) * CFrame.Angles(0, 0, sd * rad(-15)), FUR)
			part(m, BALL, V3(1.0, 1.0, 0.3), f * CFrame.new(sd * 0.9, 3.9, 0.72) * CFrame.Angles(0, 0, sd * rad(-15)), PINKY)
			part(m, BALL, V3(0.42, 0.42, 0.42), f * CFrame.new(sd * 0.5, 3.1, 1.75), T.INK)
			part(m, BALL, V3(0.6, 0.9, 0.5), f * CFrame.new(sd * 0.55, 1.9, 1.35), FUR_L)
		end
		part(m, BALL, V3(0.8, 1.2, 0.7), f * CFrame.new(0, 1.7, 1.75), GRAIN)
		T.taper(m, { (f * CFrame.new(0, 0.7, -1.8)).Position, (f * CFrame.new(1.2, 0.4, -3.2)).Position, (f * CFrame.new(2.6, 1.2, -3.6)).Position }, 0.4, 0.3, PINKY)
	end

	-- упавший колос и рассыпанные зёрна
	ear(V3(-3.2, G + 0.9, 6.8), V3(1, 0.1, 0.35).Unit, 0.7)
	T.scatter(m, G, 6, 5.5, 8.5, function(at, a, i)
		part(m, BALL, V3(0.8, 0.6, 1.2), CFrame.new(at + V3(0, 0.3, 0)) * CFrame.Angles(0, a + i, 0), (i % 2 == 0) and GRAIN or GRAIN_D)
	end, 0.8)
	T.grassRing(m, G, 4, 6.5, 8.5, T.GRASS_D, T.LEAF_L, 2.0)
end
