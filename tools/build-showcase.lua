--!nocheck
-- СТЕНД-ПЛАТФОРМА `workspace.Showcase` — кандидаты локаций 9 (небесные
-- острова) и 10 (космос), сентябрь 2026 (docs/sky-cosmos.md). В каждом
-- отсеке шестнадцать растений с семечками — ряды A и B по восемь,
-- владелец выбирает одно из пары, — и четыре секрета, из которых
-- выбирает два. За задней стеной базы (Z < 0), в игру не входит, как
-- прежний Testbed. Смотреть со стороны большего Z: камера (0, 260, 200)
-- → (0, 0, −700) на весь стенд, (0, 120, +300) от центра отсека — на один.
--
-- Раскладка отсека (Z относительно центра: SKY −420, COSMOS −1020):
--   плита 1100×420 (Z −210…+210), позади фартук секретов 700×160 (−370…−210)
--   ряд A: постамент растения Z −60, семечка Z −20, плашка Z +2
--   ряд B: постамент растения Z +60, семечка Z +100, плашка Z +122
--   колонки X −420…420 шагом 120 (слот 1 слева); растение Ø40, семечко Ø16,
--   цвет постамента — цвет редкости (= Theme.rarity, числа ниже)
--   секреты Z −290, X −180/−60/60/180, Ø56, красные; плашки Z −250;
--   яйцо секрета X +300, метка «SECRETS» X −300; заголовок отсека Z +190;
--   метки рядов A/B на X −520
-- Модели ×2 (model:ScaleTo(2)), сажаются Common.seat по постаменту;
-- над макушкой BillboardGui «A · Cloud Puff · Common» (+ « · STUB», пока
-- на постаменте заглушка), на земле плашка «A · Cloud Puff».
--
-- Запуск из консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.ShowcaseTool:Clone(); c.Parent = workspace
--   local T = require(c); print(T.build()); c:Destroy()
--   T.build("SKY") — один отсек; T.rebuild("SKY", "CloudPuff") — один кандидат
--   (растение и семечко); T.rebuild("COSMOS", "Wormhole") — один секрет.
-- Из песочницы MCP (execute_luau, где require запрещён) — загрузчик по Source:
--   local function load(ms)
--       local f = loadstring(ms.Source)
--       setfenv(f, setmetatable({ script = ms, require = function(m) return load(m) end }, { __index = getfenv() }))
--       return f()
--   end
--   local T = load(game.ReplicatedStorage.Shared.ShowcaseTool)
--   print(T.rebuild("SKY", "CloudPuff"))
-- Живёт ОДНИМ файлом в src/shared/ShowcaseTool.luau (копия этого), чтобы
-- Rojo его синхронизировал; удалить, когда все агенты закончат.
--
-- Свежесть модулей: под настоящим require модули берутся КЛОНОМ папки
-- Plants (require кеширует по экземпляру), под загрузчиком песочницы
-- require и так читает Source заново. Кандидаты Sky/Cosmos грузятся их
-- init поодиночке через pcall: сломанный посреди правки файл соседа
-- не роняет ни стенд, ни чужой rebuild.

local RS = game:GetService("ReplicatedStorage")
local V3 = Vector3.new
local C = Color3.fromRGB
local rad = math.rad

-- = Theme.rarity (src/client/UI/Theme.luau): клиентский модуль сюда
-- не грузится, цвета переписаны числом — менять там, менять и здесь.
local RARITY = {
	Common = C(136, 142, 156),
	Uncommon = C(78, 204, 60),
	Rare = C(52, 122, 240),
	Epic = C(178, 62, 224),
	Legendary = C(240, 194, 30),
	Secret = C(226, 60, 46),
}

local ZONES = {
	SKY = { centerZ = -420, biome = 9, module = "Sky", secrets = "SkySecrets", title = "SKY ISLANDS", floor = "sky",
		plate = C(40, 44, 62), text = C(250, 250, 255) },
	COSMOS = { centerZ = -1020, biome = 10, module = "Cosmos", secrets = "CosmosSecrets", title = "COSMOS", floor = "cosmos",
		plate = C(58, 52, 96), text = C(236, 236, 255) },
}
local ORDER = { "SKY", "COSMOS" }
local LETTERS = { "A", "B", "C", "D" }

local PLATE_X, PLATE_Z = 1100, 420
local APRON_X, APRON_Z, APRON_DZ = 700, 160, -290
local FLOOR_TOP = 1.0
local ROW_Z = { A = -60, B = 60 }
local SEED_DZ, LABEL_DZ = 40, 62
local X0, STEP = -420, 120
local SECRET_Z, SECRET_X = -290, { -180, -60, 60, 180 }
local SECRET_LABEL_DZ = 40
local SECRET_SEED_X, SECRET_MARK_X = 300, -300
local HEADER_Z, MARK_X = 190, -520
local PAD_D, SEED_D, SECRET_D = 40, 16, 56
local PAD_T, SEED_T, SECRET_T = 3.6, 2.4, 5
local PLATE_W, PLATE_H = 100, 16
local SCALE = 2

----------------------------------------------------------------
-- Свежие модули
----------------------------------------------------------------
local function fresh()
	local src = RS.Shared.Plants
	local pc = src
	pcall(function()
		local c = src:Clone()
		c.Parent = workspace
		pc = c
	end)
	local Plants = require(pc)
	local zones = {}
	for key, z in pairs(ZONES) do
		local info = {}
		local okS, set = pcall(require, pc:FindFirstChild(z.module))
		local okX, secrets = pcall(require, pc:FindFirstChild(z.secrets))
		if okS and type(set) == "table" then
			info.set = set
			if okX and type(secrets) == "table" then
				info.secrets = secrets
				-- секреты вписываются в набор так же, как Plants/init делает
				-- с Secrets: растение под своим id, семечко — Secret<id>
				for i, e in ipairs(secrets.list) do
					set.plants[e.id] = e.build
					set.seeds["Secret" .. e.id] = function(m)
						secrets.seed(m, i)
					end
				end
				-- одно яйцо на локацию — постамент SecretSeed
				set.seeds.SecretSeed = function(m)
					secrets.seed(m, 1)
				end
			else
				info.secretsErr = tostring(secrets)
			end
			Plants.biomes[z.biome] = set
		else
			info.err = tostring(set)
		end
		zones[key] = info
	end
	local function done()
		if pc ~= src then
			pc:Destroy()
		end
	end
	return Plants, zones, done
end

----------------------------------------------------------------
-- Геометрия стенда
----------------------------------------------------------------
local function mk(parent, name, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	local ellipsoid = shape == "ball" and (math.abs(size.X - size.Y) > 0.01 or math.abs(size.X - size.Z) > 0.01)
	if shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	elseif shape == "ball" and not ellipsoid then
		p.Shape = Enum.PartType.Ball
	end
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	if ellipsoid then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Parent = parent
	return p
end

-- Подпись на ВЕРХНЕЙ грани читается вдоль Z, а не X (см. NOTES.md,
-- площадка гира): холст берётся (Z·8, X·8), строка поворачивается на 90
-- с размером, поменянным местами, — тогда она ложится вдоль длинной
-- стороны плиты и читается со стороны большего Z (−90 — вверх ногами).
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
	return t
end

local function plate(parent, name, x, z, w, h, text, z2)
	local p = mk(parent, name, "block", V3(w, 1.2, h), CFrame.new(x, FLOOR_TOP + 0.6, z), z2.plate, Enum.Material.SmoothPlastic)
	label(p, text, z2.text)
	return p
end

-- Биллборд над макушкой: создаётся один раз и переписывается при
-- пересборке — часть по имени, текст и высота заново.
local function setTag(labels, name, at, text, color, small)
	local p = labels:FindFirstChild(name)
	if not p then
		p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.Transparency = true, false, 1
		p.Size = V3(1, 1, 1)
		p.Parent = labels
		local b = Instance.new("BillboardGui")
		-- размер в СТУДАХ, не в пикселях: тридцать два биллборда на отсек
		-- в пикселях с полусотни студов складывались в одну кашу поверх
		-- друг друга, в студах они мельчают с расстоянием, как и модели
		b.Size = small and UDim2.fromScale(26, 4) or UDim2.fromScale(48, 6)
		b.MaxDistance = 420
		b.AlwaysOnTop = false
		b.Parent = p
		local t = Instance.new("TextLabel")
		t.Name = "Text"
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.BuilderSansBold
		t.TextScaled = true
		t.Parent = b
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = C(8, 8, 12)
		s.Parent = t
	end
	p.Position = at
	local t = p:FindFirstChild("Text", true)
	t.Text = text
	t.TextColor3 = color or C(255, 228, 140)
	return p
end

local function pad(stands, floorModel, name, x, z, d, thick, color)
	local p = mk(stands, name, "cyl", V3(thick, d, d),
		CFrame.new(x, FLOOR_TOP + thick / 2, z) * CFrame.Angles(0, 0, rad(90)), color, Enum.Material.SmoothPlastic)
	p.CanCollide = true
	-- тёмный обод под постаментом: без него цветной диск лежит наклейкой
	mk(floorModel, "Rim", "cyl", V3(0.8, d + 3, d + 3),
		CFrame.new(x, FLOOR_TOP + 0.4, z) * CFrame.Angles(0, 0, rad(90)), color:Lerp(C(0, 0, 0), 0.45), Enum.Material.SmoothPlastic)
	return p
end

-- Раскладка отсека: где стоят постаменты и плашки — по ней пол
-- обходит их своей мелочью.
local function zoneLayout(cz)
	local L = { circles = {}, rects = {} }
	local function circle(x, z, r)
		L.circles[#L.circles + 1] = { x = x, z = z, r = r }
	end
	local function rect(x, z, hx, hz)
		L.rects[#L.rects + 1] = { x = x, z = z, hx = hx, hz = hz }
	end
	for slot = 1, 8 do
		local x = X0 + (slot - 1) * STEP
		for _, rz in pairs(ROW_Z) do
			circle(x, cz + rz, PAD_D / 2)
			circle(x, cz + rz + SEED_DZ, SEED_D / 2)
			rect(x, cz + rz + LABEL_DZ, PLATE_W / 2, PLATE_H / 2)
		end
	end
	for i = 1, 4 do
		circle(SECRET_X[i], cz + SECRET_Z, SECRET_D / 2)
		rect(SECRET_X[i], cz + SECRET_Z + SECRET_LABEL_DZ, PLATE_W / 2, PLATE_H / 2)
	end
	circle(SECRET_SEED_X, cz + SECRET_Z, SEED_D / 2)
	rect(SECRET_SEED_X, cz + SECRET_Z + SECRET_LABEL_DZ, 40, PLATE_H / 2)
	rect(SECRET_MARK_X, cz + SECRET_Z, 50, PLATE_H / 2)
	rect(0, cz + HEADER_Z, 300, 16)
	rect(MARK_X, cz + ROW_Z.A, 30, PLATE_H / 2)
	rect(MARK_X, cz + ROW_Z.B, 30, PLATE_H / 2)
	return L
end

local function blocked(L, x, z, margin)
	margin = margin or 0
	for _, c in ipairs(L.circles) do
		local dx, dz = x - c.x, z - c.z
		if dx * dx + dz * dz < (c.r + margin) ^ 2 then
			return true
		end
	end
	for _, r in ipairs(L.rects) do
		if math.abs(x - r.x) < r.hx + margin and math.abs(z - r.z) < r.hz + margin then
			return true
		end
	end
	return false
end

local function onPlate(x, z, cz, margin)
	margin = margin or 0
	if math.abs(x) < PLATE_X / 2 - margin and math.abs(z - cz) < PLATE_Z / 2 - margin then
		return true
	end
	if math.abs(x) < APRON_X / 2 - margin and math.abs(z - (cz + APRON_DZ)) < APRON_Z / 2 - margin then
		return true
	end
	return false
end

----------------------------------------------------------------
-- Пол неба: белый камень с травой, облака по краю, остров снизу
----------------------------------------------------------------
local function puff(f, at, r, rng)
	local tone, shade = C(250, 251, 255), C(214, 222, 240)
	mk(f, "Cloud", "ball", V3(r * 2, r * 1.2, r * 1.7), CFrame.new(at), tone)
	for i = 1, 5 do
		local a = i * 1.26 + rng:NextNumber(-0.3, 0.3)
		local d = r * rng:NextNumber(0.45, 0.72)
		local s = r * rng:NextNumber(0.7, 1.1)
		mk(f, "Cloud", "ball", V3(s, s * rng:NextNumber(0.65, 0.9), s * rng:NextNumber(0.8, 1.1)),
			CFrame.new(at + V3(math.cos(a) * d, r * rng:NextNumber(0, 0.4), math.sin(a) * d * 0.85)), tone)
	end
	mk(f, "Cloud", "ball", V3(r * 1.9, r * 0.5, r * 1.6), CFrame.new(at + V3(0, -r * 0.42, 0)), shade)
end

local function skyFloor(root, cz, L)
	local f = Instance.new("Model")
	f.Name = "Floor"
	f.Parent = root
	local rng = Random.new(cz)
	local plateP = mk(f, "Plate", "block", V3(PLATE_X, 2, PLATE_Z), CFrame.new(0, FLOOR_TOP - 1, cz), C(238, 240, 244), Enum.Material.Slate)
	plateP.CanCollide = true
	local apron = mk(f, "Apron", "block", V3(APRON_X, 2, APRON_Z), CFrame.new(0, FLOOR_TOP - 1, cz + APRON_DZ), C(232, 226, 246), Enum.Material.Slate)
	apron.CanCollide = true
	-- остров снизу: каменная капля под плитой и под фартуком
	mk(f, "Belly", "ball", V3(PLATE_X * 0.92, 66, PLATE_Z * 0.88), CFrame.new(0, FLOOR_TOP - 33, cz), C(200, 196, 194), Enum.Material.Slate)
	mk(f, "Belly", "ball", V3(APRON_X * 0.9, 40, APRON_Z * 0.9), CFrame.new(0, FLOOR_TOP - 20, cz + APRON_DZ), C(196, 190, 196), Enum.Material.Slate)
	-- лазурные швы по переднему и заднему краю плиты
	for _, dz in ipairs({ PLATE_Z / 2 - 1.5, -PLATE_Z / 2 + 1.5 }) do
		local s = mk(f, "Seam", "block", V3(PLATE_X, 0.5, 2.4), CFrame.new(0, FLOOR_TOP + 0.05, cz + dz), C(120, 200, 255), Enum.Material.Glass)
		s.Transparency = 0.25
	end
	-- облака по краю: центр на кромке, половина клубка висит за плитой
	local edge = {}
	for x = -520, 521, 86.7 do
		edge[#edge + 1] = V3(x, 0, cz + PLATE_Z / 2 + 6)
		edge[#edge + 1] = V3(x, 0, cz - PLATE_Z / 2 - 6)
	end
	for z = -180, 181, 72 do
		edge[#edge + 1] = V3(PLATE_X / 2 + 6, 0, cz + z)
		edge[#edge + 1] = V3(-PLATE_X / 2 - 6, 0, cz + z)
	end
	for x = -330, 331, 94 do
		edge[#edge + 1] = V3(x, 0, cz + APRON_DZ - APRON_Z / 2 - 6)
	end
	for _, at in ipairs(edge) do
		-- задний край плиты за фартуком не виден — там облаков нет
		if not (math.abs(at.Z - (cz - PLATE_Z / 2 - 6)) < 1 and math.abs(at.X) < APRON_X / 2 - 20) then
			puff(f, at + V3(rng:NextNumber(-14, 14), FLOOR_TOP - 6 + rng:NextNumber(-3, 3), rng:NextNumber(-6, 6)),
				rng:NextNumber(10, 16), rng)
		end
	end
	-- трава по полям плиты и цветы на ней
	local tones = { C(120, 208, 96), C(100, 190, 88), C(140, 218, 108) }
	local flowers = { C(255, 255, 255), C(250, 205, 80), C(255, 196, 214), C(206, 190, 255) }
	local placed = 0
	for _ = 1, 400 do
		if placed >= 46 then
			break
		end
		local x = rng:NextNumber(-PLATE_X / 2 + 16, PLATE_X / 2 - 16)
		local z = cz + rng:NextNumber(-PLATE_Z / 2 + 14, PLATE_Z / 2 - 14)
		local inMargin = math.abs(x) > 470 or (z - cz) > 140 or ((z - cz) < -100)
		if inMargin and not blocked(L, x, z, 10) then
			placed += 1
			local s = rng:NextNumber(9, 16)
			mk(f, "Grass", "ball", V3(s, 1.3, s * rng:NextNumber(0.6, 0.9)),
				CFrame.new(x, FLOOR_TOP + 0.3, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), tones[rng:NextInteger(1, 3)], Enum.Material.Grass)
			for _ = 1, rng:NextInteger(0, 2) do
				local fx, fz = x + rng:NextNumber(-s * 0.35, s * 0.35), z + rng:NextNumber(-s * 0.3, s * 0.3)
				mk(f, "Flower", "ball", V3(1.4, 1.4, 1.4), CFrame.new(fx, FLOOR_TOP + 1.4, fz), flowers[rng:NextInteger(1, 4)])
			end
		end
	end
end

----------------------------------------------------------------
-- Пол космоса: тёмная пыль, неоновые жилы, звёзды, кратеры, осколки
----------------------------------------------------------------
local function cosmosFloor(root, cz, L)
	local f = Instance.new("Model")
	f.Name = "Floor"
	f.Parent = root
	local rng = Random.new(cz)
	-- Slate, не Sand: песок под ярким светом карты (Brightness 3) уходил
	-- в лавандовый, и «тёмная пыль» читалась лиловой плитой
	local plateP = mk(f, "Plate", "block", V3(PLATE_X, 2, PLATE_Z), CFrame.new(0, FLOOR_TOP - 1, cz), C(14, 14, 36), Enum.Material.Slate)
	plateP.CanCollide = true
	local apron = mk(f, "Apron", "block", V3(APRON_X, 2, APRON_Z), CFrame.new(0, FLOOR_TOP - 1, cz + APRON_DZ), C(24, 16, 50), Enum.Material.Slate)
	apron.CanCollide = true
	mk(f, "Belly", "ball", V3(PLATE_X * 0.92, 66, PLATE_Z * 0.88), CFrame.new(0, FLOOR_TOP - 33, cz), C(16, 14, 34), Enum.Material.Slate)
	mk(f, "Belly", "ball", V3(APRON_X * 0.9, 40, APRON_Z * 0.9), CFrame.new(0, FLOOR_TOP - 20, cz + APRON_DZ), C(18, 14, 38), Enum.Material.Slate)
	local NEONS = { C(80, 240, 240), C(240, 80, 220), C(150, 110, 255) }
	-- неоновые жилы: ломаные по свободному полю, ни одна не заходит
	-- на постаменты и плашки — иначе жила читалась бы подсветкой товара
	local veins = 0
	for _ = 1, 300 do
		if veins >= 16 then
			break
		end
		local x = rng:NextNumber(-PLATE_X / 2 + 20, PLATE_X / 2 - 20)
		local z = cz + rng:NextNumber(-PLATE_Z / 2 + 16, PLATE_Z / 2 - 16)
		local heading = rng:NextNumber(0, 6.28)
		local pts = { V3(x, 0, z) }
		local okLine = not blocked(L, x, z, 8)
		for _ = 1, rng:NextInteger(4, 6) do
			if not okLine then
				break
			end
			heading += rng:NextNumber(-0.9, 0.9)
			local len = rng:NextNumber(12, 24)
			local nx, nz = x + math.cos(heading) * len, z + math.sin(heading) * len
			if blocked(L, nx, nz, 8) or not onPlate(nx, nz, cz, 12) then
				okLine = false
			else
				x, z = nx, nz
				pts[#pts + 1] = V3(x, 0, z)
			end
		end
		if okLine and #pts >= 4 then
			veins += 1
			local col = NEONS[(veins % 3) + 1]
			for i = 1, #pts - 1 do
				local a, b = pts[i], pts[i + 1]
				local mid = a:Lerp(b, 0.5) + V3(0, FLOOR_TOP + 0.12, 0)
				local w = 0.9 - i * 0.08
				local seg = mk(f, "Vein", "block", V3(w, 0.24, (b - a).Magnitude + w),
					CFrame.lookAt(mid, b + V3(0, FLOOR_TOP + 0.12, 0)), col, Enum.Material.Neon)
				seg.Transparency = 0.12
				mk(f, "Vein", "ball", V3(w, 0.24, w), CFrame.new(b + V3(0, FLOOR_TOP + 0.12, 0)), col, Enum.Material.Neon)
			end
		end
	end
	-- звёзды в пыли
	local STARS = { C(255, 255, 255), C(200, 250, 255), C(220, 200, 255) }
	local stars = 0
	for _ = 1, 600 do
		if stars >= 110 then
			break
		end
		local x = rng:NextNumber(-PLATE_X / 2 + 8, PLATE_X / 2 - 8)
		local z = cz + rng:NextNumber(-PLATE_Z / 2 - APRON_Z + 8, PLATE_Z / 2 - 8)
		if onPlate(x, z, cz, 6) and not blocked(L, x, z, 4) then
			stars += 1
			local s = rng:NextNumber(0.5, 1.1)
			mk(f, "Star", "ball", V3(s, s, s), CFrame.new(x, FLOOR_TOP + 0.3, z), STARS[rng:NextInteger(1, 3)], Enum.Material.Neon)
		end
	end
	-- кратеры на свободных полосах: за рядом A, перед заголовком, по бокам
	local craters = 0
	for _ = 1, 400 do
		if craters >= 9 then
			break
		end
		local r = rng:NextNumber(5, 11)
		local x = rng:NextNumber(-PLATE_X / 2 + r + 6, PLATE_X / 2 - r - 6)
		local z = cz + rng:NextNumber(-PLATE_Z / 2 + r + 6, PLATE_Z / 2 - r - 6)
		if not blocked(L, x, z, r + 5) then
			craters += 1
			local at = V3(x, FLOOR_TOP, z)
			local floorPart = mk(f, "Crater", "cyl", V3(r * 0.18, r * 1.9, r * 1.9),
				CFrame.new(at + V3(0, -r * 0.02, 0)) * CFrame.Angles(0, 0, rad(90)), C(14, 12, 32), Enum.Material.Slate)
			floorPart.CanCollide = false
			local n = math.max(7, math.floor(r * 1.5))
			for i = 1, n do
				local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
				local d = r * rng:NextNumber(0.86, 1.12)
				local s = r * 0.4 * rng:NextNumber(0.7, 1.3)
				mk(f, "Crater", "ball", V3(s, s * 0.55, s),
					CFrame.new(at + V3(math.cos(a) * d, s * 0.2, math.sin(a) * d)) * CFrame.Angles(0, a, 0),
					(i % 2 == 0) and C(104, 100, 132) or C(70, 66, 96), Enum.Material.Slate)
			end
		end
	end
	-- парящие осколки обсидиана вокруг острова, с неоновой жилой по ребру
	for i = 1, 22 do
		local side = i % 4
		local x, z
		if side == 0 then
			x, z = rng:NextNumber(-PLATE_X / 2, PLATE_X / 2), cz + PLATE_Z / 2 + rng:NextNumber(14, 40)
		elseif side == 1 then
			x, z = rng:NextNumber(-APRON_X / 2, APRON_X / 2), cz + APRON_DZ - APRON_Z / 2 - rng:NextNumber(14, 40)
		elseif side == 2 then
			x, z = PLATE_X / 2 + rng:NextNumber(14, 40), cz + rng:NextNumber(-PLATE_Z / 2, PLATE_Z / 2)
		else
			x, z = -PLATE_X / 2 - rng:NextNumber(14, 40), cz + rng:NextNumber(-PLATE_Z / 2, PLATE_Z / 2)
		end
		local len, w = rng:NextNumber(7, 15), rng:NextNumber(2.2, 4.4)
		local cf = CFrame.new(x, FLOOR_TOP + rng:NextNumber(4, 30), z)
			* CFrame.Angles(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0, 6.28), rng:NextNumber(-0.5, 0.5))
		mk(f, "Shard", "block", V3(w, len * 0.7, w * 0.55), cf * CFrame.new(0, -len * 0.1, 0), C(24, 22, 32), Enum.Material.Slate)
		mk(f, "Shard", "block", V3(w * 0.55, len * 0.7, w), cf * CFrame.new(0, -len * 0.1, 0) * CFrame.Angles(0, rad(45), 0), C(24, 22, 32), Enum.Material.Slate)
		mk(f, "Shard", "block", V3(w * 0.5, len * 0.42, w * 0.32), cf * CFrame.new(0, len * 0.36, 0) * CFrame.Angles(0, rad(20), 0), C(48, 44, 56), Enum.Material.Slate)
		local v = mk(f, "Shard", "block", V3(w * 0.12, len * 0.62, w * 0.12), cf * CFrame.new(w * 0.5, -len * 0.06, 0), NEONS[(i % 3) + 1], Enum.Material.Neon)
		v.Transparency = 0.1
	end
end

----------------------------------------------------------------
-- Модели
----------------------------------------------------------------
local function stats(model)
	local cf, size = model:GetBoundingBox()
	local parts, lamps, beams = 0, 0, 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		elseif d:IsA("PointLight") then
			lamps += 1
		elseif d:IsA("Beam") then
			beams += 1
		end
	end
	return cf, size, parts, lamps, beams
end

local function placeModel(Plants, z, kind, name, padPart, models, rename)
	local model, err = Plants.build(z.biome, kind, name)
	if not model then
		return nil, err
	end
	if rename then
		model.Name = rename
	end
	model:ScaleTo(SCALE)
	Plants.Common.seat(model, padPart)
	model.Parent = models
	return model
end

local function report(prefix, model)
	local _, size, parts, lamps, beams = stats(model)
	return ("%s: %d parts, %d lamps, %d beams, %.0f×%.0f×%.0f%s"):format(prefix, parts, lamps, beams,
		size.X / SCALE, size.Y / SCALE, size.Z / SCALE, model:GetAttribute("Stub") and " (stub)" or "")
end

-- Растение и семечко одного кандидата: снести прежние модели по имени,
-- построить, посадить, переписать биллборды.
local function placeCandidate(root, Plants, z, c, out)
	local models, stands, labels = root.Models, root.Stands, root.Labels
	for _, kind in ipairs({ "plants", "seeds" }) do
		local isPlant = kind == "plants"
		local name = isPlant and c.key or (c.key .. "Seed")
		local modelName = (isPlant and "Plant_" or "Seed_") .. name
		local oldm = models:FindFirstChild(modelName)
		if oldm then
			oldm:Destroy()
		end
		local padPart = stands[(isPlant and "Plant" or "Seed") .. c.side .. c.slot]
		local model, err = placeModel(Plants, z, kind, name, padPart, models)
		if not model then
			out[#out + 1] = ("%s %s FAILED: %s"):format(c.key, kind, tostring(err))
		else
			local cf, size = model:GetBoundingBox()
			local text = isPlant and ("%s · %s · %s"):format(c.side, c.label, c.rarity) or ("%s · %s · seed"):format(c.side, c.label)
			if model:GetAttribute("Stub") then
				text ..= " · STUB"
			end
			setTag(labels, "Tag_" .. modelName,
				V3(padPart.Position.X, cf.Position.Y + size.Y / 2 + (isPlant and 14 or 8), padPart.Position.Z),
				text, RARITY[c.rarity], not isPlant)
			out[#out + 1] = report(("%s %s"):format(c.key, isPlant and "plant" or "seed"), model)
		end
	end
end

local function placeSecret(root, Plants, z, i, e, out)
	local models, stands, labels = root.Models, root.Stands, root.Labels
	local modelName = "Secret_" .. e.id
	local oldm = models:FindFirstChild(modelName)
	if oldm then
		oldm:Destroy()
	end
	local padPart = stands["Secret" .. i]
	local model, err = placeModel(Plants, z, "plants", e.id, padPart, models, modelName)
	if not model then
		out[#out + 1] = ("secret %s FAILED: %s"):format(e.id, tostring(err))
	else
		local cf, size = model:GetBoundingBox()
		local text = ("SECRET %s · %s"):format(LETTERS[i], e.name)
		if model:GetAttribute("Stub") then
			text ..= " · STUB"
		end
		setTag(labels, "Tag_" .. modelName, V3(padPart.Position.X, cf.Position.Y + size.Y / 2 + 14, padPart.Position.Z), text, RARITY.Secret)
		out[#out + 1] = report("secret " .. e.id, model)
	end
end

local function placeSecretSeed(root, Plants, z, out)
	local models, stands, labels = root.Models, root.Stands, root.Labels
	local oldm = models:FindFirstChild("Seed_SecretSeed")
	if oldm then
		oldm:Destroy()
	end
	local padPart = stands.SecretSeed
	local model, err = placeModel(Plants, z, "seeds", "SecretSeed", padPart, models)
	if not model then
		out[#out + 1] = "secret seed FAILED: " .. tostring(err)
	else
		local cf, size = model:GetBoundingBox()
		setTag(labels, "Tag_Seed_SecretSeed", V3(padPart.Position.X, cf.Position.Y + size.Y / 2 + 8, padPart.Position.Z), "SECRET SEED", RARITY.Secret, true)
		out[#out + 1] = report("secret seed", model)
	end
end

----------------------------------------------------------------
-- Отсек целиком
----------------------------------------------------------------
local function showcaseRoot()
	local sc = workspace:FindFirstChild("Showcase")
	if not sc then
		sc = Instance.new("Folder")
		sc.Name = "Showcase"
		sc.Parent = workspace
	end
	return sc
end

local function buildZone(key, Plants, zones, out)
	local z = ZONES[key]
	local cz = z.centerZ
	local sc = showcaseRoot()
	local old = sc:FindFirstChild(key)
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = key
	root:SetAttribute("CenterZ", cz)
	root:SetAttribute("Biome", z.biome)
	root.Parent = sc
	local L = zoneLayout(cz)
	if z.floor == "sky" then
		skyFloor(root, cz, L)
	else
		cosmosFloor(root, cz, L)
	end
	local floorModel = root.Floor
	local stands = Instance.new("Folder")
	stands.Name = "Stands"
	stands.Parent = root
	local labels = Instance.new("Folder")
	labels.Name = "Labels"
	labels.Parent = root
	local models = Instance.new("Folder")
	models.Name = "Models"
	models.Parent = root

	plate(labels, "Header", 0, cz + HEADER_Z, 600, 32, z.title .. " · pick A or B in each slot · secrets: pick two", z)
	plate(labels, "MarkA", MARK_X, cz + ROW_Z.A, 60, PLATE_H, "ROW A", z)
	plate(labels, "MarkB", MARK_X, cz + ROW_Z.B, 60, PLATE_H, "ROW B", z)
	plate(labels, "MarkSecrets", SECRET_MARK_X, cz + SECRET_Z, 100, PLATE_H, "SECRETS", z)

	local info = zones[key]
	if info.err then
		out[#out + 1] = ("%s: set did not load: %s"):format(key, info.err)
		return
	end
	for _, c in ipairs(info.set.candidates) do
		local x = X0 + (c.slot - 1) * STEP
		local color = RARITY[c.rarity] or C(200, 200, 200)
		pad(stands, floorModel, "Plant" .. c.side .. c.slot, x, cz + ROW_Z[c.side], PAD_D, PAD_T, color)
		pad(stands, floorModel, "Seed" .. c.side .. c.slot, x, cz + ROW_Z[c.side] + SEED_DZ, SEED_D, SEED_T, color:Lerp(C(255, 255, 255), 0.3))
		plate(labels, "Plate_" .. c.key, x, cz + ROW_Z[c.side] + LABEL_DZ, PLATE_W, PLATE_H, ("%s · %s"):format(c.side, c.label), z)
		placeCandidate(root, Plants, z, c, out)
	end
	if info.secrets then
		for i, e in ipairs(info.secrets.list) do
			pad(stands, floorModel, "Secret" .. i, SECRET_X[i], cz + SECRET_Z, SECRET_D, SECRET_T, RARITY.Secret)
			plate(labels, "Plate_" .. e.id, SECRET_X[i], cz + SECRET_Z + SECRET_LABEL_DZ, PLATE_W, PLATE_H, ("SECRET %s · %s"):format(LETTERS[i], e.name), z)
			placeSecret(root, Plants, z, i, e, out)
		end
		pad(stands, floorModel, "SecretSeed", SECRET_SEED_X, cz + SECRET_Z, SEED_D, SEED_T, RARITY.Secret:Lerp(C(255, 255, 255), 0.3))
		plate(labels, "Plate_SecretSeed", SECRET_SEED_X, cz + SECRET_Z + SECRET_LABEL_DZ, 80, PLATE_H, "SECRET SEED", z)
		placeSecretSeed(root, Plants, z, out)
	else
		out[#out + 1] = ("%s: secrets did not load: %s"):format(key, tostring(info.secretsErr))
	end
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	out[#out + 1] = ("%s: %d parts total"):format(key, n)
end

local T = {}

-- Весь стенд или один отсек ("SKY" / "COSMOS").
function T.build(which)
	local Plants, zones, done = fresh()
	local out = {}
	for _, key in ipairs(ORDER) do
		if not which or string.upper(which) == key then
			buildZone(key, Plants, zones, out)
		end
	end
	done()
	return table.concat(out, "\n")
end

-- Один кандидат (растение и семечко) или один секрет — заново, свежим
-- кодом. biomeKey — "SKY" / "COSMOS" (регистр любой), name — ключ
-- кандидата (CloudPuff) или id секрета (Wormhole); "SecretSeed" — яйцо.
function T.rebuild(biomeKey, name)
	local key = string.upper(tostring(biomeKey))
	local z = ZONES[key]
	if not z then
		error("no zone " .. tostring(biomeKey) .. " (SKY or COSMOS)")
	end
	local sc = workspace:FindFirstChild("Showcase")
	local root = sc and sc:FindFirstChild(key)
	if not root then
		error("no Showcase." .. key .. " yet — run build() first")
	end
	local Plants, zones, done = fresh()
	local info = zones[key]
	local out = {}
	if info.err then
		done()
		error(("%s set did not load: %s"):format(key, info.err))
	end
	local hit = false
	for _, c in ipairs(info.set.candidates) do
		if c.key == name then
			placeCandidate(root, Plants, z, c, out)
			hit = true
		end
	end
	if not hit and info.secrets then
		for i, e in ipairs(info.secrets.list) do
			if e.id == name then
				placeSecret(root, Plants, z, i, e, out)
				placeSecretSeed(root, Plants, z, out)
				hit = true
			end
		end
		if name == "SecretSeed" then
			placeSecretSeed(root, Plants, z, out)
			hit = true
		end
	end
	done()
	if not hit then
		error(("%s: no candidate or secret named %s%s"):format(key, tostring(name),
			info.secretsErr and (" (secrets did not load: " .. info.secretsErr .. ")") or ""))
	end
	return table.concat(out, "\n")
end

-- Что где стоит: постаменты по именам с координатами — для отчёта
-- и для агентов, которым нужна точка камеры.
function T.layout(which)
	local out = {}
	for _, key in ipairs(ORDER) do
		if not which or string.upper(which) == key then
			local cz = ZONES[key].centerZ
			for slot = 1, 8 do
				local x = X0 + (slot - 1) * STEP
				for _, side in ipairs({ "A", "B" }) do
					out[#out + 1] = ("%s Plant%s%d (%d, %.1f, %d)  Seed%s%d (%d, %.1f, %d)"):format(key, side, slot, x, FLOOR_TOP + PAD_T, cz + ROW_Z[side], side, slot, x, FLOOR_TOP + SEED_T, cz + ROW_Z[side] + SEED_DZ)
				end
			end
			for i = 1, 4 do
				out[#out + 1] = ("%s Secret%d (%d, %.1f, %d)"):format(key, i, SECRET_X[i], FLOOR_TOP + SECRET_T, cz + SECRET_Z)
			end
			out[#out + 1] = ("%s SecretSeed (%d, %.1f, %d)"):format(key, SECRET_SEED_X, FLOOR_TOP + SEED_T, cz + SECRET_Z)
		end
	end
	return table.concat(out, "\n")
end

return T
