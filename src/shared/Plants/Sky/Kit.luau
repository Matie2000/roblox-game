--!nonstrict
-- Общие кирпичики набора НЕБЕСНЫХ ОСТРОВОВ (локация 9, сентябрь 2026):
-- облачный клубок, перо, золотой обруч-нимб, капля росы, парящий
-- островок. Всё идёт через Common.part — подъём цвета, CanCollide off,
-- сплюснутые шары мешем, — и через Common.many, чтобы грядочная плотность
-- честно резала повторы. Палитра локации: белый, кремовый, лазурь,
-- золото, пастельная роза и лаванда — константы ниже, чтобы шестнадцать
-- кандидатов не разъехались по оттенкам.
local Common = require(script.Parent.Parent.Common)
local part, tube, limb, many = Common.part, Common.tube, Common.limb, Common.many
local C = Common.C
local BALL, BLOCK = Common.BALL, Common.BLOCK
local GLASS, NEON, SLATE, GRASS = Common.GLASS, Common.NEON, Common.SLATE, Common.GRASS
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new

local Kit = {}

Kit.CLOUD = C(250, 251, 255)
Kit.CLOUD_D = C(206, 216, 236)
Kit.CREAM = C(255, 244, 214)
Kit.AZURE = C(120, 200, 255)
Kit.AZURE_D = C(70, 150, 225)
Kit.GOLD = C(250, 205, 80)
Kit.GOLD_D = C(210, 160, 50)
Kit.ROSE = C(255, 196, 214)
Kit.LAVENDER = C(206, 190, 255)
Kit.STONE = C(172, 166, 164)
Kit.STONE_D = C(118, 112, 118)
Kit.GRASS = C(120, 208, 96)
Kit.GRASS_D = C(88, 170, 78)

-- Высота купола Common.mound на радиусе r: мелочь у подножия кладётся
-- по нему, а не одной высотой (см. Meadow/Kit.domeY).
function Kit.domeY(rx, r)
	local t = math.clamp(r / rx, 0, 1)
	return rx * 0.22 + rx * 0.35 * math.sqrt(1 - t * t)
end

-- ОБЛАЧНЫЙ КЛУБОК: тело, лопасти по кругу и плоское тёмное подбрюшье.
-- Лопасти гуляют по азимуту, высоте и размеру — ровное кольцо шаров
-- читается гроздью винограда, а не облаком. `r` — радиус клубка, `tone` —
-- цвет верха; низ выводится сам (тень в лазурь). Возвращает тело.
function Kit.cloudPuff(m, at, r, tone, seed)
	tone = tone or Kit.CLOUD
	local shade = tone:Lerp(Kit.CLOUD_D, 0.55)
	local rng = Random.new(seed or 11)
	local body = part(m, BALL, V3(r * 2, r * 1.25, r * 1.7), CFrame.new(at), tone, SP)
	local n = many(6, 3)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.35, 0.35)
		local d = r * rng:NextNumber(0.45, 0.7)
		local s = r * rng:NextNumber(0.75, 1.15)
		part(m, BALL, V3(s, s * rng:NextNumber(0.7, 0.95), s * rng:NextNumber(0.8, 1.1)),
			CFrame.new(at + V3(math.cos(a) * d, r * rng:NextNumber(0.05, 0.4), math.sin(a) * d * 0.85)),
			(i % 3 == 0) and tone:Lerp(Kit.CREAM, 0.3) or tone, SP)
	end
	-- макушка чуть светлее и подбрюшье плоское: без него клубок висит
	-- шаром, с ним — лежит облаком
	part(m, BALL, V3(r * 0.9, r * 0.6, r * 0.8), CFrame.new(at + V3(r * 0.1, r * 0.55, -r * 0.1)), tone:Lerp(C(255, 255, 255), 0.5), SP)
	part(m, BALL, V3(r * 1.9, r * 0.5, r * 1.6), CFrame.new(at + V3(0, -r * 0.42, 0)), shade, SP)
	return body
end

-- ПЕРО: стержень по пологой дуге и бородки двумя рядами, зачёсанные
-- к кончику. Бородки — плоские эллипсоиды разной длины: широкие в
-- середине, короткие к основанию и к острию; последние две — в цвет
-- кончика (лазурь), пух у основания. `dir` — куда растёт (единичный
-- не обязателен), `len` — длина, `wid` — полная ширина опахала.
-- Возвращает точку острия.
function Kit.feather(m, base, dir, len, wid, colA, colB, tip, spine)
	wid = wid or len * 0.36
	colA, colB = colA or Kit.CLOUD, colB or Kit.CREAM
	tip, spine = tip or Kit.AZURE, spine or Kit.GOLD_D
	local d = dir.Unit
	-- изгиб в плоскости пера и мировой вертикали; у почти вертикального
	-- пера плоскость берётся по X, иначе провис вырождается в ноль
	local up = V3(0, 1, 0)
	local bendAxis = (up - d * up:Dot(d))
	if bendAxis.Magnitude < 0.2 then
		bendAxis = V3(1, 0, 0) - d * d.X
	end
	bendAxis = bendAxis.Unit
	local side = d:Cross(bendAxis).Unit
	local segs = 5
	local pts = {}
	for i = 0, segs do
		local t = i / segs
		pts[i + 1] = base + d * (t * len) - bendAxis * (t * t * len * 0.14)
	end
	tube(m, pts, wid * 0.13, wid * 0.05, spine, spine, SP)
	-- бородок много и вплотную: при девяти на перо опахало читалось
	-- гребёнкой с просветами
	local n = many(13, 6)
	for i = 1, n do
		local t = 0.16 + 0.82 * (i - 0.5) / n
		-- точка на дуге стержня
		local at = base + d * (t * len) - bendAxis * (t * t * len * 0.14)
		local along = (d - bendAxis * (2 * t * 0.14)).Unit
		-- опахало доходит до острия: с sin(t·π) последние бородки
		-- вырождались в точки, и кончик стержня торчал голым
		local bl = wid * 0.5 * math.sin(t * math.pi * 0.92) ^ 0.5 + wid * 0.06
		local col = (i % 2 == 0) and colA or colB
		if i > n - 2 then
			col = tip
		end
		for s = -1, 1, 2 do
			local bd = (along * 0.62 + side * s).Unit
			local mid = at + bd * (bl * 0.5)
			part(m, BALL, V3(bl * 0.5, wid * 0.045 + 0.12, bl),
				CFrame.lookAt(mid, at + bd * bl), col, SP)
		end
	end
	-- пух у основания: три короткие мягкие бородки
	for i = 1, many(3, 2) do
		local a = (i - 2) * 0.5
		local bd = (d * 0.3 + side * math.sin(a) + bendAxis * math.cos(a) * 0.4).Unit
		limb(m, base + d * (len * 0.06), base + d * (len * 0.06) + bd * (wid * 0.22), wid * 0.05 + 0.1, colB, SP)
	end
	return pts[#pts]
end

-- ЗОЛОТОЙ ОБРУЧ (нимб): трубка по кольцу радиуса r толщиной w. Лежит
-- в плоскости XZ (горизонтально над кроной); `rot` — CFrame-поворот,
-- если обруч нужен наклонный. Цилиндр — сплошной ДИСК, обруч только так
-- (правило из Secrets: три «кольца» оказались тарелками). Материал по
-- умолчанию неон — нимб светится.
function Kit.haloRing(m, at, r, w, color, mat, rot)
	color = color or Kit.GOLD
	local n = many(28, 12)
	local pts = {}
	for i = 0, n do
		local a = (i / n) * math.pi * 2
		local p = V3(math.cos(a) * r, 0, math.sin(a) * r)
		if rot then
			p = rot:VectorToWorldSpace(p)
		end
		pts[i + 1] = at + p
	end
	tube(m, pts, w, w, color, color, mat or NEON)
end

-- КАПЛЯ РОСЫ: стеклянный шар, внутри белёсое ядро и блик на плече —
-- без блика стекло читается серым мячиком. `r` — радиус.
function Kit.dewDrop(m, at, r, tone)
	tone = tone or C(200, 236, 255)
	local drop = part(m, BALL, V3(r * 2, r * 2, r * 2), CFrame.new(at), tone, GLASS)
	drop.Transparency, drop.Reflectance = 0.3, 0.1
	local core = part(m, BALL, V3(r * 1.1, r * 1.1, r * 1.1), CFrame.new(at + V3(0, -r * 0.1, 0)), C(236, 250, 255), SP)
	core.Transparency = 0.55
	part(m, BALL, V3(r * 0.55, r * 0.34, r * 0.4),
		CFrame.new(at + V3(-r * 0.36, r * 0.5, -r * 0.42)) * CFrame.Angles(0, 0, math.rad(35)), C(255, 255, 255), SP)
	return drop
end

-- ПАРЯЩИЙ ОСТРОВОК: камень-капля снизу, угловатые глыбы по кромке
-- (угловатость естественна для скалы — исключение, как огранка
-- кристалла), травяная шапка сверху. `rx` — полуширина, `ry` — высота
-- камня вниз от шапки. Возвращает Y верха травы: на него сажают всё,
-- что растёт на островке.
function Kit.islet(m, at, rx, ry, stone, stoneD, grass, seed)
	stone, stoneD, grass = stone or Kit.STONE, stoneD or Kit.STONE_D, grass or Kit.GRASS
	local rng = Random.new(seed or 5)
	local topY = at.Y + ry * 0.14
	-- тело камня макушкой НИЖЕ травяной шапки: при центре −0.45 ry его
	-- верх (+0.25 ry) торчал белым овалом сквозь траву
	part(m, BALL, V3(rx * 2, ry * 1.4, rx * 1.8), CFrame.new(at + V3(0, -ry * 0.62, 0)), stone, SLATE)
	part(m, BALL, V3(rx * 1.1, ry * 1.1, rx * 1.0), CFrame.new(at + V3(rx * 0.1, -ry * 1.05, -rx * 0.05)), stoneD, SLATE)
	local n = many(6, 3)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local d = rx * rng:NextNumber(0.55, 0.82)
		local s = rx * rng:NextNumber(0.22, 0.4)
		part(m, BLOCK, V3(s, s * rng:NextNumber(0.9, 1.6), s * 0.8),
			CFrame.new(at + V3(math.cos(a) * d, -ry * rng:NextNumber(0.15, 0.5), math.sin(a) * d * 0.9))
				* CFrame.Angles(rng:NextNumber(-0.5, 0.5), a, rng:NextNumber(-0.4, 0.4)),
			(i % 2 == 0) and stone or stoneD, SLATE)
	end
	-- шапка: трава эллипсоидом чуть шире камня, край свисает
	part(m, BALL, V3(rx * 2.06, ry * 0.3, rx * 1.86), CFrame.new(at), grass, GRASS)
	part(m, BALL, V3(rx * 1.5, ry * 0.26, rx * 1.3), CFrame.new(at + V3(-rx * 0.1, ry * 0.02, rx * 0.08)), Kit.GRASS_D:Lerp(grass, 0.5), GRASS)
	return topY
end

----------------------------------------------------------------
-- МУЛЬТЯШНЫЙ ПРОХОД (22 сентября 2026): кирпичики поверх Toon для восьми
-- растений неба. Прежние (cloudPuff, feather, haloRing, dewDrop, islet)
-- остаются — их читают SkySecrets и кандидаты в tools/plant-candidates/Sky.
----------------------------------------------------------------
local T = require(script.Parent.Parent.Toon)
local CYL = Common.CYL
local rad = math.rad

Kit.MINT, Kit.MINT_D = C(138, 222, 156), C(110, 196, 130)
Kit.PEB = { C(232, 228, 220), C(200, 196, 190), C(172, 166, 164) }

-- ОБЛАЧКО мультяшное: три-пять наложенных шаров с плоским низом-тенью
function Kit.puff(m, at, r, seed, tone)
	tone = tone or Kit.CLOUD
	local rng = Random.new(seed or 4)
	part(m, BALL, V3(r * 2.2, r * 1.2, r * 1.8), CFrame.new(at), tone, SP)
	for i = 1, many(4, 3) do
		local a = i * 1.57 + rng:NextNumber(-0.4, 0.4)
		local d = r * rng:NextNumber(0.5, 0.8)
		local s = r * rng:NextNumber(0.8, 1.2)
		part(m, BALL, V3(s, s * 0.85, s * 0.9), CFrame.new(at + V3(math.cos(a) * d, r * rng:NextNumber(0.1, 0.4), math.sin(a) * d * 0.8)), tone, SP)
	end
	part(m, BALL, V3(r * 2.0, r * 0.5, r * 1.6), CFrame.new(at - V3(0, r * 0.4, 0)), Kit.CLOUD_D, SP)
	part(m, BALL, V3(r * 0.7, r * 0.5, r * 0.6), CFrame.new(at + V3(r * 0.2, r * 0.6, -r * 0.2)), C(255, 255, 255), SP)
end

-- ЗАВИТОК ВЕТРА: спираль из белых полупрозрачных штрихов
function Kit.wind(m, at, s, yaw, seed)
	local cf = CFrame.new(at) * CFrame.Angles(0, yaw or 0, 0)
	local last
	for i = 0, many(9, 5) do
		local t = i / 9
		local a = t * math.pi * 2.4
		local r = s * (1 - t * 0.5)
		local p = cf * CFrame.new(t * s * 3, math.sin(a) * r, math.cos(a) * r * 0.4)
		if last then
			local w = T.cyl(m, last.Position, p.Position, 0.5 * (1 - t * 0.5) + 0.2, C(255, 255, 255), 0.2)
			w.Transparency = 0.35
		end
		last = p
	end
	local hd = part(m, BALL, V3(0.9, 0.9, 0.9), last, C(255, 255, 255), SP)
	hd.Transparency = 0.3
	local _ = seed
end

-- РАДУГА-ДУГА: семь полос по дуге в раме cf (плоскость XY рамы)
function Kit.rainbow(m, cf, r, n)
	local cols = { C(255, 90, 90), C(255, 170, 60), C(255, 240, 90), C(90, 220, 120), C(80, 170, 255), C(120, 100, 240), C(200, 120, 240) }
	local nn = many(n or 9, 5)
	for k, col in ipairs(cols) do
		local rr = r - (k - 1) * 0.9
		local last
		for i = 0, nn do
			local a = i / nn * math.pi
			local p = cf * CFrame.new(math.cos(a) * rr, math.sin(a) * rr, 0)
			if last then
				local seg = part(m, CYL, V3((p.Position - last.Position).Magnitude + 0.3, 0.9, 0.9), CFrame.lookAt(last.Position:Lerp(p.Position, 0.5), p.Position) * CFrame.Angles(0, rad(90), 0), col, SP)
				seg.Transparency = 0.15
			end
			last = p
		end
	end
end

-- ПОДНОЖИЕ НЕБА: мятная трава пучками, облачка у земли, белые камешки,
-- росинки, цветочки-точки, золотые мотыльки света
function Kit.floor(m, G, seed, opts)
	opts = opts or {}
	T.tufts(m, G, 4, 6.5, 8.5, Kit.MINT_D, Kit.GRASS, seed)
	T.pebbles(m, G, 5, 6.5, 8.6, Kit.PEB, seed + 0.5)
	for i = 1, many(3, 2) do
		local a = seed + i * 2.1
		Kit.puff(m, V3(math.cos(a) * 7.6, G + 1.2, math.sin(a) * 7.6), 1.8 + (i % 2) * 0.5, seed * 10 + i)
	end
	for i = 1, many(3, 2) do
		local a = seed + 0.5 + i * 2.4
		T.dew(m, CFrame.new(math.cos(a) * 5.4, G + 0.5, math.sin(a) * 5.4), 1.1)
	end
	T.scatter(m, G, 6, 4.5, 8.4, function(at, _, i)
		local col = (i % 3 == 0) and Kit.ROSE or ((i % 3 == 1) and Kit.LAVENDER or Kit.GOLD)
		part(m, BALL, V3(0.5, 2.0, 0.5), CFrame.new(at + V3(0, 0.9, 0)), Kit.GRASS_D, SP)
		part(m, BALL, V3(1.2, 0.8, 1.2), CFrame.new(at + V3(0, 2.0, 0)), col, SP)
		part(m, BALL, V3(0.5, 0.4, 0.5), CFrame.new(at + V3(0, 2.4, 0)), Kit.CREAM, SP)
	end, seed + 1.3)
	T.motes(m, V3(0, G + 8, 0), opts.motes or 6, 9, Kit.GOLD, seed * 7, 0.55, 0.3)
	if opts.wind ~= false then
		Kit.wind(m, V3(-8, G + 6, 4), 1.6, seed, seed)
	end
end

-- пятачок семечка неба: мятная плитка, облачко, росинка
function Kit.seedPad(m)
	T.seedPad(m, Kit.MINT, Kit.MINT_D, 12)
	Kit.puff(m, V3(4.2, 1.6, -3.4), 1.4, 3)
	T.dew(m, CFrame.new(-4, 0.8, 3.4), 1.0)
end

-- НАРЯД ДЕРЕВА НЕБА (27 сентября 2026; владелец: «в последней локации мало
-- деталей у деревьев»). Общий слой для четырёх деревьев неба поверх их
-- ствола и кроны: кора гребнями по поясам, сучки, дупло со светом лицом
-- к зрителю, лента по стволу, скворечник; по кроне — пучки листьев
-- (leaf) или облачные бугры (cloud), блики сверху и тень снизу, нити
-- с цветами и бусиной, колокольчики, облачка у кроны; у комля облачный
-- мох, трава и цветы. o: G, base, H, d, cc, skin, bark{col,colD,colL},
-- kind ("leaf"|"cloud"), leaf{A,B,V}, cloud{A,B}, hi, lo, bloom{A,B},
-- metal, ribbon, house, roof, drift (V3), seed
function Kit.dressTree(m, o)
	local seed = o.seed or 5
	local r = Random.new(math.floor(seed * 1000))
	local base, H, d, G = o.base, o.H, o.d, o.G
	local bark = o.bark
	local metal = o.metal or Kit.GOLD
	local function onTrunk(t, th, rr)
		return T.surf(base * CFrame.new(0, H * t, 0), d * (rr or 0.5), 0, th)
	end
	-- кора: продольные гребни поясами
	local bands = 5
	for j = 1, bands do
		local F = base * CFrame.new(0, H * (0.08 + 0.84 * (j - 0.5) / bands), 0)
		local bl = H / bands
		local np = many(7, 4)
		for k = 1, np do
			local th = k / np * math.pi * 2 + j * 0.62
			local hj = ((k * 7 + j * 3) % 5 - 2) * bl * 0.06
			part(m, BALL, V3(d * 0.14, bl * (1.0 + (k % 3) * 0.16), d * 0.15), T.surf(F, d * 0.475, hj, th), (k % 3 == 0) and bark.colL or bark.colD, SP)
		end
	end
	-- сучки
	for k = 1, 2 do
		local th = rad(20 + k * 140)
		part(m, BALL, V3(d * 0.3, d * 0.34, d * 0.34), onTrunk(0.3 + k * 0.22, th, 0.44), bark.colD, SP)
		part(m, BALL, V3(d * 0.12, d * 0.14, d * 0.14), onTrunk(0.3 + k * 0.22, th, 0.58), T.INK, SP)
	end
	-- дупло лицом к зрителю, в нём тёплый свет
	local hf = onTrunk(0.26, rad(70), 0.42)
	part(m, BALL, V3(d * 0.22, d * 0.5, d * 0.34), hf, C(70, 58, 84), SP)
	local gl = part(m, BALL, V3(d * 0.12, d * 0.3, d * 0.2), hf * CFrame.new(d * 0.06, -d * 0.04, 0), o.glow or Kit.GOLD, NEON)
	gl.Transparency = 0.25
	for k = 0, 3 do
		local a = k * math.pi / 2
		part(m, BALL, V3(d * 0.2, d * (0.3 - (k % 2) * 0.18), d * (0.12 + (k % 2) * 0.16)), T.surf(base * CFrame.new(0, H * 0.26 + math.sin(a) * d * 0.25, 0), d * 0.46, 0, rad(70) + math.cos(a) * 0.34), bark.colL, SP)
	end
	-- лента по стволу спиралью
	if o.ribbon then
		local n = many(12, 8)
		local pts = {}
		for i = 0, n do
			local t = i / n
			local th = t * math.pi * 3 + 0.5
			pts[#pts + 1] = (base * CFrame.new(math.cos(th) * d * 0.53, H * (0.14 + t * 0.66), math.sin(th) * d * 0.53)).Position
		end
		T.rope(m, pts, 0.8, 0.8, o.ribbon, o.ribbon2 or o.ribbon)
	end
	-- скворечник на стволе
	if o.house ~= false then
		local hb = onTrunk(0.62, rad(118), 0.5) * CFrame.new(2.0, 0, 0)
		part(m, BLOCK, V3(3.2, 3.6, 3.2), hb, o.houseCol or Kit.CREAM, SP)
		for s = -1, 1, 2 do
			part(m, BLOCK, V3(4.0, 0.5, 2.6), hb * CFrame.new(0, 2.3, s * 0.95) * CFrame.Angles(s * rad(40), 0, 0), o.roof or metal, SP)
		end
		part(m, BALL, V3(0.4, 1.2, 1.2), hb * CFrame.new(1.62, 0.3, 0), T.INK, SP)
		part(m, CYL, V3(1.2, 0.3, 0.3), hb * CFrame.new(2.1, -0.7, 0), bark.colD, SP)
		part(m, BLOCK, V3(2.2, 0.6, 1.0), hb * CFrame.new(-1.2, -1.9, 0), bark.colD, SP)
		part(m, BALL, V3(0.3, 0.7, 0.7), hb * CFrame.new(1.62, 1.3, 0), o.roof or metal, SP)
	end
	-- облачный мох у комля, трава и цветы
	for k = 1, 2 do
		local a = rad(60 + k * 150)
		Kit.puff(m, base.Position + V3(math.cos(a) * d * 0.62, 1.4, math.sin(a) * d * 0.62), 1.3, math.floor(seed * 30) + k)
	end
	T.grassRing(m, G, 6, 4.5, 7.5, Kit.MINT_D, Kit.GRASS, seed + 0.3)
	local bloom = o.bloom or { Kit.ROSE, Kit.LAVENDER }
	T.scatter(m, G, 7, 5.0, 8.2, function(at, a, i)
		local h = 1.8 + (i % 3) * 0.6
		part(m, BALL, V3(0.4, h, 0.4), CFrame.new(at + V3(0, h / 2, 0)), Kit.GRASS_D, SP)
		local col = (i % 2 == 0) and bloom[1] or (bloom[2] or bloom[1])
		T.flower(m, T.face(at + V3(0, h, 0), a, rad(30)), 5, 1.1, 0.8, col, col:Lerp(C(255, 255, 255), 0.35), 0.7, Kit.GOLD, 10)
	end, seed + 2.2)
	-- КРОНА
	local cc, skin = o.cc, o.skin
	if o.kind == "cloud" then
		local cl = o.cloud or { Kit.CLOUD, C(255, 255, 255) }
		for i = 1, many(28, 15) do
			local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.2, 1.25)
			local dir = T.dir(a, e)
			local at = cc + dir * (skin(dir) - 0.7)
			local sz = 3 + r:NextNumber(0, 2.4)
			part(m, BALL, V3(sz, sz * 0.7, sz * 0.9), T.faceAlong(at, dir) * CFrame.Angles(0, r:NextNumber(0, 3), 0), (i % 2 == 0) and cl[1] or cl[2], SP)
			if i % 4 == 0 then
				part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(at + dir * (sz * 0.35 + 0.2)), metal, SP)
			end
		end
	else
		local lf = o.leaf
		local drift = o.drift or V3()
		for i = 1, many(o.sprays or 24, 13) do
			local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.3, 1.15)
			local dir = T.dir(a, e)
			local tang = V3(-math.sin(a), 0, math.cos(a)) * r:NextNumber(-0.6, 0.6)
			local sd = (dir * 0.75 + tang + V3(0, -0.25, 0) + drift * 0.4).Unit
			local at = cc + dir * (skin(dir) - 1.3)
			T.spray(m, at, sd, 4, o.leafLen or 4.8, o.leafWid or 2.3, lf.A, lf.B, lf.V, i * 7 + math.floor(seed * 10))
		end
	end
	-- блики сверху, тень снизу
	for k = 1, many(5, 3) do
		local dir = T.dir(k * 2.3 + seed, 0.7 + (k % 3) * 0.2)
		local at = cc + dir * (skin(dir) - 0.5)
		part(m, BALL, V3(9 - k, 2.2, 7 - k * 0.6), T.faceAlong(at, dir), o.hi, SP)
	end
	for k = 1, many(4, 2) do
		local dir = T.dir(k * 1.9 + 0.7 + seed, -0.45)
		local at = cc + dir * (skin(dir) - 0.5)
		part(m, BALL, V3(10, 2.4, 8), T.faceAlong(at, dir), o.lo, SP)
	end
	-- нити с цветами и бусиной на конце
	local ns = many(o.strands or 9, 5)
	local drift = o.drift or V3()
	for k = 1, ns do
		local a = k / ns * math.pi * 2 + seed
		local dir = T.dir(a, -0.25 - (k % 3) * 0.1)
		local from = cc + dir * (skin(dir) - 1.0)
		local len = 7 + (k % 3) * 3
		local p1 = from + V3(dir.X * 1.2, -len * 0.5, dir.Z * 1.2) + drift * 1.2
		local p2 = from + V3(dir.X * 1.6, -len, dir.Z * 1.6) + drift * 2.6
		T.rope(m, { from, p1, p2 }, 0.35, 0.3, o.vine or Kit.GRASS_D, o.vine or Kit.GRASS_D)
		for q = 1, 3 do
			local t = q / 3.5
			local p = (t < 0.5) and from:Lerp(p1, t * 2) or p1:Lerp(p2, t * 2 - 1)
			part(m, BALL, V3(1.3, 1.1, 1.3), CFrame.new(p), (q % 2 == 0) and bloom[1] or (bloom[2] or bloom[1]), SP)
		end
		part(m, BALL, V3(1.1, 1.1, 1.1), CFrame.new(p2 - V3(0, 0.4, 0)), metal, SP)
	end
	-- колокольчики на нитях
	for k = 1, 2 do
		local dir = T.dir(k * 3.1 + 1.2 + seed, -0.15)
		local from = cc + dir * (skin(dir) - 0.8)
		local bell = from + V3(dir.X * 1.5, -6.5, dir.Z * 1.5)
		T.rod(m, from, bell + V3(0, 1.4, 0), 0.25, C(236, 236, 244))
		part(m, BALL, V3(2.4, 2.2, 2.4), CFrame.new(bell + V3(0, 0.4, 0)), metal, SP)
		part(m, CYL, V3(0.5, 2.8, 2.8), CFrame.new(bell - V3(0, 0.5, 0)) * CFrame.Angles(0, 0, rad(90)), metal:Lerp(C(120, 90, 40), 0.2), SP)
		part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(bell - V3(0, 1.1, 0)), C(255, 250, 230), SP)
		part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(bell + V3(0, 1.7, 0)), metal, SP)
	end
	-- облачка у кроны
	for k = 1, many(3, 2) do
		local dir = T.dir(k * 2.1 + seed * 1.3, -0.05 + (k % 2) * 0.15)
		local at = cc + dir * (skin(dir) + 1.4)
		Kit.puff(m, at, 2.4 + (k % 2) * 0.6, math.floor(seed * 20) + k)
	end
end

return Kit
