-- ДЕКОРАЦИИ НАД ЛОКАЦИЯМИ 4…10 — океан, сакура, грибы, кристаллы, вулкан,
-- космос, небо
-- (19 сентября 2026; владелец: «над локацией должно что-то быть, чтобы
-- не пусто; на океане простенькое, с сакуры интереснее и так далее;
-- не мешает подбирать семечки — просто сверху, над стенами, с эффектами»).
-- Замысел по локациям — docs/sky-cosmos.md, «Декорации НАД прежними
-- локациями»: океан — стайка рыб кружит на кольце, две чайки выше, в центре
-- маяк-буй с медленным лучом; сакура — грозди бумажных фонарей под
-- полумесяцем, лепестки; грибы — парящие грибы-медузы всплывают
-- и опускаются, споры, нити мицелия между ними; кристаллы — кольцо
-- кристаллов вокруг светящегося ядра, столб света вниз, искры; вулкан —
-- кольцо дыма и орбита раскалённых глыб вокруг лавовой сферы, угли.
-- Локации 9–10 (20 сентября 2026): космос — планета с полосами, кольцами
-- и двумя лунами на орбитах, пояс астероидов, комета с хвостом через
-- коридор, туманность, звёзды; небо — солнце с веером лучей, радуга
-- от стены до стены, облака-острова с домиками, шары, мельница, падающие
-- звёзды; у обеих — ЗАДНИК за стенами (модель `far`), см. блок «9 · КОСМОС
-- и 10 · НЕБО — общие кирпичики».
--
-- Запуск: скопировать ОДНИМ ФАЙЛОМ в src/shared/OverheadTool.luau (Rojo
-- синхронизирует, каталог заводить нельзя), в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.OverheadTool:Clone(); c.Parent = workspace
--   require(c)(); c:Destroy()            -- все семь
--   require(c)({ "sakura" }); c:Destroy() -- одна
-- Файл из src/shared после этого удалить: в игре ему делать нечего.
-- Из песочницы MCP (execute_luau) `require` недоступен: модуль гоняется
-- через loadstring(Source) + setfenv с подменённым require, который читает
-- Config так же, по Source. ChangeHistoryService:SetWaypoint до и после —
-- откат одним Ctrl+Z.
--
-- Что и куда. Сносит и кладёт заново модель `overhead` в
-- Map.Scenery.<n>_<тема>: внутри `static` (Model) — всё неподвижное —
-- и модели-«движки» с атрибутами Spin (рад/с вокруг своей вертикали:
-- вертикаль — локальный +Y невидимой детали Axis, она же PrimaryPart,
-- так что наклонённое кольцо крутится вокруг СВОЕЙ оси, а не мировой)
-- и/или Bob (амплитуда в студах, период 6 с). Крутит их клиент,
-- src/client/Overhead.luau: один PivotTo на модель раз в такт 20 Гц,
-- только в 300 студах от камеры; сервер ничего не тикает.
--
-- Координаты — из Config.zones (z0/z1, центр X 0), ширина коридора —
-- по сегментам Map.Walls, как в build-scenery (порог высоты 30: стены
-- после ужатия 36). Высота — над стенами (36), от 60 до 110, ничего выше
-- 130 (крыша Bounds на 150) и НИЧЕГО НИЖЕ 55 над коридором — маяки нор
-- бьют до 72, семечки подбираются лучом, и всё здесь CanCollide = false,
-- CanQuery = false, CanTouch = false: ни луч, ни персонаж этого не видят.
-- Масштаб крупный: с земли из-под стены в 36 деталь читается от 6 студов,
-- поэтому рыба 7–9 в длину, фонарь 6–8, глыба 6, кристалл 8–11.
-- Ламп не больше одной на локацию (кристаллы, вулкан — на центральном
-- гнезде), эмиттеров не больше четырёх на локацию, все на аттачментах
-- и включены всегда. Локации длинные (878…1727 студов), поэтому
-- у каждой 2–4 ГНЕЗДА по длине: игрок всегда видит одно рядом.
--
-- Доводка глазами (19 сентября 2026, второй агент; первый пересобрать
-- после правок не успел — в месте стояли модели старой версии тула):
-- сакура — под серпом кольцо журавлей танчо (движение у гнезда, где
-- иначе только медленно крутится гроздь); кристаллы — меш crystal_a
-- локации вместо призмы с полусферой (та читалась с земли таблеткой)
-- и четыре гнезда вместо трёх; вулкан — клубы дыма ПО КАСАТЕЛЬНОЙ
-- (по радиусу тор был бусами), плиты корки на поверхности сферы,
-- ядро темнее (неон уводил его в жёлтый); проверка низа — с учётом Bob.

local CHS = game:GetService("ChangeHistoryService")
local Map = workspace.Map
local Scenery = Map.Scenery
local Walls = Map.Walls
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local BLOCK, BALL, CYL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local NEON, GLASS, PLASTIC, SLATE = Enum.Material.Neon, Enum.Material.Glass, Enum.Material.SmoothPlastic, Enum.Material.Slate
local function C(r, g, b) return Color3.fromRGB(r, g, b) end

local Y_MIN, Y_MAX = 55, 130      -- ничего ниже и ничего выше (проверяется после постройки)
local BOB_PERIOD = 6              -- период Bob, с (тот же в клиенте)

-- Текстуры частиц — те же id, что в FX.TEX (модуль сюда не тянем:
-- строитель гоняется из песочницы без require)
local TEX = {
	star = "rbxasset://textures/particles/sparkles_main.dds",
	puff = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	ember = "rbxasset://textures/particles/explosion01_core_main.dds",
	petal = "rbxassetid://6602413638",
}

----------------------------------------------------------------
-- набор
----------------------------------------------------------------
local function part(parent, shape, size, cf, color, mat, extra)
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or PLASTIC
	-- эллипсоид: Ball рисует шар по наименьшей стороне, неравные стороны —
	-- только Block с SpecialMesh Sphere
	if shape == BALL and (size.X ~= size.Y or size.Y ~= size.Z) then
		p.Shape = BLOCK
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	if extra then for k, v in pairs(extra) do p[k] = v end end
	p.Parent = parent
	return p
end

-- рама с локальной X вдоль a→b (цилиндр лежит вдоль локальной X);
-- lookAt на вертикали вырождается, поэтому «верх» подбирается сам
local function frameX(a, b)
	local dir = (b - a)
	local len = dir.Magnitude
	dir = dir / len
	local up = math.abs(dir.Y) > 0.99 and Vector3.zAxis or Vector3.yAxis
	local y = (up - dir * up:Dot(dir)).Unit
	return CFrame.fromMatrix((a + b) / 2, dir, y), len
end

-- стержень от a до b
local function rod(parent, a, b, d, color, mat, extra)
	local cf, len = frameX(a, b)
	return part(parent, CYL, Vector3.new(len, d, d), cf, color, mat, extra)
end

-- вертикальный цилиндр: диаметр d, высота h, центр в pos
local function cylV(parent, d, h, pos, color, mat, extra)
	return part(parent, CYL, Vector3.new(h, d, d), CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), color, mat, extra)
end

-- сужающаяся трубка по точкам с шаром в каждом стыке
local function tube(parent, pts, r0, r1, color, mat, extra)
	local n = #pts
	for i = 1, n - 1 do
		local t0, t1 = (i - 1) / (n - 1), i / (n - 1)
		local d0, d1 = (r0 + (r1 - r0) * t0) * 2, (r0 + (r1 - r0) * t1) * 2
		rod(parent, pts[i], pts[i + 1], (d0 + d1) / 2, color, mat, extra)
		if i < n - 1 then
			part(parent, BALL, Vector3.new(d1, d1, d1), CFrame.new(pts[i + 1]), color, mat, extra)
		end
	end
end

-- Модель-«движок»: невидимая ось Axis — PrimaryPart, вокруг её +Y крутит
-- клиент (Spin), по мировой Y качает (Bob). cf — рама оси: наклонённое
-- кольцо задаёт наклон здесь, и крутится оно вокруг своей нормали.
local function mover(parent, name, cf, spin, bob)
	local m = Instance.new("Model")
	m.Name = name
	local axis = part(m, BLOCK, Vector3.new(1, 1, 1), cf, C(255, 255, 255))
	axis.Name = "Axis"
	axis.Transparency = 1
	m.PrimaryPart = axis
	if spin and spin ~= 0 then m:SetAttribute("Spin", spin) end
	if bob and bob ~= 0 then m:SetAttribute("Bob", bob) end
	m.Parent = parent
	return m
end

local function att(parent, name, pos)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = pos or Vector3.zero
	a.Parent = parent
	return a
end

local function ns2(a, b)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end
local function ns3(a, b, c)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.5, b), NumberSequenceKeypoint.new(1, c) })
end

-- эмиттер на аттачменте; props — свойства ParticleEmitter как есть
local function emitter(a, props)
	local pe = Instance.new("ParticleEmitter")
	pe.LightInfluence = 0
	for k, v in pairs(props) do pe[k] = v end
	pe.Enabled = true
	pe.Parent = a
	return pe
end

-- лента между двумя аттачментами, всегда лицом к камере
local function beam(a0, a1, color, w0, w1, tr, emission, name)
	local b = Instance.new("Beam")
	b.Name = name or "Beam"
	b.Attachment0, b.Attachment1 = a0, a1
	b.Color = ColorSequence.new(color)
	b.Width0, b.Width1 = w0, w1
	b.FaceCamera = true
	b.LightEmission = emission or 0.8
	b.LightInfluence = 0
	b.Transparency = tr
	b.Parent = a0.Parent
	return b
end

-- Сегменты стен — как в build-scenery, но с порогом 30: стены после ужатия 36.
local function segments(side)
	local list = {}
	for _, p in ipairs(Walls:GetDescendants()) do
		if p:IsA("BasePart") and p.Size.Y > 30 and p.Size.Z > p.Size.X and (p.Position.X > 0) == (side > 0) and p.Position.Z > 500 then
			local face = side > 0 and (p.Position.X - p.Size.X / 2) or (p.Position.X + p.Size.X / 2)
			table.insert(list, { z0 = p.Position.Z - p.Size.Z / 2, z1 = p.Position.Z + p.Size.Z / 2, face = face })
		end
	end
	table.sort(list, function(a, b) return a.z0 < b.z0 end)
	return list
end
local SEGS = { [1] = segments(1), [-1] = segments(-1) }
-- полуширина коридора на этом Z (по внутренней грани правой и левой стены)
local function halfWidth(z)
	local best = 0
	for side = -1, 1, 2 do
		local hit, bd, near = nil, math.huge, nil
		for _, s in ipairs(SEGS[side]) do
			if z >= s.z0 and z <= s.z1 then hit = s.face break end
			local d = math.min(math.abs(z - s.z0), math.abs(z - s.z1))
			if d < bd then bd, near = d, s.face end
		end
		local face = hit or near or (side * 60)
		best = math.max(best, math.abs(face))
	end
	return best
end

local function count(model)
	local n = 0
	for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	return n
end

-- наименьший и наибольший Y любой детали с учётом поворота (проекция полуосей)
local function extent(model)
	local lo, hi = math.huge, -math.huge
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			local cf, size = p.CFrame, p.Size
			local _, _, _, _, _, _, r10, r11, r12 = cf:GetComponents()
			local half = (math.abs(r10) * size.X + math.abs(r11) * size.Y + math.abs(r12) * size.Z) * 0.5
			lo = math.min(lo, cf.Position.Y - half)
			hi = math.max(hi, cf.Position.Y + half)
		end
	end
	return lo, hi
end

-- точки гнёзд по длине локации: доли f от z0 до z1
local function siteZ(zone, f) return zone.z0 + (zone.z1 - zone.z0) * f end

-- рама «лицом по ходу»: −Z смотрит в dir (нос рыбы, чайки)
local function facing(pos, dir)
	return CFrame.lookAt(pos, pos + dir)
end

-- направление хода точки p под положительным Spin вокруг +Y рамы оси
local function tangent(axisCF, localPos)
	local a = axisCF * localPos
	local b = axisCF * (CFrame.Angles(0, 0.01, 0) * localPos)
	return (b - a).Unit
end

----------------------------------------------------------------
-- 4 · ОКЕАН — стайка рыб на кольце, две чайки выше, маяк-буй на облаке
----------------------------------------------------------------
local function fish(parent, cf, k, tone)
	-- тело вдоль −Z рамы (нос вперёд), хвост-плавник в плоскости YZ сзади,
	-- спинной плавник сверху; k — размер, 0.8…1.3
	part(parent, BALL, Vector3.new(3.2, 2.6, 8.0) * k, cf, tone)
	part(parent, BALL, Vector3.new(0.7, 3.4, 2.8) * k, cf * CFrame.new(0, 0.2 * k, 4.6 * k), tone)
	part(parent, BALL, Vector3.new(0.7, 2.0, 3.0) * k, cf * CFrame.new(0, 1.5 * k, -0.4 * k), tone)
end

local function gull(parent, cf)
	local white, grey = C(244, 246, 250), C(150, 160, 175)
	part(parent, BALL, Vector3.new(1.8, 1.6, 5.2), cf, white)
	-- крылья буквой V: плоские эллипсоиды, приподнятые на 22°
	part(parent, BALL, Vector3.new(6.4, 0.5, 2.6), cf * CFrame.new(-3.2, 0.9, -0.2) * CFrame.Angles(0, 0, math.rad(22)), grey)
	part(parent, BALL, Vector3.new(6.4, 0.5, 2.6), cf * CFrame.new(3.2, 0.9, -0.2) * CFrame.Angles(0, 0, math.rad(-22)), grey)
end

local function oceanSite(root, rng, x, y, z, R, spin)
	-- кольцо рыб: 12 штук, высота гуляет волной по кольцу, размер и тон свои
	local axisCF = CFrame.new(x, y, z)
	local ring = mover(root, "fish_ring", axisCF, spin)
	local tones = { C(44, 78, 112), C(58, 96, 128), C(36, 66, 96) }
	local n = 12
	for i = 1, n do
		local a = (i - 1) / n * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
		local r = R + rng:NextNumber(-3, 3)
		local lp = Vector3.new(math.cos(a) * r, math.sin(a * 2) * 2.6, math.sin(a) * r)
		local wp = axisCF * lp
		-- ход по знаку Spin: при отрицательном кольцо идёт против касательной
		local dir = tangent(axisCF, lp) * (spin > 0 and 1 or -1)
		local k = rng:NextNumber(0.95, 1.4)
		-- лёгкий крен к центру кольца, как у стайки на вираже
		fish(ring, facing(wp, dir) * CFrame.Angles(0, 0, math.rad(-14)), k, tones[(i % 3) + 1])
	end
	-- чайки: своё кольцо выше, медленнее и в другую сторону, чуть покачиваются
	local gAxis = CFrame.new(x, y + 20, z)
	local gSpin = -spin * 0.55
	local gulls = mover(root, "gulls", gAxis, gSpin, 1.5)
	for i = 0, 1 do
		local a = i * math.pi + 0.6
		local lp = Vector3.new(math.cos(a) * (R - 8), 0, math.sin(a) * (R - 8))
		gull(gulls, facing(gAxis * lp, tangent(gAxis, lp) * (gSpin > 0 and 1 or -1)))
	end
end

local function buoy(root, x, y, z)
	local st = root.static
	-- облако-подставка: четыре белых клуба, низ не ниже Y_MIN + 2
	local cloud = C(246, 248, 252)
	part(st, BALL, Vector3.new(20, 8, 17), CFrame.new(x, y - 6, z), cloud)
	part(st, BALL, Vector3.new(13, 7, 12), CFrame.new(x - 8, y - 5, z + 3), cloud)
	part(st, BALL, Vector3.new(12, 6.5, 11), CFrame.new(x + 8, y - 5.5, z - 3), cloud)
	part(st, BALL, Vector3.new(10, 5.5, 9), CFrame.new(x + 2, y - 4, z + 7), cloud)
	-- корпус буя: красный низ, белая полоса, красный верх
	local red, white, iron = C(214, 52, 44), C(240, 236, 226), C(60, 62, 70)
	part(st, BALL, Vector3.new(11, 6, 11), CFrame.new(x, y - 1, z), red)
	cylV(st, 11, 3, Vector3.new(x, y + 1.5, z), white)
	cylV(st, 9, 3, Vector3.new(x, y + 4.5, z), red)
	-- клетка фонаря: четыре прута и кольцо; сплошной короб прятал бы свет
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		rod(st, Vector3.new(x + math.cos(a) * 3.2, y + 6, z + math.sin(a) * 3.2), Vector3.new(x + math.cos(a) * 3.2, y + 15, z + math.sin(a) * 3.2), 0.8, iron)
	end
	cylV(st, 8, 0.9, Vector3.new(x, y + 15.2, z), iron)
	cylV(st, 6, 1.6, Vector3.new(x, y + 16.4, z), iron)
	part(st, BALL, Vector3.new(2.4, 2.4, 2.4), CFrame.new(x, y + 17.8, z), red, NEON)
	-- фонарь с лучом — своя модель, крутится: луч сидит на аттачментах
	-- фонаря и едет вместе с ним
	local lamp = mover(root, "beacon", CFrame.new(x, y + 10.5, z), 0.45)
	local warm = C(255, 214, 120)
	local core = part(lamp, BLOCK, Vector3.new(4.2, 5, 4.2), CFrame.new(x, y + 10.5, z), warm, NEON)
	local a0 = att(core, "BeamA", Vector3.new(1.5, 0, 0))
	local a1 = att(core, "BeamB", Vector3.new(58, -2, 0))
	beam(a0, a1, warm, 3, 16, NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.6, 0.7), NumberSequenceKeypoint.new(1, 1),
	}), 0.8, "Ray")
	-- блики у фонаря — единственный эмиттер океана
	emitter(att(core, "Glints"), {
		Texture = TEX.star, Color = ColorSequence.new(warm), LightEmission = 1,
		Rate = 3, Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(1, 2.5),
		SpreadAngle = Vector2.new(180, 180), Size = ns2(2.2, 0), Transparency = ns2(0.1, 1),
		RotSpeed = NumberRange.new(-90, 90),
	})
end

local function buildOcean(zone, root)
	local rng = Random.new(4004)
	-- два кольца рыб по краям, буй в середине; кольцо в 36 при полуширине
	-- 62–68 лежит над коридором целиком
	for _, f in ipairs({ 0.22, 0.78 }) do
		local z = siteZ(zone, f)
		oceanSite(root, rng, 0, 68, z, math.min(36, halfWidth(z) - 14), f < 0.5 and 0.22 or -0.2)
	end
	buoy(root, 0, 66, siteZ(zone, 0.5))
end

----------------------------------------------------------------
-- 5 · САКУРА — грозди бумажных фонарей под полумесяцем, лепестки
----------------------------------------------------------------
local LANTERN_TONES = { C(214, 52, 44), C(240, 130, 40), C(236, 106, 140), C(232, 168, 48), C(168, 58, 122) }

local function lantern(parent, pos, d, h, tone, round)
	local cap = C(64, 36, 30)
	if round then
		part(parent, BALL, Vector3.new(d, h, d), CFrame.new(pos), tone, NEON)
	else
		cylV(parent, d, h, pos, tone, NEON)
	end
	cylV(parent, d * 0.72, 1.0, pos + Vector3.new(0, h / 2 + 0.3, 0), cap)
	cylV(parent, d * 0.62, 0.9, pos - Vector3.new(0, h / 2 + 0.3, 0), cap)
	-- кисточка
	cylV(parent, 1.2, 2.6, pos - Vector3.new(0, h / 2 + 2.0, 0), C(200, 48, 48))
end

local function lanternBunch(root, rng, x, y, z, spin)
	local axisCF = CFrame.new(x, y, z)
	local m = mover(root, "lanterns", axisCF, spin, 2.0)
	local knot = C(64, 36, 30)
	part(m, BALL, Vector3.new(3.4, 3.4, 3.4), axisCF, knot)
	-- три внутренних на коротких нитях, шесть внешних на длинных
	local specs = {}
	for i = 1, 3 do table.insert(specs, { a = (i - 1) / 3 * math.pi * 2, r = 6.5, len = rng:NextNumber(5, 8) }) end
	for i = 1, 6 do table.insert(specs, { a = (i - 0.5) / 6 * math.pi * 2, r = 15, len = rng:NextNumber(8, 14) }) end
	for i, s in ipairs(specs) do
		local d = rng:NextNumber(6.0, 7.4)
		local h = rng:NextNumber(7.0, 9.0)
		local top = Vector3.new(x + math.cos(s.a) * s.r, y - s.len, z + math.sin(s.a) * s.r)
		rod(m, axisCF.Position, top, 0.4, knot)
		lantern(m, top - Vector3.new(0, h / 2 + 0.6, 0), d, h, LANTERN_TONES[(i % #LANTERN_TONES) + 1], i % 3 == 0)
	end
	-- лепестки сыплются из узла и кружат вниз
	emitter(att(m.Axis, "Petals"), {
		Texture = TEX.petal, Color = ColorSequence.new(C(255, 190, 215), C(250, 130, 170)),
		Rate = 7, Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(1.5, 3),
		SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Bottom,
		Size = ns2(1.8, 1.4), Transparency = ns3(0.4, 0.1, 1), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-160, 160), Acceleration = Vector3.new(0, -0.6, 0), Drag = 0.6,
	})
end

local function crescent(root, rng, x, y, z, R)
	local st = root.static
	local gold = C(246, 214, 118)
	-- серп из эллипсоидов вдоль дуги: звенья перекрываются на 70 % длины,
	-- иначе концы каждого читаются бусами (первый проход: 11 звеньев
	-- с перекрытием 30 % — «гусеница», то же правило, что у падающей воды)
	local n = 20
	local a0, a1 = math.rad(52), math.rad(308)   -- открыт вправо (+X)
	for i = 1, n do
		local t = (i - 0.5) / n
		local th = a0 + (a1 - a0) * t
		local w = 1.2 + 5.8 * math.sin(math.pi * t) ^ 0.8
		local P = Vector3.new(x + math.cos(th) * R, y + math.sin(th) * R, z)
		local T = Vector3.new(-math.sin(th), math.cos(th), 0)
		local N = Vector3.new(math.cos(th), math.sin(th), 0)
		local len = R * (a1 - a0) / n * 1.7
		part(st, BALL, Vector3.new(len, w, w), CFrame.fromMatrix(P, T, N), gold, NEON)
	end
	-- звёзды вокруг: два скрещённых эллипсоида — лучи сужаются к концам,
	-- бруски читались плюсами
	local pale = C(255, 244, 200)
	-- звёзды не ниже y − 2: под серпом на 94 кружат журавли (R 30, крылья
	-- до 98.5), и звезда на их кольце ловила бы журавля крылом
	for _ = 1, 5 do
		local sx = x + rng:NextNumber(-44, 44)
		local sy = y + rng:NextNumber(-2, 16)
		local sz = z + rng:NextNumber(-8, 8)
		local s = rng:NextNumber(2.6, 3.8)
		part(st, BALL, Vector3.new(s * 2.2, 0.9, 0.9), CFrame.new(sx, sy, sz), pale, NEON)
		part(st, BALL, Vector3.new(0.9, s * 2.2, 0.9), CFrame.new(sx, sy, sz), pale, NEON)
	end
end

-- Журавль танчо (японский, красноголовый) в раме «нос по −Z»: тело, шея
-- вперёд-вверх, голова с красной макушкой, хвост, крылья буквой V
-- с чёрными концами, две ноги вытянуты назад. 11 деталей.
local function crane(parent, cf)
	local white, black, red = C(246, 247, 250), C(36, 34, 38), C(214, 40, 40)
	part(parent, BALL, Vector3.new(2.2, 1.9, 5.6), cf, white)
	local neck0, neck1 = cf * CFrame.new(0, 0.5, -2.6), cf * CFrame.new(0, 2.0, -5.6)
	rod(parent, neck0.Position, neck1.Position, 0.8, white)
	part(parent, BALL, Vector3.new(1.1, 1.0, 2.0), cf * CFrame.new(0, 2.1, -6.0), white)
	part(parent, BALL, Vector3.new(0.7, 0.5, 0.9), cf * CFrame.new(0, 2.6, -5.8), red)
	part(parent, BALL, Vector3.new(0.45, 0.4, 1.4), cf * CFrame.new(0, 2.0, -7.2), black)
	part(parent, BALL, Vector3.new(1.4, 0.6, 2.8), cf * CFrame.new(0, 0.6, 3.6) * CFrame.Angles(math.rad(-16), 0, 0), black)
	for s = -1, 1, 2 do
		local wing = cf * CFrame.new(s * 4.6, 0.9, 0) * CFrame.Angles(0, 0, s * math.rad(-20))
		part(parent, BALL, Vector3.new(8.4, 0.45, 3.2), wing, white)
		part(parent, BALL, Vector3.new(2.6, 0.5, 2.4), wing * CFrame.new(s * 3.4, 0, 0.2), black)
		rod(parent, (cf * CFrame.new(s * 0.5, -0.8, 1.6)).Position, (cf * CFrame.new(s * 0.6, -0.9, 5.4)).Position, 0.35, black)
	end
end

-- кольцо журавлей под полумесяцем: движение у гнезда, где иначе только
-- медленно крутится гроздь; R 30 — крылья не задевают серп (±21.5 по X),
-- высота 94 — выше узла грозди (85.7) и ниже звёзд (от 104)
local function craneRing(root, rng, x, y, z, R, spin)
	local axisCF = CFrame.new(x, y, z)
	local ring = mover(root, "cranes", axisCF, spin, 1.2)
	local n = 6
	for i = 1, n do
		local a = (i - 1) / n * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local lp = Vector3.new(math.cos(a) * R, math.sin(a * 2) * 1.8, math.sin(a) * R)
		local dir = tangent(axisCF, lp) * (spin > 0 and 1 or -1)
		crane(ring, facing(axisCF * lp, dir) * CFrame.Angles(0, 0, math.rad(-10)))
	end
end

local function buildSakura(zone, root)
	local rng = Random.new(5005)
	crescent(root, rng, 0, 106, siteZ(zone, 0.5), 18)
	craneRing(root, rng, 0, 94, siteZ(zone, 0.5), 30, 0.09)
	for i, f in ipairs({ 0.18, 0.5, 0.82 }) do
		lanternBunch(root, rng, (i - 2) * 14, 84, siteZ(zone, f), i % 2 == 0 and -0.1 or 0.12)
	end
end

----------------------------------------------------------------
-- 6 · ГРИБЫ — парящие грибы-медузы, споры, нити мицелия между ними
----------------------------------------------------------------
local CAP_TONES = { C(170, 110, 220), C(240, 120, 170), C(90, 210, 200), C(240, 170, 70) }

local function jelly(root, rng, x, y, z, D, tone)
	local m = mover(root, "jelly", CFrame.new(x, y, z), rng:NextNumber(0.03, 0.06) * (rng:NextInteger(0, 1) * 2 - 1), 2.5)
	local c = Vector3.new(x, y, z)
	-- юбка полупрозрачная и В ТОН шляпки: белая непрозрачная читалась банкой
	local skirt = tone:Lerp(C(255, 255, 255), 0.3)
	-- неон выбеливает светлое: обод и капли — глубокий лиловый
	local rim = C(150, 96, 240)
	-- шляпка-купол, юбка под ней прячет низ эллипсоида, неоновый обод по кромке
	part(m, BALL, Vector3.new(D, D * 0.62, D), CFrame.new(c), tone)
	cylV(m, D * 1.02, D * 0.26, c - Vector3.new(0, D * 0.16, 0), skirt, PLASTIC, { Transparency = 0.5 })
	cylV(m, D * 1.05, 0.7, c - Vector3.new(0, D * 0.29, 0), rim, NEON)
	-- пятна на куполе
	local cream = C(250, 240, 205)
	for _ = 1, 4 do
		local a, e = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0.4, 1.0)
		local p = c + Vector3.new(math.cos(a) * math.cos(e) * D * 0.5, math.sin(e) * D * 0.31, math.sin(a) * math.cos(e) * D * 0.5)
		part(m, BALL, Vector3.new(2.8, 2.8, 2.8), CFrame.new(p), cream)
	end
	-- бахрома под ободом, чуть развёрнута наружу
	for i = 1, 6 do
		local a = (i - 0.5) / 6 * math.pi * 2
		local p = c + Vector3.new(math.cos(a) * D * 0.5, -D * 0.29 - 2.4, math.sin(a) * D * 0.5)
		local cf = CFrame.lookAt(p, Vector3.new(c.X, p.Y, c.Z)) * CFrame.Angles(math.rad(-12), 0, 0)
		part(m, BLOCK, Vector3.new(D * 0.18, 4.8, 0.5), cf, skirt, PLASTIC, { Transparency = 0.4 })
	end
	-- три щупальца: трубки в три звена, светящаяся капля на конце
	local tent = tone:Lerp(C(40, 20, 60), 0.35)
	for i = 1, 3 do
		local a = (i - 0.3) / 3 * math.pi * 2
		local pts = {}
		local px, pz = c.X + math.cos(a) * D * 0.22, c.Z + math.sin(a) * D * 0.22
		local py = c.Y - D * 0.3
		table.insert(pts, Vector3.new(px, py, pz))
		for k = 1, 3 do
			px += rng:NextNumber(-1.6, 1.6) + math.cos(a) * 0.8
			pz += rng:NextNumber(-1.6, 1.6) + math.sin(a) * 0.8
			py -= rng:NextNumber(4.5, 6) * D / 20
			table.insert(pts, Vector3.new(px, py, pz))
		end
		tube(m, pts, 0.7, 0.35, tent)
		part(m, BALL, Vector3.new(2.0, 2.0, 2.0), CFrame.new(pts[#pts]), rim, NEON)
	end
	return m, c
end

-- нить мицелия: провисающая светящаяся трубка в три звена (шары стыков
-- и есть узелки); knot — узел на конце b, если нить висит в пустоту
local function thread(parent, a, b, sag, color, knot)
	local q1 = a + (b - a) / 3 - Vector3.new(0, sag * 0.85, 0)
	local q2 = a + (b - a) * 2 / 3 - Vector3.new(0, sag * 0.85, 0)
	tube(parent, { a, q1, q2, b }, 0.6, 0.6, color, NEON)
	if knot then
		part(parent, BALL, Vector3.new(2.6, 2.6, 2.6), CFrame.new(b), color, NEON)
	end
end

local function mushroomSite(root, rng, z, i)
	local st = root.static
	local big = i % 2 == 0 and -1 or 1
	local xa, xb = big * 20, -big * 18
	-- высоты с запасом: щупальца висят на 0.9·D, Bob ещё −2.5 — низ не ниже 57
	local ma, ca = jelly(root, rng, xa, 85, z - 26, 20, CAP_TONES[(i % #CAP_TONES) + 1])
	local _, cb = jelly(root, rng, xb, 77, z + 32, 15, CAP_TONES[((i + 1) % #CAP_TONES) + 1])
	local glow = C(150, 100, 236)
	-- нить между медузами (концы прячутся под юбками: Bob ±2.5 их не выдаёт)
	thread(st, ca - Vector3.new(0, 4, 0), cb - Vector3.new(0, 3, 0), 7, glow)
	-- две нити к узлам ниже: узел не ниже Y_MIN + 3
	thread(st, ca - Vector3.new(0, 5, 0), Vector3.new(xa + big * 16, 61, z - 4), 4, glow, true)
	thread(st, cb - Vector3.new(0, 4, 0), Vector3.new(xb - big * 12, 60, z + 52), 3, glow, true)
	-- споры из-под большой шляпки
	emitter(att(ma.Axis, "Spores", Vector3.new(0, -4, 0)), {
		Texture = TEX.puff, Color = ColorSequence.new(C(210, 180, 255), C(150, 230, 230)), LightEmission = 0.7,
		Rate = 6, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(1, 2.5),
		SpreadAngle = Vector2.new(75, 75), EmissionDirection = Enum.NormalId.Bottom,
		Size = ns2(1.6, 0.9), Transparency = ns3(0.5, 0.2, 1), Acceleration = Vector3.new(0, -0.25, 0), Drag = 0.5,
	})
end

local function buildMushroom(zone, root)
	local rng = Random.new(6006)
	for i, f in ipairs({ 0.17, 0.5, 0.83 }) do
		mushroomSite(root, rng, siteZ(zone, f), i)
	end
end

----------------------------------------------------------------
-- 7 · КРИСТАЛЛЫ — кольцо кристаллов вокруг ядра, столб света, искры
----------------------------------------------------------------
-- Кристалл — меш crystal_a из ServerStorage.SceneryMeshes, тот же, что
-- у друз и сталактитов на стенах этой локации (нормирован: 10 в высоту,
-- низ на y=0, пивот в нуле; одна деталь). Призма из трёх блоков с полусферой
-- на конце с земли читалась ТАБЛЕТКОЙ-капсулой: у кристалла обязана быть
-- ОСТРАЯ вершина, а острия из примитивов нет. Без меша (сборка одним
-- rojo build) — прежняя призма, локальная Y — вдоль; cf — ЦЕНТР кристалла.
local Meshes = game:GetService("ServerStorage"):FindFirstChild("SceneryMeshes")
local CRYSTAL_TPL = Meshes and Meshes:FindFirstChild("crystal_a")

local function crystal(parent, cf, w, L, color, glow)
	if CRYSTAL_TPL then
		local m = CRYSTAL_TPL:Clone()
		m:ScaleTo(m:GetScale() * L / 10)
		-- у меша своя текстура (сине-лиловый градиент), и Color детали под ней
		-- не виден: тон даёт VertexColor (множитель текстуры), светящийся —
		-- неон под той же текстурой и тон гуще
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = false, false, false, false
				d.Color = color
				d.Material = glow and NEON or GLASS
				d.Transparency = glow and 0.1 or 0.12
				d.Reflectance = glow and 0 or 0.08
			elseif d:IsA("SpecialMesh") then
				-- текстуру не снимать и у светящихся: без неё меш под неоном —
				-- плоская розовая клякса без единой грани
				local t = color:Lerp(C(255, 255, 255), glow and 0.2 or 0.45)
				d.VertexColor = Vector3.new(t.R, t.G, t.B)
			end
		end
		-- низ меша в пивоте, а cf — центр: сдвиг на полдлины вниз по своей оси
		m:PivotTo(cf * CFrame.new(0, -L / 2, 0))
		m.Parent = parent
		return
	end
	for k = 0, 2 do
		part(parent, BLOCK, Vector3.new(w, L, w * 0.58), cf * CFrame.Angles(0, math.rad(60 * k), 0), color, glow and NEON or GLASS, { Transparency = 0.15, Reflectance = 0.08 })
	end
	part(parent, BALL, Vector3.new(w * 0.95, L * 0.5, w * 0.95), cf * CFrame.new(0, L * 0.5, 0), color, glow and NEON or GLASS, { Transparency = 0.15, Reflectance = 0.08 })
end

local CRYSTAL_TONES = { C(190, 120, 255), C(120, 230, 255), C(255, 140, 220), C(160, 200, 255) }

local function crystalRing(root, rng, name, center, R, n, w, L, tilt, spin)
	local axisCF = CFrame.new(center) * CFrame.Angles(tilt, 0, 0)
	local m = mover(root, name, axisCF, spin)
	for i = 1, n do
		local a = (i - 1) / n * math.pi * 2
		local lp = Vector3.new(math.cos(a) * R, 0, math.sin(a) * R)
		local wp = axisCF * lp
		-- призма радиально наружу с лёгким наклоном вверх
		local out = (axisCF:VectorToWorldSpace(lp)).Unit
		local up = axisCF.UpVector
		local dir = (out * 0.86 + up * 0.5).Unit
		local cf = CFrame.fromMatrix(wp, up:Cross(dir).Unit, dir)
		-- каждый третий светится: ритм на кольце, и кольцо видно с земли
		-- и на фоне светлого неба, где стекло почти прозрачно
		crystal(m, cf, w * rng:NextNumber(0.85, 1.15), L * rng:NextNumber(0.8, 1.2), CRYSTAL_TONES[(i % #CRYSTAL_TONES) + 1], i % 3 == 0)
	end
end

local function crystalSite(root, rng, z, lamp)
	local st = root.static
	local c = Vector3.new(0, 86, z)
	local cyan = C(120, 200, 255)
	-- ядро: неоновый шар в стеклянной оболочке
	local core = part(st, BALL, Vector3.new(9, 9, 9), CFrame.new(c), cyan, NEON)
	part(st, BALL, Vector3.new(15, 15, 15), CFrame.new(c), C(160, 215, 255), GLASS, { Transparency = 0.55 })
	-- столб мягкого света вниз, гаснет к низу; нижний конец на 58
	local a0 = att(core, "ColumnTop", Vector3.new(0, -4, 0))
	local a1 = att(core, "ColumnBottom", Vector3.new(0, 58 - c.Y, 0))
	beam(a0, a1, C(150, 220, 255), 9, 18, NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 1),
	}), 0.7, "Column")
	-- искры от ядра
	emitter(att(core, "Sparks"), {
		Texture = TEX.star, Color = ColorSequence.new(C(190, 230, 255), C(210, 150, 255)), LightEmission = 1,
		Rate = 6, Lifetime = NumberRange.new(2, 3.2), Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(180, 180), Size = ns2(2.0, 0), Transparency = ns2(0.1, 1),
		RotSpeed = NumberRange.new(-120, 120), Drag = 0.8,
	})
	if lamp then
		local L = Instance.new("PointLight")
		L.Color, L.Range, L.Brightness, L.Shadows = cyan, 60, 0.9, false
		L.Parent = core
	end
	-- большое кольцо наклонено на 18°, малое — на −30° и в другую сторону
	crystalRing(root, rng, "crystal_ring", c, 27, 12, 3.6, 10.5, math.rad(18), 0.35)
	crystalRing(root, rng, "shard_ring", c, 15, 6, 2.4, 6, math.rad(-30), -0.55)
end

local function buildCrystal(zone, root)
	local rng = Random.new(7007)
	-- четыре гнезда: пещера 1474 в длину, на трёх между ними было 491 —
	-- с середины пролёта ядро читалось точкой
	local sites = { 0.125, 0.375, 0.625, 0.875 }
	for i, f in ipairs(sites) do
		crystalSite(root, rng, siteZ(zone, f), i == 2)
	end
end

----------------------------------------------------------------
-- 8 · ВУЛКАН — лавовая сфера, кольцо дыма, орбита раскалённых глыб, угли
----------------------------------------------------------------
local function crusted(parent, c, R, n, coreColor, crust, rng, plate)
	-- светящееся ядро и тёмные плиты корки по поверхности, плоскостью
	-- по касательной (lookAt в центр: локальный Z — нормаль, плита тонкая по Z)
	local core = part(parent, BALL, Vector3.new(R * 2, R * 2, R * 2), CFrame.new(c), coreColor, NEON)
	for _ = 1, n do
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
		if dir.Magnitude < 0.05 then dir = Vector3.yAxis end
		dir = dir.Unit
		-- центр плиты НА поверхности (0.97R), не на 0.9R: утопленная плита
		-- показывала наружу только колпачок, и корка читалась пятнами
		local p = c + dir * (R * 0.97)
		local cf = CFrame.lookAt(p, c)
		part(parent, BALL, Vector3.new(plate * rng:NextNumber(0.8, 1.2), plate * rng:NextNumber(0.7, 1.0), plate * 0.36), cf, crust, SLATE)
	end
	return core
end

-- ПАРЯЩИЙ ВУЛКАН-ОСТРОВ (26 сентября 2026; владелец: «большие декорации
-- над вулканом — намного больше деталей, непонятно, что это»). Прежние
-- лавовая сфера в корке, тор дыма и орбита «яиц» с земли не читались ничем.
-- Теперь это понятный предмет: остров-глыба остриём вниз с лавовыми
-- каплями из трещин, на нём конус вулкана ступенями с кратером, озерцом
-- лавы и тремя потоками по склону, над кратером столб дыма, вокруг —
-- рваные глыбы-обломки на орбите (не шары: по два блока и жила лавы).
local function volcanoSite(root, rng, z, lamp)
	local c = Vector3.new(0, 86, z)
	local isle = mover(root, "volcano_isle", CFrame.new(c), 0, 1.2)
	local rock, rockD, ash = C(74, 62, 64), C(52, 44, 48), C(96, 84, 82)
	local lava, lavaHot = C(246, 84, 14), C(255, 170, 60)
	-- низ: глыба остриём вниз — ярусы комьев и рваные блоки
	for i = 0, 4 do
		local w = 30 - i * 5.4
		part(isle, BALL, Vector3.new(w, 7, w * 0.84), CFrame.new(c + Vector3.new(rng:NextNumber(-1, 1), -3 - i * 4.2, rng:NextNumber(-1, 1))), i % 2 == 0 and rock or rockD, SLATE)
	end
	for _ = 1, 10 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(5, 12)
		local s = rng:NextNumber(4, 7)
		part(isle, BLOCK, Vector3.new(s, s * 1.4, s * 0.9), CFrame.new(c + Vector3.new(math.cos(a) * r, -8 - rng:NextNumber(0, 8), math.sin(a) * r))
			* CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6.28), rng:NextNumber(-0.5, 0.5)), rng:NextNumber() < 0.5 and rock or rockD, SLATE)
	end
	-- трещины низа светятся и роняют капли
	for i = 1, 4 do
		local a = i / 4 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local p0 = c + Vector3.new(math.cos(a) * 11, -6, math.sin(a) * 11)
		local p1 = c + Vector3.new(math.cos(a) * 5, -18, math.sin(a) * 5)
		tube(isle, { p0, (p0 + p1) / 2 + Vector3.new(0, 0, 1), p1 }, 0.7, 0.4, lava, NEON)
		part(isle, BALL, Vector3.new(1.4, 2.4, 1.4), CFrame.new(p1 + Vector3.new(0, -2.2, 0)), lavaHot, NEON)
	end
	-- верх: пепельная площадка с кромкой камней
	part(isle, BALL, Vector3.new(34, 5, 28), CFrame.new(c + Vector3.new(0, 0.5, 0)), ash, SLATE)
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2
		local s = rng:NextNumber(3, 5)
		part(isle, BALL, Vector3.new(s * 1.4, s, s), CFrame.new(c + Vector3.new(math.cos(a) * 15.5, 1.8, math.sin(a) * 12.5)) * CFrame.Angles(0, -a, 0), i % 2 == 0 and rock or rockD, SLATE)
	end
	-- конус вулкана барабанами, кратер, озерцо лавы
	local y = c.Y + 2
	local ds = { 20, 16.5, 13, 10 }
	for i, d in ipairs(ds) do
		cylV(isle, d, 3.4, Vector3.new(c.X, y + (i - 1) * 3 + 1.7, c.Z), i % 2 == 0 and rockD or rock, SLATE)
	end
	local top = y + #ds * 3 + 0.4
	cylV(isle, 11, 1.4, Vector3.new(c.X, top + 0.7, c.Z), rockD, SLATE)
	cylV(isle, 7, 0.6, Vector3.new(c.X, top + 1.2, c.Z), lava, NEON)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		part(isle, BALL, Vector3.new(2.6, 1.8, 2.2), CFrame.new(Vector3.new(c.X + math.cos(a) * 4.6, top + 1.6, c.Z + math.sin(a) * 4.6)), rock, SLATE)
	end
	-- потоки лавы по склону: трубка по ступеням конуса
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2 + 0.4
		local pts = {}
		for k = 0, 4 do
			local r = 4 + k * 2.2
			local yy = top + 1 - k * 3
			table.insert(pts, Vector3.new(c.X + math.cos(a + k * 0.08) * r, yy, c.Z + math.sin(a + k * 0.08) * r))
		end
		tube(isle, pts, 0.9, 1.3, lava, NEON)
		part(isle, BALL, Vector3.new(3.4, 0.8, 3.4), CFrame.new(pts[#pts] + Vector3.new(0, -0.6, 0)), lavaHot, NEON)
	end
	-- столб дыма над кратером: клубы шире и прозрачнее кверху
	for i = 1, 6 do
		local s = 5 + i * 1.8
		local g = 92 - i * 4
		part(isle, BALL, Vector3.new(s, s * 0.7, s * 0.85), CFrame.new(Vector3.new(c.X + math.sin(i * 1.3) * 2, top + 2 + i * 3, c.Z + math.cos(i * 1.1) * 2)),
			C(g, g - 6, g - 4), PLASTIC, { Transparency = 0.1 + i * 0.08 })
	end
	local crater = att(isle.Axis, "Crater", Vector3.new(0, top + 1.5 - c.Y, 0))
	emitter(crater, {
		Texture = TEX.ember, Color = ColorSequence.new(lavaHot, C(200, 50, 20)), LightEmission = 0.9,
		Rate = 10, Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(10, 16),
		SpreadAngle = Vector2.new(22, 22), Size = ns2(1.2, 0.3), Transparency = ns3(0.1, 0.2, 1),
		Acceleration = Vector3.new(0, -14, 0), RotSpeed = NumberRange.new(-90, 90),
	})
	if lamp then
		local L = Instance.new("PointLight")
		L.Color, L.Range, L.Brightness, L.Shadows = C(255, 140, 50), 60, 1.0, false
		L.Parent = crater
	end
	-- обломки на орбите: по два повёрнутых блока и жила лавы
	local orbitAxis = CFrame.new(c) * CFrame.Angles(math.rad(18), 0, 0)
	local orbit = mover(root, "boulder_orbit", orbitAxis, 0.25)
	for i = 1, 6 do
		local a = (i - 1) / 6 * math.pi * 2
		local p = orbitAxis * Vector3.new(math.cos(a) * 30, 0, math.sin(a) * 30)
		local sz = rng:NextNumber(3.4, 5)
		local cf = CFrame.new(p) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
		part(orbit, BLOCK, Vector3.new(sz, sz * 0.7, sz * 0.9), cf, rock, SLATE)
		part(orbit, BLOCK, Vector3.new(sz * 0.7, sz * 0.6, sz * 0.7), cf * CFrame.new(sz * 0.3, sz * 0.2, 0) * CFrame.Angles(0.6, 0.8, 0.2), rockD, SLATE)
		part(orbit, BLOCK, Vector3.new(sz * 0.9, 0.3, 0.3), cf * CFrame.new(0, sz * 0.36, 0) * CFrame.Angles(0, 0.4, 0), lava, NEON)
	end
end

local function buildVolcano(zone, root)
	local rng = Random.new(8008)
	local sites = { 0.14, 0.38, 0.62, 0.86 }
	for i, f in ipairs(sites) do
		volcanoSite(root, rng, siteZ(zone, f), i == 3)
	end
end

----------------------------------------------------------------
-- 9 · КОСМОС и 10 · НЕБО — общие кирпичики
----------------------------------------------------------------
-- (20 сентября 2026; владелец поменял порядок: 9 — космос сразу за
-- вулканом, Z 9170.5…11210.5, стены ±96 → ±104; 10 — небесные острова,
-- финал, …13620.5, стены ±104 → ±112.8.) Замысел — docs/sky-cosmos.md,
-- «Над локацией»: космос — планета-гигант с полосами и кольцами, две луны
-- на орбитах, пояс астероидов, комета через коридор с хвостом-Beam
-- и искрами, туманность из мягких клубов, звёзды-крапины; небо — солнце
-- с веером лучей-Beam, радужная арка от стены до стены, плывущие
-- облака-острова с домиками, воздушные шары, мельница, редкие падающие
-- звёзды. Небо над обеими локациями днём голубое с белыми облаками
-- (задник кончается на Z 9260 — дальше только скайбокс), поэтому всё
-- космическое — ТЁМНОЕ на светлом: силуэты глубоких тонов, неон только
-- крапинами; бледная полупрозрачная дымка на небе пропадает.
--
-- ЗАДНИК за стенами (модель `far` внутри `overhead`, атрибут Far = true):
-- космос — далёкие планеты с неоновой кромкой и звёздная пыль, небо —
-- парящие острова с утёсами, домиками и водопадами; всё на |x| 250…420
-- и Y 175…300. Из коридора видно только выше 5 + 0.45·|x| (стена 36
-- в сотне студов), и это проверяется после постройки вместе с тем,
-- что задник целиком ЗА гранью стен (крыша Bounds на 150 лежит только
-- над следом стен), — потолок 130 на `far` не действует. Задник
-- не двигается: от коридора до него больше RANGE клиента (300).
--
-- Beam-дуги (орбиты лун, радуга) — промерено пробами в Edit: изгиб идёт
-- по X аттачмента, а ШИРИНА ленты — по его Y, и Y ИНТЕРПОЛИРУЕТСЯ между
-- двумя аттачментами. Одна дуга Безье на полкруга с одинаковыми Y у ног
-- (рецепт GlintRing) в середине вырождается: там Y ложится вдоль
-- касательной, и лента сходит на нить (у радуги полосы у вершины были
-- в шесть раз тоньше, чем у ног). Поэтому дуга режется на ЧЕТВЕРТИ,
-- и у каждого аттачмента X — касательная, Y — радиаль в плоскости дуги:
-- между ними лента поворачивается сама и лежит в плоскости всей длиной.

local GRASS, WOOD = Enum.Material.Grass, Enum.Material.Wood

-- клин с теми же флагами, что у part: у WedgePart высокая грань на +Z,
-- скат к −Z, низ плоский (промерено лучами в build-base-fortress)
local function wedge(parent, size, cf, color, mat, extra)
	local p = Instance.new("WedgePart")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or PLASTIC
	if extra then for k, v in pairs(extra) do p[k] = v end end
	p.Parent = parent
	return p
end

-- полуразмеры коробки детали по мировым осям (проекция полуосей)
local function halfExtents(p)
	local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = p.CFrame:GetComponents()
	local s = p.Size * 0.5
	return Vector3.new(
		math.abs(r00) * s.X + math.abs(r01) * s.Y + math.abs(r02) * s.Z,
		math.abs(r10) * s.X + math.abs(r11) * s.Y + math.abs(r12) * s.Z,
		math.abs(r20) * s.X + math.abs(r21) * s.Y + math.abs(r22) * s.Z
	)
end

-- звезда-крапина: три скрещённых эллипсоида (лучи сужаются к концам —
-- бруски читались плюсами, правило звёзд сакуры). Два луча, как у сакуры,
-- из-под звезды и сбоку читались одним штрихом — третий луч по Z даёт
-- крест с любой стороны; tilt чуть заваливает крест, чтобы ряд не был
-- строем
local function star4(parent, pos, s, color, tilt)
	local cf = CFrame.new(pos) * CFrame.Angles(tilt or math.rad(20), 0, 0)
	part(parent, BALL, Vector3.new(s * 2.2, 0.8, 0.8), cf, color, NEON)
	part(parent, BALL, Vector3.new(0.8, s * 2.2, 0.8), cf, color, NEON)
	part(parent, BALL, Vector3.new(0.8, 0.8, s * 2.2), cf, color, NEON)
end

-- кольцо-полоса (кольцо Сатурна): n блоков по касательной в плоскости XZ
-- рамы axisCF, r — средний радиус, w — ширина по радиусу, t — толщина.
-- Полоса, а не обруч: у кольца планеты есть ширина, а цилиндр — сплошной
-- диск без дыры. Блоки перекрываются на 8 %, на 24 сегментах
-- многоугольник с земли не читается.
local function band(parent, axisCF, r, w, t, n, color, mat, extra)
	for i = 1, n do
		local a = (i - 0.5) / n * math.pi * 2
		local p = axisCF * Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local tan = axisCF:VectorToWorldSpace(Vector3.new(-math.sin(a), 0, math.cos(a)))
		local len = 2 * math.pi * r / n * 1.08
		part(parent, BLOCK, Vector3.new(len, t, w), CFrame.fromMatrix(p, tan, axisCF.UpVector), color, mat, extra)
	end
end

-- кратер/пятно на шаре: плоский эллипсоид, центр НА поверхности (0.97R),
-- плоскостью по касательной — тот же приём, что у плит корки вулкана
local function patch(parent, c, R, dir, d, color, mat)
	if dir.Magnitude < 0.05 then dir = Vector3.yAxis end
	dir = dir.Unit
	local p = c + dir * (R * 0.97)
	part(parent, BALL, Vector3.new(d, d * 0.8, d * 0.3), CFrame.lookAt(p, c), color, mat or PLASTIC)
end

-- луна/карлик: шар и три пятна
local function moon(parent, c, d, tone, dark, rng, n)
	part(parent, BALL, Vector3.new(d, d, d), CFrame.new(c), tone)
	for _ = 1, n or 3 do
		patch(parent, c, d / 2, Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.6, 1), rng:NextNumber(-1, 1)), d * rng:NextNumber(0.28, 0.42), dark)
	end
end

-- четверть круга радиуса r в плоскости XZ детали от угла th0 (90°):
-- у аттачментов X — касательная, Y — радиаль наружу (ширина ленты
-- в плоскости), контрольные точки на 0.5523·r — четверть окружности
local BEZ = 0.5523
local function ringPoint(r, th)
	return Vector3.new(r * math.sin(th), 0, -r * math.cos(th)), Vector3.new(math.cos(th), 0, math.sin(th)), Vector3.new(math.sin(th), 0, -math.cos(th))
end

-- линия орбиты: кольцо из четырёх четвертей на аттачментах детали Axis;
-- кольцо симметрично вокруг своей оси, так что вращение Axis его не меняет
local function orbitLine(axis, r, color, w, tr)
	for i = 0, 3 do
		local th0 = i * math.pi / 2
		local p0, t0, n0 = ringPoint(r, th0)
		local p1, t1, n1 = ringPoint(r, th0 + math.pi / 2)
		local a0 = att(axis, "Orbit" .. i .. "A")
		a0.CFrame = CFrame.fromMatrix(p0, t0, n0)
		local a1 = att(axis, "Orbit" .. i .. "B")
		a1.CFrame = CFrame.fromMatrix(p1, t1, n1)
		local b = beam(a0, a1, color, w, w, NumberSequence.new(tr), 0.5, "Orbit" .. i)
		b.FaceCamera = false
		b.CurveSize0, b.CurveSize1 = BEZ * r, BEZ * r
		b.Segments = 14
	end
end

----------------------------------------------------------------
-- 9 · КОСМОС — планета с кольцами и лунами, пояс астероидов, комета,
-- туманность, звёзды
----------------------------------------------------------------
local ROCKS = { C(62, 58, 88), C(48, 46, 70), C(78, 70, 104) }
-- без тёмно-синего (52,46,140): непрозрачный на вид клуб читался шаром
local NEB = { C(120, 60, 210), C(232, 70, 214), C(60, 215, 232), C(170, 90, 240), C(200, 70, 200) }
local STAR = C(255, 250, 236)

-- астероид: рваная глыба — эллипсоид и три кома по коже, два кратера
-- с ободком (26 сентября 2026; владелец про летающие «катышки»: прежние
-- два блока Slate с земли читались кубиками)
local function asteroid(parent, p, s, rng, shard)
	local col = ROCKS[rng:NextInteger(1, 3)]
	local tone = col:Lerp(C(255, 255, 255), 0.15)
	local cf = CFrame.new(p) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
	local R = s / 2
	part(parent, BALL, Vector3.new(s, s * 0.8, s * 0.9), cf, col)
	for _ = 1, 3 do
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
		local k = s * rng:NextNumber(0.4, 0.6)
		part(parent, BALL, Vector3.new(k, k * 0.8, k * 0.9), cf * CFrame.new(dir * R * 0.62), rng:NextNumber() < 0.5 and col or tone)
	end
	for _ = 1, 2 do
		local dir = cf:VectorToWorldSpace(Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)))
		patch(parent, p, R * 0.84, dir, s * 0.34, tone)
		patch(parent, p, R * 0.87, dir, s * 0.22, C(40, 38, 60))
	end
	if shard then
		part(parent, BALL, Vector3.new(s * 0.22, s * 0.8, s * 0.22), cf * CFrame.new(-s * 0.2, s * 0.4, 0) * CFrame.Angles(0.3, 0, -0.4), C(90, 235, 240), NEON)
	end
end

-- туманность: мягкие полупрозрачные клубы (SmoothPlastic — неон
-- на прозрачности уезжает в жёлтый, стекло убивает цвет); клуб плоский,
-- как у кольца дыма, повёрнут вокруг Y как попало
local function puffs(parent, rng, c, n, spread, s0, s1, tr0, tr1)
	for _ = 1, n do
		local p = c + Vector3.new(rng:NextNumber(-spread.X, spread.X), rng:NextNumber(-spread.Y, spread.Y), rng:NextNumber(-spread.Z, spread.Z))
		local s = rng:NextNumber(s0, s1)
		part(parent, BALL, Vector3.new(s, s * 0.42, s * 0.7), CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), NEB[rng:NextInteger(1, #NEB)], PLASTIC, { Transparency = rng:NextNumber(tr0, tr1) })
	end
end

local function beltSite(root, rng, z)
	local c = Vector3.new(0, 84, z)
	-- пояс наклонён на 16°: с земли кольцо читается кольцом, а не полосой
	local axisCF = CFrame.new(c) * CFrame.Angles(math.rad(16), 0, 0) * CFrame.Angles(0, 0, math.rad(8))
	local belt = mover(root, "asteroid_belt", axisCF, 0.07)
	for i = 1, 18 do
		local a = (i - 1) / 18 * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local r = 36 + rng:NextNumber(-3, 3)
		local p = axisCF * Vector3.new(math.cos(a) * r, rng:NextNumber(-2, 2), math.sin(a) * r)
		asteroid(belt, p, rng:NextNumber(5, 8), rng, i % 4 == 0)
	end
	-- карлик в центре: ледяной, в кратерах, крутится сам по себе
	local dwarf = mover(root, "dwarf_planet", CFrame.new(c) * CFrame.Angles(0, 0, math.rad(20)), 0.14)
	moon(dwarf, c, 13, C(196, 214, 236), C(138, 160, 198), rng, 4)
	-- пыль пояса — редкие лиловые крошки
	emitter(att(dwarf.Axis, "Dust"), {
		Texture = TEX.puff, Color = ColorSequence.new(C(200, 170, 255), C(120, 220, 240)), LightEmission = 0.6,
		Rate = 4, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(1, 2.5),
		SpreadAngle = Vector2.new(180, 180), Size = ns2(1.2, 0.5), Transparency = ns3(0.5, 0.3, 1), Drag = 0.4,
	})
end

local function planetSite(root, rng, z, lamp)
	local c = Vector3.new(0, 91, z)
	-- ось планеты наклонена: на 24° вбок и на 35° к подходящему игроку —
	-- полосы, кольца и орбита первой луны в одной плоскости, и с подхода
	-- кольцо открыто на 35° от анфаса, а не ребром
	local tilt = CFrame.Angles(math.rad(35), 0, 0) * CFrame.Angles(0, 0, math.rad(-24))
	local axisCF = CFrame.new(c) * tilt
	-- полосы контрастнее тела: первые (198,158,244)/(74,40,150) с земли
	-- сливались с ним в один лиловый шар
	local body, light, dark, spot = C(128, 84, 216), C(222, 192, 252), C(56, 26, 124), C(240, 84, 220)
	local planet = mover(root, "planet", axisCF, 0.1)
	local rx, ry = 15, 13.75
	local core = part(planet, BALL, Vector3.new(rx * 2, ry * 2, rx * 2), axisCF, body)
	-- полосы по широтам — тонкие диски чуть шире шара, ось диска (его X)
	-- вдоль оси планеты
	for i, lat in ipairs({ -0.62, -0.32, 0, 0.32, 0.62 }) do
		local rr = rx * math.sqrt(1 - lat * lat) * 1.015
		local t = lat == 0 and 3.2 or 2.4
		part(planet, CYL, Vector3.new(t, rr * 2, rr * 2), axisCF * CFrame.new(0, lat * ry, 0) * CFrame.Angles(0, 0, math.pi / 2), i % 2 == 0 and dark or light)
	end
	-- тонкие полоски между широкими: планета перестаёт читаться шаром в поясах
	for _, lat in ipairs({ -0.8, -0.47, -0.16, 0.16, 0.47, 0.8 }) do
		local rr = rx * math.sqrt(1 - lat * lat) * 1.02
		part(planet, CYL, Vector3.new(0.9, rr * 2, rr * 2), axisCF * CFrame.new(0, lat * ry, 0) * CFrame.Angles(0, 0, math.pi / 2), lat > 0 and C(176, 140, 238) or C(96, 60, 180))
	end
	-- полярные шапки
	for k = -1, 1, 2 do
		part(planet, BALL, Vector3.new(rx * 0.9, ry * 0.3, rx * 0.9), axisCF * CFrame.new(0, k * ry * 0.9, 0), light)
	end
	-- Большое пятно-вихрь в южном полушарии: пятно, светлый ободок, глаз
	local sd = axisCF:VectorToWorldSpace(Vector3.new(0.94, -0.34, 0))
	patch(planet, c, rx * 1.01, sd, 10.5, light)
	patch(planet, c, rx * 1.03, sd, 8.5, spot)
	patch(planet, c, rx * 1.05, sd, 3.4, C(255, 180, 240))
	-- второе пятно поменьше на другом боку
	patch(planet, c, rx * 1.02, axisCF:VectorToWorldSpace(Vector3.new(-0.6, 0.45, 0.66)), 5, dark)
	-- атмосфера: оболочка чуть шире, почти прозрачная
	part(planet, BALL, Vector3.new(rx * 2.14, ry * 2.14, rx * 2.14), axisCF, C(200, 170, 255), PLASTIC, { Transparency = 0.82 })
	if lamp then
		local L = Instance.new("PointLight")
		L.Color, L.Range, L.Brightness, L.Shadows = C(190, 140, 255), 60, 0.9, false
		L.Parent = core
	end
	-- редкие искры вокруг планеты
	emitter(att(core, "Twinkles"), {
		Texture = TEX.star, Color = ColorSequence.new(C(230, 210, 255), C(140, 230, 255)), LightEmission = 1,
		Rate = 4, Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(4, 8),
		SpreadAngle = Vector2.new(180, 180), Size = ns2(2.2, 0), Transparency = ns2(0.1, 1),
		RotSpeed = NumberRange.new(-90, 90), Drag = 1.2,
	})
	-- кольца: золотая широкая полоса, неоновая нить в зазоре, лиловая
	-- узкая снаружи; крутятся быстрее планеты
	local rings = mover(root, "planet_rings", axisCF, 0.22)
	band(rings, axisCF, 22.5, 6, 0.6, 24, C(246, 204, 96))
	band(rings, axisCF, 27, 0.7, 0.35, 24, C(86, 232, 236), NEON)
	band(rings, axisCF, 30.5, 3.6, 0.6, 24, C(150, 112, 230))
	-- луны: первая в плоскости колец, вторая в своей; у каждой линия
	-- орбиты на Axis (кольцо симметрично — вращение оси его не меняет)
	local orbits = {
		{ r = 44, tilt = tilt, spin = 0.32, d = 7, tone = C(172, 178, 204), dark = C(118, 122, 150) },
		{ r = 55, tilt = CFrame.Angles(math.rad(-28), 0, 0) * CFrame.Angles(0, 0, math.rad(10)), spin = -0.2, d = 5.6, tone = C(206, 240, 246), dark = C(140, 196, 210) },
	}
	for i, o in ipairs(orbits) do
		local oCF = CFrame.new(c) * o.tilt
		local m = mover(root, "moon" .. i, oCF, o.spin)
		local a = rng:NextNumber(0, math.pi * 2)
		moon(m, oCF * Vector3.new(math.cos(a) * o.r, 0, math.sin(a) * o.r), o.d, o.tone, o.dark, rng)
		orbitLine(m.Axis, o.r, C(220, 204, 255), 0.7, 0.4)
	end
end

local function cometSite(root, rng, z, R)
	-- орбита с большим плечом в плоскости, наклонённой на 11°: комета
	-- проходит над игроком раз в оборот (0.28 рад/с — оборот за 22 с,
	-- 20 студов в секунду по дуге), хвост тянется назад по касательной
	local c = Vector3.new(0, 78, z)
	local axisCF = CFrame.new(c) * CFrame.Angles(math.rad(11), 0, 0)
	local spin = 0.28
	local m = mover(root, "comet", axisCF, spin)
	local lp = Vector3.new(R, 0, 0)
	local wp = axisCF * lp
	local fwd = tangent(axisCF, lp) * (spin > 0 and 1 or -1)
	local cf = facing(wp, fwd)
	-- ядро 6.5 и ореол 13: при 4.6 с земли комета была точкой; хвост
	-- глубокой синевы с малой эмиссией — бледная бирюза на эмиссии 0.7
	-- на небе пропадала (правило бледного свечения)
	local ice, glow, tail = C(236, 250, 255), C(120, 235, 255), C(50, 150, 255)
	local core = part(m, BALL, Vector3.new(6.5, 6.5, 6.5), cf, ice, NEON)
	part(m, BALL, Vector3.new(13, 11.5, 15), cf * CFrame.new(0, 0, 1.8), glow, PLASTIC, { Transparency = 0.5 })
	-- хвост: широкая синяя лента, расходящаяся от ядра, и белая
	-- сердцевина; обе лицом к камере (+Z рамы ядра — назад)
	local a0 = att(core, "TailA", Vector3.new(0, 0, 2))
	local a1 = att(core, "TailB", Vector3.new(0, 2, 46))
	beam(a0, a1, tail, 5, 16, ns3(0.2, 0.55, 1), 0.3, "Tail")
	beam(a0, a1, ice, 3, 4, ns3(0.05, 0.5, 1), 0.9, "TailCore")
	emitter(att(core, "Sparks"), {
		Texture = TEX.star, Color = ColorSequence.new(ice, glow), LightEmission = 1,
		Rate = 14, Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(3, 6),
		SpreadAngle = Vector2.new(180, 180), Size = ns2(2.6, 0), Transparency = ns2(0.1, 1),
		RotSpeed = NumberRange.new(-120, 120), Drag = 1,
	})
	-- звёзды вокруг орбиты, чтобы гнездо не пустовало, пока комета
	-- на дальней стороне
	for _ = 1, 5 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(20, R - 12)
		star4(root.static, Vector3.new(math.cos(a) * r, c.Y + rng:NextNumber(24, 40), z + math.sin(a) * r), rng:NextNumber(2.8, 4), STAR)
	end
end

local function nebulaSite(root, rng, z)
	local c = Vector3.new(0, 95, z)
	-- туманность «дышит» (Bob) и еле заметно плывёт (Spin)
	local m = mover(root, "nebula", CFrame.new(c), 0.02, 1.5)
	-- клубов двадцать, плоских и тесных: четырнадцать круглых при разлёте 34
	-- читались связкой шаров; плюс три длинных выброса-«рукава» по краям
	puffs(m, rng, c, 20, Vector3.new(26, 5, 15), 14, 26, 0.4, 0.58)
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2 + 0.4
		local dir = Vector3.new(math.cos(a), 0, math.sin(a) * 0.7)
		local p = c + dir * 30 + Vector3.new(0, rng:NextNumber(-3, 3), 0)
		part(m, BALL, Vector3.new(30, 6, 9), CFrame.lookAt(p, p + dir) * CFrame.Angles(0, math.pi / 2, 0), NEB[i], PLASTIC, { Transparency = 0.55 })
	end
	-- новорождённая звезда в сердце и звёзды-крапины в клубах
	local white = C(240, 248, 255)
	part(m, BALL, Vector3.new(7, 7, 7), CFrame.new(c), white, NEON)
	part(m, BALL, Vector3.new(16, 16, 16), CFrame.new(c), C(150, 230, 255), PLASTIC, { Transparency = 0.6 })
	for i = 1, 6 do
		star4(m, c + Vector3.new(rng:NextNumber(-30, 30), rng:NextNumber(-5, 9), rng:NextNumber(-18, 18)), rng:NextNumber(2.4, 3.4), i % 2 == 0 and C(150, 240, 255) or STAR)
	end
	emitter(att(m.Axis, "Sparkles"), {
		Texture = TEX.star, Color = ColorSequence.new(C(255, 240, 255), C(160, 230, 255)), LightEmission = 1,
		Rate = 5, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(0.6, 1.6),
		SpreadAngle = Vector2.new(180, 180), Size = ns2(2.4, 0), Transparency = ns3(0.4, 0.1, 1),
		RotSpeed = NumberRange.new(-60, 60),
	})
end

-- ЕЩЁ ПЛАНЕТЫ В ВОЗДУХЕ (26 сентября 2026; владелец: «планетам над
-- большими декорациями больше внимания и поставить ещё несколько просто
-- в воздухе»): четыре рода — каменная красная в кратерах с шапкой,
-- ледяная с трещинами и кольцом, лавовая в корке со светящимися
-- разломами, газовая с полосами. У каждой свой наклон и своё вращение.
local function freePlanet(root, rng, c, kind)
	local tilt = CFrame.Angles(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5))
	local axisCF = CFrame.new(c) * tilt
	local m = mover(root, "planet_" .. kind, axisCF, rng:NextNumber(0.12, 0.25) * (rng:NextNumber() < 0.5 and -1 or 1))
	local R = rng:NextNumber(5.5, 8)
	if kind == "rocky" then
		part(m, BALL, Vector3.new(R * 2, R * 2, R * 2), axisCF, C(206, 104, 72))
		for _ = 1, 7 do
			local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
			patch(m, c, R * 1.01, dir, R * rng:NextNumber(0.35, 0.6), C(236, 150, 110))
			patch(m, c, R * 1.03, dir, R * rng:NextNumber(0.2, 0.3), C(150, 64, 48))
		end
		part(m, BALL, Vector3.new(R * 1.1, R * 0.34, R * 1.1), axisCF * CFrame.new(0, R * 0.9, 0), C(250, 246, 240))
	elseif kind == "ice" then
		part(m, BALL, Vector3.new(R * 2, R * 2, R * 2), axisCF, C(176, 222, 246))
		for _ = 1, 5 do
			local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
			patch(m, c, R * 1.01, dir, R * rng:NextNumber(0.5, 0.8), C(236, 248, 255))
		end
		for _ = 1, 4 do
			local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
			local p = c + dir * R * 0.99
			part(m, BLOCK, Vector3.new(R * 0.9, 0.3, 0.3), CFrame.lookAt(p, c) * CFrame.Angles(0, 0, rng:NextNumber(0, 3)), C(80, 200, 240), NEON)
		end
		band(m, axisCF, R * 1.7, R * 0.5, 0.4, 20, C(210, 236, 250))
	elseif kind == "lava" then
		part(m, BALL, Vector3.new(R * 1.96, R * 1.96, R * 1.96), axisCF, C(246, 84, 14), NEON)
		for _ = 1, 16 do
			local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
			patch(m, c, R, dir, R * rng:NextNumber(0.6, 0.9), C(48, 38, 40), SLATE)
		end
	else
		part(m, BALL, Vector3.new(R * 2, R * 1.9, R * 2), axisCF, C(90, 196, 180))
		for i, lat in ipairs({ -0.6, -0.25, 0.1, 0.45, 0.75 }) do
			local rr = R * math.sqrt(1 - lat * lat) * 1.02
			part(m, CYL, Vector3.new(i % 2 == 0 and 1.4 or 0.8, rr * 2, rr * 2), axisCF * CFrame.new(0, lat * R * 0.95, 0) * CFrame.Angles(0, 0, math.pi / 2), i % 2 == 0 and C(46, 130, 150) or C(186, 240, 220))
		end
		patch(m, c, R * 1.02, axisCF:VectorToWorldSpace(Vector3.new(1, -0.2, 0.3)), R * 0.6, C(250, 250, 236))
	end
	-- у каждой — крошка-луна рядом, привязанная к той же оси
	moon(m, axisCF * Vector3.new(R * 1.9, R * 0.3, 0), R * 0.34, C(190, 190, 206), C(130, 130, 150), rng, 2)
end

local function buildCosmos(zone, root)
	local rng = Random.new(9009)
	local sites = { 0.13, 0.38, 0.63, 0.88 }
	beltSite(root, rng, siteZ(zone, sites[1]))
	planetSite(root, rng, siteZ(zone, sites[2]), true)
	cometSite(root, rng, siteZ(zone, sites[3]), 72)
	nebulaSite(root, rng, siteZ(zone, sites[4]))
	-- клочья туманности между гнёздами
	for i = 1, 3 do
		local z = siteZ(zone, (sites[i] + sites[i + 1]) / 2)
		local x = (i % 2 == 0 and -1 or 1) * rng:NextNumber(18, 40)
		puffs(root.static, rng, Vector3.new(x, 108, z), 4, Vector3.new(16, 4, 12), 12, 18, 0.48, 0.6)
	end
	-- планеты в воздухе между гнёздами, у стен и над дорогой по очереди
	local kinds = { "rocky", "ice", "lava", "gas", "rocky", "ice" }
	for i, f in ipairs({ 0.05, 0.25, 0.5, 0.72, 0.95 }) do
		local z = siteZ(zone, f)
		local hw = halfWidth(z) - 26
		local x = (i % 2 == 0 and -1 or 1) * rng:NextNumber(hw * 0.4, hw)
		freePlanet(root, rng, Vector3.new(x, rng:NextNumber(98, 112), z), kinds[i])
	end
	-- звёзды-крапины по всей длине, выше всего остального
	for _ = 1, 26 do
		local z = siteZ(zone, rng:NextNumber(0.03, 0.97))
		local hw = halfWidth(z) - 18
		star4(root.static, Vector3.new(rng:NextNumber(-hw, hw), rng:NextNumber(108, 124), z), rng:NextNumber(2.6, 4.2), STAR, rng:NextNumber(0.3, 1.2))
	end
end

----------------------------------------------------------------
-- 10 · НЕБО — солнце с лучами, радуга, облака-острова с домиками, шары,
-- мельница, падающие звёзды
----------------------------------------------------------------
local RAINBOW = { C(255, 64, 64), C(255, 150, 40), C(255, 232, 64), C(90, 214, 96), C(64, 150, 255), C(90, 80, 225), C(170, 90, 230) }

-- домик: стены, двускатная крыша из двух клиньев (высокая грань WedgePart
-- на +Z — к коньку: передний клин без поворота, задний развёрнут
-- на 180°), труба, дверь и два светящихся окна на фасаде (−Z рамы)
local function house(parent, cf, w, d, h, wall, roof)
	part(parent, BLOCK, Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), wall)
	local rh, ov = h * 0.62, 0.8
	local half = (d + ov * 2) / 2
	wedge(parent, Vector3.new(w + ov * 2, rh, half), cf * CFrame.new(0, h + rh / 2, -half / 2), roof)
	wedge(parent, Vector3.new(w + ov * 2, rh, half), cf * CFrame.new(0, h + rh / 2, half / 2) * CFrame.Angles(0, math.pi, 0), roof)
	part(parent, BLOCK, Vector3.new(w * 0.18, rh * 0.9, w * 0.18), cf * CFrame.new(w * 0.28, h + rh * 0.7, d * 0.15), C(96, 90, 92))
	part(parent, BLOCK, Vector3.new(w * 0.26, h * 0.6, 0.3), cf * CFrame.new(0, h * 0.3, -d / 2 - 0.1), C(96, 62, 40))
	for s = -1, 1, 2 do
		part(parent, BLOCK, Vector3.new(w * 0.2, w * 0.2, 0.3), cf * CFrame.new(s * w * 0.3, h * 0.62, -d / 2 - 0.1), C(255, 226, 120), NEON)
	end
end

-- дерево не из набора игры: ствол и две круглые массы кроны
local function roundTree(parent, pos, h, crown)
	cylV(parent, h * 0.16, h * 0.5, pos + Vector3.new(0, h * 0.25, 0), C(110, 78, 52))
	part(parent, BALL, Vector3.new(h * 0.7, h * 0.62, h * 0.7), CFrame.new(pos + Vector3.new(0, h * 0.62, 0)), crown)
	part(parent, BALL, Vector3.new(h * 0.45, h * 0.4, h * 0.45), CFrame.new(pos + Vector3.new(h * 0.18, h * 0.84, h * 0.1)), crown:Lerp(C(255, 255, 255), 0.15))
end

-- облако-остров: клубы, пятачок земли с травой, домик и дерево; фасад
-- домика смотрит по −Z рамы — yaw разворачивает его к коридору. Низ
-- облака на y − 10.5, Bob сверху: y не ниже 68.
-- Всё в k раз крупнее первого прохода (k = 1.4): остров в 24 с домиком
-- в 5.6 с земли из-под стены читался игрушкой на облаке.
local function cloudIsle(root, rng, x, y, z, yaw, spin, bob, smoke)
	local k = 1.4
	local axisCF = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	local m = mover(root, "cloud_isle", axisCF, spin, bob)
	local white, shade = C(248, 250, 253), C(226, 232, 244)
	part(m, BALL, Vector3.new(24, 10, 20) * k, axisCF * CFrame.new(0, -3 * k, 0), white)
	for i = 1, 4 do
		local a = (i - 0.5) / 4 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local s = rng:NextNumber(10, 14) * k
		part(m, BALL, Vector3.new(s * 1.3, s * 0.75, s), axisCF * CFrame.new(math.cos(a) * 10 * k, (-4 - rng:NextNumber(0, 1.5)) * k, math.sin(a) * 8 * k), i % 2 == 0 and shade or white)
	end
	part(m, BALL, Vector3.new(17, 2.6, 14) * k, axisCF * CFrame.new(0, 1.4 * k, 0), C(120, 90, 62))
	part(m, BALL, Vector3.new(16.4, 2.0, 13.4) * k, axisCF * CFrame.new(0, 2.2 * k, 0), C(96, 176, 90), GRASS)
	local top = 3.1 * k
	local hw, hd, hh = 5.6 * k, 5 * k, 4.6 * k
	local hcf = axisCF * CFrame.new(-1.6 * k, top, 0.6 * k)
	house(m, hcf, hw, hd, hh, C(244, 232, 205), C(204, 84, 62))
	roundTree(m, (axisCF * CFrame.new(5.4 * k, top, -3 * k)).Position, 8 * k, C(80, 170, 90))
	if smoke then
		-- дымок из трубы — один из четырёх эмиттеров локации
		local chimney = hcf * CFrame.new(hw * 0.28, hh + hh * 0.62 * 1.15, hd * 0.15)
		local a = att(m.Axis, "Smoke", axisCF:PointToObjectSpace(chimney.Position))
		emitter(a, {
			Texture = TEX.puff, Color = ColorSequence.new(C(236, 236, 240), C(200, 205, 215)), LightEmission = 0.05,
			Rate = 2.5, Lifetime = NumberRange.new(3, 4.5), Speed = NumberRange.new(1, 1.8),
			SpreadAngle = Vector2.new(20, 20), EmissionDirection = Enum.NormalId.Top,
			Size = ns2(1.2, 3.2), Transparency = ns3(0.4, 0.5, 1), Acceleration = Vector3.new(0.6, 0.4, 0),
		})
	end
end

-- воздушный шар: кружит на плече 14 и покачивается; полосы — диски чуть
-- шире шара (та же стопка, что у полос планеты); низ корзины на y − 12.8
local function balloon(root, x, y, z, tone, tone2, spin)
	local axisCF = CFrame.new(x, y, z)
	local m = mover(root, "balloon", axisCF, spin, 2.2)
	local c = axisCF * Vector3.new(14, 0, 0)
	part(m, BALL, Vector3.new(11, 13, 11), CFrame.new(c), tone)
	for _, lat in ipairs({ -0.35, 0.35 }) do
		local rr = 5.5 * math.sqrt(1 - lat * lat) * 1.03
		cylV(m, rr * 2, 1.4, c + Vector3.new(0, lat * 6.5, 0), tone2)
	end
	cylV(m, 3.2, 1.6, c - Vector3.new(0, 7.2, 0), C(120, 84, 50))
	local basket = c - Vector3.new(0, 11.5, 0)
	part(m, BLOCK, Vector3.new(3.4, 2.6, 3.4), CFrame.new(basket), C(150, 106, 60), WOOD)
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		rod(m, c + Vector3.new(math.cos(a) * 4.4, -5.6, math.sin(a) * 4.4), basket + Vector3.new(math.cos(a) * 1.5, 1.3, math.sin(a) * 1.5), 0.25, C(80, 60, 40))
	end
end

-- мельница на неподвижном облаке: лопасти — свой движок с осью НАБОК
-- (клиент крутит вокруг +Y детали Axis, поэтому +Y положен вдоль оси
-- мельницы, лицом по −Z рамы — к коридору). Вложить движок в движок
-- нельзя: клиент считает каждый от своей базы, и лопасти отстали бы
-- от качающегося острова.
local function windmillIsle(root, rng, x, y, z, yaw)
	local st = root.static
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	local white, shade = C(248, 250, 253), C(226, 232, 244)
	part(st, BALL, Vector3.new(26, 10, 22), base * CFrame.new(0, -3, 0), white)
	for i = 1, 4 do
		local a = (i - 0.5) / 4 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local s = rng:NextNumber(10, 14)
		part(st, BALL, Vector3.new(s * 1.3, s * 0.75, s), base * CFrame.new(math.cos(a) * 11, -4 - rng:NextNumber(0, 1.5), math.sin(a) * 9), i % 2 == 0 and shade or white)
	end
	part(st, BALL, Vector3.new(18, 2.6, 15), base * CFrame.new(0, 1.4, 0), C(120, 90, 62))
	part(st, BALL, Vector3.new(17.4, 2.0, 14.4), base * CFrame.new(0, 2.2, 0), C(96, 176, 90), GRASS)
	local top = 3.1
	local tower = base * CFrame.new(0, top, 0)
	cylV(st, 4.2, 10, tower.Position + Vector3.new(0, 5, 0), C(238, 226, 200))
	part(st, BALL, Vector3.new(5.2, 3.4, 5.2), CFrame.new(tower.Position + Vector3.new(0, 10.6, 0)), C(204, 84, 62))
	part(st, BLOCK, Vector3.new(1.2, 2.4, 0.3), tower * CFrame.new(0, 1.3, -2.15), C(96, 62, 40))
	roundTree(st, (base * CFrame.new(-6.4, top, 3.4)).Position, 7, C(80, 170, 90))
	local hub = (tower * CFrame.new(0, 9.4, -3.0)).Position
	local axisCF = CFrame.fromMatrix(hub, base.RightVector, base.LookVector)
	local mill = mover(root, "windmill", axisCF, 0.9)
	part(mill, BALL, Vector3.new(1.8, 1.8, 1.8), CFrame.new(hub), C(96, 62, 40))
	rod(mill, hub, (tower * CFrame.new(0, 9.4, -1.6)).Position, 0.8, C(96, 62, 40))
	for i = 0, 3 do
		local a = i * math.pi / 2
		local radial = axisCF:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a)))
		local p = hub + radial * 5.1
		part(mill, BLOCK, Vector3.new(9.4, 0.3, 2.1), CFrame.fromMatrix(p, radial, axisCF.UpVector), C(240, 236, 226))
	end
end

-- солнце: золотой диск лицом вниз-вперёд (нормаль на 35° от отвеса
-- к −Z, к подходящему игроку; диск двусторонний — уходящему видна изнанка
-- под углом), неоновая сердцевина, полупрозрачный ореол позади, веер
-- из 12 лучей-Beam от кромки диска к кольцу — длинный и короткий через
-- один; аттачменты лучей в плоскости диска (локальная YZ цилиндра,
-- X — его ось), и Spin движка вокруг нормали крутит весь веер
local function sun(root, z)
	local c = Vector3.new(0, 97, z)
	local n = Vector3.new(0, -math.cos(math.rad(35)), -math.sin(math.rad(35)))
	local axisCF = CFrame.fromMatrix(c, Vector3.xAxis, n)
	local m = mover(root, "sun", axisCF, 0.16)
	local gold, coreTone, haloTone = C(247, 190, 52), C(255, 222, 110), C(255, 205, 90)
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	local disc = part(m, CYL, Vector3.new(2.4, 24, 24), axisCF * flat, gold)
	local core = part(m, CYL, Vector3.new(2.9, 14, 14), axisCF * flat, coreTone, NEON)
	part(m, CYL, Vector3.new(0.6, 34, 34), axisCF * CFrame.new(0, -1.8, 0) * flat, haloTone, PLASTIC, { Transparency = 0.62 })
	for i = 1, 12 do
		local a = (i - 1) / 12 * math.pi * 2
		local long = i % 2 == 0
		local L = long and 34 or 26
		local a0 = att(disc, "RayA" .. i, Vector3.new(0, math.cos(a) * 11.5, math.sin(a) * 11.5))
		local a1 = att(disc, "RayB" .. i, Vector3.new(0, math.cos(a) * L, math.sin(a) * L))
		beam(a0, a1, gold, long and 4.4 or 3.4, 0.6, ns2(0.15, 0.95), 0.4, "Ray" .. i)
	end
	emitter(att(core, "Dust"), {
		Texture = TEX.star, Color = ColorSequence.new(C(255, 236, 160), C(255, 200, 90)), LightEmission = 0.8,
		Rate = 5, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(180, 180), Size = ns2(2.4, 0), Transparency = ns2(0.15, 1),
		RotSpeed = NumberRange.new(-90, 90), Acceleration = Vector3.new(0, -0.8, 0), Drag = 0.6,
	})
	local L = Instance.new("PointLight")
	L.Color, L.Range, L.Brightness, L.Shadows = C(255, 214, 120), 60, 1.0, false
	L.Parent = core
end

-- радуга: семь полос, каждая — две четверти эллиптической арки (нога →
-- вершина → нога) на одной невидимой детали; плоскость арки — хорда
-- вдоль X, «вверх» отклонён к −Z на lean (лицом к подходящему: из-под
-- вершины лента видна на sin lean, без наклона — ребром). У ноги X = вверх,
-- Y = вдоль хорды; у вершины X = вдоль хорды, Y = вверх-в-плоскости —
-- между ними ширина поворачивается и остаётся в плоскости (см. шапку
-- блока). Полосы концентрические: ноги внутренних вдвинуты на w, вершина
-- ниже на w; ширина w·1.06 — без щелей
local function rainbow(parent, x0, x1, y0, apex, z, lean, w)
	local up = Vector3.new(0, math.cos(lean), -math.sin(lean))
	local X = Vector3.xAxis
	local hub = part(parent, BLOCK, Vector3.new(1, 1, 1), CFrame.new((x0 + x1) / 2, y0, z), C(255, 255, 255), PLASTIC, { Transparency = 1 })
	local cx = (x0 + x1) / 2
	for k, col in ipairs(RAINBOW) do
		local inset = (k - 1) * w
		local a, h = (x1 - x0) / 2 - inset, apex - y0 - inset
		local footL, footR = Vector3.new(cx - a, y0, z), Vector3.new(cx + a, y0, z)
		local top = Vector3.new(cx, y0, z) + up * h
		-- ноги тают: обрыв ленты в воздухе над стеной читался срезом
		local halves = {
			{ CFrame.fromMatrix(footL, up, X), CFrame.fromMatrix(top, X, up), BEZ * h, BEZ * a,
				NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.3, 0.32), NumberSequenceKeypoint.new(1, 0.32) }) },
			{ CFrame.fromMatrix(top, X, up), CFrame.fromMatrix(footR, -up, X), BEZ * a, BEZ * h,
				NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.32), NumberSequenceKeypoint.new(0.7, 0.32), NumberSequenceKeypoint.new(1, 0.8) }) },
		}
		for i, hv in ipairs(halves) do
			local a0 = att(hub, ("Rb%d_%dA"):format(k, i))
			a0.WorldCFrame = hv[1]
			local a1 = att(hub, ("Rb%d_%dB"):format(k, i))
			a1.WorldCFrame = hv[2]
			local b = beam(a0, a1, col, w * 1.06, w * 1.06, hv[5], 0.15, ("Band%d_%d"):format(k, i))
			b.FaceCamera = false
			b.CurveSize0, b.CurveSize1 = hv[3], hv[4]
			b.Segments = 24
		end
	end
end

-- падающие звёзды: редкие искры из невидимого короба под потолком,
-- летят вниз-вбок, вытянуты по ходу (Squash при VelocityParallel).
-- Короб узкий и наклонён на 38° — грань Left смотрит вниз-влево; короб
-- во всю ширину коридора с тем же наклоном вылезал бы за 130 своим краем
local function shootingStars(root, z, x)
	local box = part(root.static, BLOCK, Vector3.new(30, 2, 70), CFrame.new(x, 118, z) * CFrame.Angles(0, 0, math.rad(38)), C(255, 255, 255), PLASTIC, { Transparency = 1 })
	emitter(box, {
		Texture = TEX.star, Color = ColorSequence.new(C(255, 255, 255), C(255, 214, 120)), LightEmission = 1,
		Rate = 0.3, Lifetime = NumberRange.new(1.3, 1.7), Speed = NumberRange.new(38, 46),
		SpreadAngle = Vector2.new(6, 6), EmissionDirection = Enum.NormalId.Left,
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = ns2(3.5, 2.5),
		Size = ns2(3.2, 1.4), Transparency = ns3(0.1, 0.2, 1),
	})
end

local function buildSky(zone, root)
	local rng = Random.new(10010)
	local sites = { 0.12, 0.37, 0.62, 0.87 }
	local zA, zB, zC, zD = siteZ(zone, sites[1]), siteZ(zone, sites[2]), siteZ(zone, sites[3]), siteZ(zone, sites[4])
	-- вход: два острова по бокам, шар, падающие звёзды
	-- низ облака на y − 15 (×1.4), плюс Bob: y не ниже 73
	cloudIsle(root, rng, -58, 76, zA - 30, -math.pi / 2, 0.025, 2.0, true)
	cloudIsle(root, rng, 54, 80, zA + 46, math.pi / 2, -0.02, 2.4)
	balloon(root, 0, 82, zA + 130, C(236, 82, 90), C(250, 228, 120), 0.05)
	shootingStars(root, zA + 70, 34)
	-- солнце над серединой, остров поодаль
	sun(root, zB)
	cloudIsle(root, rng, -70, 76, zB + 90, -math.pi / 2, 0.02, 1.8)
	-- радуга от стены до стены, под ней остров и мельница
	local hw = halfWidth(zC)
	-- наклон 40°: с подхода по-прежнему анфас, а из-под вершины лента видна
	-- на sin 40 — при 30° полосы под собой сходились в нитки
	rainbow(root.static, -(hw - 8), hw - 8, 62, 114, zC, math.rad(40), 4)
	cloudIsle(root, rng, 52, 75, zC - 70, math.pi / 2, -0.025, 2.2)
	windmillIsle(root, rng, -58, 72, zC + 80, -math.pi / 2)
	-- финал: остров, шар, малая радуга сбоку, ещё звёзды
	cloudIsle(root, rng, -30, 78, zD - 40, -math.pi / 2, 0.02, 2.0)
	balloon(root, 40, 80, zD + 60, C(96, 160, 240), C(250, 250, 250), -0.045)
	local hw2 = halfWidth(zD)
	rainbow(root.static, -(hw2 - 10), 34, 60, 100, zD + 120, math.rad(40), 3.4)
	shootingStars(root, zD, 30)
	-- облачка между гнёздами, чтобы пролёты не пустовали
	for i = 1, 3 do
		local z = siteZ(zone, (sites[i] + sites[i + 1]) / 2)
		local x = (i % 2 == 0 and 1 or -1) * rng:NextNumber(20, 50)
		local s = rng:NextNumber(14, 20)
		part(root.static, BALL, Vector3.new(s * 1.4, s * 0.55, s), CFrame.new(x, 104, z), C(248, 250, 253))
		part(root.static, BALL, Vector3.new(s * 0.9, s * 0.5, s * 0.8), CFrame.new(x + s * 0.5, 105.5, z + 3), C(238, 242, 250))
	end
end

----------------------------------------------------------------
-- задники за стенами локаций 9–10
----------------------------------------------------------------
-- Всё здесь — на |x| 250…420 и не ниже 5 + 0.45·|x| + запас: из коридора
-- за стеной 36 видно только то, что над этой линией (build-backdrop)

-- далёкая планета: тёмный шар и неоновая кромка — тонкий диск чуть шире
-- шара, отодвинутый от коридора по лучу взгляда: из коридора читается
-- светящимся ободом вокруг тёмного диска
local function farPlanet(far, rng, x, y, z, d, tone, rim, opts)
	local m = Instance.new("Model")
	m.Name = "planet"
	m.Parent = far
	local c = Vector3.new(x, y, z)
	local view = (c - Vector3.new(0, 5, z)).Unit
	part(m, BALL, Vector3.new(d, d, d), CFrame.new(c), tone)
	part(m, CYL, Vector3.new(0.6, d + 2.6, d + 2.6), CFrame.lookAt(c + view * 1.2, c + view * 10) * CFrame.Angles(0, math.pi / 2, 0), rim, NEON)
	if opts and opts.bands then
		local tiltCF = CFrame.new(c) * CFrame.Angles(math.rad(20), 0, math.rad(-18))
		for _, lat in ipairs({ -0.4, 0.3 }) do
			local rr = d / 2 * math.sqrt(1 - lat * lat) * 1.02
			part(m, CYL, Vector3.new(2.4, rr * 2, rr * 2), tiltCF * CFrame.new(0, lat * d / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), tone:Lerp(C(255, 255, 255), 0.3))
		end
	end
	if opts and opts.craters then
		for _ = 1, opts.craters do
			patch(m, c, d / 2, Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 1), rng:NextNumber(-1, 1)), d * rng:NextNumber(0.2, 0.32), tone:Lerp(C(0, 0, 0), 0.3))
		end
	end
	if opts and opts.ring then
		-- сплошной диск: центр закрыт самим шаром, и с любой стороны
		-- читается кольцом, касающимся планеты — для задника хватает
		part(m, CYL, Vector3.new(0.8, d * 2.2, d * 2.2), CFrame.new(c) * CFrame.Angles(math.rad(25), 0, math.rad(-30)) * CFrame.Angles(0, 0, math.pi / 2), C(190, 170, 240), PLASTIC, { Transparency = 0.15 })
	end
end

local function cosmosFar(far, rng, zone)
	local specs = {
		-- диаметры у верха вилки 20–40: с четырёхсот студов планета в 26
		-- читалась бусиной
		{ f = 0.16, x = -330, y = 238, d = 40, tone = C(64, 56, 168), rim = C(120, 230, 255), bands = true },
		{ f = 0.40, x = 362, y = 268, d = 32, tone = C(188, 58, 150), rim = C(255, 130, 225) },
		{ f = 0.63, x = -300, y = 212, d = 24, tone = C(150, 155, 185), rim = C(220, 232, 255), craters = 4 },
		{ f = 0.87, x = 344, y = 254, d = 36, tone = C(88, 70, 190), rim = C(110, 240, 240), ring = true },
	}
	for _, s in ipairs(specs) do
		farPlanet(far, rng, s.x, s.y, siteZ(zone, s.f), s.d, s.tone, s.rim, s)
	end
	-- звёздная пыль: крупные крапины (с четырёхсот студов и семь студов —
	-- точка), высота от линии видимости
	local dust = Instance.new("Model")
	dust.Name = "stardust"
	dust.Parent = far
	local tones = { STAR, C(160, 236, 255), C(220, 190, 255) }
	for i = 1, 24 do
		local x = (i % 2 == 0 and 1 or -1) * rng:NextNumber(255, 420)
		local y = 5 + 0.45 * math.abs(x) + rng:NextNumber(34, 110)
		star4(dust, Vector3.new(x, y, siteZ(zone, rng:NextNumber(0.03, 0.97))), rng:NextNumber(4.5, 7), tones[(i % 3) + 1], rng:NextNumber(0.2, 1.3))
	end
end

-- парящий остров задника: купол земли с двумя выступами снизу (как isle
-- в build-backdrop), травяная плита, по кромке угловатые глыбы Slate,
-- два клина-утёса и плоские травяные плиты поверх купола («острова
-- фигуристые»); сверху — домик, дерево, водопад в пустоту
local FAR_ROCKS = { C(104, 82, 64), C(92, 72, 56), C(118, 94, 74) }
local function farIsle(far, rng, x, y, z, r, extras)
	local m = Instance.new("Model")
	m.Name = "isle"
	m.Parent = far
	local rock, rock2, grass = C(112, 88, 70), C(96, 74, 58), C(72, 142, 84)
	part(m, BALL, Vector3.new(r * 2, r * 1.1, r * 1.8), CFrame.new(x, y, z), rock)
	part(m, BALL, Vector3.new(r * 1.15, r * 1.5, r * 1.05), CFrame.new(x + r * 0.05, y - r * 0.7, z - r * 0.05), rock2)
	part(m, BALL, Vector3.new(r * 0.6, r * 0.9, r * 0.55), CFrame.new(x - r * 0.35, y - r * 0.9, z + r * 0.3), rock2)
	-- травяная плита толще, чем у задника (0.75r против 0.5r): из коридора
	-- остров виден снизу, и зелёная кромка — единственное, что говорит
	-- «сверху сад», а не «висит камень»
	part(m, BALL, Vector3.new(r * 2.1, r * 0.75, r * 1.9), CFrame.new(x, y + r * 0.4, z), grass, GRASS)
	local top = y + r * 0.62
	-- корни-сосульки из-под купола
	for _ = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		local dd = r * rng:NextNumber(0.2, 0.6)
		local base = Vector3.new(x + math.cos(a) * dd, y - r * 0.5, z + math.sin(a) * dd)
		rod(m, base, base + Vector3.new(rng:NextNumber(-3, 3), -r * rng:NextNumber(0.6, 1.1), rng:NextNumber(-3, 3)), r * 0.09, rock2)
	end
	for _ = 1, 4 do
		local a = rng:NextNumber(0, math.pi * 2)
		local dd = r * rng:NextNumber(0.55, 0.95)
		local s = r * rng:NextNumber(0.25, 0.5)
		part(m, BLOCK, Vector3.new(s, s * rng:NextNumber(0.6, 1.3), s * rng:NextNumber(0.6, 1.2)),
			CFrame.new(x + math.cos(a) * dd, y - r * rng:NextNumber(0.05, 0.4), z + math.sin(a) * dd) * CFrame.Angles(rng:NextNumber(-0.6, 0.6), a, rng:NextNumber(-0.5, 0.5)),
			FAR_ROCKS[rng:NextInteger(1, #FAR_ROCKS)], SLATE)
	end
	for _ = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		wedge(m, Vector3.new(r * 0.5, r * 0.35, r * 0.4), CFrame.new(x + math.cos(a) * r * 0.75, top - r * 0.08, z + math.sin(a) * r * 0.75) * CFrame.Angles(0, -a + math.pi / 2, 0), FAR_ROCKS[rng:NextInteger(1, #FAR_ROCKS)], SLATE)
	end
	for _ = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		local w = r * rng:NextNumber(0.5, 0.9)
		part(m, BLOCK, Vector3.new(w, r * 0.06 + 0.4, w * rng:NextNumber(0.5, 0.8)), CFrame.new(x + math.cos(a) * r * 0.35, top - 0.1, z + math.sin(a) * r * 0.35) * CFrame.Angles(0, a, 0), grass, GRASS)
	end
	local toward = x > 0 and -1 or 1   -- к коридору
	if extras.house then
		house(m, CFrame.new(x + toward * r * 0.15, top, z) * CFrame.Angles(0, toward > 0 and -math.pi / 2 or math.pi / 2, 0), r * 0.42, r * 0.36, r * 0.34, C(244, 232, 205), C(204, 84, 62))
	end
	if extras.tree then
		roundTree(m, Vector3.new(x - toward * r * 0.35, top, z + r * 0.3), r * 0.7, C(80, 170, 90))
	end
	if extras.fall then
		-- водопад в пустоту с кромки, обращённой к коридору: лист воды,
		-- пена на губе, туман внизу
		local lip = Vector3.new(x + toward * r * 0.92, top - r * 0.05, z - r * 0.15)
		part(m, BLOCK, Vector3.new(r * 0.16, r * 1.4, r * 0.3), CFrame.new(lip + Vector3.new(toward * r * 0.08, -r * 0.7, 0)), C(150, 210, 250), GLASS, { Transparency = 0.35 })
		part(m, BALL, Vector3.new(r * 0.32, r * 0.12, r * 0.38), CFrame.new(lip), C(240, 248, 255))
		part(m, BALL, Vector3.new(r * 0.5, r * 0.3, r * 0.5), CFrame.new(lip + Vector3.new(toward * r * 0.1, -r * 1.4, 0)), C(236, 246, 255), PLASTIC, { Transparency = 0.4 })
	end
end

-- неподвижный шар задника (тот же, что кружит над коридором, но без движка)
local function farBalloon(far, x, y, z, tone, tone2)
	local m = Instance.new("Model")
	m.Name = "balloon"
	m.Parent = far
	local c = Vector3.new(x, y, z)
	part(m, BALL, Vector3.new(16, 19, 16), CFrame.new(c), tone)
	for _, lat in ipairs({ -0.35, 0.35 }) do
		local rr = 8 * math.sqrt(1 - lat * lat) * 1.03
		cylV(m, rr * 2, 2, c + Vector3.new(0, lat * 9.5, 0), tone2)
	end
	local basket = c - Vector3.new(0, 16.5, 0)
	part(m, BLOCK, Vector3.new(5, 4, 5), CFrame.new(basket), C(150, 106, 60), WOOD)
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		rod(m, c + Vector3.new(math.cos(a) * 6.4, -8.2, math.sin(a) * 6.4), basket + Vector3.new(math.cos(a) * 2.2, 2, math.sin(a) * 2.2), 0.35, C(80, 60, 40))
	end
end

local function skyFar(far, rng, zone)
	-- высота от линии видимости: низ острова на 1.45·r ниже центра
	local specs = {
		{ f = 0.10, x = -300, r = 28, house = true, fall = true },
		{ f = 0.27, x = 372, r = 24, tree = true },
		{ f = 0.44, x = -352, r = 32, house = true, tree = true },
		{ f = 0.60, x = 296, r = 26, fall = true, tree = true },
		{ f = 0.76, x = -386, r = 30, tree = true },
		{ f = 0.92, x = 330, r = 27, house = true, fall = true },
	}
	for _, s in ipairs(specs) do
		local y = 5 + 0.45 * math.abs(s.x) + 1.45 * s.r + rng:NextNumber(24, 52)
		farIsle(far, rng, s.x, y, siteZ(zone, s.f), s.r, s)
	end
	farBalloon(far, 262, 5 + 0.45 * 262 + 40 + 40, siteZ(zone, 0.36), C(236, 82, 90), C(250, 228, 120))
	farBalloon(far, -270, 5 + 0.45 * 270 + 40 + 62, siteZ(zone, 0.68), C(96, 160, 240), C(250, 250, 250))
end

local FAR_BUILDERS = { cosmos = cosmosFar, sky = skyFar }

----------------------------------------------------------------
-- сборка
----------------------------------------------------------------
local BUILDERS = { ocean = buildOcean, sakura = buildSakura, mushroom = buildMushroom, crystal = buildCrystal, volcano = buildVolcano, cosmos = buildCosmos, sky = buildSky }

local function build(zone)
	local folder = Scenery:FindFirstChild(zone.id .. "_" .. zone.theme)
	if not folder then error("no Scenery folder for " .. zone.theme) end
	local old = folder:FindFirstChild("overhead")
	if old then old:Destroy() end
	local root = Instance.new("Model")
	root.Name = "overhead"
	local st = Instance.new("Model")
	st.Name = "static"
	st.Parent = root
	BUILDERS[zone.theme](zone, root)
	-- задник за стенами (локации 9–10) — своя модель `far` с атрибутом Far:
	-- клиент её не двигает (атрибутов Spin/Bob нет), потолок 130 на неё
	-- не действует, проверки свои — ниже
	local far
	if FAR_BUILDERS[zone.theme] then
		far = Instance.new("Model")
		far.Name = "far"
		far:SetAttribute("Far", true)
		far.Parent = root
		FAR_BUILDERS[zone.theme](far, Random.new(zone.id * 1001), zone)
	end
	root.Parent = folder
	-- проверки: ничего ниже Y_MIN и выше Y_MAX — С УЧЁТОМ Bob: движок
	-- с амплитудой 2 ходит на два студа ниже своего статического низа
	-- (фонари сакуры: 57.9 в месте, 55.9 в игре), — бюджет ламп и эмиттеров
	local lo, hi = math.huge, -math.huge
	for _, m in ipairs(root:GetChildren()) do
		if m ~= far then
			local mlo, mhi = extent(m)
			local bob = tonumber(m:GetAttribute("Bob")) or 0
			lo, hi = math.min(lo, mlo - bob), math.max(hi, mhi + bob)
		end
	end
	local lamps, emitters, movers, beams, solid = 0, 0, 0, 0, 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("PointLight") then lamps += 1 end
		if d:IsA("ParticleEmitter") then emitters += 1 end
		if d:IsA("Beam") then beams += 1 end
		if d:IsA("Model") and (d:GetAttribute("Spin") or d:GetAttribute("Bob")) then movers += 1 end
		-- всё проходимо и невидимо для лучей: ни персонаж, ни луч нор
		if d:IsA("BasePart") and (d.CanCollide or d.CanQuery or d.CanTouch) then solid += 1 end
	end
	-- задник: каждая деталь целиком ЗА гранью стен (крыша Bounds лежит
	-- над следом стен с полем 8 — держим 40), не ниже линии видимости
	-- 5 + 0.45·|x| и не заслонена стеной для луча с уровня игрока
	-- из середины коридора
	local farParts, farBad, farHidden = 0, 0, 0
	if far then
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { Walls, Map.Ground }
		for _, p in ipairs(far:GetDescendants()) do
			if p:IsA("BasePart") then
				farParts += 1
				local h = halfExtents(p)
				local ax = math.abs(p.Position.X)
				if ax - h.X < halfWidth(p.Position.Z) + 40 or p.Position.Y - h.Y < 5 + 0.45 * ax then
					farBad += 1
				end
				local eye = Vector3.new(0, 5, p.Position.Z)
				if workspace:Raycast(eye, p.Position - eye, rp) then farHidden += 1 end
			end
		end
	end
	assert(lo >= Y_MIN, ("%s: деталь ниже %d (низ %.1f)"):format(zone.theme, Y_MIN, lo))
	assert(hi <= Y_MAX, ("%s: деталь выше %d (верх %.1f)"):format(zone.theme, Y_MAX, hi))
	assert(lamps <= 1 and emitters <= 4, ("%s: ламп %d, эмиттеров %d"):format(zone.theme, lamps, emitters))
	assert(solid == 0, ("%s: твёрдых или видимых лучу деталей %d"):format(zone.theme, solid))
	assert(farBad == 0 and farHidden == 0, ("%s: задник — %d деталей у стен или ниже линии видимости, %d заслонено стеной"):format(zone.theme, farBad, farHidden))
	return ("%d деталей (+%d задник), Y %.1f…%.1f (с Bob), движков %d, эмиттеров %d, лент %d, ламп %d"):format(count(root) - farParts, farParts, lo, hi, movers, emitters, beams, lamps)
end

-- Без аргумента — все семь; со списком тем — только они (`f({ "sakura" })`).
return function(only)
	local want = nil
	if only then
		want = {}
		for _, t in ipairs(only) do want[t] = true end
	end
	CHS:SetWaypoint("overhead before")
	local report = {}
	for _, zone in ipairs(Config.zones) do
		if BUILDERS[zone.theme] and (want == nil or want[zone.theme]) then
			local ok, res = pcall(build, zone)
			table.insert(report, ("%s: %s"):format(zone.theme, ok and tostring(res) or ("FAIL " .. tostring(res))))
		end
	end
	CHS:SetWaypoint("overhead after")
	print(table.concat(report, "\n"))
	return table.concat(report, "\n")
end
