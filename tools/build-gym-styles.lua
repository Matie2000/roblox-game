--!nocheck
-- ПЛОЩАДКА ВЫБОРА ГРИФА — `workspace.GymStyles` (22 сентября 2026;
-- владелец по кадрам чужой игры: «каждый гриф должен быть прикольным,
-- ты с ним приседаешь и так качаешь себе скорость; сделай грифы
-- и на них эффекты — я выберу, что оставляем»).
--
-- ГРИФ УДЛИНЁН И АНАТОМИЯ ПЕРЕДЕЛАНА (26 сентября 2026; владелец:
-- «гантельки ещё переделать, чтобы сам гриф был чуть-чуть длиннее,
-- выглядели естественнее; добавь максимально много деталей и
-- усилий и внимания всем гантелькам»). Длина 10.5 → 13.6 (кисти
-- по-прежнему на ±2.2 — хват не двигался). Между хватом и
-- тематическим навершием теперь настоящая анатомия штанги —
-- общий узел `harness()`: плечо, гильза-втулка с насечкой, бушинг,
-- фиксирующий хомут с двумя болтами, два стальных диска убывающего
-- калибра (big→small) — и только ПОСЛЕ них тематическое навершие
-- каждого варианта (сдвинуто наружу на ту же величину). Узел один
-- на все двенадцать, красится в цвета темы — «стиль поверх
-- анатомии», а не вместо неё.
--
-- Гриф лежит НА ПЛЕЧАХ, поэтому мерится по персонажу: длина 13.6
-- (кисти на ±2.2, блины снаружи плеч), блин 3.4–4 в диаметре.
-- На площадке всё ×SCALE, чтобы разглядеть; рядом манекен 5.5
-- в полуприседе с грифом ИГРОВОГО размера — так видно правду.
--
-- Двенадцать грифов, два ряда по шесть, дальний ряд — начало лестницы:
--   1 ДЕРЕВО      (Gym Trainer)  7 КОМЕТА    (Comet)
--   2 САМУРАЙ     (Samurai)      8 СЕРАФ     (Seraph)
--   3 МЕДУЗА      (Jellyfish)    9 СКОРПИОН  (Scorpion)
--   4 ОСЬМИНОГ    (Octopus)     10 АЛМАЗ     (альтернатива)
--   5 ВАЛЬКИРИЯ   (Valkyrie)    11 ЗОЛОТО    (альтернатива)
--   6 ФЕНИКС      (Phoenix)     12 СЕМЕЧКО   (альтернатива, тема игры)
--
-- ДЕТАЛЕЙ МАЛО НАМЕРЕННО (12–26 на гриф): вещь в руках входит
-- в физическую сборку персонажа, потолок — дюжина-две (правило биты).
-- «Прикольность» держат цвет, неон и ЭФФЕКТЫ — Attachment, Beam,
-- ParticleEmitter и PointLight массы не имеют и в сборку не входят.
-- Частицы в кадрах Edit могут не рисоваться — ленты (Beam) рисуются.
--
-- Запуск: копия одним файлом в src/shared/GymStyleTool.luau (Rojo),
-- из песочницы MCP — загрузчик по Source: T.build() / T.clear()
-- / T.layout(). Файл из src/shared удалить после.

local V3 = Vector3.new
local C = Color3.fromRGB
local rad = math.rad

local ROOT = "GymStyles"
local CX, CZ = 1240, 290
local TOP = 1.0
-- 26 сентября 2026: площадка расширена под перемешанную линейку
-- (грифы вперемешку с предметами, 3 ряда по 8) и под второй, «оверхед»,
-- манекен в истинном игровом размере.
local PLATE_W, PLATE_D = 940, 700
local ROW_FAR, ROW_MID, ROW_NEW = -190, -20, 150
local DUMMY_Z = 300
local SCALE = 2.4
local NEON = Enum.Material.Neon

local STEEL_L = C(226, 232, 242)
local GOLD, GOLD_D = C(246, 196, 76), C(184, 132, 36)
local GRIP_D = C(34, 33, 40)
local WOOD, WOOD_D = C(168, 116, 68), C(122, 82, 48)

----------------------------------------------------------------
-- Текстуры эффектов (те же, что в src/shared/FX.luau)
----------------------------------------------------------------
local TX = {
	star = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	puff = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	ember = "rbxasset://textures/particles/explosion01_core_main.dds",
	streak = "rbxassetid://2316283203",
	energy = "rbxassetid://11624551967",
	softBar = "rbxassetid://1849531275",
	wideBar = "rbxassetid://3517446796",
	flames = "rbxassetid://9035800962",
	iceShards = "rbxassetid://12788947795",
	twinkle = "rbxassetid://10598374841",
	starCartoon = "rbxassetid://244221535",
	star4 = "rbxassetid://15268038689",
	treasureRays = "rbxassetid://1084975295",
	rayLine = "rbxassetid://1053548563",
	shinyCore = "rbxassetid://1075864321",
	snowflake = "rbxassetid://12389944487",
	bubble = "rbxassetid://6201773939",
	leaf = "rbxassetid://6602421253",
	feather = "rbxassetid://13326678344",
	cloudSoft = "rbxassetid://15271738362",
	fbBolt = "rbxassetid://12800313372",
	fbFireSparks = "rbxassetid://11862032588",
	residue = "rbxassetid://4509687978",
	lightning = "rbxassetid://115065503335017",
}

----------------------------------------------------------------
-- Кирпичики
----------------------------------------------------------------
local function mk(parent, name, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	elseif shape == "ball" then
		p.Shape = Enum.PartType.Ball
	end
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

-- эллипсоид: Block со сферическим мешем (Ball берёт наименьшую сторону)
local function blob(parent, name, size, cf, color, mat)
	local p = mk(parent, name, "block", size, cf, color, mat)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

-- ОСЬ ГРИФА — МИРОВАЯ X, длина цилиндра лежит вдоль его локальной X:
-- соосное грифу ставится БЕЗ поворота, вертикальное — Angles(0, 0, 90°).
local function cylX(m, name, len, d, cf, col, mat)
	return mk(m, name, "cyl", V3(len, d, d), cf, col, mat)
end

local function cylY(m, name, len, d, cf, col, mat)
	return mk(m, name, "cyl", V3(len, d, d), cf * CFrame.Angles(0, 0, rad(90)), col, mat)
end

local function att(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf or CFrame.new()
	a.Parent = part
	return a
end

local function seqC(a, b)
	if b then
		return ColorSequence.new(a, b)
	end
	return ColorSequence.new(a)
end

local function seqN(a, b)
	if b then
		return NumberSequence.new(a, b)
	end
	return NumberSequence.new(a)
end

local function emit(parent, spec)
	local e = Instance.new("ParticleEmitter")
	e.Texture = spec.tex or TX.star
	e.Color = spec.color or seqC(C(255, 255, 255))
	e.Size = spec.size or seqN(1)
	e.Transparency = spec.alpha or seqN(0.15, 1)
	e.Lifetime = NumberRange.new(spec.life or 0.8, (spec.life or 0.8) * 1.7)
	e.Rate = spec.rate or 8
	e.Speed = NumberRange.new(spec.speed or 2)
	e.SpreadAngle = Vector2.new(spec.spread or 40, spec.spread or 40)
	e.Rotation = NumberRange.new(-180, 180)
	e.RotSpeed = NumberRange.new(-70, 70)
	e.LightEmission = spec.le or 0.6
	e.LightInfluence = 0
	e.Acceleration = spec.accel or V3(0, 2, 0)
	e.ZOffset = spec.z or 0
	if spec.squash then
		e.Squash = spec.squash
	end
	if spec.flip then
		e.FlipbookLayout = spec.flip
		e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
	end
	if spec.orient then
		e.Orientation = spec.orient
	end
	e.Parent = parent
	return e
end

local function beam(a0, a1, spec)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Texture = spec.tex or ""
	b.Color = spec.color or seqC(C(255, 255, 255))
	b.Width0 = spec.w0 or 1
	b.Width1 = spec.w1 or spec.w0 or 1
	b.Transparency = spec.alpha or seqN(0.2)
	b.LightEmission = spec.le or 0.6
	b.LightInfluence = 0
	b.FaceCamera = spec.face ~= false
	b.Segments = spec.seg or 12
	b.CurveSize0 = spec.c0 or 0
	b.CurveSize1 = spec.c1 or 0
	b.TextureLength = spec.tlen or 4
	b.TextureSpeed = spec.tspeed or 1
	b.TextureMode = Enum.TextureMode.Wrap
	b.ZOffset = spec.z or 0
	b.Parent = a0.Parent
	return b
end

-- кольцо из ДВУХ дуг Безье (хорды дали бы панели): рама cf, радиус r
local function ring(part, cf, r, spec)
	local a = att(part, cf * CFrame.new(0, 0, r))
	local bb = att(part, cf * CFrame.new(0, 0, -r))
	local k = r * 4 / 3
	beam(a, bb, {
		tex = spec.tex, color = spec.color, w0 = spec.w, w1 = spec.w, le = spec.le or 0.8,
		alpha = spec.alpha or seqN(0.15), c0 = k, c1 = -k, seg = 18, tspeed = spec.tspeed or 0.6,
	})
	beam(bb, a, {
		tex = spec.tex, color = spec.color, w0 = spec.w, w1 = spec.w, le = spec.le or 0.8,
		alpha = spec.alpha or seqN(0.15), c0 = k, c1 = -k, seg = 18, tspeed = spec.tspeed or 0.6,
	})
end

local function lamp(part, color, range, bright)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 14
	l.Brightness = bright or 1.2
	l.Parent = part
	return l
end

----------------------------------------------------------------
-- Общие части грифа
----------------------------------------------------------------
local function shaft(m, s, len, d, col, mat)
	return cylX(m, "Bar", len * s, d * s, CFrame.new(), col, mat)
end

-- подушка на плечи посередине плюс две насечки под кисти
local function pad(m, s, col, gripCol)
	cylX(m, "Pad", 2.7 * s, 0.86 * s, CFrame.new(), col)
	for side = -1, 1, 2 do
		cylX(m, "Knurl", 1.5 * s, 0.62 * s, CFrame.new(side * 2.2 * s, 0, 0), gripCol or GRIP_D)
	end
end

local function disc(m, s, x, d, t, col, rim, mat)
	cylX(m, "Plate", t * s, d * s, CFrame.new(x * s, 0, 0), col, mat)
	if rim then
		cylX(m, "PlateRim", t * s * 0.42, d * s * 1.06, CFrame.new(x * s, 0, 0), rim)
	end
end

-- гранёный блин: три блока по 60° вокруг оси грифа
local function hexPlate(m, s, x, d, t, col, mat)
	for k = 0, 2 do
		mk(m, "Hex", "block", V3(t * s, d * s, d * s * 0.58),
			CFrame.new(x * s, 0, 0) * CFrame.Angles(k * math.pi / 3, 0, 0), col, mat)
	end
end

local function collar(m, s, x, d, col)
	cylX(m, "Collar", 0.34 * s, d * s, CFrame.new(x * s, 0, 0), col)
end

----------------------------------------------------------------
-- РЕАЛЬНАЯ АНАТОМИЯ (26 сентября 2026): плечо → гильза-втулка
-- с насечкой → бушинг → фиксирующий хомут с болтами → два стальных
-- диска убывающего калибра. Один узел на все темы, зовётся один
-- раз на КАЖДУЮ сторону (side = -1 / 1); красится цветами темы.
-- Дальше по X (после H.p2X) начинается тематическое навершие —
-- «стиль поверх анатомии».
----------------------------------------------------------------
local H = {
	shoulderX = 3.10, shoulderLen = 0.32, shoulderD = 0.80,
	sleeveX = 3.85, sleeveLen = 1.15, sleeveD = 0.56,
	ringLen = 0.24, ringD = 0.66,
	bushX = 4.65, bushLen = 0.50, bushD = 0.74,
	lockX = 4.98, lockLen = 0.26, lockD = 0.90,
	p1X = 5.34, p1D = 4.0, p1T = 0.42,
	p2X = 5.70, p2D = 3.05, p2T = 0.32,
}

local function harness(m, s, side, col)
	-- плечо — переход от хвата к гильзе
	cylX(m, "Shoulder", H.shoulderLen * s, H.shoulderD * s, CFrame.new(side * H.shoulderX * s, 0, 0), col.lock)
	-- гильза-втулка (не крутится сама по себе, но читается как втулка под блины)
	cylX(m, "Sleeve", H.sleeveLen * s, H.sleeveD * s, CFrame.new(side * H.sleeveX * s, 0, 0), col.tube)
	cylX(m, "SleeveRing", H.ringLen * s, H.ringD * s, CFrame.new(side * H.sleeveX * s, 0, 0), col.ring)
	-- насечка гильзы — два тонких рифлёных кольца (26 сентября: больше деталей на ВСЕХ грифах разом)
	for k = -1, 1, 2 do
		cylX(m, "SleeveKnurl", H.ringLen * 0.55 * s, (H.sleeveD - 0.04) * s,
			CFrame.new(side * (H.sleeveX + k * 0.32) * s, 0, 0), col.ring)
	end
	-- бушинг — утолщение гильзы прямо под блинами, плюс декоративный поясок
	cylX(m, "Bushing", H.bushLen * s, H.bushD * s, CFrame.new(side * H.bushX * s, 0, 0), col.bush)
	cylX(m, "BushCap", H.bushLen * 0.5 * s, (H.bushD + 0.1) * s, CFrame.new(side * (H.bushX - 0.34) * s, 0, 0), col.ring)
	-- фиксирующий хомут с ЧЕТЫРЬМЯ болтами
	cylX(m, "Lock", H.lockLen * s, H.lockD * s, CFrame.new(side * H.lockX * s, 0, 0), col.lock)
	for k = -1, 1, 2 do
		for j = -1, 1, 2 do
			blob(m, "LockBolt", V3(0.2 * s, 0.2 * s, 0.2 * s),
				CFrame.new(side * (H.lockX + j * 0.05) * s, k * H.lockD * 0.42 * s, j * H.lockD * 0.28 * s), col.ring)
		end
	end
	-- два стальных диска убывающего калибра — big → small, реальный вес перед темой,
	-- между ними втулки-эмблемы и проставка, чтобы швы не были голыми
	disc(m, s, side * H.p1X, H.p1D, H.p1T, col.plateBig, col.plateBigRim)
	cylX(m, "PlateHub", H.p1T * 0.65 * s, H.p1D * 0.32 * s, CFrame.new(side * (H.p1X + 0.02) * s, 0, 0), col.ring)
	cylX(m, "Spacer", 0.16 * s, H.p2D * 1.02 * s, CFrame.new(side * (H.p1X + H.p2X) / 2 * s, 0, 0), col.plateSmallRim)
	disc(m, s, side * H.p2X, H.p2D, H.p2T, col.plateSmall, col.plateSmallRim)
	cylX(m, "PlateHub2", H.p2T * 0.65 * s, H.p2D * 0.3 * s, CFrame.new(side * (H.p2X + 0.02) * s, 0, 0), col.ring)
end

----------------------------------------------------------------
-- ДВЕНАДЦАТЬ ГРИФОВ
----------------------------------------------------------------
local VARIANTS = {}

VARIANTS[1] = { key = "1", name = "ДЕРЕВО", tier = "Gym Trainer · старт", tone = C(214, 172, 120),
build = function(m, s)
	shaft(m, s, 13.6, 0.42, WOOD)
	pad(m, s, C(196, 148, 96), WOOD_D)
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = WOOD, ring = WOOD_D, bush = WOOD_D, lock = WOOD_D,
			plateBig = C(196, 148, 96), plateBigRim = WOOD_D, plateSmall = C(222, 210, 186), plateSmallRim = WOOD_D })
		mk(m, "Block", "block", V3(0.9 * s, 3.4 * s, 3.4 * s), CFrame.new(side * 6.2 * s, 0, 0), C(238, 230, 210))
		for k = 0, 1 do
			mk(m, "Grain", "block", V3(0.16 * s, 3.1 * s, 3.1 * s),
				CFrame.new(side * (6.0 + k * 0.32) * s, 0, 0), C(206, 196, 172))
		end
		mk(m, "Block", "block", V3(0.8 * s, 2.6 * s, 2.6 * s),
			CFrame.new(side * 7.0 * s, 0, 0) * CFrame.Angles(rad(45), 0, 0), C(222, 210, 186))
		cylX(m, "Peg", 0.5 * s, 0.7 * s, CFrame.new(side * 7.5 * s, 0, 0), WOOD_D)
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, -0.6 * s, 0)), {
		tex = TX.puff, color = seqC(C(214, 196, 168)), size = seqN(0.6 * s, 1.6 * s),
		alpha = seqN(0.6, 1), rate = 4, speed = 1.2, life = 1.1, le = 0.1, accel = V3(0, 1, 0),
	})
end }

VARIANTS[2] = { key = "2", name = "САМУРАЙ", tier = "Samurai", tone = C(226, 84, 74),
build = function(m, s)
	shaft(m, s, 13.6, 0.42, C(38, 36, 44))
	pad(m, s, C(188, 44, 44), C(30, 28, 34))
	for k = -1, 1, 2 do
		cylX(m, "Cord", 0.3 * s, 0.94 * s, CFrame.new(k * 1.0 * s, 0, 0), C(228, 214, 190))
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(46, 44, 54), ring = GOLD_D, bush = C(38, 36, 44), lock = GOLD_D,
			plateBig = C(46, 44, 54), plateBigRim = GOLD, plateSmall = C(188, 44, 44), plateSmallRim = GOLD_D })
		disc(m, s, side * 6.1, 3.6, 0.72, C(46, 44, 54), GOLD)
		for k = 0, 3 do
			mk(m, "Slot", "block", V3(0.8 * s, 1.5 * s, 0.34 * s),
				CFrame.new(side * 6.1 * s, 0, 0) * CFrame.Angles(k * math.pi / 4 + rad(22), 0, 0)
					* CFrame.new(0, 1.2 * s, 0), C(188, 44, 44))
		end
		mk(m, "Blade", "block", V3(1.9 * s, 0.9 * s, 0.22 * s),
			CFrame.new(side * 7.0 * s, 0, 0) * CFrame.Angles(0, 0, rad(side * 10)), STEEL_L)
		mk(m, "Habaki", "block", V3(0.3 * s, 1.05 * s, 0.42 * s), CFrame.new(side * 6.1 * s, 0, 0), GOLD)
		cylY(m, "Tassel", 1.5 * s, 0.34 * s, CFrame.new(side * 6.1 * s, -2.4 * s, 0), C(188, 44, 44))
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 1.2 * s, 0)), {
		tex = TX.leaf, color = seqC(C(255, 190, 212)), size = seqN(0.5 * s, 0.2 * s),
		alpha = seqN(0.1, 1), rate = 9, speed = 1.6, life = 1.6, le = 0.2, accel = V3(0.6, -2.2, 0), spread = 60,
	})
	emit(att(b, CFrame.new(0, 0, 0)), {
		tex = TX.star, color = seqC(C(255, 120, 90)), size = seqN(0.5 * s, 0),
		rate = 7, speed = 2.4, life = 0.6, le = 1, accel = V3(0, 1.2, 0),
	})
end }

VARIANTS[3] = { key = "3", name = "ЛЕДЯНОЙ КЛЫК", tier = "3 ступень", tone = C(150, 236, 255),
build = function(m, s)
	local ICE, ICE_D, ICE_L = C(150, 218, 252), C(96, 164, 214), C(214, 246, 255)
	cylX(m, "Bar", 13.6 * s, 0.5 * s, CFrame.new(), C(96, 132, 168))
	pad(m, s, C(126, 172, 206), C(58, 88, 118))
	for k = -1, 1, 2 do
		local fr = cylX(m, "Frost", 0.4 * s, 0.9 * s, CFrame.new(k * 1.5 * s, 0, 0), ICE_L, NEON)
		fr.Transparency = 0.2
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(126, 172, 206), ring = ICE_D, bush = C(96, 132, 168), lock = ICE_D,
			plateBig = ICE, plateBigRim = ICE_D, plateSmall = ICE_L, plateSmallRim = ICE_D })
		-- блин: гранёный лёд, три блока по 60° плюс сердечник
		hexPlate(m, s, side * 6.1, 4.3, 1.15, ICE)
		local core = cylX(m, "Core", 1.3 * s, 2.0 * s, CFrame.new(side * 6.1 * s, 0, 0), C(196, 244, 255), NEON)
		core.Transparency = 0.12
		cylX(m, "Rim", 0.5 * s, 4.5 * s, CFrame.new(side * 6.1 * s, 0, 0), ICE_D)
		-- клыки-сосульки наружу и вниз
		for k = 0, 4 do
			local a = rad(k * 72 + 18)
			local len = (2.6 - (k % 2) * 0.7) * s
			mk(m, "Fang", "block", V3(0.55 * s, len, 0.55 * s),
				CFrame.new(side * 6.1 * s, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 2.5 * s + len / 2, 0)
					* CFrame.Angles(rad(side * 8), 0, 0), ICE_L)
		end
		-- иней по грани
		for k = 0, 3 do
			local a = rad(k * 90 + 45)
			mk(m, "Chip", "block", V3(0.9 * s, 1.1 * s, 0.34 * s),
				CFrame.new(side * 6.8 * s, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 1.5 * s, 0), ICE_L)
		end
		blob(m, "Tip", V3(1.5 * s, 1.5 * s, 1.5 * s), CFrame.new(side * 7.2 * s, 0, 0), C(226, 250, 255), NEON)
	end
	local b = m:FindFirstChild("Bar")
	for k = -1, 1, 2 do
		ring(b, CFrame.new(k * 6.1 * s, 0, 0) * CFrame.Angles(0, rad(90), 0), 2.9 * s,
			{ tex = TX.iceShards, color = seqC(C(180, 238, 255)), w = 0.7 * s, tspeed = 0.7 })
	end
	emit(att(b, CFrame.new()), { tex = TX.snowflake, color = seqC(C(216, 246, 255)), size = seqN(0.9 * s, 0.2 * s),
		alpha = seqN(0.1, 1), rate = 16, speed = 2.2, life = 1.4, le = 0.9, accel = V3(0, -3, 0), spread = 80 })
	emit(att(b, CFrame.new(0, 0.6 * s, 0)), { tex = TX.twinkle, color = seqC(C(226, 250, 255)),
		size = seqN(1.4 * s, 0), rate = 10, speed = 1, life = 1, le = 1, squash = seqN(-0.5, 0.5) })
	emit(att(b, CFrame.new(0, -0.8 * s, 0)), { tex = TX.smoke, color = seqC(C(196, 236, 255)), size = seqN(2.2 * s, 4 * s),
		alpha = seqN(0.75, 1), rate = 5, speed = 0.8, life = 2, le = 0.3, accel = V3(0, -1.2, 0) })
	lamp(b, C(150, 226, 255), 16, 1.1)
end }

VARIANTS[4] = { key = "4", name = "КОНФЕТА", tier = "4 ступень", tone = C(255, 150, 200),
build = function(m, s)
	local PINK, CREAM, CHOC = C(255, 138, 192), C(255, 244, 226), C(124, 76, 52)
	local MINT, LEMON = C(140, 240, 206), C(255, 226, 96)
	cylX(m, "Bar", 13.6 * s, 0.62 * s, CFrame.new(), CREAM)
	-- полосатая карамель по грифу
	for k = -4, 4 do
		local st = cylX(m, "Stripe", 0.42 * s, 0.68 * s, CFrame.new(k * 0.85 * s, 0, 0),
			(k % 2 == 0) and PINK or MINT)
		st.Material = Enum.Material.SmoothPlastic
	end
	cylX(m, "Pad", 2.7 * s, 1.0 * s, CFrame.new(), C(255, 196, 220))
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = CREAM, ring = CHOC, bush = C(255, 196, 220), lock = CHOC,
			plateBig = PINK, plateBigRim = CREAM, plateSmall = MINT, plateSmallRim = CHOC })
		-- блин-пончик: кольцо из шаров плюс глазурь
		local cx = side * 6.1 * s
		for k = 0, 11 do
			local a = rad(k * 30)
			blob(m, "Dough", V3(1.5 * s, 1.5 * s, 1.5 * s),
				CFrame.new(cx, math.cos(a) * 1.75 * s, math.sin(a) * 1.75 * s), C(246, 202, 138))
			blob(m, "Icing", V3(0.9 * s, 1.35 * s, 1.35 * s),
				CFrame.new(cx + side * 0.6 * s, math.cos(a) * 1.75 * s, math.sin(a) * 1.75 * s), PINK)
		end
		-- посыпка
		for k = 0, 7 do
			local a = rad(k * 45 + 20)
			mk(m, "Sprinkle", "block", V3(0.22 * s, 0.6 * s, 0.22 * s),
				CFrame.new(cx + side * 0.95 * s, math.cos(a) * 1.75 * s, math.sin(a) * 1.75 * s)
					* CFrame.Angles(rad(k * 40), 0, rad(k * 25)),
				({ MINT, LEMON, CREAM, C(150, 200, 255) })[(k % 4) + 1])
		end
		-- леденец на палочке с торца (короче, чтобы не тянуть гриф лишку)
		cylX(m, "Stick", 1.1 * s, 0.3 * s, CFrame.new(side * 6.9 * s, 0, 0), CREAM)
		local lolly = cylX(m, "Lolly", 0.5 * s, 3.0 * s, CFrame.new(side * 7.5 * s, 0, 0), PINK)
		lolly.Material = Enum.Material.SmoothPlastic
		for k = 0, 2 do
			mk(m, "Swirl", "block", V3(0.55 * s, 2.6 * s, 0.5 * s),
				CFrame.new(side * 7.5 * s, 0, 0) * CFrame.Angles(rad(k * 60), 0, 0), CREAM)
		end
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 0.5 * s, 0)), { tex = TX.starCartoon, color = seqC(C(255, 200, 230), C(160, 240, 255)),
		size = seqN(1.1 * s, 0), rate = 16, speed = 2, life = 1.2, le = 0.9, accel = V3(0, 1.4, 0), spread = 80 })
	emit(att(b, CFrame.new(0, -0.6 * s, 0)), { tex = TX.star, color = seqC(C(255, 246, 180)),
		size = seqN(0.5 * s, 0), rate = 12, speed = 2.6, life = 1.4, le = 0.8, accel = V3(0, -2.4, 0), spread = 70 })
	for k = -1, 1, 2 do
		ring(b, CFrame.new(k * 6.1 * s, 0, 0) * CFrame.Angles(0, rad(90), 0), 2.6 * s,
			{ tex = TX.softBar, color = seqC(C(255, 196, 226)), w = 0.6 * s, tspeed = 1.1 })
	end
	lamp(b, C(255, 180, 214), 14, 0.9)
end }

VARIANTS[5] = { key = "5", name = "АРБУЗ", tier = "5 ступень", tone = C(255, 108, 120),
build = function(m, s)
	local RIND, RIND_D, FLESH, WHITE = C(96, 186, 76), C(58, 134, 52), C(255, 98, 108), C(250, 246, 232)
	cylX(m, "Bar", 13.6 * s, 0.5 * s, CFrame.new(), C(122, 168, 84))
	pad(m, s, C(150, 200, 96), C(74, 128, 60))
	for k = -3, 3 do
		mk(m, "Vine", "block", V3(0.6 * s, 0.5 * s, 0.9 * s), CFrame.new(k * 1.1 * s, 0, 0)
			* CFrame.Angles(rad(k * 25), 0, 0), RIND_D)
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(122, 168, 84), ring = RIND_D, bush = RIND, lock = RIND_D,
			plateBig = RIND, plateBigRim = RIND_D, plateSmall = FLESH, plateSmallRim = WHITE })
		local cx = side * 6.2 * s
		-- корка
		cylX(m, "Rind", 1.25 * s, 4.6 * s, CFrame.new(cx, 0, 0), RIND)
		for k = 0, 5 do
			local a = rad(k * 60 + 15)
			mk(m, "Stripe", "block", V3(1.3 * s, 4.5 * s, 0.6 * s),
				CFrame.new(cx, 0, 0) * CFrame.Angles(a, 0, 0), RIND_D)
		end
		-- мякоть на срезе, к зрителю
		cylX(m, "White", 0.35 * s, 4.3 * s, CFrame.new(cx + side * 0.6 * s, 0, 0), WHITE)
		cylX(m, "Flesh", 0.35 * s, 3.9 * s, CFrame.new(cx + side * 0.78 * s, 0, 0), FLESH)
		for k = 0, 8 do
			local a = rad(k * 40 + 12)
			local r = (0.9 + (k % 3) * 0.5) * s
			mk(m, "Seed", "block", V3(0.24 * s, 0.5 * s, 0.32 * s),
				CFrame.new(cx + side * 0.96 * s, math.cos(a) * r, math.sin(a) * r) * CFrame.Angles(a, 0, 0),
				C(42, 36, 34))
		end
		-- долька сверху и листик
		blob(m, "Slice", V3(1.1 * s, 2.4 * s, 2.4 * s), CFrame.new(cx, 3.1 * s, 0), FLESH)
		blob(m, "SliceRind", V3(1.2 * s, 0.7 * s, 2.5 * s), CFrame.new(cx, 2.1 * s, 0), RIND)
		blob(m, "Leaf", V3(0.4 * s, 1.6 * s, 2.4 * s), CFrame.new(cx, 4.6 * s, 0.9 * s)
			* CFrame.Angles(rad(22), 0, 0), C(120, 214, 92))
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 0.4 * s, 0)), { tex = TX.residue, color = seqC(C(255, 130, 140)),
		size = seqN(0.8 * s, 0), rate = 14, speed = 2.6, life = 1.1, le = 0.7, accel = V3(0, -3, 0), spread = 75 })
	emit(att(b, CFrame.new(0, 0.8 * s, 0)), { tex = TX.leaf, color = seqC(C(126, 214, 92)),
		size = seqN(0.9 * s, 0.3 * s), alpha = seqN(0.1, 1), rate = 6, speed = 1.6, life = 1.8, le = 0.3,
		accel = V3(0.5, -1.6, 0), spread = 60 })
	emit(att(b, CFrame.new()), { tex = TX.star, color = seqC(C(255, 232, 150)), size = seqN(0.45 * s, 0),
		rate = 8, speed = 1.4, life = 1.2, le = 0.9 })
end }

VARIANTS[6] = { key = "6", name = "ЧЕРЕП", tier = "6 ступень", tone = C(180, 255, 170),
build = function(m, s)
	local BONE, BONE_D, FIRE = C(238, 232, 214), C(186, 178, 158), C(140, 255, 160)
	cylX(m, "Bar", 13.6 * s, 0.55 * s, CFrame.new(), BONE)
	for k = -1, 1, 2 do
		blob(m, "Joint", V3(1.5 * s, 1.3 * s, 1.3 * s), CFrame.new(k * 2.1 * s, 0, 0), BONE)
	end
	cylX(m, "Grip", 2.6 * s, 0.75 * s, CFrame.new(), C(58, 52, 58))
	for k = -2, 2 do
		cylX(m, "Wrap", 0.24 * s, 0.85 * s, CFrame.new(k * 0.62 * s, 0, 0), C(40, 36, 42))
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(58, 52, 58), ring = BONE_D, bush = C(40, 36, 42), lock = BONE_D,
			plateBig = BONE, plateBigRim = BONE_D, plateSmall = FIRE, plateSmallRim = BONE_D })
		local cx = side * 6.3 * s
		-- череп: коробка черепа, скулы, челюсть, зубы, глазницы
		blob(m, "Skull", V3(3.4 * s, 3.4 * s, 3.2 * s), CFrame.new(cx, 0.3 * s, 0), BONE)
		blob(m, "Brow", V3(3.2 * s, 1.1 * s, 1.0 * s), CFrame.new(cx, 1.3 * s, 1.4 * s), BONE)
		blob(m, "Muzzle", V3(2.2 * s, 1.6 * s, 1.5 * s), CFrame.new(cx, -0.5 * s, 1.7 * s), BONE)
		mk(m, "Jaw", "block", V3(2.4 * s, 0.8 * s, 1.8 * s), CFrame.new(cx, -1.5 * s, 1.3 * s), BONE_D)
		for k = -1, 1, 2 do
			blob(m, "Socket", V3(1.1 * s, 1.1 * s, 0.7 * s), CFrame.new(cx + k * 0.85 * s, 0.5 * s, 1.85 * s), C(30, 34, 32))
			blob(m, "Eye", V3(0.7 * s, 0.7 * s, 0.4 * s), CFrame.new(cx + k * 0.85 * s, 0.5 * s, 2.0 * s), FIRE, NEON)
			mk(m, "Horn", "block", V3(0.7 * s, 2.4 * s, 0.7 * s),
				CFrame.new(cx + k * 1.4 * s, 2.0 * s, -0.2 * s) * CFrame.Angles(0, 0, rad(k * 26)), BONE_D)
		end
		for k = -2, 2 do
			mk(m, "Tooth", "block", V3(0.34 * s, 0.7 * s, 0.34 * s), CFrame.new(cx + k * 0.5 * s, -1.1 * s, 1.85 * s), BONE)
		end
		-- рёбра-блин вокруг черепа
		for k = 0, 7 do
			local a = rad(k * 45 + 22)
			mk(m, "Rib", "block", V3(0.5 * s, 1.9 * s, 0.6 * s),
				CFrame.new(cx, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 2.5 * s, 0), BONE_D)
		end
		blob(m, "Cap", V3(1.2 * s, 1.2 * s, 1.2 * s), CFrame.new(side * 7.7 * s, 0, 0), BONE_D)
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 0.5 * s, 0)), { tex = TX.flames, color = seqC(C(160, 255, 170), C(40, 180, 90)),
		size = seqN(1.8 * s, 0.4 * s), alpha = seqN(0.15, 1), rate = 18, speed = 2.4, life = 0.9, le = 1,
		accel = V3(0, 5, 0), spread = 35 })
	emit(att(b, CFrame.new(0, -0.4 * s, 0)), { tex = TX.smoke, color = seqC(C(60, 120, 80)),
		size = seqN(1.6 * s, 3.4 * s), alpha = seqN(0.55, 1), rate = 7, speed = 1.2, life = 1.8, le = 0.2 })
	emit(att(b, CFrame.new()), { tex = TX.ember, color = seqC(C(190, 255, 180)), size = seqN(0.6 * s, 0),
		rate = 10, speed = 3, life = 1.2, le = 1, accel = V3(0, 2.4, 0), spread = 80 })
	lamp(b, C(140, 255, 160), 16, 1.2)
end }

VARIANTS[7] = { key = "7", name = "ГРОЗА", tier = "7 ступень", tone = C(150, 190, 255),
build = function(m, s)
	local CLOUD, CLOUD_D, BOLT = C(228, 236, 250), C(150, 164, 196), C(255, 232, 120)
	cylX(m, "Bar", 13.6 * s, 0.5 * s, CFrame.new(), C(86, 96, 126))
	pad(m, s, C(110, 124, 160), C(52, 58, 84))
	for k = -1, 1, 2 do
		local sp = cylX(m, "Spark", 0.5 * s, 0.9 * s, CFrame.new(k * 1.6 * s, 0, 0), BOLT, NEON)
		sp.Transparency = 0.1
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(86, 96, 126), ring = C(64, 72, 98), bush = C(52, 58, 84), lock = C(64, 72, 98),
			plateBig = CLOUD, plateBigRim = CLOUD_D, plateSmall = BOLT, plateSmallRim = CLOUD_D })
		local cx = side * 6.2 * s
		-- туча из шести комьев
		for k = 0, 5 do
			local a = rad(k * 60)
			blob(m, "Puff", V3(2.0 * s, 2.0 * s, 2.0 * s),
				CFrame.new(cx, math.cos(a) * 1.5 * s, math.sin(a) * 1.5 * s), (k % 2 == 0) and CLOUD or CLOUD_D)
		end
		blob(m, "PuffMid", V3(2.6 * s, 2.6 * s, 2.6 * s), CFrame.new(cx, 0, 0), CLOUD)
		-- молния-зигзаг из тучи
		local pts = { V3(0, -1.6, 1.2), V3(0.8, -2.8, 1.6), V3(-0.4, -3.6, 1.4), V3(0.5, -5.0, 1.8) }
		for k = 1, #pts - 1 do
			local a1, a2 = pts[k] * s, pts[k + 1] * s
			local mid = (a1 + a2) / 2
			local len = (a2 - a1).Magnitude
			mk(m, "Bolt", "block", V3(0.5 * s, len, 0.5 * s),
				CFrame.new(V3(cx, 0, 0) + mid) * CFrame.lookAt(V3(), a2 - a1).Rotation * CFrame.Angles(rad(90), 0, 0),
				BOLT, NEON)
		end
		-- дождь из тучи
		for k = -2, 2 do
			local drop = mk(m, "Drop", "block", V3(0.22 * s, 1.1 * s, 0.22 * s),
				CFrame.new(cx + k * 0.7 * s, -2.6 * s - (k % 2) * 0.8 * s, -0.8 * s), C(160, 210, 255), NEON)
			drop.Transparency = 0.25
		end
		blob(m, "Core", V3(1.6 * s, 1.6 * s, 1.6 * s), CFrame.new(cx, 0, 0), C(255, 246, 190), NEON)
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 0.4 * s, 0)), { tex = TX.fbBolt, color = seqC(C(210, 236, 255)),
		size = seqN(2.6 * s, 0.6 * s), alpha = seqN(0.1, 1), rate = 7, speed = 1, life = 0.5, le = 1,
		flip = Enum.ParticleFlipbookLayout.Grid4x4, spread = 90 })
	emit(att(b, CFrame.new(0, -0.8 * s, 0)), { tex = TX.residue, color = seqC(C(170, 214, 255)),
		size = seqN(0.4 * s, 0.2 * s), rate = 26, speed = 9, life = 0.8, le = 0.7, accel = V3(0, -20, 0), spread = 22 })
	emit(att(b, CFrame.new()), { tex = TX.star4, color = seqC(C(255, 244, 170)), size = seqN(1.2 * s, 0),
		rate = 9, speed = 1.6, life = 1, le = 1, spread = 80 })
	for k = -1, 1, 2 do
		ring(b, CFrame.new(k * 6.2 * s, 0, 0) * CFrame.Angles(0, rad(90), 0), 3.1 * s,
			{ tex = TX.lightning, color = seqC(C(255, 240, 160)), w = 0.8 * s, tspeed = 2.2 })
	end
	lamp(b, C(190, 220, 255), 18, 1.3)
end }

VARIANTS[8] = { key = "8", name = "ДРАКОН", tier = "8 ступень", tone = C(246, 196, 76),
build = function(m, s)
	-- ПЕРЕДЕЛАН 26 сентября 2026: владелец — «непонятно, что это дракон вообще».
	-- Теперь читаемая голова (морда+рога+клыки+усы+веки) КРУПНЕЕ, короткая
	-- чешуйчатая шея тремя убывающими кольцами, и КРЫЛЬЯ за плечами — самый
	-- быстрый сигнал «дракон» на силуэте, как у Феникса/Валькирии в игре.
	local GOLD2, GOLD_D2, RED, RED_D = C(250, 204, 92), C(186, 134, 36), C(196, 52, 48), C(140, 32, 30)
	local SCALE_C, SCALE_D = C(230, 176, 64), C(160, 112, 40)
	cylX(m, "Bar", 13.6 * s, 0.52 * s, CFrame.new(), GOLD_D2)
	cylX(m, "Pad", 2.7 * s, 0.95 * s, CFrame.new(), RED)
	for k = -1, 1, 2 do
		cylX(m, "Wrap", 0.26 * s, 0.98 * s, CFrame.new(k * 1.0 * s, 0, 0), RED_D)
	end
	for k = -3, 3 do
		cylX(m, "Scale", 0.3 * s, 0.78 * s, CFrame.new(k * 0.8 * s, 0, 0), (k % 2 == 0) and SCALE_C or SCALE_D)
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = GOLD_D2, ring = RED, bush = GOLD_D2, lock = RED,
			plateBig = GOLD2, plateBigRim = GOLD_D2, plateSmall = RED, plateSmallRim = GOLD_D2 })
		local cx = side * 6.0 * s

		-- ШЕЯ — три чешуйчатых кольца убывающего калибра плюс гребень-шипы
		for k = 0, 2 do
			local nx = cx - side * (0.95 - k * 0.32) * s
			local ny = math.sin(k * 1.3) * 0.35 * s
			local nd = (2.7 - k * 0.35) * s
			cylX(m, "NeckRing", 0.58 * s, nd, CFrame.new(nx, ny, 0), (k % 2 == 0) and SCALE_C or SCALE_D)
			mk(m, "Spike", "block", V3(0.32 * s, (1.0 - k * 0.15) * s, 0.32 * s),
				CFrame.new(nx, ny + nd * 0.5, 0) * CFrame.Angles(0, 0, rad(side * -10)), RED)
		end

		-- ГОЛОВА — крупная и читаемая: череп, бровь, морда, ноздри, пасть с зубами
		blob(m, "Head", V3(3.6 * s, 3.0 * s, 3.8 * s), CFrame.new(cx, 0.25 * s, 0), GOLD2)
		blob(m, "Brow", V3(3.4 * s, 1.0 * s, 1.2 * s), CFrame.new(cx, 1.5 * s, 1.3 * s), SCALE_D)
		blob(m, "Muzzle", V3(2.2 * s, 1.7 * s, 2.7 * s), CFrame.new(cx, -0.35 * s, 2.3 * s), GOLD2)
		blob(m, "Snout", V3(1.5 * s, 1.15 * s, 1.3 * s), CFrame.new(cx, -0.55 * s, 3.5 * s), GOLD2)
		for k = -1, 1, 2 do
			blob(m, "Nostril", V3(0.42 * s, 0.42 * s, 0.42 * s), CFrame.new(cx + k * 0.55 * s, -0.35 * s, 4.05 * s), C(60, 30, 26))
		end
		mk(m, "Jaw", "block", V3(1.9 * s, 0.75 * s, 2.5 * s), CFrame.new(cx, -1.3 * s, 2.2 * s), GOLD_D2)
		mk(m, "Chin", "block", V3(1.3 * s, 0.5 * s, 1.3 * s), CFrame.new(cx, -1.55 * s, 3.4 * s), GOLD_D2)
		for k = -2, 2 do
			mk(m, "Tooth", "block", V3(0.3 * s, 0.62 * s, 0.3 * s), CFrame.new(cx + k * 0.5 * s, -0.85 * s, 3.35 * s), C(255, 250, 240))
			mk(m, "FangLow", "block", V3(0.26 * s, 0.42 * s, 0.26 * s), CFrame.new(cx + k * 0.46 * s, -1.55 * s, 3.3 * s), C(255, 250, 240))
		end
		for k = -1, 1, 2 do
			mk(m, "Fang", "block", V3(0.34 * s, 1.0 * s, 0.34 * s), CFrame.new(cx + k * 1.05 * s, -0.8 * s, 3.3 * s), C(255, 250, 240))
			blob(m, "Eye", V3(0.85 * s, 0.85 * s, 0.6 * s), CFrame.new(cx + k * 1.0 * s, 0.65 * s, 2.15 * s), C(255, 90, 60), NEON)
			blob(m, "Pupil", V3(0.18 * s, 0.5 * s, 0.2 * s), CFrame.new(cx + k * 1.0 * s, 0.65 * s, 2.42 * s), C(20, 10, 10))
			mk(m, "Lid", "block", V3(0.9 * s, 0.28 * s, 0.5 * s), CFrame.new(cx + k * 1.0 * s, 1.05 * s, 2.15 * s), GOLD2)
			mk(m, "HornBase", "block", V3(0.7 * s, 1.7 * s, 0.7 * s),
				CFrame.new(cx + k * 1.1 * s, 1.9 * s, -0.3 * s) * CFrame.Angles(rad(-16), 0, rad(k * 12)), GOLD_D2)
			mk(m, "HornTip", "block", V3(0.5 * s, 1.7 * s, 0.5 * s),
				CFrame.new(cx + k * 1.1 * s, 3.3 * s, -1.15 * s) * CFrame.Angles(rad(-46), 0, rad(k * 14)), SCALE_D)
			local wpts = { V3(k * 1.3, -0.35, 3.0), V3(k * 2.2, -0.55, 3.7), V3(k * 3.0, -0.3, 4.1) }
			for wk = 1, #wpts - 1 do
				local a1, a2 = wpts[wk] * s, wpts[wk + 1] * s
				local mid = (a1 + a2) / 2
				local len = (a2 - a1).Magnitude
				mk(m, "Whisker", "block", V3(len, 0.14 * s, 0.14 * s),
					CFrame.new(V3(cx, 0, 0) + mid) * CFrame.lookAt(V3(), a2 - a1).Rotation, RED)
			end
		end
		for k = 0, 7 do
			local a = rad(k * 45 + 15)
			mk(m, "Mane", "block", V3(0.5 * s, (2.0 - (k % 3) * 0.4) * s, 0.65 * s),
				CFrame.new(cx, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 2.3 * s, -1.0 * s)
					* CFrame.Angles(rad(-18), 0, 0), (k % 2 == 0) and RED or GOLD2)
		end

		-- КРЫЛЬЯ за плечами — веер костяных «пальцев» разной длины (короткий у
		-- корня, длинный к когтю) и между ними перепонка ПЛАСТИНАМИ (не один
		-- блин-эллипсоид: тот читался щитом, а не крылом) — кончики пальцев
		-- торчат ЗА перепонку, как у настоящего крыла нетопыря.
		local wingCx = cx - side * 3.0 * s
		for wside = -1, 1, 2 do
			local root = V3(wingCx, 0.5 * s, wside * 0.4 * s)
			local WF = CFrame.new(root) * CFrame.Angles(0, 0, rad(wside * -30))
			local FN = 5
			local lens = {}
			for fk = 0, FN - 1 do
				lens[fk] = (1.8 + fk * 1.05) * s
			end
			for fk = 0, FN - 2 do
				local amid = rad((fk + 0.5) * 15 - 8)
				local lmin = math.min(lens[fk], lens[fk + 1]) * 0.82
				local panel = mk(m, "Membrane", "block", V3(0.16 * s, lmin, 1.5 * s),
					WF * CFrame.Angles(amid, 0, 0) * CFrame.new(0, lmin / 2, 0), RED_D)
				panel.Transparency = 0.3
			end
			for fk = 0, FN - 1 do
				local a = rad(fk * 15 - 8)
				local len = lens[fk]
				mk(m, "WingBone", "block", V3(0.2 * s, len, 0.2 * s), WF * CFrame.Angles(a, 0, 0) * CFrame.new(0, len / 2, 0), GOLD_D2)
			end
			mk(m, "WingClaw", "block", V3(0.3 * s, 0.6 * s, 0.3 * s),
				WF * CFrame.Angles(rad((FN - 1) * 15 - 8), 0, 0) * CFrame.new(0, lens[FN - 1] + 0.3 * s, 0), C(240, 236, 224))
			-- локоть крыла у корня, где пальцы расходятся веером
			blob(m, "WingElbow", V3(0.7 * s, 0.7 * s, 0.7 * s), WF * CFrame.new(), GOLD_D2)
		end

		cylX(m, "Collar", 0.5 * s, 4.8 * s, CFrame.new(cx - side * 1.3 * s, 0, 0), GOLD_D2)
		for k = 0, 5 do
			local a = rad(k * 60)
			blob(m, "CollarBead", V3(0.4 * s, 0.4 * s, 0.4 * s),
				CFrame.new(cx - side * 1.3 * s, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 2.5 * s, 0), RED)
		end
		local fl = blob(m, "Flame", V3(1.5 * s, 1.4 * s, 2.8 * s), CFrame.new(cx, -0.6 * s, 4.5 * s), C(255, 150, 40), NEON)
		fl.Transparency = 0.1
		local fl2 = blob(m, "FlameCore", V3(0.8 * s, 0.7 * s, 1.6 * s), CFrame.new(cx, -0.6 * s, 5.1 * s), C(255, 236, 160), NEON)
		fl2.Transparency = 0.05
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 0.3 * s, 0)), { tex = TX.star4, color = seqC(C(255, 226, 140)),
		size = seqN(1.3 * s, 0), rate = 14, speed = 1.8, life = 1.2, le = 1, spread = 80 })
	emit(att(b, CFrame.new(0, 0, 0)), { tex = TX.flames, color = seqC(C(255, 186, 70), C(220, 70, 30)),
		size = seqN(1.8 * s, 0.4 * s), alpha = seqN(0.15, 1), rate = 16, speed = 3.4, life = 0.7, le = 1,
		accel = V3(0, 4, 0), spread = 40 })
	emit(att(b, CFrame.new(0, -0.4 * s, 0)), { tex = TX.ember, color = seqC(C(255, 150, 60)), size = seqN(0.6 * s, 0),
		rate = 10, speed = 2.6, life = 1.0, le = 1, accel = V3(0, 3, 0), spread = 70 })
	emit(att(b, CFrame.new(0, 1.0 * s, 0)), { tex = TX.treasureRays, color = seqC(C(255, 236, 168)),
		size = seqN(0.8 * s, 3.6 * s), alpha = seqN(0.45, 1), rate = 3, speed = 0.2, life = 1.4, le = 1 })
	emit(att(b, CFrame.new()), { tex = TX.smoke, color = seqC(C(120, 60, 40)), size = seqN(1.4 * s, 3.0 * s),
		alpha = seqN(0.7, 1), rate = 5, speed = 0.8, life = 1.6, le = 0.2 })
	lamp(b, C(255, 196, 90), 20, 1.4)
end }

VARIANTS[9] = { key = "9", name = "ГАЛАКТИКА", tier = "9 ступень · топ", tone = C(186, 140, 255),
build = function(m, s)
	-- ПЕРЕДЕЛАН 26 сентября 2026: владелец — «далеко не достаточно деталей».
	-- Настоящая спираль вместо одной планеты с кольцом камней: три рукава
	-- по спирали (r = a + b·θ, точки тускнеют и мельчают к краю), яркое
	-- слоистое ядро, звёздные скопления через точку, туманности-облака
	-- между рукавами, две орбитальные планеты со своими кольцами.
	local VOID, RING_C, STAR_C = C(58, 46, 96), C(186, 140, 255), C(226, 236, 255)
	local ARM_IN, ARM_EDGE = C(255, 246, 214), C(70, 50, 130)
	local core = cylX(m, "Bar", 13.6 * s, 0.58 * s, CFrame.new(), VOID)
	core.Reflectance = 0
	pad(m, s, C(86, 70, 134), C(44, 36, 72))
	for k = -1, 1, 2 do
		local gl = cylX(m, "Glow", 0.5 * s, 0.95 * s, CFrame.new(k * 1.7 * s, 0, 0), RING_C, NEON)
		gl.Transparency = 0.1
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(86, 70, 134), ring = C(44, 36, 72), bush = VOID, lock = C(74, 62, 118),
			plateBig = C(122, 96, 196), plateBigRim = RING_C, plateSmall = C(150, 120, 226), plateSmallRim = STAR_C })
		local cx = side * 6.3 * s

		-- ЯДРО — три слоя, яркое к центру
		local core1 = blob(m, "Core", V3(1.5 * s, 1.5 * s, 1.5 * s), CFrame.new(cx, 0, 0), C(255, 250, 232), NEON)
		core1.Transparency = 0.05
		local core2 = blob(m, "CoreGlow", V3(2.6 * s, 2.6 * s, 2.6 * s), CFrame.new(cx, 0, 0), C(255, 226, 180), NEON)
		core2.Transparency = 0.45
		local core3 = blob(m, "CoreHalo", V3(3.6 * s, 3.6 * s, 3.6 * s), CFrame.new(cx, 0, 0), C(226, 176, 255), NEON)
		core3.Transparency = 0.72

		-- СПИРАЛЬНЫЕ РУКАВА — три рукава по 16 точек, цвет и размер от t
		local ARMS = 3
		for arm = 0, ARMS - 1 do
			local off = rad(arm * 360 / ARMS)
			local N = 16
			for k = 1, N do
				local t = k / N
				local theta = off + t * rad(300) * side
				local r = (1.1 + t * 4.7) * s
				local y = math.cos(theta) * r
				local z = math.sin(theta) * r
				local col = ARM_IN:Lerp(ARM_EDGE, t)
				local sz = (0.85 - t * 0.45) * s
				local isBright = t < 0.35
				local pt = blob(m, "ArmStar", V3(sz, sz, sz), CFrame.new(cx, y, z), col, isBright and NEON or nil)
				if isBright then
					pt.Transparency = 0.1
				end
				if k % 4 == 0 then
					local cl = blob(m, "Cluster", V3(sz * 1.5, sz * 1.5, sz * 1.5), CFrame.new(cx, y, z), STAR_C, NEON)
					cl.Transparency = 0.15
				end
			end
		end

		-- ТУМАННОСТИ между рукавами — мягкие полупрозрачные облака
		for k = 0, 3 do
			local a = rad(k * 90 + 45)
			local r = 3.2 * s
			local neb = blob(m, "Nebula", V3(1.8 * s, 1.4 * s, 1.8 * s),
				CFrame.new(cx, math.cos(a) * r, math.sin(a) * r), (k % 2 == 0) and C(226, 160, 255) or C(140, 190, 255), NEON)
			neb.Transparency = 0.65
		end

		-- ОРБИТАЛЬНЫЕ ПЛАНЕТЫ, вынесены по X, каждая со своим кольцом
		for pk = -1, 1, 2 do
			local px = cx + pk * 1.0 * s
			local py, pz = pk * 3.6 * s, -pk * 1.6 * s
			local planet = blob(m, "Planet", V3(1.3 * s, 1.3 * s, 1.3 * s), CFrame.new(px, py, pz),
				(pk == 1) and C(150, 120, 226) or C(232, 232, 246))
			ring(planet, CFrame.Angles(0, 0, rad(24 * pk)), 2.1 * s,
				{ tex = TX.softBar, color = seqC(C(206, 180, 255)), w = 0.3 * s, tspeed = 0.4 })
		end
	end
	local b = m:FindFirstChild("Bar")
	for k = -1, 1, 2 do
		ring(b, CFrame.new(k * 6.3 * s, 0, 0) * CFrame.Angles(0, 0, rad(10)), 5.9 * s,
			{ tex = TX.energy, color = seqC(C(206, 170, 255)), w = 0.9 * s, tspeed = 1.4 })
	end
	emit(att(b, CFrame.new()), { tex = TX.starCartoon, color = seqC(C(226, 226, 255)), size = seqN(1.1 * s, 0),
		rate = 20, speed = 1.4, life = 1.6, le = 1, spread = 90 })
	emit(att(b, CFrame.new(0, 0.6 * s, 0)), { tex = TX.twinkle, color = seqC(C(206, 170, 255)),
		size = seqN(1.7 * s, 0), rate = 11, speed = 0.8, life = 1.1, le = 1, squash = seqN(-0.6, 0.6) })
	emit(att(b, CFrame.new(0, -0.6 * s, 0)), { tex = TX.smoke, color = seqC(C(96, 70, 160)),
		size = seqN(2.4 * s, 5.4 * s), alpha = seqN(0.7, 1), rate = 6, speed = 1, life = 2.2, le = 0.4 })
	emit(att(b, CFrame.new(0, 0.3 * s, 0)), { tex = TX.fbFireSparks, color = seqC(C(255, 246, 214)),
		size = seqN(0.5 * s, 0), rate = 12, speed = 1.6, life = 1.0, le = 1, spread = 90 })
	lamp(b, C(186, 140, 255), 20, 1.5)
end }

VARIANTS[10] = { key = "10", name = "РАДУГА", tier = "альтернатива", tone = C(255, 170, 220),
build = function(m, s)
	local COLS = { C(255, 120, 140), C(255, 190, 110), C(255, 240, 130), C(150, 230, 150),
		C(140, 200, 255), C(190, 150, 255) }
	cylX(m, "Bar", 13.6 * s, 0.52 * s, CFrame.new(), C(255, 250, 252))
	for k = -4, 4 do
		cylX(m, "Band", 0.5 * s, 0.6 * s, CFrame.new(k * 0.7 * s, 0, 0), COLS[((k + 4) % 6) + 1])
	end
	cylX(m, "Pad", 2.6 * s, 0.9 * s, CFrame.new(), C(255, 255, 255))
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(255, 255, 255), ring = C(255, 214, 236), bush = C(255, 255, 255), lock = C(255, 214, 236),
			plateBig = COLS[1], plateBigRim = C(255, 255, 255), plateSmall = COLS[4], plateSmallRim = C(255, 255, 255) })
		local cx = side * 6.1 * s
		-- блин-радуга: шесть колец разного цвета
		for k = 1, 6 do
			local d = (4.6 - (k - 1) * 0.55) * s
			cylX(m, "Arc", 0.85 * s, d, CFrame.new(cx + side * (k - 3.5) * 0.12 * s, 0, 0), COLS[k])
		end
		blob(m, "Heart", V3(1.0 * s, 1.6 * s, 1.6 * s), CFrame.new(cx + side * 0.7 * s, 0.4 * s, 0), C(255, 130, 170))
		for k = -1, 1, 2 do
			blob(m, "HeartLobe", V3(1.0 * s, 1.1 * s, 1.1 * s),
				CFrame.new(cx + side * 0.7 * s, 1.2 * s, k * 0.55 * s), C(255, 130, 170))
		end
		-- облачко и звёзды вокруг
		for k = 0, 4 do
			local a = rad(k * 72 + 20)
			blob(m, "Cloud", V3(1.4 * s, 1.2 * s, 1.4 * s),
				CFrame.new(cx, math.cos(a) * 3.0 * s, math.sin(a) * 3.0 * s), C(255, 255, 255))
		end
		mk(m, "Star", "block", V3(0.4 * s, 1.6 * s, 0.4 * s), CFrame.new(cx, 4.4 * s, 0), C(255, 244, 150), NEON)
		mk(m, "Star", "block", V3(0.4 * s, 0.4 * s, 1.6 * s), CFrame.new(cx, 4.4 * s, 0), C(255, 244, 150), NEON)
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 0.5 * s, 0)), { tex = TX.starCartoon,
		color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 120, 140)),
			ColorSequenceKeypoint.new(0.5, C(150, 230, 150)), ColorSequenceKeypoint.new(1, C(190, 150, 255)) }),
		size = seqN(1.3 * s, 0), rate = 20, speed = 2.2, life = 1.4, le = 1, accel = V3(0, 1.4, 0), spread = 85 })
	emit(att(b, CFrame.new()), { tex = TX.twinkle, color = seqC(C(255, 244, 200)), size = seqN(1.4 * s, 0),
		rate = 10, speed = 1, life = 1, le = 1, squash = seqN(-0.6, 0.6) })
	ring(b, CFrame.new(), 3.2 * s, { tex = TX.energy,
		color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 140, 160)),
			ColorSequenceKeypoint.new(0.5, C(255, 240, 130)), ColorSequenceKeypoint.new(1, C(150, 200, 255)) }),
		w = 0.7 * s, tspeed = 1.6 })
	lamp(b, C(255, 200, 230), 15, 1.1)
end }

VARIANTS[11] = { key = "11", name = "КИБЕР", tier = "альтернатива", tone = C(120, 255, 226),
build = function(m, s)
	local DARK, PANEL, NEONC = C(38, 42, 54), C(78, 86, 104), C(110, 255, 226)
	cylX(m, "Bar", 13.6 * s, 0.6 * s, CFrame.new(), DARK)
	for k = -3, 3 do
		mk(m, "Segment", "block", V3(0.9 * s, 0.85 * s, 0.85 * s), CFrame.new(k * 1.2 * s, 0, 0), PANEL)
	end
	for k = -2, 2 do
		local gl = cylX(m, "Line", 0.28 * s, 0.92 * s, CFrame.new(k * 1.2 * s + 0.6 * s, 0, 0), NEONC, NEON)
		gl.Transparency = 0.05
	end
	cylX(m, "Grip", 2.6 * s, 0.95 * s, CFrame.new(), C(26, 28, 38))
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = PANEL, ring = NEONC, bush = DARK, lock = PANEL,
			plateBig = DARK, plateBigRim = NEONC, plateSmall = PANEL, plateSmallRim = NEONC })
		local cx = side * 6.2 * s
		cylX(m, "Hub", 1.4 * s, 1.8 * s, CFrame.new(side * 2.6 * s, 0, 0), PANEL)
		-- блин: шесть панелей по кругу с неоновой щелью
		for k = 0, 5 do
			local a = rad(k * 60)
			mk(m, "Panel", "block", V3(1.2 * s, 2.2 * s, 1.5 * s),
				CFrame.new(cx, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 1.7 * s, 0), DARK)
			mk(m, "PanelEdge", "block", V3(1.3 * s, 0.35 * s, 1.6 * s),
				CFrame.new(cx, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 2.7 * s, 0), NEONC, NEON)
		end
		local hub = cylX(m, "Core", 1.6 * s, 2.2 * s, CFrame.new(cx, 0, 0), NEONC, NEON)
		hub.Transparency = 0.1
		cylX(m, "CoreRim", 1.8 * s, 3.0 * s, CFrame.new(cx, 0, 0), PANEL)
		-- голо-кольца вокруг блина
		for k = 1, 2 do
			local r = cylX(m, "Halo", 0.22 * s, (4.6 + k * 0.9) * s, CFrame.new(cx + side * k * 0.5 * s, 0, 0),
				NEONC, NEON)
			r.Transparency = 0.55
		end
		blob(m, "Tip", V3(1.4 * s, 1.4 * s, 1.4 * s), CFrame.new(side * 7.6 * s, 0, 0), PANEL)
		mk(m, "TipLight", "block", V3(0.4 * s, 0.9 * s, 0.9 * s), CFrame.new(side * 8.1 * s, 0, 0), NEONC, NEON)
	end
	local b = m:FindFirstChild("Bar")
	for k = -1, 1, 2 do
		ring(b, CFrame.new(k * 6.2 * s, 0, 0) * CFrame.Angles(0, rad(90), 0), 3.4 * s,
			{ tex = TX.lightning, color = seqC(NEONC), w = 0.5 * s, tspeed = 3 })
	end
	emit(att(b, CFrame.new()), { tex = TX.residue, color = seqC(NEONC), size = seqN(0.5 * s, 0),
		rate = 18, speed = 2.4, life = 1, le = 1, spread = 85 })
	emit(att(b, CFrame.new(0, 0.5 * s, 0)), { tex = TX.fbBolt, color = seqC(C(150, 255, 236)),
		size = seqN(2.0 * s, 0.4 * s), alpha = seqN(0.15, 1), rate = 6, speed = 1, life = 0.5, le = 1,
		flip = Enum.ParticleFlipbookLayout.Grid4x4, spread = 90 })
	lamp(b, NEONC, 18, 1.4)
end }

VARIANTS[12] = { key = "12", name = "СОЛНЦЕ", tier = "альтернатива", tone = C(255, 214, 90),
build = function(m, s)
	local SUN, SUN_D, WHITE2 = C(255, 206, 80), C(238, 150, 40), C(255, 248, 224)
	cylX(m, "Bar", 13.6 * s, 0.55 * s, CFrame.new(), C(226, 180, 90))
	pad(m, s, WHITE2, C(206, 158, 70))
	for k = -1, 1, 2 do
		cylX(m, "Ring", 0.4 * s, 1.1 * s, CFrame.new(k * 1.8 * s, 0, 0), SUN_D)
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = SUN_D, ring = WHITE2, bush = SUN_D, lock = SUN_D,
			plateBig = SUN, plateBigRim = SUN_D, plateSmall = WHITE2, plateSmallRim = SUN_D })
		local cx = side * 6.2 * s
		-- солнечный диск: ядро, ободок и лучи
		local disc0 = cylX(m, "Disc", 1.2 * s, 4.0 * s, CFrame.new(cx, 0, 0), SUN)
		disc0.Material = Enum.Material.SmoothPlastic
		local glow = cylX(m, "Glow", 1.3 * s, 3.0 * s, CFrame.new(cx + side * 0.2 * s, 0, 0), C(255, 236, 150), NEON)
		glow.Transparency = 0.12
		cylX(m, "Rim", 0.6 * s, 4.4 * s, CFrame.new(cx, 0, 0), SUN_D)
		for k = 0, 11 do
			local a = rad(k * 30)
			local long = (k % 2 == 0)
			mk(m, "Ray", "block", V3(0.9 * s, (long and 2.8 or 1.7) * s, 0.7 * s),
				CFrame.new(cx, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, (long and 3.4 or 2.9) * s, 0),
				long and SUN or SUN_D, NEON)
		end
		-- нимб с бусинами
		for k = 0, 7 do
			local a = rad(k * 45 + 22)
			blob(m, "Bead", V3(0.7 * s, 0.7 * s, 0.7 * s),
				CFrame.new(cx + side * 1.1 * s, math.cos(a) * 2.2 * s, math.sin(a) * 2.2 * s), WHITE2)
		end
		blob(m, "Gem", V3(1.3 * s, 1.3 * s, 1.3 * s), CFrame.new(side * 5.0 * s, 0, 0), C(255, 244, 180), NEON)
	end
	local b = m:FindFirstChild("Bar")
	for k = -1, 1, 2 do
		ring(b, CFrame.new(k * 6.2 * s, 0, 0) * CFrame.Angles(0, rad(90), 0), 3.2 * s,
			{ tex = TX.softBar, color = seqC(C(255, 226, 150)), w = 0.9 * s, tspeed = 0.8 })
	end
	emit(att(b, CFrame.new()), { tex = TX.rayLine, color = seqC(C(255, 240, 180)), size = seqN(0.5 * s, 3.4 * s),
		alpha = seqN(0.35, 1), rate = 7, speed = 0.4, life = 1.4, le = 1 })
	emit(att(b, CFrame.new(0, 0.6 * s, 0)), { tex = TX.star4, color = seqC(C(255, 232, 150)),
		size = seqN(1.4 * s, 0), rate = 14, speed = 1.6, life = 1.2, le = 1, spread = 85 })
	emit(att(b, CFrame.new(0, -0.5 * s, 0)), { tex = TX.ember, color = seqC(C(255, 196, 90)),
		size = seqN(0.6 * s, 0), rate = 10, speed = 2.2, life = 1.2, le = 1, accel = V3(0, 2, 0), spread = 70 })
	lamp(b, C(255, 220, 130), 20, 1.5)
end }

----------------------------------------------------------------
-- НЕ-ГРИФЫ (26 сентября 2026; владелец: «список не должен быть в основном
-- грифами — как в других играх: гриф, посох Царя Обезьян, снова гриф,
-- что-то совсем другое — гигантская шестерня, якорь, валун, сундук,
-- молот, кристальная колонна; половина грифов, половина — предметы, у
-- каждого максимум деталей и эффектов, читается с одного взгляда»).
-- Двенадцать тематических предметов — держатся так же (на плечах/над
-- головой), но БЕЗ анатомии штанги: каждый строит свой хват сам.
----------------------------------------------------------------
local NEW_ITEMS = {}

-- N1 · ПОСОХ ЦАРЯ ОБЕЗЬЯН — золото и лак, огненная жемчужина на торцах
local function buildStaff(m, s)
	local RED, RED_D, GOLD3, GOLD_D3 = C(196, 48, 44), C(140, 30, 28), C(255, 210, 90), C(190, 140, 40)
	cylX(m, "Bar", 15.0 * s, 0.56 * s, CFrame.new(), RED)
	for k = -5, 5 do
		cylX(m, "Lacq", 0.62 * s, 0.6 * s, CFrame.new(k * 1.15 * s, 0, 0), (k % 2 == 0) and RED or RED_D)
	end
	pad(m, s, C(120, 60, 40), GOLD_D3)
	for k = -3, 3 do
		cylX(m, "Band", 0.22 * s, 0.72 * s, CFrame.new(k * 1.9 * s, 0, 0), GOLD3)
	end
	for side = -1, 1, 2 do
		local capX = side * 7.5 * s
		cylX(m, "CapRing", 0.5 * s, 1.1 * s, CFrame.new(side * 6.9 * s, 0, 0), GOLD3)
		for k = 0, 5 do
			local a = rad(k * 60)
			blob(m, "CapBead", V3(0.28 * s, 0.28 * s, 0.28 * s),
				CFrame.new(side * 6.9 * s, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0.85 * s, 0), GOLD_D3)
		end
		mk(m, "CapCone", "block", V3(1.1 * s, 0.9 * s, 0.9 * s), CFrame.new(capX, 0, 0), GOLD3)
		local pearl = blob(m, "Pearl", V3(1.3 * s, 1.3 * s, 1.3 * s), CFrame.new(side * 8.3 * s, 0, 0), C(255, 236, 160), NEON)
		pearl.Transparency = 0.1
		local aura = blob(m, "Aura", V3(2.1 * s, 2.1 * s, 2.1 * s), CFrame.new(side * 8.3 * s, 0, 0), C(255, 210, 120), NEON)
		aura.Transparency = 0.62
		lamp(pearl, C(255, 214, 120), 16, 1.3)
	end
	local b = m:FindFirstChild("Bar")
	for k = -1, 1, 2 do
		ring(b, CFrame.new(k * 8.3 * s, 0, 0) * CFrame.Angles(0, rad(90), 0), 1.6 * s,
			{ tex = TX.energy, color = seqC(C(255, 214, 120)), w = 0.4 * s, tspeed = 1.8 })
	end
	emit(att(b, CFrame.new()), { tex = TX.starCartoon, color = seqC(C(255, 224, 140)), size = seqN(1.0 * s, 0),
		rate = 14, speed = 1.8, life = 1.2, le = 1, spread = 80 })
	emit(att(b, CFrame.new(0, 0.4 * s, 0)), { tex = TX.ember, color = seqC(C(255, 150, 60)), size = seqN(0.5 * s, 0),
		rate = 10, speed = 2.2, life = 1.0, le = 1, accel = V3(0, 2, 0), spread = 70 })
end
NEW_ITEMS[1] = { key = "N1", name = "ПОСОХ", tier = "оверхед · предмет", tone = C(255, 210, 90), build = buildStaff }

-- N2 · ГИГАНТСКАЯ ШЕСТЕРНЯ — зубья, спицы, ступица с болтами, ржавчина
local function buildCog(m, s)
	local IRON2, IRON2_D, RUST2 = C(150, 140, 120), C(96, 90, 78), C(170, 110, 66)
	cylX(m, "Bar", 7.5 * s, 0.55 * s, CFrame.new(), C(70, 66, 60))
	pad(m, s, C(110, 104, 92), IRON2_D)
	local rimD = 5.2 * s
	local disc0 = cylX(m, "Disc", 1.1 * s, rimD, CFrame.new(), IRON2)
	cylX(m, "Rim", 0.5 * s, rimD * 1.02, CFrame.new(), IRON2_D)
	for k = 0, 15 do
		local a = rad(k * 22.5)
		mk(m, "Tooth2", "block", V3(0.7 * s, 0.62 * s, 0.62 * s),
			CFrame.new() * CFrame.Angles(a, 0, 0) * CFrame.new(0, rimD / 2 + 0.3 * s, 0), IRON2_D)
	end
	for k = 0, 5 do
		local a = rad(k * 60)
		mk(m, "Spoke", "block", V3(1.0 * s, rimD * 0.7, 0.5 * s), CFrame.new() * CFrame.Angles(a, 0, 0), IRON2)
	end
	cylX(m, "Hub", 1.3 * s, 1.6 * s, CFrame.new(), IRON2_D)
	for k = 0, 5 do
		local a = rad(k * 60 + 30)
		blob(m, "Bolt2", V3(0.24 * s, 0.24 * s, 0.24 * s), CFrame.new(0.1 * s, math.cos(a) * 0.75 * s, math.sin(a) * 0.75 * s), C(60, 56, 50))
	end
	for k = 0, 3 do
		local a = rad(k * 90 + 20)
		blob(m, "Rust2", V3(0.2 * s, 0.9 * s, 0.9 * s), CFrame.new(0.15 * s, math.cos(a) * rimD * 0.38, math.sin(a) * rimD * 0.38), RUST2)
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new()), { tex = TX.residue, color = seqC(C(200, 190, 160)), size = seqN(0.4 * s, 0),
		rate = 8, speed = 1.4, life = 1.0, le = 0.5, spread = 80 })
	emit(att(b, CFrame.new()), { tex = TX.smoke, color = seqC(C(150, 140, 130)), size = seqN(0.6 * s, 1.2 * s),
		alpha = seqN(0.6, 1), rate = 4, speed = 0.5, life = 1.3, le = 0.1 })
	lamp(disc0, C(220, 200, 160), 10, 0.5)
end
NEW_ITEMS[2] = { key = "N2", name = "ШЕСТЕРНЯ", tier = "на спине · предмет", tone = C(200, 190, 160), build = buildCog }

-- N3 · ЯКОРЬ — шток-крестовина, кольцо на одном конце, флюки на другом
local function buildAnchor(m, s)
	local IRON, IRON_D, RUST = C(92, 98, 110), C(54, 58, 68), C(150, 100, 62)
	cylX(m, "Bar", 13.0 * s, 0.55 * s, CFrame.new(), IRON)
	pad(m, s, C(70, 76, 88), IRON_D)
	for k = -2, 2 do
		cylX(m, "Rivet", 0.24 * s, 0.62 * s, CFrame.new(k * 1.0 * s, 0, 0), IRON_D)
	end
	for k = -1, 1, 2 do
		cylX(m, "Stock", 2.6 * s, 0.32 * s, CFrame.new(k * 2.8 * s, 0, 0) * CFrame.Angles(0, 0, rad(90)), IRON_D)
		for j = -1, 1, 2 do
			blob(m, "StockCap", V3(0.48 * s, 0.48 * s, 0.48 * s), CFrame.new(k * 2.8 * s, j * 1.3 * s, 0), IRON_D)
		end
	end
	local ringX = 6.6 * s
	cylX(m, "RingNeck", 0.9 * s, 0.42 * s, CFrame.new(ringX - 0.4 * s, 0, 0), IRON)
	for k = 0, 9 do
		local a = rad(k * 36)
		blob(m, "RingLink", V3(0.5 * s, 0.5 * s, 0.5 * s),
			CFrame.new(ringX + 0.5 * s, math.cos(a) * 1.5 * s, math.sin(a) * 1.5 * s), IRON)
	end
	local flukeX = -6.6 * s
	cylX(m, "Crown", 0.9 * s, 0.7 * s, CFrame.new(flukeX + 0.4 * s, 0, 0), IRON_D)
	for side = -1, 1, 2 do
		for k = 0, 2 do
			local len = (1.6 - k * 0.25) * s
			mk(m, "Fluke", "block", V3(len, 0.55 * s, 0.4 * s),
				CFrame.new(flukeX, 0, 0) * CFrame.Angles(0, 0, rad(side * (30 + k * 22))) * CFrame.new(-len / 2 - 0.3 * s, 0, 0), IRON)
		end
		mk(m, "FlukeTip", "block", V3(0.5 * s, 0.35 * s, 0.3 * s),
			CFrame.new(flukeX, 0, 0) * CFrame.Angles(0, 0, rad(side * 96)) * CFrame.new(-2.3 * s, 0, 0), C(220, 210, 196))
	end
	for k = -1, 1, 2 do
		blob(m, "Rust", V3(0.9 * s, 0.6 * s, 0.5 * s), CFrame.new(k * 3.6 * s, 0.5 * s, 0.4 * s), RUST)
		mk(m, "Kelp", "block", V3(0.3 * s, 1.6 * s, 0.3 * s), CFrame.new(k * 4.6 * s, -1.2 * s, 0) * CFrame.Angles(0, 0, rad(k * 20)), C(60, 120, 70))
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, -0.6 * s, 0)), { tex = TX.bubble, color = seqC(C(200, 230, 255)), size = seqN(0.5 * s, 0.9 * s),
		alpha = seqN(0.2, 1), rate = 10, speed = 1.4, life = 1.6, le = 0.3, accel = V3(0, 2.4, 0), spread = 40 })
	emit(att(b, CFrame.new(0, 0.4 * s, 0)), { tex = TX.residue, color = seqC(C(150, 190, 220)), size = seqN(0.4 * s, 0),
		rate = 6, speed = 0.8, life = 1.4, le = 0.2, accel = V3(0, -1, 0) })
	lamp(b, C(140, 190, 230), 12, 0.6)
end
NEW_ITEMS[3] = { key = "N3", name = "ЯКОРЬ", tier = "предмет", tone = C(140, 190, 230), build = buildAnchor }

-- N4 · ВАЛУН С РУНАМИ — грани-сколы, мох, светящиеся руны и трещины
local function buildBoulder(m, s)
	local STONE, STONE_D, MOSS, RUNE = C(120, 118, 128), C(80, 78, 90), C(96, 160, 84), C(140, 220, 255)
	cylX(m, "Bar", 6.4 * s, 0.55 * s, CFrame.new(), C(70, 66, 76))
	pad(m, s, C(90, 88, 98), STONE_D)
	blob(m, "Boulder", V3(6.2 * s, 5.2 * s, 5.6 * s), CFrame.new(0, 2.0 * s, 0.4 * s), STONE)
	for k = 0, 6 do
		local a = rad(k * 51)
		mk(m, "Facet", "block", V3(1.6 * s, 1.6 * s, 0.4 * s),
			CFrame.new(0, 2.0 * s, 0.4 * s) * CFrame.Angles(a, a * 0.6, 0) * CFrame.new(0, 0, 2.6 * s), STONE_D)
	end
	for k = 0, 4 do
		local a = rad(k * 72 + 10)
		blob(m, "Moss", V3(1.1 * s, 0.6 * s, 1.1 * s),
			CFrame.new(math.cos(a) * 2.4 * s, 1.0 * s + math.sin(a) * 0.6 * s, 0.4 * s + math.sin(a * 1.7) * 1.6 * s), MOSS)
	end
	for k = 0, 4 do
		local a = rad(k * 72)
		mk(m, "Rune", "block", V3(0.9 * s, 0.14 * s, 0.14 * s),
			CFrame.new(math.cos(a) * 2.0 * s, 2.4 * s + math.sin(a) * 1.6 * s, 3.0 * s) * CFrame.Angles(0, 0, a), RUNE, NEON)
	end
	local core = blob(m, "RuneCore", V3(1.0 * s, 1.0 * s, 1.0 * s), CFrame.new(0, 2.0 * s, 3.2 * s), RUNE, NEON)
	core.Transparency = 0.2
	for k = -1, 1, 2 do
		mk(m, "Crack", "block", V3(0.14 * s, 2.2 * s, 0.14 * s), CFrame.new(k * 1.4 * s, 1.6 * s, 3.0 * s) * CFrame.Angles(0, 0, rad(k * 18)), STONE_D)
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 1.6 * s, 2.2 * s)), { tex = TX.twinkle, color = seqC(RUNE), size = seqN(0.6 * s, 0),
		rate = 8, speed = 0.6, life = 1.4, le = 1, squash = seqN(-0.5, 0.5) })
	emit(att(b, CFrame.new(0, 0.6 * s, 0)), { tex = TX.smoke, color = seqC(C(150, 150, 160)), size = seqN(0.8 * s, 1.8 * s),
		alpha = seqN(0.65, 1), rate = 4, speed = 0.6, life = 1.6, le = 0.1 })
	lamp(core, RUNE, 14, 1.1)
end
NEW_ITEMS[4] = { key = "N4", name = "ВАЛУН С РУНАМИ", tier = "предмет", tone = C(140, 220, 255), build = buildBoulder }

-- N5 · СУНДУК — золотые полосы и уголки, замок, монеты и самоцветы
local function buildChest(m, s)
	local WOODC, WOODC_D, GOLD4 = C(150, 100, 58), C(108, 70, 40), C(255, 210, 90)
	cylX(m, "Bar", 6.4 * s, 0.5 * s, CFrame.new(), C(70, 50, 34))
	pad(m, s, C(120, 80, 48), WOODC_D)
	mk(m, "Body", "block", V3(4.2 * s, 2.4 * s, 3.0 * s), CFrame.new(0, 1.6 * s, 0.8 * s), WOODC)
	for k = -1, 1, 2 do
		mk(m, "Plank", "block", V3(4.2 * s, 0.2 * s, 0.06 * s), CFrame.new(0, 1.6 * s + k * 0.7 * s, 0.8 * s + 1.51 * s), WOODC_D)
	end
	mk(m, "Lid", "block", V3(4.3 * s, 1.3 * s, 3.1 * s), CFrame.new(0, 3.0 * s, 0.5 * s) * CFrame.Angles(rad(-24), 0, 0), WOODC)
	for k = -1, 1, 2 do
		mk(m, "Band", "block", V3(0.3 * s, 2.5 * s, 3.2 * s), CFrame.new(k * 1.5 * s, 1.6 * s, 0.8 * s), GOLD4)
		mk(m, "LidBand", "block", V3(0.3 * s, 1.4 * s, 3.2 * s), CFrame.new(k * 1.55 * s, 3.0 * s, 0.5 * s) * CFrame.Angles(rad(-24), 0, 0), GOLD4)
	end
	for _, cx0 in ipairs({ -2.0, 2.0 }) do
		for _, cy0 in ipairs({ 0.55, 2.65 }) do
			blob(m, "Corner", V3(0.5 * s, 0.5 * s, 0.5 * s), CFrame.new(cx0 * s, cy0 * s, 2.3 * s), GOLD4)
		end
	end
	mk(m, "Lock", "block", V3(0.6 * s, 0.7 * s, 0.3 * s), CFrame.new(0, 2.0 * s, 2.35 * s), GOLD4)
	blob(m, "Keyhole", V3(0.2 * s, 0.2 * s, 0.2 * s), CFrame.new(0, 1.9 * s, 2.5 * s), C(30, 26, 20))
	for k = 0, 7 do
		local a = rad(k * 45)
		mk(m, "Coin", "cyl", V3(0.12 * s, 0.55 * s, 0.55 * s),
			CFrame.new(math.cos(a) * 1.4 * s, 2.2 * s + (k % 3) * 0.2 * s, 1.8 * s + math.sin(a) * 0.7 * s) * CFrame.Angles(0, rad(k * 35), rad(90)), GOLD4)
	end
	for k = 0, 3 do
		local col = ({ C(255, 90, 90), C(90, 190, 255), C(150, 255, 150), C(255, 210, 90) })[k + 1]
		blob(m, "Gem", V3(0.5 * s, 0.4 * s, 0.5 * s), CFrame.new((k - 1.5) * 0.7 * s, 2.05 * s, 2.0 * s), col, NEON)
	end
	local beam1 = blob(m, "GlowGap", V3(4.0 * s, 0.2 * s, 2.6 * s), CFrame.new(0, 2.3 * s, 0.9 * s), C(255, 236, 160), NEON)
	beam1.Transparency = 0.35
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 1.4 * s, 1.6 * s)), { tex = TX.starCartoon, color = seqC(GOLD4), size = seqN(0.8 * s, 0),
		rate = 14, speed = 2.0, life = 1.1, le = 1, accel = V3(0, 2.4, 0), spread = 80 })
	emit(att(b, CFrame.new(0, 1.4 * s, 1.6 * s)), { tex = TX.treasureRays, color = seqC(C(255, 236, 168)),
		size = seqN(0.8 * s, 3.2 * s), alpha = seqN(0.4, 1), rate = 3, speed = 0.2, life = 1.4, le = 1 })
	lamp(beam1, C(255, 220, 140), 16, 1.3)
end
NEW_ITEMS[5] = { key = "N5", name = "СУНДУК", tier = "предмет", tone = C(255, 210, 90), build = buildChest }

-- N6 · МОЛОТ — квадратный боёк с шипами и рунический светящийся пояс
local function buildHammer(m, s)
	local HAFT, HAFT_D, HEAD, HEAD_D, RUNE2 = C(120, 82, 50), C(84, 58, 36), C(96, 100, 112), C(58, 60, 70), C(255, 120, 60)
	cylX(m, "Bar", 10.5 * s, 0.5 * s, CFrame.new(), HAFT)
	for k = -3, 3 do
		cylX(m, "Wrap2", 0.3 * s, 0.62 * s, CFrame.new(k * 1.0 * s, 0, 0), (k % 2 == 0) and HAFT_D or HAFT)
	end
	pad(m, s, C(150, 108, 66), HAFT_D)
	local hx = 6.4 * s
	mk(m, "Head", "block", V3(2.4 * s, 3.2 * s, 3.4 * s), CFrame.new(hx, 0, 0), HEAD)
	mk(m, "HeadFace", "block", V3(0.3 * s, 3.0 * s, 3.2 * s), CFrame.new(hx + 1.25 * s, 0, 0), HEAD_D)
	mk(m, "HeadFace", "block", V3(0.3 * s, 3.0 * s, 3.2 * s), CFrame.new(hx - 1.25 * s, 0, 0), HEAD_D)
	for _, cy0 in ipairs({ -1.5, 1.5 }) do
		for _, cz0 in ipairs({ -1.6, 1.6 }) do
			mk(m, "Spike2", "block", V3(0.6 * s, 0.6 * s, 0.9 * s), CFrame.new(hx, cy0 * s, cz0 * s), HEAD_D)
		end
	end
	local band = cylX(m, "RuneBand", 0.5 * s, 3.5 * s, CFrame.new(hx, 0, 0), RUNE2, NEON)
	band.Transparency = 0.2
	for k = 0, 5 do
		local a = rad(k * 60)
		mk(m, "Chip", "block", V3(0.55 * s, 0.9 * s, 0.2 * s), CFrame.new(hx, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 1.75 * s, 0), RUNE2, NEON)
	end
	cylX(m, "Cap", 0.4 * s, 0.7 * s, CFrame.new(-4.9 * s, 0, 0), HEAD_D)
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(hx, 0, 0)), { tex = TX.ember, color = seqC(RUNE2), size = seqN(0.5 * s, 0),
		rate = 10, speed = 1.6, life = 1.0, le = 1, accel = V3(0, 1.6, 0), spread = 70 })
	emit(att(b, CFrame.new(hx, 0, 0)), { tex = TX.smoke, color = seqC(C(150, 150, 150)), size = seqN(0.7 * s, 1.5 * s),
		alpha = seqN(0.6, 1), rate = 4, speed = 0.6, life = 1.2, le = 0.15 })
	lamp(band, RUNE2, 14, 1.0)
end
NEW_ITEMS[6] = { key = "N6", name = "МОЛОТ", tier = "предмет", tone = C(255, 120, 60), build = buildHammer }

-- N7 · КРИСТАЛЛ-КОЛОННА — ШЕСТИГРАННАЯ призма (грани смотрят НАРУЖУ радиусом,
-- не крутятся вокруг своей же высокой оси — иначе читается «руками», а не
-- кристаллом, см. правило харнесса про грани), три яруса убывающего калибра,
-- спираль граней-бликов, шипастая корона на острие вместо круглого шара
local function buildCrystalPillar(m, s)
	local CRYS, CRYS_D, CRYS_L = C(140, 210, 255), C(90, 150, 210), C(210, 240, 255)
	cylX(m, "Bar", 6.4 * s, 0.5 * s, CFrame.new(), C(90, 100, 120))
	pad(m, s, C(120, 150, 190), CRYS_D)
	for tier = 0, 2 do
		local ty = (1.3 + tier * 2.1) * s
		local h = 2.1 * s
		local r = (1.55 - tier * 0.4) * s
		local col1 = (tier % 2 == 0) and CRYS or CRYS_D
		for k = 0, 5 do
			local ang = rad(k * 60 + tier * 20)
			mk(m, "Facet2", "block", V3(1.05 * s, h, 0.2 * s),
				CFrame.new(0, ty, 0) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, r), col1)
		end
		-- блик-жила по одной грани каждого яруса
		local bang = rad(tier * 20)
		mk(m, "Vein2", "block", V3(0.5 * s, h * 0.9, 0.06 * s),
			CFrame.new(0, ty, 0) * CFrame.Angles(0, bang, 0) * CFrame.new(0, 0, r + 0.02 * s), CRYS_L, NEON)
	end
	-- шипастая корона на острие вместо круглого шара (тот читался головой)
	for k = 0, 5 do
		local ang = rad(k * 60 + 30)
		mk(m, "Spire", "block", V3(0.34 * s, 2.3 * s, 0.34 * s),
			CFrame.new(0, 7.3 * s, 0) * CFrame.Angles(rad(16), ang, 0) * CFrame.new(0, 1.05 * s, 0), CRYS_L, NEON)
	end
	local core = blob(m, "TipCore", V3(0.7 * s, 0.7 * s, 0.7 * s), CFrame.new(0, 7.5 * s, 0), CRYS_L, NEON)
	core.Transparency = 0.1
	-- каменное основание, окатыши по кругу (низко, читаются как земля, не руки)
	blob(m, "Base2", V3(2.2 * s, 0.7 * s, 2.2 * s), CFrame.new(0, 0.25 * s, 0), C(110, 100, 96))
	for k = 0, 5 do
		local a = rad(k * 60)
		blob(m, "Pebble2", V3(0.55 * s, 0.4 * s, 0.55 * s),
			CFrame.new(math.cos(a) * 1.5 * s, 0.2 * s, math.sin(a) * 1.5 * s), (k % 2 == 0) and CRYS or C(110, 100, 96))
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 5.0 * s, 0)), { tex = TX.twinkle, color = seqC(CRYS_L), size = seqN(0.7 * s, 0),
		rate = 12, speed = 0.6, life = 1.3, le = 1, squash = seqN(-0.5, 0.5) })
	emit(att(b, CFrame.new(0, 3.0 * s, 0)), { tex = TX.energy, color = seqC(CRYS), size = seqN(0.4 * s, 2.0 * s),
		alpha = seqN(0.5, 1), rate = 3, speed = 0.2, life = 1.5, le = 0.8 })
	lamp(core, CRYS_L, 14, 1.1)
end
NEW_ITEMS[7] = { key = "N7", name = "КРИСТАЛЛ-КОЛОННА", tier = "на плече · предмет", tone = C(140, 210, 255), build = buildCrystalPillar }

-- N8 · БРЕВНО С ГРИБАМИ — кора кольцами, срезы на торцах, светящиеся шляпки
local function buildLog(m, s)
	local BARK, BARK_D, MUSH_S, MUSH_CAP, MUSH_SPOT = C(120, 90, 60), C(80, 58, 38), C(240, 224, 200), C(216, 74, 74), C(255, 244, 224)
	cylX(m, "Bar", 12.5 * s, 1.1 * s, CFrame.new(), BARK)
	for k = -4, 4 do
		cylX(m, "Bark", 0.5 * s, 1.16 * s, CFrame.new(k * 1.3 * s, 0, 0), (k % 2 == 0) and BARK or BARK_D)
	end
	for side = -1, 1, 2 do
		cylX(m, "Cut", 0.2 * s, 1.15 * s, CFrame.new(side * 6.25 * s, 0, 0), C(214, 186, 140))
		for r = 1, 3 do
			cylX(m, "Ring2", 0.22 * s, (1.15 - r * 0.28) * s, CFrame.new(side * 6.3 * s, 0, 0), (r % 2 == 0) and C(190, 158, 110) or C(214, 186, 140))
		end
	end
	for k = -2, 2 do
		blob(m, "Moss2", V3(0.9 * s, 0.5 * s, 1.0 * s), CFrame.new(k * 1.7 * s, 1.0 * s, 0.4 * s), C(96, 160, 84))
	end
	for k = 0, 4 do
		local x = (k - 2) * 2.0 * s
		local stemH = (0.9 + (k % 2) * 0.4) * s
		cylX(m, "Stem", stemH, 0.32 * s, CFrame.new(x, 1.1 * s, 0) * CFrame.Angles(0, 0, rad(90)) * CFrame.new(0, stemH / 2, 0), MUSH_S)
		blob(m, "Cap", V3(0.4 * s, 0.7 * s, 0.7 * s), CFrame.new(x, 1.1 * s + stemH, 0), MUSH_CAP)
		for sp = 0, 3 do
			local sa = rad(sp * 90 + k * 20)
			blob(m, "Spot", V3(0.14 * s, 0.1 * s, 0.14 * s),
				CFrame.new(x + math.cos(sa) * 0.28 * s, 1.1 * s + stemH + 0.2 * s, math.sin(sa) * 0.28 * s), MUSH_SPOT)
		end
		local glow = blob(m, "CapGlow", V3(0.44 * s, 0.2 * s, 0.74 * s), CFrame.new(x, 1.1 * s + stemH - 0.15 * s, 0), C(150, 255, 190), NEON)
		glow.Transparency = 0.45
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 1.6 * s, 0)), { tex = TX.puff, color = seqC(C(150, 255, 190)), size = seqN(0.5 * s, 1.0 * s),
		alpha = seqN(0.3, 1), rate = 6, speed = 0.6, life = 1.6, le = 0.4, accel = V3(0, 0.8, 0) })
	emit(att(b, CFrame.new(0, 1.2 * s, 0)), { tex = TX.twinkle, color = seqC(C(255, 244, 180)), size = seqN(0.4 * s, 0),
		rate = 8, speed = 0.5, life = 1.4, le = 1, squash = seqN(-0.4, 0.4) })
	lamp(b, C(150, 255, 190), 12, 0.7)
end
NEW_ITEMS[8] = { key = "N8", name = "БРЕВНО С ГРИБАМИ", tier = "на плечах · предмет", tone = C(150, 255, 190), build = buildLog }

-- N9 · ШИНА — протектор шашками, боковины, металлический обод со спицами
local function buildTire(m, s)
	local RUBBER, RUBBER_D, RIM = C(40, 38, 44), C(24, 22, 26), C(190, 194, 202)
	cylX(m, "Bar", 6.4 * s, 0.5 * s, CFrame.new(), C(70, 66, 60))
	pad(m, s, C(90, 86, 80), C(50, 48, 44))
	for k = 0, 11 do
		local a = rad(k * 30)
		mk(m, "Tread", "block", V3(1.1 * s, 1.0 * s, 1.3 * s),
			CFrame.new() * CFrame.Angles(a, 0, 0) * CFrame.new(0, 2.6 * s, 0), (k % 2 == 0) and RUBBER or RUBBER_D)
	end
	cylX(m, "Sidewall", 0.5 * s, 5.0 * s, CFrame.new(0.9 * s, 0, 0), RUBBER)
	cylX(m, "Sidewall", 0.5 * s, 5.0 * s, CFrame.new(-0.9 * s, 0, 0), RUBBER)
	cylX(m, "Rim2", 0.7 * s, 2.6 * s, CFrame.new(), RIM, Enum.Material.Metal)
	for k = 0, 5 do
		local a = rad(k * 60)
		mk(m, "Spoke2", "block", V3(0.9 * s, 1.1 * s, 0.3 * s), CFrame.new() * CFrame.Angles(a, 0, 0), RIM)
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new()), { tex = TX.smoke, color = seqC(C(120, 116, 112)), size = seqN(0.6 * s, 1.4 * s),
		alpha = seqN(0.6, 1), rate = 6, speed = 1.0, life = 1.2, le = 0.15 })
	emit(att(b, CFrame.new()), { tex = TX.residue, color = seqC(C(160, 150, 130)), size = seqN(0.4 * s, 0),
		rate = 8, speed = 1.6, life = 0.9, le = 0.2, spread = 90 })
	lamp(b, C(200, 190, 170), 8, 0.4)
end
NEW_ITEMS[9] = { key = "N9", name = "ШИНА", tier = "предмет", tone = C(190, 194, 202), build = buildTire }

-- N10 · КОСТЯНАЯ ДУБИНА — навершие с шипами-костями, обмотка на рукояти
local function buildBoneClub(m, s)
	local BONE2, BONE2_D = C(232, 222, 198), C(178, 166, 140)
	cylX(m, "Bar", 9.0 * s, 0.5 * s, CFrame.new(), BONE2_D)
	pad(m, s, C(196, 60, 48), C(40, 36, 42))
	local headX = 6.0 * s
	blob(m, "ClubHead", V3(3.0 * s, 3.0 * s, 3.0 * s), CFrame.new(headX, 0, 0), BONE2)
	for k = 0, 7 do
		local a = rad(k * 45)
		mk(m, "Knob", "block", V3(1.0 * s, 0.7 * s, 0.7 * s), CFrame.new(headX, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 1.6 * s, 0), BONE2_D)
	end
	cylX(m, "Cap2", 0.4 * s, 0.7 * s, CFrame.new(-4.9 * s, 0, 0), BONE2_D)
	for k = -2, 2 do
		cylX(m, "Wrap3", 0.24 * s, 0.6 * s, CFrame.new(k * 0.5 * s, 0, 0), C(150, 40, 36))
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(headX, 0, 0)), { tex = TX.residue, color = seqC(C(210, 200, 180)), size = seqN(0.4 * s, 0),
		rate = 6, speed = 1.0, life = 1.0, le = 0.2, spread = 70 })
	emit(att(b, CFrame.new(headX, 0, 0)), { tex = TX.smoke, color = seqC(C(150, 140, 130)), size = seqN(0.5 * s, 1.1 * s),
		alpha = seqN(0.6, 1), rate = 4, speed = 0.5, life = 1.2, le = 0.1 })
	lamp(b, C(220, 200, 170), 8, 0.4)
end
NEW_ITEMS[10] = { key = "N10", name = "КОСТЯНАЯ ДУБИНА", tier = "предмет", tone = C(232, 222, 198), build = buildBoneClub }

-- N11 · БОЧКА — клёпки бочкой, металлические обручи, кран, брызги
local function buildKeg(m, s)
	local WOODK, WOODK_D, BAND2 = C(150, 104, 62), C(108, 72, 42), C(90, 90, 98)
	cylX(m, "Bar", 6.4 * s, 0.5 * s, CFrame.new(), C(70, 50, 34))
	pad(m, s, C(120, 82, 48), WOODK_D)
	local RS = { 1.6, 2.0, 2.3, 2.4, 2.3, 2.0, 1.6 }
	for i, r in ipairs(RS) do
		local x = (i - 4) * 0.85 * s
		cylX(m, "Stave", 0.9 * s, r * s, CFrame.new(x, 0, 0), (i % 2 == 0) and WOODK or WOODK_D)
	end
	for k = -1, 1, 2 do
		cylX(m, "HoopBand", 0.3 * s, 2.5 * s, CFrame.new(k * 2.1 * s, 0, 0), BAND2, Enum.Material.Metal)
	end
	cylX(m, "HoopBand", 0.3 * s, 2.44 * s, CFrame.new(), BAND2, Enum.Material.Metal)
	mk(m, "Tap", "block", V3(0.4 * s, 0.4 * s, 0.6 * s), CFrame.new(0, 2.3 * s, 0), BAND2)
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 2.3 * s, 0)), { tex = TX.bubble, color = seqC(C(255, 214, 120)), size = seqN(0.4 * s, 0.2 * s),
		alpha = seqN(0.2, 1), rate = 8, speed = 1.2, life = 1.0, le = 0.3, accel = V3(0, 2, 0), spread = 40 })
	emit(att(b, CFrame.new()), { tex = TX.residue, color = seqC(C(200, 160, 100)), size = seqN(0.3 * s, 0),
		rate = 5, speed = 0.6, life = 1.0, le = 0.2 })
	lamp(b, C(220, 180, 120), 8, 0.4)
end
NEW_ITEMS[11] = { key = "N11", name = "БОЧКА", tier = "предмет", tone = C(220, 180, 120), build = buildKeg }

-- N12 · НАКОВАЛЬНЯ — рог, лицо, раскалённая подкова на столе
local function buildAnvil(m, s)
	local IRON3, IRON3_D, EMBER3 = C(60, 58, 64), C(34, 32, 38), C(255, 140, 60)
	cylX(m, "Bar", 6.4 * s, 0.55 * s, CFrame.new(), C(50, 48, 54))
	pad(m, s, C(80, 78, 86), IRON3_D)
	mk(m, "Base3", "block", V3(2.6 * s, 1.0 * s, 2.2 * s), CFrame.new(0, -1.0 * s, 0), IRON3_D)
	mk(m, "Waist", "block", V3(1.2 * s, 0.8 * s, 1.4 * s), CFrame.new(0, -0.2 * s, 0), IRON3)
	mk(m, "Face", "block", V3(3.6 * s, 1.1 * s, 2.0 * s), CFrame.new(0, 0.6 * s, 0), IRON3)
	mk(m, "Horn3", "block", V3(1.8 * s, 0.8 * s, 0.8 * s), CFrame.new(-2.6 * s, 0.55 * s, 0), IRON3)
	blob(m, "HornTip3", V3(0.5 * s, 0.5 * s, 0.5 * s), CFrame.new(-3.5 * s, 0.5 * s, 0), IRON3_D)
	mk(m, "Table3", "block", V3(1.0 * s, 0.3 * s, 1.2 * s), CFrame.new(2.3 * s, 1.25 * s, 0), IRON3)
	blob(m, "Hole3", V3(0.3 * s, 0.3 * s, 0.3 * s), CFrame.new(2.5 * s, 1.2 * s, 0.5 * s), C(20, 20, 24))
	for k = 0, 6 do
		local a = rad(80 + k * 40 / 6)
		blob(m, "HorseShoe", V3(0.24 * s, 0.2 * s, 0.24 * s), CFrame.new(math.cos(a) * 0.7 * s, 1.2 * s, math.sin(a) * 0.7 * s), EMBER3, NEON)
	end
	local b = m:FindFirstChild("Bar")
	emit(att(b, CFrame.new(0, 1.4 * s, 0)), { tex = TX.ember, color = seqC(EMBER3), size = seqN(0.5 * s, 0),
		rate = 12, speed = 2.0, life = 1.0, le = 1, accel = V3(0, 2, 0), spread = 60 })
	emit(att(b, CFrame.new(0, 1.4 * s, 0)), { tex = TX.smoke, color = seqC(C(90, 86, 86)), size = seqN(0.6 * s, 1.4 * s),
		alpha = seqN(0.6, 1), rate = 5, speed = 0.6, life = 1.4, le = 0.15 })
	lamp(b, EMBER3, 12, 1.0)
end
NEW_ITEMS[12] = { key = "N12", name = "НАКОВАЛЬНЯ", tier = "предмет", tone = C(255, 140, 60), build = buildAnvil }

for _, v in ipairs(VARIANTS) do
	v.kind = "bar"
end
for _, v in ipairs(NEW_ITEMS) do
	v.kind = "item"
end

-- ПОРЯДОК ВИТРИНЫ — вперемешку, как просил владелец: гриф, посох, гриф,
-- шестерня, гриф, якорь… Половина линейки — грифы, половина — предметы.
local LINEUP = {}
for i = 1, 12 do
	table.insert(LINEUP, VARIANTS[i])
	table.insert(LINEUP, NEW_ITEMS[i])
end

----------------------------------------------------------------
-- Подписи площадки
----------------------------------------------------------------
local function label(parent, text, color)
	local sx, sz = parent.Size.X, parent.Size.Z
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(sz * 8, sx * 8)
	gui.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromOffset(sx * 8, sz * 8)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Rotation = 90
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.BuilderSansBold
	t.TextScaled = true
	t.TextColor3 = color or C(240, 240, 248)
	t.Text = text
	t.Parent = gui
	local s = Instance.new("UIStroke")
	s.Thickness = 6
	s.Color = C(10, 10, 14)
	s.Parent = t
end

local function plate(parent, x, z, w, d, text, col, ink)
	local p = mk(parent, "Plate", "block", V3(w, 1.2, d), CFrame.new(x, TOP + 0.6, z), col or C(38, 36, 46))
	label(p, text, ink)
	return p
end

local function tag(parent, at, text, color, scale)
	local p = Instance.new("Part")
	p.Name = "Tag"
	p.Anchored, p.CanCollide, p.Transparency = true, false, 1
	p.Size = V3(1, 1, 1)
	p.Position = at
	p.Parent = parent
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromScale(34 * (scale or 1), 4.4 * (scale or 1))
	b.MaxDistance = 800
	b.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.BuilderSansBold
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color or C(255, 228, 140)
	t.Parent = b
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = C(8, 8, 12)
	s.Parent = t
end

----------------------------------------------------------------
-- Манекен 5.5 в полуприседе с грифом ИГРОВОГО размера
----------------------------------------------------------------
local function dummy(parent, x, z, variant)
	local m = Instance.new("Model")
	m.Name = "Player"
	m.Parent = parent
	local skin, cloth, boot = C(255, 206, 158), C(64, 128, 226), C(44, 44, 56)
	local y = TOP
	-- ноги в полуприседе: бедро под углом, голень почти вертикально
	for side = -1, 1, 2 do
		mk(m, "Shin", "block", V3(0.95, 1.9, 0.95), CFrame.new(x + side * 0.62, y + 0.95, z) * CFrame.Angles(rad(12), 0, 0), boot)
		mk(m, "Thigh", "block", V3(1.05, 1.7, 1.05),
			CFrame.new(x + side * 0.62, y + 2.6, z - 0.42) * CFrame.Angles(rad(-42), 0, 0), cloth)
	end
	mk(m, "Torso", "block", V3(2.4, 2.1, 1.2), CFrame.new(x, y + 3.5, z - 0.55) * CFrame.Angles(rad(-18), 0, 0), cloth)
	mk(m, "Head", "block", V3(1.5, 1.5, 1.5), CFrame.new(x, y + 4.8, z + 0.15), skin)
	-- руки вверх к грифу
	for side = -1, 1, 2 do
		mk(m, "UpperArm", "block", V3(0.75, 1.3, 0.75),
			CFrame.new(x + side * 1.6, y + 4.0, z - 0.5) * CFrame.Angles(0, 0, rad(side * 26)), skin)
		mk(m, "Forearm", "block", V3(0.7, 1.2, 0.7), CFrame.new(x + side * 2.05, y + 4.4, z - 0.6), skin)
	end
	-- гриф на плечах, игровой размер
	local bb = Instance.new("Model")
	bb.Name = "Bar"
	variant.build(bb, 1)
	for _, d in ipairs(bb:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CFrame = CFrame.new(x, y + 4.15, z - 0.85) * d.CFrame
		end
	end
	bb.Parent = m
	return m
end

----------------------------------------------------------------
-- Манекен, держащий предмет НАД ГОЛОВОЙ (оверхед-жим), тоже игровой размер —
-- третий манекен, показывает не-гриф вживую (задача: «покажи новый оверхед-
-- предмет в истинном игровом масштабе»).
----------------------------------------------------------------
local function dummyOverhead(parent, x, z, variant)
	local m = Instance.new("Model")
	m.Name = "PlayerOverhead"
	m.Parent = parent
	local skin, cloth, boot = C(255, 206, 158), C(226, 84, 74), C(44, 44, 56)
	local y = TOP
	for side = -1, 1, 2 do
		mk(m, "Shin", "block", V3(0.95, 1.9, 0.95), CFrame.new(x + side * 0.62, y + 0.95, z), boot)
		mk(m, "Thigh", "block", V3(1.05, 1.7, 1.05), CFrame.new(x + side * 0.62, y + 2.7, z), cloth)
	end
	mk(m, "Torso", "block", V3(2.4, 2.2, 1.2), CFrame.new(x, y + 3.9, z) * CFrame.Angles(rad(-6), 0, 0), cloth)
	mk(m, "Head", "block", V3(1.5, 1.5, 1.5), CFrame.new(x, y + 5.3, z + 0.1), skin)
	-- руки прямые вверх, кисти ровно под хватом предмета (±2.2 — как у грифа)
	for side = -1, 1, 2 do
		mk(m, "UpperArm", "block", V3(0.75, 1.6, 0.75),
			CFrame.new(x + side * 2.2, y + 5.3, z) * CFrame.Angles(0, 0, rad(side * 4)), skin)
		mk(m, "Forearm", "block", V3(0.7, 1.6, 0.7), CFrame.new(x + side * 2.2, y + 6.8, z), skin)
	end
	local bb = Instance.new("Model")
	bb.Name = "Item"
	variant.build(bb, 1)
	for _, d in ipairs(bb:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CFrame = CFrame.new(x, y + 7.7, z) * d.CFrame
		end
	end
	bb.Parent = m
	return m
end

----------------------------------------------------------------
local T = {}

local function count(model)
	local n = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

function T.clear()
	local old = workspace:FindFirstChild(ROOT)
	if old then
		local n = count(old)
		old:Destroy()
		return "снесено, деталей было " .. n
	end
	return "площадки не было"
end

function T.build()
	T.clear()
	local root = Instance.new("Model")
	root.Name = ROOT
	root.Parent = workspace
	local labels = Instance.new("Model")
	labels.Name = "Labels"
	labels.Parent = root

	local f = Instance.new("Model")
	f.Name = "Floor"
	f.Parent = root
	local light, dark = C(74, 70, 86), C(46, 44, 58)
	local top = mk(f, "Plate", "block", V3(PLATE_W, 2, PLATE_D), CFrame.new(CX, TOP - 1, CZ), light, Enum.Material.Slate)
	top.CanCollide = true
	mk(f, "Plinth", "block", V3(PLATE_W + 12, 8, PLATE_D + 12), CFrame.new(CX, TOP - 6, CZ), dark, Enum.Material.Slate)
	local podH = TOP - 10 + 20
	mk(f, "Podium", "block", V3(PLATE_W - 30, podH, PLATE_D - 30),
		CFrame.new(CX, TOP - 10 - podH / 2, CZ), dark:Lerp(C(0, 0, 0), 0.45), Enum.Material.Slate)
	for _, dz in ipairs({ PLATE_D / 2 - 1.2, -PLATE_D / 2 + 1.2 }) do
		local e = mk(f, "Edge", "block", V3(PLATE_W, 0.5, 1.6), CFrame.new(CX, TOP + 0.05, CZ + dz), C(96, 205, 255), NEON)
		e.Transparency = 0.3
	end
	for _, dx in ipairs({ PLATE_W / 2 - 1.2, -PLATE_W / 2 + 1.2 }) do
		local e = mk(f, "Edge", "block", V3(1.6, 0.5, PLATE_D), CFrame.new(CX + dx, TOP + 0.05, CZ), C(96, 205, 255), NEON)
		e.Transparency = 0.3
	end

	local rack = Instance.new("Model")
	rack.Name = "Bars"
	rack.Parent = root
	local per = 8
	local step = (PLATE_W - 140) / per
	local counts = {}

	local function placeOne(v, x, z)
		local mm = Instance.new("Model")
		mm.Name = (v.kind == "item" and "Item_" or "Bar_") .. v.key
		v.build(mm, SCALE)
		local n = count(mm)
		for _, d in ipairs(mm:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CFrame = CFrame.new(x, TOP + 14, z) * d.CFrame
			end
		end
		mm.Parent = rack
		mk(rack, "Pad", "cyl", V3(3.2, 17, 17), CFrame.new(x, TOP + 1.6, z) * CFrame.Angles(0, 0, rad(90)),
			(v.kind == "item") and C(70, 56, 40) or C(60, 58, 72))
		local halo = mk(rack, "Halo", "cyl", V3(0.5, 18.4, 18.4),
			CFrame.new(x, TOP + 3.0, z) * CFrame.Angles(0, 0, rad(90)), v.tone, NEON)
		halo.Transparency = 0.3
		cylY(rack, "Post", 11, 1.6, CFrame.new(x, TOP + 7.5, z), C(60, 58, 72))
		plate(rack, x, z + 34, step - 8, 15, v.key .. " · " .. v.name, (v.kind == "item") and C(58, 40, 30) or nil)
		tag(labels, V3(x, TOP + 26, z), v.key .. " · " .. v.name .. "  (" .. v.tier .. ")", v.tone, 0.72)
		return n
	end

	for i, v in ipairs(LINEUP) do
		local col = (i - 1) % per
		local rowZ
		if i <= per then
			rowZ = ROW_FAR
		elseif i <= per * 2 then
			rowZ = ROW_MID
		else
			rowZ = ROW_NEW
		end
		local x = CX - (per - 1) * step / 2 + col * step
		local z = CZ + rowZ
		counts[i] = placeOne(v, x, z)
	end

	-- манекены: два в стойке с грифом, третий в оверхед-жиме с посохом — все игровой размер
	dummy(root, CX - 130, CZ + DUMMY_Z, VARIANTS[1])
	dummy(root, CX + 130, CZ + DUMMY_Z, VARIANTS[8])
	dummyOverhead(root, CX, CZ + DUMMY_Z, NEW_ITEMS[1])
	plate(root, CX - 130, CZ + DUMMY_Z - 26, 76, 14, "PLAYER 5.5 · ГРИФ, ИГРОВОЙ РАЗМЕР", nil, C(200, 226, 255))
	plate(root, CX + 130, CZ + DUMMY_Z - 26, 76, 14, "PLAYER 5.5 · ГРИФ, ИГРОВОЙ РАЗМЕР", nil, C(255, 200, 200))
	plate(root, CX, CZ + DUMMY_Z - 26, 76, 14, "PLAYER 5.5 · ОВЕРХЕД, ИГРОВОЙ РАЗМЕР", nil, C(255, 224, 170))

	tag(labels, V3(CX, TOP + 60, CZ - PLATE_D / 2 + 22),
		"ГРИФЫ И ПРЕДМЕТЫ ВПЕРЕМЕШКУ — ВЫБЕРИ, ЧТО ОСТАВЛЯЕМ", C(255, 240, 200), 1.7)
	plate(root, CX, CZ - PLATE_D / 2 + 18, 420, 16, "GYM  GEAR  LINEUP", C(30, 28, 38), C(255, 240, 200))
	tag(labels, V3(CX, TOP + 34, CZ + (ROW_FAR + ROW_MID) / 2), "ряд 1→2: 1-8 / 9-16", C(200, 200, 210), 0.6)
	tag(labels, V3(CX, TOP + 34, CZ + (ROW_MID + ROW_NEW) / 2), "ряд 2→3: 9-16 / 17-24", C(200, 200, 210), 0.6)

	local parts = {}
	local barN, itemN = 0, 0
	for i, v in ipairs(LINEUP) do
		table.insert(parts, v.key .. " " .. v.name .. (v.kind == "item" and " [предмет]" or " [гриф]") .. " " .. counts[i])
		if v.kind == "item" then
			itemN += 1
		else
			barN += 1
		end
	end
	return string.format(
		"GymStyles: %d деталей, всего %d (грифов %d, предметов %d), центр (%d, %d)\nпо порядку витрины: %s",
		count(root), #LINEUP, barN, itemN, CX, CZ, table.concat(parts, ", "))
end

function T.layout()
	return string.format(
		"вся площадка: (%d, 260, %d) → (%d, 14, %d)\n" ..
			"ряд 1 (1-8): (%d, 48, %d) → (%d, 16, %d)\n" ..
			"ряд 2 (9-16): (%d, 48, %d) → (%d, 16, %d)\n" ..
			"ряд 3 (17-24): (%d, 48, %d) → (%d, 16, %d)\n" ..
			"манекены (игровой размер): (%d, 22, %d) → (%d, 6, %d)",
		CX, CZ + 520, CX, CZ,
		CX, CZ + ROW_FAR + 130, CX, CZ + ROW_FAR,
		CX, CZ + ROW_MID + 130, CX, CZ + ROW_MID,
		CX, CZ + ROW_NEW + 130, CX, CZ + ROW_NEW,
		CX, CZ + DUMMY_Z + 70, CX, CZ + DUMMY_Z)
end

return T
