--!nonstrict
-- Biome 6: mushroom grove. Мультяшный набор (22 сентября 2026, второй
-- проход: владелец — «слишком мало деталей и очень плохо сделано начиная
-- с грибной локации… больше внимания деталям»). Язык карты через Toon,
-- 500–750 деталей на растение при detail 1: у каждого гриба ножка
-- с вольвой-чешуйками и складками, юбка с бахромой, шляпка с губой по
-- кромке, двумя бликами, пластинками в два ряда, точками с ободком
-- и споровой пылью; вокруг — мох подушками, грибница, булавки, светляки,
-- улитки, жуки, опавшие листья.
local T = require(script.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL, CYL = T.BALL, T.CYL
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local Mushroom = { seeds = {}, plants = {} }
Mushroom.name = "Mushroom Grove"

Mushroom.order = {
	{ slot = 1, seed = "ButtonSpore",    plant = "ButtonCap" },
	{ slot = 2, seed = "ToadstoolSpore", plant = "Toadstool" },
	{ slot = 3, seed = "ShelfSpore",     plant = "ShelfFungus" },
	{ slot = 4, seed = "PuffballSpore",  plant = "Puffball" },
	{ slot = 5, seed = "CoralSpore",     plant = "CoralFungus" },
	{ slot = 6, seed = "GlowSpore",      plant = "GlowCap" },
	{ slot = 7, seed = "TowerSpore",     plant = "SporeTower" },
	{ slot = 8, seed = "LanternSpore",   plant = "LanternShroom" },
}

local SOIL, SOIL_D = C(178, 152, 200), C(150, 126, 176)
local STEM, STEM_D = C(240, 228, 206), C(206, 190, 166)
local GILL, GILL_D = C(226, 200, 170), C(200, 170, 140)
local PEB = { T.ROCK, C(160, 140, 190), C(130, 112, 160) }
local MOSSY = { C(120, 200, 140), C(90, 170, 120) }
local LEAVES = { C(200, 140, 90), C(230, 170, 90), C(150, 110, 80) }
local UP = CFrame.Angles(0, 0, rad(90))

-- ГРИБ: cf — рама у земли (+Y вверх), s — масштаб; отдаёт раму макушки
local function shroom(m, cf, s, capCol, capL, dots, dotCol, opts)
	opts = opts or {}
	local h = (opts.h or 8) * s
	local cd = (opts.cd or 9) * s
	local capH = opts.capH or 0.62
	local stem, stemD = opts.stem or STEM, opts.stemD or STEM_D
	local sd = (opts.sd or 3.2) * s
	local L = opts.lite and 0.5 or 1 -- семечку — вдвое реже пластинки и губа
	-- ножка, ком у земли, вольва чешуйками, складки-кольца
	part(m, CYL, V3(h, sd, sd), cf * CFrame.new(0, h / 2, 0) * UP, stem)
	part(m, BALL, V3(sd * 1.35, 2.2 * s, sd * 1.35), cf * CFrame.new(0, 0.6 * s, 0), stem)
	for k = 1, many(6, 3) do
		local a = k * 1.05 + s
		part(m, BALL, V3(sd * 0.36, 1.6 * s, sd * 0.3), cf * CFrame.new(math.cos(a) * sd * 0.62, 1.1 * s, math.sin(a) * sd * 0.62) * CFrame.Angles(0, -a, rad(-22)), stemD)
	end
	for k = 1, many(3, 2) do
		local y = h * (0.2 + k * 0.14)
		part(m, BALL, V3(sd * 1.06, 0.45 * s, sd * 1.06), cf * CFrame.new(0, y, 0), stemD)
	end
	for k = 1, (opts.lite and 0 or many(4, 2)) do
		local a = k * 1.6 + 0.4
		part(m, BALL, V3(0.7 * s, 1.6 * s, 0.5 * s), cf * CFrame.new(math.cos(a) * sd * 0.5, h * (0.3 + (k % 3) * 0.15), math.sin(a) * sd * 0.5) * CFrame.Angles(0, -a, 0), stemD)
	end
	-- юбка с бахромой
	if opts.skirt ~= false then
		local sy = h * 0.62
		part(m, BALL, V3(sd * 1.5, 1.1 * s, sd * 1.5), cf * CFrame.new(0, sy, 0), stemD)
		for k = 1, many(8, 4) do
			local a = k / 8 * math.pi * 2
			part(m, BALL, V3(0.7 * s, 1.3 * s, 0.6 * s), cf * CFrame.new(math.cos(a) * sd * 0.7, sy - 0.7 * s, math.sin(a) * sd * 0.7), stem)
		end
	end
	local capY = h - 0.6 * s
	local cc = cf * CFrame.new(0, capY + cd * 0.12, 0)
	-- шляпка: тело, губа по кромке, два блика
	part(m, BALL, V3(cd, cd * capH, cd), cc, capCol)
	local nl = many(math.floor(14 * L), math.floor(8 * L))
	for k = 1, nl do
		local a = k / nl * math.pi * 2
		part(m, BALL, V3(cd * 0.17, cd * 0.11, cd * 0.17), cc * CFrame.new(math.cos(a) * cd * 0.46, -cd * 0.02, math.sin(a) * cd * 0.46), (k % 2 == 0) and capCol or capL)
	end
	part(m, BALL, V3(cd * 0.44, cd * 0.2, cd * 0.4), cc * CFrame.new(-cd * 0.16, cd * capH * 0.34, -cd * 0.14), capL)
	part(m, BALL, V3(cd * 0.16, cd * 0.08, cd * 0.14), cc * CFrame.new(cd * 0.22, cd * capH * 0.38, cd * 0.1), capL)
	-- пластинки: диск, наружный ряд, внутренний ряд, кольцо у ножки
	part(m, CYL, V3(0.5 * s, cd * 0.92, cd * 0.92), cf * CFrame.new(0, capY - 0.1 * s, 0) * UP, opts.gill or GILL, opts.gillMat)
	local ng = many(math.floor(16 * L), math.floor(8 * L))
	for k = 1, ng do
		local a = k / ng * math.pi * 2
		part(m, BALL, V3(cd * 0.36, 0.42 * s, 0.55 * s), cf * CFrame.new(math.cos(a) * cd * 0.27, capY - 0.36 * s, math.sin(a) * cd * 0.27) * CFrame.Angles(0, -a, 0), opts.gillD or GILL_D, opts.gillMat)
		if k % 2 == 0 and not opts.lite then
			part(m, BALL, V3(cd * 0.14, 0.3 * s, 0.4 * s), cf * CFrame.new(math.cos(a + math.pi / ng) * cd * 0.1, capY - 0.3 * s, math.sin(a + math.pi / ng) * cd * 0.1) * CFrame.Angles(0, -a, 0), opts.gillD or GILL_D, opts.gillMat)
		end
	end
	part(m, BALL, V3(sd * 1.3, 0.5 * s, sd * 1.3), cf * CFrame.new(0, capY - 0.2 * s, 0), opts.gill or GILL, opts.gillMat)
	-- точки с ободком и споровая пыль
	local function onCap(rr, a)
		local y = capH * cd * 0.5 * math.sqrt(math.max(0, 1 - (rr / (cd * 0.5)) ^ 2)) - 0.25 * s
		return cc * CFrame.new(math.cos(a) * rr, y, math.sin(a) * rr)
	end
	for k = 1, many(dots, math.floor(dots * 0.5)) do
		local a = k * 2.4
		local rr = cd * (0.1 + (k % 3) * 0.14)
		local d = 1.5 * s + (k % 2) * 0.6 * s
		local f = onCap(rr, a)
		part(m, BALL, V3(d * 1.25, 0.35 * s, d * 1.25), f * CFrame.new(0, -0.1 * s, 0), capL)
		part(m, BALL, V3(d, 0.7 * s, d), f, dotCol)
	end
	for k = 1, many(5, 2) do
		local a = k * 1.9 + 1
		part(m, BALL, V3(0.5 * s, 0.35 * s, 0.5 * s), onCap(cd * (0.05 + (k % 4) * 0.1), a) * CFrame.new(0, 0.05, 0), (opts.dust or C(255, 250, 240)))
	end
	return cc
end

-- споры в воздухе
local function spores(m, at, n, r, col, seed)
	T.motes(m, at + V3(0, r * 0.5, 0), n, r, col, seed, 0.9, 0.25)
end

-- грибница: белые нити по земле от центра с узелками
local function mycelium(m, G, n, r0, r1, col, seed)
	local rng = Random.new(seed or 1)
	for i = 1, many(n, math.floor(n * 0.5)) do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local r = rng:NextNumber(r0, r1)
		local p0 = V3(math.cos(a) * r0 * 0.4, G + 0.35, math.sin(a) * r0 * 0.4)
		local p1 = V3(math.cos(a + 0.25) * r * 0.6, G + 0.4, math.sin(a + 0.25) * r * 0.6)
		local p2 = V3(math.cos(a) * r, G + 0.45, math.sin(a) * r)
		T.rope(m, { p0, p1, p2 }, 0.7, 0.4, col, col)
		part(m, BALL, V3(1.1, 0.7, 1.1), CFrame.new(p2 + V3(0, 0.2, 0)), STEM_D)
	end
end

-- булавки-крошки: кучка из 3–5 мелких грибков
local function pins(m, at, n, capCol, capL, seed)
	local rng = Random.new(seed or 4)
	for i = 1, many(n, 2) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0, 1.6)
		local hh = rng:NextNumber(1.6, 3.0)
		local p = at + V3(math.cos(a) * r, 0, math.sin(a) * r)
		part(m, CYL, V3(hh, 0.7, 0.7), CFrame.new(p + V3(0, hh / 2, 0)) * UP * CFrame.Angles(0, 0, rad(rng:NextNumber(-10, 10))), STEM)
		part(m, BALL, V3(1.6 + (i % 2) * 0.5, 1.1, 1.6 + (i % 2) * 0.5), CFrame.new(p + V3(0, hh, 0)), capCol)
		part(m, BALL, V3(0.6, 0.3, 0.6), CFrame.new(p + V3(-0.3, hh + 0.45, -0.3)), capL)
	end
end

-- подножие: мох, камешки, травинки, листья, грибница — общее у всех
local function floor(m, G, seed, opts)
	opts = opts or {}
	T.pebbles(m, G, 5, 6.5, 8.5, PEB, seed)
	T.tufts(m, G, 3, 7, 8.5, MOSSY[2], MOSSY[1], seed + 0.7)
	T.litter(m, G, 6, 5.5, 8.6, LEAVES, seed + 1.3, 2.6)
	for i = 1, many(3, 2) do
		local a = seed + i * 2.1
		T.moss(m, V3(math.cos(a) * 7, G, math.sin(a) * 7), 4.4 + (i % 2), MOSSY[1], MOSSY[2], seed * 10 + i)
	end
	if opts.mycelium ~= false then
		mycelium(m, G, 8, 3, 8, opts.myc or T.WHITE, seed * 3)
	end
end

----------------------------------------------------------------
-- СЕМЕЧКИ
----------------------------------------------------------------
function Mushroom.seeds.ButtonSpore(m)
	T.seedPad(m, SOIL, SOIL_D, 12)
	-- булавка в грибнице: нити с узелками, булавка с шляпкой-шариком, крошки
	mycelium(m, 0.6, 6, 2, 5.6, T.WHITE, 3)
	local cf = CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, rad(-6))
	shroom(m, cf, 1.4, C(236, 226, 210), T.WHITE, 0, STEM, { lite = true, h = 6, cd = 8, capH = 0.8 })
	shroom(m, CFrame.new(5, 1, 2), 0.6, C(236, 226, 210), T.WHITE, 0, STEM, { lite = true, h = 5, cd = 7, capH = 0.8 })
	pins(m, V3(-4.4, 0.8, 2.6), 4, C(236, 226, 210), T.WHITE, 2)
	T.moss(m, V3(3.6, 0.7, -3.4), 3.2, MOSSY[1], MOSSY[2], 5)
	T.pebbles(m, 0.6, 3, 5, 5.6, PEB, 1.1)
	T.dew(m, cf * CFrame.new(1.6, 12.2, 1.4), 1.2)
end

function Mushroom.seeds.ToadstoolSpore(m)
	T.seedPad(m, SOIL, SOIL_D, 12)
	-- яйцо мухомора: белая оболочка в хлопьях, из макушки прорезалась
	-- красная шляпка с точками, обрывки покрывала, крошка-мухомор рядом
	local cf = CFrame.new(0, 6.2, 0) * CFrame.Angles(rad(4), 0, rad(-5))
	T.kernel(m, cf, 11, 12, 11, C(246, 240, 230), T.WHITE, STEM_D)
	T.speckle(m, cf, 11, 12, 11, 16, 1.3, { C(230, 220, 205), C(214, 200, 176) }, 6, { -0.6, 0.3 })
	for i = 1, many(8, 4) do
		local a = i * 0.8
		part(m, BALL, V3(2.2, 1.6, 2.2), cf * CFrame.new(math.cos(a) * 4.6, 1 + (i % 3) * 1.6, math.sin(a) * 4.6), C(230, 220, 205))
	end
	local cap = cf * CFrame.new(0, 6.2, 0)
	part(m, BALL, V3(8, 4.4, 8), cap, C(230, 50, 50))
	part(m, BALL, V3(4, 2, 4), cap * CFrame.new(-1, 1.8, -0.8), C(255, 110, 100))
	for i = 1, 8 do
		local a = i * 0.785
		local rr = 1.6 + (i % 2) * 1.2
		part(m, BALL, V3(1.7, 0.6, 1.7), cap * CFrame.new(math.cos(a) * rr, 1.6 - (i % 2) * 0.5, math.sin(a) * rr), T.WHITE)
	end
	for i = 1, 6 do
		local a = i * 1.05
		part(m, BALL, V3(2.2, 1.0, 2.0), cap * CFrame.new(math.cos(a) * 4.2, -1.2, math.sin(a) * 4.2) * CFrame.Angles(0, -a, rad(-30)), T.WHITE)
	end
	shroom(m, CFrame.new(5.4, 0.9, -2.4), 0.5, C(230, 50, 50), C(255, 110, 100), 4, T.WHITE, { lite = true, h = 6, cd = 8 })
	T.moss(m, V3(-4.6, 0.7, 3), 3.4, MOSSY[1], MOSSY[2], 7)
	T.pebbles(m, 0.6, 3, 5, 5.6, PEB, 0.7)
end

function Mushroom.seeds.ShelfSpore(m)
	T.seedPad(m, SOIL, SOIL_D, 12)
	-- кусок коры стоймя с бороздами, на нём полки-трутовики с кольцами,
	-- мох в трещинах, жук на верхней полке
	local bark = CFrame.new(0, 6.4, 0) * CFrame.Angles(0, rad(10), rad(-8))
	part(m, BALL, V3(9, 12, 4.4), bark, C(120, 84, 56))
	part(m, BALL, V3(7, 10, 1.6), bark * CFrame.new(0, 0.5, 2.0), C(150, 108, 70))
	for i = 1, many(6, 3) do
		part(m, BALL, V3(0.8, 8, 0.6), bark * CFrame.new(-3 + i * 1.2, -0.5, 2.6), C(96, 66, 44))
	end
	for i = 1, many(4, 2) do
		part(m, BALL, V3(0.6, 3, 0.5), bark * CFrame.new(-3.4 + i * 2.2, 2 + (i % 2) * 2, -2.3), C(96, 66, 44))
	end
	for i, o in ipairs({ { 0, 2.6, 1.0 }, { 2.4, -1.2, 0.8 }, { -2.6, -0.6, 0.7 }, { -0.8, -4, 0.55 } }) do
		local sf = bark * CFrame.new(o[1], o[2], 2.8) * CFrame.Angles(rad(-8), 0, 0)
		local w = 6 * o[3]
		part(m, BALL, V3(w, 2.0 * o[3], w * 0.8), sf * CFrame.new(0, 0, w * 0.3), (i % 2 == 0) and C(230, 150, 70) or C(255, 190, 90))
		part(m, BALL, V3(w * 0.7, 1.2 * o[3], w * 0.55), sf * CFrame.new(0, 0.5 * o[3], w * 0.3), C(250, 226, 160))
		part(m, BALL, V3(w * 0.9, 0.5, w * 0.7), sf * CFrame.new(0, -0.8 * o[3], w * 0.32), C(250, 240, 220))
		for k = 1, 2 do
			part(m, BALL, V3(w * (0.55 + k * 0.15), 0.4, 0.8), sf * CFrame.new(0, 0.4 + k * 0.25, w * (0.25 + k * 0.1)), (k % 2 == 0) and C(200, 120, 60) or C(255, 210, 120))
		end
	end
	T.moss(m, (bark * CFrame.new(-3.6, 5, 1.4)).Position, 2.8, MOSSY[1], MOSSY[2], 3)
	T.moss(m, V3(4.4, 0.8, 2.4), 3.6, MOSSY[1], MOSSY[2], 4)
	T.beetle(m, bark * CFrame.new(0.6, 4.6, 4.2) * CFrame.Angles(rad(-8), rad(30), 0), 0.9, C(60, 120, 200))
	T.pebbles(m, 0.6, 3, 5, 5.6, MOSSY, 1.9)
end

function Mushroom.seeds.PuffballSpore(m)
	T.seedPad(m, SOIL, SOIL_D, 12)
	-- дождевик-крошка: шар в бородавках с дырочкой на макушке, облачко спор
	-- кольцом, два малыша, мох
	local cf = CFrame.new(0, 7.2, 0)
	T.kernel(m, cf, 13, 12, 13, C(246, 240, 226), T.WHITE, C(214, 200, 176))
	T.speckle(m, cf, 13, 12, 13, 28, 1.4, { C(230, 220, 200), C(214, 200, 176) }, 8, { -0.5, 0.95 })
	part(m, CYL, V3(0.6, 2.4, 2.4), cf * CFrame.new(0, 6.0, 0) * UP, C(120, 100, 90))
	part(m, CYL, V3(0.4, 1.4, 1.4), cf * CFrame.new(0, 6.2, 0) * UP, C(50, 40, 40))
	spores(m, (cf * CFrame.new(0, 7, 0)).Position, 12, 2.6, C(220, 210, 240), 3)
	for k = 1, many(6, 3) do
		local a = k * 1.05
		local r = part(m, BALL, V3(1.0, 0.6, 1.0), cf * CFrame.new(math.cos(a) * 2.2, 7.4 + (k % 2), math.sin(a) * 2.2), C(220, 210, 240), NEON)
		r.Transparency = 0.35
	end
	for _, o in ipairs({ { 6, -2.6, 5 }, { -5.6, 3, 3.6 } }) do
		part(m, BALL, V3(o[3], o[3] * 0.85, o[3]), CFrame.new(o[1], o[3] * 0.42 + 0.4, o[2]), C(246, 240, 226))
		T.speckle(m, CFrame.new(o[1], o[3] * 0.42 + 0.4, o[2]), o[3], o[3] * 0.85, o[3], 8, 0.8, { C(230, 220, 200) }, 9, { -0.2, 0.9 })
	end
	T.moss(m, V3(0, 0.8, -5.2), 3.4, MOSSY[1], MOSSY[2], 6)
	T.pebbles(m, 0.6, 2, 5.4, 5.6, PEB, 0.3)
end

function Mushroom.seeds.CoralSpore(m)
	T.seedPad(m, SOIL, SOIL_D, 12)
	-- почка рогатика на щепке: розовые рожки ветвятся в три колена,
	-- кончики светлые, вокруг мох и росинки
	part(m, BALL, V3(10, 2.4, 4.4), CFrame.new(0, 1.6, 0) * CFrame.Angles(0, rad(25), 0), C(150, 108, 70))
	part(m, BALL, V3(7, 1.2, 2.0), CFrame.new(0, 2.4, 0) * CFrame.Angles(0, rad(25), 0), C(120, 84, 56))
	local PK, PK_L = C(255, 150, 170), C(255, 200, 210)
	local function horn(p, dirv, len, d, depth)
		local q = p + dirv * len
		T.cyl(m, p, q, d, (depth % 2 == 0) and PK or PK_L, 0.4)
		part(m, BALL, V3(d * 1.2, d * 1.2, d * 1.2), CFrame.new(q), (depth >= 3) and C(255, 230, 200) or PK_L)
		if depth < 3 then
			local side = V3(-dirv.Z, 0, dirv.X)
			horn(q, (dirv + side * 0.5 + V3(0, 0.3, 0)).Unit, len * 0.7, d * 0.75, depth + 1)
			horn(q, (dirv - side * 0.5 + V3(0, 0.3, 0)).Unit, len * 0.7, d * 0.75, depth + 1)
		end
	end
	horn(V3(0, 2.4, 0), V3(0.1, 1, 0.05).Unit, 5.5, 2.4, 0)
	horn(V3(3, 2.4, 1), V3(0.5, 1, 0.2).Unit, 3.5, 1.6, 1)
	horn(V3(-2.6, 2.2, -1), V3(-0.4, 1, -0.2).Unit, 2.6, 1.3, 2)
	T.moss(m, V3(-3.4, 0.8, 3.2), 3.4, MOSSY[1], MOSSY[2], 8)
	T.dew(m, CFrame.new(2.4, 2.8, -1.6), 1.1)
	T.pebbles(m, 0.6, 3, 5, 5.6, MOSSY, 2.3)
end

function Mushroom.seeds.GlowSpore(m)
	T.seedPad(m, SOIL, SOIL_D, 12)
	-- прозрачный мешочек-капля со светящимися спорами внутри, на ножке
	-- с усиками, вокруг светляки
	T.cyl(m, V3(0, 1, 0), V3(0.4, 5, 0), 2.0, STEM_D, 0.4)
	for k = 1, 3 do
		part(m, BALL, V3(2.4, 0.5, 2.4), CFrame.new(0.15 * k, 1.5 + k * 1.1, 0), STEM)
	end
	local cf = CFrame.new(0.4, 11, 0)
	local bag = part(m, BALL, V3(13, 14, 13), cf, C(150, 240, 220))
	bag.Transparency = 0.5
	part(m, BALL, V3(3, 2, 3), cf * CFrame.new(-3.4, 4.6, -3), T.WHITE)
	part(m, BALL, V3(1.2, 0.8, 1.2), cf * CFrame.new(3.2, 3.8, 2.4), T.WHITE)
	for i = 1, many(16, 8) do
		local a = i * 0.9
		local r = 1.5 + (i % 4) * 1.1
		local p = part(m, BALL, V3(1.2, 1.2, 1.2), cf * CFrame.new(math.cos(a) * r, -4 + (i % 5) * 2, math.sin(a) * r), C(120, 255, 210), NEON)
		p.Transparency = 0.1
	end
	local g = part(m, BALL, V3(4, 4, 4), cf * CFrame.new(0, -2, 0), C(120, 255, 210), NEON)
	g.Transparency = 0.3
	part(m, BALL, V3(3.2, 1.2, 3.2), cf * CFrame.new(0, 6.6, 0), STEM_D)
	T.curl(m, cf * CFrame.new(0, 6.8, 0), 1.4, 1.5, 0.4, STEM_D, 10)
	T.motes(m, V3(0, 6, 0), 8, 7, C(120, 255, 210), 4, 0.6)
	T.moss(m, V3(4.4, 0.8, -2.6), 3.2, MOSSY[1], MOSSY[2], 9)
	T.pebbles(m, 0.6, 3, 5, 5.6, PEB, 0.5)
end

function Mushroom.seeds.TowerSpore(m)
	T.seedPad(m, SOIL, SOIL_D, 12)
	-- башенка в два яруса: две шляпки на одной ножке, кольца между ними,
	-- шарик на макушке, споры, крошка рядом
	local cf = CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, rad(-4))
	shroom(m, cf, 1.0, C(150, 90, 200), C(200, 150, 240), 4, T.WHITE, { lite = true, h = 8, cd = 10, capH = 0.5 })
	shroom(m, cf * CFrame.new(0, 7.2, 0), 0.7, C(120, 70, 180), C(180, 130, 230), 3, T.WHITE, { lite = true, h = 7, cd = 8, capH = 0.5 })
	part(m, CYL, V3(1.0, 5, 5), cf * CFrame.new(0, 10.2, 0) * UP, C(230, 210, 240))
	part(m, CYL, V3(0.6, 4, 4), cf * CFrame.new(0, 14.6, 0) * UP, C(230, 210, 240))
	part(m, BALL, V3(2.4, 2.4, 2.4), cf * CFrame.new(0, 16.8, 0), C(200, 150, 240))
	spores(m, cf.Position + V3(0, 18, 0), 8, 2.4, C(230, 200, 255), 7)
	pins(m, V3(4.6, 0.8, -2.2), 4, C(150, 90, 200), C(200, 150, 240), 5)
	T.moss(m, V3(-4.2, 0.8, 2.8), 3.2, MOSSY[1], MOSSY[2], 11)
	T.pebbles(m, 0.6, 3, 5, 5.6, PEB, 1.5)
end

function Mushroom.seeds.LanternSpore(m)
	T.seedPad(m, SOIL, SOIL_D, 12)
	-- бутон фонаря: шляпка-колокол с окнами и обода, бусы по ножке,
	-- лужица света, мотыльки
	local cf = CFrame.new(0, 1, 0)
	T.cyl(m, V3(0, 1, 0), V3(0.3, 8, 0), 2.6, C(120, 90, 130), 0.4)
	for i = 1, many(10, 5) do
		local b = part(m, BALL, V3(1.4, 1.4, 1.4), cf * CFrame.new(math.cos(i * 0.9) * 1.6, 1.5 + i * 0.7, math.sin(i * 0.9) * 1.6), C(255, 220, 120), NEON)
		b.Transparency = 0.15
	end
	local cap = cf * CFrame.new(0.3, 10, 0)
	part(m, BALL, V3(11, 9, 11), cap, C(255, 170, 60))
	part(m, BALL, V3(4, 2, 4), cap * CFrame.new(-2.6, 3.4, -2.4), C(255, 210, 120))
	for i = 1, many(10, 5) do
		local a = i * 0.63
		local w = part(m, BALL, V3(1.8, 2.2, 1.0), cap * CFrame.Angles(0, -a, 0) * CFrame.new(0, -0.5 + (i % 2) * 2, -5.3), C(255, 240, 180), NEON)
		w.Transparency = 0.1
	end
	local rim = part(m, CYL, V3(1.0, 10.4, 10.4), cap * CFrame.new(0, -3.8, 0) * UP, C(255, 240, 180), NEON)
	rim.Transparency = 0.2
	for k = 1, many(10, 5) do
		local a = k / 10 * math.pi * 2
		part(m, BALL, V3(1.2, 2.0, 1.2), cap * CFrame.new(math.cos(a) * 4.8, -4.8, math.sin(a) * 4.8), C(255, 210, 120))
	end
	part(m, BALL, V3(2.6, 3, 2.6), cap * CFrame.new(0, 5.2, 0), C(120, 90, 130))
	local pool = part(m, CYL, V3(0.4, 9, 9), CFrame.new(0, 1.0, 0) * UP, C(255, 236, 170), NEON)
	pool.Transparency = 0.6
	T.motes(m, V3(0, 12, 0), 6, 6, C(255, 230, 160), 2, 0.6)
	T.pebbles(m, 0.6, 3, 5, 5.6, PEB, 0.9)
end

----------------------------------------------------------------
-- РАСТЕНИЯ
----------------------------------------------------------------
function Mushroom.plants.ButtonCap(m)
	local G = T.mound(m, 9.5, SOIL, SOIL_D)
	local CAP, CAP_L = C(236, 226, 210), T.WHITE
	shroom(m, CFrame.new(0, G, 0) * CFrame.Angles(0, 0, rad(-3)), 2.6, CAP, CAP_L, 0, STEM, { h = 8, cd = 10, capH = 0.8 })
	shroom(m, CFrame.new(7, G, 3) * CFrame.Angles(0, 0, rad(8)), 1.5, CAP, CAP_L, 0, STEM, { h = 7, cd = 9, capH = 0.8 })
	shroom(m, CFrame.new(-6.5, G, -2) * CFrame.Angles(rad(-6), 0, 0), 1.2, CAP, CAP_L, 0, STEM, { h = 7, cd = 9, capH = 0.8 })
	shroom(m, CFrame.new(2, G, -7), 0.8, CAP, CAP_L, 0, STEM, { h = 6, cd = 8, capH = 0.8 })
	-- пятна-веснушки по большой шляпке
	local top = CFrame.new(0, G + 21.4, 0)
	for i = 1, many(10, 5) do
		local a = i * 1.7
		local rr = 3 + (i % 3) * 3.2
		part(m, BALL, V3(1.6, 0.5, 1.6), top * CFrame.new(math.cos(a) * rr, 1.6 - rr * 0.18, math.sin(a) * rr), C(222, 206, 180))
	end
	pins(m, V3(-3, G, 6.4), 5, CAP, CAP_L, 2)
	pins(m, V3(6, G, -4.4), 4, CAP, CAP_L, 3)
	floor(m, G, 0.4)
	T.ladybug(m, CFrame.new(V3(-1.6, G + 21.4, 5.4)) * CFrame.Angles(rad(-25), 0, 0), 1.2)
	T.snail(m, CFrame.new(7, G + 0.6, 7.2) * CFrame.Angles(0, rad(-40), 0), 0.9)
	T.dew(m, CFrame.new(7, G + 14.6, 3) * CFrame.new(1.8, 0, 1), 1.4)
end

function Mushroom.plants.Toadstool(m)
	local G = T.mound(m, 9.5, SOIL, SOIL_D)
	local RED, RED_L = C(230, 50, 50), C(255, 110, 100)
	shroom(m, CFrame.new(0, G, 0) * CFrame.Angles(0, 0, rad(-4)), 2.8, RED, RED_L, 9, T.WHITE, { h = 8, cd = 12, capH = 0.6 })
	shroom(m, CFrame.new(7.5, G, 3) * CFrame.Angles(0, 0, rad(10)), 1.4, RED, RED_L, 6, T.WHITE, { h = 8, cd = 11, capH = 0.6 })
	shroom(m, CFrame.new(-7, G, -3) * CFrame.Angles(rad(-8), 0, 0), 1.1, RED, RED_L, 5, T.WHITE, { h = 8, cd = 11, capH = 0.6 })
	shroom(m, CFrame.new(3, G, -8), 0.7, C(240, 70, 60), RED_L, 4, T.WHITE, { h = 7, cd = 10, capH = 0.6 })
	-- обрывки покрывала по кромке большой шляпки и вольва у ножки
	local cc = CFrame.new(0, G + 21.4, 0)
	for k = 1, many(8, 4) do
		local a = k * 0.785 + 0.3
		part(m, BALL, V3(2.6, 1.0, 2.2), cc * CFrame.new(math.cos(a) * 14.6, -1.4, math.sin(a) * 14.6) * CFrame.Angles(0, -a, rad(-35)), T.WHITE)
	end
	for k = 1, many(10, 5) do
		local a = k / 10 * math.pi * 2
		part(m, BALL, V3(1.6, 2.4, 1.6), CFrame.new(math.cos(a) * 3.4, G + 1.6, math.sin(a) * 3.4), STEM_D)
	end
	pins(m, V3(-3.4, G, 7), 4, RED, RED_L, 6)
	floor(m, G, 1.4)
	T.snail(m, CFrame.new(7.5, G + 15.6, 3) * CFrame.Angles(0, rad(30), 0), 1.0)
	-- лягушка на малой шляпке слева
	local fr = CFrame.new(-7, G + 13.2, -3) * CFrame.Angles(0, rad(120), 0)
	part(m, BALL, V3(3.2, 2.0, 3.8), fr, C(110, 200, 90))
	part(m, BALL, V3(2.4, 1.4, 2.2), fr * CFrame.new(0, 0.8, 1.4), C(110, 200, 90))
	part(m, BALL, V3(2.6, 0.9, 2.6), fr * CFrame.new(0, -0.7, 0.2), C(200, 240, 170))
	for k = -1, 1, 2 do
		part(m, BALL, V3(1.0, 1.0, 1.0), fr * CFrame.new(k * 0.9, 1.5, 1.8), T.WHITE)
		part(m, BALL, V3(0.5, 0.5, 0.4), fr * CFrame.new(k * 0.9, 1.5, 2.3), T.INK)
		part(m, BALL, V3(1.4, 0.7, 2.0), fr * CFrame.new(k * 1.9, -0.7, -0.6) * CFrame.Angles(0, k * rad(30), 0), C(90, 180, 80))
	end
	T.butterfly(m, V3(8, G + 24, -4), rad(50), C(255, 200, 80), C(230, 140, 50))
end

function Mushroom.plants.ShelfFungus(m)
	local G = T.mound(m, 9.5, SOIL, SOIL_D)
	local BK, BK_D, BK_L = C(120, 84, 56), C(90, 60, 40), C(150, 108, 70)
	-- пень с корой в бороздах и заплатах, годовыми кольцами на срезе,
	-- корнями и дуплом, по нему ярусы полок-трутовиков полукругом
	-- с концентрическими полосами, «индюшачьи хвосты» помельче между ними,
	-- капли слизи с кромок, мох, плющ, крошки-грибы и жуки
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(2), 0, rad(-3))
	local H = 24
	part(m, CYL, V3(H, 10, 10), base * CFrame.new(0, H / 2, 0) * UP, BK)
	part(m, BALL, V3(13, 4.4, 13), base * CFrame.new(0, 1, 0), BK_D)
	part(m, CYL, V3(1.0, 9.4, 9.4), base * CFrame.new(0, H + 0.2, 0) * UP, C(196, 150, 100))
	for k = 1, 4 do
		part(m, CYL, V3(0.3, 8 - k * 1.7, 8 - k * 1.7), base * CFrame.new(0, H + 0.5 + k * 0.05, 0) * UP, (k % 2 == 0) and C(196, 150, 100) or C(170, 126, 80))
	end
	part(m, BALL, V3(1.4, 0.5, 4.4), base * CFrame.new(1.2, H + 0.7, 0) * CFrame.Angles(0, 0.4, 0), BK)
	-- борозды коры и заплаты
	for i = 1, many(14, 7) do
		part(m, BALL, V3(1.4, 7, 1.0), base * CFrame.Angles(0, i * 0.45, 0) * CFrame.new(0, 4 + (i % 3) * 5.5, -5) * CFrame.Angles(0, 0, rad((i % 2 == 0) and 8 or -8)), BK_D)
	end
	for i = 1, many(8, 4) do
		part(m, BALL, V3(2.6, 3.4, 0.9), base * CFrame.Angles(0, i * 0.8 + 0.3, 0) * CFrame.new(0, 5 + (i % 4) * 4.4, -5.1), (i % 2 == 0) and BK_L or C(140, 100, 66))
	end
	-- дупло с совёнком? — тёмное дупло и грибок в нём
	part(m, BALL, V3(3.6, 4.4, 2), base * CFrame.Angles(0, 2.4, 0) * CFrame.new(0, 14, -4.6), C(40, 28, 24))
	shroom(m, base * CFrame.Angles(0, 2.4, 0) * CFrame.new(0, 12.4, -4.2), 0.32, C(255, 190, 90), C(255, 226, 160), 0, STEM, { h = 5, cd = 7, capH = 0.5, lite = true })
	-- корни
	for i = 1, 6 do
		local a = i * 1.05 + 0.4
		T.cyl(m, base.Position + V3(0, 1, 0), base.Position + V3(math.cos(a) * 7.5, -0.4, math.sin(a) * 7.5), 2.4, BK, 0.4)
		part(m, BALL, V3(2.8, 1.5, 2.8), CFrame.new(base.Position + V3(math.cos(a) * 7.5, -0.2, math.sin(a) * 7.5)), BK)
	end
	-- полки: полукупол из стены пня, верх в концентрических полосах,
	-- волнистая кромка, снизу поры и капли
	local tiers = many(12, 6)
	for i = 1, tiers do
		local a = 0.3 + i * 0.7
		local y = 2.5 + (i - 1) * (20 / math.max(tiers - 1, 1))
		local w = 10.5 - (i % 3) * 2.0
		local sf = base * CFrame.new(math.cos(a) * 4.6, y, math.sin(a) * 4.6) * CFrame.Angles(0, -a - rad(90), 0) * CFrame.Angles(rad(-5), 0, 0)
		local top = (i % 2 == 0) and C(230, 150, 70) or C(255, 190, 90)
		part(m, BALL, V3(w, 2.2, w * 0.72), sf * CFrame.new(0, 0, -w * 0.12), top)
		part(m, BALL, V3(w * 0.92, 0.5, w * 0.66), sf * CFrame.new(0, -1.0, -w * 0.12), C(250, 240, 220))
		-- концентрические полосы по верху
		local bands = { C(255, 226, 160), C(200, 120, 60), C(255, 210, 120), C(180, 100, 50) }
		for k = 1, 4 do
			local f = 0.82 - k * 0.16
			part(m, BALL, V3(w * f, 0.36, w * 0.72 * f), sf * CFrame.new(0, 0.78 + k * 0.08, -w * 0.12), bands[k])
		end
		-- волнистый край
		for k = 1, many(6, 3) do
			local ea = (k / 7 - 0.5) * 2.6
			part(m, BALL, V3(w * 0.2, 0.9, w * 0.16), sf * CFrame.new(math.sin(ea) * w * 0.44, -0.2, -w * 0.12 - math.cos(ea) * w * 0.32), (k % 2 == 0) and top or C(255, 226, 160))
		end
		-- поры снизу и капля слизи с кромки
		for k = 1, many(5, 2) do
			part(m, BALL, V3(0.6, 0.25, 0.6), sf * CFrame.new((k - 3) * w * 0.14, -1.2, -w * 0.2), C(230, 216, 190))
		end
		if i % 3 == 0 then
			local dr = part(m, BALL, V3(0.7, 1.5, 0.7), sf * CFrame.new(w * 0.2, -1.5, -w * 0.42), C(240, 230, 190))
			dr.Transparency = 0.2
		end
		-- грибок-крошка на полке
		if i % 4 == 1 then
			shroom(m, sf * CFrame.new(-w * 0.14, 1.0, -w * 0.2), 0.24, C(255, 190, 90), C(255, 226, 160), 0, STEM, { h = 5, cd = 7, capH = 0.5, lite = true })
		end
	end
	-- «индюшачьи хвосты»: мелкие веерные полки между большими
	for i = 1, many(8, 4) do
		local a = 0.65 + i * 0.7
		local y = 4 + i * 2.4
		local sf = base * CFrame.new(math.cos(a) * 4.8, y, math.sin(a) * 4.8) * CFrame.Angles(0, -a - rad(90), 0) * CFrame.Angles(rad(-4), 0, 0)
		for k = 1, 3 do
			local w = 5.4 - k * 1.2
			part(m, BALL, V3(w, 0.7, w * 0.7), sf * CFrame.new(0, k * 0.3, -w * 0.1), ({ C(120, 90, 100), C(200, 170, 150), C(90, 70, 80) })[k])
		end
	end
	-- мох на пне, плющ с листьями, грибочки-крошки, жуки, улитка
	for i = 1, many(6, 3) do
		part(m, BALL, V3(4, 2.2, 3.4), base * CFrame.Angles(0, i * 1.1, 0) * CFrame.new(0, 2 + (i % 2) * 16, -4.6), MOSSY[(i % 2) + 1])
	end
	T.moss(m, (base * CFrame.new(-2, H + 0.6, -2)).Position, 3.6, MOSSY[1], MOSSY[2], 3)
	local vine = { base.Position + V3(5.2, 0.5, 1), base.Position + V3(5.4, 6, 3), base.Position + V3(4.6, 12, 4.4), base.Position + V3(3, 18, 4.8), base.Position + V3(1, H + 1, 4) }
	T.rope(m, vine, 1.0, 0.6, C(80, 150, 70), C(120, 190, 100))
	for k = 1, #vine - 1 do
		part(m, BALL, V3(2.4, 0.5, 3.2), CFrame.new(vine[k] + V3(1.2, 0.4, 0.6)) * CFrame.Angles(0, k * 1.3, rad(-25)), MOSSY[(k % 2) + 1])
	end
	shroom(m, CFrame.new(8, G, -4), 0.5, C(255, 190, 90), C(255, 226, 160), 0, STEM, { h = 6, cd = 8, capH = 0.5 })
	shroom(m, CFrame.new(-7, G, 5), 0.42, C(230, 150, 70), C(255, 226, 160), 0, STEM, { h = 6, cd = 8, capH = 0.5 })
	shroom(m, CFrame.new(6, G, 6), 0.36, C(255, 190, 90), C(255, 226, 160), 0, STEM, { h = 6, cd = 8, capH = 0.5 })
	shroom(m, base * CFrame.new(2.4, H + 0.6, 1.4), 0.3, C(255, 190, 90), C(255, 226, 160), 0, STEM, { h = 5, cd = 7, capH = 0.5 })
	pins(m, V3(-4, G, -7), 4, C(255, 190, 90), C(255, 226, 160), 4)
	T.beetle(m, base * CFrame.new(-0.6, H + 0.8, 1.6) * CFrame.Angles(0, rad(40), 0), 1.1, C(60, 120, 200))
	T.beetle(m, base * CFrame.Angles(0, 1.9, 0) * CFrame.new(0, 9, -5.2) * CFrame.Angles(rad(-90), 0, 0), 0.9, C(200, 80, 60))
	T.snail(m, CFrame.new(-6.6, G + 0.6, -6) * CFrame.Angles(0, rad(30), 0), 0.9)
	floor(m, G, 0.8, { myc = C(236, 220, 200) })
end

function Mushroom.plants.Puffball(m)
	local G = T.mound(m, 9.5, SOIL, SOIL_D)
	local PF, PF_D, WART = C(246, 240, 226), C(214, 200, 176), C(230, 220, 200)
	local c = V3(0, G + 9, 0)
	part(m, BALL, V3(20, 18, 20), CFrame.new(c), PF)
	part(m, BALL, V3(10, 4, 10), CFrame.new(c - V3(0, 8, 0)), PF_D)
	part(m, BALL, V3(6, 3, 6), CFrame.new(c + V3(-5, 6, -4)), T.WHITE)
	T.speckle(m, CFrame.new(c), 20, 18, 20, 40, 2.0, { WART, PF_D }, 12, { -0.4, 0.95 })
	T.speckle(m, CFrame.new(c), 20.4, 18.4, 20.4, 18, 0.9, { C(200, 186, 160) }, 5, { -0.6, 0.9 })
	-- трещины по коже
	for k = 1, many(6, 3) do
		local a = k * 1.05 + 0.2
		local dir = T.dir(a, 0.3 + (k % 2) * 0.25)
		local at = c + dir * 9.6
		part(m, BALL, V3(0.5, 0.5, 3.4), CFrame.lookAt(at, at + dir) * CFrame.Angles(0, 0, k) * CFrame.Angles(rad(90), 0, 0), C(200, 186, 160))
	end
	part(m, CYL, V3(1.0, 4, 4), CFrame.new(c + V3(0, 9, 0)) * UP, C(120, 100, 90))
	part(m, CYL, V3(0.6, 2.4, 2.4), CFrame.new(c + V3(0, 9.4, 0)) * UP, C(60, 50, 50))
	spores(m, c + V3(0, 10, 0), 26, 5, C(220, 210, 240), 4)
	for k = 1, many(8, 4) do
		local a = k * 0.785
		local r = part(m, BALL, V3(1.4, 0.7, 1.4), CFrame.new(c + V3(math.cos(a) * 3.2, 10.2 + (k % 3) * 1.4, math.sin(a) * 3.2)), C(220, 210, 240), NEON)
		r.Transparency = 0.35
	end
	-- дождевики поменьше вокруг, один лопнувший с рваным краем
	for i, o in ipairs({ { 9, 3, 0.55 }, { -8, -4, 0.45 }, { 2, -9, 0.35 } }) do
		local cc = V3(o[1], G + 9 * o[3], o[2])
		part(m, BALL, V3(18 * o[3], 16 * o[3], 18 * o[3]), CFrame.new(cc), PF)
		T.speckle(m, CFrame.new(cc), 18 * o[3], 16 * o[3], 18 * o[3], 14, 1.4 * o[3] + 0.4, { WART }, 3 + i, { -0.3, 0.9 })
		if i == 1 then
			part(m, CYL, V3(0.6, 3.4, 3.4), CFrame.new(cc + V3(0, 8 * o[3], 0)) * UP, C(60, 50, 50))
			for k = 1, 6 do
				local a = k * 1.05
				part(m, BALL, V3(1.4, 0.8, 1.6), CFrame.new(cc + V3(math.cos(a) * 2, 8 * o[3] - 0.1, math.sin(a) * 2)) * CFrame.Angles(0, -a, rad(30)), PF_D)
			end
			spores(m, cc + V3(0, 9 * o[3], 0), 10, 2.4, C(220, 210, 240), 9)
		end
	end
	floor(m, G, 1.1)
	T.beetle(m, CFrame.new(c + V3(3, 8.6, 6)) * CFrame.Angles(rad(-30), rad(20), 0), 1.0, C(120, 60, 40))
	T.snail(m, CFrame.new(-4, G + 0.6, 7) * CFrame.Angles(0, rad(50), 0), 0.8)
end

function Mushroom.plants.CoralFungus(m)
	local G = T.mound(m, 9.5, SOIL, SOIL_D)
	local PK, PK_L, PK_D, TIP = C(255, 150, 170), C(255, 200, 210), C(230, 110, 140), C(255, 236, 210)
	-- рогатик: розовые рожки ветвятся в четыре колена из общей подушки,
	-- по стволикам бугорки-полипы, кончики светлые с зубчиками, между
	-- рожками тонкие нити-«усики», капли росы, кораллы-крошки вокруг
	part(m, BALL, V3(12, 4, 12), CFrame.new(0, G + 1.4, 0), PK_D)
	part(m, BALL, V3(8, 3, 8), CFrame.new(0, G + 2.6, 0), PK)
	for k = 1, many(10, 5) do
		local a = k * 0.63
		part(m, BALL, V3(1.6, 1.0, 1.6), CFrame.new(math.cos(a) * 5, G + 2.4, math.sin(a) * 5), PK_L)
	end
	local function horn(p, dirv, len, d, depth, seed)
		local q = p + dirv * len
		T.cyl(m, p, q, d, (depth >= 2) and PK_L or PK, 0.4)
		part(m, BALL, V3(d * 1.15, d * 1.15, d * 1.15), CFrame.new(q), (depth >= 3) and TIP or ((depth >= 2) and PK_L or PK))
		-- бугорки-полипы по стволику
		for k = 1, (depth <= 1) and many(3, 1) or 1 do
			local t = k / 4
			local at = p:Lerp(q, t)
			local a = seed + k * 2.1
			part(m, BALL, V3(d * 0.4, d * 0.32, d * 0.4), CFrame.new(at + V3(math.cos(a) * d * 0.5, 0, math.sin(a) * d * 0.5)), (depth % 2 == 0) and PK_L or PK)
		end
		if depth >= 2 then
			-- зубчики на кончиках
			for k = 1, 3 do
				local a = seed + k * 2.1
				part(m, BALL, V3(d * 0.35, d * 0.9, d * 0.35), CFrame.new(q + V3(math.cos(a) * d * 0.45, d * 0.5, math.sin(a) * d * 0.45)) * CFrame.Angles(0, -a, rad(-25)), TIP)
			end
			if depth >= 3 then
				local gl = part(m, BALL, V3(d * 0.6, d * 0.6, d * 0.6), CFrame.new(q + V3(0, d * 0.7, 0)), TIP)
				gl.Transparency = 0.1
			end
		end
		if depth < 3 then
			local side = V3(-dirv.Z, 0, dirv.X)
			local twist = V3(math.cos(seed), 0, math.sin(seed)) * 0.25
			horn(q, (dirv + side * 0.8 + twist + V3(0, 0.25, 0)).Unit, len * 0.7, d * 0.72, depth + 1, seed + 1.3)
			horn(q, (dirv - side * 0.8 - twist + V3(0, 0.25, 0)).Unit, len * 0.7, d * 0.72, depth + 1, seed + 2.1)
			if depth == 0 and many(2, 1) > 1 then
				horn(q, (dirv + V3(0, 0.6, 0)).Unit, len * 0.55, d * 0.6, depth + 2, seed + 3.3)
			end
		end
	end
	local n = many(6, 4)
	for i = 1, n do
		local a = i / n * math.pi * 2
		local r = (i == 1) and 0 or 3.6
		local s = (i == 1) and 1.2 or 0.85
		horn(V3(math.cos(a) * r, G + 2, math.sin(a) * r), V3(math.cos(a) * 0.3, 1, math.sin(a) * 0.3).Unit, 8.2 * s, 2.7 * s, 0, i)
	end
	-- усики-нити между рожками с бусинами
	for i = 1, many(6, 3) do
		local a = i * 1.05 + 0.5
		local p0 = V3(math.cos(a) * 4, G + 9 + (i % 3) * 3, math.sin(a) * 4)
		local p1 = V3(math.cos(a + 1.1) * 5, G + 12 + (i % 2) * 4, math.sin(a + 1.1) * 5)
		T.rope(m, { p0, p0:Lerp(p1, 0.5) + V3(0, -1.6, 0), p1 }, 0.35, 0.25, PK_L, PK)
		part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(p0:Lerp(p1, 0.5) + V3(0, -1.6, 0)), TIP)
	end
	-- малые рогатики и бусины росы
	horn(V3(8.2, G + 1, 3), V3(0.3, 1, 0.1).Unit, 4.4, 1.8, 1, 9)
	horn(V3(-7.6, G + 1, -4), V3(-0.3, 1, -0.2).Unit, 3.6, 1.5, 2, 12)
	for k = 1, many(8, 4) do
		local a = k * 0.785 + 0.5
		T.dew(m, CFrame.new(math.cos(a) * 5, G + 12 + (k % 3) * 4, math.sin(a) * 5), 1.1)
	end
	floor(m, G, 0.5, { myc = C(255, 220, 226) })
	T.butterfly(m, V3(-8, G + 22, 6), rad(40), PK_L, PK)
	T.ladybug(m, CFrame.new(V3(4.6, G + 3.4, -3)) * CFrame.Angles(rad(10), rad(-30), 0), 1.0)
	T.snail(m, CFrame.new(6.2, G + 0.6, 6.4) * CFrame.Angles(0, rad(-50), 0), 0.9, PK_L, PK_D)
end

function Mushroom.plants.GlowCap(m)
	local G = T.mound(m, 9.5, SOIL, SOIL_D)
	local CAP, CAP_L, GL = C(60, 190, 170), C(120, 240, 210), C(120, 255, 210)
	local go = { gill = GL, gillD = C(80, 220, 190), gillMat = NEON, dust = C(200, 255, 240) }
	local top = shroom(m, CFrame.new(0, G, 0) * CFrame.Angles(0, 0, rad(-3)), 2.6, CAP, CAP_L, 6, GL, { h = 9, cd = 12, capH = 0.55, gill = GL, gillD = go.gillD, gillMat = NEON, dust = go.dust })
	local lamp = part(m, BALL, V3(4, 2.4, 4), top * CFrame.new(0, -1.6, 0), GL, NEON)
	lamp.Transparency = 0.2
	T.glow(lamp, GL, 24, 1.2)
	shroom(m, CFrame.new(7.5, G, 3) * CFrame.Angles(0, 0, rad(8)), 1.3, CAP, CAP_L, 4, GL, { h = 8, cd = 11, capH = 0.55, gill = GL, gillD = go.gillD, gillMat = NEON, dust = go.dust })
	shroom(m, CFrame.new(-7, G, -3) * CFrame.Angles(rad(-6), 0, 0), 1.0, CAP, CAP_L, 3, GL, { h = 8, cd = 11, capH = 0.55, gill = GL, gillD = go.gillD, gillMat = NEON, dust = go.dust })
	shroom(m, CFrame.new(2, G, -8), 0.7, CAP, CAP_L, 3, GL, { h = 7, cd = 10, capH = 0.55, gill = GL, gillD = go.gillD, gillMat = NEON, dust = go.dust })
	-- светящиеся жилки по большой шляпке
	for k = 1, many(8, 4) do
		local a = k * 0.785 + 0.2
		local v = part(m, BALL, V3(0.5, 0.4, 8), top * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0.4, -8) * CFrame.Angles(rad(-28), 0, 0), GL, NEON)
		v.Transparency = 0.15
	end
	-- светящийся мицелий по земле и споры в воздухе
	for i = 1, many(10, 5) do
		local a = i * 0.63 + 0.2
		local r = 6 + (i % 3) * 1.2
		local g = T.cyl(m, V3(0, G + 0.4, 0), V3(math.cos(a) * r, G + 0.5, math.sin(a) * r), 0.6, GL, 0.2, NEON)
		g.Transparency = 0.2
		local k = part(m, BALL, V3(1.2, 0.8, 1.2), CFrame.new(math.cos(a) * r, G + 0.7, math.sin(a) * r), GL, NEON)
		k.Transparency = 0.2
	end
	spores(m, V3(0, G + 12, 0), 18, 8, GL, 6)
	for i = 1, many(6, 3) do
		local a = i * 1.05 + 0.4
		local cf = CFrame.new(math.cos(a) * 8.2, G, math.sin(a) * 8.2)
		part(m, CYL, V3(3, 1.2, 1.2), cf * CFrame.new(0, 1.5, 0) * UP, STEM_D)
		local c = part(m, BALL, V3(2.6, 1.8, 2.6), cf * CFrame.new(0, 3.2, 0), GL, NEON)
		c.Transparency = 0.2
	end
	pins(m, V3(4, G, 7), 4, CAP, CAP_L, 8)
	floor(m, G, 1.6, { mycelium = false })
	T.snail(m, CFrame.new(-6, G + 0.6, 6.4) * CFrame.Angles(0, rad(60), 0), 0.9, C(100, 220, 200), C(60, 170, 150))
end

function Mushroom.plants.SporeTower(m)
	local G = T.mound(m, 9.5, SOIL, SOIL_D)
	local PU, PU_L = C(150, 90, 200), C(200, 150, 240)
	-- одна ножка, пять шляпок ярусами, кольца между ними, споры сверху
	local base = CFrame.new(0, G, 0) * CFrame.Angles(0, 0, rad(-3))
	local tiers = { { 0, 2.4, 14 }, { 8, 2.0, 12 }, { 15, 1.7, 10 }, { 21, 1.4, 8 }, { 26, 1.1, 6.5 } }
	for i, tr in ipairs(tiers) do
		local cf = base * CFrame.new(0, tr[1], 0)
		shroom(m, cf, tr[2], (i % 2 == 0) and C(120, 70, 180) or PU, PU_L, 3, T.WHITE, { h = 4, cd = tr[3] / tr[2] * 1.0, capH = 0.45, skirt = false })
		part(m, CYL, V3(1.0, 5.5 * tr[2], 5.5 * tr[2]), cf * CFrame.new(0, 2.6 * tr[2], 0) * UP, C(230, 210, 240))
		-- бусы под кольцом
		for k = 1, many(6, 3) do
			local a = k * 1.05 + i
			part(m, BALL, V3(0.9, 1.2, 0.9), cf * CFrame.new(math.cos(a) * 2.6 * tr[2], 2.0 * tr[2], math.sin(a) * 2.6 * tr[2]), C(230, 210, 240))
		end
	end
	part(m, BALL, V3(3.2, 3.2, 3.2), base * CFrame.new(0, 31.5, 0), PU_L)
	part(m, BALL, V3(1.4, 1.0, 1.4), base * CFrame.new(-0.6, 32.9, -0.5), T.WHITE)
	spores(m, base.Position + V3(0, 33, 0), 22, 5, C(230, 200, 255), 7)
	-- лоза спор по ножке
	for k = 1, many(12, 6) do
		local t = k / 12
		local a = t * math.pi * 4
		local s = part(m, BALL, V3(1.0, 1.0, 1.0), base * CFrame.new(math.cos(a) * 4.2, 3 + t * 24, math.sin(a) * 4.2), C(230, 200, 255), NEON)
		s.Transparency = 0.3
	end
	-- крошки-башенки рядом
	shroom(m, CFrame.new(8, G, 3), 0.7, PU, PU_L, 2, T.WHITE, { h = 7, cd = 9, capH = 0.45 })
	shroom(m, CFrame.new(8, G + 5, 3), 0.5, C(120, 70, 180), PU_L, 2, T.WHITE, { h = 6, cd = 8, capH = 0.45 })
	shroom(m, CFrame.new(-7, G, -4), 0.6, PU, PU_L, 2, T.WHITE, { h = 7, cd = 9, capH = 0.45 })
	pins(m, V3(-3, G, 7.4), 4, PU, PU_L, 5)
	floor(m, G, 0.9)
	T.butterfly(m, V3(9, G + 26, -5), rad(-60), C(220, 180, 255), C(160, 100, 220))
end

function Mushroom.plants.LanternShroom(m)
	local G = T.mound(m, 10, SOIL, SOIL_D)
	local AMB, AMB_L, GL, STM = C(255, 170, 60), C(255, 210, 120), C(255, 240, 180), C(120, 90, 130)
	-- высокая ножка с бусами по спирали, шляпка-колокол с окнами, обод,
	-- бахрома, лужа света, цепочки фонариков, мотыльки
	local base = CFrame.new(0, G, 0) * CFrame.Angles(0, 0, rad(-3))
	local H = 22
	part(m, CYL, V3(H, 5, 5), base * CFrame.new(0, H / 2, 0) * UP, STM)
	part(m, BALL, V3(7, 3, 7), base * CFrame.new(0, 0.8, 0), STM)
	for k = 1, many(6, 3) do
		local a = k * 1.05
		part(m, BALL, V3(1.6, 3, 1.4), base * CFrame.new(math.cos(a) * 3.2, 1.6, math.sin(a) * 3.2) * CFrame.Angles(0, -a, rad(-20)), C(100, 74, 110))
	end
	for k = 1, many(4, 2) do
		part(m, BALL, V3(5.4, 0.6, 5.4), base * CFrame.new(0, 4 + k * 4.2, 0), C(100, 74, 110))
	end
	for i = 1, many(24, 10) do
		local t = i / 24
		local a = t * math.pi * 5
		local b = part(m, BALL, V3(1.6, 1.6, 1.6), base * CFrame.new(math.cos(a) * 2.9, 2 + t * 17, math.sin(a) * 2.9), C(255, 220, 120), NEON)
		b.Transparency = 0.15
	end
	local cap = base * CFrame.new(0, H + 2, 0)
	part(m, BALL, V3(24, 18, 24), cap, AMB)
	part(m, BALL, V3(8, 4, 8), cap * CFrame.new(-4.4, 7.4, -4), AMB_L)
	part(m, BALL, V3(3, 1.6, 3), cap * CFrame.new(5, 7.6, 3), AMB_L)
	for i = 1, many(18, 8) do
		local a = i * 0.36
		local w = part(m, BALL, V3(3.2, 4.2, 1.4), cap * CFrame.Angles(0, -a, 0) * CFrame.new(0, -1 + (i % 3) * 3, -11.4), GL, NEON)
		w.Transparency = 0.1
		part(m, BALL, V3(3.8, 4.8, 0.8), cap * CFrame.Angles(0, -a, 0) * CFrame.new(0, -1 + (i % 3) * 3, -11.1), C(200, 120, 40))
	end
	local rim = part(m, CYL, V3(1.6, 23, 23), cap * CFrame.new(0, -7.4, 0) * UP, GL, NEON)
	rim.Transparency = 0.15
	T.glow(rim, C(255, 220, 140), 44, 2.4)
	for k = 1, many(18, 8) do
		local a = k / 18 * math.pi * 2
		part(m, BALL, V3(2.2, 4, 2.2), cap * CFrame.new(math.cos(a) * 10.5, -9.5, math.sin(a) * 10.5), AMB_L)
		part(m, BALL, V3(1.0, 1.0, 1.0), cap * CFrame.new(math.cos(a) * 10.5, -11.8, math.sin(a) * 10.5), GL, NEON)
	end
	part(m, BALL, V3(4, 4.6, 4), cap * CFrame.new(0, 10, 0), STM)
	part(m, BALL, V3(1.8, 1.8, 1.8), cap * CFrame.new(0, 12.6, 0), C(255, 220, 120), NEON)
	local pool = part(m, CYL, V3(0.6, 20, 20), CFrame.new(0, G + 0.6, 0) * UP, C(255, 236, 170), NEON)
	pool.Transparency = 0.55
	-- цепочки фонариков от шляпки к земле
	for k = 1, 3 do
		local a = k * 2.1 + 0.4
		local p0 = (cap * CFrame.new(math.cos(a) * 11, -7, math.sin(a) * 11)).Position
		local p1 = V3(math.cos(a) * 11.5, G + 1, math.sin(a) * 11.5)
		T.cyl(m, p0, p1, 0.4, STM, 0.2)
		for j = 1, many(5, 3) do
			local t = j / 6
			local b = part(m, BALL, V3(1.4, 1.8, 1.4), CFrame.new(p0:Lerp(p1, t)), C(255, 220, 120), NEON)
			b.Transparency = 0.15
		end
	end
	-- малые фонарики рядом
	for i, o in ipairs({ { 9, 4, 0.5 }, { -8, -3, 0.42 } }) do
		local b2 = CFrame.new(o[1], G, o[2])
		part(m, CYL, V3(12 * o[3], 3 * o[3], 3 * o[3]), b2 * CFrame.new(0, 6 * o[3], 0) * UP, STM)
		local c2 = b2 * CFrame.new(0, 13 * o[3], 0)
		part(m, BALL, V3(20 * o[3], 15 * o[3], 20 * o[3]), c2, AMB)
		part(m, BALL, V3(5 * o[3], 2.4 * o[3], 5 * o[3]), c2 * CFrame.new(-3 * o[3], 6 * o[3], -3 * o[3]), AMB_L)
		local r2 = part(m, CYL, V3(1.0, 19 * o[3], 19 * o[3]), c2 * CFrame.new(0, -6 * o[3], 0) * UP, GL, NEON)
		r2.Transparency = 0.15
		for k = 1, 6 do
			local w = part(m, BALL, V3(2.2 * o[3], 3 * o[3], 1.0), c2 * CFrame.Angles(0, k * 1.05 + i, 0) * CFrame.new(0, 0, -9.4 * o[3]), GL, NEON)
			w.Transparency = 0.1
		end
		for k = 1, many(8, 4) do
			local a = k * 0.785
			part(m, BALL, V3(1.4 * o[3], 2.4 * o[3], 1.4 * o[3]), c2 * CFrame.new(math.cos(a) * 8.6 * o[3], -7.6 * o[3], math.sin(a) * 8.6 * o[3]), AMB_L)
		end
	end
	spores(m, V3(0, G + 32, 0), 16, 8, C(255, 230, 160), 11)
	T.motes(m, V3(0, G + 14, 0), 10, 12, C(255, 230, 160), 12, 0.6)
	floor(m, G, 0.2, { myc = C(255, 236, 200) })
	T.butterfly(m, cap.Position + V3(14, 4, 6), rad(-40), C(230, 220, 200), C(200, 180, 160))
	T.butterfly(m, V3(-11, G + 20, 8), rad(60), C(255, 230, 150), C(255, 190, 80))
	T.snail(m, CFrame.new(6, G + 0.6, -7.4) * CFrame.Angles(0, rad(-70), 0), 0.9, C(255, 200, 120), C(230, 150, 60))
end

return Mushroom
