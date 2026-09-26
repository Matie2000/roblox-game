--!nonstrict
-- Biome 7: crystal cave. Мультяшный набор (22 сентября 2026, второй проход:
-- владелец — «слишком мало деталей… больше внимания деталям»). Язык карты
-- через Toon, 500–800 деталей на растение при detail 1. Кристалл —
-- шестигранная призма из трёх повёрнутых блоков с острым клином-макушкой
-- (единственная угловатость, оставленная намеренно: сглаженный кристалл —
-- окатыш), по рёбрам светлые блики, у подошвы воротник крошки, ядро-жила
-- неоном. Камень — с трещинами, по трещинам жилы света, самоцветная крошка,
-- иней, мотыльки света, пещерный мох.
local T = require(script.Parent.Toon)
local Common = require(script.Parent.Common)
local part, many, C = T.part, T.many, T.C
local BALL, CYL, BLOCK = T.BALL, T.CYL, T.BLOCK
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON
local UP = CFrame.Angles(0, 0, rad(90))

local Crystal = { seeds = {}, plants = {} }
Crystal.name = "Crystal Cave"

Crystal.order = {
	{ slot = 1, seed = "QuartzSeed",   plant = "QuartzCluster" },
	{ slot = 2, seed = "AmethystSeed", plant = "AmethystSpire" },
	{ slot = 3, seed = "ObsidianSeed", plant = "ObsidianShard" },
	{ slot = 4, seed = "SkyshardSeed", plant = "SkyshardTree" },
	{ slot = 5, seed = "GeodeSeed",    plant = "GeodeBloom" },
	{ slot = 6, seed = "PrismSeed",    plant = "PrismFern" },
	{ slot = 7, seed = "OpalSeed",     plant = "OpalLotus" },
	{ slot = 8, seed = "DiamondSeed",  plant = "DiamondHeart" },
}

local STONE, STONE_D, STONE_L = C(150, 150, 176), C(118, 118, 146), C(186, 186, 208)
local QZ, QZ_L = C(220, 236, 255), C(255, 255, 255)
local AM, AM_L = C(170, 110, 240), C(210, 170, 255)
local OB, OB_L = C(40, 36, 52), C(90, 84, 110)
local SKY, SKY_L = C(90, 200, 255), C(170, 235, 255)
local PEB = { STONE, STONE_D, STONE_L }
local CMOSS, CMOSS_L = C(90, 190, 190), C(140, 230, 220)

-- ПРИЗМА: три блока по 60°, клин-макушка, блики по рёбрам, ядро неоном,
-- воротник крошки у подошвы (collar)
local function prism(m, cf, d, h, col, colGlow, alpha, opts)
	opts = opts or {}
	alpha = alpha or 0.15
	for k = 0, 2 do
		local p = part(m, BLOCK, V3(d, h, d * 0.58), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, k * math.pi / 3, 0), col)
		p.Transparency = alpha
	end
	local tipH = d * 0.9
	for k = 0, 2 do
		local w = Common.wedge(m, V3(d, tipH, d * 0.58), cf * CFrame.new(0, h + tipH / 2, 0) * CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.new(0, 0, -d * 0.29), col)
		w.Transparency = alpha
		local w2 = Common.wedge(m, V3(d, tipH, d * 0.58), cf * CFrame.new(0, h + tipH / 2, 0) * CFrame.Angles(0, k * math.pi / 3 + math.pi, 0) * CFrame.new(0, 0, -d * 0.29), col)
		w2.Transparency = alpha
	end
	if colGlow then
		local g = part(m, CYL, V3(h * 0.7, d * 0.28, d * 0.28), cf * CFrame.new(0, h * 0.5, 0) * UP, colGlow, NEON)
		g.Transparency = 0.1
	end
	if opts.edges ~= false and d >= 2.4 then
		-- блики по трём рёбрам и на макушке
		for k = 1, many(3, 2) do
			local a = k * math.pi * 2 / 3 + math.pi / 6
			local e = part(m, BALL, V3(d * 0.12, h * 0.55, d * 0.12), cf * CFrame.new(math.cos(a) * d * 0.5, h * 0.55, math.sin(a) * d * 0.5), T.WHITE)
			e.Transparency = 0.25
		end
		local t = part(m, BALL, V3(d * 0.3, d * 0.3, d * 0.3), cf * CFrame.new(0, h + tipH * 0.9, 0), T.WHITE)
		t.Transparency = 0.2
	end
	if opts.collar and d >= 2.4 then
		for k = 1, many(5, 3) do
			local a = k * 1.26 + d
			local s = d * (0.25 + (k % 2) * 0.12)
			local c = part(m, BLOCK, V3(s, s * 2.2, s * 0.6), cf * CFrame.new(math.cos(a) * d * 0.62, s * 0.8, math.sin(a) * d * 0.62) * CFrame.Angles(0, -a, rad(25)), col)
			c.Transparency = alpha
		end
	end
end

-- друза: несколько призм из одной точки веером
local function druse(m, cf, n, d, h, col, colGlow, spread, seed)
	local rng = Random.new(seed or 1)
	for i = 1, many(n, math.max(3, math.floor(n * 0.6))) do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local tilt = (i == 1) and 0 or rng:NextNumber(spread * 0.5, spread)
		local s = (i == 1) and 1 or rng:NextNumber(0.45, 0.8)
		prism(m, cf * CFrame.Angles(0, -a, 0) * CFrame.new((i == 1) and 0 or d * 0.5, 0, 0) * CFrame.Angles(0, 0, -tilt), d * s, h * s, col, (i % 2 == 1) and colGlow or nil, nil, { collar = (i == 1) })
	end
end

-- парящие осколки вокруг точки
local function shards(m, at, n, r, col, seed)
	local rng = Random.new(seed or 2)
	for _ = 1, many(n, math.floor(n * 0.5)) do
		local d = 0.8 + rng:NextNumber(0, 1.2)
		local p = part(m, BLOCK, V3(d, d * 1.8, d * 0.6), CFrame.new(at + V3(rng:NextNumber(-r, r), rng:NextNumber(-r * 0.4, r), rng:NextNumber(-r, r))) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), rng:NextNumber(0, 3)), col)
		p.Transparency = 0.2
	end
end

local function pebble(m, cf, sx, sy, sz, col, colD)
	part(m, BALL, V3(sx, sy, sz), cf, col)
	part(m, BALL, V3(sx * 0.7, sy * 0.5, sz * 0.7), cf * CFrame.new(0, -sy * 0.2, 0), colD or STONE_D)
end

-- трещины по камню со светящейся жилой внутри
local function cracks(m, cf, sx, sy, sz, n, glow, seed)
	local rng = Random.new(seed or 9)
	for _ = 1, many(n, math.floor(n * 0.5)) do
		local a, e = rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.2, 0.9)
		local dir = T.dir(a, e)
		local at = cf * CFrame.new(dir.X * sx * 0.5, dir.Y * sy * 0.5, dir.Z * sz * 0.5)
		local f = CFrame.lookAt(at.Position, (cf * CFrame.new(dir.X * sx, dir.Y * sy, dir.Z * sz)).Position) * CFrame.Angles(0, 0, rng:NextNumber(0, 3))
		local len = rng:NextNumber(2.4, 4.6)
		part(m, BALL, V3(0.5, len, 0.6), f * CFrame.Angles(rad(90), 0, 0) * CFrame.new(0, 0, -0.1), STONE_D)
		part(m, BALL, V3(0.4, len * 0.55, 0.5), f * CFrame.Angles(rad(90), 0, 0) * CFrame.new(len * 0.3, 0.3, -0.1) * CFrame.Angles(0, 0, rad(35)), STONE_D)
		if glow then
			local g = part(m, BALL, V3(0.28, len * 0.8, 0.4), f * CFrame.Angles(rad(90), 0, 0) * CFrame.new(0, 0, 0.05), glow, NEON)
			g.Transparency = 0.15
		end
	end
end

-- крошка самоцветов по земле
local function gemDust(m, G, n, r0, r1, cols, seed)
	T.scatter(m, G, n, r0, r1, function(at, a, i)
		local s = 0.8 + (i % 3) * 0.3
		local g = part(m, BLOCK, V3(s, s * 1.6, s * 0.6), CFrame.new(at + V3(0, s * 0.6, 0)) * CFrame.Angles(0, a + i, rad(20 + (i % 3) * 15)), cols[(i % #cols) + 1])
		g.Transparency = 0.2
	end, seed)
end

-- подножие: камень-подушка с трещинами, щебень, крошка, мох, мотыльки
local function floor(m, G, seed, glow, opts)
	opts = opts or {}
	local rock = CFrame.new(0, G + 1.6, 0)
	part(m, BALL, V3(16, 6, 14), rock, opts.rock or STONE)
	part(m, BALL, V3(9, 3, 8), rock * CFrame.new(3, 2, -2), opts.rockL or STONE_L)
	cracks(m, rock, 16, 6, 14, 6, glow, seed * 7)
	T.pebbles(m, G, 6, 6.5, 8.5, opts.peb or PEB, seed)
	for i = 1, many(6, 3) do
		local a = seed + i * 1.05
		local r = 6 + (i % 3)
		part(m, BLOCK, V3(2.2, 1.2, 1.6), CFrame.new(math.cos(a) * r, G + 0.7, math.sin(a) * r) * CFrame.Angles(0, a, rad(12)), (opts.peb or PEB)[(i % 3) + 1])
	end
	gemDust(m, G, 8, 5, 8.6, opts.gems or { QZ_L, AM_L, SKY_L }, seed + 2.2)
	for i = 1, many(2, 1) do
		local a = seed + 2 + i * 2.6
		T.moss(m, V3(math.cos(a) * 7.4, G, math.sin(a) * 7.4), 3.8, opts.moss or CMOSS, opts.mossL or CMOSS_L, seed * 10 + i)
	end
	if glow then
		T.motes(m, V3(0, G + 8, 0), 8, 9, glow, seed * 3, 0.6, 0.3)
	end
end

-- иней по кромке: белые крапинки
local function frost(m, cf, sx, sy, sz, n, seed)
	T.speckle(m, cf, sx, sy, sz, n, 0.8, { T.WHITE, C(230, 240, 255) }, seed, { 0.2, 0.95 })
end

----------------------------------------------------------------
-- СЕМЕЧКИ — галька, из которой лезет камень
----------------------------------------------------------------
function Crystal.seeds.QuartzSeed(m)
	T.seedPad(m, STONE_D, STONE, 12)
	local cf = CFrame.new(0, 4.6, 0) * CFrame.Angles(0, rad(20), rad(-6))
	pebble(m, cf, 13, 8, 11, STONE, STONE_D)
	cracks(m, cf, 13, 8, 11, 4, QZ_L, 3)
	druse(m, cf * CFrame.new(0.4, 3.2, 0.4), 5, 3.2, 8, QZ, QZ_L, 0.7, 11)
	T.speckle(m, cf, 13, 8, 11, 8, 1.2, { STONE_L, STONE_D }, 4, { -0.3, 0.7 })
	shards(m, V3(0, 14, 0), 5, 4, QZ_L, 3)
	gemDust(m, 0.6, 5, 4.4, 5.6, { QZ_L, QZ }, 1.1)
	T.motes(m, V3(0, 10, 0), 4, 5, QZ_L, 2, 0.5)
end

function Crystal.seeds.AmethystSeed(m)
	T.seedPad(m, STONE_D, STONE, 12)
	local cf = CFrame.new(0, 5, 0) * CFrame.Angles(0, rad(-20), rad(6))
	pebble(m, cf, 13, 9, 12, STONE, STONE_D)
	-- карман: тёмная выемка спереди с ободом, в ней аметист веером наружу
	part(m, BALL, V3(8, 6, 4), cf * CFrame.new(0, 1, 5.2), OB)
	part(m, BALL, V3(9, 7, 1.6), cf * CFrame.new(0, 1, 5.0), C(120, 100, 160))
	druse(m, cf * CFrame.new(0, 0.6, 5.6) * CFrame.Angles(rad(70), 0, 0), 6, 2.8, 6, AM, AM_L, 0.8, 12)
	cracks(m, cf, 13, 9, 12, 4, AM_L, 5)
	T.speckle(m, cf, 13, 9, 12, 8, 1.2, { STONE_L, STONE_D }, 5, { -0.2, 0.8 })
	shards(m, V3(0, 12, 6), 4, 3, AM_L, 4)
	gemDust(m, 0.6, 5, 4.4, 5.6, { AM_L, AM }, 0.7)
end

function Crystal.seeds.ObsidianSeed(m)
	T.seedPad(m, STONE_D, STONE, 12)
	-- чёрная капля с раковистым сколом, светлые волны скола, оранжевая жила,
	-- крошка обсидиана
	local cf = CFrame.new(0, 8, 0) * CFrame.Angles(rad(8), rad(20), rad(-10))
	T.kernel(m, cf, 12, 15, 11, OB, OB_L, nil)
	part(m, BALL, V3(7, 8, 2.4), cf * CFrame.new(-2.4, -1, 5.2) * CFrame.Angles(rad(10), rad(-20), 0), C(60, 56, 76))
	for i = 1, 5 do
		local w = part(m, BALL, V3(5.4 - i * 0.8, 0.5, 1.0), cf * CFrame.new(-2.4, -3.4 + i * 1.5, 6.2) * CFrame.Angles(rad(10), rad(-20), 0), OB_L)
		w.Transparency = 0.2
	end
	part(m, BALL, V3(2.6, 3.4, 1.6), cf * CFrame.new(-3.6, 3.8, -3.8), OB_L)
	part(m, BALL, V3(1.2, 1.6, 0.8), cf * CFrame.new(3.6, 4.8, -2.4), OB_L)
	local v = part(m, BALL, V3(0.5, 6, 0.6), cf * CFrame.new(3.8, -1, 3.6) * CFrame.Angles(0, 0, rad(20)), C(255, 120, 40), NEON)
	v.Transparency = 0.15
	for i = 1, many(8, 4) do
		local a = i * 0.785
		part(m, BLOCK, V3(1.6, 1.0, 1.2), CFrame.new(math.cos(a) * 5.6, 1.2, math.sin(a) * 5.6) * CFrame.Angles(0, a, rad(20)), (i % 2 == 0) and OB or OB_L)
	end
	T.motes(m, V3(0, 6, 0), 4, 5, C(255, 140, 60), 6, 0.5)
end

function Crystal.seeds.SkyshardSeed(m)
	T.seedPad(m, STONE_D, STONE, 12)
	local cf = CFrame.new(0, 3.6, 0) * CFrame.Angles(0, rad(10), 0)
	pebble(m, cf, 12, 6, 10, STONE, STONE_D)
	cracks(m, cf, 12, 6, 10, 3, SKY_L, 7)
	prism(m, cf * CFrame.new(0, 2.4, 0) * CFrame.Angles(0, 0, rad(-6)), 3.6, 9, SKY, SKY_L, nil, { collar = true })
	-- парящие осколки кольцом вокруг, чуть выше макушки, искры между ними
	for i = 1, many(8, 4) do
		local a = i * 0.785
		local p = part(m, BLOCK, V3(1.4, 2.6, 0.8), cf * CFrame.new(math.cos(a) * 5.4, 9 + (i % 3) * 2.2, math.sin(a) * 5.4) * CFrame.Angles(0, -a, rad(20)), SKY_L)
		p.Transparency = 0.25
		local s = part(m, BALL, V3(0.6, 0.6, 0.6), cf * CFrame.new(math.cos(a + 0.4) * 4, 8 + (i % 2) * 3, math.sin(a + 0.4) * 4), T.WHITE, NEON)
		s.Transparency = 0.2
	end
	local g = part(m, BALL, V3(1.8, 1.8, 1.8), cf * CFrame.new(0, 15, 0), SKY_L, NEON)
	g.Transparency = 0.2
	gemDust(m, 0.6, 5, 4.4, 5.6, { SKY_L, SKY }, 1.8)
end

function Crystal.seeds.GeodeSeed(m)
	T.seedPad(m, STONE_D, STONE, 12)
	-- жеода расколота надвое, половины раскрыты книгой к зрителю; по кромке
	-- полоски-слои, внутри аметист и искры
	for s = -1, 1, 2 do
		local hf = CFrame.new(s * 4.4, 5.6, 0) * CFrame.Angles(0, s * rad(40), 0) * CFrame.Angles(rad(-20), 0, 0)
		part(m, BALL, V3(9, 10, 7), hf, STONE)
		part(m, BALL, V3(7.6, 8.6, 2.6), hf * CFrame.new(0, 0, 3.0), C(60, 50, 80))
		part(m, CYL, V3(0.5, 7.6, 7.6), hf * CFrame.new(0, 0, 3.9) * CFrame.Angles(0, rad(90), 0), C(120, 100, 160))
		part(m, CYL, V3(0.4, 8.4, 8.4), hf * CFrame.new(0, 0, 3.6) * CFrame.Angles(0, rad(90), 0), C(200, 190, 230))
		for i = 1, many(9, 5) do
			local a = i * 0.7 + s
			local r = (i % 2 == 0) and 1.6 or 2.8
			prism(m, hf * CFrame.new(math.cos(a) * r, math.sin(a) * r, 3.4) * CFrame.Angles(rad(90), 0, 0) * CFrame.Angles(0, 0, rad((i % 3) * 12 - 12)), 1.4, 2.2 + (i % 2), AM, (i % 3 == 0) and AM_L or nil, nil, { edges = false })
		end
		for i = 1, many(4, 2) do
			local a = i * 1.57 + s
			local sp = part(m, BALL, V3(0.6, 0.6, 0.6), hf * CFrame.new(math.cos(a) * 2.2, math.sin(a) * 2.2, 5.6), T.WHITE, NEON)
			sp.Transparency = 0.2
		end
		T.speckle(m, hf, 9, 10, 7, 6, 1.0, { STONE_L, STONE_D }, 6 + s, { -0.3, 0.8 })
		cracks(m, hf, 9, 10, 7, 3, nil, 8 + s)
	end
	shards(m, V3(0, 12, 2), 4, 3, AM_L, 5)
	gemDust(m, 0.6, 4, 4.6, 5.6, { AM_L, AM }, 2.4)
end

function Crystal.seeds.PrismSeed(m)
	T.seedPad(m, STONE_D, STONE, 12)
	local cf = CFrame.new(0, 3.4, 0)
	pebble(m, cf, 12, 6, 10, STONE, STONE_D)
	cracks(m, cf, 12, 6, 10, 3, nil, 4)
	local pf = cf * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, rad(30), rad(-8))
	prism(m, pf, 4.2, 9, C(240, 246, 255), nil, 0.3, { collar = true })
	-- веера света на камень: шесть цветных полос-лучей с пятнами на земле
	local cols = { C(255, 90, 90), C(255, 170, 60), C(255, 240, 90), C(90, 220, 120), C(80, 170, 255), C(170, 110, 240) }
	for i, col in ipairs(cols) do
		local a = rad(-40 + i * 13)
		local ray = part(m, BLOCK, V3(1.2, 0.3, 8), pf * CFrame.new(0, 3.5, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -6) * CFrame.Angles(rad(-25), 0, 0), col, NEON)
		ray.Transparency = 0.35
		local spot = part(m, BALL, V3(1.8, 0.3, 2.4), pf * CFrame.new(0, 3.5, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, -5.2, -10.4), col, NEON)
		spot.Transparency = 0.45
	end
	part(m, BALL, V3(2, 2, 2), pf * CFrame.new(0, 5, 0), T.WHITE, NEON)
	T.motes(m, V3(0, 10, 0), 5, 5, T.WHITE, 3, 0.5)
end

function Crystal.seeds.OpalSeed(m)
	T.seedPad(m, STONE_D, STONE, 12)
	local cf = CFrame.new(0, 7.2, 0) * CFrame.Angles(rad(-14), rad(16), 0)
	pebble(m, cf, 13, 12, 11, STONE, STONE_D)
	cracks(m, cf, 13, 12, 11, 4, nil, 6)
	-- окно полировки лицом к зрителю с ободком, в нём опал с огнём
	part(m, BALL, V3(10, 9, 2.4), cf * CFrame.new(0, 0.4, 5.0), C(210, 200, 230))
	part(m, BALL, V3(9, 8, 3), cf * CFrame.new(0, 0.4, 5.2), C(240, 236, 250))
	for i, col in ipairs({ C(255, 120, 160), C(120, 220, 255), C(150, 255, 170), C(255, 210, 90), C(200, 150, 255), C(255, 160, 120), C(120, 255, 230) }) do
		local a = i * 0.9
		local r = (i % 2 == 0) and 1.6 or 2.8
		local f = part(m, BALL, V3(2.2, 1.9, 0.8), cf * CFrame.new(math.cos(a) * r, 0.4 + math.sin(a) * r * 0.8, 6.6), col, NEON)
		f.Transparency = 0.25
	end
	part(m, BALL, V3(2.2, 1.6, 0.6), cf * CFrame.new(-2.4, 3, 6.8), T.WHITE)
	T.speckle(m, cf, 13, 12, 11, 8, 1.2, { STONE_L, STONE_D }, 8, { -0.2, 0.9 })
	shards(m, V3(0, 15, 4), 4, 3, C(230, 220, 255), 7)
	T.motes(m, V3(0, 8, 6), 5, 4, C(255, 200, 230), 8, 0.5)
end

function Crystal.seeds.DiamondSeed(m)
	T.seedPad(m, STONE_D, STONE, 12)
	local GOLD, GOLD_L = C(255, 200, 70), C(255, 224, 120)
	-- золотая оправа с лапками и завитками, в ней алмаз-октаэдр, лампа
	part(m, CYL, V3(2.6, 9, 9), CFrame.new(0, 1.8, 0) * UP, GOLD)
	part(m, CYL, V3(1.0, 6, 6), CFrame.new(0, 3.5, 0) * UP, GOLD_L)
	T.hoop(m, CFrame.new(0, 3.2, 0), 4.2, 12, 0.8, GOLD_L)
	for i = 1, 4 do
		local a = i * 1.57 + 0.4
		local p0 = V3(math.cos(a) * 3.4, 3.6, math.sin(a) * 3.4)
		local p1 = V3(math.cos(a) * 4.6, 10, math.sin(a) * 4.6)
		T.cyl(m, p0, p1, 1.1, GOLD, 0.4)
		part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(p1), GOLD_L)
		T.curl(m, CFrame.new(p1) * CFrame.Angles(0, -a, 0), 1.2, 1.2, 0.5, GOLD_L, 8)
	end
	local d = part(m, BLOCK, V3(7.4, 7.4, 7.4), CFrame.new(0, 10.6, 0) * CFrame.fromAxisAngle(V3(-1, 0, 1).Unit, math.acos(1 / math.sqrt(3))), C(230, 250, 255))
	d.Transparency = 0.15
	for i = 1, 4 do
		local a = i * 1.57
		local e = part(m, BALL, V3(0.4, 3.6, 0.4), CFrame.new(math.cos(a) * 3.2, 10.6, math.sin(a) * 3.2) * CFrame.Angles(0, -a, rad(35)), T.WHITE)
		e.Transparency = 0.25
	end
	local core = part(m, BALL, V3(3, 3, 3), CFrame.new(0, 10.6, 0), T.WHITE, NEON)
	core.Transparency = 0.15
	T.glow(core, C(220, 245, 255), 14, 0.8)
	for i = 1, many(8, 4) do
		local a = i * 0.785
		local s = part(m, BALL, V3(0.8, 0.8, 0.8), CFrame.new(math.cos(a) * 6.5, 8 + (i % 3) * 3, math.sin(a) * 6.5), T.WHITE, NEON)
		s.Transparency = 0.2
	end
	gemDust(m, 0.6, 4, 5, 5.6, { QZ_L, T.WHITE }, 3.3)
end

----------------------------------------------------------------
-- РАСТЕНИЯ
----------------------------------------------------------------
function Crystal.plants.QuartzCluster(m)
	local G = T.mound(m, 9.5, STONE_D, STONE)
	floor(m, G, 0.7, QZ_L)
	druse(m, CFrame.new(0, G + 3, 0), 7, 5.4, 22, QZ, QZ_L, 0.9, 21)
	druse(m, CFrame.new(7, G + 2, 3) * CFrame.Angles(0, 1, rad(-20)), 4, 3.2, 12, QZ, QZ_L, 0.8, 22)
	druse(m, CFrame.new(-6, G + 2, -3) * CFrame.Angles(0, 2, rad(18)), 4, 2.8, 10, QZ, QZ_L, 0.8, 23)
	druse(m, CFrame.new(3, G + 1.5, -7) * CFrame.Angles(0, 3, rad(-12)), 3, 2.2, 7, QZ, QZ_L, 0.8, 24)
	for i = 1, many(8, 4) do
		local a = i * 0.785 + 0.3
		prism(m, CFrame.new(math.cos(a) * 8, G + 0.6, math.sin(a) * 8) * CFrame.Angles(0, -a, rad((i % 2 == 0) and 25 or -20)), 1.6, 4 + (i % 3), QZ, nil)
	end
	-- иней на камне и капли
	frost(m, CFrame.new(0, G + 1.6, 0), 16, 6, 14, 14, 4)
	for k = 1, many(5, 3) do
		local a = k * 1.26
		T.dew(m, CFrame.new(math.cos(a) * 5, G + 4.2, math.sin(a) * 5), 1.2)
	end
	shards(m, V3(0, G + 26, 0), 10, 6, QZ_L, 24)
	T.motes(m, V3(0, G + 16, 0), 8, 10, T.WHITE, 25, 0.6)
end

function Crystal.plants.AmethystSpire(m)
	local G = T.mound(m, 9.5, STONE_D, STONE)
	floor(m, G, 1.3, AM_L)
	local AM_D = C(120, 70, 190)
	-- ШПИЛЬ-ЁЛКА: каменный цоколь из трёх плит, в центре высокая призма
	-- с неоновой жилой, вокруг неё три яруса призм, каждый уже и выше,
	-- отклонённых наружу — снизу широкий подол, вверху острие; поясами
	-- по стволу светящиеся бусины, у подошвы раскрытая жеода-чаша
	-- со щёткой внутри, над остриём парящее кольцо осколков и нимб
	for k = 1, 3 do
		local w = 14 - k * 2.6
		part(m, CYL, V3(1.5, w, w), CFrame.new(0, G + 1.2 + k * 1.3, 0) * UP, PEB[(k % 3) + 1])
		T.speckle(m, CFrame.new(0, G + 1.2 + k * 1.3, 0), w, 1.5, w, 5, 1.0, { STONE_L, STONE_D }, 70 + k, { -0.2, 0.9 })
	end
	local top = G + 5.6
	prism(m, CFrame.new(0, top, 0) * CFrame.Angles(0, 0.3, rad(2)), 5.2, 26, AM, AM_L, nil, { collar = true })
	local tiers = { { 7, 3.2, 12, 24, 3.6, 0 }, { 6, 2.6, 9, 30, 2.6, 7.5 }, { 5, 2.0, 7, 36, 2.2, 14.5 } }
	for ti, t in ipairs(tiers) do
		local n = many(t[1], math.max(3, t[1] - 3))
		for i = 1, n do
			local a = i / n * math.pi * 2 + ti * 0.5
			prism(m, CFrame.new(math.cos(a) * t[5], top + t[6], math.sin(a) * t[5]) * CFrame.Angles(0, -a, rad(t[4] + (i % 2) * 6)), t[2], t[3] + (i % 3), (i % 2 == 0) and AM or AM_D, (i % 3 == 0) and AM_L or nil)
		end
	end
	for i = 1, many(8, 4) do
		local a = i * 0.785 + 0.5
		prism(m, CFrame.new(math.cos(a) * 8, G + 0.8, math.sin(a) * 8) * CFrame.Angles(0, -a, rad(30)), 1.8, 5 + (i % 2) * 2, AM_L, nil)
	end
	-- пояса бусин по стволу
	for k = 1, 3 do
		T.hoop(m, CFrame.new(0, top + 2 + k * 6.5, 0), 3.2 - k * 0.3, 12, 0.9, AM_L)
		for j = 1, many(4, 2) do
			local a = j * 1.57 + k
			local b = part(m, BALL, V3(0.8, 0.8, 0.8), CFrame.new(math.cos(a) * (3.2 - k * 0.3), top + 2 + k * 6.5, math.sin(a) * (3.2 - k * 0.3)), T.WHITE, NEON)
			b.Transparency = 0.2
		end
	end
	-- жеода-чаша у подножия, лицом к зрителю
	local geo = CFrame.new(7.6, G + 2.6, 5.4) * CFrame.Angles(0, rad(-30), 0) * CFrame.Angles(rad(-30), 0, 0)
	part(m, BALL, V3(7, 6.5, 6), geo, STONE)
	part(m, CYL, V3(0.5, 5.6, 5.6), geo * CFrame.new(0, 0, 2.8) * CFrame.Angles(0, rad(90), 0), C(70, 50, 110))
	for i = 1, many(9, 5) do
		local a = i * 0.7
		local r = (i % 2 == 0) and 1.2 or 2.1
		prism(m, geo * CFrame.new(math.cos(a) * r, math.sin(a) * r, 2.6) * CFrame.Angles(rad(90), 0, 0) * CFrame.Angles(0, 0, rad((i % 3) * 12 - 12)), 1.1, 1.8 + (i % 2), AM, (i % 2 == 0) and AM_L or nil, nil, { edges = false })
	end
	-- парящее кольцо осколков и нимб над остриём
	local tipY = top + 26 + 4.7
	for i = 1, many(10, 5) do
		local a = i * 0.63
		local p = part(m, BLOCK, V3(1.4, 2.8, 0.8), CFrame.new(math.cos(a) * 6, tipY - 4 + (i % 3) * 2, math.sin(a) * 6) * CFrame.Angles(0, -a, rad(25)), AM_L)
		p.Transparency = 0.2
	end
	T.hoop(m, CFrame.new(0, tipY + 2.5, 0), 4.2, 16, 0.7, AM_L)
	local halo = part(m, CYL, V3(0.3, 8.8, 8.8), CFrame.new(0, tipY + 2.5, 0) * UP, AM_L, NEON)
	halo.Transparency = 0.7
	shards(m, V3(0, tipY - 6, 0), 8, 6, AM_L, 25)
	for i = 1, many(8, 4) do
		local a = i * 0.785
		local s = part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(math.cos(a) * 7, top + 8 + (i % 3) * 6, math.sin(a) * 7), AM_L, NEON)
		s.Transparency = 0.2
	end
	frost(m, CFrame.new(0, G + 1.6, 0), 16, 6, 14, 10, 5)
	T.beetle(m, CFrame.new(-5.2, G + 4.4, 6.2) * CFrame.Angles(0, rad(30), 0), 1.0, AM, AM_D)
	T.motes(m, V3(0, top + 14, 0), 8, 9, AM_L, 26, 0.6, 0.3)
end

function Crystal.plants.ObsidianShard(m)
	local G = T.mound(m, 9.5, STONE_D, STONE)
	local EMB, EMB_L = C(255, 120, 40), C(255, 200, 90)
	local ASH = C(70, 66, 82)
	floor(m, G, 0.2, EMB, { rock = C(90, 84, 110), rockL = OB_L, peb = { OB_L, STONE_D, OB }, gems = { OB_L, C(255, 140, 60) }, moss = C(120, 100, 90), mossL = C(150, 130, 110) })
	-- ЧЁРНЫЙ ЦВЕТОК: из лавового озерца с плитами корки растут пять
	-- изогнутых клинков-когтей вокруг раскалённого ядра — каждый клинок
	-- из четырёх сегментов, сужается к острию и отгибается наружу, по грани
	-- светлый блик-ребро и трещина лавы; вокруг кольцо шипов, угли, дым
	local pool = CFrame.new(0, G + 2.2, 0)
	local lava = part(m, CYL, V3(0.8, 13, 13), pool * UP, EMB, NEON)
	lava.Transparency = 0.1
	T.glow(lava, EMB, 16, 0.7)
	for i = 1, many(9, 5) do
		local a = i * 0.7 + 0.2
		local r = 2.5 + (i % 3) * 1.6
		part(m, BALL, V3(3.2 - (i % 2) * 0.8, 0.8, 2.4), pool * CFrame.new(math.cos(a) * r, 0.3, math.sin(a) * r) * CFrame.Angles(0, -a, 0), (i % 2 == 0) and OB or ASH)
	end
	local core = part(m, BALL, V3(6.4, 6, 6.4), pool * CFrame.new(0, 5.4, 0), EMB_L, NEON)
	core.Transparency = 0.1
	part(m, BALL, V3(4.2, 4.2, 4.2), pool * CFrame.new(0, 5.4, 0), T.WHITE, NEON)
	-- ядро на трёх обсидиановых лапках
	for k = 1, 3 do
		local a = k * 2.09 + 0.4
		part(m, BLOCK, V3(1.2, 4.6, 1.0), pool * CFrame.new(math.cos(a) * 2.2, 2.6, math.sin(a) * 2.2) * CFrame.Angles(0, -a, rad(14)), OB)
	end
	local nb = many(5, 5)
	for i = 1, nb do
		local a = i / nb * math.pi * 2 + 0.3
		local dirv = V3(math.cos(a), 0, math.sin(a))
		local segs = 4
		for k = 1, segs do
			local t = (k - 0.5) / segs
			local r = 3.4 + t * 5.5 + t * t * 2
			local y = 3.2 + t * 22
			local w = 5.4 - t * 3.6
			local h = 22 / segs + 2.4
			local tilt = rad(38 - t * 42)
			local sf = pool * CFrame.new(dirv.X * r, y, dirv.Z * r) * CFrame.Angles(0, -a - rad(90), 0) * CFrame.Angles(0, 0, tilt)
			part(m, BLOCK, V3(w, h, 0.9), sf, OB)
			part(m, BLOCK, V3(w * 0.72, h * 0.9, 1.1), sf * CFrame.new(0, 0, 0), C(56, 50, 70))
			-- блик по ребру и трещина лавы
			local hl = part(m, BALL, V3(0.35, h * 0.85, 0.5), sf * CFrame.new(w * 0.46, 0, 0.3), OB_L)
			hl.Transparency = 0.15
			if k <= 3 then
				local cr = part(m, BALL, V3(0.32, h * 0.7, 0.6), sf * CFrame.new(-w * 0.2 + k * 0.3, 0, 0.35) * CFrame.Angles(0, 0, rad(14)), EMB, NEON)
				cr.Transparency = 0.1
				local cr2 = part(m, BALL, V3(0.28, h * 0.35, 0.6), sf * CFrame.new(-w * 0.2 + k * 0.3 + 0.6, h * 0.2, 0.35) * CFrame.Angles(0, 0, rad(-30)), EMB, NEON)
				cr2.Transparency = 0.1
			end
		end
		-- острие
		local tf = pool * CFrame.new(dirv.X * 11.1, 25.6, dirv.Z * 11.1) * CFrame.Angles(0, -a - rad(90), 0) * CFrame.Angles(0, 0, rad(-6))
		Common.wedge(m, V3(1.4, 3.2, 0.9), tf * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, rad(90), 0), OB)
		Common.wedge(m, V3(1.4, 3.2, 0.9), tf * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, rad(-90), 0), OB)
		local tip = part(m, BALL, V3(0.7, 0.7, 0.7), tf * CFrame.new(0, 3.2, 0), EMB_L, NEON)
		tip.Transparency = 0.2
		-- капли лавы с клинка
		local dr = part(m, BALL, V3(0.6, 1.2, 0.6), pool * CFrame.new(dirv.X * 5.5, 9 + i, dirv.Z * 5.5), EMB, NEON)
		dr.Transparency = 0.15
	end
	-- кольцо шипов и осколки
	for i = 1, many(12, 6) do
		local a = i * 0.52 + 0.4
		local h = 3 + (i % 3) * 1.5
		local sf = CFrame.new(math.cos(a) * 7.8, G + 0.8, math.sin(a) * 7.8) * CFrame.Angles(0, -a, rad(20 + (i % 2) * 12))
		part(m, BLOCK, V3(1.2, h, 0.7), sf * CFrame.new(0, h / 2, 0), (i % 2 == 0) and OB or C(56, 50, 70))
		Common.wedge(m, V3(1.2, 1.4, 0.7), sf * CFrame.new(0, h + 0.7, 0) * CFrame.Angles(0, rad(90), 0), OB)
		local hl = part(m, BALL, V3(0.25, h * 0.7, 0.4), sf * CFrame.new(0.5, h / 2, 0.3), OB_L)
		hl.Transparency = 0.2
	end
	for i = 1, many(10, 5) do
		local a = i * 0.63
		part(m, BLOCK, V3(2.2, 1.2, 1.6), CFrame.new(math.cos(a) * 8.2, G + 0.9, math.sin(a) * 8.2) * CFrame.Angles(0, a, rad(15)), (i % 2 == 0) and OB or OB_L)
	end
	-- угли и дым
	for i = 1, many(8, 4) do
		local a = i * 0.785 + 0.4
		local e = part(m, BALL, V3(1.2, 0.6, 1.0), CFrame.new(math.cos(a) * 5.4, G + 2.9, math.sin(a) * 5.4) * CFrame.Angles(0, a, 0), EMB, NEON)
		e.Transparency = 0.15
	end
	for k = 1, many(5, 3) do
		local s = part(m, BALL, V3(2.2 + k * 0.7, 2 + k * 0.6, 2.2 + k * 0.7), CFrame.new(1 + k * 0.5, G + 9 + k * 3.2, -0.6 + k * 0.4), C(80, 76, 90))
		s.Transparency = 0.45 + k * 0.08
	end
	T.motes(m, V3(0, G + 16, 0), 10, 9, EMB, 27, 0.5, 0.2)
	shards(m, V3(0, G + 28, 0), 8, 6, OB_L, 26)
end

function Crystal.plants.SkyshardTree(m)
	local G = T.mound(m, 9.5, STONE_D, STONE)
	floor(m, G, 0.9, SKY_L)
	local BIRCH, BIRCH_D = C(222, 226, 240), C(96, 100, 128)
	-- БЕРЁЗА ИЗ КАМНЯ: светлый стройный ствол с тёмными «глазками»,
	-- по нему жилы небесного света; пять ветвей веером, на каждой
	-- подвески — небесные кристаллы висят остриём ВНИЗ, как серьги,
	-- на концах ветвей кристалл вверх; над кроной нимб и кольцо
	-- парящих осколков, вокруг облачка, сосульки, снежинки-искры
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(2), 0, rad(-3))
	local H = 24
	local top = T.trunk(m, base, H, 4.6, BIRCH, BIRCH_D, 0)
	for i = 1, many(9, 5) do
		local a = i * 1.3 + 0.2
		local y = 3 + (i % 5) * 4.2
		part(m, BALL, V3(1.6, 1.0, 0.9), base * CFrame.Angles(0, a, 0) * CFrame.new(0, y, -2.3) * CFrame.Angles(0, 0, rad((i % 2) * 20 - 10)), BIRCH_D)
		part(m, BALL, V3(2.6, 0.5, 0.8), base * CFrame.Angles(0, a + 0.8, 0) * CFrame.new(0, y + 2, -2.3), BIRCH_D)
	end
	cracks(m, base * CFrame.new(0, H / 2, 0), 4.6, H, 4.6, 5, SKY_L, 12)
	local arms = { { 1, 0.2, 0 }, { -0.9, 0.5, 0.3 }, { 0.3, -1, -0.2 }, { -0.5, -0.85, 0.5 }, { 0.75, -0.65, 0.2 } }
	for i, s in ipairs(arms) do
		local from = top - V3(0, 2.5 + (i % 2) * 2, 0)
		local dirv = V3(s[1], 0, s[2]).Unit
		local mid = from + dirv * 5 + V3(0, 3.5 + s[3], 0)
		local to = from + dirv * 10.5 + V3(0, 5.5 + s[3] * 2, 0)
		T.limb(m, from, mid, 2.2, BIRCH_D)
		T.limb(m, mid, to, 1.7, BIRCH_D)
		-- кристалл вверх на конце ветки
		prism(m, CFrame.new(to) * CFrame.Angles(0, i, rad(s[1] * -14)), 2.6, 8 + (i % 2) * 2, SKY, SKY_L, nil, { collar = true })
		-- подвески вниз
		for k = 1, many(3, 2) do
			local at = from:Lerp(to, 0.35 + k * 0.2)
			part(m, BALL, V3(1.3, 1.3, 1.3), CFrame.new(at - V3(0, 0.9, 0)), BIRCH_D)
			T.cyl(m, at - V3(0, 0.9, 0), at - V3(0, 2.4, 0), 0.4, SKY_L, 0.2)
			prism(m, CFrame.new(at - V3(0, 2.4, 0)) * CFrame.Angles(rad(180), k * 0.9, rad((k % 2) * 10 - 5)), 1.6 + (k % 2) * 0.4, 4 + (k % 3), SKY, (k % 2 == 0) and SKY_L or nil, nil, { collar = false })
		end
		-- сосулька
		local ic = part(m, BLOCK, V3(0.6, 2.4, 0.6), CFrame.new(mid - V3(0, 2.6, 0)), SKY_L)
		ic.Transparency = 0.25
	end
	prism(m, CFrame.new(top) * CFrame.Angles(0, 0.4, 0), 3.6, 11, SKY, SKY_L, nil, { collar = true })
	-- нимб и кольцо осколков над кроной
	local ring = top + V3(0, 13, 0)
	T.hoop(m, CFrame.new(ring) * CFrame.Angles(rad(8), 0, 0), 9, 18, 0.8, SKY_L)
	local halo = part(m, CYL, V3(0.3, 18.6, 18.6), CFrame.new(ring) * CFrame.Angles(rad(8), 0, 0) * UP, SKY_L, NEON)
	halo.Transparency = 0.72
	for i = 1, many(12, 6) do
		local a = i * 0.52
		local p = part(m, BLOCK, V3(1.4, 3.0, 0.8), CFrame.new(ring + V3(math.cos(a) * 11, (i % 3) * 2 - 2, math.sin(a) * 11)) * CFrame.Angles(0, -a, rad(20)), SKY_L)
		p.Transparency = 0.25
	end
	-- облачка
	for i = 1, many(3, 2) do
		local a = i * 2.1
		local cc = top + V3(math.cos(a) * 12, 8 + i * 1.5, math.sin(a) * 12)
		for k = 1, 3 do
			local cl = part(m, BALL, V3(3.2 - k * 0.5, 2.2 - k * 0.3, 2.6), CFrame.new(cc + V3((k - 2) * 1.8, (k % 2) * 0.5, 0)), T.WHITE)
			cl.Transparency = 0.1
		end
	end
	for i = 1, many(8, 4) do
		local a = i * 0.785 + 0.4
		local s = part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(top + V3(math.cos(a) * 9, 3 + (i % 2) * 7, math.sin(a) * 9)), SKY_L, NEON)
		s.Transparency = 0.2
	end
	for i = 1, many(6, 3) do
		local a = i * 1.05
		prism(m, CFrame.new(math.cos(a) * 7.5, G + 0.8, math.sin(a) * 7.5) * CFrame.Angles(0, -a, rad(25)), 1.6, 4 + (i % 2) * 2, SKY, nil)
	end
	frost(m, CFrame.new(0, G + 1.6, 0), 16, 6, 14, 10, 6)
	T.snail(m, CFrame.new(-5, G + 3.6, 5.2) * CFrame.Angles(0, rad(50), 0), 0.9, SKY, C(60, 150, 200), C(200, 230, 240))
	T.motes(m, top + V3(0, 6, 0), 8, 10, T.WHITE, 28, 0.55, 0.3)
end

function Crystal.plants.GeodeBloom(m)
	local G = T.mound(m, 10, STONE_D, STONE)
	floor(m, G, 1.1, AM_L)
	-- две каменные половины, раскрытые книгой к зрителю (+Z), внутри чаши
	-- кристаллов ярусами, между ними центральный цветок-друза
	for s = -1, 1, 2 do
		local hf = CFrame.new(s * 8.5, G + 8, -2) * CFrame.Angles(0, s * rad(35), 0) * CFrame.Angles(rad(-25), 0, 0)
		part(m, BALL, V3(17, 18, 13), hf, STONE)
		T.speckle(m, hf, 17, 18, 13, 12, 1.6, { STONE_L, STONE_D }, 30 + s, { -0.4, 0.8 })
		cracks(m, hf, 17, 18, 13, 5, nil, 40 + s)
		part(m, BALL, V3(14.5, 15.5, 4.4), hf * CFrame.new(0, 0, 5.6), C(60, 50, 80))
		part(m, CYL, V3(0.6, 14.4, 14.4), hf * CFrame.new(0, 0, 7.4) * CFrame.Angles(0, rad(90), 0), C(120, 100, 160))
		part(m, CYL, V3(0.5, 16, 16), hf * CFrame.new(0, 0, 6.9) * CFrame.Angles(0, rad(90), 0), C(200, 190, 230))
		part(m, CYL, V3(0.4, 12, 12), hf * CFrame.new(0, 0, 7.6) * CFrame.Angles(0, rad(90), 0), C(90, 70, 130))
		for i = 1, many(14, 7) do
			local a = i * 0.45 + s
			local r = (i % 3 == 0) and 2.4 or ((i % 3 == 1) and 4.4 or 6)
			prism(m, hf * CFrame.new(math.cos(a) * r, math.sin(a) * r, 6.6) * CFrame.Angles(rad(90), 0, 0) * CFrame.Angles(0, 0, rad((i % 3) * 14 - 14)), 1.8 + (i % 2) * 0.6, 3.5 + (i % 3), AM, (i % 2 == 0) and AM_L or nil, nil, { edges = false })
		end
		for i = 1, many(6, 3) do
			local a = i * 1.05 + s * 0.5
			local sp = part(m, BALL, V3(0.7, 0.7, 0.7), hf * CFrame.new(math.cos(a) * 3.4, math.sin(a) * 3.4, 9.6), T.WHITE, NEON)
			sp.Transparency = 0.2
		end
	end
	druse(m, CFrame.new(0, G + 2, 3), 7, 3.6, 12, AM, AM_L, 0.9, 32)
	part(m, BALL, V3(14, 5, 12), CFrame.new(0, G + 1.2, 3), STONE_D)
	shards(m, V3(0, G + 22, 2), 10, 7, AM_L, 33)
	T.motes(m, V3(0, G + 12, 4), 8, 8, AM_L, 34, 0.6)
end

function Crystal.plants.PrismFern(m)
	local G = T.mound(m, 9.5, STONE_D, STONE)
	floor(m, G, 1.6, T.WHITE, { rock = STONE, gems = { C(255, 120, 120), C(255, 240, 110), C(100, 190, 255) } })
	local cols = { C(255, 120, 120), C(255, 190, 80), C(255, 240, 110), C(120, 230, 140), C(100, 190, 255), C(190, 130, 255) }
	-- РАДУЖНЫЙ ПАПОРОТНИК: из каменной розетки бьют вайи-дуги со стеклянным
	-- хребтом, парные листочки-перья радуги с прожилкой и бусиной, у корня
	-- каждой вайи улитка-завиток нераскрывшейся молодой вайи; в центре
	-- призма, от неё веер лучей и цветные пятна на камне, над призмой
	-- радуга-арка и парящие осколки
	for i = 1, many(7, 4) do
		local a = i * 0.9 + 0.3
		pebble(m, CFrame.new(math.cos(a) * 6.6, G + 1.2, math.sin(a) * 6.6) * CFrame.Angles(0, -a, 0), 3.6, 2.4, 3, PEB[(i % 3) + 1], STONE_D)
	end
	local n = many(8, 5)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.2
		local d = V3(math.cos(a), 0, math.sin(a))
		local len = 20 + (i % 2) * 4
		local pts = { V3(0, G + 2, 0), d * len * 0.35 + V3(0, G + 12, 0), d * len * 0.7 + V3(0, G + 15, 0), d * len + V3(0, G + 10, 0) }
		for k = 1, 3 do
			local p, q = pts[k], pts[k + 1]
			local rib = T.cyl(m, p, q, 1.2, C(230, 240, 255), 0.4)
			rib.Transparency = 0.2
			local dirv = (q - p).Unit
			local side = V3(-dirv.Z, 0, dirv.X)
			for j = 1, many(5, 3) do
				local at = p:Lerp(q, (j - 0.4) / 5)
				local w = (4.2 - k * 0.8)
				for s = -1, 1, 2 do
					local lf = CFrame.lookAt(at + side * s * w * 1.0, at + side * s * 3 + V3(0, -0.4, 0)) * CFrame.Angles(0, rad(90), 0)
					local col = cols[((k + j + i) % 6) + 1]
					local leaf = part(m, BALL, V3(w * 2, 0.6, w * 0.8), lf, col)
					leaf.Transparency = 0.15
					-- зубчики пера по кромке
					for z = 1, many(3, 1) do
						local lz = part(m, BALL, V3(w * 0.36, 0.42, w * 0.3), lf * CFrame.new((z - 2) * w * 0.55, 0.05, -w * 0.34), col)
						lz.Transparency = 0.15
					end
					local vein = part(m, BALL, V3(w * 1.6, 0.4, w * 0.12), lf * CFrame.new(0, 0.2, 0), T.WHITE)
					vein.Transparency = 0.3
					local bead = part(m, BALL, V3(0.7, 0.7, 0.7), lf * CFrame.new(w * 0.95, 0.1, 0), col, NEON)
					bead.Transparency = 0.2
				end
			end
		end
		local tip = part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(pts[4]), T.WHITE, NEON)
		tip.Transparency = 0.2
		-- молодая вайя-улитка у корня
		if i % 2 == 0 then
			local cf = CFrame.new(d * 4.4 + V3(0, G + 2, 0)) * CFrame.Angles(0, -a, 0)
			T.cyl(m, cf.Position, cf.Position + V3(0, 5, 0), 0.7, C(230, 240, 255), 0.3)
			T.curl(m, cf * CFrame.new(0, 5, 0) * CFrame.Angles(rad(90), 0, 0), 1.9, 1.6, 0.7, cols[(i % 6) + 1], 12)
		end
	end
	-- призма в центре, лучи и цветные пятна
	local pf = CFrame.new(0, G + 2.5, 0)
	prism(m, pf, 3.6, 8, C(240, 246, 255), nil, 0.3, { collar = true })
	for i, col in ipairs(cols) do
		local a = i * 1.05
		local ray = part(m, BLOCK, V3(1.0, 0.3, 7), pf * CFrame.new(0, 4, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -5) * CFrame.Angles(rad(-25), 0, 0), col, NEON)
		ray.Transparency = 0.35
		local spot = part(m, BALL, V3(2.2, 0.3, 3), pf * CFrame.Angles(0, a, 0) * CFrame.new(0, -0.3, -8.4), col, NEON)
		spot.Transparency = 0.45
	end
	-- радуга-арка над призмой: семь полос из бусин
	for b = 1, many(7, 4) do
		local r = 13 - b * 0.9
		local nn = many(11, 7)
		for k = 0, nn do
			local a = math.pi * (k / nn)
			local bd = part(m, BALL, V3(1.5, 1.5, 1.0), CFrame.new(math.cos(a) * r, G + 12 + math.sin(a) * r * 0.75, 0.2), cols[b] or cols[6], NEON)
			bd.Transparency = 0.45
		end
	end
	shards(m, V3(0, G + 22, 0), 8, 7, C(230, 240, 255), 36)
	T.butterfly(m, V3(-9, G + 20, 7), rad(40), C(230, 240, 255), C(190, 130, 255))
	T.butterfly(m, V3(8, G + 15, -6), rad(-30), C(255, 240, 110), C(255, 120, 120))
	T.motes(m, V3(0, G + 12, 0), 10, 10, T.WHITE, 37, 0.55, 0.35)
end

function Crystal.plants.OpalLotus(m)
	local G = T.mound(m, 10, STONE_D, STONE)
	local fire = { C(255, 120, 160), C(120, 220, 255), C(150, 255, 170), C(255, 210, 90), C(200, 150, 255) }
	local WATER, WATER_L = C(120, 200, 240), C(200, 236, 255)
	-- ОПАЛОВЫЙ ЛОТОС: пруд в кольце валунов с водопадиком по камню,
	-- четыре ряда опаловых лепестков с радужными пятнами огня, светящаяся
	-- сердцевина под тремя дугами-нимбами, кувшинки с прожилками, бутоны,
	-- стрекоза, рыбки, круги на воде, столб света в небо
	for i = 1, many(14, 7) do
		local a = i / 14 * math.pi * 2
		local pf = CFrame.new(math.cos(a) * 10.5, G + 1.3, math.sin(a) * 10.5) * CFrame.Angles(0, -a, 0)
		pebble(m, pf, 4.2, 2.8 + (i % 3) * 0.7, 3.4, PEB[(i % 3) + 1], STONE_D)
		if i % 3 == 0 then
			cracks(m, pf, 5, 3.4, 4, 2, nil, 50 + i)
			T.moss(m, pf.Position + V3(0, 1.2, 0), 2.4, CMOSS, CMOSS_L, 60 + i)
		end
		if i % 4 == 1 then
			local gp = part(m, BALL, V3(1.2, 1.2, 1.2), pf * CFrame.new(0, 2, 0), fire[(i % 5) + 1], NEON)
			gp.Transparency = 0.2
		end
	end
	-- каменный уступ с водопадиком в пруд
	local led = CFrame.new(-9.5, G + 5.5, -7.5) * CFrame.Angles(0, rad(38), 0)
	part(m, BALL, V3(9, 7, 7), led, STONE)
	part(m, BALL, V3(6, 2.4, 5), led * CFrame.new(0.4, 3, 1.6), STONE_L)
	for k = 1, many(3, 2) do
		local fl = part(m, BALL, V3(3.4 - k * 0.6, 8 + k, 0.7), led * CFrame.new(0.4 + (k - 2) * 0.5, -3.4, 3.2 + k * 0.25), WATER_L)
		fl.Transparency = 0.35 + k * 0.1
	end
	part(m, BALL, V3(5, 1.2, 4), led * CFrame.new(0.4, -7, 3.6), T.WHITE)
	T.moss(m, (led * CFrame.new(0, 3.4, 1.6)).Position, 3.2, CMOSS, CMOSS_L, 71)
	-- вода и круги
	local w = part(m, CYL, V3(1.2, 21, 21), CFrame.new(0, G + 0.8, 0) * UP, WATER)
	w.Transparency = 0.35
	for k = 1, many(4, 2) do
		local ring = part(m, CYL, V3(0.2, 5 + k * 4, 5 + k * 4), CFrame.new(0, G + 1.45 + k * 0.02, 0) * UP, WATER_L)
		ring.Transparency = 0.4
	end
	-- рыбки
	for k = 1, many(3, 2) do
		local a = k * 2.1 + 0.4
		local fp = CFrame.new(math.cos(a) * 7, G + 1.2, math.sin(a) * 7) * CFrame.Angles(0, -a, 0)
		part(m, BALL, V3(2.2, 0.8, 1.0), fp, fire[(k % 5) + 1])
		part(m, BALL, V3(1.0, 0.7, 0.4), fp * CFrame.new(-1.4, 0, 0) * CFrame.Angles(0, 0, rad(20)), fire[((k + 2) % 5) + 1])
	end
	local face = T.face(V3(0, G + 10, 0), rad(90), rad(14))
	-- чашелистики снизу
	for p = 1, many(7, 4) do
		local pa = (p / 7) * math.pi * 2
		local sp = face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, -2.2, -7.5) * CFrame.Angles(rad(30), 0, 0)
		part(m, BALL, V3(5, 1.0, 13), sp, C(150, 210, 190))
	end
	for row = 0, 3 do
		local np = many(9, 5)
		for p = 1, np do
			local pa = (p / np) * math.pi * 2 + row * 0.38
			local len = 15 - row * 2.6
			local pf = face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, row * 1.5, -(len * 0.42 + 1)) * CFrame.Angles(rad(-4 - row * 20), 0, 0)
			local pet = part(m, BALL, V3(6 - row * 0.9, 1.1, len), pf, C(240, 236, 250))
			pet.Transparency = 0.2
			local vein = part(m, BALL, V3(0.6, 0.8, len * 0.75), pf * CFrame.new(0, 0.3, 0), T.WHITE)
			vein.Transparency = 0.3
			-- опаловые пятна огня по лепестку
			for k = 1, many(4, 2) do
				local f = part(m, BALL, V3(1.5, 0.7, 1.9), pf * CFrame.new(((k % 2 == 0) and 1.2 or -1.2) * (1 - k * 0.12), 0.5, -3.6 + k * 1.7), fire[((p + k + row) % 5) + 1], NEON)
				f.Transparency = 0.3
			end
			-- светлая кромка кончика
			local tipc = part(m, BALL, V3(2.4 - row * 0.3, 0.7, 2.2), pf * CFrame.new(0, 0.1, -len * 0.42), T.WHITE)
			tipc.Transparency = 0.25
		end
	end
	T.cyl(m, V3(0, G + 1.2, 0), V3(0, G + 9.6, 0), 2.4, C(150, 210, 190), 0.6)
	for k = 1, many(5, 2) do
		part(m, BALL, V3(2.8, 0.7, 2.0), CFrame.new(0, G + 2.4 + k * 1.3, 0) * CFrame.Angles(0, k * 1.3, rad(12)), C(130, 196, 176))
	end
	local core = part(m, BALL, V3(6, 4.2, 6), face * CFrame.new(0, 2.8, 0), C(255, 236, 200), NEON)
	core.Transparency = 0.15
	T.glow(core, C(255, 220, 200), 18, 0.8)
	for k = 1, many(14, 7) do
		local a = k / 14 * math.pi * 2
		part(m, BALL, V3(0.9, 0.9, 0.9), face * CFrame.new(math.cos(a) * 3.2, 3.8, math.sin(a) * 3.2), fire[(k % 5) + 1])
		part(m, BALL, V3(0.3, 1.5, 0.3), face * CFrame.new(math.cos(a) * 3.2, 3.0, math.sin(a) * 3.2), C(255, 240, 200))
	end
	-- три дуги-нимба вокруг цветка
	for k = 1, many(3, 2) do
		local nn = many(13, 8)
		for j = 0, nn do
			local a = math.pi * (j / nn)
			local r = 10 + k * 1.6
			local b = part(m, BALL, V3(0.8, 0.8, 0.8), face * CFrame.Angles(0, k * 1.05, 0) * CFrame.new(math.cos(a) * r, math.sin(a) * r * 0.55 + 1, 0), fire[(k % 5) + 1], NEON)
			b.Transparency = 0.35
		end
	end
	-- столб света вверх
	for k = 1, many(3, 2) do
		local bm = part(m, BALL, V3(4.4 - k * 1.1, 7 + k * 3, 4.4 - k * 1.1), face * CFrame.new(0, 5 + k * 5, 0), C(255, 236, 190), NEON)
		bm.Transparency = 0.72 + k * 0.07
	end
	-- кувшинки, капли, два бутона
	for i = 1, many(7, 4) do
		local a = i * 0.9 + 0.5
		local lc = CFrame.new(math.cos(a) * 7, G + 1.6, math.sin(a) * 7) * CFrame.Angles(0, a, 0)
		local lf = part(m, BALL, V3(6, 0.8, 6), lc, C(200, 230, 240))
		lf.Transparency = 0.25
		part(m, BALL, V3(2.4, 0.5, 1.4), lc * CFrame.new(0, 0.1, 2.6), C(170, 214, 228))
		for k = 1, many(4, 2) do
			local vn = part(m, BALL, V3(0.3, 0.5, 2.6), lc * CFrame.Angles(0, k * 0.9, 0) * CFrame.new(0, 0.3, -1.6), T.WHITE)
			vn.Transparency = 0.3
		end
		T.dew(m, lc * CFrame.new(1, 0.3, 0.6), 1.3)
	end
	for _, b in ipairs({ { 7, -4, 5, 0.9 }, { -6.5, 5.5, 4, 0.7 } }) do
		local bud = CFrame.new(b[1], G + b[3], b[2])
		T.cyl(m, V3(b[1], G + 1.6, b[2]), bud.Position, 0.8 * b[4], C(140, 200, 160), 0.4)
		part(m, BALL, V3(3 * b[4], 4.6 * b[4], 3 * b[4]), bud, C(240, 236, 250))
		for k = 1, 3 do
			part(m, BALL, V3(1.1 * b[4], 2.6 * b[4], 0.9 * b[4]), bud * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, -0.6, 1.1 * b[4]) * CFrame.Angles(rad(10), 0, 0), C(180, 220, 200))
		end
		local bt = part(m, BALL, V3(1.3 * b[4], 1.6 * b[4], 1.3 * b[4]), bud * CFrame.new(0, 2.2 * b[4], 0), fire[2], NEON)
		bt.Transparency = 0.25
	end
	T.butterfly(m, V3(-8, G + 16, 7), rad(40), WATER_L, C(200, 150, 255))
	shards(m, V3(0, G + 18, 0), 10, 7, C(230, 220, 255), 34)
	T.motes(m, V3(0, G + 11, 0), 10, 10, C(255, 220, 240), 35, 0.6)
end

function Crystal.plants.DiamondHeart(m)
	local G = T.mound(m, 10, STONE_D, STONE)
	local GOLD, GOLD_L, GOLD_D = C(255, 200, 70), C(255, 230, 140), C(210, 150, 40)
	local DIA, DIA_L, DIA_D = C(150, 212, 245), C(216, 242, 255), C(70, 130, 190)
	floor(m, G, 0.5, T.WHITE, { gems = { QZ_L, T.WHITE, GOLD_L } })
	-- АЛМАЗНОЕ СЕРДЦЕ: гранёное сердце — две доли и остриё, по швам жилы
	-- света, по граням блики; лежит в золотой колыбели из четырёх когтей
	-- на постаменте из кристаллов, вокруг два обруча-орбиты с самоцветами,
	-- лучи из сердца, спутники-осколки, искры
	druse(m, CFrame.new(0, G + 3, 0), 8, 3.6, 8, DIA, DIA_L, 1.0, 41)
	for i = 1, many(10, 5) do
		local a = i * 0.63 + 0.3
		prism(m, CFrame.new(math.cos(a) * 7.5, G + 1, math.sin(a) * 7.5) * CFrame.Angles(0, -a, rad(28)), 1.8, 4 + (i % 3), DIA, nil)
	end
	-- золотая колыбель: чаша и четыре когтя
	local cradle = CFrame.new(0, G + 10, 0)
	part(m, BALL, V3(9, 4.4, 9), cradle, GOLD)
	part(m, BALL, V3(7.4, 2.2, 7.4), cradle * CFrame.new(0, 1.2, 0), GOLD_L)
	T.hoop(m, cradle * CFrame.new(0, 1.9, 0), 4.4, 16, 0.8, GOLD_D)
	for i = 1, 4 do
		local a = i * 1.57 + 0.4
		local p0 = V3(math.cos(a) * 4.2, G + 11.4, math.sin(a) * 4.2)
		local p1 = V3(math.cos(a) * 5.4, G + 15.5, math.sin(a) * 5.4)
		local p2 = V3(math.cos(a) * 3.6, G + 19, math.sin(a) * 3.6)
		T.rope(m, { p0, p1, p2 }, 1.7, 1.1, GOLD, GOLD_L)
		part(m, BALL, V3(1.5, 2.2, 1.5), CFrame.new(p2) * CFrame.Angles(0, -a, rad(-18)), GOLD_L)
		local gem = part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(p0 + V3(0, 0.8, 0)), (i % 2 == 0) and AM or SKY)
		gem.Transparency = 0.1
	end
	-- СЕРДЦЕ: квадрат на угол плюс две гранёные доли — классический
	-- мультяшный силуэт, гранями к зрителю (+Z); поверх меньшая «таблица»
	-- светлее, по швам неоновые жилы, в середине ядро света
	local hc = CFrame.new(0, G + 24, 0)
	local K = 1.7
	local side = 8.4 * K          -- сторона квадрата
	local dd = side / math.sqrt(2) -- полудиагональ: остриё на -dd
	local lr = 4.2 * K            -- радиус доли
	local lx, ly = dd / 2, dd / 2 -- середины верхних сторон квадрата
	local DEP = 7
	local function heartBody(scale, col, dep, alpha, zoff)
		local sc = scale
		local sq = part(m, BLOCK, V3(side * sc, side * sc, dep), hc * CFrame.new(0, 0, zoff) * CFrame.Angles(0, 0, rad(45)), col)
		sq.Transparency = alpha
		for s2 = -1, 1, 2 do
			for k = 0, 2 do
				local lb = part(m, BLOCK, V3(2 * lr * sc, lr * 1.16 * sc, dep), hc * CFrame.new(s2 * lx * sc, ly * sc, zoff) * CFrame.Angles(0, 0, k * math.pi / 3), col)
				lb.Transparency = alpha
			end
		end
	end
	heartBody(1.07, DIA_D, DEP * 0.9, 0, -DEP * 0.12)
	heartBody(1, DIA, DEP, 0.1, 0)
	heartBody(0.66, DIA_L, DEP * 0.5, 0.08, DEP * 0.42)
	heartBody(0.66, DIA_L, DEP * 0.5, 0.08, -DEP * 0.42)
	-- грани-блики на лицевой стороне и жилы по швам
	for s2 = -1, 1, 2 do
		local hl = part(m, BLOCK, V3(lr * 0.5, lr * 1.5, 0.5), hc * CFrame.new(s2 * (lx + lr * 0.5), ly + lr * 0.4, DEP * 0.52) * CFrame.Angles(0, 0, rad(s2 * 28)), T.WHITE)
		hl.Transparency = 0.25
		local v = part(m, BALL, V3(0.7, dd * 1.25, 0.9), hc * CFrame.new(s2 * dd * 0.42, -dd * 0.15, DEP * 0.5) * CFrame.Angles(0, 0, rad(s2 * 38)), DIA_L, NEON)
		v.Transparency = 0.25
		local v2 = part(m, BALL, V3(0.7, lr * 1.2, 0.9), hc * CFrame.new(s2 * lx, ly + lr * 0.7, DEP * 0.5) * CFrame.Angles(0, 0, rad(s2 * 70)), DIA_L, NEON)
		v2.Transparency = 0.3
	end
	-- ложбинка между долями и остриё
	local notch = part(m, BALL, V3(lr * 0.9, lr * 0.7, DEP * 1.02), hc * CFrame.new(0, ly + lr * 0.86, 0), DIA_L)
	notch.Transparency = 0.2
	local tip = part(m, BALL, V3(2.4, 2.4, DEP * 0.9), hc * CFrame.new(0, -dd - 0.4, 0), DIA_L)
	tip.Transparency = 0.1
	local core = part(m, BALL, V3(6, 6, DEP * 0.8), hc * CFrame.new(0, 0.6, 0), T.WHITE, NEON)
	core.Transparency = 0.2
	T.glow(core, C(230, 248, 255), 36, 2.2)
	-- лучи ПОЗАДИ сердца, веером из-за него
	for i = 1, many(10, 5) do
		local a = i / 10 * math.pi * 2
		local ray = part(m, BLOCK, V3(1.2, 0.5, 12 + (i % 3) * 4), hc * CFrame.new(0, 0.6, -DEP * 0.7) * CFrame.Angles(0, 0, -a) * CFrame.new(0, 16 + (i % 3) * 2, 0) * CFrame.Angles(rad(90), 0, 0), DIA_L, NEON)
		ray.Transparency = 0.62
	end
	-- две орбиты с самоцветами
	for k = 1, 2 do
		local of = hc * CFrame.Angles(rad(k * 34 - 17), k * 1.1, 0)
		T.hoop(m, of, 13 + k, 22, 0.7, GOLD_L)
		for j = 1, many(5, 3) do
			local a = j / 5 * math.pi * 2 + k
			local p = part(m, BLOCK, V3(1.4, 2.6, 1.4), of * CFrame.new(math.cos(a) * (13 + k), 0, math.sin(a) * (13 + k)) * CFrame.fromAxisAngle(V3(-1, 0, 1).Unit, math.acos(1 / math.sqrt(3))), DIA)
			p.Transparency = 0.2
		end
	end
	for i = 1, many(10, 5) do
		local a = i * 0.63
		local s = part(m, BALL, V3(0.8, 0.8, 0.8), hc * CFrame.new(math.cos(a) * 10, math.sin(a * 2) * 5, math.sin(a) * 10), T.WHITE, NEON)
		s.Transparency = 0.2
	end
	shards(m, hc.Position + V3(0, 4, 0), 10, 7, T.WHITE, 42)
	T.motes(m, hc.Position, 10, 10, T.WHITE, 43, 0.6)
end

return Crystal
