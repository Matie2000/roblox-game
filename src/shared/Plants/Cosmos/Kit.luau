--!nonstrict
-- КОСМОС · кирпичики набора поверх Toon (22 сентября 2026, мультяшный
-- проход): пыльная земля с кратерами и жилами света, звёзды, полумесяцы,
-- планеты с кольцами, орбиты, созвездия. Палитра: тёмно-лиловая пыль,
-- бирюзовое свечение, звёздно-кремовый.
local T = require(script.Parent.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL, BLOCK, CYL = T.BALL, T.BLOCK, T.CYL
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local K = {}
K.DUST, K.DUST_D, K.DUST_L = C(70, 62, 110), C(50, 44, 84), C(96, 88, 140)
K.ROCK, K.ROCK_D, K.ROCK_L = C(120, 110, 160), C(96, 88, 130), C(150, 140, 190)
K.GL, K.STAR, K.MAG = C(120, 240, 255), C(255, 240, 160), C(240, 110, 220)
K.PEB = { K.ROCK, K.ROCK_D, K.ROCK_L }
-- Палитра прежнего кита (19 сентября 2026) — её по-прежнему читают
-- CosmosSecrets и кандидаты в tools/plant-candidates/Cosmos:
K.CYAN, K.MAGENTA, K.VIOLET, K.VIOLET_L = C(120, 240, 255), C(240, 110, 220), C(140, 90, 220), C(190, 150, 250)
K.INK, K.INK_L, K.IRON, K.OBSIDIAN = C(26, 24, 46), C(46, 44, 76), C(90, 92, 110), C(40, 36, 52)
K.STAR_W = C(255, 255, 255)

-- кратер: обод из комьев, чаша тёмнее, крошка внутри. Старая подпись
-- (m, at, r, rimCol, floorCol, seed) — радиус и семя шестым аргументом —
-- принимается тоже (CosmosSecrets, кандидаты).
function K.crater(m, at, d, col, colD, seed)
	if type(seed) == "number" then
		d, col, colD = d * 2, col, colD
	end
	part(m, BALL, V3(d, d * 0.18, d), CFrame.new(at + V3(0, d * 0.04, 0)), colD or K.DUST_D)
	part(m, BALL, V3(d * 0.6, d * 0.1, d * 0.6), CFrame.new(at + V3(0, d * 0.02, 0)), K.DUST)
	local n = many(8, 4)
	for k = 1, n do
		local a = k / n * math.pi * 2 + d
		part(m, BALL, V3(d * 0.28, d * 0.12, d * 0.22), CFrame.new(at + V3(math.cos(a) * d * 0.48, d * 0.08, math.sin(a) * d * 0.48)) * CFrame.Angles(0, -a, 0), (k % 2 == 0) and (col or K.ROCK) or K.ROCK_L)
	end
	part(m, BALL, V3(d * 0.14, d * 0.1, d * 0.14), CFrame.new(at + V3(d * 0.1, d * 0.06, -d * 0.08)), K.ROCK_L)
end

-- звезда из n лучей-брусков с ядром
function K.star(m, at, s, col, n, rot)
	n = n or 4
	local cf = CFrame.new(at) * (rot or CFrame.new())
	for k = 0, n - 1 do
		part(m, BLOCK, V3(0.9 * s, 5 * s, 0.9 * s), cf * CFrame.Angles(0, 0, k * math.pi / n), col, NEON)
	end
	part(m, BALL, V3(2.2 * s, 2.2 * s, 2.2 * s), cf, T.WHITE, NEON)
end

-- полумесяц-лист: два эллипсоида, светящаяся кромка
function K.crescent(m, cf, s, col, colD, glow)
	part(m, BALL, V3(3.2 * s, 5 * s, 0.8), cf, col)
	part(m, BALL, V3(2.6 * s, 4.2 * s, 1.0), cf * CFrame.new(1.2 * s, 0.2, 0), colD or K.DUST)
	local g = part(m, BALL, V3(0.6, 5.2 * s, 0.9), cf * CFrame.new(-1.4 * s, 0, 0), glow or K.GL, NEON)
	g.Transparency = 0.2
end

-- планета: шар, полосы по широтам, пятно-блик, кольцо, луны
function K.planet(m, at, d, cols, ring, moons)
	part(m, BALL, V3(d, d, d), CFrame.new(at), cols[1])
	part(m, BALL, V3(d * 0.5, d * 0.28, d * 0.5), CFrame.new(at + V3(-d * 0.2, d * 0.3, -d * 0.2)), cols[2])
	for k = 1, 2 do
		part(m, BALL, V3(d * 0.9, d * 0.14, d * 0.9), CFrame.new(at + V3(0, d * (k * 0.22 - 0.35), 0)), cols[2])
	end
	part(m, BALL, V3(d * 0.3, d * 0.2, d * 0.3), CFrame.new(at + V3(d * 0.3, -d * 0.1, d * 0.3)), cols[2])
	if ring then
		local r = part(m, CYL, V3(0.4, d * 2.0, d * 2.0), CFrame.new(at) * CFrame.Angles(rad(20), 0, rad(90)), C(255, 230, 170))
		r.Transparency = 0.25
		local r2 = part(m, CYL, V3(0.3, d * 1.5, d * 1.5), CFrame.new(at) * CFrame.Angles(rad(20), 0, rad(90)), C(255, 200, 120))
		r2.Transparency = 0.15
	end
	for k = 1, (moons or 0) do
		part(m, BALL, V3(d * 0.25, d * 0.25, d * 0.25), CFrame.new(at + V3(math.cos(k * 2.1) * d * 0.85, d * 0.3 * k, math.sin(k * 2.1) * d * 0.85)), C(220, 220, 230))
		part(m, BALL, V3(d * 0.08, d * 0.05, d * 0.08), CFrame.new(at + V3(math.cos(k * 2.1) * d * 0.85 + d * 0.06, d * 0.3 * k + d * 0.09, math.sin(k * 2.1) * d * 0.85)), C(180, 180, 200))
	end
end

-- орбита: тонкий обруч из шаров в раме cf (плоскость XZ). Старая подпись
-- (m, center, radius, rot, col, thickness) отдаёт раму rot.
function K.orbit(m, cf, r, n, col, d)
	if typeof(cf) == "Vector3" then
		local center, rot, colOld, thick = cf, n, col, d
		T.hoop(m, CFrame.new(center) * rot, r, 28, (thick or 0.3) * 2, colOld or K.ROCK_L)
		return rot
	end
	T.hoop(m, cf, r, n or 24, d or 0.5, col or K.ROCK_L)
end

-- ПРЕЖНИЙ КИТ: стекло, осколок обсидиана, призма (нужны CosmosSecrets)
function K.glassy(p, alpha)
	p.Transparency = alpha or 0.3
	return p
end

function K.shard(m, at, len, wid, col, glow, rot, seed)
	local rng = Random.new(seed or 1)
	local cf = CFrame.new(at) * (rot or CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)))
	part(m, BLOCK, V3(wid, len, wid * 0.6), cf, col or K.OBSIDIAN)
	part(m, BLOCK, V3(wid * 0.7, len * 0.5, wid * 0.7), cf * CFrame.new(0, len * 0.6, 0) * CFrame.Angles(0, rad(45), 0), col or K.OBSIDIAN)
	if glow then
		local g = part(m, BALL, V3(wid * 0.25, len * 0.7, wid * 0.25), cf * CFrame.new(0, 0, wid * 0.32), glow, NEON)
		g.Transparency = 0.15
	end
end

function K.prism(m, cf, w, h, col, glow, alpha)
	for k = 0, 2 do
		local p = part(m, BLOCK, V3(w, h, w * 0.58), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, k * math.pi / 3, 0), col)
		p.Transparency = alpha or 0.2
	end
	part(m, BALL, V3(w * 0.9, w * 0.9, w * 0.9), cf * CFrame.new(0, h, 0), col)
	if glow then
		local g = part(m, CYL, V3(h * 0.7, w * 0.28, w * 0.28), cf * CFrame.new(0, h * 0.5, 0) * CFrame.Angles(0, 0, rad(90)), glow, NEON)
		g.Transparency = 0.1
	end
end

-- созвездие: точки и линии между ними
function K.constellation(m, pts, col, s)
	s = s or 1
	for i = 1, #pts do
		part(m, BALL, V3(1.4 * s, 1.4 * s, 1.4 * s), CFrame.new(pts[i]), col or T.WHITE, NEON)
		if i < #pts then
			local l = T.cyl(m, pts[i], pts[i + 1], 0.3 * s, col or T.WHITE, 0, NEON)
			l.Transparency = 0.3
		end
	end
end

-- жилы света по земле от центра
function K.veins(m, G, n, r0, r1, col, seed)
	local rng = Random.new(seed or 2)
	for i = 1, many(n, math.floor(n * 0.5)) do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local r = rng:NextNumber(r0, r1)
		local p0 = V3(math.cos(a) * r0 * 0.5, G + 0.3, math.sin(a) * r0 * 0.5)
		local p1 = V3(math.cos(a + 0.2) * r * 0.6, G + 0.3, math.sin(a + 0.2) * r * 0.6)
		local p2 = V3(math.cos(a) * r, G + 0.3, math.sin(a) * r)
		local v1 = T.cyl(m, p0, p1, 0.5, col, 0.2, NEON)
		local v2 = T.cyl(m, p1, p2, 0.35, col, 0.2, NEON)
		v1.Transparency, v2.Transparency = 0.25, 0.3
		local k = part(m, BALL, V3(1.0, 0.6, 1.0), CFrame.new(p2 + V3(0, 0.1, 0)), col, NEON)
		k.Transparency = 0.2
	end
end

-- звёздная крошка по земле: мелкие светящиеся точки
function K.stardust(m, G, n, r0, r1, col, seed)
	T.scatter(m, G, n, r0, r1, function(at, _, i)
		local d = 0.5 + (i % 3) * 0.2
		local p = part(m, BALL, V3(d, d * 0.5, d), CFrame.new(at + V3(0, 0.25, 0)), col or T.WHITE, NEON)
		p.Transparency = 0.15
	end, seed)
end

-- росток-звёздочка: три лучика из пыли
function K.sprout(m, at, s, col)
	for k = 1, 3 do
		local a = k * 2.1 + s
		part(m, BALL, V3(0.5 * s, 2.6 * s, 0.5 * s), CFrame.new(at + V3(math.cos(a) * 0.5 * s, 1.2 * s, math.sin(a) * 0.5 * s)) * CFrame.Angles(0, -a, rad(18)), col)
		part(m, BALL, V3(0.7 * s, 0.7 * s, 0.7 * s), CFrame.new(at + V3(math.cos(a) * 0.9 * s, 2.4 * s, math.sin(a) * 0.9 * s)), T.WHITE, NEON)
	end
end

-- подножие: кратеры, пыльные наносы, камешки, жилы света, крошка,
-- ростки-звёздочки, светляки в воздухе
function K.floor(m, G, seed, opts)
	opts = opts or {}
	local rng = Random.new(seed * 100)
	for i = 1, many(3, 2) do
		local a = seed + i * 2.1
		K.crater(m, V3(math.cos(a) * 6.8, G, math.sin(a) * 6.8), 4 + rng:NextNumber(0, 2.4))
	end
	for i = 1, many(3, 2) do
		local a = seed + 1 + i * 2.1
		part(m, BALL, V3(5, 1.2, 3.6), CFrame.new(math.cos(a) * 5.6, G + 0.3, math.sin(a) * 5.6) * CFrame.Angles(0, -a + i, 0), K.DUST_L)
	end
	T.pebbles(m, G, 6, 6.5, 8.6, K.PEB, seed + 0.4)
	K.veins(m, G, 6, 3, 8.4, opts.glow or K.GL, seed * 3)
	K.stardust(m, G, 8, 4.5, 8.6, opts.dust or T.WHITE, seed + 1.7)
	for i = 1, many(3, 2) do
		local a = seed + 0.4 + i * 2.2
		K.sprout(m, V3(math.cos(a) * 7.4, G, math.sin(a) * 7.4), 0.9 + (i % 2) * 0.3, opts.sproutCol or C(80, 150, 200))
	end
	T.motes(m, V3(0, G + 8, 0), opts.motes or 8, 9, opts.glow or K.GL, seed * 7, 0.6, 0.3)
end

-- пятачок семечка с кратером и крошкой
function K.seedPad(m)
	T.seedPad(m, K.DUST, K.DUST_D, 12)
	K.crater(m, V3(3.6, 0.7, -3.2), 3.2)
	K.stardust(m, 0.6, 5, 4.2, 5.6, T.WHITE, 1.3)
end

return K
