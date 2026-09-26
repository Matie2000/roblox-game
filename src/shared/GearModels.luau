--!nonstrict
-- Модели гира: то, что лежит в руке, и ловушка на земле. Собраны из деталей
-- кодом, как велосипед и прилавки: один стиль на всю игру, ни одного
-- чужого меша со скриптом-закладкой внутри.
--
-- РАМА В РУКЕ. Все ручные модели строятся в одной системе: начало —
-- в ладони, МИНУС Z — вперёд по руке, +Y — вверх, +X — вправо от игрока.
-- Это не совсем система хвата Roblox: у штатного RightGripAttachment
-- в позе toolnone ручка смотрит вперёд-вниз на двадцать два градуса,
-- а под хватом IK (пока он ставился и на гир) — вовсе влево-вниз.
-- Замерено живьём и исправлено одним поворотом в Tool.Grip (GRIP): после
-- него минус Z ручки совпадает с взглядом персонажа, а +Y — с вертикалью.
-- Строители об этом не знают вовсе.
--
-- Handle — та деталь, которую движок приваривает к кисти; остальное
-- прикручено к ней WeldConstraint-ами. Все детали Massless и без коллизий:
-- они входят в физическую сборку персонажа, и дюжина — потолок на модель.

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local FX = require(script.Parent.FX)

local GearModels = {}

-- ВЫБРАННЫЕ МОДЕЛИ ЛЕЖАТ В МЕСТЕ: ServerStorage.GearMeshes.<ключ>. Это меши
-- из Creator Store и генератора Roblox, отобранные владельцем на площадке
-- Testbed.GEAR_STYLES, вычищенные от скриптов и приведённые к одной раме:
-- начало — ладонь, минус Z — вперёд, +Y — вверх, размер уже под руку.
-- Кодом их не описать (MeshId скриптом не ставится), поэтому они живут
-- в месте, как карта, а строители ниже — запасной путь, если папки нет:
-- сборка из файлов проекта (rojo build) без места должна подниматься.
local TEMPLATES = {
	bat = { "bat0", "bat1", "bat2", "bat3", "bat4" }, -- уровень 5 собирается из деталей, см. finalBat
}

-- Сервер берёт шаблон из ServerStorage, клиент — из копии, которую
-- Gear.start кладёт в ReplicatedStorage (миниатюры убранного гира
-- в хотбаре: Tool-а у него нет, а модель нужна та же).
local function template(key: string): Model?
	local store
	if RunService:IsServer() then
		store = ServerStorage:FindFirstChild("GearMeshes")
	else
		store = game:GetService("ReplicatedStorage"):FindFirstChild("GearMeshes")
	end
	local m = store and store:FindFirstChild(key)
	return m and m:IsA("Model") and m or nil
end

-- Поворот хвата, снятый с живого персонажа в штатной позе toolnone
-- (хват IK из Pose на гир не ставится): столбцы — оси ручки при единичном
-- Grip, выраженные в осях корня персонажа. Без поправки ручка смотрит
-- вперёд-вниз на 22 градуса.
local GRIP = CFrame.fromMatrix(Vector3.zero,
	Vector3.new(0.9993, 0.0356, -0.0110),
	Vector3.new(-0.0371, 0.9222, -0.3847),
	Vector3.new(-0.0035, 0.3849, 0.9229))

local INK = Color3.fromRGB(24, 26, 34)
local CHROME = Color3.fromRGB(196, 202, 214)
local WOOD = Color3.fromRGB(158, 108, 62)

-- Цилиндр лежит вдоль локальной X. Вдоль Z — поворот на 90 вокруг Y,
-- стоймя — на 90 вокруг Z.
local ALONG_Z = CFrame.Angles(0, math.rad(90), 0)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.Massless = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Ручка в ладони плюс сварка всего остального к ней. Ручка стоит в начале
-- координат, детали кладутся относительно неё и привариваются: дальше
-- движок таскает ручку, детали едут следом.
local function handle(tool: Tool, size: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	tool.Grip = GRIP
	local h = part(tool, size, CFrame.new(), color, material, shape)
	h.Name = "Handle"
	return h
end

local function weld(h: Part, p: Part)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = h, p
	w.Parent = h
end

-- Деталь относительно ручки, сразу приваренная.
local function add(tool: Tool, h: Part, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = part(tool, size, h.CFrame * cf, color, material, shape)
	weld(h, p)
	return p
end

-- Вещь из шаблона в месте: невидимая ручка в ладони, детали шаблона
-- ставятся относительно неё в той раме, в какой лежат, и привариваются.
-- `turn` — дополнительный поворот шаблона вокруг ладони (бита: стоймя).
local function fromTemplate(tool: Tool, key: string, turn: CFrame?): boolean
	local tmpl = template(key)
	if not tmpl then return false end
	local h = handle(tool, Vector3.new(0.4, 0.4, 0.4), INK)
	h.Transparency = 1
	for _, d in ipairs(tmpl:GetChildren()) do
		if d:IsA("BasePart") then
			local c = d:Clone()
			c.CFrame = h.CFrame * (turn or CFrame.new()) * d.CFrame
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.Massless, c.CastShadow = false, false, false, false, true, false
			c.Parent = tool
			weld(h, c)
		end
	end
	return true
end

----------------------------------------------------------------
-- Бита. Цвет ствола растёт с уровнем: дерево → тёмное дерево → красная →
-- сталь → золотая → неоновая (в том же порядке, что меши в месте: bat2
-- красная, bat3 стальная — эффекты FX.bat идут по этой лестнице).
-- Уровень должен быть виден в чужих руках.
----------------------------------------------------------------
local BAT_COLORS = {
	{ WOOD, Enum.Material.Wood },
	{ Color3.fromRGB(110, 72, 40), Enum.Material.Wood },
	{ Color3.fromRGB(214, 58, 58), Enum.Material.SmoothPlastic },
	{ CHROME, Enum.Material.Metal },
	{ Color3.fromRGB(240, 196, 60), Enum.Material.Metal },
	{ Color3.fromRGB(186, 96, 255), Enum.Material.Neon },
}

-- БИТА СТОИТ СТОЙМЯ. Шаблоны лежат вдоль −Z ручки (вперёд по руке), как
-- любой инструмент, и в штатной позе бита торчала горизонтально вперёд.
-- Владелец: «держать вертикально». Поворот на 90° вокруг X кладёт
-- −Z шаблона на +Y ручки: набалдашник под кулаком, ствол вверх — как
-- классический меч. Хват двумя руками и замах — Pose.luau + BatPose.
local BAT_UP = CFrame.Angles(math.rad(90), 0, 0)

-- ПОСЛЕДНЯЯ БИТА — ОБСИДИАН, ЗОЛОТО И ФИОЛЕТОВОЕ ЯДРО, СОБРАНА ИЗ ДЕТАЛЕЙ
-- (сентябрь 2026; владелец: «измени модельку биты последней, потому что
-- тоже выглядит так себе» и «хорошие эффекты на биту»). Первая версия
-- одевала золотой меш bat4 обручами и молниями и читалась «так же, только
-- с кольцами»: у bat4 тело — Part со SpecialMesh, и снятие TextureID
-- с MeshPart его не касалось (бита оставалась золотой), а обручи считались
-- от габарита КОРОБКИ (1.23 при видимом стволе 0.35) и парили вокруг.
-- Теперь у последней биты свой силуэт, меш не нужен вовсе: кожаная
-- рукоять (сама ручка — видимый блок), золотой самоцвет-набалдашник,
-- золотая гарда ромбом, обсидиановая шейка, золотой воротник, ствол —
-- четыре обсидиановые пластины вокруг НЕОНОВОГО ЯДРА (в швах между ними
-- ядро светит наружу, по каждой пластине — трещина-молния декалью:
-- декаль не деталь), золотой венец и неоновый кристалл-навершие. Ровно
-- двенадцать деталей — потолок сборки персонажа, — все Massless,
-- приварены к ручке. Пропорции: барабан 1.3 в диаметре при шейке 0.46,
-- как у настоящей биты, длина от острия набалдашника до острия навершия
-- 5.9. Эффекты (орбиты, искры, плазма, пульс навершия, слэш) — FX.bat
-- по атрибутам ручки BarrelY0/BarrelY1/BarrelR и детали Core.
--
-- Что добыто: неон (96, 30, 200) на экране читается фиолетовым, а
-- (138, 58, 245) — уже маджентой (неон выбеливает насыщенное, брать
-- темнее, чем хочется — то же правило, что у порога калитки);
-- ForceField на кристалле — бледно-голубая пелена, Glass — тусклый
-- сиреневый, неон плоский, но светится: с ореолом частиц читается
-- самоцветом. Куб вершиной вверх — поворот вокруг (−1, 0, 1) на
-- acos(1/√3): пространственная диагональ ложится на вертикаль, и куб
-- читается октаэдром-самоцветом.
local OBSIDIAN = Color3.fromRGB(26, 22, 38)
local GRIP_LEATHER = Color3.fromRGB(44, 36, 62)
local GOLD = Color3.fromRGB(255, 200, 64)
local VIOLET = Color3.fromRGB(96, 30, 200)         -- неон: на экране фиолетовый
local VIOLET_LIGHT = Color3.fromRGB(190, 130, 255) -- декали и аддитивные ленты
local CRACK = "rbxassetid://115065503335017"       -- своя молния 256×1024, белая на прозрачном
local GEM = CFrame.fromAxisAngle(Vector3.new(-1, 0, 1).Unit, math.acos(1 / math.sqrt(3)))

-- Габарит биты в осях ручки: бита лежит по +Y (BAT_UP), толщина по X/Z.
-- Считается по углам коробок всех деталей, кроме ручки.
local function batBounds(tool: Tool, h: BasePart): (number, number, number)
	local minY, maxY, thick = math.huge, -math.huge, 0
	for _, d in ipairs(tool:GetChildren()) do
		if d:IsA("BasePart") and d ~= h then
			local rel = h.CFrame:ToObjectSpace(d.CFrame)
			local half = d.Size / 2
			for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
				local c = rel:PointToWorldSpace(Vector3.new(sx * half.X, sy * half.Y, sz * half.Z))
				minY, maxY = math.min(minY, c.Y), math.max(maxY, c.Y)
				thick = math.max(thick, math.abs(c.X), math.abs(c.Z))
			end end end
		end
	end
	return minY, maxY, thick
end

local function finalBat(tool: Tool)
	-- ручка — и есть рукоять: видимый кожаный блок в ладони, ладонь в середине
	local h = handle(tool, Vector3.new(0.42, 1.4, 0.42), GRIP_LEATHER, Enum.Material.Leather)
	add(tool, h, Vector3.new(0.46, 0.46, 0.46), CFrame.new(0, -0.96, 0) * GEM, GOLD, Enum.Material.Metal).Name = "Pommel"
	add(tool, h, Vector3.new(0.74, 0.16, 0.74), CFrame.new(0, 0.78, 0) * CFrame.Angles(0, math.rad(45), 0), GOLD, Enum.Material.Metal).Name = "Guard"
	add(tool, h, Vector3.new(0.95, 0.46, 0.46), CFrame.new(0, 1.33, 0) * UPRIGHT, OBSIDIAN, nil, Enum.PartType.Cylinder).Name = "Neck"
	add(tool, h, Vector3.new(0.2, 1.0, 1.0), CFrame.new(0, 1.82, 0) * UPRIGHT, GOLD, Enum.Material.Metal, Enum.PartType.Cylinder).Name = "Collar"
	-- барабан: ядро чуть длиннее пластин, чтобы светить и в венце
	local y0, y1, r = 1.9, 4.0, 0.63
	local core = add(tool, h, Vector3.new(y1 - y0 + 0.3, 0.6, 0.6), CFrame.new(0, (y0 + y1) / 2 + 0.05, 0) * UPRIGHT, VIOLET, Enum.Material.Neon, Enum.PartType.Cylinder)
	core.Name = "Core"
	for i = 0, 3 do
		-- пластина наклонена на 3.5°: верх ствола шире низа, как у биты
		local slab = add(tool, h, Vector3.new(0.32, y1 - y0, 0.54),
			CFrame.new(0, (y0 + y1) / 2, 0) * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0.45, 0, 0) * CFrame.Angles(0, 0, math.rad(-3.5)),
			OBSIDIAN)
		slab.Name = "Slab" .. i
		local crack = Instance.new("Decal")
		crack.Name = "Crack"
		crack.Face = Enum.NormalId.Right -- наружная грань пластины (её +X смотрит от оси)
		crack.Texture = CRACK
		crack.Color3 = VIOLET_LIGHT
		crack.Transparency = 0.05
		crack.Parent = slab
	end
	add(tool, h, Vector3.new(0.16, 1.3, 1.3), CFrame.new(0, y1 + 0.02, 0) * UPRIGHT, GOLD, Enum.Material.Metal, Enum.PartType.Cylinder).Name = "Crown"
	-- навершие темнее ядра: крупный неон вблизи уезжает в маджента, тёмный держит фиолет
	add(tool, h, Vector3.new(0.52, 0.52, 0.52), CFrame.new(0, y1 + 0.44, 0) * GEM, Color3.fromRGB(80, 22, 185), Enum.Material.Neon).Name = "Tip"
	-- FX.bat читает, где барабан: орбиты и плазма ложатся по нему, а не по габариту
	h:SetAttribute("BarrelY0", y0)
	h:SetAttribute("BarrelY1", y1)
	h:SetAttribute("BarrelR", r)
end

-- Слэш по стволу (Trail, выключен до замаха), огонь на торце по уровню
-- и всё живое на последней бите — FX.bat.
local function dressBat(tool: Tool, level: number)
	local h = tool:FindFirstChild("Handle") :: Part
	if not h then return end
	local minY, maxY, thick = batBounds(tool, h)
	if minY == math.huge then return end
	FX.bat(tool, h, level, minY, maxY, thick)
end

function GearModels.bat(tool: Tool, level: number?)
	if (level or 0) >= 5 then
		-- Последняя ступень — свой силуэт из деталей, шаблон не нужен:
		-- строится одинаково и на сервере, и на клиенте (миниатюра в хотбаре).
		finalBat(tool)
		dressBat(tool, 5)
		return tool
	end
	local lvl = math.clamp((level or 0) + 1, 1, #TEMPLATES.bat)
	if fromTemplate(tool, TEMPLATES.bat[lvl], BAT_UP) then
		dressBat(tool, level or 0)
		return tool
	end
	local c = BAT_COLORS[math.clamp((level or 0) + 1, 1, #BAT_COLORS)]
	local color, material = c[1], c[2]
	-- Ручка — БЛОК, не цилиндр: движок ставит Handle по своим осям, и поворот,
	-- заданный при постройке, не переживает экипировку. Цилиндр лёг бы
	-- вдоль руки поперёк. Ладонь держит середину рукояти, набалдашник назад.
	local h = handle(tool, Vector3.new(0.44, 0.44, 0.44), INK)
	add(tool, h, Vector3.new(0.44, 0.44, 1.3), BAT_UP * ALONG_Z, INK, nil, Enum.PartType.Cylinder)                                   -- рукоять
	add(tool, h, Vector3.new(0.62, 0.62, 0.26), BAT_UP * CFrame.new(0, 0, 0.78) * ALONG_Z, INK, nil, Enum.PartType.Cylinder)         -- набалдашник
	add(tool, h, Vector3.new(0.5, 0.5, 0.4), BAT_UP * CFrame.new(0, 0, -0.55) * ALONG_Z, Color3.fromRGB(230, 230, 236), nil, Enum.PartType.Cylinder) -- обмотка
	add(tool, h, Vector3.new(0.66, 0.66, 1.1), BAT_UP * CFrame.new(0, 0, -1.25) * ALONG_Z, color, material, Enum.PartType.Cylinder)  -- сужение
	add(tool, h, Vector3.new(0.92, 0.92, 1.9), BAT_UP * CFrame.new(0, 0, -2.7) * ALONG_Z, color, material, Enum.PartType.Cylinder)   -- ствол
	add(tool, h, Vector3.new(0.92, 0.92, 0.92), BAT_UP * CFrame.new(0, 0, -3.65), color, material, Enum.PartType.Ball)              -- торец
	if (level or 0) >= 3 then
		add(tool, h, Vector3.new(0.98, 0.98, 0.22), BAT_UP * CFrame.new(0, 0, -2.0) * ALONG_Z, Color3.new(1, 1, 1), Enum.Material.Neon, Enum.PartType.Cylinder)
	end
	dressBat(tool, level or 0)
	return tool
end

----------------------------------------------------------------
-- Луч замедления: коробчатый пистолет с неоновой катушкой
----------------------------------------------------------------
function GearModels.ray(tool: Tool)
	if fromTemplate(tool, "ray") then return tool end
	local neon = Color3.fromRGB(86, 210, 250)
	local h = handle(tool, Vector3.new(0.42, 0.9, 0.5), INK)
	add(tool, h, Vector3.new(0.56, 0.52, 1.7), CFrame.new(0, 0.6, -0.45), Color3.fromRGB(230, 232, 240))       -- корпус
	add(tool, h, Vector3.new(0.34, 0.34, 0.9), CFrame.new(0, 0.66, -1.7) * ALONG_Z, CHROME, Enum.Material.Metal, Enum.PartType.Cylinder) -- ствол
	add(tool, h, Vector3.new(0.78, 0.78, 0.26), CFrame.new(0, 0.66, -1.2) * ALONG_Z, neon, Enum.Material.Neon, Enum.PartType.Cylinder)   -- катушка
	add(tool, h, Vector3.new(0.44, 0.44, 0.44), CFrame.new(0, 0.66, -2.2), neon, Enum.Material.Neon, Enum.PartType.Ball)                 -- дуло
	add(tool, h, Vector3.new(0.3, 0.16, 0.5), CFrame.new(0, 0.95, 0.1), neon, Enum.Material.Neon)                                       -- индикатор
	return tool
end

----------------------------------------------------------------
-- Тазер: короткий, два штыря, искра между ними
----------------------------------------------------------------
function GearModels.taser(tool: Tool)
	if fromTemplate(tool, "taser") then return tool end
	local neon = Color3.fromRGB(250, 220, 60)
	local h = handle(tool, Vector3.new(0.4, 0.8, 0.46), INK)
	add(tool, h, Vector3.new(0.5, 0.48, 1.2), CFrame.new(0, 0.5, -0.3), Color3.fromRGB(240, 196, 40))            -- корпус
	for side = -1, 1, 2 do
		add(tool, h, Vector3.new(0.12, 0.12, 0.5), CFrame.new(side * 0.15, 0.52, -1.1) * ALONG_Z, CHROME, Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	add(tool, h, Vector3.new(0.34, 0.34, 0.34), CFrame.new(0, 0.52, -1.36), neon, Enum.Material.Neon, Enum.PartType.Ball) -- искра
	return tool
end

----------------------------------------------------------------
-- Ловушка в руке: сложенная — блин с зубцами, ладонь держит снизу
----------------------------------------------------------------
function GearModels.trap(tool: Tool)
	if fromTemplate(tool, "trap") then return tool end
	local green = Color3.fromRGB(140, 230, 86)
	local h = handle(tool, Vector3.new(0.5, 0.2, 0.5), INK)
	add(tool, h, Vector3.new(0.16, 1.5, 1.5), CFrame.new(0, 0.2, -0.4) * UPRIGHT, green, Enum.Material.Neon, Enum.PartType.Cylinder)
	add(tool, h, Vector3.new(0.18, 1.0, 1.0), CFrame.new(0, 0.24, -0.4) * UPRIGHT, green:Lerp(INK, 0.35), nil, Enum.PartType.Cylinder)
	for k = 0, 3 do
		local a = k * math.pi / 2
		add(tool, h, Vector3.new(0.22, 0.4, 0.14),
			CFrame.new(0, 0.3, -0.4) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.2, 0.62) * CFrame.Angles(math.rad(-30), 0, 0),
			Color3.fromRGB(230, 232, 240), Enum.Material.Metal)
	end
	return tool
end

----------------------------------------------------------------
-- Крюк: ствол, трёхпалый крюк, моток троса сбоку
----------------------------------------------------------------
function GearModels.grapple(tool: Tool)
	if fromTemplate(tool, "grapple") then return tool end
	local steel = Color3.fromRGB(150, 156, 168)
	local h = handle(tool, Vector3.new(0.42, 0.9, 0.5), INK)
	add(tool, h, Vector3.new(0.62, 0.6, 1.4), CFrame.new(0, 0.55, -0.4), Color3.fromRGB(210, 150, 80))           -- корпус
	add(tool, h, Vector3.new(0.5, 0.5, 0.8), CFrame.new(0, 0.55, -1.4) * ALONG_Z, steel, Enum.Material.Metal, Enum.PartType.Cylinder) -- ствол
	add(tool, h, Vector3.new(0.2, 0.2, 0.7), CFrame.new(0, 0.55, -2.0) * ALONG_Z, steel, Enum.Material.Metal, Enum.PartType.Cylinder)  -- стержень
	for k = 0, 2 do
		local a = k * 2 * math.pi / 3
		add(tool, h, Vector3.new(0.14, 0.14, 0.6),
			CFrame.new(0, 0.55, -2.3) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.22, 0) * CFrame.Angles(math.rad(-40), 0, 0),
			steel, Enum.Material.Metal)                                                                              -- когти
	end
	add(tool, h, Vector3.new(0.3, 0.8, 0.8), CFrame.new(0.5, 0.45, -0.1), Color3.fromRGB(196, 176, 130), nil, Enum.PartType.Cylinder) -- моток
	return tool
end

----------------------------------------------------------------
-- Плащ: в руке — амулет: мутный шар с ядром и кольцом
----------------------------------------------------------------
function GearModels.cloak(tool: Tool)
	if fromTemplate(tool, "cloak") then return tool end
	local violet = Color3.fromRGB(180, 120, 250)
	local h = handle(tool, Vector3.new(0.5, 0.2, 0.5), INK)
	local orb = add(tool, h, Vector3.new(1.0, 1.0, 1.0), CFrame.new(0, 0.62, -0.35), violet, Enum.Material.Glass, Enum.PartType.Ball)
	orb.Transparency = 0.45
	add(tool, h, Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 0.62, -0.35), Color3.new(1, 1, 1), Enum.Material.Neon, Enum.PartType.Ball)
	add(tool, h, Vector3.new(0.12, 1.3, 1.3), CFrame.new(0, 0.62, -0.35) * ALONG_Z, violet, Enum.Material.Neon, Enum.PartType.Cylinder)
	return tool
end

----------------------------------------------------------------
-- Посох обмена: древко, обойма на конце, кольцо-портал с двумя шарами —
-- синий и оранжевый, «ты» и «он», — и белая перекладина между ними.
-- Шаблона в GearMeshes у него НЕТ (владелец не выбирал), поэтому в руке
-- у всех — именно эта сборка, а не запасной путь.
--
-- ЦИЛИНДР ЛЕЖИТ ВДОЛЬ ЛОКАЛЬНОЙ X: под ALONG_Z длина — ПЕРВОЕ число
-- Size, диаметр — два остальных. Первая версия писала (d, d, длина),
-- и древко выходило шайбой в 0.3 студа, обойма — прутиком, а кольцо
-- висело в трёх студах перед кулаком без древка под ним (снято в Edit
-- на модели ×4). Тот же промах уже записан правилом в NOTES.md.
----------------------------------------------------------------
function GearModels.swap(tool: Tool)
	if fromTemplate(tool, "swap") then return tool end
	local blue = Color3.fromRGB(110, 180, 255)
	local orange = Color3.fromRGB(255, 170, 70)
	local h = handle(tool, Vector3.new(0.42, 0.42, 1.0), INK)
	add(tool, h, Vector3.new(3.6, 0.3, 0.3), CFrame.new(0, 0, -0.6) * ALONG_Z, Color3.fromRGB(88, 62, 40), Enum.Material.Wood, Enum.PartType.Cylinder)  -- древко: z от −2.4 до +1.2
	add(tool, h, Vector3.new(0.34, 0.34, 0.34), CFrame.new(0, 0, 1.25), CHROME, Enum.Material.Metal, Enum.PartType.Ball)                                -- набалдашник
	add(tool, h, Vector3.new(0.24, 0.5, 0.5), CFrame.new(0, 0, -2.3) * ALONG_Z, CHROME, Enum.Material.Metal, Enum.PartType.Cylinder)                    -- обойма
	add(tool, h, Vector3.new(0.14, 1.6, 1.6), CFrame.new(0, 0, -3.0) * ALONG_Z, CHROME, Enum.Material.Metal, Enum.PartType.Cylinder)                   -- кольцо (диск)
	local ringHole = add(tool, h, Vector3.new(0.2, 1.25, 1.25), CFrame.new(0, 0, -3.0) * ALONG_Z, INK, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	ringHole.Transparency = 0.15
	add(tool, h, Vector3.new(0.55, 0.55, 0.55), CFrame.new(-0.4, 0.25, -3.0), blue, Enum.Material.Neon, Enum.PartType.Ball)     -- «ты»
	add(tool, h, Vector3.new(0.55, 0.55, 0.55), CFrame.new(0.4, -0.25, -3.0), orange, Enum.Material.Neon, Enum.PartType.Ball)   -- «он»
	-- перекладина от шара к шару: брус в плоскости кольца, наклон под
	-- отрезок между их центрами (0.8 по X, −0.5 по Y — это −32°); толще
	-- тёмного диска (0.2), иначе тонет в нём и не виден ни с одной стороны
	add(tool, h, Vector3.new(0.9, 0.1, 0.26), CFrame.new(0, 0, -3.0) * CFrame.Angles(0, 0, math.rad(-32)), Color3.new(1, 1, 1), Enum.Material.Neon)
	return tool
end

----------------------------------------------------------------
-- Громовой посох: длинный, кристалл с зигзагом на конце
----------------------------------------------------------------
function GearModels.thunder(tool: Tool)
	if fromTemplate(tool, "thunder") then return tool end
	local sky = Color3.fromRGB(120, 200, 255)
	local h = handle(tool, Vector3.new(0.42, 0.42, 1.0), INK)
	add(tool, h, Vector3.new(0.32, 0.32, 4.6), CFrame.new(0, 0, -0.9) * ALONG_Z, Color3.fromRGB(70, 60, 90), Enum.Material.Metal, Enum.PartType.Cylinder) -- древко
	add(tool, h, Vector3.new(0.9, 0.9, 0.16), CFrame.new(0, 0, -3.05) * ALONG_Z, CHROME, Enum.Material.Metal, Enum.PartType.Cylinder)                    -- обод
	add(tool, h, Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 0, -3.4), sky, Enum.Material.Neon, Enum.PartType.Ball)                                        -- кристалл
	add(tool, h, Vector3.new(0.18, 0.18, 0.9), CFrame.new(0, 0.2, -3.95) * CFrame.Angles(math.rad(35), 0, 0), Color3.new(1, 1, 1), Enum.Material.Neon)   -- зигзаг
	add(tool, h, Vector3.new(0.18, 0.18, 0.9), CFrame.new(0, -0.2, -4.4) * CFrame.Angles(math.rad(-35), 0, 0), Color3.new(1, 1, 1), Enum.Material.Neon)
	return tool
end

----------------------------------------------------------------
-- Остановка времени: секундомер циферблатом вверх
----------------------------------------------------------------
function GearModels.timestop(tool: Tool)
	if fromTemplate(tool, "timestop") then return tool end
	local h = handle(tool, Vector3.new(0.5, 0.2, 0.5), INK)
	add(tool, h, Vector3.new(0.14, 1.5, 1.5), CFrame.new(0, 0.18, -0.35) * UPRIGHT, Color3.fromRGB(60, 64, 80), Enum.Material.Metal, Enum.PartType.Cylinder) -- корпус
	add(tool, h, Vector3.new(0.12, 1.3, 1.3), CFrame.new(0, 0.3, -0.35) * UPRIGHT, Color3.fromRGB(240, 240, 250), Enum.Material.Neon, Enum.PartType.Cylinder) -- циферблат
	add(tool, h, Vector3.new(0.08, 0.05, 0.55), CFrame.new(0, 0.38, -0.55), INK)                                                          -- стрелка
	add(tool, h, Vector3.new(0.16, 0.16, 0.16), CFrame.new(0, 0.38, -0.35), INK, nil, Enum.PartType.Ball)                                 -- ось
	add(tool, h, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0.3, -1.15) * ALONG_Z, CHROME, Enum.Material.Metal, Enum.PartType.Cylinder)    -- головка
	return tool
end

----------------------------------------------------------------
-- Ловушка на земле: клеевая лужа с зубцами по кругу
----------------------------------------------------------------
function GearModels.trapWorld(color: Color3): Model
	local m = Instance.new("Model")
	m.Name = "Trap"
	local root = part(m, Vector3.new(0.12, 7, 7), CFrame.new() * UPRIGHT, color, Enum.Material.Neon, Enum.PartType.Cylinder)
	root.Transparency = 0.4
	root.Anchored = true
	local inner = part(m, Vector3.new(0.14, 4.6, 4.6), CFrame.new(0, 0.02, 0) * UPRIGHT, color:Lerp(INK, 0.35), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	inner.Anchored = true
	for k = 0, 5 do
		local a = k * math.pi / 3
		local tooth = part(m, Vector3.new(0.5, 0.8, 0.3),
			CFrame.Angles(0, a, 0) * CFrame.new(0, 0.4, 3.1) * CFrame.Angles(math.rad(-28), 0, 0),
			Color3.fromRGB(230, 232, 240), Enum.Material.Metal)
		tooth.Anchored = true
	end
	m.PrimaryPart = root
	return m
end

return GearModels
