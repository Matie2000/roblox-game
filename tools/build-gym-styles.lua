--!nocheck
-- ПЛОЩАДКА ВЫБОРА СНАРЯДОВ — `workspace.GymStyles` (22–26 сентября 2026;
-- владелец по кадрам чужой игры: «каждый гриф должен быть прикольным,
-- ты с ним приседаешь и так качаешь себе скорость»).
--
-- ТРЕТЬЯ ЛИНЕЙКА (26 сентября 2026, вечер). Владелец по 24 предметам:
-- «оставить как есть» — Дерево, Бревно с грибами, Костяная дубина, Гроза;
-- «оставить, но НАМНОГО больше деталей» — Галактика, Посох Царя Обезьян,
-- Череп; «идея остаётся, переделать — выглядит ужасно» — Молот, Бочка,
-- Наковальня; остальные четырнадцать (сундук, арбуз, самурай, шестерня,
-- ледяной клык, якорь, конфета, валун с рунами, солнце, кибер, радуга,
-- шина, кристалл-колонна, дракон) СНЕСЕНЫ и заменены новыми идеями.
-- Двадцать четыре вперемешку: гриф, предмет, гриф, предмет…
--
--   1 ДЕРЕВО (гриф, как было)        13 ЖЕМЧУЖНИЦЫ (гриф, новое)
--   2 МОРКОВКА (Store)               14 НАКОВАЛЬНЯ (Store, переделано)
--   3 ЦВЕТОЧНЫЕ ГОРШКИ (гриф)        15 ЧЕРЕП (гриф, переделан)
--   4 ЗОЛОТАЯ ЛОПАТА                 16 ПИРАТСКАЯ ПУШКА (Store)
--   5 УЛЬИ (гриф)                    17 ГРОЗА (гриф, как было)
--   6 БРЕВНО С ГРИБАМИ (как было)    18 МОЛОТ (переделан)
--   7 ТЫКВЫ (гриф)                   19 ВУЛКАНЫ (гриф)
--   8 БОЧКА СИДРА (Store, переделано) 20 РАКЕТА (Store)
--   9 МЕШКИ СЕМЯН (гриф)             21 НЛО (гриф)
--  10 КОСТЯНАЯ ДУБИНА (как было)     22 КУБОК (Store)
--  11 КАКТУСЫ (гриф)                 23 ГАЛАКТИКА (гриф, переделана)
--  12 ТОТЕМ                          24 ПОСОХ ЦАРЯ ОБЕЗЬЯН (переделан)
--
-- СТОР-ОСНОВЫ лежат в САМОМ МЕСТЕ, в `workspace.GymStyles.StoreItems`
-- (T.build/T.clear их НЕ сносят; шаблоны приведены к игровому размеру,
-- ось предмета — мировая X, пивот в центре, скрипты/звуки вырезаны,
-- всё заякорено, CanCollide off), припаркованы под плитой на Y −60:
--   TPL_CARROT  — Creator Store 109971250266444 (мультяшная морковка)
--   TPL_ROCKET  — Creator Store 128902703150536 (ракета)
--   TPL_TROPHY  — Creator Store 15132019926   (кубок)
--   TPL_CANNON  — Creator Store 14510475290   (мультяшная пушка на лафете)
--   TPL_BARREL  — Creator Store 11646010485   (деревянная бочка)
--   TPL_ANVIL   — Creator Store 111454380542291 (наковальня)
-- Строитель клонирует шаблон, красит под палитру карты и достраивает
-- кодом детали (верёвки, эмблемы, фитиль, пламя, ленты…) и эффекты.
--
-- Гриф лежит НА ПЛЕЧАХ, кисти на ±2.2 от центра; предметы держатся тем
-- же хватом (центр предмета — «ручка»). На площадке всё ×SCALE; рядом
-- три манекена 5.5 в ИГРОВОМ размере: два с грифом на плечах, третий
-- держит предмет над головой.
--
-- Запуск: копия одним файлом в src/shared/GymStyleTool.luau (Rojo),
-- из песочницы MCP — загрузчик по Source: T.build() / T.clear() /
-- T.rebuild(key) / T.shots(key) / T.layout().

local V3 = Vector3.new
local C = Color3.fromRGB
local rad = math.rad
local PI = math.pi

local ROOT = "GymStyles"
local STORE_DIR = "StoreItems"
local CX, CZ = 1400, 290
local TOP = 1.0
local PLATE_W, PLATE_D = 940, 700
local ROW_FAR, ROW_MID, ROW_NEW = -190, -20, 150
local DUMMY_Z = 300
local SCALE = 2.4
local NEON = Enum.Material.Neon
local SMOOTH = Enum.Material.SmoothPlastic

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

local CONE_MESH = "rbxassetid://1778999" -- гладкий конус: родной габарит Ø1.34 × 1.68, вершина по +Y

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
	else
		p.Shape = Enum.PartType.Block
	end
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = mat or SMOOTH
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

-- правильный треугольник из двух клиньев: WedgePart — прямой угол
-- в (−Y, +Z), высокая грань на +Z (промерено лучами). M — вершина прямого
-- угла, M→A — один катет, M→B — второй. Точки мировые.
local function wedgeTri(m, name, A, M, B, thick, col, mat)
	local Y = A - M
	local h = Y.Magnitude
	local Zv = M - B
	local w = Zv.Magnitude
	if h < 1e-3 or w < 1e-3 then
		return nil
	end
	Y = Y / h
	Zv = Zv / w
	local X = Y:Cross(Zv)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = V3(thick, h, w)
	p.CFrame = CFrame.fromMatrix(M + Y * (h / 2) - Zv * (w / 2), X, Y, Zv)
	p.Color = col
	p.Material = mat or SMOOTH
	p.Parent = m
	return p
end

-- любой треугольник ABC плоской пластиной толщины thick (вершина A,
-- основание BC: высота из A делит его на два прямоугольных клина)
local function tri(m, name, A, B, Cc, thick, col, mat)
	local bc = Cc - B
	local t = (A - B):Dot(bc) / bc:Dot(bc)
	t = math.clamp(t, 0.02, 0.98)
	local M = B + bc * t
	wedgeTri(m, name, A, M, B, thick, col, mat)
	wedgeTri(m, name, A, M, Cc, thick, col, mat)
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
	if spec.shape then
		e.Shape = spec.shape
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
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

-- кольцо из ДВУХ дуг Безье (хорды дали бы панели): рама cf, радиус r;
-- кольцо лежит в плоскости локальных X и Z рамы (дуги выгибаются по X)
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

-- рама, у которой локальная +Y смотрит по up (для цветков, листьев, пятен)
local function frameY(pos, up)
	up = up.Unit
	local ref = math.abs(up.Z) < 0.9 and V3(0, 0, 1) or V3(1, 0, 0)
	local rx = ref:Cross(up).Unit
	return CFrame.fromMatrix(pos, rx, up)
end

-- луч только по одной детали/модели (MeshPart шаблонов стора: коллизия
-- Default повторяет меш — так кладутся верёвки и эмблемы ровно на кожу)
local function probe(target, from, to)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { target }
	local r = workspace:Raycast(from, to - from, rp)
	if r then
		return r.Position, r.Normal
	end
	return nil, nil
end

----------------------------------------------------------------
-- КИТ: всё в игровых единицах, умножение на масштаб внутри
----------------------------------------------------------------
local function kit(m, s)
	local K = { s = s, m = m }
	function K.v(x, y, z)
		return V3(x * s, y * s, z * s)
	end
	function K.at(x, y, z)
		return CFrame.new(x * s, y * s, z * s)
	end
	function K.p(cf, x, y, z)
		return (cf * CFrame.new(x * s, y * s, z * s)).Position
	end
	function K.box(name, sx, sy, sz, cf, col, mat)
		return mk(m, name, "block", V3(sx * s, sy * s, sz * s), cf, col, mat)
	end
	function K.ball(name, d, cf, col, mat)
		return mk(m, name, "ball", V3(d * s, d * s, d * s), cf, col, mat)
	end
	function K.egg(name, sx, sy, sz, cf, col, mat)
		return blob(m, name, V3(sx * s, sy * s, sz * s), cf, col, mat)
	end
	-- цилиндр вдоль локальной X рамы
	function K.cyl(name, len, d, cf, col, mat)
		return mk(m, name, "cyl", V3(len * s, d * s, d * s), cf, col, mat)
	end
	function K.cylY(name, len, d, cf, col, mat)
		return K.cyl(name, len, d, cf * CFrame.Angles(0, 0, rad(90)), col, mat)
	end
	function K.cylZ(name, len, d, cf, col, mat)
		return K.cyl(name, len, d, cf * CFrame.Angles(0, rad(90), 0), col, mat)
	end
	-- конус: вершина по локальной +Y рамы
	function K.cone(name, d, h, cf, col, mat)
		local p = mk(m, name, "block", V3(d * s, h * s, d * s), cf, col, mat)
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.FileMesh
		sm.MeshId = CONE_MESH
		sm.Scale = V3(d * s / 1.34, h * s / 1.68, d * s / 1.34)
		sm.Parent = p
		return p
	end
	-- конус от точки a (центр основания) к вершине b, точки мировые
	function K.coneAB(name, a, b, d, col, mat)
		local dir = b - a
		local h = dir.Magnitude
		local cf = frameY((a + b) / 2, dir)
		return K.cone(name, d, h / s, cf, col, mat)
	end
	-- цилиндр между двумя мировыми точками; ext — нахлёст на концах
	function K.seg(name, a, b, d, col, mat, ext)
		local dir = b - a
		local len = dir.Magnitude
		if len < 1e-4 then
			return nil
		end
		local u = dir / len
		if ext then
			a = a - u * ext
			b = b + u * ext
			len = len + ext * 2
		end
		local up = math.abs(u.Y) > 0.98 and V3(1, 0, 0) or V3(0, 1, 0)
		local cf = CFrame.lookAt((a + b) / 2, b, up) * CFrame.Angles(0, rad(90), 0)
		return mk(m, name, "cyl", V3(len, d * s, d * s), cf, col, mat)
	end
	-- брусок между двумя мировыми точками (длина по локальной Z)
	function K.rod(name, a, b, w, h, col, mat, roll)
		local dir = b - a
		local u = dir.Unit
		local up = math.abs(u.Y) > 0.98 and V3(1, 0, 0) or V3(0, 1, 0)
		local cf = CFrame.lookAt((a + b) / 2, b, up)
		if roll then
			cf = cf * CFrame.Angles(0, 0, roll)
		end
		return mk(m, name, "block", V3(w * s, h * s, dir.Magnitude), cf, col, mat)
	end
	-- гибкая трубка по мировым точкам: сужение d0→d1, шары в стыках
	function K.tube(name, pts, d0, d1, col, mat, joints)
		local n = #pts
		for i = 1, n - 1 do
			local t = (n > 2) and (i - 1) / (n - 2) or 0
			local d = d0 + (d1 - d0) * t
			K.seg(name, pts[i], pts[i + 1], d, col, mat)
			if joints ~= false and i > 1 then
				K.ball(name .. "J", d, CFrame.new(pts[i]), col, mat)
			end
		end
	end
	-- тор: кольцо вокруг ЛОКАЛЬНОЙ X рамы cf (в плоскости локальных YZ)
	function K.torus(name, cf, R, d, n, col, mat, a0, a1, col2)
		n = n or 16
		a0 = a0 or 0
		a1 = a1 or PI * 2
		local pts = {}
		for k = 0, n do
			local a = a0 + (a1 - a0) * k / n
			pts[#pts + 1] = (cf * CFrame.new(0, math.cos(a) * R * s, math.sin(a) * R * s)).Position
		end
		local chord = (pts[2] - pts[1]).Magnitude
		for k = 1, n do
			K.seg(name, pts[k], pts[k + 1], d, (col2 and k % 2 == 0) and col2 or col, mat, math.min(d * s * 0.16, chord * 0.2))
		end
		return pts
	end
	-- спираль вокруг оси X: от x0 до x1, радиус r, turns оборотов
	function K.helix(name, x0, x1, r, turns, d, col, mat, n, phase)
		n = n or math.max(8, math.floor(turns * 10))
		local pts = {}
		for k = 0, n do
			local t = k / n
			local a = (phase or 0) + t * turns * PI * 2
			pts[#pts + 1] = V3((x0 + (x1 - x0) * t) * s, math.cos(a) * r * s, math.sin(a) * r * s)
		end
		K.tube(name, pts, d, d, col, mat)
		return pts
	end
	-- четырёхлучевая звёздочка-блик (два тонких бруска крест-накрест)
	function K.sparkle(name, cf, len, w, col, mat)
		K.box(name, len, w, w * 0.6, cf, col, mat or NEON)
		K.box(name, w, len, w * 0.36, cf, col, mat or NEON)
	end
	-- лист: пластина-эллипсоид от основания по направлению dir (мировые)
	function K.leaf(name, base, dir, len, wid, col, ribCol, roll)
		local u = dir.Unit
		local tip = base + u * len * s
		local up = math.abs(u.Y) > 0.95 and V3(1, 0, 0) or V3(0, 1, 0)
		local cf = CFrame.lookAt((base + tip) / 2, tip, up) * CFrame.Angles(0, 0, roll or 0)
		local l = blob(m, name, V3(wid * s, math.max(0.08, wid * 0.14) * s, len * s), cf, col)
		if ribCol then
			local nrm = cf.UpVector
			K.seg(name .. "Rib", base + u * len * 0.08 * s + nrm * 0.03 * s, base + u * len * 0.82 * s + nrm * 0.03 * s,
				math.max(0.04, wid * 0.08), ribCol)
		end
		return l, cf
	end
	-- 5-лучевая звезда в плоскости XY рамы (нормаль — локальная +Z)
	function K.star5(name, cf, R, r, thick, col, mat, bossCol)
		local pts = {}
		for k = 0, 4 do
			local a = PI / 2 + k * PI * 2 / 5
			local a2 = a + PI / 5
			pts[#pts + 1] = {
				tip = K.p(cf, math.cos(a) * R, math.sin(a) * R, 0),
				inn = K.p(cf, math.cos(a2) * r, math.sin(a2) * r, 0),
			}
		end
		for k = 1, 5 do
			local prevInn = pts[(k + 3) % 5 + 1].inn
			tri(m, name, pts[k].tip, prevInn, pts[k].inn, thick * s, col, mat)
		end
		K.cylZ(name .. "Boss", thick * 1.6, r * 2.02, cf, bossCol or col, mat)
	end
	return K
end

-- невидимая опора эффектов у предметов из стора
local function anchorBar(m, s)
	local b = mk(m, "Bar", "block", V3(0.2 * s, 0.2 * s, 0.2 * s), CFrame.new(), C(0, 0, 0))
	b.Transparency = 1
	return b
end

-- клон шаблона из StoreItems в игровом размере × s; cf — куда встаёт пивот
local function fromStore(m, s, name, cf)
	local root = workspace:FindFirstChild(ROOT)
	local dir = root and root:FindFirstChild(STORE_DIR)
	-- площадка снесена (26 сентября 2026) — шаблоны лежат в ServerStorage
	dir = dir or game:GetService("ServerStorage"):FindFirstChild("LiftStoreTemplates")
	local tpl = dir and dir:FindFirstChild(name)
	if not tpl then
		warn("GymStyles: нет шаблона " .. name)
		return nil
	end
	local c = tpl:Clone()
	c.Parent = m
	c:ScaleTo(c:GetScale() * s)
	c:PivotTo(cf or CFrame.new())
	return c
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

----------------------------------------------------------------
-- АНАТОМИЯ ШТАНГИ: плечо → гильза-втулка с насечкой → бушинг →
-- фиксирующий хомут с болтами → блины. plates: 2 — два стальных
-- диска (как было), 1 — один тонкий фланец, 0 — без блинов (тема сама
-- и есть «блин»: горшок, тыква, улей…). Зовётся на КАЖДУЮ сторону.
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

local function harness(m, s, side, col, plates)
	plates = plates or 2
	cylX(m, "Shoulder", H.shoulderLen * s, H.shoulderD * s, CFrame.new(side * H.shoulderX * s, 0, 0), col.lock)
	cylX(m, "Sleeve", H.sleeveLen * s, H.sleeveD * s, CFrame.new(side * H.sleeveX * s, 0, 0), col.tube)
	cylX(m, "SleeveRing", H.ringLen * s, H.ringD * s, CFrame.new(side * H.sleeveX * s, 0, 0), col.ring)
	for k = -1, 1, 2 do
		cylX(m, "SleeveKnurl", H.ringLen * 0.55 * s, (H.sleeveD - 0.04) * s,
			CFrame.new(side * (H.sleeveX + k * 0.32) * s, 0, 0), col.ring)
	end
	cylX(m, "Bushing", H.bushLen * s, H.bushD * s, CFrame.new(side * H.bushX * s, 0, 0), col.bush)
	cylX(m, "BushCap", H.bushLen * 0.5 * s, (H.bushD + 0.1) * s, CFrame.new(side * (H.bushX - 0.31) * s, 0, 0), col.ring)
	cylX(m, "Lock", H.lockLen * s, H.lockD * s, CFrame.new(side * H.lockX * s, 0, 0), col.lock)
	for k = -1, 1, 2 do
		for j = -1, 1, 2 do
			blob(m, "LockBolt", V3(0.2 * s, 0.2 * s, 0.2 * s),
				CFrame.new(side * (H.lockX + j * 0.05) * s, k * H.lockD * 0.42 * s, j * H.lockD * 0.28 * s), col.ring)
		end
	end
	if plates >= 2 then
		disc(m, s, side * H.p1X, H.p1D, H.p1T, col.plateBig, col.plateBigRim)
		cylX(m, "PlateHub", H.p1T * 0.65 * s, H.p1D * 0.32 * s, CFrame.new(side * (H.p1X + 0.02) * s, 0, 0), col.ring)
		cylX(m, "Spacer", 0.16 * s, H.p2D * 1.02 * s, CFrame.new(side * (H.p1X + H.p2X) / 2 * s, 0, 0), col.plateSmallRim)
		disc(m, s, side * H.p2X, H.p2D, H.p2T, col.plateSmall, col.plateSmallRim)
		cylX(m, "PlateHub2", H.p2T * 0.65 * s, H.p2D * 0.3 * s, CFrame.new(side * (H.p2X + 0.02) * s, 0, 0), col.ring)
	elseif plates == 1 then
		disc(m, s, side * 5.3, col.flangeD or 2.6, 0.26, col.plateBig, col.plateBigRim)
		cylX(m, "PlateHub", 0.34 * s, 0.9 * s, CFrame.new(side * 5.3 * s, 0, 0), col.ring)
	end
end

----------------------------------------------------------------
-- ОСТАВЛЕНЫ КАК ЕСТЬ (слово владельца): Дерево, Гроза, Бревно, Дубина
----------------------------------------------------------------
local function buildTree(m, s)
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
end

local function buildStorm(m, s)
	-- ГРОЗА ЗАНОВО (26 сентября 2026; владелец: «больше деталей для гири
	-- с молниями — непонятно, что там по бокам сделано»). Каждый конец —
	-- ГРОЗОВАЯ ТУЧА блином поперёк грифа: тёмное брюхо, пухлые клубы по
	-- кругу в два тона и светлые макушки; на наружной грани — БОЛЬШАЯ
	-- МОЛНИЯ-ЭМБЛЕМА (жёлтая зигзаг-пластина в тёмной обводке, белая
	-- сердцевина), из брюха бьёт молния вниз с развилкой, льёт дождь,
	-- вокруг тучи бегут разряды. Гриф — стальной с жёлтыми насечками-зигзагами.
	local K = kit(m, s)
	local CLOUD, CLOUD_M, CLOUD_D = C(222, 230, 246), C(166, 180, 210), C(92, 104, 140)
	local BOLT, BOLT_W, INK = C(255, 214, 60), C(255, 250, 220), C(40, 44, 70)
	local RAIN = C(150, 206, 255)
	local bar = cylX(m, "Bar", 13.6 * s, 0.5 * s, CFrame.new(), C(86, 96, 126))
	pad(m, s, C(62, 70, 104), C(40, 44, 66))
	-- зигзаги на подушке: три светящиеся ломаные вокруг грифа
	for k = 0, 2 do
		local a = k * 2.1
		local pts = {}
		for q = 0, 4 do
			local x = -1.1 + q * 0.55
			local r = 0.45
			local aa = a + ((q % 2 == 0) and 0.18 or -0.18)
			table.insert(pts, K.v(x, math.cos(aa) * r, math.sin(aa) * r))
		end
		for q = 1, #pts - 1 do
			K.seg("PadBolt", pts[q], pts[q + 1], 0.07, BOLT, NEON)
		end
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(86, 96, 126), ring = C(64, 72, 98), bush = C(52, 58, 84), lock = C(64, 72, 98),
			plateBig = CLOUD_D, plateBigRim = INK, plateSmall = BOLT, plateSmallRim = INK })
		local cx = side * 6.6
		-- тёмное ядро тучи
		K.ball("CloudCore", 3.4, K.at(cx, 0, 0), CLOUD_D)
		-- кольцо клубов: снизу темнее, сверху светлее
		for k = 0, 9 do
			local a = k / 10 * PI * 2
			local y, z = math.cos(a) * 2.25, math.sin(a) * 2.25
			local col = (y < -0.6) and CLOUD_M or CLOUD
			local d = 1.8 + ((k % 3) * 0.3)
			K.ball("Puff", d, K.at(cx + side * 0.15, y, z), col)
		end
		-- второй слой снаружи: мелкие клубы и светлые макушки
		for k = 0, 5 do
			local a = PI * (0.15 + k * 0.14)
			K.ball("PuffTop", 1.5, K.at(cx - side * 0.2, math.sin(a) * 2.9, math.cos(a) * 2.9), C(242, 246, 255))
		end
		K.egg("Belly", 1.6, 1.1, 4.2, K.at(cx, -2.3, 0), CLOUD_D)
		-- МОЛНИЯ-ЭМБЛЕМА на наружной грани тучи: зигзаг из трёх треугольников
		-- (в плоскости YZ, нормаль наружу по X), под ней тёмная обводка
		local fx = cx + side * 1.75
		local function emblem(scale, dx, col, mat, thick)
			local function P(z, y) return K.v(fx + side * dx, y * scale, z * scale) end
			tri(m, "BoltEmblem", P(0.9, 2.0), P(-0.7, -0.1), P(0.3, -0.1), thick * s, col, mat)
			tri(m, "BoltEmblem", P(0.9, 2.0), P(0.3, -0.1), P(1.5, 2.0), thick * s, col, mat)
			tri(m, "BoltEmblem", P(-0.9, -2.2), P(-0.5, 0.4), P(0.9, 0.4), thick * s, col, mat)
		end
		emblem(1.12, 0, INK, nil, 0.22)
		emblem(1.0, 0.13, BOLT, NEON, 0.2)
		emblem(0.55, 0.26, BOLT_W, NEON, 0.12)
		-- МОЛНИИ ИЗ БРЮХА — классический мультяшный зигзаг ⚡ (27 сентября
		-- 2026; владелец: «молнии на грифе не смотрятся — сделай как
		-- настоящие»): плоская фигура из пяти треугольников, тёмная обводка
		-- позади, жёлтая заливка, светлый блик. Прежние цепочки цилиндров
		-- неоном читались палками. Две молнии на тучу, в плоскости XY —
		-- видно со спины игрока; вторая меньше и зеркальная.
		local function hangBolt(x0, zoff, sc, mirror)
			local mx = mirror and -1 or 1
			local function Q(px, py, dz) return K.v(cx + x0 + mx * px * sc, -2.4 + py * sc, zoff + (dz or 0)) end
			local poly = {
				{ { -0.2, 0 }, { 0.9, 0 }, { 0.35, -1.5 } },
				{ { -0.2, 0 }, { 0.35, -1.5 }, { -0.486, -1.5 } },
				{ { -0.486, -1.5 }, { 1.0, -1.5 }, { 0.616, -2.1 } },
				{ { -0.486, -1.5 }, { 0.616, -2.1 }, { -0.6, -2.1 } },
				{ { 0.0, -2.1 }, { 0.616, -2.1 }, { -0.6, -4.0 } },
			}
			local function layer(name, grow, dz, col, thick)
				for _, t in ipairs(poly) do
					local c = { 0.2, -1.8 }
					local function G(pt) return Q(c[1] + (pt[1] - c[1]) * grow, c[2] + (pt[2] - c[2]) * grow, dz) end
					tri(m, name, G(t[1]), G(t[2]), G(t[3]), thick * s, col)
				end
			end
			-- слои по центру: заливка толще обводки и видна с обеих сторон,
			-- блики — по обе стороны
			layer("BoltInk", 1.16, 0, INK, 0.2)
			layer("Bolt", 1.0, 0, BOLT, 0.3)
			layer("BoltLight", 0.5, 0.15, BOLT_W, 0.05)
			layer("BoltLight", 0.5, -0.15, BOLT_W, 0.05)
		end
		hangBolt(0.1, 0, 1.0, false)
		hangBolt(side * -1.4, 0.4, 0.65, true)
		-- дождь косыми струями из-под тучи
		for k = 0, 9 do
			local z = -1.8 + (k % 5) * 0.9
			local y = -2.9 - math.floor(k / 5) * 1.3
			local d = K.box("Rain", 0.09, 1.1, 0.09, K.at(cx + ((k % 2 == 0) and 0.5 or -0.5), y, z) * CFrame.Angles(rad(12), 0, 0), RAIN, NEON)
			d.Transparency = 0.3
		end
		-- (разряды-ленты по кругу и мигающие флипбук-молнии сняты: без
		-- свечения читались кашей рядом с настоящими молниями)
		emit(att(bar, CFrame.new(cx * s, -2.6 * s, 0)), { tex = TX.residue, color = seqC(RAIN), size = seqN(0.35 * s, 0.2 * s),
			rate = 30, speed = 8, life = 0.7, le = 0.6, accel = V3(0, -24, 0), spread = 18 })
	end
	emit(att(bar, CFrame.new()), { tex = TX.star4, color = seqC(C(255, 244, 170)), size = seqN(1.0 * s, 0),
		rate = 8, speed = 1.6, life = 0.9, le = 1, spread = 80 })
	lamp(bar, C(190, 220, 255), 18, 1.3)
end

local function buildLog(m, s)
	local BARK, BARK_D, MUSH_S, MUSH_CAP, MUSH_SPOT = C(120, 90, 60), C(80, 58, 38), C(240, 224, 200), C(216, 74, 74), C(255, 244, 224)
	cylX(m, "Bar", 12.5 * s, 1.1 * s, CFrame.new(), BARK)
	for k = -4, 4 do
		cylX(m, "Bark", 0.5 * s, 1.16 * s, CFrame.new(k * 1.3 * s, 0, 0), (k % 2 == 0) and BARK or BARK_D)
	end
	for side = -1, 1, 2 do
		cylX(m, "Cut", 0.2 * s, 1.15 * s, CFrame.new(side * 6.25 * s, 0, 0), C(214, 186, 140))
		for r = 1, 3 do
			cylX(m, "Ring2", 0.22 * s, (1.15 - r * 0.28) * s, CFrame.new(side * (6.3 + r * 0.04) * s, 0, 0), (r % 2 == 0) and C(190, 158, 110) or C(214, 186, 140))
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

----------------------------------------------------------------
-- МЕЛОЧИ, ОБЩИЕ ДЛЯ НЕСКОЛЬКИХ ВЕЩЕЙ
----------------------------------------------------------------

-- головка цветка: рама с нормалью n (локальная +Y), лепестки в плоскости XZ
local function flowerHead(K, pos, n, kind, colA, colB, size)
	local s = K.s
	local F = frameY(pos, n)
	local function at(x, y, z)
		return F * CFrame.new(x * size * s, y * size * s, z * size * s)
	end
	if kind == "daisy" or kind == "sun" then
		local P = (kind == "sun") and 14 or 11
		local len = (kind == "sun") and 1.0 or 0.82
		local wid = (kind == "sun") and 0.4 or 0.32
		local cd = (kind == "sun") and 1.0 or 0.62
		for k = 0, P - 1 do
			local a = k / P * PI * 2
			K.egg("Petal", wid * size, 0.09 * size, len * size,
				F * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -(cd * 0.42 + len * 0.42) * size * s) * CFrame.Angles(rad(12), 0, 0), colA)
		end
		if kind == "sun" then
			for k = 0, P - 1 do
				local a = (k + 0.5) / P * PI * 2
				K.egg("Petal2", wid * 0.9 * size, 0.08 * size, len * 0.9 * size,
					F * CFrame.Angles(0, a, 0) * CFrame.new(0, -0.07 * size * s, -(cd * 0.42 + len * 0.38) * size * s) * CFrame.Angles(rad(6), 0, 0),
					colA:Lerp(C(230, 130, 20), 0.35))
			end
		end
		K.egg("Center", cd * size, 0.36 * size, cd * size, at(0, 0.09, 0), colB)
		if kind == "sun" then
			for k = 0, 6 do
				local a = k / 7 * PI * 2
				K.egg("Seed", 0.14 * size, 0.08 * size, 0.14 * size, at(math.cos(a) * 0.26, 0.26, math.sin(a) * 0.26), colB:Lerp(C(0, 0, 0), 0.35))
			end
		else
			K.egg("CenterHi", cd * 0.45 * size, 0.1 * size, cd * 0.45 * size, at(-0.08, 0.25, -0.08), colB:Lerp(C(255, 255, 255), 0.45))
		end
		for k = 0, 3 do
			local a = (k + 0.5) / 4 * PI * 2
			K.egg("Sepal", 0.26 * size, 0.1 * size, 0.5 * size,
				F * CFrame.Angles(0, a, 0) * CFrame.new(0, -0.12 * size * s, -0.26 * size * s) * CFrame.Angles(rad(-25), 0, 0), C(70, 150, 62))
		end
	elseif kind == "tulip" then
		for k = 0, 4 do
			local a = k / 5 * PI * 2
			K.egg("Petal", 0.62 * size, 1.15 * size, 0.34 * size,
				F * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.42 * size * s, -0.26 * size * s) * CFrame.Angles(rad(9), 0, 0),
				(k % 2 == 0) and colA or colB)
		end
		K.egg("Heart", 0.5 * size, 0.5 * size, 0.5 * size, at(0, 0.3, 0), C(255, 214, 90))
	elseif kind == "rose" then
		K.egg("RoseCore", 0.62 * size, 0.62 * size, 0.62 * size, at(0, 0.28, 0), colB)
		for k = 0, 5 do
			local a = k / 6 * PI * 2
			K.egg("Petal", 0.62 * size, 0.62 * size, 0.28 * size,
				F * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.2 * size * s, -0.36 * size * s) * CFrame.Angles(rad(-18), 0, 0), colA)
		end
		K.egg("RoseSwirl", 0.3 * size, 0.2 * size, 0.42 * size, at(0.05, 0.56, 0), colB:Lerp(C(0, 0, 0), 0.2))
	elseif kind == "bell" then
		K.egg("Bell", 0.85 * size, 0.95 * size, 0.85 * size, at(0, 0.35, 0), colA)
		for k = 0, 5 do
			local a = k / 6 * PI * 2
			K.egg("Frill", 0.3 * size, 0.18 * size, 0.3 * size, at(math.cos(a) * 0.4, -0.05, math.sin(a) * 0.4), colA:Lerp(C(255, 255, 255), 0.25))
		end
		K.egg("Stamen", 0.2 * size, 0.3 * size, 0.2 * size, at(0, -0.15, 0), colB)
	else -- violet
		for k = 0, 4 do
			local a = k / 5 * PI * 2
			K.egg("Petal", 0.58 * size, 0.1 * size, 0.62 * size,
				F * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.38 * size * s) * CFrame.Angles(rad(8), 0, 0), colA)
			K.egg("PetalVein", 0.14 * size, 0.1 * size, 0.34 * size,
				F * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.03 * size * s, -0.3 * size * s) * CFrame.Angles(rad(8), 0, 0), colA:Lerp(C(40, 20, 80), 0.4))
		end
		K.egg("Center", 0.34 * size, 0.24 * size, 0.34 * size, at(0, 0.08, 0), colB)
	end
	return F
end

-- пчела: heading — куда летит (−Z рамы — вперёд)
local function beeAt(K, pos, heading, sz)
	local s = K.s
	local F = CFrame.lookAt(pos, pos + heading)
	local function at(x, y, z)
		return F * CFrame.new(x * sz * s, y * sz * s, z * sz * s)
	end
	local BLK = C(40, 34, 30)
	K.egg("BeeBody", 0.64 * sz, 0.6 * sz, 0.98 * sz, at(0, 0, 0.12), C(255, 206, 40))
	K.egg("BeeStripe", 0.68 * sz, 0.64 * sz, 0.15 * sz, at(0, 0, 0.12), BLK)
	K.egg("BeeStripe", 0.56 * sz, 0.53 * sz, 0.13 * sz, at(0, 0, 0.38), BLK)
	K.egg("BeeHead", 0.5 * sz, 0.48 * sz, 0.46 * sz, at(0, 0.05, -0.46), BLK)
	for e = -1, 1, 2 do
		K.ball("BeeEye", 0.19 * sz, at(e * 0.13, 0.12, -0.64), C(255, 255, 255))
		K.ball("BeePupil", 0.1 * sz, at(e * 0.13, 0.13, -0.72), BLK)
		local a0 = K.p(F, e * 0.1 * sz, 0.24 * sz, -0.6 * sz)
		local a1 = K.p(F, e * 0.24 * sz, 0.6 * sz, -0.82 * sz)
		K.seg("BeeAnt", a0, a1, 0.05 * sz, BLK)
		K.ball("BeeAntTip", 0.11 * sz, CFrame.new(a1), BLK)
		local w = K.egg("BeeWing", 0.78 * sz, 0.05 * sz, 0.46 * sz,
			at(e * 0.42, 0.36, 0.02) * CFrame.Angles(0, rad(e * -12), rad(e * -26)), C(236, 248, 255))
		w.Transparency = 0.3
		local w2 = K.egg("BeeWing", 0.5 * sz, 0.04 * sz, 0.32 * sz,
			at(e * 0.34, 0.3, 0.3) * CFrame.Angles(0, rad(e * 22), rad(e * -20)), C(236, 248, 255))
		w2.Transparency = 0.35
	end
	K.cone("BeeSting", 0.13 * sz, 0.28 * sz, at(0, -0.02, 0.66) * CFrame.Angles(rad(90), 0, 0), BLK)
	return F
end

----------------------------------------------------------------
-- 3 · ЦВЕТОЧНЫЕ ГОРШКИ — терракотовый горшок лёжа, горлом наружу,
-- из него букет: ромашки, тюльпан, подсолнух, фиалка, роза, колокольчик
----------------------------------------------------------------
local function buildPots(m, s)
	local K = kit(m, s)
	local TERRA, TERRA_D, TERRA_L = C(226, 116, 70), C(172, 80, 50), C(246, 156, 110)
	local CREAM = C(255, 242, 222)
	local SOIL, SOIL_D, SOIL_L = C(108, 72, 48), C(76, 50, 32), C(146, 104, 70)
	local STEM = C(74, 164, 68)
	local LEAF, LEAF_D, LEAF_L = C(100, 200, 80), C(64, 150, 58), C(170, 236, 130)
	local bar = cylX(m, "Bar", 13.6 * s, 0.42 * s, CFrame.new(), C(84, 160, 90))
	pad(m, s, CREAM, C(52, 112, 60))
	-- лоза с листиками вьётся по подушке
	for side = -1, 1, 2 do
		local pts = {}
		for k = 0, 12 do
			local t = k / 12
			local a = t * PI * 3.2 + (side > 0 and 0 or PI)
			pts[#pts + 1] = K.v(side * (0.15 + t * 1.25), math.cos(a) * 0.5, math.sin(a) * 0.5)
		end
		K.tube("Vine", pts, 0.11, 0.08, STEM)
		for k = 3, 12, 3 do
			local p = pts[k]
			local out = V3(0, p.Y, p.Z).Unit
			K.leaf("VineLeaf", p, (out + V3(side * 0.5, 0.2, 0)).Unit, 0.62, 0.36, LEAF, LEAF_L)
		end
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(84, 160, 90), ring = TERRA_D, bush = C(64, 132, 74), lock = TERRA_D,
			plateBig = TERRA, plateBigRim = TERRA_D, plateSmall = CREAM, plateSmallRim = TERRA_D }, 0)
		-- горшок: конус из восьми колец (гончарные поясочки), ножка, пояс с горошком
		-- четыре пояса горшка — расписные полосы, ступенька между ними
		-- подчёркнута тонким тёмным ободком (читается росписью, не «стопкой»)
		local x0, x1 = 5.3, 7.7
		local N = 4
		local PD = { 2.6, 2.8, 3.0, 3.2 }
		for k = 0, N - 1 do
			local xm = x0 + (x1 - x0) * (k + 0.5) / N
			K.cyl("Pot", (x1 - x0) / N + 0.03, PD[k + 1], K.at(side * xm, 0, 0), (k % 2 == 0) and TERRA or C(238, 134, 88))
			if k > 0 then
				K.cyl("PotGroove", 0.08, PD[k] + 0.06, K.at(side * (x0 + (x1 - x0) * k / N - 0.12), 0, 0), TERRA_D)
			end
		end
		K.cyl("PotFoot", 0.3, 2.44, K.at(side * 5.22, 0, 0), TERRA_D)
		K.cyl("PotFootRing", 0.1, 2.7, K.at(side * 5.42, 0, 0), TERRA_D)
		local bx = 6.2
		local bd = 2.9
		K.cyl("Band", 0.5, bd, K.at(side * bx, 0, 0), CREAM)
		K.cyl("BandEdge", 0.08, bd + 0.06, K.at(side * (bx - 0.27), 0, 0), TERRA_D)
		K.cyl("BandEdge", 0.08, bd + 0.06, K.at(side * (bx + 0.27), 0, 0), TERRA_D)
		for k = 0, 11 do
			local a = (k + 0.5) / 12 * PI * 2
			local r = bd / 2
			K.egg("Dot", 0.24, 0.1, 0.24, CFrame.new(K.v(side * bx, math.cos(a) * r, math.sin(a) * r)) * CFrame.Angles(a, 0, 0),
				(k % 2 == 0) and C(236, 88, 72) or C(92, 176, 230))
		end
		-- губа горшка и земля горкой
		K.cyl("Rim", 0.56, 3.82, K.at(side * 7.9, 0, 0), TERRA_L)
		K.cyl("RimLip", 0.14, 3.98, K.at(side * 7.66, 0, 0), TERRA)
		K.cyl("RimLip", 0.1, 3.96, K.at(side * 8.16, 0, 0), TERRA_D)
		local mx = 8.18
		K.egg("Soil", 1.0, 3.3, 3.3, K.at(side * mx, 0, 0), SOIL)
		local function moundPt(th, ph, lift)
			local r = 1.65 * math.sin(th)
			return K.v(side * (mx + 0.5 * math.cos(th) + (lift or 0)), r * math.cos(ph), r * math.sin(ph))
		end
		for k = 0, 8 do
			local th = 0.5 + (k % 3) * 0.25
			local ph = k * 0.72 + 0.3
			K.egg("Clod", 0.36, 0.3, 0.36, CFrame.new(moundPt(th, ph)), (k % 2 == 0) and SOIL_D or SOIL_L)
		end
		-- листья по кромке земли
		for k = 0, 6 do
			local ph = k / 7 * PI * 2 + 0.2
			local base = moundPt(1.05, ph)
			local dir = V3(side * 0.55, math.cos(ph) * 0.95, math.sin(ph) * 0.95).Unit
			K.leaf("PotLeaf", base, dir, 1.85, 0.8, (k % 2 == 0) and LEAF or LEAF_D, LEAF_L, rad(20 + k * 7))
		end
		-- букет
		local FL = {
			{ th = 0.2, ph = 1.3, tip = V3(2.2, 1.6, 0.9), kind = "daisy", a = C(255, 255, 255), b = C(255, 204, 56), sz = 1.05 },
			{ th = 0.55, ph = 0.5, tip = V3(2.75, 0.45, 1.85), kind = "tulip", a = C(244, 60, 72), b = C(255, 118, 128), sz = 1.05 },
			{ th = 0.7, ph = 2.5, tip = V3(1.9, -1.55, 1.25), kind = "sun", a = C(255, 204, 40), b = C(124, 72, 30), sz = 1.05 },
			{ th = 0.6, ph = -1.2, tip = V3(1.7, 1.75, -1.2), kind = "violet", a = C(166, 104, 244), b = C(255, 236, 120), sz = 0.95 },
			{ th = 0.45, ph = -0.3, tip = V3(2.75, 0.2, -0.9), kind = "rose", a = C(255, 112, 172), b = C(226, 62, 122), sz = 1.0 },
			{ th = 0.7, ph = -2.3, tip = V3(1.6, -1.7, -0.9), kind = "bell", a = C(112, 172, 255), b = C(255, 244, 200), sz = 0.95 },
			{ th = 0.4, ph = 2.0, tip = V3(1.25, 2.35, 0.3), kind = "daisy", a = C(255, 232, 92), b = C(255, 150, 40), sz = 0.8 },
			{ th = 0.8, ph = 3.4, tip = V3(1.3, -0.4, 2.1), kind = "violet", a = C(255, 150, 200), b = C(255, 255, 255), sz = 0.75 },
		}
		local moundC = K.v(side * mx, 0, 0)
		for _, f in ipairs(FL) do
			local root = moundPt(f.th, f.ph, -0.1)
			local tip = moundC + K.v(side * f.tip.X, f.tip.Y, f.tip.Z)
			local mid = (root + tip) / 2 + K.v(0, 0.25, 0)
			K.tube("Stem", { root, mid, tip }, 0.17, 0.14, STEM)
			local dir = (tip - mid).Unit
			local n = (dir + V3(side * 0.15, 0.35, 0.95)).Unit
			if f.kind == "bell" then
				n = (V3(side * 0.4, -1, 0.4)).Unit
			elseif f.kind == "tulip" then
				n = (V3(side * 0.3, 1, 0.25)).Unit
			end
			flowerHead(K, tip + n * 0.12 * s, n, f.kind, f.a, f.b, f.sz)
		end
		-- бабочка у цветов: верхние крылья-капли с каймой и глазками, нижние
		local bp = moundC + K.v(side * 2.6, 3.0, -0.7)
		local BF = CFrame.lookAt(bp, bp + V3(side * 0.7, 0.35, 1)) * CFrame.Angles(rad(-25), 0, 0)
		local wingCol = (side > 0) and C(90, 170, 255) or C(255, 150, 60)
		local rimCol = (side > 0) and C(30, 60, 140) or C(150, 60, 20)
		K.seg("FlyBody", K.p(BF, 0, 0, -0.45), K.p(BF, 0, 0, 0.5), 0.16, C(50, 40, 50))
		K.ball("FlyHead", 0.24, BF * CFrame.new(0, 0, -0.52 * s), C(50, 40, 50))
		for e = -1, 1, 2 do
			local up = BF * CFrame.new(e * 0.12 * s, 0.05 * s, -0.1 * s) * CFrame.Angles(0, 0, rad(e * -38)) * CFrame.new(e * 0.55 * s, 0, 0) * CFrame.Angles(0, rad(e * 22), 0)
			K.egg("WingRim", 1.25, 0.05, 0.95, up * CFrame.new(0, -0.02 * s, 0), rimCol)
			K.egg("Wing", 1.1, 0.07, 0.82, up, wingCol)
			K.egg("WingEye", 0.3, 0.09, 0.3, up * CFrame.new(e * 0.18 * s, 0.01 * s, -0.08 * s), C(255, 255, 255))
			K.egg("WingEyeIn", 0.14, 0.1, 0.14, up * CFrame.new(e * 0.18 * s, 0.02 * s, -0.08 * s), rimCol)
			local low = BF * CFrame.new(e * 0.1 * s, 0.02 * s, 0.25 * s) * CFrame.Angles(0, 0, rad(e * -30)) * CFrame.new(e * 0.38 * s, 0, 0) * CFrame.Angles(0, rad(e * -30), 0)
			K.egg("WingLowRim", 0.8, 0.05, 0.62, low * CFrame.new(0, -0.02 * s, 0), rimCol)
			K.egg("WingLow", 0.68, 0.07, 0.52, low, wingCol:Lerp(C(255, 255, 255), 0.25))
			K.seg("FlyAnt", K.p(BF, e * 0.05, 0.06, -0.58), K.p(BF, e * 0.26, 0.36, -0.95), 0.04, C(50, 40, 50))
			K.ball("FlyAntTip", 0.09, CFrame.new(K.p(BF, e * 0.26, 0.36, -0.95)), C(50, 40, 50))
		end
		-- божья коровка на листе
		local lb = moundPt(1.1, 0.9, 0.35)
		local LBF = frameY(lb, V3(side * 0.3, 0.8, 0.6))
		K.egg("Ladybug", 0.5, 0.3, 0.42, LBF, C(232, 44, 44))
		K.egg("LadyHead", 0.24, 0.2, 0.2, LBF * CFrame.new(0, 0, -0.25 * s), C(30, 26, 30))
		for k = 0, 2 do
			K.egg("LadyDot", 0.1, 0.06, 0.1, LBF * CFrame.new((k - 1) * 0.13 * s, 0.14 * s, (k % 2) * 0.08 * s), C(30, 26, 30))
		end
	end
	emit(att(bar, CFrame.new(0, 1.2 * s, 0)), { tex = TX.star, color = seqC(C(255, 236, 140)), size = seqN(0.4 * s, 0),
		rate = 14, speed = 1.2, life = 1.4, le = 0.9, accel = V3(0, 1, 0), spread = 90 })
	for side = -1, 1, 2 do
		emit(att(bar, CFrame.new(side * 9.2 * s, 1.5 * s, 0)), { tex = TX.leaf, color = seqC(C(255, 170, 210), C(255, 240, 250)),
			size = seqN(0.7 * s, 0.4 * s), alpha = seqN(0.05, 1), rate = 5, speed = 1.2, life = 2, le = 0.2,
			accel = V3(side * 0.6, -1.4, 0), spread = 70 })
		emit(att(bar, CFrame.new(side * 9.4 * s, 0.5 * s, 1.2 * s)), { tex = TX.twinkle, color = seqC(C(255, 255, 220)),
			size = seqN(0.9 * s, 0), rate = 5, speed = 0.4, life = 1, le = 1, squash = seqN(-0.5, 0.5) })
	end
end

----------------------------------------------------------------
-- 5 · УЛЬИ — соломенные колоды-купола, мёд капает, пчёлы кружат,
-- в макушке — ложка для мёда, блины в сотах
----------------------------------------------------------------
local function buildHive(m, s)
	local K = kit(m, s)
	local STRAW, STRAW_D, STRAW_L = C(242, 186, 74), C(206, 142, 48), C(255, 214, 124)
	local HONEY, HONEY_D, HONEY_L = C(255, 172, 26), C(224, 124, 14), C(255, 214, 110)
	local BLK = C(42, 36, 32)
	local WOODH = C(176, 122, 70)
	local bar = cylX(m, "Bar", 13.6 * s, 0.42 * s, CFrame.new(), WOODH)
	-- подушка в пчелиную полоску: жёлтые пояса выпуклые, чёрные — канавки
	K.cyl("PadCore", 2.9, 0.78, CFrame.new(), BLK)
	for k = -3, 3 do
		K.cyl("PadBand", 0.3, 0.9, K.at(k * 0.41, 0, 0), C(255, 204, 44))
	end
	for side = -1, 1, 2 do
		K.cyl("Knurl", 1.5, 0.62, K.at(side * 2.2, 0, 0), BLK)
		for k = -2, 2 do
			K.cyl("KnurlRing", 0.12, 0.68, K.at(side * 2.2 + k * 0.3, 0, 0), C(255, 204, 44))
		end
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = WOODH, ring = BLK, bush = C(140, 96, 56), lock = BLK,
			plateBig = HONEY_D, plateBigRim = HONEY, flangeD = 3.0 }, 1)
		-- соты на фланце: шестигранные ячейки (видны с изнанки, со стороны хвата)
		for k = 0, 5 do
			local a = k / 6 * PI * 2
			for j = 0, 2 do
				mk(m, "Cell", "block", V3(0.12 * s, 0.5 * s, 0.29 * s),
					CFrame.new(side * (5.3 - 0.13) * s, math.cos(a) * 0.95 * s, math.sin(a) * 0.95 * s) * CFrame.Angles(j * PI / 3, 0, 0), HONEY_L)
			end
		end
		local cx = side * 7.55
		local rings = {
			{ w = 3.7, y = -1.55, h = 1.0 }, { w = 3.9, y = -0.78, h = 1.0 }, { w = 3.7, y = 0.0, h = 1.0 },
			{ w = 3.25, y = 0.74, h = 0.95 }, { w = 2.5, y = 1.38, h = 0.9 }, { w = 1.5, y = 1.88, h = 0.75 },
		}
		local function skepR(y)
			local best = 0
			for _, r in ipairs(rings) do
				local q = (y - r.y) / (r.h / 2)
				if math.abs(q) < 1 then
					best = math.max(best, r.w / 2 * math.sqrt(1 - q * q))
				end
			end
			return best
		end
		for i, r in ipairs(rings) do
			K.egg("Skep", r.w, r.h, r.w, K.at(cx, r.y, 0), (i % 2 == 0) and STRAW or STRAW_L)
			if i <= 5 then
				-- вязка соломы: тонкие вертикальные прошивы, в шахматку по кольцам
				for k = 0, 9 do
					local a = (k + (i % 2) * 0.5) / 10 * PI * 2
					local rr = r.w / 2 - 0.01
					K.egg("Stitch", 0.07, r.h * 0.78, 0.13, K.at(cx + math.cos(a) * rr, r.y, math.sin(a) * rr) * CFrame.Angles(0, -a, 0), C(186, 116, 36))
				end
			end
		end
		K.egg("SkepTop", 0.7, 0.4, 0.7, K.at(cx, 2.22, 0), STRAW_D)
		-- леток спереди: тёмная дыра, козырёк и прилётная доска
		K.egg("Entrance", 1.15, 0.72, 0.4, K.at(cx, -0.95, 1.72), C(54, 34, 22))
		K.egg("EntranceLip", 1.4, 0.28, 0.36, K.at(cx, -0.54, 1.78), STRAW_D)
		K.box("Landing", 1.5, 0.14, 0.7, K.at(cx, -1.36, 2.0), C(186, 128, 70))
		K.box("LandingEdge", 1.54, 0.08, 0.12, K.at(cx, -1.29, 2.33), C(140, 94, 52))
		-- мёд: шапка на макушке и потёки по бокам, капли снизу
		K.egg("HoneyCap", 1.7, 0.5, 1.7, K.at(cx, 2.1, 0), HONEY)
		for k = 0, 4 do
			local a = k / 5 * PI * 2 + 0.6
			local y0 = 2.0
			local len = 0.55 + (k % 3) * 0.3
			local pts = {}
			for j = 0, 3 do
				local y = y0 - len * j / 3
				local r = math.max(skepR(y), 0.7) + 0.02
				pts[#pts + 1] = K.v(cx + math.cos(a) * r, y, math.sin(a) * r)
			end
			K.tube("HoneyRun", pts, 0.32, 0.28, HONEY)
			K.ball("HoneyBead", 0.4, CFrame.new(pts[#pts]), HONEY_D)
		end
		-- медовый поясок по низу и неровные потёки из него (длинные спереди)
		local beltY = -1.72
		local br = skepR(beltY)
		local belt = K.egg("HoneyBelt", br * 2 + 0.16, 0.36, br * 2 + 0.16, K.at(cx, beltY, 0), HONEY)
		belt.Transparency = 0.05
		local drips = { { 1.45, 1.15 }, { 1.95, 0.55 }, { 1.1, 0.75 }, { 2.4, 0.4 }, { 0.6, 0.45 }, { 3.9, 0.5 } }
		for _, dd in ipairs(drips) do
			local a = dd[1]
			local rr = br + 0.02
			local top = K.v(cx + math.cos(a) * rr, beltY - 0.05, math.sin(a) * rr)
			local mid = top + K.v(0, -dd[2] * 0.6, 0)
			local bot = top + K.v(0, -dd[2], 0)
			K.tube("Drip", { top, mid, bot }, 0.34, 0.2, HONEY)
			K.egg("DripDrop", 0.4, 0.5, 0.4, CFrame.new(bot + K.v(0, -0.14, 0)), HONEY_L)
		end
		-- ложка для мёда в макушке
		local dh = K.v(cx - side * 0.1, 2.35, 0.25)
		local dt = dh + K.v(side * 1.5, 2.2, -0.2)
		K.seg("DipperStick", dh, dt, 0.2, C(196, 142, 84))
		K.ball("DipperEnd", 0.32, CFrame.new(dt), C(160, 108, 60))
		local du = (dt - dh).Unit
		for k = 0, 3 do
			local p = dh + du * (0.12 + k * 0.2) * s
			local g = K.seg("DipperGroove", p - du * 0.06 * s, p + du * 0.06 * s, (k % 2 == 0) and 0.62 or 0.46, (k % 2 == 0) and C(214, 160, 96) or C(170, 114, 64))
		end
		-- пчёлы вокруг
		local bees = {
			{ V3(side * 2.3, 1.6, 2.2), V3(side * -1, 0.2, 0.6) },
			{ V3(side * 3.0, -0.3, -1.1), V3(0.2, 0.4, 1) },
			{ V3(side * -0.2, 3.3, -1.6), V3(side * 1, -0.2, 0.3) },
			{ V3(side * 2.2, -2.2, 1.9), V3(side * -0.6, 0.5, -0.8) },
		}
		for i, bspec in ipairs(bees) do
			beeAt(K, K.v(cx, 0, 0) + K.v(bspec[1].X, bspec[1].Y, bspec[1].Z), bspec[2], (i == 1) and 1.25 or 1.0)
		end
	end
	emit(att(bar, CFrame.new(0, -1.0 * s, 0)), { tex = TX.residue, color = seqC(C(255, 190, 60)), size = seqN(0.45 * s, 0.25 * s),
		rate = 12, speed = 0.6, life = 1.2, le = 0.4, accel = V3(0, -5, 0), spread = 90 })
	for side = -1, 1, 2 do
		emit(att(bar, CFrame.new(side * 7.55 * s, 0.4 * s, 0)), { tex = TX.star, color = seqC(C(255, 226, 120)),
			size = seqN(0.6 * s, 0), rate = 9, speed = 2, life = 1.2, le = 0.9, spread = 180, accel = V3(0, 0.6, 0) })
		ring(bar, CFrame.new(side * 7.55 * s, 0.6 * s, 0) * CFrame.Angles(0, 0, rad(90)) * CFrame.Angles(rad(12), 0, 0), 3.1 * s,
			{ tex = TX.star4, color = seqC(C(255, 220, 120)), w = 0.5 * s, tspeed = 1.4, alpha = seqN(0.45) })
	end
	lamp(bar, C(255, 196, 90), 22, 0.9)
end

----------------------------------------------------------------
-- 7 · ТЫКВЫ — десять долек, резная рожица светится изнутри, хвостик,
-- усик-пружинка, листья, тыковка-малышка
----------------------------------------------------------------
local function buildPumpkin(m, s)
	local K = kit(m, s)
	local P, P2, P_D, P_L = C(255, 140, 36), C(248, 124, 28), C(214, 90, 18), C(255, 180, 80)
	local STEMC, STEM_D = C(122, 150, 62), C(88, 108, 44)
	local VINE, LEAF, LEAF_D, LEAF_L = C(76, 150, 62), C(100, 186, 76), C(66, 136, 54), C(160, 222, 120)
	local GLOW, CUT = C(255, 228, 110), C(150, 58, 12)
	local bar = cylX(m, "Bar", 13.6 * s, 0.42 * s, CFrame.new(), C(64, 118, 58))
	K.cyl("Pad", 2.7, 0.86, CFrame.new(), P)
	for k = -2, 2 do
		K.cyl("PadGroove", 0.1, 0.9, K.at(k * 0.55, 0, 0), P_D)
	end
	for side = -1, 1, 2 do
		K.cyl("Knurl", 1.5, 0.62, K.at(side * 2.2, 0, 0), C(46, 70, 42))
		-- лоза вьётся по гильзе к тыкве
		local pts = K.helix("Vine", side * 1.45, side * 4.7, 0.46, 2.2, 0.12, VINE, nil, 22, side > 0 and 0 or PI)
		for k = 4, 20, 5 do
			local p = pts[k]
			local out = V3(0, p.Y, p.Z).Unit
			K.leaf("VineLeaf", p, (out + V3(side * 0.4, 0.3, 0)).Unit, 0.7, 0.42, LEAF, LEAF_L)
		end
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(64, 118, 58), ring = P_D, bush = C(52, 96, 48), lock = P_D,
			plateBig = P, plateBigRim = P_D }, 0)
		local cx, cy = side * 7.45, 0.1
		K.egg("Core", 3.5, 3.1, 3.5, K.at(cx, cy, 0), P_D)
		-- дольки: передняя (90°) шире — на ней вырезана рожица
		for k = 0, 9 do
			local a = rad(18 + k * 36)
			local front = (k == 2)
			local tang = front and 2.6 or 1.56
			K.egg("Lobe", 1.9, 3.3, tang, K.at(cx + math.cos(a) * 1.25, cy, math.sin(a) * 1.25) * CFrame.Angles(0, -a, 0),
				front and P or ((k % 2 == 0) and P or P2))
			if not front then
				-- глянцевый блик по гребню дольки
				K.egg("LobeShine", 0.2, 1.9, 0.34, K.at(cx + math.cos(a) * 2.13, cy + 0.35, math.sin(a) * 2.13) * CFrame.Angles(0, -a, 0), P_L)
			end
		end
		K.egg("TopDimple", 1.3, 0.3, 1.3, K.at(cx, cy + 1.6, 0), P_D)
		K.egg("BotDimple", 1.1, 0.3, 1.1, K.at(cx, cy - 1.55, 0), P_D)
		-- хвостик с рёбрышками, воротник
		K.egg("StemCollar", 1.0, 0.36, 1.0, K.at(cx, cy + 1.66, 0), STEMC)
		local sp = { K.v(cx, cy + 1.6, 0), K.v(cx + side * 0.08, cy + 2.35, 0.05), K.v(cx + side * 0.42, cy + 2.9, 0.1), K.v(cx + side * 0.95, cy + 3.05, 0.12) }
		K.tube("Stem", sp, 0.62, 0.4, STEMC)
		for k = 0, 3 do
			local a = k / 4 * PI * 2
			K.seg("StemRib", sp[1] + K.v(math.cos(a) * 0.27, 0.05, math.sin(a) * 0.27), sp[2] + K.v(math.cos(a) * 0.24, 0, math.sin(a) * 0.24), 0.12, STEM_D)
		end
		K.egg("StemCut", 0.44, 0.44, 0.44, CFrame.new(sp[4]), C(206, 196, 140))
		-- усик-пружинка
		local cpts = {}
		for k = 0, 18 do
			local t = k / 18
			local a = t * PI * 4.2
			local r = 0.5 * (1 - t * 0.6)
			cpts[#cpts + 1] = K.v(cx - side * (0.3 + t * 1.6), cy + 2.2 + math.sin(a) * r + t * 0.3, -0.7 + math.cos(a) * r)
		end
		K.tube("Tendril", cpts, 0.1, 0.07, VINE)
		-- два больших тыквенных листа (трёхлопастные) с прожилками
		for L = 0, 1 do
			local base = K.v(cx + side * (L == 0 and 0.2 or -0.3), cy + 1.75, -0.15)
			local dir = (L == 0) and V3(side * 1, 0.35, -0.55) or V3(side * -0.7, 0.4, -0.8)
			local lf, lcf = K.leaf("PumpLeaf", base, dir.Unit, 2.6, 2.1, (L == 0) and LEAF or LEAF_D, LEAF_L, rad(side * 18))
			for j = -1, 1, 2 do
				local lobeCf = lcf * CFrame.new(j * 0.55 * s, 0.02 * s, 0.1 * s) * CFrame.Angles(0, rad(j * 35), 0)
				K.egg("PumpLeafLobe", 1.0, 0.14, 1.3, lobeCf, (L == 0) and LEAF or LEAF_D)
				K.seg("PumpLeafVein", K.p(lcf, 0, 0.1, 0.5), K.p(lobeCf, 0, 0.09, -0.5), 0.06, LEAF_L)
			end
			K.seg("Petiole", base, base - dir.Unit * 0.4 * s + K.v(0, -0.1, 0), 0.14, VINE)
		end
		-- резная рожица на передней дольке: аналитическая поверхность дольки
		local LZ, AX, AY, AZ = 1.25, 1.3, 1.65, 0.95
		local function surf(xo, y)
			local q = 1 - (xo / AX) ^ 2 - ((y - cy) / AY) ^ 2
			local z = LZ + AZ * math.sqrt(math.max(q, 0.02))
			local n = V3(xo / (AX * AX), (y - cy) / (AY * AY), (z - LZ) / (AZ * AZ)).Unit
			return z, n
		end
		local function onFace(xo, y, lift)
			local z, n = surf(xo, y)
			return K.v(cx + xo, y, z) + n * (lift or 0) * s, n
		end
		local function carveTri(A2, B2, C2, grow)
			local cen = (A2 + B2 + C2) / 3
			local function sc(p, k)
				return cen + (p - cen) * k
			end
			local a, na = onFace(A2.X, A2.Y, 0.1)
			local b, nb = onFace(B2.X, B2.Y, 0.1)
			local c, nc = onFace(C2.X, C2.Y, 0.1)
			tri(m, "Carve", a, b, c, 0.12 * s, GLOW, NEON)
			local a2 = onFace(sc(A2, grow).X, sc(A2, grow).Y, 0.05)
			local b2 = onFace(sc(B2, grow).X, sc(B2, grow).Y, 0.05)
			local c2 = onFace(sc(C2, grow).X, sc(C2, grow).Y, 0.05)
			tri(m, "CarveEdge", a2, b2, c2, 0.12 * s, CUT)
		end
		for e = -1, 1, 2 do
			local ex = e * 0.46
			carveTri(Vector2.new(ex + e * 0.06, cy + 0.98), Vector2.new(ex - 0.3, cy + 0.36), Vector2.new(ex + 0.3, cy + 0.36), 1.25)
		end
		carveTri(Vector2.new(0, cy + 0.2), Vector2.new(-0.19, cy - 0.12), Vector2.new(0.19, cy - 0.12), 1.3)
		-- ухмылка: полоса из брусков по дуге, два зуба сверху
		for i = -2, 2 do
			local t = i * 0.3
			local y = cy - 0.62 + 0.36 * t * t
			local pos, n = onFace(t, y, 0.1)
			local tang = V3(1, 0.72 * t, 0)
			tang = (tang - n * tang:Dot(n)).Unit
			local up = n:Cross(tang)
			local cf = CFrame.fromMatrix(pos, tang, up)
			mk(m, "Grin", "block", V3(0.36 * s, 0.3 * s, 0.1 * s), cf, GLOW, NEON)
			local pos2 = onFace(t, y, 0.05)
			mk(m, "GrinEdge", "block", V3(0.44 * s, 0.42 * s, 0.1 * s), CFrame.fromMatrix(pos2, tang, up), CUT)
		end
		for e = -1, 1, 2 do
			local t = e * 0.3
			local y = cy - 0.62 + 0.36 * t * t + 0.1
			local pos, n = onFace(t, y, 0.16)
			local tang = (V3(1, 0, 0) - n * n.X).Unit
			mk(m, "Tooth", "block", V3(0.18 * s, 0.16 * s, 0.08 * s), CFrame.fromMatrix(pos, tang, n:Cross(tang)), P)
		end
		-- плеть с листом свисает по наружному боку
		local hang = { K.v(cx + side * 0.6, cy + 1.7, -0.4), K.v(cx + side * 1.7, cy + 1.2, -0.7), K.v(cx + side * 2.3, cy + 0.1, -0.5), K.v(cx + side * 2.35, cy - 0.9, 0.1) }
		K.tube("HangVine", hang, 0.14, 0.1, VINE)
		K.leaf("HangLeaf", hang[3], V3(side * 0.7, -0.3, 0.6).Unit, 1.3, 1.0, LEAF_D, LEAF_L, rad(20))
		local curl = {}
		for k = 0, 10 do
			local a = k / 10 * PI * 3
			local r = 0.35 * (1 - k / 14)
			curl[#curl + 1] = hang[4] + K.v(side * 0.1 * k * 0.3, -math.sin(a) * r - k * 0.04, math.cos(a) * r)
		end
		K.tube("HangCurl", curl, 0.08, 0.06, VINE)
		-- тыковка-малышка у наружного бока
		local mc = V3(cx + side * 2.05, cy - 1.15, 0.75)
		for k = 0, 5 do
			local a = k / 6 * PI * 2
			K.egg("MiniLobe", 0.62, 0.9, 0.55, K.at(mc.X + math.cos(a) * 0.3, mc.Y, mc.Z + math.sin(a) * 0.3) * CFrame.Angles(0, -a, 0), (k % 2 == 0) and P_L or P)
		end
		K.seg("MiniStem", K.v(mc.X, mc.Y + 0.4, mc.Z), K.v(mc.X + side * 0.12, mc.Y + 0.75, mc.Z + 0.05), 0.16, STEMC)
		K.leaf("MiniLeaf", K.v(mc.X, mc.Y + 0.5, mc.Z), V3(side * -0.4, 0.5, 0.8).Unit, 0.7, 0.5, LEAF, LEAF_L)
		-- жучок на листе
		local lb = K.v(cx + side * 1.3, cy + 2.1, -0.9)
		K.egg("Beetle", 0.36, 0.22, 0.3, CFrame.new(lb), C(80, 60, 200))
	end
	for side = -1, 1, 2 do
		emit(att(bar, CFrame.new(side * 7.45 * s, 0.1 * s, 2.0 * s)), { tex = TX.ember, color = seqC(C(255, 200, 80), C(255, 120, 30)),
			size = seqN(0.4 * s, 0), rate = 9, speed = 1.4, life = 1.2, le = 1, accel = V3(0, 3, 0), spread = 40 })
		emit(att(bar, CFrame.new(side * 7.45 * s, 2.4 * s, 0)), { tex = TX.leaf, color = seqC(C(255, 160, 60), C(190, 90, 30)),
			size = seqN(0.8 * s, 0.4 * s), alpha = seqN(0.05, 1), rate = 3, speed = 1.2, life = 2.2, le = 0.2,
			accel = V3(side * 0.5, -1.4, 0.3), spread = 80 })
	end
	emit(att(bar, CFrame.new(0, 0.6 * s, 0)), { tex = TX.star, color = seqC(C(255, 220, 140)), size = seqN(0.5 * s, 0),
		rate = 8, speed = 1.4, life = 1.2, le = 0.9, spread = 90 })
	lamp(bar, C(255, 170, 70), 24, 1.0)
end

----------------------------------------------------------------
-- 9 · МЕШКИ СЕМЯН — раскрытые джутовые мешки с отворотом, горка семян,
-- золотое семечко светится, ростки, совок, трафарет-росток и заплатка
----------------------------------------------------------------
local function buildSeeds(m, s)
	local K = kit(m, s)
	local BURLAP, BURLAP_D, BURLAP_L = C(204, 156, 96), C(160, 116, 66), C(226, 186, 128)
	local ROPE = C(158, 116, 68)
	local SEEDB, SEEDT = C(126, 86, 50), C(204, 160, 96)
	local GOLDS = C(255, 214, 80)
	local SPROUT, SPROUT_L = C(96, 204, 78), C(160, 236, 120)
	local bar = cylX(m, "Bar", 13.6 * s, 0.42 * s, CFrame.new(), C(112, 74, 44))
	-- подушка — зелёная мешковина, перехваченная верёвкой
	K.cyl("Pad", 2.7, 0.9, CFrame.new(), C(96, 164, 76))
	for k = -1, 1 do
		K.torus("PadRope", K.at(k * 0.9, 0, 0), 0.46, 0.12, 12, ROPE, nil, nil, nil, C(120, 86, 48))
	end
	for side = -1, 1, 2 do
		K.cyl("Knurl", 1.5, 0.62, K.at(side * 2.2, 0, 0), C(96, 70, 44))
		K.helix("GripRope", side * 1.5, side * 2.9, 0.32, 4, 0.1, ROPE, nil, 32)
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(112, 74, 44), ring = C(76, 132, 60), bush = C(90, 60, 36), lock = C(76, 132, 60),
			plateBig = C(132, 88, 52), plateBigRim = C(96, 164, 76), flangeD = 2.8 }, 1)
		local cx = side * 7.4
		-- тело мешка: пузатый низ с «ушами»-углами, сужение к горлу
		K.egg("Sack", 3.5, 3.6, 3.2, K.at(cx, -0.3, 0), BURLAP)
		K.egg("SackBottom", 3.9, 1.5, 3.4, K.at(cx, -1.55, 0), BURLAP)
		for e = -1, 1, 2 do
			K.egg("SackCorner", 0.9, 0.7, 0.8, K.at(cx + e * 1.82, -1.95, 0), BURLAP_D)
		end
		K.egg("SackShoulder", 3.1, 1.3, 2.9, K.at(cx, 1.0, 0), BURLAP)
		-- складки-заломы
		for k = 0, 5 do
			local a = (k + 0.3) / 6 * PI * 2
			K.egg("Fold", 0.22, 1.9, 0.34, K.at(cx + math.cos(a) * 1.62, -0.5, math.sin(a) * 1.5) * CFrame.Angles(0, -a, 0), BURLAP_D)
		end
		-- яркие полосы, как на мешках с зерном
		K.egg("Stripe", 3.76, 0.28, 3.28, K.at(cx, -1.3, 0), C(60, 116, 214))
		K.egg("Stripe", 3.26, 0.24, 2.98, K.at(cx, -1.02, 0), C(222, 64, 56))
		-- горло, перевязь, раструб
		K.egg("Neck", 1.5, 1.1, 1.4, K.at(cx, 1.6, 0), BURLAP_D)
		K.torus("Tie", K.at(cx, 1.72, 0) * CFrame.Angles(0, 0, rad(90)), 0.66, 0.24, 18, ROPE, nil, nil, nil, C(120, 86, 48))
		K.torus("Tie", K.at(cx, 1.9, 0) * CFrame.Angles(0, 0, rad(90)), 0.6, 0.2, 18, ROPE, nil, nil, nil, C(120, 86, 48))
		for k = 0, 8 do
			local a = k / 9 * PI * 2
			K.egg("Ruffle", 0.75, 0.9, 0.34, K.at(cx + math.cos(a) * 0.72, 2.37, math.sin(a) * 0.72) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-28)), (k % 2 == 0) and BURLAP_L or BURLAP)
		end
		local kp = K.v(cx, 1.74, 0.66)
		K.ball("Knot", 0.36, CFrame.new(kp), ROPE)
		for e = -1, 1, 2 do
			local rope = { kp, kp + K.v(e * 0.3, -0.5, 0.2), kp + K.v(e * 0.45, -1.1, 0.25) }
			K.tube("RopeEnd", rope, 0.14, 0.12, ROPE)
			K.egg("RopeTassel", 0.26, 0.42, 0.26, CFrame.new(rope[3] + K.v(0, -0.2, 0)), C(120, 86, 48))
		end
		-- из раструба: горка семян, золотое семечко, ростки
		local hc = V3(cx, 2.47, 0)
		K.egg("Heap", 1.5, 0.7, 1.4, K.at(cx, 2.42, 0), SEEDB)
		for k = 0, 13 do
			local th = rad(10 + (k % 5) * 14)
			local ph = k * 2.39
			local pp = K.v(hc.X + 0.75 * math.sin(th) * math.cos(ph), hc.Y + 0.35 * math.cos(th), hc.Z + 0.7 * math.sin(th) * math.sin(ph))
			local cf = CFrame.new(pp) * CFrame.Angles(rad(k * 37), rad(k * 53), rad(k * 29))
			local kind = k % 4
			if kind == 0 then
				K.egg("SunSeed", 0.22, 0.44, 0.14, cf, C(46, 40, 42))
				K.egg("SunSeedStripe", 0.06, 0.42, 0.15, cf, C(236, 232, 220))
			elseif kind == 1 then
				K.egg("Seed", 0.3, 0.42, 0.26, cf, SEEDT)
			elseif kind == 2 then
				K.egg("Seed", 0.28, 0.38, 0.24, cf, C(150, 100, 58))
			else
				K.egg("Pea", 0.3, 0.3, 0.3, cf, C(170, 214, 90))
			end
		end
		local gp = K.v(cx, 3.07, 0.1)
		local gcf = CFrame.new(gp) * CFrame.Angles(rad(-12), 0, rad(side * 18))
		K.egg("GoldSeed", 0.7, 1.05, 0.62, gcf, GOLDS)
		K.egg("GoldSeedShine", 0.2, 0.38, 0.1, gcf * CFrame.new(-0.13 * s, 0.15 * s, 0.28 * s), C(255, 250, 220), NEON)
		local halo = K.egg("GoldSeedGlow", 1.05, 1.4, 0.95, gcf, C(255, 226, 120), NEON)
		halo.Transparency = 0.72
		for k = 0, 2 do
			local a = k / 3 * PI * 2 + 0.8
			local rootp = K.v(cx + math.cos(a) * 0.5, 2.62, math.sin(a) * 0.45)
			local tipp = rootp + K.v(math.cos(a) * 0.3, 1.0, math.sin(a) * 0.3)
			K.seg("Sprout", rootp, tipp, 0.13, SPROUT)
			K.leaf("SproutLeaf", tipp, V3(math.cos(a + 0.6), 0.55, math.sin(a + 0.6)).Unit, 0.7, 0.38, SPROUT, SPROUT_L)
			K.leaf("SproutLeaf", tipp, V3(math.cos(a - 2.2), 0.55, math.sin(a - 2.2)).Unit, 0.62, 0.34, SPROUT_L, SPROUT)
		end
		-- трафарет спереди: золотое семечко с ростком, крупно, по коже мешка
		local function sackZ(y)
			local q = (y + 0.3) / 1.8
			return 1.6 * math.sqrt(math.max(0.05, 1 - q * q))
		end
		K.egg("StencilSeed", 0.85, 1.1, 0.34, K.at(cx, -0.55, sackZ(-0.55) - 0.08), C(240, 180, 50))
		K.egg("StencilSeedIn", 0.34, 0.6, 0.34, K.at(cx - 0.08, -0.47, sackZ(-0.47) - 0.02), C(255, 222, 120))
		K.seg("StencilStem", K.v(cx, -0.05, sackZ(-0.05) + 0.02), K.v(cx, 0.45, sackZ(0.45) + 0.02), 0.14, C(70, 150, 60))
		K.egg("StencilLeaf", 0.95, 0.44, 0.24, K.at(cx + 0.45, 0.55, sackZ(0.55) - 0.04) * CFrame.Angles(0, rad(-14), rad(26)), C(80, 176, 64))
		K.egg("StencilLeaf", 0.95, 0.44, 0.24, K.at(cx - 0.45, 0.55, sackZ(0.55) - 0.04) * CFrame.Angles(0, rad(14), rad(-26)), C(80, 176, 64))
		-- бирка на шнурке
		local tp = kp + K.v(side * 0.75, -0.9, 0.35)
		K.seg("TagString", kp, tp + K.v(0, 0.3, 0), 0.05, C(90, 64, 40))
		local tcf = CFrame.new(tp) * CFrame.Angles(0, rad(side * -20), rad(side * 10))
		K.box("Tag", 0.72, 0.56, 0.06, tcf, C(246, 232, 200))
		K.egg("TagSeed", 0.22, 0.3, 0.05, tcf * CFrame.new(0, -0.05 * s, 0.035 * s), C(150, 100, 58))
		K.egg("TagLeaf", 0.22, 0.12, 0.05, tcf * CFrame.new(0.1 * s, 0.14 * s, 0.035 * s) * CFrame.Angles(0, 0, rad(30)), SPROUT)
		K.egg("TagLeaf", 0.22, 0.12, 0.05, tcf * CFrame.new(-0.1 * s, 0.14 * s, 0.035 * s) * CFrame.Angles(0, 0, rad(-30)), SPROUT)
		K.ball("TagHole", 0.1, tcf * CFrame.new(0, 0.2 * s, 0.03 * s), C(90, 64, 40))
		-- дырочка, из которой сыплются семечки
		local hp = K.v(cx - side * 0.9, -1.3, 1.3)
		K.egg("Hole", 0.4, 0.3, 0.12, CFrame.lookAt(hp, hp + V3(-side * 0.5, 0, 1)), C(70, 48, 30))
		for k = 1, 3 do
			K.egg("FallingSeed", 0.24, 0.34, 0.2, CFrame.new(hp + K.v(-side * 0.1 * k, -0.45 * k, 0.15 * k)) * CFrame.Angles(k, k * 2, 0), SEEDT)
		end
	end
	emit(att(bar, CFrame.new(0, 0.4 * s, 0)), { tex = TX.residue, color = seqC(C(150, 104, 60)), size = seqN(0.35 * s, 0.2 * s),
		rate = 10, speed = 1.2, life = 1.3, le = 0.2, accel = V3(0, -6, 0), spread = 90 })
	for side = -1, 1, 2 do
		emit(att(bar, CFrame.new(side * 7.4 * s, 2.6 * s, 0.1 * s)), { tex = TX.twinkle, color = seqC(C(255, 236, 150)),
			size = seqN(1.2 * s, 0), rate = 5, speed = 0.3, life = 1, le = 1, squash = seqN(-0.5, 0.5) })
		emit(att(bar, CFrame.new(side * 7.4 * s, 2.6 * s, 0.1 * s)), { tex = TX.star, color = seqC(C(255, 220, 110)),
			size = seqN(0.5 * s, 0), rate = 10, speed = 1.6, life = 1.2, le = 1, spread = 180, accel = V3(0, 1, 0) })
	end
	lamp(bar, C(255, 214, 110), 20, 0.9)
end

----------------------------------------------------------------
-- 11 · КАКТУСЫ — шаровые кактусы с изогнутыми рёбрами, колючками
-- по гребням, венцом розовых цветов и детками по бокам
----------------------------------------------------------------
local function buildCactus(m, s)
	local K = kit(m, s)
	local CACT, CACT_D, CACT_L = C(76, 180, 92), C(46, 132, 68), C(126, 212, 116)
	local SPINE, AREOLE = C(255, 250, 226), C(244, 236, 214)
	local FLOW, FLOW_L, FLOW_C = C(255, 96, 170), C(255, 176, 214), C(255, 224, 90)
	local SAND, TURQ, RUST = C(236, 206, 150), C(64, 196, 196), C(214, 96, 58)
	local bar = cylX(m, "Bar", 13.6 * s, 0.42 * s, CFrame.new(), C(214, 176, 124))
	-- подушка в пустынный узор: песок, бирюза, ржавчина
	K.cyl("Pad", 2.7, 0.86, CFrame.new(), SAND)
	for k = -2, 2 do
		K.cyl("PadBand", 0.16, 0.9, K.at(k * 0.55, 0, 0), (k % 2 == 0) and TURQ or RUST)
	end
	for k = -2, 1 do
		for j = 0, 3 do
			local a = j / 4 * PI * 2 + (k % 2) * PI / 4
			mk(m, "Diamond", "block", V3(0.2 * s, 0.16 * s, 0.16 * s),
				CFrame.new((k + 0.5) * 0.55 * s, math.cos(a) * 0.43 * s, math.sin(a) * 0.43 * s) * CFrame.Angles(a, 0, 0) * CFrame.Angles(rad(45), 0, 0), C(40, 40, 50))
		end
	end
	for side = -1, 1, 2 do
		K.cyl("Knurl", 1.5, 0.62, K.at(side * 2.2, 0, 0), C(150, 96, 58))
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(214, 176, 124), ring = TURQ, bush = C(186, 146, 96), lock = RUST,
			plateBig = SAND, plateBigRim = TURQ, flangeD = 2.7 }, 1)
		local cx, cy = side * 7.55, 0.2
		local RX, RY = 2.0, 2.15
		K.egg("CactusBody", RX * 2, RY * 2, RX * 2, K.at(cx, cy, 0), CACT_D)
		local NR = 12
		for r = 0, NR - 1 do
			local a = r / NR * PI * 2
			for _, lat in ipairs({ -50, -17, 17, 50 }) do
				local ph = rad(lat)
				local pos = K.v(cx + math.cos(ph) * math.cos(a) * (RX - 0.12), cy + math.sin(ph) * (RY - 0.12), math.cos(ph) * math.sin(a) * (RX - 0.12))
				local radial = V3(math.cos(ph) * math.cos(a), math.sin(ph), math.cos(ph) * math.sin(a)).Unit
				local merid = V3(-math.sin(ph) * math.cos(a), math.cos(ph), -math.sin(ph) * math.sin(a)).Unit
				local tangential = radial:Cross(merid)
				local cf = CFrame.fromMatrix(pos, radial, merid, tangential)
				blob(m, "Rib", V3(0.6 * s, 2.05 * s, 0.9 * s), cf, (r % 2 == 0) and CACT or CACT:Lerp(CACT_L, 0.3))
			end
			-- ареолы с колючками на гребне ребра
			local lats = (r % 2 == 0) and { -40, 0, 38 } or { -22, 22 }
			for _, lat in ipairs(lats) do
				local ph = rad(lat)
				local radial = V3(math.cos(ph) * math.cos(a), math.sin(ph), math.cos(ph) * math.sin(a))
				local pos = K.v(cx + radial.X * (RX + 0.14), cy + radial.Y * (RY + 0.14), radial.Z * (RX + 0.14))
				local nrm = V3(radial.X / RX, radial.Y / RY, radial.Z / RX).Unit
				K.egg("Areole", 0.26, 0.26, 0.26, CFrame.new(pos), AREOLE)
				local side1 = V3(0, 1, 0):Cross(nrm).Unit
				for j = -1, 1, 2 do
					local d = (nrm * 1.0 + side1 * j * 0.55 + V3(0, 0.25, 0)).Unit
					K.coneAB("Spine", pos, pos + d * 0.62 * s, 0.07, SPINE)
				end
				K.coneAB("Spine", pos, pos + (nrm + V3(0, -0.5, 0)).Unit * 0.45 * s, 0.06, SPINE)
			end
		end
		-- макушка: белая «шерсть» и венок из трёх цветков
		K.egg("Wool", 1.3, 0.5, 1.3, K.at(cx, cy + RY - 0.05, 0), C(250, 246, 236))
		local flowers = { { 0, 0.0, 0.0, FLOW }, { 0.55, 0.0, 0.45, C(255, 140, 70) }, { -0.5, 0.0, -0.4, FLOW_L } }
		for i, f in ipairs(flowers) do
			local fp = K.v(cx + f[2] + f[1] * 0.7, cy + RY + 0.3, f[3])
			local n = (V3(f[1] * 0.6, 1, f[3] * 0.4 + 0.35)).Unit
			local F = frameY(fp, n)
			for k = 0, 9 do
				local a = k / 10 * PI * 2
				K.egg("CactusPetal", 0.3, 0.08, 0.78, F * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.05 * s, -0.36 * s) * CFrame.Angles(rad(28), 0, 0), f[4])
			end
			K.egg("CactusPistil", 0.34, 0.3, 0.34, F * CFrame.new(0, 0.16 * s, 0), FLOW_C)
			K.egg("FlowerBase", 0.5, 0.36, 0.5, F * CFrame.new(0, -0.14 * s, 0), CACT_L)
		end
		-- детки: два маленьких шарика с рёбрами и колючками
		for d = 0, 1 do
			local a = (d == 0) and rad(62) or rad(-50)
			local dc = V3(cx + side * 1.15, cy - 1.35 + d * 0.3, math.sin(a) * 1.3)
			local R = 0.62 - d * 0.1
			K.egg("Pup", R * 2, R * 2.1, R * 2, K.at(dc.X, dc.Y, dc.Z), CACT)
			for r = 0, 5 do
				local ra = r / 6 * PI * 2
				K.egg("PupRib", 0.3, R * 1.9, 0.36, K.at(dc.X + math.cos(ra) * R * 0.78, dc.Y, dc.Z + math.sin(ra) * R * 0.78) * CFrame.Angles(0, -ra, 0), CACT_L)
				local sp = K.v(dc.X + math.cos(ra) * R * 1.02, dc.Y + 0.1, dc.Z + math.sin(ra) * R * 1.02)
				K.coneAB("PupSpine", sp, sp + V3(math.cos(ra), 0.3, math.sin(ra)).Unit * 0.35 * s, 0.05, SPINE)
			end
			if d == 0 then
				local fp = K.v(dc.X, dc.Y + R * 1.05, dc.Z)
				local F = frameY(fp, V3(0, 1, 0.4))
				for k = 0, 7 do
					local a2 = k / 8 * PI * 2
					K.egg("PupPetal", 0.2, 0.06, 0.45, F * CFrame.Angles(0, a2, 0) * CFrame.new(0, 0, -0.2 * s) * CFrame.Angles(rad(25), 0, 0), C(255, 230, 90))
				end
				K.ball("PupPistil", 0.2, F * CFrame.new(0, 0.08 * s, 0), C(255, 140, 60))
			end
		end
	end
	for side = -1, 1, 2 do
		emit(att(bar, CFrame.new(side * 7.55 * s, -1.6 * s, 0)), { tex = TX.puff, color = seqC(C(236, 206, 150)),
			size = seqN(1.0 * s, 2.2 * s), alpha = seqN(0.55, 1), rate = 4, speed = 1.0, life = 1.4, le = 0.1, accel = V3(side * 0.8, 0.6, 0), spread = 70 })
		emit(att(bar, CFrame.new(side * 7.55 * s, 2.8 * s, 0)), { tex = TX.leaf, color = seqC(C(255, 130, 190)),
			size = seqN(0.6 * s, 0.3 * s), alpha = seqN(0.05, 1), rate = 3, speed = 1.0, life = 2, le = 0.3, accel = V3(side * 0.5, -1, 0), spread = 80 })
	end
	emit(att(bar, CFrame.new(0, 0.5 * s, 0)), { tex = TX.star, color = seqC(C(255, 244, 200)), size = seqN(0.5 * s, 0),
		rate = 8, speed = 1.4, life = 1.2, le = 0.9, spread = 90 })
end

----------------------------------------------------------------
-- 13 · ЖЕМЧУЖНИЦЫ — раскрытые створки-гребешки, светящаяся жемчужина,
-- перламутр внутри, морская звезда, водоросли, пузыри; фланец — плоский ёж
----------------------------------------------------------------
local function buildClam(m, s)
	local K = kit(m, s)
	local SHELL, SHELL_D, SHELL_L = C(255, 152, 172), C(222, 104, 136), C(255, 214, 222)
	local NACRE, PEARL = C(255, 226, 238), C(252, 250, 255)
	local TEAL, TEAL_D = C(56, 176, 196), C(30, 112, 138)
	local WEED, WEED_L = C(56, 168, 104), C(120, 214, 140)
	local bar = cylX(m, "Bar", 13.6 * s, 0.42 * s, CFrame.new(), TEAL)
	K.cyl("Pad", 2.7, 0.86, CFrame.new(), SHELL_L)
	-- волна по подушке
	for k = 0, 15 do
		local t = k / 15
		local x = -1.25 + t * 2.5
		local a = t * PI * 4
		K.egg("Wave", 0.24, 0.12, 0.24, CFrame.new(K.v(x, math.cos(a) * 0.2 + 0.35, 0.18 + math.sin(a) * 0.05)) * CFrame.Angles(rad(30), 0, 0), TEAL)
	end
	for side = -1, 1, 2 do
		K.cyl("Knurl", 1.5, 0.62, K.at(side * 2.2, 0, 0), TEAL_D)
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = TEAL, ring = SHELL_D, bush = TEAL_D, lock = SHELL_D,
			plateBig = C(246, 234, 206), plateBigRim = C(214, 196, 160), flangeD = 2.3 }, 1)
		-- рисунок плоского ежа на фланце (видно с изнанки)
		for k = 0, 4 do
			local a = k / 5 * PI * 2
			K.egg("DollarPetal", 0.1, 0.5, 0.18, CFrame.new(K.v(side * 5.14, math.cos(a) * 0.58, math.sin(a) * 0.58)) * CFrame.Angles(a, 0, 0), C(200, 176, 136))
		end
		local cx = side * 7.35
		local Hn = K.v(cx, -1.95, 0)
		-- две створки: задняя почти стоит (лицом к зрителю), передняя
		-- откинута к зрителю, как крышка, — жемчужина лежит на ней, видна
		local frames = {
			back = CFrame.new(Hn + K.v(0, 0, -0.3)) * CFrame.Angles(rad(-14), 0, 0),
			front = CFrame.new(Hn + K.v(0, 0, 0.3)) * CFrame.Angles(rad(64), 0, 0),
		}
		for which, F in pairs(frames) do
			local sh = (which == "front") and 1 or -1
			local NRIB = 9
			for k = 0, NRIB - 1 do
				local b = rad(-66 + k * (132 / (NRIB - 1)))
				local L = 3.7 * (0.76 + 0.24 * math.cos(b))
				local rcf = F * CFrame.Angles(0, 0, -b) * CFrame.new(0, L / 2 * s, 0)
				K.egg("ShellRib", 0.98, L, 0.42, rcf, (k % 2 == 0) and SHELL or SHELL_L)
				K.ball("ShellBead", 0.46, F * CFrame.Angles(0, 0, -b) * CFrame.new(0, L * s, 0), (k % 2 == 0) and SHELL_L or C(255, 238, 242))
				-- гребень поверх каждой лопасти (на наружной стороне)
				local out = (which == "front") and 0.2 or -0.2
				K.seg("RibCrest", K.p(F * CFrame.Angles(0, 0, -b), 0, 0.5, out), K.p(F * CFrame.Angles(0, 0, -b), 0, L * 0.9, out * 0.95), 0.1, SHELL_D)
			end
			-- перламутр изнутри створки
			local inner = (which == "front") and -0.22 or 0.22
			local nac = K.egg("Nacre", 3.5, 2.8, 0.2, F * CFrame.new(0, 1.6 * s, inner * s), NACRE)
			nac.Reflectance = 0.08
			local sheen = K.egg("NacreSheen", 1.8, 1.4, 0.2, F * CFrame.new(-0.4 * s, 2.0 * s, inner * 1.3 * s), C(200, 230, 255))
			sheen.Transparency = 0.35
			for e = -1, 1, 2 do
				K.egg("ShellEar", 1.05, 0.62, 0.36, F * CFrame.new(e * 0.72 * s, 0.26 * s, 0), SHELL_D)
			end
		end
		K.egg("Hinge", 1.2, 0.7, 1.1, CFrame.new(Hn), SHELL_D)
		-- жемчужина лежит на откинутой створке
		local pp = K.v(cx, -0.25, 0.7)
		local pearl = K.ball("Pearl", 1.95, CFrame.new(pp), PEARL)
		pearl.Reflectance = 0.25
		local glow = K.ball("PearlGlow", 2.3, CFrame.new(pp), C(200, 232, 255), NEON)
		glow.Transparency = 0.82
		K.egg("PearlShine", 0.42, 0.3, 0.2, CFrame.new(pp + K.v(-0.35, 0.45, 0.8)), C(255, 255, 255), NEON)
		-- морская звезда на задней створке, над жемчужиной
		local sF = frames.back * CFrame.new(side * 1.0 * s, 2.7 * s, 0.34 * s) * CFrame.Angles(0, 0, rad(12))
		for k = 0, 4 do
			local a = k / 5 * PI * 2
			K.egg("StarArm", 0.4, 1.05, 0.22, sF * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.46 * s, 0), C(255, 128, 70))
			K.ball("StarDot", 0.11, sF * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.58 * s, 0.1 * s), C(255, 236, 200))
			K.ball("StarDot", 0.09, sF * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.3 * s, 0.11 * s), C(255, 236, 200))
		end
		K.egg("StarCore", 0.5, 0.5, 0.28, sF, C(255, 150, 90))
		-- маленькая ракушка-улитка и кораллик у замка
		local sp = K.v(cx - side * 1.2, -1.75, 0.9)
		for k = 0, 4 do
			K.ball("Snail", 0.5 - k * 0.08, CFrame.new(sp + K.v(math.cos(k * 1.3) * 0.12, k * 0.1, math.sin(k * 1.3) * 0.12)), (k % 2 == 0) and C(255, 214, 160) or C(236, 170, 120))
		end
		for k = 0, 2 do
			local base = Hn + K.v(side * 0.9, 0.1, -0.6 + k * 0.3)
			K.tube("Coral", { base, base + K.v(side * 0.2, 0.6, 0), base + K.v(side * (0.1 + k * 0.2), 1.1, 0.1 * k) }, 0.22, 0.12, C(255, 110, 140))
			K.ball("CoralTip", 0.2, CFrame.new(base + K.v(side * (0.1 + k * 0.2), 1.1, 0.1 * k)), C(255, 200, 210))
		end
		-- водоросли из-под замка
		for k = 0, 2 do
			local base = Hn + K.v(side * (0.3 + k * 0.3), -0.2, (k - 1) * 0.5)
			local pts = { base }
			for j = 1, 6 do
				pts[#pts + 1] = base + K.v(side * (0.25 * j), -0.35 * j + math.sin(j * 1.3 + k) * 0.1, math.sin(j * 1.1 + k * 2) * 0.35)
			end
			K.tube("Seaweed", pts, 0.26, 0.1, (k % 2 == 0) and WEED or WEED_L)
			for j = 2, 6, 2 do
				K.leaf("WeedLeaf", pts[j], V3(side * 0.5, -0.4, (j % 4 == 0) and 0.8 or -0.8).Unit, 0.5, 0.24, WEED_L)
			end
		end
		-- пузыри
		for k = 0, 4 do
			local bp = K.v(cx + side * (0.6 + k * 0.35), 1.6 + k * 0.55, 0.5 + (k % 2) * 0.4)
			local b = K.ball("Bubble", 0.3 + (k % 3) * 0.14, CFrame.new(bp), C(200, 240, 255))
			b.Transparency = 0.45
			K.ball("BubbleHi", 0.1, CFrame.new(bp + K.v(-0.06, 0.07, 0.12)), C(255, 255, 255), NEON)
		end
	end
	for side = -1, 1, 2 do
		emit(att(bar, CFrame.new(side * 7.35 * s, -0.5 * s, 0)), { tex = TX.bubble, color = seqC(C(210, 240, 255)),
			size = seqN(0.4 * s, 0.8 * s), alpha = seqN(0.2, 1), rate = 8, speed = 1.4, life = 1.8, le = 0.3, accel = V3(0, 2.2, 0), spread = 35 })
		emit(att(bar, CFrame.new(side * 7.35 * s, -0.15 * s, 0.8 * s)), { tex = TX.twinkle, color = seqC(C(255, 255, 255)),
			size = seqN(1.2 * s, 0), rate = 4, speed = 0.2, life = 0.9, le = 1, squash = seqN(-0.5, 0.5) })
	end
	lamp(bar, C(200, 230, 255), 22, 1.0)
end

----------------------------------------------------------------
-- 15 · ЧЕРЕП — ПЕРЕДЕЛАН: свод, скулы, глазницы с зелёным огнём,
-- нос-сердечко, два ряда зубов, приоткрытая челюсть, трещины, витые
-- рога с горящими кончиками, скрещённые кости, свеча на макушке, цепь
----------------------------------------------------------------
local function buildSkull(m, s)
	local K = kit(m, s)
	local BONE, BONE_D, BONE_L = C(244, 238, 216), C(200, 188, 158), C(255, 252, 238)
	local SOCK, CRACK = C(40, 34, 44), C(124, 108, 92)
	local FIRE, FIRE_D = C(120, 255, 150), C(40, 190, 96)
	local HORN, HORN_D = C(104, 86, 120), C(66, 54, 80)
	local LEATH = C(66, 52, 58)
	local IRON = C(96, 98, 112)
	local bar = cylX(m, "Bar", 13.6 * s, 0.5 * s, CFrame.new(), BONE_D)
	K.cyl("Grip", 5.8, 0.64, CFrame.new(), LEATH)
	for k = -6, 6 do
		K.cyl("Wrap", 0.2, 0.72, K.at(k * 0.43, 0, 0) * CFrame.Angles(0, 0, rad(16)), C(42, 34, 40))
	end
	for k = -1, 1, 2 do
		K.egg("GripSkullBead", 0.46, 0.5, 0.46, K.at(k * 0.43 * 7.2, 0, 0), BONE_L)
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(70, 60, 72), ring = BONE_D, bush = C(52, 44, 56), lock = BONE_D,
			plateBig = BONE_D, plateBigRim = C(150, 138, 110), flangeD = 2.4 }, 1)
		K.egg("Knuckle", 1.15, 0.98, 0.98, K.at(side * 3.0, 0, 0), BONE)
		K.egg("Knuckle2", 0.8, 0.72, 0.72, K.at(side * 3.0, 0.32, 0.28), BONE_L)
		-- цепь провисает под гильзой
		local c0, c1 = K.v(side * 3.35, -0.28, 0.25), K.v(side * 4.8, -0.32, 0.25)
		local N = 8
		local function cp(t)
			return c0:Lerp(c1, t) + K.v(0, -math.sin(t * PI) * 0.95, 0)
		end
		for k = 0, N - 1 do
			local pa, pb = cp(k / N), cp((k + 1) / N)
			local cf = CFrame.lookAt((pa + pb) / 2, pb) * CFrame.Angles(0, 0, (k % 2) * PI / 2)
			K.egg("ChainLink", 0.34, 0.12, (pb - pa).Magnitude / s * 1.4, cf, IRON)
		end
		local cx = side * 7.35
		local F = K.at(cx, 0.25, 0)
		-- скрещённые кости позади черепа
		for b = -1, 1, 2 do
			local ang = rad(b * 36)
			local dir = V3(math.cos(ang), math.sin(ang), 0)
			local c = K.p(F, 0, -0.1, -1.3)
			local a, e = c - dir * 3.1 * s, c + dir * 3.1 * s
			K.seg("CrossBone", a, e, 0.56, BONE)
			local perp = V3(-dir.Y, dir.X, 0)
			for _, q in ipairs({ a, e }) do
				K.ball("BoneKnob", 0.8, CFrame.new(q + perp * 0.28 * s), BONE_L)
				K.ball("BoneKnob", 0.8, CFrame.new(q - perp * 0.28 * s), BONE_L)
			end
		end
		-- свод, нижняя часть, надбровье, скулы, виски, верхняя челюсть
		K.egg("Cranium", 3.5, 3.3, 3.6, F * K.at(0, 0.55, -0.15), BONE)
		K.egg("Jowl", 3.0, 2.1, 2.9, F * K.at(0, -0.2, 0.1), BONE)
		K.egg("Brow", 3.05, 0.72, 1.05, F * K.at(0, 0.62, 1.22), BONE_L)
		for e = -1, 1, 2 do
			K.egg("Cheek", 1.05, 0.85, 1.2, F * K.at(e * 1.1, -0.48, 0.88), BONE)
			K.egg("Temple", 0.7, 1.15, 1.35, F * K.at(e * 1.42, 0.35, 0.25), BONE_D)
		end
		K.egg("Maxilla", 2.1, 1.3, 1.45, F * K.at(0, -0.72, 1.02), BONE)
		-- глазницы и зелёный огонь в них
		for e = -1, 1, 2 do
			K.egg("Socket", 1.12, 1.06, 0.6, F * K.at(e * 0.7, 0.08, 1.18), SOCK)
			K.ball("Eye", 0.46, F * K.at(e * 0.7, 0.1, 1.45), FIRE, NEON)
			local halo = K.egg("EyeGlow", 0.95, 0.95, 0.3, F * K.at(e * 0.7, 0.1, 1.52), FIRE, NEON)
			halo.Transparency = 0.72
			K.ball("EyeCore", 0.18, F * K.at(e * 0.7 - 0.06, 0.16, 1.66), C(240, 255, 240), NEON)
			K.egg("Nostril", 0.3, 0.48, 0.3, F * K.at(e * 0.14, -0.42, 1.62) * CFrame.Angles(0, 0, rad(e * -18)), SOCK)
		end
		-- зубы: верхний ряд по дуге верхней челюсти
		K.egg("MouthDark", 1.55, 0.55, 0.7, F * K.at(0, -1.33, 1.12), SOCK)
		for k = 0, 5 do
			local tx = -0.75 + k * 0.3
			local q = math.max(0.02, 1 - (tx / 0.85) ^ 2)
			local tz = 1.02 + 0.59 * math.sqrt(q)
			local yaw = math.atan2(tx / 0.72, (tz - 1.02) / 0.35)
			K.egg("Tooth", 0.27, 0.48, 0.26, F * K.at(tx, -1.1, tz) * CFrame.Angles(0, yaw, 0), BONE_L)
		end
		-- нижняя челюсть приоткрыта
		K.egg("Chin", 1.9, 0.62, 1.15, F * K.at(0, -1.9, 0.92), BONE_D)
		for e = -1, 1, 2 do
			K.egg("Ramus", 0.6, 1.4, 1.0, F * K.at(e * 1.08, -1.3, 0.35) * CFrame.Angles(rad(-15), 0, 0), BONE_D)
		end
		for k = 0, 4 do
			local tx = -0.6 + k * 0.3
			local tz = 0.92 + 0.575 * math.sqrt(math.max(0.02, 1 - (tx / 0.95) ^ 2)) - 0.08
			K.egg("LowTooth", 0.25, 0.38, 0.24, F * K.at(tx, -1.56, tz) * CFrame.Angles(0, math.atan2(tx, 0.9), 0), BONE_L)
		end
		-- трещины по своду (наружный бок)
		local cr = {}
		for k = 0, 6 do
			local th = rad(18 + k * 8)
			local ph = rad(58 + ((k % 2 == 0) and 9 or -9) + k * 2)
			local x = 1.75 * math.sin(th) * math.cos(ph) * 1.02
			local y = 0.55 + 1.65 * math.cos(th) * 1.02
			local z = -0.15 + 1.8 * math.sin(th) * math.sin(ph) * 1.02
			cr[#cr + 1] = K.p(F, side * x, y, z)
		end
		K.tube("Crack", cr, 0.1, 0.05, CRACK)
		K.seg("CrackBranch", cr[4], cr[4] + (K.p(F, side * 0.4, 2.2, 0.7) - cr[4]).Unit * 0.5 * s, 0.06, CRACK)
		-- витые рога с горящими кончиками
		for e = -1, 1, 2 do
			local ctrl = { V3(1.0, 1.7, -0.3), V3(1.55, 2.2, -0.4), V3(1.95, 2.8, -0.3), V3(2.05, 3.4, -0.05), V3(1.85, 3.9, 0.25), V3(1.45, 4.2, 0.45) }
			local pts = {}
			for _, c in ipairs(ctrl) do
				pts[#pts + 1] = K.p(F, e * c.X, c.Y, c.Z)
			end
			K.tube("Horn", pts, 0.92, 0.2, HORN)
			for j = 2, #pts - 1 do
				local d = 0.92 + (0.2 - 0.92) * (j - 1) / (#pts - 2)
				local dir = (pts[j + 1] - pts[j - 1]).Unit
				K.seg("HornRidge", pts[j] - dir * 0.06 * s, pts[j] + dir * 0.06 * s, d * 1.14, HORN_D)
			end
			local tipDir = (pts[#pts] - pts[#pts - 1]).Unit
			K.coneAB("HornTip", pts[#pts] - tipDir * 0.05 * s, pts[#pts] + tipDir * 0.6 * s, 0.26, FIRE, NEON)
		end
		-- свеча на макушке с зелёным пламенем
		local cb = K.p(F, 0.1, 2.05, -0.25)
		K.cylY("Candle", 1.0, 0.55, CFrame.new(cb + K.v(0, 0.5, 0)), C(236, 250, 236))
		K.egg("WaxPool", 1.0, 0.22, 1.0, CFrame.new(cb + K.v(0, 0.06, 0)), C(226, 244, 226))
		for k = 0, 2 do
			local a = k / 3 * PI * 2 + 0.5
			K.egg("WaxDrip", 0.16, 0.52, 0.16, CFrame.new(cb + K.v(math.cos(a) * 0.27, 0.72 - k * 0.12, math.sin(a) * 0.27)), C(226, 244, 226))
		end
		K.seg("Wick", cb + K.v(0, 1.0, 0), cb + K.v(0, 1.22, 0), 0.06, C(40, 34, 30))
		K.egg("CandleFlame", 0.3, 0.62, 0.3, CFrame.new(cb + K.v(0, 1.45, 0)), FIRE, NEON)
		K.egg("CandleCore", 0.13, 0.28, 0.13, CFrame.new(cb + K.v(0, 1.36, 0)), C(236, 255, 236), NEON)
		-- эффекты: огонь из глазниц и от свечи
		for e = -1, 1, 2 do
			emit(att(bar, CFrame.new(cx * s + e * 0.7 * s, 0.35 * s, 1.5 * s)), { tex = TX.flames, color = seqC(C(170, 255, 180), C(40, 200, 100)),
				size = seqN(0.9 * s, 0.1 * s), alpha = seqN(0.2, 1), rate = 12, speed = 1.2, life = 0.7, le = 1, accel = V3(0, 4, 0), spread = 20 })
		end
		emit(att(bar, CFrame.new((cb + K.v(0, 1.5, 0)))), { tex = TX.fire, color = seqC(C(170, 255, 180)),
			size = seqN(0.5 * s, 0), alpha = seqN(0.2, 1), rate = 10, speed = 0.8, life = 0.5, le = 1, accel = V3(0, 3, 0), spread = 10 })
	end
	emit(att(bar, CFrame.new()), { tex = TX.ember, color = seqC(C(190, 255, 180)), size = seqN(0.5 * s, 0),
		rate = 10, speed = 2.4, life = 1.2, le = 1, accel = V3(0, 2.4, 0), spread = 90 })
	emit(att(bar, CFrame.new(0, -0.5 * s, 0)), { tex = TX.smoke, color = seqC(C(70, 120, 90)),
		size = seqN(1.4 * s, 3.0 * s), alpha = seqN(0.6, 1), rate = 5, speed = 1.0, life = 1.8, le = 0.2 })
	lamp(bar, C(140, 255, 160), 24, 1.1)
end

----------------------------------------------------------------
-- 19 · ВУЛКАНЫ — конус из базальта, кратер с лавовым фонтаном, три
-- лавовых потока с коркой, светящиеся трещины, столбы базальта,
-- летящие бомбы, дым; гриф — обсидиан с лавовыми швами
----------------------------------------------------------------
local function buildVolcano(m, s)
	local K = kit(m, s)
	local ROCK, ROCK_D, ROCK_L = C(78, 64, 70), C(48, 40, 46), C(116, 98, 98)
	local LAVA, LAVA_L, LAVA_D = C(255, 112, 30), C(255, 214, 90), C(200, 56, 18)
	local OBS = C(42, 36, 50)
	local bar = cylX(m, "Bar", 13.6 * s, 0.44 * s, CFrame.new(), OBS)
	K.cyl("Pad", 2.7, 0.86, CFrame.new(), C(64, 54, 62))
	for k = -2, 2 do
		K.cyl("PadSeam", 0.1, 0.9, K.at(k * 0.55, 0, 0), LAVA, NEON)
	end
	for side = -1, 1, 2 do
		K.cyl("Knurl", 1.5, 0.62, K.at(side * 2.2, 0, 0), C(36, 30, 40))
		-- лавовые трещины зигзагом по рукояти
		local pts = {}
		for k = 0, 6 do
			local a = PI / 2 + ((k % 2 == 0) and 0.35 or -0.35) - 0.2
			pts[#pts + 1] = K.v(side * (1.5 + k * 0.23), math.cos(a) * 0.33, math.sin(a) * 0.33)
		end
		K.tube("Crack", pts, 0.07, 0.07, LAVA_L, NEON)
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = OBS, ring = LAVA_D, bush = C(60, 50, 58), lock = C(70, 58, 66),
			plateBig = ROCK_D, plateBigRim = LAVA_D, flangeD = 2.6 }, 1)
		local cx = side * 7.6
		local BASE_Y, HC, DC = -2.1, 3.9, 4.8
		local function coneR(y)
			return (DC / 2) * (BASE_Y + HC - y) / HC
		end
		K.cone("Mountain", DC, HC, K.at(cx, BASE_Y + HC / 2, 0), ROCK)
		K.egg("Skirt", 5.6, 0.9, 5.4, K.at(cx, BASE_Y - 0.05, 0), ROCK_D)
		-- уступы породы: немного крупных глыб у подножия и пояс выше
		for k = 0, 6 do
			local a = (k + 0.3) / 7 * PI * 2
			local y = -1.65 + (k % 2) * 0.2
			local r = coneR(y) - 0.05
			K.egg("Ledge", 1.2, 0.7, 1.0, K.at(cx + math.cos(a) * r, y, math.sin(a) * r) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-25)), (k % 2 == 0) and ROCK_D or ROCK_L)
		end
		for k = 0, 3 do
			local a = (k + 0.6) / 4 * PI * 2
			local y = -0.35
			local r = coneR(y) - 0.08
			K.egg("Ledge", 0.9, 0.42, 0.7, K.at(cx + math.cos(a) * r, y, math.sin(a) * r) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-30)), ROCK_D)
		end
		-- кратер: кольцо глыб, лава, фонтан, брызги
		local cy = 1.0
		for k = 0, 7 do
			local a = k / 8 * PI * 2
			K.egg("CraterRim", 0.55, 0.42, 0.55, K.at(cx + math.cos(a) * 0.56, cy + 0.05, math.sin(a) * 0.56), (k % 2 == 0) and ROCK_D or ROCK)
		end
		K.cylY("LavaPool", 0.2, 0.95, K.at(cx, cy + 0.12, 0), LAVA, NEON)
		K.egg("Fountain", 0.75, 1.5, 0.75, K.at(cx, cy + 0.85, 0), LAVA_L, NEON)
		local f2 = K.egg("FountainOuter", 1.05, 1.2, 1.05, K.at(cx, cy + 0.62, 0), LAVA, NEON)
		f2.Transparency = 0.3
		for k = 0, 4 do
			local a = k / 5 * PI * 2 + 0.4
			K.ball("Splash", 0.34 - k * 0.03, K.at(cx + math.cos(a) * (0.75 + k * 0.08), cy + 1.7 - k * 0.12, math.sin(a) * (0.75 + k * 0.08)), LAVA_L, NEON)
		end
		-- три лавовых потока по склону: сплошная светящаяся река, вокруг
		-- полупрозрачное зарево, по краям корка остывающего камня
		local streams = { rad(90), rad(30), rad(215) }
		for si, a0 in ipairs(streams) do
			local aa = (side > 0) and a0 or (PI - a0)
			local pts = {}
			for k = 0, 8 do
				local y = cy - 0.05 - k * (cy - 0.05 - (BASE_Y + 0.35)) / 8
				local r = coneR(y) + 0.05
				local ang = aa + math.sin(k * 1.4 + si) * 0.1
				pts[#pts + 1] = K.v(cx + math.cos(ang) * r, y, math.sin(ang) * r)
			end
			for k = 1, #pts - 1 do
				local t = k / (#pts - 1)
				K.seg("LavaFlow", pts[k], pts[k + 1], 0.34 + t * 0.34, (k % 2 == 0) and LAVA or LAVA_L, NEON, 0.05 * s)
				local g = K.seg("LavaGlow", pts[k], pts[k + 1], 0.6 + t * 0.5, LAVA, NEON, 0.02 * s)
				g.Transparency = 0.7
				if k % 2 == 1 then
					local mid = (pts[k] + pts[k + 1]) / 2
					local side2 = (pts[k + 1] - pts[k]):Cross(V3(0, 1, 0)).Unit
					K.egg("Crust", 0.22, 0.16, 0.3, CFrame.new(mid + side2 * (0.22 + t * 0.15) * s), ROCK_D)
					K.egg("Crust", 0.2, 0.14, 0.26, CFrame.new(mid - side2 * (0.22 + t * 0.15) * s), ROCK_D)
				end
			end
			local ang = aa
			local pr = coneR(BASE_Y + 0.25) + 0.45
			K.egg("LavaPuddle", 1.2, 0.16, 0.9, K.at(cx + math.cos(ang) * pr, BASE_Y + 0.35, math.sin(ang) * pr) * CFrame.Angles(0, -ang, 0), LAVA, NEON)
		end
		-- светящиеся трещины между потоками
		for c = 0, 2 do
			local aa = (c / 3) * PI * 2 + 1.0
			local pts = {}
			for k = 0, 4 do
				local y = -1.8 + k * 0.45
				local r = coneR(y) + 0.02
				local ang = aa + ((k % 2 == 0) and 0.08 or -0.08)
				pts[#pts + 1] = K.v(cx + math.cos(ang) * r, y, math.sin(ang) * r)
			end
			K.tube("GlowCrack", pts, 0.08, 0.05, LAVA_L, NEON)
		end
		-- столбы базальта у подножия
		for k = 0, 3 do
			local h = 0.9 + (k % 3) * 0.45
			local px, pz = cx + side * (1.75 + (k % 2) * 0.5), 1.25 - k * 0.55
			for j = 0, 2 do
				K.box("Basalt", 0.52, h + j * 0.06, 0.3, K.at(px, BASE_Y + (h + j * 0.06) / 2 + 0.25, pz) * CFrame.Angles(0, j * PI / 3, 0), (k % 2 == 0) and ROCK_D or ROCK)
			end
			K.cylY("BasaltGlow", 0.06, 0.2, K.at(px, BASE_Y + h + 0.42, pz), LAVA_L, NEON)
		end
		-- летящие бомбы с хвостом искр
		local bombs = { V3(side * 1.7, 3.3, 0.8), V3(side * -0.8, 3.9, -0.7) }
		for bi, bp in ipairs(bombs) do
			local p = K.v(cx + bp.X, bp.Y, bp.Z)
			K.egg("Bomb", 0.72, 0.64, 0.7, CFrame.new(p), OBS)
			K.egg("BombGlow", 0.5, 0.46, 0.5, CFrame.new(p + K.v(0.1, -0.12, 0.12)), LAVA, NEON)
			for t = 1, 3 do
				K.ball("BombTrail", 0.32 - t * 0.07, CFrame.new(p + K.v(-bp.X * 0.12 * t, -0.35 * t, -bp.Z * 0.12 * t)), LAVA_L, NEON)
			end
		end
		-- дым уходит назад, фонтан остаётся виден спереди
		local puffs = { { 1.4, 3.0, -0.4, 0.2 }, { 1.1, 3.75, -0.8, 0.3 }, { 0.8, 4.35, -1.1, 0.42 } }
		for _, pf in ipairs(puffs) do
			local sm = K.egg("Smoke", pf[1] * 1.2, pf[1], pf[1] * 1.2, K.at(cx + side * 0.2, pf[2], pf[3]), C(116, 108, 116))
			sm.Transparency = pf[4]
		end
		emit(att(bar, CFrame.new(cx * s, (cy + 1.6) * s, 0)), { tex = TX.flames, color = seqC(C(255, 220, 110), C(255, 90, 30)),
			size = seqN(1.1 * s, 0.2 * s), alpha = seqN(0.1, 1), rate = 14, speed = 2.2, life = 0.7, le = 1, accel = V3(0, 4, 0), spread = 20 })
		emit(att(bar, CFrame.new(cx * s, (cy + 2.2) * s, -0.4 * s)), { tex = TX.smoke, color = seqC(C(110, 100, 104), C(60, 56, 60)),
			size = seqN(1.6 * s, 4.2 * s), alpha = seqN(0.4, 1), rate = 6, speed = 1.6, life = 2.2, le = 0.1, accel = V3(0, 1.5, -0.6), spread = 15 })
		emit(att(bar, CFrame.new(cx * s, (cy + 1.2) * s, 0)), { tex = TX.ember, color = seqC(C(255, 180, 70)),
			size = seqN(0.45 * s, 0), rate = 16, speed = 5, life = 1.1, le = 1, accel = V3(0, -6, 0), spread = 35 })
	end
	lamp(bar, C(255, 130, 50), 24, 1.2)
end

----------------------------------------------------------------
-- 21 · НЛО — две летающие тарелки: обшивка, стеклянный купол с
-- инопланетянином, бортовые огни, иллюминаторы, луч притяжения
-- и корова, которую затягивает в тарелку
----------------------------------------------------------------
local function buildUfo(m, s)
	local K = kit(m, s)
	local HULL, HULL_D, HULL_L = C(204, 212, 226), C(128, 138, 158), C(240, 244, 252)
	local GLASS = C(150, 232, 255)
	local ALIEN, ALIEN_D = C(126, 232, 110), C(80, 180, 70)
	local GREEN = C(150, 255, 120)
	local LIGHTS = { C(255, 80, 120), C(255, 222, 60), C(80, 222, 255), C(170, 110, 255) }
	local bar = cylX(m, "Bar", 13.6 * s, 0.44 * s, CFrame.new(), C(176, 184, 200))
	K.cyl("Pad", 2.7, 0.86, CFrame.new(), C(60, 66, 84))
	for k = -2, 2 do
		K.cyl("PadLight", 0.1, 0.9, K.at(k * 0.55, 0, 0), GREEN, NEON)
	end
	for side = -1, 1, 2 do
		K.cyl("Knurl", 1.5, 0.62, K.at(side * 2.2, 0, 0), C(46, 50, 64))
		for k = -1, 1 do
			K.cyl("KnurlLight", 0.08, 0.66, K.at(side * 2.2 + k * 0.45, 0, 0), GREEN, NEON)
		end
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = HULL_D, ring = GREEN, bush = C(90, 98, 118), lock = HULL,
			plateBig = HULL, plateBigRim = GREEN }, 0)
		local cx, cy = side * 7.75, 0.25
		-- обшивка: низ, бортовое кольцо, верх, панельные швы
		K.egg("HullLow", 5.2, 1.1, 5.2, K.at(cx, cy - 0.1, 0), HULL_D)
		K.cylY("Rim", 0.3, 5.6, K.at(cx, cy, 0), C(150, 96, 236))
		K.cylY("RimEdge", 0.12, 5.8, K.at(cx, cy + 0.02, 0), C(96, 60, 170))
		K.cylY("RimTop", 0.1, 5.3, K.at(cx, cy + 0.2, 0), HULL_L)
		K.egg("HullTop", 3.9, 1.1, 3.9, K.at(cx, cy + 0.35, 0), HULL)
		K.torus("Seam", K.at(cx, cy - 0.36, 0) * CFrame.Angles(0, 0, rad(90)), 2.3, 0.1, 24, HULL)
		K.torus("DomeCollar", K.at(cx, cy + 0.74, 0) * CFrame.Angles(0, 0, rad(90)), 1.12, 0.24, 20, HULL_L)
		for k = 0, 7 do
			local a = k / 8 * PI * 2
			K.box("Panel", 0.06, 0.5, 0.06, K.at(cx + math.cos(a) * 1.72, cy + 0.5, math.sin(a) * 1.72) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-38)), HULL_D)
		end
		-- иллюминаторы по верхней обшивке
		for k = 0, 5 do
			local a = (k + 0.5) / 6 * PI * 2
			K.egg("Porthole", 0.14, 0.3, 0.42, K.at(cx + math.cos(a) * 1.86, cy + 0.44, math.sin(a) * 1.86) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-30)), C(90, 220, 255), NEON)
		end
		-- бортовые огни
		for k = 0, 13 do
			local a = k / 14 * PI * 2
			K.ball("RimLight", 0.32, K.at(cx + math.cos(a) * 2.82, cy, math.sin(a) * 2.82), LIGHTS[(k % 4) + 1], NEON)
		end
		-- купол и пилот
		local dome = K.egg("Dome", 2.3, 2.2, 2.3, K.at(cx, cy + 0.85, 0), GLASS)
		dome.Transparency = 0.5
		dome.Reflectance = 0.1
		K.egg("DomeShine", 0.5, 0.35, 0.2, K.at(cx - 0.45, cy + 1.55, 0.72), C(255, 255, 255), NEON)
		K.egg("AlienBody", 0.62, 0.55, 0.5, K.at(cx, cy + 0.9, 0.05), ALIEN_D)
		K.egg("AlienHead", 0.92, 0.84, 0.8, K.at(cx, cy + 1.35, 0.1), ALIEN)
		for e = -1, 1, 2 do
			K.egg("AlienEye", 0.3, 0.42, 0.14, K.at(cx + e * 0.2, cy + 1.4, 0.46) * CFrame.Angles(0, 0, rad(e * 20)), C(20, 20, 30))
			K.ball("AlienEyeShine", 0.08, K.at(cx + e * 0.17, cy + 1.48, 0.53), C(255, 255, 255), NEON)
			local a0 = K.v(cx + e * 0.18, cy + 1.7, 0.05)
			local a1 = K.v(cx + e * 0.34, cy + 1.95, 0.05)
			K.seg("AlienAntenna", a0, a1, 0.05, ALIEN_D)
			K.ball("AlienAntennaTip", 0.13, CFrame.new(a1), GREEN, NEON)
		end
		K.seg("AlienArm", K.v(cx + side * 0.25, cy + 0.95, 0.15), K.v(cx + side * 0.55, cy + 1.25, 0.35), 0.1, ALIEN)
		K.ball("AlienHand", 0.16, K.at(cx + side * 0.57, cy + 1.3, 0.37), ALIEN)
		-- излучатель снизу и луч притяжения
		K.cylY("Emitter", 0.25, 1.5, K.at(cx, cy - 0.66, 0), GREEN, NEON)
		K.torus("EmitterRing", K.at(cx, cy - 0.62, 0) * CFrame.Angles(0, 0, rad(90)), 0.82, 0.16, 16, HULL_D)
		local cone = K.cone("BeamCone", 3.4, 3.5, K.at(cx, cy - 2.55, 0) * CFrame.Angles(rad(180), 0, 0), C(170, 255, 150), NEON)
		cone.Transparency = 0.78
		for k = 1, 3 do
			local rr = K.torus("BeamRing", K.at(cx, cy - 0.9 - k * 0.85, 0) * CFrame.Angles(0, 0, rad(90)), 0.55 + k * 0.4, 0.07, 18, C(200, 255, 180), NEON)
		end
		local a0 = att(bar, CFrame.new(cx * s, (cy - 0.8) * s, 0))
		local a1 = att(bar, CFrame.new(cx * s, (cy - 4.2) * s, 0))
		beam(a0, a1, { color = seqC(C(170, 255, 150), C(120, 255, 200)), w0 = 1.3 * s, w1 = 3.8 * s,
			alpha = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.85) }),
			le = 0.9, tex = TX.wideBar, tspeed = -0.6, tlen = 3 * s })
		-- корова в луче
		local cc = K.at(cx + side * 0.1, cy - 3.0, 0.1) * CFrame.Angles(rad(12), rad(side * 25), rad(side * 16))
		K.egg("CowBody", 1.2, 0.72, 0.7, cc, C(250, 250, 250))
		K.egg("CowSpot", 0.5, 0.42, 0.72, cc * CFrame.new(0.25 * s, 0.08 * s, 0), C(40, 36, 40))
		K.egg("CowSpot", 0.36, 0.4, 0.72, cc * CFrame.new(-0.3 * s, -0.05 * s, 0.02 * s), C(40, 36, 40))
		K.egg("CowHead", 0.48, 0.46, 0.44, cc * CFrame.new(0.72 * s, 0.2 * s, 0), C(250, 250, 250))
		K.egg("CowSnout", 0.26, 0.24, 0.36, cc * CFrame.new(0.95 * s, 0.1 * s, 0), C(255, 176, 190))
		for e = -1, 1, 2 do
			K.coneAB("CowHorn", K.p(cc, 0.78, 0.38, e * 0.14), K.p(cc, 0.82, 0.62, e * 0.24), 0.1, C(250, 240, 210))
			K.ball("CowEye", 0.1, cc * CFrame.new(0.9 * s, 0.3 * s, e * 0.14 * s), C(20, 20, 20))
			for f = -1, 1, 2 do
				local lp = K.p(cc, f * 0.38, -0.3, e * 0.2)
				local lq = K.p(cc, f * 0.42 + 0.08, -0.72, e * 0.24)
				K.seg("CowLeg", lp, lq, 0.16, C(250, 250, 250))
				K.ball("CowHoof", 0.18, CFrame.new(lq), C(60, 50, 50))
			end
		end
		K.seg("CowTail", K.p(cc, -0.6, 0.1, 0), K.p(cc, -0.9, -0.3, 0.05), 0.07, C(250, 250, 250))
		K.ball("CowTailTip", 0.14, CFrame.new(K.p(cc, -0.9, -0.3, 0.05)), C(40, 36, 40))
		emit(a0, { tex = TX.twinkle, color = seqC(C(190, 255, 170)), size = seqN(0.7 * s, 0), rate = 10, speed = 3, life = 1,
			le = 1, accel = V3(0, -2, 0), spread = 18, squash = seqN(-0.4, 0.4) })
	end
	emit(att(bar, CFrame.new()), { tex = TX.star4, color = seqC(C(200, 255, 190)), size = seqN(0.9 * s, 0),
		rate = 10, speed = 1.6, life = 1.2, le = 1, spread = 90 })
	lamp(bar, C(150, 255, 150), 22, 1.0)
end

----------------------------------------------------------------
-- 23 · ГАЛАКТИКА — ПЕРЕДЕЛАНА: диск повёрнут к зрителю; четыре рукава
-- по спирали, пылевые прожилки, туманности, слоистое ядро с перемычкой,
-- звёзды-кресты, газовый гигант с поясами и кольцами, луна в кратерах,
-- ледяная планета, комета с хвостом; на рукояти — созвездие
----------------------------------------------------------------
local function buildGalaxy(m, s)
	local K = kit(m, s)
	local VOID, VOID_D = C(44, 34, 84), C(22, 18, 44)
	local RING_C, STAR_C = C(186, 140, 255), C(236, 242, 255)
	local ARM_IN, ARM_MID, ARM_EDGE = C(255, 244, 214), C(255, 150, 222), C(96, 118, 255)
	local bar = cylX(m, "Bar", 13.6 * s, 0.55 * s, CFrame.new(), VOID)
	K.cyl("Pad", 2.8, 0.9, CFrame.new(), C(34, 30, 72))
	-- созвездие на подушке: звёзды и линии
	local cons = { { -1.1, 0.4 }, { -0.6, 0.9 }, { -0.1, 0.5 }, { 0.35, 1.05 }, { 0.8, 0.6 }, { 1.15, 0.95 } }
	local prev
	for _, c in ipairs(cons) do
		local p = K.v(c[1], math.sin(c[2]) * 0.47, math.cos(c[2]) * 0.47)
		K.ball("ConStar", 0.12, CFrame.new(p), STAR_C, NEON)
		if prev then
			K.seg("ConLine", prev, p, 0.03, C(170, 150, 255), NEON)
		end
		prev = p
	end
	for side = -1, 1, 2 do
		K.cyl("Knurl", 1.5, 0.64, K.at(side * 2.2, 0, 0), VOID_D)
		for k = 0, 5 do
			local a = k * 1.1
			K.ball("Stud", 0.1, K.at(side * (1.6 + k * 0.24), math.sin(a) * 0.33, math.cos(a) * 0.33), STAR_C, NEON)
		end
		local gl = K.cyl("Glow", 0.3, 0.9, K.at(side * 3.0, 0, 0), RING_C, NEON)
		gl.Transparency = 0.1
	end
	for side = -1, 1, 2 do
		harness(m, s, side, { tube = C(86, 70, 134), ring = C(44, 36, 72), bush = VOID, lock = C(74, 62, 118),
			plateBig = C(122, 96, 196), plateBigRim = RING_C, flangeD = 2.2 }, 1)
		local cx = side * 7.5
		-- ДИСКИ СТРОГО ПОПЕРЁК ГРИФА (26 сентября 2026; владелец: «галактики
		-- ровно под 90 градусов, а не развёрнуты»): плоскость галактики —
		-- локальная YZ рамы G, нормаль (+X рамы) смотрит НАРУЖУ вдоль грифа,
		-- центр диска на оси грифа, как у настоящего блина
		local G = K.at(cx, 0, 0) * CFrame.Angles(0, (side > 0) and 0 or PI, 0)
		local function gp(y, z, x)
			return K.p(G, x or 0, y, z)
		end
		-- тёмный диск-подложка: на нём светлые рукава читаются спиралью
		local disk = K.cyl("Disk", 0.12, 9.6, G * CFrame.new(-0.25 * s, 0, 0), C(30, 20, 70))
		disk.Transparency = 0.12
		local disk2 = K.cyl("DiskInner", 0.12, 6.2, G * CFrame.new(-0.16 * s, 0, 0), C(58, 34, 118))
		disk2.Transparency = 0.1
		K.torus("DiskRim", G * CFrame.new(-0.25 * s, 0, 0), 4.8, 0.14, 32, C(150, 110, 255), NEON)
		-- ядро: белое, тёплое, ореол, перемычка
		K.ball("Core", 1.2, G * CFrame.new(0.15 * s, 0, 0), C(255, 252, 240), NEON)
		local c2 = K.ball("CoreGlow", 2.0, G, C(255, 222, 170), NEON)
		c2.Transparency = 0.4
		local c3 = K.egg("CoreHalo", 0.5, 3.2, 3.2, G, C(226, 176, 255), NEON)
		c3.Transparency = 0.6
		local barC = K.egg("CoreBar", 0.5, 3.2, 0.95, G * CFrame.Angles(rad(35), 0, 0), C(255, 236, 200), NEON)
		barC.Transparency = 0.35
		-- рукава
		local ARMS = 4
		for arm = 0, ARMS - 1 do
			local off = arm * PI * 2 / ARMS
			local N = 22
			for k = 1, N do
				local t = k / N
				local th = off + t * rad(300)
				local r = 0.8 + t * 3.9
				local y, z = math.cos(th) * r, math.sin(th) * r
				local col = (t < 0.45) and ARM_IN:Lerp(ARM_MID, t / 0.45) or ARM_MID:Lerp(ARM_EDGE, (t - 0.45) / 0.55)
				local sz = 0.62 - t * 0.36
				local p = K.ball("ArmStar", sz, CFrame.new(gp(y, z, 0.1 + math.sin(k * 2.3) * 0.06)), col, NEON)
				p.Transparency = 0.05
				-- мягкая полоса рукава под звёздами
				if k % 2 == 0 then
					local band = K.egg("ArmGlow", 0.14, 0.95 - t * 0.35, 0.55, CFrame.new(gp(y, z, 0.02)) * (G - G.Position) * CFrame.Angles(th + PI / 2, 0, 0), col, NEON)
					band.Transparency = 0.55
				end
				if k % 5 == 3 then
					K.sparkle("ArmTwinkle", G * CFrame.new(0.22 * s, y * s, z * s) * CFrame.Angles(0, rad(90), 0), 0.7 - t * 0.3, 0.08, STAR_C)
				end
			end
		end
		-- туманности между рукавами
		for k = 0, 5 do
			local th = k / 6 * PI * 2 + 0.4
			local r = 2.6 + (k % 2) * 0.9
			local neb = K.egg("Nebula", 0.45, 2.0 - (k % 3) * 0.3, 1.5, CFrame.new(gp(math.cos(th) * r, math.sin(th) * r)) * (G - G.Position) * CFrame.Angles(th, 0, 0),
				(k % 2 == 0) and C(255, 150, 220) or C(120, 190, 255), NEON)
			neb.Transparency = 0.68
		end
		-- звёзды-кресты в плоскости диска
		for k = 0, 5 do
			local th = k * 1.9 + 0.7
			local r = 1.6 + (k % 3) * 1.25
			K.sparkle("Twinkle", G * CFrame.new(0.3 * s, math.cos(th) * r * s, math.sin(th) * r * s) * CFrame.Angles(0, rad(90), 0) * CFrame.Angles(0, 0, rad(k * 15)),
				0.8 - (k % 3) * 0.15, 0.1, C(255, 255, 240))
		end
		-- газовый гигант с поясами и двумя кольцами
		local gpos = gp(3.6, -3.3, 1.3)
		K.ball("GasGiant", 1.7, CFrame.new(gpos), C(242, 182, 112))
		for j, h in ipairs({ -0.42, 0, 0.4 }) do
			local rr = math.sqrt(0.85 ^ 2 - h * h) * 2 + 0.05
			K.egg("GasBand", rr, 0.17, rr, CFrame.new(gpos + K.v(0, h, 0)), (j == 2) and C(206, 128, 80) or C(255, 222, 170))
		end
		K.egg("GasSpot", 0.4, 0.26, 0.14, CFrame.new(gpos + K.v(0.3, -0.22, 0.8)), C(214, 100, 70))
		local ringCf = CFrame.new(gpos) * CFrame.Angles(0, 0, rad(90)) * CFrame.Angles(rad(22), 0, 0)
		K.torus("GasRing", ringCf, 1.35, 0.14, 18, C(255, 226, 180))
		K.torus("GasRing2", ringCf, 1.12, 0.08, 16, C(214, 176, 130))
		-- луна в кратерах
		local mpos = gp(-4.4, 1.8, -0.9)
		K.ball("Moon", 0.95, CFrame.new(mpos), C(196, 196, 212))
		for k = 0, 2 do
			local d = V3(math.cos(k * 2.1), 0.3 + k * 0.2, math.sin(k * 2.1) + 0.8).Unit
			K.egg("Crater", 0.3, 0.3, 0.1, CFrame.lookAt(mpos + d * 0.46 * s, mpos + d * 2 * s), C(150, 150, 170))
		end
		-- ледяная планета с шапкой и атмосферой
		local ipos = gp(1.2, 4.9, 1.0)
		K.ball("IcePlanet", 1.15, CFrame.new(ipos), C(120, 192, 255))
		K.egg("IceCap", 0.7, 0.3, 0.7, CFrame.new(ipos + K.v(0, 0.45, 0)), C(245, 250, 255))
		local atm = K.ball("IceAtmo", 1.4, CFrame.new(ipos), C(160, 230, 255), NEON)
		atm.Transparency = 0.8
		-- комета с хвостом
		local cpos = gp(-2.6, -4.6, 1.2)
		K.ball("CometHead", 0.5, CFrame.new(cpos), C(255, 255, 255), NEON)
		local ch = K.ball("CometGlow", 0.85, CFrame.new(cpos), C(170, 230, 255), NEON)
		ch.Transparency = 0.6
		local ta = att(bar, CFrame.new(cpos))
		local tb = att(bar, CFrame.new(cpos + (V3(0, -1, 0.3) + V3(side * 0.6, 0, 0)).Unit * 3.6 * s))
		beam(ta, tb, { tex = TX.softBar, color = seqC(C(255, 255, 255), C(120, 200, 255)), w0 = 0.7 * s, w1 = 0.06 * s,
			alpha = seqN(0.1, 1), le = 1, tspeed = 1.2 })
		-- ЭФФЕКТЫ ДИСКА: бегущие кольца по кромке и посередине (в плоскости
		-- диска: кольцо лежит в X и Z своей рамы, поворот на 90° вокруг Z
		-- кладёт его в YZ рамы G), сияние ядра, звёздная пыль из центра,
		-- вспышки звёзд по диску
		local ringCf = G * CFrame.Angles(0, 0, rad(90))
		ring(bar, ringCf, 4.9 * s, { tex = TX.energy, color = seqC(C(186, 150, 255), C(120, 200, 255)), w = 0.5 * s, tspeed = 1.4 })
		ring(bar, ringCf, 3.1 * s, { tex = TX.lightning, color = seqC(C(255, 190, 240)), w = 0.35 * s, tspeed = -1.8, alpha = seqN(0.35) })
		local ca = att(bar, G * CFrame.new(0.3 * s, 0, 0))
		emit(ca, { tex = TX.shinyCore, color = seqC(C(255, 240, 210), C(210, 170, 255)), size = seqN(3.6 * s, 2.2 * s),
			alpha = seqN(0.35, 1), rate = 3, speed = 0, life = 1.2, le = 1, orient = Enum.ParticleOrientation.FacingCamera })
		emit(ca, { tex = TX.star4, color = seqC(C(255, 250, 230), C(150, 200, 255)), size = seqN(0.7 * s, 0),
			rate = 14, speed = 2.2, life = 1.4, le = 1, spread = 180, accel = V3() })
		emit(att(bar, G * CFrame.new(0.4 * s, 2.4 * s, -1.2 * s)), { tex = TX.twinkle, color = seqC(C(255, 255, 255)),
			size = seqN(1.4 * s, 0), rate = 5, speed = 0, life = 0.7, le = 1, squash = seqN(-0.5, 0.5) })
		emit(att(bar, G * CFrame.new(0.4 * s, -2.0 * s, 2.2 * s)), { tex = TX.twinkle, color = seqC(C(200, 220, 255)),
			size = seqN(1.2 * s, 0), rate = 4, speed = 0, life = 0.8, le = 1, squash = seqN(-0.5, 0.5) })
	end
	-- поток звёзд по грифу от галактики к галактике
	local sa = att(bar, CFrame.new(-6.4 * s, 0, 0))
	local sb = att(bar, CFrame.new(6.4 * s, 0, 0))
	beam(sa, sb, { tex = TX.energy, color = seqC(C(186, 140, 255), C(120, 200, 255)), w0 = 0.9 * s, w1 = 0.9 * s,
		alpha = seqN(0.45), le = 1, tspeed = 2.4, c0 = 1.2 * s, c1 = -1.2 * s })
	emit(att(bar, CFrame.new()), { tex = TX.starCartoon, color = seqC(C(226, 226, 255)), size = seqN(1.0 * s, 0),
		rate = 18, speed = 1.4, life = 1.6, le = 1, spread = 90 })
	emit(att(bar, CFrame.new(0, 0.6 * s, 0)), { tex = TX.twinkle, color = seqC(C(206, 170, 255)),
		size = seqN(1.6 * s, 0), rate = 10, speed = 0.8, life = 1.1, le = 1, squash = seqN(-0.6, 0.6) })
	emit(att(bar, CFrame.new(0, -0.6 * s, 0)), { tex = TX.smoke, color = seqC(C(96, 70, 160)),
		size = seqN(2.4 * s, 5.4 * s), alpha = seqN(0.72, 1), rate = 5, speed = 1, life = 2.2, le = 0.4 })
	lamp(bar, C(186, 140, 255), 24, 1.4)
	-- ТЁМНОЕ (27 сентября 2026; владелец: «на гриф с галактиками — какие-то
	-- чёрные спецэффекты, чтобы не светилась, как всё остальное»): у каждого
	-- диска клубится чёрный дым с фиолетовой каймой, летят тёмные крупинки,
	-- медленно крутится тёмная воронка; вдоль грифа стелется чёрная дымка
	for side = -1, 1, 2 do
		local da = att(bar, CFrame.new(side * 7.5 * s, 0, 0))
		emit(da, { tex = TX.smoke, color = seqC(C(8, 6, 16), C(46, 24, 80)), size = seqN(2.2 * s, 4.2 * s),
			alpha = seqN(0.25, 1), rate = 12, speed = 0.7, life = 1.8, le = 0, spread = 180, accel = V3(0, 0.4, 0) })
		emit(da, { tex = TX.star4, color = seqC(C(20, 14, 34)), size = seqN(0.5 * s, 0),
			alpha = seqN(0, 1), rate = 10, speed = 2.2, life = 1.0, le = 0, spread = 180 })
		emit(da, { tex = TX.cloudSoft, color = seqC(C(4, 2, 10), C(60, 30, 110)), size = seqN(4.6 * s, 3.2 * s),
			alpha = seqN(0.35, 1), rate = 3, speed = 0, life = 2.4, le = 0, spread = 0 })
	end
	emit(att(bar, CFrame.new()), { tex = TX.smoke, color = seqC(C(10, 8, 18)), size = seqN(1.0 * s, 2.0 * s),
		alpha = seqN(0.4, 1), rate = 8, speed = 0.4, life = 1.4, le = 0, spread = 180 })
end

----------------------------------------------------------------
-- ПРЕДМЕТЫ (не грифы). Хват — кисти на ±2.2 от центра предмета.
----------------------------------------------------------------

-- обмотка рукояти: сердцевина, косые витки, латунные кольца по краям
local function gripWrap(K, x, len, d, core, wrap, ringCol)
	K.cyl("GripCore", len, d, K.at(x, 0, 0), core)
	local n = math.floor(len / 0.2)
	for k = 0, n - 1 do
		local xx = x - len / 2 + (k + 0.5) * len / n
		K.cyl("GripWrap", 0.12, d + 0.08, K.at(xx, 0, 0) * CFrame.Angles(0, 0, rad(18)), wrap)
	end
	if ringCol then
		K.cyl("GripRing", 0.14, d + 0.16, K.at(x - len / 2, 0, 0), ringCol)
		K.cyl("GripRing", 0.14, d + 0.16, K.at(x + len / 2, 0, 0), ringCol)
	end
end

----------------------------------------------------------------
-- 4 · ЗОЛОТАЯ ЛОПАТА — черенок с D-ручкой, латунная муфта, золотой
-- штык с упорами под ногу, эмблема-семечко, ком земли с ростком
----------------------------------------------------------------
local function buildShovel(m, s)
	local K = kit(m, s)
	local WOODS, WOODS_D, WOODS_L = C(164, 104, 56), C(112, 70, 36), C(196, 138, 84)
	local GOLDS, GOLDS_D, GOLDS_L = C(255, 204, 64), C(212, 148, 30), C(255, 238, 156)
	local LEATH, LEATH_D = C(128, 74, 42), C(90, 50, 28)
	local DIRT, DIRT_D, DIRT_L = C(116, 80, 52), C(82, 56, 36), C(150, 108, 72)
	local SPROUT, SPROUT_L = C(96, 204, 78), C(160, 236, 120)
	local bar = K.cyl("Bar", 9.3, 0.52, K.at(-1.05, 0, 0), WOODS)
	for k = 0, 3 do
		local a = k / 4 * PI * 2 + 0.4
		K.seg("Grain", K.v(-5.5, math.cos(a) * 0.255, math.sin(a) * 0.255), K.v(3.3, math.cos(a + 0.2) * 0.255, math.sin(a + 0.2) * 0.255), 0.05, WOODS_D)
	end
	for k = -1, 1, 2 do
		gripWrap(K, k * 2.2, 1.5, 0.6, LEATH, LEATH_D, GOLDS_D)
	end
	-- D-ручка
	K.cyl("EndCollar", 0.34, 0.64, K.at(-5.6, 0, 0), GOLDS_D)
	for e = -1, 1, 2 do
		K.seg("DArm", K.v(-5.65, e * 0.12, 0), K.v(-6.75, e * 0.95, 0), 0.36, WOODS)
		K.ball("DJoint", 0.44, K.at(-6.8, e * 1.0, 0), GOLDS_D)
	end
	K.seg("DBar", K.v(-6.85, -1.0, 0), K.v(-6.85, 1.0, 0), 0.44, WOODS_L)
	for k = 0, 5 do
		K.cyl("DWrap", 0.12, 0.5, K.at(-6.85, -0.62 + k * 0.25, 0) * CFrame.Angles(0, 0, rad(90 + 18)), LEATH)
	end
	-- муфта-втулка
	K.cyl("Ferrule", 0.3, 0.62, K.at(3.35, 0, 0), GOLDS_D)
	K.cyl("Ferrule", 0.5, 0.72, K.at(3.75, 0, 0), GOLDS)
	K.cyl("Ferrule", 0.34, 0.84, K.at(4.15, 0, 0), GOLDS_D)
	for e = -1, 1, 2 do
		K.ball("FerruleRivet", 0.16, K.at(3.75, 0, e * 0.36), GOLDS_L)
	end
	-- штык в плоскости XY (лицом к зрителю): прямоугольник + скруглённый
	-- носик, выпуклое ребро, двойная кромка (наружная и гравированная)
	local BS = 1.3
	local X0 = 4.3
	local W = 1.55 * BS
	local LB = 2.35 * BS -- от муфты до центра носика
	local EX = 1.45 * BS -- полуось носика по X
	local function outline(k)
		-- точки контура штыка: t 0..1 по кругу от нижнего угла к верхнему
		local pts = {}
		for i = 0, 20 do
			local t = i / 20
			local x, y
			if t < 0.12 then
				x, y = X0 + LB * (t / 0.12), -W
			elseif t > 0.88 then
				x, y = X0 + LB * (1 - (t - 0.88) / 0.12), W
			else
				local b = -PI / 2 + (t - 0.12) / 0.76 * PI
				x, y = X0 + LB + EX * math.cos(b), W * math.sin(b)
			end
			pts[#pts + 1] = V3(X0 + (x - X0) * k + (1 - k) * 0.35, y * k, 0)
		end
		return pts
	end
	K.box("Blade", LB, W * 2, 0.16, K.at(X0 + LB / 2, 0, 0), GOLDS)
	K.egg("BladeTip", EX * 2, W * 2, 0.24, K.at(X0 + LB, 0, 0), GOLDS)
	K.box("Socket", 0.6, 1.0, 0.42, K.at(X0 + 0.05, 0, 0), GOLDS_D)
	for e = -1, 1, 2 do
		K.box("Tread", 0.38, W - 0.35, 0.56, K.at(X0 + 0.12, e * (W / 2 + 0.3), 0), GOLDS_D)
		K.box("TreadTop", 0.42, W - 0.4, 0.08, K.at(X0 + 0.12, e * (W / 2 + 0.3), 0.3), GOLDS_L)
	end
	local rim = {}
	for _, q in ipairs(outline(1)) do
		rim[#rim + 1] = K.v(q.X, q.Y, 0)
	end
	K.tube("BladeRim", rim, 0.22, 0.22, GOLDS_D)
	for f = -1, 1, 2 do
		local inner = {}
		for _, q in ipairs(outline(0.8)) do
			inner[#inner + 1] = K.v(q.X, q.Y, f * 0.13)
		end
		K.tube("BladeEngrave", inner, 0.07, 0.07, GOLDS_L)
	end
	K.seg("Spine", K.v(X0 + 0.2, 0, 0), K.v(X0 + LB + 0.2, 0, 0), 0.32, GOLDS_D)
	K.coneAB("SpineTip", K.v(X0 + LB + 0.15, 0, 0), K.v(X0 + LB + EX * 0.55, 0, 0), 0.32, GOLDS_D)
	-- самоцвет на муфте
	for f = -1, 1, 2 do
		K.cylZ("SocketBezel", 0.12, 0.5, K.at(X0 + 0.05, 0, f * 0.22), GOLDS_L)
		K.egg("SocketGem", 0.34, 0.34, 0.16, K.at(X0 + 0.05, 0, f * 0.3), C(70, 210, 120), NEON)
	end
	-- эмблема-семечко на обеих гранях
	for f = -1, 1, 2 do
		local ez = f * 0.17
		local ecf = K.at(X0 + LB * 0.62, 0.0, ez) * CFrame.Angles(0, (f > 0) and 0 or PI, 0)
		K.torus("EmblemRing", ecf * CFrame.Angles(0, rad(90), 0), 0.78, 0.11, 20, GOLDS_L)
		K.cylZ("EmblemDisc", 0.06, 1.4, ecf * CFrame.new(0, 0, -0.02 * s), C(236, 174, 40))
		K.egg("EmblemSeed", 0.5, 0.74, 0.14, ecf * CFrame.new(0, -0.14 * s, 0.03 * s), C(120, 230, 90), NEON)
		K.egg("EmblemLeaf", 0.44, 0.24, 0.12, ecf * CFrame.new(0.2 * s, 0.33 * s, 0.03 * s) * CFrame.Angles(0, 0, rad(30)), SPROUT)
		K.egg("EmblemLeaf", 0.44, 0.24, 0.12, ecf * CFrame.new(-0.2 * s, 0.33 * s, 0.03 * s) * CFrame.Angles(0, 0, rad(-30)), SPROUT)
		K.sparkle("BladeGlint", K.at(X0 + LB + 0.6, -W * 0.5, f * 0.22), 0.7, 0.09, C(255, 255, 230))
	end
	-- ком земли на носике и росток
	local tipX = X0 + LB + EX
	local clods = { { -0.55, 0.45, 0.2, 0.75 }, { -0.25, -0.2, -0.18, 0.66 }, { -0.8, -0.55, 0.18, 0.56 }, { -0.1, 0.3, 0.14, 0.5 }, { -0.45, 0.0, -0.26, 0.62 }, { -0.95, 0.2, -0.2, 0.46 } }
	for i, c in ipairs(clods) do
		K.egg("Dirt", c[4], c[4] * 0.8, c[4] * 0.9, K.at(tipX + c[1], c[2], c[3]), (i % 2 == 0) and DIRT_D or DIRT)
	end
	K.egg("DirtCrumb", 0.24, 0.18, 0.24, K.at(tipX - 0.05, -0.62, 0.22), DIRT_L)
	K.egg("DirtCrumb", 0.2, 0.16, 0.2, K.at(tipX - 1.2, 0.55, -0.24), DIRT_L)
	local sr = K.v(tipX - 0.5, 0.75, 0.2)
	local st = sr + K.v(0.4, 1.35, 0.1)
	K.tube("Sprout", { sr, sr + K.v(0.06, 0.7, 0.05), st }, 0.16, 0.12, SPROUT)
	K.leaf("SproutLeaf", st, V3(0.9, 0.5, 0.25).Unit, 1.0, 0.56, SPROUT, SPROUT_L)
	K.leaf("SproutLeaf", st, V3(-0.8, 0.55, 0.35).Unit, 0.85, 0.48, SPROUT_L, SPROUT)
	emit(att(bar, CFrame.new(9.0 * s + 1.05 * s, 0, 0)), { tex = TX.residue, color = seqC(C(130, 92, 60)), size = seqN(0.35 * s, 0.2 * s),
		rate = 8, speed = 0.8, life = 1.2, le = 0.2, accel = V3(0, -6, 0), spread = 60 })
	emit(att(bar, CFrame.new(6.8 * s + 1.05 * s, 0, 0)), { tex = TX.star, color = seqC(C(255, 236, 140)), size = seqN(0.6 * s, 0),
		rate = 12, speed = 1.4, life = 1.2, le = 1, spread = 180 })
	emit(att(bar, CFrame.new(6.8 * s + 1.05 * s, 0, 0)), { tex = TX.twinkle, color = seqC(C(255, 250, 210)), size = seqN(1.4 * s, 0),
		rate = 4, speed = 0.3, life = 0.9, le = 1, squash = seqN(-0.5, 0.5) })
	lamp(bar, C(255, 214, 110), 16, 0.9)
end

----------------------------------------------------------------
-- 12 · ТОТЕМ — лежачий резной столб: медведь, сова, лягушка, на торце
-- голова орла с поднятыми крыльями, на другом — колпак с перьями
----------------------------------------------------------------
local function buildTotem(m, s)
	local K = kit(m, s)
	local WOODT, WOODT_D, WOODT_L = C(178, 118, 68), C(122, 78, 44), C(210, 154, 100)
	local RED, TEAL, YEL, BLK, WHT = C(222, 62, 52), C(40, 184, 176), C(255, 204, 64), C(34, 30, 36), C(250, 246, 236)
	local GRN, BLU = C(96, 196, 90), C(70, 130, 220)
	local R = 1.1
	local bar = K.cyl("Bar", 12.2, R * 2, K.at(-0.2, 0, 0), WOODT)
	local function onPole(x, y, lift)
		local z = math.sqrt(math.max(0.05, R * R - y * y))
		local n = V3(0, y, z).Unit
		return K.v(x, y, z) + n * (lift or 0) * s, n
	end
	-- три лица: медведь (бирюза), сова (красный), лягушка (жёлтый)
	local heads = { { x = -4.3, col = TEAL, kind = "bear" }, { x = 0, col = RED, kind = "owl" }, { x = 4.3, col = YEL, kind = "frog" } }
	for _, h in ipairs(heads) do
		K.cyl("Head", 2.9, R * 2 + 0.24, K.at(h.x, 0, 0), h.col)
		K.cyl("HeadTrim", 0.16, R * 2 + 0.36, K.at(h.x - 1.4, 0, 0), BLK)
		K.cyl("HeadTrim", 0.16, R * 2 + 0.36, K.at(h.x + 1.4, 0, 0), BLK)
		local RR = R + 0.12
		local function onHead(x, y, lift)
			local z = math.sqrt(math.max(0.05, RR * RR - y * y))
			local n = V3(0, y, z).Unit
			return K.v(h.x + x, y, z) + n * (lift or 0) * s, n
		end
		local function feat(name, x, y, sx, sy, th, col, lift, roll, mat)
			local p, n = onHead(x, y, lift or 0)
			local cf = CFrame.fromMatrix(p, V3(1, 0, 0), V3(0, n.Z, -n.Y)) * CFrame.Angles(0, 0, roll or 0)
			return K.egg(name, sx, sy, th, cf, col, mat)
		end
		if h.kind == "owl" then
			for e = -1, 1, 2 do
				feat("EyeRing", e * 0.5, 0.25, 0.95, 0.95, 0.16, YEL, 0.02)
				feat("EyeWhite", e * 0.5, 0.25, 0.7, 0.7, 0.18, WHT, 0.06)
				feat("Pupil", e * 0.46, 0.22, 0.34, 0.38, 0.14, BLK, 0.13)
				feat("Glint", e * 0.4, 0.33, 0.1, 0.1, 0.1, WHT, 0.18, 0, NEON)
				feat("Brow", e * 0.52, 0.82, 0.95, 0.24, 0.16, BLK, 0.04, rad(e * -22))
				feat("Feather", e * 1.05, -0.35, 0.3, 0.7, 0.14, YEL, 0.03, rad(e * 25))
			end
			local bp, bn = onHead(0, -0.3, 0.2)
			K.coneAB("Beak", bp + K.v(0, 0.15, 0), bp + K.v(0, -0.35, 0) + bn * 0.45 * s, 0.4, YEL)
			feat("Chest", 0, -0.72, 0.9, 0.35, 0.12, WHT, 0.03)
		elseif h.kind == "bear" then
			for e = -1, 1, 2 do
				feat("EyeRim", e * 0.5, 0.3, 0.72, 0.56, 0.14, BLK, 0.02)
				feat("EyeWhite", e * 0.5, 0.3, 0.56, 0.42, 0.16, WHT, 0.05)
				feat("Pupil", e * 0.46, 0.3, 0.22, 0.28, 0.12, BLK, 0.1)
				feat("Brow", e * 0.52, 0.72, 0.8, 0.2, 0.14, RED, 0.04, rad(e * 15))
				feat("Cheek", e * 0.85, -0.2, 0.36, 0.36, 0.1, RED, 0.02)
				-- уши сверху
				local ep = K.v(h.x + e * 0.75, R + 0.12, 0.1)
				K.egg("Ear", 0.6, 0.56, 0.4, CFrame.new(ep), h.col)
				K.egg("EarIn", 0.34, 0.3, 0.3, CFrame.new(ep + K.v(0, 0.02, 0.12)), RED)
			end
			feat("Muzzle", 0, -0.3, 0.95, 0.62, 0.3, WOODT_L, 0.05)
			feat("Nose", 0, -0.12, 0.4, 0.28, 0.2, BLK, 0.22)
			feat("Mouth", 0, -0.68, 0.8, 0.26, 0.14, BLK, 0.06)
			for k = -1, 1, 2 do
				feat("Fang", k * 0.2, -0.6, 0.12, 0.2, 0.1, WHT, 0.12)
			end
		else -- frog
			for e = -1, 1, 2 do
				local ep = K.v(h.x + e * 0.55, R + 0.22, 0.35)
				K.egg("FrogEye", 0.66, 0.62, 0.6, CFrame.new(ep), GRN)
				K.egg("FrogEyeW", 0.46, 0.44, 0.3, CFrame.new(ep + K.v(0, 0.02, 0.22)), WHT)
				K.egg("FrogPupil", 0.18, 0.28, 0.12, CFrame.new(ep + K.v(0, 0.02, 0.35)), BLK)
				feat("Nostril", e * 0.15, 0.25, 0.1, 0.1, 0.08, BLK, 0.03)
				feat("Spot", e * 0.95, 0.35, 0.3, 0.3, 0.1, GRN, 0.02)
			end
			local mouth = {}
			for k = 0, 8 do
				local t = -1 + k / 4
				mouth[#mouth + 1] = onHead(t * 0.95, -0.25 - 0.25 * (1 - t * t), 0.03)
			end
			K.tube("FrogMouth", mouth, 0.1, 0.1, BLK)
			feat("Tongue", 0.1, -0.62, 0.36, 0.5, 0.12, RED, 0.04)
		end
	end
	-- резные пояса-хваты на ±2.2 с плетёной обмоткой
	for k = -1, 1, 2 do
		K.cyl("Band", 1.2, R * 2 - 0.1, K.at(k * 2.15, 0, 0), WOODT_D)
		for j = 0, 4 do
			K.cyl("BandWrap", 0.12, R * 2 + 0.04, K.at(k * 2.15 - 0.48 + j * 0.24, 0, 0) * CFrame.Angles(0, 0, rad(12)), (j % 2 == 0) and C(214, 170, 110) or RED)
		end
	end
	-- колпак на −X с перьями на шнурках
	K.cyl("Cap", 0.36, R * 2 + 0.3, K.at(-6.4, 0, 0), BLK)
	K.egg("CapDome", 1.0, R * 2 + 0.1, R * 2 + 0.1, K.at(-6.6, 0, 0), WOODT_D)
	for k = 0, 2 do
		local z = (k - 1) * 0.55
		local a = K.v(-6.5, -0.6, z + 0.6)
		local b = K.v(-6.8 - k * 0.1, -1.7, z + 0.9)
		K.seg("Cord", a, b, 0.06, C(90, 60, 40))
		K.ball("Bead", 0.2, CFrame.new(b), (k % 2 == 0) and TEAL or RED)
		local fcf = CFrame.lookAt(b + K.v(0, -0.55, 0), b + K.v(0, -1.1, 0.05))
		K.egg("Feather", 0.3, 0.08, 1.1, fcf, WHT)
		K.egg("FeatherTip", 0.32, 0.09, 0.36, fcf * CFrame.new(0, 0, -0.42 * s), (k % 2 == 0) and RED or BLU)
	end
	-- голова орла на +X и поднятые крылья
	local ex = 6.75
	K.cyl("NeckRing", 0.5, R * 2 + 0.3, K.at(5.95, 0, 0), BLK)
	K.egg("EagleHead", 2.4, 2.35, 2.3, K.at(ex, 0.45, 0), WHT)
	K.egg("EagleCrown", 2.0, 1.0, 2.0, K.at(ex, 1.35, -0.1), TEAL)
	for k = 0, 4 do
		local a = rad(-50 + k * 25)
		K.egg("CrestFeather", 0.36, 1.2, 0.24, K.at(ex - 0.2 + math.sin(a) * 0.7, 1.9 + math.cos(a) * 0.3, -0.35) * CFrame.Angles(0, 0, -a), (k % 2 == 0) and RED or YEL)
	end
	K.egg("BeakTop", 0.9, 0.7, 1.35, K.at(ex, 0.3, 1.2), YEL)
	K.coneAB("BeakHook", K.v(ex, 0.25, 1.7), K.v(ex, -0.45, 2.02), 0.46, YEL)
	K.egg("BeakLine", 0.95, 0.08, 1.1, K.at(ex, 0.18, 1.25), C(200, 140, 30))
	for e = -1, 1, 2 do
		K.egg("EagleEyeRim", 0.66, 0.56, 0.24, K.at(ex + e * 0.6, 0.78, 0.9) * CFrame.Angles(0, rad(e * 32), 0), BLK)
		K.egg("EagleEye", 0.5, 0.42, 0.24, K.at(ex + e * 0.62, 0.78, 0.96) * CFrame.Angles(0, rad(e * 32), 0), WHT)
		K.egg("EaglePupil", 0.22, 0.26, 0.2, K.at(ex + e * 0.62, 0.76, 1.06) * CFrame.Angles(0, rad(e * 32), 0), BLK)
		K.egg("EagleBrow", 0.7, 0.2, 0.2, K.at(ex + e * 0.58, 1.08, 0.92) * CFrame.Angles(0, rad(e * 32), rad(e * -18)), RED)
	end
	for w = -1, 1, 2 do
		for f = 0, 4 do
			local len = 2.3 + f * 0.42
			local ang = rad(w * (10 + f * 12))
			local root = K.v(ex - 0.3 + w * 0.35, 1.2, -0.55)
			local dir = V3(math.sin(ang), math.cos(ang), -0.15).Unit
			local tip = root + dir * len * s
			K.rod("WingFeather", root, root + dir * len * 0.56 * s, 0.66, 0.2, (f % 2 == 0) and WOODT_L or WOODT, nil, rad(90))
			K.rod("WingTip", root + dir * len * 0.62 * s, tip, 0.62, 0.2, (f % 2 == 0) and RED or TEAL, nil, rad(90))
			K.rod("WingBand", root + dir * len * 0.53 * s, root + dir * len * 0.65 * s, 0.72, 0.26, BLK, nil, rad(90))
			K.ball("WingDot", 0.2, CFrame.new(root + dir * len * 0.82 * s + V3(0, 0, 0.13 * s)), WHT)
		end
	end
	emit(att(bar, CFrame.new(0.2 * s, 1.4 * s, 0)), { tex = TX.twinkle, color = seqC(C(220, 255, 150)), size = seqN(0.8 * s, 0),
		rate = 10, speed = 0.8, life = 1.4, le = 1, spread = 180, squash = seqN(-0.5, 0.5) })
	emit(att(bar, CFrame.new(0.2 * s, 2.0 * s, 0)), { tex = TX.leaf, color = seqC(C(110, 200, 90)), size = seqN(0.7 * s, 0.4 * s),
		alpha = seqN(0.05, 1), rate = 4, speed = 1.2, life = 2, le = 0.2, accel = V3(0.4, -1.4, 0), spread = 90 })
	emit(att(bar, CFrame.new((ex + 0.2) * s, 2.6 * s, 0)), { tex = TX.feather, color = seqC(C(255, 250, 240)), size = seqN(0.8 * s, 0.5 * s),
		alpha = seqN(0.1, 1), rate = 2, speed = 1, life = 2.2, le = 0.2, accel = V3(0, -1, 0), spread = 80 })
end

----------------------------------------------------------------
-- 18 · МОЛОТ — ПЕРЕДЕЛАН: боевой молот с бойком-«подушкой»: скруглённый
-- брусок, золотые пояса и обода, светящиеся руны на бойках, самоцвет
-- в оправе, клюв-шип сзади, лангеты с заклёпками, кожаные хваты, навершие
----------------------------------------------------------------
local function buildHammer(m, s)
	local K = kit(m, s)
	local HEAD, HEAD_D, HEAD_L = C(82, 92, 118), C(52, 58, 76), C(150, 162, 188)
	local GOLDH, GOLDH_D, GOLDH_L = C(255, 202, 72), C(202, 140, 40), C(255, 236, 160)
	local WOODH, WOODH_D = C(158, 102, 60), C(110, 70, 40)
	local LEATH, LEATH_D = C(104, 62, 42), C(70, 40, 28)
	local RUNE = C(255, 140, 48)
	local bar = K.cyl("Bar", 11.2, 0.56, K.at(-0.9, 0, 0), WOODH)
	for k = 0, 3 do
		local a = k / 4 * PI * 2 + 0.3
		K.seg("Grain", K.v(-6.3, math.cos(a) * 0.275, math.sin(a) * 0.275), K.v(4.4, math.cos(a + 0.15) * 0.275, math.sin(a + 0.15) * 0.275), 0.05, WOODH_D)
	end
	for k = -1, 1, 2 do
		gripWrap(K, k * 2.2, 1.6, 0.64, LEATH, LEATH_D, GOLDH_D)
	end
	-- навершие с самоцветом и кожаной кисточкой
	K.cyl("PommelCollar", 0.3, 0.8, K.at(-6.45, 0, 0), GOLDH_D)
	K.ball("Pommel", 1.0, K.at(-6.95, 0, 0), GOLDH)
	for k = 0, 5 do
		local a = k / 6 * PI * 2
		K.ball("PommelStud", 0.2, K.at(-6.95, math.cos(a) * 0.46, math.sin(a) * 0.46), GOLDH_D)
	end
	K.egg("PommelGem", 0.3, 0.46, 0.46, K.at(-7.45, 0, 0), C(80, 170, 255), NEON)
	K.seg("Lanyard", K.v(-6.7, -0.4, 0), K.v(-7.0, -1.5, 0.2), 0.08, LEATH_D)
	K.egg("LanyardTassel", 0.3, 0.7, 0.3, K.at(-7.05, -1.85, 0.22), RUNE:Lerp(C(150, 60, 30), 0.4))
	-- лангеты вниз по рукояти
	for e = -1, 1, 2 do
		K.box("Langet", 1.5, 0.3, 0.07, K.at(4.0, 0, e * 0.285), HEAD_D)
		for j = 0, 1 do
			K.ball("LangetRivet", 0.14, K.at(3.55 + j * 0.8, 0, e * 0.33), GOLDH_L)
		end
	end
	K.cyl("Collar", 0.35, 0.82, K.at(4.62, 0, 0), GOLDH)
	-- боёк: скруглённый брусок (ступенька в сотые, чтобы верхушки не совпали)
	local hx = 5.95
	K.box("Head", 2.4, 3.6, 1.8, K.at(hx, 0, 0), HEAD)
	K.box("Head", 1.8, 3.56, 2.4, K.at(hx, 0, 0), HEAD)
	for e = -1, 1, 2 do
		for f = -1, 1, 2 do
			K.cylY("HeadEdge", 3.52, 0.6, K.at(hx + e * 0.9, 0, f * 0.9), HEAD)
		end
	end
	-- пояса по бойку
	for _, y in ipairs({ -1.15, 1.15 }) do
		K.box("Band", 2.52, 0.32, 1.92, K.at(hx, y, 0), GOLDH)
		K.box("Band", 1.92, 0.3, 2.52, K.at(hx, y, 0), GOLDH)
		for e = -1, 1, 2 do
			for f = -1, 1, 2 do
				K.cylY("BandEdge", 0.28, 0.72, K.at(hx + e * 0.9, y, f * 0.9), GOLDH)
			end
		end
		for e = -1, 1, 2 do
			K.ball("BandRivet", 0.16, K.at(hx + e * 0.6, y, 1.27), GOLDH_L)
			K.ball("BandRivet", 0.16, K.at(hx + e * 0.6, y, -1.27), GOLDH_L)
		end
	end
	-- бойки сверху и снизу с рунами
	for f = -1, 1, 2 do
		K.cylY("Face", 0.5, 2.7, K.at(hx, f * 2.0, 0), HEAD_L)
		K.cylY("FaceRim", 0.16, 2.92, K.at(hx, f * 1.78, 0), GOLDH_D)
		K.cylY("FaceRune", 0.14, 1.6, K.at(hx, f * 2.28, 0), RUNE, NEON)
		K.cylY("FaceRuneIn", 0.2, 1.1, K.at(hx, f * 2.31, 0), HEAD_D)
		for k = 0, 2 do
			local a = k / 3 * PI * 2
			K.box("RuneStroke", 0.12, 0.08 + k * 0.012, 0.9, K.at(hx, f * (2.47 + k * 0.006), 0) * CFrame.Angles(0, a, 0), RUNE, NEON)
		end
	end
	-- самоцвет в оправе и руны на лицевой и тыльной гранях
	for f = -1, 1, 2 do
		local zf = f * 1.2
		K.cylZ("Bezel", 0.24, 1.25, K.at(hx, 0, zf), GOLDH)
		K.egg("Gem", 0.82, 0.82, 0.44, K.at(hx, 0, zf + f * 0.14), C(232, 44, 70))
		K.egg("GemGlint", 0.2, 0.2, 0.1, K.at(hx - 0.18, 0.2, zf + f * 0.34), C(255, 230, 240), NEON)
		for _, y in ipairs({ 0.72, -0.72 }) do
			K.box("Glyph", 0.12, 0.46, 0.08, K.at(hx - 0.42, y, zf + f * 0.03), RUNE, NEON)
			K.box("Glyph", 0.46, 0.12, 0.08, K.at(hx - 0.1, y + 0.17, zf + f * 0.03), RUNE, NEON)
			K.box("Glyph", 0.12, 0.46, 0.08, K.at(hx + 0.2, y, zf + f * 0.03) * CFrame.Angles(0, 0, rad(25)), RUNE, NEON)
			K.box("Glyph", 0.3, 0.12, 0.08, K.at(hx + 0.45, y - 0.15, zf + f * 0.03) * CFrame.Angles(0, 0, rad(-30)), RUNE, NEON)
		end
	end
	-- клюв-шип сзади бойка
	K.cyl("SpikeCollar", 0.3, 1.2, K.at(hx + 1.3, 0, 0), GOLDH)
	K.coneAB("Spike", K.v(hx + 1.35, 0, 0), K.v(hx + 3.0, 0.25, 0), 1.0, HEAD_L)
	K.coneAB("SpikeEdge", K.v(hx + 1.4, 0, 0), K.v(hx + 2.6, 0.2, 0), 0.5, GOLDH_D)
	emit(att(bar, CFrame.new((hx + 0.9) * s, 0, 0)), { tex = TX.ember, color = seqC(C(255, 190, 80), C(255, 110, 40)),
		size = seqN(0.45 * s, 0), rate = 12, speed = 1.8, life = 1.1, le = 1, accel = V3(0, 2, 0), spread = 180 })
	emit(att(bar, CFrame.new((hx + 0.9) * s, 2.4 * s, 0)), { tex = TX.fbFireSparks, color = seqC(C(255, 200, 110)),
		size = seqN(0.8 * s, 0), rate = 6, speed = 1.4, life = 0.8, le = 1, spread = 60 })
	emit(att(bar, CFrame.new((hx + 0.9) * s, 0, 0)), { tex = TX.smoke, color = seqC(C(120, 116, 120)),
		size = seqN(1.2 * s, 2.6 * s), alpha = seqN(0.7, 1), rate = 3, speed = 0.6, life = 1.6, le = 0.1 })
	lamp(bar, RUNE, 18, 1.0)
end

----------------------------------------------------------------
-- 24 · ПОСОХ ЦАРЯ ОБЕЗЬЯН — ПЕРЕДЕЛАН: красный лак, золотая спираль-
-- дракон, облачные завитки, пояс-надпись в центре, чёрно-золотые хваты;
-- на концах — многоярусные золотые наконечники с бусами, облачными
-- лепестками, красными кистями и пылающими жемчужинами
----------------------------------------------------------------
local function buildStaff(m, s)
	local K = kit(m, s)
	local RED, RED_D, RED_L = C(214, 42, 40), C(150, 24, 28), C(240, 92, 80)
	local GOLDS, GOLDS_D, GOLDS_L = C(255, 208, 76), C(204, 142, 38), C(255, 238, 164)
	local BLACK = C(38, 30, 30)
	local FLAME, FLAME_L = C(255, 150, 50), C(255, 228, 130)
	local bar = K.cyl("Bar", 13.0, 0.56, CFrame.new(), RED)
	-- золотая спираль по лаку (две ветви, мимо хватов)
	for side = -1, 1, 2 do
		-- золотой дракон обвивает посох и тянется мордой к жемчужине
		local body = {}
		local NB = 26
		for k = 0, NB do
			local t = k / NB
			local a = (side > 0 and 0 or PI) + t * 2.3 * PI * 2 * side
			local lift = math.max(0, t - 0.8) / 0.2
			local r = 0.44 * (1 - lift) + 0.1 * lift
			body[#body + 1] = K.v(side * (3.05 + t * 2.6), math.cos(a) * r * (1 - lift) + lift * 1.35, math.sin(a) * r * (1 - lift) + lift * 0.25)
		end
		for k = 1, #body - 1 do
			local t = (k - 1) / (#body - 2)
			local d = 0.3 - t * 0.08
			if t < 0.1 then
				d = 0.12 + t * 1.8
			end
			K.seg("DragonBody", body[k], body[k + 1], d, C(255, 226, 120), nil, 0.03 * s)
			if k > 1 then
				K.ball("DragonJoint", d, CFrame.new(body[k]), C(255, 226, 120))
			end
			-- брюшные пластины и гребень
			local dir = (body[k + 1] - body[k]).Unit
			local out = (body[k] - V3(body[k].X, 0, 0))
			out = (out.Magnitude > 1e-3) and out.Unit or V3(0, 1, 0)
			if k % 2 == 0 then
				K.coneAB("DragonSpike", body[k] + out * d * 0.4 * s, body[k] + (out * 0.9 - dir * 0.4).Unit * (d * 0.4 + 0.24) * s, 0.12, RED)
			else
				K.egg("DragonScale", 0.22, 0.12, 0.2, CFrame.lookAt(body[k] + out * d * 0.42 * s, body[k] + out * 2 * s), GOLDS_D)
			end
		end
		-- голова
		local hp = body[#body]
		local hd = V3(side, -0.15, 0.35).Unit
		local HF = CFrame.lookAt(hp, hp + hd)
		local function hat(x, y, z)
			return HF * CFrame.new(x * s, y * s, -z * s)
		end
		K.egg("DragonSkull", 0.7, 0.62, 0.78, hat(0, 0.05, 0.2), C(255, 226, 120))
		K.egg("DragonSnout", 0.48, 0.38, 0.7, hat(0, -0.02, 0.66), C(255, 226, 120))
		K.egg("DragonJaw", 0.36, 0.14, 0.5, hat(0, -0.2, 0.52), GOLDS_D)
		K.ball("DragonNose", 0.14, hat(0, 0.1, 0.9), RED_D)
		for e = -1, 1, 2 do
			K.ball("DragonEye", 0.16, hat(e * 0.22, 0.18, 0.38), C(255, 70, 40), NEON)
			K.coneAB("DragonHorn", K.p(hat(e * 0.18, 0.28, 0.05), 0, 0, 0), K.p(hat(e * 0.32, 0.55, -0.45), 0, 0, 0), 0.12, GOLDS_L)
			local w0 = K.p(hat(e * 0.18, -0.02, 0.85), 0, 0, 0)
			local w1 = K.p(hat(e * 0.6, -0.1, 0.7), 0, 0, 0)
			local w2 = K.p(hat(e * 0.8, -0.35, 0.35), 0, 0, 0)
			K.tube("DragonWhisker", { w0, w1, w2 }, 0.05, 0.035, RED)
			K.coneAB("DragonFang", K.p(hat(e * 0.12, -0.12, 0.8), 0, 0, 0), K.p(hat(e * 0.12, -0.3, 0.8), 0, 0, 0), 0.08, C(255, 250, 240))
		end
		for k = 0, 3 do
			K.coneAB("DragonMane", K.p(hat(0, 0.2 - k * 0.05, -0.05 - k * 0.12), 0, 0, 0), K.p(hat((k % 2 == 0) and 0.2 or -0.2, 0.55 - k * 0.08, -0.35 - k * 0.15), 0, 0, 0), 0.18, RED)
		end
		K.helix("GoldCoil", side * 0.95, side * 1.35, 0.3, 0.4, 0.1, GOLDS, nil, 6, side > 0 and PI or 0)
		-- облачные завитки на лицевой и тыльной стороне
		for f = -1, 1, 2 do
			for j = 0, 1 do
				local x0 = side * (3.6 + j * 1.3)
				local pts = {}
				for k = 0, 6 do
					local a = k / 6 * PI * 1.6
					local r = 0.2 * (1 - k / 9)
					local yy = math.cos(a) * r * 0.9
					local xx = math.sin(a) * r * 1.2
					local zz = math.sqrt(math.max(0.01, 0.3 ^ 2 - yy * yy)) * f
					pts[#pts + 1] = K.v(x0 + xx, yy, zz)
				end
				K.tube("CloudCurl", pts, 0.07, 0.05, GOLDS_L)
			end
		end
		-- хват: чёрный шнур и золотые кромки
		gripWrap(K, side * 2.2, 1.55, 0.6, BLACK, C(66, 50, 44), GOLDS)
		-- ступенчатый наконечник
		local function X(v)
			return side * v
		end
		K.cyl("TipCollar", 0.2, 0.8, K.at(X(6.3), 0, 0), GOLDS_D)
		for k = 0, 9 do
			local a = k / 10 * PI * 2
			K.ball("TipBead", 0.18, K.at(X(6.5), math.cos(a) * 0.37, math.sin(a) * 0.37), GOLDS_L)
		end
		K.cyl("TipCap", 1.0, 0.86, K.at(X(7.1), 0, 0), GOLDS)
		K.cyl("TipRing", 0.1, 0.94, K.at(X(6.8), 0, 0), GOLDS_D)
		K.cyl("TipRing", 0.1, 0.94, K.at(X(7.4), 0, 0), GOLDS_D)
		for k = 0, 3 do
			local a = k / 4 * PI * 2 + PI / 4
			local pts = {}
			for j = 0, 4 do
				local t = j / 4
				local aa = a + math.sin(t * PI) * 0.35
				pts[#pts + 1] = K.v(X(6.75 + t * 0.7), math.cos(aa) * 0.45, math.sin(aa) * 0.45)
			end
			K.tube("CapScroll", pts, 0.07, 0.07, GOLDS_L)
		end
		K.cyl("TipFlange", 0.14, 1.26, K.at(X(7.7), 0, 0), GOLDS_D)
		-- облачные лепестки-«жуи» веером из-под фланца
		for k = 0, 3 do
			local a = k / 4 * PI * 2 + PI / 4
			local base = K.v(X(7.6), math.cos(a) * 0.55, math.sin(a) * 0.55)
			local tip = K.v(X(7.1), math.cos(a) * 1.3, math.sin(a) * 1.3)
			local cf = CFrame.lookAt((base + tip) / 2, tip)
			K.egg("RuyiFin", 0.2, 0.62, 1.1, cf, GOLDS)
			K.ball("RuyiCurl", 0.34, CFrame.new(tip), GOLDS_L)
		end
		K.ball("Knob", 0.92, K.at(X(8.1), 0, 0), GOLDS)
		K.torus("KnobBand", K.at(X(8.1), 0, 0), 0.47, 0.1, 16, GOLDS_D)
		-- пылающая жемчужина
		local pp = K.v(X(9.0), 0, 0)
		K.ball("Pearl", 1.0, CFrame.new(pp), C(255, 246, 220), NEON)
		local pg = K.ball("PearlGlow", 1.45, CFrame.new(pp), FLAME_L, NEON)
		pg.Transparency = 0.62
		for k = 0, 4 do
			local a = k / 5 * PI * 2
			local root = pp + K.v(X(-0.1), math.cos(a) * 0.45, math.sin(a) * 0.45)
			local tip = pp + K.v(X(-0.85), math.cos(a + 0.5) * 0.95, math.sin(a + 0.5) * 0.95)
			local fl = K.egg("FlameTongue", 0.3, 0.3, 1.1, CFrame.lookAt((root + tip) / 2, tip), (k % 2 == 0) and FLAME or FLAME_L, NEON)
			fl.Transparency = 0.12
		end
		-- красная кисть на шнуре под наконечником
		local cordTop = K.v(X(6.5), -0.42, 0)
		local bead = K.v(X(6.6), -1.35, 0.05)
		K.seg("TasselCord", cordTop, bead, 0.08, RED_D)
		K.ball("TasselBead", 0.3, CFrame.new(bead), GOLDS)
		K.coneAB("TasselCap", bead + K.v(0, -0.45, 0), bead + K.v(0, -0.1, 0), 0.36, GOLDS_D)
		for k = 0, 6 do
			local a = k / 7 * PI * 2
			local top = bead + K.v(math.cos(a) * 0.08, -0.4, math.sin(a) * 0.08)
			local bot = bead + K.v(math.cos(a) * 0.32, -1.6 - (k % 2) * 0.15, math.sin(a) * 0.32)
			K.seg("TasselStrand", top, bot, 0.09, (k % 2 == 0) and RED or RED_L)
		end
		emit(att(bar, CFrame.new(pp)), { tex = TX.flames, color = seqC(C(255, 226, 120), C(255, 120, 40)),
			size = seqN(1.2 * s, 0.2 * s), alpha = seqN(0.15, 1), rate = 14, speed = 1.4, life = 0.7, le = 1, accel = V3(0, 3, 0), spread = 30 })
		ring(bar, CFrame.new(pp) * CFrame.Angles(0, rad(90), 0), 1.35 * s, { tex = TX.energy, color = seqC(C(255, 214, 120)), w = 0.35 * s, tspeed = 1.8 })
	end
	-- пояс-надпись в центре
	K.cyl("CenterBand", 1.9, 0.7, CFrame.new(), GOLDS)
	for k = -1, 1, 2 do
		K.cyl("CenterRim", 0.14, 0.8, K.at(k * 0.95, 0, 0), GOLDS_D)
	end
	for k = -1, 1 do
		K.box("Plaque", 0.42, 0.42, 0.08, K.at(k * 0.55, 0, 0.35), RED_D)
		K.box("Glyph", 0.06, 0.3, 0.04, K.at(k * 0.55 - 0.08, 0, 0.4), GOLDS_L)
		K.box("Glyph", 0.22, 0.06, 0.04, K.at(k * 0.55 + 0.04, 0.08, 0.4), GOLDS_L)
		K.box("Glyph", 0.18, 0.06, 0.04, K.at(k * 0.55 + 0.04, -0.08, 0.4), GOLDS_L)
		K.box("Plaque", 0.42, 0.42, 0.08, K.at(k * 0.55, 0, -0.35), RED_D)
	end
	emit(att(bar, CFrame.new()), { tex = TX.starCartoon, color = seqC(C(255, 224, 140)), size = seqN(0.9 * s, 0),
		rate = 14, speed = 1.8, life = 1.2, le = 1, spread = 80 })
	emit(att(bar, CFrame.new(0, 0.4 * s, 0)), { tex = TX.ember, color = seqC(C(255, 160, 60)), size = seqN(0.4 * s, 0),
		rate = 10, speed = 2.2, life = 1.0, le = 1, accel = V3(0, 2, 0), spread = 70 })
	lamp(bar, C(255, 214, 120), 20, 1.2)
end

----------------------------------------------------------------
-- ПРЕДМЕТЫ НА ОСНОВЕ CREATOR STORE (шаблоны в GymStyles.StoreItems)
----------------------------------------------------------------

-- 2 · МОРКОВКА — Store 109971250266444: тело постройнее, ярче; кодом —
-- бороздки по коже (лучом по мешу), корешки, бечёвка с бантом на хвате,
-- пышная ботва, комья земли, червячок из норки
local function buildCarrot(m, s)
	local K = kit(m, s)
	local bar = anchorBar(m, s)
	local c = fromStore(m, s, "TPL_CARROT", CFrame.new())
	if not c then
		return
	end
	local ORANGE, ORANGE_D, ORANGE_L = C(255, 138, 40), C(212, 92, 22), C(255, 190, 116)
	local LEAF, LEAF_D, LEAF_L = C(78, 186, 80), C(52, 140, 60), C(146, 226, 118)
	local TWINE, TWINE_D = C(226, 188, 124), C(172, 134, 82)
	local DIRT, DIRT_D = C(118, 82, 54), C(84, 58, 38)
	local body
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Material = SMOOTH
			if d.Name == "Cube" then
				body = d
				d.Size = V3(d.Size.X * 0.74, d.Size.Y, d.Size.Z * 0.74)
				d.Color = ORANGE
			else
				d.Color = LEAF
			end
		end
	end
	local ay, az = body.Position.Y, body.Position.Z
	local function surf(x, a)
		local dir = V3(0, math.cos(a), math.sin(a))
		local o = V3(x * s, ay, az)
		return probe(body, o + dir * 12 * s, o)
	end
	local function tangentFrame(pos, nrm)
		local right = (V3(1, 0, 0) - nrm * nrm.X).Unit
		return CFrame.fromMatrix(pos, right, nrm)
	end
	-- бороздки роста
	local xs = { -2.6, -1.6, -0.6, 0.4, 1.4, 2.4, 3.3, 4.2, 5.0, 5.7 }
	for i, x in ipairs(xs) do
		for k = 0, 4 do
			local a = k * 1.25 + i * 0.7
			local p, n = surf(x, a)
			if p then
				K.egg("Groove", 0.1, 0.07, 0.62 - i * 0.03, tangentFrame(p - n * 0.01 * s, n), ORANGE_D)
			end
		end
	end
	-- бечёвка на хвате: два витка и бант сверху
	for _, gx in ipairs({ -2.2, 2.2 }) do
		local sum, cnt = 0, 0
		for k = 0, 7 do
			local p = surf(gx, k * PI / 4)
			if p then
				sum += (p - V3(gx * s, ay, az)).Magnitude / s
				cnt += 1
			end
		end
		local r = (cnt > 0) and (sum / cnt) or 2.2
		for j = -1, 1, 2 do
			K.torus("Twine", CFrame.new(gx * s + j * 0.14 * s, ay, az), r + 0.07, 0.18, 24, TWINE, nil, nil, nil, TWINE_D)
		end
		local kp, kn = surf(gx, 0.35)
		if kp then
			local F = tangentFrame(kp + kn * 0.12 * s, kn)
			K.ball("Knot", 0.32, F, TWINE_D)
			for e = -1, 1, 2 do
				K.egg("BowLoop", 0.55, 0.12, 0.34, F * CFrame.new(e * 0.34 * s, 0.1 * s, 0) * CFrame.Angles(0, 0, rad(e * -20)), TWINE)
				K.seg("BowTail", K.p(F, e * 0.08, 0, 0.05), K.p(F, e * 0.28, -0.1, 0.62), 0.1, TWINE_D)
			end
		end
	end
	-- пышная ботва: к трём листьям стора — ещё три их копии, повёрнутые
	-- вокруг оси морковки (корона гуще, силуэт тот же мультяшный)
	local leaves = {}
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("MeshPart") and d ~= body then
			table.insert(leaves, d)
		end
	end
	local axis = CFrame.new(0, ay, az)
	for i, lf in ipairs(leaves) do
		local cl = lf:Clone()
		cl.Size = cl.Size * 0.86
		cl.CFrame = CFrame.new(-0.2 * s, 0, 0) * axis * CFrame.Angles(rad(60 + i * 12), 0, 0) * axis:Inverse() * lf.CFrame
		cl.Color = (i % 2 == 0) and LEAF_L or LEAF_D
		cl.Parent = c
	end
	-- макушка: тёмное колечко у основания ботвы
	local topX = body.Position.X / s - (body.Size.Y / s) / 2
	K.torus("LeafCollar", CFrame.new(topX * s + 0.35 * s, ay, az), 1.0, 0.36, 18, C(60, 150, 64))
	-- червячок выглядывает из норки у кончика
	local wp, wn = surf(4.3, 0.3)
	if wp then
		local F = tangentFrame(wp, wn)
		K.egg("WormHole", 0.62, 0.1, 0.62, F, C(120, 46, 12))
		local pts = { K.p(F, 0, 0.0, 0), K.p(F, 0.06, 0.6, 0), K.p(F, 0.4, 1.1, 0.06), K.p(F, 0.92, 1.24, 0.12) }
		K.tube("Worm", pts, 0.44, 0.38, C(255, 150, 172))
		for j = 2, 3 do
			local d = (pts[j + 1] - pts[j - 1]).Unit
			K.seg("WormRing", pts[j] - d * 0.03 * s, pts[j] + d * 0.03 * s, 0.37, C(236, 118, 146))
		end
		local head = pts[4] + (pts[4] - pts[3]).Unit * 0.18 * s
		K.ball("WormHead", 0.58, CFrame.new(head), C(255, 160, 180))
		for e = -1, 1, 2 do
			K.ball("WormEye", 0.22, CFrame.new(head + K.v(0.08, 0.1, e * 0.13 + 0.14)), C(255, 255, 255))
			K.ball("WormPupil", 0.11, CFrame.new(head + K.v(0.11, 0.12, e * 0.13 + 0.23)), C(20, 20, 20))
		end
		K.egg("WormCheek", 0.18, 0.1, 0.12, CFrame.new(head + K.v(0.2, -0.08, 0.24)), C(255, 110, 140))
		K.egg("WormSmile", 0.2, 0.05, 0.08, CFrame.new(head + K.v(0.26, -0.1, 0.12)), C(150, 50, 70))
	end
	emit(att(bar, CFrame.new(0, -1.5 * s, 0)), { tex = TX.residue, color = seqC(C(130, 92, 60)), size = seqN(0.35 * s, 0.2 * s),
		rate = 7, speed = 0.8, life = 1.3, le = 0.2, accel = V3(0, -6, 0), spread = 90 })
	emit(att(bar, CFrame.new(1.0 * s, 0.5 * s, 0)), { tex = TX.twinkle, color = seqC(C(255, 220, 160)), size = seqN(1.3 * s, 0),
		rate = 5, speed = 0.3, life = 1, le = 1, squash = seqN(-0.5, 0.5) })
	emit(att(bar, CFrame.new((topX - 1.5) * s, ay + 1.2 * s, 0)), { tex = TX.leaf, color = seqC(C(120, 210, 100)), size = seqN(0.7 * s, 0.4 * s),
		alpha = seqN(0.05, 1), rate = 3, speed = 1.0, life = 2, le = 0.2, accel = V3(-0.4, -1.2, 0), spread = 80 })
end

-- 8 · БОЧКА СИДРА — Store 11646010485: бочка с обручами; кодом — верёвочные
-- стропы с петлями-ручками на хвате, латунный кран с каплей, пробка,
-- табличка с яблоком, яблоки на бочке
local function buildBarrel(m, s)
	local K = kit(m, s)
	local bar = anchorBar(m, s)
	local c = fromStore(m, s, "TPL_BARREL", CFrame.new())
	if not c then
		return
	end
	local body = c:FindFirstChildWhichIsA("MeshPart", true)
	local ROPE, ROPE_D = C(222, 184, 120), C(170, 132, 80)
	local BRASS, BRASS_D = C(232, 184, 80), C(176, 128, 44)
	local APPLE, APPLE_G, APPLE_Y = C(232, 52, 52), C(140, 212, 70), C(255, 212, 70)
	local function radAt(x, a)
		local dir = V3(0, math.cos(a), math.sin(a))
		local o = V3(x * s, 0, 0)
		local p = probe(body, o + dir * 12 * s, o)
		return p and ((p - o).Magnitude / s) or 2.5
	end
	-- стропы с петлями-ручками
	for _, gx in ipairs({ -2.2, 2.2 }) do
		local r = radAt(gx, 0) + 0.06
		K.torus("Sling", K.at(gx, 0, 0), r, 0.26, 26, ROPE, nil, nil, nil, ROPE_D)
		-- ручка-дуга вдоль бочки (видна спереди аркой), кожаная обмотка сверху
		local r2 = radAt(gx - 0.5 * math.sign(gx), 0) + 0.02
		local loop = {
			K.v(gx - 0.55, r2 - 0.05, 0), K.v(gx - 0.5, r2 + 0.55, 0), K.v(gx - 0.25, r2 + 0.9, 0),
			K.v(gx + 0.25, r2 + 0.9, 0), K.v(gx + 0.5, r2 + 0.55, 0), K.v(gx + 0.55, r2 - 0.05, 0),
		}
		K.tube("Loop", loop, 0.24, 0.24, ROPE)
		K.cyl("LoopGrip", 0.62, 0.36, K.at(gx, r2 + 0.9, 0), C(120, 70, 40))
		for j = -1, 1, 2 do
			K.cyl("LoopGripEdge", 0.08, 0.42, K.at(gx + j * 0.3, r2 + 0.9, 0), C(80, 44, 24))
		end
	end
	-- кран на торце с каплей
	K.cyl("Spigot", 0.8, 0.42, K.at(3.35, -1.2, 0), BRASS)
	K.cyl("SpigotRing", 0.12, 0.56, K.at(3.05, -1.2, 0), BRASS_D)
	K.seg("Spout", K.v(3.7, -1.2, 0), K.v(3.84, -1.62, 0), 0.32, BRASS)
	K.box("TapStem", 0.12, 0.42, 0.12, K.at(3.45, -0.92, 0), BRASS_D)
	K.box("TapHandle", 0.14, 0.14, 0.7, K.at(3.45, -0.7, 0), BRASS)
	local drip = K.egg("Drip", 0.24, 0.34, 0.24, K.at(3.86, -1.9, 0), C(255, 196, 70))
	drip.Transparency = 0.1
	-- пробка сверху
	local r0 = radAt(0, 0)
	-- пробка выбита: из отверстия лезет пена сидра
	K.cylY("Bunghole", 0.2, 0.8, K.at(0, r0 - 0.02, 0), C(90, 60, 36))
	local foam = { { 0, 0.25, 0, 0.75 }, { 0.3, 0.45, 0.15, 0.5 }, { -0.25, 0.5, -0.1, 0.55 }, { 0.05, 0.75, -0.05, 0.45 }, { -0.1, 0.35, 0.3, 0.4 }, { 0.35, 0.2, -0.3, 0.38 } }
	for i, fo in ipairs(foam) do
		K.egg("Foam", fo[4], fo[4] * 0.85, fo[4], K.at(fo[1], r0 + fo[2], fo[3]), (i % 2 == 0) and C(255, 248, 226) or C(255, 236, 190))
	end
	local cork = K.at(0.9, r0 + 0.95, 0.6) * CFrame.Angles(rad(25), 0, rad(40))
	K.cylY("Cork", 0.45, 0.62, cork, C(200, 150, 96))
	K.cylY("CorkTop", 0.08, 0.5, cork * CFrame.new(0, 0.24 * s, 0), C(170, 122, 72))
	-- табличка с яблоком спереди
	local rf = radAt(0, PI / 2)
	K.cylZ("Plaque", 0.3, 1.5, K.at(0, 0, rf - 0.12), C(236, 214, 170))
	K.torus("PlaqueRim", K.at(0, 0, rf + 0.04) * CFrame.Angles(0, rad(90), 0), 0.75, 0.12, 20, BRASS_D)
	K.egg("PlaqueApple", 0.78, 0.7, 0.3, K.at(0, -0.06, rf + 0.12), APPLE)
	K.egg("PlaqueAppleHi", 0.2, 0.14, 0.1, K.at(-0.16, 0.08, rf + 0.26), C(255, 220, 220))
	K.seg("PlaqueStem", K.v(0, 0.2, rf + 0.12), K.v(0.06, 0.45, rf + 0.12), 0.08, C(110, 70, 40))
	K.egg("PlaqueLeaf", 0.36, 0.18, 0.1, K.at(0.22, 0.4, rf + 0.14) * CFrame.Angles(0, 0, rad(30)), C(90, 180, 70))
	-- яблоки на бочке
	local apples = { { -1.2, 0.5, APPLE }, { 1.15, -0.4, APPLE_G }, { -0.45, 1.05, APPLE_Y } }
	for _, a in ipairs(apples) do
		local ry = math.sqrt(math.max(0.1, radAt(a[1], 0) ^ 2 - a[2] ^ 2))
		local ap = K.v(a[1], ry + 0.36, a[2])
		K.egg("Apple", 0.86, 0.78, 0.86, CFrame.new(ap), a[3])
		K.egg("AppleDimple", 0.26, 0.08, 0.26, CFrame.new(ap + K.v(0, 0.36, 0)), a[3]:Lerp(C(0, 0, 0), 0.35))
		K.seg("AppleStem", ap + K.v(0, 0.3, 0), ap + K.v(0.06, 0.62, 0.02), 0.07, C(110, 70, 40))
		K.leaf("AppleLeaf", ap + K.v(0.05, 0.55, 0), V3(0.8, 0.3, 0.4).Unit, 0.46, 0.24, C(90, 180, 70))
		K.egg("AppleShine", 0.2, 0.14, 0.1, CFrame.new(ap + K.v(-0.2, 0.15, 0.36)), C(255, 255, 255))
	end
	emit(att(bar, CFrame.new(3.86 * s, -2.0 * s, 0)), { tex = TX.residue, color = seqC(C(255, 196, 70)), size = seqN(0.3 * s, 0.2 * s),
		rate = 6, speed = 0.4, life = 1, le = 0.4, accel = V3(0, -8, 0), spread = 10 })
	emit(att(bar, CFrame.new(0, 2.6 * s, 0)), { tex = TX.bubble, color = seqC(C(255, 220, 140)), size = seqN(0.35 * s, 0.6 * s),
		alpha = seqN(0.2, 1), rate = 6, speed = 1.2, life = 1.4, le = 0.3, accel = V3(0, 1.5, 0), spread = 50 })
	emit(att(bar, CFrame.new()), { tex = TX.star, color = seqC(C(255, 236, 170)), size = seqN(0.5 * s, 0),
		rate = 6, speed = 1.6, life = 1.2, le = 0.9, spread = 180 })
end

-- 14 · НАКОВАЛЬНЯ — Store 111454380542291: наковальня на подъёмной
-- штанге; кодом — штанга с хватами, сёдла и U-болты, раскалённая
-- подкова, молоток на лице, звезда-клеймо, заклёпки, огонь в квадратном
-- отверстии
local function buildAnvil(m, s)
	local K = kit(m, s)
	local bar = anchorBar(m, s)
	local IRON, IRON_D, IRON_L = C(92, 98, 116), C(60, 64, 78), C(150, 158, 178)
	local GOLDA, GOLDA_D = C(255, 204, 72), C(200, 140, 40)
	local HOT, HOT_L = C(255, 120, 30), C(255, 222, 110)
	local LEATH, LEATH_D = C(110, 66, 42), C(74, 44, 28)
	local c = fromStore(m, s, "TPL_ANVIL", CFrame.new())
	if not c then
		return
	end
	local AS = 0.95 -- наковальня 7.2 в длину
	c:ScaleTo(c:GetScale() * AS)
	local AY = 0.3 + 0.5 + 1.665 * AS
	c:PivotTo(K.at(0.6 * AS, AY, 0))
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Color = C(62, 66, 82)
			d.Material = SMOOTH
		end
	end
	local faceY = AY + 1.66 * AS
	local fx0, fx1 = -3.8 * AS + 0.6 * AS, 0.4 * AS + 0.6 * AS
	local fz = 0.96 * AS
	-- отполированное лицо
	K.box("Face", fx1 - fx0 - 0.1, 0.06, fz * 2 - 0.08, K.at((fx0 + fx1) / 2, faceY + 0.02, 0), C(176, 184, 202))
	K.box("FaceEdge", fx1 - fx0 - 0.1, 0.14, 0.06, K.at((fx0 + fx1) / 2, faceY - 0.05, fz + 0.01), C(120, 126, 146))
	-- подъёмная штанга
	K.cyl("Handle", 9.6, 0.66, CFrame.new(), IRON_D)
	for k = -1, 1, 2 do
		gripWrap(K, k * 2.2, 1.5, 0.72, LEATH, LEATH_D, GOLDA_D)
		K.cyl("EndCap", 0.42, 1.02, K.at(k * 4.7, 0, 0), GOLDA)
		K.ball("EndKnob", 0.76, K.at(k * 5.05, 0, 0), GOLDA_D)
		K.cyl("EndRing", 0.12, 1.12, K.at(k * 4.52, 0, 0), GOLDA_D)
		K.cyl("Collar", 0.3, 0.9, K.at(k * 3.2, 0, 0), IRON)
	end
	-- сёдла под основанием и U-болты
	for _, x in ipairs({ -0.7, 0.75 }) do
		K.box("Saddle", 0.55, 0.56, 1.4, K.at(x, 0.55, 0), IRON)
		K.box("SaddleTop", 0.65, 0.1, 1.5, K.at(x, 0.86, 0), IRON_L)
		K.torus("UBolt", K.at(x, 0, 0), 0.46, 0.12, 10, IRON_L, nil, PI * 0.5, PI * 1.5)
		for f = -1, 1, 2 do
			K.seg("UBoltLeg", K.v(x, 0, f * 0.46), K.v(x, 0.66, f * 0.46), 0.12, IRON_L)
			K.box("Nut", 0.26, 0.16, 0.26, K.at(x, 0.7, f * 0.46), GOLDA_D)
		end
	end
	-- раскалённая подкова на лице и клещи, которые её держат
	local hx = -1.2
	K.torus("Horseshoe", K.at(hx, faceY + 0.14, 0) * CFrame.Angles(0, 0, rad(90)), 0.55, 0.24, 12, HOT, NEON, 0.55, PI * 2 - 0.55)
	for e = -1, 1, 2 do
		K.ball("ShoeEnd", 0.28, K.at(hx - 0.55 * math.cos(0.55), faceY + 0.14, e * 0.55 * math.sin(0.55)), HOT_L, NEON)
		for j = 0, 1 do
			local a = 1.3 + j * 0.9
			K.ball("NailHole", 0.08, K.at(hx - 0.55 * math.cos(a), faceY + 0.27, e * 0.55 * math.sin(a)), C(120, 30, 10))
		end
	end
	local sg = K.egg("ShoeGlow", 1.7, 0.3, 1.7, K.at(hx, faceY + 0.14, 0), HOT, NEON)
	sg.Transparency = 0.75
	local tongs0 = K.v(hx + 0.55, faceY + 0.2, 0)
	for e = -1, 1, 2 do
		local jaw = K.v(hx + 0.45, faceY + 0.2, e * 0.12)
		local pivot = K.v(hx + 1.3, faceY + 0.22, e * 0.05)
		local handle = K.v(hx + 3.4, faceY + 0.26 + e * 0.05, 0.95 + e * 0.3)
		K.seg("Tongs", jaw, pivot, 0.12, C(40, 40, 48))
		K.seg("Tongs", pivot, handle, 0.12, C(40, 40, 48))
	end
	K.ball("TongPivot", 0.2, CFrame.new(K.v(hx + 1.3, faceY + 0.22, 0)), C(90, 90, 100))
	-- молоток на лице у пятки
	K.seg("HammerHandle", K.v(-2.9, faceY + 0.14, -0.55), K.v(-0.6, faceY + 0.14, -0.62), 0.18, C(170, 116, 70))
	K.box("HammerHead", 0.46, 0.44, 0.95, K.at(-0.5, faceY + 0.24, -0.62), IRON_L)
	-- огонь в квадратном отверстии у пятки
	K.box("HardyHole", 0.3, 0.06, 0.3, K.at(-2.6, faceY + 0.06, 0.35), C(40, 30, 30))
	K.box("HardyGlow", 0.22, 0.05, 0.22, K.at(-2.6, faceY + 0.1, 0.35), HOT, NEON)
	-- звезда-клеймо на талии спереди и заклёпки на основании
	K.egg("Shield", 0.85, 0.95, 0.16, K.at(0.2, AY, fz + 0.02), GOLDA_D)
	K.star5("Mark", K.at(0.2, AY, fz + 0.12), 0.36, 0.16, 0.08, GOLDA)
	for k = 0, 3 do
		K.ball("Rivet", 0.18, K.at(-0.6 + k * 0.58, AY - 1.3 * AS, 1.23 * AS), GOLDA)
		K.ball("Rivet", 0.18, K.at(-0.6 + k * 0.58, AY - 1.3 * AS, -1.23 * AS), GOLDA)
	end
	emit(att(bar, CFrame.new(-1.2 * s, (faceY + 0.2) * s, 0)), { tex = TX.fbFireSparks, color = seqC(C(255, 210, 110)),
		size = seqN(0.8 * s, 0), rate = 10, speed = 2.4, life = 0.7, le = 1, spread = 60, accel = V3(0, -3, 0) })
	emit(att(bar, CFrame.new(-1.2 * s, (faceY + 0.2) * s, 0)), { tex = TX.ember, color = seqC(C(255, 170, 60)),
		size = seqN(0.35 * s, 0), rate = 14, speed = 3, life = 0.9, le = 1, spread = 70, accel = V3(0, -4, 0) })
	emit(att(bar, CFrame.new(-1.2 * s, (faceY + 0.4) * s, 0)), { tex = TX.smoke, color = seqC(C(130, 124, 124)),
		size = seqN(0.8 * s, 2.0 * s), alpha = seqN(0.6, 1), rate = 4, speed = 0.8, life = 1.6, le = 0.1 })
	lamp(bar, HOT, 16, 1.2)
end

-- 16 · ПИРАТСКАЯ ПУШКА — Store 14510475290 (мультяшная пушка на лафете);
-- кодом — золотые обода по стволу (радиус лучом), горящий фитиль,
-- пиратский флаг с черепом, банник вдоль лафета, золотые ступицы,
-- верёвочные петли-ручки
local function buildCannon(m, s)
	local K = kit(m, s)
	local bar = anchorBar(m, s)
	local c = fromStore(m, s, "TPL_CANNON", CFrame.new())
	if not c then
		return
	end
	local mesh = c:FindFirstChildWhichIsA("MeshPart", true)
	local GOLDC, GOLDC_D = C(255, 204, 72), C(200, 140, 40)
	local ROPE, ROPE_D = C(222, 184, 120), C(170, 132, 80)
	local AX = 1.3
	local function topAt(x)
		local p = probe(mesh, K.v(x, 8, 0), K.v(x, -1, 0))
		return p and (p.Y / s) or (AX + 1.2)
	end
	-- обода по стволу
	for _, x in ipairs({ -1.4, 1.25, 3.25 }) do
		local R = topAt(x) - AX + 0.04
		K.torus("BarrelBand", K.at(x, AX, 0), R, 0.2, 22, GOLDC)
	end
	local rm = topAt(4.15) - AX + 0.05
	K.torus("MuzzleBand", K.at(4.15, AX, 0), rm, 0.24, 22, GOLDC_D)
	-- фитиль с огоньком
	local fuse = { K.v(-2.95, topAt(-2.95) - 0.05, 0), K.v(-3.15, topAt(-2.95) + 0.35, 0.1), K.v(-3.45, topAt(-2.95) + 0.55, 0.05), K.v(-3.72, topAt(-2.95) + 0.5, -0.12) }
	K.tube("Fuse", fuse, 0.14, 0.12, C(126, 94, 62))
	K.ball("FuseSpark", 0.28, CFrame.new(fuse[4]), C(255, 200, 80), NEON)
	local fg = K.ball("FuseGlow", 0.55, CFrame.new(fuse[4]), C(255, 150, 50), NEON)
	fg.Transparency = 0.6
	-- пиратский флаг на древке
	local p0, p1 = K.v(-3.35, 0.4, -1.25), K.v(-3.55, 5.1, -1.25)
	K.seg("FlagPole", p0, p1, 0.13, C(140, 96, 58))
	K.ball("FlagTop", 0.26, CFrame.new(p1), GOLDC)
	local fcf = K.at(-2.4, 4.2, -1.25) * CFrame.Angles(0, 0, rad(-3)) * CFrame.new(0, 0, 0)
	K.box("Flag", 2.2, 1.45, 0.07, fcf, C(34, 30, 36))
	K.box("FlagHem", 2.28, 0.1, 0.16, fcf * CFrame.new(0, -0.7 * s, 0), C(200, 40, 40))
	for f = -1, 1, 2 do
		local ff = fcf * CFrame.new(0, 0.06 * s, f * 0.05 * s)
		K.egg("FlagSkull", 0.46, 0.44, 0.04, ff, C(250, 248, 240))
		K.egg("FlagJaw", 0.3, 0.16, 0.04, ff * CFrame.new(0, -0.22 * s, 0), C(250, 248, 240))
		for e = -1, 1, 2 do
			K.egg("FlagEye", 0.12, 0.13, 0.05, ff * CFrame.new(e * 0.1 * s, 0.02 * s, f * 0.01 * s), C(34, 30, 36))
			K.box("FlagBone", 0.95, 0.09, 0.03 + (e + 1) * 0.01, ff * CFrame.new(0, -0.2 * s, f * 0.02 * s) * CFrame.Angles(0, 0, rad(e * 32)), C(250, 248, 240))
		end
	end
	-- банник вдоль лафета
	K.seg("Rammer", K.v(-3.6, 0.62, 2.2), K.v(3.2, 0.62, 2.2), 0.16, C(170, 120, 72))
	K.cyl("RammerSponge", 0.55, 0.42, K.at(3.45, 0.62, 2.2), C(210, 200, 180))
	for _, x in ipairs({ -2.2, 1.9 }) do
		K.box("RammerHook", 0.14, 0.4, 0.18, K.at(x, 0.45, 2.12), C(60, 60, 70))
	end
	-- золотые ступицы колёс (центр ищется лучом: самая выступающая точка)
	for _, wx in ipairs({ -2.25, 1.75 }) do
		for f = -1, 1, 2 do
			local best, by = -1, -1.3
			for k = 0, 12 do
				local y = -2.6 + k * 0.18
				local p = probe(mesh, K.v(wx, y, f * 8), K.v(wx, y, 0))
				if p and math.abs(p.Z / s) > best then
					best, by = math.abs(p.Z / s), y
				end
			end
			if best > 0 then
				K.cylZ("Hub", 0.2, 0.62, K.at(wx, by, f * (best + 0.06)), GOLDC)
				K.ball("HubBolt", 0.2, K.at(wx, by, f * (best + 0.18)), GOLDC_D)
			end
		end
	end
	-- верёвочные стропы на хвате и дуги-ручки вдоль ствола
	for _, gx in ipairs({ -2.2, 2.2 }) do
		local R = topAt(gx) - AX + 0.06
		K.torus("Sling", K.at(gx, AX, 0), R, 0.22, 22, ROPE, nil, nil, nil, ROPE_D)
		local t0, t1 = topAt(gx - 0.55), topAt(gx + 0.55)
		local loop = { K.v(gx - 0.55, t0 - 0.02, 0), K.v(gx - 0.5, t0 + 0.5, 0), K.v(gx - 0.22, math.max(t0, t1) + 0.82, 0),
			K.v(gx + 0.22, math.max(t0, t1) + 0.82, 0), K.v(gx + 0.5, t1 + 0.5, 0), K.v(gx + 0.55, t1 - 0.02, 0) }
		K.tube("Loop", loop, 0.22, 0.22, ROPE)
		K.cyl("LoopGrip", 0.5, 0.32, K.at(gx, math.max(t0, t1) + 0.82, 0), C(120, 70, 40))
	end
	-- пушечные ядра пирамидкой на заднем уступе лафета (высота — лучом)
	local bx = -4.0
	local ctop = probe(mesh, K.v(bx, 8, 0), K.v(bx, -4, 0))
	if ctop then
		local cy = ctop.Y / s
		for k, q in ipairs({ { 0.0, -0.36 }, { 0.0, 0.36 }, { 0.0, 0.0 } }) do
			local y = cy + 0.34 + ((k == 3) and 0.55 or 0)
			K.ball("Cannonball", 0.68, K.at(bx + q[1], y, q[2]), C(46, 44, 52))
			K.ball("BallShine", 0.16, K.at(bx - 0.14, y + 0.16, q[2] + 0.24), C(180, 180, 200))
		end
	end
	emit(att(bar, CFrame.new(fuse[4])), { tex = TX.fbFireSparks, color = seqC(C(255, 220, 120)),
		size = seqN(0.7 * s, 0), rate = 14, speed = 1.8, life = 0.5, le = 1, spread = 180, accel = V3(0, -2, 0) })
	emit(att(bar, CFrame.new(fuse[4])), { tex = TX.smoke, color = seqC(C(150, 146, 146)),
		size = seqN(0.4 * s, 1.2 * s), alpha = seqN(0.5, 1), rate = 5, speed = 0.8, life = 1.2, le = 0.1, accel = V3(0, 1.5, 0) })
	emit(att(bar, CFrame.new(4.6 * s, AX * s, 0) * CFrame.Angles(0, 0, rad(-90))), { tex = TX.smoke, color = seqC(C(200, 196, 196)),
		size = seqN(0.8 * s, 2.4 * s), alpha = seqN(0.55, 1), rate = 3, speed = 1.4, life = 1.6, le = 0.1, spread = 20 })
	lamp(bar, C(255, 170, 70), 14, 1.0)
end

-- 20 · РАКЕТА — Store 128902703150536: корпус, обтекатель, стабилизаторы,
-- иллюминатор; кодом — сопло, двухслойное пламя, красные пояса, ряды
-- заклёпок, звезда по изгибу корпуса, ручки-скобы на хвате, антенна
local function buildRocket(m, s)
	local K = kit(m, s)
	local bar = anchorBar(m, s)
	local c = fromStore(m, s, "TPL_ROCKET", CFrame.new())
	if not c then
		return
	end
	local WHITE, RED, RED_D = C(248, 248, 252), C(236, 56, 56), C(180, 30, 36)
	local STEEL, STEEL_D = C(170, 176, 192), C(96, 100, 116)
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Material = SMOOTH
			if d.Name == "Window" then
				d.Color = C(120, 220, 255)
				d.Transparency = 0
			elseif d:IsA("Part") and d.Shape == Enum.PartType.Cylinder then
				d.Color = WHITE
			else
				d.Color = RED
			end
		end
	end
	local AY, AZ, R = 0.14, -0.03, 1.925
	local function onBody(x, y, lift)
		local dy = y - AY
		local z = math.sqrt(math.max(0.05, R * R - dy * dy)) + AZ
		local n = V3(0, dy, z - AZ).Unit
		return K.v(x, y, z) + n * (lift or 0) * s, n
	end
	-- пояса
	for _, x in ipairs({ -2.9, -4.7 }) do
		K.cyl("Stripe", 0.42, R * 2 + 0.08, K.at(x, AY, AZ), RED)
	end
	K.cyl("NoseSeam", 0.14, R * 2 + 0.1, K.at(2.62, AY, AZ), C(40, 40, 52))
	-- заклёпки
	for _, x in ipairs({ -3.6, -0.45 }) do
		for k = 0, 15 do
			local a = k / 16 * PI * 2
			K.ball("Rivet", 0.14, K.at(x, AY + math.cos(a) * (R + 0.01), AZ + math.sin(a) * (R + 0.01)), STEEL_D)
		end
	end
	-- звезда, уложенная по изгибу корпуса
	local sx, sy = -1.6, AY
	local SR, Sr = 0.72, 0.3
	local function sp(px, py, lift)
		return (onBody(px, py, lift))
	end
	local inner = {}
	local tips = {}
	for k = 0, 4 do
		local a = PI / 2 + k * PI * 2 / 5
		tips[k + 1] = { sx + math.cos(a) * SR, sy + math.sin(a) * SR }
		inner[k + 1] = { sx + math.cos(a + PI / 5) * Sr, sy + math.sin(a + PI / 5) * Sr }
	end
	for k = 1, 5 do
		local prev = inner[(k + 3) % 5 + 1]
		tri(m, "Star", sp(tips[k][1], tips[k][2], 0.08), sp(prev[1], prev[2], 0.08), sp(inner[k][1], inner[k][2], 0.08), 0.1 * s, C(255, 214, 60))
	end
	local cp, cn = onBody(sx, sy, 0.06)
	K.cylZ("StarBoss", 0.14, Sr * 2.05, CFrame.lookAt(cp, cp + cn), C(255, 196, 40))
	-- сопло и пламя
	K.cyl("Mount", 0.36, 2.6, K.at(-5.42, AY, AZ), STEEL)
	K.coneAB("Nozzle", K.v(-6.5, AY, AZ), K.v(-4.9, AY, AZ), 2.4, STEEL_D)
	K.torus("NozzleRim", K.at(-6.42, AY, AZ), 1.16, 0.2, 22, STEEL)
	K.egg("NozzleDark", 0.3, 2.0, 2.0, K.at(-6.5, AY, AZ), C(34, 30, 38))
	local f1 = K.coneAB("FlameOuter", K.v(-6.45, AY, AZ), K.v(-11.4, AY, AZ), 2.5, C(255, 120, 40), NEON)
	f1.Transparency = 0.35
	local f2 = K.coneAB("FlameMid", K.v(-6.4, AY, AZ), K.v(-10.0, AY, AZ), 1.75, C(255, 196, 70), NEON)
	f2.Transparency = 0.15
	local f3 = K.coneAB("FlameInner", K.v(-6.4, AY, AZ), K.v(-8.6, AY, AZ), 1.05, C(255, 250, 210), NEON)
	f3.Transparency = 0.05
	local fb = K.egg("FlameBulb", 2.0, 2.2, 2.2, K.at(-7.0, AY, AZ), C(255, 170, 60), NEON)
	fb.Transparency = 0.45
	-- рамка иллюминатора по изгибу корпуса и заклёпки на ней
	local wx, wy, WR = 1.24, AY, 1.42
	local ring = {}
	for k = 0, 24 do
		local a = k / 24 * PI * 2
		local dy = WR * math.sin(a)
		local z = math.sqrt(math.max(0.05, R * R - dy * dy)) + AZ + 0.04
		ring[#ring + 1] = K.v(wx + WR * math.cos(a), wy + dy, z)
	end
	K.tube("WindowFrame", ring, 0.26, 0.26, C(200, 206, 222), nil, false)
	for k = 0, 7 do
		local a = k / 8 * PI * 2 + 0.2
		local dy = WR * math.sin(a)
		local z = math.sqrt(math.max(0.05, R * R - dy * dy)) + AZ + 0.15
		K.ball("FrameRivet", 0.12, K.at(wx + WR * math.cos(a), wy + dy, z), STEEL_D)
	end
	-- скобы-ручки на хвате
	for _, gx in ipairs({ -2.2, 2.2 }) do
		local top = AY + R
		for e = -1, 1, 2 do
			K.seg("HandlePost", K.v(gx + e * 0.38, top - 0.1, AZ), K.v(gx + e * 0.38, top + 0.55, AZ), 0.15, STEEL)
			K.box("HandleBase", 0.34, 0.08, 0.34, K.at(gx + e * 0.38, top + 0.01, AZ), STEEL_D)
		end
		K.seg("HandleGrip", K.v(gx - 0.46, top + 0.6, AZ), K.v(gx + 0.46, top + 0.6, AZ), 0.24, RED_D)
	end
	-- антенна на носу
	K.ball("NoseTip", 0.3, K.at(6.0, AY, AZ), STEEL)
	K.seg("Antenna", K.v(6.05, AY, AZ), K.v(6.8, AY + 0.1, AZ), 0.06, STEEL_D)
	K.ball("AntennaLight", 0.2, K.at(6.8, AY + 0.1, AZ), C(255, 70, 90), NEON)
	-- блик на иллюминаторе
	K.egg("WindowShine", 0.5, 0.26, 0.1, K.at(0.85, AY + 0.55, 2.05), C(255, 255, 255), NEON)
	emit(att(bar, CFrame.new(-7.2 * s, AY * s, 0) * CFrame.Angles(0, 0, rad(90))), { tex = TX.flames, color = seqC(C(255, 220, 120), C(255, 100, 30)),
		size = seqN(1.6 * s, 0.3 * s), alpha = seqN(0.1, 1), rate = 22, speed = 6, life = 0.45, le = 1, spread = 12, accel = V3() })
	emit(att(bar, CFrame.new(-9.0 * s, AY * s, 0) * CFrame.Angles(0, 0, rad(90))), { tex = TX.smoke, color = seqC(C(220, 214, 210), C(150, 146, 150)),
		size = seqN(1.2 * s, 3.6 * s), alpha = seqN(0.4, 1), rate = 8, speed = 3, life = 1.4, le = 0.1, spread = 18, accel = V3(0, 1.2, 0) })
	emit(att(bar, CFrame.new(-7.5 * s, AY * s, 0) * CFrame.Angles(0, 0, rad(90))), { tex = TX.fbFireSparks, color = seqC(C(255, 220, 130)),
		size = seqN(0.6 * s, 0), rate = 12, speed = 5, life = 0.6, le = 1, spread = 30, accel = V3(0, -2, 0) })
	lamp(bar, C(255, 160, 70), 18, 1.3)
end

-- 22 · КУБОК — Store 15132019926: кубок на подставке, хват за ручки;
-- кодом — звезда с рубином и лавровый венок по чаше, пояс самоцветов,
-- ленты на ручках, парящая звезда, табличка на подставке
local function buildTrophy(m, s)
	local K = kit(m, s)
	local bar = anchorBar(m, s)
	local c = fromStore(m, s, "TPL_TROPHY", K.at(0, -2.5, 0))
	if not c then
		return
	end
	local GOLDT, GOLDT_D, GOLDT_L = C(255, 198, 54), C(206, 142, 30), C(255, 236, 150)
	local cup, base
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("MeshPart") then
			d.Material = SMOOTH
			d.Reflectance = 0
			if d.Size.Y > 3 * s then
				cup = d
				d.Color = GOLDT
			else
				base = d
				d.Color = C(110, 66, 46)
			end
		end
	end
	local function front(x, y)
		local p, n = probe(cup, K.v(x, y, 8), K.v(x, y, -1))
		return p, n
	end
	-- звезда с рубином на чаше
	local SY = -0.55
	local sp, sn = front(0, SY)
	if sp then
		local F = CFrame.lookAt(sp + sn * 0.1 * s, sp + sn * 2 * s) * CFrame.Angles(0, PI, 0)
		K.cylZ("StarPlate", 0.1, 2.5, CFrame.lookAt(sp + sn * 0.02 * s, sp + sn * 2 * s), C(226, 40, 60))
		K.star5("Star", F, 1.05, 0.45, 0.16, GOLDT_L, nil, C(255, 90, 110))
		-- лавровый венок: листья по дуге, каждый по коже чаши
		for e = -1, 1, 2 do
			for k = 0, 5 do
				local a = rad(-90 + e * (28 + k * 24))
				local lx, ly = math.cos(a) * 1.55, SY + math.sin(a) * 1.55
				local lp, ln = front(lx, ly)
				if lp then
					local tang = V3(-math.sin(a), math.cos(a), 0) * e
					tang = (tang - ln * tang:Dot(ln)).Unit
					K.egg("Laurel", 0.85, 0.36, 0.12, CFrame.lookAt(lp + ln * 0.05 * s, lp + ln * 2 * s) * CFrame.Angles(0, 0, math.atan2(tang.Y, tang.X)), (k % 2 == 0) and C(96, 186, 70) or C(150, 214, 90))
				end
			end
		end
	end
	-- пояс самоцветов под кромкой
	local gemCols = { C(226, 40, 60), C(60, 140, 255), C(80, 210, 110), C(255, 120, 200), C(255, 214, 60), C(170, 110, 255), C(60, 220, 220) }
	for k = 0, 6 do
		local gx = -1.5 + k * 0.5
		local gp, gn = front(gx, 1.35)
		if gp then
			K.egg("Gem", 0.32, 0.36, 0.2, CFrame.lookAt(gp + gn * 0.06 * s, gp + gn * 2 * s), gemCols[k + 1])
			K.egg("GemBezel", 0.44, 0.48, 0.12, CFrame.lookAt(gp + gn * 0.01 * s, gp + gn * 2 * s), GOLDT_D)
		end
	end
	-- ленты на ручках
	for e = -1, 1, 2 do
		local hp = K.v(e * 2.75, -1.25, 0.1)
		K.ball("RibbonKnot", 0.36, CFrame.new(hp), (e > 0) and C(226, 50, 60) or C(60, 110, 230))
		for j = -1, 1, 2 do
			local a = hp
			local b = hp + K.v(e * 0.35 + j * 0.25, -1.9, 0.2)
			K.rod("RibbonTail", a, b, 0.38, 0.06, (j > 0) and C(226, 50, 60) or C(60, 110, 230), nil, rad(90))
			local tip = b
			tri(m, "RibbonNotch", tip + K.v(0, -0.18, 0.03), tip + K.v(-0.19, 0.05, 0.03), tip + K.v(0.19, 0.05, 0.03), 0.06 * s, C(255, 244, 220))
		end
	end
	-- парящая звезда над чашей
	local topY = 4.3 - 2.5
	local starF = K.at(0, topY + 1.4, 0) * CFrame.Angles(0, 0, rad(8))
	K.star5("TopStar", starF, 0.95, 0.42, 0.3, GOLDT_L, nil, C(255, 250, 220))
	local sg = K.ball("TopStarGlow", 1.9, starF, C(255, 236, 150), NEON)
	sg.Transparency = 0.82
	for k = 0, 3 do
		local a = k / 4 * PI * 2 + 0.4
		K.sparkle("Twinkle", K.at(math.cos(a) * 1.5, topY + 1.4 + math.sin(a) * 0.9, 0.3), 0.55, 0.08, C(255, 250, 220))
	end
	-- табличка на подставке, по изгибу
	local by = -3.66 - 2.5
	local bp = probe(base, K.v(0, by, 8), K.v(0, by, -1))
	local bz = bp and (bp.Z / s) or 2.55
	for k = -1, 1 do
		local ang = k * 0.24
		local cf = K.at(0, by, 0) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, (bz + 0.03) * s)
		K.box("Plate", 0.62, 0.5, 0.08, cf, GOLDT)
		K.box("Engrave", 0.46, 0.06, 0.04, cf * CFrame.new(0, 0.1 * s, 0.05 * s), C(120, 80, 30))
		K.box("Engrave", 0.36, 0.05, 0.04, cf * CFrame.new(0, -0.08 * s, 0.05 * s), C(120, 80, 30))
	end
	emit(att(bar, CFrame.new(0, (topY + 0.4) * s, 0)), { tex = TX.starCartoon,
		color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 90, 110)), ColorSequenceKeypoint.new(0.33, C(90, 170, 255)),
			ColorSequenceKeypoint.new(0.66, C(120, 230, 120)), ColorSequenceKeypoint.new(1, C(255, 220, 90)) }),
		size = seqN(0.7 * s, 0.4 * s), rate = 16, speed = 3, life = 1.8, le = 0.8, accel = V3(0, -3, 0), spread = 60 })
	emit(att(bar, CFrame.new(0, (topY + 1.4) * s, 0)), { tex = TX.treasureRays, color = seqC(C(255, 236, 168)),
		size = seqN(1.2 * s, 4.2 * s), alpha = seqN(0.5, 1), rate = 3, speed = 0.1, life = 1.4, le = 1 })
	emit(att(bar, CFrame.new(0, 0, 0)), { tex = TX.twinkle, color = seqC(C(255, 250, 220)), size = seqN(1.2 * s, 0),
		rate = 8, speed = 0.4, life = 1, le = 1, squash = seqN(-0.5, 0.5), spread = 180 })
	lamp(bar, C(255, 214, 110), 20, 1.3)
end

----------------------------------------------------------------
-- ЛИНЕЙКА: 24 вещи вперемешку (гриф, предмет, гриф, предмет…)
----------------------------------------------------------------
local ITEMS = {
	{ key = "tree", name = "ДЕРЕВО", kind = "bar", tier = "гриф · старт, как было", tone = C(214, 172, 120), build = buildTree },
	{ key = "carrot", name = "МОРКОВКА", kind = "item", tier = "на плечах · Store", tone = C(255, 150, 60), build = buildCarrot },
	{ key = "pots", name = "ЦВЕТОЧНЫЕ ГОРШКИ", kind = "bar", tier = "гриф · новое", tone = C(255, 150, 190), build = buildPots },
	{ key = "shovel", name = "ЗОЛОТАЯ ЛОПАТА", kind = "item", tier = "на плечах · новое", tone = C(255, 214, 90), build = buildShovel },
	{ key = "hive", name = "УЛЬИ", kind = "bar", tier = "гриф · новое", tone = C(255, 196, 60), build = buildHive },
	{ key = "log", name = "БРЕВНО С ГРИБАМИ", kind = "item", tier = "на плечах · как было", tone = C(150, 255, 190), build = buildLog },
	{ key = "pumpkin", name = "ТЫКВЫ", kind = "bar", tier = "гриф · новое", tone = C(255, 150, 50), build = buildPumpkin },
	{ key = "barrel", name = "БОЧКА СИДРА", kind = "item", tier = "на плечах · Store, переделано", tone = C(220, 180, 120), build = buildBarrel },
	{ key = "seeds", name = "МЕШКИ СЕМЯН", kind = "bar", tier = "гриф · новое", tone = C(255, 220, 110), build = buildSeeds },
	{ key = "boneclub", name = "КОСТЯНАЯ ДУБИНА", kind = "item", tier = "предмет · как было", tone = C(232, 222, 198), build = buildBoneClub },
	{ key = "cactus", name = "КАКТУСЫ", kind = "bar", tier = "гриф · новое", tone = C(120, 220, 120), build = buildCactus },
	{ key = "totem", name = "ТОТЕМ", kind = "item", tier = "на плечах · новое", tone = C(60, 200, 190), build = buildTotem },
	{ key = "clam", name = "ЖЕМЧУЖНИЦЫ", kind = "bar", tier = "гриф · новое", tone = C(255, 170, 190), build = buildClam },
	{ key = "anvil", name = "НАКОВАЛЬНЯ", kind = "item", tier = "над головой · Store, переделано", tone = C(255, 140, 60), build = buildAnvil },
	{ key = "skull", name = "ЧЕРЕП", kind = "bar", tier = "гриф · переделан", tone = C(150, 255, 170), build = buildSkull },
	{ key = "cannon", name = "ПИРАТСКАЯ ПУШКА", kind = "item", tier = "на плечах · Store", tone = C(255, 200, 90), build = buildCannon },
	{ key = "storm", name = "ГРОЗА", kind = "bar", tier = "гриф · как было", tone = C(150, 190, 255), build = buildStorm },
	{ key = "hammer", name = "МОЛОТ", kind = "item", tier = "предмет · переделан", tone = C(255, 150, 60), build = buildHammer },
	{ key = "volcano", name = "ВУЛКАНЫ", kind = "bar", tier = "гриф · новое", tone = C(255, 110, 40), build = buildVolcano },
	{ key = "rocket", name = "РАКЕТА", kind = "item", tier = "над головой · Store", tone = C(255, 120, 90), build = buildRocket },
	{ key = "ufo", name = "НЛО", kind = "bar", tier = "гриф · новое", tone = C(150, 255, 140), build = buildUfo },
	{ key = "trophy", name = "КУБОК", kind = "item", tier = "над головой · Store", tone = C(255, 214, 90), build = buildTrophy },
	{ key = "galaxy", name = "ГАЛАКТИКА", kind = "bar", tier = "гриф · переделана", tone = C(186, 140, 255), build = buildGalaxy },
	{ key = "staff", name = "ПОСОХ ЦАРЯ ОБЕЗЬЯН", kind = "item", tier = "топ · переделан", tone = C(255, 210, 90), build = buildStaff },
}
local BY_KEY = {}
for i, v in ipairs(ITEMS) do
	v.num = i
	BY_KEY[v.key] = v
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
	local st = Instance.new("UIStroke")
	st.Thickness = 6
	st.Color = C(10, 10, 14)
	st.Parent = t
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
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = C(8, 8, 12)
	st.Parent = t
end

local function count(model)
	local n = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

-- нижняя и верхняя точки модели по мировой Y (по коробкам деталей)
local function yBounds(model)
	local lo, hi = math.huge, -math.huge
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local cf, sz = d.CFrame, d.Size
			local h = math.abs(cf.RightVector.Y) * sz.X / 2 + math.abs(cf.UpVector.Y) * sz.Y / 2 + math.abs(cf.LookVector.Y) * sz.Z / 2
			lo = math.min(lo, cf.Y - h)
			hi = math.max(hi, cf.Y + h)
		end
	end
	return lo, hi
end

local function moveAll(model, cf)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CFrame = cf * d.CFrame
		end
	end
end

----------------------------------------------------------------
-- Манекены 5.5 в ИГРОВОМ размере
----------------------------------------------------------------
local function dummy(parent, x, z, v)
	local m = Instance.new("Model")
	m.Name = "Player"
	m.Parent = parent
	local skin, cloth, boot = C(255, 206, 158), C(64, 128, 226), C(44, 44, 56)
	local y = TOP
	for side = -1, 1, 2 do
		mk(m, "Shin", "block", V3(0.95, 1.9, 0.95), CFrame.new(x + side * 0.62, y + 0.95, z) * CFrame.Angles(rad(12), 0, 0), boot)
		mk(m, "Thigh", "block", V3(1.05, 1.7, 1.05),
			CFrame.new(x + side * 0.62, y + 2.6, z - 0.42) * CFrame.Angles(rad(-42), 0, 0), cloth)
	end
	mk(m, "Torso", "block", V3(2.4, 2.1, 1.2), CFrame.new(x, y + 3.5, z - 0.55) * CFrame.Angles(rad(-18), 0, 0), cloth)
	mk(m, "Head", "block", V3(1.5, 1.5, 1.5), CFrame.new(x, y + 4.8, z + 0.15), skin)
	for side = -1, 1, 2 do
		mk(m, "UpperArm", "block", V3(0.75, 1.3, 0.75),
			CFrame.new(x + side * 1.6, y + 4.0, z - 0.5) * CFrame.Angles(0, 0, rad(side * 26)), skin)
		mk(m, "Forearm", "block", V3(0.7, 1.2, 0.7), CFrame.new(x + side * 2.05, y + 4.4, z - 0.6), skin)
	end
	local bb = Instance.new("Model")
	bb.Name = "Bar"
	bb.Parent = m
	v.build(bb, 1)
	moveAll(bb, CFrame.new(x, y + 4.15, z - 0.85))
	return m
end

local function dummyOverhead(parent, x, z, v)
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
	for side = -1, 1, 2 do
		mk(m, "UpperArm", "block", V3(0.75, 1.6, 0.75),
			CFrame.new(x + side * 2.2, y + 5.3, z) * CFrame.Angles(0, 0, rad(side * 4)), skin)
		mk(m, "Forearm", "block", V3(0.7, 1.6, 0.7), CFrame.new(x + side * 2.2, y + 6.8, z), skin)
	end
	local bb = Instance.new("Model")
	bb.Name = "Item"
	bb.Parent = m
	v.build(bb, 1)
	-- лицом (звезда, иллюминатор) к той же стороне, куда смотрит манекен (−Z)
	moveAll(bb, CFrame.new(x, y + 9, z) * CFrame.Angles(0, PI, 0))
	-- кладём на ладони: низ предмета над кистями меряется лучом снизу
	local handTop = y + 7.6
	local lowest = math.huge
	for _, hx in ipairs({ -2.2, 2.2 }) do
		local hit = probe(bb, V3(x + hx, handTop - 3, z), V3(x + hx, handTop + 12, z))
		if hit then
			lowest = math.min(lowest, hit.Y)
		end
	end
	if lowest < math.huge then
		moveAll(bb, CFrame.new(0, handTop - lowest, 0))
	end
	return m
end

----------------------------------------------------------------
local T = {}

local function slot(i)
	local per = 8
	local step = (PLATE_W - 140) / per
	local col = (i - 1) % per
	local row = math.floor((i - 1) / per)
	local rowZ = ({ ROW_FAR, ROW_MID, ROW_NEW })[row + 1]
	return CX - (per - 1) * step / 2 + col * step, CZ + rowZ, step
end

local function modelName(v)
	return string.format("%02d_%s", v.num, v.key)
end

-- строит одну вещь в своём слоте; лишнее снизу поднимает над подставкой
local function placeOne(rack, v)
	local x, z = slot(v.num)
	local old = rack:FindFirstChild(modelName(v))
	if old then
		old:Destroy()
	end
	local mm = Instance.new("Model")
	mm.Name = modelName(v)
	mm:SetAttribute("Key", v.key)
	mm:SetAttribute("Kind", v.kind)
	mm.Parent = rack
	v.build(mm, SCALE)
	local lo = yBounds(mm)
	local y = TOP + math.max(15, 7 - lo)
	moveAll(mm, CFrame.new(x, y, z))
	mm:SetAttribute("DisplayY", y)
	return count(mm), x, y, z
end

function T.clear()
	local root = workspace:FindFirstChild(ROOT)
	if not root then
		return "площадки не было"
	end
	local n = 0
	for _, ch in ipairs(root:GetChildren()) do
		if ch.Name ~= STORE_DIR then
			n += count(ch)
			ch:Destroy()
		end
	end
	return "снесено, деталей было " .. n .. " (StoreItems оставлены)"
end

function T.build()
	T.clear()
	local root = workspace:FindFirstChild(ROOT)
	if not root then
		root = Instance.new("Model")
		root.Name = ROOT
		root.Parent = workspace
	end
	-- шаблоны стора — под плиту, с глаз долой
	local store = root:FindFirstChild(STORE_DIR)
	if store then
		for k, t in ipairs(store:GetChildren()) do
			if t:IsA("Model") then
				t:PivotTo(CFrame.new(CX - 90 + k * 30, -60, CZ))
			end
		end
	end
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
	local stands = Instance.new("Model")
	stands.Name = "Stands"
	stands.Parent = root
	local parts = {}
	for _, v in ipairs(ITEMS) do
		local n, x, y, z = placeOne(rack, v)
		local _, _, step = slot(v.num)
		mk(stands, "Pad", "cyl", V3(3.2, 17, 17), CFrame.new(x, TOP + 1.6, z) * CFrame.Angles(0, 0, rad(90)),
			(v.kind == "item") and C(70, 56, 40) or C(60, 58, 72))
		local halo = mk(stands, "Halo", "cyl", V3(0.5, 18.4, 18.4),
			CFrame.new(x, TOP + 3.0, z) * CFrame.Angles(0, 0, rad(90)), v.tone, NEON)
		halo.Transparency = 0.3
		cylY(stands, "Post", 11, 1.6, CFrame.new(x, TOP + 7.5, z), C(60, 58, 72))
		plate(stands, x, z + 34, step - 8, 15, v.num .. " · " .. v.name, (v.kind == "item") and C(58, 40, 30) or nil)
		tag(labels, V3(x, y + 24, z), v.num .. " · " .. v.name .. "  (" .. v.tier .. ")", v.tone, 0.72)
		table.insert(parts, v.num .. " " .. v.name .. " [" .. (v.kind == "item" and "предмет" or "гриф") .. "] " .. n)
	end

	dummy(root, CX - 130, CZ + DUMMY_Z, BY_KEY.tree)
	dummy(root, CX + 130, CZ + DUMMY_Z, BY_KEY.pumpkin)
	dummyOverhead(root, CX, CZ + DUMMY_Z, BY_KEY.rocket)
	plate(root, CX - 130, CZ + DUMMY_Z - 26, 76, 14, "PLAYER 5.5 · ДЕРЕВО, ИГРОВОЙ РАЗМЕР", nil, C(200, 226, 255))
	plate(root, CX + 130, CZ + DUMMY_Z - 26, 76, 14, "PLAYER 5.5 · ТЫКВЫ, ИГРОВОЙ РАЗМЕР", nil, C(255, 210, 170))
	plate(root, CX, CZ + DUMMY_Z - 26, 76, 14, "PLAYER 5.5 · РАКЕТА НАД ГОЛОВОЙ", nil, C(255, 224, 170))

	tag(labels, V3(CX, TOP + 70, CZ - PLATE_D / 2 + 22),
		"ГРИФЫ И ПРЕДМЕТЫ ВПЕРЕМЕШКУ — ВЫБЕРИ, ЧТО ОСТАВЛЯЕМ", C(255, 240, 200), 1.7)
	plate(root, CX, CZ - PLATE_D / 2 + 18, 420, 16, "GYM  GEAR  LINEUP", C(30, 28, 38), C(255, 240, 200))

	return string.format("GymStyles: %d деталей, 24 вещи, центр (%d, %d)\n%s",
		count(root) - (store and count(store) or 0), CX, CZ, table.concat(parts, "\n"))
end

-- пересобрать одну вещь на её месте (для правок по кадрам)
function T.rebuild(key)
	local v = BY_KEY[key]
	if not v then
		return "нет такой вещи: " .. tostring(key)
	end
	local root = workspace:FindFirstChild(ROOT)
	local rack = root and root:FindFirstChild("Bars")
	if not rack then
		return "сначала T.build()"
	end
	local n, x, y, z = placeOne(rack, v)
	return string.format("%s: %d деталей, центр (%.0f, %.1f, %.0f)", key, n, x, y, z)
end

-- точки камеры для крупного плана вещи: спереди и в три четверти
function T.shots(key)
	local v = BY_KEY[key]
	local x, z = slot(v.num)
	local root = workspace:FindFirstChild(ROOT)
	local mm = root and root.Bars:FindFirstChild(modelName(v))
	local y = mm and mm:GetAttribute("DisplayY") or (TOP + 15)
	return {
		front = { cam = V3(x, y + 7, z + 38), at = V3(x, y, z) },
		threeq = { cam = V3(x + 28, y + 11, z + 28), at = V3(x, y, z) },
	}
end

-- ВЫПЕЧКА В ИГРУ (26 сентября 2026; владелец выбрал десять снарядов —
-- дерево, горшки, ульи, тыквы, бочку сидра, череп, грозу, НЛО, посох
-- и галактику — и велел заменить ими велосипеды). Каждый строится в
-- ИГРОВОМ размере (s = 1) в `ServerStorage.LiftMeshes.<key>`: ось грифа
-- по X, центр (место на плечах) в нуле, PrimaryPart — деталь `Bar`,
-- всё заякорено и прозрачно для физики и лучей. Сервер копирует папку
-- в ReplicatedStorage, клиент клонирует шаблон на плечи тем, кто
-- приседает (`src/client/Lifting.luau`), и в картинки лавки.
T.LIFT_KEYS = { "tree", "pots", "hive", "pumpkin", "barrel", "skull", "storm", "ufo", "staff", "galaxy" }

-- БЕЗ СВЕЧЕНИЯ (27 сентября 2026; владелец: «грифы слишком сильно светятся —
-- не видно, что за гриф и кто светится, я или он; чтобы не светилось
-- вообще»): неон — обычный пластик того же цвета, ламп и контуров нет,
-- частицы и ленты не складываются со светом, крупные ореолы (shinyCore,
-- сундучные лучи, линии лучей) сняты. Площадка выбора остаётся как была:
-- проход только для шаблонов в игру.
local GLOW_TEX = { [TX.shinyCore] = true, [TX.treasureRays] = true, [TX.rayLine] = true }
local function noGlow(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			if d.Material == Enum.Material.Neon then d.Material = Enum.Material.SmoothPlastic end
		elseif d:IsA("Light") or d:IsA("Highlight") then
			d:Destroy()
		elseif d:IsA("ParticleEmitter") then
			if GLOW_TEX[d.Texture] then
				d:Destroy()
			else
				d.LightEmission = 0
				d.LightInfluence = 1
				d.Brightness = 1
			end
		elseif d:IsA("Beam") or d:IsA("Trail") then
			d.LightEmission = 0
			d.LightInfluence = 1
			d.Brightness = 1
		end
	end
end

function T.bake(keys)
	local SS = game:GetService("ServerStorage")
	local dir = SS:FindFirstChild("LiftMeshes")
	if not dir then
		dir = Instance.new("Folder")
		dir.Name = "LiftMeshes"
		dir.Parent = SS
	end
	local out = {}
	for _, key in ipairs(keys or T.LIFT_KEYS) do
		local v = BY_KEY[key]
		if v then
			local old = dir:FindFirstChild(key)
			if old then old:Destroy() end
			local m = Instance.new("Model")
			m.Name = key
			m:SetAttribute("Kind", v.kind)
			m.Parent = workspace
			v.build(m, 1)
			noGlow(m)
			local bar
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
					d.CastShadow = false
					d.Massless = true
					if not bar and d.Name == "Bar" then bar = d end
				elseif d:IsA("LuaSourceContainer") or d:IsA("Sound") then
					d:Destroy()
				end
			end
			if not bar then
				bar = anchorBar(m, 1)
				bar.Anchored, bar.CanCollide, bar.CanQuery, bar.CanTouch = true, false, false, false
			end
			m.PrimaryPart = bar
			m.Parent = dir
			table.insert(out, ("%s %d"):format(key, count(m)))
		else
			table.insert(out, key .. " НЕТ")
		end
	end
	return table.concat(out, ", ")
end

function T.layout()
	local lines = {
		string.format("вся площадка: (%d, 260, %d) → (%d, 14, %d)", CX, CZ + 520, CX, CZ),
		string.format("ряд 1 (1-8): (%d, 60, %d) → (%d, 16, %d)", CX, CZ + ROW_FAR + 150, CX, CZ + ROW_FAR),
		string.format("ряд 2 (9-16): (%d, 60, %d) → (%d, 16, %d)", CX, CZ + ROW_MID + 150, CX, CZ + ROW_MID),
		string.format("ряд 3 (17-24): (%d, 60, %d) → (%d, 16, %d)", CX, CZ + ROW_NEW + 150, CX, CZ + ROW_NEW),
		string.format("манекены (игровой размер): (%d, 12, %d) → (%d, 5, %d)", CX, CZ + DUMMY_Z + 40, CX, CZ + DUMMY_Z),
	}
	for _, v in ipairs(ITEMS) do
		local sh = T.shots(v.key)
		table.insert(lines, string.format("%d %s: (%.0f, %.0f, %.0f) → (%.0f, %.0f, %.0f)", v.num, v.name,
			sh.front.cam.X, sh.front.cam.Y, sh.front.cam.Z, sh.front.at.X, sh.front.at.Y, sh.front.at.Z))
	end
	return table.concat(lines, "\n")
end

T.ITEMS = ITEMS

return T
