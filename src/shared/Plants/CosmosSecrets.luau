--!nonstrict
-- СЕКРЕТЫ КОСМОСА (локация 10) — четыре кандидата, владелец выбирает два
-- (docs/sky-cosmos.md): Орбитальная станция, Сад под тарелкой, Червоточина,
-- Святилище астронавта. Устройство — как у Plants/Secrets и SkySecrets:
-- `list` из записей { id, name, build }, растение — СЮЖЕТ (одна крупная
-- масса и обязательно что-то в воздухе, 900–1600 деталей), семечко одно
-- на локацию — `CosmosSecrets.seed`. В реестр не вписано, пока владелец
-- не выбрал.
--
-- Что построено (сентябрь 2026), у каждого ОДНА лампа и Beam-элементы;
-- это биом 10, свечение материалом положено широко:
-- • Орбитальная станция — хаб-барабан с окнами и стеклянной купольной
--   рубкой (лампа) стоит на четырёх посадочных опорах на площадке с
--   неоновой разметкой; вокруг хаба ТОР-обиталище на спицах с поручнем и
--   окнами, крылья солнечных панелей на фермах, тарелка связи с лучом
--   в небо (Beam), красный маяк на мачте; в воздухе: шаттл подходит к
--   стыковочному узлу на факелах (Beam), астронавт на страховочном тросе
--   у хаба, манипулятор держит контейнер, спутник на орбите вокруг мачты;
--   у ног ровер со следами, ящики, прожекторы (Beam-конусы на площадку).
-- • Сад под тарелкой — серебряная тарелка на трёх маршевых соплах (Beam)
--   зависла над грядкой на лунной лужайке; из люка ТРАКТОРНЫЙ ЛУЧ (два
--   Beam + стеклянные кольца сканера) тянет ТЫКВУ вверх — плеть натянута
--   струной, вслед летят листья, комья, лейка; в куполе зелёный пилот
--   за пультом, по ободу бегущие огни, иллюминаторы, антенна; на земле
--   вторая грядка тыкв с плетями и цветами, штакетник с калиткой, пугало,
--   указатель, кратеры; зонд на орбите вокруг тарелки. Лампа — в луче.
-- • Червоточина — обсидиановое КОЛЬЦО-ПОРТАЛ с рунами, зажимами и зубьями
--   на двух когтистых пилонах, второе кольцо-гироскоп наклонено; внутри
--   ВОРОНКА — толстые неоновые кольца-стенки, всё ýже и белее в глубину,
--   на опаковом тёмном дне (против светлого неба), лучи-спицы и спираль
--   звёзд со шлейфами, четыре Beam-рукава втягиваются к ядру (лампа);
--   перед кольцом кольца-рябь горизонта, обломки обсидиана летят в
--   портал (Beam-росчерки), камни поднимаются с земли; вокруг круг
--   мегалитов с рунами и жилы к кратеру, молнии по ободу (Beam).
-- • Святилище астронавта — белый астронавт с золотым визором стоит на
--   ступенчатом постаменте на лунном холме, правая рука на древке флага,
--   левая машет; от постамента СТОЛБ СВЕТА в небо (Beam, лампа в
--   постаменте); вокруг венок неоновых цветов, фонари-клетки, цепная
--   ограда, кристаллы, каирны, вымпелы, подношения; следы ботинок от
--   ПОСАДОЧНОГО МОДУЛЯ (золотая фольга, четыре опоры, лестница,
--   взлётная ступень с тарелкой); ровер; над холмом капсула на орбите
--   с факелом (Beam), падающие звёзды.
-- Правила формы — из Secrets: диск — цилиндр, обруч — tube по кольцу,
-- мелочь у подножия по domeY, Shape=Ball только равносторонний.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Cosmos.Kit)
local part, tube, limb, vein, rib, ring, speck, many, mound, glow =
	Common.part, Common.tube, Common.limb, Common.vein, Common.rib, Common.ring, Common.speck, Common.many,
	Common.mound, Common.glow
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local NEON, METAL, SLATE, GLASS, WOOD, FABRIC, GRASSM = Common.NEON, Common.METAL, Common.SLATE, Common.GLASS, Common.WOOD, Common.FABRIC, Common.GRASS
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local rad = math.rad
local UP = Vector3.yAxis
local TEX_STAR = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_WAVES = "rbxassetid://14050889274"

local CosmosSecrets = { list = {} }

-- Палитра секретов: корпуса белые с серым, железо, золото, панели
-- солнечные тёмно-синие, сигнальные огни — красный/зелёный/янтарь.
local WHITE = Kit.STAR
local HULL, HULL_D, HULL_L = C(222, 226, 238), C(158, 164, 190), C(244, 246, 252)
local IRON, IRON_L, IRON_D = Kit.IRON, C(122, 120, 140), C(46, 44, 56)
local GOLD, GOLD_D = C(236, 190, 70), C(186, 138, 40)
local PANEL = C(34, 58, 150)
local RED, GREEN, AMBER = C(255, 70, 60), C(110, 255, 140), C(255, 190, 60)
local LEAF, LEAF_D, LEAF_L = C(76, 168, 70), C(48, 122, 50), C(150, 220, 110)
local SOIL, SOIL_L = C(66, 46, 34), C(96, 70, 50)
local LAWN, LAWN_D = C(72, 162, 84), C(50, 122, 62)

----------------------------------------------------------------
-- Кирпичики
----------------------------------------------------------------
-- Высота насыпи Common.mound(rx) в точке (x, z): главный эллипсоид
-- (полуоси rx, 0.35rx, 0.925rx, центр на 0.22rx). ЗЕМЛЯ МОДЕЛИ — НЕ
-- y = 0: насыпь тонет, модель садится отметкой GroundY = 0.52·rx, всё
-- ниже — под землёй. За краем купола земля — сам GroundY (то же, что
-- в SkySecrets: пруд на 0.6 ушёл бы в постамент).
local function domeY(rx, x, z)
	local ground = rx * 0.52
	local q = (x / rx) ^ 2 + (z / (rx * 0.925)) ^ 2
	if q >= 1 then
		return ground
	end
	return math.max(ground, rx * 0.22 + rx * 0.35 * math.sqrt(1 - q))
end

-- Обруч из трубки: цилиндр — сплошной диск, обруч только так. `rot` —
-- поворот плоскости кольца (по умолчанию горизонтальное), `alpha` —
-- прозрачность всех его деталей (полупрозрачный неон читается линией
-- света, сплошной — пластиковой трубой).
-- `floor` — сколько точек остаётся на облегчённой сборке: у больших колец
-- (обод портала, тор, обод тарелки) десять точек читались десятиугольником,
-- а на грядке модель и живёт при detail 0.4.
local function hoop(m, center, radius, dia, colA, colB, mat, rot, n, alpha, floor)
	n = many(n or 24, floor or 10)
	local pts = {}
	for i = 0, n do
		local a = (i / n) * math.pi * 2
		local p = V3(math.cos(a) * radius, 0, math.sin(a) * radius)
		if rot then
			p = rot:VectorToWorldSpace(p)
		end
		pts[i + 1] = center + p
	end
	local before = #m:GetChildren()
	tube(m, pts, dia, dia, colA, colB or colA, mat)
	if alpha then
		local kids = m:GetChildren()
		for i = before + 1, #kids do
			kids[i].Transparency = alpha
		end
	end
end

-- Кольцо в вертикальной плоскости XY (лицом к зрителю по Z).
local ROT_XY = CFrame.Angles(rad(90), 0, 0)

-- Горизонтальный диск: цилиндр стоймя (ось вдоль мировой Y).
local function disc(m, at, d, thick, col, mat)
	return part(m, CYL, V3(thick, d, d), CFrame.new(at) * CFrame.Angles(0, 0, rad(90)), col, mat)
end

-- Диск в раме `cf`, нормаль — её +Z (тарелка антенны, донце капсулы).
local function vdisc(m, cf, d, thick, col, mat)
	return part(m, CYL, V3(thick, d, d), cf * CFrame.Angles(0, rad(90), 0), col, mat)
end

-- Огонёк: неоновая бусина (сигнальные огни, кнопки, звёзды на корпусе).
local function bead(m, at, r, col, mat)
	return part(m, BALL, V3(r * 2, r * 2, r * 2), CFrame.new(at), col, mat or NEON)
end

-- Плоский лист по направлению: эллипсоид, положенный вдоль dir.
local function leaf(m, at, dir, len, wid, col, mat, roll)
	local d = dir.Unit
	local cf = CFrame.lookAt(at + d * (len * 0.5), at + d * len)
	if roll then
		cf = cf * CFrame.Angles(0, 0, roll)
	end
	return part(m, BALL, V3(wid, wid * 0.2, len), cf, col, mat or GRASSM)
end

-- Аттачмент на детали в мировой точке. `right` — куда смотрит ось X
-- аттачмента: по ней Beam кладёт контрольные точки Безье (правило из
-- Burrow.mark), вертикальная X даёт дугу вверх.
local function attach(host, p, right)
	local a = Instance.new("Attachment")
	if right then
		local r = right.Unit
		local fwd = (math.abs(r.Y) < 0.9) and r:Cross(UP).Unit or r:Cross(Vector3.xAxis).Unit
		a.CFrame = host.CFrame:ToObjectSpace(CFrame.fromMatrix(p, r, fwd:Cross(r), fwd))
	else
		a.Position = host.CFrame:PointToObjectSpace(p)
	end
	a.Parent = host
	return a
end

-- Лента света между двумя мировыми точками, гранью к камере. Эмиссия
-- 0.5, не 1: полная на небе выбеливается (правило столба тени).
-- `o.curve` — выгиб: обе оси X аттачментов смотрят по `o.right`
-- (по умолчанию вверх), CurveSize0 = +h, CurveSize1 = −h — так у
-- SkySecrets вышла дуга, а не S. Текстура бежит К Attachment0 при
-- положительной скорости (промерено в Burrow.mark).
local function beam(host, p0, p1, w0, w1, c0, c1, a0, a1, o)
	o = o or {}
	local b = Instance.new("Beam")
	b.Name = o.name or "Light"
	local right = o.curve and (o.right or UP) or nil
	b.Attachment0, b.Attachment1 = attach(host, p0, right), attach(host, p1, right)
	if o.curve then
		b.CurveSize0, b.CurveSize1 = o.curve, -o.curve
		b.Segments = 16
	end
	b.Color = ColorSequence.new(c0, c1 or c0)
	b.Width0, b.Width1 = w0, w1
	b.FaceCamera = o.face ~= false
	b.LightEmission = o.emission or 0.5
	b.LightInfluence = 0
	if o.tex then
		b.Texture = o.tex
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = o.texLen or 6
		b.TextureSpeed = o.speed or 0.25
	end
	b.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, a0), NumberSequenceKeypoint.new(1, a1 or a0),
	})
	b.ZOffset = 0.2
	b.Parent = host
	return b
end

-- Пятилучевая звезда в плоскости рамы `cf` (лицом по её +Z).
local function star5(m, cf, r, col, mat)
	part(m, BALL, V3(r * 0.7, r * 0.7, r * 0.42), cf, col, mat or NEON)
	for k = 0, 4 do
		local a = rad(90 + k * 72)
		part(m, BALL, V3(r * 0.4, r * 1.15, r * 0.3),
			cf * CFrame.new(math.cos(a) * r * 0.5, math.sin(a) * r * 0.5, 0) * CFrame.Angles(0, 0, a - rad(90)),
			col, mat or NEON)
	end
end

-- Фонарь-клетка: четыре прута, крыша, дно и светящееся ядро — сплошной
-- короб прячет свет (правило крепости). Возвращает ядро.
local function lantern(m, at, s, col)
	local core = part(m, BALL, V3(s * 0.9, s * 1.2, s * 0.9), CFrame.new(at), col or GOLD, NEON)
	for k = 0, 3 do
		local a = rad(45 + k * 90)
		local o = V3(math.cos(a) * s * 0.75, 0, math.sin(a) * s * 0.75)
		limb(m, at + o - V3(0, s * 0.9, 0), at + o + V3(0, s * 0.9, 0), s * 0.16, IRON, METAL)
	end
	disc(m, at + V3(0, s * 0.95, 0), s * 2.1, s * 0.25, IRON, METAL)
	disc(m, at + V3(0, -s * 0.95, 0), s * 1.9, s * 0.25, IRON, METAL)
	part(m, BALL, V3(s * 0.7, s * 0.6, s * 0.7), CFrame.new(at + V3(0, s * 1.3, 0)), GOLD_D, METAL)
	return core
end

-- Ровер: корпус, солнечная крыша, четыре колеса (ось — локальная X
-- цилиндра, поперёк хода), мачта с камерой, тарелка, фары, две колеи
-- позади. `cf` — центр на земле, +Z нос; `s` — масштаб.
local function rover(m, cf, s, tone)
	local function P(x, y, z)
		return cf * CFrame.new(x * s, y * s, z * s)
	end
	local function W(x, y, z)
		return (cf * CFrame.new(x * s, y * s, z * s)).Position
	end
	part(m, BLOCK, V3(2.8, 0.9, 1.9) * s, P(0, 1.3, 0), tone or HULL, METAL)
	local roof = part(m, BLOCK, V3(2.2, 0.22, 1.5) * s, P(0, 1.86, 0), PANEL, GLASS)
	Kit.glassy(roof, 0.1)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			part(m, CYL, V3(0.7, 1.25, 1.25) * s, P(sx * 1.35, 0.62, sz * 0.9), IRON, METAL)
			bead(m, W(sx * 1.72, 0.62, sz * 0.9), 0.2 * s, IRON_L, METAL)
		end
		bead(m, W(sx * 0.9, 1.35, 1.0), 0.16 * s, AMBER)
		part(m, BALL, V3(0.5 * s, 0.1, 5 * s), P(sx * 1.35, 0.02, -3.6), Kit.DUST, SLATE)
	end
	limb(m, W(-0.6, 1.7, 0.3), W(-0.6, 3.0, 0.3), 0.18 * s, IRON_L, METAL)
	part(m, BLOCK, V3(0.8, 0.5, 0.5) * s, P(-0.6, 3.1, 0.3), IRON_L, METAL)
	bead(m, W(-0.6, 3.1, 0.6), 0.16 * s, Kit.CYAN)
	limb(m, W(0.9, 1.7, -0.4), W(0.9, 2.5, -0.4), 0.12 * s, IRON_L, METAL)
	vdisc(m, P(0.9, 2.6, -0.4) * CFrame.Angles(rad(-40), 0, 0), 1.1 * s, 0.12 * s, HULL_L, SP)
end

-- Тыква: ядро и восемь долек кольцом — настоящий ребристый силуэт, а не
-- шар с рёбрами-кубиками; плодоножка трубкой. `cf` — рама, +Y вверх.
-- Возвращает мировую точку конца плодоножки.
local function pumpkin(m, cf, r, body, shade)
	body, shade = body or C(240, 132, 40), shade or C(206, 98, 30)
	part(m, BALL, V3(r * 1.8, r * 1.4, r * 1.8), cf, body, SP)
	local n = many(8, 5)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		part(m, BALL, V3(r * 0.9, r * 1.5, r * 0.78),
			cf * CFrame.new(math.cos(a) * r * 0.6, 0, math.sin(a) * r * 0.6) * CFrame.Angles(0, -a, 0),
			(k % 2 == 0) and body or shade, SP)
	end
	local stalkTop = cf:PointToWorldSpace(V3(r * 0.3, r * 1.25, 0))
	tube(m, { cf:PointToWorldSpace(V3(0, r * 0.65, 0)), cf:PointToWorldSpace(V3(r * 0.12, r * 1.05, 0)), stalkTop },
		r * 0.3, r * 0.2, LEAF_D, LEAF, GRASSM)
	return stalkTop
end

----------------------------------------------------------------
-- A · ОРБИТАЛЬНАЯ СТАНЦИЯ
----------------------------------------------------------------
local function SpaceStation(m)
	local RX = 11
	mound(m, RX, Kit.DUST_L, Kit.DUST, SLATE)
	local G = RX * 0.52
	local HY = G + 22   -- центр хаба
	local rng = Random.new(10101)

	-- ПОСАДОЧНАЯ ПЛОЩАДКА: плита выше макушки насыпи (0.57 rx), неоновая
	-- разметка кольцами и четырьмя лучами между опорами
	local pad = disc(m, V3(0, G + 0.65, 0), 19, 0.6, IRON_D, METAL)
	hoop(m, V3(0, G + 1.0, 0), 8.6, 0.32, Kit.CYAN, nil, NEON, nil, 28, 0.15)
	hoop(m, V3(0, G + 1.0, 0), 2.8, 0.28, Kit.CYAN, nil, NEON, nil, 16, 0.15)
	for k = 0, 3 do
		local a = rad(k * 90)
		local d = V3(math.cos(a), 0, math.sin(a))
		local v = vein(m, V3(0, G + 1.0, 0) + d * 3.4, V3(0, G + 1.0, 0) + d * 7.8, 0.34, Kit.CYAN, NEON)
		if v then
			v.Transparency = 0.15
		end
	end

	-- ОПОРЫ: колено, амортизатор, пята с огоньком
	for k = 0, 3 do
		local a = rad(45 + k * 90)
		local d = V3(math.cos(a), 0, math.sin(a))
		local top = d * 4.6 + V3(0, HY - 4.6, 0)
		local knee = d * 7.4 + V3(0, G + 7.0, 0)
		local foot = d * 8.8 + V3(0, G + 1.4, 0)
		tube(m, { top, knee, foot }, 1.5, 1.1, HULL_D, IRON_L, METAL)
		limb(m, d * 6.4 + V3(0, HY - 2.4, 0), knee, 0.55, IRON_L, METAL)
		part(m, BALL, V3(1.7, 1.7, 1.7), CFrame.new(knee), IRON, METAL)
		disc(m, V3(foot.X, G + 1.05, foot.Z), 3.4, 0.5, IRON_L, METAL)
		bead(m, foot + V3(0, 0.6, 0), 0.34, WHITE)
	end

	-- ХАБ: барабан, пояса, окна, плиты обшивки, заклёпки
	part(m, CYL, V3(10, 11, 11), CFrame.new(0, HY, 0) * CFrame.Angles(0, 0, rad(90)), HULL, METAL)
	hoop(m, V3(0, HY + 4.7, 0), 5.55, 0.9, IRON, nil, METAL, nil, 24)
	hoop(m, V3(0, HY - 4.7, 0), 5.55, 0.9, IRON, nil, METAL, nil, 24)
	for k = 0, many(8, 4) - 1 do
		local a = rad(22.5 + k * 45)
		part(m, BLOCK, V3(1.7, 1.1, 0.36), CFrame.new(math.cos(a) * 5.5, HY + 1.5, math.sin(a) * 5.5) * CFrame.Angles(0, rad(90) - a, 0), Kit.CYAN, NEON)
	end
	local nP = many(12, 6)
	for k = 0, nP - 1 do
		local a = (k / nP) * math.pi * 2
		part(m, BLOCK, V3(2.3, 3.0, 0.22), CFrame.new(math.cos(a) * 5.5, HY - 1.6, math.sin(a) * 5.5) * CFrame.Angles(0, rad(90) - a, 0),
			(k % 2 == 0) and HULL_D or HULL_L, METAL)
	end
	local nRv = many(24, 8)
	for k = 0, nRv - 1 do
		local a = (k / nRv) * math.pi * 2 + 0.13
		bead(m, V3(math.cos(a) * 5.58, HY - 3.7, math.sin(a) * 5.58), 0.16, IRON, METAL)
	end
	-- четыре сопла ориентации по поясу
	for k = 0, 3 do
		local a = rad(k * 90)
		local d = V3(math.cos(a), 0, math.sin(a))
		limb(m, d * 5.4 + V3(0, HY + 3.4, 0), d * 6.4 + V3(0, HY + 3.4, 0), 0.5, IRON, METAL)
		bead(m, d * 6.6 + V3(0, HY + 3.4, 0), 0.22, AMBER)
	end
	-- КУПОЛ-РУБКА: стекло на обруче, рёбра-меридианы, ядро с лампой
	local cup = part(m, BALL, V3(6.2, 3.6, 6.2), CFrame.new(0, HY + 5.6, 0), C(140, 220, 240), GLASS)
	Kit.glassy(cup, 0.4)
	hoop(m, V3(0, HY + 5.2, 0), 3.05, 0.5, IRON, nil, METAL, nil, 16)
	for k = 0, 3 do
		for _, s in ipairs({ -1, 1 }) do
			local a = rad(k * 45)
			local d = V3(math.cos(a), 0, math.sin(a)) * s
			rib(m, d * 2.9 + V3(0, HY + 5.4, 0), d * 1.6 + V3(0, HY + 6.85, 0), 0.3, IRON, SP)
			rib(m, d * 1.6 + V3(0, HY + 6.85, 0), V3(0, HY + 7.4, 0), 0.3, IRON, SP)
		end
	end
	local core = bead(m, V3(0, HY + 5.9, 0), 1.0, Kit.CYAN)
	glow(core, C(120, 230, 255), 32, 1.6)
	-- служебный отсек и сопло снизу
	part(m, CYL, V3(3.4, 8.2, 8.2), CFrame.new(0, HY - 6.6, 0) * CFrame.Angles(0, 0, rad(90)), HULL_D, METAL)
	part(m, CYL, V3(1.8, 3.4, 3.4), CFrame.new(0, HY - 9.0, 0) * CFrame.Angles(0, 0, rad(90)), IRON, METAL)
	disc(m, V3(0, HY - 9.85, 0), 2.4, 0.3, Kit.CYAN, NEON).Transparency = 0.3

	-- ТОР-ОБИТАЛИЩЕ: кольцо, окна наружу, поручень на стойках, спицы
	hoop(m, V3(0, HY - 1, 0), 13, 3.4, HULL, nil, METAL, nil, 36, nil, 16)
	local nW = many(16, 8)
	for k = 0, nW - 1 do
		local a = (k / nW) * math.pi * 2 + 0.1
		part(m, BLOCK, V3(1.3, 0.8, 0.3), CFrame.new(math.cos(a) * 14.6, HY - 0.7, math.sin(a) * 14.6) * CFrame.Angles(0, rad(90) - a, 0), Kit.CYAN, NEON)
	end
	hoop(m, V3(0, HY + 0.9, 0), 13.6, 0.4, IRON_L, nil, METAL, nil, 30)
	local nPo = many(12, 6)
	for k = 0, nPo - 1 do
		local a = (k / nPo) * math.pi * 2
		limb(m, V3(math.cos(a) * 13.4, HY + 0.2, math.sin(a) * 13.4), V3(math.cos(a) * 13.6, HY + 0.95, math.sin(a) * 13.6), 0.22, IRON_L, METAL)
	end
	for k = 0, 3 do
		local a = rad(45 + k * 90)
		local d = V3(math.cos(a), 0, math.sin(a))
		limb(m, d * 5.3 + V3(0, HY - 1, 0), d * 11.6 + V3(0, HY - 1, 0), 1.6, HULL_D, METAL)
		limb(m, d * 5.3 + V3(0, HY - 0.1, 0), d * 11.4 + V3(0, HY - 0.1, 0), 0.5, IRON, METAL)
		part(m, BALL, V3(2.2, 2.2, 2.2), CFrame.new(d * 5.6 + V3(0, HY - 1, 0)), IRON_L, METAL)
		bead(m, V3(math.cos(a) * 13, HY - 2.75, math.sin(a) * 13), 0.4, AMBER)
	end
	-- навигационные огни: красный слева, зелёный справа, белые стробы
	bead(m, V3(-14.8, HY - 1, 0), 0.5, RED)
	bead(m, V3(14.8, HY - 1, 0), 0.5, GREEN)
	bead(m, V3(0, HY - 1, 14.8), 0.42, WHITE)
	bead(m, V3(0, HY - 1, -14.8), 0.42, WHITE)

	-- СТЫКОВОЧНЫЙ УЗЕЛ спереди и научный отсек сзади
	part(m, CYL, V3(2.8, 3.6, 3.6), CFrame.new(0, HY - 1, 6.6) * CFrame.Angles(0, rad(90), 0), HULL_D, METAL)
	hoop(m, V3(0, HY - 1, 8.0), 2.0, 0.5, IRON, nil, METAL, ROT_XY, 14)
	for k = 0, 3 do
		local a = rad(45 + k * 90)
		bead(m, V3(math.cos(a) * 2.0, HY - 1 + math.sin(a) * 2.0, 8.25), 0.3, (k % 2 == 0) and RED or GREEN)
	end
	part(m, CYL, V3(5.6, 4.4, 4.4), CFrame.new(0, HY + 1.2, -6.7) * CFrame.Angles(0, rad(90), 0), HULL, METAL)
	hoop(m, V3(0, HY + 1.2, -5.2), 2.25, 0.45, IRON, nil, METAL, ROT_XY, 16)
	hoop(m, V3(0, HY + 1.2, -8.8), 2.25, 0.45, IRON, nil, METAL, ROT_XY, 16)
	part(m, BALL, V3(3.4, 3.4, 3.4), CFrame.new(0, HY + 1.2, -9.4), HULL_D, METAL)
	for k = 0, 2 do
		bead(m, V3(-2.0 + k * 2.0, HY + 3.4, -6.9), 0.28, Kit.CYAN)
	end

	-- КРЫЛЬЯ СОЛНЕЧНЫХ ПАНЕЛЕЙ: ферма из двух лонжеронов с зигзагом,
	-- три панели на крыло — стекло с сеткой ячеек и рамкой, строб на конце
	local W = CFrame.new(0, HY + 3.6, 0) * CFrame.Angles(rad(-14), 0, 0)
	for _, s in ipairs({ -1, 1 }) do
		local a0, a1 = (W * CFrame.new(s * 5.4, 0.55, 0)).Position, (W * CFrame.new(s * 23.5, 0.55, 0)).Position
		local b0, b1 = (W * CFrame.new(s * 5.4, -0.55, 0)).Position, (W * CFrame.new(s * 23.5, -0.55, 0)).Position
		limb(m, a0, a1, 0.55, IRON_L, METAL)
		limb(m, b0, b1, 0.55, IRON_L, METAL)
		local nb = many(9, 4)
		for k = 0, nb - 1 do
			local t0, t1 = k / nb, (k + 1) / nb
			local p = (k % 2 == 0) and a0:Lerp(a1, t0) or b0:Lerp(b1, t0)
			local q = (k % 2 == 0) and b0:Lerp(b1, t1) or a0:Lerp(a1, t1)
			limb(m, p, q, 0.28, IRON_L, METAL)
		end
		for j = 0, 2 do
			local pc = W * CFrame.new(s * (8.6 + j * 5.4), 0, 0)
			local g = part(m, BLOCK, V3(4.8, 8.6, 0.26), pc, PANEL, GLASS)
			Kit.glassy(g, 0.12)
			for i = -1, 1, 2 do
				part(m, BLOCK, V3(0.1, 8.4, 0.1), pc * CFrame.new(i * 1.6, 0, 0.17), HULL_L, SP)
			end
			for i = -1, 1 do
				part(m, BLOCK, V3(4.6, 0.1, 0.1), pc * CFrame.new(0, i * 2.15, 0.17), HULL_L, SP)
			end
			local e, f = 2.45, 4.35
			for _, edge in ipairs({ { V3(-e, -f, 0), V3(e, -f, 0) }, { V3(-e, f, 0), V3(e, f, 0) }, { V3(-e, -f, 0), V3(-e, f, 0) }, { V3(e, -f, 0), V3(e, f, 0) } }) do
				limb(m, pc:PointToWorldSpace(edge[1]), pc:PointToWorldSpace(edge[2]), 0.24, IRON, METAL)
			end
		end
		bead(m, (W * CFrame.new(s * 23.8, 0, 0)).Position, 0.4, WHITE)
	end

	-- МАЧТА: рея с усами, тарелка связи с лучом в небо, красный маяк
	limb(m, V3(0, HY + 7.3, 0), V3(0, HY + 17.5, 0), 0.5, IRON_L, METAL)
	limb(m, V3(-3.2, HY + 14.5, 0), V3(3.2, HY + 14.5, 0), 0.28, IRON_L, METAL)
	for _, s in ipairs({ -1, 1 }) do
		limb(m, V3(s * 3.2, HY + 14.5, 0), V3(s * 3.2, HY + 16.8, 0), 0.12, IRON_L, METAL)
		bead(m, V3(s * 3.2, HY + 17.0, 0), 0.22, RED)
	end
	local D = CFrame.new(0.4, HY + 12.0, 1.4) * CFrame.Angles(rad(-52), 0, 0)
	vdisc(m, D, 7.6, 0.36, HULL, METAL)
	vdisc(m, D * CFrame.new(0, 0, 0.3), 6.4, 0.3, HULL_L, SP)
	hoop(m, D:PointToWorldSpace(V3(0, 0, 0.35)), 3.75, 0.34, Kit.CYAN, nil, NEON, D.Rotation * ROT_XY, 22, 0.15)
	local focus = D:PointToWorldSpace(V3(0, 0, 2.8))
	for k = 0, 2 do
		local a = rad(90 + k * 120)
		limb(m, D:PointToWorldSpace(V3(math.cos(a) * 3.2, math.sin(a) * 3.2, 0.2)), focus, 0.16, IRON_L, METAL)
	end
	bead(m, focus, 0.55, Kit.MAGENTA)
	limb(m, V3(0, HY + 12.0, 0), D.Position, 0.4, IRON_L, METAL)
	beam(pad, focus + D:VectorToWorldSpace(V3(0, 0, 30)), focus, 4.5, 1.2, WHITE, Kit.CYAN, 1, 0.35,
		{ name = "Comm", tex = TEX_STAR, texLen = 3, speed = 0.5, emission = 0.5 })
	bead(m, V3(0, HY + 17.9, 0), 0.7, RED)
	Kit.glassy(part(m, BALL, V3(1.7, 1.7, 1.7), CFrame.new(0, HY + 17.9, 0), C(255, 200, 200), GLASS), 0.55)

	-- ШАТТЛ подходит к стыковочному узлу: корпус, нос, кабина, крылья,
	-- киль, два двигателя с факелами (Beam), полосы по бортам
	local S = CFrame.lookAt(V3(6.0, HY + 3.0, 13.5), V3(0.8, HY - 0.5, 8.4))
	part(m, BALL, V3(2.4, 2.0, 6.2), S, HULL, METAL)
	part(m, BALL, V3(1.7, 1.5, 2.4), S * CFrame.new(0, -0.1, -3.2), IRON_L, METAL)
	Kit.glassy(part(m, BALL, V3(1.5, 0.9, 1.7), S * CFrame.new(0, 0.75, -1.5), C(140, 220, 240), GLASS), 0.3)
	for _, s in ipairs({ -1, 1 }) do
		part(m, BALL, V3(4.2, 0.22, 2.6), S * CFrame.new(s * 2.2, -0.35, 1.0) * CFrame.Angles(0, s * rad(-12), 0), HULL_D, METAL)
		part(m, CYL, V3(1.1, 0.9, 0.9), S * CFrame.new(s * 0.8, -0.25, 3.2) * CFrame.Angles(0, rad(90), 0), IRON, METAL)
		local nozzle = S:PointToWorldSpace(V3(s * 0.8, -0.25, 3.75))
		bead(m, nozzle, 0.34, Kit.CYAN)
		beam(pad, nozzle, S:PointToWorldSpace(V3(s * 0.8, -0.25, 8.5)), 0.9, 0.15, Kit.CYAN, WHITE, 0.2, 1, { name = "Plume" })
		rib(m, S:PointToWorldSpace(V3(s * 1.15, 0.2, -2.0)), S:PointToWorldSpace(V3(s * 1.15, 0.2, 2.6)), 0.2, Kit.MAGENTA, NEON)
	end
	part(m, BALL, V3(0.24, 1.8, 2.0), S * CFrame.new(0, 1.4, 2.2), HULL_D, METAL)
	for k = 1, many(3, 2) do
		local p = part(m, BALL, V3(0.5, 0.5, 0.5) * (0.6 + k * 0.25), S * CFrame.new(-1.0 - k * 0.45, 0.5, -3.0 - k * 0.3), WHITE, SP)
		p.Transparency = 0.3 + k * 0.15
	end

	-- АСТРОНАВТ на страховочном тросе от шлюза хаба
	local T = CFrame.new(-9.5, HY + 6.5, 7.5) * CFrame.Angles(rad(-20), rad(40), rad(15))
	local function TP(x, y, z)
		return T:PointToWorldSpace(V3(x, y, z))
	end
	part(m, BALL, V3(1.6, 1.6, 1.6), T * CFrame.new(0, 1.55, 0), HULL, SP)
	Kit.glassy(part(m, BALL, V3(1.2, 0.9, 0.7), T * CFrame.new(0, 1.55, -0.55), GOLD, GLASS), 0.15)
	part(m, BALL, V3(1.5, 1.9, 1.1), T, HULL, FABRIC)
	part(m, BLOCK, V3(1.3, 1.7, 0.7), T * CFrame.new(0, 0.1, 0.75), HULL_D, METAL)
	part(m, BLOCK, V3(0.8, 0.6, 0.3), T * CFrame.new(0, 0.3, -0.62), IRON_L, METAL)
	bead(m, TP(0.2, 0.35, -0.8), 0.1, Kit.CYAN)
	bead(m, TP(-0.2, 0.35, -0.8), 0.1, RED)
	hoop(m, TP(0, -0.7, 0), 0.8, 0.2, IRON, nil, METAL, T.Rotation, 12)
	for _, s in ipairs({ -1, 1 }) do
		tube(m, { TP(s * 0.9, 0.8, 0), TP(s * 1.45, 0.1, -0.5), TP(s * 1.2, -0.3, -1.25) }, 0.46, 0.4, HULL, HULL_D, FABRIC)
		part(m, BALL, V3(0.52, 0.52, 0.52), CFrame.new(TP(s * 1.2, -0.3, -1.25)), HULL_D, FABRIC)
		tube(m, { TP(s * 0.4, -0.9, 0), TP(s * 0.5, -1.9, -0.3), TP(s * 0.55, -2.85, 0) }, 0.56, 0.46, HULL, HULL_D, FABRIC)
		part(m, BLOCK, V3(0.55, 0.45, 0.9), T * CFrame.new(s * 0.55, -3.0, -0.1), HULL_D, FABRIC)
	end
	part(m, BLOCK, V3(0.24, 0.24, 1.2), T * CFrame.new(1.25, -0.3, -1.8), IRON_L, METAL)   -- ключ в руке
	local airlock = V3(-4.2, HY + 2.0, 3.6)
	part(m, BLOCK, V3(1.4, 1.8, 0.3), CFrame.new(airlock) * CFrame.Angles(0, rad(90) - rad(139), 0), IRON_L, METAL)
	tube(m, { airlock, V3(-6.5, HY + 3.0, 6.2), V3(-8.0, HY + 5.0, 7.6), TP(0, -0.4, 0.45) }, 0.22, 0.22, HULL_L, HULL_L, FABRIC)

	-- МАНИПУЛЯТОР с тора держит контейнер в воздухе
	local J0 = V3(11.2, HY + 0.7, -6.6)
	local J1 = J0 + V3(1.5, 3.5, 2.0)
	local J2 = J1 + V3(2.5, 2.0, 4.0)
	local J3 = J2 + V3(-1.0, -1.5, 3.0)
	part(m, BLOCK, V3(1.3, 1.0, 1.3), CFrame.new(J0 + V3(0, 0.3, 0)), IRON, METAL)
	tube(m, { J0 + V3(0, 0.6, 0), J1, J2, J3 }, 0.7, 0.5, HULL, HULL_D, METAL)
	part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(J1), IRON_L, METAL)
	part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(J2), IRON_L, METAL)
	part(m, BLOCK, V3(2.6, 1.8, 1.8), CFrame.new(J3 + V3(0, -1.4, 0)), IRON_L, METAL)
	rib(m, J3 + V3(-1.3, -1.4, 0.95), J3 + V3(1.3, -1.4, 0.95), 0.16, Kit.MAGENTA, NEON)
	bead(m, J3 + V3(0, -0.3, 0), 0.22, GREEN)

	-- СПУТНИК на орбите вокруг мачты
	local oc = V3(0, HY + 12, 0)
	local rot = Kit.orbit(m, oc, 9.5, CFrame.Angles(rad(70), 0, rad(25)), Kit.MAGENTA, 0.28)
	local phi = rad(300)
	local sat = oc + rot:VectorToWorldSpace(V3(math.cos(phi) * 9.5, 0, math.sin(phi) * 9.5))
	local SC = CFrame.new(sat) * rot
	part(m, BLOCK, V3(1.2, 1.2, 1.6), SC, IRON_L, METAL)
	for _, s in ipairs({ -1, 1 }) do
		Kit.glassy(part(m, BLOCK, V3(2.4, 1.0, 0.1), SC * CFrame.new(s * 1.85, 0, 0), PANEL, GLASS), 0.1)
	end
	vdisc(m, SC * CFrame.new(0, 0, 1.0), 1.2, 0.12, HULL_L, SP)
	bead(m, SC:PointToWorldSpace(V3(0, 0.75, 0)), 0.16, RED)

	-- У НОГ: ровер со следами, ящики, два прожектора на площадку (Beam)
	rover(m, CFrame.new(10.4, G + 0.1, 5.6) * CFrame.Angles(0, rad(-35), 0), 0.9)
	for k = 0, 2 do
		local bx = -9.2 + (k % 2) * 1.9
		local by = G + 1.0 + math.floor(k / 2) * 1.85
		local bz = 6.6 + (k % 2) * 0.4
		part(m, BLOCK, V3(1.8, 1.8, 1.8), CFrame.new(bx, by, bz) * CFrame.Angles(0, rad(k * 15), 0), IRON_L, METAL)
		rib(m, V3(bx - 0.9, by + 0.3, bz + 0.92), V3(bx + 0.9, by + 0.3, bz + 0.92), 0.14, Kit.MAGENTA, NEON)
	end
	for _, s in ipairs({ -1, 1 }) do
		local base = V3(s * 11.2, G, -4.0)
		limb(m, base, base + V3(0, 6.2, 0), 0.34, IRON, METAL)
		disc(m, base + V3(0, 0.15, 0), 1.4, 0.3, IRON, METAL)
		local head = base + V3(-s * 0.6, 6.4, 0.8)
		part(m, BLOCK, V3(1.3, 0.9, 0.9), CFrame.lookAt(head, V3(0, G + 1, 0)), IRON_L, METAL)
		bead(m, head + (V3(0, G + 1, 0) - head).Unit * 0.5, 0.36, AMBER)
		beam(pad, head, V3(s * 2.5, G + 1.1, 0), 0.6, 6.5, AMBER, AMBER, 0.55, 0.96, { name = "Flood", emission = 0.5 })
	end

	-- КРАТЕРЫ, камни, звёзды
	Kit.crater(m, V3(11.0, G + 0.05, -5.2), 1.7, Kit.DUST_L, Kit.INK, 10201)
	Kit.crater(m, V3(-10.6, G + 0.05, 1.8), 1.4, Kit.DUST_L, Kit.INK, 10202)
	ring(m, V3(0, G + 0.1, 0), 12.3, 14, 1.1, { Kit.DUST_L, Kit.DUST, Kit.INK_L }, 10203, SLATE, 0.15, 0.6)
	for _ = 1, many(6, 3) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(10.2, 12.5)
		local s = rng:NextNumber(0.6, 1.3)
		part(m, BALL, V3(s * 1.4, s * 0.8, s), CFrame.new(math.cos(a) * d, G + s * 0.3, math.sin(a) * d) * CFrame.Angles(0, a, 0), Kit.DUST, SLATE)
	end
	speck(m, V3(0, HY + 6, 0), 22, 16, 36, 0.34, { WHITE, Kit.CYAN, Kit.MAGENTA }, 10301, NEON)
end

----------------------------------------------------------------
-- B · САД ПОД ТАРЕЛКОЙ
----------------------------------------------------------------
local function UFOGarden(m)
	local RX = 11
	mound(m, RX, Kit.DUST_L, Kit.DUST, SLATE)
	local G = RX * 0.52
	local rng = Random.new(20202)
	local SCY = G + 25.5                      -- центр тарелки
	local SC = V3(0, SCY, 0)

	-- ЛУЖАЙКА поверх макушки насыпи, ГРЯДКА: доски, столбики, земля
	part(m, BALL, V3(19, 0.9, 16), CFrame.new(0, G + 0.25, 0), LAWN, GRASSM)
	local YS = G + 1.75                       -- поверхность земли грядки
	for _, s in ipairs({ -1, 1 }) do
		part(m, BLOCK, V3(11.2, 1.3, 0.5), CFrame.new(0, G + 1.25, 0.5 + s * 4.25), C(150, 100, 60), WOOD)
		part(m, BLOCK, V3(0.5, 1.3, 8.0), CFrame.new(s * 5.6, G + 1.25, 0.5), C(150, 100, 60), WOOD)
		for _, t in ipairs({ -1, 1 }) do
			part(m, BLOCK, V3(0.8, 1.9, 0.8), CFrame.new(s * 5.6, G + 1.45, 0.5 + t * 4.25), C(112, 72, 44), WOOD)
		end
	end
	part(m, BLOCK, V3(10.8, 0.7, 8.0), CFrame.new(0, G + 1.4, 0.5), SOIL, SLATE)
	for _ = 1, many(14, 6) do
		local x, z = rng:NextNumber(-5, 5), rng:NextNumber(-3.2, 4.2)
		part(m, BALL, V3(0.7, 0.35, 0.6), CFrame.new(x, YS, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), SOIL_L, SLATE)
	end

	-- ТЫКВЫ на грядке и плети с листьями, усиками и цветами
	pumpkin(m, CFrame.new(-2.9, YS + 0.95, -0.6) * CFrame.Angles(0, rad(20), 0), 1.35)
	pumpkin(m, CFrame.new(3.1, YS + 0.75, -1.4) * CFrame.Angles(0, rad(-35), rad(6)), 1.05)
	local function runner(pts, seed)
		tube(m, pts, 0.34, 0.24, LEAF_D, LEAF, GRASSM)
		local r2 = Random.new(seed)
		for j = 2, #pts do
			local d = pts[j] - pts[j - 1]
			local side = d:Cross(UP)
			if side.Magnitude < 0.05 then
				side = V3(1, 0, 0)
			end
			side = side.Unit * ((j % 2 == 0) and 1 or -1)
			local dir = (side + V3(0, 0.45, 0) + d.Unit * 0.2).Unit
			local len = r2:NextNumber(1.8, 2.6)
			leaf(m, pts[j], dir, len, len * 0.9, (j % 2 == 0) and LEAF or LEAF_D)
			vein(m, pts[j] + V3(0, 0.12, 0), pts[j] + dir * len * 0.85 + V3(0, 0.12, 0), 0.12, LEAF_L, GRASSM)
			if j % 3 == 0 then
				local q = pts[j] + side * 0.5 + V3(0, 0.6, 0)
				limb(m, pts[j], q, 0.14, LEAF_D, GRASSM)
				part(m, BALL, V3(1.1, 0.8, 1.1), CFrame.new(q + V3(0, 0.2, 0)), AMBER, FABRIC)
				bead(m, q + V3(0, 0.5, 0), 0.2, GOLD_D, SP)
			end
		end
	end
	runner({ V3(-4.6, YS + 0.15, 2.8), V3(-2.6, YS + 0.2, 3.3), V3(-0.5, YS + 0.15, 2.7), V3(1.8, YS + 0.2, 3.4), V3(3.9, YS + 0.15, 2.6) }, 20301)
	runner({ V3(4.6, YS + 0.15, -3.0), V3(2.8, YS + 0.2, -3.4), V3(0.9, YS + 0.15, -2.8), V3(-1.2, YS + 0.2, -3.3), V3(-3.4, YS + 0.15, -2.9) }, 20302)
	for i = 1, many(3, 2) do
		local a = i * 2.1
		local p0 = V3(math.cos(a) * 3.2, YS + 0.2, 0.5 + math.sin(a) * 2.4)
		tube(m, { p0, p0 + V3(0.5, 0.9, 0.3), p0 + V3(0.2, 1.4, 0.9), p0 + V3(-0.3, 1.2, 1.2) }, 0.12, 0.08, LEAF_D, LEAF, GRASSM)
	end

	-- ТЫКВА В ЛУЧЕ: висит в 14 студах над грядкой, плеть натянута к ней
	-- струной, следом летят листья, комья, лейка, штакетина, совок
	local AP = V3(0.4, G + 14.5, 0.6)
	local stalk = pumpkin(m, CFrame.new(AP) * CFrame.Angles(rad(22), rad(30), rad(-15)), 1.5)
	tube(m, { V3(0.2, YS + 0.2, 1.4), V3(0.7, YS + 3.0, 1.3), V3(0.6, YS + 7.5, 1.0), stalk }, 0.36, 0.22, LEAF_D, LEAF, GRASSM)
	for i = 1, many(6, 3) do
		local t = i / 7
		local at = V3(0.2, YS + 0.2, 1.4):Lerp(stalk, t) + V3(math.cos(i * 2.3) * 0.5, 0, math.sin(i * 2.3) * 0.5)
		local dir = V3(math.cos(i * 1.9), -0.5, math.sin(i * 1.9)).Unit
		leaf(m, at, dir, 1.6 + (i % 2) * 0.5, 1.5, (i % 2 == 0) and LEAF or LEAF_L, GRASSM, i * 0.7)
	end
	local function coneR(y)
		local t = math.clamp((SCY - 3 - y) / (SCY - 3 - YS), 0, 1)
		return 3.2 + t * 4.6
	end
	for _ = 1, many(9, 4) do
		local y = YS + 2 + rng:NextNumber(0, SCY - 6 - YS)
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(0.3, 1) * coneR(y) * 0.85
		local s = rng:NextNumber(0.4, 0.9)
		part(m, BALL, V3(s * 1.2, s * 0.8, s), CFrame.new(math.cos(a) * d, y, 0.4 + math.sin(a) * d) * CFrame.Angles(rng:NextNumber(0, 3), a, rng:NextNumber(0, 3)), SOIL_L, SLATE)
	end
	for i = 1, many(6, 3) do
		local y = YS + 3 + rng:NextNumber(0, SCY - 8 - YS)
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(0.4, 1) * coneR(y) * 0.8
		local dir = V3(rng:NextNumber(-1, 1), rng:NextNumber(-0.6, 0.6), rng:NextNumber(-1, 1))
		if dir.Magnitude < 0.2 then
			dir = V3(1, 0.3, 0)
		end
		leaf(m, V3(math.cos(a) * d, y, 0.4 + math.sin(a) * d), dir, 1.6, 1.4, (i % 2 == 0) and LEAF or LEAF_L, GRASSM, rng:NextNumber(0, 3))
	end
	do
		-- лейка: корпус, носик, ручка дугой; штакетина; совок
		local wc = CFrame.new(-2.4, G + 9.6, 1.8) * CFrame.Angles(rad(35), rad(20), rad(-25))
		part(m, CYL, V3(1.6, 1.5, 1.5), wc * CFrame.Angles(0, 0, rad(90)), IRON_L, METAL)
		limb(m, wc:PointToWorldSpace(V3(0.6, 0.3, 0)), wc:PointToWorldSpace(V3(1.9, 0.9, 0)), 0.22, IRON_L, METAL)
		part(m, BALL, V3(0.55, 0.55, 0.55), CFrame.new(wc:PointToWorldSpace(V3(1.95, 0.95, 0))), IRON, METAL)
		tube(m, { wc:PointToWorldSpace(V3(-0.5, 0.8, 0)), wc:PointToWorldSpace(V3(-0.2, 1.5, 0)), wc:PointToWorldSpace(V3(0.5, 1.5, 0)), wc:PointToWorldSpace(V3(0.7, 0.8, 0)) },
			0.16, 0.16, IRON_L, IRON_L, METAL)
		part(m, BLOCK, V3(0.3, 1.7, 0.3), CFrame.new(2.6, G + 7.2, -0.8) * CFrame.Angles(rad(40), rad(10), rad(30)), C(226, 214, 190), WOOD)
		part(m, BLOCK, V3(0.7, 0.12, 1.0), CFrame.new(-1.6, G + 5.4, -1.2) * CFrame.Angles(rad(-30), rad(50), rad(20)), IRON_L, METAL)
		limb(m, V3(-1.6, G + 5.4, -1.2), V3(-1.9, G + 6.3, -1.7), 0.16, C(150, 100, 60), WOOD)
	end

	-- ТАРЕЛКА: два корпуса, обод, бегущие огни, швы обшивки,
	-- иллюминаторы, купол на обруче с рёбрами, пилот, антенна
	part(m, BALL, V3(30, 5.2, 30), CFrame.new(SC), C(196, 202, 220), METAL)
	part(m, BALL, V3(22, 5.0, 22), CFrame.new(SC + V3(0, 2.4, 0)), C(214, 220, 238), METAL)
	hoop(m, SC + V3(0, 0.2, 0), 14.6, 2.4, IRON, nil, METAL, nil, 40, nil, 16)
	local nL = many(24, 10)
	local LIGHTS = { Kit.CYAN, Kit.MAGENTA, AMBER }
	for k = 0, nL - 1 do
		local a = (k / nL) * math.pi * 2
		bead(m, SC + V3(math.cos(a) * 15.85, 0.2, math.sin(a) * 15.85), 0.62, LIGHTS[(k % 3) + 1])
	end
	local function topY(rr)
		return 2.4 + 2.5 * math.sqrt(math.max(0, 1 - (rr / 11) ^ 2))
	end
	local nS = many(12, 6)
	for k = 0, nS - 1 do
		local a = (k / nS) * math.pi * 2 + 0.2
		local d = V3(math.cos(a), 0, math.sin(a))
		local p1 = SC + d * 4.3 + V3(0, topY(4.3) + 0.05, 0)
		local p2 = SC + d * 7.4 + V3(0, topY(7.4) + 0.05, 0)
		local p3 = SC + d * 10.3 + V3(0, topY(10.3) + 0.05, 0)
		rib(m, p1, p2, 0.2, HULL_L, SP)
		rib(m, p2, p3, 0.2, HULL_L, SP)
	end
	for k = 0, many(8, 4) - 1 do
		local a = rad(k * 45 + 10)
		local d = V3(math.cos(a), 0, math.sin(a))
		local at = SC + d * 8.6 + V3(0, topY(8.6), 0)
		local nrm = (d * 0.72 + V3(0, 0.7, 0)).Unit
		Kit.glassy(part(m, BALL, V3(1.25, 1.25, 0.6), CFrame.lookAt(at, at + nrm), C(150, 235, 245), GLASS), 0.2)
		bead(m, at - nrm * 0.1, 0.32, Kit.CYAN)
	end
	local DY = SCY + 4.8
	Kit.glassy(part(m, BALL, V3(11, 6.4, 11), CFrame.new(0, DY, 0), C(150, 235, 245), GLASS), 0.42)
	hoop(m, V3(0, DY, 0), 5.5, 0.6, IRON, nil, METAL, nil, 20)
	for k = 0, 3 do
		for _, s in ipairs({ -1, 1 }) do
			local a = rad(k * 45)
			local d = V3(math.cos(a), 0, math.sin(a)) * s
			rib(m, d * 5.35 + V3(0, DY + 0.3, 0), d * 3.3 + V3(0, DY + 2.5, 0), 0.28, IRON, SP)
			rib(m, d * 3.3 + V3(0, DY + 2.5, 0), V3(0, DY + 3.25, 0), 0.28, IRON, SP)
		end
	end
	limb(m, V3(0, DY + 3.1, 0), V3(0, DY + 4.9, 0), 0.2, IRON, METAL)
	bead(m, V3(0, DY + 5.15, 0), 0.5, RED)
	do
		-- пилот: голова с большими глазами, тело, руки на пульте
		local PC = CFrame.new(0, DY - 2.6, 0.9)
		part(m, BALL, V3(2.4, 2.9, 2.2), PC * CFrame.new(0, 2.9, 0), C(110, 220, 120), SP)
		for _, s in ipairs({ -1, 1 }) do
			part(m, BALL, V3(0.9, 0.55, 0.4), PC * CFrame.new(s * 0.62, 3.15, 0.95) * CFrame.Angles(0, 0, s * rad(-20)), C(20, 22, 30), SP)
			bead(m, PC:PointToWorldSpace(V3(s * 0.5, 3.25, 1.12)), 0.09, WHITE, SP)
			tube(m, { PC:PointToWorldSpace(V3(s * 0.9, 1.4, 0)), PC:PointToWorldSpace(V3(s * 1.3, 1.0, 1.0)), PC:PointToWorldSpace(V3(s * 0.7, 1.3, 1.7)) },
				0.34, 0.28, C(110, 220, 120), C(90, 190, 100), SP)
		end
		part(m, BALL, V3(1.8, 2.2, 1.3), PC * CFrame.new(0, 1.1, 0), C(70, 100, 150), FABRIC)
		part(m, BLOCK, V3(3.2, 0.5, 1.4), PC * CFrame.new(0, 1.2, 2.0), IRON, METAL)
		for k = 0, 2 do
			bead(m, PC:PointToWorldSpace(V3(-0.8 + k * 0.8, 1.5, 2.0)), 0.15, LIGHTS[k + 1])
		end
		part(m, BLOCK, V3(2.0, 2.0, 0.5), PC * CFrame.new(0, 1.6, -1.1), IRON_L, METAL)
	end

	-- ДНИЩЕ: люк, светящийся обруч, плиты, три маршевых сопла с факелами
	local hatch = disc(m, SC - V3(0, 2.75, 0), 7.5, 0.4, IRON_D, METAL)
	hoop(m, SC - V3(0, 2.95, 0), 4.2, 0.5, GREEN, nil, NEON, nil, 20, 0.2)
	glow(hatch, C(120, 255, 190), 30, 1.6)
	-- плиты днища лежат ПО НОРМАЛИ эллипсоида (x/a², y/b²): первая версия
	-- брала нормаль на глаз, внутрь и вниз, — плиты торчали из-под обода
	-- сосульками
	local nB = many(12, 6)
	for k = 0, nB - 1 do
		local a = (k / nB) * math.pi * 2 + 0.26
		local d = V3(math.cos(a), 0, math.sin(a))
		local rr = 10.6
		local yy = -2.6 * math.sqrt(1 - (rr / 15) ^ 2)
		local nrm = (d * (rr / 225) + V3(0, yy / 6.76, 0)).Unit
		local at = SC + d * rr + V3(0, yy, 0) + nrm * 0.02
		part(m, BLOCK, V3(3.0, 0.16, 2.4), CFrame.lookAt(at, at + nrm) * CFrame.Angles(rad(-90), 0, 0) * CFrame.Angles(0, -a, 0), (k % 2 == 0) and HULL_D or C(180, 186, 206), METAL)
	end
	for k = 0, 2 do
		local a = rad(90 + k * 120)
		local at = SC + V3(math.cos(a) * 10.4, -2.4, math.sin(a) * 10.4)
		part(m, BALL, V3(2.4, 1.7, 2.4), CFrame.new(at), IRON_L, METAL)
		disc(m, at - V3(0, 0.95, 0), 1.6, 0.2, Kit.CYAN, NEON)
		beam(hatch, at - V3(0, 1.0, 0), at - V3(0, 4.8, 0), 1.4, 0.2, Kit.CYAN, WHITE, 0.25, 1, { name = "Thruster" })
	end

	-- ТРАКТОРНЫЙ ЛУЧ: широкая лента и текстурное ядро (текстура бежит
	-- вверх, к тарелке — Attachment0 у люка), кольца сканера, зелёные
	-- искры, след луча на лужайке тремя обручами
	local ground = V3(0, YS + 0.4, 0.5)
	beam(hatch, SC - V3(0, 3.0, 0), ground, 6.5, 15.5, C(120, 255, 190), C(120, 255, 190), 0.5, 0.82,
		{ name = "Tractor", tex = TEX_WAVES, texLen = 5, speed = 0.45, emission = 0.55 })
	beam(hatch, SC - V3(0, 3.0, 0), ground, 3.0, 5.0, WHITE, C(160, 255, 210), 0.35, 0.9,
		{ name = "TractorCore", tex = TEX_STAR, texLen = 3, speed = 0.7, emission = 0.6 })
	for k = 1, 4 do
		local y = SCY - 3 - k * 4.2
		hoop(m, V3(0, y, 0.4), coneR(y) * 0.98, 0.42, C(170, 255, 210), nil, GLASS, nil, 18, 0.45)
	end
	speck(m, V3(0, G + 12, 0.4), 4.6, 8, 26, 0.26, { GREEN, WHITE, C(200, 255, 230) }, 20401, NEON)
	for i, rr in ipairs({ 8.4, 6.8, 5.2 }) do
		hoop(m, V3(0, G + 0.78, 0.4), rr, 0.3, GREEN, nil, NEON, nil, 22, 0.25 + i * 0.05)
	end
	beam(hatch, SC + V3(0, 0.2, 15.6), V3(5.5, G + 0.85, 9.6), 0.25, 0.5, RED, RED, 0.35, 0.7, { name = "Scan", emission = 0.6 })

	-- ЗАБОР-ШТАКЕТНИК с калиткой на +Z, указатель, пугало, цветы, трава
	local FR = 9.6
	local nFe = many(22, 10)
	for k = 0, nFe - 1 do
		local a = (k + 0.5) / nFe * math.pi * 2
		if math.abs(math.atan2(math.sin(a), math.cos(a))) > 0.42 then
			local x, z = math.sin(a) * FR, math.cos(a) * FR
			limb(m, V3(x, G + 0.6, z), V3(x, G + 2.5, z), 0.36, C(226, 214, 190), WOOD)
			part(m, BALL, V3(0.5, 0.5, 0.5), CFrame.new(x, G + 2.65, z), C(226, 214, 190), WOOD)
		end
	end
	hoop(m, V3(0, G + 1.35, 0), FR, 0.22, C(214, 200, 176), nil, WOOD, nil, 26)
	hoop(m, V3(0, G + 2.05, 0), FR, 0.22, C(214, 200, 176), nil, WOOD, nil, 26)
	for _, s in ipairs({ -1, 1 }) do
		local x = s * math.sin(0.42) * FR
		local z = math.cos(0.42) * FR
		limb(m, V3(x, G + 0.6, z), V3(x, G + 3.6, z), 0.5, C(200, 180, 150), WOOD)
		part(m, BALL, V3(0.8, 0.8, 0.8), CFrame.new(x, G + 3.85, z), GOLD, METAL)
	end
	do
		local pts = {}
		local na = many(7, 4)
		for i = 0, na do
			local t = i / na
			local a = math.pi * (1 - t)
			pts[i + 1] = V3(math.cos(a) * math.sin(0.42) * FR, G + 3.7 + math.sin(a) * 1.6, math.cos(0.42) * FR)
		end
		tube(m, pts, 0.3, 0.3, C(200, 180, 150), C(200, 180, 150), WOOD)
		bead(m, V3(0, G + 4.9, math.cos(0.42) * FR), 0.35, AMBER)
	end
	limb(m, V3(5.4, G + 0.6, 9.0), V3(5.4, G + 3.6, 9.0), 0.3, C(150, 100, 60), WOOD)
	part(m, BLOCK, V3(2.6, 1.2, 0.2), CFrame.new(5.4, G + 3.3, 9.05) * CFrame.Angles(0, rad(-15), 0), C(190, 150, 100), WOOD)
	rib(m, V3(4.5, G + 3.3, 9.2), V3(6.2, G + 3.3, 9.2), 0.14, Kit.MAGENTA, NEON)
	do
		local sx, sz = 7.2, 2.5
		limb(m, V3(sx, G + 0.7, sz), V3(sx, G + 5.2, sz), 0.3, C(112, 72, 44), WOOD)
		limb(m, V3(sx - 1.7, G + 4.3, sz), V3(sx + 1.7, G + 4.3, sz), 0.24, C(112, 72, 44), WOOD)
		part(m, BALL, V3(1.6, 2.0, 1.0), CFrame.new(sx, G + 3.9, sz), C(210, 170, 90), FABRIC)
		part(m, BALL, V3(1.1, 1.1, 1.1), CFrame.new(sx, G + 5.5, sz), C(240, 220, 170), FABRIC)
		disc(m, V3(sx, G + 6.05, sz), 2.0, 0.2, C(90, 60, 40), FABRIC)
		part(m, BALL, V3(1.2, 0.9, 1.2), CFrame.new(sx, G + 6.4, sz), C(90, 60, 40), FABRIC)
		for _, s in ipairs({ -1, 1 }) do
			Common.tuft(m, V3(sx + s * 1.7, G + 4.3, sz), V3(s, -0.4, 0), 5, 1.1, 0.12, 0.5, { C(220, 180, 100), C(200, 160, 80) }, 20501 + s, FABRIC)
		end
		bead(m, V3(sx - 0.25, G + 5.6, sz + 0.5), 0.1, IRON_D, SP)
		bead(m, V3(sx + 0.25, G + 5.6, sz + 0.5), 0.1, IRON_D, SP)
	end
	local FLOWER = { Kit.CYAN, Kit.MAGENTA, AMBER, WHITE }
	for i = 1, many(12, 6) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(6.6, 8.8)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = rng:NextNumber(0.9, 1.5)
		limb(m, V3(x, G + 0.65, z), V3(x, G + 0.65 + h, z), 0.2, LEAF_D, GRASSM)
		part(m, BALL, V3(1.0, 0.45, 1.0), CFrame.new(x, G + 0.7 + h, z), FLOWER[(i % #FLOWER) + 1], NEON)
		bead(m, V3(x, G + 0.9 + h, z), 0.16, GOLD, SP)
	end
	for _ = 1, many(28, 10) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(6.2, 9.0)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local lean = V3(rng:NextNumber(-0.5, 0.5), 1, rng:NextNumber(-0.5, 0.5)).Unit
		limb(m, V3(x, G + 0.6, z), V3(x, G + 0.6, z) + lean * rng:NextNumber(1.0, 1.8), 0.3, (rng:NextNumber() < 0.5) and LAWN_D or LEAF, GRASSM)
	end

	-- ЗОНД на орбите вокруг тарелки, кратеры, камни, звёзды
	local oc = SC + V3(0, 3, 0)
	local rot = Kit.orbit(m, oc, 18, CFrame.Angles(rad(22), 0, rad(8)), Kit.MAGENTA, 0.3)
	local phi = rad(75)
	local probe = oc + rot:VectorToWorldSpace(V3(math.cos(phi) * 18, 0, math.sin(phi) * 18))
	part(m, BALL, V3(1.2, 1.2, 1.2), CFrame.new(probe), IRON_L, METAL)
	for _, s in ipairs({ -1, 1 }) do
		Kit.glassy(part(m, BLOCK, V3(1.8, 0.8, 0.1), CFrame.new(probe + V3(s * 1.4, 0, 0)), PANEL, GLASS), 0.1)
	end
	bead(m, probe + V3(0, 0, 0.7), 0.22, RED)
	limb(m, probe + V3(0, 0.5, 0), probe + V3(0, 1.6, 0), 0.08, IRON_L, METAL)
	Kit.crater(m, V3(11.4, G + 0.05, -5.0), 1.5, Kit.DUST_L, Kit.INK, 20601)
	Kit.crater(m, V3(-11.0, G + 0.05, 4.2), 1.3, Kit.DUST_L, Kit.INK, 20602)
	ring(m, V3(0, G + 0.1, 0), 12.4, 12, 1.0, { Kit.DUST_L, Kit.DUST, Kit.INK_L }, 20603, SLATE, 0.15, 0.6)
	speck(m, SC + V3(0, 2, 0), 24, 12, 30, 0.32, { WHITE, Kit.CYAN, Kit.MAGENTA }, 20701, NEON)
end

----------------------------------------------------------------
-- C · ЧЕРВОТОЧИНА
----------------------------------------------------------------
local function Wormhole(m)
	local RX = 12
	mound(m, RX, Kit.DUST_L, Kit.DUST, SLATE)
	local G = RX * 0.52
	local rng = Random.new(30303)
	local RC = V3(0, G + 17.5, 0)             -- центр кольца
	local R = 13

	-- КОЛЬЦО: обсидиановый обод, неоновые внутренний и внешний обручи,
	-- руны по лицу, зажимы, зубья по кромке, студы
	hoop(m, RC, R, 3.2, Kit.OBSIDIAN, nil, SLATE, ROT_XY, 44, nil, 18)
	hoop(m, RC + V3(0, 0, 0.3), 11.2, 0.8, Kit.CYAN, nil, NEON, ROT_XY, 40, 0.15, 16)
	hoop(m, RC, 14.9, 0.55, Kit.MAGENTA, nil, NEON, ROT_XY, 40, 0.2, 14)
	local nR = many(18, 8)
	for k = 0, nR - 1 do
		local a = (k / nR) * math.pi * 2 + 0.15
		local p = part(m, BLOCK, V3(0.8, 1.7, 0.16), CFrame.new(RC + V3(math.cos(a) * R, math.sin(a) * R, 1.62)) * CFrame.Angles(0, 0, a - rad(90)),
			(k % 2 == 0) and Kit.CYAN or Kit.MAGENTA, NEON)
		p.Transparency = 0.05
	end
	for k = 0, 7 do
		local a = rad(k * 45)
		local cf = CFrame.new(RC + V3(math.cos(a) * R, math.sin(a) * R, 0)) * CFrame.Angles(0, 0, a - rad(90))
		part(m, BLOCK, V3(2.0, 3.4, 3.9), cf, IRON_D, METAL)
		part(m, BLOCK, V3(2.3, 1.2, 4.1), cf, IRON, METAL)
		bead(m, cf:PointToWorldSpace(V3(0, 0, 2.05)), 0.34, WHITE)
		bead(m, cf:PointToWorldSpace(V3(0, 0, -2.05)), 0.34, WHITE)
	end
	local nT = many(24, 10)
	for k = 0, nT - 1 do
		local a = (k / nT) * math.pi * 2 + 0.13
		part(m, BLOCK, V3(0.8, 1.5, 1.0), CFrame.new(RC + V3(math.cos(a) * 15.3, math.sin(a) * 15.3, 0)) * CFrame.Angles(0, 0, a - rad(90)), Kit.OBSIDIAN, SLATE)
	end
	local nSt = many(22, 8)
	for k = 0, nSt - 1 do
		local a = (k / nSt) * math.pi * 2 + 0.05
		bead(m, RC + V3(math.cos(a) * 12.4, math.sin(a) * 12.4, 1.55), 0.22, WHITE)
	end
	-- гироскоп: второе кольцо наклонено вокруг X
	local gyro = CFrame.Angles(rad(90), 0, 0) * CFrame.Angles(rad(28), 0, 0)
	hoop(m, RC, 16.6, 0.5, IRON_L, nil, METAL, gyro, 40, nil, 14)
	for k = 0, 3 do
		local a = rad(k * 90 + 45)
		local p = RC + gyro:VectorToWorldSpace(V3(math.cos(a) * 16.6, 0, math.sin(a) * 16.6))
		part(m, BALL, V3(1.3, 1.3, 1.3), CFrame.new(p), IRON, METAL)
		bead(m, p, 0.3, Kit.CYAN)
	end

	-- ВОРОНКА: линза спереди, стопка дисков в глубину (каждый ýже,
	-- ярче и плотнее), ядро с лампой в самой глубине
	-- ВОРОНКА против светлого неба. Кольцо стоит вертикально, за ним небо,
	-- и стопка полупрозрачных дисков читалась не глубиной, а мишенью:
	-- в центре сходятся все слои, и небо сквозь них белит ядро. Поэтому
	-- дно туннеля — ОПАКОВАЯ тёмная плита, стенки — опаковые неоновые
	-- обручи, всё ýже и белее в глубину, и лишь два мягких диска-заливки.
	-- ЛИНЗЫ НЕТ. Стеклянный диск перед воронкой, даже тёмный и на
	-- прозрачности 0.8, красил весь неон за собой в сине-серые полосы:
	-- Glass — не альфа-смешение, он мутит и тонирует всё позади. Стенки —
	-- толстые неоновые кольца почти вплотную (тонкие обручи оставляли
	-- сбоку просвет мимо кромки дна, и сквозь него шло небо), у входа
	-- тёмно-фиолетовые и толстые, в глубине бело-бирюзовые и тоньше.
	-- Самая дальняя чёрная плита (23.4 в поперечнике, шире кольца) снята
	-- по слову владельца (20 сентября 2026: «убрал бы самый последний
	-- диск, чёрный, большой и без ничего»): сзади кольцо теперь открыто,
	-- дно туннеля — тёмно-синий диск 16 внутри обручей.
	vdisc(m, CFrame.new(RC + V3(0, 0, -10.6)), 16.0, 0.5, C(18, 14, 48), SP)
	vdisc(m, CFrame.new(RC + V3(0, 0, -5.0)), 13.0, 0.4, C(60, 30, 120), SP).Transparency = 0.7
	local WALL = { C(48, 26, 110), Kit.VIOLET, C(190, 70, 220), Kit.MAGENTA, Kit.CYAN, C(220, 250, 255) }
	for k = 1, 6 do
		hoop(m, RC + V3(0, 0, -1.2 - (k - 1) * 2.0), 10.6 - (k - 1) * 1.5, 2.0 - (k - 1) * 0.16, WALL[k], nil, NEON, ROT_XY, 26, 0.15, 14)
	end
	local nLn = many(12, 6)
	for k = 0, nLn - 1 do
		local a = (k / nLn) * math.pi * 2 + 0.2
		local ln = vein(m, RC + V3(math.cos(a) * 10.6, math.sin(a) * 10.6, 0.5), RC + V3(math.cos(a) * 1.4, math.sin(a) * 1.4, -8.2), 0.22,
			({ Kit.CYAN, Kit.MAGENTA, WHITE })[(k % 3) + 1], NEON)
		if ln then
			ln.Transparency = 0.35
		end
	end
	local core = bead(m, RC + V3(0, 0, -9.6), 1.4, WHITE)
	part(m, BALL, V3(5.6, 5.6, 5.6), CFrame.new(RC + V3(0, 0, -9.6)), Kit.VIOLET_L, SP).Transparency = 0.65
	glow(core, C(200, 160, 255), 36, 1.7)

	-- СПИРАЛЬ ЗВЁЗД со шлейфами — три с половиной оборота с кромки в глубину
	local nS = many(64, 24)
	local STARS = { WHITE, Kit.CYAN, Kit.MAGENTA }
	local function spiral(t)
		local a = t * math.pi * 2 * 3.4 + 0.4
		local r = 12.2 * (1 - t) ^ 0.75 + 0.6
		return RC + V3(math.cos(a) * r, math.sin(a) * r, 0.8 - t * 10.5)
	end
	for i = 1, nS do
		local t = (i - 0.5) / nS
		local p = spiral(t)
		local sz = 0.9 - t * 0.4
		local col = STARS[(i % 3) + 1]
		bead(m, p, sz * 0.5, col)
		local back = (spiral(math.max(0, t - 0.015)) - p)
		if back.Magnitude > 0.05 then
			back = back.Unit
			for k = 1, 2 do
				local b = bead(m, p + back * (sz * 1.35 * k), sz * (0.32 - k * 0.08), col)
				b.Transparency = 0.25 + k * 0.28
			end
		end
	end
	-- четыре Beam-рукава втягиваются с кромки к ядру (текстура бежит
	-- к Attachment0 — он у ядра), изгиб в плоскости кольца
	for k = 0, 3 do
		local a0 = rad(k * 90 + 20)
		local p0 = RC + V3(math.cos(a0) * 12.4, math.sin(a0) * 12.4, 0.7)
		local a1 = a0 + rad(170)
		local p1 = RC + V3(math.cos(a1) * 1.8, math.sin(a1) * 1.8, -8.2)
		local chord = (p0 - p1) * V3(1, 1, 0)
		local right = V3(-chord.Y, chord.X, 0).Unit
		beam(core, p1, p0, 0.6, 3.0, (k % 2 == 0) and Kit.CYAN or Kit.MAGENTA, WHITE, 0.3, 0.75,
			{ name = "Arm", tex = TEX_STAR, texLen = 4, speed = 0.6, curve = 6.5, right = right, emission = 0.55 })
	end
	-- молнии по ободу
	for k = 0, 2 do
		local a = rad(k * 120 + 35)
		local b = a + rad(48)
		local p0 = RC + V3(math.cos(a) * 12.6, math.sin(a) * 12.6, 1.4)
		local p1 = RC + V3(math.cos(b) * 12.6, math.sin(b) * 12.6, 1.4)
		beam(core, p0, p1, 0.5, 0.5, Kit.CYAN, WHITE, 0.3, 0.3, { name = "Arc", tex = TEX_STAR, texLen = 1.6, speed = 1.2, curve = 1.8, right = Vector3.zAxis, emission = 0.6 })
	end

	-- РЯБЬ ГОРИЗОНТА: три стеклянных кольца перед порталом, всё ýже
	for i, spec in ipairs({ { 3.2, 9.6 }, { 5.8, 7.6 }, { 8.2, 5.6 } }) do
		hoop(m, RC + V3(0, 0, spec[1]), spec[2], 0.3, (i % 2 == 0) and Kit.MAGENTA or Kit.CYAN, nil, GLASS, ROT_XY, 22, 0.6)
	end

	-- ОБЛОМКИ летят в портал: осколки обсидиана остриём к центру,
	-- у пяти — Beam-росчерк позади; камни с жилами
	local nF = many(14, 7)
	for i = 1, nF do
		local rr = rng:NextNumber(5, 15)
		local a = rng:NextNumber(0, math.pi * 2)
		local z = rng:NextNumber(2.5, 12)
		local p = RC + V3(math.cos(a) * rr, math.sin(a) * rr * 0.8, z)
		if p.Y < G + 2.5 then
			p = V3(p.X, G + 2.5 + rng:NextNumber(0, 3), p.Z)
		end
		local len = rng:NextNumber(2.2, 4.6)
		local rot = CFrame.lookAt(p, RC).Rotation * CFrame.Angles(rad(-90), 0, 0)
		Kit.shard(m, p, len, rng:NextNumber(0.7, 1.3), Kit.OBSIDIAN, (i % 2 == 0) and Kit.CYAN or Kit.MAGENTA, rot, 30401 + i)
		if i % 3 == 1 then
			local dir = (RC - p).Unit
			beam(core, p - dir * len * 1.6, p, 0.15, 0.7, (i % 2 == 0) and Kit.CYAN or Kit.MAGENTA, WHITE, 1, 0.35, { name = "Streak", emission = 0.55 })
		end
	end
	for i = 1, many(10, 5) do
		local rr = rng:NextNumber(6, 14)
		local a = rng:NextNumber(0, math.pi * 2)
		local z = rng:NextNumber(3, 11)
		local p = RC + V3(math.cos(a) * rr, math.sin(a) * rr * 0.7, z)
		if p.Y < G + 2 then
			p = V3(p.X, G + 2 + rng:NextNumber(0, 2), p.Z)
		end
		local s = rng:NextNumber(0.8, 1.9)
		part(m, BALL, V3(s * 1.3, s, s * 1.1), CFrame.new(p) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0), (i % 2 == 0) and Kit.DUST or Kit.INK_L, SLATE)
		local v = vein(m, p + V3(-s * 0.5, s * 0.2, s * 0.5), p + V3(s * 0.4, -s * 0.3, s * 0.4), 0.18, Kit.CYAN, NEON)
		if v then
			v.Transparency = 0.2
		end
	end
	-- камни поднимаются с земли по спирали к кольцу, за каждым нить света
	for i = 1, many(10, 5) do
		local t = (i - 0.5) / 10
		local p = V3(math.cos(t * 5.2) * (6.5 - t * 3), G + 1.2 + t * 9.5, 3 + math.sin(t * 5.2) * (4 - t * 2))
		local s = 0.7 + (1 - t) * 0.8
		part(m, BALL, V3(s * 1.2, s * 0.9, s), CFrame.new(p) * CFrame.Angles(t * 3, i, 0), Kit.DUST_L, SLATE)
		local v = vein(m, p - V3(0, 1.4 + t * 1.5, 0), p, 0.14, Kit.CYAN, NEON)
		if v then
			v.Transparency = 0.45
		end
	end

	-- ПИЛОНЫ-КОГТИ держат кольцо снизу; жила силы по каждому
	for _, s in ipairs({ -1, 1 }) do
		local base = V3(s * 9.6, G, 2.0)
		local grip = RC + V3(s * 7.2, -10.8, 0)
		part(m, BLOCK, V3(4.2, 1.2, 3.6), CFrame.new(base + V3(0, 0.5, 0)) * CFrame.Angles(0, s * rad(12), 0), Kit.INK_L, SLATE)
		tube(m, { base + V3(0, 0.4, 0), base:Lerp(grip, 0.5) + V3(s * 1.4, 0, 0.9), grip }, 2.8, 1.6, Kit.OBSIDIAN, Kit.INK_L, SLATE)
		for _, o in ipairs({ V3(0, 0, 2.1), V3(0, 0, -2.1), V3(s * 2.0, -0.6, 0) }) do
			part(m, BLOCK, V3(0.75, 2.8, 0.75), CFrame.new(grip + o) * CFrame.Angles(0, 0, s * rad(-35)), IRON_L, METAL)
		end
		local v1 = vein(m, base + V3(0, 1.1, 0), base:Lerp(grip, 0.5) + V3(s * 2.6, 0, 0.9), 0.32, Kit.MAGENTA, NEON)
		local v2 = vein(m, base:Lerp(grip, 0.5) + V3(s * 2.6, 0, 0.9), grip + V3(s * 0.4, -0.9, 0.9), 0.28, Kit.MAGENTA, NEON)
		if v1 then
			v1.Transparency = 0.2
		end
		if v2 then
			v2.Transparency = 0.2
		end
		bead(m, base + V3(0, 1.5, 1.6), 0.5, Kit.MAGENTA)
	end

	-- КРАТЕР, трещины, мегалиты с рунами и жилы к кратеру, плиты, камни
	Kit.crater(m, V3(0, G + 0.35, 1.5), 5.5, Kit.DUST_L, Kit.INK, 30501)
	local nCr = many(8, 4)
	for k = 0, nCr - 1 do
		local a = (k / nCr) * math.pi * 2 + 0.3
		local d = V3(math.cos(a), 0, math.sin(a))
		local p0 = V3(0, G + 0.08, 1.5) + d * 5.8
		local p1 = p0 + d * 2.6 + V3(math.sin(k), 0, math.cos(k)) * 0.7
		local p2 = p1 + d * 2.0 + V3(math.cos(k * 2), 0, math.sin(k * 2)) * 0.6
		local va = vein(m, p0, p1, 0.36, Kit.MAGENTA, NEON)
		local vb = vein(m, p1, p2, 0.26, Kit.MAGENTA, NEON)
		if va then
			va.Transparency = 0.3
		end
		if vb then
			vb.Transparency = 0.4
		end
	end
	for k = 0, 7 do
		local a = rad(k * 45 + 22.5)
		local d = V3(math.cos(a), 0, math.sin(a))
		local front = math.max(0, math.sin(a))          -- ближе к зрителю (+Z) — ниже
		local h = 6.2 - front * 2.6
		local base = d * 11.3 + V3(0, G, 0)
		local cf = CFrame.new(base + V3(0, h / 2 - 0.3, 0)) * CFrame.Angles(0, -a + rad(90), 0) * CFrame.Angles(rad(-8), 0, 0)
		part(m, BLOCK, V3(1.7, h, 1.3), cf, Kit.INK_L, SLATE)
		part(m, BLOCK, V3(1.9, 0.6, 1.5), cf * CFrame.new(0, h / 2 + 0.2, 0), Kit.OBSIDIAN, SLATE)
		local r0 = cf:PointToWorldSpace(V3(0, -h * 0.3, -0.7))
		local r1 = cf:PointToWorldSpace(V3(0, h * 0.3, -0.7))
		local rv = vein(m, r0, r1, 0.3, Kit.CYAN, NEON)
		if rv then
			rv.Transparency = 0.2
		end
		if k % 2 == 0 then
			Kit.shard(m, cf:PointToWorldSpace(V3(0, h / 2 + 0.5, 0)) + V3(0, 1.2, 0), 2.6, 0.8, Kit.OBSIDIAN, Kit.CYAN, CFrame.Angles(rng:NextNumber(-0.3, 0.3), a, rng:NextNumber(-0.3, 0.3)), 30601 + k)
		end
		local c0 = base + V3(0, 0.1, 0) - d * 1.2
		local c1 = V3(0, G + 0.1, 1.5) + d * 6.2
		local cv = vein(m, c0, c1, 0.3, Kit.CYAN, NEON)
		if cv then
			cv.Transparency = 0.35
		end
	end
	for _ = 1, many(12, 6) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(6.8, 10.4)
		part(m, BLOCK, V3(rng:NextNumber(1.6, 2.8), 0.25, rng:NextNumber(1.2, 2.0)),
			CFrame.new(math.cos(a) * d, G + 0.12, math.sin(a) * d) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), (rng:NextNumber() < 0.5) and Kit.OBSIDIAN or Kit.INK_L, SLATE)
	end
	ring(m, V3(0, G + 0.1, 0), 12.6, 12, 1.1, { Kit.DUST_L, Kit.DUST, Kit.INK_L }, 30701, SLATE, 0.15, 0.6)
	speck(m, RC, 20, 14, 34, 0.34, { WHITE, Kit.CYAN, Kit.MAGENTA }, 30801, NEON)
	speck(m, RC + V3(0, 0, -4), 6, 5, 20, 0.2, { WHITE, Kit.VIOLET_L }, 30802, NEON)
end

----------------------------------------------------------------
-- D · СВЯТИЛИЩЕ АСТРОНАВТА
----------------------------------------------------------------
local function AstronautShrine(m)
	local RX = 12
	mound(m, RX, Kit.DUST_L, Kit.DUST, SLATE)
	local G = RX * 0.52
	local rng = Random.new(40404)

	-- ЛУННЫЙ ХОЛМ: три купола на насыпи; hillY — высота поверхности
	local HILLS = { { 0, G + 0.6, -1.5, 8.5, 2.8, 7.5 }, { 1.5, G + 2.2, -0.5, 5.5, 2.0, 5.0 }, { -4.5, G + 1.3, 3.0, 3.0, 1.2, 2.5 } }
	for _, h in ipairs(HILLS) do
		part(m, BALL, V3(h[4] * 2, h[5] * 2, h[6] * 2), CFrame.new(h[1], h[2], h[3]), Kit.DUST_L, SLATE)
	end
	local function hillY(x, z)
		local y = domeY(RX, x, z)
		for _, h in ipairs(HILLS) do
			local q = ((x - h[1]) / h[4]) ^ 2 + ((z - h[3]) / h[6]) ^ 2
			if q < 1 then
				y = math.max(y, h[2] + h[5] * math.sqrt(1 - q))
			end
		end
		return y
	end
	for _ = 1, many(28, 10) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(3, 12.5)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local s = rng:NextNumber(0.3, 0.8)
		part(m, BALL, V3(s * 1.3, s * 0.8, s), CFrame.new(x, hillY(x, z) + s * 0.2, z) * CFrame.Angles(0, a, 0), (rng:NextNumber() < 0.5) and Kit.DUST or Kit.INK_L, SLATE)
	end

	-- ПОСТАМЕНТ: три ступени-диска с золотым ободом (лампа — в нём)
	local PX, PZ = 1.5, -0.5
	local P0 = V3(PX, hillY(PX, PZ), PZ)
	disc(m, P0 + V3(0, 0.3, 0), 8.5, 0.6, IRON_L, SLATE)
	disc(m, P0 + V3(0, 0.9, 0), 7.0, 0.6, C(150, 148, 168), SLATE)
	local top = disc(m, P0 + V3(0, 1.55, 0), 5.5, 0.7, IRON_L, SLATE)
	hoop(m, P0 + V3(0, 1.95, 0), 2.75, 0.25, GOLD, nil, METAL, nil, 20)
	glow(top, C(255, 220, 140), 30, 1.6)
	local YP = P0.Y + 1.9

	-- АСТРОНАВТ: рама T — ноги в нуле, +Z лицо к зрителю, s — рост статуи
	local s = 1.65
	local T = CFrame.new(PX, YP, PZ) * CFrame.Angles(0, rad(180), 0)   -- лицо статуи (её −Z) — к зрителю
	local function TP(x, y, z)
		return T:PointToWorldSpace(V3(x * s, y * s, z * s))
	end
	local function TC(x, y, z)
		return T * CFrame.new(x * s, y * s, z * s)
	end
	for _, sx in ipairs({ -1, 1 }) do
		part(m, BLOCK, V3(1.0, 0.7, 1.7) * s, TC(sx * 0.62, 0.35, 0.1), HULL_D, FABRIC)
		tube(m, { TP(sx * 0.62, 0.6, 0), TP(sx * 0.66, 1.9, 0.05), TP(sx * 0.62, 3.2, -0.05) }, 0.72 * s, 0.6 * s, HULL, HULL_L, FABRIC)
		part(m, BALL, V3(0.78, 0.78, 0.78) * s, TC(sx * 0.66, 1.9, 0.05), HULL_D, FABRIC)
		part(m, BALL, V3(0.92, 0.92, 0.92) * s, TC(sx * 1.25, 5.25, 0), HULL_D, FABRIC)
	end
	part(m, BALL, V3(1.9, 1.0, 1.3) * s, TC(0, 3.3, 0), HULL, FABRIC)
	part(m, BALL, V3(2.3, 2.5, 1.7) * s, TC(0, 4.5, 0), HULL, FABRIC)
	hoop(m, TP(0, 3.7, 0), 1.0 * s, 0.16 * s, IRON, nil, METAL, nil, 14)
	part(m, BLOCK, V3(1.1, 0.8, 0.35) * s, TC(0, 4.6, -0.95), IRON_L, METAL)
	for k = 0, 2 do
		bead(m, TP(-0.3 + k * 0.3, 4.75, -1.14), 0.07 * s, ({ Kit.CYAN, RED, AMBER })[k + 1])
	end
	part(m, BLOCK, V3(1.8, 2.4, 1.0) * s, TC(0, 4.7, 1.2), IRON_L, METAL)
	part(m, BLOCK, V3(0.6, 1.2, 0.3) * s, TC(-0.5, 5.9, 1.4), IRON_L, METAL)
	for _, sx in ipairs({ -1, 1 }) do
		tube(m, { TP(sx * 0.9, 4.2, 1.1), TP(sx * 1.2, 3.8, 0.3), TP(sx * 0.6, 4.4, -0.85) }, 0.16 * s, 0.16 * s, HULL_D, HULL_D, SP)
		part(m, BLOCK, V3(0.5, 0.4, 0.1) * s, TC(sx * 1.2, 5.35, -0.4), (sx < 0) and Kit.CYAN or Kit.MAGENTA, NEON)
	end
	for k = 0, 3 do
		local a = rad(k * 45 + 22)
		rib(m, TP(math.cos(a) * 1.0, 3.6, -math.sin(a) * 0.6), TP(math.cos(a) * 1.1, 5.3, -math.sin(a) * 0.65), 0.1 * s, HULL_D, SP)
	end
	-- правая рука на древке, левая машет
	tube(m, { TP(1.25, 5.25, 0), TP(1.95, 4.3, -0.6), TP(1.8, 3.6, -1.3) }, 0.62 * s, 0.52 * s, HULL, HULL_L, FABRIC)
	part(m, BALL, V3(0.62, 0.62, 0.62) * s, TC(1.8, 3.6, -1.3), HULL_D, FABRIC)
	tube(m, { TP(-1.25, 5.25, 0), TP(-2.2, 5.9, -0.2), TP(-2.05, 7.0, -0.4) }, 0.62 * s, 0.52 * s, HULL, HULL_L, FABRIC)
	part(m, BALL, V3(0.62, 0.62, 0.62) * s, TC(-2.05, 7.0, -0.4), HULL_D, FABRIC)
	-- шлем: сфера, золотой визор, шейное кольцо, фонарики, блик
	part(m, BALL, V3(1.9, 1.9, 1.9) * s, TC(0, 6.55, 0), HULL, SP)
	Kit.glassy(part(m, BALL, V3(1.45, 1.15, 0.9) * s, TC(0, 6.55, -0.72), GOLD, GLASS), 0.1)
	part(m, BALL, V3(0.5, 0.25, 0.15) * s, TC(-0.4, 6.85, -1.16), HULL_L, SP)
	hoop(m, TP(0, 5.72, 0), 0.72 * s, 0.16 * s, IRON, nil, METAL, nil, 12)
	for _, sx in ipairs({ -1, 1 }) do
		bead(m, TP(sx * 0.88, 7.0, -0.5), 0.1 * s, WHITE)
	end
	-- ФЛАГ: древко от постамента через правую руку, полотнище с рейкой,
	-- синее поле, две полосы и звезда
	local FB = TP(2.4, -0.2, -1.35)
	limb(m, FB, TP(2.4, 7.4, -1.35), 0.14 * s, IRON_L, METAL)
	part(m, BALL, V3(0.3, 0.3, 0.3) * s, TC(2.4, 7.55, -1.35), GOLD, METAL)
	part(m, BLOCK, V3(2.7, 1.7, 0.1) * s, TC(3.75, 6.5, -1.35), C(24, 30, 80), FABRIC)
	limb(m, TP(2.4, 7.35, -1.35), TP(5.1, 7.35, -1.35), 0.08 * s, IRON_L, METAL)
	for _, dy in ipairs({ -0.45, 0.45 }) do
		part(m, BLOCK, V3(2.7, 0.2, 0.12) * s, TC(3.75, 6.5 + dy, -1.35), Kit.MAGENTA, FABRIC)
	end
	star5(m, TC(3.1, 6.5, -1.42), 0.32 * s, WHITE)
	-- заклёпки на скафандре
	for i = 1, many(10, 4) do
		local a = i * 1.1
		bead(m, TP(math.cos(a) * 1.15, 4.0 + (i % 3) * 0.4, -math.sin(a) * 0.85), 0.05 * s, IRON_L, SP)
	end

	-- СВЯТИЛИЩЕ вокруг постамента: венок неоновых цветов, цепная ограда,
	-- фонари-клетки, кристаллы, каирны, подношения, вымпелы
	local nFl = many(18, 8)
	for k = 0, nFl - 1 do
		local a = (k / nFl) * math.pi * 2 + 0.1
		local x, z = PX + math.cos(a) * 4.7, PZ + math.sin(a) * 4.7
		local y = hillY(x, z)
		limb(m, V3(x, y, z), V3(x, y + 0.7, z), 0.14, LEAF_D, GRASSM)
		part(m, BALL, V3(0.95, 0.22, 0.95), CFrame.new(x, y + 0.75, z), ({ Kit.CYAN, Kit.MAGENTA, WHITE })[(k % 3) + 1], NEON)
		bead(m, V3(x, y + 0.9, z), 0.14, GOLD, SP)
	end
	local nPo = many(10, 5)
	for k = 0, nPo - 1 do
		local a = (k / nPo) * math.pi * 2 + rad(18)
		local x, z = PX + math.cos(a) * 5.6, PZ + math.sin(a) * 5.6
		local y = hillY(x, z)
		limb(m, V3(x, y, z), V3(x, y + 1.2, z), 0.2, IRON, METAL)
		part(m, BALL, V3(0.4, 0.4, 0.4), CFrame.new(x, y + 1.3, z), GOLD, METAL)
	end
	do
		local pts = {}
		local n = many(30, 12)
		for i = 0, n do
			local a = (i / n) * math.pi * 2 + rad(18)
			local x, z = PX + math.cos(a) * 5.6, PZ + math.sin(a) * 5.6
			local sag = 0.3 * math.abs(math.sin((i / n) * math.pi * nPo))
			pts[i + 1] = V3(x, hillY(x, z) + 1.05 - sag, z)
		end
		tube(m, pts, 0.12, 0.12, GOLD_D, GOLD_D, METAL)
	end
	for k = 0, many(6, 3) - 1 do
		local a = rad(k * 60 + 30)
		local x, z = PX + math.cos(a) * 7.0, PZ + math.sin(a) * 7.0
		local y = hillY(x, z)
		limb(m, V3(x, y, z), V3(x, y + 1.7, z), 0.28, IRON, METAL)
		lantern(m, V3(x, y + 2.6, z), 0.6, (k % 2 == 0) and GOLD or Kit.CYAN)
	end
	for k = 0, 3 do
		local a = rad(k * 90 + 65)
		local x, z = PX + math.cos(a) * 8.2, PZ + math.sin(a) * 8.2
		Kit.shard(m, V3(x, hillY(x, z) + 1.3, z), 3.0, 0.95, Kit.OBSIDIAN, (k % 2 == 0) and Kit.CYAN or Kit.MAGENTA,
			CFrame.Angles(rng:NextNumber(-0.25, 0.25), a, rng:NextNumber(-0.25, 0.25)), 40501 + k)
	end
	for k = 0, 2 do
		local a = rad(k * 120 + 100)
		local x, z = PX + math.cos(a) * 9.4, PZ + math.sin(a) * 9.4
		local y = hillY(x, z)
		for j = 0, 3 do
			local sz = 1.3 - j * 0.25
			part(m, BALL, V3(sz * 1.2, sz * 0.7, sz), CFrame.new(x + (j % 2) * 0.1, y + 0.2 + j * 0.6, z) * CFrame.Angles(0, j + k, 0), (j % 2 == 0) and Kit.DUST or Kit.DUST_L, SLATE)
		end
	end
	do
		-- подношения у передней ступени: три банки с семечками, букет, табличка
		local ox, oz = PX - 1.0, PZ + 4.9
		for k = 0, 2 do
			local x = ox + k * 1.1
			local y = hillY(x, oz)
			Kit.glassy(part(m, CYL, V3(0.9, 0.7, 0.7), CFrame.new(x, y + 0.45, oz) * CFrame.Angles(0, 0, rad(90)), C(200, 240, 255), GLASS), 0.4)
			bead(m, V3(x, y + 0.4, oz), 0.2, ({ Kit.CYAN, Kit.MAGENTA, GOLD })[k + 1])
		end
		local bx, bz = ox + 3.6, oz - 0.3
		local by = hillY(bx, bz)
		for k = 0, 2 do
			local d = V3(math.cos(k * 2.1) * 0.25, 1, math.sin(k * 2.1) * 0.25).Unit
			limb(m, V3(bx, by, bz), V3(bx, by, bz) + d * 1.3, 0.1, LEAF_D, GRASSM)
			part(m, BALL, V3(0.6, 0.6, 0.6), CFrame.new(V3(bx, by, bz) + d * 1.4), ({ Kit.MAGENTA, WHITE, Kit.CYAN })[k + 1], NEON)
		end
		local qx, qz = ox - 1.6, oz + 0.2
		local qy = hillY(qx, qz)
		limb(m, V3(qx, qy, qz), V3(qx, qy + 0.9, qz), 0.12, IRON_L, METAL)
		part(m, BLOCK, V3(1.5, 0.9, 0.1), CFrame.new(qx, qy + 1.2, qz) * CFrame.Angles(rad(-20), 0, 0), GOLD, METAL)
	end
	-- ПАМЯТНАЯ СТЕНА: три монолита позади постамента со строками-надписями
	for k = -1, 1 do
		local a = rad(-90 + k * 32)
		local x, z = PX + math.cos(a) * 8.4, PZ + math.sin(a) * 8.4
		local y = hillY(x, z)
		local h = 5.2 - math.abs(k) * 0.8
		local cf = CFrame.new(x, y + h / 2 - 0.2, z) * CFrame.Angles(0, -a - rad(90), 0)
		part(m, BLOCK, V3(2.6, h, 0.9), cf, Kit.INK_L, SLATE)
		part(m, BLOCK, V3(2.9, 0.5, 1.1), cf * CFrame.new(0, h / 2 + 0.15, 0), IRON_L, SLATE)
		for j = 0, many(5, 3) - 1 do
			local w = 1.6 - (j % 2) * 0.5
			local ln = vein(m, cf:PointToWorldSpace(V3(-w / 2, h * 0.32 - j * 0.7, 0.5)), cf:PointToWorldSpace(V3(w / 2, h * 0.32 - j * 0.7, 0.5)), 0.14, GOLD, NEON)
			if ln then
				ln.Transparency = 0.15
			end
		end
	end
	do
		local pts = {}
		local n = many(30, 12)
		for i = 0, n do
			local a = (i / n) * math.pi * 2 + rad(18)
			local x, z = PX + math.cos(a) * 5.6, PZ + math.sin(a) * 5.6
			local sag = 0.25 * math.abs(math.sin((i / n) * math.pi * nPo))
			pts[i + 1] = V3(x, hillY(x, z) + 0.55 - sag, z)
		end
		tube(m, pts, 0.1, 0.1, GOLD_D, GOLD_D, METAL)
	end
	local nSd = many(16, 8)
	for k = 0, nSd - 1 do
		local a = (k / nSd) * math.pi * 2
		bead(m, P0 + V3(math.cos(a) * 3.3, 1.55, math.sin(a) * 3.3), 0.14, GOLD, METAL)
	end
	local nPen = many(10, 5)
	for k = 0, nPen - 1 do
		local a = (k / nPen) * math.pi * 2 + rad(60)
		if math.cos(a) > -0.6 or math.sin(a) < -0.2 then
			local x, z = PX + math.cos(a) * 10.6, PZ + math.sin(a) * 10.6
			local y = hillY(x, z)
			limb(m, V3(x, y, z), V3(x, y + 3.2, z), 0.12, IRON_L, METAL)
			part(m, BALL, V3(0.24, 0.24, 0.24), CFrame.new(x, y + 3.3, z), GOLD, METAL)
			part(m, BALL, V3(0.1, 0.9, 1.6), CFrame.new(x + 0.8, y + 2.75, z) * CFrame.Angles(0, rad(-60), 0), ({ Kit.CYAN, Kit.MAGENTA, WHITE })[(k % 3) + 1], FABRIC)
		end
	end

	-- СЛЕДЫ БОТИНОК от лестницы модуля к постаменту и вокруг него
	local LC = V3(-8.6, G, 2.8)
	local function prints(pts, n, seed)
		local r2 = Random.new(seed)
		local count = many(n, math.ceil(n / 2))
		for i = 0, count - 1 do
			local t = (i + 0.5) / count
			local seg = math.min(#pts - 1, math.floor(t * (#pts - 1)) + 1)
			local lt = t * (#pts - 1) - (seg - 1)
			local p = pts[seg]:Lerp(pts[seg + 1], lt)
			local d = (pts[seg + 1] - pts[seg]) * V3(1, 0, 1)
			if d.Magnitude < 0.01 then
				d = V3(0, 0, 1)
			end
			local side = d.Unit:Cross(UP) * ((i % 2 == 0) and 0.42 or -0.42)
			local at = p + side
			local y = hillY(at.X, at.Z)
			part(m, BALL, V3(0.72, 0.14, 1.45), CFrame.lookAt(V3(at.X, y + 0.02, at.Z), V3(at.X, y + 0.02, at.Z) + d.Unit) * CFrame.Angles(0, r2:NextNumber(-0.15, 0.15), 0), Kit.INK, SLATE)
		end
	end
	prints({ LC + V3(3.4, 0, 2.6), V3(-2.5, 0, 5.2), V3(PX - 0.5, 0, PZ + 4.6) }, 14, 40601)
	prints({ V3(PX + 4.8, 0, PZ + 4.6), V3(PX + 6.6, 0, PZ), V3(PX + 4.6, 0, PZ - 5.4), V3(PX - 1.4, 0, PZ - 6.2) }, 16, 40602)
	for _ = 1, many(20, 8) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(3.6, 12)
		local x, z = math.cos(a) * d, math.sin(a) * d
		part(m, BALL, V3(0.9, 0.16, 0.7), CFrame.new(x, hillY(x, z) + 0.03, z) * CFrame.Angles(0, a, 0), C(120, 116, 148), SLATE)
	end

	-- ПОСАДОЧНЫЙ МОДУЛЬ: восьмигранник в золотой фольге, четыре опоры
	-- с пятами, сопло, лестница, взлётная ступень с окнами, тарелкой,
	-- соплами ориентации и маяком
	for k = 0, 7 do
		local a = rad(k * 45 + 22.5)
		local cf = CFrame.new(LC + V3(math.cos(a) * 2.9, 2.5, math.sin(a) * 2.9)) * CFrame.Angles(0, rad(90) - a, 0)
		part(m, BLOCK, V3(2.6, 1.1, 0.35), cf * CFrame.new(0, 0.65, 0), (k % 2 == 0) and GOLD or IRON_L, METAL)
		part(m, BLOCK, V3(2.6, 1.1, 0.35), cf * CFrame.new(0, -0.65, 0), (k % 2 == 0) and GOLD_D or IRON, METAL)
		if k % 2 == 0 then
			for j = 0, many(3, 2) - 1 do
				rib(m, cf:PointToWorldSpace(V3(-0.9 + j * 0.8, -0.9, 0.2)), cf:PointToWorldSpace(V3(-0.5 + j * 0.8, 0.9, 0.2)), 0.1, GOLD_D, SP)
			end
		else
			bead(m, cf:PointToWorldSpace(V3(-0.9, 0, 0.2)), 0.09, HULL_L, SP)
			bead(m, cf:PointToWorldSpace(V3(0.9, 0, 0.2)), 0.09, HULL_L, SP)
		end
	end
	do
		local bx, bz = LC.X - 4.6, LC.Z - 4.2
		limb(m, V3(bx, G, bz), V3(bx, G + 6.5, bz), 0.16, IRON_L, METAL)
		disc(m, V3(bx, G + 0.12, bz), 1.2, 0.25, IRON, METAL)
		for j = 0, 2 do
			bead(m, V3(bx, G + 4.2 + j * 0.9, bz), 0.2, ({ RED, WHITE, RED })[j + 1])
		end
		vdisc(m, CFrame.new(bx, G + 6.6, bz) * CFrame.Angles(rad(-50), rad(-40), 0), 1.5, 0.12, HULL_L, SP)
	end
	disc(m, LC + V3(0, 3.75, 0), 6.6, 0.35, IRON_L, METAL)
	disc(m, LC + V3(0, 1.25, 0), 6.2, 0.35, IRON, METAL)
	disc(m, LC + V3(0, 0.9, 0), 2.2, 0.6, IRON, METAL)
	disc(m, LC + V3(0, 0.4, 0), 1.5, 0.5, IRON_D, METAL)
	for k = 0, 3 do
		local a = rad(k * 90 + 45)
		local d = V3(math.cos(a), 0, math.sin(a))
		local hi = LC + d * 2.6 + V3(0, 2.2, 0)
		local foot = LC + d * 5.4 + V3(0, 0.3, 0)
		tube(m, { hi, foot }, 0.5, 0.42, GOLD_D, GOLD_D, METAL)
		local mid = hi:Lerp(foot, 0.55)
		local tan = d:Cross(UP)
		limb(m, LC + d * 2.6 + tan * 0.8 + V3(0, 1.1, 0), mid, 0.22, IRON_L, METAL)
		limb(m, LC + d * 2.6 - tan * 0.8 + V3(0, 1.1, 0), mid, 0.22, IRON_L, METAL)
		disc(m, V3(foot.X, G + 0.15, foot.Z), 1.8, 0.3, IRON_L, METAL)
		if k == 0 then
			for _, sd in ipairs({ -1, 1 }) do
				limb(m, hi + tan * sd * 0.4 + V3(0, 0.6, 0), foot + tan * sd * 0.4 + V3(0, 0.4, 0), 0.1, HULL_L, METAL)
			end
			for j = 1, many(5, 3) do
				local t = j / 6
				local p = (hi + V3(0, 0.6, 0)):Lerp(foot + V3(0, 0.4, 0), t)
				limb(m, p - tan * 0.4, p + tan * 0.4, 0.08, HULL_L, METAL)
			end
		end
	end
	local AS = LC + V3(0, 5.3, 0)
	part(m, BLOCK, V3(3.4, 2.6, 3.0), CFrame.new(AS), HULL_D, METAL)
	part(m, BALL, V3(2.2, 2.0, 1.4), CFrame.new(AS + V3(0, 0.2, -1.9)), IRON_L, METAL)
	part(m, BLOCK, V3(1.0, 1.1, 0.15), CFrame.new(AS + V3(0, -0.4, 1.55)), IRON, METAL)
	for _, sx in ipairs({ -1, 1 }) do
		part(m, BLOCK, V3(0.6, 0.5, 0.12), CFrame.new(AS + V3(sx * 1.05, 0.7, 1.55)), Kit.CYAN, NEON)
		part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(AS + V3(sx * 1.9, -0.4, 0)), GOLD, METAL)
	end
	for k = 0, 3 do
		local a = rad(k * 90 + 45)
		local at = AS + V3(math.cos(a) * 2.1, -0.9, math.sin(a) * 2.1)
		for _, o in ipairs({ V3(0.35, 0, 0), V3(-0.35, 0, 0), V3(0, 0, 0.35), V3(0, 0, -0.35) }) do
			part(m, CYL, V3(0.5, 0.26, 0.26), CFrame.new(at + o * 1.2) * CFrame.lookAt(V3(), o).Rotation * CFrame.Angles(0, rad(90), 0), IRON_L, METAL)
		end
	end
	limb(m, AS + V3(0.8, 1.3, 0.6), AS + V3(0.8, 2.6, 0.6), 0.14, IRON_L, METAL)
	local DD = CFrame.new(AS + V3(0.8, 2.9, 0.6)) * CFrame.Angles(rad(-45), rad(30), 0)
	vdisc(m, DD, 1.8, 0.14, HULL_L, SP)
	hoop(m, DD:PointToWorldSpace(V3(0, 0, 0.12)), 0.9, 0.1, IRON_L, nil, METAL, DD.Rotation * ROT_XY, 12)
	limb(m, DD.Position, DD:PointToWorldSpace(V3(0, 0, 0.9)), 0.08, IRON_L, METAL)
	limb(m, AS + V3(-1.2, 1.3, -0.8), AS + V3(-1.2, 3.4, -0.8), 0.1, IRON_L, METAL)
	bead(m, AS + V3(-1.2, 3.55, -0.8), 0.22, RED)
	limb(m, AS + V3(-1.4, 1.3, 0.9), AS + V3(-1.4, 2.5, 0.9), 0.08, IRON_L, METAL)
	-- табличка у лестницы
	do
		local qx, qz = LC.X + 3.0, LC.Z + 4.4
		limb(m, V3(qx, G, qz), V3(qx, G + 1.0, qz), 0.12, IRON_L, METAL)
		part(m, BLOCK, V3(1.4, 0.9, 0.1), CFrame.new(qx, G + 1.3, qz) * CFrame.Angles(rad(-25), rad(20), 0), GOLD, METAL)
	end

	-- РОВЕР справа, кратеры, валуны, камни по кромке
	rover(m, CFrame.new(8.6, G, 0.6) * CFrame.Angles(0, rad(30), 0), 0.85, HULL)
	Kit.crater(m, V3(8.8, G + 0.05, -6.2), 2.2, Kit.DUST_L, Kit.INK, 40701)
	Kit.crater(m, V3(-3.5, G + 0.05, -9.8), 1.9, Kit.DUST_L, Kit.INK, 40702)
	Kit.crater(m, V3(9.8, G + 0.05, 5.4), 1.4, Kit.DUST_L, Kit.INK, 40703)
	for i, b in ipairs({ { -11.4, -3.6, 2.2 }, { 4.0, -11.2, 1.8 }, { 11.6, -1.0, 1.6 } }) do
		part(m, BALL, V3(b[3] * 1.3, b[3] * 0.9, b[3] * 1.1), CFrame.new(b[1], G + b[3] * 0.3, b[2]) * CFrame.Angles(0, i * 1.3, 0), (i % 2 == 0) and Kit.DUST or Kit.DUST_L, SLATE)
	end
	ring(m, V3(0, G + 0.1, 0), 12.6, 14, 1.0, { Kit.DUST_L, Kit.DUST, Kit.INK_L }, 40801, SLATE, 0.15, 0.6)

	-- В ВОЗДУХЕ: капсула на орбите над холмом с факелом (Beam), столб
	-- света с постамента (Beam), падающие звёзды со шлейфами
	-- орбита наклонена передом ВВЕРХ (отрицательный крен вокруг X): с
	-- наклоном вниз капсула на переднем участке проходила на уровне
	-- руки статуи и читалась ракетой у неё в кулаке
	local oc = V3(PX, G + 26, PZ - 3)
	local rot = Kit.orbit(m, oc, 15, CFrame.Angles(rad(-26), 0, rad(-10)), Kit.STAR_W, 0.3)
	local phi = rad(75)
	local cp = oc + rot:VectorToWorldSpace(V3(math.cos(phi) * 15, 0, math.sin(phi) * 15))
	local tan = rot:VectorToWorldSpace(V3(-math.sin(phi), 0, math.cos(phi)))
	local CC = CFrame.lookAt(cp, cp + tan)
	part(m, BALL, V3(1.6, 1.6, 2.4), CC, HULL, METAL)
	vdisc(m, CC * CFrame.new(0, 0, -1.25), 1.7, 0.3, IRON, METAL)
	part(m, CYL, V3(2.0, 1.4, 1.4), CC * CFrame.new(0, 0, 2.2) * CFrame.Angles(0, rad(90), 0), HULL_D, METAL)
	vdisc(m, CC * CFrame.new(0, 0, 3.35), 0.9, 0.3, IRON_D, METAL)
	bead(m, CC:PointToWorldSpace(V3(0, 0.55, -0.4)), 0.16, Kit.CYAN)
	for _, sx in ipairs({ -1, 1 }) do
		Kit.glassy(part(m, BLOCK, V3(1.6, 0.6, 0.08), CC * CFrame.new(sx * 1.5, 0, 2.2), PANEL, GLASS), 0.1)
	end
	limb(m, CC:PointToWorldSpace(V3(0, 0.7, 2.2)), CC:PointToWorldSpace(V3(0, 1.4, 2.2)), 0.06, IRON_L, METAL)
	beam(top, CC:PointToWorldSpace(V3(0, 0, 3.5)), CC:PointToWorldSpace(V3(0, 0, 7.5)), 0.8, 0.15, Kit.CYAN, WHITE, 0.25, 1, { name = "Plume" })
	beam(top, P0 + V3(0, 2.0, 0), P0 + V3(0, 36, 0), 5.0, 2.0, C(255, 226, 150), WHITE, 0.5, 1, { name = "Column", emission = 0.5 })
	beam(top, P0 + V3(0, 30, 0), P0 + V3(0, 2.0, 0), 0.6, 1.8, WHITE, C(255, 236, 170), 1, 0.35,
		{ name = "ColumnCore", tex = TEX_STAR, texLen = 3, speed = 0.4, emission = 0.6 })
	for i, st in ipairs({ { -13, G + 27, -6, V3(1, -0.45, 0.3) }, { 12, G + 31, -9, V3(-0.8, -0.5, 0.4) }, { 4, G + 34, 8, V3(-0.6, -0.4, -0.7) } }) do
		local p = V3(st[1], st[2], st[3])
		local col = (i == 2) and Kit.CYAN or WHITE
		Kit.star(m, p, 0.45, col, 2)
		local back = -st[4].Unit
		for k = 1, many(4, 2) do
			local b = bead(m, p + back * (k * 0.75), 0.28 - k * 0.05, col)
			b.Transparency = 0.2 + k * 0.18
		end
	end
	speck(m, V3(PX, G + 20, PZ), 20, 12, 30, 0.32, { WHITE, Kit.CYAN }, 40901, NEON)
end

CosmosSecrets.list = {
	{ id = "SpaceStation",    name = "Space Station",    build = SpaceStation },
	{ id = "UFOGarden",       name = "UFO Garden",       build = UFOGarden },
	{ id = "Wormhole",        name = "Wormhole",         build = Wormhole },
	{ id = "AstronautShrine", name = "Astronaut Shrine", build = AstronautShrine },
}

----------------------------------------------------------------
-- СЕМЕЧКО СЕКРЕТА КОСМОСА
----------------------------------------------------------------
-- Яйцо-обсидиан, как у Secrets.seed, в цвете локации: трещины чередуют
-- бирюзу и мадженту, обруч бирюзовый, подставка — кратер в лунной пыли,
-- вокруг яйца наклонная орбита с крошечной звездой. Одно на все четыре
-- секрета; имя семечко не выдаёт.
function CosmosSecrets.seed(m, _index)
	local RX, RY = 6.4, 8.6
	local cy = RY + 1.6
	local shell = C(30, 28, 38)
	local egg = part(m, BALL, V3(RX * 2, RY * 2, RX * 2), CFrame.new(0, cy, 0), shell, GLASS)
	egg.Reflectance = 0.04
	-- блик на плече
	part(m, BALL, V3(3.2, 4.6, 2.0), CFrame.new(-RX * 0.42, cy + RY * 0.45, -RX * 0.62), C(96, 92, 112), Enum.Material.SmoothPlastic)
	local function surf(t, a, out)
		local phi = t * math.pi
		local r = RX * math.sin(phi) + (out or 0)
		return V3(math.cos(a) * r, cy + RY * math.cos(phi), math.sin(a) * r)
	end
	local rng = Random.new(10 * 17 + 3)
	for k = 1, 3 do
		local tone = (k % 2 == 0) and Kit.MAGENTA or Kit.CYAN
		local a = (k - 1) * 2 * math.pi / 3 + rng:NextNumber(-0.3, 0.3)
		local t = 0.08
		local prev = surf(t, a, 0.25)
		for i = 1, many(7, 4) do
			t = math.min(0.9, t + rng:NextNumber(0.08, 0.14))
			a = a + rng:NextNumber(-0.42, 0.42)
			local nxt = surf(t, a, 0.25)
			vein(m, prev, nxt, 0.55 - i * 0.03, tone, NEON)
			if i % 2 == 0 then
				local ba = a + (i % 4 == 0 and 0.7 or -0.7)
				local tip = surf(math.min(0.95, t + 0.1), ba, 0.25)
				vein(m, nxt, tip, 0.34, tone, NEON)
			end
			prev = nxt
		end
	end
	-- бирюзовый обруч у подножия
	local pts = {}
	for i = 0, 24 do
		local a = i / 24 * 2 * math.pi
		pts[#pts + 1] = surf(0.86, a, 0.5)
	end
	tube(m, pts, 0.9, 0.9, Kit.CYAN, Kit.CYAN, METAL)
	-- подставка — кратер в пыли
	Kit.crater(m, V3(0, 0.4, 0), 6.0, Kit.DUST_L, Kit.INK, 101)
	-- орбита со звездой вокруг яйца
	local rot = Kit.orbit(m, V3(0, cy, 0), RX + 3.2, CFrame.Angles(rad(62), 0, rad(18)), Kit.MAGENTA, 0.35)
	Kit.star(m, V3(0, cy, 0) + rot:VectorToWorldSpace(V3(RX + 3.2, 0, 0)), 0.9, Kit.STAR, 2)
	speck(m, V3(0, cy, 0), RX + 2.5, RY, many(14, 6), 0.5, { Kit.CYAN, Kit.MAGENTA, C(255, 255, 255) }, 10 * 31, NEON)
end

return CosmosSecrets
