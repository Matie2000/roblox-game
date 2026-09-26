--!nocheck
-- ВИТРИНА ДЛЯ ВИДЕО — `workspace.VideoStand` (20 сентября 2026; владелец:
-- «поставь за территорией с огородами платформы, где будут показаны яйца,
-- которые у нас есть, и растения, чтобы я для видео это заснял; потом
-- скажу — уберёшь»). Десять платформ подряд за задней стеной базы
-- (Z < 0), по одной на локацию, в порядке карты: на каждой — все растения
-- локации (восемь обычных плюс секреты) в ряд по редкости, перед каждым
-- его семечко (у секретов — яйцо), у легендарок и секретов — их эффекты
-- редкости (Rarity.apply, без ламп). Модели ×2, как на прежнем стенде.
-- В игру не входит, сносится T.clear() по слову владельца.
--
-- Раскладка платформы (cz — центр, i — номер локации 1…10):
--   cz = −260 − (i − 1)·380, верх плиты Y = 1 + (i − 1)·14 (лестница); плита (n·120 + 100)×330 (Z cz−165…cz+165),
--   n — сколько видов у локации (7 у луга, 8 у пустыни, 9–10 с секретами),
--   плинт под ней; колонки шагом 120, упакованы по центру (пустой слот 5
--   луга не оставляет дыры), слева обычные по редкости, справа секреты
--   растение Z cz−45 (постамент Ø40, секрет Ø56), семечко Z cz+50 (Ø16,
--   яйцо Ø20), плашка с именем Z cz+78, заголовок локации Z cz+135
-- Смотреть со стороны большего Z: вся витрина с (0, 900, 900) → (0, 0, −2000);
-- одна платформа с (0, 110, cz + 330) → (0, 12, cz − 40); в Play попасть —
-- Play Here с камерой над платформой (пешком с базы не дойти, стена глухая).
--
-- Запуск: копия одним файлом в src/shared/VideoStandTool.luau (Rojo),
-- из песочницы MCP — загрузчик по Source:
--   local function load(ms)
--       local f = loadstring(ms.Source)
--       setfenv(f, setmetatable({ script = ms, require = function(m) return load(m) end }, { __index = getfenv() }))
--       return f()
--   end
--   local T = load(game.ReplicatedStorage.Shared.VideoStandTool)
--   print(T.build(1))   -- одна платформа (по биому); T.build() — все десять
--   print(T.hide())     -- спрятать острова и облака задника над витриной
--   print(T.clear())    -- снести витрину целиком и вернуть задник
-- Из консоли Studio: local c = RS.Shared.VideoStandTool:Clone(); c.Parent =
-- workspace; local T = require(c); print(T.build(1)); c:Destroy().
-- Файл из src/shared удалить после (файл, не папку).

local RS = game:GetService("ReplicatedStorage")
local V3 = Vector3.new
local C = Color3.fromRGB
local rad = math.rad

-- = Theme.rarity (клиентский модуль сюда не грузится)
local RARITY = {
	Common = C(136, 142, 156),
	Uncommon = C(78, 204, 60),
	Rare = C(52, 122, 240),
	Epic = C(178, 62, 224),
	Legendary = C(240, 194, 30),
	Secret = C(28, 26, 36),
}
local RARITY_BY_SLOT = {
	[1] = "Common", [2] = "Common", [3] = "Uncommon", [4] = "Uncommon",
	[5] = "Rare", [6] = "Rare", [7] = "Epic", [8] = "Legendary",
	[9] = "Secret", [10] = "Secret",
}

local ROOT_NAME = "VideoStand"
local BAY_Z0, BAY_STEP = -260, 380
local PLATE_Z = 330
-- каждая следующая платформа на BAY_RISE выше — с базы видна вся лестница
-- из десяти ярусов, а не одна первая; FLOOR_TOP переписывается на платформу
local BAY_RISE = 14
local FLOOR_TOP = 1.0
local STEP, PLATE_PAD = 120, 100
local PLANT_DZ, SEED_DZ, LABEL_DZ, HEADER_DZ = -45, 50, 78, 135
local PAD_D, SECRET_D, SEED_D, EGG_D = 40, 56, 16, 20
local PAD_T, SECRET_T, SEED_T = 3.6, 5, 2.4
local PLATE_W, PLATE_H = 104, 16
local SCALE = 2

local function bayZ(biome)
	return BAY_Z0 - (biome - 1) * BAY_STEP
end

local function pretty(name)
	return (name:gsub("(%l)(%u)", "%1 %2"))
end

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
	local Rarity = require(pc:FindFirstChild("Rarity"))
	local Config = require(RS.Shared.Config)
	local function done()
		if pc ~= src then
			pc:Destroy()
		end
	end
	return Plants, Rarity, Config, done
end

----------------------------------------------------------------
-- Геометрия
----------------------------------------------------------------
local function mk(parent, name, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

-- Подпись на верхней грани читается вдоль Z: холст (Z·8, X·8), строка
-- повёрнута на 90 с размером, поменянным местами (см. NOTES.md, стенд).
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

local function plate(parent, name, x, z, w, h, text, plateColor, textColor)
	local p = mk(parent, name, "block", V3(w, 1.2, h), CFrame.new(x, FLOOR_TOP + 0.6, z), plateColor, Enum.Material.SmoothPlastic)
	label(p, text, textColor)
	return p
end

local function tag(labels, name, at, text, color, small)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.Transparency = true, false, 1
	p.Size = V3(1, 1, 1)
	p.Position = at
	p.Parent = labels
	local b = Instance.new("BillboardGui")
	-- в СТУДАХ: с расстояния мельчают вместе с моделями, не слипаются
	b.Size = small and UDim2.fromScale(26, 4) or UDim2.fromScale(52, 6.5)
	b.MaxDistance = 520
	b.AlwaysOnTop = false
	b.Parent = p
	local t = Instance.new("TextLabel")
	t.Name = "Text"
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
	return p
end

local function pad(stands, floorModel, name, x, z, d, thick, color)
	local p = mk(stands, name, "cyl", V3(thick, d, d),
		CFrame.new(x, FLOOR_TOP + thick / 2, z) * CFrame.Angles(0, 0, rad(90)), color, Enum.Material.SmoothPlastic)
	p.CanCollide = true
	-- тёмный обод: без него цветной диск лежит наклейкой
	mk(floorModel, "Rim", "cyl", V3(0.8, d + 3, d + 3),
		CFrame.new(x, FLOOR_TOP + 0.4, z) * CFrame.Angles(0, 0, rad(90)), color:Lerp(C(0, 0, 0), 0.45), Enum.Material.SmoothPlastic)
	-- светящийся пояс по боку постамента (диск чуть шире него на полувысоте):
	-- постамент читается витриной, а верх остаётся цветом редкости
	local ring = mk(floorModel, "Halo", "cyl", V3(0.5, d + 1.4, d + 1.4),
		CFrame.new(x, FLOOR_TOP + thick * 0.55, z) * CFrame.Angles(0, 0, rad(90)), color:Lerp(C(255, 255, 255), 0.35), Enum.Material.Neon)
	ring.Transparency = 0.2
	return p
end

local function bayFloor(root, soil, cz, PLATE_X)
	local f = Instance.new("Model")
	f.Name = "Floor"
	f.Parent = root
	local light, dark = soil[1], soil[2]
	-- плита в тон земли локации, под ней плинт потемнее и толще
	local top = mk(f, "Plate", "block", V3(PLATE_X, 2, PLATE_Z), CFrame.new(0, FLOOR_TOP - 1, cz), light, Enum.Material.Slate)
	top.CanCollide = true
	mk(f, "Plinth", "block", V3(PLATE_X + 12, 8, PLATE_Z + 12), CFrame.new(0, FLOOR_TOP - 6, cz), dark, Enum.Material.Slate)
	mk(f, "Base", "block", V3(PLATE_X + 24, 6, PLATE_Z + 24), CFrame.new(0, FLOOR_TOP - 13, cz), dark:Lerp(C(0, 0, 0), 0.3), Enum.Material.Slate)
	-- подиум до земли: ярусы читаются лестницей, а не парящими плитами
	local podH = FLOOR_TOP - 16 + 20
	mk(f, "Podium", "block", V3(PLATE_X - 30, podH, PLATE_Z - 30), CFrame.new(0, FLOOR_TOP - 16 - podH / 2, cz), dark:Lerp(C(0, 0, 0), 0.45), Enum.Material.Slate)
	-- светлая полоса-дорожка между рядом семечек и плашками: по ней
	-- «идёт» зритель, как по дорожке огорода
	local walk = mk(f, "Walk", "block", V3(PLATE_X - 40, 0.4, 22), CFrame.new(0, FLOOR_TOP + 0.2, cz + SEED_DZ + 26), light:Lerp(C(255, 255, 255), 0.35), Enum.Material.SmoothPlastic)
	walk.Transparency = 0.15
	-- неоновая кромка плиты по переднему и заднему краю, цвет редкости
	-- не берём — кромка одна на все, бледно-голубая как контур огородов
	for _, dz in ipairs({ PLATE_Z / 2 - 1.2, -PLATE_Z / 2 + 1.2 }) do
		local s = mk(f, "Edge", "block", V3(PLATE_X, 0.5, 1.6), CFrame.new(0, FLOOR_TOP + 0.05, cz + dz), C(96, 205, 255), Enum.Material.Neon)
		s.Transparency = 0.3
	end
	for _, dx in ipairs({ PLATE_X / 2 - 1.2, -PLATE_X / 2 + 1.2 }) do
		local s = mk(f, "Edge", "block", V3(1.6, 0.5, PLATE_Z), CFrame.new(dx, FLOOR_TOP + 0.05, cz), C(96, 205, 255), Enum.Material.Neon)
		s.Transparency = 0.3
	end
	-- четыре стойки с колпаками по углам, как у огородов
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local x, z = sx * (PLATE_X / 2 - 10), cz + sz * (PLATE_Z / 2 - 10)
			mk(f, "Post", "block", V3(4, 22, 4), CFrame.new(x, FLOOR_TOP + 11, z), C(48, 46, 54), Enum.Material.Slate)
			mk(f, "Cap", "block", V3(5.2, 1.6, 5.2), CFrame.new(x, FLOOR_TOP + 22.8, z), C(236, 230, 214), Enum.Material.SmoothPlastic)
			local lamp = mk(f, "Lamp", "block", V3(3.2, 3.2, 3.2), CFrame.new(x, FLOOR_TOP + 25.2, z), C(96, 205, 255), Enum.Material.Neon)
			lamp.Transparency = 0.1
		end
	end
	return f
end

----------------------------------------------------------------
-- Модели
----------------------------------------------------------------
local function count(model)
	local parts = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	return parts
end

local function placeModel(Plants, biome, kind, name, padPart, models, scale)
	local model, err = Plants.build(biome, kind, name)
	if not model then
		return nil, err
	end
	model:ScaleTo(scale or SCALE)
	Plants.Common.seat(model, padPart)
	model.Parent = models
	return model
end

----------------------------------------------------------------
-- Платформа локации
----------------------------------------------------------------
local function rootFolder()
	local r = workspace:FindFirstChild(ROOT_NAME)
	if not r then
		r = Instance.new("Folder")
		r.Name = ROOT_NAME
		r.Parent = workspace
	end
	return r
end

local function buildBay(biome, Plants, Rarity, Config, out)
	local zone = Config.zones[biome]
	local set = Plants.biomes[biome]
	if not zone or not set then
		out[#out + 1] = ("biome %d: no zone or set"):format(biome)
		return
	end
	local soil = Config.themeSoil[zone.theme] or { C(80, 70, 60), C(50, 44, 38) }
	local cz = bayZ(biome)
	FLOOR_TOP = 1.0 + (biome - 1) * BAY_RISE
	local rootF = rootFolder()
	local old = rootF:FindFirstChild(tostring(biome))
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = tostring(biome)
	root:SetAttribute("CenterZ", cz)
	root:SetAttribute("Biome", biome)
	root.Parent = rootF
	local stands = Instance.new("Folder")
	stands.Name = "Stands"
	stands.Parent = root
	local labels = Instance.new("Folder")
	labels.Name = "Labels"
	labels.Parent = root
	local models = Instance.new("Folder")
	models.Name = "Models"
	models.Parent = root

	-- виды по слоту слева направо, колонки упакованы и отцентрованы
	local entries = {}
	for _, e in ipairs(set.order) do
		entries[#entries + 1] = e
	end
	table.sort(entries, function(a, b)
		return a.slot < b.slot
	end)
	local n = #entries
	local plateX = n * STEP + PLATE_PAD
	local floorModel = bayFloor(root, soil, cz, plateX)
	local plateColor = soil[2]:Lerp(C(0, 0, 0), 0.35)
	local textColor = C(250, 246, 236)
	plate(labels, "Header", 0, cz + HEADER_DZ, math.min(720, plateX - 80), 40, ("%d · %s"):format(biome, string.upper(zone.title)), plateColor, textColor)

	local total = 0
	for k, e in ipairs(entries) do
		local slot = e.slot
		local x = (k - (n + 1) / 2) * STEP
		local rarity = RARITY_BY_SLOT[slot] or "Common"
		local color = RARITY[rarity]
		local isSecret = e.secret == true
		local name = e.label or pretty(e.plant)
		local padD = isSecret and SECRET_D or PAD_D
		local padT = isSecret and SECRET_T or PAD_T
		local seedD = isSecret and EGG_D or SEED_D
		local plantPad = pad(stands, floorModel, "Plant" .. slot, x, cz + PLANT_DZ, padD, padT, color)
		local seedPad = pad(stands, floorModel, "Seed" .. slot, x, cz + SEED_DZ, seedD, SEED_T, color:Lerp(C(255, 255, 255), 0.3))
		plate(labels, "Plate" .. slot, x, cz + LABEL_DZ, PLATE_W, PLATE_H, name, plateColor, textColor)

		-- секрет на витрине крупнее в Config.secretGrow, как и на грядке
		-- (22 сентября 2026; владелец: «секретки должны быть большими»)
		local plant, err = placeModel(Plants, biome, "plants", e.plant, plantPad, models, SCALE * (isSecret and (Config.secretGrow or 1) or 1))
		if not plant then
			out[#out + 1] = ("%d:%d %s FAILED: %s"):format(biome, slot, e.plant, tostring(err))
		else
			if rarity == "Legendary" or rarity == "Secret" then
				pcall(Rarity.apply, plant, rarity, { lights = false, rate = 1 })
			end
			local cf, size = plant:GetBoundingBox()
			tag(labels, "Tag_Plant" .. slot, V3(x, cf.Position.Y + size.Y / 2 + 14, cz + PLANT_DZ),
				isSecret and ("%s · SECRET"):format(name) or ("%s · %s"):format(name, rarity), color)
			total += count(plant)
		end
		local seed, serr = placeModel(Plants, biome, "seeds", e.seed, seedPad, models)
		if not seed then
			out[#out + 1] = ("%d:%d %s FAILED: %s"):format(biome, slot, e.seed, tostring(serr))
		else
			local cf, size = seed:GetBoundingBox()
			tag(labels, "Tag_Seed" .. slot, V3(x, cf.Position.Y + size.Y / 2 + 8, cz + SEED_DZ),
				isSecret and "SECRET seed" or (rarity .. " seed"), color, true)
			total += count(seed)
		end
	end
	local all = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then
			all += 1
		end
	end
	out[#out + 1] = ("%d %s: %d models parts, %d parts total, cz %d"):format(biome, zone.title, total, all, cz)
end

local T = {}

-- Одна платформа (номер локации) или все десять.
function T.build(biome)
	local Plants, Rarity, Config, done = fresh()
	local out = {}
	if biome then
		buildBay(biome, Plants, Rarity, Config, out)
	else
		for b = 1, #Config.zones do
			buildBay(b, Plants, Rarity, Config, out)
		end
	end
	done()
	if not biome then
		out[#out + 1] = T.hide()
	end
	return table.concat(out, "\n")
end

-- Задник (Map.Backdrop) за базой: острова и облака на Z −120…−250 стоят
-- прямо на первой платформе и перед второй. На время съёмки они прячутся
-- прозрачностью (исходная — в атрибуте VSAlpha), T.restore() возвращает.
local function backdropParts()
	local bd = workspace.Map:FindFirstChild("Backdrop")
	local list = {}
	if not bd then
		return list
	end
	-- прячется ЦЕЛАЯ модель (остров, облако), если хоть одна её деталь
	-- над витриной: по деталям от острова оставался огрызок за кромкой
	local models = {}
	for _, d in ipairs(bd:GetDescendants()) do
		if d:IsA("BasePart") then
			local p = d.Position
			if math.abs(p.X) < 760 and p.Z < -80 and p.Z > -3900 and p.Y > -120 and p.Y < 260 then
				local m = d:FindFirstAncestorOfClass("Model")
				if m and m:IsDescendantOf(bd) then
					models[m] = true
				else
					list[#list + 1] = d
				end
			end
		end
	end
	for m in pairs(models) do
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				list[#list + 1] = d
			end
		end
	end
	return list
end

function T.hide()
	local n = 0
	for _, d in ipairs(backdropParts()) do
		if d:GetAttribute("VSAlpha") == nil then
			d:SetAttribute("VSAlpha", d.Transparency)
			d.Transparency = 1
			n += 1
		end
	end
	return ("hidden %d backdrop parts"):format(n)
end

function T.restore()
	local n = 0
	local bd = workspace.Map:FindFirstChild("Backdrop")
	if bd then
		for _, d in ipairs(bd:GetDescendants()) do
			local a = d:GetAttribute("VSAlpha")
			if a ~= nil then
				d.Transparency = a
				d:SetAttribute("VSAlpha", nil)
				n += 1
			end
		end
	end
	return ("restored %d backdrop parts"):format(n)
end

function T.clear()
	local restored = T.restore()
	local r = workspace:FindFirstChild(ROOT_NAME)
	if not r then
		return "no " .. ROOT_NAME .. "; " .. restored
	end
	local n = 0
	for _, d in ipairs(r:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	r:Destroy()
	return ("removed %s (%d parts); %s"):format(ROOT_NAME, n, restored)
end

function T.layout()
	local out = {}
	for b = 1, 10 do
		local cz = bayZ(b)
		local top = 1 + (b - 1) * BAY_RISE
		out[#out + 1] = ("%d: cz %d, top Y %d, camera (0, %d, %d) -> (0, %d, %d)"):format(b, cz, top, top + 120, cz + 330, top + 12, cz - 40)
	end
	return table.concat(out, "\n")
end

return T
