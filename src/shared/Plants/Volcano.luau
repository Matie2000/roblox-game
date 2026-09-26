--!nonstrict
-- Biome 8: volcano. Мультяшный набор (22 сентября 2026, второй проход:
-- владелец — «слишком мало деталей… больше внимания деталям»). Язык карты
-- через Toon, 500–800 деталей на растение при detail 1; лава — неон.
-- У подножия обожжённая земля с трещинами лавы, угли, пепельные горки,
-- обсидиановая крошка, искры в воздухе; на камне — трещины, слои, корка.
local T = require(script.Parent.Toon)
local Common = require(script.Parent.Common)
local part, many, C = T.part, T.many, T.C
local BALL, CYL, BLOCK = T.BALL, T.CYL, T.BLOCK
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON
local UP = CFrame.Angles(0, 0, rad(90))

local Volcano = { seeds = {}, plants = {} }
Volcano.name = "Volcano"

Volcano.order = {
	{ slot = 1, seed = "EmberSeed",   plant = "EmberShrub" },
	{ slot = 2, seed = "AshSeed",     plant = "AshPalm" },
	{ slot = 3, seed = "BasaltSeed",  plant = "BasaltColumn" },
	{ slot = 4, seed = "CinderSeed",  plant = "CinderFlower" },
	{ slot = 5, seed = "SulfurSeed",  plant = "SulfurBloom" },
	{ slot = 6, seed = "MagmaSeed",   plant = "MagmaVine" },
	{ slot = 7, seed = "PhoenixSeed", plant = "PhoenixTree" },
	{ slot = 8, seed = "CoreSeed",    plant = "HeartOfFire" },
}

local ASH, ASH_D, ASH_L = C(96, 88, 92), C(70, 62, 66), C(130, 122, 126)
local ROCK, ROCK_D, ROCK_L = C(84, 76, 80), C(58, 52, 56), C(120, 110, 114)
local OB, OB_L = C(40, 36, 52), C(90, 84, 110)
local LAVA, LAVA_L, LAVA_D = C(255, 120, 40), C(255, 200, 90), C(230, 70, 30)
local PEB = { ROCK, ROCK_D, ROCK_L }

local function lava(m, shape, size, cf, col)
	local p = part(m, shape, size, cf, col or LAVA, NEON)
	p.Transparency = 0.05
	return p
end

-- угли: светящиеся комья с тёмной коркой
local function embers(m, G, n, r0, r1, seed)
	T.scatter(m, G, n, r0, r1, function(at, a, i)
		local d = 1.8 + (i % 2) * 0.6
		lava(m, BALL, V3(d, 1.0, d * 0.8), CFrame.new(at + V3(0, 0.4, 0)) * CFrame.Angles(0, a, 0), (i % 2 == 0) and LAVA or LAVA_L)
		part(m, BALL, V3(d * 0.6, 0.6, d * 0.4), CFrame.new(at + V3(d * 0.2, 0.75, 0)) * CFrame.Angles(0, a + 0.5, 0), ROCK_D)
	end, seed)
end

-- дымок: столбик полупрозрачных клубов с искрой внутри
local function smoke(m, at, n, s)
	for i = 1, many(n, 3) do
		local d = (2.2 + i * 0.7) * s
		local p = part(m, BALL, V3(d, d * 0.9, d), CFrame.new(at + V3(math.sin(i * 1.4) * s, i * 2.6 * s, math.cos(i * 1.1) * s)), C(150, 140, 150))
		p.Transparency = 0.35 + i * 0.08
		if i <= 2 then
			local sp = part(m, BALL, V3(0.6 * s, 0.6 * s, 0.6 * s), CFrame.new(at + V3(math.sin(i * 2.4) * s * 1.4, i * 2.2 * s, math.cos(i * 1.9) * s)), LAVA_L, NEON)
			sp.Transparency = 0.2
		end
	end
end

-- трещины лавы по камню: ломаные неоновые полосы с тёмной каймой
local function cracks(m, cf, sx, sy, sz, n, seed, rim)
	local rng = Random.new(seed or 1)
	for _ = 1, many(n, 2) do
		local a = rng:NextNumber(0, math.pi * 2)
		local y = rng:NextNumber(-0.3, 0.5)
		for k = 0, 2 do
			local aa = a + k * 0.25
			local dir = T.dir(aa, y + k * 0.15)
			local at = cf * CFrame.new(dir.X * sx * 0.5, dir.Y * sy * 0.5, dir.Z * sz * 0.5)
			local f = CFrame.lookAt(at.Position, (cf * CFrame.new(dir.X * sx, dir.Y * sy, dir.Z * sz)).Position) * CFrame.Angles(rad(-90), 0, 0) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
			if rim ~= false then
				part(m, BALL, V3(1.1, 0.5, 2.8), f * CFrame.new(0, -0.05, 0), ROCK_D)
			end
			lava(m, BALL, V3(0.7, 0.6, 2.4), f, (k % 2 == 0) and LAVA or LAVA_L)
		end
	end
end

-- пузыри лавы в луже
local function bubbles(m, at, n, r, seed)
	local rng = Random.new(seed or 3)
	for i = 1, many(n, 3) do
		local a = rng:NextNumber(0, math.pi * 2)
		local rr = rng:NextNumber(0, r)
		local d = 1.0 + rng:NextNumber(0, 1.2)
		lava(m, BALL, V3(d, d * 0.7, d), CFrame.new(at + V3(math.cos(a) * rr, 0.3, math.sin(a) * rr)), (i % 2 == 0) and LAVA_L or LAVA)
		if i % 2 == 0 then
			part(m, BALL, V3(d * 0.4, d * 0.3, d * 0.4), CFrame.new(at + V3(math.cos(a) * rr - d * 0.2, 0.3 + d * 0.3, math.sin(a) * rr - d * 0.2)), C(255, 240, 200))
		end
	end
end

-- обугленный росток: три тёмных стебелька с тлеющей верхушкой
local function charred(m, at, s, seed)
	for k = 1, 3 do
		local a = seed + k * 2.1
		local p1 = at + V3(math.cos(a) * 0.8 * s, 3.4 * s + (k % 2) * s, math.sin(a) * 0.8 * s)
		T.cyl(m, at, p1, 0.5 * s, C(50, 44, 48), 0.2)
		lava(m, BALL, V3(0.7 * s, 0.7 * s, 0.7 * s), CFrame.new(p1), (k % 2 == 0) and LAVA or LAVA_D)
	end
	part(m, BALL, V3(2.2 * s, 0.8 * s, 2 * s), CFrame.new(at + V3(0, 0.3, 0)), ROCK_D)
end

-- подножие: обожжённая земля — трещины лавы по кругу, угли, пепельные
-- горки, обсидиановая крошка, обугленные ростки, искры в воздухе
local function floor(m, G, seed, opts)
	opts = opts or {}
	local rng = Random.new(seed * 100)
	for i = 1, many(6, 3) do
		local a = seed + i * 1.05
		local r = 4 + rng:NextNumber(0, 3)
		local p0 = V3(math.cos(a) * r, G + 0.35, math.sin(a) * r)
		local p1 = V3(math.cos(a + 0.3) * (r + 2.4), G + 0.35, math.sin(a + 0.3) * (r + 2.4))
		local p2 = V3(math.cos(a + 0.15) * (r + 4), G + 0.35, math.sin(a + 0.15) * (r + 4))
		part(m, BALL, V3(1.2, 0.45, (p1 - p0).Magnitude + 0.6), CFrame.lookAt(p0:Lerp(p1, 0.5), p1), ROCK_D)
		lava(m, BALL, V3(0.6, 0.5, (p1 - p0).Magnitude + 0.4), CFrame.lookAt(p0:Lerp(p1, 0.5) + V3(0, 0.05, 0), p1), (i % 2 == 0) and LAVA or LAVA_L)
		lava(m, BALL, V3(0.5, 0.45, (p2 - p1).Magnitude + 0.3), CFrame.lookAt(p1:Lerp(p2, 0.5) + V3(0, 0.05, 0), p2), LAVA)
	end
	embers(m, G, opts.embers or 7, 4.5, 8.5, seed)
	T.pebbles(m, G, 5, 6.5, 8.5, PEB, seed + 0.7)
	for i = 1, many(3, 2) do
		local a = seed + 1.4 + i * 2.1
		local at = V3(math.cos(a) * 7.2, G, math.sin(a) * 7.2)
		part(m, BALL, V3(4.4, 1.6, 4), CFrame.new(at + V3(0, 0.5, 0)), ASH_L)
		part(m, BALL, V3(2.6, 1.2, 2.4), CFrame.new(at + V3(0.6, 1.1, -0.4)), ASH)
	end
	T.scatter(m, G, 6, 5.5, 8.6, function(at, a, i)
		part(m, BLOCK, V3(1.2 + (i % 2) * 0.5, 0.8, 1.0), CFrame.new(at + V3(0, 0.4, 0)) * CFrame.Angles(0, a + i, rad(15)), (i % 2 == 0) and OB or OB_L)
	end, seed + 2.3)
	for i = 1, many(2, 1) do
		local a = seed + 0.6 + i * 3.1
		charred(m, V3(math.cos(a) * 7.6, G, math.sin(a) * 7.6), 1.0, seed + i)
	end
	T.motes(m, V3(0, G + 8, 0), opts.sparks or 8, 9, LAVA_L, seed * 3, 0.55, 0.25)
end

----------------------------------------------------------------
-- СЕМЕЧКИ
----------------------------------------------------------------
function Volcano.seeds.EmberSeed(m)
	T.seedPad(m, ASH, ASH_D, 12)
	-- уголь с трещинами, корка плитами, дымок, искры
	local cf = CFrame.new(0, 7, 0) * CFrame.Angles(rad(8), rad(20), rad(-6))
	T.kernel(m, cf, 13, 12, 12, ROCK_D, ROCK_L, nil)
	T.speckle(m, cf, 13, 12, 12, 10, 1.6, { ROCK }, 3)
	cracks(m, cf, 13, 12, 12, 6, 4)
	lava(m, BALL, V3(4, 2, 4), cf * CFrame.new(0, 5.6, 0), LAVA)
	lava(m, BALL, V3(2, 1, 2), cf * CFrame.new(0.4, 6.4, 0), LAVA_L)
	smoke(m, (cf * CFrame.new(0, 7, 0)).Position, 4, 0.8)
	embers(m, 0.6, 4, 5, 5.6, 0.7)
	T.motes(m, V3(0, 9, 0), 5, 5, LAVA_L, 2, 0.5)
end

function Volcano.seeds.AshSeed(m)
	T.seedPad(m, ASH, ASH_D, 12)
	-- орех в пепле: серая горка с угольками, бурый орех с бороздами
	-- и волокном на макушке, пепельные хлопья
	part(m, BALL, V3(14, 4, 12), CFrame.new(0, 2, 0), ASH_L)
	part(m, BALL, V3(8, 2.4, 7), CFrame.new(2, 3.4, -1), C(150, 142, 146))
	part(m, BALL, V3(5, 1.6, 5), CFrame.new(-4, 3.2, 2), C(150, 142, 146))
	local cf = CFrame.new(0, 8, 0) * CFrame.Angles(rad(6), rad(-24), rad(8))
	T.kernel(m, cf, 10, 12, 9.5, C(120, 84, 56), C(160, 116, 80), C(90, 60, 40))
	for i = 1, many(8, 4) do
		part(m, BALL, V3(1.0, 9, 0.9), cf * CFrame.Angles(0, i * 0.785, 0) * CFrame.new(0, 0, -4.8) * CFrame.Angles(0, 0, rad(6)), C(90, 60, 40))
	end
	T.speckle(m, cf, 10, 12, 9.5, 10, 0.9, { C(160, 116, 80) }, 6, { -0.3, 0.6 })
	for i = 1, many(8, 4) do
		local a = i * 0.785
		part(m, BALL, V3(0.6, 5, 0.6), cf * CFrame.new(math.cos(a) * 1.6, 7.5, math.sin(a) * 1.6) * CFrame.Angles(0, -a, rad(20 + (i % 2) * 15)), C(200, 170, 130))
	end
	for i = 1, many(6, 3) do
		local a = i * 1.05
		part(m, BALL, V3(1.2, 0.3, 1.0), CFrame.new(math.cos(a) * 4.4, 4 + (i % 3) * 2, math.sin(a) * 4.4) * CFrame.Angles(0, a, rad(20)), C(180, 172, 176))
	end
	embers(m, 0.6, 3, 5, 5.6, 1.3)
	smoke(m, V3(5, 3, 3), 3, 0.5)
end

function Volcano.seeds.BasaltSeed(m)
	T.seedPad(m, ASH, ASH_D, 12)
	-- барабан базальта: шестигранник из трёх блоков с рёбрами и полосами
	-- слоёв, трещина с лавой, крошка у подошвы
	local cf = CFrame.new(0, 7, 0) * CFrame.Angles(0, rad(15), rad(-4))
	for k = 0, 2 do
		part(m, BLOCK, V3(9, 12, 5.2), cf * CFrame.Angles(0, k * math.pi / 3, 0), (k == 1) and ROCK_D or ROCK)
	end
	for k = 0, 5 do
		part(m, BALL, V3(1.4, 12.5, 1.4), cf * CFrame.Angles(0, k * math.pi / 3 + 0.52, 0) * CFrame.new(0, 0, -4.9), ROCK_L)
	end
	for k = 1, 3 do
		part(m, CYL, V3(0.5, 10.2, 10.2), cf * CFrame.new(0, -5 + k * 3, 0) * UP, (k % 2 == 0) and ROCK_L or ROCK_D)
	end
	part(m, CYL, V3(1.0, 9, 9), cf * CFrame.new(0, 6.3, 0) * UP, ROCK_L)
	part(m, CYL, V3(0.4, 6, 6), cf * CFrame.new(0, 6.6, 0) * UP, ROCK)
	lava(m, BALL, V3(0.8, 7, 0.8), cf * CFrame.new(0, -1, 4.9) * CFrame.Angles(0, 0, rad(12)), LAVA)
	lava(m, BALL, V3(0.7, 4, 0.7), cf * CFrame.new(1.4, 2, 4.9) * CFrame.Angles(0, 0, rad(-30)), LAVA_L)
	lava(m, BALL, V3(2, 0.8, 2), cf * CFrame.new(0, 6.8, 0), LAVA)
	for i = 1, many(6, 3) do
		local a = i * 1.05
		part(m, BLOCK, V3(1.6, 1.2, 1.2), CFrame.new(math.cos(a) * 5.4, 1.2, math.sin(a) * 5.4) * CFrame.Angles(0, a, rad(20)), (i % 2 == 0) and ROCK_D or ROCK_L)
	end
	T.pebbles(m, 0.6, 4, 5, 5.6, PEB, 0.9)
	smoke(m, (cf * CFrame.new(0, 7, 0)).Position, 2, 0.5)
end

function Volcano.seeds.CinderSeed(m)
	T.seedPad(m, ASH, ASH_D, 12)
	-- бутон шлака: чёрные чешуи внахлёст в три ряда вокруг раскалённой
	-- сердцевины, по чешуям светящиеся жилки, дымок
	local cf = CFrame.new(0, 7.4, 0)
	lava(m, BALL, V3(9, 9, 9), cf, LAVA)
	for row = 0, 2 do
		local nn = many(7, 4)
		for i = 1, nn do
			local a = i / nn * math.pi * 2 + row * 0.5
			local sf = cf * CFrame.Angles(0, -a, 0) * CFrame.new(0, -3.4 + row * 3, -4.6 + row * 0.5) * CFrame.Angles(rad(-20 + row * 22), 0, 0)
			part(m, BALL, V3(5, 6.4, 2.4), sf, (i % 2 == 0) and ROCK_D or ROCK)
			lava(m, BALL, V3(0.5, 4, 0.6), sf * CFrame.new(0, 0.4, -1.1), LAVA)
		end
	end
	lava(m, BALL, V3(3, 4, 3), cf * CFrame.new(0, 5, 0), LAVA_L)
	T.cyl(m, V3(0, 1, 0), V3(0.4, 3.5, 0), 2.2, ROCK_D, 0.4)
	for k = 1, 3 do
		part(m, BALL, V3(2.6, 0.5, 2.6), CFrame.new(0.1 * k, 1.2 + k * 0.7, 0), ROCK)
	end
	smoke(m, (cf * CFrame.new(0, 7, 0)).Position, 3, 0.6)
	embers(m, 0.6, 4, 5, 5.6, 2.1)
	T.motes(m, V3(0, 10, 0), 4, 5, LAVA_L, 4, 0.5)
end

function Volcano.seeds.SulfurSeed(m)
	T.seedPad(m, ASH, ASH_D, 12)
	local SU, SU_L, SU_D = C(240, 210, 60), C(255, 240, 130), C(200, 160, 40)
	-- серный самородок: жёлтый ком с иглами-кристаллами во все стороны,
	-- налёт-пудра, парок
	local cf = CFrame.new(0, 6.6, 0) * CFrame.Angles(rad(6), rad(20), 0)
	T.kernel(m, cf, 11, 9, 10, SU, SU_L, SU_D)
	T.speckle(m, cf, 11, 9, 10, 10, 1.0, { SU_D, SU_L }, 5, { -0.4, 0.8 })
	for i = 1, many(16, 8) do
		local a = i * 0.8
		local e = -0.2 + (i % 4) * 0.4
		local dir = T.dir(a, e)
		local len = 4 + (i % 3) * 1.6
		local nf = cf * CFrame.new(dir * 4.5) * CFrame.lookAt(V3(), dir) * CFrame.Angles(rad(-90), 0, 0)
		part(m, BLOCK, V3(1.2, len, 1.2), nf * CFrame.new(0, len / 2, 0), (i % 2 == 0) and SU_L or SU)
		part(m, BALL, V3(0.7, 0.7, 0.7), nf * CFrame.new(0, len, 0), SU_L)
	end
	part(m, BALL, V3(7, 1.6, 6), CFrame.new(-4, 1.6, 3), C(210, 190, 90))
	part(m, BALL, V3(4, 1.2, 3.6), CFrame.new(4, 1.4, -3), C(210, 190, 90))
	smoke(m, V3(5, 3, -2), 3, 0.5)
	T.pebbles(m, 0.6, 3, 5.2, 5.6, PEB, 0.5)
end

function Volcano.seeds.MagmaSeed(m)
	T.seedPad(m, ASH, ASH_D, 12)
	-- лавовый плод в корке: тёмные плиты по светящемуся шару, между ними
	-- швы, капля стекает в лужицу, хвостик
	local cf = CFrame.new(0, 7.6, 0)
	lava(m, BALL, V3(12, 12, 12), cf, LAVA)
	for i = 1, many(12, 6) do
		local a = i * 0.6
		local e = -0.6 + (i % 5) * 0.32
		local dir = T.dir(a, e)
		local pf = cf * CFrame.new(dir * 5.9) * CFrame.lookAt(V3(), dir) * CFrame.Angles(0, 0, i)
		part(m, BALL, V3(4.4, 4, 1.4), pf, ROCK_D)
		part(m, BALL, V3(2.2, 2, 0.8), pf * CFrame.new(0.6, 0.4, 0.5), ROCK)
	end
	lava(m, BALL, V3(1.2, 4, 1.2), cf * CFrame.new(3.4, -5.4, 3.4), LAVA_L)
	lava(m, BALL, V3(2.2, 1.6, 2.2), cf * CFrame.new(3.6, -7.2, 3.6), LAVA)
	lava(m, BALL, V3(4, 0.8, 3.6), CFrame.new(3.8, 0.9, 3.8), LAVA)
	part(m, BALL, V3(2.4, 2, 2.4), cf * CFrame.new(0, 6.6, 0), ROCK)
	T.cyl(m, (cf * CFrame.new(0, 6.6, 0)).Position, (cf * CFrame.new(1.2, 9, 0.6)).Position, 0.7, ROCK_D, 0.3)
	embers(m, 0.6, 3, 5, 5.6, 1.7)
	T.motes(m, V3(0, 9, 0), 4, 5, LAVA_L, 5, 0.5)
end

function Volcano.seeds.PhoenixSeed(m)
	T.seedPad(m, ASH, ASH_D, 12)
	local GD, GD_L = C(255, 200, 70), C(255, 236, 150)
	-- гнездо из веток с перьями, в нём золотое яйцо в огненных трещинах,
	-- по яйцу золотые пятна, огоньки на перьях
	for i = 1, many(14, 7) do
		local a = i * 0.45
		part(m, BALL, V3(2.0, 1.4, 7), CFrame.new(math.cos(a) * 5.4, 2.2, math.sin(a) * 5.4) * CFrame.Angles(0, -a + rad(90) + (i % 2) * 0.5, rad((i % 2) * 20 - 10)), (i % 2 == 0) and C(120, 84, 56) or C(90, 60, 40))
	end
	part(m, BALL, V3(11, 3, 11), CFrame.new(0, 1.6, 0), C(90, 60, 40))
	for i = 1, many(6, 3) do
		local a = i * 1.05 + 0.3
		local pf = CFrame.new(math.cos(a) * 5.6, 3.6, math.sin(a) * 5.6) * CFrame.Angles(0, -a, rad(-40))
		part(m, BALL, V3(1.6, 5, 0.6), pf * CFrame.new(0, 2.4, 0), (i % 2 == 0) and C(255, 120, 40) or C(255, 190, 60))
		part(m, BALL, V3(0.4, 4.6, 0.7), pf * CFrame.new(0, 2.4, 0), C(255, 240, 150))
		lava(m, BALL, V3(0.8, 1.4, 0.6), pf * CFrame.new(0, 5.2, 0), LAVA_L)
	end
	local cf = CFrame.new(0, 8.4, 0) * CFrame.Angles(0, rad(20), rad(-6))
	T.kernel(m, cf, 9.5, 12, 9.5, GD, GD_L, C(220, 160, 40))
	T.speckle(m, cf, 9.5, 12, 9.5, 8, 1.2, { C(220, 160, 40) }, 7, { -0.5, 0.5 })
	cracks(m, cf, 9.5, 12, 9.5, 5, 8, false)
	local g = part(m, BALL, V3(3, 3, 3), cf * CFrame.new(0, 0, 0), LAVA_L, NEON)
	g.Transparency = 0.5
	embers(m, 0.6, 3, 5.2, 5.6, 2.6)
	T.motes(m, V3(0, 10, 0), 5, 5, LAVA_L, 8, 0.5)
end

function Volcano.seeds.CoreSeed(m)
	T.seedPad(m, ASH, ASH_D, 12)
	local GD, GD_L = C(255, 200, 70), C(255, 236, 150)
	-- осколок ядра формой сердца в золотом обруче с бусами, единственная
	-- лампа семечек, корка плитами, искры
	part(m, CYL, V3(2.2, 9, 9), CFrame.new(0, 1.6, 0) * UP, ROCK_D)
	part(m, CYL, V3(0.6, 7, 7), CFrame.new(0, 2.9, 0) * UP, ROCK_L)
	local hoop = CFrame.new(0, 8.6, 0) * CFrame.Angles(0, 0, rad(20))
	T.hoop(m, hoop, 6.4, 16, 1.4, GD)
	T.hoop(m, hoop * CFrame.new(0, 0.6, 0), 6.4, 8, 0.8, GD_L)
	for i = 1, 4 do
		local a = i * 1.57
		T.curl(m, hoop * CFrame.new(math.cos(a) * 6.4, 0.6, math.sin(a) * 6.4) * CFrame.Angles(0, -a, 0), 1.0, 1.2, 0.4, GD_L, 6)
	end
	local hc = CFrame.new(0, 9, 0) * CFrame.Angles(rad(-10), 0, 0)
	for s = -1, 1, 2 do
		lava(m, BALL, V3(5.6, 5.6, 4.4), hc * CFrame.new(s * 2.2, 1.6, 0), LAVA)
	end
	lava(m, BALL, V3(6.4, 6.4, 4), hc * CFrame.new(0, -0.6, 0), LAVA)
	local tip = part(m, BLOCK, V3(4.2, 4.2, 3.4), hc * CFrame.new(0, -3.6, 0) * CFrame.Angles(0, 0, rad(45)), LAVA_D, NEON)
	tip.Transparency = 0.05
	for i = 1, many(8, 4) do
		local a = i * 0.785
		part(m, BALL, V3(2.4, 1.6, 1.0), hc * CFrame.new(math.cos(a) * 3.4, 0.6 + math.sin(a) * 2.6, 2.1), ROCK_D)
		part(m, BALL, V3(2.0, 1.4, 1.0), hc * CFrame.new(math.cos(a + 0.4) * 3.2, 0.6 + math.sin(a + 0.4) * 2.4, -2.1), ROCK_D)
	end
	local core = part(m, BALL, V3(2.4, 2.4, 2.4), hc * CFrame.new(0, 0.4, 0), T.WHITE, NEON)
	T.glow(core, C(255, 150, 80), 14, 0.8)
	for i = 1, many(6, 3) do
		local a = i * 1.05
		local sp = part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(math.cos(a) * 6, 7 + (i % 3) * 3, math.sin(a) * 6), LAVA_L, NEON)
		sp.Transparency = 0.2
	end
	embers(m, 0.6, 3, 5.2, 5.6, 0.2)
end

----------------------------------------------------------------
-- РАСТЕНИЯ
----------------------------------------------------------------
function Volcano.plants.EmberShrub(m)
	local G = T.mound(m, 9.5, ASH, ASH_D)
	local BR, BR_D = C(60, 52, 56), C(40, 34, 38)
	-- обгорелый куст: чёрные ветки-коряги с чешуёй коры, на концах тлеющие
	-- угли, обгорелые листья, дымок, искры
	local c = V3(0, G + 2, 0)
	part(m, BALL, V3(8, 4, 8), CFrame.new(c), BR_D)
	part(m, BALL, V3(5, 2.6, 5), CFrame.new(c + V3(0, 1.4, 0)), BR)
	local n = many(12, 6)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.3
		local d = V3(math.cos(a), 0, math.sin(a))
		local p1 = c + d * (4 + (i % 2) * 2) + V3(0, 6 + (i % 3) * 3, 0)
		local p2 = p1 + d * 4 + V3(0, 5, 0)
		local p3 = p1 - d * 1 + V3(0, 6, 0) + V3(-d.Z, 0, d.X) * 3
		local p4 = p2 + d * 1.5 + V3(0, 2.6, 0) - V3(-d.Z, 0, d.X) * 2
		T.cyl(m, c, p1, 2.4, BR, 0.6)
		part(m, BALL, V3(2.8, 2.8, 2.8), CFrame.new(p1), BR)
		T.cyl(m, p1, p2, 1.6, BR_D, 0.5)
		T.cyl(m, p1, p3, 1.4, BR, 0.5)
		T.cyl(m, p2, p4, 1.0, BR_D, 0.4)
		part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(p2), BR)
		lava(m, BALL, V3(2.6, 2.6, 2.6), CFrame.new(p2 + V3(0, 0.4, 0)), (i % 2 == 0) and LAVA or LAVA_L)
		lava(m, BALL, V3(2.0, 2.0, 2.0), CFrame.new(p3), LAVA_D)
		lava(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(p4), LAVA_L)
		-- чешуя коры и угольки по ветке
		for k = 1, 2 do
			local at = c:Lerp(p1, k / 3)
			lava(m, BALL, V3(1.2, 0.8, 1.2), CFrame.new(at + V3(0, 1.3, 0)), LAVA)
			part(m, BALL, V3(1.4, 0.7, 1.0), CFrame.new(at + V3(d.Z * 1.2, -0.2, -d.X * 1.2)) * CFrame.Angles(0, -a, rad(20)), BR_D)
		end
		-- обгорелые листья на ветке
		for k = 1, many(3, 2) do
			local at = p1:Lerp(p2, k / 4) + V3(0, 0.6, 0)
			part(m, BALL, V3(1.6, 0.4, 2.8), CFrame.new(at) * CFrame.Angles(0, -a + k, rad(-30 + k * 15)), (k % 2 == 0) and C(50, 44, 48) or C(70, 60, 64))
			lava(m, BALL, V3(0.7, 0.35, 1.0), CFrame.new(at + V3(0.4, 0.2, 0.8)) * CFrame.Angles(0, -a + k, 0), LAVA_D)
		end
	end
	smoke(m, c + V3(0, 16, 0), 5, 1.2)
	floor(m, G, 0.9)
end

function Volcano.plants.AshPalm(m)
	local G = T.mound(m, 9.5, ASH, ASH_D)
	local TR, TR_D = C(70, 62, 66), C(48, 42, 46)
	local FR, FR_L = C(110, 100, 104), C(150, 140, 144)
	-- пепельная пальма: серый ствол с кольцами и трещинами лавы, серые листья
	-- с прожилками, лавовые орехи, с макушки стекает лава в лужицы
	local p0, p1, p2 = V3(0, G - 1, 0), V3(2, G + 15, 1), V3(6, G + 28, 2)
	T.cyl(m, p0, p1, 5.2, TR, 1)
	part(m, BALL, V3(5.6, 5.6, 5.6), CFrame.new(p1), TR)
	T.cyl(m, p1, p2, 4.4, TR, 1)
	part(m, BALL, V3(7.5, 3, 7.5), CFrame.new(p0 + V3(0, 1, 0)), TR_D)
	for k = 1, many(5, 3) do
		local a = k * 1.26
		part(m, BALL, V3(3.6, 1.6, 2.2), CFrame.new(p0 + V3(math.cos(a) * 4, 0.8, math.sin(a) * 4)) * CFrame.Angles(0, -a, rad(-18)), TR_D)
	end
	for i = 1, many(10, 5) do
		local t = i / 11
		local at = (t < 0.5) and p0:Lerp(p1, t * 2) or p1:Lerp(p2, (t - 0.5) * 2)
		local dirv = (t < 0.5) and (p1 - p0).Unit or (p2 - p1).Unit
		part(m, CYL, V3(0.8, 5.6 - t * 1.4, 5.6 - t * 1.4), CFrame.lookAt(at, at + dirv) * CFrame.Angles(0, rad(90), 0), TR_D)
		if i % 2 == 0 then
			lava(m, BALL, V3(0.7, 3, 0.7), CFrame.new(at + V3(2.6, 0, 0.6)) * CFrame.Angles(0, 0, rad(15)), LAVA)
			part(m, BALL, V3(1.2, 2.2, 0.8), CFrame.new(at + V3(-2.4, 0.4, 1)) * CFrame.Angles(0, 0.4, rad(-10)), C(90, 82, 86))
		end
	end
	local top = p2 + V3(0.5, 1.5, 0)
	part(m, BALL, V3(6, 5, 6), CFrame.new(top), FR)
	local nf = many(9, 5)
	for i = 1, nf do
		local a = i / nf * math.pi * 2 + 0.3
		local d = V3(math.cos(a), 0, math.sin(a))
		local len = 19
		local pts = { top, top + d * len * 0.32 + V3(0, len * 0.16, 0), top + d * len * 0.66 + V3(0, len * 0.04, 0), top + d * len - V3(0, len * 0.34, 0) }
		for k = 1, 3 do
			local p, q = pts[k], pts[k + 1]
			T.cyl(m, p, q, 1.0, FR_L, 0.3)
			local dirv = (q - p).Unit
			local side = V3(-dirv.Z, 0, dirv.X)
			for j = 1, many(4, 2) do
				local at = p:Lerp(q, (j - 0.5) / 4)
				local w = (3.2 - k * 0.7) * len / 20
				for s = -1, 1, 2 do
					local lf = CFrame.lookAt(at + side * s * w * 1.3, at + side * s * 4 + V3(0, -0.8, 0)) * CFrame.Angles(0, rad(90), 0)
					part(m, BALL, V3(w * 2.6, 0.6, w * 0.9), lf, ((j + k) % 2 == 0) and FR or FR_L)
					part(m, BALL, V3(w * 2.0, 0.4, w * 0.12), lf * CFrame.new(0, 0.2, 0), ((j + k) % 2 == 0) and FR_L or FR)
				end
			end
		end
		if i % 2 == 0 then
			lava(m, BALL, V3(1.4, 0.7, 1.4), CFrame.new(pts[4]), LAVA_L)
		end
	end
	-- лавовые орехи под макушкой
	for i = 1, many(5, 3) do
		local a = i * 1.26 + 0.4
		local at = top + V3(math.cos(a) * 3.6, -2.4, math.sin(a) * 3.6)
		lava(m, BALL, V3(3, 3, 3), CFrame.new(at), LAVA)
		for k = 1, 3 do
			part(m, BALL, V3(1.8, 1.6, 0.8), CFrame.new(at) * CFrame.Angles(0, k * 2.1 + i, rad(20)) * CFrame.new(0, 0, -1.4), ROCK_D)
		end
	end
	-- лава с макушки: ручей по стволу в лужу у корней с пузырями
	lava(m, BALL, V3(5, 2, 5), CFrame.new(top + V3(0, 1, 0)), LAVA)
	T.rope(m, { top + V3(2, -1, 1), p1 + V3(3, 2, 1), p1 + V3(3.4, -6, 1.5), p0 + V3(4, 2, 2) }, 1.4, 1.0, LAVA, LAVA_L, NEON)
	lava(m, BALL, V3(9, 1.2, 8), CFrame.new(p0 + V3(4, 1.2, 2)), LAVA)
	lava(m, BALL, V3(5, 0.9, 4.4), CFrame.new(p0 + V3(6, 1.5, 4)), LAVA_L)
	bubbles(m, p0 + V3(4, 1.6, 2), 5, 3, 7)
	floor(m, G, 1.1)
	smoke(m, top + V3(0, 3, 0), 3, 0.8)
end

function Volcano.plants.BasaltColumn(m)
	local G = T.mound(m, 9.5, ASH, ASH_D)
	-- орган из шестигранных столбов разной высоты с полосами слоёв и рёбрами,
	-- лава в щелях, корка и лужа сверху, крошка у подошвы
	local cols = { { 0, 0, 28, 6 }, { 5.5, 1, 22, 5 }, { -5, 2, 19, 5 }, { 2, -5.5, 16, 4.6 }, { -3, -4.5, 13, 4.4 }, { 6, -4, 10, 4 }, { -6.5, -1.5, 9, 3.8 }, { 1, 6, 8, 3.4 }, { -8, 3.5, 6, 3 }, { 8.5, 3, 5, 2.8 }, { -1, 9, 4, 2.6 }, { 9, -1, 3.4, 2.4 } }
	for i = 1, many(#cols, 5) do
		local cn = cols[i]
		local cf = CFrame.new(cn[1], G - 0.5, cn[2]) * CFrame.Angles(0, i * 0.5, 0)
		for k = 0, 2 do
			part(m, BLOCK, V3(cn[4], cn[3], cn[4] * 0.58), cf * CFrame.new(0, cn[3] / 2, 0) * CFrame.Angles(0, k * math.pi / 3, 0), (k == 1) and ROCK_D or ROCK)
		end
		part(m, CYL, V3(1.0, cn[4] * 0.95, cn[4] * 0.95), cf * CFrame.new(0, cn[3] + 0.3, 0) * UP, ROCK_L)
		part(m, CYL, V3(0.4, cn[4] * 0.6, cn[4] * 0.6), cf * CFrame.new(0, cn[3] + 0.6, 0) * UP, ROCK)
		for k = 0, 5 do
			part(m, BALL, V3(0.8, cn[3] * 0.9, 0.8), cf * CFrame.Angles(0, k * math.pi / 3 + 0.52, 0) * CFrame.new(0, cn[3] / 2, -cn[4] * 0.52), (k % 2 == 0) and ROCK_L or ROCK_D)
		end
		-- полосы слоёв по столбу
		for k = 1, many(math.floor(cn[3] / 6), 1) do
			part(m, CYL, V3(0.5, cn[4] * 1.06, cn[4] * 1.06), cf * CFrame.new(0, k * 6 - 2, 0) * UP, (k % 2 == 0) and ROCK_L or ROCK_D)
		end
		-- лава в щели между столбами
		if i > 1 then
			lava(m, BALL, V3(1.0, cn[3] * 0.6, 1.0), CFrame.new(cn[1] * 0.5, G + cn[3] * 0.3, cn[2] * 0.5), LAVA)
			lava(m, BALL, V3(1.6, 0.6, 1.6), CFrame.new(cn[1] * 0.5, G + cn[3] * 0.6, cn[2] * 0.5), LAVA_L)
		end
		-- крошка у подошвы
		part(m, BLOCK, V3(1.6, 1.0, 1.2), cf * CFrame.new(cn[4] * 0.7, 0.6, cn[4] * 0.4) * CFrame.Angles(0, i, rad(15)), ROCK_D)
	end
	-- корка и трещины сверху главного столба, лужа лавы на макушке с пузырями
	lava(m, BALL, V3(4, 1.2, 4), CFrame.new(0, G + 28.4, 0), LAVA)
	bubbles(m, V3(0, G + 28.6, 0), 3, 1.2, 5)
	lava(m, BALL, V3(1.0, 6, 1.0), CFrame.new(3.1, G + 25, 0.5) * CFrame.Angles(0, 0, rad(8)), LAVA_L)
	lava(m, BALL, V3(1.0, 5, 1.0), CFrame.new(-2.6, G + 22, 1.4) * CFrame.Angles(0, 0, rad(-6)), LAVA)
	lava(m, BALL, V3(0.8, 4, 0.8), CFrame.new(0.4, G + 19, -3.1) * CFrame.Angles(rad(6), 0, 0), LAVA)
	floor(m, G, 2.2)
	smoke(m, V3(0, G + 30, 0), 3, 0.7)
end

function Volcano.plants.CinderFlower(m)
	local G = T.mound(m, 9.5, ASH, ASH_D)
	-- цветы-шлак: тёмные лепестки-чешуи в три ряда вокруг раскалённой
	-- сердцевины, на чёрных стеблях с узлами; три головки, центральная лицом
	-- к зрителю, бутон, листья с тлеющей жилкой
	local ST = C(50, 44, 48)
	local heads = { { V3(0, G + 18, 1), rad(90), rad(48), 1.3 }, { V3(7, G + 12, -3), rad(-30), rad(50), 0.9 }, { V3(-7, G + 13, -2), rad(210), rad(50), 0.85 } }
	for i, h in ipairs(heads) do
		local base = V3(h[1].X * 0.3, G + 1, h[1].Z * 0.3)
		T.cyl(m, base, h[1], 1.6 * h[4], ST, 0.5)
		for k = 1, 3 do
			part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(base:Lerp(h[1], k / 4)), ROCK_D)
			local lf = CFrame.new(base:Lerp(h[1], k / 4)) * CFrame.Angles(0, k * 2.1 + i, rad(-35))
			part(m, BALL, V3(1.8, 0.5, 4.4), lf * CFrame.new(0, 0, -2.2), ROCK_D)
			lava(m, BALL, V3(0.4, 0.4, 3.4), lf * CFrame.new(0, 0.25, -2.2), LAVA_D)
		end
		local face = T.face(h[1], h[2], h[3])
		for row = 0, 2 do
			local np = many(8, 5)
			for p = 1, np do
				local pa = (p / np) * math.pi * 2 + row * 0.4
				local pf = face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, -row * 0.6, -(4.2 - row * 1.2) * h[4]) * CFrame.Angles(rad(-12 - row * 14), 0, 0)
				part(m, BALL, V3((3.2 - row * 0.4) * h[4], 1.4, (6 - row * 1.5) * h[4]), pf, (p % 2 == 0) and ROCK_D or ROCK)
				lava(m, BALL, V3(0.7 * h[4], 0.8, (4 - row) * h[4]), pf * CFrame.new(0, 0.5, 0.4), LAVA)
				if row == 0 then
					part(m, BALL, V3(1.0 * h[4], 0.6, 1.4 * h[4]), pf * CFrame.new(0, 0.4, -2.2 * h[4]), ROCK_L)
				end
			end
		end
		lava(m, BALL, V3(5 * h[4], 3 * h[4], 5 * h[4]), face * CFrame.new(0, 0.6 * h[4], 0), LAVA)
		lava(m, BALL, V3(2.6 * h[4], 2 * h[4], 2.6 * h[4]), face * CFrame.new(0, 2 * h[4], 0), LAVA_L)
		for k = 1, many(6, 3) do
			local a = k * 1.05
			part(m, BALL, V3(0.7 * h[4], 0.7 * h[4], 0.7 * h[4]), face * CFrame.new(math.cos(a) * 2.2 * h[4], 1.6 * h[4], math.sin(a) * 2.2 * h[4]), ROCK_D)
		end
		if i == 1 then
			smoke(m, face.Position + V3(0, 3, 0), 3, 0.6)
		end
	end
	-- бутон
	local bud = V3(-3, G + 9, 6)
	T.cyl(m, V3(-1, G + 1, 2), bud, 1.2, ST, 0.4)
	lava(m, BALL, V3(2.6, 3.2, 2.6), CFrame.new(bud), LAVA)
	for k = 1, 5 do
		part(m, BALL, V3(1.8, 3.4, 1.0), CFrame.new(bud) * CFrame.Angles(0, k * 1.26, 0) * CFrame.new(0, 0.2, -1.3) * CFrame.Angles(rad(-15), 0, 0), (k % 2 == 0) and ROCK_D or ROCK)
	end
	T.rosette(m, V3(0, G + 0.6, 0), 8, 9, 3.2, ROCK_D, ROCK, rad(-20), 0.3, true)
	for k = 1, many(8, 4) do
		local a = k / 8 * math.pi * 2 + 0.3
		lava(m, BALL, V3(0.4, 0.5, 6), CFrame.new(math.cos(a) * 4.4, G + 1.7, math.sin(a) * 4.4) * CFrame.Angles(0, -a + rad(90), rad(-20)), LAVA_D)
	end
	floor(m, G, 0.4)
end

function Volcano.plants.SulfurBloom(m)
	local G = T.mound(m, 9.5, ASH, ASH_D)
	local SU, SU_L, SU_D = C(240, 210, 60), C(255, 240, 130), C(200, 160, 40)
	-- фумарола: террасы округлых натёков ярусами с кромками, лужицы серы
	-- с пузырями, из жерла розетка игл с бликами, пар
	for i, o in ipairs({ { 0, 0, 16, 4 }, { 4, 3, 11, 3 }, { -5, -2, 10, 3 }, { 2, -6, 8, 2.4 }, { -1, 5, 7, 2 }, { 6, -3, 6, 1.8 }, { -6, 3, 5, 1.6 }, { 0, 0, 12, 6 }, { 7, 1, 4.4, 1.4 }, { -3, 6.5, 4, 1.2 } }) do
		local cf = CFrame.new(o[1], G + o[4] * 0.5, o[2])
		part(m, BALL, V3(o[3], o[4], o[3] * 0.9), cf, (i % 2 == 0) and SU or SU_D)
		part(m, BALL, V3(o[3] * 0.6, o[4] * 0.7, o[3] * 0.55), cf * CFrame.new(o[3] * 0.1, o[4] * 0.4, -o[3] * 0.1), SU_L)
		-- кромка натёка бусинами
		for k = 1, many(6, 3) do
			local a = k * 1.05 + i
			part(m, BALL, V3(1.2, 0.8, 1.2), cf * CFrame.new(math.cos(a) * o[3] * 0.47, -o[4] * 0.2, math.sin(a) * o[3] * 0.42), (k % 2 == 0) and SU_L or SU)
		end
	end
	part(m, CYL, V3(3, 7, 7), CFrame.new(0, G + 5, 0) * UP, SU_D)
	part(m, CYL, V3(1.0, 4.4, 4.4), CFrame.new(0, G + 6.2, 0) * UP, C(60, 50, 40))
	local n = many(26, 10)
	for i = 1, n do
		local a = i / n * math.pi * 2
		local e = 0.2 + (i % 4) * 0.26
		local dir = T.dir(a, e)
		local len = 9 + (i % 3) * 3
		local nf = CFrame.new(V3(0, G + 6, 0) + dir * 2) * CFrame.lookAt(V3(), dir) * CFrame.Angles(rad(-90), 0, 0)
		part(m, BLOCK, V3(1.6, len, 1.6), nf * CFrame.new(0, len / 2, 0) * CFrame.Angles(0, rad(45), 0), (i % 2 == 0) and SU_L or SU)
		part(m, BALL, V3(1.6, 1.6, 1.6), nf * CFrame.new(0, len, 0), SU_L)
		local hl = part(m, BALL, V3(0.4, len * 0.6, 0.4), nf * CFrame.new(0.7, len * 0.5, 0.7), T.WHITE)
		hl.Transparency = 0.35
	end
	-- лужицы серы с пузырями
	for _, o in ipairs({ { 6, 4, 4 }, { -6, -4, 3.4 }, { -2, 7.4, 2.8 } }) do
		local p = part(m, BALL, V3(o[3] * 1.6, 0.6, o[3] * 1.4), CFrame.new(o[1], G + 0.6, o[2]), C(255, 230, 100))
		p.Transparency = 0.1
		for k = 1, many(3, 2) do
			local a = k * 2.1
			part(m, BALL, V3(0.9, 0.6, 0.9), CFrame.new(o[1] + math.cos(a) * o[3] * 0.4, G + 0.9, o[2] + math.sin(a) * o[3] * 0.4), SU_L)
		end
	end
	for i = 1, many(8, 4) do
		local a = i * 0.8
		part(m, BALL, V3(2.4, 1.4, 2.0), CFrame.new(math.cos(a) * (6 + (i % 3)), G + 1.6, math.sin(a) * (6 + (i % 3))) * CFrame.Angles(0, a, 0), (i % 2 == 0) and SU_L or SU_D)
	end
	smoke(m, V3(0, G + 8, 0), 6, 1.0)
	smoke(m, V3(6, G + 2, 4), 3, 0.5)
	floor(m, G, 1.5, { embers = 3 })
end

function Volcano.plants.MagmaVine(m)
	local G = T.mound(m, 10, ASH, ASH_D)
	-- скала с лавопадом в озеро, по скале лоза с лавовыми плодами и каплями
	local rock = CFrame.new(-3, G + 8, -2)
	part(m, BALL, V3(16, 18, 13), rock, ROCK)
	part(m, BALL, V3(10, 12, 9), rock * CFrame.new(5, 6, 3), ROCK_D)
	part(m, BALL, V3(7, 6, 6), rock * CFrame.new(-6, -4, 4), ROCK_L)
	T.speckle(m, rock, 16, 18, 13, 12, 2.0, { ROCK_L, ROCK_D }, 5, { -0.2, 0.8 })
	cracks(m, rock, 16, 18, 13, 4, 6)
	local lip = rock.Position + V3(3, 10, 5)
	lava(m, BALL, V3(5, 1.6, 4), CFrame.new(lip), LAVA)
	part(m, BALL, V3(6, 1.2, 2), CFrame.new(lip + V3(0, -0.3, 2.2)), ROCK_D)
	T.rope(m, { lip, lip + V3(1, -6, 3), lip + V3(1.5, -13, 4.5), V3(4, G + 1.5, 6) }, 2.2, 1.6, LAVA, LAVA_L, NEON)
	for k = 1, many(4, 2) do
		local sp = part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(lip + V3(1 + k * 0.6, -3 - k * 2.6, 3.4 + k * 0.4)), LAVA_L, NEON)
		sp.Transparency = 0.2
	end
	lava(m, BALL, V3(12, 1.6, 10), CFrame.new(5, G + 1.2, 6), LAVA)
	lava(m, BALL, V3(6, 1.0, 5), CFrame.new(7, G + 1.6, 8), LAVA_L)
	bubbles(m, V3(5, G + 1.8, 6), 6, 4, 8)
	for i = 1, many(8, 4) do
		local a = i * 0.785
		part(m, BALL, V3(2.6, 1.4, 2.2), CFrame.new(5 + math.cos(a) * 6, G + 1.2, 6 + math.sin(a) * 5) * CFrame.Angles(0, a, 0), ROCK_D)
	end
	-- лоза по скале: тёмная с оранжевыми швами, плоды-шары в корке, капли
	local VN, VN_L = C(60, 50, 54), C(90, 76, 80)
	local prev = V3(-9, G + 1, 5.5)
	local pts = { prev, V3(-9.5, G + 7, 5.2), V3(-5, G + 13, 5.4), V3(1, G + 17.5, 4.6), V3(6, G + 14, 5.2), V3(8.5, G + 8, 5.0) }
	for i = 1, #pts - 1 do
		T.cyl(m, pts[i], pts[i + 1], 1.8, (i % 2 == 0) and VN or VN_L, 0.6)
		part(m, BALL, V3(2.2, 2.2, 2.2), CFrame.new(pts[i + 1]), VN)
		lava(m, BALL, V3(0.5, 0.5, (pts[i + 1] - pts[i]).Magnitude * 0.7), CFrame.lookAt(pts[i]:Lerp(pts[i + 1], 0.5) + V3(0, 0.9, 0), pts[i + 1]), LAVA)
		-- лист-чешуя с жилкой, усик, плод
		for k = 1, 2 do
			local lf = CFrame.new(pts[i + 1] + V3(0, 0.6, 2 - (k - 1) * 4)) * CFrame.Angles(0, i + k, rad(-25))
			part(m, BALL, V3(3.6, 0.7, 5), lf, ROCK_D)
			lava(m, BALL, V3(0.5, 0.6, 4), lf * CFrame.new(0, 0.3, 0), LAVA)
			for j = 1, 2 do
				lava(m, BALL, V3(0.3, 0.5, 1.6), lf * CFrame.new(j * 0.8 - 1.2, 0.3, -0.6 + j * 0.8) * CFrame.Angles(0, rad(40), 0), LAVA_D)
			end
		end
		T.curl(m, CFrame.new(pts[i + 1] + V3(-1.6, 1, 0)) * CFrame.Angles(0, i, 0), 1.3, 1.5, 0.5, VN_L, 8)
		local fat = pts[i + 1] + V3(2.6, -2.4, 1.6)
		T.cyl(m, pts[i + 1], fat, 0.6, VN, 0.2)
		lava(m, BALL, V3(3.6, 3.6, 3.6), CFrame.new(fat), LAVA)
		for k = 1, 4 do
			part(m, BALL, V3(2.0, 1.8, 0.9), CFrame.new(fat) * CFrame.Angles(0, k * 1.57 + i, rad(20)) * CFrame.new(0, 0, -1.7), ROCK_D)
		end
		lava(m, BALL, V3(0.8, 2.2, 0.8), CFrame.new(fat + V3(0, -2.6, 0)), LAVA_L)
		lava(m, BALL, V3(1.2, 0.8, 1.2), CFrame.new(fat + V3(0, -4, 0)), LAVA)
	end
	-- вторая плеть по другой стороне скалы
	local pts2 = { V3(9, G + 1, 1), V3(9.5, G + 6, 2.6), V3(6, G + 11, 4.2), V3(1, G + 13, 5.2) }
	for i = 1, #pts2 - 1 do
		T.cyl(m, pts2[i], pts2[i + 1], 1.4, (i % 2 == 0) and VN or VN_L, 0.6)
		part(m, BALL, V3(1.8, 1.8, 1.8), CFrame.new(pts2[i + 1]), VN)
		lava(m, BALL, V3(2.6, 2.6, 2.6), CFrame.new(pts2[i + 1] + V3(0, -2, 1.4)), LAVA)
		part(m, BALL, V3(1.4, 1.2, 0.7), CFrame.new(pts2[i + 1] + V3(0.4, -1.6, 2.4)), ROCK_D)
		part(m, BALL, V3(3, 0.7, 4), CFrame.new(pts2[i + 1] + V3(1.6, 0.5, 0)) * CFrame.Angles(0, i * 1.3, rad(-20)), ROCK_D)
		lava(m, BALL, V3(0.4, 0.5, 3), CFrame.new(pts2[i + 1] + V3(1.6, 0.8, 0)) * CFrame.Angles(0, i * 1.3, rad(-20)), LAVA_D)
	end
	-- цветы-фонарики на лозе: тёмная чашечка с лавовой сердцевиной
	for i = 1, many(6, 3) do
		local a = i * 1.05 + 0.4
		local at = pts[math.min(#pts, 1 + (i % (#pts - 1)))] + V3(math.cos(a) * 2.6, -1.6 - (i % 3) * 1.2, 1.6)
		local ff = T.faceAlong(at, V3(math.cos(a) * 0.35, -0.75, 0.55).Unit)
		for k = 1, many(5, 3) do
			local pa = k / 5 * math.pi * 2
			part(m, BALL, V3(1.4, 0.5, 2.6), ff * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -1.5) * CFrame.Angles(rad(-18), 0, 0), (k % 2 == 0) and VN or ROCK_D)
		end
		lava(m, BALL, V3(1.8, 1.8, 1.8), ff * CFrame.new(0, 0.5, 0), (i % 2 == 0) and LAVA_L or LAVA)
		for k = 1, 3 do
			lava(m, BALL, V3(0.3, 1.4, 0.3), ff * CFrame.new((k - 2) * 0.7, 1.4, 0), LAVA_L)
		end
	end
	-- обсидиановые шипы и корка по скале, уступы с лужицами
	for i = 1, many(9, 4) do
		local a = i * 0.7 + 0.3
		local at = rock * CFrame.new(math.cos(a) * 7.5, -6 + (i % 4) * 4.5, math.sin(a) * 6.2)
		part(m, BLOCK, V3(1.4, 3.4 + (i % 3), 1.0), at * CFrame.Angles(0, -a, rad(18)), (i % 2 == 0) and OB or OB_L)
		if i % 3 == 0 then
			lava(m, BALL, V3(3.0, 0.5, 2.4), at * CFrame.new(0, -1.8, 1.2), LAVA)
		end
	end
	-- второй, малый лавопад со стороны и лужица под ним
	local lip2 = rock.Position + V3(-7.5, 4, 4.2)
	lava(m, BALL, V3(3.2, 1.0, 2.6), CFrame.new(lip2), LAVA_L)
	T.rope(m, { lip2, lip2 + V3(-1, -5, 1.4), V3(-9, G + 1.4, 7) }, 1.4, 1.0, LAVA, LAVA_L, NEON)
	lava(m, BALL, V3(6, 1.2, 5), CFrame.new(-8.5, G + 1.2, 7), LAVA)
	bubbles(m, V3(-8.5, G + 1.6, 7), 4, 2.4, 11)
	-- кипящие пузыри и пепел над озером, тлеющие ростки по берегу
	for i = 1, many(5, 2) do
		local a = i * 1.26
		charred(m, V3(5 + math.cos(a) * 9, G, 6 + math.sin(a) * 8), 0.8, 20 + i)
	end
	smoke(m, V3(-8.5, G + 2, 7), 3, 0.6)
	floor(m, G, 0.6, { embers = 10, sparks = 12 })
	smoke(m, V3(5, G + 3, 6), 4, 0.8)
end

function Volcano.plants.PhoenixTree(m)
	local G = T.mound(m, 10, ASH, ASH_D)
	local TR, TR_D = C(120, 60, 40), C(80, 40, 30)
	local FL, FL_L, FL_D = C(255, 140, 40), C(255, 220, 90), C(230, 70, 30)
	local GD, GD_L = C(255, 200, 70), C(255, 236, 150)
	-- ДЕРЕВО-ФЕНИКС: обугленный ствол с золотыми обручами, в развилке
	-- гнездо с углями, а крона — сама птица: тело, грудь, голова с клювом,
	-- гребнем из язычков огня и золотым глазом, два распахнутых крыла
	-- из трёх рядов перьев (тёмные маховые → светлые кроющие, золотые
	-- кончики) и хвост из пяти длинных перьев с золотыми «глазками»;
	-- по телу языки пламени, у подножия опавшие перья и угли
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(2), 0, rad(-3))
	local top = T.trunk(m, base, 22, 6.2, TR, TR_D, 4)
	for i = 1, 3 do
		part(m, CYL, V3(1.2, 7.2, 7.2), base * CFrame.new(0, 4 + i * 5, 0) * UP, GD)
		part(m, CYL, V3(0.5, 7.6, 7.6), base * CFrame.new(0, 4.4 + i * 5, 0) * UP, GD_L)
		for k = 1, many(4, 2) do
			local a = k * 1.57 + i
			part(m, BALL, V3(1.0, 1.0, 1.0), base * CFrame.new(math.cos(a) * 3.8, 4 + i * 5, math.sin(a) * 3.8), (k % 2 == 0) and LAVA or GD_L)
		end
	end
	for i, s in ipairs({ { 1, 0.3 }, { -0.9, 0.5 }, { 0.2, -1 }, { -0.4, -0.8 } }) do
		local to = top + V3(s[1] * 7, 4, s[2] * 7)
		T.limb(m, top - V3(0, 2, 0), to, 2.4, TR_D)
		for k = 1, many(2, 1) do
			local at = (top - V3(0, 2, 0)):Lerp(to, (k + 1) / 4)
			local pf = CFrame.new(at) * CFrame.Angles(0, i + k, rad(-50))
			part(m, BALL, V3(1.2, 0.4, 4.4), pf * CFrame.new(0, 0, -2.2), (k % 2 == 0) and FL or GD)
			part(m, BALL, V3(0.3, 0.5, 3.8), pf * CFrame.new(0, 0.2, -2.2), GD_L)
		end
	end
	-- гнездо с углями
	for k = 1, many(12, 6) do
		local a = k * 0.52
		part(m, BALL, V3(1.6, 1.0, 5.4), CFrame.new(top + V3(math.cos(a) * 4.4, -0.4 + (k % 2) * 0.7, math.sin(a) * 4.4)) * CFrame.Angles(0, -a + rad(90), rad((k % 2) * 16 - 8)), (k % 2 == 0) and TR or TR_D)
	end
	lava(m, BALL, V3(4.4, 1.6, 4.4), CFrame.new(top + V3(0, 0.2, 0)), LAVA)
	lava(m, BALL, V3(2.2, 1.2, 2.0), CFrame.new(top + V3(1.4, 0.8, -0.8)), LAVA_L)
	-- ПТИЦА: тело сидит в гнезде, лицом к зрителю (+Z)
	local bc = CFrame.new(top + V3(0, 9, 0))
	local body = part(m, BALL, V3(11, 13, 10), bc, FL)
	part(m, BALL, V3(8, 9, 5.4), bc * CFrame.new(0, -1, 4.2), FL_L)
	part(m, BALL, V3(9.4, 7, 7), bc * CFrame.new(0, -5, -0.6), FL_D)
	-- перья груди
	for k = 1, many(9, 5) do
		local a = (k / 9 - 0.5) * 2.2
		part(m, BALL, V3(2.4, 3.4, 1.0), bc * CFrame.new(math.sin(a) * 3.4, -2 + math.cos(a) * 1.2 - (k % 2) * 1.4, 5.0) * CFrame.Angles(0, 0, rad(-a * 20)), (k % 2 == 0) and FL_L or C(255, 236, 170))
	end
	-- шея и голова
	local hd = bc * CFrame.new(0, 9.6, 1.6) * CFrame.Angles(rad(-8), 0, 0)
	T.cyl(m, (bc * CFrame.new(0, 4, 1)).Position, hd.Position, 4.6, FL, 0.8)
	part(m, BALL, V3(6.6, 6.2, 6.4), hd, FL_L)
	part(m, BALL, V3(4.6, 3.4, 3.4), hd * CFrame.new(0, -1.2, 2.6), C(255, 236, 170))
	-- клюв: два клина остриём к зрителю
	for s = -1, 1, 2 do
		Common.wedge(m, V3(1.9, 2.4, 4.2), hd * CFrame.new(0, -0.5, 4.4) * CFrame.Angles(0, (s > 0) and rad(90) or rad(-90), 0), GD)
	end
	part(m, BALL, V3(1.6, 1.0, 1.2), hd * CFrame.new(0, 0.9, 3.2), GD_L)
	-- глаза
	for s = -1, 1, 2 do
		part(m, BALL, V3(2.0, 2.0, 1.2), hd * CFrame.new(s * 2.2, 0.9, 2.6), T.WHITE)
		part(m, BALL, V3(1.1, 1.1, 0.9), hd * CFrame.new(s * 2.4, 0.9, 3.2), C(60, 30, 20))
		part(m, BALL, V3(0.45, 0.45, 0.5), hd * CFrame.new(s * 2.7, 1.3, 3.5), T.WHITE)
		lava(m, BALL, V3(2.6, 0.7, 1.0), hd * CFrame.new(s * 2.2, 2.3, 2.4) * CFrame.Angles(0, 0, rad(s * -18)), GD)
	end
	-- гребень из язычков огня
	for k = 1, many(5, 3) do
		local h = 6.5 - math.abs(k - 3) * 1.4
		local f = lava(m, BALL, V3(1.8, h, 1.4), hd * CFrame.new((k - 3) * 1.5, 3.4 + h * 0.4, -0.4 - math.abs(k - 3) * 0.5) * CFrame.Angles(rad(-12), 0, rad((k - 3) * 9)), (k % 2 == 0) and FL_L or FL)
		f.Transparency = 0.08
	end
	-- КРЫЛЬЯ: три ряда перьев веером
	local function wing(sgn)
		local wf = bc * CFrame.new(sgn * 5, 3.4, -0.6) * CFrame.Angles(0, rad(sgn * -22), 0)
		for row = 1, 3 do
			local n = many(8 - row, math.max(3, 6 - row))
			for k = 1, n do
				local t = (k - 0.5) / n
				local ang = rad(-32 + t * 104)
				local len = (16 - row * 3.4) * (0.62 + 0.55 * math.sin(t * math.pi))
				local col = (row == 1) and FL_D or ((row == 2) and FL or FL_L)
				local ff = wf * CFrame.Angles(0, 0, sgn * ang) * CFrame.new(sgn * (3.4 + len / 2), 0, -row * 0.55 + 1.2)
				part(m, BALL, V3(len, 2.8 - row * 0.35, 1.0), ff, col)
				part(m, BALL, V3(len * 0.62, 0.9, 1.2), ff * CFrame.new(sgn * -len * 0.1, 0.4, 0.25), (row == 3) and C(255, 236, 170) or FL_L)
				local tip = part(m, BALL, V3(1.7, 1.5, 1.2), ff * CFrame.new(sgn * len * 0.5, 0, 0.1), GD)
				if row == 3 then
					tip.Color = T.C(255, 236, 150)
				end
				if k % 2 == 0 and row == 1 then
					local fl = lava(m, BALL, V3(1.2, 3.4, 1.0), ff * CFrame.new(sgn * len * 0.42, 1.6, 0), FL_L)
					fl.Transparency = 0.15
				end
			end
		end
		-- плечо
		part(m, BALL, V3(6, 5.4, 5), wf * CFrame.new(sgn * 1.4, 0.6, 0.6), FL)
		part(m, BALL, V3(4, 3.4, 3.6), wf * CFrame.new(sgn * 2.2, 2.2, 1.4), FL_L)
	end
	wing(1)
	wing(-1)
	-- ХВОСТ: пять длинных перьев вниз-назад с золотыми глазками
	for k = 1, many(5, 5) do
		local sp = (k - 3) / 2
		local tf = bc * CFrame.new(sp * 5.4, -6.0, -1.4) * CFrame.Angles(rad(34 + math.abs(sp) * 10), rad(sp * 34), rad(sp * -32))
		local len = 22 - math.abs(sp) * 4.5
		part(m, BALL, V3(2.6, len, 1.0), tf * CFrame.new(0, -len / 2, 0), (k % 2 == 0) and FL or FL_D)
		part(m, BALL, V3(1.0, len * 0.7, 1.2), tf * CFrame.new(0, -len / 2, 0.3), FL_L)
		for j = 1, many(3, 2) do
			local y = -len * (0.28 + j * 0.2)
			part(m, BALL, V3(3.4, 2.0, 1.1), tf * CFrame.new(0, y, 0.1) * CFrame.Angles(0, 0, rad((j % 2 == 0) and 12 or -12)), (j % 2 == 0) and FL_L or FL)
		end
		part(m, BALL, V3(3.4, 3.4, 1.2), tf * CFrame.new(0, -len - 1, 0.2), GD)
		part(m, BALL, V3(1.8, 1.8, 1.4), tf * CFrame.new(0, -len - 1, 0.5), GD_L)
		local em = lava(m, BALL, V3(1.0, 2.2, 1.0), tf * CFrame.new(0, -len - 3.4, 0.2), FL_L)
		em.Transparency = 0.2
	end
	-- языки пламени по спине и лампа
	for i = 1, many(10, 5) do
		local a = i * 0.63
		local f = lava(m, BALL, V3(1.8, 4.4 + (i % 3), 1.4), bc * CFrame.new(math.cos(a) * 4.4, 4 + (i % 3) * 1.6, math.sin(a) * 4.4 - 1) * CFrame.Angles(0, -a, rad((i % 2) * 16 - 8)), (i % 2 == 0) and FL_L or FL)
		f.Transparency = 0.15
	end
	T.glow(body, C(255, 160, 60), 24, 0.9)
	-- опавшие перья и искры у подножия
	for i = 1, many(10, 5) do
		local a = i * 0.63 + 0.4
		local pf = CFrame.new(math.cos(a) * (6 + (i % 2) * 2), G + 0.8, math.sin(a) * (6 + (i % 2) * 2)) * CFrame.Angles(0, -a, rad(20))
		part(m, BALL, V3(1.6, 0.5, 5), pf, (i % 2 == 0) and FL or GD)
		part(m, BALL, V3(0.4, 0.6, 4.4), pf * CFrame.new(0, 0.2, 0), FL_L)
		for k = 1, 3 do
			part(m, BALL, V3(0.7, 0.35, 1.4), pf * CFrame.new((k % 2 == 0) and 0.7 or -0.7, 0.15, -1.6 + k * 0.9) * CFrame.Angles(0, (k % 2 == 0) and rad(-30) or rad(30), 0), (i % 2 == 0) and FL_L or GD_L)
		end
	end
	floor(m, G, 1.8, { sparks = 12 })
end

function Volcano.plants.HeartOfFire(m)
	local G = T.mound(m, 10, ASH, ASH_D)
	local GD, GD_L = C(255, 200, 70), C(255, 236, 150)
	-- СЕРДЦЕ ОГНЯ: озеро лавы с пузырями и коркой в кольце каменных шпилей,
	-- золотая колыбель с когтями и рунами, над ней — СЕРДЦЕ: квадрат
	-- на угол плюс две доли (тот же силуэт, что у алмазного), тело из
	-- раскалённого камня, поверх плиты обсидиановой корки, между ними
	-- светятся швы; из ложбины бьёт пламя, вокруг орбита осколков
	lava(m, CYL, V3(1.4, 22, 22), CFrame.new(0, G + 0.8, 0) * UP, LAVA)
	bubbles(m, V3(0, G + 1.4, 0), 10, 9, 9)
	for k = 1, many(10, 5) do
		local a = k * 0.63
		local rr = 4 + (k % 3) * 2.4
		part(m, BALL, V3(3.4, 0.7, 2.6), CFrame.new(math.cos(a) * rr, G + 1.5, math.sin(a) * rr) * CFrame.Angles(0, a, 0), ROCK_D)
	end
	for i = 1, many(8, 5) do
		local a = i / 8 * math.pi * 2 + 0.3
		local cf = CFrame.new(math.cos(a) * 11, G + 1, math.sin(a) * 11) * CFrame.Angles(0, -a, rad(-12))
		local h = 9 + (i % 3) * 4
		for k = 0, 2 do
			part(m, BLOCK, V3(3.4, h, 2.0), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, k * math.pi / 3, 0), (k == 1) and ROCK_D or ROCK)
		end
		part(m, BALL, V3(2, 2.4, 2), cf * CFrame.new(0, h + 0.6, 0), ROCK_L)
		lava(m, BALL, V3(0.6, h * 0.6, 0.6), cf * CFrame.new(1.5, h * 0.4, 0), LAVA)
		lava(m, BALL, V3(0.5, h * 0.4, 0.5), cf * CFrame.new(-1.4, h * 0.5, 0.6) * CFrame.Angles(0, 0, rad(8)), LAVA_L)
		part(m, CYL, V3(0.5, 3.6, 3.6), cf * CFrame.new(0, h * 0.5, 0) * UP, ROCK_L)
		lava(m, BALL, V3(1.2, 0.6, 1.2), cf * CFrame.new(0, h + 1.6, 0), LAVA_L)
	end
	-- колыбель
	T.hoop(m, CFrame.new(0, G + 4, 0), 7, 20, 1.8, GD)
	T.hoop(m, CFrame.new(0, G + 4.8, 0), 7, 10, 1.0, GD_L)
	for k = 1, many(8, 4) do
		local a = k * 0.785
		local rn = part(m, BLOCK, V3(0.5, 1.2, 0.5), CFrame.new(math.cos(a) * 7.4, G + 4, math.sin(a) * 7.4) * CFrame.Angles(0, -a, rad(45)), LAVA_L, NEON)
		rn.Transparency = 0.1
	end
	for i = 1, 4 do
		local a = i * 1.57 + 0.8
		local p0 = V3(math.cos(a) * 7, G + 4, math.sin(a) * 7)
		local p1 = V3(math.cos(a) * 8, G + 11, math.sin(a) * 8)
		local p2 = V3(math.cos(a) * 5.5, G + 15, math.sin(a) * 5.5)
		T.rope(m, { p0, p1, p2 }, 1.8, 1.0, GD, GD_L)
		part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(p2), GD_L)
		T.curl(m, CFrame.new(p1) * CFrame.Angles(0, -a, 0), 1.4, 1.2, 0.5, GD_L, 8)
		for k = 1, 3 do
			part(m, BALL, V3(1.1, 1.1, 1.1), CFrame.new(p0:Lerp(p1, k / 4)), LAVA_L, NEON)
		end
	end
	-- СЕРДЦЕ
	local hc = CFrame.new(0, G + 24, 0)
	local K = 1.7
	local side = 8.4 * K
	local dd = side / math.sqrt(2)
	local lr = 4.2 * K
	local lx, ly = dd / 2, dd / 2
	local DEP = 8
	local function heartBody(scale, col, dep, zoff, mat, alpha)
		local sq = part(m, BLOCK, V3(side * scale, side * scale, dep), hc * CFrame.new(0, 0, zoff) * CFrame.Angles(0, 0, rad(45)), col, mat)
		sq.Transparency = alpha or 0
		for s2 = -1, 1, 2 do
			for k = 0, 2 do
				local lb = part(m, BLOCK, V3(2 * lr * scale, lr * 1.16 * scale, dep), hc * CFrame.new(s2 * lx * scale, ly * scale, zoff) * CFrame.Angles(0, 0, k * math.pi / 3), col, mat)
				lb.Transparency = alpha or 0
			end
		end
	end
	heartBody(1, LAVA, DEP, 0, NEON, 0.05)       -- раскалённое тело
	heartBody(0.92, LAVA_L, DEP * 0.55, 0, NEON, 0.05)
	-- плиты обсидиановой корки по лицу и тылу: швы светятся между ними
	local r = Random.new(77)
	for face = -1, 1, 2 do
		for i = 1, many(8, 5) do
			local ang = r:NextNumber(0, math.pi * 2)
			local rr = r:NextNumber(0, 1) ^ 0.6 * (dd * 0.92)
			local px, py = math.cos(ang) * rr, math.sin(ang) * rr + ly * 0.5
			if py > ly + lr * 0.8 then
				py = ly + lr * 0.5
			end
			local d = 4.6 + r:NextNumber(0, 2.4)
			part(m, BALL, V3(d, d * 0.85, 1.6), hc * CFrame.new(px, py, face * DEP * 0.48) * CFrame.Angles(0, 0, r:NextNumber(0, 3)), (i % 3 == 0) and ROCK or ROCK_D)
			if i % 4 == 0 then
				part(m, BALL, V3(d * 0.4, d * 0.34, 0.8), hc * CFrame.new(px + 0.7, py + 0.5, face * DEP * 0.56), ROCK_L)
			end
		end
	end
	-- кромка корки по силуэту
	for s2 = -1, 1, 2 do
		for k = 1, many(6, 3) do
			local t = (k - 0.5) / 6
			local px = s2 * (lx + math.cos(t * math.pi * 0.9) * lr * 1.05)
			local py = ly + math.sin(t * math.pi * 0.9) * lr * 1.05
			part(m, BALL, V3(3.4, 2.6, DEP * 1.04), hc * CFrame.new(px, py, 0) * CFrame.Angles(0, 0, t * 2), ROCK_D)
			local px2 = s2 * dd * (0.75 - t * 0.6)
			local py2 = -dd * (0.1 + t * 0.78)
			part(m, BALL, V3(3.0, 2.4, DEP * 1.02), hc * CFrame.new(px2, py2, 0) * CFrame.Angles(0, 0, t), ROCK_D)
		end
	end
	-- светящиеся жилы по швам
	for s2 = -1, 1, 2 do
		local v = lava(m, BALL, V3(1.0, dd * 1.3, 1.2), hc * CFrame.new(s2 * dd * 0.4, -dd * 0.12, DEP * 0.52) * CFrame.Angles(0, 0, rad(s2 * 38)), LAVA_L)
		v.Transparency = 0.1
		local v2 = lava(m, BALL, V3(0.9, lr * 1.3, 1.2), hc * CFrame.new(s2 * lx, ly + lr * 0.7, DEP * 0.52) * CFrame.Angles(0, 0, rad(s2 * 70)), LAVA_L)
		v2.Transparency = 0.15
	end
	local notch = lava(m, BALL, V3(lr, lr * 0.8, DEP * 1.02), hc * CFrame.new(0, ly + lr * 0.8, 0), LAVA_L)
	notch.Transparency = 0.1
	local tipb = lava(m, BALL, V3(2.6, 2.6, DEP * 0.9), hc * CFrame.new(0, -dd - 0.4, 0), LAVA_L)
	tipb.Transparency = 0.1
	local core = part(m, BALL, V3(6, 6, DEP * 0.7), hc * CFrame.new(0, 0.6, 0), C(255, 250, 220), NEON)
	core.Transparency = 0.1
	T.glow(core, C(255, 150, 80), 30, 1.3)
	-- пламя из ложбины
	for i = 1, many(6, 3) do
		local h = 7 + (i % 3) * 3.5
		local f = lava(m, BALL, V3(2.6, h, 2.0), hc * CFrame.new((i - 3.5) * 1.9, ly + lr + h * 0.42, 0) * CFrame.Angles(0, i, rad((i % 2) * 18 - 9)), (i % 3 == 0) and LAVA_L or LAVA)
		f.Transparency = 0.15
	end
	lava(m, BALL, V3(1.6, 7, 1.4), hc * CFrame.new(0, ly + lr + 7, 0.4), C(255, 240, 170))
	-- орбита осколков и бусин
	for i = 1, many(12, 6) do
		local a = i * 0.52
		part(m, BLOCK, V3(1.2, 2.2, 1.0), hc * CFrame.new(math.cos(a) * 17, math.sin(a * 2) * 4, math.sin(a) * 17) * CFrame.Angles(a, i, 0), ROCK_D)
		local s = lava(m, BALL, V3(0.8, 0.8, 0.8), hc * CFrame.new(math.cos(a + 0.4) * 14, 4 + math.sin(a * 2) * 3, math.sin(a + 0.4) * 14), LAVA_L)
		s.Transparency = 0.2
		if i % 2 == 0 then
			part(m, BALL, V3(0.9, 0.9, 0.9), hc * CFrame.new(math.cos(a + 0.2) * 19, 3 + math.sin(a * 2) * 3, math.sin(a + 0.2) * 19), GD_L)
		end
	end
	embers(m, G, 6, 12, 13, 0.7)
	T.pebbles(m, G, 4, 12, 13, PEB, 1.3)
	T.motes(m, V3(0, G + 16, 0), 12, 12, LAVA_L, 13, 0.6)
	smoke(m, hc.Position + V3(0, 16, 0), 3, 0.9)
end

return Volcano
