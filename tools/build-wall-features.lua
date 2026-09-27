--!nocheck
-- СТЕНЫ ЛОКАЦИЙ: ВОРОТА, ПИЛОНЫ, ПОСТРОЙКИ, СИЛУЭТ (22 сентября 2026;
-- владелец по кадрам чужих игр и видео: «стены на каждой локации разные —
-- то выше, то ниже, в стенах элементы, отступы, статуи, ворота; туда
-- зайти нельзя, это декорация. Сделай стены не сплошными кубиками,
-- а тематичными: маяк на океане, бонсай или тории на сакуре, замок
-- в джунглях — и в нашем дизайне»).
--
-- ЧЕТЫРЕ СЛОЯ, все — ЧИСТАЯ ДЕКОРАЦИЯ перед стеной и на ней:
--   1. ВОРОТА на входе в локацию (`gate`): два пилона по краям коридора
--      и перекладина над дорогой на высоте 30+ — пробегаешь под ними,
--      и сразу понятно, что локация сменилась. Как в видео владельца.
--   2. ПИЛОНЫ вдоль стены (`pylons`) каждые 70–120 студов: тематическая
--      колонна/контрфорс с знаменем, фонарём или гербом. Именно они
--      ломают «сплошную плиту»: стена читается лентой выступов.
--   3. ПОСТРОЙКИ (`landmarks`), 2–3 на локацию: маяк, храм-пирамида,
--      тории с пагодой, дом-гриб, штольня, кузня с лавопадом, шлюз
--      станции, золотые ворота. Стоят вплотную к стене и выступают
--      в коридор на 14–26 — то самое «зайти нельзя, но смотреть есть на что».
--   4. СИЛУЭТ СВЕРХУ (`crown`): башенки, шпили, руины и деревья на макушке
--      стены каждые ~150 студов — линия неба перестаёт быть ровной.
--
-- ПОЧЕМУ ТУДА НЕЛЬЗЯ ЗАЙТИ. Тела стен (`Map.Walls`) и невидимый щит
-- (`Bounds`, строится сервером от тел стен) НЕ ТРОГАЮТСЯ вовсе: всё
-- новое стоит ПЕРЕД гранью и сверху, `CanCollide = false`. Игрок
-- упирается в ту же плоскость, что и раньше, а ниши и выступы — рисунок.
-- `CanQuery = true` оставлен намеренно: по нему норы обходят декор
-- (`Zones.clutterAt`), иначе лунка легла бы внутрь пилона.
--
-- Высоты: ничего выше ~130 над коридором (крыша щита 150, правило
-- overhead), перекладина ворот от 30 — под ней пробегает и велосипед.
--
-- Запуск: копия одним файлом в `src/shared/WallTool.luau` (Rojo),
-- из песочницы MCP — загрузчик по Source (тулу нужен Config):
--   T.build()            — все десять локаций
--   T.build({ 4, 5 })    — только эти
--   T.clear()            — снести
-- Идемпотентно: своё лежит в модели `wallworks` в папке локации
-- и сносится целиком перед постройкой. Файл из src/shared удалить после.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local V3 = Vector3.new
local C = Color3.fromRGB
local rad = math.rad
local NEON = Enum.Material.Neon

local ROOT = "wallworks"

----------------------------------------------------------------
-- Кирпичики
----------------------------------------------------------------
local function mk(parent, name, size, cf, color, opts)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = true
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Size, p.CFrame, p.Color = size, cf, color
	if opts then
		if opts.mat then
			p.Material = opts.mat
		end
		if opts.alpha then
			p.Transparency = opts.alpha
		end
		if opts.shape then
			p.Shape = opts.shape
		end
	end
	p.Parent = parent
	return p
end

local function blob(parent, name, size, cf, color, opts)
	local p = mk(parent, name, size, cf, color, opts)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

-- Цилиндр: длина лежит вдоль ЛОКАЛЬНОЙ X, и Shape надо ставить явно —
-- без него получается коробка (первая сборка маяка вышла квадратной).
local function cylY(parent, name, d, h, cf, color, opts)
	local p = mk(parent, name, V3(h, d, d), cf * CFrame.Angles(0, 0, rad(90)), color, opts)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function cylZ(parent, name, d, len, cf, color, opts)
	local p = mk(parent, name, V3(len, d, d), cf * CFrame.Angles(0, rad(90), 0), color, opts)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function wedge(parent, name, size, cf, color, opts)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, true, false
	p.Material = Enum.Material.SmoothPlastic
	p.Size, p.CFrame, p.Color = size, cf, color
	if opts and opts.mat then
		p.Material = opts.mat
	end
	if opts and opts.alpha then
		p.Transparency = opts.alpha
	end
	p.Parent = parent
	return p
end

-- четыре клина по квадрантам — настоящая пирамида (вершина CornerWedge
-- в углу +X −Z, см. правило крепости)
local function pyramid(parent, name, w, h, cf, color, opts)
	for i = 0, 3 do
		local p = Instance.new("CornerWedgePart")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, true, false
		p.Material = Enum.Material.SmoothPlastic
		p.Size = V3(w / 2, h, w / 2)
		p.Color = color
		if opts and opts.mat then
			p.Material = opts.mat
		end
		local q = ({ CFrame.new(-w / 4, 0, w / 4), CFrame.new(w / 4, 0, w / 4),
			CFrame.new(w / 4, 0, -w / 4), CFrame.new(-w / 4, 0, -w / 4) })[i + 1]
		p.CFrame = cf * q * CFrame.Angles(0, rad(-90 * i), 0)
		p.Parent = parent
	end
end

-- знамя: полотнище с бахромой и перекладиной
-- ЗНАМЯ ПОДРОБНЕЕ (26 сентября 2026; владелец: «флаги на стенах — больше
-- деталей, неестественно выглядят»): древко с золотыми навершиями
-- и петлями, полотнище с каймой по трём сторонам, полосой по середине,
-- гербом в кольце и ЛАСТОЧКИНЫМ ХВОСТОМ — два клина остриём вниз;
-- прежние три прямоугольника снизу читались бахромой из кубиков.
-- Всё полотнище на 0.1–0.35 от лица, слои разведены по Z.
local function banner(parent, cf, w, h, col, dark, ink)
	local gold = C(246, 200, 84)
	mk(parent, "BannerRod", V3(w * 1.3, 0.7, 0.7), cf, dark)
	for k = -1, 1, 2 do
		blob(parent, "RodKnob", V3(1.3, 1.3, 1.3), cf * CFrame.new(k * w * 0.68, 0, 0), gold)
		mk(parent, "Loop", V3(0.5, 1.2, 0.9), cf * CFrame.new(k * w * 0.36, -0.5, 0.1), dark)
	end
	local body = h * 0.8
	local cloth = mk(parent, "Banner", V3(w, body, 0.4), cf * CFrame.new(0, -body / 2 - 0.4, 0.1), col)
	-- кайма: две боковые и верхняя, на полшага впереди полотнища
	for k = -1, 1, 2 do
		mk(parent, "BannerTrim", V3(w * 0.09, body, 0.5), cf * CFrame.new(k * w * 0.455, -body / 2 - 0.4, 0.2), gold)
	end
	mk(parent, "BannerTrim", V3(w, w * 0.09, 0.5), cf * CFrame.new(0, -0.4 - w * 0.045, 0.2), gold)
	mk(parent, "BannerBand", V3(w * 0.82, body * 0.1, 0.46), cf * CFrame.new(0, -0.4 - body * 0.2, 0.18), dark)
	if ink then
		local c = cf * CFrame.new(0, -0.4 - body * 0.56, 0.26)
		cylZ(parent, "EmblemRing", w * 0.62, 0.3, c, gold)
		cylZ(parent, "Emblem", w * 0.48, 0.36, c * CFrame.new(0, 0, 0.08), ink)
		mk(parent, "EmblemMark", V3(w * 0.12, w * 0.3, 0.3), c * CFrame.new(0, 0, 0.3), dark)
		mk(parent, "EmblemMark", V3(w * 0.3, w * 0.12, 0.3), c * CFrame.new(0, 0, 0.3), dark)
	end
	-- ласточкин хвост: два клина. У WedgePart высокая грань на +Z и плоский
	-- низ; переворот вокруг Z кладёт плоскость НАВЕРХ (к полотнищу), поворот
	-- на ±90° вокруг Y уводит высокую грань наружу — острия по краям, вырез
	-- посередине
	local tail = h - body
	for k = -1, 1, 2 do
		wedge(parent, "BannerTail", V3(0.4, tail, w / 2),
			cf * CFrame.new(k * w / 4, -0.4 - body - tail / 2, 0.1) * CFrame.Angles(0, rad(k * 90), 0)
				* CFrame.Angles(0, 0, math.pi), col)
	end
	-- кисти на шнурах по бокам
	for k = -1, 1, 2 do
		mk(parent, "Cord", V3(0.25, body * 0.5, 0.25), cf * CFrame.new(k * w * 0.62, -body * 0.25 - 0.4, 0.1), gold)
		blob(parent, "Tassel", V3(0.9, 1.8, 0.9), cf * CFrame.new(k * w * 0.62, -body * 0.52 - 0.8, 0.1), gold)
	end
	return cloth
end

-- фонарь на кронштейне: клетка из прутьев, внутри неон (сплошной короб
-- прячет свет — правило из оград)
local function lantern(parent, cf, s, col, glow)
	mk(parent, "Arm", V3(0.7, 0.7, 3.4 * s), cf * CFrame.new(0, 0, 1.7 * s), col)
	mk(parent, "Hook", V3(0.6, 2.2 * s, 0.6), cf * CFrame.new(0, -1.1 * s, 3.2 * s), col)
	local at = cf * CFrame.new(0, -2.6 * s, 3.2 * s)
	mk(parent, "LampTop", V3(2.2 * s, 0.5 * s, 2.2 * s), at * CFrame.new(0, 1.2 * s, 0), col)
	mk(parent, "LampCore", V3(1.5 * s, 2.0 * s, 1.5 * s), at, glow, { mat = NEON, alpha = 0.1 })
	for i = 0, 3 do
		local a = rad(45 + 90 * i)
		mk(parent, "LampBar", V3(0.28, 2.2 * s, 0.28),
			at * CFrame.new(math.cos(a) * 1.0 * s, 0, math.sin(a) * 1.0 * s), col)
	end
	mk(parent, "LampFoot", V3(1.2 * s, 0.4 * s, 1.2 * s), at * CFrame.new(0, -1.2 * s, 0), col)
end

local function rope(parent, a, b, sag, d, col, n)
	n = n or 7
	local prev = a
	for i = 1, n do
		local t = i / n
		local p = a:Lerp(b, t) - V3(0, math.sin(t * math.pi) * sag, 0)
		local mid = (prev + p) / 2
		local len = (p - prev).Magnitude
		-- звенья через одно тоньше на десятую: у соседних почти соосных
		-- звеньев боковые грани иначе ложатся в одну плоскость и мерцают
		local dd = (i % 2 == 0) and d * 0.88 or d
		mk(parent, "Rope", V3(dd, dd, len + d * 0.6), CFrame.lookAt(mid, p), col)
		prev = p
	end
end

----------------------------------------------------------------
-- Палитры тем (цвета карты, мультяшные)
----------------------------------------------------------------
local TH = {
	meadow = { stone = C(226, 210, 174), dark = C(178, 158, 120), accent = C(104, 206, 78),
		wood = C(168, 116, 68), glow = C(255, 238, 158), cloth = C(96, 180, 236), emblem = C(255, 236, 120) },
	tropics = { stone = C(238, 208, 150), dark = C(198, 160, 104), accent = C(214, 126, 92),
		wood = C(176, 124, 72), glow = C(255, 214, 120), cloth = C(226, 140, 72), emblem = C(246, 196, 76) },
	jungle = { stone = C(126, 140, 114), dark = C(78, 92, 72), accent = C(84, 196, 60),
		wood = C(122, 92, 58), glow = C(180, 255, 150), cloth = C(226, 176, 60), emblem = C(120, 226, 110) },
	ocean = { stone = C(164, 196, 218), dark = C(104, 138, 168), accent = C(255, 138, 128),
		wood = C(150, 116, 86), glow = C(150, 244, 255), cloth = C(96, 190, 236), emblem = C(255, 244, 180) },
	sakura = { stone = C(236, 228, 216), dark = C(150, 58, 58), accent = C(206, 76, 76),
		wood = C(196, 84, 84), glow = C(255, 214, 230), cloth = C(226, 104, 104), emblem = C(255, 255, 255) },
	mushroom = { stone = C(152, 130, 176), dark = C(104, 86, 126), accent = C(226, 96, 120),
		wood = C(146, 110, 92), glow = C(198, 255, 214), cloth = C(180, 120, 210), emblem = C(255, 236, 244) },
	crystal = { stone = C(104, 122, 160), dark = C(64, 78, 108), accent = C(150, 206, 244),
		wood = C(122, 100, 84), glow = C(186, 244, 255), cloth = C(110, 150, 214), emblem = C(220, 246, 255) },
	volcano = { stone = C(72, 60, 64), dark = C(44, 36, 40), accent = C(255, 120, 30),
		wood = C(96, 68, 56), glow = C(255, 150, 50), cloth = C(180, 44, 40), emblem = C(255, 200, 120) },
	cosmos = { stone = C(96, 100, 128), dark = C(56, 58, 82), accent = C(180, 140, 255),
		wood = C(78, 82, 104), glow = C(140, 220, 255), cloth = C(120, 96, 200), emblem = C(200, 236, 255) },
	sky = { stone = C(246, 243, 238), dark = C(206, 200, 190), accent = C(246, 196, 76),
		wood = C(214, 190, 160), glow = C(255, 240, 190), cloth = C(126, 206, 255), emblem = C(255, 248, 210) },
}

----------------------------------------------------------------
-- ПИЛОНЫ: колонна у стены, своя на каждую тему (12–26 деталей)
----------------------------------------------------------------
local PYLON = {}

-- общий цоколь и тело, дальше тема дорисовывает макушку
local function shaft(m, f, w, h, th, taper)
	mk(m, "Plinth", V3(w * 1.35, 2.6, w * 0.95), f * CFrame.new(0, 1.3, w * 0.22), th.dark)
	mk(m, "Shaft", V3(w, h, w * 0.8), f * CFrame.new(0, h / 2 + 2.4, w * 0.16), th.stone)
	if taper then
		mk(m, "ShaftTop", V3(w * 0.78, h * 0.26, w * 0.66), f * CFrame.new(0, h * 1.02 + 2.4, w * 0.16), th.stone)
	end
	mk(m, "Cornice", V3(w * 1.3, 1.8, w * 1.0), f * CFrame.new(0, h + 3.4, w * 0.2), th.dark)
end

PYLON.meadow = function(m, f, rng, th)
	-- КОНТРФОРС ЛУГА ПОДРОБНЕЕ (26 сентября 2026; владелец: «существующим
	-- объектам намного больше деталей»): ряды кладки и угловые камни
	-- в перевязку, крыша черепицей с коньком и слуховым окошком, скворечник,
	-- плющ по боку, фонарь на крюке, ящики с цветами на кронштейнах,
	-- травка и камешки у подножия.
	local h = rng:NextNumber(20, 30)
	shaft(m, f, 9, h, th)
	for r = 1, math.floor(h / 3.4) do
		mk(m, "Course", V3(9.3, 0.35, 0.4), f * CFrame.new(0, 2.4 + r * 3.4, 5.35), th.stone:Lerp(th.dark, 0.3))
		for k = -1, 1, 2 do
			local side = (r % 2 == 0) and 1 or -1
			if k == side then
				mk(m, "Quoin", V3(2.4, 1.6, 0.6), f * CFrame.new(k * 3.6, 2.4 + r * 3.4 - 1.7, 5.5), th.stone:Lerp(C(255, 255, 255), 0.12))
			end
		end
	end
	-- крыша: скат клином, ряды черепицы, конёк, свесы
	wedge(m, "Roof", V3(11, 5, 7), f * CFrame.new(0, h + 6.6, 2) * CFrame.Angles(0, rad(180), 0), th.accent)
	for t = 0, 3 do
		mk(m, "Shingle", V3(11.4, 0.4, 0.5), f * CFrame.new(0, h + 4.6 + t * 1.2, 5.3 - t * 1.6), th.accent:Lerp(C(0, 0, 0), 0.15))
	end
	mk(m, "Ridge", V3(11.8, 0.9, 1.2), f * CFrame.new(0, h + 9.2, -1.2), th.dark)
	blob(m, "RidgeKnob", V3(1.4, 1.4, 1.4), f * CFrame.new(0, h + 10.2, -1.2), C(246, 200, 84))
	mk(m, "Beam", V3(1.4, 1.4, 8), f * CFrame.new(0, h - 2, 4), th.wood)
	blob(m, "BeamEnd", V3(1.6, 1.6, 0.6), f * CFrame.new(0, h - 2, 8.1), th.wood:Lerp(C(0, 0, 0), 0.2))
	banner(m, f * CFrame.new(0, h - 3, 6.4), 6, 11, th.cloth, th.dark, th.emblem)
	-- скворечник на боку и фонарь на крюке
	local bh = f * CFrame.new(-3.6, h * 0.45, 6.2)
	mk(m, "BirdHouse", V3(2.4, 2.8, 2), bh, C(120, 190, 240))
	wedge(m, "BirdRoof", V3(3, 1.2, 1.2), bh * CFrame.new(0, 2, -0.5), C(226, 90, 80))
	wedge(m, "BirdRoof", V3(3, 1.2, 1.2), bh * CFrame.new(0, 2, 0.5) * CFrame.Angles(0, math.pi, 0), C(226, 90, 80))
	cylZ(m, "BirdHole", 0.9, 0.2, bh * CFrame.new(0, 0.3, 1.05), C(50, 40, 40))
	mk(m, "Perch", V3(0.25, 0.25, 1), bh * CFrame.new(0, -0.5, 1.4), th.wood)
	lantern(m, f * CFrame.new(3.6, h * 0.32, 5.4), 0.9, th.dark, th.glow)
	-- плющ по правому ребру
	for i = 0, 6 do
		blob(m, "Ivy", V3(1.8, 1.4, 1.2), f * CFrame.new(4.6 + math.sin(i) * 0.4, h - 1 - i * 2.2, 4.8), th.accent:Lerp(C(0, 0, 0), (i % 2) * 0.12))
		if i % 2 == 0 then
			blob(m, "IvyBloom", V3(0.8, 0.8, 0.8), f * CFrame.new(5.2, h - 1.6 - i * 2.2, 5.6), C(255, 240, 250))
		end
	end
	for k = -1, 1, 2 do
		mk(m, "Box", V3(4.4, 2.6, 3), f * CFrame.new(k * 6.4, 1.6, 3.4), th.wood)
		mk(m, "BoxTrim", V3(4.6, 0.5, 3.2), f * CFrame.new(k * 6.4, 2.95, 3.4), th.wood:Lerp(C(0, 0, 0), 0.2))
		mk(m, "BoxSoil", V3(3.9, 0.3, 2.5), f * CFrame.new(k * 6.4, 3.05, 3.4), C(110, 80, 56))
		for i = 1, 3 do
			local bc = f * CFrame.new(k * 6.4 + (i - 2) * 1.4, 3.6, 3.4)
			cylY(m, "BloomStem", 0.3, 1.2, bc * CFrame.new(0, -0.3, 0), C(104, 196, 80))
			blob(m, "Bloom", V3(1.6, 1.4, 1.6), bc * CFrame.new(0, 0.5, 0), ({ C(255, 118, 168), C(255, 220, 84), C(255, 255, 255) })[i])
			blob(m, "BloomCore", V3(0.6, 0.5, 0.6), bc * CFrame.new(0, 1.15, 0), C(255, 200, 60))
			blob(m, "BoxLeaf", V3(1.4, 0.4, 0.8), bc * CFrame.new(0.5, 0.1, 1.2) * CFrame.Angles(0, 0, rad(-18)), C(104, 196, 80))
		end
	end
	blob(m, "Moss", V3(7, 2.4, 4), f * CFrame.new(0, h + 4.6, 1.6), th.accent)
	for i = 1, 4 do
		blob(m, "Tuft", V3(1.6, 1.2, 1.4), f * CFrame.new(rng:NextNumber(-5, 5), 0.4, rng:NextNumber(6, 8)), C(104, 206, 78))
	end
	for i = 1, 3 do
		blob(m, "Pebble", V3(1.4, 0.8, 1.2), f * CFrame.new(rng:NextNumber(-5, 5), 0.3, rng:NextNumber(5.5, 8)), th.stone:Lerp(th.dark, 0.5))
	end
end

PYLON.tropics = function(m, f, rng, th)
	local h = rng:NextNumber(22, 34)
	mk(m, "Base", V3(11, 3, 9), f * CFrame.new(0, 1.5, 1.6), th.dark)
	mk(m, "Obelisk", V3(6.5, h, 6.5), f * CFrame.new(0, h / 2 + 3, 1.2), th.stone)
	mk(m, "ObeliskTop", V3(5, h * 0.2, 5), f * CFrame.new(0, h + 3.2, 1.2), th.stone)
	pyramid(m, "Cap", 5.4, 5, f * CFrame.new(0, h + 3.4 + h * 0.1, 1.2), th.emblem)
	for i = 1, 4 do
		mk(m, "Glyph", V3(3.4, 0.9, 0.5), f * CFrame.new(0, 8 + i * 5.2, 4.6), th.accent)
	end
	for k = -1, 1, 2 do
		mk(m, "Jar", V3(3.4, 4.4, 3.4), f * CFrame.new(k * 7.6, 2.2, 3.6), th.accent)
		mk(m, "JarNeck", V3(1.8, 1.4, 1.8), f * CFrame.new(k * 7.6, 5.1, 3.6), th.dark)
	end
	mk(m, "SandDrift", V3(16, 1.6, 7), f * CFrame.new(0, 0.8, 4.4), th.stone)
end

PYLON.jungle = function(m, f, rng, th)
	local h = rng:NextNumber(18, 28)
	shaft(m, f, 10, h, th)
	-- ЛИЦО ИДОЛА РЕЗЬБОЙ (26 сентября 2026; владелец: «лица на столбах
	-- в джунглях»): прежнее лицо — плита с двумя брусками глаз и брусом
	-- рта — читалось розеткой. Теперь слоями вперёд от ствола: маска,
	-- надбровье, глубокие глазницы со светящимися зрачками, нос клином,
	-- ноздри, щёки, рот с зубами, серьги-диски, головной убор с перьями.
	local y = h * 0.62
	local stone, deep = th.stone:Lerp(C(255, 255, 255), 0.08), th.dark:Lerp(C(0, 0, 0), 0.35)
	mk(m, "Mask", V3(9, 10.4, 1.6), f * CFrame.new(0, y, 5.0), th.dark)
	mk(m, "MaskFace", V3(8, 9.4, 1.2), f * CFrame.new(0, y, 5.9), stone)
	mk(m, "Brow", V3(8.4, 1.4, 1.8), f * CFrame.new(0, y + 2.2, 6.5), th.dark)
	for k = -1, 1, 2 do
		mk(m, "Socket", V3(2.6, 2.2, 0.6), f * CFrame.new(k * 2.0, y + 0.8, 6.55), deep)
		blob(m, "Pupil", V3(1.1, 1.1, 0.6), f * CFrame.new(k * 2.0, y + 0.8, 6.85), th.glow, { mat = NEON })
		mk(m, "Cheek", V3(2.2, 1.8, 1.0), f * CFrame.new(k * 2.8, y - 1.6, 6.6), th.stone)
		cylZ(m, "EarDisc", 2.6, 0.8, f * CFrame.new(k * 5.0, y + 0.2, 5.9), th.accent)
		cylZ(m, "EarPlug", 1.2, 0.6, f * CFrame.new(k * 5.0, y + 0.2, 6.4), C(246, 200, 84))
	end
	wedge(m, "Nose", V3(1.8, 3.2, 1.4), f * CFrame.new(0, y - 0.4, 7.1) * CFrame.Angles(0, math.pi, 0), th.stone)
	for k = -1, 1, 2 do
		blob(m, "Nostril", V3(0.8, 0.6, 0.5), f * CFrame.new(k * 0.7, y - 1.9, 7.2), deep)
	end
	mk(m, "Mouth", V3(5.4, 1.8, 0.6), f * CFrame.new(0, y - 3.4, 6.55), deep)
	mk(m, "Lip", V3(6, 0.7, 1.1), f * CFrame.new(0, y - 2.4, 6.7), th.dark)
	mk(m, "Lip", V3(6, 0.7, 1.1), f * CFrame.new(0, y - 4.4, 6.7), th.dark)
	for i = -2, 2 do
		mk(m, "Tooth", V3(0.7, 0.9, 0.5), f * CFrame.new(i * 1.05, y - 2.95, 6.85), C(250, 244, 226))
	end
	-- головной убор: обруч, диск с самоцветом, веер перьев
	mk(m, "Crest", V3(11, 2.4, 3.4), f * CFrame.new(0, h + 5, 3.4), th.accent)
	mk(m, "Band", V3(10, 1.4, 1.4), f * CFrame.new(0, y + 4.4, 6.1), C(246, 200, 84))
	cylZ(m, "Jewel", 1.8, 0.8, f * CFrame.new(0, y + 4.4, 6.9), th.glow, { mat = NEON })
	local feathers = { C(84, 196, 60), C(236, 90, 70), C(246, 200, 84), C(84, 196, 60), C(236, 90, 70) }
	for i = 1, 5 do
		local a = rad(-40 + (i - 1) * 20)
		local base = f * CFrame.new(0, h + 5.4, 3.4) * CFrame.Angles(0, 0, a)
		blob(m, "Feather", V3(1.8, 7, 0.6), base * CFrame.new(0, 3.6, 0), feathers[i])
		mk(m, "Quill", V3(0.3, 6, 0.7), base * CFrame.new(0, 3.2, 0), C(250, 244, 226))
	end
	for k = -1, 1, 2 do
		blob(m, "Moss", V3(6, 2.6, 4), f * CFrame.new(k * 3.4, h + 4.4, 2), th.accent)
	end
	-- лианы по бокам лица, не поперёк
	for k = -1, 1, 2 do
		local a = f * CFrame.new(k * 4.6, h + 3, 4.2)
		rope(m, a.Position, (a * CFrame.new(k * rng:NextNumber(0.5, 2), -h * 0.8, 1)).Position, 2, 0.7, th.accent, 5)
	end
end

-- звено от a до b (в раме f): цилиндр вдоль отрезка и шар в стыке —
-- ветка коралла или корень без разрывов на изломе
local function limb(m, name, f, a, b, d, col)
	local wa, wb = (f * CFrame.new(a)).Position, (f * CFrame.new(b)).Position
	local len = (wb - wa).Magnitude
	local p = mk(m, name, V3(len + d * 0.3, d, d), CFrame.lookAt((wa + wb) / 2, wb) * CFrame.Angles(0, rad(90), 0), col)
	p.Shape = Enum.PartType.Cylinder
	blob(m, name .. "Joint", V3(d * 1.02, d * 1.02, d * 1.02), CFrame.new(wb), col)
	return p
end

PYLON.ocean = function(m, f, rng, th)
	-- КОРАЛЛОВАЯ КОЛОННА ЗАНОВО (26 сентября 2026; владелец по кадру: «кусок
	-- на башне сломан, непонятно, что сверху»): ветви из цилиндров с набором
	-- поворотов шли врозь и торчали розовыми обрубками. Теперь ветвь —
	-- цепочка звеньев с шарами в стыках, растёт из колонны вверх и в стороны,
	-- на концах светлые кончики; на макушке — актиния с щупальцами,
	-- по колонне усоногие, ракушки и морская звезда, у подножия водоросли.
	local h = rng:NextNumber(16, 26)
	mk(m, "Base", V3(12, 3, 10), f * CFrame.new(0, 1.5, 2), th.dark)
	blob(m, "BaseRock", V3(14, 3.4, 11), f * CFrame.new(0, 1.2, 2.4), th.dark:Lerp(C(0, 0, 0), 0.1))
	cylY(m, "Column", 7.5, h, f * CFrame.new(0, h / 2 + 3, 1.8), th.stone)
	for i = 1, 3 do
		cylY(m, "Ring", 8.4, 1.2, f * CFrame.new(0, 3 + i * (h / 3.4), 1.8), th.dark)
	end
	local tip = C(255, 226, 214)
	for b = 1, 3 do
		local side = (b == 2) and -1 or 1
		local y = 5 + b * h * 0.24
		local p0 = V3(side * 3.4, y, 3.2)
		local p1 = p0 + V3(side * rng:NextNumber(2, 3), rng:NextNumber(2.4, 3.4), 1.2)
		local p2 = p1 + V3(side * rng:NextNumber(0.5, 1.5), rng:NextNumber(2.6, 3.6), 0.4)
		limb(m, "Coral", f, p0, p1, 1.5, th.accent)
		limb(m, "Coral", f, p1, p2, 1.2, th.accent)
		blob(m, "CoralTip", V3(1.4, 1.4, 1.4), f * CFrame.new(p2 + V3(0, 0.5, 0)), tip)
		local p3 = p1 + V3(side * 2.4, 1.2, 0.6)
		limb(m, "Coral", f, p1, p3, 1.0, th.accent)
		blob(m, "CoralTip", V3(1.2, 1.2, 1.2), f * CFrame.new(p3 + V3(side * 0.4, 0.3, 0)), tip)
		for q = 1, 3 do
			blob(m, "Polyp", V3(0.5, 0.5, 0.5), f * CFrame.new((p0 + p1) / 2 + V3(0, (q - 2) * 0.6, 0.8)), tip)
		end
	end
	-- актиния на макушке: подушка, диск, кольцо щупалец с шариками
	local top = V3(0, h + 3.4, 1.8)
	blob(m, "Cap", V3(9, 3.4, 8), f * CFrame.new(top), th.dark)
	blob(m, "Disc", V3(7.4, 1.6, 6.6), f * CFrame.new(top + V3(0, 1.4, 0)), C(255, 170, 200))
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local base = top + V3(math.cos(a) * 3.2, 1.8, math.sin(a) * 2.8)
		local tipP = base + V3(math.cos(a) * 1.4, 2.6 + (i % 2) * 0.8, math.sin(a) * 1.2)
		limb(m, "Tentacle", f, base, tipP, 0.7, C(255, 140, 190))
		blob(m, "TentacleTip", V3(0.8, 0.8, 0.8), f * CFrame.new(tipP), C(255, 236, 244))
	end
	blob(m, "Mouth", V3(2, 0.8, 1.8), f * CFrame.new(top + V3(0, 2.3, 0)), C(255, 110, 150))
	lantern(m, f * CFrame.new(0, h - 2, 4.4), 1.1, th.dark, th.glow)
	-- усоногие и звезда по колонне
	for i = 1, 5 do
		local a = rad(rng:NextNumber(-70, 70))
		local y = rng:NextNumber(4, h * 0.8)
		local c = f * CFrame.new(math.sin(a) * 3.8, y, 1.8 + math.cos(a) * 3.8) * CFrame.Angles(0, a, 0)
		-- усоногие — пучок трубочек без тёмной точки (с точкой читались глазами)
		for q = 0, 2 do
			local qa = q * 2.1
			cylZ(m, "Barnacle", 0.8 - q * 0.1, 1.2 + q * 0.3, c * CFrame.new(math.cos(qa) * 0.6, math.sin(qa) * 0.6, 0.3), C(236, 230, 214))
		end
	end
	local st = f * CFrame.new(-1.6, h * 0.45, 5.7)
	for i = 0, 4 do
		local a = rad(90 + i * 72)
		mk(m, "StarArm", V3(0.9, 2.6, 0.6), st * CFrame.Angles(0, 0, a - rad(90)) * CFrame.new(0, 1.3, 0), C(255, 150, 70))
	end
	blob(m, "StarCore", V3(1.6, 1.6, 0.8), st, C(255, 170, 90))
	for k = -1, 1, 2 do
		blob(m, "Shell", V3(3.4, 2.4, 3), f * CFrame.new(k * 7, 1.6, 5), C(255, 236, 214))
		for r = -1, 1 do
			mk(m, "ShellRib", V3(0.3, 2.2, 0.3), f * CFrame.new(k * 7 + r * 0.8, 1.9, 6.4) * CFrame.Angles(0, 0, rad(r * 22)), C(236, 200, 180))
		end
		-- водоросли у подножия
		for q = 0, 2 do
			local x = k * (4.4 + q * 0.9)
			local a0 = V3(x, 2.6, 5.2)
			local a1 = a0 + V3(k * 0.4, 3.4, 0.2)
			local a2 = a1 + V3(-k * 0.6, 3.0, 0.2)
			limb(m, "Weed", f, a0, a1, 0.6, C(70, 180, 110))
			limb(m, "Weed", f, a1, a2, 0.5, C(96, 206, 130))
		end
	end
end

PYLON.sakura = function(m, f, rng, th)
	-- СТОЛБ-ТОРИИ ПОДРОБНЕЕ (26 сентября 2026; владелец: «столбы в сакуре
	-- доработать, больше деталей»): каменный постамент в две ступени, столб
	-- на чёрном башмаке с золотым кольцом, чёрная касаги с загнутыми
	-- концами, симэнава с бумажными молниями, фонарь-ториири с каркасом,
	-- таблички эма на шнурах, ветка сакуры с цветами и опавшие лепестки.
	local h = rng:NextNumber(18, 26)
	local black, gold, red = C(34, 32, 38), C(246, 200, 84), th.accent
	mk(m, "Base", V3(9, 1.6, 8), f * CFrame.new(0, 0.8, 2), th.stone)
	mk(m, "Base2", V3(7, 1.2, 6), f * CFrame.new(0, 2.2, 2), th.stone:Lerp(C(0, 0, 0), 0.08))
	cylY(m, "Nemaki", 5.8, 2.2, f * CFrame.new(0, 3.9, 1.8), black)
	cylY(m, "Post", 5, h, f * CFrame.new(0, h / 2 + 2.8, 1.8), red)
	cylY(m, "PostRing", 5.4, 0.6, f * CFrame.new(0, 5.3, 1.8), gold)
	mk(m, "Beam", V3(16, 1.8, 2.6), f * CFrame.new(0, h + 2.2, 2.6), red)
	mk(m, "Kasagi", V3(19, 1.8, 3.4), f * CFrame.new(0, h + 4.1, 2.6), black)
	for k = -1, 1, 2 do
		mk(m, "KasagiTip", V3(3.4, 1.4, 3.2), f * CFrame.new(k * 10.4, h + 4.8, 2.6) * CFrame.Angles(0, 0, rad(k * 16)), black)
		blob(m, "KasagiKnob", V3(0.9, 0.9, 0.9), f * CFrame.new(k * 12, h + 5.6, 2.6), gold)
		mk(m, "BeamCap", V3(1.2, 2.2, 3), f * CFrame.new(k * 8.3, h + 2.2, 2.6), black)
	end
	mk(m, "Tie", V3(6.4, 1.2, 3), f * CFrame.new(0, h - 1.4, 2.6), th.stone)
	-- симэнава и сидэ под балкой
	for i = 0, 4 do
		local x = -5 + i * 2.5
		local sag = math.sin(i / 4 * math.pi) * 0.9
		blob(m, "Shimenawa", V3(3, 1.1, 1.1), f * CFrame.new(x, h + 0.8 - sag, 4.2), C(226, 206, 150))
		if i % 2 == 1 then
			mk(m, "Shide", V3(0.7, 2, 0.15), f * CFrame.new(x, h - 0.9 - sag, 4.5) * CFrame.Angles(0, 0, rad(12)), C(252, 250, 244))
			mk(m, "Shide", V3(0.7, 1.3, 0.15), f * CFrame.new(x + 0.3, h - 2.4 - sag, 4.55) * CFrame.Angles(0, 0, rad(-12)), C(252, 250, 244))
		end
	end
	lantern(m, f * CFrame.new(0, h - 3.4, 3.4), 1.2, th.dark, C(255, 200, 140))
	-- таблички эма на шнурах
	for k = -1, 1, 2 do
		mk(m, "Ribbon", V3(0.3, 4, 0.3), f * CFrame.new(k * 6.4, h - 0.4, 3.6), C(255, 255, 255))
		mk(m, "Ema", V3(2.2, 1.8, 0.3), f * CFrame.new(k * 6.4, h - 3.2, 3.6), th.wood:Lerp(C(255, 255, 255), 0.35))
		mk(m, "EmaRoof", V3(2.4, 0.4, 0.4), f * CFrame.new(k * 6.4, h - 2.2, 3.65), red)
		mk(m, "EmaMark", V3(1.0, 0.8, 0.1), f * CFrame.new(k * 6.4, h - 3.3, 3.8), red)
	end
	-- ветка сакуры над балкой: сучья и соцветия
	local bx = rng:NextNumber(-3, 3)
	limb(m, "Twig", f, V3(bx, h + 5, 1.6), V3(bx + 4, h + 8, 1.4), 0.7, C(96, 62, 50))
	limb(m, "Twig", f, V3(bx, h + 5, 1.6), V3(bx - 3.6, h + 7.4, 1.2), 0.6, C(96, 62, 50))
	for _ = 1, 7 do
		blob(m, "Blossom", V3(2.6, 1.9, 2.4), f * CFrame.new(bx + rng:NextNumber(-5, 5), h + 6.6 + rng:NextNumber(0, 2.4), rng:NextNumber(0.4, 2.6)),
			({ C(255, 186, 216), C(255, 206, 228), C(250, 160, 196) })[rng:NextInteger(1, 3)])
	end
	for _ = 1, 5 do
		blob(m, "Petal", V3(0.9, 0.2, 0.7), f * CFrame.new(rng:NextNumber(-5, 5), 0.1, rng:NextNumber(4, 7)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), C(255, 196, 222))
	end
end

PYLON.mushroom = function(m, f, rng, th)
	local h = rng:NextNumber(16, 26)
	local d = rng:NextNumber(14, 20)
	cylY(m, "Stem", 6.5, h, f * CFrame.new(0, h / 2 + 0.5, 2.4), C(238, 228, 214))
	cylY(m, "Volva", 8.5, 3, f * CFrame.new(0, 1.6, 2.4), C(226, 216, 200))
	blob(m, "Cap", V3(d, d * 0.62, d * 0.9), f * CFrame.new(0, h + 1.6, 2.2), th.accent)
	cylY(m, "Skirt", 9, 1.6, f * CFrame.new(0, h - 3.4, 2.4), C(246, 238, 228))
	for i = 1, 6 do
		local a = rad(i * 60 + rng:NextNumber(0, 30))
		blob(m, "Dot", V3(3, 1.2, 3), f * CFrame.new(math.cos(a) * d * 0.28, h + 3.4, 2.2 + math.sin(a) * d * 0.22),
			C(255, 246, 240))
	end
	cylY(m, "Gills", d * 0.8, 1.2, f * CFrame.new(0, h - 0.4, 2.2), th.glow, { mat = NEON, alpha = 0.25 })
	for k = -1, 1, 2 do
		blob(m, "Baby", V3(5, 3.4, 4.6), f * CFrame.new(k * 8, 2.6, 5), th.accent)
		cylY(m, "BabyStem", 2, 3, f * CFrame.new(k * 8, 1.4, 5), C(238, 228, 214))
	end
end

PYLON.crystal = function(m, f, rng, th)
	local h = rng:NextNumber(16, 26)
	mk(m, "Base", V3(13, 3, 10), f * CFrame.new(0, 1.5, 2), th.dark)
	mk(m, "Beam", V3(3, h, 3), f * CFrame.new(-5, h / 2 + 3, 3.4), th.wood)
	mk(m, "Beam2", V3(3, h, 3), f * CFrame.new(5, h / 2 + 3, 3.4), th.wood)
	mk(m, "Lintel", V3(14, 3, 3.4), f * CFrame.new(0, h + 4, 3.4), th.wood)
	for _ = 1, 5 do
		local a = rad(rng:NextNumber(-40, 40))
		local len = rng:NextNumber(7, 15)
		local p = f * CFrame.new(rng:NextNumber(-4, 4), rng:NextNumber(5, h), 2.4) * CFrame.Angles(0, 0, a)
		mk(m, "Crystal", V3(3.4, len, 3.4), p * CFrame.new(0, len / 2, 1.6), th.accent, { alpha = 0.1 })
		mk(m, "CrystalCore", V3(1.6, len * 0.8, 1.6), p * CFrame.new(0, len / 2, 1.8), th.glow, { mat = NEON, alpha = 0.25 })
	end
	mk(m, "Vein", V3(1.2, h * 0.8, 0.6), f * CFrame.new(0, h * 0.5, 4.2), th.glow, { mat = NEON })
end

PYLON.volcano = function(m, f, rng, th)
	local h = rng:NextNumber(20, 32)
	for k = -1, 1 do
		local hh = h + k * rng:NextNumber(2, 7)
		mk(m, "Column", V3(5.4, hh, 5), f * CFrame.new(k * 5.4, hh / 2, 1.8) * CFrame.Angles(0, rad(k * 6), 0), th.stone)
		mk(m, "ColumnTop", V3(5.6, 1.2, 5.2), f * CFrame.new(k * 5.4, hh, 1.8), th.dark)
	end
	mk(m, "Seam", V3(1.4, h * 0.7, 0.8), f * CFrame.new(0, h * 0.4, 4.4), th.accent, { mat = NEON })
	-- жаровня
	mk(m, "BrazierPost", V3(1.6, 8, 1.6), f * CFrame.new(0, 4, 6.4), th.dark)
	cylY(m, "Bowl", 5.4, 2.4, f * CFrame.new(0, 9, 6.4), th.dark)
	cylY(m, "Fire", 4.4, 2.6, f * CFrame.new(0, 10.4, 6.4), th.accent, { mat = NEON, alpha = 0.1 })
	for i = 1, 3 do
		wedge(m, "Flame", V3(2.6, 4, 2.2), f * CFrame.new((i - 2) * 1.5, 12.4, 6.4) * CFrame.Angles(0, rad(i * 40), 0),
			C(255, 186, 60), { mat = NEON, alpha = 0.15 })
	end
	banner(m, f * CFrame.new(0, h - 4, 5.2), 5.4, 10, th.cloth, th.dark, th.emblem)
	-- поперечные трещины-кольца на столбах, угли у подножия, шлак
	for k = -1, 1 do
		for i = 1, 2 do
			mk(m, "Crack", V3(5.8, 0.35, 5.4), f * CFrame.new(k * 5.4, h * (0.25 + i * 0.22) + k, 1.8) * CFrame.Angles(0, rad(k * 6), rad(rng:NextNumber(-6, 6))), th.accent, { mat = NEON })
		end
	end
	for i = 1, 4 do
		blob(m, "Slag", V3(2.4, 1.4, 2), f * CFrame.new(rng:NextNumber(-7, 7), 0.6, rng:NextNumber(6, 9)), i % 2 == 0 and th.dark or C(96, 60, 50))
	end
	for i = 1, 3 do
		blob(m, "Ember", V3(0.9, 0.7, 0.9), f * CFrame.new(rng:NextNumber(-5, 5), 0.5, rng:NextNumber(7, 10)), C(255, 140, 40), { mat = NEON })
	end
	-- жаровня на ножках-когтях
	for e = 0, 2 do
		local a = rad(e * 120)
		mk(m, "BrazierLeg", V3(0.6, 3, 0.6), f * CFrame.new(math.cos(a) * 1.8, 7.4, 6.4 + math.sin(a) * 1.8) * CFrame.Angles(math.sin(a) * 0.4, 0, -math.cos(a) * 0.4), th.dark)
	end
end

PYLON.cosmos = function(m, f, rng, th)
	local h = rng:NextNumber(20, 32)
	mk(m, "Base", V3(12, 3, 10), f * CFrame.new(0, 1.5, 2), th.dark)
	mk(m, "Monolith", V3(7, h, 4.4), f * CFrame.new(0, h / 2 + 3, 1.8) * CFrame.Angles(rad(-3), 0, 0), th.stone)
	for i = 1, 3 do
		mk(m, "Vein", V3(0.9, h * 0.66, 0.5), f * CFrame.new((i - 2) * 2.2, h * 0.5 + 3, 4.1), th.accent, { mat = NEON })
	end
	mk(m, "Cap", V3(8, 1.6, 5.4), f * CFrame.new(0, h + 3.6, 1.8), th.dark)
	-- антенна с тарелкой
	mk(m, "Mast", V3(1, 9, 1), f * CFrame.new(3.4, h + 8, 1.8), th.dark)
	cylY(m, "Dish", 7, 1, f * CFrame.new(3.4, h + 12.4, 3) * CFrame.Angles(rad(38), 0, 0), th.stone)
	blob(m, "Feed", V3(1.4, 1.4, 1.4), f * CFrame.new(3.4, h + 13.6, 4.4), th.glow, { mat = NEON })
	blob(m, "Orb", V3(4.4, 4.4, 4.4), f * CFrame.new(-3.4, h + 8, 3.4), th.accent, { mat = NEON, alpha = 0.2 })
end

PYLON.sky = function(m, f, rng, th)
	local h = rng:NextNumber(20, 30)
	mk(m, "Base", V3(12, 3.4, 10), f * CFrame.new(0, 1.7, 2), th.dark)
	cylY(m, "Column", 7, h, f * CFrame.new(0, h / 2 + 3.4, 1.8), th.stone)
	cylY(m, "Flute", 7.6, 1.2, f * CFrame.new(0, h * 0.5, 1.8), th.dark)
	mk(m, "Capital", V3(10, 2.6, 8.4), f * CFrame.new(0, h + 4.6, 1.8), th.stone)
	mk(m, "Gold", V3(10.6, 1.2, 9), f * CFrame.new(0, h + 6.2, 1.8), th.accent)
	blob(m, "Cloud", V3(13, 5, 9), f * CFrame.new(0, h + 8.6, 2.6), C(255, 255, 255))
	blob(m, "Cloud", V3(9, 4, 7), f * CFrame.new(4.4, h + 9.6, 3.4), C(250, 250, 255))
	lantern(m, f * CFrame.new(0, h - 4, 4.4), 1.1, th.accent, th.glow)
	for k = -1, 1, 2 do
		mk(m, "Wing", V3(0.6, 5.4, 3.4), f * CFrame.new(k * 5.4, h + 3, 3.4) * CFrame.Angles(0, 0, rad(k * 18)), th.accent)
	end
end

----------------------------------------------------------------
-- ПОСТРОЙКИ У СТЕНЫ: по одной-две на локацию, 40–90 деталей
----------------------------------------------------------------
local LAND = {}
local finale -- ниже, после ангелов

-- МЕЛЬНИЦА: имя модели Windmill — клиент (Life) сам крутит лопасти
LAND.meadow = function(m, f, rng, th)
	local h = 34
	local wood, dark, stone = th.wood, th.dark, th.stone
	-- каменный цоколь с кладкой по кругу
	mk(m, "Base", V3(26, 3, 22), f * CFrame.new(0, 1.5, 8), dark)
	for i = 0, 11 do
		local a = rad(i * 30)
		mk(m, "Plinth", V3(5.4, 3.4, 4), f * CFrame.new(math.cos(a) * 9.4, 4.4, 8 + math.sin(a) * 9.4)
			* CFrame.Angles(0, -a, 0), (i % 2 == 0) and stone or dark)
	end
	cylY(m, "Tower", 18, h, f * CFrame.new(0, h / 2 + 3, 8), stone)
	cylY(m, "Belt", 19, 2.2, f * CFrame.new(0, 14, 8), dark)
	cylY(m, "Belt", 19, 2.2, f * CFrame.new(0, 26, 8), dark)
	-- ГАЛЕРЕЯ с перилами: без неё башня — просто бочка
	cylY(m, "Gallery", 25, 1.6, f * CFrame.new(0, 20.6, 8), wood)
	cylY(m, "GalleryLip", 26, 0.8, f * CFrame.new(0, 21.2, 8), dark)
	for i = 0, 15 do
		local a = rad(i * 22.5)
		if math.abs(math.sin(a) - 1) > 0.25 then
			mk(m, "Baluster", V3(0.9, 3.4, 0.9), f * CFrame.new(math.cos(a) * 11.6, 23, 8 + math.sin(a) * 11.6), wood)
		end
		mk(m, "Corbel", V3(1.4, 2.4, 2.6), f * CFrame.new(math.cos(a) * 10.4, 19.2, 8 + math.sin(a) * 10.4)
			* CFrame.Angles(0, -a, 0), wood)
	end
	for i = 0, 15 do
		local a, b = rad(i * 22.5), rad((i + 1) * 22.5)
		local p1 = f * CFrame.new(math.cos(a) * 11.6, 24.6, 8 + math.sin(a) * 11.6)
		local p2 = f * CFrame.new(math.cos(b) * 11.6, 24.6, 8 + math.sin(b) * 11.6)
		local mid = p1.Position:Lerp(p2.Position, 0.5)
		local len = (p2.Position - p1.Position).Magnitude + 0.4
		local rl = Instance.new("Part") rl.Shape = Enum.PartType.Cylinder
		rl.Size = V3(len, 0.7, 0.7)
		rl.CFrame = CFrame.lookAt(mid, p2.Position) * CFrame.Angles(0, rad(90), 0)
		rl.Anchored = true rl.CanCollide = false rl.CanQuery = false rl.CanTouch = false
		rl.Material = Enum.Material.SmoothPlastic rl.Color = wood rl.Name = "Rail" rl.Parent = m
	end
	-- окна со ставнями, дверь с наличником, лестница на галерею
	for k = -1, 1, 2 do
		mk(m, "Window", V3(4, 5, 1.6), f * CFrame.new(k * 5, 27.5, 16.6), wood)
		mk(m, "Glass", V3(3, 3.8, 0.8), f * CFrame.new(k * 5, 27.5, 17.2), th.glow, { mat = NEON, alpha = 0.3 })
		mk(m, "Shutter", V3(2, 5.4, 0.6), f * CFrame.new(k * 8.2, 27.5, 16.4) * CFrame.Angles(0, rad(k * 24), 0), th.accent)
		mk(m, "Sill", V3(5.4, 0.8, 2.2), f * CFrame.new(k * 5, 24.8, 16.8), stone)
	end
	mk(m, "Window", V3(3.4, 4, 1.6), f * CFrame.new(0, 12, 17), wood)
	mk(m, "Glass", V3(2.4, 3, 0.8), f * CFrame.new(0, 12, 17.6), th.glow, { mat = NEON, alpha = 0.3 })
	mk(m, "DoorFrame", V3(8, 11, 1.2), f * CFrame.new(0, 8, 16.4), stone)
	mk(m, "Door", V3(6, 9, 1.6), f * CFrame.new(0, 7.5, 16.9), wood)
	for i = 1, 2 do
		mk(m, "Hinge", V3(2.6, 0.8, 0.6), f * CFrame.new(-1.6, 4.5 + i * 3, 17.6), dark)
	end
	blob(m, "Knob", V3(1, 1, 1), f * CFrame.new(2.2, 7.5, 17.7), th.emblem)
	for i = 1, 7 do
		mk(m, "Step", V3(7, 0.9, 2.6), f * CFrame.new(13 + i * 0.4, 3.6 + i * 2.5, 14.6 - i * 1.6), wood)
	end
	-- ПЕРИЛА ЛЕСТНИЦЫ (26 сентября 2026; владелец: «ступенечкам возле мельницы
	-- добавить перила»): балясина на внешнем краю каждой ступени, поручень
	-- по уклону звеньями и столбы с шарами внизу и наверху
	local tops = {}
	for i = 1, 7 do
		local x = 13 + i * 0.4 + 3.1
		local y = 3.6 + i * 2.5 + 0.45
		local z = 14.6 - i * 1.6
		mk(m, "StairBaluster", V3(0.6, 3.2, 0.6), f * CFrame.new(x, y + 1.6, z), wood)
		table.insert(tops, V3(x, y + 3.4, z))
	end
	for i = 1, #tops - 1 do
		limb(m, "StairRail", f, tops[i], tops[i + 1], 0.7, dark)
	end
	for _, i in ipairs({ 1, 7 }) do
		local t = tops[i]
		mk(m, "StairNewel", V3(1.2, 4.6, 1.2), f * CFrame.new(t.X, t.Y - 1.6, t.Z), dark)
		blob(m, "StairNewelKnob", V3(1.4, 1.4, 1.4), f * CFrame.new(t.X, t.Y + 1.1, t.Z), th.emblem)
	end
	-- крыша черепицей и флюгер
	blob(m, "Roof", V3(23, 13, 21), f * CFrame.new(0, h + 6, 8), th.accent)
	blob(m, "RoofTop", V3(9, 5, 8), f * CFrame.new(0, h + 11, 8), th.accent)
	for i = 0, 11 do
		local a = rad(i * 30 + 15)
		mk(m, "Shingle", V3(4.4, 1.2, 4.4), f * CFrame.new(math.cos(a) * 9.2, h + 4.4, 8 + math.sin(a) * 9.2)
			* CFrame.Angles(0, -a, rad(18)), th.accent:Lerp(C(0, 0, 0), 0.18))
	end
	cylY(m, "Mast", 1, 5, f * CFrame.new(0, h + 15, 8), dark)
	mk(m, "Vane", V3(5, 3, 0.5), f * CFrame.new(1.8, h + 17.4, 8), th.emblem)
	blob(m, "VaneBall", V3(1.8, 1.8, 1.8), f * CFrame.new(0, h + 18.2, 8), th.emblem)
	-- лопасти: своя модель, чтобы клиент крутил только их
	local w = Instance.new("Model")
	w.Name = "Windmill"
	w.Parent = m
	local hub = f * CFrame.new(0, h + 3, 19)
	cylZ(w, "Hub", 4.4, 3.4, hub, wood)
	cylZ(w, "HubCap", 2.6, 4.4, hub * CFrame.new(0, 0, 0.6), th.emblem)
	for i = 0, 3 do
		local a = rad(90 * i)
		local arm = hub * CFrame.Angles(0, 0, a)
		-- РЕШЁТЧАТОЕ крыло: две жерди, планки между ними, полотно поверх
		mk(w, "Spar", V3(1.6, 26, 1.4), arm * CFrame.new(-1.6, 13, 1.2), wood)
		mk(w, "Spar", V3(1.6, 26, 1.4), arm * CFrame.new(3.2, 13, 1.2), wood)
		for k = 1, 7 do
			mk(w, "Slat", V3(6, 0.8, 0.9), arm * CFrame.new(0.8, 2 + k * 3.2, 1.2), wood)
		end
		-- полотно ДВУМЯ панелями с прогалом: сплошная простыня читалась
		-- белым прямоугольником, в прогале видно планки
		mk(w, "Sail", V3(6, 8.4, 0.8), arm * CFrame.new(2.6, 7.4, 1.9), C(252, 248, 236))
		mk(w, "Sail", V3(6, 8.4, 0.8), arm * CFrame.new(2.6, 19, 1.9), C(252, 248, 236))
		mk(w, "SailBand", V3(6.2, 1.2, 0.9), arm * CFrame.new(2.6, 3.4, 1.95), th.accent)
		mk(w, "SailBand", V3(6.2, 1.2, 0.9), arm * CFrame.new(2.6, 23.4, 1.95), th.accent)
		mk(w, "SailEdge", V3(0.9, 20, 1), arm * CFrame.new(5.4, 13, 1.6), th.accent)
		blob(w, "Tip", V3(2.2, 2.2, 2), arm * CFrame.new(0.8, 26.4, 1.2), th.emblem)
	end
	w.PrimaryPart = w:FindFirstChild("Hub")
	w:SetAttribute("HasHub", true) -- Life крутит только когда ось приехала (стриминг)
	-- двор: телега с сеном, мешки, жернов, бочки, забор
	mk(m, "Cart", V3(9, 3.4, 6), f * CFrame.new(-16, 3.2, 14), wood)
	mk(m, "CartSide", V3(9, 2.4, 0.8), f * CFrame.new(-16, 5.4, 11.2), wood)
	mk(m, "CartSide", V3(9, 2.4, 0.8), f * CFrame.new(-16, 5.4, 16.8), wood)
	blob(m, "Hay", V3(7.4, 3.4, 4.6), f * CFrame.new(-16, 6, 14), C(238, 206, 120))
	mk(m, "Shaft", V3(1, 1, 8), f * CFrame.new(-16, 3.6, 19.6), wood)
	for k = -1, 1, 2 do
		cylZ(m, "Wheel", 5, 1.2, f * CFrame.new(-16, 2.6, 14 + k * 3.2), dark)
		cylZ(m, "Hubcap", 1.6, 1.6, f * CFrame.new(-16, 2.6, 14 + k * 3.2), wood)
	end
	for i = 1, 4 do
		blob(m, "Sack", V3(4.4, 4.4, 4), f * CFrame.new(13 + i * 2.2, 2.4, 14 + i * 1.4), C(226, 206, 160))
		blob(m, "SackTie", V3(1.6, 1.2, 1.6), f * CFrame.new(13 + i * 2.2, 4.6, 14 + i * 1.4), C(190, 168, 124))
	end
	cylZ(m, "Millstone", 9, 1.8, f * CFrame.new(20, 4.6, 6) * CFrame.Angles(0, rad(14), 0), stone)
	cylZ(m, "MillstoneEye", 2.2, 2.4, f * CFrame.new(20, 4.6, 6) * CFrame.Angles(0, rad(14), 0), dark)
	for k = -1, 1, 2 do
		cylY(m, "Barrel", 4, 5, f * CFrame.new(k * 20, 5.5, 18), wood)
		cylY(m, "BarrelBand", 4.3, 0.8, f * CFrame.new(k * 20, 7, 18), dark)
	end
	for i = -3, 3 do
		if math.abs(i) > 0 then
			mk(m, "FencePost", V3(1.2, 6, 1.2), f * CFrame.new(i * 7.5, 3, 22), wood)
		end
	end
	for k = 1, 2 do
		mk(m, "FenceRail", V3(46, 0.9, 0.7), f * CFrame.new(0, 3.2 + k * 1.6, 22), wood)
	end
	local a = rng:NextNumber(0, math.pi)
	blob(m, "Bush", V3(6, 4.4, 5.4), f * CFrame.new(math.cos(a) * 22, 2.2, 20), th.accent)
end

-- ГРОБНИЦА: портал в стене, обелиски и два стража
LAND.tropics = function(m, f, rng, th)
	-- ХРАМ ПУСТЫНИ ПОДРОБНЕЕ (26 сентября 2026; владелец: «больше внимания
	-- храму в пустыне»). Египетский пилон: два наклонных башенных крыла
	-- с полосами иероглифов, карниз-«горло» над входом, крылатый солнечный
	-- диск, колоннада с капителями-лотосами, два обелиска, стражи-кошки
	-- с ошейниками, аллея факелов и песок наносами у подножия.
	local sand, gold, ink = th.stone, C(246, 200, 84), C(70, 110, 170)
	mk(m, "Podium", V3(52, 3, 30), f * CFrame.new(0, 1.5, 11), th.dark)
	mk(m, "PodiumTrim", V3(53, 0.8, 31), f * CFrame.new(0, 3.2, 11), gold)
	for i = 1, 3 do
		mk(m, "Step", V3(22 - i * 3, 1.2, 4), f * CFrame.new(0, 0.6 + (i - 1) * 1.1, 27 - i * 2.2), th.stone)
	end
	-- крылья пилона, слегка наклонённые внутрь (рама вокруг Z)
	for k = -1, 1, 2 do
		local w0 = f * CFrame.new(k * 14, 3.6, 6) * CFrame.Angles(0, 0, rad(k * 3))
		mk(m, "Wing", V3(14, 30, 10), w0 * CFrame.new(0, 15, 0), sand)
		mk(m, "WingCap", V3(15.4, 2.2, 11.4), w0 * CFrame.new(0, 31.1, 0), th.accent)
		mk(m, "WingCornice", V3(16.2, 1.2, 12.2), w0 * CFrame.new(0, 32.8, 0), sand)
		-- полосы иероглифов: колонка значков на лице крыла
		for col = -1, 1, 2 do
			mk(m, "GlyphBand", V3(3.6, 20, 0.4), w0 * CFrame.new(col * 3.6, 15, 5.1), th.dark)
			for r = 0, 5 do
				local gy = 7 + r * 3.2
				local kind = (r + col) % 3
				if kind == 0 then
					cylZ(m, "Glyph", 1.6, 0.3, w0 * CFrame.new(col * 3.6, gy, 5.35), ink)
				elseif kind == 1 then
					mk(m, "Glyph", V3(0.5, 2, 0.3), w0 * CFrame.new(col * 3.6, gy, 5.35), gold)
					mk(m, "Glyph", V3(1.8, 0.5, 0.3), w0 * CFrame.new(col * 3.6, gy + 0.7, 5.35), gold)
				else
					blob(m, "Glyph", V3(2, 1, 0.3), w0 * CFrame.new(col * 3.6, gy, 5.35), ink)
					blob(m, "Glyph", V3(0.6, 0.6, 0.35), w0 * CFrame.new(col * 3.6, gy, 5.45), gold)
				end
			end
		end
		-- флагшток в нише крыла с вымпелом
		mk(m, "Mast", V3(0.8, 40, 0.8), w0 * CFrame.new(-k * 5.4, 20, 5.6), th.wood)
		wedge(m, "Pennant", V3(0.3, 3.4, 7), w0 * CFrame.new(-k * 5.4 + -k * 3.6, 37.6, 5.6)
			* CFrame.Angles(0, rad(k * 90), 0), th.cloth)
	end
	-- вход: глубокий проём в раме, над ним карниз и крылатый диск
	mk(m, "Gate", V3(14, 24, 8), f * CFrame.new(0, 15.6, 5), sand)
	mk(m, "Dark", V3(8, 16, 1), f * CFrame.new(0, 11.6, 9.05), C(30, 22, 20))
	mk(m, "DoorFrame", V3(10, 1.4, 1), f * CFrame.new(0, 20.3, 9.2), gold)
	for k = -1, 1, 2 do
		mk(m, "DoorFrame", V3(1.2, 16, 1), f * CFrame.new(k * 4.6, 11.6, 9.2), gold)
	end
	mk(m, "Gorge", V3(16, 2.6, 10), f * CFrame.new(0, 28.9, 5.5), th.accent)
	cylZ(m, "SunDisc", 4.6, 0.8, f * CFrame.new(0, 24.4, 9.4), gold)
	cylZ(m, "SunCore", 2.4, 0.5, f * CFrame.new(0, 24.4, 9.9), C(236, 90, 60))
	for k = -1, 1, 2 do
		for i = 1, 3 do
			mk(m, "SunWing", V3(3.6 - i * 0.4, 1.0, 0.5), f * CFrame.new(k * (2.4 + i * 1.6), 24.4 + 1.2 - i * 0.5, 9.3)
				* CFrame.Angles(0, 0, rad(k * -8)), i % 2 == 1 and ink or gold)
		end
	end
	-- колоннада перед входом: капитель-лотос чашей
	for k = -1, 1, 2 do
		for j = 0, 1 do
			local x = k * (9 + j * 5)
			cylY(m, "ColumnBase", 4.4, 1.2, f * CFrame.new(x, 3.8, 18), th.dark)
			cylY(m, "Column", 3.4, 16, f * CFrame.new(x, 12.4, 18), sand)
			for r = 1, 3 do
				cylY(m, "ColumnBand", 3.7, 0.5, f * CFrame.new(x, 6 + r * 4, 18), r == 2 and ink or th.accent)
			end
			cylY(m, "LotusNeck", 3.8, 1.0, f * CFrame.new(x, 20.9, 18), gold)
			blob(m, "Lotus", V3(5.6, 2.4, 5.6), f * CFrame.new(x, 22.4, 18), th.accent)
			mk(m, "Abacus", V3(4.6, 1.2, 4.6), f * CFrame.new(x, 24, 18), sand)
		end
		mk(m, "Architrave", V3(9.6, 1.8, 5), f * CFrame.new(k * 11.5, 25.5, 18), sand)
		mk(m, "ArchitraveTrim", V3(9.8, 0.6, 5.2), f * CFrame.new(k * 11.5, 26.7, 18), gold)
	end
	-- обелиски по краям
	for k = -1, 1, 2 do
		local ob = f * CFrame.new(k * 30, 3, 16)
		mk(m, "ObeliskBase", V3(5.6, 2.4, 5.6), ob * CFrame.new(0, 1.2, 0), th.dark)
		mk(m, "Obelisk", V3(3.4, 22, 3.4), ob * CFrame.new(0, 13.4, 0), sand)
		pyramid(m, "ObeliskTip", 3.4, 3.4, ob * CFrame.new(0, 24.4, 0), gold)
		for r = 1, 4 do
			mk(m, "ObeliskGlyph", V3(1.6, 1.6, 0.3), ob * CFrame.new(0, 6 + r * 4, 1.75), r % 2 == 0 and ink or th.dark)
		end
	end
	-- стражи-кошки на постаментах, хвост вокруг лап
	for k = -1, 1, 2 do
		local x = k * 20
		local b = f * CFrame.new(x, 3, 24)
		mk(m, "GuardBase", V3(8, 3, 9), b * CFrame.new(0, 1.5, 0), th.dark)
		mk(m, "GuardTrim", V3(8.4, 0.6, 9.4), b * CFrame.new(0, 3.1, 0), gold)
		blob(m, "GuardHaunch", V3(6.4, 5, 7), b * CFrame.new(0, 5.4, -0.8), C(40, 36, 44))
		blob(m, "GuardBody", V3(4.6, 8.4, 4.6), b * CFrame.new(0, 8.6, 0.6), C(40, 36, 44))
		blob(m, "GuardHead", V3(4.4, 4, 4.2), b * CFrame.new(0, 13.8, 1.0), C(40, 36, 44))
		blob(m, "Muzzle", V3(2, 1.4, 1.4), b * CFrame.new(0, 13.2, 2.9), C(52, 46, 56))
		for e = -1, 1, 2 do
			wedge(m, "Ear", V3(1.2, 2.6, 1.6), b * CFrame.new(e * 1.4, 16.4, 0.8), C(40, 36, 44))
			blob(m, "Eye", V3(0.9, 0.7, 0.4), b * CFrame.new(e * 1.0, 14.4, 2.95), th.glow, { mat = NEON })
			cylY(m, "Earring", 0.9, 0.3, b * CFrame.new(e * 1.9, 14.8, 0.8), gold)
			blob(m, "Paw", V3(1.6, 5, 1.8), b * CFrame.new(e * 1.2, 5.6, 2.8), C(40, 36, 44))
			blob(m, "Toe", V3(1.8, 1.0, 2.2), b * CFrame.new(e * 1.2, 3.5, 3.6), C(52, 46, 56))
		end
		cylY(m, "Collar", 4.2, 0.9, b * CFrame.new(0, 11.6, 0.8), gold)
		cylZ(m, "Amulet", 1.3, 0.4, b * CFrame.new(0, 10.6, 3.0), ink)
		mk(m, "Tail", V3(5, 1.2, 1.2), b * CFrame.new(k * 2.6, 3.8, 2.6), C(40, 36, 44))
	end
	-- факелы по бокам лестницы
	for k = -1, 1, 2 do
		local t = f * CFrame.new(k * 8, 0, 29)
		cylY(m, "TorchPost", 1.2, 7, t * CFrame.new(0, 3.5, 0), th.wood)
		cylY(m, "TorchBowl", 2.8, 1.2, t * CFrame.new(0, 7.4, 0), gold)
		blob(m, "Flame", V3(1.8, 3, 1.8), t * CFrame.new(0, 9.2, 0), C(255, 170, 60), { mat = NEON, alpha = 0.1 })
	end
	-- наносы песка у подножия
	for i = 1, 6 do
		blob(m, "Drift", V3(rng:NextNumber(8, 14), 2.4, rng:NextNumber(5, 8)),
			f * CFrame.new(rng:NextNumber(-34, 34), 0.4, rng:NextNumber(24, 30)), th.stone:Lerp(th.dark, 0.25))
	end
end

-- ХРАМ-ПИРАМИДА МАЙЯ: ступени, лестница, вход, лианы
LAND.jungle = function(m, f, rng, th)
	local tiers = 5
	local w0, d0 = 54, 30
	for i = 1, tiers do
		local k = (i - 1) / tiers
		local w = w0 * (1 - k * 0.55)
		local d = d0 * (1 - k * 0.5)
		local y = (i - 1) * 7
		mk(m, "Tier", V3(w, 7, d), f * CFrame.new(0, y + 3.5, d / 2 - 1), (i % 2 == 0) and th.stone or th.dark)
		mk(m, "Ledge", V3(w + 2.4, 1.4, d + 2), f * CFrame.new(0, y + 7, d / 2 - 1), th.stone)
		if i % 2 == 1 then
			for k2 = -1, 1, 2 do
				blob(m, "Moss", V3(w * 0.3, 2, d * 0.5), f * CFrame.new(k2 * w * 0.3, y + 7.6, d / 2 - 1), th.accent)
			end
		end
	end
	-- лестница по центру
	for i = 1, 16 do
		mk(m, "Stair", V3(14, 1.6, 2.2), f * CFrame.new(0, i * 2.1 - 0.6, d0 - i * 1.3), th.stone)
	end
	for k = -1, 1, 2 do
		mk(m, "Rail", V3(2.6, 34, 2.6), f * CFrame.new(k * 8.6, 17, 12) * CFrame.Angles(rad(38), 0, 0), th.dark)
	end
	-- святилище на макушке
	local top = (tiers - 1) * 7 + 7
	mk(m, "Shrine", V3(20, 13, 14), f * CFrame.new(0, top + 6.5, 6), th.stone)
	mk(m, "ShrineDoor", V3(7, 9, 2), f * CFrame.new(0, top + 4.5, 12.6), C(26, 30, 26))
	mk(m, "ShrineCrest", V3(22, 3, 16), f * CFrame.new(0, top + 14, 6), th.dark)
	for i = 1, 3 do
		mk(m, "Comb", V3(4, 7 - i, 2), f * CFrame.new((i - 2) * 6, top + 18 - i * 0.5, 6), th.stone)
	end
	mk(m, "Idol", V3(5, 6, 4), f * CFrame.new(0, top + 18, 11), th.accent)
	-- лианы со ступеней
	for _ = 1, 7 do
		local x = rng:NextNumber(-24, 24)
		local y = rng:NextNumber(10, top)
		local a = f * CFrame.new(x, y, d0 * 0.4)
		rope(m, a.Position, (a * CFrame.new(rng:NextNumber(-3, 3), -y * 0.7, 2)).Position, 2.4, 0.8, th.accent, 5)
	end
end

-- МАЯК на скале, луч крутится (имя Windmill не годится — крутит Life
-- по имени Beacon)
LAND.ocean = function(m, f, _rng, th)
	-- МАЯК НИЖЕ, ЛОДКА И ПРИЧАЛ НА ВОДЕ (26 сентября 2026; владелец: «маяки
	-- опустить ниже, кораблики и плот поставить так, чтобы касались воды»).
	-- Постройка множится на 1.55 от дна (Y 0), вода 0.5…3.5 — в раме
	-- постройки поверхность на 2.26: днище лодки на 1.2, настил на 3.2.
	local WATER = 2.26
	blob(m, "Rock", V3(34, 12, 26), f * CFrame.new(0, 3, 11), th.dark)
	blob(m, "Rock", V3(20, 8, 16), f * CFrame.new(-13, 2.5, 18), th.dark)
	blob(m, "Rock", V3(14, 6, 12), f * CFrame.new(12, 2, 20), th.dark:Lerp(C(255, 255, 255), 0.1))
	blob(m, "Moss", V3(18, 2, 12), f * CFrame.new(-4, 8.4, 12), C(96, 170, 110))
	local h = 26
	local y0 = 7
	-- башня сужается двумя барабанами, полосы по обоим
	cylY(m, "Tower", 15, h * 0.55, f * CFrame.new(0, y0 + h * 0.275, 12), C(250, 248, 244))
	cylY(m, "Tower", 12.4, h * 0.45, f * CFrame.new(0, y0 + h * 0.775, 12), C(250, 248, 244))
	cylY(m, "Stripe", 15.4, 3, f * CFrame.new(0, y0 + 4, 12), th.accent)
	cylY(m, "Stripe", 15.4, 3, f * CFrame.new(0, y0 + 11, 12), th.accent)
	cylY(m, "Stripe", 12.8, 3, f * CFrame.new(0, y0 + 19, 12), th.accent)
	cylY(m, "Ledge", 16.4, 1, f * CFrame.new(0, y0 + h * 0.55, 12), th.dark)
	for i = 0, 1 do
		mk(m, "Window", V3(2, 3, 1), f * CFrame.new(0, y0 + 8 + i * 9, 12 + 7.6 - i * 1.3), th.glow, { mat = NEON, alpha = 0.2 })
		mk(m, "WindowSill", V3(3, 0.5, 1.4), f * CFrame.new(0, y0 + 6.3 + i * 9, 12 + 7.8 - i * 1.3), th.dark)
	end
	local top = y0 + h
	cylY(m, "Gallery", 19, 1.6, f * CFrame.new(0, top + 0.8, 12), th.dark)
	for i = 0, 11 do
		local a = rad(i * 30)
		mk(m, "Baluster", V3(0.7, 2.6, 0.7), f * CFrame.new(math.cos(a) * 8.8, top + 2.9, 12 + math.sin(a) * 8.8), th.dark)
	end
	cylY(m, "Rail", 18.4, 0.6, f * CFrame.new(0, top + 4.3, 12), th.dark)
	cylY(m, "Lamp", 10, 6, f * CFrame.new(0, top + 4.6, 12), th.glow, { mat = NEON, alpha = 0.15 })
	for i = 0, 5 do
		local a = rad(i * 60)
		mk(m, "Mullion", V3(0.5, 6, 0.5), f * CFrame.new(math.cos(a) * 5.1, top + 4.6, 12 + math.sin(a) * 5.1), th.dark)
	end
	cylY(m, "LampCap", 12.6, 1.6, f * CFrame.new(0, top + 8.4, 12), th.accent)
	cylY(m, "Dome", 8, 2.6, f * CFrame.new(0, top + 10.4, 12), th.accent)
	blob(m, "Finial", V3(2.4, 3.4, 2.4), f * CFrame.new(0, top + 13, 12), C(246, 200, 84))
	mk(m, "Door", V3(4.4, 7, 1.4), f * CFrame.new(0, y0 + 3.5, 19.2), th.wood)
	cylZ(m, "DoorArch", 4.4, 1.4, f * CFrame.new(0, y0 + 7, 19.2), th.wood)
	for i = 1, 3 do
		mk(m, "Step", V3(6, 1, 2), f * CFrame.new(0, y0 - i * 1.1, 19.6 + i * 1.8), th.stone)
	end
	-- луч: своя модель Beacon, клиент крутит вокруг Y
	local b = Instance.new("Model")
	b.Name = "Beacon"
	b.Parent = m
	local hub = f * CFrame.new(0, top + 4.6, 12)
	local core = blob(b, "Core", V3(3, 3, 3), hub, th.glow, { mat = NEON })
	-- ЛУЧ МАЯКА — СВЕТОВОЙ КОНУС ИЗ BEAM (26 сентября 2026; владелец:
	-- «сверху на маяке что-то поломалось»): прежние лучи были плитами
	-- 6×3.4×40 на прозрачности и с земли читались прозрачной доской,
	-- торчащей из фонаря. Теперь две ленты от линзы наружу, расширяются
	-- и тают к концу; лента всегда к камере, деталей не добавляет.
	for k = -1, 1, 2 do
		local a0 = Instance.new("Attachment")
		a0.Name = "RayFrom"
		a0.Position = V3(0, 0, 0)
		a0.Parent = core
		local a1 = Instance.new("Attachment")
		a1.Name = "RayTo"
		a1.Position = core.CFrame:VectorToObjectSpace((hub * CFrame.new(0, 0, k * 44)).Position - hub.Position)
		a1.Parent = core
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Width0, beam.Width1 = 3, 22
		beam.FaceCamera = true
		beam.LightEmission = 0.6
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(C(255, 246, 200))
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.6, 0.7), NumberSequenceKeypoint.new(1, 1) })
		beam.Segments = 6
		beam.Parent = core
	end
	-- линза: светлый шар в золотой оправе
	cylY(b, "LensRing", 4.2, 0.5, hub, C(246, 200, 84))
	b.PrimaryPart = core
	b:SetAttribute("HasHub", true)
	-- причал: сваи из воды, настил над самой водой, кнехты, канат
	for i = 1, 5 do
		cylY(m, "Pile", 1.5, 4.2, f * CFrame.new(-18 + i * 4.4, 2.1, 27), th.wood)
		cylY(m, "Pile", 1.5, 4.2, f * CFrame.new(-18 + i * 4.4, 2.1, 32), th.wood)
	end
	for i = 0, 7 do
		mk(m, "Plank", V3(2.6, 0.6, 7.2), f * CFrame.new(-15.8 + i * 2.75, WATER + 1.0, 29.5), th.wood:Lerp(C(255, 255, 255), (i % 2) * 0.1))
	end
	for k = 0, 1 do
		cylY(m, "Bollard", 1.4, 1.4, f * CFrame.new(-13 + k * 12, WATER + 2.0, 32.6), th.dark)
	end
	blob(m, "Coil", V3(2.4, 0.8, 2.4), f * CFrame.new(-8, WATER + 1.6, 28), C(226, 206, 160))
	-- лодка на воде: днище ниже поверхности, борта над ней
	local bt = f * CFrame.new(10, WATER, 32)
	blob(m, "Hull", V3(6.4, 3.6, 14), bt * CFrame.new(0, 0, 0), th.accent)
	blob(m, "HullIn", V3(5.0, 1.6, 11.6), bt * CFrame.new(0, 1.05, 0), th.wood)
	mk(m, "Rim", V3(6.6, 0.5, 11), bt * CFrame.new(0, 1.1, 0), C(250, 248, 244))
	for j = -1, 1, 2 do
		mk(m, "Thwart", V3(5, 0.5, 1.2), bt * CFrame.new(0, 1.3, j * 3), th.wood)
	end
	mk(m, "Mast", V3(0.6, 9, 0.6), bt * CFrame.new(0, 5.6, -1), th.wood)
	mk(m, "Boom", V3(0.5, 0.5, 5), bt * CFrame.new(0, 2.4, 1.2), th.wood)
	wedge(m, "Sail", V3(0.3, 7.4, 4.6), bt * CFrame.new(0, 5.8, 1.4) * CFrame.Angles(0, math.pi, 0), C(252, 250, 244))
	for k = -1, 1, 2 do
		mk(m, "Oar", V3(0.4, 0.4, 7), bt * CFrame.new(k * 3.6, 1.0, 0.6) * CFrame.Angles(rad(-12), rad(k * 24), 0), th.wood)
	end
	-- буй и пена у свай
	cylY(m, "Buoy", 2.4, 2, f * CFrame.new(-24, WATER + 0.3, 30), th.accent)
	cylY(m, "BuoyBand", 2.6, 0.6, f * CFrame.new(-24, WATER + 0.6, 30), C(250, 248, 244))
	for i = 1, 4 do
		cylY(m, "Foam", 4 + i, 0.2, f * CFrame.new(-18 + i * 8, WATER + 0.05, 29.5), C(240, 250, 255), { alpha = 0.3 })
	end
end

-- ТОРИИ, ПАГОДА И БОНСАЙ
LAND.sakura = function(m, f, _rng, th)
	-- ТОРИИ И ПАГОДА ПОДРОБНЕЕ, С ЧЁРНЫМ (26 сентября 2026; владелец:
	-- «больше внимания аркам и домикам, добавь чёрного, и углы, которые
	-- постоянно отображаются» — мерцали загнутые углы крыш: брусок угла
	-- под 16° резал торец карниза, и грани ложились друг в друга). Теперь
	-- у каждой детали крыши СВОЯ высота (шаг ≥ 0.3), углы — отдельные клинья
	-- снаружи карниза, крыши чёрной черепицей, кромки красные, шары золотые.
	local black, gold, red = C(34, 32, 38), C(246, 200, 84), th.accent
	-- тории СБОКУ от пагоды: перед фасадом они резали ярусы пополам
	local tg = f * CFrame.new(-34, 0, 20)
	for k = -1, 1, 2 do
		mk(m, "Foot", V3(6.2, 1.6, 6.2), tg * CFrame.new(k * 13, 0.8, 0), th.stone)
		cylY(m, "Nemaki", 5.4, 2.6, tg * CFrame.new(k * 13, 2.9, 0), black)
		cylY(m, "Post", 4.4, 24, tg * CFrame.new(k * 13, 16, 0) * CFrame.Angles(0, 0, rad(-k * 2)), red)
		cylY(m, "PostRing", 4.9, 0.7, tg * CFrame.new(k * 13, 4.6, 0), gold)
		mk(m, "Wedge", V3(1.2, 2, 5), tg * CFrame.new(k * 13, 20, 0), black)
	end
	mk(m, "Tie", V3(32, 2.2, 3), tg * CFrame.new(0, 20, 0), red)
	mk(m, "Tsuka", V3(2.2, 4.6, 2.6), tg * CFrame.new(0, 23.3, 0), red)
	mk(m, "Plaque", V3(5, 4.2, 1), tg * CFrame.new(0, 23.3, 1.8), black)
	mk(m, "PlaqueRim", V3(5.8, 5, 0.6), tg * CFrame.new(0, 23.3, 1.3), gold)
	mk(m, "Shimaki", V3(38, 2.4, 4.2), tg * CFrame.new(0, 26.8, 0), red)
	-- касаги: чёрная верхняя балка с загнутыми концами
	mk(m, "Kasagi", V3(40, 2.2, 5.4), tg * CFrame.new(0, 29.1, 0), black)
	for k = -1, 1, 2 do
		mk(m, "KasagiTip", V3(6, 1.8, 5.2), tg * CFrame.new(k * 22.6, 29.9, 0) * CFrame.Angles(0, 0, rad(k * 14)), black)
		blob(m, "KasagiKnob", V3(1.2, 1.2, 1.2), tg * CFrame.new(k * 25.4, 31.2, 0), gold)
	end
	-- симэнава: соломенный канат с бумажными молниями сидэ
	for i = 0, 6 do
		local x = -9 + i * 3
		local sag = math.sin(i / 6 * math.pi) * 1.4
		blob(m, "Shimenawa", V3(3.6, 1.4, 1.4), tg * CFrame.new(x, 18.2 - sag, 1.6), C(226, 206, 150))
		if i % 2 == 1 then
			mk(m, "Shide", V3(0.9, 2.6, 0.2), tg * CFrame.new(x, 16.2 - sag, 2.0) * CFrame.Angles(0, 0, rad(12)), C(252, 250, 244))
			mk(m, "Shide", V3(0.9, 1.6, 0.2), tg * CFrame.new(x + 0.3, 14.4 - sag, 2.05) * CFrame.Angles(0, 0, rad(-12)), C(252, 250, 244))
		end
	end
	-- дорожка шаговых камней через тории
	for i = 1, 4 do
		blob(m, "StepStone", V3(4.6, 0.8, 3.6), tg * CFrame.new((i % 2 - 0.5) * 2, 0.4, 3 + i * 2.6), th.stone)
	end
	-- пагода в три яруса у стены
	local base = f * CFrame.new(0, 0, 8)
	mk(m, "Podium", V3(30, 4, 20), base * CFrame.new(0, 2, 0), th.stone)
	mk(m, "PodiumTrim", V3(30.6, 0.6, 20.6), base * CFrame.new(0, 4.3, 0), black)
	local y = 4.6
	for i = 1, 3 do
		local w = 24 - (i - 1) * 5
		local d = w * 0.72
		mk(m, "Floor", V3(w, 8.4, d), base * CFrame.new(0, y + 4.2, 0), C(248, 244, 236))
		-- столбы по четырём углам, чуть впереди стен
		for k = -1, 1, 2 do
			for e = -1, 1, 2 do
				mk(m, "Post", V3(1.6, 8.4, 1.6), base * CFrame.new(k * (w / 2 - 0.4), y + 4.2, e * (d / 2 - 0.4)), red)
			end
		end
		mk(m, "Sill", V3(w + 1.4, 1.0, d + 1.4), base * CFrame.new(0, y + 0.2, 0), black)
		mk(m, "Nuki", V3(w + 0.6, 0.8, d + 0.6), base * CFrame.new(0, y + 7.3, 0), red)
		-- сёдзи: три светящихся окна с переплётом решёткой
		for j = -1, 1 do
			local sx = j * w * 0.3
			mk(m, "Shoji", V3(w * 0.24, 4.6, 0.6), base * CFrame.new(sx, y + 4.4, d / 2 + 0.2),
				C(255, 236, 190), { mat = NEON, alpha = 0.35 })
			mk(m, "ShojiFrame", V3(w * 0.26, 0.4, 0.4), base * CFrame.new(sx, y + 6.8, d / 2 + 0.6), black)
			mk(m, "ShojiFrame", V3(w * 0.26, 0.4, 0.4), base * CFrame.new(sx, y + 2.0, d / 2 + 0.6), black)
			for q = -1, 1 do
				mk(m, "ShojiBar", V3(0.18, 4.6, 0.2), base * CFrame.new(sx + q * w * 0.07, y + 4.4, d / 2 + 0.6), C(120, 70, 50))
			end
			mk(m, "ShojiBar", V3(w * 0.24, 0.18, 0.2), base * CFrame.new(sx, y + 4.4, d / 2 + 0.66), C(120, 70, 50))
		end
		-- балкон с перилами
		mk(m, "Balcony", V3(w + 6, 0.8, d + 6), base * CFrame.new(0, y + 9.0, 0), th.wood)
		mk(m, "BalconyEdge", V3(w + 6.4, 0.5, 0.6), base * CFrame.new(0, y + 9.0, d / 2 + 3.2), black)
		for j = -3, 3 do
			mk(m, "Baluster", V3(0.6, 2.2, 0.6), base * CFrame.new(j * (w + 4) / 7, y + 10.5, d / 2 + 2.6), red)
		end
		mk(m, "Handrail", V3(w + 6, 0.6, 0.8), base * CFrame.new(0, y + 11.8, d / 2 + 2.6), black)
		-- крыша: чёрный карниз, два ската черепицей, красная кромка, конёк
		local ry = y + 12.6
		mk(m, "Eave", V3(w + 12, 0.8, d + 12), base * CFrame.new(0, ry, 0), black)
		mk(m, "Fascia", V3(w + 12.3, 0.45, 0.4), base * CFrame.new(0, ry - 0.1, (d + 12) / 2 + 0.1), red)
		mk(m, "Fascia", V3(w + 12.3, 0.45, 0.4), base * CFrame.new(0, ry - 0.1, -(d + 12) / 2 - 0.1), red)
		for e = -1, 1, 2 do
			wedge(m, "Slope", V3(w + 11, 4.2, (d + 11) / 2),
				base * CFrame.new(0, ry + 2.5, e * (d + 11) / 4) * CFrame.Angles(0, rad(e > 0 and 180 or 0), 0), black)
			-- ряды черепицы ЛЕЖАТ на скате: высота по линии ската в этой точке
			local D = (d + 11) / 2
			for _, u in ipairs({ 1.2, D * 0.32, D * 0.56, D * 0.8 }) do
				mk(m, "TileRow", V3(w + 11.2, 0.4, 0.5), base * CFrame.new(0, ry + 0.4 + 4.2 * u / D + 0.12, e * (D - u)), C(62, 60, 70))
			end
		end
		mk(m, "Ridge", V3(w + 9, 1.2, 1.6), base * CFrame.new(0, ry + 5.0, 0), black)
		for k = -1, 1, 2 do
			blob(m, "Shachi", V3(1.4, 1.8, 1.4), base * CFrame.new(k * (w / 2 + 4.2), ry + 6.0, 0), gold)
			-- загнутые углы: клин снаружи угла карниза, выше его на 0.4
			for e = -1, 1, 2 do
				mk(m, "CornerUp", V3(3.2, 0.7, 1.2), base * CFrame.new(k * (w / 2 + 6.6), ry + 0.95, e * (d / 2 + 6.2))
					* CFrame.Angles(0, 0, rad(k * 22)), black)
				blob(m, "CornerBell", V3(0.8, 1.2, 0.8), base * CFrame.new(k * (w / 2 + 5.8), ry - 1.1, e * (d / 2 + 5.6)), gold)
			end
			-- фонарик под карнизом
			mk(m, "LampCord", V3(0.3, 1.8, 0.3), base * CFrame.new(k * (w / 2 + 3), ry - 1.3, d / 2 + 3.4), black)
			blob(m, "Lamp", V3(2.4, 3.2, 2.4), base * CFrame.new(k * (w / 2 + 3), ry - 3.6, d / 2 + 3.4),
				C(255, 120, 110), { mat = NEON, alpha = 0.2 })
			mk(m, "LampCap", V3(2.0, 0.4, 2.0), base * CFrame.new(k * (w / 2 + 3), ry - 1.9, d / 2 + 3.4), black)
		end
		y = y + 15
	end
	-- крыльцо со ступенями и дверью
	local fz = 24 * 0.36
	mk(m, "Door", V3(6, 7.6, 0.8), base * CFrame.new(0, 8.6, fz + 0.3), th.wood)
	mk(m, "DoorFrame", V3(7.2, 8.4, 0.5), base * CFrame.new(0, 9.0, fz + 0.05), black)
	mk(m, "DoorSplit", V3(0.4, 7.6, 1.0), base * CFrame.new(0, 8.6, fz + 0.5), black)
	mk(m, "Noren", V3(6.4, 2.4, 0.3), base * CFrame.new(0, 11.4, fz + 0.9), C(226, 104, 104))
	for i = 1, 3 do
		mk(m, "Step", V3(12 - i, 1.4, 3), base * CFrame.new(0, 4.2 - i * 1.3, fz + 1.6 + i * 2.2), th.stone)
	end
	-- сорин: шпиль с девятью кольцами и золотым навершием
	cylY(m, "Sorin", 1.4, 10, base * CFrame.new(0, y + 3, 0), black)
	for i = 1, 6 do
		cylY(m, "Ring", 3.4 - i * 0.35, 0.5, base * CFrame.new(0, y - 1 + i * 1.4, 0), gold)
	end
	blob(m, "Hoju", V3(1.8, 2.4, 1.8), base * CFrame.new(0, y + 8.6, 0), gold)
	-- бонсай на уступе
	local led = f * CFrame.new(28, 0, 12)
	mk(m, "Ledge", V3(18, 12, 14), led * CFrame.new(0, 6, 0), th.stone)
	mk(m, "Pot", V3(9, 3.4, 7), led * CFrame.new(0, 13.7, 0), th.dark)
	mk(m, "Trunk", V3(2, 7, 2), led * CFrame.new(0, 18, 0) * CFrame.Angles(rad(8), 0, rad(14)), th.wood)
	mk(m, "Branch", V3(7, 1.4, 1.4), led * CFrame.new(2.4, 21, 0) * CFrame.Angles(0, 0, rad(-12)), th.wood)
	for i = 1, 3 do
		blob(m, "Foliage", V3(9 - i, 3.4, 7 - i), led * CFrame.new((i - 2) * 3.4, 22.6 + i * 0.6, 0), C(255, 186, 216))
	end
	-- каменный фонарь
	local st = f * CFrame.new(14, 0, 22)
	mk(m, "LanternBase", V3(6, 2.6, 6), st * CFrame.new(0, 1.3, 0), th.stone)
	mk(m, "LanternPost", V3(2.6, 7, 2.6), st * CFrame.new(0, 6, 0), th.stone)
	mk(m, "LanternBody", V3(6.4, 5, 6.4), st * CFrame.new(0, 12, 0), th.stone)
	mk(m, "LanternLight", V3(3.4, 3.4, 3.4), st * CFrame.new(0, 12, 0), C(255, 214, 150), { mat = NEON, alpha = 0.2 })
	wedge(m, "LanternRoof", V3(9, 3, 9), st * CFrame.new(0, 16, 0), th.dark)
end

-- ДОМ-ГРИБ, вросший в стену
LAND.mushroom = function(m, f, _rng, th)
	cylY(m, "Stem", 26, 30, f * CFrame.new(0, 15, 13), C(244, 236, 222))
	cylY(m, "Volva", 30, 4, f * CFrame.new(0, 2, 13), C(228, 218, 202))
	blob(m, "Cap", V3(62, 26, 46), f * CFrame.new(0, 36, 12), th.accent)
	-- подбрюшье шляпки: кремовый диск и пластинки лучами, без неона —
	-- светлая неоновая полоса под шляпкой читалась оскалом
	cylY(m, "Gills", 40, 1, f * CFrame.new(0, 25.6, 12), C(246, 214, 200))
	for i = 0, 17 do
		local a = rad(i * 20)
		mk(m, "Gill", V3(17, 0.5, 0.5), f * CFrame.new(math.cos(a) * 10.5, 25, 12 + math.sin(a) * 10.5) * CFrame.Angles(0, -a, 0), C(214, 170, 170))
	end
	mk(m, "Door", V3(9, 14, 2), f * CFrame.new(0, 7, 26), th.wood)
	cylZ(m, "DoorArch", 9, 2.2, f * CFrame.new(0, 14, 26), th.wood)
	mk(m, "DoorPanel", V3(6.4, 11, 1.2), f * CFrame.new(0, 6.6, 27), th.wood:Lerp(C(255, 255, 255), 0.18))
	for i = 1, 2 do
		mk(m, "Hinge", V3(3, 0.9, 1.4), f * CFrame.new(-2.8, 3 + i * 5, 27.2), th.dark)
	end
	mk(m, "Porch", V3(16, 1.4, 6), f * CFrame.new(0, 0.7, 30), th.stone)
	blob(m, "Knob", V3(1.2, 1.2, 1.2), f * CFrame.new(2.6, 6, 27), th.glow, { mat = NEON })
	-- ОКНА ПРИЛЕГАЮТ К НОЖКЕ (26 сентября 2026; владелец: «окна должны
	-- прилегать к домику, а не стоять горизонтально к двери»). Ножка —
	-- цилиндр R 13 с осью на z 13: окно ставится в РАДИАЛЬНОЙ раме
	-- (поворот вокруг оси ножки на θ), рама утоплена в ножку на 0.8 —
	-- так всё сидит на изгибе стены, а не висит плоскостью перед ней.
	local function onStem(th0, y, out)
		return f * CFrame.new(0, y, 13) * CFrame.Angles(0, th0, 0) * CFrame.new(0, 0, 13 + out)
	end
	for k = -1, 1, 2 do
		local ang = k * 0.78
		cylZ(m, "WinFrame", 8.4, 1.6, onStem(ang, 16, 0.1), th.wood)
		cylZ(m, "Glass", 6.6, 1.0, onStem(ang, 16, 0.7), C(255, 232, 170), { mat = NEON, alpha = 0.2 })
		mk(m, "WinBar", V3(6.8, 0.6, 0.6), onStem(ang, 16, 1.3), th.wood)
		mk(m, "WinBar", V3(0.6, 6.8, 0.6), onStem(ang, 16, 1.3), th.wood)
		mk(m, "Sill", V3(8.6, 1.0, 2.2), onStem(ang, 11.6, 0.6), th.wood)
		mk(m, "Box", V3(7.4, 1.6, 1.6), onStem(ang, 10.4, 0.9), th.wood:Lerp(C(0, 0, 0), 0.15))
		for e = -1, 1 do
			blob(m, "Bloom", V3(1.8, 1.6, 1.8), onStem(ang, 11.8, 1.1) * CFrame.new(e * 2.4, 0, 0), ({ C(255, 120, 150), C(255, 220, 120), C(180, 140, 255) })[e + 2])
			blob(m, "Leaf", V3(1.6, 0.8, 1.2), onStem(ang, 11.4, 1.5) * CFrame.new(e * 2.4 + 0.9, 0, 0), C(104, 196, 80))
		end
		for e = -1, 1, 2 do
			-- ставни открыты вдоль изгиба: свой шаг угла по ножке
			local sa = ang + e * 0.38
			mk(m, "Shutter", V3(3, 7.4, 0.7), onStem(sa, 16, 0.3), th.accent:Lerp(C(0, 0, 0), 0.2))
			mk(m, "ShutterSlat", V3(2.4, 0.4, 0.8), onStem(sa, 17.6, 0.4), th.wood)
			mk(m, "ShutterSlat", V3(2.4, 0.4, 0.8), onStem(sa, 14.4, 0.4), th.wood)
		end
	end
	-- ШЛЯПА ПОДРОБНЕЕ (владелец: «больше внимания шляпе»): губа по кромке
	-- кольцом комьев, светлое подбрюшье, пятна с ободком лежат НА коже
	-- эллипсоида (точка считается по его уравнению), мох, слуховые окна
	-- вросшие в скат, флюгер-грибок на макушке.
	local cc, ca, cb, cH = V3(0, 36, 12), 31, 23, 13
	local function onCap(u, v, lift)
		-- u — угол вокруг вертикали, v — доля высоты (0 кромка, 1 макушка)
		local r = math.sqrt(math.max(0, 1 - v * v))
		local p = V3(math.cos(u) * ca * r, v * cH, math.sin(u) * cb * r)
		local n = V3(p.X / (ca * ca), p.Y / (cH * cH), p.Z / (cb * cb)).Unit
		local wp = cc + p + n * (lift or 0)
		-- рама в осях постройки: локальный +Y — нормаль кожи
		return f * CFrame.lookAt(wp, wp + n) * CFrame.Angles(rad(-90), 0, 0), n, wp
	end
	for i = 0, 17 do
		local u = i / 18 * math.pi * 2
		local cf = onCap(u, 0.06, 0.4)
		blob(m, "CapLip", V3(6.4, 2.4, 3.4), cf, th.accent:Lerp(C(0, 0, 0), 0.12))
	end
	local spots = { { 0.4, 0.35 }, { 1.3, 0.55 }, { 2.3, 0.3 }, { 3.0, 0.62 }, { 3.9, 0.4 }, { 4.8, 0.25 }, { 5.6, 0.5 }, { 0.9, 0.82 }, { 2.9, 0.86 } }
	for _, sp in ipairs(spots) do
		local cf = onCap(sp[1], sp[2], 0.1)
		cylY(m, "DotRim", 8.4, 0.5, cf, C(236, 220, 228))
		cylY(m, "Dot", 7, 0.7, cf * CFrame.new(0, 0.2, 0), C(255, 250, 246))
	end
	for i = 1, 4 do
		local cf = onCap(math.pi * 1.25 + i * 0.3, 0.12 + i * 0.05, 0.2)
		blob(m, "CapMoss", V3(5, 1.2, 3.4), cf, C(110, 176, 96))
	end
	-- слуховые окна в скате: фронтон торчит из кожи, стекло на его лице
	for k = -1, 1, 2 do
		local u = math.pi / 2 - k * 0.52
		local _, n, wp = onCap(u, 0.3, -1.2)
		local flat = V3(n.X, 0, n.Z).Unit
		local d0 = f * CFrame.lookAt(wp, wp + flat)
		mk(m, "Dormer", V3(7.4, 5.6, 6), d0 * CFrame.new(0, 0, -1), th.accent:Lerp(C(255, 255, 255), 0.1))
		mk(m, "DormerFace", V3(6.4, 4.8, 0.6), d0 * CFrame.new(0, -0.2, -4.2), C(250, 232, 214))
		cylZ(m, "DormerGlass", 3.8, 0.6, d0 * CFrame.new(0, -0.2, -4.6), C(255, 232, 170), { mat = NEON, alpha = 0.2 })
		mk(m, "DormerBar", V3(0.4, 3.8, 0.3), d0 * CFrame.new(0, -0.2, -4.95), th.wood)
		wedge(m, "DormerRoof", V3(8.6, 2.4, 3.6), d0 * CFrame.new(-2.2, 3.6, -1.6) * CFrame.Angles(0, rad(90), 0), th.accent:Lerp(C(0, 0, 0), 0.18))
		wedge(m, "DormerRoof", V3(8.6, 2.4, 3.6), d0 * CFrame.new(2.2, 3.6, -1.6) * CFrame.Angles(0, rad(-90), 0), th.accent:Lerp(C(0, 0, 0), 0.18))
	end
	-- флюгер на макушке: шест, крошечный грибок, стрелка
	mk(m, "VanePole", V3(0.6, 6, 0.6), f * CFrame.new(0, 36 + cH + 3, 12), th.dark)
	blob(m, "VaneCap", V3(3, 1.6, 3), f * CFrame.new(0, 36 + cH + 6.4, 12), th.accent)
	mk(m, "VaneArrow", V3(5, 0.4, 0.4), f * CFrame.new(0, 36 + cH + 4.6, 12), th.dark)
	-- труба с дымком
	mk(m, "Pipe", V3(4.4, 12, 4.4), f * CFrame.new(-16, 48, 8) * CFrame.Angles(0, 0, rad(10)), th.wood)
	for i = 1, 3 do
		blob(m, "Smoke", V3(5 + i * 1.5, 4 + i, 5 + i * 1.5), f * CFrame.new(-17 - i * 1.4, 56 + i * 5, 8),
			C(226, 216, 236), { alpha = 0.35 + i * 0.12 })
	end
	-- грибы-дети и дорожка
	for k = -1, 1, 2 do
		local x = k * 26
		cylY(m, "BabyStem", 5, 9, f * CFrame.new(x, 4.5, 20), C(244, 236, 222))
		blob(m, "BabyCap", V3(14, 7, 12), f * CFrame.new(x, 10, 20), th.accent)
	end
	for i = 1, 4 do
		blob(m, "Stone", V3(5, 1.2, 4), f * CFrame.new((i - 2.5) * 5, 0.6, 32), th.stone)
	end
end

-- ШТОЛЬНЯ: портал шахты, рельсы, вагонетка, жеода
LAND.crystal = function(m, f, rng, th)
	-- ВХОД В ШТОЛЬНЮ ЗАНОВО (26 сентября 2026; владелец: «вход в туннеле
	-- подфиксить»): подкосы стояли зеркально — поднимались НАРУЖУ и читались
	-- сердитыми бровями. Теперь подкос идёт от стойки ВВЕРХ К СЕРЕДИНЕ,
	-- портал обложен аркой из валунов, проём уходит в темноту тремя слоями,
	-- у входа табличка, фонарь, кирка и рассыпанная руда.
	local rock, rockD = th.stone, th.dark
	for i = 0, 10 do
		local a = rad(180 - i * 18)
		local d = rng:NextNumber(6, 8.5)
		blob(m, "ArchRock", V3(d, d * 0.9, 7), f * CFrame.new(math.cos(a) * 17, 13 + math.sin(a) * 17, 3.6)
			* CFrame.Angles(0, 0, a), i % 2 == 0 and rock or rockD)
	end
	for k = -1, 1, 2 do
		blob(m, "ArchRock", V3(9, 11, 8), f * CFrame.new(k * 17.5, 5.5, 3.6), rockD)
	end
	-- темнота в три слоя, каждый глубже и темнее
	mk(m, "Dark", V3(21, 25, 1), f * CFrame.new(0, 12.5, 1.2), C(30, 34, 50))
	mk(m, "Dark", V3(17, 21, 1), f * CFrame.new(0, 10.5, 0.2), C(18, 20, 30))
	mk(m, "Dark", V3(12, 16, 1), f * CFrame.new(0, 8, -0.8), C(8, 8, 14))
	blob(m, "DeepGlow", V3(5, 3, 1), f * CFrame.new(0, 3, -0.3), th.glow, { mat = NEON, alpha = 0.35 })
	-- деревянная крепь: стойки, верхняк, подкосы к середине
	mk(m, "Frame", V3(28, 3.4, 4.4), f * CFrame.new(0, 24, 5), th.wood)
	for k = -1, 1, 2 do
		mk(m, "Post", V3(3.6, 22.4, 4.4), f * CFrame.new(k * 12, 11.2, 5), th.wood)
		mk(m, "PostFoot", V3(4.6, 1.6, 5.2), f * CFrame.new(k * 12, 0.8, 5), rockD)
		mk(m, "Brace", V3(6.2, 1.6, 3.2), f * CFrame.new(k * 8.2, 20.2, 5.4) * CFrame.Angles(0, 0, rad(-k * 45)), th.wood)
		for i = 1, 3 do
			blob(m, "Nail", V3(0.6, 0.6, 0.4), f * CFrame.new(k * 12, 4 + i * 5.5, 7.3), th.dark)
		end
	end
	mk(m, "Sign", V3(10, 3.4, 0.8), f * CFrame.new(0, 27.6, 6.6) * CFrame.Angles(0, 0, rad(-3)), th.wood:Lerp(C(255, 255, 255), 0.15))
	for k = -1, 1, 2 do
		mk(m, "SignChain", V3(0.3, 1.8, 0.3), f * CFrame.new(k * 3.6, 26.4, 6.4), th.dark)
	end
	cylZ(m, "SignGem", 1.8, 0.5, f * CFrame.new(0, 27.6, 7.1), th.accent, { mat = NEON, alpha = 0.2 })
	-- кирка у стойки
	mk(m, "PickHandle", V3(0.7, 7, 0.7), f * CFrame.new(15.4, 3.6, 8) * CFrame.Angles(0, 0, rad(12)), th.wood)
	mk(m, "PickHead", V3(5, 0.9, 0.9), f * CFrame.new(14.7, 7, 8) * CFrame.Angles(0, 0, rad(12)), C(150, 156, 170))
	-- рельсы из штольни в коридор
	for i = 1, 9 do
		mk(m, "Sleeper", V3(11, 0.8, 2.2), f * CFrame.new(0, 0.6, 6 + i * 4), th.wood)
	end
	for k = -1, 1, 2 do
		mk(m, "Rail", V3(0.9, 0.9, 38), f * CFrame.new(k * 3.6, 1.4, 24), th.dark)
	end
	-- вагонетка с самоцветами
	local cart = f * CFrame.new(0, 0, 30)
	mk(m, "Cart", V3(11, 7, 9), cart * CFrame.new(0, 5.4, 0), th.dark)
	-- ВНУТРЕННИЙ КОРОБ ВЫШЕ БОРТА НА 0.2 (22 сентября 2026, владелец:
	-- «в тележке второй кубик… накладывается друг на друга и лагает»):
	-- верх у обоих был на 8.9 — две грани в одной плоскости мерцали
	mk(m, "CartIn", V3(9, 5, 7.4), cart * CFrame.new(0, 6.6, 0), C(46, 52, 70))
	for _ = 1, 5 do
		blob(m, "Gem", V3(3.4, 3, 3), cart * CFrame.new(rng:NextNumber(-3, 3), 8.4, rng:NextNumber(-2.4, 2.4)),
			({ th.accent, th.glow, C(196, 150, 255) })[rng:NextInteger(1, 3)], { mat = NEON, alpha = 0.15 })
	end
	for k = -1, 1, 2 do
		for e = -1, 1, 2 do
			cylZ(m, "Wheel", 3.4, 1.2, cart * CFrame.new(k * 4.4, 2.4, e * 3), th.dark)
		end
	end
	-- ДРУЗЫ У ВХОДА ВМЕСТО ЖЕОД (владелец: «два кристалла возле входа
	-- пофиксить» — расколотые половины с земли читались шарами). Каменная
	-- подошва и пучок шестигранных призм (три блока по 60° + клин-макушка),
	-- от высокой в середине к низким по краю, наклон наружу.
	local function prism(cf, r, len, col)
		for q = 0, 2 do
			mk(m, "Prism", V3(r * 1.73, len, r), cf * CFrame.new(0, len / 2, 0) * CFrame.Angles(0, rad(q * 60), 0), col, { alpha = 0.08 })
		end
		pyramid(m, "PrismTip", r * 1.7, r * 1.5, cf * CFrame.new(0, len + r * 0.75, 0), col)
		mk(m, "PrismGlint", V3(0.3, len * 0.8, 0.3), cf * CFrame.new(r * 0.5, len * 0.5, r * 0.75), C(240, 252, 255), { mat = NEON, alpha = 0.3 })
	end
	for k = -1, 1, 2 do
		local g = f * CFrame.new(k * 28, 0, 13)
		blob(m, "ClusterBase", V3(16, 5, 12), g * CFrame.new(0, 1.2, 0), rockD)
		blob(m, "ClusterBase", V3(9, 3.4, 8), g * CFrame.new(k * 5, 1.6, 3), rock)
		local cols = { th.accent, th.glow, C(196, 150, 255) }
		local set = { { 0, 0, 3.0, 17, 0 }, { -3.6, 1.2, 2.2, 11, -18 }, { 3.6, -0.8, 2.2, 12, 20 },
			{ -1.6, 3.6, 1.6, 8, -10 }, { 2.4, 3.4, 1.5, 7, 16 }, { -5.4, -1.6, 1.4, 6, -30 }, { 5.6, 1.8, 1.3, 5.5, 32 } }
		for i, c in ipairs(set) do
			local cf = g * CFrame.new(c[1], 2.2, c[2]) * CFrame.Angles(rad(c[2] * 3), 0, rad(-c[5]))
			prism(cf, c[3], c[4], cols[(i % 3) + 1])
		end
		blob(m, "ClusterGlow", V3(8, 1, 6), g * CFrame.new(0, 3.2, 1.5), th.glow, { mat = NEON, alpha = 0.55 })
	end
	-- фонарь-клетка у входа
	lantern(m, f * CFrame.new(16, 16, 6), 1.4, th.dark, th.glow)
end

-- КУЗНЯ ВУЛКАНА: ворота, лавопад, наковальня
LAND.volcano = function(m, f, rng, th)
	mk(m, "Podium", V3(46, 4, 26), f * CFrame.new(0, 2, 11), th.dark)
	for k = -1, 1, 2 do
		mk(m, "Pylon", V3(10, 34, 10), f * CFrame.new(k * 17, 21, 8), th.stone)
		-- КОЛПАК НИЖЕ ПЕРЕКЛАДИНЫ И У́ЖЕ ЕЁ (22 сентября 2026, владелец
		-- по кадру: «блок в блоке и друг на друга накладывается»): при
		-- y 39 и ширине 12 он сидел ВНУТРИ перекладины, а боковые грани
		-- совпадали с её торцами — отсюда тёмные полосы по краю крыши
		mk(m, "PylonTop", V3(11.6, 2.6, 11.6), f * CFrame.new(k * 17, 36.6, 8), th.dark)
		mk(m, "Seam", V3(1.6, 24, 0.8), f * CFrame.new(k * 17, 20, 13.2), th.accent, { mat = NEON })
		-- чаша огня
		cylY(m, "Bowl", 8, 3, f * CFrame.new(k * 17, 42, 8), th.dark)
		cylY(m, "Fire", 6.4, 3.4, f * CFrame.new(k * 17, 44.4, 8), th.accent, { mat = NEON, alpha = 0.1 })
		for i = 1, 3 do
			wedge(m, "Flame", V3(4, 7, 3.4), f * CFrame.new(k * 17 + (i - 2) * 2.4, 48, 8) * CFrame.Angles(0, rad(i * 50), 0),
				C(255, 186, 60), { mat = NEON, alpha = 0.15 })
		end
	end
	mk(m, "Lintel", V3(48, 6, 12.6), f * CFrame.new(0, 41, 8), th.stone)
	mk(m, "Dark", V3(22, 30, 3), f * CFrame.new(0, 19, 4), C(22, 16, 18))
	-- ЛАВОПАД И ОЗЕРО ПОДРОБНЕЕ (26 сентября 2026; владелец: «заднюю часть,
	-- где лава стекает, пофиксить и снизу, куда стекает, больше деталей»):
	-- губа из камней наверху, поток слоями разной ширины и яркости,
	-- застывающая корка по краям, у подножия вспененный всплеск; озеро
	-- в кольце валунов с плавающими плитами корки, пузырями и углями.
	local lava, hot, crust = th.accent, C(255, 196, 90), C(58, 42, 40)
	for i = -3, 3 do
		blob(m, "FallLip", V3(4.4, 3, 4), f * CFrame.new(i * 3.2, 33.2 + (i % 2) * 0.6, 5.6), (i % 2 == 0) and th.stone or th.dark)
	end
	mk(m, "Fall", V3(12, 27, 1.2), f * CFrame.new(0, 19, 5.4), lava, { mat = NEON, alpha = 0.05 })
	mk(m, "Fall2", V3(6, 27, 1.2), f * CFrame.new(-1, 19, 6.3), hot, { mat = NEON, alpha = 0.1 })
	for i = 1, 5 do
		mk(m, "FallStreak", V3(0.7, rng:NextNumber(10, 22), 0.5), f * CFrame.new(rng:NextNumber(-5, 5), rng:NextNumber(14, 22), 7.1), C(255, 236, 170), { mat = NEON })
	end
	-- корка по краям потока — рваные сколы (блоки под разными углами),
	-- а не бусины: ряд одинаковых эллипсоидов читался чётками
	for k = -1, 1, 2 do
		for i = 0, 2 do
			mk(m, "FallCrust", V3(rng:NextNumber(1.6, 2.6), rng:NextNumber(3.4, 6), 1.4),
				f * CFrame.new(k * rng:NextNumber(5.8, 6.6), 9 + i * 7 + rng:NextNumber(-1, 1), 6.1) * CFrame.Angles(0, 0, rad(rng:NextNumber(-25, 25))), crust)
		end
	end
	for i = 1, 6 do
		blob(m, "Splash", V3(rng:NextNumber(2.4, 3.6), rng:NextNumber(1.6, 2.6), 2.4), f * CFrame.new(rng:NextNumber(-6, 6), 5.2, 8 + rng:NextNumber(-0.5, 1.5)), hot, { mat = NEON })
	end
	-- озеро: тёмное дно, лава, светлое ядро, кольцо валунов, корка, пузыри
	cylY(m, "PoolBed", 25, 2.2, f * CFrame.new(0, 3.9, 14), th.dark)
	cylY(m, "Pool", 22, 1.2, f * CFrame.new(0, 4.9, 14), lava, { mat = NEON })
	cylY(m, "PoolCore", 12, 1.3, f * CFrame.new(-1, 5.0, 12.5), hot, { mat = NEON })
	-- обод из рваного базальта: сколы-блоки вперемешку с плоскими комьями,
	-- цвет камня стены (чёрные шары читались бусами)
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local d = rng:NextNumber(2.4, 3.6)
		local cf = f * CFrame.new(math.cos(a) * 12.3, 5.0, 14 + math.sin(a) * 12.3) * CFrame.Angles(rad(rng:NextNumber(-12, 12)), -a + rng:NextNumber(-0.4, 0.4), rad(rng:NextNumber(-12, 12)))
		if i % 2 == 0 then
			mk(m, "PoolRock", V3(d * 1.4, d * 0.8, d), cf, th.stone)
		else
			blob(m, "PoolRock", V3(d * 1.5, d * 0.6, d * 1.1), cf, th.stone:Lerp(th.dark, 0.4))
		end
	end
	for i = 1, 5 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(3, 8)
		blob(m, "PoolCrust", V3(rng:NextNumber(2.4, 4), 0.6, rng:NextNumber(1.8, 3)), f * CFrame.new(math.cos(a) * r, 5.7, 14 + math.sin(a) * r) * CFrame.Angles(0, a, 0), crust)
	end
	for i = 1, 6 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(1, 9)
		blob(m, "Bubble", V3(1.2, 0.9, 1.2), f * CFrame.new(math.cos(a) * r, 5.8, 14 + math.sin(a) * r), hot, { mat = NEON })
	end
	do
		local ea = Instance.new("Attachment")
		ea.Name = "PoolEmbers"
		ea.Parent = mk(m, "PoolEmit", V3(16, 0.2, 16), f * CFrame.new(0, 5.8, 14), lava, { alpha = 1 })
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/explosion01_core_main.dds"
		pe.Color = ColorSequence.new(C(255, 190, 80), C(200, 60, 20))
		pe.LightEmission, pe.LightInfluence = 1, 0
		pe.Rate = 8
		pe.Lifetime = NumberRange.new(1.2, 2.2)
		pe.Speed = NumberRange.new(4, 9)
		pe.SpreadAngle = Vector2.new(30, 30)
		pe.Size = NumberSequence.new(0.9, 0.2)
		pe.Acceleration = V3(0, -6, 0)
		pe.Parent = ea.Parent
		ea:Destroy()
	end
	-- КУЗНЯ ЧИТАЕМАЯ (22 сентября 2026, владелец: «подредактируй декорацию
	-- на лаве, непонятно что это»): наковальня на колоде, молот, ГОРН
	-- с трубой и углями, меха, стойка с клинками, ковш с лавой, заготовки
	local an = f * CFrame.new(-26, 0, 20)
	mk(m, "Stump", V3(8, 6, 8), an * CFrame.new(0, 3, 0), th.wood)
	for i = 1, 3 do
		cylY(m, "StumpRing", 8.4, 0.6, an * CFrame.new(0, i * 1.6, 0), th.dark)
	end
	mk(m, "Anvil", V3(11, 3.4, 5), an * CFrame.new(0, 7.7, 0), th.stone)
	mk(m, "AnvilWaist", V3(5, 2, 4), an * CFrame.new(0, 5.6, 0), th.stone)
	wedge(m, "AnvilHorn", V3(4, 3, 5), an * CFrame.new(7, 7.7, 0) * CFrame.Angles(0, rad(90), 0), th.stone)
	mk(m, "Blade", V3(6, 1, 2.6), an * CFrame.new(-1.4, 9.6, 0), C(255, 170, 70), { mat = NEON, alpha = 0.15 })
	mk(m, "Hammer", V3(1.4, 9, 1.4), an * CFrame.new(-4.4, 11, 2) * CFrame.Angles(rad(22), 0, rad(18)), th.wood)
	mk(m, "HammerHead", V3(4.4, 3.4, 3.4), an * CFrame.new(-6, 15, 3.4), th.dark)
	-- горн: каменный короб с углями, вытяжка и труба
	local fg = f * CFrame.new(-26, 0, 8)
	mk(m, "Forge", V3(16, 8, 12), fg * CFrame.new(0, 4, 0), th.stone)
	mk(m, "ForgeMouth", V3(11, 4.4, 2), fg * CFrame.new(0, 5.4, 6.2), C(24, 18, 20))
	mk(m, "Coals", V3(10, 2, 8), fg * CFrame.new(0, 8.4, 0), C(255, 140, 50), { mat = NEON, alpha = 0.1 })
	for i = 1, 4 do
		blob(m, "Coal", V3(2.6, 1.6, 2.4), fg * CFrame.new((i - 2.5) * 3, 9.4, rng:NextNumber(-2.4, 2.4)), C(60, 40, 40))
	end
	wedge(m, "Hood", V3(17, 7, 13), fg * CFrame.new(0, 12.4, 0) * CFrame.Angles(rad(180), 0, 0), th.dark)
	mk(m, "Chimney", V3(6, 22, 6), fg * CFrame.new(0, 26, -1), th.dark)
	mk(m, "ChimneyCap", V3(8, 1.6, 8), fg * CFrame.new(0, 37.4, -1), th.stone)
	for i = 1, 3 do
		blob(m, "Smoke", V3(5 + i, 4 + i, 5 + i), fg * CFrame.new(i * 0.8, 40 + i * 5, -1),
			C(70, 62, 70), { alpha = 0.35 + i * 0.14 })
	end
	-- меха у горна
	mk(m, "BellowBoard", V3(3, 9, 8), fg * CFrame.new(-10.4, 8, 0), th.wood)
	wedge(m, "Bellow", V3(6, 6, 8), fg * CFrame.new(-13.4, 8, 0) * CFrame.Angles(0, rad(-90), 0), C(122, 78, 54))
	mk(m, "Nozzle", V3(5, 1.4, 1.4), fg * CFrame.new(-7, 6.4, 0), th.dark)
	-- стойка с клинками и ведро
	-- стойка стоит РЯДОМ с подиумом, а не в нём: на x −8, z 22 её ноги
	-- тонули в плите 46×4×26, и клинки торчали сквозь камень
	local rk = f * CFrame.new(-33, 0, 26)
	mk(m, "RackFoot", V3(9, 1.6, 4), rk * CFrame.new(0, 0.8, 0), th.wood)
	mk(m, "RackBar", V3(9, 1, 1), rk * CFrame.new(0, 7.4, 0), th.wood)
	for i = -1, 1 do
		mk(m, "RackPost", V3(1, 8, 1), rk * CFrame.new(i * 4, 4, 0), th.wood)
		mk(m, "Sword", V3(1.2, 9, 0.6), rk * CFrame.new(i * 2.2, 5.4, 1.2)
			* CFrame.Angles(0, 0, rad(i * 6)), th.stone)
	end
	cylY(m, "Bucket", 5, 5, rk * CFrame.new(7, 2.5, 2), th.dark)
	cylY(m, "Water", 4.2, 0.5, rk * CFrame.new(7, 5, 2), C(90, 130, 160), { alpha = 0.25 })
	for i = 1, 3 do
		blob(m, "Ore", V3(3.4, 2.6, 3), an * CFrame.new(3.4 + i * 2.2, 1.4, 4.4), th.accent, { mat = NEON, alpha = 0.3 })
	end
	-- знамёна на пилонах
	for k = -1, 1, 2 do
		banner(m, f * CFrame.new(k * 17, 34, 13.6), 7, 14, th.cloth, th.dark, th.emblem)
	end
	-- ВОРОТА КУЗНИ ПОДРОБНЕЕ (26 сентября 2026; владелец: «больше деталей
	-- в лаве этим большим структурам»). Пилоны — кладка рядами с железными
	-- поясами на заклёпках и шипами, над проёмом ЧЕРЕП ДРАКОНА с рогами
	-- и светящимися глазами, с перекладины свисают цепи, из-под неё капает
	-- лава, по подиуму бегут лавовые жёлобы, у подножия обсидиан.
	local iron, gold = C(58, 54, 60), C(236, 170, 70)
	for k = -1, 1, 2 do
		local x = k * 17
		for r = 0, 4 do
			mk(m, "Course", V3(10.4, 0.5, 10.4), f * CFrame.new(x, 8 + r * 6, 8), th.dark)
		end
		for _, yy in ipairs({ 11, 27 }) do
			mk(m, "IronBand", V3(10.8, 1.6, 10.8), f * CFrame.new(x, yy, 8), iron)
			for q = -1, 1 do
				blob(m, "Rivet", V3(0.8, 0.8, 0.6), f * CFrame.new(x + q * 3.4, yy, 13.5), gold)
			end
			for e = -1, 1, 2 do
				wedge(m, "Spike", V3(1.2, 2.6, 1.6), f * CFrame.new(x + e * 5.7, yy + 1.9, 8) * CFrame.Angles(0, rad(e * 90), 0), iron)
			end
		end
		-- угловые шипы на колпаке
		for e = -1, 1, 2 do
			for g = -1, 1, 2 do
				mk(m, "HornSpike", V3(1.2, 3.4, 1.2), f * CFrame.new(x + e * 5.2, 39.4, 8 + g * 5.2) * CFrame.Angles(rad(g * 14), 0, rad(-e * 14)), iron)
			end
		end
		-- обсидиан у подножия
		for i = 1, 3 do
			mk(m, "Obsidian", V3(2.2, 4 + i * 1.6, 2.2), f * CFrame.new(x + k * (5 + i * 1.6), 4 + i * 0.8, 17 - i * 1.5)
				* CFrame.Angles(rad(rng:NextNumber(-12, 12)), rad(i * 30), rad(k * -14)), C(34, 28, 42))
		end
	end
	-- ГОЛОВА ДРАКОНА НАД ПРОЁМОМ (владелец: «почини лицо дракона на вратах»):
	-- прежний череп был шаром с глазами и зубами — читался мультяшным
	-- черепом. Теперь голова смотрит в коридор: вытянутая морда с ноздрями,
	-- надбровные гребни, горящие глаза в глазницах, нижняя челюсть
	-- приоткрыта, клыки в два ряда, рога ДВУМЯ звеньями назад и вверх,
	-- шипы по щекам и гребень по затылку.
	local bone, boneD, hornC = C(66, 56, 62), C(46, 38, 44), C(210, 190, 160)
	local sk = f * CFrame.new(0, 39.5, 12.6)
	blob(m, "Head", V3(10, 7, 8), sk, bone)
	blob(m, "Snout", V3(6.4, 4.2, 8), sk * CFrame.new(0, -1.2, 5.6), bone)
	blob(m, "Nose", V3(5, 2.6, 3), sk * CFrame.new(0, -0.6, 9.2), boneD)
	for e = -1, 1, 2 do
		blob(m, "Nostril", V3(1.1, 0.8, 0.6), sk * CFrame.new(e * 1.3, -0.1, 10.6), C(255, 120, 40), { mat = NEON })
		-- надбровный гребень клином вперёд
		mk(m, "Brow", V3(3.6, 1.4, 3), sk * CFrame.new(e * 2.6, 2.4, 3.2) * CFrame.Angles(rad(-12), rad(e * -14), rad(e * -10)), boneD)
		blob(m, "EyeSocket", V3(2.6, 1.8, 1), sk * CFrame.new(e * 2.6, 1.0, 3.9), C(20, 12, 14))
		blob(m, "Eye", V3(1.6, 1.0, 0.6), sk * CFrame.new(e * 2.6, 1.0, 4.3), C(255, 170, 40), { mat = NEON })
		mk(m, "Pupil", V3(0.3, 0.9, 0.3), sk * CFrame.new(e * 2.6, 1.0, 4.6), C(40, 10, 10))
		-- рога: основание назад-вверх, кончик загнут вверх
		local r0 = sk * CFrame.new(e * 3.4, 3, -1.6) * CFrame.Angles(rad(-40), rad(e * 18), 0)
		mk(m, "Horn", V3(2, 6, 2), r0 * CFrame.new(0, 3, 0), hornC)
		local r1 = r0 * CFrame.new(0, 6, 0) * CFrame.Angles(rad(35), 0, 0)
		mk(m, "HornTip", V3(1.3, 4.4, 1.3), r1 * CFrame.new(0, 2.2, 0), hornC:Lerp(C(255, 255, 255), 0.2))
		for q = 0, 2 do
			cylY(m, "HornRing", 2.3 - q * 0.2, 0.35, r0 * CFrame.new(0, 1 + q * 1.6, 0), hornC:Lerp(C(0, 0, 0), 0.25))
		end
		-- щёчные шипы веером
		for q = 0, 2 do
			mk(m, "CheekSpike", V3(0.8, 3.2 - q * 0.6, 0.8), sk * CFrame.new(e * 4.8, -1 + q * 1.2, 1 - q * 1.2) * CFrame.Angles(0, 0, rad(e * -(60 + q * 12))), boneD)
		end
		-- клыки верхней челюсти и нижней
		for t = 0, 3 do
			wedge(m, "Fang", V3(0.7, 1.6, 0.8), sk * CFrame.new(e * (0.8 + t * 0.7), -3.6, 8.6 - t * 1.4) * CFrame.Angles(rad(180), 0, 0), C(250, 244, 226))
			wedge(m, "LowFang", V3(0.6, 1.3, 0.7), sk * CFrame.new(e * (0.8 + t * 0.7), -4.6, 7.8 - t * 1.4), C(250, 244, 226))
		end
	end
	-- нижняя челюсть приоткрыта, внутри жар
	blob(m, "Jaw", V3(5.6, 1.6, 7.4), sk * CFrame.new(0, -5.2, 4.6) * CFrame.Angles(rad(8), 0, 0), boneD)
	blob(m, "Maw", V3(4.2, 1.2, 5), sk * CFrame.new(0, -4.1, 5.8), C(255, 110, 30), { mat = NEON })
	-- гребень по затылку
	for q = 0, 3 do
		wedge(m, "Crest", V3(0.8, 3 - q * 0.4, 2.4), sk * CFrame.new(0, 3.6 - q * 0.5, -1.8 - q * 1.8) * CFrame.Angles(0, math.pi, 0), boneD)
	end
	-- цепи с перекладины: звенья поочерёдно повёрнуты на 90°
	for k = -1, 1, 2 do
		for i = 0, 5 do
			local c = f * CFrame.new(k * 8, 36.4 - i * 1.8, 14.8) * CFrame.Angles(0, (i % 2) * math.pi / 2, 0)
			mk(m, "ChainLink", V3(1.2, 2.2, 0.4), c, iron)
		end
		blob(m, "ChainWeight", V3(2.2, 2.2, 2.2), f * CFrame.new(k * 8, 25, 14.8), iron)
	end
	-- капли лавы с перекладины
	for i = -2, 2 do
		blob(m, "Drip", V3(1.1, 2.4, 1.1), f * CFrame.new(i * 3.6 + 1, 36.4 - (i % 2) * 1.4, 12.2), C(255, 150, 50), { mat = NEON })
	end
	-- лавовые жёлобы по подиуму к чаше
	for k = -1, 1, 2 do
		mk(m, "Channel", V3(2.2, 0.5, 11), f * CFrame.new(k * 9, 4.3, 17) * CFrame.Angles(0, rad(k * -30), 0), C(40, 32, 36))
		mk(m, "ChannelLava", V3(1.3, 0.5, 10.6), f * CFrame.new(k * 9, 4.45, 17) * CFrame.Angles(0, rad(k * -30), 0), th.accent, { mat = NEON })
	end
end

-- ШЛЮЗ СТАНЦИИ: кольцо-дверь, тарелка, антенны
LAND.cosmos = function(m, f, _rng, th)
	mk(m, "Pad", V3(44, 3, 26), f * CFrame.new(0, 1.5, 12), th.dark)
	for i = 1, 5 do
		mk(m, "PadLight", V3(3.4, 0.6, 3.4), f * CFrame.new((i - 3) * 9, 3.45, 20), th.glow, { mat = NEON, alpha = 0.2 })
	end
	mk(m, "Hull", V3(38, 32, 10), f * CFrame.new(0, 17, 6), th.stone)
	mk(m, "HullEdge", V3(41, 3, 11), f * CFrame.new(0, 33, 6), th.dark)
	-- круглая дверь
	-- СЛОИ ДВЕРИ НЕ ПЕРЕСЕКАЮТСЯ: кольцо 9.9…13.3, диафрагма перед ним,
	-- лопасти перед диафрагмой, свечение впереди всех (владелец: «в космосе
	-- багаются детали построек — чтобы не друг в друге и не мерцали»)
	cylZ(m, "Ring", 22, 3.4, f * CFrame.new(0, 15, 11.6), th.dark)
	-- ДИАФРАГМА КРУТИТСЯ: своя модель Rotor, вращает клиент (Life)
	local rot = Instance.new("Model")
	rot.Name = "Rotor"
	rot.Parent = m
	local iris = cylZ(rot, "Iris", 18, 1.2, f * CFrame.new(0, 15, 13.9), C(30, 34, 52))
	for i = 0, 5 do
		local a = rad(i * 60)
		mk(rot, "Blade", V3(7, 1.6, 1), f * CFrame.new(math.cos(a) * 5, 15 + math.sin(a) * 5, 15.0)
			* CFrame.Angles(0, 0, a), th.stone)
		mk(rot, "BladeEdge", V3(7, 0.5, 0.9), f * CFrame.new(math.cos(a) * 5, 15 + math.sin(a) * 5, 15.4)
			* CFrame.Angles(0, 0, a), th.accent, { mat = NEON, alpha = 0.3 })
	end
	rot.PrimaryPart = iris
	rot:SetAttribute("HasHub", true)
	cylZ(m, "Glow", 8, 0.6, f * CFrame.new(0, 15, 16.2), th.accent, { mat = NEON, alpha = 0.25 })
	for k = -1, 1, 2 do
		-- ПОЛОСА В РАМЕ ПЛАВНИКА (22 сентября 2026, владелец: «и тут две
		-- фиксани»): плавник наклонён на 6°, а полоса стояла прямо и на
		-- своей координате — торчала мимо грани и висела в воздухе
		local fin = f * CFrame.new(k * 21, 13, 8) * CFrame.Angles(0, 0, rad(k * 6))
		mk(m, "Fin", V3(3.4, 22, 9), fin, th.dark)
		mk(m, "FinLight", V3(1.2, 16, 1.2), fin * CFrame.new(0, 0, 4.3), th.accent, { mat = NEON })
	end
	-- тарелка на мачте
	mk(m, "Mast", V3(2.4, 20, 2.4), f * CFrame.new(-13, 42, 8), th.dark)
	cylY(m, "Dish", 20, 2, f * CFrame.new(-13, 52, 12) * CFrame.Angles(rad(40), 0, 0), th.stone)
	cylY(m, "DishIn", 15, 0.8, f * CFrame.new(-13, 53.2, 13.5) * CFrame.Angles(rad(40), 0, 0), th.dark)
	mk(m, "Feed", V3(1.2, 6, 1.2), f * CFrame.new(-13, 56, 15) * CFrame.Angles(rad(40), 0, 0), th.dark)
	blob(m, "FeedTip", V3(2.4, 2.4, 2.4), f * CFrame.new(-13, 58, 17), th.glow, { mat = NEON })
	-- планета на кронштейне (её крутит клиент по имени Planet)
	local pl = Instance.new("Model")
	pl.Name = "Planet"
	pl.Parent = m
	mk(pl, "Arm", V3(1.6, 12, 1.6), f * CFrame.new(15, 42, 8), th.dark)
	local core = blob(pl, "Body", V3(13, 13, 13), f * CFrame.new(15, 52, 10), th.accent)
	blob(pl, "Band", V3(13.2, 2.6, 13.2), f * CFrame.new(15, 53.6, 10), th.dark)
	-- кольцо ШИРЕ шара и тоньше: диск, режущий шар пополам, мерцал по кромке
	for i = 1, 2 do
		cylY(pl, "Ring", 22 + i * 4, 0.5, f * CFrame.new(15, 52, 10) * CFrame.Angles(rad(18), 0, rad(14)), th.glow,
			{ mat = NEON, alpha = 0.35 + i * 0.12 })
	end
	pl.PrimaryPart = core
	pl:SetAttribute("HasHub", true)
	-- ШЛЮЗ СТАНЦИИ ПОДРОБНЕЕ (26 сентября 2026; владелец: «больше деталей
	-- большим декорациям в космосе — очень редкая и дальняя локация»):
	-- обшивка панелями со швами и заклёпками, иллюминаторы в рамках,
	-- трубы и вентили по корпусу, решётки вентиляции, предупреждающие
	-- полосы у двери, огни на плавниках, у подножия бочки топлива, ящики
	-- и маленький ровер, по краю площадки посадочные огни; у планеты
	-- кратеры, полярная шапка и луна, у тарелки решётка и растяжки.
	local plate, seam, warn = th.stone:Lerp(C(255, 255, 255), 0.08), th.dark, C(250, 206, 70)
	for _, x in ipairs({ -15.5, 15.5 }) do
		for r = 0, 3 do
			mk(m, "Panel", V3(6, 6.4, 0.3), f * CFrame.new(x, 5 + r * 7, 11.15), plate)
			for e = -1, 1, 2 do
				blob(m, "Rivet", V3(0.5, 0.5, 0.3), f * CFrame.new(x + e * 2.5, 5 + r * 7 + 2.7, 11.35), seam)
				blob(m, "Rivet", V3(0.5, 0.5, 0.3), f * CFrame.new(x + e * 2.5, 5 + r * 7 - 2.7, 11.35), seam)
			end
		end
	end
	for i = -1, 1 do
		local c = f * CFrame.new(i * 9, 29.2, 11.2)
		cylZ(m, "PortRim", 4.4, 0.5, c, seam)
		cylZ(m, "Port", 3.2, 0.6, c * CFrame.new(0, 0, 0.1), th.glow, { mat = NEON, alpha = 0.2 })
		mk(m, "PortBar", V3(3.2, 0.3, 0.3), c * CFrame.new(0, 0, 0.45), seam)
	end
	-- предупреждающие полосы по кругу двери: клинья жёлтого и чёрного
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		mk(m, "Hazard", V3(1.6, 3.4, 0.3), f * CFrame.new(math.cos(a) * 12.4, 15 + math.sin(a) * 12.4, 11.25) * CFrame.Angles(0, 0, a - rad(90)), i % 2 == 0 and warn or C(34, 34, 40))
	end
	-- трубы по корпусу с фланцами и вентилем
	for _, x in ipairs({ -9.6, 9.6 }) do
		cylY(m, "Pipe", 1.4, 30, f * CFrame.new(x * 1.9, 17, 11.8), C(150, 156, 176))
		for r = 0, 3 do
			cylY(m, "Flange", 2, 0.5, f * CFrame.new(x * 1.9, 5 + r * 8, 11.8), seam)
		end
	end
	cylZ(m, "Valve", 2.6, 0.5, f * CFrame.new(-18.2, 21, 12.8), C(220, 60, 60))
	for q = 0, 3 do
		mk(m, "ValveSpoke", V3(2.4, 0.3, 0.3), f * CFrame.new(-18.2, 21, 12.9) * CFrame.Angles(0, 0, rad(q * 45)), C(220, 60, 60))
	end
	-- решётки вентиляции над плавниками
	for k = -1, 1, 2 do
		mk(m, "Vent", V3(5, 3.4, 0.3), f * CFrame.new(k * 15.5, 31, 11.2), seam)
		for r = 0, 3 do
			mk(m, "VentSlat", V3(4.6, 0.3, 0.3), f * CFrame.new(k * 15.5, 29.9 + r * 0.8, 11.4), plate)
		end
		-- мигалки на плавниках
		blob(m, "FinBeacon", V3(1.6, 1.6, 1.6), f * CFrame.new(k * 21.9, 25, 8), C(255, 80, 80), { mat = NEON })
	end
	-- посадочные огни по краю площадки
	for i = 0, 8 do
		local x = -20 + i * 5
		cylY(m, "PadLamp", 1.2, 0.6, f * CFrame.new(x, 3.3, 24.6), (i % 2 == 0) and C(120, 220, 255) or C(255, 150, 90), { mat = NEON })
	end
	mk(m, "PadStripe", V3(40, 0.2, 1), f * CFrame.new(0, 3.1, 22.6), warn)
	-- бочки топлива и ящики
	for i = 0, 2 do
		local c = f * CFrame.new(-26 + i * 3.4, 3 + 2.4, 18 + (i % 2) * 2)
		cylY(m, "Tank", 3, 4.8, c, C(200, 206, 226))
		cylY(m, "TankBand", 3.2, 0.6, c * CFrame.new(0, 1.2, 0), warn)
		cylY(m, "TankCap", 1.2, 0.6, c * CFrame.new(0, 2.7, 0), seam)
	end
	for i = 0, 1 do
		local c = f * CFrame.new(24 + i * 1.2, 3 + 1.8 + i * 3.6, 18 - i)
		mk(m, "Crate", V3(3.6, 3.6, 3.6), c, C(150, 156, 176))
		mk(m, "CrateStripe", V3(3.7, 0.6, 3.7), c, warn)
	end
	-- ровер: корпус, шесть колёс, мачта с камерой
	local rv = f * CFrame.new(26, 3, 24)
	mk(m, "RoverBody", V3(6, 2, 3.6), rv * CFrame.new(0, 2.4, 0), C(236, 236, 242))
	for k = -1, 1 do
		for e = -1, 1, 2 do
			cylZ(m, "RoverWheel", 1.6, 0.8, rv * CFrame.new(k * 2.2, 0.8, e * 2.1), seam)
		end
	end
	mk(m, "RoverMast", V3(0.4, 3, 0.4), rv * CFrame.new(1.8, 4.9, 0), seam)
	mk(m, "RoverCam", V3(1.4, 0.9, 0.9), rv * CFrame.new(1.8, 6.6, 0.3), plate)
	blob(m, "RoverEye", V3(0.5, 0.5, 0.3), rv * CFrame.new(1.8, 6.6, 0.8), th.glow, { mat = NEON })
	mk(m, "RoverPanel", V3(5, 0.2, 3), rv * CFrame.new(-0.6, 3.6, 0) * CFrame.Angles(0, 0, rad(10)), C(60, 90, 180))
	-- тарелка: растяжки и опорная решётка
	for k = -1, 1, 2 do
		limb(m, "Strut", f, V3(-13 + k * 5, 33, 6), V3(-13, 46, 8), 0.6, th.dark)
	end
	-- планета: кратеры, шапка, луна на спутнике
	for i = 1, 4 do
		local a = i * 1.5
		local dir = Vector3.new(math.cos(a), math.sin(a * 0.7) * 0.6, math.sin(a)).Unit
		local c = f * CFrame.new(V3(15, 52, 10) + dir * 6.3)
		blob(pl, "Crater", V3(2.6, 2.6, 0.8), CFrame.lookAt(c.Position, c.Position + (c.Position - (f * CFrame.new(15, 52, 10)).Position)), th.accent:Lerp(C(0, 0, 0), 0.25))
	end
	blob(pl, "PolarCap", V3(8, 2.4, 8), f * CFrame.new(15, 57.8, 10), C(236, 244, 255))
	blob(pl, "Moon", V3(3.4, 3.4, 3.4), f * CFrame.new(33, 55, 10), C(200, 200, 214))
	blob(pl, "MoonCrater", V3(1.2, 1.2, 0.5), f * CFrame.new(33, 55.4, 11.6), C(150, 150, 170))
end

-- АНГЕЛ У ВОРОТ НЕБА (22 сентября 2026; владелец: «убери палку возле
-- ангела и детальней его, и у другого тоже»). Палкой был `Sword` — брус
-- 1.6×14 перед грудью, ни к чему не привязанный: с земли читался жердью,
-- воткнутой в статую. Теперь руки держат светящийся шар, а сама фигура
-- собрана как фигура, а не как брус с головой: постамент со ступенями
-- и золотым пояском, платье с фалдами, пояс, плечи, шея, голова с волосами
-- и венцом, НИМБ КОЛЬЦОМ (диск читался тарелкой — то же правило, что
-- у обручей растений), крылья тремя рядами перьев, лента за спиной
-- и голуби с облачками у подножия.
local WHITE_M = C(252, 250, 246)
local WHITE_S = C(226, 228, 236)

local function skyAngel(m, st, th, mirror)
	local side = mirror and -1 or 1
	st = st * CFrame.Angles(0, rad(side * 14), 0)
	-- постамент: две ступени, золотой поясок, табличка
	mk(m, "Plinth", V3(13, 3, 13), st * CFrame.new(0, 1.5, 0), th.stone)
	mk(m, "Plinth", V3(11, 4.4, 11), st * CFrame.new(0, 5.2, 0), th.stone)
	mk(m, "PlinthGold", V3(11.6, 0.9, 11.6), st * CFrame.new(0, 7.6, 0), th.accent)
	mk(m, "PlinthTop", V3(12.4, 1.2, 12.4), st * CFrame.new(0, 8.6, 0), th.stone)
	mk(m, "Plaque", V3(6, 2.6, 0.5), st * CFrame.new(0, 5.2, 5.6), th.accent)
	for k = -1, 1, 2 do
		blob(m, "Corner", V3(2.4, 2.4, 2.4), st * CFrame.new(k * 5, 8.8, 5), WHITE_S)
		blob(m, "Corner", V3(2.4, 2.4, 2.4), st * CFrame.new(k * 5, 8.8, -5), WHITE_S)
	end
	-- платье: юбка колоколом с фалдами, пояс, торс
	blob(m, "Gown", V3(7.6, 11.5, 6.8), st * CFrame.new(0, 14.2, 0), WHITE_M)
	blob(m, "GownHem", V3(8.6, 2.6, 7.6), st * CFrame.new(0, 10.1, 0), WHITE_S)
	mk(m, "HemGold", V3(8.2, 0.7, 7.2), st * CFrame.new(0, 9.6, 0), th.accent)
	for i = 0, 7 do
		local a = rad(i * 45 + 22)
		blob(m, "Fold", V3(1.6, 9, 1.6),
			st * CFrame.new(math.cos(a) * 3.9, 13.6, math.sin(a) * 3.5) * CFrame.Angles(0, -a, rad(3)), WHITE_S)
	end
	mk(m, "Sash", V3(7.2, 1.4, 6.4), st * CFrame.new(0, 19.2, 0), th.accent)
	blob(m, "Buckle", V3(2, 2, 1.2), st * CFrame.new(0, 19.2, 3.4), th.accent)
	blob(m, "Torso", V3(6.6, 8, 5), st * CFrame.new(0, 22.4, 0), WHITE_M)
	blob(m, "Chest", V3(5.4, 3, 4.4), st * CFrame.new(0, 24.4, 1), WHITE_M)
	for k = -1, 1, 2 do
		blob(m, "Shoulder", V3(3.4, 3.4, 3.8), st * CFrame.new(k * 3, 25.6, 0), WHITE_M)
	end
	-- шея, голова, волосы, венец
	blob(m, "Collar", V3(6.4, 1.6, 5.2), st * CFrame.new(0, 26.6, 0.2), WHITE_S)
	mk(m, "CollarGold", V3(5.2, 0.5, 4.4), st * CFrame.new(0, 27.2, 0.2), th.accent)
	cylY(m, "Neck", 2.4, 2, st * CFrame.new(0, 27.8, 0.2), WHITE_M)
	blob(m, "Head", V3(4.4, 5, 4.4), st * CFrame.new(0, 30.2, 0.2), WHITE_M)
	blob(m, "Hair", V3(4.8, 4, 4), st * CFrame.new(0, 31.2, -0.8), WHITE_S)
	blob(m, "Hair", V3(3.4, 4.4, 2.6), st * CFrame.new(0, 29, -2), WHITE_S)
	-- НИМБ КОЛЬЦОМ, а не диском (диск читается тарелкой): бусины
	-- по окружности, чуть над макушкой и с наклоном к зрителю
	for i = 0, 15 do
		local a = rad(i * 360 / 16)
		blob(m, "Halo", V3(0.85, 0.85, 0.85),
			st * CFrame.new(math.cos(a) * 3.1, 33.4 + math.sin(a) * 0.55, math.sin(a) * 3.1 * 0.3 + 0.1),
			th.accent, { mat = NEON, alpha = 0.12 })
	end
	-- руки: опущены вперёд, ладони под шаром
	for k = -1, 1, 2 do
		blob(m, "Arm", V3(2.4, 7.4, 2.4), st * CFrame.new(k * 3.6, 22.4, 1.2) * CFrame.Angles(rad(-26), 0, rad(k * 12)), WHITE_M)
		blob(m, "Forearm", V3(2.1, 5.4, 2.1), st * CFrame.new(k * 2.9, 19.2, 3.9) * CFrame.Angles(rad(-62), 0, rad(k * 8)), WHITE_M)
		blob(m, "Hand", V3(2.2, 1.6, 2.4), st * CFrame.new(k * 2.1, 18.2, 5.2) * CFrame.Angles(rad(-20), 0, 0), WHITE_M)
		blob(m, "Sleeve", V3(3.2, 2.4, 3.2), st * CFrame.new(k * 3.7, 24.4, 0.9), WHITE_S)
	end
	blob(m, "Light", V3(2.2, 2.2, 2.2), st * CFrame.new(0, 17.6, 7.2), th.accent, { mat = NEON, alpha = 0.1 })
	blob(m, "LightSoft", V3(3.2, 3.2, 3.2), st * CFrame.new(0, 17.6, 7.2), th.glow or th.accent, { mat = NEON, alpha = 0.82 })
	-- крылья: три ряда перьев, маховые длиннее кроющих
	for k = -1, 1, 2 do
		for i = 1, 6 do
			local len = 15 - i * 1.4
			local fcf = st * CFrame.new(k * (3.4 + i * 1.5), 25 + i * 0.9, -2.2 - i * 0.25)
				* CFrame.Angles(rad(-8), rad(k * 16), rad(k * (16 + i * 8)))
			blob(m, "Feather", V3(2.6, len, 1.2), fcf, WHITE_M)
			blob(m, "FeatherTip", V3(1.5, 1.2, 0.9), fcf * CFrame.new(0, -len / 2 + 0.3, 0.1), th.accent)
		end
		for i = 1, 4 do
			blob(m, "Covert", V3(2.4, 7 - i * 0.8, 1.2),
				st * CFrame.new(k * (3 + i * 1.3), 26.4 + i * 0.7, -1.2)
					* CFrame.Angles(0, rad(k * 12), rad(k * (22 + i * 9))), WHITE_S)
		end
		blob(m, "WingRoot", V3(3.4, 4.4, 2.6), st * CFrame.new(k * 3.2, 25.6, -1.6), WHITE_M)
		-- лента за спиной
		blob(m, "Ribbon", V3(1.4, 6.4, 0.8), st * CFrame.new(k * 2.6, 15, -4) * CFrame.Angles(rad(10), 0, rad(k * 8)), th.accent)
	end
	-- облака и голуби у подножия
	for i = -1, 1, 2 do
		blob(m, "Cloud", V3(8, 3, 6), st * CFrame.new(i * 6.4, 2.4, 4.4), C(255, 255, 255))
		local d = st * CFrame.new(i * 5.6, 10.4, 4.6) * CFrame.Angles(0, rad(i * 30), 0)
		blob(m, "Dove", V3(2.2, 1.8, 3), d, C(255, 255, 255))
		blob(m, "DoveHead", V3(1.3, 1.3, 1.3), d * CFrame.new(0, 0.7, 1.6), C(255, 255, 255))
		mk(m, "Beak", V3(0.4, 0.4, 0.8), d * CFrame.new(0, 0.6, 2.4), th.accent)
		for w = -1, 1, 2 do
			blob(m, "DoveWing", V3(0.7, 1.6, 2.4), d * CFrame.new(w * 1.1, 0.5, -0.2) * CFrame.Angles(0, 0, rad(w * 28)), WHITE_S)
		end
	end
end

-- ЗОЛОТЫЕ ВОРОТА НЕБА: арка, статуя с крыльями, облачные ступени
LAND.sky = function(m, f, rng, th)
	-- ЗОЛОТЫЕ ВОРОТА ПОДРОБНЕЕ (26 сентября 2026; владелец: «больше внимания
	-- воротам и тучам, которые под воротами»). Облачная гряда — не три
	-- яйца, а вал из пухлых клубов в два яруса с голубой тенью понизу
	-- и золотыми искрами; терраса со ступенями и золотой кромкой; колонны
	-- с каннелюрами, базой и капителью-волютой; арка с замковым камнем-
	-- звездой; створки решёткой с солнцами-розетками; вымпелы на колоннах.
	local gold, white, shade = th.accent, C(255, 255, 255), C(206, 226, 250)
	-- облачный вал под террасой и перед ней
	for i = 0, 12 do
		local x = -30 + i * 5
		local d = rng:NextNumber(8, 12)
		blob(m, "CloudShade", V3(d * 1.2, d * 0.35, d), f * CFrame.new(x, 0.6, 27 + rng:NextNumber(-1, 1)), shade)
		blob(m, "Cloud", V3(d * 1.2, d * 0.7, d), f * CFrame.new(x, 2.4 + rng:NextNumber(0, 1), 26 + rng:NextNumber(-1.5, 1.5)), white)
		if i % 2 == 0 then
			blob(m, "CloudTop", V3(d * 0.8, d * 0.6, d * 0.7), f * CFrame.new(x + 2, 5.2 + rng:NextNumber(0, 1.2), 24.5), white)
		end
		if i % 3 == 1 then
			blob(m, "Sparkle", V3(0.9, 0.9, 0.9), f * CFrame.new(x, 7.4, 29), C(255, 226, 120), { mat = NEON })
		end
	end
	for k = -1, 1, 2 do
		for j = 1, 3 do
			blob(m, "Cloud", V3(12 - j * 2, 7 - j, 10 - j), f * CFrame.new(k * (24 + j * 4), 1.5 + j * 1.2, 16 - j * 2), white)
		end
	end
	-- терраса и ступени
	mk(m, "Terrace", V3(46, 4, 28), f * CFrame.new(0, 2, 13), th.stone)
	mk(m, "TerraceTrim", V3(46.6, 0.8, 28.6), f * CFrame.new(0, 4.3, 13), gold)
	for i = 1, 3 do
		mk(m, "Step", V3(20 - i * 2, 1.2, 3), f * CFrame.new(0, 0.6 + (i - 1) * 1.2, 28.5 - i * 1.6), th.stone)
		mk(m, "StepTrim", V3(20 - i * 2, 0.3, 0.4), f * CFrame.new(0, 1.3 + (i - 1) * 1.2, 30 - i * 1.6), gold)
	end
	-- колонны с базой, каннелюрами и капителью
	for k = -1, 1, 2 do
		local x = k * 15
		mk(m, "ColumnBase", V3(11, 1.6, 11), f * CFrame.new(x, 5.1, 10), th.stone)
		cylY(m, "Torus", 10.4, 1.2, f * CFrame.new(x, 6.5, 10), gold)
		cylY(m, "Column", 9, 31, f * CFrame.new(x, 22.6, 10), th.stone)
		for q = 0, 7 do
			local a = rad(q * 45 + 22.5)
			mk(m, "Flute", V3(0.6, 29, 0.6), f * CFrame.new(x + math.cos(a) * 4.45, 22.6, 10 + math.sin(a) * 4.45), th.dark)
		end
		cylY(m, "Necking", 9.6, 1, f * CFrame.new(x, 37.6, 10), gold)
		mk(m, "Capital", V3(12, 2.4, 11), f * CFrame.new(x, 39.3, 10), th.stone)
		for e = -1, 1, 2 do
			cylZ(m, "Volute", 3, 11.4, f * CFrame.new(x + e * 5.4, 38.8, 10), gold)
			cylZ(m, "VoluteEye", 1.2, 11.8, f * CFrame.new(x + e * 5.4, 38.8, 10), th.stone)
		end
		mk(m, "Gold", V3(12.6, 1.2, 11.6), f * CFrame.new(x, 41.1, 10), gold)
		-- вымпел на колонне
		mk(m, "PennantRod", V3(0.4, 0.4, 3), f * CFrame.new(x, 30, 16), th.dark)
		mk(m, "Pennant", V3(3.4, 7, 0.3), f * CFrame.new(x, 26.5, 17.3), th.cloth)
		wedge(m, "PennantTip", V3(0.3, 2.4, 1.7), f * CFrame.new(x - 0.85, 21.8, 17.3) * CFrame.Angles(0, rad(90), 0) * CFrame.Angles(0, 0, math.pi), th.cloth)
		wedge(m, "PennantTip", V3(0.3, 2.4, 1.7), f * CFrame.new(x + 0.85, 21.8, 17.3) * CFrame.Angles(0, rad(-90), 0) * CFrame.Angles(0, 0, math.pi), th.cloth)
	end
	-- арка: антаблемент, свод из клинчатых камней, замок-звезда
	mk(m, "Arch", V3(42, 4, 12), f * CFrame.new(0, 43.8, 10), th.stone)
	mk(m, "ArchGold", V3(44, 1.2, 13), f * CFrame.new(0, 46.4, 10), gold)
	mk(m, "Frieze", V3(40, 1.6, 0.6), f * CFrame.new(0, 43.8, 16.2), th.dark)
	for i = -4, 4 do
		blob(m, "FriezeDot", V3(1.2, 1.2, 0.5), f * CFrame.new(i * 4.2, 43.8, 16.55), gold)
	end
	for i = 0, 6 do
		local a = rad(180 - i * 30)
		mk(m, "Voussoir", V3(5.4, 5.4, 11), f * CFrame.new(math.cos(a) * 15, 36.4 + math.sin(a) * 5, 10)
			* CFrame.Angles(0, 0, a), th.stone)
	end
	mk(m, "Keystone", V3(4.4, 5.6, 12.4), f * CFrame.new(0, 41.8, 10), gold)
	cylZ(m, "KeyStar", 2.6, 0.5, f * CFrame.new(0, 41.8, 16.4), C(255, 248, 210), { mat = NEON, alpha = 0.1 })
	-- створки-решётка с розетками-солнцами
	for k = -1, 1, 2 do
		for i = 1, 5 do
			mk(m, "Bar", V3(0.9, 28, 0.9), f * CFrame.new(k * (1.4 + i * 2.1), 19, 8), gold)
			blob(m, "BarTip", V3(1.4, 2, 1.4), f * CFrame.new(k * (1.4 + i * 2.1), 33.6, 8), gold)
		end
		for _, yy in ipairs({ 10, 27 }) do
			mk(m, "Rail", V3(11, 1, 1.2), f * CFrame.new(k * 7.7, yy, 8), gold)
		end
		local rc = f * CFrame.new(k * 7.7, 18.5, 8.6)
		cylZ(m, "Rosette", 6, 0.6, rc, gold)
		cylZ(m, "RosetteCore", 3, 0.8, rc * CFrame.new(0, 0, 0.3), C(255, 248, 210), { mat = NEON, alpha = 0.15 })
		for q = 0, 7 do
			local a = rad(q * 45)
			mk(m, "RosetteRay", V3(0.5, 2.2, 0.4), rc * CFrame.new(math.cos(a) * 3.8, math.sin(a) * 3.8, 0.1) * CFrame.Angles(0, 0, a - rad(90)), gold)
		end
	end
	blob(m, "Orb", V3(6, 6, 6), f * CFrame.new(0, 50, 10), gold, { mat = NEON, alpha = 0.15 })
	cylY(m, "OrbCup", 4.6, 1.2, f * CFrame.new(0, 47.6, 10), gold)
	skyAngel(m, f * CFrame.new(-28, 0, 18), th)
	skyAngel(m, f * CFrame.new(28, 0, 18), th, true)
end

----------------------------------------------------------------
-- ФИНАЛ У ТОРЦА КАРТЫ (26 сентября 2026; владелец: «больше что-то сделать
-- на самой последней стенке, в которую упираемся, когда бежим»). Небесный
-- храм во всю ширину торца: три террасы с золотыми кромками и лестницей,
-- по центру кольцо-портал из золотых дуг со светящейся гладью и лучами
-- солнца позади, две башни с куполами и окнами, ангелы на средней
-- террасе, облачный вал у подножия, вазы с цветами. Всё декорация перед
-- гранью: тело торца и щит Bounds не тронуты.
----------------------------------------------------------------
finale = function(m, f, th, rng)
	local gold, white, shade = th.accent, C(255, 255, 255), C(206, 226, 250)
	-- террасы
	local tiers = { { 92, 5, 26 }, { 74, 5, 20 }, { 56, 5, 14 } }
	local y = 0
	for i, t in ipairs(tiers) do
		mk(m, "Terrace", V3(t[1], t[2], t[3]), f * CFrame.new(0, y + t[2] / 2, t[3] / 2), th.stone)
		mk(m, "TerraceTrim", V3(t[1] + 0.6, 0.7, t[3] + 0.6), f * CFrame.new(0, y + t[2] + 0.1, t[3] / 2), gold)
		for q = -5, 5 do
			mk(m, "Baluster", V3(0.8, 2.6, 0.8), f * CFrame.new(q * t[1] / 11, y + t[2] + 1.6, t[3] - 0.8), white)
		end
		mk(m, "Rail", V3(t[1], 0.8, 1.2), f * CFrame.new(0, y + t[2] + 3.2, t[3] - 0.8), gold)
		y = y + t[2]
		if i == 1 then
			-- лестница к средней террасе посередине
			for st = 1, 5 do
				mk(m, "Stair", V3(16, 1, 2.4), f * CFrame.new(0, y - 5 + st, 26 + (5 - st) * 2.4 + 1.2), th.stone)
			end
		end
	end
	for st = 1, 5 do
		mk(m, "Stair", V3(20, 1, 2.6), f * CFrame.new(0, st - 0.5, 26 + 13 - st * 2.6), th.stone)
		mk(m, "StairTrim", V3(20.2, 0.3, 0.5), f * CFrame.new(0, st, 26 + 13 - st * 2.6 + 1.1), gold)
	end
	-- кольцо-портал на верхней террасе
	local pc = f * CFrame.new(0, 15 + 22, 7)
	local R = 18
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		mk(m, "Ring", V3(5.2, 3.4, 3.4), pc * CFrame.new(math.cos(a) * R, math.sin(a) * R, 0) * CFrame.Angles(0, 0, a + math.pi / 2), gold)
		if i % 3 == 0 then
			blob(m, "RingGem", V3(1.8, 1.8, 1.2), pc * CFrame.new(math.cos(a) * R, math.sin(a) * R, 1.9), C(140, 220, 255), { mat = NEON })
		end
	end
	cylZ(m, "Portal", R * 2 - 3, 0.4, pc, C(190, 236, 255), { mat = NEON, alpha = 0.35 })
	cylZ(m, "PortalCore", R * 1.1, 0.5, pc * CFrame.new(0, 0, 0.3), C(255, 250, 220), { mat = NEON, alpha = 0.4 })
	-- лучи солнца ПОЗАДИ кольца
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		mk(m, "SunRay", V3(3, 12 + (i % 2) * 5, 0.5), pc * CFrame.new(math.cos(a) * (R + 9), math.sin(a) * (R + 9), -2.6) * CFrame.Angles(0, 0, a - math.pi / 2),
			i % 2 == 0 and gold or C(255, 236, 170))
	end
	mk(m, "PortalBase", V3(24, 3, 8), f * CFrame.new(0, 16.5, 7), th.stone)
	-- две башни с куполами
	for k = -1, 1, 2 do
		local x = k * 40
		cylY(m, "Tower", 12, 46, f * CFrame.new(x, 23, 8), th.stone)
		for r = 1, 3 do
			cylY(m, "TowerBand", 12.6, 1, f * CFrame.new(x, r * 13, 8), gold)
			mk(m, "TowerWin", V3(2.4, 4.4, 0.6), f * CFrame.new(x, r * 13 + 5, 14.1), C(255, 236, 170), { mat = NEON, alpha = 0.2 })
			cylZ(m, "WinArch", 2.4, 0.7, f * CFrame.new(x, r * 13 + 7.2, 14.1), gold)
		end
		cylY(m, "Gallery", 15, 1.6, f * CFrame.new(x, 46.8, 8), gold)
		blob(m, "Dome", V3(13, 12, 13), f * CFrame.new(x, 49, 8), white)
		cylY(m, "DomeRib", 13.2, 0.6, f * CFrame.new(x, 49.6, 8), gold)
		blob(m, "DomeTip", V3(1.8, 3.4, 1.8), f * CFrame.new(x, 56.4, 8), gold)
		mk(m, "Flagpole", V3(0.5, 8, 0.5), f * CFrame.new(x, 60, 8), gold)
		wedge(m, "Pennant", V3(0.3, 3, 6), f * CFrame.new(x - k * 3, 62.4, 8) * CFrame.Angles(0, rad(-k * 90), 0), th.cloth)
		-- ваза с цветами у башни
		cylY(m, "Vase", 4, 4, f * CFrame.new(x - k * 12, 12, 20), white)
		for fl = 1, 5 do
			blob(m, "Bloom", V3(1.6, 1.6, 1.6), f * CFrame.new(x - k * 12 + math.cos(fl) * 1.4, 14.8, 20 + math.sin(fl) * 1.4), ({ C(255, 150, 190), C(255, 220, 110), C(160, 200, 255) })[fl % 3 + 1])
		end
	end
	-- ангелы на средней террасе
	skyAngel(m, f * CFrame.new(-22, 10, 16), th)
	skyAngel(m, f * CFrame.new(22, 10, 16), th, true)
	-- облачный вал у подножия
	for i = 0, 18 do
		local x = -48 + i * 5.4
		local d = rng:NextNumber(8, 12)
		blob(m, "CloudShade", V3(d * 1.2, d * 0.35, d), f * CFrame.new(x, 0.6, 30 + rng:NextNumber(-1, 1)), shade)
		blob(m, "Cloud", V3(d * 1.2, d * 0.7, d), f * CFrame.new(x, 2.4 + rng:NextNumber(0, 1), 29 + rng:NextNumber(-1.5, 1.5)), white)
	end
end

----------------------------------------------------------------
-- ОБВЕС СТЕНЫ: что висит МЕЖДУ пилонами (4–12 деталей)
----------------------------------------------------------------
-- Пилоны ломают силуэт, но между ними стена оставалась голой плитой —
-- владелец по первой сборке: «неплохо, но давай более детально».
-- Это мелкий слой прямо на лице: кронштейны с фонарями, гобелены,
-- карнизы с балясинами, гербы, цепи с провисом, подпорки крест-накрест
-- и своя примета темы. Всё неглубокое (до 5 студов от лица): бегущему
-- вдоль стены не мешает, а стена перестаёт читаться плитой.
--
-- АРОК ЗДЕСЬ НЕТ и не будет (владелец: «убери арки»): ни полуобручей,
-- ни перекладин над дорогой. Ритм держат вертикали и карнизы.

local function infTapestry(m, f, rng, th)
	local w, h = rng:NextNumber(5, 8), rng:NextNumber(9, 16)
	local y = rng:NextNumber(15, 24)
	local gold = C(246, 200, 84)
	mk(m, "Rod", V3(w + 2.6, 0.9, 0.9), f * CFrame.new(0, y + h / 2, 1.2), th.dark)
	for k = -1, 1, 2 do
		blob(m, "RodKnob", V3(1.3, 1.3, 1.3), f * CFrame.new(k * (w / 2 + 1.4), y + h / 2, 1.2), gold)
		mk(m, "RodBracket", V3(0.6, 1.4, 1.4), f * CFrame.new(k * (w / 2 + 0.6), y + h / 2 + 0.2, 0.6), th.dark)
	end
	mk(m, "Cloth", V3(w, h, 0.5), f * CFrame.new(0, y, 1.0), th.cloth)
	for k = -1, 1, 2 do
		mk(m, "Border", V3(w * 0.1, h, 0.6), f * CFrame.new(k * w * 0.45, y, 1.1), gold)
	end
	mk(m, "Band", V3(w * 0.9, h * 0.08, 0.6), f * CFrame.new(0, y + h * 0.36, 1.1), th.dark)
	mk(m, "Hem", V3(w, 1.5, 0.6), f * CFrame.new(0, y - h / 2 + 0.7, 1.05), th.dark)
	cylZ(m, "EmblemRing", w * 0.6, 0.4, f * CFrame.new(0, y + h * 0.05, 1.2), gold)
	cylZ(m, "Emblem", w * 0.46, 0.5, f * CFrame.new(0, y + h * 0.05, 1.35), th.emblem)
	mk(m, "EmblemMark", V3(w * 0.12, w * 0.3, 0.3), f * CFrame.new(0, y + h * 0.05, 1.65), th.dark)
	for k = -1, 1, 2 do
		mk(m, "Tail", V3(w * 0.28, 2.6, 0.5), f * CFrame.new(k * w * 0.3, y - h / 2 - 1.2, 1.0)
			* CFrame.Angles(0, 0, rad(k * 5)), th.cloth)
		blob(m, "Tassel", V3(0.8, 1.6, 0.8), f * CFrame.new(k * w * 0.3, y - h / 2 - 3, 1.0), gold)
	end
end

local function infSconce(m, f, rng, th)
	local y = rng:NextNumber(12, 21)
	mk(m, "Plate", V3(3.6, 5.2, 0.7), f * CFrame.new(0, y - 1, 0.9), th.stone)
	mk(m, "PlateRim", V3(4.2, 5.8, 0.5), f * CFrame.new(0, y - 1, 0.6), th.dark)
	for k = -1, 1, 2 do
		for e = -1, 1, 2 do
			blob(m, "Bolt", V3(0.6, 0.6, 0.4), f * CFrame.new(k * 1.3, y - 1 + e * 2.1, 1.3), th.dark)
		end
	end
	mk(m, "Corbel", V3(1.4, 1.4, 3.4), f * CFrame.new(0, y + 1.6, 1.9), th.dark)
	wedge(m, "Strut", V3(0.8, 2.4, 2.6), f * CFrame.new(0, y, 2.2) * CFrame.Angles(math.pi, 0, 0), th.dark)
	lantern(m, f * CFrame.new(0, y + 1.6, 2.2), rng:NextNumber(0.9, 1.25), th.wood, th.glow)
end

local function infLedge(m, f, rng, th)
	local w = rng:NextNumber(12, 22)
	local y = rng:NextNumber(13, 23)
	for k = -1, 1, 2 do
		wedge(m, "Corbel", V3(2.2, 2.6, 3.4), f * CFrame.new(k * (w / 2 - 1.6), y - 1.6, 2.2)
			* CFrame.Angles(math.pi, 0, 0), th.dark)
	end
	mk(m, "Slab", V3(w, 1.6, 5.4), f * CFrame.new(0, y, 2.5), th.stone)
	mk(m, "Rail", V3(w, 0.8, 0.8), f * CFrame.new(0, y + 3.6, 4.8), th.dark)
	local n = math.max(2, math.floor(w / 4))
	for i = 0, n do
		mk(m, "Baluster", V3(0.8, 3.0, 0.8), f * CFrame.new(-w / 2 + (i / n) * w, y + 2.1, 4.8), th.stone)
	end
	-- на полке кое-что стоит: иначе она читается голой доской
	if rng:NextNumber() < 0.6 then
		mk(m, "Pot", V3(2.4, 2.4, 2.4), f * CFrame.new(rng:NextNumber(-w / 3, w / 3), y + 2, 2.6), th.wood)
		blob(m, "Bloom", V3(3, 2.2, 3), f * CFrame.new(rng:NextNumber(-w / 3, w / 3), y + 3.6, 2.6), th.accent)
	end
end

local function infRelief(m, f, rng, th)
	local d = rng:NextNumber(6, 10)
	local y = rng:NextNumber(14, 26)
	local gold = C(246, 200, 84)
	mk(m, "Frame", V3(d + 2.6, d + 2.6, 0.8), f * CFrame.new(0, y, 0.9), th.dark)
	for k = -1, 1, 2 do
		for e = -1, 1, 2 do
			mk(m, "Corner", V3(1.6, 1.6, 0.5), f * CFrame.new(k * (d / 2 + 0.9), y + e * (d / 2 + 0.9), 1.4), gold)
		end
	end
	cylZ(m, "Disc", d, 1.0, f * CFrame.new(0, y, 1.5), th.stone)
	cylZ(m, "DiscRing", d * 0.82, 1.05, f * CFrame.new(0, y, 1.6), th.dark)
	cylZ(m, "DiscIn", d * 0.62, 1.1, f * CFrame.new(0, y, 1.8), th.accent)
	for i = 0, 7 do
		local a = rad(i * 45)
		mk(m, "Ray", V3(0.5, d * 0.14, 0.4), f * CFrame.new(math.cos(a) * d * 0.36, y + math.sin(a) * d * 0.36, 2.4) * CFrame.Angles(0, 0, a - rad(90)), gold)
	end
	mk(m, "Mark", V3(d * 0.3, d * 0.3, 0.5), f * CFrame.new(0, y, 2.5), th.emblem)
	for k = -1, 1, 2 do
		mk(m, "Stud", V3(1.2, 1.2, 0.6), f * CFrame.new(k * (d / 2 + 1.7), y, 1.2), th.stone)
	end
end

local function infChain(m, f, rng, th)
	local w = rng:NextNumber(16, 28)
	local y = rng:NextNumber(19, 28)
	for k = -1, 1, 2 do
		mk(m, "Hook", V3(1.3, 2.4, 1.3), f * CFrame.new(k * w / 2, y, 1.6), th.dark)
	end
	local a = (f * CFrame.new(-w / 2, y - 1.2, 1.6)).Position
	local b = (f * CFrame.new(w / 2, y - 1.2, 1.6)).Position
	rope(m, a, b, rng:NextNumber(3, 6), 0.7, th.dark, 9)
	-- на цепи висит фонарик или вымпел
	if rng:NextNumber() < 0.5 then
		mk(m, "Pennant", V3(3, 4.4, 0.4), f * CFrame.new(0, y - 6, 1.7), th.cloth)
	else
		mk(m, "Bead", V3(2, 2, 2), f * CFrame.new(0, y - 5.4, 1.7), th.glow, { mat = NEON, alpha = 0.15 })
	end
end

local function infBrace(m, f, rng, th)
	local w, h = rng:NextNumber(10, 16), rng:NextNumber(9, 15)
	local y = rng:NextNumber(4, 10)
	for k = -1, 1, 2 do
		mk(m, "Post", V3(1.6, h, 1.6), f * CFrame.new(k * w / 2, y + h / 2, 2.2), th.wood)
	end
	local len = math.sqrt(w * w + h * h)
	for k = -1, 1, 2 do
		mk(m, "Brace", V3(len, 1.2, 1.2), f * CFrame.new(0, y + h / 2, 1.9)
			* CFrame.Angles(0, 0, k * math.atan2(h, w)), th.wood)
	end
	mk(m, "Head", V3(w + 3, 1.6, 2.6), f * CFrame.new(0, y + h + 0.8, 2.2), th.dark)
end

local INFILL = { infTapestry, infSconce, infLedge, infRelief, infChain, infBrace }

-- Примета темы: то, чего нет ни у кого другого. Вес у неё половина —
-- чаще темы, чем общий обвес, иначе все локации читаются одинаково.
local INF_ACCENT = {}

INF_ACCENT.meadow = function(m, f, rng, th)
	local y = rng:NextNumber(9, 18)
	mk(m, "Box", V3(8, 2.8, 3.4), f * CFrame.new(0, y, 2.4), th.wood)
	mk(m, "BoxRim", V3(8.6, 0.8, 3.8), f * CFrame.new(0, y + 1.6, 2.4), th.dark)
	for i = -1, 1 do
		blob(m, "Bloom", V3(2.2, 2, 2.2), f * CFrame.new(i * 2.6, y + 2.6, 2.4),
			({ C(255, 118, 168), C(255, 220, 84), C(255, 255, 255) })[i + 2])
	end
	for k = -1, 1, 2 do
		wedge(m, "Bracket", V3(1.4, 2.4, 2.6), f * CFrame.new(k * 3, y - 2.4, 1.8)
			* CFrame.Angles(math.pi, 0, 0), th.dark)
	end
end

INF_ACCENT.tropics = function(m, f, rng, th)
	local y = rng:NextNumber(10, 22)
	mk(m, "Panel", V3(9, 9, 0.8), f * CFrame.new(0, y, 0.9), th.dark)
	for i = 1, 4 do
		mk(m, "Glyph", V3(6.4 - i * 0.8, 1.0, 0.5), f * CFrame.new(0, y - 3.4 + i * 1.9, 1.4), th.emblem)
	end
	cylZ(m, "Sun", 5, 0.8, f * CFrame.new(0, y + 7.2, 1.2), th.accent)
	for i = 0, 7 do
		local a = rad(45 * i)
		mk(m, "Ray", V3(1.0, 2.6, 0.5), f * CFrame.new(math.cos(a) * 3.6, y + 7.2 + math.sin(a) * 3.6, 1.1)
			* CFrame.Angles(0, 0, a), th.emblem)
	end
end

INF_ACCENT.jungle = function(m, f, rng, th)
	-- лианы с макушки по лицу: длинные пряди с листьями
	for k = -1, 1, 2 do
		local len = rng:NextNumber(14, 26)
		local x = k * rng:NextNumber(1.5, 5)
		cylY(m, "Vine", 0.9, len, f * CFrame.new(x, 36 - len / 2, 1.5), th.wood)
		for i = 1, 3 do
			blob(m, "Leaf", V3(3.4, 0.7, 2.2), f * CFrame.new(x + k * 1.4, 36 - len * (i / 3.4), 1.9)
				* CFrame.Angles(0, 0, rad(k * 22)), th.accent)
		end
		blob(m, "Knot", V3(2.6, 2, 2.2), f * CFrame.new(x, 36 - 0.8, 1.6), th.accent)
	end
	blob(m, "Moss", V3(11, 3.4, 2.4), f * CFrame.new(0, rng:NextNumber(6, 16), 1.2), th.accent)
end

INF_ACCENT.ocean = function(m, f, rng, th)
	local y = rng:NextNumber(8, 22)
	for i = 1, 3 do
		local a = rad(rng:NextNumber(-30, 30))
		cylY(m, "Coral", rng:NextNumber(1.4, 2.4), rng:NextNumber(5, 9),
			f * CFrame.new(rng:NextNumber(-4, 4), y + i * 1.6, 2.2) * CFrame.Angles(0, 0, a),
			({ C(255, 138, 128), C(255, 190, 120), C(180, 130, 226) })[i])
	end
	blob(m, "Barnacles", V3(7, 4, 2.6), f * CFrame.new(0, y - 2, 1.4), th.stone)
	for _ = 1, 4 do
		mk(m, "Tube", V3(0.9, 2.2, 0.9), f * CFrame.new(rng:NextNumber(-3, 3), y - 1 + rng:NextNumber(0, 2), 2.4), C(246, 244, 236))
	end
	blob(m, "Star", V3(3.4, 3.4, 1.2), f * CFrame.new(rng:NextNumber(-5, 5), y + 7, 1.4), th.accent)
end

INF_ACCENT.sakura = function(m, f, rng, th)
	-- гирлянда бумажных фонариков вдоль стены
	local w = rng:NextNumber(18, 30)
	local y = rng:NextNumber(18, 26)
	for k = -1, 1, 2 do
		mk(m, "Peg", V3(1.2, 2.2, 1.2), f * CFrame.new(k * w / 2, y, 1.6), th.wood)
	end
	local a = (f * CFrame.new(-w / 2, y - 1, 1.6)).Position
	local b = (f * CFrame.new(w / 2, y - 1, 1.6)).Position
	rope(m, a, b, 3.4, 0.5, th.dark, 8)
	for i = 1, 3 do
		local x = -w / 3 + (i - 1) * (w / 3)
		local sag = math.sin((0.5 + (i - 1) * 0.25) * math.pi) * 3.4
		cylY(m, "Lamp", 3, 3.6, f * CFrame.new(x, y - 3.4 - sag, 1.7), C(236, 96, 96), { mat = NEON, alpha = 0.12 })
		mk(m, "LampCap", V3(1.6, 0.6, 1.6), f * CFrame.new(x, y - 1.4 - sag, 1.7), th.dark)
	end
end

INF_ACCENT.mushroom = function(m, f, rng, th)
	local y = rng:NextNumber(7, 20)
	for i = 1, 3 do
		local d = rng:NextNumber(6, 11) - i
		cylY(m, "Shelf", d, 1.4, f * CFrame.new((i - 2) * 1.8, y + i * 2.6, 2.4), th.stone)
		cylY(m, "Gills", d * 0.9, 0.7, f * CFrame.new((i - 2) * 1.8, y + i * 2.6 - 1.0, 2.4), th.glow,
			{ mat = NEON, alpha = 0.15 })
	end
	blob(m, "Pad", V3(8, 3, 2.6), f * CFrame.new(0, y - 1.4, 1.4), th.accent)
	for _ = 1, 3 do
		blob(m, "Spore", V3(1.2, 1.2, 1.2), f * CFrame.new(rng:NextNumber(-4, 4), y + rng:NextNumber(6, 12), 3),
			th.glow, { mat = NEON, alpha = 0.3 })
	end
end

INF_ACCENT.crystal = function(m, f, rng, th)
	local y = rng:NextNumber(8, 24)
	mk(m, "Pocket", V3(9, 8, 1.2), f * CFrame.new(0, y, 0.9), th.dark)
	for _ = 1, 5 do
		local a = rad(rng:NextNumber(-40, 40))
		local h = rng:NextNumber(4, 9)
		mk(m, "Shard", V3(1.8, h, 1.8), f * CFrame.new(rng:NextNumber(-3, 3), y + rng:NextNumber(-2, 2), 2.2)
			* CFrame.Angles(0, rad(45), a), th.accent, { mat = NEON, alpha = 0.12 })
	end
	mk(m, "Frost", V3(11, 1.4, 1.4), f * CFrame.new(0, y + 5.4, 1.4), C(226, 244, 255))
end

INF_ACCENT.volcano = function(m, f, rng, th)
	local y = rng:NextNumber(6, 24)
	-- лавовая жила ломаной по лицу
	local x, yy = rng:NextNumber(-4, 4), y
	for _ = 1, 4 do
		local dx, dy = rng:NextNumber(-3, 3), rng:NextNumber(3, 6)
		local len = math.sqrt(dx * dx + dy * dy)
		mk(m, "Seam", V3(len, 1.1, 0.8), f * CFrame.new(x + dx / 2, yy + dy / 2, 1.1)
			* CFrame.Angles(0, 0, math.atan2(dy, dx)), th.accent, { mat = NEON, alpha = 0.1 })
		x, yy = x + dx, yy + dy
	end
	mk(m, "Vent", V3(5.4, 3.4, 2.2), f * CFrame.new(rng:NextNumber(-4, 4), y - 2, 1.6), th.dark)
	for _ = 1, 3 do
		blob(m, "Ember", V3(1.4, 1.4, 1.4), f * CFrame.new(rng:NextNumber(-5, 5), y + rng:NextNumber(0, 8), 2.4),
			th.glow, { mat = NEON, alpha = 0.2 })
	end
end

INF_ACCENT.cosmos = function(m, f, rng, th)
	local y = rng:NextNumber(9, 24)
	mk(m, "Panel", V3(10, 7, 0.9), f * CFrame.new(0, y, 0.9), th.dark)
	for i = 1, 3 do
		mk(m, "Line", V3(8 - i, 0.5, 0.4), f * CFrame.new(0, y - 2 + i * 1.8, 1.5), th.accent,
			{ mat = NEON, alpha = 0.15 })
	end
	blob(m, "Node", V3(2.6, 2.6, 2.6), f * CFrame.new(rng:NextNumber(-4, 4), y + 5.4, 1.8), th.glow,
		{ mat = NEON, alpha = 0.12 })
	for _ = 1, 4 do
		mk(m, "Star", V3(0.8, 0.8, 0.5), f * CFrame.new(rng:NextNumber(-6, 6), y + rng:NextNumber(-4, 9), 1.3),
			C(236, 240, 255), { mat = NEON, alpha = 0.2 })
	end
end

INF_ACCENT.sky = function(m, f, rng, th)
	local y = rng:NextNumber(10, 26)
	for i = 1, 3 do
		blob(m, "Puff", V3(rng:NextNumber(6, 10), rng:NextNumber(3, 5), 3.4),
			f * CFrame.new((i - 2) * 3.4, y + rng:NextNumber(-1, 1), 2.2), C(255, 255, 255))
	end
	mk(m, "Ray", V3(0.9, 7, 0.5), f * CFrame.new(0, y - 5.4, 1.4), th.emblem, { mat = NEON, alpha = 0.3 })
	for k = -1, 1, 2 do
		mk(m, "Feather", V3(1.2, 3.4, 0.5), f * CFrame.new(k * 4.4, y - 4, 1.5)
			* CFrame.Angles(0, 0, rad(k * 18)), C(255, 252, 246))
	end
end

----------------------------------------------------------------
-- ПОДНОЖИЕ: мелочь у стыка стены с землёй (2–7 деталей)
----------------------------------------------------------------
-- Стена сходилась с землёй голой линией. Эти вещи низкие (до 5 студов),
-- стоят в 2–7 студах от лица и тоже никого не задевают.

local function footCrate(m, f, rng, th)
	-- ящики с досками крест-накрест, уголками и гвоздями, мешок сверху
	local w = rng:NextNumber(2.6, 4)
	local n = rng:NextInteger(1, 3)
	for i = 1, n do
		local cf = f * CFrame.new((i - 2) * (w + 0.4), w * 0.45 + (i == 2 and w * 0.9 or 0), 3.2) * CFrame.Angles(0, rad(rng:NextNumber(-12, 12)), 0)
		mk(m, "Crate", V3(w, w * 0.85, w), cf, th.wood)
		for e = -1, 1, 2 do
			mk(m, "Slat", V3(w * 1.1, 0.35, 0.3), cf * CFrame.new(0, 0, w / 2 + 0.1) * CFrame.Angles(0, 0, e * 0.7), th.wood:Lerp(C(0, 0, 0), 0.25))
		end
		for e = -1, 1, 2 do
			mk(m, "Edge", V3(0.35, w * 0.87, 0.35), cf * CFrame.new(e * w / 2, 0, w / 2 + 0.05), th.wood:Lerp(C(0, 0, 0), 0.35))
		end
	end
	if rng:NextNumber() < 0.5 then
		blob(m, "Sack", V3(w * 0.8, w * 0.7, w * 0.7), f * CFrame.new(w + 1.6, w * 0.35, 4), C(214, 190, 140))
		mk(m, "SackTie", V3(0.8, 0.4, 0.8), f * CFrame.new(w + 1.6, w * 0.72, 4), th.dark)
	end
end

local function footBarrel(m, f, rng, th)
	for i = 1, rng:NextInteger(1, 2) do
		local h = rng:NextNumber(3.4, 4.6)
		local c = f * CFrame.new((i - 1.5) * 4, h / 2, 3.4)
		cylY(m, "Barrel", h * 0.62, h, c, th.wood)
		cylY(m, "Belly", h * 0.68, h * 0.5, c, th.wood:Lerp(C(255, 255, 255), 0.06))
		for _, dy in ipairs({ -0.36, 0, 0.36 }) do
			cylY(m, "Hoop", h * (dy == 0 and 0.7 or 0.66), 0.4, c * CFrame.new(0, dy * h, 0), th.dark)
		end
		cylY(m, "Lid", h * 0.56, 0.2, c * CFrame.new(0, h / 2 + 0.05, 0), th.wood:Lerp(C(0, 0, 0), 0.2))
		mk(m, "Tap", V3(0.4, 0.4, 0.8), c * CFrame.new(0, -h * 0.2, h * 0.36), th.dark)
	end
end

local function footRocks(m, f, rng, th)
	-- камень берётся ТЕМНЕЕ стены: светлый ком на Brightness 3 читается
	-- белым яйцом (та же яма, что со «снегом» у светлого пола)
	local col = th.stone:Lerp(th.dark, 0.55)
	for _ = 1, rng:NextInteger(2, 3) do
		local d = rng:NextNumber(2.2, 4.4)
		blob(m, "Rock", V3(d, d * 0.66, d * 0.9), f * CFrame.new(rng:NextNumber(-4, 4), d * 0.3, rng:NextNumber(2, 5))
			* CFrame.Angles(0, rng:NextNumber(0, 3), rad(rng:NextNumber(-10, 10))), col)
	end
end

local function footBush(m, f, rng, th)
	for _ = 1, rng:NextInteger(2, 3) do
		local d = rng:NextNumber(3, 5.4)
		local c = f * CFrame.new(rng:NextNumber(-4, 4), d * 0.4, rng:NextNumber(2.5, 5))
		blob(m, "Bush", V3(d, d * 0.8, d), c, th.accent)
		for k = 0, 2 do
			local a = k * 2.1
			blob(m, "BushTuft", V3(d * 0.45, d * 0.36, d * 0.45), c * CFrame.new(math.cos(a) * d * 0.38, d * 0.12, math.sin(a) * d * 0.38), th.accent:Lerp(C(0, 0, 0), 0.12))
		end
		blob(m, "BushShine", V3(d * 0.4, d * 0.2, d * 0.36), c * CFrame.new(-d * 0.1, d * 0.34, -d * 0.1), th.accent:Lerp(C(255, 255, 255), 0.25))
		if rng:NextNumber() < 0.5 then
			for k = 0, 3 do
				local a = k * 1.6 + 0.4
				blob(m, "Berry", V3(0.6, 0.6, 0.6), c * CFrame.new(math.cos(a) * d * 0.46, d * 0.1, math.sin(a) * d * 0.46), C(236, 70, 90))
			end
		end
	end
end

local function footPost(m, f, rng, th)
	local h = rng:NextNumber(7, 11)
	cylY(m, "Post", 1.4, h, f * CFrame.new(0, h / 2, 4), th.wood)
	mk(m, "PostFoot", V3(3, 1, 3), f * CFrame.new(0, 0.5, 4), th.dark)
	mk(m, "PostFoot2", V3(2.2, 0.7, 2.2), f * CFrame.new(0, 1.3, 4), th.dark)
	cylY(m, "PostRing", 1.7, 0.4, f * CFrame.new(0, h * 0.7, 4), th.dark)
	mk(m, "Head", V3(2.4, 2.4, 2.4), f * CFrame.new(0, h + 0.8, 4), th.glow, { mat = NEON, alpha = 0.12 })
	for k = 0, 3 do
		local a = rad(45 + k * 90)
		mk(m, "Cage", V3(0.3, 2.6, 0.3), f * CFrame.new(math.cos(a) * 1.35, h + 0.8, 4 + math.sin(a) * 1.35), th.dark)
	end
	mk(m, "Hat", V3(3.4, 0.8, 3.4), f * CFrame.new(0, h + 2.2, 4), th.dark)
	pyramid(m, "HatTop", 2.6, 1.4, f * CFrame.new(0, h + 2.6, 4), th.dark)
	blob(m, "HatKnob", V3(0.7, 0.7, 0.7), f * CFrame.new(0, h + 4.2, 4), C(246, 200, 84))
end

local function footPlanks(m, f, rng, th)
	local n = rng:NextInteger(2, 3)
	for i = 1, n do
		mk(m, "Plank", V3(0.9, rng:NextNumber(6, 9), 3.2), f * CFrame.new((i - 2) * 1.4, 3.4, 2.6)
			* CFrame.Angles(rad(rng:NextNumber(-14, -6)), 0, rad(rng:NextNumber(-8, 8))), th.wood)
	end
end

local FOOTS = { footCrate, footBarrel, footRocks, footBush, footPost, footPlanks }

local FOOT_ACCENT = {}

FOOT_ACCENT.meadow = function(m, f, rng, th)
	-- тюк сена: торцы светлее, две обвязки, вилы прислонены, соломинки
	local c = f * CFrame.new(0, 2.2, 3.6)
	cylZ(m, "Hay", 4.4, 5.4, c, C(240, 206, 120))
	for k = -1, 1, 2 do
		cylZ(m, "HayEnd", 3.8, 0.2, c * CFrame.new(0, 0, k * 2.75), C(250, 226, 150))
		cylZ(m, "HayTie", 4.6, 0.35, c * CFrame.new(0, 0, k * 1.3), th.dark)
	end
	for i = 1, 5 do
		mk(m, "Straw", V3(0.15, 0.15, 1.8), c * CFrame.new(rng:NextNumber(-2, 2), rng:NextNumber(1.6, 2.2), rng:NextNumber(-2, 2)) * CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(0, 3), 0), C(250, 226, 150))
	end
	mk(m, "ForkHandle", V3(0.4, 7, 0.4), f * CFrame.new(3.2, 3.2, 2.2) * CFrame.Angles(rad(-14), 0, rad(-10)), th.wood)
	for k = -1, 1 do
		mk(m, "ForkTine", V3(0.2, 1.6, 0.2), f * CFrame.new(3.8 + k * 0.4, 7.2, 1.3) * CFrame.Angles(rad(-14), 0, rad(-10)), th.dark)
	end
end

FOOT_ACCENT.tropics = function(m, f, rng, th)
	cylY(m, "Amphora", 3, 4.4, f * CFrame.new(0, 2.2, 3.4), th.accent)
	cylY(m, "Neck", 1.4, 1.6, f * CFrame.new(0, 5.2, 3.4), th.dark)
	blob(m, "Sand", V3(9, 1.6, 4.4), f * CFrame.new(rng:NextNumber(-3, 3), 0.6, 3.4), C(246, 220, 156))
end

FOOT_ACCENT.jungle = function(m, f, rng, th)
	for i = 1, 4 do
		local a = rad(-40 + i * 26)
		blob(m, "Frond", V3(6.4, 0.7, 2.2), f * CFrame.new(0, 1.6 + i * 0.4, 3.4) * CFrame.Angles(0, 0, a), th.accent)
	end
	blob(m, "Log", V3(7, 2.2, 2.2), f * CFrame.new(rng:NextNumber(-4, 4), 1.1, 4.4), th.wood)
end

FOOT_ACCENT.ocean = function(m, f, rng, _th)
	for _ = 1, 3 do
		blob(m, "Shell", V3(2.4, 1.2, 2), f * CFrame.new(rng:NextNumber(-5, 5), 0.7, rng:NextNumber(2, 5)), C(255, 236, 214))
	end
	cylY(m, "Kelp", 1.1, rng:NextNumber(5, 8), f * CFrame.new(rng:NextNumber(-3, 3), 3.4, 3.4), C(86, 156, 96))
end

FOOT_ACCENT.sakura = function(m, f, _rng, th)
	mk(m, "LanternBase", V3(3.4, 1.4, 3.4), f * CFrame.new(0, 0.7, 3.8), th.stone)
	cylY(m, "LanternStem", 1.4, 3, f * CFrame.new(0, 2.6, 3.8), th.stone)
	mk(m, "LanternBox", V3(3, 2.6, 3), f * CFrame.new(0, 5.4, 3.8), th.stone)
	mk(m, "LanternGlow", V3(2, 1.8, 2), f * CFrame.new(0, 5.4, 3.8), th.glow, { mat = NEON, alpha = 0.2 })
	wedge(m, "LanternCap", V3(4.4, 1.6, 4.4), f * CFrame.new(0, 7.2, 3.8), th.dark)
end

FOOT_ACCENT.mushroom = function(m, f, rng, th)
	for i = 1, 3 do
		local d = rng:NextNumber(2.4, 4.4)
		cylY(m, "Stipe", d * 0.35, d * 0.9, f * CFrame.new((i - 2) * 3, d * 0.45, 3.4), C(240, 232, 214))
		blob(m, "Cap", V3(d, d * 0.6, d), f * CFrame.new((i - 2) * 3, d * 1.05, 3.4), th.accent)
		blob(m, "Glow", V3(d * 0.8, 0.5, d * 0.8), f * CFrame.new((i - 2) * 3, d * 0.82, 3.4), th.glow,
			{ mat = NEON, alpha = 0.25 })
	end
end

FOOT_ACCENT.crystal = function(m, f, rng, th)
	for i = 1, 3 do
		local h = rng:NextNumber(3, 6)
		mk(m, "Spike", V3(1.6, h, 1.6), f * CFrame.new((i - 2) * 2.4, h / 2, 3.4)
			* CFrame.Angles(rad(rng:NextNumber(-10, 10)), rad(45), rad(rng:NextNumber(-10, 10))),
			th.accent, { mat = NEON, alpha = 0.15 })
	end
	blob(m, "Rubble", V3(7, 1.6, 3.4), f * CFrame.new(0, 0.7, 3.4), th.dark)
end

FOOT_ACCENT.volcano = function(m, f, rng, th)
	blob(m, "Slag", V3(7, 2.4, 4), f * CFrame.new(0, 1.1, 3.6), th.dark)
	for _ = 1, 3 do
		blob(m, "Coal", V3(1.6, 1.2, 1.6), f * CFrame.new(rng:NextNumber(-4, 4), 1.6, rng:NextNumber(2.5, 5)),
			th.accent, { mat = NEON, alpha = 0.25 })
	end
	mk(m, "Basalt", V3(2.2, rng:NextNumber(4, 7), 2.2), f * CFrame.new(rng:NextNumber(-5, 5), 3, 4)
		* CFrame.Angles(0, rad(30), 0), th.stone)
end

FOOT_ACCENT.cosmos = function(m, f, rng, th)
	blob(m, "Crater", V3(9, 1.2, 5), f * CFrame.new(0, 0.5, 3.6), th.dark)
	mk(m, "Chunk", V3(3, 2.4, 2.6), f * CFrame.new(rng:NextNumber(-3, 3), 1.4, 3.6)
		* CFrame.Angles(0, rng:NextNumber(0, 3), rad(12)), th.stone)
	blob(m, "Spark", V3(1.2, 1.2, 1.2), f * CFrame.new(rng:NextNumber(-4, 4), 2.6, 3.4), th.glow,
		{ mat = NEON, alpha = 0.2 })
end

FOOT_ACCENT.sky = function(m, f, rng, th)
	for i = 1, 2 do
		blob(m, "Puff", V3(rng:NextNumber(5, 8), 2.4, 4), f * CFrame.new((i - 1.5) * 4, 1.4, 3.6), C(255, 255, 255))
	end
	for _ = 1, 3 do
		blob(m, "Flower", V3(1.6, 1.4, 1.6), f * CFrame.new(rng:NextNumber(-5, 5), 1.2, rng:NextNumber(2.5, 5)), th.accent)
	end
end

----------------------------------------------------------------
-- СИЛУЭТ НА МАКУШКЕ СТЕНЫ
----------------------------------------------------------------
-- ДЕРЕВЬЕВ НА МАКУШКЕ СТЕНЫ НЕТ (22 сентября 2026; владелец по кадру
-- в джунглях: «убери это дерево»): из коридора видно только то, что выше
-- шапки, и ствол в 10–18 студов (да ещё ×1.3–1.9) читался голой палкой
-- с шапкой листвы на конце. Деревья на шапке ставит тул локаций (`capStep`),
-- там они сидят кроной у самой кромки и смотрятся как надо.
-- БАШЕНОК-КУБОВ НЕТ (22 сентября 2026, владелец: «и этот кубик убери»):
-- гладкий блок над стеной читался кубом — ни чанков, ни фактуры, в отличие
-- от надстроек `crownRun`, которые лентой идут вдоль стены.
-- «ШПИЛИ С ТРЕМЯ ШИПАМИ» СНЯТЫ (26 сентября 2026; владелец: «столбы
-- с тремя шипами по всем локациям — непонятно, что это»): тонкий столб
-- с пирамидой и шаром поверх и «руины» из трёх брусков с земли читались
-- шипами. Вместо них КРУГЛАЯ БАШЕНКА: цоколь, пояса, светящиеся бойницы,
-- венец зубцов по кругу, островерхая крыша ступенями, флажок. Тема меняет
-- макушку (космос — купол обсерватории с антенной, небо — золотой купол),
-- у луга, джунглей и сакуры вперемешку с деревьями.
-- деревья на макушке стены сняты (владелец: «на первой локации деревья
-- с очень высоким стволом на стенах — убрать вообще»)
local CROWN_KIND = {}
local CROWN_DEFAULT = { "turret" }

local function crownPiece(m, f, th, rng, kind)
	if kind == "turret" then
		-- ДВА ВИДА БАШЕНКИ, ЧАСТИ НЕ ВХОДЯТ ДРУГ В ДРУГА (26 сентября 2026;
		-- владелец: «на башнях части залазят друг на друга и багается» —
		-- нижний барабан крыши резал зубцы). С крышей — зубцов нет, крыша
		-- лежит на карнизе; с зубцами — крыши нет, над венцом флаг.
		local h = rng:NextNumber(10, 16)
		local d = rng:NextNumber(8, 10)
		local z = -1.4
		local stone = th.stone
		cylY(m, "TurretBase", d + 1.6, 2.4, f * CFrame.new(0, 1.2, z), th.dark)
		cylY(m, "Turret", d, h, f * CFrame.new(0, 2.4 + h / 2, z), stone)
		-- пояса кладки через ряд и тёмные швы
		for r = 1, math.floor(h / 3.2) do
			cylY(m, "Course", d + 0.3, 0.35, f * CFrame.new(0, 2.4 + r * 3.2, z), stone:Lerp(th.dark, 0.35))
		end
		cylY(m, "TurretBand", d + 0.8, 0.9, f * CFrame.new(0, 2.4 + h * 0.4, z), th.dark)
		for i = 0, 2 do
			local a = rad(-60 + i * 60)
			local cf = f * CFrame.new(0, 2.4 + h * 0.66, z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, d / 2 + 0.05)
			mk(m, "Slit", V3(1.1, 2.6, 0.3), cf, th.glow, { mat = NEON, alpha = 0.25 })
			mk(m, "SlitFrame", V3(1.9, 0.5, 0.5), cf * CFrame.new(0, 1.55, 0.1), th.dark)
			mk(m, "SlitSill", V3(1.9, 0.4, 0.6), cf * CFrame.new(0, -1.5, 0.12), th.dark)
		end
		-- дверца у подножия на стороне коридора
		local dc = f * CFrame.new(0, 3.9, z + d / 2 + 0.05)
		mk(m, "Door", V3(2.2, 3, 0.3), dc, th.wood)
		cylZ(m, "DoorArch", 2.2, 0.3, dc * CFrame.new(0, 1.5, 0), th.wood)
		local top = 2.4 + h
		cylY(m, "Corbel", d + 2.4, 1.4, f * CFrame.new(0, top + 0.7, z), th.dark)
		for i = 0, 7 do
			local a = rad(i * 45 + 22.5)
			mk(m, "Console", V3(0.9, 1.2, 1.2), f * CFrame.new(0, top - 0.6, z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, d / 2 + 0.6), th.dark)
		end
		if th == TH.cosmos then
			blob(m, "Dome", V3(d, d * 0.8, d), f * CFrame.new(0, top + 1.6, z), C(200, 206, 226))
			mk(m, "DomeSlot", V3(1.4, d * 0.42, 0.6), f * CFrame.new(0, top + 3.2, z + d * 0.42) * CFrame.Angles(rad(-30), 0, 0), C(20, 22, 40))
			mk(m, "Antenna", V3(0.4, 6, 0.4), f * CFrame.new(1.6, top + 6, z), th.dark)
			blob(m, "AntennaTip", V3(1, 1, 1), f * CFrame.new(1.6, top + 9.2, z), th.glow, { mat = NEON })
		elseif th == TH.sky then
			blob(m, "Dome", V3(d, d * 0.9, d), f * CFrame.new(0, top + 1.6, z), th.accent)
			blob(m, "DomeTip", V3(1.4, 2.2, 1.4), f * CFrame.new(0, top + 6.3, z), C(255, 248, 210))
		elseif rng:NextNumber() < 0.5 then
			-- с крышей: барабаны сужаются от карниза, у каждого свой пояс
			for i = 0, 4 do
				local dd = (d + 2.0) * (1 - i / 5.6)
				cylY(m, "Roof", dd, 1.6, f * CFrame.new(0, top + 2.2 + i * 1.5, z), i % 2 == 0 and th.accent or th.accent:Lerp(C(0, 0, 0), 0.15))
			end
			blob(m, "Finial", V3(1.2, 1.8, 1.2), f * CFrame.new(0, top + 10.4, z), C(246, 200, 84))
			mk(m, "FlagPole", V3(0.4, 4, 0.4), f * CFrame.new(0, top + 13, z), th.dark)
			wedge(m, "Flag", V3(0.25, 2, 3.4), f * CFrame.new(1.7, top + 14, z) * CFrame.Angles(0, rad(90), 0), th.cloth)
		else
			-- с зубцами: венец из восьми, площадка, флаг посередине
			cylY(m, "Deck", d + 1.4, 0.4, f * CFrame.new(0, top + 1.6, z), th.dark:Lerp(C(0, 0, 0), 0.2))
			for i = 0, 7 do
				local a = rad(i * 45)
				mk(m, "Merlon", V3(2, 2.2, 1.4), f * CFrame.new(0, top + 2.5, z) * CFrame.Angles(0, a, 0)
					* CFrame.new(0, 0, (d + 1.6) / 2), stone)
			end
			mk(m, "FlagPole", V3(0.4, 8, 0.4), f * CFrame.new(0, top + 5.4, z), th.dark)
			wedge(m, "Flag", V3(0.25, 2.4, 4), f * CFrame.new(2, top + 8.2, z) * CFrame.Angles(0, rad(90), 0), th.cloth)
		end
	else
		local h = rng:NextNumber(10, 18)
		cylY(m, "Trunk", 3.4, h, f * CFrame.new(0, h / 2, -1.4), th.wood)
		for i = 1, 3 do
			blob(m, "Leaf", V3(13 - i * 2, 7 - i, 11 - i * 2), f * CFrame.new(0, h + i * 3.4, -1.4), th.accent)
		end
	end
end

-- Надстройка поверх стены: длинный кусок другой высоты. Именно от них
-- стена перестаёт быть ровной плитой — линия верха ходит ступенями.
local function crownRun(m, side, face, z, len, th, rng)
	local h = rng:NextNumber(7, 19)
	local f = CFrame.fromMatrix(V3(side * (face + 3.2), 36, z), V3(0, 0, side), V3(0, 1, 0))
	mk(m, "Run", V3(len, h, 7.4), f * CFrame.new(0, h / 2, -1.6), th.stone)
	mk(m, "RunCap", V3(len + 2.2, 2.2, 9), f * CFrame.new(0, h + 1.1, -1.6), th.accent)
	-- зубцы через один
	local n = math.max(2, math.floor(len / 9))
	for i = 0, n do
		if i % 2 == 0 then
			mk(m, "Merlon", V3(4.4, 3.4, 5.4), f * CFrame.new(-len / 2 + (i / n) * len, h + 3.6, -1.6), th.stone)
		end
	end
	-- бойница и знамя кое-где
	if rng:NextNumber() < 0.5 then
		mk(m, "Slit", V3(1.6, 4.4, 1), f * CFrame.new(rng:NextNumber(-len / 3, len / 3), h * 0.5, 2.2), C(30, 28, 36))
	end
	if rng:NextNumber() < 0.45 then
		banner(m, f * CFrame.new(rng:NextNumber(-len / 3, len / 3), h - 1, 2.6), 6, 11, th.cloth, th.dark, th.emblem)
	end
end

----------------------------------------------------------------
-- Сборка
----------------------------------------------------------------
local T = {}

local function wallBodies()
	local out = {}
	for _, p in ipairs(workspace.Map.Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Size.Y >= 30 and p.Size.Z > p.Size.X then
			table.insert(out, p)
		end
	end
	return out
end

local function faceAt(bodies, side, z)
	local best = nil
	for _, p in ipairs(bodies) do
		if (p.Position.X > 0) == (side > 0) then
			local z0, z1 = p.Position.Z - p.Size.Z / 2, p.Position.Z + p.Size.Z / 2
			if z >= z0 - 1 and z <= z1 + 1 then
				local face = math.abs(p.Position.X) - p.Size.X / 2
				if not best or face < best then
					best = face
				end
			end
		end
	end
	return best
end

local RAY = RaycastParams.new()
RAY.FilterType = Enum.RaycastFilterType.Exclude

local function groundAt(x, z)
	RAY.FilterDescendantsInstances = {
		workspace.Map:FindFirstChild("Scenery"), workspace.Map:FindFirstChild("Path"),
		workspace.Map:FindFirstChild("DigSpots"), workspace:FindFirstChild("AmbienceProps"),
	}
	local hit = workspace:Raycast(V3(x, 60, z), V3(0, -120, 0), RAY)
	return hit and hit.Position.Y or 0
end

-- рама у лица стены: +X вдоль стены, +Y вверх, +Z в коридор
local function wallFrame(side, face, z, y)
	return CFrame.fromMatrix(V3(side * face, y, z), V3(0, 0, side), V3(0, 1, 0))
end

-- ДЕКОР ИЗ-ПОД ПОСТРОЙКИ УБИРАЕТСЯ (22 сентября 2026; владелец по кадру
-- джунглей: «и тут дерево в храме убери»). Тул локаций отрабатывает раньше
-- и про постройки не знает: пальмы, лианы и деревья оказывались внутри
-- храма и торчали сквозь его ярусы. После каждой постройки её след по XZ
-- вычищается от моделей убранства локации.
local function sweepDecor(folder, cf, size)
	local cart = folder and folder:FindFirstChild("cartoon")
	if not cart then
		return 0
	end
	local hx, hz = size.X / 2 + 4, size.Z / 2 + 4
	local gone = 0
	-- ТОЛЬКО УБРАНСТВО. Первая версия обходила всё в `cartoon` — и Cliffs:
	-- пролёты утёса попадали центром в след постройки и сносились, стена
	-- за постройкой оставалась голым телом без камней (владелец: «в сакуре
	-- правая стена не отображается в камешках», «за грибными домиками стена
	-- поломалась», «полые стены в пещере и лаве»).
	for _, grp in ipairs({ cart:FindFirstChild("Decor") }) do
		if grp then
			for _, d in ipairs(grp:GetChildren()) do
				if d:IsA("Model") then
					local q = d:GetPivot().Position
					if math.abs(q.X - cf.X) < hx and math.abs(q.Z - cf.Z) < hz then
						d:Destroy()
						gone += 1
					end
				end
			end
		end
	end
	return gone
end

-- Деревья и кусты на шапке утёса (модели внутри `cartoon.Cliffs.Cliff`)
-- под башенкой, надстройкой и постройкой — сносятся: иначе крона стоит
-- внутри башни или ствол растёт из надстройки
local function sweepCap(folder, cf, size)
	local cart = folder and folder:FindFirstChild("cartoon")
	local cl = cart and cart:FindFirstChild("Cliffs")
	if not cl then
		return 0
	end
	local hx, hz = size.X / 2 + 8, size.Z / 2 + 8
	local gone = 0
	for _, cliff in ipairs(cl:GetChildren()) do
		for _, d in ipairs(cliff:GetChildren()) do
			if d:IsA("Model") then
				local q = d:GetPivot().Position
				if math.abs(q.X - cf.X) < hx and math.abs(q.Z - cf.Z) < hz then
					d:Destroy()
					gone += 1
				end
			end
		end
	end
	return gone
end

-- РАЗВОД СОВПАДАЮЩИХ ГРАНЕЙ (22 сентября 2026; владелец по кадрам ворот
-- вулкана и тележки пещеры: «блок в блоке и друг на друга накладывается
-- и не красиво выглядит», «на каждой»). Две грани в одной плоскости
-- мерцают при движении камеры — это и есть тёмные полосы по краю крыши
-- и «второй кубик» в вагонетке. Правится не руками по десяти строителям,
-- а одним проходом по готовой постройке:
--   • деталь, целиком спрятанная внутри непрозрачной, — сносится
--     (её не видно, а в кадр и в сборку она входит);
--   • у пары деталей одной ориентации, чьи грани совпали, МЕНЬШАЯ
--     выдвигается на 0.16 наружу — накладка остаётся накладкой,
--     а шва в одной плоскости больше нет.
-- Сдвиг РАЗНЫЙ у разных деталей и проход повторяется: один и тот же
-- сдвиг на всех ставил накладку вровень уже с третьей деталью, и число
-- совпадений не падало, а росло.
local FLUSH_TOL, FLUSH_PASSES = 0.12, 3

local function deconflictPass(root, pass)
	local fixed, killed = 0, 0
	for _, m in ipairs(root:GetDescendants()) do
		if m:IsA("Model") then
			local ps = {}
			for _, d in ipairs(m:GetChildren()) do
				if d:IsA("BasePart") then
					table.insert(ps, d)
				end
			end
			for i = 1, #ps do
				for j = 1, #ps do
					local A, B = ps[i], ps[j]
					if i ~= j and A.Parent and B.Parent
						and A.Size.X * A.Size.Y * A.Size.Z >= B.Size.X * B.Size.Y * B.Size.Z
						and math.abs(A.CFrame.RightVector:Dot(B.CFrame.RightVector)) > 0.999
						and math.abs(A.CFrame.UpVector:Dot(B.CFrame.UpVector)) > 0.999 then
						local d = A.CFrame:PointToObjectSpace(B.Position)
						local sa, sb = A.Size, B.Size
						local hit, within = true, true
						local ov = { }
						for _, ax in ipairs({ "X", "Y", "Z" }) do
							local ha, hb = sa[ax] / 2, sb[ax] / 2
							local o = math.min(d[ax] + hb, ha) - math.max(d[ax] - hb, -ha)
							ov[ax] = o
							if o <= 0.05 then hit = false end
							if math.abs(d[ax]) + hb > ha + 0.05 then within = false end
						end
						-- «спрятана внутри» верно только для КОРОБКИ: у эллипсоида, цилиндра
						-- и клина коробка шире тела, и пятна на шляпке гриба, лежащие на
						-- коже эллипсоида, сносились как «внутри» (26 сентября 2026)
						local boxy = A.ClassName == "Part" and A.Shape == Enum.PartType.Block
							and not A:FindFirstChildOfClass("SpecialMesh")
						if hit and within and boxy and A.Transparency <= 0.05 and A.Material ~= Enum.Material.Neon then
							B:Destroy()
							killed += 1
						elseif hit then
							for k, ax in ipairs({ "X", "Y", "Z" }) do
								local ha, hb = sa[ax] / 2, sb[ax] / 2
								local other = true
								for _, bx in ipairs({ "X", "Y", "Z" }) do
									if bx ~= ax and ov[bx] < math.min(sa[bx], sb[bx]) * 0.3 then other = false end
								end
								if other and B.Parent then
									local dir = ({ A.CFrame.RightVector, A.CFrame.UpVector, A.CFrame.LookVector })[k]
									local push = 0.14 + ((i * 7 + j * 3 + pass * 2) % 5) * 0.02
									if math.abs((d[ax] + hb) - ha) < FLUSH_TOL then
										B.CFrame = B.CFrame + dir * push
										fixed += 1
									elseif math.abs((d[ax] - hb) + ha) < FLUSH_TOL then
										B.CFrame = B.CFrame - dir * push
										fixed += 1
									end
								end
							end
						end
					end
				end
			end
		end
	end
	return fixed, killed
end

local function deconflict(root)
	local fixed, killed = 0, 0
	for pass = 1, FLUSH_PASSES do
		local f, k = deconflictPass(root, pass)
		fixed += f
		killed += k
		if f == 0 then
			break
		end
	end
	return fixed, killed
end

local function zoneFolder(zone)
	local sc = workspace.Map:FindFirstChild("Scenery")
	return sc and sc:FindFirstChild(zone.id .. "_" .. zone.theme)
end

function T.clear(list)
	local n = 0
	for _, zone in ipairs(Config.zones) do
		if not list or table.find(list, zone.id) then
			local f = zoneFolder(zone)
			local old = f and f:FindFirstChild(ROOT)
			if old then
				for _, d in ipairs(old:GetDescendants()) do
					if d:IsA("BasePart") then
						n += 1
					end
				end
				old:Destroy()
			end
		end
	end
	return "снесено деталей: " .. n
end

function T.build(list)
	local bodies = wallBodies()
	local report = {}
	for _, zone in ipairs(Config.zones) do
		if not list or table.find(list, zone.id) then
			local folder = zoneFolder(zone)
			local th = TH[zone.theme]
			if folder and th then
				local old = folder:FindFirstChild(ROOT)
				if old then
					old:Destroy()
				end
				local m = Instance.new("Model")
				m.Name = ROOT
				m.Parent = folder
				local rng = Random.new(zone.id * 977 + 13)
				local z0, z1 = zone.z0, zone.z1
				local L = z1 - z0

				-- Занятые места на каждой стене. Крупное (пилон, постройка)
				-- застолбило свой кусок, и мелочь мимо него не ставится:
				-- иначе ящик оказывается внутри колонны, а гобелен — поверх
				-- маяка. Ширина запаса у каждого своя.
				local taken = { [1] = {}, [-1] = {} }
				local function busy(side, z, gap)
					for _, t in ipairs(taken[side]) do
						if math.abs(t.z - z) < gap + t.w then
							return true
						end
					end
					return false
				end
				local function claim(side, z, w)
					table.insert(taken[side], { z = z, w = w })
				end

				-- одна точка постановки на все слои: грань стены, земля
				-- под ней лучом, рама и масштаб
				local function place(parent, name, side, z, back, builder, scale, sink)
					local face = faceAt(bodies, side, z)
					if not face then
						return nil
					end
					local y = groundAt(side * (face - back), z)
					local piece = Instance.new("Model")
					piece.Name = name
					piece.Parent = parent
					-- sink уводит лицо ВНУТРЬ стены: постройка выступает в коридор
					-- ровно на (глубина − sink), стена её прикусывает
					local base = wallFrame(side, face + (sink or 0), z, y)
					builder(piece, base, rng, th)
					piece.WorldPivot = base
					if scale then
						piece:ScaleTo(scale)
					end
					local pcf, psz = piece:GetBoundingBox()
					if pcf.Y + psz.Y / 2 > 34 then
						sweepCap(folder, pcf.Position, psz)
					end
					return piece
				end

				-- 1. ВХОДНАЯ ПАРА ПИЛОНОВ. Ворота с перекладиной над дорогой
				--    сняты по слову владельца («убери арки»), и смену локации
				--    держат две колонны повыше обычных — по бокам, в коридоре
				--    над головой ничего.
				local pylons = Instance.new("Model")
				pylons.Name = "Pylons"
				pylons.Parent = m
				local count = 0
				for _, side in ipairs({ 1, -1 }) do
					local z = z0 + 18
					if place(pylons, "Pylon", side, z, 8, PYLON[zone.theme], 2.15) then
						claim(side, z, 16)
						count += 1
					end
				end

				-- 2. постройки: четыре на локацию, стороны через одну
				local lands = Instance.new("Model")
				lands.Name = "Landmarks"
				lands.Parent = m
				local landN = 0
				-- у луга построек ДВЕ, и обе в дальней половине (22 сентября
				-- 2026, владелец по кадру с базы: «эти 2 башни убери и оставь
				-- вторые две») — локация короткая, четыре мельницы подряд
				-- читались повтором прямо от ворот
				-- ДО ГРИБОВ ВКЛЮЧИТЕЛЬНО — ПО ДВЕ (22 сентября 2026, владелец:
				-- «до локации с грибами включительно оставь только по 2
				-- декорации эти большие»); у луга обе в дальней половине
				-- («эти 2 башни убери и оставь вторые две»), глубже — четыре.
				local swept = 0
				local FEW = { meadow = true, tropics = true, jungle = true, ocean = true, sakura = true, mushroom = true }
				local spots = (zone.theme == "meadow")
					and { { 0.63, 1 }, { 0.85, -1 } }
					or (FEW[zone.theme] and { { 0.32, 1 }, { 0.74, -1 } })
					or { { 0.2, 1 }, { 0.42, -1 }, { 0.63, 1 }, { 0.85, -1 } }
				-- насколько постройка утоплена В СТЕНУ: пирамида майя 30 в глубину
				-- вылезала на полкоридора (владелец: «на джунглях чуть выдвинь
				-- постройки за стену, чтобы не так сильно залазили на локацию»)
				local SINK = { jungle = 15, tropics = 8, volcano = 7, sky = 6 }
				local landSpots = {}
				local sink = SINK[zone.theme] or 0
				for _, spot in ipairs(spots) do
					local frac, side = spot[1], spot[2]
					local z = z0 + L * frac
					local lm = place(lands, "Landmark", side, z, 10, LAND[zone.theme], 1.55, sink)
					if lm then
						-- постройка приезжает к игроку ЦЕЛИКОМ: по кускам ось мельницы
						-- опаздывала, и клиент крутил её вокруг чужой точки
						pcall(function() lm.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end)
						claim(side, z, 30)
						landN += 1
						local lcf, lsize = lm:GetBoundingBox()
						swept += sweepDecor(folder, lcf.Position, lsize)
						swept += sweepCap(folder, lcf.Position, lsize)
						table.insert(landSpots, { side = side, z0 = lcf.Z - lsize.Z / 2, z1 = lcf.Z + lsize.Z / 2 })
					end
				end

				-- 2б. ФИНАЛ У ТОРЦА КАРТЫ (последняя локация): торец — стена,
				-- в которую упирается забег, и он был голым утёсом
				if zone.id == #Config.zones then
					local endFace = nil
					for _, p in ipairs(workspace.Map.Walls:GetChildren()) do
						if p:IsA("BasePart") and p.Size.Y >= 30 and p.Size.X > p.Size.Z then
							local fz = p.Position.Z - p.Size.Z / 2
							if fz > z1 - 20 and (not endFace or fz < endFace) then
								endFace = fz
							end
						end
					end
					if endFace then
						local fin = Instance.new("Model")
						fin.Name = "Finale"
						fin.Parent = lands
						local y = groundAt(0, endFace - 30)
						-- рама торца: +Z в коридор (к −Z мира), +X вдоль стены
						local base = CFrame.fromMatrix(V3(0, y, endFace), V3(-1, 0, 0), V3(0, 1, 0))
						finale(fin, base, th, rng)
						fin.WorldPivot = base
						fin:ScaleTo(1.55)
						landN += 1
						local lcf, lsize = fin:GetBoundingBox()
						swept += sweepDecor(folder, lcf.Position, lsize)
					end
				end

				-- 3. пилоны вдоль обеих стен, чаще прежнего
				for _, side in ipairs({ 1, -1 }) do
					local z = z0 + 58
					while z < z1 - 36 do
						if not busy(side, z, 24) then
							if place(pylons, "Pylon", side, z, 8, PYLON[zone.theme], rng:NextNumber(1.15, 1.5)) then
								claim(side, z, 10)
								count += 1
							end
						end
						z += rng:NextNumber(58, 94)
					end
				end

				-- 4. ОБВЕС: то, что висит между пилонами
				local trims = Instance.new("Model")
				trims.Name = "Trim"
				trims.Parent = m
				local trimN = 0
				for _, side in ipairs({ 1, -1 }) do
					local z = z0 + rng:NextNumber(24, 44)
					while z < z1 - 22 do
						-- занято крупным — не пропускаем шаг целиком, а подходим
						-- ближе: иначе вокруг каждой постройки зияло по сорок
						-- студов голой стены
						if busy(side, z, 6) then
							z += 12
						else
							local fn = (rng:NextNumber() < 0.42) and INF_ACCENT[zone.theme]
								or INFILL[rng:NextInteger(1, #INFILL)]
							if place(trims, "Trim", side, z, 6, fn, rng:NextNumber(0.95, 1.3)) then
								trimN += 1
							end
							z += rng:NextNumber(22, 38)
						end
					end
				end

				-- 5. ПОДНОЖИЕ: мелочь у стыка стены с землёй
				local foots = Instance.new("Model")
				foots.Name = "Foot"
				foots.Parent = m
				local footN = 0
				for _, side in ipairs({ 1, -1 }) do
					local z = z0 + rng:NextNumber(18, 36)
					while z < z1 - 16 do
						if busy(side, z, 4) then
							z += 10
						else
							local fn = (rng:NextNumber() < 0.4) and FOOT_ACCENT[zone.theme]
								or FOOTS[rng:NextInteger(1, #FOOTS)]
							if place(foots, "Foot", side, z, 6, fn, rng:NextNumber(0.9, 1.35)) then
								footN += 1
							end
							z += rng:NextNumber(24, 40)
						end
					end
				end

				-- 6. силуэт на макушке стены
				local crown = Instance.new("Model")
				crown.Name = "Crown"
				crown.Parent = m
				local crowns = 0
				for _, side in ipairs({ 1, -1 }) do
					local z = z0 + rng:NextNumber(40, 100)
					while z < z1 - 36 do
						local face = faceAt(bodies, side, z)
						-- НЕ НАД ПОСТРОЙКОЙ (26 сентября 2026; владелец: «за второй
						-- мельницей башня стоит так себе — убрать»): башенка и
						-- надстройка у постройки спорили с её силуэтом
						local nearLand = false
						for _, ls in ipairs(landSpots) do
							if ls.side == side and z > ls.z0 - 50 and z < ls.z1 + 50 then
								nearLand = true
							end
						end
						if face and not nearLand then
							local cm = Instance.new("Model")
							cm.Name = "CrownPiece"
							cm.Parent = crown
							if rng:NextNumber() < 0.55 then
								crownRun(cm, side, face, z, rng:NextNumber(44, 96), th, rng)
							else
								local kinds = CROWN_KIND[zone.theme] or CROWN_DEFAULT
								local kind = kinds[rng:NextInteger(1, #kinds)]
								local base = wallFrame(side, face, z, 36)
								crownPiece(cm, base, th, rng, kind)
								cm.WorldPivot = base
								cm:ScaleTo(rng:NextNumber(1.3, 1.9))
							end
							crowns += 1
							-- деревья, которые тул локаций посадил на шапку утёса,
							-- из-под башенки и надстройки убираются (владелец: «в башне
							-- стоит дерево», «дерево в стене стоит»)
							local ccf, csz = cm:GetBoundingBox()
							swept += sweepCap(folder, ccf.Position, csz)
						end
						z += rng:NextNumber(58, 104)
					end
				end

				local fixed, killed = deconflict(m)
				local parts = 0
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("BasePart") then
						parts += 1
					end
				end
				table.insert(report, string.format(
					"%d %s: пилонов %d, построек %d, обвеса %d, подножия %d, макушки %d — %d деталей"
						.. " (швов разведено %d, спрятанных снесено %d, декора убрано %d)",
					zone.id, zone.theme, count, landN, trimN, footN, crowns, parts, fixed, killed, swept))
			end
		end
	end
	return table.concat(report, "\n")
end

return T
