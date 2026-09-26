--!nonstrict
-- СЕКРЕТЫ НЕБЕСНЫХ ОСТРОВОВ (локация 9) — четыре кандидата, владелец
-- выбирает два (docs/sky-cosmos.md): Спящий великан, Небесный кит,
-- Замок в облаках, Колодец желаний. Устройство — как у Plants/Secrets:
-- `list` из записей { id, name, build }, растение — не растение, а
-- СЮЖЕТ (одна крупная узнаваемая масса и обязательно что-то в воздухе,
-- 900–1600 деталей), семечко одно на локацию — `SkySecrets.seed`.
-- В реестр Plants/init.luau не вписано, пока владелец не выбрал.
--
-- Что построено (сентябрь 2026), у каждого ОДНА лампа и Beam-элементы:
-- • Спящий великан — каменный великан по пояс в лугу, голова склонена,
--   глаза закрыты, мшистая борода; на голове сад из восьми пастельных
--   деревцев с золотыми плодами-фонариками, на плечах ветряк и домик
--   с дымком; левая ладонь-чаша держит воду, и та листом падает в пруд
--   у подножия (лампа в пруду, Beam-туман у всплеска); изо рта храп —
--   цепочка облачков вверх (Beam-искры), в воздухе островки-обломки
--   на облачках и бабочки.
-- • Небесный кит — кит плывёт над подножием по кольцу облаков (его
--   круг), на спине сад: деревца, прудик, домик, ветряк, гирлянда
--   флажков и фонарь (лампа); по спине светящиеся созвездия; из дыхала
--   фонтан с Beam-туманом, за хвостом ленты-кильватер (Beam) и облачный
--   след; спереди ниже кружит китёнок, вокруг птицы.
-- • Замок в облаках — замок на облаке: четыре башни с луковицами и
--   вымпелами, донжон с фонарной комнатой (лампа) и маяком в небо
--   (Beam), стены с зубцами, ворота с солнцем-эмблемой; РАДУЖНЫЙ
--   МОСТ дугой из шести лент на соседний облачный островок (Beam-сияние
--   под ним), гирлянды флажков, водопады с кромки облака в пустоту,
--   воздушный шар, птицы.
-- • Колодец желаний — каменный колодец с воротом, ведром и черепичной
--   крышей; из воды вверх бьёт СТОЛБ СВЕТА (стеклянные трубы + Beam),
--   по спирали в чашу падают золотые звёзды со шлейфами (три —
--   с Beam-росчерком), на воде круги от упавших; вокруг монеты,
--   ленты желаний на столбах, плющ, цветы, светляки; лампа в воде.
-- Правила формы — из Secrets: диск — цилиндр, обруч — tube по кольцу,
-- мелочь у подножия по domeY, вода — лист, а не цепочка шаров.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Sky.Kit)
local part, tube, limb, vein, rib, ring, speck, many, mound, foliage, glow =
	Common.part, Common.tube, Common.limb, Common.vein, Common.rib, Common.ring, Common.speck, Common.many,
	Common.mound, Common.foliage, Common.glow
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local NEON, METAL, SLATE, GLASS, WOOD, FABRIC, GRASSM, PEBBLE =
	Common.NEON, Common.METAL, Common.SLATE, Common.GLASS, Common.WOOD, Common.FABRIC, Common.GRASS, Common.PEBBLE
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local rad = math.rad
local UP = Vector3.yAxis
local WHITE = C(255, 255, 255)
-- Камень великана и колодца — ТЕМНЕЕ Kit.STONE. Тот (172,166,164) под
-- солнцем игры (Brightness 3, подъём яркости ×1.16 у Common.part) уходит
-- в снег: на стенде великан читался снеговиком, кладка колодца — зефиром,
-- веки и трещины на белом пропадали. Средне-серый с холодком остаётся
-- серым (подъём цвета почти-серое не трогает), тень чуть синеет.
local ROCK, ROCK_D, ROCK_L = C(128, 126, 138), C(86, 84, 98), C(160, 158, 170)
local TEX_STAR = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_WAVES = "rbxassetid://14050889274"

local SkySecrets = { list = {} }

----------------------------------------------------------------
-- Кирпичики
----------------------------------------------------------------
-- Высота насыпи Common.mound(rx) в точке (x, z): главный эллипсоид
-- (полуоси rx, 0.35rx, 0.925rx, центр на 0.22rx). ЗЕМЛЯ МОДЕЛИ —
-- НЕ y = 0: насыпь тонет, и в сад/на постамент модель садится отметкой
-- GroundY = 0.52·rx (Common.mound, PAD 0.05); всё ниже неё — под землёй.
-- Поэтому за краем видимого купола (r > 0.51·rx) земля — сам GroundY,
-- а не 0.6, как в старом Secrets.domeY: пруд на 0.6 ушёл бы в постамент.
local function domeY(rx, x, z)
	local ground = rx * 0.52
	local q = (x / rx) ^ 2 + (z / (rx * 0.925)) ^ 2
	if q >= 1 then
		return ground
	end
	return math.max(ground, rx * 0.22 + rx * 0.35 * math.sqrt(1 - q))
end

-- Обруч из трубки: цилиндр — сплошной диск, обруч только так.
local function hoop(m, center, radius, dia, colA, colB, mat, rot, n)
	n = many(n or 24, 10)
	local pts = {}
	for i = 0, n do
		local a = (i / n) * math.pi * 2
		local p = V3(math.cos(a) * radius, 0, math.sin(a) * radius)
		if rot then
			p = rot:VectorToWorldSpace(p)
		end
		pts[i + 1] = center + p
	end
	tube(m, pts, dia, dia, colA, colB or colA, mat)
end

-- Горизонтальный диск: цилиндр стоймя (ось вдоль мировой Y).
local function disc(m, at, d, thick, col, mat)
	return part(m, CYL, V3(thick, d, d), CFrame.new(at) * CFrame.Angles(0, 0, rad(90)), col, mat)
end

-- Плоский лист по направлению: эллипсоид, положенный вдоль dir.
local function leaf(m, at, dir, len, wid, col, mat, roll)
	local d = dir.Unit
	local cf = CFrame.lookAt(at + d * (len * 0.5), at + d * len)
	if roll then
		cf = cf * CFrame.Angles(0, 0, roll)
	end
	return part(m, BALL, V3(wid, wid * 0.22, len), cf, col, mat or GRASSM)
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
-- 0.5, не 1: полная на небе выбеливается (правило столба тени и
-- занавеса авроры). `o.curve` — выгиб дугой вверх: обе оси X
-- аттачментов вертикальны, CurveSize0 = +h, CurveSize1 = −h.
local function beam(host, p0, p1, w0, w1, c0, c1, a0, a1, o)
	o = o or {}
	local b = Instance.new("Beam")
	b.Name = o.name or "Light"
	local right = o.curve and UP or nil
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

-- Пятилучевая звезда в плоскости рамы `cf` (лицом по её +Z):
-- сердцевина и пять лучей-эллипсоидов.
local function star5(m, cf, r, col, mat)
	part(m, BALL, V3(r * 0.7, r * 0.7, r * 0.42), cf, col, mat or NEON)
	for k = 0, 4 do
		local a = rad(90 + k * 72)
		part(m, BALL, V3(r * 0.4, r * 1.15, r * 0.3),
			cf * CFrame.new(math.cos(a) * r * 0.5, math.sin(a) * r * 0.5, 0) * CFrame.Angles(0, 0, a - rad(90)),
			col, mat or NEON)
	end
end

-- Деревце сада: ствол-трубка с лёгким наклоном, пастельная крона из
-- масс (foliage, Fabric), под кроной пара золотых плодов-фонариков.
local BARK, BARK_D = C(196, 156, 112), C(150, 112, 76)
local function miniTree(m, base, h, cr, tones, seed, fruit)
	local rng = Random.new(seed)
	local lean = V3(rng:NextNumber(-0.22, 0.22), 0, rng:NextNumber(-0.22, 0.22))
	local top = base + V3(0, h, 0) + lean * h
	tube(m, { base, base + V3(0, h * 0.5, 0) + lean * h * 0.3, top }, h * 0.2 + 0.5, h * 0.11 + 0.3, BARK, BARK_D, WOOD)
	foliage(m, top + V3(0, cr * 0.7, 0), cr, cr * 0.85, tones, 4, 8, cr * 0.9, cr * 0.55, seed, FABRIC)
	if fruit then
		for i = 1, many(3, 2) do
			local a = i * 2.1 + seed
			local q = top + V3(math.cos(a) * cr * 0.85, cr * 0.1 - 0.4, math.sin(a) * cr * 0.85)
			limb(m, q + V3(0, 0.9, 0), q, 0.16, BARK_D, WOOD)
			part(m, BALL, V3(0.7, 0.9, 0.7), CFrame.new(q), Kit.GOLD, NEON)
		end
	end
	return top
end

local TREE_TONES = {
	{ Kit.CREAM, Kit.ROSE, WHITE },
	{ Kit.ROSE, C(255, 170, 200), Kit.CREAM },
	{ Kit.LAVENDER, C(180, 160, 240), Kit.CREAM },
	{ C(170, 220, 255), Kit.AZURE, WHITE },
}

-- Цветочки и травяные пучки по земле: `ground(x, z)` отдаёт высоту,
-- без неё — at.Y.
local FLOWER_COLS = { Kit.ROSE, Kit.AZURE, Kit.LAVENDER, WHITE }
local function flowers(m, at, r, n, seed, ground)
	local rng = Random.new(seed)
	for i = 1, many(n, math.ceil(n / 2)) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = r * math.sqrt(rng:NextNumber(0.1, 1))
		local x, z = at.X + math.cos(a) * d, at.Z + math.sin(a) * d
		local y = ground and ground(x, z) or at.Y
		local h = rng:NextNumber(1.2, 2.2)
		limb(m, V3(x, y, z), V3(x, y + h, z), 0.28, Kit.GRASS_D, GRASSM)
		part(m, BALL, V3(1.3, 0.6, 1.3), CFrame.new(x, y + h, z), FLOWER_COLS[(i % #FLOWER_COLS) + 1], FABRIC)
		part(m, BALL, V3(0.45, 0.45, 0.45), CFrame.new(x, y + h + 0.2, z), Kit.GOLD, SP)
	end
end

local function tufts(m, at, r, n, seed, ground, tone)
	local rng = Random.new(seed)
	for _ = 1, many(n, math.ceil(n / 2)) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = r * math.sqrt(rng:NextNumber(0.1, 1))
		local x, z = at.X + math.cos(a) * d, at.Z + math.sin(a) * d
		local y = ground and ground(x, z) or at.Y
		local lean = V3(rng:NextNumber(-0.5, 0.5), 1, rng:NextNumber(-0.5, 0.5)).Unit
		limb(m, V3(x, y, z), V3(x, y, z) + lean * rng:NextNumber(1.5, 2.7), 0.42, tone or Kit.GRASS_D, GRASSM)
	end
end

-- Лоза по точкам: трубка, лист на каждом стыке, цветок на каждом третьем.
local function vine(m, pts, d0, d1, col, colD, leafLen, seed)
	tube(m, pts, d0, d1, col, colD, GRASSM)
	local rng = Random.new(seed or 1)
	for j = 2, #pts do
		local d = pts[j] - pts[j - 1]
		local side = d:Cross(UP)
		if side.Magnitude < 0.05 then
			side = V3(1, 0, 0)
		end
		side = side.Unit * ((j % 2 == 0) and 1 or -1)
		leaf(m, pts[j], (side + V3(0, -0.3, 0) + d.Unit * 0.3).Unit, leafLen, leafLen * 0.62, (j % 2 == 0) and col or colD)
		if j % 3 == 0 then
			local q = pts[j] + side * 0.4 + V3(0, rng:NextNumber(0, 0.3), 0)
			part(m, BALL, V3(0.9, 0.5, 0.9), CFrame.new(q), Kit.ROSE, FABRIC)
			part(m, BALL, V3(0.35, 0.35, 0.35), CFrame.new(q + V3(0, 0.2, 0)), Kit.GOLD, SP)
		end
	end
end

-- Падающая вода — ЛИСТ, а не цепочка шаров: три стеклянных листа
-- разной ширины и прозрачности от губы до чаши, поверх полосы пены.
-- Вода падает по вертикали от `top` до `bot`, лист повёрнут лицом
-- к направлению `face`.
local function waterSheet(m, top, bot, w, face)
	local mid = top:Lerp(bot, 0.5)
	local h = (top - bot).Magnitude
	local cf = CFrame.lookAt(mid, mid + V3(face.X, 0, face.Z))
	local sheets = { { 1.0, 0.45, C(190, 230, 255) }, { 0.72, 0.3, C(215, 240, 255) }, { 0.42, 0.15, C(240, 250, 255) } }
	for i, s in ipairs(sheets) do
		local p = part(m, BLOCK, V3(w * s[1], h, 0.5 - i * 0.1), cf * CFrame.new(0, 0, -(i - 1) * 0.22), s[3], GLASS)
		p.Transparency = s[2]
		p.Reflectance = 0.08
	end
	local n = many(5, 3)
	for i = 1, n do
		local t = (i - 0.5) / n
		local f = part(m, BALL, V3(0.4, h * 0.88, 0.28),
			cf * CFrame.new((t - 0.5) * w * 0.84, (i % 2 == 0) and h * 0.05 or -h * 0.05, -0.75), WHITE, SP)
		f.Transparency = 0.25
	end
end

-- Всплеск у подножия: белые шарики и три тонких стоячих листа пены.
local function splash(m, at, w, seed)
	local rng = Random.new(seed)
	for _ = 1, many(6, 3) do
		local a = rng:NextNumber(0, math.pi * 2)
		local p = part(m, BALL, V3(0.7, 0.9, 0.7) * rng:NextNumber(0.7, 1.3),
			CFrame.new(at + V3(math.cos(a) * w * 0.4, rng:NextNumber(0.4, 1.8), math.sin(a) * w * 0.4)), WHITE, SP)
		p.Transparency = 0.15
	end
	for i = 1, many(3, 2) do
		local a = i * 2.1
		local p = part(m, BALL, V3(1.4, 2.4 + i * 0.3, 0.4), CFrame.new(at + V3(math.cos(a) * w * 0.3, 1.2, math.sin(a) * w * 0.3)) * CFrame.Angles(0, a, 0), WHITE, SP)
		p.Transparency = 0.3
	end
end

-- Фонарь-клетка: четыре прута, крыша, дно и светящееся ядро — сплошной
-- короб прячет свет (правило крепости). Возвращает ядро.
local IRON = C(70, 66, 78)
local function lantern(m, at, s, col)
	local core = part(m, BALL, V3(s * 0.9, s * 1.2, s * 0.9), CFrame.new(at), col or Kit.GOLD, NEON)
	for k = 0, 3 do
		local a = rad(45 + k * 90)
		local o = V3(math.cos(a) * s * 0.75, 0, math.sin(a) * s * 0.75)
		limb(m, at + o - V3(0, s * 0.9, 0), at + o + V3(0, s * 0.9, 0), s * 0.16, IRON, METAL)
	end
	disc(m, at + V3(0, s * 0.95, 0), s * 2.1, s * 0.25, IRON, METAL)
	disc(m, at + V3(0, -s * 0.95, 0), s * 1.9, s * 0.25, IRON, METAL)
	part(m, BALL, V3(s * 0.7, s * 0.6, s * 0.7), CFrame.new(at + V3(0, s * 1.3, 0)), Kit.GOLD_D, METAL)
	return core
end

-- Вымпел на шесте: шест, золотой шарик и флажок — плоский эллипсоид
-- по ветру и второй, короче и уже, ему в хвост: силуэт треугольника.
local function pennant(m, base, h, col, wind)
	local top = base + V3(0, h, 0)
	limb(m, base, top + V3(0, 0.3, 0), 0.26, IRON, METAL)
	part(m, BALL, V3(0.4, 0.4, 0.4), CFrame.new(top + V3(0, 0.5, 0)), Kit.GOLD, METAL)
	local w = (wind or V3(1, 0, 0)).Unit
	local flagAt = top + w * 1.6 + V3(0, -0.5, 0)
	local cf = CFrame.lookAt(flagAt, flagAt + w)
	part(m, BALL, V3(0.14, 1.6, 3.2), cf, col, FABRIC)
	part(m, BALL, V3(0.14, 0.9, 2.4), cf * CFrame.new(0, 0.05, -1.4), col, FABRIC)
end

-- Гирлянда флажков: верёвка с провисом между двумя точками и флажки
-- по ней, цвета по кругу.
local function bunting(m, a, b, n, sag, cols, seed)
	local pts = {}
	for i = 0, 6 do
		local t = i / 6
		pts[i + 1] = a:Lerp(b, t) - V3(0, sag * math.sin(t * math.pi), 0)
	end
	tube(m, pts, 0.16, 0.16, IRON, IRON, FABRIC)
	local rng = Random.new(seed or 3)
	for i = 1, many(n, math.ceil(n / 2)) do
		local t = (i - 0.5) / n
		local p = a:Lerp(b, t) - V3(0, sag * math.sin(t * math.pi), 0)
		local along = (b - a).Unit
		local cf = CFrame.lookAt(p - V3(0, 0.7, 0), p - V3(0, 0.7, 0) + along) * CFrame.Angles(0, 0, rng:NextNumber(-0.25, 0.25))
		part(m, BALL, V3(0.14, 1.4, 0.9), cf, cols[(i % #cols) + 1], FABRIC)
	end
end

-- Домик: стены, двускатная крыша двумя наклонными плитами (конёк вдоль
-- X, плиты от конька на ±Z), оба торца под крышей закрыты, труба
-- с дымком, дверь и светящиеся окошки. `cf` — центр основания, +Z — фасад.
local function cottage(m, cf, w, h, d, wall, roof)
	part(m, BLOCK, V3(w, h, d), cf * CFrame.new(0, h / 2, 0), wall, SP)
	local rh = d * 0.444
	for _, s in ipairs({ -1, 1 }) do
		part(m, BLOCK, V3(w + 0.8, 0.36, d * 0.72), cf * CFrame.new(0, h + rh * 0.5, s * d * 0.284) * CFrame.Angles(s * rad(38), 0, 0), roof, SP)
		part(m, BALL, V3(0.5, rh * 1.4, d * 0.7), cf * CFrame.new(s * w / 2, h + rh * 0.3, 0), wall, SP)
	end
	limb(m, (cf * CFrame.new(-w / 2 - 0.4, h + rh + 0.05, 0)).Position, (cf * CFrame.new(w / 2 + 0.4, h + rh + 0.05, 0)).Position, 0.36, roof:Lerp(C(0, 0, 0), 0.25), SP)
	local ch = cf * CFrame.new(w * 0.28, h + rh * 0.65, -d * 0.12)
	part(m, BLOCK, V3(0.8, 1.5, 0.8), ch, Kit.STONE_D, SLATE)
	for i = 1, many(3, 2) do
		local sz = 0.5 + i * 0.28
		local p = part(m, BALL, V3(sz, sz, sz), ch * CFrame.new(i * 0.35, 0.9 + i * 0.9, -i * 0.15), Kit.CLOUD, SP)
		p.Transparency = 0.2 + i * 0.15
	end
	part(m, BLOCK, V3(w * 0.26, h * 0.6, 0.2), cf * CFrame.new(0, h * 0.3, d / 2 + 0.05), C(120, 84, 56), WOOD)
	part(m, BALL, V3(0.2, 0.2, 0.2), cf * CFrame.new(w * 0.08, h * 0.3, d / 2 + 0.2), Kit.GOLD, METAL)
	for _, s in ipairs({ -1, 1 }) do
		part(m, BLOCK, V3(w * 0.2, h * 0.24, 0.2), cf * CFrame.new(s * w * 0.3, h * 0.62, d / 2 + 0.05), Kit.GOLD, NEON)
	end
	part(m, BLOCK, V3(0.2, h * 0.24, d * 0.22), cf * CFrame.new(w / 2 + 0.05, h * 0.62, 0), Kit.GOLD, NEON)
end

-- Ветряк: башня-конус, крышка, четыре крыла крестом на фасаде (+Z)
-- с рейками, дверь и окошко.
local function windmill(m, base, h, col, capCol, angle)
	local top = base + V3(0, h, 0)
	tube(m, { base, base + V3(0, h * 0.5, 0), top }, h * 0.42, h * 0.26, col, col:Lerp(Kit.CLOUD_D, 0.3), SP)
	part(m, BALL, V3(h * 0.36, h * 0.28, h * 0.36), CFrame.new(top + V3(0, h * 0.06, 0)), capCol, SP)
	local hub = CFrame.new(top + V3(0, -h * 0.1, h * 0.17)) * CFrame.Angles(0, 0, angle or rad(20))
	part(m, BALL, V3(0.9, 0.9, 0.9), hub, Kit.GOLD_D, METAL)
	limb(m, hub.Position - V3(0, 0, h * 0.15), hub.Position, 0.4, Kit.STONE_D, METAL)
	local bl = h * 0.62
	for k = 0, 3 do
		local r = hub * CFrame.Angles(0, 0, rad(k * 90))
		part(m, BALL, V3(bl * 0.22, bl, 0.18), r * CFrame.new(0, bl * 0.55, 0), Kit.CREAM, FABRIC)
		limb(m, r.Position, (r * CFrame.new(0, bl * 1.05, 0)).Position, 0.16, Kit.STONE_D, WOOD)
	end
	part(m, BLOCK, V3(h * 0.16, h * 0.24, 0.2), CFrame.new(base + V3(0, h * 0.12, h * 0.21)), C(120, 84, 56), WOOD)
	part(m, BLOCK, V3(h * 0.1, h * 0.1, 0.2), CFrame.new(base + V3(0, h * 0.5, h * 0.185)), Kit.GOLD, NEON)
end

-- Бабочка и птица: тельце и два крыла, поднятые под углом.
local function butterfly(m, at, yaw, col)
	local cf = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	part(m, BALL, V3(0.35, 0.35, 1.0), cf, C(60, 50, 70), SP)
	for s = -1, 1, 2 do
		part(m, BALL, V3(1.3, 0.12, 1.1), cf * CFrame.new(s * 0.65, 0.2, 0) * CFrame.Angles(0, 0, s * rad(35)), col, FABRIC)
	end
end

local function bird(m, at, yaw, col)
	local cf = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	part(m, BALL, V3(0.6, 0.5, 1.5), cf, col, SP)
	part(m, BALL, V3(0.4, 0.3, 0.6), cf * CFrame.new(0, 0.1, -0.9), Kit.GOLD_D, SP)
	for s = -1, 1, 2 do
		part(m, BALL, V3(2.3, 0.16, 0.8), cf * CFrame.new(s * 1.15, 0.35, 0) * CFrame.Angles(0, 0, s * rad(28)), col, SP)
	end
end

-- Обломок скалы с травяной шапкой, парящий на своём облачке.
local function floatingRock(m, at, s, seed)
	local rng = Random.new(seed)
	local rot = CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, 6), rng:NextNumber(-0.2, 0.2))
	part(m, BLOCK, V3(s, s * 0.8, s * 0.9), CFrame.new(at) * rot, ROCK, SLATE)
	for i = 1, many(3, 2) do
		local a = i * 2.1 + rng:NextNumber(-0.4, 0.4)
		part(m, BLOCK, V3(s * 0.55, s * 0.5, s * 0.5),
			CFrame.new(at + V3(math.cos(a) * s * 0.42, -s * 0.15, math.sin(a) * s * 0.42)) * rot * CFrame.Angles(rng:NextNumber(-0.5, 0.5), a, 0),
			(i % 2 == 0) and ROCK_D or ROCK, SLATE)
	end
	part(m, BALL, V3(s * 1.1, s * 0.34, s * 1.0), CFrame.new(at + V3(0, s * 0.42, 0)) * rot, Kit.GRASS, GRASSM)
	part(m, BALL, V3(0.7, 0.5, 0.7), CFrame.new(at + V3(s * 0.2, s * 0.62, -s * 0.1)), Kit.ROSE, FABRIC)
	Kit.cloudPuff(m, at - V3(0, s * 0.75, 0), s * 0.55, Kit.CLOUD, seed)
end

----------------------------------------------------------------
-- A · СПЯЩИЙ ВЕЛИКАН
----------------------------------------------------------------
-- Каменный великан спит по пояс в лугу: торс, плечи, склонённая голова
-- с закрытыми глазами и спокойной улыбкой, мшистая борода до груди.
-- Левая рука согнута — локоть на колене-валуне, ладонь-чаша поднята,
-- и вода из неё листом падает в пруд у подножия (лампа); правая рука
-- лежит на другом колене. На голове сад: восемь пастельных деревцев,
-- цветы, стоячий фонарь; на плечах — ветряк и домик с дымком. Изо рта
-- храп — цепочка облачков вверх; в воздухе обломки скалы на облачках,
-- бабочки, пух одуванчиков. Beam: туман у всплеска, искристая нить
-- храпа, луч солнца на сад.
local function SleepingGiant(m)
	local STONE, STONE_D, STONE_L = ROCK, ROCK_D, ROCK_L
	local MOSS, MOSS_D = Kit.GRASS, Kit.GRASS_D
	local DARK = C(66, 62, 72)
	local RX = 12
	mound(m, RX, MOSS, MOSS_D, GRASSM)
	local G = RX * 0.52
	local function gy(x, z)
		return domeY(RX, x, z)
	end

	-- ТЕЛО: торс по пояс в земле, грудь светлее, плечи, шея
	part(m, BALL, V3(30, 26, 20), CFrame.new(0, 12, -2), STONE, SLATE)
	part(m, BALL, V3(24, 16, 12), CFrame.new(0, 17, 4), STONE_L, SLATE)
	for _, s in ipairs({ -1, 1 }) do
		part(m, BALL, V3(12, 8, 7), CFrame.new(s * 6, 19, 6.5) * CFrame.Angles(0, 0, s * rad(-8)), STONE_L, SLATE)
		part(m, BALL, V3(12, 10, 11), CFrame.new(s * 14, 22, -2), STONE, SLATE)
	end
	part(m, BALL, V3(9, 7, 8), CFrame.new(0.5, 26, 0), STONE_D, SLATE)
	-- трещины по торсу и мох
	local cracks = {
		{ V3(-9, 22, 6), V3(-7, 17, 8.5), V3(-8, 12, 9) },
		{ V3(6, 9, 8.6), V3(9, 13, 8.2), V3(8, 17, 7.6) },
		{ V3(-13, 16, 2), V3(-14.5, 12, 3), V3(-13, 7, 4) },
		{ V3(12, 20, -8), V3(14, 15, -7), V3(13.5, 9, -6) },
	}
	for _, cr in ipairs(cracks) do
		for j = 1, #cr - 1 do
			vein(m, cr[j], cr[j + 1], 0.6, STONE_D, SLATE)
		end
	end
	local rng = Random.new(1201)
	for i = 1, many(10, 5) do
		local a = rng:NextNumber(0, math.pi * 2)
		local yy = rng:NextNumber(6, 20)
		local w = 14.5 * math.sqrt(math.max(0, 1 - ((yy - 12) / 13) ^ 2))
		part(m, BALL, V3(rng:NextNumber(3, 6), rng:NextNumber(1.6, 2.6), rng:NextNumber(2.5, 5)),
			CFrame.new(math.cos(a) * w, yy, -2 + math.sin(a) * w * 0.66) * CFrame.Angles(0, -a, 0), (i % 2 == 0) and MOSS or MOSS_D, GRASSM)
	end

	-- ГОЛОВА склонена вперёд и набок, лицо на +Z (к зрителю)
	local head = CFrame.new(1.5, 33, 2.5) * CFrame.Angles(rad(16), rad(-10), rad(7))
	part(m, BALL, V3(16, 15, 15), head, STONE, SLATE)
	part(m, BALL, V3(14.4, 13, 12), head * CFrame.new(0, -0.6, 1.4), STONE_L, SLATE)
	part(m, BALL, V3(11.5, 2.8, 3.4), head * CFrame.new(0, 3.4, 6.3), STONE, SLATE)
	part(m, BALL, V3(3.4, 5.2, 3.6), head * CFrame.new(0, 0.2, 7.3) * CFrame.Angles(rad(-12), 0, 0), STONE_L, SLATE)
	part(m, BALL, V3(2.4, 1.8, 2.0), head * CFrame.new(0, -2.4, 8.2), STONE_L, SLATE)
	for _, s in ipairs({ -1, 1 }) do
		part(m, BALL, V3(5.6, 4.4, 3.4), head * CFrame.new(s * 5.4, -1.8, 5.9), STONE_L, SLATE)
		part(m, BALL, V3(4.8, 2.6, 2.4), head * CFrame.new(s * 3.7, 2.2, 6.6), STONE, SLATE)
		-- закрытый глаз: линия века дугой ⌒ из трёх рёбер
		local pa
		for k = 0, 3 do
			local t = k / 3
			local p = (head * CFrame.new(s * (3.7 + (t - 0.5) * 3.2), 1.5 + math.sin(t * math.pi) * 0.6, 7.8 - (t - 0.5) ^ 2 * 1.4)).Position
			if pa then
				rib(m, pa, p, 0.34, DARK, SP)
			end
			pa = p
		end
		part(m, BALL, V3(3, 4.6, 2.2), head * CFrame.new(s * 8.2, 0.4, 0.5), STONE, SLATE)
		part(m, BALL, V3(1.6, 2.6, 1.0), head * CFrame.new(s * 8.8, 0.3, 1.0), STONE_D, SLATE)
	end
	do
		local pa
		for k = 0, 4 do
			local t = k / 4
			local p = (head * CFrame.new((t - 0.5) * 5.6, -4.6 - math.sin(t * math.pi) * 0.5, 7.4 - (t - 0.5) ^ 2 * 1.6)).Position
			if pa then
				rib(m, pa, p, 0.34, DARK, SP)
			end
			pa = p
		end
	end
	part(m, BALL, V3(7, 3.6, 3.2), head * CFrame.new(0, -5.6, 5.6), STONE_L, SLATE)
	-- БОРОДА изо мха: девять прядей от подбородка вниз, листья на стыках
	for k = 1, many(9, 5) do
		local t = (k - 0.5) / 9
		local x0 = (t - 0.5) * 9
		local root = (head * CFrame.new(x0, -5.8 - math.abs(x0) * 0.25, 5.4 - math.abs(x0) * 0.3)).Position
		local r2 = Random.new(500 + k)
		local pts = { root }
		local len = 7 + r2:NextNumber(0, 5) - math.abs(x0) * 0.5
		for j = 1, 4 do
			local q = j / 4
			pts[#pts + 1] = root + V3(math.sin(q * 3 + k) * 0.9 + x0 * q * 0.3, -len * q, math.cos(q * 2.4 + k) * 0.7 + q * 1.4)
		end
		tube(m, pts, 1.2, 0.45, (k % 2 == 0) and MOSS or MOSS_D, MOSS_D, GRASSM)
		for j = 2, #pts do
			local d = (pts[j] - pts[j - 1]).Unit
			local side = d:Cross(UP)
			if side.Magnitude < 0.1 then
				side = V3(1, 0, 0)
			end
			side = side.Unit * ((j % 2 == 0) and 1 or -1)
			leaf(m, pts[j], (side + V3(0, -0.4, 0.3)).Unit, 1.9, 1.2, (j % 2 == 0) and MOSS or MOSS_D)
		end
	end

	-- САД НА ГОЛОВЕ: травяная шапка по макушке, восемь деревцев, цветы,
	-- стоячий фонарь. Точки берутся в осях головы по куполу шапки.
	part(m, BALL, V3(14.6, 4.4, 13.8), head * CFrame.new(0, 6.4, -1), MOSS, GRASSM)
	part(m, BALL, V3(15.4, 2.2, 14.6), head * CFrame.new(0, 5.6, -1), MOSS_D, GRASSM)
	local function capW(x, z)
		local q = math.clamp((x / 7.3) ^ 2 + ((z + 1) / 6.9) ^ 2, 0, 1)
		return (head * CFrame.new(x, 6.4 + 2.1 * math.sqrt(1 - q) - 0.35, z)).Position
	end
	local treeSpots = {
		{ 0, -2.2, 8.5, 3.4 }, { -4, 0.8, 6.5, 2.8 }, { 4.2, 0.4, 7, 3 }, { -2.5, -5.2, 5.5, 2.4 },
		{ 3, -5.4, 6, 2.6 }, { 0.5, 3.2, 5, 2.3 }, { -5.2, -3, 4.5, 2.0 }, { 5.6, -3.4, 4.8, 2.1 },
	}
	for i, ts in ipairs(treeSpots) do
		miniTree(m, capW(ts[1], ts[2]), ts[3], ts[4], TREE_TONES[(i % #TREE_TONES) + 1], 600 + i, i % 2 == 0)
	end
	local r3 = Random.new(611)
	for i = 1, many(14, 7) do
		local a = r3:NextNumber(0, math.pi * 2)
		local d = r3:NextNumber(0.2, 1) ^ 0.5 * 6.2
		local p = capW(math.cos(a) * d, math.sin(a) * d - 1)
		local h = r3:NextNumber(1.1, 2.0)
		limb(m, p, p + V3(0, h, 0), 0.26, MOSS_D, GRASSM)
		part(m, BALL, V3(1.2, 0.55, 1.2), CFrame.new(p + V3(0, h, 0)), FLOWER_COLS[(i % #FLOWER_COLS) + 1], FABRIC)
		part(m, BALL, V3(0.42, 0.42, 0.42), CFrame.new(p + V3(0, h + 0.2, 0)), Kit.GOLD, SP)
	end
	local lp = capW(-6.2, 1.6)
	limb(m, lp, lp + V3(0, 4.2, 0), 0.4, IRON, METAL)
	lantern(m, lp + V3(0, 5.2, 0), 0.75, Kit.GOLD)
	-- бабочки и пух одуванчиков над садом
	local capTop = capW(0, -1)
	for i = 1, many(4, 2) do
		local a = i * 1.7
		butterfly(m, capTop + V3(math.cos(a) * 6, 4 + (i % 2) * 2.5, math.sin(a) * 5), a, (i % 2 == 0) and Kit.ROSE or Kit.AZURE)
	end
	speck(m, capTop + V3(0, 5, 0), 9, 4, 18, 0.3, { WHITE, Kit.CREAM }, 631, SP)

	-- ПЛЕЧИ: травяные подушки, справа (x+) ветряк, слева домик, деревца
	for _, s in ipairs({ -1, 1 }) do
		part(m, BALL, V3(11, 3, 10), CFrame.new(s * 14, 26.4, -2), MOSS, GRASSM)
		part(m, BALL, V3(11.6, 1.6, 10.6), CFrame.new(s * 14, 25.8, -2), MOSS_D, GRASSM)
	end
	windmill(m, V3(15.5, 27.2, -3), 8.5, Kit.CREAM, Kit.ROSE, rad(20))
	miniTree(m, V3(11.2, 27.0, 0.5), 4.6, 2.0, TREE_TONES[4], 640, true)
	miniTree(m, V3(17.8, 26.6, 0.6), 4.2, 1.8, TREE_TONES[2], 641, false)
	cottage(m, CFrame.new(-14.5, 27.3, -2.4) * CFrame.Angles(0, rad(-12), 0), 4.6, 3.2, 4.0, Kit.CREAM, Kit.AZURE_D)
	miniTree(m, V3(-10.5, 27.1, 0.8), 5.0, 2.2, TREE_TONES[1], 642, true)
	miniTree(m, V3(-18.2, 26.5, -0.4), 4.0, 1.7, TREE_TONES[3], 643, false)
	for _, s in ipairs({ -1, 1 }) do
		flowers(m, V3(s * 14, 27.4, 0.5), 3.4, 6, 650 + s, function(x, z)
			local q = math.clamp(((x - s * 14) / 5.5) ^ 2 + ((z + 2) / 5) ^ 2, 0, 1)
			return 26.4 + 1.4 * math.sqrt(1 - q) - 0.2
		end)
	end

	-- КОЛЕНИ-ВАЛУНЫ со мхом
	local kneeL, kneeR = V3(-21, 5.5, 9), V3(18, 5, 14)
	part(m, BALL, V3(11, 9, 10), CFrame.new(kneeL), STONE, SLATE)
	part(m, BALL, V3(12, 9, 11), CFrame.new(kneeR), STONE, SLATE)
	part(m, BALL, V3(7, 2, 6), CFrame.new(kneeL + V3(0.5, 4.2, 0)), MOSS, GRASSM)
	part(m, BALL, V3(7.5, 2, 6.5), CFrame.new(kneeR + V3(-0.5, 4.2, 0.5)), MOSS_D, GRASSM)

	-- ЛЕВАЯ РУКА (x−): плечо → локоть на колене → ладонь-чаша с водой
	local shL = V3(-14, 22, -2)
	local elbow = V3(-22, 11, 8)
	local wrist = V3(-17, 24.5, 12.5)
	tube(m, { shL, shL:Lerp(elbow, 0.5) + V3(-1.5, 0, 0), elbow }, 6.4, 5.4, STONE, STONE_L, SLATE)
	part(m, BALL, V3(6.8, 6.2, 6.8), CFrame.new(elbow), STONE_D, SLATE)
	tube(m, { elbow, elbow:Lerp(wrist, 0.5) + V3(-0.8, 0, 0.6), wrist }, 5.4, 4.4, STONE, STONE_L, SLATE)
	local palm = CFrame.new(-16, 26.2, 13.5) * CFrame.Angles(rad(4), rad(-15), rad(10))
	part(m, BALL, V3(8.4, 3.0, 8.0), palm, STONE_L, SLATE)
	for k = 0, 3 do
		local b = (palm * CFrame.new(-3 + k * 2, 0.8, 3.4)).Position
		local b2 = b + palm:VectorToWorldSpace(V3(0, 1.4, 2.4))
		local b3 = b2 + palm:VectorToWorldSpace(V3(0, 2.2, 0.6))
		tube(m, { b, b2, b3 }, 1.7, 1.3, STONE_L, STONE, SLATE)
	end
	do
		local b = (palm * CFrame.new(4.2, 0.8, 0)).Position
		local b2 = b + palm:VectorToWorldSpace(V3(2.0, 1.4, 1.6))
		tube(m, { b, b2 }, 1.8, 1.4, STONE_L, STONE, SLATE)
	end
	local pool = part(m, BALL, V3(5.8, 1.0, 5.6), palm * CFrame.new(0, 1.6, 0), C(150, 210, 255), GLASS)
	pool.Transparency = 0.3
	pool.Reflectance = 0.1
	-- губа: вода переливается через низкий край ладони (−X) и падает
	-- листом в пруд у подножия, за краем насыпи
	local lip = (palm * CFrame.new(-4.2, 1.5, 0)).Position
	part(m, BALL, V3(2.0, 0.9, 3.4), CFrame.new(lip), C(190, 230, 255), GLASS).Transparency = 0.35
	local poolAt = V3(lip.X - 0.6, G + 0.1, lip.Z + 0.4)
	waterSheet(m, lip + V3(-0.4, 0, 0), V3(lip.X - 0.4, G + 0.5, lip.Z), 3.6, V3(-0.55, 0, 1))
	local basin = disc(m, poolAt, 11, 0.6, C(120, 190, 250), GLASS)
	basin.Transparency = 0.3
	basin.Reflectance = 0.12
	disc(m, poolAt - V3(0, 0.3, 0), 9.6, 0.4, C(90, 160, 235), SP)
	ring(m, poolAt + V3(0, 0.25, 0), 5.2, 12, 1.6, { STONE, STONE_D, STONE_L }, 660, PEBBLE, 0.3, 0.6)
	ring(m, poolAt + V3(0, 0.35, 0), 2.6, 10, 0.9, { WHITE, C(240, 248, 255) }, 661, SP, 0.2, 0.5)
	splash(m, V3(lip.X - 0.4, G + 0.4, lip.Z), 2.6, 662)
	glow(basin, C(140, 205, 255), 26, 1.5)

	-- ПРАВАЯ РУКА (x+): вдоль тела, ладонь на колене
	local shR = V3(14, 22, -2)
	local elbowR = V3(21, 10, 4)
	local wristR = V3(18.5, 9.4, 11.5)
	tube(m, { shR, shR:Lerp(elbowR, 0.5) + V3(1.5, 0, 0), elbowR }, 6.4, 5.4, STONE, STONE_L, SLATE)
	part(m, BALL, V3(6.6, 6.2, 6.6), CFrame.new(elbowR), STONE_D, SLATE)
	tube(m, { elbowR, elbowR:Lerp(wristR, 0.5) + V3(0.6, 0.4, 0), wristR }, 5.4, 4.4, STONE, STONE_L, SLATE)
	local handR = CFrame.new(17.5, 9.6, 14.2) * CFrame.Angles(rad(-6), rad(12), rad(4))
	part(m, BALL, V3(7.4, 2.6, 7.6), handR, STONE_L, SLATE)
	for k = 0, 3 do
		local b = (handR * CFrame.new(-2.7 + k * 1.8, -0.2, 3.2)).Position
		tube(m, { b, b + handR:VectorToWorldSpace(V3(0, -1.2, 2.2)), b + handR:VectorToWorldSpace(V3(0, -3.0, 2.8)) }, 1.6, 1.2, STONE_L, STONE, SLATE)
	end

	-- ЛОЗЫ по груди и рукам, трава и цветы у подножия
	local vines = {
		{ V3(6, gy(6, 8), 8), V3(7, 10, 8.6), V3(5, 14.5, 8.8), V3(2, 18.5, 8.4), V3(-1, 22, 7.2) },
		{ V3(-9, gy(-9, 5), 5), V3(-11, 9, 6), V3(-13.5, 13.5, 4.5), V3(-16, 17.5, 2.5) },
		{ V3(12, G, 16), V3(14, G + 2.8, 16.5), V3(16.5, G + 5.6, 15.6), V3(19, 9.8, 13.4) },
	}
	for i, pts in ipairs(vines) do
		vine(m, pts, 0.9, 0.5, MOSS, MOSS_D, 2.0, 670 + i)
	end
	flowers(m, V3(0, 0, 8), 11, 16, 680, gy)
	tufts(m, V3(0, 0, 6), 12, 20, 681, gy)
	ring(m, V3(0, G - 0.1, 0), 12.6, 12, 1.6, { STONE_L, STONE, WHITE }, 682, PEBBLE, 0.2, 0.55)

	-- ХРАП: пузырь у ноздри и цепочка облачков от него вверх и в сторону,
	-- каждое крупнее. Первое облачко стояло в восьми студах НАД носом —
	-- выше макушки, и с земли цепочка росла из сада на голове, а не изо
	-- рта; теперь источник виден: пузырь сидит на ноздре, первый клубок
	-- в паре студов от него.
	local nose = (head * CFrame.new(0.8, -3.6, 8.4)).Position
	local bubble = part(m, BALL, V3(1.5, 1.5, 1.5), CFrame.new(nose + V3(1.1, 0.3, 0.9)), Kit.CLOUD, SP)
	bubble.Transparency = 0.25
	local puffs = {}
	for i = 1, many(5, 3) do
		local p = nose + V3(1.8 + i * 2.4, 0.4 + i * 3.2 + i * i * 0.6, 1.6 + i * 0.6)
		Kit.cloudPuff(m, p, 0.7 + i * 0.5, Kit.CLOUD, 700 + i)
		puffs[#puffs + 1] = p
	end
	-- ПАРЯЩИЕ ОБЛОМКИ на облачках и птица
	floatingRock(m, V3(23, 34, -8), 3.6, 711)
	floatingRock(m, V3(-25, 39, -2), 3.0, 712)
	floatingRock(m, V3(13, 47, 5), 2.6, 713)
	bird(m, V3(-8, 46, 6), rad(40), WHITE)
	bird(m, V3(-3, 49, 9), rad(60), Kit.CREAM)

	-- BEAM: туман у всплеска, искристая нить храпа, луч солнца на сад
	beam(basin, poolAt + V3(0, 0.6, 0), poolAt + V3(0, 8.5, 0), 6, 2.2, WHITE, WHITE, 0.55, 1, { name = "Mist" })
	if #puffs > 0 then
		beam(basin, nose + V3(1.5, 1.5, 1), puffs[#puffs] + V3(0, 1, 0), 1.2, 0.5, Kit.GOLD, WHITE, 0.25, 0.7,
			{ name = "Snore", tex = TEX_STAR, texLen = 2.2, speed = 0.4, emission = 0.6 })
	end
	beam(basin, capTop + V3(9, 40, 9), capTop + V3(0, 2, 0), 12, 6, C(255, 246, 210), C(255, 236, 190), 0.9, 0.72,
		{ name = "Sunbeam", emission = 0.6 })
end

----------------------------------------------------------------
-- B · НЕБЕСНЫЙ КИТ
----------------------------------------------------------------
-- Кит плывёт над подножием: под ним КОЛЬЦО ОБЛАКОВ — его круг, на дальней
-- дуге сам кит, на ближней ниже — китёнок. Тело двух тонов (лазурная
-- спина, облачное брюхо с бороздами), плавники, хвост, глаз с бликом,
-- по спине светящиеся созвездия; на спине сад: деревца, прудик, домик,
-- ветряк, гирлянда, фонарь (лампа). Из дыхала фонтан, за хвостом
-- облачный след и ленты (Beam). Вокруг птицы, внизу луг и облачка.
local function SkyWhale(m)
	local BACK, BACK_D, BACK_L = C(126, 168, 232), C(90, 128, 200), C(162, 198, 246)
	local BELLY, BELLY_D = C(244, 248, 255), C(206, 220, 242)
	local RX = 10
	mound(m, RX, Kit.GRASS, Kit.GRASS_D, GRASSM)
	local G = RX * 0.52
	local function gy(x, z)
		return domeY(RX, x, z)
	end
	local lampCore

	-- КИТ в раме cf: +X к хвосту, −X к голове, ±Z бока; s — масштаб
	local function whale(cf, s, seed, withGarden)
		local function P(x, y, z)
			return cf * CFrame.new(x * s, y * s, z * s)
		end
		local function W(x, y, z)
			return (cf * CFrame.new(x * s, y * s, z * s)).Position
		end
		local function S(x, y, z)
			return V3(x * s, y * s, z * s)
		end
		local rng = Random.new(seed)
		local body = part(m, BALL, S(34, 12, 13), P(0, 0, 0), BACK, SP)
		part(m, BALL, S(19, 12.6, 13.2), P(-11, 0.1, 0), BACK, SP)
		part(m, BALL, S(18, 5.2, 9.6), P(-3, 4.6, 0), BACK_L, SP)
		part(m, BALL, S(22, 8, 12.2), P(-9, -3.0, 0), BELLY, SP)
		part(m, BALL, S(30, 7, 13.6), P(2, -3.0, 0), BELLY, SP)
		-- хвостовой стебель и лопасти
		tube(m, { W(15, 0.3, 0), W(22, 1.2, 0), W(27, 2.8, 0) }, 7 * s, 3.2 * s, BACK, BACK_D, SP)
		for _, side in ipairs({ -1, 1 }) do
			local root, tip = W(26.5, 2.8, 0), W(31.5, 4.2, side * 7.5)
			part(m, BALL, S(5.2, 1.5, 9.6), CFrame.lookAt(root:Lerp(tip, 0.5), tip) * CFrame.Angles(0, 0, side * rad(10)), BACK, SP)
			part(m, BALL, S(3.6, 1.1, 7), CFrame.lookAt(root:Lerp(tip, 0.5) - V3(0, 0.5 * s, 0), tip), BELLY_D, SP)
		end
		part(m, BALL, S(5.2, 3.6, 1.3), P(8, 6.4, 0) * CFrame.Angles(0, 0, rad(-25)), BACK_D, SP)
		for _, side in ipairs({ -1, 1 }) do
			local root, tip = W(-6, -2.6, side * 5.6), W(-1, -7, side * 12.5)
			part(m, BALL, S(4.2, 1.2, 10), CFrame.lookAt(root:Lerp(tip, 0.5), tip) * CFrame.Angles(0, 0, side * rad(22)), BACK, SP)
			part(m, BALL, S(3, 0.9, 7.5), CFrame.lookAt(root:Lerp(tip, 0.5) - V3(0, 0.4 * s, 0), tip) * CFrame.Angles(0, 0, side * rad(22)), BELLY_D, SP)
			-- глаз с бликом, рот дугой
			local ec = W(-17.5, 0.6, side * 5.9)
			local ecf = CFrame.lookAt(ec, ec + cf:VectorToWorldSpace(V3(0, 0, side)))
			part(m, BALL, S(2.3, 2.3, 1.1), ecf, WHITE, SP)
			part(m, BALL, S(1.3, 1.3, 0.8), ecf * CFrame.new(0, 0, -0.42 * s), C(40, 44, 70), SP)
			part(m, BALL, S(0.5, 0.5, 0.4), ecf * CFrame.new(-0.35 * s, 0.4 * s, -0.75 * s), WHITE, SP)
			rib(m, W(-20.4, -1.4, side * 3.4), W(-15, -2.7, side * 5.9), 0.36 * s, BACK_D, SP)
			rib(m, W(-15, -2.7, side * 5.9), W(-9.5, -2.5, side * 6.4), 0.34 * s, BACK_D, SP)
		end
		-- борозды брюха вдоль тела
		for k = -3, 3 do
			local z = k * 1.55
			local pa
			for j = 0, 4 do
				local x = -16 + j * 5.5
				local q = math.clamp(((x - 2) / 15) ^ 2 + (z / 6.8) ^ 2, 0, 1)
				local p = W(x, -3 - 3.4 * math.sqrt(1 - q) + 0.15, z)
				if pa then
					rib(m, pa, p, 0.3 * s, BELLY_D, SP)
				end
				pa = p
			end
		end
		-- созвездия по спине: светящиеся точки и золотые нити между парами
		local spots = {}
		for i = 1, many(24, 10) do
			local x = rng:NextNumber(-14, 12)
			local phi = rng:NextNumber(-1.0, 1.0)
			local k = math.sqrt(math.max(0, 1 - (x / 17) ^ 2))
			local p = W(x, 6 * math.cos(phi) * k - 0.2, 6.6 * math.sin(phi) * k)
			local sz = rng:NextNumber(0.45, 0.8) * s
			part(m, BALL, V3(sz, sz, sz), CFrame.new(p), (i % 4 == 0) and Kit.GOLD or Kit.AZURE, NEON)
			spots[#spots + 1] = p
		end
		for i = 1, #spots - 1, 3 do
			if (spots[i] - spots[i + 1]).Magnitude < 9 * s then
				rib(m, spots[i], spots[i + 1], 0.16 * s, C(255, 236, 160), NEON)
			end
		end
		-- ФОНТАН из дыхала: столбик и две дуги, капли, шапка тумана
		local bh = W(-13, 6.0, 0)
		local wc = C(170, 220, 255)
		tube(m, { bh, bh + V3(0, 3 * s, 0), bh + V3(0, 5.4 * s, 0) }, 1.3 * s, 0.9 * s, wc, C(215, 240, 255), GLASS)
		for _, side in ipairs({ -1, 1 }) do
			local o = cf:VectorToWorldSpace(V3(side, 0, 0))
			tube(m, { bh + V3(0, 5.4 * s, 0), bh + o * 2 * s + V3(0, 7.2 * s, 0), bh + o * 4.2 * s + V3(0, 6.6 * s, 0), bh + o * 5.6 * s + V3(0, 4.4 * s, 0) },
				1.0 * s, 0.4 * s, wc, C(215, 240, 255), GLASS)
		end
		for _ = 1, many(8, 4) do
			local a = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(1.5, 6) * s
			local sz = rng:NextNumber(0.35, 0.65) * s
			local p = part(m, BALL, V3(sz, sz, sz), CFrame.new(bh + V3(math.cos(a) * d, rng:NextNumber(3, 8) * s, math.sin(a) * d * 0.4)), wc, GLASS)
			p.Transparency = 0.25
		end
		for i = 1, many(3, 2) do
			local sz = (1.4 + i * 0.4) * s
			local p = part(m, BALL, V3(sz, sz * 0.8, sz), CFrame.new(bh + V3((i - 2) * 1.6 * s, (7.5 + i * 0.4) * s, 0)), WHITE, SP)
			p.Transparency = 0.35
		end
		beam(body, bh + V3(0, 1 * s, 0), bh + V3(0, 9.5 * s, 0), 2.2 * s, 5.5 * s, WHITE, WHITE, 0.5, 1, { name = "Spout" })
		-- ленты кильватера с концов лопастей
		for _, side in ipairs({ -1, 1 }) do
			local tip = W(31.5, 4.2, side * 7.5)
			beam(body, tip, tip + cf:VectorToWorldSpace(V3(13 * s, -1.2 * s, side * 2 * s)), 1.1 * s, 0.1, WHITE, Kit.AZURE, 0.5, 1, { name = "Wake" })
		end
		-- облачный след за хвостом
		for i = 1, many(5, 3) do
			local p = W(30 + i * 3.4, 1.5 - i * 0.5, (i % 2 == 0 and 1 or -1) * (1 + i * 0.4))
			Kit.cloudPuff(m, p, (1.6 - i * 0.18) * s, Kit.CLOUD, seed + 20 + i)
		end
		if not withGarden then
			-- у китёнка — цветок на макушке
			local q = W(-8, 6.2, 0)
			limb(m, q, q + V3(0, 1.2 * s, 0), 0.24 * s, Kit.GRASS_D, GRASSM)
			part(m, BALL, S(1.6, 0.7, 1.6), CFrame.new(q + V3(0, 1.2 * s, 0)), Kit.ROSE, FABRIC)
			part(m, BALL, S(0.5, 0.5, 0.5), CFrame.new(q + V3(0, 1.45 * s, 0)), Kit.GOLD, SP)
			return
		end
		-- САД НА СПИНЕ: травяная подушка по спине, точки по её куполу
		part(m, BALL, S(19, 2.8, 8.6), P(3, 5.9, 0), Kit.GRASS, GRASSM)
		part(m, BALL, S(19.8, 1.8, 9.2), P(3, 5.3, 0), Kit.GRASS_D, GRASSM)
		local function padW(x, z)
			local q = math.clamp(((x - 3) / 9.5) ^ 2 + (z / 4.3) ^ 2, 0, 1)
			return W(x, 5.9 + 1.4 * math.sqrt(1 - q) - 0.25, z)
		end
		local spots2 = { { -5, 0.6, 5.6, 2.4 }, { -1, -2.2, 4.6, 2.0 }, { 2.4, 2.0, 6.2, 2.6 }, { 6, -1.6, 4.4, 1.9 }, { 9.5, 1.0, 5.2, 2.2 }, { 0.5, 0.2, 3.8, 1.6 } }
		local tops = {}
		for i, ts in ipairs(spots2) do
			tops[i] = miniTree(m, padW(ts[1], ts[2]), ts[3], ts[4], TREE_TONES[(i % #TREE_TONES) + 1], seed + 40 + i, i % 2 == 1)
		end
		local pond = part(m, BALL, S(3.6, 0.5, 3.0), CFrame.new(padW(5.2, 1.6)), C(150, 210, 255), GLASS)
		pond.Transparency = 0.3
		pond.Reflectance = 0.1
		part(m, BALL, S(0.9, 0.5, 0.9), CFrame.new(padW(5.6, 2.2) + V3(0, 0.1, 0)), Kit.ROSE, FABRIC)
		for i = 1, many(12, 6) do
			local a = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(0.2, 1) ^ 0.5
			local p = padW(3 + math.cos(a) * d * 8.6, math.sin(a) * d * 3.6)
			local h = rng:NextNumber(0.9, 1.6)
			limb(m, p, p + V3(0, h, 0), 0.24, Kit.GRASS_D, GRASSM)
			part(m, BALL, V3(1.1, 0.5, 1.1), CFrame.new(p + V3(0, h, 0)), FLOWER_COLS[(i % #FLOWER_COLS) + 1], FABRIC)
			part(m, BALL, V3(0.38, 0.38, 0.38), CFrame.new(p + V3(0, h + 0.18, 0)), Kit.GOLD, SP)
		end
		-- домик фасадом на зрителя: только рыскание кита, без его крена
		local yaw = math.atan2(-cf.LookVector.X, -cf.LookVector.Z)
		cottage(m, CFrame.new(padW(11, -0.6)) * CFrame.Angles(0, yaw, 0), 3.2, 2.4, 2.9, Kit.CREAM, Kit.ROSE)
		windmill(m, padW(-8.5, -1.4), 5.2, Kit.CREAM, Kit.AZURE_D, rad(35))
		local lp = padW(-3.5, 2.4)
		limb(m, lp, lp + V3(0, 3.0, 0), 0.34, IRON, METAL)
		lampCore = lantern(m, lp + V3(0, 3.8, 0), 0.6, Kit.GOLD)
		bunting(m, lp + V3(0, 4.6, 0), tops[3] + V3(0, 1.6, 0), 6, 0.8, { Kit.ROSE, Kit.AZURE, Kit.GOLD, Kit.LAVENDER }, seed + 60)
		bunting(m, tops[3] + V3(0, 1.6, 0), tops[5] + V3(0, 1.4, 0), 6, 0.9, { Kit.GOLD, Kit.ROSE, Kit.AZURE }, seed + 61)
	end

	-- КОЛЬЦО ОБЛАКОВ — круг кита, эллипсом в плане, чуть наклонённое
	local rng = Random.new(1301)
	local n = many(18, 8)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local p = V3(math.cos(a) * 22, 17 + math.sin(a) * 1.5, math.sin(a) * 13)
		Kit.cloudPuff(m, p, rng:NextNumber(2.0, 3.2), Kit.CLOUD, 1310 + i)
	end
	-- голова на −X, поворот вокруг Y +14° выводит её чуть на зрителя;
	-- «нос вверх» — это крен вокруг Z (ось тела — X), не тангаж
	whale(CFrame.new(1, 31, -5) * CFrame.Angles(rad(2), rad(14), rad(-4)), 1, 1400, true)
	whale(CFrame.new(-7, 21.5, 11) * CFrame.Angles(rad(-3), rad(28), rad(-6)), 0.42, 1500, false)
	-- ПТИЦЫ
	local birds = { { -21, 41, 5, 40 }, { -17, 44, 1, 60 }, { 19, 45, -3, -30 }, { 24, 40, 4, -10 }, { 3, 48, -7, 90 } }
	for i, bd in ipairs(birds) do
		bird(m, V3(bd[1], bd[2], bd[3]), rad(bd[4]), (i % 2 == 0) and Kit.CREAM or WHITE)
	end
	-- ПОДНОЖИЕ: луг, камни, облачка у кромки насыпи
	flowers(m, V3(0, 0, 0), 9, 14, 1601, gy)
	tufts(m, V3(0, 0, 0), 10, 22, 1602, gy)
	ring(m, V3(0, G - 0.1, 0), 10.5, 10, 1.7, { Kit.STONE, C(230, 226, 224), WHITE }, 1603, PEBBLE, 0.2, 0.55)
	Kit.cloudPuff(m, V3(11, G + 0.8, 6), 2.6, Kit.CLOUD, 1610)
	Kit.cloudPuff(m, V3(-10.5, G + 1.0, 7), 2.4, Kit.CLOUD, 1611)
	Kit.cloudPuff(m, V3(1, G + 0.6, -11), 2.8, Kit.CLOUD, 1612)
	speck(m, V3(0, 30, 0), 26, 14, 24, 0.4, { Kit.GOLD, WHITE }, 1620, NEON)
	if lampCore then
		glow(lampCore, C(255, 220, 140), 28, 1.5)
	end
end

----------------------------------------------------------------
-- C · ЗАМОК В ОБЛАКАХ
----------------------------------------------------------------
-- Замок на облаке: двор, четыре угловые башни с луковицами и вымпелами,
-- донжон с фонарной комнатой (лампа) и маяком в небо (Beam), стены
-- с зубцами, ворота с солнцем; РАДУЖНЫЙ МОСТ дугой на соседний
-- облачный островок с фонарём (Beam-сияние под лентами); гирлянды,
-- сад во дворе с фонтаном, плющ по стенам, водопады с кромки облака
-- в пустоту, воздушный шар, птицы, облачка.
local function CastleInTheClouds(m)
	local WALL, WALL_D, WALL_L = C(238, 230, 214), C(196, 186, 172), C(250, 246, 236)
	local ROOF, ROOF_D = Kit.AZURE_D, C(52, 120, 200)
	local RX = 11
	mound(m, RX, Kit.GRASS, Kit.GRASS_D, GRASSM)
	local G = RX * 0.52
	local function gy(x, z)
		return domeY(RX, x, z)
	end
	local CL_SHADE = C(200, 210, 238)

	-- ОБЛАКО-ОСНОВАНИЕ: тело, тёмное подбрюшье, клубки по кромке
	part(m, BALL, V3(34, 9, 24), CFrame.new(0, 7.5, -1), Kit.CLOUD, SP)
	part(m, BALL, V3(31, 5, 21), CFrame.new(0, 4.2, -1), CL_SHADE, SP)
	local rng = Random.new(2001)
	for i = 1, many(9, 5) do
		local a = (i / 9) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		Kit.cloudPuff(m, V3(math.cos(a) * 15.5, 7 + rng:NextNumber(-0.5, 1.2), -1 + math.sin(a) * 10.5), rng:NextNumber(3.2, 4.6), Kit.CLOUD, 2010 + i)
	end
	local Y0 = 11.2   -- верх облака, пол замка
	-- ДВОР и СТЕНЫ: плита двора, четыре стены, дорожка по верху, зубцы
	part(m, BLOCK, V3(22, 1.4, 18), CFrame.new(0, Y0 + 0.4, -2), WALL_L, SLATE)
	local function wall(cx, cz, len, alongX, sgn)
		local size = alongX and V3(len, 6.8, 2.4) or V3(2.4, 6.8, len)
		part(m, BLOCK, size, CFrame.new(cx, Y0 + 3.6, cz), WALL, SLATE)
		part(m, BLOCK, alongX and V3(len, 0.8, 3.2) or V3(3.2, 0.8, len), CFrame.new(cx, Y0 + 7.2, cz), WALL_D, SLATE)
		-- ряды камня: светлые и тёмные блоки в шахматном порядке
		local nb = many(math.floor(len / 2.2), 3)
		for k = 0, nb - 1 do
			local t = (k + 0.5) / nb - 0.5
			for row = 0, 2 do
				if (k + row) % 2 == 0 then
					local o = alongX and V3(t * len, Y0 + 1.6 + row * 2.0, sgn * 1.3) or V3(sgn * 1.3, Y0 + 1.6 + row * 2.0, t * len)
					part(m, BLOCK, alongX and V3(1.8, 1.4, 0.25) or V3(0.25, 1.4, 1.8), CFrame.new(V3(cx, 0, cz) + o), (row % 2 == 0) and WALL_D or WALL_L, SLATE)
				end
			end
		end
		local nm = many(math.floor(len / 2.4), 3)
		for k = 0, nm - 1 do
			local t = (k + 0.5) / nm - 0.5
			local o = alongX and V3(t * len, Y0 + 8.3, 0) or V3(0, Y0 + 8.3, t * len)
			part(m, BLOCK, V3(1.5, 1.4, 1.5), CFrame.new(V3(cx, 0, cz) + o), WALL, SLATE)
		end
	end
	wall(0, -11, 18, true, -1)
	wall(-9, -2, 16, false, -1)
	wall(9, -2, 16, false, 1)
	wall(-6, 7, 6, true, 1)
	wall(6, 7, 6, true, 1)
	-- ВОРОТА: два столба, арка-полуобруч, дверь, солнце-эмблема
	for _, s in ipairs({ -1, 1 }) do
		part(m, BLOCK, V3(2.2, 7.6, 3.0), CFrame.new(s * 3.4, Y0 + 3.8, 7), WALL_D, SLATE)
	end
	do
		local pts = {}
		local na = many(9, 5)
		for i = 0, na do
			local a = (i / na) * math.pi
			pts[i + 1] = V3(math.cos(a) * 3.6, Y0 + 7.4 + math.sin(a) * 3.2, 7)
		end
		tube(m, pts, 1.6, 1.6, WALL_D, WALL, SLATE)
	end
	part(m, BLOCK, V3(5.6, 6.2, 0.5), CFrame.new(0, Y0 + 3.4, 7.6), C(80, 120, 190), WOOD)
	for k = 0, many(6, 3) - 1 do
		part(m, BALL, V3(0.5, 0.5, 0.3), CFrame.new(-1.8 + (k % 3) * 1.8, Y0 + 2.2 + math.floor(k / 3) * 2.6, 7.9), Kit.GOLD, METAL)
	end
	do
		local sun = CFrame.new(0, Y0 + 12.6, 7.4)
		part(m, CYL, V3(0.6, 4.0, 4.0), sun * CFrame.Angles(0, rad(90), 0), Kit.GOLD, METAL)
		part(m, CYL, V3(0.8, 2.4, 2.4), sun * CFrame.Angles(0, rad(90), 0), C(255, 236, 160), NEON)
		for k = 0, many(10, 5) - 1 do
			local a = k / 10 * math.pi * 2
			part(m, BALL, V3(0.7, 1.8, 0.4), sun * CFrame.new(math.cos(a) * 2.6, math.sin(a) * 2.6, 0) * CFrame.Angles(0, 0, a - rad(90)), Kit.GOLD, METAL)
		end
	end
	-- БАШНИ: четыре угловые с луковицами, окна, вымпелы
	local WIND = V3(1, 0, 0.35).Unit
	local function tower(x, z, d, h, roofCol, seed)
		local cy = Y0 + h / 2
		part(m, CYL, V3(h, d, d), CFrame.new(x, cy, z) * CFrame.Angles(0, 0, rad(90)), WALL, SLATE)
		disc(m, V3(x, Y0 + h * 0.45, z), d + 0.8, 0.7, WALL_D, SLATE)
		disc(m, V3(x, Y0 + h - 0.4, z), d + 1.2, 0.9, WALL_D, SLATE)
		-- луковица: широкий эллипсоид и острый над ним, золотой шар и шпиль
		part(m, BALL, V3(d + 1.4, d * 0.9, d + 1.4), CFrame.new(x, Y0 + h + d * 0.28, z), roofCol, SP)
		part(m, BALL, V3(d * 0.7, d * 1.1, d * 0.7), CFrame.new(x, Y0 + h + d * 0.78, z), roofCol, SP)
		part(m, BALL, V3(d * 0.32, d * 0.9, d * 0.32), CFrame.new(x, Y0 + h + d * 1.28, z), roofCol:Lerp(WHITE, 0.3), SP)
		part(m, BALL, V3(1.1, 1.1, 1.1), CFrame.new(x, Y0 + h + d * 1.72, z), Kit.GOLD, METAL)
		pennant(m, V3(x, Y0 + h + d * 1.75, z), 3.2, (seed % 2 == 0) and Kit.ROSE or Kit.GOLD, WIND)
		-- окна по внешним граням, дозорные точки
		local r2 = Random.new(seed)
		for k = 1, many(4, 2) do
			local a = r2:NextNumber(0, math.pi * 2)
			local wy = Y0 + 3 + k * (h - 5) / 4
			part(m, BLOCK, V3(0.9, 1.5, 0.35), CFrame.new(x + math.cos(a) * d * 0.5, wy, z + math.sin(a) * d * 0.5) * CFrame.Angles(0, -a + rad(90), 0), Kit.GOLD, NEON)
		end
	end
	tower(-9, -11, 6.4, 13, ROOF, 2101)
	tower(9, -11, 6.4, 13, ROOF, 2102)
	tower(-9, 7, 5.8, 11, Kit.ROSE, 2103)
	tower(9, 7, 5.8, 11, Kit.ROSE, 2104)
	-- ДОНЖОН: толстая башня, пояса, окна спиралью, балкон-обруч,
	-- зубцы, купол, фонарная комната (лампа), шпиль, длинный вымпел
	local kx, kz, kd, kh = 0, -3, 11, 22
	part(m, CYL, V3(kh, kd, kd), CFrame.new(kx, Y0 + kh / 2, kz) * CFrame.Angles(0, 0, rad(90)), WALL_L, SLATE)
	for i = 1, 3 do
		disc(m, V3(kx, Y0 + i * 5.5, kz), kd + 0.9, 0.7, WALL_D, SLATE)
	end
	for k = 0, many(8, 4) - 1 do
		local a = k * 0.85 + 0.6
		local wy = Y0 + 4 + k * 2.1
		part(m, BLOCK, V3(1.1, 1.8, 0.35), CFrame.new(kx + math.cos(a) * kd * 0.5, wy, kz + math.sin(a) * kd * 0.5) * CFrame.Angles(0, -a + rad(90), 0), Kit.GOLD, NEON)
	end
	hoop(m, V3(kx, Y0 + kh - 0.6, kz), kd * 0.5 + 1.2, 1.1, WALL_D, WALL, SLATE, nil, 20)
	for k = 0, many(12, 6) - 1 do
		local a = k / 12 * math.pi * 2
		part(m, BLOCK, V3(1.4, 1.6, 1.2), CFrame.new(kx + math.cos(a) * (kd * 0.5 + 0.9), Y0 + kh + 0.6, kz + math.sin(a) * (kd * 0.5 + 0.9)) * CFrame.Angles(0, -a, 0), WALL, SLATE)
	end
	part(m, BALL, V3(kd + 1.0, 6.5, kd + 1.0), CFrame.new(kx, Y0 + kh + 2.2, kz), ROOF, SP)
	-- фонарная комната: стеклянный барабан с золотым ядром
	local lampY = Y0 + kh + 6.6
	local lampCore = part(m, BALL, V3(2.6, 2.6, 2.6), CFrame.new(kx, lampY, kz), C(255, 226, 140), NEON)
	local drum = part(m, CYL, V3(3.6, 5.2, 5.2), CFrame.new(kx, lampY, kz) * CFrame.Angles(0, 0, rad(90)), C(220, 240, 255), GLASS)
	drum.Transparency = 0.5
	for k = 0, 3 do
		local a = rad(45 + k * 90)
		limb(m, V3(kx + math.cos(a) * 2.4, lampY - 1.8, kz + math.sin(a) * 2.4), V3(kx + math.cos(a) * 2.4, lampY + 1.8, kz + math.sin(a) * 2.4), 0.36, Kit.GOLD_D, METAL)
	end
	disc(m, V3(kx, lampY + 2.0, kz), 6.2, 0.6, Kit.GOLD_D, METAL)
	part(m, BALL, V3(4.4, 3.4, 4.4), CFrame.new(kx, lampY + 3.4, kz), ROOF_D, SP)
	tube(m, { V3(kx, lampY + 4.4, kz), V3(kx, lampY + 9.5, kz) }, 1.0, 0.3, Kit.GOLD, Kit.GOLD, METAL)
	part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(kx, lampY + 9.8, kz), Kit.GOLD, METAL)
	pennant(m, V3(kx, lampY + 9.6, kz), 3.6, Kit.AZURE, WIND)
	glow(lampCore, C(255, 222, 140), 34, 1.6)
	-- гирлянды флажков между башнями и с донжона
	bunting(m, V3(-9, Y0 + 14.5, -11), V3(9, Y0 + 14.5, -11), 9, 1.6, { Kit.ROSE, Kit.AZURE, Kit.GOLD, Kit.LAVENDER }, 2201)
	bunting(m, V3(-9, Y0 + 12.5, 7), V3(9, Y0 + 12.5, 7), 8, 1.6, { Kit.GOLD, Kit.ROSE, Kit.AZURE }, 2202)
	bunting(m, V3(-9, Y0 + 14.5, -11), V3(kx - 4, Y0 + kh + 1, kz), 6, 1.2, { Kit.AZURE, Kit.LAVENDER, Kit.GOLD }, 2203)
	bunting(m, V3(9, Y0 + 14.5, -11), V3(kx + 4, Y0 + kh + 1, kz), 6, 1.2, { Kit.ROSE, Kit.GOLD, Kit.AZURE }, 2204)
	-- ДВОР: фонтан перед донжоном, живая изгородь, топиарии, цветники
	do
		local fc = V3(0, Y0 + 1.1, 4.2)
		disc(m, fc, 5.0, 0.9, WALL_D, SLATE)
		local fw = disc(m, fc + V3(0, 0.5, 0), 4.2, 0.4, C(150, 210, 255), GLASS)
		fw.Transparency = 0.3
		tube(m, { fc, fc + V3(0, 2.4, 0) }, 0.8, 0.6, WALL_D, WALL_D, SLATE)
		disc(m, fc + V3(0, 2.5, 0), 2.2, 0.4, WALL, SLATE)
		for i = 1, many(6, 3) do
			local a = i * 1.05
			local sp = part(m, BALL, V3(0.4, 0.9, 0.4), CFrame.new(fc + V3(math.cos(a) * 1.0, 3.2, math.sin(a) * 1.0)) * CFrame.Angles(0, -a, rad(30)), C(200, 235, 255), GLASS)
			sp.Transparency = 0.3
		end
	end
	for _, s in ipairs({ -1, 1 }) do
		for k = 0, many(4, 2) - 1 do
			part(m, BALL, V3(2.2, 1.6, 2.2), CFrame.new(s * (5.5 + (k % 2) * 0.6), Y0 + 1.6, -8 + k * 2.6), (k % 2 == 0) and Kit.GRASS or Kit.GRASS_D, GRASSM)
		end
		local tb = V3(s * 6.2, Y0 + 1.1, 3.6)
		limb(m, tb, tb + V3(0, 2.4, 0), 0.5, BARK_D, WOOD)
		part(m, BALL, V3(2.6, 2.6, 2.6), CFrame.new(tb + V3(0, 3.4, 0)), Kit.GRASS, GRASSM)
		part(m, BALL, V3(1.8, 1.8, 1.8), CFrame.new(tb + V3(0, 5.2, 0)), Kit.GRASS_D, GRASSM)
		part(m, BALL, V3(0.8, 0.8, 0.8), CFrame.new(tb + V3(0, 6.3, 0)), Kit.GOLD, NEON)
	end
	flowers(m, V3(0, Y0 + 1.1, -3), 3.6, 8, 2210)
	-- плющ по передней стене и донжону
	vine(m, { V3(-8.4, Y0 + 1.2, 8.4), V3(-7.6, Y0 + 3.5, 8.6), V3(-6.2, Y0 + 5.8, 8.5), V3(-4.5, Y0 + 7.6, 8.3) }, 0.7, 0.4, Kit.GRASS, Kit.GRASS_D, 1.8, 2221)
	vine(m, { V3(7.8, Y0 + 1.2, 8.5), V3(7.0, Y0 + 3.4, 8.7), V3(5.6, Y0 + 6.0, 8.5) }, 0.7, 0.4, Kit.GRASS, Kit.GRASS_D, 1.8, 2222)
	vine(m, { V3(kx + 4.5, Y0 + 1.5, kz + 3.6), V3(kx + 5.4, Y0 + 5, kz + 2.4), V3(kx + 5.6, Y0 + 9, kz + 0.4), V3(kx + 5.2, Y0 + 12.5, kz - 1.6) }, 0.7, 0.4, Kit.GRASS, Kit.GRASS_D, 1.8, 2223)

	-- РАДУЖНЫЙ МОСТ: от ворот дугой на облачный островок справа-спереди,
	-- шесть лент рядом, под ними сияние (Beam-дуга)
	local A, B = V3(0, Y0 + 0.6, 9.5), V3(19, G + 2.4, 17)
	local along = (B - A) * V3(1, 0, 1)
	local side = along.Unit:Cross(UP)
	local RAINBOW = { C(255, 118, 118), C(255, 178, 96), C(255, 232, 118), C(136, 226, 140), C(120, 200, 255), C(186, 156, 255) }
	local nseg = many(14, 7)
	for k, col in ipairs(RAINBOW) do
		local off = side * ((k - 3.5) * 0.95)
		local pts = {}
		for i = 0, nseg do
			local t = i / nseg
			pts[i + 1] = A:Lerp(B, t) + UP * (11 * math.sin(t * math.pi)) + off
		end
		tube(m, pts, 0.95, 0.95, col, col, SP)
	end
	beam(lampCore, A - V3(0, 0.8, 0), B - V3(0, 0.6, 0), 8, 8, C(255, 200, 220), C(190, 220, 255), 0.62, 0.62,
		{ name = "RainbowGlow", curve = 14.7, emission = 0.45 })
	-- островок: облачко, фонарь, деревце
	Kit.cloudPuff(m, B - V3(0, 2.0, 0), 4.2, Kit.CLOUD, 2301)
	Kit.cloudPuff(m, B + V3(3.5, -2.4, -2.5), 3.0, Kit.CLOUD, 2302)
	limb(m, B + V3(2.2, -0.2, -1.5), B + V3(2.2, 3.6, -1.5), 0.36, IRON, METAL)
	lantern(m, B + V3(2.2, 4.4, -1.5), 0.65, Kit.GOLD)
	miniTree(m, B + V3(-2.4, -0.3, 1.8), 4.4, 1.9, TREE_TONES[2], 2310, true)
	part(m, BALL, V3(5, 1.0, 4.4), CFrame.new(B + V3(0.4, -0.4, 0.6)), Kit.GRASS, GRASSM)

	-- ВОДОПАДЫ с кромки облака в пустоту — губа, лист, туман у подножия.
	-- Губы стояли на (±12.5, 8.8, 7.6): лист в три студа высотой тонул
	-- в клубках кромки, и снаружи торчал только его низ — кубик льда
	-- у подножия. Теперь губа выше и снаружи кромки (над передними
	-- клубками), лист вдвое выше и уже — читается струёй.
	for _, s in ipairs({ -1, 1 }) do
		local lip = V3(s * 13, 10.2, 8.2)
		part(m, BALL, V3(3.0, 0.9, 2.4), CFrame.new(lip), C(190, 230, 255), GLASS).Transparency = 0.35
		waterSheet(m, lip + V3(0, 0, 0.9), V3(lip.X, G + 0.4, lip.Z + 0.9), 2.4, V3(s * 0.3, 0, 1))
		Kit.cloudPuff(m, V3(lip.X, G + 0.7, lip.Z + 1.4), 2.2, Kit.CLOUD, 2320 + s)
		splash(m, V3(lip.X, G + 0.5, lip.Z + 0.9), 2.0, 2330 + s)
	end

	-- ВОЗДУШНЫЙ ШАР слева вверху, ПТИЦЫ, парящие облачка, пыльца
	do
		local bc = V3(-21, 36, 4)
		part(m, BALL, V3(8.4, 9.8, 8.4), CFrame.new(bc), Kit.AZURE, FABRIC)
		for k = 0, many(6, 3) - 1 do
			local a = k / 6 * math.pi * 2
			part(m, BALL, V3(1.3, 9.9, 0.5), CFrame.new(bc) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, 4.1), (k % 2 == 0) and Kit.GOLD or Kit.CREAM, FABRIC)
		end
		part(m, BALL, V3(2.6, 1.6, 2.6), CFrame.new(bc - V3(0, 5.3, 0)), Kit.GOLD_D, FABRIC)
		part(m, BLOCK, V3(2.6, 1.8, 2.6), CFrame.new(bc - V3(0, 9.4, 0)), C(176, 128, 80), WOOD)
		hoop(m, bc - V3(0, 8.4, 0), 1.5, 0.3, C(120, 84, 56), nil, WOOD, nil, 12)
		for k = 0, 3 do
			local a = rad(45 + k * 90)
			limb(m, bc - V3(0, 5.6, 0) + V3(math.cos(a) * 1.8, 0, math.sin(a) * 1.8), bc - V3(0, 8.5, 0) + V3(math.cos(a) * 1.3, 0, math.sin(a) * 1.3), 0.14, IRON, FABRIC)
		end
		part(m, BALL, V3(0.9, 1.2, 0.9), CFrame.new(bc - V3(1.5, 10.2, 0.8)), Kit.CREAM, FABRIC)
	end
	local birds = { { 20, 36, -6, -40 }, { 24, 39, -2, -20 }, { -10, 44, -9, 70 }, { 6, 47, 3, 110 } }
	for i, bd in ipairs(birds) do
		bird(m, V3(bd[1], bd[2], bd[3]), rad(bd[4]), (i % 2 == 0) and Kit.CREAM or WHITE)
	end
	Kit.cloudPuff(m, V3(22, 26, -10), 2.6, Kit.CLOUD, 2401)
	Kit.cloudPuff(m, V3(-24, 22, -6), 2.2, Kit.CLOUD, 2402)
	Kit.cloudPuff(m, V3(16, 44, 2), 2.0, Kit.CLOUD, 2403)
	speck(m, V3(0, 28, -2), 20, 12, 22, 0.42, { Kit.GOLD, WHITE }, 2410, NEON)
	-- BEAM: маяк с фонарной комнаты в небо, вымпел-лента с донжона
	beam(lampCore, V3(kx, lampY + 1, kz), V3(kx, lampY + 40, kz), 3.6, 1.2, C(255, 232, 160), WHITE, 0.55, 1, { name = "Beacon", emission = 0.55 })
	beam(lampCore, V3(kx, lampY + 9.4, kz), V3(kx, lampY + 9.4, kz) + WIND * 11 + V3(0, -1.5, 0), 1.4, 0.2, Kit.AZURE, WHITE, 0.3, 1, { name = "Streamer" })
	-- луг у подножия облака
	flowers(m, V3(0, 0, 4), 9, 12, 2420, gy)
	tufts(m, V3(0, 0, 2), 10, 18, 2421, gy)
end

----------------------------------------------------------------
-- D · КОЛОДЕЦ ЖЕЛАНИЙ
----------------------------------------------------------------
-- Каменный колодец на лужайке: два ряда камней, обод, вода; столбы
-- с плющом, ворот с рукоятью, верёвка и ведро над водой, черепичная
-- крыша с золотой звездой на коньке. Из воды вверх — СТОЛБ СВЕТА
-- (стеклянные трубы, неоновое ядро, Beam), по спирали в чашу падают
-- золотые звёзды со шлейфами (три с Beam-росчерком), две уже упали —
-- круги на воде. Вокруг: булыжная площадка, монеты, ленты желаний на
-- столбах, скамейка, фонарь, кусты, цветы, светляки, облачка. Лампа
-- в воде.
local function WishingWell(m)
	local STONE, STONE_D, STONE_L = ROCK, ROCK_D, ROCK_L
	local WATER, WATER_D = C(120, 195, 255), C(80, 150, 235)
	local RX = 11
	mound(m, RX, Kit.GRASS, Kit.GRASS_D, GRASSM)
	local G = RX * 0.52
	local function gy(x, z)
		return domeY(RX, x, z)
	end
	local WY = domeY(RX, 0, 0)   -- макушка насыпи: тут стоит колодец

	-- БУЛЫЖНАЯ ПЛОЩАДКА вокруг колодца — плоские камни двумя кольцами
	ring(m, V3(0, G + 0.15, 0), 7.6, 16, 2.0, { STONE_L, STONE, C(186, 184, 194) }, 3001, PEBBLE, 0, 0.35)
	ring(m, V3(0, G - 0.05, 0), 10.4, 22, 2.1, { STONE, STONE_L, C(186, 184, 194) }, 3002, PEBBLE, 0, 0.35)
	-- ШАХТА и два ряда камней, обод
	part(m, CYL, V3(5.0, 10.4, 10.4), CFrame.new(0, WY + 2.5, 0) * CFrame.Angles(0, 0, rad(90)), STONE_D, SLATE)
	for row = 0, 1 do
		local nb = many(14, 7)
		for k = 0, nb - 1 do
			local a = (k + row * 0.5) / nb * math.pi * 2
			part(m, BALL, V3(2.8, 1.9, 2.1), CFrame.new(math.cos(a) * 5.2, WY + 1.1 + row * 1.9, math.sin(a) * 5.2) * CFrame.Angles(0, -a, 0),
				((k + row) % 2 == 0) and STONE or STONE_L, SLATE)
		end
	end
	hoop(m, V3(0, WY + 4.5, 0), 5.3, 1.5, STONE_L, STONE, SLATE, nil, 24)
	-- ВОДА: стеклянный диск, под ним светящееся ядро (лампа)
	local water = disc(m, V3(0, WY + 4.1, 0), 9.6, 0.5, WATER, GLASS)
	water.Transparency = 0.35
	water.Reflectance = 0.15
	local core = disc(m, V3(0, WY + 3.6, 0), 8.2, 0.5, WATER_D, NEON)
	core.Transparency = 0.25
	glow(water, C(150, 210, 255), 30, 1.6)
	-- круги от упавших звёзд и сами звёзды в воде
	for i, rr in ipairs({ 1.6, 2.9, 4.1 }) do
		hoop(m, V3(1.2, WY + 4.4, -0.6), rr, 0.22 + i * 0.03, WHITE, C(230, 245, 255), SP, nil, 14)
	end
	star5(m, CFrame.new(1.2, WY + 4.6, -0.6) * CFrame.Angles(rad(-90), 0, rad(20)), 1.3, Kit.GOLD)
	star5(m, CFrame.new(-2.4, WY + 4.5, 1.4) * CFrame.Angles(rad(-75), rad(30), 0), 0.9, C(255, 236, 160))
	-- СТОЛБЫ, ворот, рукоять, верёвка, ведро
	for _, s in ipairs({ -1, 1 }) do
		tube(m, { V3(s * 5.4, WY + 3.5, 0), V3(s * 5.4, WY + 13.2, 0) }, 1.2, 1.0, BARK, BARK_D, WOOD)
		part(m, BLOCK, V3(1.5, 0.5, 1.5), CFrame.new(s * 5.4, WY + 13.4, 0), BARK_D, WOOD)
	end
	limb(m, V3(-5.4, WY + 13.0, 0), V3(5.4, WY + 13.0, 0), 1.0, BARK_D, WOOD)
	part(m, CYL, V3(11.6, 0.8, 0.8), CFrame.new(0, WY + 10.6, 0), Kit.GOLD_D, METAL)
	part(m, CYL, V3(3.4, 1.7, 1.7), CFrame.new(0.6, WY + 10.6, 0), C(200, 176, 140), FABRIC)
	for k = -1, 1 do
		hoop(m, V3(0.6 + k * 1.0, WY + 10.6, 0), 0.9, 0.22, C(160, 136, 100), nil, FABRIC, CFrame.Angles(0, 0, rad(90)), 10)
	end
	limb(m, V3(5.9, WY + 10.6, 0), V3(7.2, WY + 10.6, 0), 0.5, Kit.GOLD_D, METAL)
	limb(m, V3(7.2, WY + 10.6, 0), V3(7.2, WY + 8.6, 0), 0.5, Kit.GOLD_D, METAL)
	limb(m, V3(7.2, WY + 8.6, 0), V3(8.6, WY + 8.6, 0), 0.7, BARK, WOOD)
	tube(m, { V3(0.6, WY + 9.7, 0), V3(0.9, WY + 8.0, 0.2) }, 0.26, 0.26, C(200, 176, 140), C(200, 176, 140), FABRIC)
	do
		local bc = V3(1.0, WY + 6.8, 0.3)
		part(m, CYL, V3(2.4, 2.3, 2.3), CFrame.new(bc) * CFrame.Angles(0, 0, rad(90)), BARK, WOOD)
		hoop(m, bc + V3(0, 0.9, 0), 1.2, 0.22, IRON, nil, METAL, nil, 12)
		hoop(m, bc - V3(0, 0.8, 0), 1.15, 0.22, IRON, nil, METAL, nil, 12)
		tube(m, { bc + V3(-1.1, 0.8, 0), bc + V3(-0.6, 1.9, 0), bc + V3(0.6, 1.9, 0), bc + V3(1.1, 0.8, 0) }, 0.18, 0.18, IRON, IRON, METAL)
	end
	-- КРЫША: две наклонные плиты, черепица рядами, конёк, звезда
	local RY = WY + 13.6
	for _, s in ipairs({ -1, 1 }) do
		local slab = CFrame.new(0, RY + 1.9, s * 2.5) * CFrame.Angles(s * rad(38), 0, 0)
		part(m, BLOCK, V3(13.4, 0.4, 6.4), slab, Kit.AZURE_D, SP)
		for row = 0, 2 do
			for k = 0, many(7, 4) - 1 do
				local t = (k + 0.5 + (row % 2) * 0.5) / 7 - 0.5
				part(m, BALL, V3(1.9, 0.5, 2.2), slab * CFrame.new(t * 13, 0.35, s * (2.3 - row * 1.9)), (k + row) % 2 == 0 and Kit.AZURE or C(100, 175, 240), SP)
			end
		end
	end
	limb(m, V3(-7.2, RY + 4.1, 0), V3(7.2, RY + 4.1, 0), 0.7, Kit.GOLD_D, METAL)
	for _, s in ipairs({ -1, 1 }) do
		part(m, BALL, V3(0.6, 4.4, 5.2), CFrame.new(s * 6.4, RY + 1.6, 0), BARK, WOOD)
	end
	star5(m, CFrame.new(0, RY + 6.0, 0) * CFrame.Angles(0, rad(10), 0), 1.6, Kit.GOLD, METAL)
	limb(m, V3(0, RY + 4.1, 0), V3(0, RY + 5.2, 0), 0.3, Kit.GOLD_D, METAL)
	-- ЛЕНТЫ ЖЕЛАНИЙ на столбах и перекладине
	local ribbonCols = { Kit.ROSE, Kit.AZURE, Kit.GOLD, Kit.LAVENDER, WHITE }
	local rng = Random.new(3101)
	for i = 1, many(10, 5) do
		local s = (i % 2 == 0) and 1 or -1
		local at = (i <= 6) and V3(s * 5.4, WY + 5 + (i * 1.3) % 7, 0.65) or V3(-4 + (i - 7) * 2.6, WY + 12.5, 0.6)
		local col = ribbonCols[(i % #ribbonCols) + 1]
		part(m, BALL, V3(0.7, 0.5, 0.5), CFrame.new(at), col, FABRIC)
		local d1 = V3(rng:NextNumber(-0.3, 0.3), -1, rng:NextNumber(0.3, 0.7)).Unit
		local d2 = V3(rng:NextNumber(-0.5, 0.5), -0.6, rng:NextNumber(0.4, 0.9)).Unit
		local mid = at + d1 * 1.6
		part(m, BALL, V3(0.5, 0.12, 1.8), CFrame.lookAt(at:Lerp(mid, 0.5), mid), col, FABRIC)
		part(m, BALL, V3(0.45, 0.12, 1.6), CFrame.lookAt(mid:Lerp(mid + d2 * 1.5, 0.5), mid + d2 * 1.5), col, FABRIC)
	end
	-- ПЛЮЩ по столбам
	vine(m, { V3(-6.1, WY + 3.6, 0.4), V3(-6.3, WY + 6, 0.7), V3(-6.0, WY + 8.6, 0.5), V3(-6.2, WY + 11, 0.3) }, 0.5, 0.3, Kit.GRASS, Kit.GRASS_D, 1.6, 3201)
	vine(m, { V3(6.1, WY + 3.6, -0.4), V3(6.2, WY + 5.8, -0.7), V3(6.0, WY + 8.4, -0.4) }, 0.5, 0.3, Kit.GRASS, Kit.GRASS_D, 1.6, 3202)

	-- СТОЛБ СВЕТА из воды: неоновое ядро и три стеклянные оболочки, все —
	-- вытянутые эллипсоиды, а не цилиндры: у цилиндров плоские торцы
	-- ступеньками торчали над крышей стопкой труб; округлый верх тает
	-- в Beam. Оболочки шире — короче, низ каждой в воде.
	local colH = 28
	for i, spec in ipairs({ { 1.6, 0.2, NEON }, { 3.2, 0.55, GLASS }, { 5.0, 0.72, GLASS }, { 6.8, 0.86, GLASS } }) do
		local h = colH - (i - 1) * 3
		local p = part(m, BALL, V3(spec[1], h, spec[1]), CFrame.new(0, WY + 3.6 + h / 2, 0),
			(i == 1) and C(220, 240, 255) or C(180, 225, 255), spec[3])
		p.Transparency = spec[2]
	end
	speck(m, V3(0, WY + 18, 0), 3.2, 12, 22, 0.34, { WHITE, Kit.GOLD, C(200, 235, 255) }, 3301, NEON)
	beam(water, V3(0, WY + 4.3, 0), V3(0, WY + 58, 0), 8, 3, C(160, 215, 255), WHITE, 0.4, 1, { name = "Column", emission = 0.45 })
	beam(water, V3(0, WY + 4.3, 0), V3(0, WY + 34, 0), 3.2, 1.6, WHITE, C(255, 236, 170), 0.35, 1,
		{ name = "ColumnCore", tex = TEX_WAVES, texLen = 7, speed = 0.5, emission = 0.5 })

	-- ПАДАЮЩИЕ ЗВЁЗДЫ: по спирали вокруг столба вниз к чаше, шлейф за
	-- каждой из тающих шариков, у трёх крупных — Beam-росчерк
	local starN = many(10, 5)
	for i = 1, starN do
		local t = (i - 0.5) / starN
		local a = i * 1.9
		local r = 4.5 + t * 8
		local p = V3(math.cos(a) * r, WY + 9 + t * 40, math.sin(a) * r)
		local toward = (V3(0, WY + 5, 0) - p).Unit
		local size = 1.1 + t * 1.2
		local col = (i % 3 == 0) and WHITE or Kit.GOLD
		star5(m, CFrame.new(p) * CFrame.Angles(0, 0, a), size, col)
		for k = 1, many(5, 3) do
			local q = p - toward * (k * size * 0.9)
			local sz = size * (0.5 - k * 0.07)
			local b = part(m, BALL, V3(sz, sz, sz), CFrame.new(q), col, NEON)
			b.Transparency = 0.15 + k * 0.14
		end
		if i % 3 == 1 then
			beam(water, p - toward * (size * 5.5), p, 0.3, size * 0.8, col, col, 1, 0.3, { name = "Streak", emission = 0.6 })
		end
	end
	-- МОНЕТЫ по булыжнику и на ободе, скамейка, фонарь, кусты, цветы
	local r2 = Random.new(3401)
	for i = 1, many(26, 10) do
		local a = r2:NextNumber(0, math.pi * 2)
		local d = r2:NextNumber(6.2, 13)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local cf = CFrame.new(x, gy(x, z) + 0.15, z) * CFrame.Angles(r2:NextNumber(-0.3, 0.3), a, rad(90) + r2:NextNumber(-0.3, 0.3))
		part(m, CYL, V3(0.18, 0.95, 0.95), cf, (i % 3 == 0) and C(255, 236, 160) or Kit.GOLD, METAL)
	end
	for i = 1, many(5, 3) do
		local a = i * 1.2 + 0.4
		part(m, CYL, V3(0.18, 0.9, 0.9), CFrame.new(math.cos(a) * 5.3, WY + 5.4, math.sin(a) * 5.3) * CFrame.Angles(0, -a, rad(90)), Kit.GOLD, METAL)
	end
	do
		local bx, bz = 9.5, 5.5
		local by = gy(bx, bz)
		for _, s in ipairs({ -1, 1 }) do
			part(m, CYL, V3(1.6, 1.3, 1.3), CFrame.new(bx + s * 1.8, by + 0.8, bz) * CFrame.Angles(0, 0, rad(90)), BARK_D, WOOD)
		end
		part(m, BLOCK, V3(5.6, 0.5, 1.7), CFrame.new(bx, by + 1.75, bz) * CFrame.Angles(0, rad(-20), 0), BARK, WOOD)
		part(m, BLOCK, V3(5.4, 0.3, 0.6), CFrame.new(bx, by + 1.75, bz - 1.1) * CFrame.Angles(0, rad(-20), 0), BARK_D, WOOD)
	end
	do
		local lx, lz = -9.6, 6.2
		local ly = gy(lx, lz)
		limb(m, V3(lx, ly, lz), V3(lx, ly + 5.6, lz), 0.42, IRON, METAL)
		part(m, BLOCK, V3(1.4, 0.5, 1.4), CFrame.new(lx, ly + 0.2, lz), IRON, METAL)
		lantern(m, V3(lx, ly + 6.6, lz), 0.7, C(255, 220, 140))
	end
	for i, bp in ipairs({ { -7, -8 }, { 8, -7.5 }, { 2, -10.5 } }) do
		local y = gy(bp[1], bp[2])
		foliage(m, V3(bp[1], y + 1.6, bp[2]), 2.4, 1.7, { Kit.GRASS, Kit.GRASS_D, C(150, 226, 120) }, 4, 8, 2.0, 1.2, 3500 + i)
		for k = 1, many(3, 2) do
			local a = k * 2.1 + i
			part(m, BALL, V3(0.7, 0.5, 0.7), CFrame.new(bp[1] + math.cos(a) * 2, y + 2.6 + (k % 2) * 0.5, bp[2] + math.sin(a) * 1.6), (k % 2 == 0) and Kit.ROSE or Kit.LAVENDER, FABRIC)
		end
	end
	flowers(m, V3(0, 0, 0), 12, 20, 3601, gy)
	tufts(m, V3(0, 0, 0), 12.5, 26, 3602, gy)
	-- одуванчики: стебель и пушистая головка
	for i = 1, many(8, 4) do
		local a = i * 0.8 + 0.3
		local d = 9 + (i % 3) * 1.6
		local x, z = math.cos(a) * d, math.sin(a) * d
		local y = gy(x, z)
		local h = 1.8 + (i % 2) * 0.6
		limb(m, V3(x, y, z), V3(x, y + h, z), 0.2, Kit.GRASS_D, GRASSM)
		local puff = part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(x, y + h + 0.4, z), WHITE, SP)
		puff.Transparency = 0.2
	end
	-- грибки у скамейки, облачка у кромки, светляки
	for i = 1, many(4, 2) do
		local x, z = 11 + (i % 2) * 1.4, 2 - i * 1.1
		local y = gy(x, z)
		limb(m, V3(x, y, z), V3(x, y + 0.9, z), 0.4, Kit.CREAM, SP)
		part(m, BALL, V3(1.3, 0.7, 1.3), CFrame.new(x, y + 1.0, z), (i % 2 == 0) and Kit.ROSE or Kit.AZURE, SP)
	end
	Kit.cloudPuff(m, V3(-12, G + 0.8, -4), 2.4, Kit.CLOUD, 3701)
	Kit.cloudPuff(m, V3(13, G + 0.7, -3), 2.2, Kit.CLOUD, 3702)
	Kit.cloudPuff(m, V3(-16, 24, 4), 2.0, Kit.CLOUD, 3703)
	speck(m, V3(0, WY + 6, 0), 13, 5, 26, 0.3, { Kit.GOLD, C(255, 240, 180) }, 3801, NEON)
	speck(m, V3(0, WY + 30, 0), 12, 14, 12, 0.34, { WHITE, Kit.GOLD }, 3802, NEON)
end

SkySecrets.list = {
	{ id = "SleepingGiant",     name = "Sleeping Giant",       build = SleepingGiant },
	{ id = "SkyWhale",          name = "Sky Whale",            build = SkyWhale },
	{ id = "CastleInTheClouds", name = "Castle in the Clouds", build = CastleInTheClouds },
	{ id = "WishingWell",       name = "Wishing Well",         build = WishingWell },
}

----------------------------------------------------------------
-- СЕМЕЧКО СЕКРЕТА НЕБА
----------------------------------------------------------------
-- Тот же приём, что у Secrets.seed — яйцо с ветвистыми светящимися
-- трещинами, обруч у подножия, искры, — но в цвете локации: скорлупа
-- кремовая, трещины золотые с одной лазурной, вместо каменной подставки
-- облачная подушка, сверху к скорлупе прилипло пёрышко. Имя семечко
-- всё равно не выдаёт («???» всегда), одно на все четыре секрета.
function SkySecrets.seed(m, _index)
	local RX, RY = 6.4, 8.6
	local cy = RY + 3.2
	local shell, shellD = C(250, 246, 234), C(224, 214, 196)
	part(m, BALL, V3(RX * 2, RY * 2, RX * 2), CFrame.new(0, cy, 0), shell, SP)
	part(m, BALL, V3(RX * 1.6, RY * 1.4, RX * 1.6), CFrame.new(0, cy - RY * 0.3, 0), shellD, SP)
	-- блик на плече
	part(m, BALL, V3(3.0, 4.4, 1.9), CFrame.new(-RX * 0.42, cy + RY * 0.45, -RX * 0.62), C(255, 255, 255), SP)
	-- точка на поверхности яйца по широте (t: 0 макушка … 1 низ) и долготе
	local function surf(t, a, out)
		local phi = t * math.pi
		local r = RX * math.sin(phi) + (out or 0)
		return V3(math.cos(a) * r, cy + RY * math.cos(phi), math.sin(a) * r)
	end
	-- три ветвистые трещины сверху вниз: две золотые, одна лазурная
	local rng = Random.new(9 * 17 + 3)
	for k = 1, 3 do
		local tone = (k == 3) and Kit.AZURE or Kit.GOLD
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
	-- золотой обруч у подножия
	local pts = {}
	for i = 0, 24 do
		local a = i / 24 * 2 * math.pi
		pts[#pts + 1] = surf(0.86, a, 0.5)
	end
	tube(m, pts, 0.9, 0.9, Kit.GOLD, Kit.GOLD, METAL)
	-- облачная подушка вместо камня: три клубка кольцом и плоский диск,
	-- на котором они лежат
	part(m, CYL, V3(1.0, 11, 11), CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, rad(90)), Kit.CLOUD_D, SP)
	for i = 1, 3 do
		local a = i * 2.1
		Kit.cloudPuff(m, V3(math.cos(a) * 4.2, 2.2, math.sin(a) * 4.2), 3.0, Kit.CLOUD, 40 + i)
	end
	-- пёрышко, прилипшее к макушке
	Kit.feather(m, V3(1.2, cy + RY * 0.92, -1.0), V3(0.5, 0.55, -0.7), 6.5, 2.6)
	-- искры: золото и белый
	speck(m, V3(0, cy, 0), RX + 2.5, RY, many(14, 6), 0.5, { Kit.GOLD, C(255, 255, 255) }, 9 * 31, NEON)
end

return SkySecrets
