--!nonstrict
-- Biome 5: sakura garden. Мультяшный набор (22 сентября 2026, второй проход:
-- владелец — «…и сакура тоже, больше внимания деталям»). Язык карты через
-- Toon, 500–900 деталей на растение при detail 1: у деревьев пять суков
-- с сучками, кольца коры, мох на стволе, цветы с бутонами между ними
-- и лепестки в воздухе; у подножия мох подушками, расчёсанный гравий,
-- шаговые камни, лепестки, птички, божьи коровки, росинки.
local T = require(script.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL, CYL = T.BALL, T.CYL
local V3, rad = Vector3.new, math.rad

local Sakura = { seeds = {}, plants = {} }
Sakura.name = "Sakura Garden"

Sakura.order = {
	{ slot = 1, seed = "PlumSeed",     plant = "PlumBlossom" },
	{ slot = 2, seed = "SakuraSeed",   plant = "SakuraTree" },
	{ slot = 3, seed = "MapleSeed",    plant = "MapleTree" },
	{ slot = 4, seed = "WisteriaSeed", plant = "Wisteria" },
	{ slot = 5, seed = "PeonySeed",    plant = "Peony" },
	{ slot = 6, seed = "LotusSeed",    plant = "Lotus" },
	{ slot = 7, seed = "BonsaiSeed",   plant = "BonsaiPine" },
	{ slot = 8, seed = "GoldenSeed",   plant = "GoldenSakura" },
}

local MOSS, MOSS_D = C(126, 186, 104), C(104, 160, 88)
local GRAV, GRAV_D = C(214, 210, 200), C(186, 182, 172)
local BARK, BARK_D = C(110, 80, 64), C(80, 56, 44)
local PK, PK_D, PK_L = C(244, 150, 190), C(230, 120, 168), C(255, 200, 222)
local PEB = { GRAV, GRAV_D, T.ROCK }

-- лепестки на земле
local function petalsOnGround(m, G, n, r0, r1, colA, colB, seed)
	T.scatter(m, G, n, r0, r1, function(at, a, i)
		part(m, BALL, V3(1.6, 0.4, 1.3), CFrame.new(at + V3(0, 0.35, 0)) * CFrame.Angles(0, a, 0), (i % 2 == 0) and colA or colB)
	end, seed)
end

-- каменный фонарь
local function stoneLantern(m, at, s)
	local f = CFrame.new(at)
part(m, CYL, V3(1.4 * s, 4 * s, 4 * s), f * CFrame.new(0, 0.7 * s, 0) * CFrame.Angles(0, 0, rad(90)), GRAV_D)
part(m, CYL, V3(5 * s, 1.6 * s, 1.6 * s), f * CFrame.new(0, 3.6 * s, 0) * CFrame.Angles(0, 0, rad(90)), GRAV)
	part(m, BALL, V3(3.6 * s, 3.2 * s, 3.6 * s), f * CFrame.new(0, 7 * s, 0), GRAV)
	local g = part(m, BALL, V3(2.2 * s, 2.0 * s, 2.2 * s), f * CFrame.new(0, 7 * s, 0), C(255, 230, 160), T.NEON)
	g.Transparency = 0.2
	part(m, BALL, V3(5.6 * s, 1.4 * s, 5.6 * s), f * CFrame.new(0, 9 * s, 0), GRAV_D)
	part(m, BALL, V3(1.2 * s, 1.4 * s, 1.2 * s), f * CFrame.new(0, 10 * s, 0), GRAV)
end

----------------------------------------------------------------
-- СЕМЕЧКИ
----------------------------------------------------------------
function Sakura.seeds.PlumSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local PIT, PIT_D, PIT_L = C(196, 150, 100), C(150, 108, 68), C(230, 196, 150)
	-- косточка сливы на ребре с бороздкой, рядом половинка сливы
	local cf = CFrame.new(0.4, 8.2, 0) * CFrame.Angles(rad(6), rad(-20), rad(-8))
	T.kernel(m, cf, 10, 14, 6.4, PIT, PIT_L, PIT_D)
	part(m, BALL, V3(1.6, 12, 1.4), cf * CFrame.new(0, 0, 3.0), PIT_D)
	part(m, BALL, V3(1.6, 12, 1.4), cf * CFrame.new(0, 0, -3.0), PIT_D)
	T.speckle(m, cf, 10, 14, 6.4, 14, 1.2, { PIT_D, C(170, 128, 84) }, 7)
	part(m, BALL, V3(2.6, 2.4, 2.0), cf * CFrame.new(0, 7.2, 0), PIT_D)
	local pf = CFrame.new(-6, 3.4, 2.4) * CFrame.Angles(rad(-20), rad(30), 0)
	part(m, BALL, V3(7.6, 6.6, 7), pf, C(120, 50, 110))
	part(m, CYL, V3(1.0, 6.4, 6.4), pf * CFrame.new(0, 0, 3.3) * CFrame.Angles(0, rad(90), 0), C(255, 200, 90))
	part(m, BALL, V3(2.0, 1.4, 2.0), pf * CFrame.new(0, 0, 3.6), PIT)
	T.pebbles(m, 0.5, 3, 5, 5.6, PEB, 0.8)
end

function Sakura.seeds.SakuraSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	-- веточка с бутоном и двумя раскрытыми цветками
	local p0, p1, p2 = V3(-4, 1.2, 0), V3(-1, 7, 0.6), V3(2, 12.5, 0)
	T.cyl(m, p0, p1, 1.6, BARK, 0.5)
	T.cyl(m, p1, p2, 1.3, BARK_D, 0.5)
	part(m, BALL, V3(1.8, 1.8, 1.8), CFrame.new(p1), BARK)
	part(m, BALL, V3(4.4, 6, 4.4), CFrame.new(p2 + V3(0, 2.6, 0)), PK_D)
	part(m, BALL, V3(2.6, 3.4, 2.6), CFrame.new(p2 + V3(0, 5.4, 0)), PK_L)
	for i = 1, 4 do
		part(m, BALL, V3(2.2, 4, 1.4), CFrame.new(p2 + V3(0, 2, 0)) * CFrame.Angles(0, i * 1.57, 0) * CFrame.new(0, 0, -2.2) * CFrame.Angles(rad(-25), 0, 0), C(110, 170, 80))
	end
	local f1 = T.faceAlong(p1 + V3(3, 1.5, 1.5), V3(0.7, 0.4, 0.6).Unit)
	T.flower(m, f1, 5, 4.2, 3.2, PK, PK_L, 1.6, C(255, 220, 120), 12)
	local f2 = T.faceAlong(p0 + V3(2, 3, -1.8), V3(0.2, 0.5, -0.8).Unit)
	T.flower(m, f2, 5, 3.4, 2.6, PK_L, PK, 1.3, C(255, 220, 120), 12)
	part(m, BALL, V3(3, 0.7, 5), CFrame.new(p1 + V3(-2.4, 0.4, -1.4)) * CFrame.Angles(0, rad(40), rad(20)), C(110, 170, 80))
	petalsOnGround(m, 0.6, 4, 4.5, 5.5, PK, PK_L, 0.6)
end

function Sakura.seeds.MapleSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local WING, WING_D, NUT = C(230, 190, 120), C(196, 150, 90), C(150, 100, 60)
	-- пара крылаток буквой V, бумага крыла лицом к зрителю
	for s = -1, 1, 2 do
		local wf = CFrame.new(s * 1.6, 5, 0) * CFrame.Angles(0, 0, s * rad(-28))
		part(m, BALL, V3(4.6, 5.6, 4.2), wf, NUT)
		part(m, BALL, V3(5.2, 13, 1.2), wf * CFrame.new(s * 1.6, 8, 0) * CFrame.Angles(0, 0, s * rad(6)), (s > 0) and WING or WING_D)
		part(m, BALL, V3(0.7, 11, 1.4), wf * CFrame.new(s * 0.2, 8, 0) * CFrame.Angles(0, 0, s * rad(6)), WING_D)
		for k = 1, 4 do
			part(m, BALL, V3(2.2, 0.5, 1.4), wf * CFrame.new(s * 1.8, 3 + k * 2.4, 0.2) * CFrame.Angles(0, 0, s * rad(-40)), WING_D)
		end
	end
	part(m, BALL, V3(3.0, 2.4, 2.8), CFrame.new(0, 3.4, 0), NUT)
	part(m, BALL, V3(3.6, 0.7, 4.8), CFrame.new(5.2, 1.4, 2) * CFrame.Angles(0, rad(30), 0), C(230, 90, 60))
	part(m, BALL, V3(3.0, 0.7, 4.2), CFrame.new(-5, 1.4, -2) * CFrame.Angles(0, rad(-50), 0), C(255, 150, 60))
end

function Sakura.seeds.WisteriaSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local POD, POD_D, BEAN = C(196, 170, 110), C(160, 136, 84), C(120, 90, 130)
	-- бархатный стручок, раскрыт на треть, бобы видны; кисть цветов рядом
	local cf = CFrame.new(0, 8.6, 0) * CFrame.Angles(rad(8), rad(-20), rad(-12))
	part(m, BALL, V3(5.6, 16, 3.6), cf, POD)
	part(m, BALL, V3(0.7, 14, 1.2), cf * CFrame.new(0, 0, 1.8), POD_D)
	part(m, BALL, V3(3.4, 9, 1.8), cf * CFrame.new(0.2, -2, -1.6), C(240, 230, 210))
	for i = 1, 4 do
		part(m, BALL, V3(2.4, 2.4, 1.6), cf * CFrame.new((i % 2 == 0) and 0.5 or -0.5, -5 + i * 2, -2.4), BEAN)
		part(m, BALL, V3(0.7, 0.5, 0.5), cf * CFrame.new((i % 2 == 0) and 0.1 or -0.9, -4.6 + i * 2, -3.1), C(170, 140, 180))
	end
	T.speckle(m, cf, 5.6, 16, 3.6, 8, 1.0, { POD_D }, 5, { -0.6, 0.7 })
	local p = V3(6, 13, 1)
	T.cyl(m, p, p + V3(1, -9, 0), 0.7, C(110, 150, 90), 0.3)
	for i = 1, many(8, 4) do
		part(m, BALL, V3(2.2, 1.8, 2.2), CFrame.new(p + V3(((i % 2 == 0) and 1.2 or -1.0), -i * 1.1, (i % 3) * 0.6 - 0.6)), (i % 2 == 0) and C(170, 130, 220) or C(200, 170, 240))
	end
end

function Sakura.seeds.PeonySeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local FOL, FOL_D, SEED = C(150, 90, 100), C(120, 66, 80), C(40, 40, 70)
	-- звезда из пяти раскрытых листовок с сине-чёрными семенами
part(m, CYL, V3(3, 2.6, 2.6), CFrame.new(0, 2.5, 0) * CFrame.Angles(0, 0, rad(90)), C(110, 150, 90))
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		local lf = CFrame.new(0, 4.2, 0) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 2.6, -3.4) * CFrame.Angles(rad(-42), 0, 0)
		part(m, BALL, V3(4.4, 3.0, 9), lf, (i % 2 == 0) and FOL or FOL_D)
		part(m, BALL, V3(2.6, 1.6, 6.4), lf * CFrame.new(0, 1.2, 0), C(230, 120, 140))
		for k = 1, 3 do
			part(m, BALL, V3(1.9, 1.9, 1.9), lf * CFrame.new((k % 2 == 0) and 0.7 or -0.7, 2.2, -2.6 + k * 1.6), SEED)
			part(m, BALL, V3(0.6, 0.4, 0.6), lf * CFrame.new((k % 2 == 0) and 0.4 or -1.0, 3.0, -2.9 + k * 1.6), C(120, 120, 160))
		end
	end
	part(m, BALL, V3(3.6, 2.4, 3.6), CFrame.new(0, 6.6, 0), FOL_D)
	T.pebbles(m, 0.5, 3, 5, 5.6, PEB, 1.6)
end

function Sakura.seeds.LotusSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local POD, POD_D, SEED = C(120, 160, 80), C(90, 130, 66), C(70, 50, 40)
	-- коробочка лотоса: воронка с ячейками, в ячейках семена; стебель с пупырышками
	local p0, p1 = V3(0, 1, 0), V3(0.8, 7.5, 0)
	T.cyl(m, p0, p1, 1.8, POD_D, 0.5)
	for i = 1, many(6, 3) do
		part(m, BALL, V3(0.8, 0.6, 0.8), CFrame.new(p0:Lerp(p1, i / 7) + V3(math.cos(i * 2) * 1.0, 0, math.sin(i * 2) * 1.0)), POD)
	end
	local cf = CFrame.new(p1 + V3(0, 3.4, 0)) * CFrame.Angles(rad(-10), 0, rad(6))
	part(m, BALL, V3(11, 7, 11), cf, POD)
part(m, CYL, V3(1.4, 9.6, 9.6), cf * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, rad(90)), POD_D)
	for i = 1, many(9, 6) do
		local a = i / 9 * math.pi * 2
		local r = (i % 3 == 0) and 0 or 3.0
		local hp = cf * CFrame.new(math.cos(a) * r, 3.8, math.sin(a) * r)
part(m, CYL, V3(0.8, 2.4, 2.4), hp * CFrame.Angles(0, 0, rad(90)), C(60, 90, 50))
		part(m, BALL, V3(1.8, 1.8, 1.8), hp * CFrame.new(0, 0.5, 0), SEED)
	end
	part(m, BALL, V3(4, 0.8, 6), CFrame.new(-5, 1.4, 2) * CFrame.Angles(0, rad(30), 0), POD)
	part(m, BALL, V3(1.6, 0.5, 1.4), CFrame.new(-5.2, 1.8, 2.4), C(200, 230, 255))
end

function Sakura.seeds.BonsaiSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local CONE, CONE_D, CONE_L = C(150, 104, 66), C(110, 76, 48), C(196, 150, 100)
	-- шишка стоймя с чешуями по спирали, иголки, шишка поменьше лежит
	local cf = CFrame.new(0, 7.4, 0) * CFrame.Angles(rad(4), 0, rad(-6))
	part(m, BALL, V3(8.6, 13, 8.6), cf, CONE_D)
	for i = 1, many(22, 10) do
		local t = i / 22
		local a = t * math.pi * 6
		local rr = 4.3 * math.sqrt(math.max(0.05, 1 - ((t - 0.5) * 2) ^ 2))
		local y = -6 + t * 12
		local sf = cf * CFrame.new(math.cos(a) * rr, y, math.sin(a) * rr) * CFrame.Angles(0, -a, 0) * CFrame.Angles(rad(-35), 0, 0)
		part(m, BALL, V3(2.6, 1.0, 2.6), sf, (i % 2 == 0) and CONE or CONE_L)
	end
	part(m, BALL, V3(2.4, 2.2, 2.4), cf * CFrame.new(0, 6.6, 0), CONE)
	for i = 1, many(6, 3) do
		local a = i * 1.05
		part(m, BALL, V3(0.5, 5, 0.5), CFrame.new(math.cos(a) * 5, 2.6, math.sin(a) * 5) * CFrame.Angles(0, -a, rad(35)), C(60, 120, 70))
	end
	local lf = CFrame.new(5.2, 2.2, 3) * CFrame.Angles(0, rad(30), rad(80))
	part(m, BALL, V3(4, 6, 4), lf, CONE_D)
	for i = 1, many(8, 4) do
		local a = i * 0.8
		part(m, BALL, V3(1.6, 0.7, 1.6), lf * CFrame.new(math.cos(a) * 1.9, -2.5 + i * 0.6, math.sin(a) * 1.9) * CFrame.Angles(0, -a, 0) * CFrame.Angles(rad(-30), 0, 0), CONE)
	end
end

function Sakura.seeds.GoldenSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local GD, GD_D, GD_L = C(255, 200, 70), C(220, 160, 40), C(255, 236, 150)
	-- золотой бутон на золотой веточке с биркой, светится, лепестки золота у подножия
	local p0, p1 = V3(-3, 1.2, 0), V3(0, 7, 0.4)
	T.cyl(m, p0, p1, 1.6, GD_D, 0.5)
	part(m, BALL, V3(4.8, 6.4, 4.8), CFrame.new(p1 + V3(0, 3, 0)), GD)
	part(m, BALL, V3(2.8, 3.6, 2.8), CFrame.new(p1 + V3(0, 6.2, 0)), GD_L)
	for i = 1, 5 do
		local a = i * 1.26
		part(m, BALL, V3(2.4, 4.4, 1.4), CFrame.new(p1 + V3(0, 2.4, 0)) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -2.4) * CFrame.Angles(rad(-25), 0, 0), GD_D)
	end
	local g = part(m, BALL, V3(2.0, 2.0, 2.0), CFrame.new(p1 + V3(0, 7.6, 0)), GD_L, T.NEON)
	g.Transparency = 0.15
	-- бирка на верёвочке
	T.cyl(m, p1, p1 + V3(2.6, -2, 1.6), 0.3, C(200, 60, 60), 0.2)
	part(m, T.BLOCK, V3(3.2, 2.0, 0.4), CFrame.new(p1 + V3(3.6, -3, 2.2)) * CFrame.Angles(rad(10), rad(-30), rad(8)), C(250, 240, 220))
	part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(p1 + V3(2.8, -2.3, 1.9)), C(200, 60, 60))
	for i = 1, many(6, 3) do
		local a = i * 1.05 + 0.3
		part(m, BALL, V3(1.6, 0.4, 1.3), CFrame.new(math.cos(a) * 4.8, 1.0, math.sin(a) * 4.8) * CFrame.Angles(0, a, 0), (i % 2 == 0) and GD or GD_L)
	end
	for i = 1, many(5, 3) do
		local a = i * 1.26 + 0.6
		local s = part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(math.cos(a) * 5, 8 + (i % 3) * 3, math.sin(a) * 5), GD_L, T.NEON)
		s.Transparency = 0.2
	end
end


-- ПТИЧКА на раме f (клюв по −Z рамы)
local function bird(m, f, s, col, colL)
	s = s or 1
	part(m, BALL, V3(2.2 * s, 2.0 * s, 3.0 * s), f, col)
	part(m, BALL, V3(1.6 * s, 1.6 * s, 1.6 * s), f * CFrame.new(0, 1.3 * s, -1.4 * s), col)
	part(m, BALL, V3(1.4 * s, 1.2 * s, 1.8 * s), f * CFrame.new(0, -0.3 * s, 0.2 * s), colL)
	part(m, BALL, V3(0.5 * s, 0.4 * s, 1.0 * s), f * CFrame.new(0, 1.2 * s, -2.5 * s), C(255, 190, 60))
	part(m, BALL, V3(1.2 * s, 0.5 * s, 2.4 * s), f * CFrame.new(0, 0.6 * s, 2.2 * s) * CFrame.Angles(rad(15), 0, 0), col)
	for k = -1, 1, 2 do
		part(m, BALL, V3(0.4 * s, 0.4 * s, 0.4 * s), f * CFrame.new(k * 0.55 * s, 1.5 * s, -2.0 * s), T.INK)
		part(m, BALL, V3(0.6 * s, 1.4 * s, 2.2 * s), f * CFrame.new(k * 1.1 * s, 0.4 * s, 0.2 * s) * CFrame.Angles(0, 0, k * rad(-20)), colL)
	end
end

-- расчёсанный гравий: стопка дисков кольцами (сверху — круги, с земли —
-- ровный гравий) вокруг точки
local function rakedRings(m, at, r, n)
	for k = 1, many(n, 3) do
		local rr = r * (1 - (k - 1) / n)
		part(m, CYL, V3(0.22, rr * 2, rr * 2), CFrame.new(at + V3(0, 0.05 * k, 0)) * CFrame.Angles(0, 0, rad(90)), (k % 2 == 0) and GRAV_D or GRAV)
	end
end

-- шаговые камни дорожкой от подножия наружу
local function steppingStones(m, G, a0, n)
	for k = 1, many(n, 2) do
		local a = a0 + (k % 2) * 0.12 - 0.06
		local r = 4 + k * 2.2
		part(m, BALL, V3(2.6 + (k % 2) * 0.6, 0.7, 2.2), CFrame.new(math.cos(a) * r, G + 0.3, math.sin(a) * r) * CFrame.Angles(0, -a + k, 0), (k % 2 == 0) and T.ROCK or C(128, 138, 178))
	end
end

-- подножие сакуры: мох подушками, гравий кольцами, лепестки, камешки,
-- травинки, росинки — общее у всех
local function floor(m, G, petalA, petalB, seed)
	petalsOnGround(m, G, 10, 4.5, 8.6, petalA, petalB, seed)
	T.pebbles(m, G, 5, 6.5, 8.5, PEB, seed + 0.4)
	T.tufts(m, G, 3, 6.5, 8.4, MOSS_D, C(160, 210, 120), seed + 1.1)
	for i = 1, many(3, 2) do
		local a = seed + i * 2.1
		T.moss(m, V3(math.cos(a) * 7, G, math.sin(a) * 7), 4.2 + (i % 2), MOSS, MOSS_D, seed * 10 + i)
	end
	rakedRings(m, V3(math.cos(seed + 1) * 6.4, G, math.sin(seed + 1) * 6.4), 3.2, 5)
	for i = 1, many(3, 2) do
		local a = seed + 0.5 + i * 2.4
		T.dew(m, CFrame.new(math.cos(a) * 5.4, G + 0.5, math.sin(a) * 5.4), 1.0)
	end
end

-- цветок сакуры/сливы по коже кроны с бутоном
local function blossoms(m, c, skin, n, col, colL, seed, size)
	local r = Random.new(seed)
	size = size or 2.4
	for i = 1, many(n, math.floor(n * 0.5)) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.3, 1.2)
		local dir = T.dir(a, e)
		local at = c + dir * (skin(dir) - 0.3)
		T.flower(m, T.faceAlong(at, dir), 5, size, size * 0.75, col, colL, size * 0.38, C(255, 220, 120), 12)
		if i % 2 == 0 then
			local a2, e2 = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.2, 1.1)
			local d2 = T.dir(a2, e2)
			local at2 = c + d2 * (skin(d2) - 0.2)
			part(m, BALL, V3(1.2, 1.7, 1.2), CFrame.new(at2 + d2 * 0.6), col)
			part(m, BALL, V3(0.7, 0.9, 0.7), CFrame.new(at2 + d2 * 1.4), colL)
		end
	end
end

-- лепестки в воздухе вокруг дерева
local function petalsInAir(m, G, n, colA, colB, seed)
	for i = 1, many(n, math.floor(n * 0.5)) do
		local a = i * 0.65 + seed
		local pt = part(m, BALL, V3(1.4, 0.4, 1.1), CFrame.new(math.cos(a) * (9 + (i % 3) * 3), G + 4 + (i % 4) * 6, math.sin(a) * (9 + (i % 3) * 3)) * CFrame.Angles(rad(20), a, 0), (i % 2 == 0) and colA or colB)
		pt.Transparency = 0.1
	end
end

-- СЛИВА (ume): низкий кряжистый ствол, ветви ЗИГЗАГОМ вширь и вверх, цветы
-- гроздьями прямо на ветках, листвы почти нет — крона из семи малых пуфов
-- на концах ветвей, сливы висят под ними. Силуэт широкий и ломаный,
-- в отличие от круглого зонта сакуры и ярусов клёна.
function Sakura.plants.PlumBlossom(m)
	local G = T.mound(m, 9.5, MOSS, MOSS_D)
	local WH, WH_D, WH_L = C(250, 236, 244), C(240, 210, 226), C(255, 248, 250)
	local BL = C(255, 255, 255)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(4), 0, rad(-9))
	local top = T.trunk(m, base, 11, 7.4, BARK, BARK_D, 4)
	for i = 1, many(5, 3) do
		local a = i * 1.26 + 0.2
		T.cyl(m, base.Position + V3(0, 1, 0), base.Position + V3(math.cos(a) * 6, -0.3, math.sin(a) * 6), 2.4, BARK_D, 0.4)
		part(m, BALL, V3(2.8, 1.4, 2.8), CFrame.new(base.Position + V3(math.cos(a) * 6, -0.2, math.sin(a) * 6)), BARK)
	end
	part(m, BALL, V3(4, 3.6, 2), base * CFrame.new(-2.6, 6, 2.4), MOSS)
	part(m, BALL, V3(3, 2.6, 1.8), base * CFrame.new(2.8, 4, -2), MOSS_D)
	-- пять главных ветвей зигзагом, у каждой два колена и сучки
	local puffs = {}
	local arms = { { 1, 0.2, 1.0 }, { -0.9, 0.5, 0.9 }, { 0.3, -1, 0.85 }, { -0.5, -0.8, 0.8 }, { 0.8, 0.9, 0.7 } }
	for i, s in ipairs(arms) do
		local d = V3(s[1], 0, s[2]).Unit
		local side = V3(-d.Z, 0, d.X)
		local p0 = top - V3(0, 1.5, 0)
		local p1 = p0 + d * 7 * s[3] + V3(0, 5 * s[3], 0) + side * 2
		local p2 = p1 + d * 6 * s[3] + V3(0, 2 * s[3], 0) - side * 3
		local p3 = p2 + d * 4 * s[3] + V3(0, 4 * s[3], 0) + side * 1.5
		T.rope(m, { p0, p1, p2, p3 }, 3.2 * s[3], 1.4 * s[3], BARK, BARK_D)
		part(m, BALL, V3(3, 3, 3), CFrame.new(p1), BARK)
		part(m, BALL, V3(2.4, 2.4, 2.4), CFrame.new(p2), BARK_D)
		-- сучок вбок с бутонами на голой ветке
		local tw = p2 + side * 4 * s[3] + V3(0, 2.5, 0)
		T.cyl(m, p2, tw, 1.0, BARK_D, 0.3)
		for k = 1, 3 do
			local at = p1:Lerp(p2, k / 4) + V3(0, 1.0, 0)
			T.flower(m, CFrame.new(at) * CFrame.Angles(rad(-20), i + k, 0), 5, 2.0, 1.5, WH, WH_L, 0.8, C(255, 220, 120), 10)
		end
		T.flower(m, CFrame.new(tw) * CFrame.Angles(rad(-30), i, 0), 5, 2.2, 1.6, WH, WH_L, 0.9, C(255, 220, 120), 10)
		part(m, BALL, V3(1.2, 1.7, 1.2), CFrame.new(tw + side * 0.8 + V3(0, 0.8, 0)), WH_D)
		table.insert(puffs, { p3, 9 + i * 0.6 })
		table.insert(puffs, { p2 - side * 1 + V3(0, 3, 0), 6.5 })
	end
	table.insert(puffs, { top + V3(0, 6, 0), 8 })
	-- пуфы цветов на концах: малые массы, каждая со своими цветами
	for i, pf in ipairs(puffs) do
		local c, d = pf[1], pf[2]
		local skin = T.crown(m, c, {
			{ 0, 0, 0, d * 1.4, d * 0.9, d * 1.3, WH },
			{ d * 0.4, d * 0.25, d * 0.3, d * 0.9, d * 0.6, d * 0.8, WH_L },
			{ -d * 0.4, d * 0.1, -d * 0.3, d * 0.8, d * 0.55, d * 0.8, WH_D },
		}, 0, 0)
		blossoms(m, c, skin, 6, BL, WH_D, 30 + i, 2.2)
		-- сливы под пуфом
		if i % 2 == 1 then
			local dir = T.dir(i * 1.3, -0.6)
			local at = T.hangFruit(m, c, skin, dir, 2.8, 3.0, C(120, 50, 110), C(180, 110, 170), BARK_D)
			part(m, BALL, V3(1.1, 0.4, 2.0), CFrame.new(at + V3(0.7, 1.4, 0.3)) * CFrame.Angles(0, i, rad(-30)), C(110, 170, 80))
		end
	end
	petalsInAir(m, G, 10, BL, WH_D, 31)
	bird(m, CFrame.new(puffs[1][1] + V3(-2, 5.4, 2)) * CFrame.Angles(0, rad(120), 0), 1.0, C(120, 140, 200), C(230, 236, 250))
	floor(m, G, WH, WH_D, 0.7)
	stoneLantern(m, V3(8, G, 4), 0.6)
	steppingStones(m, G, 3.9, 3)
	T.ladybug(m, CFrame.new(V3(-6.4, G + 0.8, 5.2)) * CFrame.Angles(0, rad(30), 0), 1.0)
end

-- САКУРА: высокий ствол, крона широким плоским зонтом из розовых масс,
-- с кромки свисают плакучие гроздья цветов, лепестки сыплются
function Sakura.plants.SakuraTree(m)
	local G = T.mound(m, 9.5, MOSS, MOSS_D)
	local BL = C(255, 180, 210)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(2), 0, rad(-3))
	local top = T.trunk(m, base, 26, 6, BARK, BARK_D, 5)
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.4
		T.cyl(m, base.Position + V3(0, 1, 0), base.Position + V3(math.cos(a) * 5, -0.3, math.sin(a) * 5), 2.0, BARK_D, 0.4)
	end
	for i = 1, many(3, 2) do
		part(m, BALL, V3(3.6, 4.4, 1.8), base * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, 3 + i * 3, -2.9), (i % 2 == 0) and MOSS or MOSS_D)
	end
	for i, s in ipairs({ { 1, 0.4 }, { -1, -0.5 }, { 0.2, -1 }, { -0.5, 0.9 }, { 0.9, -0.7 }, { -0.9, 0.1 } }) do
		local to = top + V3(s[1] * 12, 4, s[2] * 12)
		T.limb(m, top - V3(0, 2, 0), to, 3.0, BARK_D)
		T.limb(m, to, to + V3(s[1] * 4, 3, s[2] * 4), 1.8, BARK_D)
		if i % 2 == 0 then
			part(m, BALL, V3(2.6, 1.6, 2.2), CFrame.new((top - V3(0, 2, 0)):Lerp(to, 0.6) + V3(0, 1.4, 0)), MOSS)
		end
	end
	local cy = top.Y + 6
	local skin = T.crown(m, V3(0, cy, 0), {
		{ 0, 0, 0, 40, 16, 38, PK },
		{ 13, 3, 8, 24, 12, 22, PK_L },
		{ -14, 2, -6, 24, 12, 22, PK_D },
		{ 3, -2, -16, 22, 11, 20, PK },
		{ -2, 6, 3, 24, 11, 22, PK_L },
		{ 9, -1, 15, 20, 11, 18, PK_D },
		{ -8, 4, 12, 18, 10, 16, PK },
	}, 40, 4.6, PK_L, PK_D, 42)
	blossoms(m, V3(0, cy, 0), skin, 34, BL, PK_L, 42, 2.4)
	-- плакучие гроздья с кромки зонта
	local r = Random.new(43)
	for i = 1, many(16, 8) do
		local a = i / 16 * math.pi * 2 + r:NextNumber(-0.15, 0.15)
		local dir = T.dir(a, -0.05)
		local from = V3(0, cy, 0) + dir * (skin(dir) - 0.8)
		local len = 5 + r:NextNumber(0, 5)
		T.cyl(m, from, from + V3(dir.X * 1.5, -len, dir.Z * 1.5), 0.5, BARK_D, 0.2)
		for k = 0, math.floor(len / 1.6) do
			local at = from + V3(dir.X * 1.5 * k / (len / 1.6), -k * 1.6 - 0.6, dir.Z * 1.5 * k / (len / 1.6))
			part(m, BALL, V3(2.0, 1.6, 2.0), CFrame.new(at + V3(math.cos(k * 2.1) * 0.6, 0, math.sin(k * 2.1) * 0.6)), (k % 2 == 0) and PK or PK_L)
		end
		T.flower(m, CFrame.new(from + V3(dir.X * 1.5, -len - 1.2, dir.Z * 1.5)) * CFrame.Angles(rad(180), i, 0), 5, 1.8, 1.4, BL, PK_L, 0.7, C(255, 220, 120), 10)
	end
	petalsInAir(m, G, 14, PK, PK_L, 44)
	floor(m, G, PK, PK_L, 1.1)
	T.butterfly(m, V3(-14, G + 30, 8), rad(60), PK_L, PK)
	T.butterfly(m, V3(12, G + 22, 10), rad(-40), PK_L, C(255, 220, 230))
	stoneLantern(m, V3(-8, G, 5), 0.6)
	steppingStones(m, G, 0.9, 3)
	bird(m, CFrame.new(top + V3(-11, 7, 3)) * CFrame.Angles(0, rad(60), 0), 1.0, C(240, 200, 210), C(255, 240, 246))
end

-- КЛЁН: японский момидзи — тонкий ствол с изгибом, ветви разведены
-- вширь, листва ЧЕТЫРЬМЯ ПЛОСКИМИ ЯРУСАМИ (лепёшки со сдвигом, каждая
-- ниже — шире), по ярусам звёзды-листья трёх тонов, крылатки, листопад
function Sakura.plants.MapleTree(m)
	local G = T.mound(m, 9.5, MOSS, MOSS_D)
	local RD, RD_D, OR, YL = C(230, 80, 60), C(190, 50, 50), C(255, 150, 60), C(255, 200, 80)
	local pts = { V3(0, G - 1, 0), V3(-1.5, G + 7, 0.5), V3(1.5, G + 14, -0.5), V3(0, G + 21, 0.5) }
	T.rope(m, pts, 6, 3.2, BARK, BARK_D)
	part(m, BALL, V3(9, 3.4, 9), CFrame.new(pts[1] + V3(0, 0.8, 0)), BARK)
	for i = 1, many(5, 3) do
		local a = i * 1.26 + 0.9
		T.cyl(m, pts[1] + V3(0, 1, 0), pts[1] + V3(math.cos(a) * 5.4, -0.3, math.sin(a) * 5.4), 2.0, BARK_D, 0.4)
	end
	for i = 1, many(4, 2) do
		part(m, BALL, V3(3, 1.4, 1.6), CFrame.new(pts[math.min(3, i)] + V3(math.cos(i * 1.7) * 2.6, 1, math.sin(i * 1.7) * 2.6)) * CFrame.Angles(0, -i * 1.7, rad(-18)), (i % 2 == 0) and MOSS or BARK_D)
	end
	local tiers = { { pts[2] + V3(0, 2, 0), 34, 7, 4.4 }, { pts[3] + V3(2, 1, 1), 28, 6, 3.6 }, { pts[3] + V3(-3, 6, -2), 22, 5.5, 3.0 }, { pts[4] + V3(0, 3, 0), 15, 5, 2.4 } }
	local function leafStar(lf, col, s)
		for k = 0, 4 do
			part(m, BALL, V3(1.4 * s, 0.5, 3.2 * s), lf * CFrame.Angles(0, k * 1.26, 0) * CFrame.new(0, 0, -1.5 * s), col)
			if k % 2 == 0 then
				part(m, BALL, V3(0.3, 0.4, 2.4 * s), lf * CFrame.Angles(0, k * 1.26, 0) * CFrame.new(0, 0.2, -1.5 * s), (col == RD) and OR or RD)
			end
		end
		part(m, BALL, V3(0.9 * s, 0.6, 0.9 * s), lf * CFrame.new(0, 0.1, 0), C(140, 90, 60))
	end
	for ti, tr in ipairs(tiers) do
		local c, w, h = tr[1], tr[2], tr[3]
		-- ветви от ствола к ярусу
		for k = 1, many(5, 3) do
			local a = k * 1.26 + ti
			local to = c + V3(math.cos(a) * w * 0.4, -h * 0.2, math.sin(a) * w * 0.4)
			T.limb(m, pts[math.min(4, ti + 1)] - V3(0, 1, 0), to, 1.8 - ti * 0.2, BARK_D)
			T.cyl(m, to, to + V3(math.cos(a + 0.5) * 3, 1, math.sin(a + 0.5) * 3), 0.9, BARK_D, 0.3)
		end
		local tone = (ti % 3 == 1) and RD or ((ti % 3 == 2) and OR or RD_D)
		local skin = T.crown(m, c, {
			{ 0, 0, 0, w, h, w * 0.92, tone },
			{ w * 0.3, h * 0.2, w * 0.2, w * 0.6, h * 0.8, w * 0.55, (tone == RD) and OR or RD },
			{ -w * 0.32, h * 0.15, -w * 0.2, w * 0.55, h * 0.75, w * 0.5, RD_D },
			{ 0, -h * 0.25, 0, w * 0.85, h * 0.5, w * 0.8, RD_D },
		}, 0, 0)
		local r = Random.new(60 + ti)
		for i = 1, many(14 - ti * 2, 6) do
			local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(0.1, 1.3)
			local dir = T.dir(a, e)
			local at = c + dir * (skin(dir) - 0.3)
			local col = (i % 3 == 0) and OR or ((i % 3 == 1) and RD or YL)
			leafStar(T.faceAlong(at, dir) * CFrame.Angles(0, r:NextNumber(0, math.pi), 0), col, tr[4] * 0.32 + 0.5)
		end
		-- листья по кромке яруса свисают
		for i = 1, many(10, 5) do
			local a = i / 10 * math.pi * 2 + ti
			local at = c + V3(math.cos(a) * w * 0.5, -h * 0.2, math.sin(a) * w * 0.46)
			leafStar(CFrame.new(at) * CFrame.Angles(rad(-60), -a, 0), (i % 2 == 0) and RD or OR, 1.0)
		end
		-- крылатки-«носики» под ярусом
		if ti <= 2 then
			for i = 1, many(4, 2) do
				local a = i * 1.57 + ti
				local at = c + V3(math.cos(a) * w * 0.3, -h * 0.5, math.sin(a) * w * 0.3)
				T.cyl(m, at + V3(0, 1, 0), at - V3(0, 2, 0), 0.3, BARK_D, 0.2)
				for s = -1, 1, 2 do
					part(m, BALL, V3(1.0, 0.3, 3.4), CFrame.new(at + V3(s * 1.3, -2.8, 0)) * CFrame.Angles(0, 0, s * rad(-35)), C(230, 190, 120))
				end
				part(m, BALL, V3(1.0, 0.9, 1.0), CFrame.new(at - V3(0, 2.4, 0)), C(150, 100, 60))
			end
		end
	end
	petalsInAir(m, G, 10, OR, RD, 61)
	floor(m, G, OR, RD, 1.9)
	T.litter(m, G, 10, 4, 8.6, { OR, RD, YL }, 2.3, 3.0)
	steppingStones(m, G, 2.2, 3)
	bird(m, CFrame.new(tiers[2][1] + V3(9, 4, 4)) * CFrame.Angles(0, rad(140), 0), 1.0, C(120, 90, 70), C(230, 200, 150))
	T.snail(m, CFrame.new(6.4, G + 0.6, 6.8) * CFrame.Angles(0, rad(-30), 0), 0.9)
end

function Sakura.plants.Wisteria(m)
	local G = T.mound(m, 10, MOSS, MOSS_D)
	local WS, WS_L, LV, LV_L = C(170, 130, 220), C(200, 170, 240), C(90, 160, 80), C(130, 200, 110)
	local WOOD, WOOD_D = C(190, 150, 100), C(150, 108, 70)
	-- пергола: четыре столба на каменных подошвах с кольцами, две балки,
	-- поперечины, фонарь под балкой
	for i, o in ipairs({ { -8, -6 }, { 8, -6 }, { -8, 6 }, { 8, 6 } }) do
		part(m, BALL, V3(4.4, 2, 4.4), CFrame.new(o[1], G + 0.6, o[2]), GRAV)
		part(m, BALL, V3(3.2, 1.2, 3.2), CFrame.new(o[1], G + 1.4, o[2]), GRAV_D)
		part(m, CYL, V3(22, 2.2, 2.2), CFrame.new(o[1], G + 11, o[2]) * CFrame.Angles(0, 0, rad(90)), WOOD)
		part(m, CYL, V3(0.6, 2.6, 2.6), CFrame.new(o[1], G + 6 + (i % 2) * 8, o[2]) * CFrame.Angles(0, 0, rad(90)), WOOD_D)
		part(m, BALL, V3(2.8, 1.0, 2.8), CFrame.new(o[1], G + 22.2, o[2]), WOOD_D)
	end
	for _, z in ipairs({ -6, 6 }) do
		part(m, CYL, V3(20, 2.0, 2.0), CFrame.new(0, G + 22, z), WOOD_D)
	end
	for i = 0, 4 do
		part(m, CYL, V3(16, 1.6, 1.6), CFrame.new(-8 + i * 4, G + 23.4, 0) * CFrame.Angles(0, rad(90), 0), WOOD)
	end
	-- фонарик-бумажный под балкой
	local lf = CFrame.new(0, G + 18, 0)
	T.cyl(m, V3(0, G + 23, 0), V3(0, G + 20.4, 0), 0.3, C(200, 60, 60), 0.2)
	part(m, BALL, V3(3.4, 4.2, 3.4), lf, C(255, 230, 160))
	part(m, CYL, V3(0.5, 3.0, 3.0), lf * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, rad(90)), C(200, 60, 60))
	part(m, CYL, V3(0.5, 3.0, 3.0), lf * CFrame.new(0, -2.2, 0) * CFrame.Angles(0, 0, rad(90)), C(200, 60, 60))
	local lg = part(m, BALL, V3(1.4, 1.4, 1.4), lf, C(255, 240, 200), T.NEON)
	lg.Transparency = 0.2
	-- лоза по столбам и по балкам, листья вдоль лозы, листва сверху
	for _, o in ipairs({ { -8, -6 }, { 8, 6 }, { 8, -6 } }) do
		local prev = V3(o[1] + 1.2, G + 0.5, o[2])
		for i = 1, 8 do
			local t = i / 8
			local a = t * math.pi * 2.6
			local nxt = V3(o[1] + math.cos(a) * 1.6, G + 0.5 + t * 21, o[2] + math.sin(a) * 1.6)
			T.cyl(m, prev, nxt, 1.1, (i % 2 == 0) and LV or LV_L, 0.4)
			if i % 2 == 0 then
				part(m, BALL, V3(1.6, 0.5, 2.8), CFrame.new(nxt + V3(math.cos(a) * 1.4, 0, math.sin(a) * 1.4)) * CFrame.Angles(0, -a, rad(-30)), LV_L)
			end
			prev = nxt
		end
	end
	for i = 1, many(20, 10) do
		local x = -9 + (i % 5) * 4.5
		local z = -7 + (math.floor(i / 5) % 4) * 4.6
		part(m, BALL, V3(6, 2.4, 5), CFrame.new(x, G + 24.6, z) * CFrame.Angles(0, i, 0), (i % 2 == 0) and LV or LV_L)
		part(m, BALL, V3(1.6, 0.6, 3.6), CFrame.new(x + 1, G + 25.6, z - 1) * CFrame.Angles(0, i * 1.3, rad(15)), LV_L)
		part(m, BALL, V3(1.2, 0.5, 2.8), CFrame.new(x - 1.4, G + 25.4, z + 1.2) * CFrame.Angles(0, i * 0.7, rad(-12)), LV)
	end
	-- кисти цветов свисают с поперечин: цепочки шаров с крапинкой, книзу мельче
	local nk = many(13, 7)
	for i = 1, nk do
		local x = -8 + (i % 5) * 4 + (i % 2) * 1.4
		local z = -5 + (math.floor(i / 5) % 3) * 5 + (i % 3) * 0.8
		local len = 8 + (i % 3) * 3
		T.cyl(m, V3(x, G + 23, z), V3(x, G + 23 - len, z), 0.5, LV, 0.2)
		for k = 0, math.floor(len / 1.4) do
			local t = k / (len / 1.4)
			local d = 2.6 * (1 - t * 0.55)
			local at = V3(x + math.cos(k * 2.1) * 0.9, G + 23 - k * 1.4, z + math.sin(k * 2.1) * 0.9)
			part(m, BALL, V3(d, d * 0.8, d), CFrame.new(at), (k % 2 == 0) and WS or WS_L)
			part(m, BALL, V3(d * 0.35, d * 0.25, d * 0.35), CFrame.new(at + V3(-d * 0.2, d * 0.28, -d * 0.2)), C(240, 230, 250))
		end
		part(m, BALL, V3(1.2, 1.4, 1.2), CFrame.new(x, G + 23 - len - 0.6, z), C(240, 230, 250))
	end
	floor(m, G, WS, WS_L, 0.5)
	T.bee(m, V3(3, G + 14, 4), rad(20))
	T.bee(m, V3(-5, G + 10, -3), rad(-60))
	steppingStones(m, G, 1.6, 3)
end

function Sakura.plants.Peony(m)
	local G = T.mound(m, 9, MOSS, MOSS_D)
	local PN, PN_D, PN_L = C(240, 90, 130), C(210, 60, 110), C(255, 160, 190)
	local LV, LV_L = C(70, 150, 80), C(110, 190, 110)
	-- куст: листья резные у земли в два яруса, стебли с узлами и листьями,
	-- четыре крупных пиона (один лицом к зрителю), бутоны, муравей
	part(m, BALL, V3(12, 6, 12), CFrame.new(0, G + 2.4, 0), LV)
	T.rosette(m, V3(0, G + 1, 0), 10, 10, 4, LV, LV_L, rad(-18), 0.3, true)
	T.rosette(m, V3(0, G + 2.6, 0), 8, 7, 3, LV_L, LV, rad(-32), 0.8, true)
	local heads = { { V3(0, G + 20, 2), rad(90), rad(45), 1.35 }, { V3(7, G + 15, -3), rad(-20), rad(50), 1.0 }, { V3(-7, G + 14, -2), rad(200), rad(50), 0.95 }, { V3(2, G + 12, -8), rad(280), rad(55), 0.8 } }
	for i, h in ipairs(heads) do
		local base = V3(h[1].X * 0.3, G + 2, h[1].Z * 0.3)
		T.cyl(m, base, h[1], 1.2 * h[4], LV, 0.5)
		for k = 1, 2 do
			local at = base:Lerp(h[1], k / 3)
			part(m, BALL, V3(1.6 * h[4], 1.2, 1.6 * h[4]), CFrame.new(at), LV_L)
			local lf = CFrame.new(at) * CFrame.Angles(0, i + k * 2, rad(-25))
			part(m, BALL, V3(3.2, 0.7, 5), lf * CFrame.new(0, 0, -2.5), (k % 2 == 0) and LV_L or LV)
			part(m, BALL, V3(0.4, 0.5, 4), lf * CFrame.new(0, 0.3, -2.5), (k % 2 == 0) and LV or LV_L)
		end
		local face = T.face(h[1], h[2], h[3])
		T.flower(m, face, 9, 6 * h[4], 4.4 * h[4], PN, PN_L, 0, nil, 14, 3)
		part(m, BALL, V3(5 * h[4], 3.6 * h[4], 5 * h[4]), face * CFrame.new(0, 0.8 * h[4], 0), PN_D)
		part(m, BALL, V3(3 * h[4], 2.4 * h[4], 3 * h[4]), face * CFrame.new(0, 2.2 * h[4], 0), PN_L)
		for k = 1, many(10, 5) do
			part(m, BALL, V3(0.8, 0.8, 0.8), face * CFrame.new(math.cos(k * 0.63) * 1.6 * h[4], 3.2 * h[4], math.sin(k * 0.63) * 1.6 * h[4]), C(255, 220, 100))
			part(m, BALL, V3(0.25, 1.0, 0.25), face * CFrame.new(math.cos(k * 0.63) * 1.6 * h[4], 2.7 * h[4], math.sin(k * 0.63) * 1.6 * h[4]), C(255, 240, 180))
		end
		-- чашечка под цветком
		for k = 1, 5 do
			part(m, BALL, V3(1.8, 0.6, 3.2), face * CFrame.Angles(0, k * 1.26, 0) * CFrame.new(0, -0.8, -2.2 * h[4]) * CFrame.Angles(rad(-20), 0, 0), LV)
		end
	end
	-- бутоны с чашелистиками
	for i = 1, 4 do
		local a = i * 1.57 + 0.5
		local p = V3(math.cos(a) * 5.5, G + 9 + i, math.sin(a) * 5.5)
		T.cyl(m, V3(math.cos(a) * 2, G + 2, math.sin(a) * 2), p, 0.9, LV, 0.4)
		part(m, BALL, V3(3, 3.6, 3), CFrame.new(p), PN_D)
		part(m, BALL, V3(1.8, 2.4, 1.8), CFrame.new(p + V3(0, 1.4, 0)), PN_L)
		for k = 1, 4 do
			part(m, BALL, V3(1.2, 2.6, 0.8), CFrame.new(p - V3(0, 0.8, 0)) * CFrame.Angles(0, k * 1.57, 0) * CFrame.new(0, 0, -1.4) * CFrame.Angles(rad(-20), 0, 0), LV_L)
		end
	end
	floor(m, G, PN_L, PN, 0.7)
	T.butterfly(m, V3(-6, G + 22, 6), rad(30), C(255, 240, 150), C(255, 200, 90))
	T.ladybug(m, CFrame.new(V3(6.2, G + 4.6, 4.2)) * CFrame.Angles(rad(-20), rad(40), 0), 1.0)
	T.bee(m, V3(4, G + 24, 5), rad(-30))
end

function Sakura.plants.Lotus(m)
	-- пруд и есть растение: чаша воды с кругами, кувшинки, три лотоса,
	-- камыш, карпы, стрекоза, лягушка
	local G = T.mound(m, 12, GRAV, GRAV_D)
	local WATER = C(96, 190, 230)
	local w = part(m, CYL, V3(1.6, 24, 24), CFrame.new(0, G + 0.6, 0) * CFrame.Angles(0, 0, rad(90)), WATER)
	w.Transparency = 0.3
	for k = 1, many(3, 2) do
		local ring = part(m, CYL, V3(0.2, 5 + k * 3.6, 5 + k * 3.6), CFrame.new(3, G + 1.45 + k * 0.02, -2) * CFrame.Angles(0, 0, rad(90)), C(200, 236, 255))
		ring.Transparency = 0.45
	end
	for i = 1, many(14, 7) do
		local a = i / 14 * math.pi * 2
		local pf = CFrame.new(math.cos(a) * 11.6, G + 1.2, math.sin(a) * 11.6) * CFrame.Angles(0, -a, 0)
		part(m, BALL, V3(4.4, 2.4, 3.6), pf, PEB[(i % 3) + 1])
		if i % 3 == 0 then
			T.moss(m, pf.Position + V3(0, 1, 0), 2.4, MOSS, MOSS_D, 20 + i)
		end
	end
	local LV, LV_L, LT, LT_L = C(70, 160, 80), C(110, 200, 110), C(250, 200, 220), C(255, 240, 246)
	-- листья кувшинки с вырезом, прожилками и каплями
	for i = 1, many(9, 5) do
		local a = i * 0.7
		local r = 3 + (i % 3) * 3
		local at = V3(math.cos(a) * r, G + 1.5, math.sin(a) * r)
		local s = 0.8 + (i % 3) * 0.2
		local lf = CFrame.new(at) * CFrame.Angles(0, a, 0)
		part(m, BALL, V3(7 * s, 0.7, 7 * s), lf, (i % 2 == 0) and LV or LV_L)
		part(m, BALL, V3(2.6 * s, 0.9, 1.8 * s), lf * CFrame.new(0, 0, -3 * s), WATER)
		for k = 1, 4 do
			part(m, BALL, V3(0.4, 0.5, 5.4 * s), lf * CFrame.Angles(0, k * 1.26 + 0.6, 0) * CFrame.new(0, 0.3, -1.4 * s), (i % 2 == 0) and LV_L or LV)
		end
		if i % 2 == 0 then
			T.dew(m, lf * CFrame.new(1.2 * s, 0.3, 0.8 * s), 1.1)
		end
	end
	local heads = { { V3(0, G + 8, 1), rad(90), rad(30), 1.3 }, { V3(6.5, G + 5, -4), rad(-30), rad(35), 0.9 }, { V3(-6, G + 6, -3), rad(210), rad(35), 0.85 } }
	for _, h in ipairs(heads) do
		T.cyl(m, V3(h[1].X, G + 1, h[1].Z), h[1], 1.0 * h[4], LV, 0.4)
		local face = T.face(h[1], h[2], h[3])
		T.flower(m, face, 8, 5.5 * h[4], 3.2 * h[4], LT, LT_L, 0, nil, 24, 3)
		part(m, BALL, V3(3.2 * h[4], 2.2 * h[4], 3.2 * h[4]), face * CFrame.new(0, 1.0 * h[4], 0), C(255, 220, 100))
		for k = 1, many(9, 5) do
			local a = k / 9 * math.pi * 2
			part(m, BALL, V3(0.7, 0.7, 0.7), face * CFrame.new(math.cos(a) * 1.4 * h[4], 2.0 * h[4], math.sin(a) * 1.4 * h[4]), C(255, 200, 60))
			part(m, BALL, V3(0.25, 0.9, 0.25), face * CFrame.new(math.cos(a) * 1.4 * h[4], 1.6 * h[4], math.sin(a) * 1.4 * h[4]), C(255, 240, 180))
		end
		part(m, CYL, V3(0.4, 1.6 * h[4], 1.6 * h[4]), face * CFrame.new(0, 2.2 * h[4], 0) * CFrame.Angles(0, 0, rad(90)), C(120, 160, 80))
	end
	-- камыш у кромки
	for i = 1, many(6, 3) do
		local a = 2.4 + i * 0.3
		local at = V3(math.cos(a) * 9.6, G + 1, math.sin(a) * 9.6)
		local h = 7 + (i % 3) * 2
		T.cyl(m, at, at + V3(0.3, h, 0), 0.5, LV, 0.3)
		part(m, BALL, V3(1.0, 2.8, 1.0), CFrame.new(at + V3(0.3, h + 1, 0)), C(110, 74, 50))
		part(m, BALL, V3(0.6, 0.4, 5), CFrame.new(at + V3(1.2, h * 0.5, 0.6)) * CFrame.Angles(0, i, rad(70)), LV_L)
	end
	-- карпы под водой
	for i, o in ipairs({ { 4, 4, 0.6, C(255, 140, 60) }, { -5, 2, 2.4, C(250, 250, 240) } }) do
		local kf = CFrame.new(o[1], G + 0.9, o[2]) * CFrame.Angles(0, o[3], 0)
		part(m, BALL, V3(1.8, 1.2, 4.6), kf, o[4])
		part(m, BALL, V3(1.2, 1.0, 2.0), kf * CFrame.new(0, 0, 3.0) * CFrame.Angles(0, rad(20), 0), o[4])
		part(m, BALL, V3(0.9, 0.5, 1.2), kf * CFrame.new(0, 0.5, -0.4), (i == 1) and C(250, 250, 240) or C(255, 140, 60))
		part(m, BALL, V3(0.4, 0.4, 0.4), kf * CFrame.new(0.7, 0.4, -1.6), T.INK)
	end
	-- бутон, стрекоза и лягушка
	T.cyl(m, V3(3, G + 1, 6), V3(3.5, G + 7, 6), 0.9, LV, 0.4)
	part(m, BALL, V3(2.6, 4, 2.6), CFrame.new(3.5, G + 8.4, 6), LT)
	part(m, BALL, V3(1.4, 2.2, 1.4), CFrame.new(3.5, G + 10, 6), LT_L)
	local fr = CFrame.new(-4, G + 2.4, 5) * CFrame.Angles(0, rad(40), 0)
	part(m, BALL, V3(3.2, 2.0, 2.8), fr, C(90, 190, 80))
	part(m, BALL, V3(2.6, 0.9, 2.4), fr * CFrame.new(0, -0.6, 0.2), C(200, 240, 170))
	for s = -1, 1, 2 do
		part(m, BALL, V3(1.0, 1.0, 1.0), fr * CFrame.new(s * 0.9, 1.2, -0.8), C(250, 250, 240))
		part(m, BALL, V3(0.5, 0.5, 0.5), fr * CFrame.new(s * 0.9, 1.3, -1.2), T.INK)
		part(m, BALL, V3(1.2, 0.6, 1.8), fr * CFrame.new(s * 1.7, -0.6, 0.6) * CFrame.Angles(0, s * rad(30), 0), C(80, 170, 70))
	end
	local df = CFrame.new(-2, G + 12, 3) * CFrame.Angles(0, rad(-30), 0)
	part(m, BALL, V3(0.7, 0.7, 4.4), df, C(80, 180, 220))
	part(m, BALL, V3(1.0, 1.0, 1.0), df * CFrame.new(0, 0, -2.4), C(60, 150, 200))
	for s = -1, 1, 2 do
		local wg = part(m, BALL, V3(3.6, 0.3, 1.2), df * CFrame.new(s * 1.8, 0.2, -0.6), C(210, 240, 255))
		wg.Transparency = 0.3
		local wg2 = part(m, BALL, V3(3.0, 0.3, 1.0), df * CFrame.new(s * 1.5, 0.2, 0.6), C(210, 240, 255))
		wg2.Transparency = 0.3
	end
	T.motes(m, V3(0, G + 4, 0), 6, 8, C(255, 250, 200), 4, 0.4, 0.35)
end

-- БОНСАЙ «под ветром» (фукинагаси): ствол из подноса наклонён вправо
-- и извивается, все облака хвои сдуты в одну сторону, слева голая
-- сухая ветка-джин, корни на камне (небари по валуну), поднос с гравием
-- кольцами, мох, шишки, фигурка-фонарик
function Sakura.plants.BonsaiPine(m)
	local G = T.mound(m, 9, GRAV, GRAV_D)
	local TR, TR_D = C(100, 74, 56), C(72, 52, 40)
	local NE, NE_D, NE_L = C(50, 130, 80), C(36, 100, 64), C(80, 170, 100)
	local DEAD = C(214, 200, 180)
	-- поднос на ножках, гравий, мох, камень
	part(m, CYL, V3(2.6, 22, 22), CFrame.new(0, G + 0.8, 0) * CFrame.Angles(0, 0, rad(90)), C(70, 60, 80))
	part(m, CYL, V3(1.0, 19, 19), CFrame.new(0, G + 2.3, 0) * CFrame.Angles(0, 0, rad(90)), C(140, 120, 90))
	part(m, CYL, V3(0.6, 22.6, 22.6), CFrame.new(0, G + 1.9, 0) * CFrame.Angles(0, 0, rad(90)), C(90, 78, 100))
	for k = 1, 4 do
		local a = k * 1.57 + 0.4
		part(m, BALL, V3(2.4, 1.4, 2.4), CFrame.new(math.cos(a) * 8.6, G - 0.2, math.sin(a) * 8.6), C(70, 60, 80))
	end
	rakedRings(m, V3(5.5, G + 2.4, 4), 3.4, 5)
	rakedRings(m, V3(-6, G + 2.4, -4.5), 2.6, 4)
	T.pebbles(m, G + 2.4, 8, 3, 8.4, PEB, 0.3)
	T.moss(m, V3(-3.5, G + 2.4, 5.2), 3.6, MOSS, MOSS_D, 5)
	T.moss(m, V3(4, G + 2.4, -6), 2.8, MOSS, MOSS_D, 6)
	stoneLantern(m, V3(6.6, G + 2.4, -3.4), 0.42)
	-- валун, из которого растёт ствол, корни по нему
	local rock = CFrame.new(-4.5, G + 4.6, 0)
	part(m, BALL, V3(9, 5, 7.6), rock, T.ROCK)
	part(m, BALL, V3(5, 3, 4.4), rock * CFrame.new(2, 1.8, -1), C(128, 138, 178))
	T.moss(m, rock.Position + V3(-2, 2.2, 1.6), 2.4, MOSS, MOSS_D, 7)
	local root0 = rock.Position + V3(0, 2.6, 0)
	for i = 1, 6 do
		local a = i * 1.05
		T.cyl(m, root0, rock.Position + V3(math.cos(a) * 4.6, -1.6, math.sin(a) * 3.8), 1.4, TR, 0.3)
		part(m, BALL, V3(1.6, 0.8, 1.6), CFrame.new(rock.Position + V3(math.cos(a) * 4.8, -2.0, math.sin(a) * 4.0)), TR)
	end
	-- ствол: наклон вправо (+X), два извива, к макушке тоньше
	local pts = { root0, root0 + V3(1.5, 5, 1), root0 + V3(5, 8, -1), root0 + V3(9, 12, 0.5), root0 + V3(13, 15.5, 0), root0 + V3(17, 17, -1) }
	T.rope(m, pts, 5.4, 2.2, TR, TR_D)
	for i = 1, many(10, 5) do
		local t = i / 11
		local seg = math.min(5, math.floor(t * 5) + 1)
		local at = pts[seg]:Lerp(pts[seg + 1], t * 5 - (seg - 1))
		part(m, BALL, V3(1.0, 3.0, 0.8), CFrame.new(at + V3(math.cos(i * 1.7) * 2.0, 0, math.sin(i * 1.7) * 2.0)) * CFrame.Angles(0, -i * 1.7, rad(15)), TR_D)
	end
	-- шари по стволу и джин — сухая ветка против ветра
	part(m, BALL, V3(1.4, 7, 1.0), CFrame.new(pts[3]:Lerp(pts[4], 0.5) + V3(-1.2, 0, 2.2)) * CFrame.Angles(0, 0, rad(-30)), DEAD)
	local jin = pts[3] + V3(-7, 4, 1)
	T.rope(m, { pts[3], pts[3] + V3(-3.5, 2.6, 1.5), jin }, 2.0, 0.8, DEAD, C(190, 176, 156))
	T.cyl(m, pts[3] + V3(-3.5, 2.6, 1.5), pts[3] + V3(-5, 5.4, -0.6), 0.7, DEAD, 0.3)
	-- облака хвои, все сдуты в +X: три пада по стволу и один на макушке
	local clouds = { { pts[3] + V3(4, 2.5, 3), 12 }, { pts[4] + V3(5, 1, -3), 14 }, { pts[5] + V3(5, 1.5, 2), 12 }, { pts[6] + V3(4, 2.5, 0), 11 } }
	for ci, cl in ipairs(clouds) do
		local c, d = cl[1], cl[2]
		T.limb(m, pts[ci + 2], c - V3(d * 0.35, 1, 0), 1.8, TR_D)
		-- сдутая лепёшка: длиннее по X, хвоя зачёсана в +X
		part(m, BALL, V3(d * 1.3, d * 0.36, d * 0.85), CFrame.new(c), NE)
		part(m, BALL, V3(d * 0.8, d * 0.34, d * 0.6), CFrame.new(c + V3(d * 0.3, d * 0.14, -d * 0.1)), NE_L)
		part(m, BALL, V3(d * 0.6, d * 0.28, d * 0.5), CFrame.new(c + V3(-d * 0.25, d * 0.1, d * 0.15)), NE_D)
		part(m, BALL, V3(d * 0.5, d * 0.22, d * 0.4), CFrame.new(c + V3(d * 0.1, d * 0.26, 0)), NE_L)
		local nn = many(22, 10)
		for k = 1, nn do
			local a = k / nn * math.pi * 2
			local lean = rad(35 + math.cos(a) * 25) -- иглы зачёсаны по ветру
			part(m, BALL, V3(0.5, 0.5, 3.6), CFrame.new(c + V3(math.cos(a) * d * 0.6, 0.2, math.sin(a) * d * 0.4)) * CFrame.Angles(0, rad(90) - lean * 0.2, lean), NE_L)
			if k % 2 == 0 then
				part(m, BALL, V3(0.4, 0.4, 2.6), CFrame.new(c + V3(math.cos(a + 0.2) * d * 0.4, d * 0.2, math.sin(a + 0.2) * d * 0.3)) * CFrame.Angles(0, rad(90) - lean * 0.2, lean + rad(20)), NE_D)
			end
		end
		if ci <= 3 then
			local cn = c + V3(d * 0.45, -1.4, (ci % 2) * 2 - 1)
			part(m, BALL, V3(1.4, 2.2, 1.4), CFrame.new(cn), C(110, 76, 48))
			for k = 1, 5 do
				part(m, BALL, V3(0.8, 0.4, 0.8), CFrame.new(cn + V3(math.cos(k * 1.26) * 0.6, -0.8 + k * 0.4, math.sin(k * 1.26) * 0.6)), C(150, 104, 66))
			end
		end
	end
	-- завиток ветра слева и летящие иглы
	for i = 1, many(6, 3) do
		part(m, BALL, V3(0.4, 0.4, 2.6), CFrame.new(pts[4] + V3(10 + i * 2, 4 + (i % 3) * 3, (i % 2) * 4 - 2)) * CFrame.Angles(0, 0, rad(70)), NE_L)
	end
	bird(m, CFrame.new(clouds[4][1] + V3(-2, 3.6, 2)) * CFrame.Angles(0, rad(150), 0), 0.8, C(200, 80, 80), C(250, 230, 220))
	T.ladybug(m, CFrame.new(V3(5.5, G + 2.8, 6.2)) * CFrame.Angles(0, rad(20), 0), 0.9)
end

function Sakura.plants.GoldenSakura(m)
	local G = T.mound(m, 10, MOSS, MOSS_D)
	local GD, GD_D, GD_L = C(255, 200, 70), C(224, 160, 40), C(255, 236, 150)
	local BK, BK_D = C(150, 110, 60), C(110, 80, 44)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(2), 0, rad(-3))
	local top = T.trunk(m, base, 26, 6.6, BK, BK_D, 5)
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.4
		T.cyl(m, base.Position + V3(0, 1, 0), base.Position + V3(math.cos(a) * 5.4, -0.3, math.sin(a) * 5.4), 2.0, BK_D, 0.4)
	end
	for k = 1, 3 do
		part(m, CYL, V3(0.6, 7.6, 7.6), base * CFrame.new(0, 4 + k * 6, 0) * CFrame.Angles(0, 0, rad(90)), GD)
	end
	for i, s in ipairs({ { 1, 0.4 }, { -1, -0.5 }, { 0.2, -1 }, { -0.6, 0.8 }, { 0.9, -0.7 } }) do
		local to = top + V3(s[1] * 9, 9, s[2] * 6)
		T.limb(m, top - V3(0, 2, 0), to, 3.0, BK_D)
		T.limb(m, to, to + V3(s[1] * 4, 5, s[2] * 3), 2.0, BK_D)
		T.limb(m, to, to + V3(-s[2] * 4, 4, s[1] * 3), 1.4, BK_D)
		if i % 2 == 0 then
			part(m, BALL, V3(2.4, 1.4, 2.0), CFrame.new((top - V3(0, 2, 0)):Lerp(to, 0.5) + V3(0, 1.2, 0)), MOSS)
		end
	end
	local cy = top.Y + 12
	local skin = T.crown(m, V3(0, cy, 0), {
		{ 0, 0, 0, 32, 21, 30, GD },
		{ 10, 4, 6, 23, 15, 21, GD_L },
		{ -11, 3, -4, 23, 15, 21, GD_D },
		{ 2, -3, -12, 21, 13, 19, GD },
		{ -1, 9, 2, 21, 12, 19, GD_L },
		{ 7, -2, 11, 19, 12, 17, GD_D },
		{ 14, 8, -6, 14, 10, 13, GD_L },
		{ -12, 9, 8, 14, 10, 13, GD },
		{ 0, 13, -4, 13, 9, 12, GD_L },
		{ 11, -6, -13, 12, 9, 11, GD_D },
	}, 44, 7.4, GD_L, GD_D, 77)
	local r = Random.new(77)
	local lampDone = false
	for i = 1, many(30, 14) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.3, 1.2)
		local dir = T.dir(a, e)
		local at = V3(0, cy, 0) + dir * (skin(dir) - 0.3)
		local face = T.faceAlong(at, dir)
		T.flower(m, face, 5, 2.6, 2.0, C(255, 230, 150), T.WHITE, 1.0, C(255, 200, 60), 12)
		if i % 2 == 0 then
			local a2, e2 = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.2, 1.1)
			local d2 = T.dir(a2, e2)
			local at2 = V3(0, cy, 0) + d2 * (skin(d2) - 0.2)
			part(m, BALL, V3(1.2, 1.7, 1.2), CFrame.new(at2 + d2 * 0.6), GD_D)
			part(m, BALL, V3(0.7, 0.9, 0.7), CFrame.new(at2 + d2 * 1.4), C(255, 240, 200))
		end
		if not lampDone and e > 0.8 then
			local core = part(m, BALL, V3(1.6, 1.6, 1.6), face * CFrame.new(0, 0.6, 0), GD_L, T.NEON)
			core.Transparency = 0.1
			T.glow(core, C(255, 220, 140), 26, 1.6)
			lampDone = true
		end
	end
	-- золотые фонарики на суках с кисточкой и падающие лепестки
	for i = 1, many(7, 4) do
		local a = i * 0.9
		local dir = T.dir(a, -0.45)
		local at = T.hangFruit(m, V3(0, cy, 0), skin, dir, 3, 2.2, GD_L, nil, BK_D)
		local g = part(m, BALL, V3(1.2, 1.2, 1.2), CFrame.new(at), C(255, 240, 200), T.NEON)
		g.Transparency = 0.15
		part(m, BALL, V3(0.5, 1.8, 0.5), CFrame.new(at + V3(0, -1.8, 0)), C(200, 60, 60))
	end
	for i = 1, many(12, 6) do
		local a = i * 0.55
		local s = part(m, BALL, V3(1.4, 0.4, 1.1), CFrame.new(math.cos(a) * (8 + (i % 3) * 3), G + 4 + (i % 4) * 5, math.sin(a) * (8 + (i % 3) * 3)) * CFrame.Angles(rad(20), a, 0), GD_L)
		s.Transparency = 0.1
	end
	T.motes(m, V3(0, cy, 0), 10, 16, GD_L, 78, 0.6, 0.3)
	floor(m, G, GD, GD_L, 0.9)
	stoneLantern(m, V3(9, G, 3), 0.7)
	steppingStones(m, G, 4.2, 3)
	T.butterfly(m, V3(-13, G + 32, 6), rad(50), GD_L, GD)
	bird(m, CFrame.new(top + V3(9, 10.6, 4)) * CFrame.Angles(0, rad(130), 0), 1.0, GD_L, T.WHITE)
end

return Sakura
