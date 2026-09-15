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

local tuft = Common.tuft

-- AppleTree — первое растение игры, слот 1 луга. Классический силуэт:
-- толстый ствол с корневыми контрфорсами, четыре главных сука, восемь
-- вторичных, дотягивающихся до кожуры кроны, круглая лохматая крона
-- и яблоки СНАРУЖИ листвы. Судить в 19 студов высоты (грядка).
return function(m)
	local BARK, BARK_D, BARK_L = C(112, 82, 58), C(82, 58, 40), C(142, 108, 78)
	local FURROW = C(64, 44, 30)
	local LEAF, LEAF_D, LEAF_L = C(70, 142, 66), C(46, 108, 52), C(112, 176, 84)
	local RED, RED_D, RED_L = C(206, 54, 52), C(158, 30, 36), C(238, 108, 88)
	local UNRIPE, UNRIPE_D = C(152, 182, 78), C(112, 148, 58)
	local MOSS, LICHEN, STONE = C(96, 158, 70), C(164, 190, 152), C(146, 144, 136)
	local PET, PET_D, POLLEN = C(250, 240, 242), C(232, 198, 212), C(248, 216, 116)
	local STRAW, STRAW_D, EGG = C(184, 150, 84), C(132, 102, 54), C(198, 224, 216)
	local IRON = C(74, 72, 70)

	local RX = 10
	mound(m, RX, C(104, 152, 74), C(84, 130, 62), GRASS)
	-- видимая земля: макушка купола минус шайба (см. Common.mound). Всё,
	-- что лежит на земле, кладётся на эту отметку, а не на склон купола:
	-- склон в грядке утоплен, и мусор на нём ушёл бы под землю
	local G = RX * (0.57 - Common.PAD)

	local br = Random.new(1104)
	local r = Random.new(1130)

	----------------------------------------------------------------
	-- Ствол
	----------------------------------------------------------------
	local H = 32 -- развилка: ствол должен читаться, а не прятаться под кроной
	local D0, D1 = 12.5, 6.8
	-- ось ствола на доле высоты t: лёгкий изгиб, чтобы не читался столбом
	local function axis(t)
		return Vector3.new(math.sin(t * 1.1) * 2.6, 2 + t * (H - 2), math.sin(t * 0.7 + 0.3) * 1.6 - 0.5)
	end
	local spine = {}
	for i = 0, 8 do spine[i + 1] = axis(i / 8) end
	tube(m, spine, D0, D1, BARK, BARK_D, WOOD)
	local function dia(t) return D0 + (D1 - D0) * t end
	-- точка на коре на доле t под азимутом a; k < 0.5 — вгрызается в ствол
	local function bark(t, a, k)
		local d = dia(t) * (k or 0.47)
		return axis(t) + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
	end
	-- воротник у комля: ствол расширяется к земле, а не втыкается в неё
	part(m, BALL, Vector3.new(15.5, 6.4, 15.0), CFrame.new(axis(0.13) + Vector3.new(0, 0.8, 0)), BARK, WOOD)
	part(m, BALL, Vector3.new(17.0, 4.0, 16.4), CFrame.new(axis(0.1) + Vector3.new(0.3, 0.2, 0)), BARK_D, WOOD)

	-- гребни коры: круглые ребра (не блоки), каждый чуть винтом. Рама
	-- берёт «верх» по нормали к стволу, поэтому lookAt никогда не смотрит
	-- вдоль мировой Y и не даёт NaN
	local function ridge(t0, t1, a0, drift, wid, col)
		local segs = many(4, 2)
		for s = 0, segs - 1 do
			local ta, tb = t0 + (t1 - t0) * s / segs, t0 + (t1 - t0) * (s + 1) / segs
			local aa, ab = a0 + drift * ta, a0 + drift * tb
			local from, to = bark(ta, aa, 0.455), bark(tb, ab, 0.455)
			local am = (aa + ab) * 0.5
			local n = Vector3.new(math.cos(am), 0, math.sin(am))
			part(m, BALL, Vector3.new(wid, wid * 0.7, (to - from).Magnitude + wid * 0.6),
				CFrame.lookAt(from:Lerp(to, 0.5), to, n), col, WOOD)
		end
	end
	local ridges = many(11, 5)
	for k = 1, ridges do
		local a0 = (k / ridges) * math.pi * 2 + br:NextNumber(-0.2, 0.2)
		local t0 = br:NextNumber(0.03, 0.2)
		ridge(t0, t0 + br:NextNumber(0.5, 0.78), a0, br:NextNumber(0.6, 1.4),
			br:NextNumber(1.5, 2.2), (k % 2 == 0) and BARK_L or FURROW)
	end
	-- наплыв, дупло и лишайник на теневом боку
	part(m, BALL, Vector3.new(6.0, 4.8, 5.2), CFrame.new(bark(0.5, 0.6, 0.42)), BARK_L, WOOD)
	part(m, BALL, Vector3.new(3.2, 2.4, 2.6), CFrame.new(bark(0.52, 0.6, 0.5)), BARK_D, WOOD)
	part(m, BALL, Vector3.new(2.6, 3.6, 1.6), CFrame.new(bark(0.36, 3.9, 0.47)) * CFrame.Angles(0, -3.9, 0), FURROW, WOOD)
	part(m, BALL, Vector3.new(3.8, 4.8, 1.4), CFrame.new(bark(0.36, 3.9, 0.44)) * CFrame.Angles(0, -3.9, 0), BARK_D, WOOD)
	for k = 1, many(9, 3) do
		local t, a = br:NextNumber(0.1, 0.8), br:NextNumber(1.6, 4.2)
		local s = br:NextNumber(1.8, 3.8)
		part(m, BALL, Vector3.new(s, s * 0.5, s * 0.8),
			CFrame.new(bark(t, a, 0.49)) * CFrame.Angles(0, -a, 0),
			(k % 2 == 0) and LICHEN or MOSS, GRASS)
	end

	----------------------------------------------------------------
	-- Корни: контрфорсы трубками поверх насыпи, у каждого два отростка
	----------------------------------------------------------------
	local roots = many(6, 4)
	for k = 0, roots - 1 do
		local a = (k / roots) * math.pi * 2 + br:NextNumber(-0.2, 0.2)
		local w = br:NextNumber(0.85, 1.15)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local base = axis(0.15)
		local pts = {
			base + d * 3.0 + Vector3.new(0, 4.4, 0), -- внутри ствола
			base + d * 6.6 + Vector3.new(0, 1.7, 0),
			base + d * 9.4 + Vector3.new(0, 0.2, 0), -- лежит на земле
			base + d * (12.4 * w) - Vector3.new(0, 1.2, 0), -- уходит в грядку
		}
		tube(m, pts, 4.8 * w, 1.6, BARK_D, BARK, WOOD)
		for j = -1, 1, 2 do
			local ja = a + j * 0.45
			local jd = Vector3.new(math.cos(ja), 0, math.sin(ja))
			local from = pts[3]
			tube(m, { from, from + jd * 3.4 - Vector3.new(0, 0.4, 0), from + jd * 6.2 - Vector3.new(0, 1.3, 0) },
				1.9, 0.8, BARK, BARK_D, WOOD)
		end
	end

	----------------------------------------------------------------
	-- Земля под яблоней
	----------------------------------------------------------------
	ring(m, Vector3.new(0, G - 0.4, 0), 5.6, 12, 2.4, { MOSS, LEAF_D }, 1101, GRASS, 1.2, 0.6)
	ring(m, Vector3.new(0, G + 0.1, 0), 8.6, 14, 2.6, { LEAF, LEAF_D, C(172, 134, 64) }, 1102, GRASS, 0.3, 0.25)
	ring(m, Vector3.new(0, G - 0.6, 0), 11.6, 8, 2.4, { STONE, C(118, 116, 110) }, 1103, PEBBLE, 0.4, 0.7)
	-- пучки травы у корней
	for k = 1, many(5, 2) do
		local a = k * 1.35 + 0.4
		local dd = r:NextNumber(5.5, 8.5)
		tuft(m, Vector3.new(math.cos(a) * dd, G - 0.2, math.sin(a) * dd), Vector3.new(math.cos(a) * 0.2, 1, math.sin(a) * 0.2),
			5, 2.8, 0.55, 0.7, { LEAF, LEAF_L }, 1170 + k, GRASS)
	end
	-- падалица: пара яблок в траве
	for k = 1, many(3, 2) do
		local a = k * 2.2 + 0.9
		local dd = r:NextNumber(6.0, 9.5)
		local rad = r:NextNumber(3.0, 3.5)
		local at = Vector3.new(math.cos(a) * dd, G + rad * 0.8, math.sin(a) * dd)
		fruit(m, at, rad, rad * 0.94, rad, (k % 2 == 0) and RED or RED_D, C(132, 24, 30), RED_L, nil, nil)
		part(m, BALL, Vector3.new(1.2, 1.4, 1.2), CFrame.new(at + Vector3.new(rad * 0.7, rad * 0.5, 0)), BARK_D, WOOD)
	end
	-- ведро с собранными яблоками у ствола
	do
		local at = Vector3.new(-9.0, G, -5.5)
		part(m, CYL, Vector3.new(4.4, 4.6, 4.6), CFrame.new(at + Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), BARK_L, WOOD)
		part(m, CYL, Vector3.new(0.6, 4.9, 4.9), CFrame.new(at + Vector3.new(0, 1.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), IRON, METAL)
		part(m, CYL, Vector3.new(0.6, 4.9, 4.9), CFrame.new(at + Vector3.new(0, 3.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), IRON, METAL)
		part(m, CYL, Vector3.new(0.4, 3.9, 3.9), CFrame.new(at + Vector3.new(0, 4.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), FURROW, WOOD)
		local hp = {}
		for i = 0, 4 do
			local t = i / 4
			hp[i + 1] = at + Vector3.new(math.cos(t * math.pi) * 2.4, 4.2 + math.sin(t * math.pi) * 3.2, 0)
		end
		tube(m, hp, 0.5, 0.5, IRON, IRON, METAL)
		for i = 1, many(3, 2) do
			local a = i * 2.1
			part(m, BALL, Vector3.new(2.6, 2.4, 2.6),
				CFrame.new(at + Vector3.new(math.cos(a) * 1.0, 4.6, math.sin(a) * 1.0)), (i % 2 == 0) and RED_D or RED, FABRIC)
		end
	end

	----------------------------------------------------------------
	-- Сучья: четыре главных, от каждого два вторичных к кожуре кроны
	----------------------------------------------------------------
	local fork = spine[9]
	local limbTips, tips2, lowTwigs = {}, {}, {}
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.55
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local p1 = fork + d * 4.5 + Vector3.new(0, 5.5, 0)
		local p2 = fork + d * 10 + Vector3.new(0, 11, 0)
		local p3 = fork + d * 15.5 + Vector3.new(0, 16, 0)
		tube(m, { fork, p1, p2, p3 }, 6.2, 2.6, BARK_D, BARK, WOOD)
		limbTips[k + 1] = p3
		for j = -1, 1, 2 do
			local ja = a + j * 0.55
			local jd = Vector3.new(math.cos(ja), 0, math.sin(ja))
			local q1 = p2 + jd * 6 + Vector3.new(0, 4 + j * 1.5, 0)
			local q2 = p2 + jd * 12.5 + Vector3.new(0, 6.5 + j * 3, 0)
			tube(m, { p2, q1, q2 }, 2.8, 1.3, BARK, BARK_L, WOOD)
			tips2[#tips2 + 1] = { at = q2, a = ja }
		end
		-- нижняя веточка из-под сука, под кроной: на ней доцветают цветы
		local la = a + 0.3
		local ld = Vector3.new(math.cos(la), 0, math.sin(la))
		local lt = p1 + ld * 9.5 + Vector3.new(0, -2.6, 0)
		tube(m, { p1, p1 + ld * 5 + Vector3.new(0, -0.8, 0), lt }, 1.8, 0.9, BARK, BARK_L, WOOD)
		lowTwigs[#lowTwigs + 1] = { at = lt, a = la }
	end

	-- гнездо в развилке
	do
		local at = fork + Vector3.new(0, 3.4, 0)
		part(m, BALL, Vector3.new(6.6, 3.0, 6.2), CFrame.new(at), STRAW_D, FABRIC)
		part(m, BALL, Vector3.new(4.4, 1.4, 4.0), CFrame.new(at + Vector3.new(0, 1.2, 0)), FURROW, FABRIC)
		ring(m, at + Vector3.new(0, 1.0, 0), 2.9, 14, 1.5, { STRAW, BARK_L, STRAW_D }, 1180, WOOD, 0.5, 0.45)
		for i = 1, many(3, 3) do
			local a = i * 2.1 + 0.5
			part(m, BALL, Vector3.new(1.4, 1.8, 1.4),
				CFrame.new(at + Vector3.new(math.cos(a) * 0.9, 1.9, math.sin(a) * 0.8)) * CFrame.Angles(math.rad(20), a, 0), EGG, FABRIC)
		end
	end

	----------------------------------------------------------------
	-- Крона: главная масса, четыре бугра на концах сучьев, макушка,
	-- заполнители. Каждая масса запоминается, чтобы яблоки повисли
	-- СНАРУЖИ кожуры: внутри листвы плод просто исчезает
	----------------------------------------------------------------
	local masses = {}
	local function canopy(at, rx, ry, tones, blobs, leaves, seed)
		-- дольки крон вылезают за эллипсоид на четверть радиуса, лист ещё
		-- на половину длины; кожура для яблок считается с этим запасом
		masses[#masses + 1] = { at = at, rx = rx * 1.14, ry = ry * 1.08 }
		foliage(m, at, rx, ry, tones, blobs, leaves, 8.4, 5.4, seed)
	end
	-- расстояние от оси до кожуры кроны в направлении a на высоте y
	local function skin(a, y)
		local dx, dz = math.cos(a), math.sin(a)
		local best = 0
		for _, ms in ipairs(masses) do
			local h = (y - ms.at.Y) / ms.ry
			if h * h < 1 then
				local rr = ms.rx * math.sqrt(1 - h * h)
				local b = dx * ms.at.X + dz * ms.at.Z
				local disc = b * b - (ms.at.X * ms.at.X + ms.at.Z * ms.at.Z - rr * rr)
				if disc > 0 then
					local t = b + math.sqrt(disc)
					if t > best then best = t end
				end
			end
		end
		return best
	end

	canopy(Vector3.new(0, 50, 0), 22, 14, { LEAF, LEAF_L, LEAF_D }, 9, 46, 1110)
	for i, tip in ipairs(limbTips) do
		canopy(tip + Vector3.new(0, 2 + (i % 2) * 4, 0), 12, 9, { LEAF, LEAF_D, LEAF_L }, 4, 18, 1120 + i)
	end
	canopy(Vector3.new(1, 60, -1), 13, 8.5, { LEAF_L, LEAF, LEAF_D }, 3, 22, 1131)
	for i = 1, many(4, 2) do
		local a = i * 1.6 + 0.8
		canopy(Vector3.new(math.cos(a) * 14, 41 + (i % 2) * 14, math.sin(a) * 14),
			8, 6.4, { LEAF_D, LEAF, LEAF_L }, 2, 8, 1140 + i)
	end

	-- веточки с концов вторичных сучьев: торчат за кожуру с пучком листьев,
	-- так крона получает рваный край, а не шар
	for i, tp in ipairs(tips2) do
		local d = Vector3.new(math.cos(tp.a), 0, math.sin(tp.a))
		local to = tp.at + d * 6.5 + Vector3.new(0, -1.4, 0)
		tube(m, { tp.at, to }, 1.4, 0.8, BARK_D, BARK_L, WOOD)
		for l = 1, many(2, 1) do
			local la = tp.a + (l * 2 - 3) * 0.75
			local at = to + Vector3.new(math.cos(la) * 3.2, 0.3, math.sin(la) * 3.2)
			leafy(m, CFrame.lookAt(at, at + Vector3.new(math.cos(la) * 5, -1.5, math.sin(la) * 5)),
				7.6, 4.2, (l % 2 == 0) and LEAF or LEAF_L, LEAF_D, LEAF_D, 2)
		end
		-- на каждой третьей веточке — цветок, обращённый наружу
		if i % 3 == 1 then
			local at = to + d * 2.0 + Vector3.new(0, 1.2, 0)
			tube(m, { to, at }, 0.9, 0.7, LEAF_D, LEAF_D, GRASS)
			blossom(m, at, tp.a, 0.9, PET, PET_D, PET_D, POLLEN, at + Vector3.new(2.2, 1.0, 1.0))
		end
	end
	-- нижние веточки под кроной: цветок, бутон и лист
	for i, tw in ipairs(lowTwigs) do
		local d = Vector3.new(math.cos(tw.a), 0, math.sin(tw.a))
		local at = tw.at + d * 1.6 + Vector3.new(0, 0.6, 0)
		blossom(m, at, tw.a, 1.0, PET, PET_D, PET_D, POLLEN, tw.at + Vector3.new(-1.8, 1.8, 1.4))
		local la = tw.a + ((i % 2 == 0) and 0.9 or -0.9)
		local lf = tw.at + Vector3.new(math.cos(la) * 2.6, -0.4, math.sin(la) * 2.6)
		leafy(m, CFrame.lookAt(lf, lf + Vector3.new(math.cos(la) * 5, -1.8, math.sin(la) * 5)),
			7.0, 4.0, LEAF, LEAF_D, LEAF_D, 2)
	end

	----------------------------------------------------------------
	-- Яблоки: по кожуре кроны, каждое с черенком, тенью, бликом и листом
	----------------------------------------------------------------
	local apples = many(18, 8)
	for k = 0, apples - 1 do
		local a = (k / apples) * math.pi * 2 + r:NextNumber(-0.16, 0.16)
		local y = 40 + (k % 4) * 6 + r:NextNumber(-2.5, 2.5)
		local s = skin(a, y)
		-- у самого низа кроны кожура сходится к оси, и яблоко повисло бы
		-- под стволом; такие пропускаем — плод сидит на плече кроны
		if s > 15 then
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local rad = r:NextNumber(3.0, 3.6)
			local at = d * (s + rad * 0.85) + Vector3.new(0, y, 0)
			local hangFrom = d * (s - 2.5) + Vector3.new(0, y + rad + 3.0, 0)
			fruit(m, at, rad, rad * 0.94, rad, RED, RED_D, RED_L, BARK_D, hangFrom)
			-- сухая чашечка снизу и румяная полоса на боку к солнцу
			part(m, BALL, Vector3.new(1.5, 1.1, 1.5), CFrame.new(at + Vector3.new(0, -rad * 0.92, 0)), C(120, 88, 58), FABRIC)
			part(m, BALL, Vector3.new(rad * 0.8, rad * 0.7, rad * 0.4),
				CFrame.new(at + d * (rad * 0.62) + Vector3.new(0, rad * 0.15, 0)) * CFrame.Angles(0, -a, 0), RED_L, FABRIC)
			-- лист у черенка, отогнутый наружу
			local lf = at + Vector3.new(0, rad * 0.9, 0) + d * 0.6
			part(m, BALL, Vector3.new(4.2, 1.0, 6.2),
				CFrame.lookAt(lf, lf + d * 5 + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, 0, math.rad(18)), LEAF_D, GRASS)
		end
	end
	-- зелёная завязь выше по кроне: дерево несёт плоды всех возрастов
	for k = 1, many(6, 3) do
		local a = k * 1.05 + 0.3
		local y = 52 + r:NextNumber(-2, 6)
		local s = skin(a, y)
		if s > 0 then
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local at = d * (s + 1.8) + Vector3.new(0, y, 0)
			fruit(m, at, 1.8, 1.8, 1.8, UNRIPE, UNRIPE_D, nil, LEAF_D, d * (s - 2) + Vector3.new(0, y + 3.6, 0))
		end
	end
	-- пара цветков прямо на кожуре, ниже яблок — низ кроны цветёт позже
	for k = 1, many(3, 1) do
		local a = k * 2.05 + 1.4
		local y = 38 + r:NextNumber(-1, 3)
		local s = skin(a, y)
		if s > 12 then
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local at = d * (s + 2.4) + Vector3.new(0, y, 0)
			tube(m, { d * (s - 1.5) + Vector3.new(0, y + 2.6, 0), at }, 1.0, 0.8, LEAF_D, LEAF_D, GRASS)
			blossom(m, at, a, 0.95, PET, PET_D, PET_D, POLLEN, at + Vector3.new(2.4, 1.4, 1.2))
		end
	end

	-- мошкара над кроной
	speck(m, Vector3.new(0, 50, 0), 26, 11, 18, 0.8, { POLLEN, PET, LEAF_L }, 1160)
end
