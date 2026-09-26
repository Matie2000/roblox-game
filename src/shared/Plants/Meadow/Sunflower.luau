--!nonstrict
local T = require(script.Parent.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL = T.BALL
local V3, rad = Vector3.new, math.rad

-- Sunflower — слот 8 луга (легендарка). Третий проход (26 сентября 2026;
-- владелец: «подсолнуху больше деталей — первое впечатление от игры»):
-- толстый стебель с изгибом и узлами, наклон головы к зрителю (+Z);
-- корзинка — семечки СПИРАЛЬЮ ФЕРМА (золотой угол), зеленоватый центр
-- из нераскрытых цветочков, тёмное поле, у края кольцо пыльцы; два ряда
-- лепестков (внешний с прожилкой), под ними зелёные прицветники звездой
-- и тарелка обёртки сзади; большие сердцевидные листья с зубчиками,
-- жилками и черешком; пчела на корзинке и пчела рядом; два маленьких
-- подсолнуха; единственная лампа луга — в корзинке.
return function(m)
	local PET, PET_D, PET_L, VEIN = C(255, 200, 40), C(240, 170, 30), C(255, 226, 90), C(255, 236, 150)
	local DISC, DISC_D, DISC_C, RING = C(96, 62, 36), C(70, 44, 28), C(160, 146, 58), C(255, 176, 60)
	local STALK, STALK_D, LEAF, LEAF_L, LVEIN = C(96, 176, 70), C(70, 140, 58), C(84, 190, 66), C(120, 222, 92), C(168, 232, 130)

	local G = T.mound(m, 9, T.GRASS, T.GRASS_D)
	local FULL = many(10, 1) >= 10 -- витрина: прожилки лепестков

	-- сердцевидный лист: пластина с зубчиками и жилками, две лопасти у основания
	local function bigLeaf(lf, s, col)
		T.leafy(m, lf * CFrame.new(0, 0, -1.2 * s), 12.2 * s, 9.4 * s, col, LVEIN, 5, 3)
		for sd = -1, 1, 2 do
			part(m, BALL, V3(4.6 * s, 0.8, 4.8 * s), lf * CFrame.new(sd * 2.8 * s, -0.05, -2.6 * s) * CFrame.Angles(0, sd * rad(25), 0), col)
		end
	end

	local function head(face, rd, s, lamp, seeds)
		-- тарелка обёртки сзади и прицветники звездой
		part(m, BALL, V3(rd * 1.02, 3.0 * s, rd * 1.02), face * CFrame.new(0, -1.3 * s, 0), STALK_D)
		local nb = many(16, 9)
		for p = 1, nb do
			local pa = (p / nb) * math.pi * 2 + 0.1
			part(m, BALL, V3(2.2 * s, 0.6, 4.4 * s), face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, -1.0 * s, -(rd * 0.5 + 0.9 * s)) * CFrame.Angles(rad(-16), 0, 0), (p % 2 == 0) and STALK or LEAF)
		end
		-- лепестки: внешний ряд с прожилкой, внутренний со сдвигом
		local no = many(22, 12)
		for p = 1, no do
			local pa = (p / no) * math.pi * 2
			local pf = face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -(rd * 0.5 + 3.6 * s)) * CFrame.Angles(rad(-6), 0, 0)
			part(m, BALL, V3(4.0 * s, 0.8, 8.6 * s), pf, (p % 2 == 0) and PET or PET_D)
			if FULL then
				part(m, BALL, V3(0.5 * s, 0.7, 6.0 * s), pf * CFrame.new(0, 0.2, 0), VEIN)
			end
		end
		local ni = many(20, 10)
		for p = 1, ni do
			local pa = (p / ni) * math.pi * 2 + math.pi / ni
			part(m, BALL, V3(3.6 * s, 0.8, 7.0 * s), face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0.35, -(rd * 0.5 + 2.6 * s)) * CFrame.Angles(rad(-12), 0, 0), PET_L)
		end
		-- корзинка: тёмное поле, кольцо пыльцы у края
		local disc = part(m, BALL, V3(rd, 2.6 * s, rd), face * CFrame.new(0, 0.5 * s, 0), DISC)
		part(m, BALL, V3(rd * 1.08, 1.0 * s, rd * 1.08), face * CFrame.new(0, -0.1 * s, 0), RING)
		-- семечки спиралью Ферма
		local N = many(seeds, math.floor(seeds * 0.35))
		local R = rd * 0.47
		local d = 2 * R * math.sqrt(1 / N) * 0.95
		for k = 1, N do
			local t = math.sqrt((k - 0.5) / N)
			local r = R * t
			local th = k * 2.39996
			local y = 0.5 * s + 1.3 * s * math.sqrt(math.max(0, 1 - (r / (rd * 0.5)) ^ 2))
			local col = (t < 0.3) and DISC_C or ((t > 0.86) and C(210, 140, 50) or ((k % 2 == 0) and DISC_D or DISC))
			part(m, BALL, V3(d, 0.55 * s, d), face * CFrame.new(math.cos(th) * r, y, math.sin(th) * r), col)
		end
		if lamp then T.glow(disc, C(255, 212, 128), 14, 0.5) end
	end

	local function flower(at, h, s, lean, lamp, leaves, seeds)
		local up = V3(lean.X * 0.12, 1, 0.16).Unit
		local top = at + up * h
		local stemTop = top - up * 4.0 * s
		local bend = at:Lerp(stemTop, 0.5) + V3(-lean.X * 0.6, 0, -0.5) * s
		T.taper(m, { at, bend, stemTop }, 4.2 * s, 3.6 * s, STALK)
		part(m, BALL, V3(4.6 * s, 4.0 * s, 4.6 * s), CFrame.new(stemTop + up * 0.6 * s), STALK_D)
		-- узлы на стебле
		for k = 1, 2 do
			local q = (k == 1) and at:Lerp(bend, 0.6) or bend:Lerp(stemTop, 0.5)
			part(m, BALL, V3(4.7 * s, 1.2 * s, 4.7 * s), CFrame.new(q), STALK_D)
		end
		-- голова наклонена к зрителю (+Z): положительный pitch кладёт нормаль к +Z
		local face = CFrame.new(top + V3(0, -0.6 * s, 2.6 * s)) * CFrame.Angles(rad(58), 0, 0)
		head(face, 12.0 * s, s, lamp, seeds)
		-- листья по стеблю на черешках
		local nl = many(leaves, math.max(2, leaves - 2))
		for k = 1, nl do
			local t = 0.18 + (k - 0.5) / nl * 0.62
			local p = (t < 0.5) and at:Lerp(bend, t * 2) or bend:Lerp(stemTop, (t - 0.5) * 2)
			local a = k / nl * math.pi * 2 + 0.35
			local o = V3(math.cos(a), 0, math.sin(a))
			local root = p + o * 1.6 * s
			T.rod(m, p, root + o * 2.4 * s + V3(0, 1.0 * s, 0), 0.8 * s, STALK_D)
			local lf = T.look(root + o * 2.4 * s + V3(0, 1.0 * s, 0), o) * CFrame.Angles(rad(-8 - (k % 2) * 12), 0, 0)
			bigLeaf(lf, s * (1.05 - t * 0.35), (k % 2 == 0) and LEAF or C(64, 168, 58))
		end
		return face
	end

	local face = flower(V3(0, G - 1, 0), 40, 1.0, V3(0.5, 0, 0), true, 6, 130)
	flower(V3(7.5, G - 1, 4), 16, 0.45, V3(-0.4, 0, 0), false, 3, 44)
	flower(V3(-7, G - 1, 2), 12, 0.38, V3(0.3, 0, 0), false, 2, 34)

	-- пчела на корзинке и пчела рядом
	T.bee(m, (face * CFrame.new(2.6, 2.6, 1.2)).Position, rad(30))
	T.bee(m, V3(-8.5, G + 18, 6), rad(-60))

	-- у подножия: травка, камешки, опавшие лепестки и семечки
	T.grassRing(m, G, 5, 7, 9, T.GRASS_D, T.LEAF_L, 0.3)
	T.pebbles(m, G, 3, 7.5, 9, { T.ROCK, T.ROCK_D }, 1.1)
	T.litter(m, G + 0.05, 6, 4.5, 7.5, { PET, PET_D }, 2.4, 3.0)
	T.scatter(m, G, 5, 3.5, 6, function(at, a, i)
		part(m, BALL, V3(0.9, 0.5, 1.5), CFrame.new(at + V3(0, 0.3, 0)) * CFrame.Angles(0, a * 2 + i, 0), (i % 2 == 0) and DISC_D or C(230, 226, 210))
	end, 0.9)
end
