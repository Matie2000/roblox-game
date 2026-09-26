--!nonstrict
-- Biome 2: tropics (владелец читает её как ПУСТЫНЮ-оазис). Мультяшный набор
-- «золотой середины» (22 сентября 2026): язык карты через Toon — крупные
-- массы, плоский цвет, SmoothPlastic, но детали остаются: листья по коже
-- крон, кольца коры, крап на плодах, мелочь у подножия, жучки.
-- 180–320 деталей на растение, 30–80 на семечко.
local T = require(script.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL, CYL = T.BALL, T.CYL
local V3, rad = Vector3.new, math.rad

local Tropics = { seeds = {}, plants = {} }
Tropics.name = "Tropics"

Tropics.order = {
	{ slot = 1, seed = "CoconutSeed",     plant = "CoconutPalm" },
	-- mango and banana swapped by the owner: the mango is the rarer of
	-- the two, the banana the everyday one
	{ slot = 2, seed = "MangoSeed",       plant = "MangoTree" },
	{ slot = 3, seed = "PineappleCrown",  plant = "Pineapple" },
	{ slot = 4, seed = "BananaSeed",      plant = "BananaTree" },
	{ slot = 5, seed = "PapayaSeed",      plant = "PapayaTree" },
	{ slot = 6, seed = "HibiscusSeed",    plant = "HibiscusBush" },
	{ slot = 7, seed = "CocoaBean",       plant = "CocoaTree" },
	{ slot = 8, seed = "DragonfruitSeed", plant = "DragonfruitCactus" },
}

local SAND, SAND_D = C(238, 214, 150), C(222, 194, 128)
local BARK, BARK_D = C(160, 112, 70), C(124, 84, 52)
local LEAF, LEAF_D, LEAF_L = C(76, 190, 70), C(52, 156, 58), C(118, 224, 96)
local PEB = { C(226, 150, 92), C(206, 130, 76), T.ROCK }

-- пальмовый лист: хребет дугой, перья парами по обе стороны
local function frond(m, top, a, len, col, colL, droop)
	local d = V3(math.cos(a), 0, math.sin(a))
	local pts = { top, top + d * len * 0.32 + V3(0, len * 0.16, 0), top + d * len * 0.66 + V3(0, len * 0.04, 0), top + d * len - V3(0, len * (droop or 0.3), 0) }
	for i = 1, 3 do
		local p, q = pts[i], pts[i + 1]
		T.cyl(m, p, q, 1.0, colL, 0.3)
		local dirv = (q - p).Unit
		local side = V3(-dirv.Z, 0, dirv.X)
		local nn = many(4, 2)
		for k = 1, nn do
			local at = p:Lerp(q, (k - 0.5) / nn)
			local w = (3.4 - i * 0.7) * len / 20
			for s = -1, 1, 2 do
				part(m, BALL, V3(w * 2.6, 0.6, w * 0.9), CFrame.lookAt(at + side * s * w * 1.3, at + side * s * 4 + V3(0, -0.8, 0)) * CFrame.Angles(0, rad(90), 0), ((k + i) % 2 == 0) and col or colL)
			end
		end
	end
	part(m, BALL, V3(1.4, 0.6, 3.2), CFrame.lookAt(pts[4], pts[4] + (pts[4] - pts[3])), colL)
end

----------------------------------------------------------------
-- СЕМЕЧКИ — 15–18 в высоту, каждое своё
----------------------------------------------------------------
function Tropics.seeds.CoconutSeed(m)
	local NUT, NUT_D, NUT_L, EYE = C(140, 96, 58), C(104, 68, 40), C(184, 140, 92), C(60, 38, 24)
	T.seedPad(m, SAND, SAND_D, 12)
	local cf = CFrame.new(0, 8.4, 0) * CFrame.Angles(rad(8), rad(20), rad(-6))
	T.kernel(m, cf, 13, 15, 12.5, NUT, NUT_L, NUT_D)
	-- волокна: полоски и клочки по кожуре
	for i = 1, many(8, 4) do
		local a = i * 0.8
		part(m, BALL, V3(1.4, 9, 1.0), cf * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0.5, -6.3) * CFrame.Angles(0, 0, rad(12)), (i % 2 == 0) and NUT_D or NUT_L)
	end
	T.speckle(m, cf, 13, 15, 12.5, 14, 1.4, { NUT_D, NUT_L }, 21)
	for i = 0, 2 do
		local a = i * 2.1 + 0.4
		part(m, BALL, V3(2.2, 1.2, 2.2), cf * CFrame.new(math.cos(a) * 2.2, 7.1, math.sin(a) * 2.2), EYE)
	end
	part(m, BALL, V3(3.6, 2.2, 3.4), cf * CFrame.new(0, 7.6, 0), NUT_D)
	part(m, BALL, V3(3.0, 1.2, 2.6), CFrame.new(6.2, 1.2, -2), C(250, 236, 206))
	part(m, BALL, V3(2.2, 1.0, 2.0), CFrame.new(-5.6, 1.1, 3), C(255, 170, 130))
end

function Tropics.seeds.MangoSeed(m)
	local PIT, PIT_D, PIT_L, HAIR = C(232, 210, 160), C(196, 170, 118), C(248, 236, 200), C(214, 190, 140)
	T.seedPad(m, SAND, SAND_D, 12)
	local cf = CFrame.new(0, 8.2, 0) * CFrame.Angles(0, rad(-16), rad(-10))
	T.kernel(m, cf, 14, 15, 5.6, PIT, PIT_L, PIT_D)
	for i = 1, many(14, 7) do
		local a = i / 14 * math.pi * 2
		part(m, BALL, V3(2.4, 3.0, 1.2), cf * CFrame.new(math.cos(a) * 6.9, math.sin(a) * 7.4, 0) * CFrame.Angles(0, 0, a), (i % 2 == 0) and HAIR or PIT_D)
	end
	for i = 1, many(6, 3) do
		part(m, BALL, V3(0.8, 6 - (i % 2), 0.6), cf * CFrame.new(-3.5 + i * 1.2, 0, 2.9) * CFrame.Angles(0, 0, rad(-8 + i * 3)), PIT_D)
	end
	part(m, BALL, V3(6, 7, 2.4), cf * CFrame.new(4.2, -2.6, 2.6), C(255, 160, 60))
	part(m, BALL, V3(3, 3.6, 1.6), cf * CFrame.new(5.4, -1.2, 3.6), C(255, 200, 90))
	part(m, BALL, V3(2.4, 2.4, 1.4), cf * CFrame.new(-4.6, -3, 3.0), C(255, 160, 60))
end

function Tropics.seeds.PineappleCrown(m)
	local BODY, BODY_D = C(236, 170, 60), C(196, 130, 40)
	T.seedPad(m, SAND, SAND_D, 12)
	part(m, CYL, V3(3.6, 10, 10), CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, rad(90)), BODY)
	part(m, CYL, V3(1.0, 8.6, 8.6), CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, rad(90)), C(255, 224, 120))
	for i = 1, many(10, 5) do
		local a = i / 10 * math.pi * 2 + 0.3
		part(m, BALL, V3(1.8, 1.4, 1.8), CFrame.new(math.cos(a) * 4.2, 2.6, math.sin(a) * 4.2), BODY_D)
		part(m, BALL, V3(0.8, 0.6, 0.8), CFrame.new(math.cos(a) * 4.2, 3.4, math.sin(a) * 4.2), C(255, 210, 100))
	end
	local nl = many(12, 7)
	for i = 1, nl do
		local a = i / nl * math.pi * 2
		local tilt = rad(16 + (i % 3) * 14)
		local len = 12.5 - (i % 3) * 2.5
		local lf = CFrame.new(0, 4.6, 0) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, tilt)
		part(m, BALL, V3(2.6, len, 0.8), lf * CFrame.new(1.2, len / 2, 0), (i % 2 == 0) and LEAF or LEAF_D)
		part(m, BALL, V3(0.6, len * 0.8, 0.9), lf * CFrame.new(1.2, len / 2, 0), LEAF_L)
	end
	part(m, BALL, V3(2.2, 9, 0.8), CFrame.new(0, 8.8, 0) * CFrame.Angles(0, 0, rad(4)), LEAF_L)
end

function Tropics.seeds.BananaSeed(m)
	local SEED, SEED_L = C(52, 40, 46), C(96, 84, 92)
	T.seedPad(m, SAND, SAND_D, 12)
	local cf = CFrame.new(0, 6.0, 0) * CFrame.Angles(rad(6), 0, rad(-8))
	T.kernel(m, cf, 11, 11, 11, SEED, SEED_L, nil)
	T.speckle(m, cf, 11, 11, 11, 10, 1.1, { SEED_L, C(74, 64, 72) }, 44)
	part(m, BALL, V3(4.4, 2.2, 3.4), cf * CFrame.new(0, 4.9, 1.6) * CFrame.Angles(rad(30), 0, 0), C(120, 100, 110))
	local p0 = (cf * CFrame.new(0, 5.2, 0)).Position
	local p1 = p0 + V3(1.2, 4.6, 0.8)
	T.cyl(m, p0, p1, 1.6, C(150, 210, 90), 0.4)
	part(m, BALL, V3(3.0, 7.0, 2.2), CFrame.new(p1 + V3(0.6, 3.0, 0.4)) * CFrame.Angles(rad(8), 0, rad(-14)), LEAF_L)
	part(m, BALL, V3(0.7, 6.4, 0.9), CFrame.new(p1 + V3(0.6, 3.0, 0.9)) * CFrame.Angles(rad(8), 0, rad(-14)), LEAF)
	part(m, BALL, V3(1.6, 5.4, 1.2), CFrame.new(p1 + V3(-0.6, 2.6, 0.9)) * CFrame.Angles(rad(-6), 0, rad(18)), LEAF)
	-- бананчик-малыш у подножия
	part(m, BALL, V3(1.4, 4.6, 1.4), CFrame.new(5.4, 2.2, 2) * CFrame.Angles(0, 0, rad(-50)), C(255, 214, 70))
end

function Tropics.seeds.PapayaSeed(m)
	local SEED, SEED_L, JELLY = C(40, 34, 40), C(88, 80, 92), C(170, 226, 190)
	T.seedPad(m, SAND, SAND_D, 12)
	part(m, BALL, V3(14, 3.2, 12), CFrame.new(0, 1.6, 0), C(255, 150, 70))
	part(m, BALL, V3(9, 1.6, 7.6), CFrame.new(0.4, 3.2, 0.2), C(255, 190, 110))
	for i = 1, many(8, 4) do
		local a = i * 0.8
		part(m, BALL, V3(1.4, 1.0, 1.4), CFrame.new(math.cos(a) * 3.8, 3.6, math.sin(a) * 3.2), SEED)
	end
	local cf = CFrame.new(0, 9.6, 0) * CFrame.Angles(rad(5), rad(30), rad(-4))
	local j = part(m, BALL, V3(13, 14, 13), cf, JELLY)
	j.Transparency = 0.45
	T.kernel(m, cf, 9, 10, 9, SEED, SEED_L, nil)
	T.speckle(m, cf, 9, 10, 9, 10, 1.4, { SEED_L, C(70, 62, 74) }, 5)
end

function Tropics.seeds.HibiscusSeed(m)
	local SEED, SEED_D, SEED_L, POD = C(110, 72, 44), C(80, 50, 30), C(160, 116, 78), C(150, 120, 80)
	T.seedPad(m, SAND, SAND_D, 12)
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		local lf = CFrame.new(math.cos(a) * 4, 2.0, math.sin(a) * 4) * CFrame.Angles(0, -a + rad(90), 0) * CFrame.Angles(rad(-28), 0, 0)
		part(m, BALL, V3(4.4, 1.6, 9), lf, (i % 2 == 0) and POD or C(130, 100, 64))
		part(m, BALL, V3(0.7, 1.2, 8), lf * CFrame.new(0, 0.5, 0), C(180, 150, 100))
	end
	local cf = CFrame.new(0, 8.6, 0) * CFrame.Angles(rad(10), rad(24), rad(20))
	T.kernel(m, cf, 11, 10, 8, SEED, SEED_L, SEED_D)
	part(m, BALL, V3(7.4, 4.2, 6.6), cf * CFrame.new(0, 4.2, 0), SEED_D)
	part(m, BALL, V3(3, 2, 2.4), cf * CFrame.new(0, 5.6, 0.6), C(214, 190, 140))
	for i = 1, many(12, 6) do
		local a = i * 0.55
		part(m, BALL, V3(1.0, 2.4, 1.0), cf * CFrame.Angles(0, -a, 0) * CFrame.new(0, -1.5 + (i % 4), -4.6) * CFrame.Angles(rad(-40), 0, 0), SEED_L)
	end
	for i = 1, 3 do
		part(m, BALL, V3(2.2, 1.6, 1.8), CFrame.new(math.cos(i * 2.1) * 5.6, 1.4, math.sin(i * 2.1) * 5.6), SEED)
	end
end

function Tropics.seeds.CocoaBean(m)
	local POD, POD_D, POD_L, PULP, BEAN = C(236, 150, 50), C(196, 110, 36), C(255, 196, 90), C(250, 240, 214), C(118, 74, 46)
	T.seedPad(m, SAND, SAND_D, 12)
	local lie = CFrame.new(-3.4, 3.2, 0) * CFrame.Angles(0, rad(20), rad(90))
	part(m, BALL, V3(7, 16, 7), lie, POD)
	for i = 1, 5 do
		part(m, BALL, V3(1.2, 15, 1.2), lie * CFrame.Angles(0, i * 1.26, 0) * CFrame.new(0, 0, 3.4), POD_D)
	end
	part(m, BALL, V3(3, 2.6, 3), lie * CFrame.new(0, 8, 0), POD_D)
	local up = CFrame.new(4.2, 8.4, 0.6) * CFrame.Angles(rad(-8), rad(-30), rad(-12))
	part(m, BALL, V3(8, 16, 4), up, POD_L)
	for i = 1, 4 do
		part(m, BALL, V3(1.0, 14, 1.0), up * CFrame.Angles(0, i * 1.0 + 1.6, 0) * CFrame.new(0, 0, 3.6), POD)
	end
	part(m, BALL, V3(6, 13, 2.4), up * CFrame.new(0, 0, -1.4), PULP)
	for i = 1, many(8, 5) do
		local y = -5.6 + i * 1.6
		part(m, BALL, V3(2.6, 2.0, 1.6), up * CFrame.new((i % 2 == 0) and 1.3 or -1.3, y, -2.2), BEAN)
		part(m, BALL, V3(0.8, 0.5, 0.6), up * CFrame.new((i % 2 == 0) and 0.9 or -1.7, y + 0.5, -2.9), C(160, 110, 76))
	end
	part(m, BALL, V3(3.2, 2.0, 2.4), CFrame.new(-0.6, 1.4, 5.2), BEAN)
	part(m, BALL, V3(3.0, 1.8, 2.2), CFrame.new(2.4, 1.3, -5.0) * CFrame.Angles(0, 0.7, 0), BEAN)
end

function Tropics.seeds.DragonfruitSeed(m)
	local SKIN, SCALE, FLESH, DOT = C(236, 60, 130), C(140, 220, 120), C(250, 246, 240), C(30, 26, 30)
	T.seedPad(m, SAND, SAND_D, 12)
	local cf = CFrame.new(0, 7.0, 0) * CFrame.Angles(rad(-18), 0, rad(6))
	part(m, BALL, V3(13, 12, 9), cf * CFrame.new(0, 0, -2.4), SKIN)
	part(m, CYL, V3(1.2, 11.4, 10.6), cf * CFrame.new(0, 0, 2.2) * CFrame.Angles(0, rad(90), 0), FLESH)
	part(m, CYL, V3(0.6, 12.2, 11.4), cf * CFrame.new(0, 0, 1.9) * CFrame.Angles(0, rad(90), 0), C(255, 170, 200))
	for i = 1, many(18, 8) do
		local a = i * 0.9 + 0.2
		local r = 1.2 + (i % 5) * 0.95
		part(m, BALL, V3(0.9, 0.9, 0.6), cf * CFrame.new(math.cos(a) * r, math.sin(a) * r * 0.9, 2.9), DOT)
	end
	for i = 1, many(9, 5) do
		local a = i * 0.72
		part(m, BALL, V3(3.2, 1.2, 5.2), cf * CFrame.Angles(0, -a, 0) * CFrame.new(0, 2 - (i % 3) * 2.2, -6.8) * CFrame.Angles(rad(-30), 0, 0), SCALE)
		part(m, BALL, V3(1.4, 1.2, 1.4), cf * CFrame.Angles(0, -a, 0) * CFrame.new(0, 2 - (i % 3) * 2.2 + 1, -8.2), C(255, 140, 200))
	end
	part(m, BALL, V3(3.6, 4.2, 2.6), CFrame.new(0.4, 14.6, 1.2) * CFrame.Angles(rad(-10), 0, rad(14)), DOT)
	part(m, BALL, V3(1.0, 1.3, 0.8), CFrame.new(-0.4, 15.6, 2.0), C(96, 90, 100))
end

----------------------------------------------------------------
-- РАСТЕНИЯ
----------------------------------------------------------------
function Tropics.plants.CoconutPalm(m)
	local G = T.mound(m, 9, SAND, SAND_D)
	local p0 = V3(0, G - 1, 0)
	local p1 = V3(3, G + 16, 1)
	local p2 = V3(8, G + 30, 2.5)
	T.cyl(m, p0, p1, 5.2, BARK, 1)
	part(m, BALL, V3(5.6, 5.6, 5.6), CFrame.new(p1), BARK)
	T.cyl(m, p1, p2, 4.4, BARK, 1)
	part(m, BALL, V3(7.5, 3, 7.5), CFrame.new(p0 + V3(0, 1, 0)), BARK_D)
	for i = 1, many(9, 4) do
		local t = i / 10
		local at = (t < 0.5) and p0:Lerp(p1, t * 2) or p1:Lerp(p2, (t - 0.5) * 2)
		local dirv = (t < 0.5) and (p1 - p0).Unit or (p2 - p1).Unit
		part(m, CYL, V3(0.8, 5.6 - t * 1.4, 5.6 - t * 1.4), CFrame.lookAt(at, at + dirv) * CFrame.Angles(0, rad(90), 0), BARK_D)
		part(m, BALL, V3(1.8, 1.0, 1.4), CFrame.new(at + V3(math.cos(i * 2.2) * 2.6, 0.6, math.sin(i * 2.2) * 2.6)), BARK_D)
	end
	local top = p2 + V3(0.5, 1.5, 0)
	part(m, BALL, V3(6, 5, 6), CFrame.new(top), LEAF_D)
	local nf = many(9, 5)
	for i = 1, nf do
		frond(m, top, i / nf * math.pi * 2 + 0.3, 21 + (i % 2) * 3, (i % 2 == 0) and LEAF or LEAF_D, LEAF_L, 0.34 + (i % 3) * 0.06)
	end
	for i, o in ipairs({ { 1.8, -2.6, 1.2 }, { -1.6, -2.4, 1.8 }, { 0.4, -3.2, -1.6 }, { -0.2, -1.4, 2.6 }, { 2.2, -1.2, -0.8 } }) do
		local at = top + V3(o[1], o[2], o[3])
		part(m, BALL, V3(4.2, 4.6, 4.2), CFrame.new(at), (i % 2 == 0) and C(120, 90, 54) or C(140, 108, 66))
		part(m, BALL, V3(1.4, 0.8, 1.4), CFrame.new(at + V3(-1, 1.6, -1)), C(184, 140, 92))
	end
	part(m, BALL, V3(4, 3.6, 4), CFrame.new(-7, G + 1.2, 3), C(140, 108, 66))
	part(m, BALL, V3(3.6, 3.2, 3.6), CFrame.new(-5.4, G + 1.0, 6.2), C(120, 90, 54))
	T.pebbles(m, G, 6, 5.5, 8, PEB, 0.9)
	T.tufts(m, G, 4, 6, 7.5, C(160, 200, 90), C(200, 220, 120), 1.4)
	T.scatter(m, G, 3, 4, 6, function(at, a, i)
		part(m, BALL, V3(2.2, 1.0, 1.8), CFrame.new(at + V3(0, 0.4, 0)) * CFrame.Angles(0, a, 0), (i % 2 == 0) and C(250, 236, 206) or C(255, 170, 130))
	end, 2.3)
end

-- МАНГО — третий проход (26 сентября 2026; владелец: «и манговое дерево
-- со второй локации проработай»): ствол с продольными пластинами коры,
-- корнями веером в песок, сучками и дуплом к зрителю; пять суков с
-- веточками видны под кроной; крона — тёмное подбрюшье и светлые макушки,
-- по коже — ПУЧКИ длинных глянцевых листьев со светлой жилкой, свисающих
-- наружу (так манго и растёт), часть пучков — молодая бронзовая листва;
-- плоды на длинных плодоножках по одному-два: жёлтое тело, оранжевый низ,
-- КРАСНЫЙ БОЧОК наружу, зелёное плечо у плодоножки, «носик» и блик;
-- на макушке кремово-розовые метёлки цветов; под деревом падалица
-- (одно манго разрезано — «ёжиком»), листья, камешки, бабочки.
function Tropics.plants.MangoTree(m)
	local G = T.mound(m, 9.5, SAND, SAND_D)
	local BK, BK_D, BK_L = C(150, 108, 72), C(112, 78, 50), C(188, 148, 106)
	-- масса кроны темнее листвы: яркие пучки листьев читаются поверх тени
	local MG, MG_D, MG_L, MG_DD = C(50, 146, 58), C(40, 124, 50), C(68, 164, 64), C(32, 104, 46)
	local LV, LV_D, LV_V = C(90, 198, 72), C(66, 174, 62), C(176, 238, 146)
	local BRONZE, BRONZE_V = C(206, 118, 70), C(240, 176, 120)
	local M_Y, M_O, M_R, M_G, M_HI = C(255, 204, 64), C(255, 156, 50), C(250, 112, 70), C(186, 212, 70), C(255, 244, 200)
	local b = V3(0, G - 1, 0)
	T.barkTrunk(m, {
		b, b + V3(0.7, 7, 0.3), b + V3(-0.4, 14, -0.2), b + V3(0.3, 20.5, 0.1),
	}, 7.0, 5.0, {
		col = BARK, colD = BK_D, colL = BK_L, roots = 6, rootReach = 6.5,
		bands = 6, plates = 9, knots = 2, hole = 0.4, moss = C(120, 180, 80),
	})
	local top = b + V3(0.3, 19.5, 0.1)
	local limbs = {
		{ top, top + V3(6, 4, 1.5), top + V3(12, 8.5, 2.5) },
		{ top, top + V3(-6, 4.5, -1.5), top + V3(-12, 8.5, -3) },
		{ top, top + V3(1.5, 4.5, -6), top + V3(2.5, 9, -11) },
		{ top, top + V3(-2, 4, 5.5), top + V3(-3.5, 8.5, 10) },
		{ top, top + V3(0.3, 6, 0.3), top + V3(0.5, 12, 0) },
	}
	for i, L in ipairs(limbs) do
		T.branch(m, L, 3.6, 1.9, BARK, BK_D)
		local d = (L[3] - L[2]).Unit
		local side = V3(-d.Z, 0, d.X)
		for k = -1, 1, 2 do
			if k == 1 or many(2, 1) > 1 then
				T.branch(m, { L[2], L[2] + side * k * 3.5 + V3(0, 4, 0), L[2] + side * k * 5.5 + V3(0, 7.5, 0) }, 1.6, 0.9, BARK)
			end
		end
	end

	local cc = top + V3(0, 13, 0)
	local skin = T.crown(m, cc, {
		{ 0, 0, 0, 32, 20, 30, MG },
		{ 10, 3, 7, 22, 15, 20, MG_L },
		{ -11, 2, -5, 22, 15, 20, MG_D },
		{ 2, -3, -12, 20, 13, 18, MG },
		{ -2, 8, 3, 20, 12, 18, MG_L },
		{ 8, -2, 11, 18, 12, 16, MG_D },
		{ -8, -3, 9, 17, 11, 15, MG },
		{ 0, -7, 1, 26, 8, 24, MG_DD },
	}, 0, 0, MG, MG)

	-- по коже кроны — длинные листья плашмя: масса читается листвой, а не шаром
	local rng = Random.new(52)
	local ns = many(48, 16)
	for i = 1, ns do
		local a = (i * 2.39996) % (math.pi * 2)
		local dir = T.dir(a, math.asin(-0.5 + 1.45 * ((i - 0.5) / ns)))
		local p = cc + dir * (skin(dir) + 0.05)
		local f = CFrame.lookAt(p, p + dir) * CFrame.Angles(rad(-90), 0, 0) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
		part(m, BALL, V3(2.0, 0.6, 5.8), f, (i % 3 == 0) and C(112, 212, 86) or ((i % 3 == 1) and LV or LV_D))
	end

	-- пучки длинных листьев наружу и вниз; каждый пятый — бронзовый
	local nw = many(30, 12)
	for i = 1, nw do
		local a = (i * 2.39996) % (math.pi * 2)
		local e = math.asin(-0.26 + 1.2 * ((i - 0.5) / nw))
		local dir = T.dir(a + rng:NextNumber(-0.15, 0.15), e)
		local at = cc + dir * (skin(dir) - 0.9)
		local bronze = (i % 5 == 0)
		-- листья пучка расходятся веером и свисают: направление — наружу
		-- по коже, в сторону по кругу и вниз (звездой вверх — колючка агавы)
		local o = V3(dir.X, 0, dir.Z)
		o = (o.Magnitude > 0.05) and o.Unit or V3(0, 0, 1)
		local side = V3(-o.Z, 0, o.X)
		local nl = many(6, 4)
		for k = 1, nl do
			local t = (k - 0.5) / nl * 2 - 1
			local ld = (o * 0.9 + side * t * 0.8 + V3(0, dir.Y * 0.62 - 0.3 - math.abs(t) * 0.15, 0)).Unit
			local lf = T.look(at, ld) * CFrame.Angles(0, 0, rad(t * 25))
			T.leafy(m, lf, 6.6 + (k % 3) * 0.6, 2.1, bronze and BRONZE or ((k % 2 == 0) and LV or LV_D), bronze and BRONZE_V or LV_V)
		end
	end

	-- плод: тело, оранжевый низ, красный бочок наружу, зелёное плечо,
	-- носик, блик; ось вдоль плодоножки
	local function mango(at, s, out, hang)
		local up = hang or V3(0, 1, 0)
		local f = T.segFrame(at - up, at)
		local o = (out - up * out:Dot(up))
		o = (o.Magnitude > 0.01) and o.Unit or V3(0, 0, 1)
		local fo = CFrame.fromMatrix(at, up:Cross(o), up)
		-- тело чуть завалено вбок — у манго «почка», а не лимон
		fo = fo * CFrame.Angles(0, 0, rad(12))
		part(m, BALL, V3(3.5 * s, 4.8 * s, 3.1 * s), fo, M_Y)
		part(m, BALL, V3(3.4 * s, 2.8 * s, 3.0 * s), fo * CFrame.new(0, -1.05 * s, 0), M_O)
		-- румянец: большой мягкий колпак наружу, край уходит в тело
		part(m, BALL, V3(3.0 * s, 3.8 * s, 2.0 * s), fo * CFrame.new(0, 0.15 * s, 0.62 * s), M_R)
		part(m, BALL, V3(1.9 * s, 1.1 * s, 1.8 * s), fo * CFrame.new(0, 2.05 * s, 0), M_G)
		part(m, BALL, V3(1.4 * s, 1.8 * s, 1.3 * s), fo * CFrame.new(0.7 * s, -1.85 * s, 0.1 * s), M_O)
		part(m, BALL, V3(0.7 * s, 1.3 * s, 0.4 * s), fo * CFrame.new(-0.9 * s, 0.9 * s, 1.2 * s), M_HI)
		part(m, BALL, V3(0.7 * s, 0.6 * s, 0.7 * s), fo * CFrame.new(0, 2.6 * s, 0), BK_D)
		return f
	end
	local n = many(9, 5)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.4
		local dir = T.dir(a, -0.52 + (i % 2) * 0.12)
		local root = cc + dir * (skin(dir) - 1.0)
		local drop = 4.5 + (i % 3) * 1.2
		local knee = root + V3(dir.X * 1.2, -drop, dir.Z * 1.2)
		T.rod(m, root, knee, 0.45, BK_D, 0.2)
		local o = V3(dir.X, 0, dir.Z)
		local two = (i % 3 == 0)
		for k = 1, two and 2 or 1 do
			local side = two and V3(-o.Z, 0, o.X) * ((k == 1) and 1.6 or -1.6) or V3()
			local at = knee + side - V3(0, 2.8, 0)
			T.rod(m, knee, at + V3(0, 2.2, 0), 0.35, BK_D, 0.2)
			mango(at, 1.0 - (k - 1) * 0.12, o, (V3(0, 1, 0) - side * 0.12).Unit)
		end
	end

	-- метёлки цветов на макушке: стержень и ярусы цветочков
	for i = 1, many(5, 2) do
		local a = i * 1.26 + 0.3
		local dir = T.dir(a, 0.95 + (i % 2) * 0.25)
		local at = cc + dir * (skin(dir) - 1.0)
		local up = (V3(0, 1, 0) + dir * 0.35).Unit
		T.rod(m, at, at + up * 6, 0.5, C(200, 150, 110))
		for j = 1, 3 do
			local c = at + up * (1.4 + j * 1.35)
			local rr = 1.9 - j * 0.45
			local nn = many(5, 3)
			for k = 1, nn do
				local ka = k / nn * math.pi * 2 + j
				part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(c + V3(math.cos(ka) * rr, 0, math.sin(ka) * rr)), ((k + j) % 3 == 0) and C(255, 190, 170) or C(255, 238, 176))
			end
		end
		part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(at + up * 6.3), C(255, 238, 176))
	end

	-- падалица: два целых, одно разрезано «ёжиком»
	T.scatter(m, G, 2, 6, 7.5, function(at, a, i)
		local o = V3(math.cos(a), 0, math.sin(a))
		mango(at + V3(0, 1.5, 0), 0.8, o, (V3(0, 0.35, 0) + V3(-o.Z, 0, o.X)).Unit)
	end, 1.9)
	do
		local at = V3(2.8, G + 0.6, 7.6)
		part(m, BALL, V3(3.6, 1.4, 2.6), CFrame.new(at) * CFrame.Angles(0, 0.3, 0), M_O)
		for k = 1, many(6, 4) do
			local ka = k / 6 * math.pi * 2
			part(m, BALL, V3(0.9, 0.8, 0.9), CFrame.new(at + V3(math.cos(ka) * 1.0, 0.6, math.sin(ka) * 0.7)), M_Y)
		end
		part(m, BALL, V3(3.8, 1.2, 2.8), CFrame.new(at - V3(0, 0.3, 0)) * CFrame.Angles(0, 0.3, 0), M_R)
	end
	T.litter(m, G + 0.05, 10, 4.5, 8.5, { LV, C(220, 200, 80), BRONZE }, 0.6, 3.2)
	T.pebbles(m, G, 5, 6, 8, PEB, 0.3)
	T.grassRing(m, G, 4, 7, 8.5, C(150, 200, 84), C(196, 222, 110), 2.2)
	T.butterfly(m, cc + V3(-15, 7, 9), rad(40), C(255, 200, 60), C(255, 140, 60))
	T.butterfly(m, cc + V3(14, -6, 8), rad(-50), C(120, 200, 255), C(80, 140, 240))
end

function Tropics.plants.Pineapple(m)
	local G = T.mound(m, 9, SAND, SAND_D)
	local BODY, BODY_D, BODY_L = C(240, 176, 60), C(200, 132, 40), C(255, 210, 100)
	local function pine(at, s, lean)
		local cf = CFrame.new(at) * CFrame.Angles(rad(lean.X), 0, rad(lean.Z))
		local h = 20 * s
		part(m, BALL, V3(14 * s, h, 14 * s), cf * CFrame.new(0, h * 0.5, 0), BODY)
		for row = 0, 5 do
			local y = h * (0.12 + row * 0.15)
			local rr = 7 * s * math.sqrt(math.max(0, 1 - ((y - h / 2) / (h / 2)) ^ 2)) - 0.2 * s
			local nn = many(9, 5)
			for k = 1, nn do
				local a = k / nn * math.pi * 2 + row * 0.35
				local e = cf * CFrame.new(math.cos(a) * rr, y, math.sin(a) * rr) * CFrame.Angles(0, -a, 0)
				part(m, BALL, V3(2.6 * s, 2.2 * s, 2.0 * s), e, (k % 2 == 0) and BODY_D or BODY_L)
				part(m, BALL, V3(0.9 * s, 0.9 * s, 0.7 * s), e * CFrame.new(0, 0.2 * s, -0.9 * s), C(150, 100, 40))
			end
		end
		local nl = many(11, 6)
		for i = 1, nl do
			local a = i / nl * math.pi * 2
			local tilt = rad(14 + (i % 3) * 14)
			local len = (13 - (i % 3) * 3) * s
			local lf = cf * CFrame.new(0, h - 1, 0) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, tilt)
			part(m, BALL, V3(2.8 * s, len, 0.8), lf * CFrame.new(1.6 * s, len / 2, 0), (i % 2 == 0) and LEAF or LEAF_D)
			part(m, BALL, V3(0.7 * s, len * 0.8, 0.9), lf * CFrame.new(1.6 * s, len / 2, 0), LEAF_L)
		end
		part(m, BALL, V3(2.4 * s, 11 * s, 0.8), cf * CFrame.new(0, h + 4.5 * s, 0) * CFrame.Angles(0, 0, rad(5)), LEAF_L)
	end
	pine(V3(0, G - 0.5, 0), 1.0, V3(-3, 0, 4))
	pine(V3(9.5, G, 3), 0.5, V3(4, 0, -6))
	pine(V3(-8, G, -2), 0.42, V3(-2, 0, 8))
	T.rosette(m, V3(0, G + 0.3, 0), 8, 9, 2.6, LEAF_D, LEAF, rad(-18), 0.7, true)
	T.pebbles(m, G, 5, 6, 8, PEB, 1.1)
	T.bee(m, V3(-6, G + 12, 6), rad(-30))
end

function Tropics.plants.BananaTree(m)
	local G = T.mound(m, 9.5, SAND, SAND_D)
	local STEM, STEM_L = C(150, 200, 90), C(178, 222, 110)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(-2), 0, rad(3))
	part(m, CYL, V3(26, 7, 7), base * CFrame.new(0, 13, 0) * CFrame.Angles(0, 0, rad(90)), STEM)
	part(m, BALL, V3(9.5, 4, 9.5), base * CFrame.new(0, 1, 0), STEM_L)
	for i = 1, many(5, 3) do
		part(m, BALL, V3(2.2, 12, 8), base * CFrame.Angles(0, i * 1.3, 0) * CFrame.new(3.3, 8 + i * 2.2, 0), (i % 2 == 0) and STEM_L or C(140, 190, 84))
	end
	local top = (base * CFrame.new(0, 26, 0)).Position
	local nl = many(7, 5)
	for i = 1, nl do
		local a = i / nl * math.pi * 2 + 0.5
		local d = V3(math.cos(a), 0, math.sin(a))
		local p1 = top + d * 7 + V3(0, 5, 0)
		local p2 = top + d * 17 + V3(0, 2, 0)
		local p3 = top + d * 25 - V3(0, 7, 0)
		T.cyl(m, top, p1, 1.4, STEM_L, 0.4)
		part(m, BALL, V3(9, 0.8, (p2 - p1).Magnitude + 3), CFrame.lookAt(p1:Lerp(p2, 0.5), p2), (i % 2 == 0) and LEAF or LEAF_D)
		part(m, BALL, V3(7.5, 0.8, (p3 - p2).Magnitude + 2), CFrame.lookAt(p2:Lerp(p3, 0.5), p3), (i % 2 == 0) and LEAF_L or LEAF)
		part(m, BALL, V3(1.4, 0.7, 22), CFrame.lookAt(p1:Lerp(p3, 0.5) + V3(0, 0.3, 0), p3), STEM_L)
		-- боковые жилки листа
		local dirv = (p3 - p1).Unit
		local side = V3(-dirv.Z, 0, dirv.X)
		for k = 1, many(4, 2) do
			local at = p1:Lerp(p3, k / 5) + V3(0, 0.35, 0)
			for s = -1, 1, 2 do
				part(m, BALL, V3(0.5, 0.5, 3.4), CFrame.lookAt(at + side * s * 1.8, at + side * s * 5 + dirv * 2), STEM_L)
			end
		end
		-- надрывы листа: пара тёмных клиньев по кромке
		if i % 2 == 0 then
			part(m, BALL, V3(1.4, 1.0, 3.0), CFrame.new(p2 + side * 4.2) * CFrame.Angles(0, a, 0), STEM)
		end
	end
	local hang = top + V3(5, -2, 6)
	T.cyl(m, top, hang, 1.4, STEM, 0.4)
	for row = 0, 3 do
		local hy = hang - V3(0, row * 3.4, 0)
		local nn = many(7, 4)
		for k = 1, nn do
			local a = k / nn * math.pi * 2 + row * 0.5
			local cf = CFrame.new(hy) * CFrame.Angles(0, -a, 0) * CFrame.new(2.2, 0, 0) * CFrame.Angles(0, 0, rad(-50))
			part(m, BALL, V3(1.6, 6.5, 1.6), cf * CFrame.new(0, 3, 0) * CFrame.Angles(rad(12), 0, 0), (row == 3) and C(200, 210, 90) or C(255, 214, 70))
			part(m, BALL, V3(0.5, 5.4, 0.7), cf * CFrame.new(0.6, 3, 0.4) * CFrame.Angles(rad(12), 0, 0), C(255, 230, 120))
			part(m, BALL, V3(1.1, 1.2, 1.1), cf * CFrame.new(0, 6.2, 0.5), C(120, 100, 60))
		end
	end
	part(m, BALL, V3(4.4, 7, 4.4), CFrame.new(hang - V3(0, 15, 0)), C(150, 40, 70))
	for k = 1, 4 do
		part(m, BALL, V3(2.4, 4, 1.4), CFrame.new(hang - V3(0, 14, 0)) * CFrame.Angles(0, k * 1.57, 0) * CFrame.new(0, 0, -2.2) * CFrame.Angles(rad(-20), 0, 0), C(180, 60, 90))
	end
	part(m, BALL, V3(2.6, 3.4, 2.6), CFrame.new(hang - V3(0, 19, 0)), C(200, 70, 100))
	T.rosette(m, V3(0, G + 0.3, 0), 6, 9, 4, LEAF_D, LEAF, rad(-22), 1.1, true)
	T.pebbles(m, G, 4, 6.5, 8, PEB, 0.5)
end

function Tropics.plants.PapayaTree(m)
	local G = T.mound(m, 9, SAND, SAND_D)
	local TR, TR_D = C(168, 150, 110), C(130, 112, 80)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(2), 0, rad(-2))
	part(m, CYL, V3(30, 5.4, 5.4), base * CFrame.new(0, 15, 0) * CFrame.Angles(0, 0, rad(90)), TR)
	part(m, BALL, V3(8, 3.4, 8), base * CFrame.new(0, 1, 0), TR_D)
	for i = 1, many(11, 6) do
		part(m, CYL, V3(0.9, 6.2, 6.2), base * CFrame.new(0, 2 + i * 2.5, 0) * CFrame.Angles(0, 0, rad(90)), TR_D)
		part(m, BALL, V3(1.6, 1.2, 1.2), base * CFrame.Angles(0, i * 1.9, 0) * CFrame.new(0, 3.2 + i * 2.5, -2.9), TR_D)
	end
	local top = (base * CFrame.new(0, 30, 0)).Position
	part(m, BALL, V3(6, 4, 6), CFrame.new(top), C(120, 170, 70))
	local nl = many(8, 5)
	for i = 1, nl do
		local a = i / nl * math.pi * 2 + 0.2
		local d = V3(math.cos(a), 0, math.sin(a))
		local tip = top + d * 11 + V3(0, 3 - (i % 2) * 2, 0)
		T.cyl(m, top, tip, 1.2, C(150, 190, 90), 0.4)
		local lf = CFrame.new(tip) * CFrame.Angles(0, -a + rad(90), 0) * CFrame.Angles(rad(-10), 0, 0)
		part(m, BALL, V3(7, 0.7, 7), lf, (i % 2 == 0) and LEAF or LEAF_D)
		for k = 0, 6 do
			local la = k * math.pi * 2 / 7 + 0.3
			part(m, BALL, V3(2.6, 0.6, 6.5), lf * CFrame.Angles(0, -la, 0) * CFrame.new(0, 0.05, -5), (k % 2 == 0) and LEAF_L or LEAF)
			part(m, BALL, V3(0.5, 0.5, 5.6), lf * CFrame.Angles(0, -la, 0) * CFrame.new(0, 0.4, -5), C(150, 190, 90))
		end
	end
	for i = 1, many(11, 7) do
		local a = i * 0.8
		local y = 17 + (i % 4) * 2.6
		local at = (base * CFrame.new(math.cos(a) * 3.6, y, math.sin(a) * 3.6)).Position
		local ripe = (i % 3 == 0)
		part(m, BALL, V3(4.4, 6.6, 4.4), CFrame.new(at) * CFrame.Angles(rad(math.sin(a) * 12), 0, rad(math.cos(a) * -12)), ripe and C(255, 160, 60) or C(120, 190, 80))
		part(m, BALL, V3(1.4, 1.8, 1.0), CFrame.new(at + V3(-1.2, 1.8, -1.2)), ripe and C(255, 210, 120) or C(170, 220, 110))
		part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(at + V3(0, -3.3, 0)), ripe and C(200, 120, 50) or C(80, 150, 60))
	end
	T.rosette(m, V3(0, G + 0.3, 0), 6, 7, 3, LEAF_D, LEAF, rad(-20), 0.5, true)
	T.pebbles(m, G, 5, 6, 8, PEB, 0.2)
	T.butterfly(m, top + V3(12, 6, 4), rad(-60), C(255, 120, 190), C(240, 80, 140))
end

function Tropics.plants.HibiscusBush(m)
	local G = T.mound(m, 9, SAND, SAND_D)
	local HB, HB_D, HB_L = C(70, 176, 74), C(48, 140, 60), C(108, 210, 96)
	local cc = V3(0, G + 8, 0)
	local skin = T.crown(m, cc, {
		{ 0, 0, 0, 22, 16, 20, HB },
		{ 7, 2, 5, 16, 12, 14, HB_L },
		{ -8, 1, -4, 16, 12, 14, HB_D },
		{ 1, -2, -9, 14, 10, 12, HB },
		{ -3, 5, 4, 14, 9, 12, HB_L },
	}, 40, 4.4, HB_L, HB_D, 3)
	local RED, RED_D, PINK = C(240, 50, 70), C(200, 30, 60), C(255, 120, 150)
	local n = many(8, 5)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.6
		local e = 0.1 + (i % 3) * 0.28
		local dir = T.dir(a, e)
		local at = cc + dir * (skin(dir) - 0.4)
		local face = T.faceAlong(at, dir)
		local orange = (i % 3 == 0)
		T.flower(m, face, 5, 6.5, 4.6, orange and C(255, 150, 60) or RED, orange and C(255, 190, 90) or PINK, 2.4, RED_D, 12)
		local tip = at + dir * 5.2
		T.cyl(m, at, tip, 0.5, C(255, 220, 90), 0.2)
		for k = 1, 4 do
			part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(tip + V3(math.cos(k * 1.57) * 0.9, 0.6, math.sin(k * 1.57) * 0.9)), C(255, 236, 140))
		end
		part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(tip + V3(0, 0.9, 0)), C(255, 200, 60))
	end
	for i = 1, many(8, 4) do
		local a = i * 0.8 + 0.2
		local dir = T.dir(a, 0.55)
		local at = cc + dir * (skin(dir) - 0.8)
		part(m, BALL, V3(2.2, 3.4, 2.2), CFrame.new(at) * CFrame.Angles(rad(-20), a, 0), (i % 2 == 0) and RED_D or C(120, 190, 90))
		part(m, BALL, V3(1.0, 1.6, 1.0), CFrame.new(at + V3(0, 1.8, 0)), (i % 2 == 0) and PINK or HB_L)
	end
	T.rosette(m, V3(0, G + 0.3, 0), 8, 8, 3.2, HB_D, HB, rad(-18), 0.9, true)
	T.pebbles(m, G, 4, 6.5, 8, PEB, 0.8)
	T.butterfly(m, cc + V3(10, 9, 8), rad(20), C(120, 200, 255), C(60, 150, 240))
	T.bee(m, cc + V3(-9, 10, 6), rad(60))
end

function Tropics.plants.CocoaTree(m)
	local G = T.mound(m, 9.5, SAND, SAND_D)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(-2), 0, rad(2))
	local top = T.trunk(m, base, 24, 6.4, BARK, BARK_D, 4)
	local CL, CL_D, CL_L = C(60, 150, 66), C(40, 116, 54), C(100, 190, 84)
	for _, s in ipairs({ { 1, 0.2 }, { -0.8, 0.7 }, { -0.2, -1 }, { 0.5, -0.8 } }) do
		T.limb(m, top - V3(0, 3, 0), top + V3(s[1] * 9, 6, s[2] * 9), 2.4, BARK_D)
	end
	local cc = top + V3(0, 9, 0)
	T.crown(m, cc, {
		{ 0, 0, 0, 30, 16, 28, CL },
		{ 10, 3, 6, 22, 12, 18, CL_L },
		{ -10, 2, -6, 22, 12, 18, CL_D },
		{ 3, -3, -11, 18, 10, 16, CL },
		{ -3, 6, 2, 16, 9, 14, CL_L },
	}, 36, 6.0, CL_L, CL_D, 9)
	local pods = many(10, 6)
	for i = 1, pods do
		local a = i * 0.85 + 0.3
		local y = 5 + (i % 4) * 4.6
		local root = (base * CFrame.new(math.cos(a) * 3.1, y, math.sin(a) * 3.1)).Position
		local out = V3(math.cos(a), -0.35, math.sin(a)).Unit
		local at = root + out * 4.4
		local col = ({ C(236, 150, 50), C(200, 60, 60), C(230, 200, 70) })[(i % 3) + 1]
		local pf = CFrame.lookAt(at, at + out) * CFrame.Angles(rad(90), 0, 0)
		T.cyl(m, root, at - out * 1.5, 0.9, BARK_D, 0.2)
		part(m, BALL, V3(4.4, 8, 4.4), pf, col)
		for k = 1, 5 do
			part(m, BALL, V3(0.8, 7.2, 0.8), pf * CFrame.Angles(0, k * 1.26 + 0.4, 0) * CFrame.new(0, 0, 2.1), col:Lerp(C(0, 0, 0), 0.22))
		end
		part(m, BALL, V3(1.4, 0.8, 1.0), pf * CFrame.new(-1.2, 2.6, -1.6), col:Lerp(C(255, 255, 255), 0.35))
	end
	-- мелкие цветки какао на стволе
	for i = 1, many(8, 4) do
		local a = i * 1.1 + 0.9
		local y = 4 + (i % 5) * 3.8
		local at = (base * CFrame.new(math.cos(a) * 3.4, y, math.sin(a) * 3.4)).Position
		part(m, BALL, V3(1.4, 1.2, 1.4), CFrame.new(at), C(250, 230, 200))
		part(m, BALL, V3(0.6, 0.6, 0.6), CFrame.new(at + V3(0, 0.5, 0)), C(255, 120, 130))
	end
	T.scatter(m, G, 4, 5, 7, function(at, a, i)
		part(m, BALL, V3(3.2, 5, 3.2), CFrame.new(at + V3(0, 1.4, 0)) * CFrame.Angles(0, a, rad(80)), (i % 2 == 0) and C(200, 60, 60) or C(236, 150, 50))
	end, 1.9)
	T.pebbles(m, G, 5, 6, 8, PEB, 0.4)
	T.tufts(m, G, 3, 5.5, 7, C(140, 190, 90), C(180, 220, 120), 0.7)
end

function Tropics.plants.DragonfruitCactus(m)
	local G = T.mound(m, 9, SAND, SAND_D)
	local POST, POST_D = C(160, 118, 76), C(124, 86, 54)
	local CAC, CAC_D, CAC_L = C(70, 176, 90), C(48, 140, 76), C(124, 218, 120)
	local PK, PK_D, PK_L = C(236, 48, 128), C(196, 28, 104), C(255, 130, 190)
	local FIN, FIN_L = C(96, 200, 96), C(170, 232, 130)
	local SPIN = C(246, 240, 208)
	-- ПИТАЙЯ НА ОПОРЕ: деревянный столб с перекладиной и шляпкой, по нему
	-- вьются три трёхгранных стебля с фестонами по рёбрам и ареолами
	-- с колючками; с верхушки свисают плоды — розовые с зелёными плавниками
	-- в два ряда и хохолком, один разрезан (белая мякоть в чёрных точках);
	-- наверху раскрытый ночной цветок, рядом бутон
	part(m, CYL, V3(30, 4.0, 4.0), CFrame.new(0, G + 14, 0) * CFrame.Angles(0, 0, rad(90)), POST)
	part(m, BALL, V3(5.6, 2.2, 5.6), CFrame.new(0, G + 29, 0), POST_D)
	part(m, CYL, V3(13, 2.2, 2.2), CFrame.new(0, G + 26.5, 0), POST_D)
	part(m, CYL, V3(9, 1.8, 1.8), CFrame.new(0, G + 24, 0) * CFrame.Angles(0, rad(90), 0), POST_D)
	for i = 1, many(6, 3) do
		part(m, BALL, V3(4.3, 2.4, 0.8), CFrame.new(0, G + 3 + i * 4, 0) * CFrame.Angles(0, i * 1.1, rad((i % 2 == 0) and 8 or -8)), POST_D)
	end
	-- трёхгранный стебель по точкам: ядро плюс три ребра фестонами
	local function stem(pts, w, seed, lite)
		for i = 1, #pts - 1 do
			local p, q = pts[i], pts[i + 1]
			local len = (q - p).Magnitude
			local body = CFrame.lookAt(p:Lerp(q, 0.5), q)
			T.cyl(m, p, q, w * 1.0, (i % 2 == 0) and CAC_D or CAC, w * 0.5)
			part(m, BALL, V3(w * 1.25, w * 1.25, w * 1.25), CFrame.new(q), CAC)
			for k = 0, 2 do
				local rf = body * CFrame.Angles(0, 0, k * 2.094 + seed)
				-- ребро: плоская пластина вдоль звена
				part(m, BALL, V3(w * 0.55, w * 1.55, len + w * 0.6), rf * CFrame.new(0, w * 0.62, 0), CAC_L)
				-- фестоны и ареолы с колючками по ребру
				local steps = lite and many(2, 1) or many(3, 2)
				for j = 1, steps do
					local t = (j - 0.4) / steps
					local at = rf * CFrame.new(0, w * 0.72, len * (t - 0.5))
					part(m, BALL, V3(w * 0.62, w * 0.5, w * 0.9), at, CAC_L)
					if not lite and j % 2 == 1 then
						part(m, BALL, V3(w * 0.3, w * 0.22, w * 0.3), at * CFrame.new(0, w * 0.3, 0), C(210, 236, 190))
						for sp = 1, 2 do
							part(m, BALL, V3(0.22, 1.5, 0.22), at * CFrame.new((sp - 1.5) * 0.6, w * 0.5, 0) * CFrame.Angles(0, 0, rad((sp - 1.5) * 34)), SPIN)
						end
					end
				end
			end
		end
	end
	local top = G + 27
	for s = 1, many(3, 2) do
		local a0 = s * 2.09
		local pts = {}
		for k = 0, 4 do
			local t = k / 4
			local a = a0 + t * 3.4
			local r = 3.2 - t * 0.6
			pts[k + 1] = V3(math.cos(a) * r, G + 1 + t * (top - G - 1), math.sin(a) * r)
		end
		stem(pts, 3.0, s)
	end
	-- свисающие плети с плодами
	local arms = many(5, 3)
	local tips = {}
	for i = 1, arms do
		local a = (i == 1) and (math.pi / 2) or (i / arms * math.pi * 2 + 0.3)
		local d = V3(math.cos(a), 0, math.sin(a))
		local p0 = V3(0, top - 1, 0) + d * 1.5
		local drop = (i == 1) and 0.45 or 1
		local pts = { p0, p0 + d * 5 + V3(0, 2.2, 0), p0 + d * 9.5 + V3(0, 0.5, 0), p0 + d * 11.5 - V3(0, 6 * drop, 0), p0 + d * 11.8 - V3(0, 12.5 * drop, 0) }
		stem(pts, 2.4, i * 0.7, true)
		tips[i] = pts[5]
	end
	-- ПЛОД: тело, плавники в два ряда, хохолок; последний — разрезан
	local function fruit(at, cut, sc)
		local f = part(m, BALL, V3(7.4 * sc, 9.6 * sc, 7.4 * sc), CFrame.new(at), PK)
		part(m, BALL, V3(5.4 * sc, 6.4 * sc, 4.0 * sc), CFrame.new(at + V3(-1.0 * sc, 0.8 * sc, 2.4 * sc)), PK_L)
		part(m, BALL, V3(3.4 * sc, 2.2 * sc, 3.4 * sc), CFrame.new(at + V3(0, -4.4 * sc, 0)), PK_D)
		for row = 0, 1 do
			local n = many(6, 4)
			for k = 1, n do
				local ang = k / n * math.pi * 2 + row * 0.5
				local ff = CFrame.new(at) * CFrame.Angles(0, -ang, 0) * CFrame.new(0, (1.8 - row * 3.6) * sc, -3.2 * sc) * CFrame.Angles(rad(-38 + row * 16), 0, 0)
				part(m, BALL, V3(2.6 * sc, 1.0 * sc, 5.4 * sc), ff, (row == 0) and FIN or C(76, 178, 84))
				part(m, BALL, V3(1.2 * sc, 0.8 * sc, 2.2 * sc), ff * CFrame.new(0, 0.3 * sc, -1.9 * sc), FIN_L)
			end
		end
		-- хохолок сверху
		for k = 1, many(5, 3) do
			local ang = k * 1.26
			part(m, BALL, V3(1.6 * sc, 0.8 * sc, 4.0 * sc), CFrame.new(at) * CFrame.Angles(0, -ang, 0) * CFrame.new(0, 4.6 * sc, -1.4 * sc) * CFrame.Angles(rad(38), 0, 0), FIN)
		end
		if cut then
			-- срез: белая мякоть с чёрными семенами лицом к зрителю
			part(m, CYL, V3(1.0 * sc, 7.0 * sc, 9.0 * sc), CFrame.new(at + V3(0, 0, 3.6 * sc)) * CFrame.Angles(0, rad(90), 0), T.WHITE)
			part(m, CYL, V3(0.5 * sc, 7.6 * sc, 9.6 * sc), CFrame.new(at + V3(0, 0, 3.4 * sc)) * CFrame.Angles(0, rad(90), 0), PK_L)
			local rng = Random.new(9)
			for _ = 1, many(16, 8) do
				local ang, rr = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0, 1) ^ 0.5
				part(m, BALL, V3(0.6 * sc, 0.6 * sc, 0.4 * sc), CFrame.new(at + V3(math.cos(ang) * rr * 3.0 * sc, math.sin(ang) * rr * 3.9 * sc, 4.2 * sc)), C(40, 36, 44))
			end
		end
		return f
	end
	for i, tp in ipairs(tips) do
		local at = tp - V3(0, 4.4, 0)
		T.cyl(m, tp, at + V3(0, 3.4, 0), 1.1, CAC_D, 0.4)
		local f = fruit(at, i == 1, (i == 1) and 1.15 or (0.85 + (i % 3) * 0.12))
		if i == 1 then
			T.glow(f, C(255, 120, 190), 18, 0.7)
		end
	end
	-- ночной цветок на макушке и бутон
	local face = T.face(V3(1.5, top + 3.5, 3), rad(90), rad(48))
	T.flower(m, face, 12, 8.5, 3.6, T.WHITE, C(255, 244, 214), 3.4, C(255, 230, 120), 10, 2, 10)
	for k = 1, many(8, 4) do
		local ang = k * 0.785
		part(m, BALL, V3(1.6, 0.8, 6.4), face * CFrame.Angles(0, -ang, 0) * CFrame.new(0, -0.8, -4.2) * CFrame.Angles(rad(26), 0, 0), FIN)
	end
	local core = part(m, BALL, V3(2.8, 2.8, 2.8), face * CFrame.new(0, 1.3, 0), C(255, 246, 200), T.NEON)
	core.Transparency = 0.1
	local bud = V3(-4.5, top + 1, 2.5)
	T.cyl(m, V3(-2.5, top - 3, 1.5), bud, 1.2, CAC_D, 0.4)
	part(m, BALL, V3(3.0, 6.0, 3.0), CFrame.new(bud) * CFrame.Angles(rad(-28), 0, rad(14)), C(250, 244, 220))
	for k = 1, many(5, 3) do
		part(m, BALL, V3(1.2, 4.6, 1.0), CFrame.new(bud) * CFrame.Angles(rad(-28), k * 1.26, rad(14)) * CFrame.new(0, -0.6, 1.2), FIN)
	end
	-- у подножия: молодые побеги, камни, трава, бабочка
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.6
		local p0 = V3(math.cos(a) * 5.5, G + 0.6, math.sin(a) * 5.5)
		stem({ p0, p0 + V3(math.cos(a) * 1.4, 4.4, math.sin(a) * 1.4), p0 + V3(math.cos(a) * 2.6, 8 + (i % 2) * 2, math.sin(a) * 2.6) }, 1.7, i, true)
	end
	T.pebbles(m, G, 6, 5, 8, PEB, 0.3)
	T.tufts(m, G, 4, 6, 8, C(160, 200, 90), C(200, 220, 120), 1.9)
	T.butterfly(m, V3(-9, G + 24, 6), rad(120), C(255, 240, 150), C(255, 200, 90))
end

return Tropics
