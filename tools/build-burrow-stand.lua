--!nocheck
-- ВИТРИНА НОР — `workspace.BurrowStand` (22 сентября 2026; владелец:
-- «справа от локи с огородами сделай платформу, где покажешь новые дизайны
-- норок с семечками»). Стоит СБОКУ от базы, на восток от восточной стены
-- (центр x 620, z 290 — середина глубины базы), смотреть со стороны
-- большего Z, как на все прочие стенды. В игру не входит: пешком не дойти
-- (стена глухая), сносится `T.clear()` перед публикацией.
--
-- Три ряда на одной плите (всё в ИГРОВОМ размере, без ×2 — нору судят
-- по тому, как она читается с земли рядом с персонажем в 5.5):
--   ряд A, z cz−96  — ПЯТЬ РАЗМЕРОВ одного венца (луг): крошечная 3.9,
--                     малая 6, средняя 12, крупная 24, колоссальная 45;
--                     рядом столбик-«персонаж» 4×5.5 для сверки масштаба
--   ряд B, z cz+6   — ДЕСЯТЬ ВЕНЦОВ по локациям, каждый на своей земле
--                     (плитка в цвет и материал локации), над жерлом
--                     парит СЕМЕЧКО этой локации (первый слот) на луче
--   ряд C, z cz+104 — ЦВЕТ СВЕЧЕНИЯ: шесть редкостей (белый, зелёный,
--                     синий, лиловый, золотой, чёрный-секрет) плюс
--                     седьмая с радугой мутации (Burrow.mark)
-- Под каждой норой плашка на земле, над каждой — биллборд.
--
-- Запуск: копия одним файлом в src/shared/BurrowStandTool.luau (Rojo),
-- из песочницы MCP — загрузчик по Source:
--   local T = load(game.ReplicatedStorage.Shared.BurrowStandTool)
--   print(T.build())   -- собрать (сносит прежнюю витрину)
--   print(T.layout())  -- точки камеры
--   print(T.clear())   -- снести
-- Файл из src/shared удалить после (файл, не папку).

local RS = game:GetService("ReplicatedStorage")
local V3 = Vector3.new
local C = Color3.fromRGB
local rad = math.rad

local ROOT_NAME = "BurrowStand"
local CX, CZ = 620, 290          -- центр витрины (справа от базы)
local TOP = 1.0                  -- верх плиты
local PLATE_W, PLATE_D = 560, 340
local ROW_A, ROW_B, ROW_C = -122, -14, 92

local RARITY = {
	{ key = "Common",    color = C(255, 255, 252), dark = false },
	{ key = "Uncommon",  color = C(78, 204, 60),   dark = false },
	{ key = "Rare",      color = C(52, 122, 240),  dark = false },
	{ key = "Epic",      color = C(178, 62, 224),  dark = false },
	{ key = "Legendary", color = C(240, 194, 30),  dark = false },
	{ key = "Secret",    color = C(22, 20, 28),    dark = true, ink = C(176, 170, 190) },
}

----------------------------------------------------------------
-- Свежие модули (клон: require кеширует на сессию)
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
	local Burrow = require(RS.Shared.Burrow)
	local Styles = require(RS.Shared.BurrowStyles)
	local Config = require(RS.Shared.Config)
	local function done()
		if pc ~= src then
			pc:Destroy()
		end
	end
	return Plants, Burrow, Styles, Config, done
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
-- повёрнута на 90 с размером, поменянным местами (NOTES.md, стенд).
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

local function plate(parent, x, z, w, d, text, plateColor, textColor)
	local p = mk(parent, "Plate", "block", V3(w, 1.2, d), CFrame.new(x, TOP + 0.6, z), plateColor, Enum.Material.SmoothPlastic)
	label(p, text, textColor)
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
	b.MaxDistance = 700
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

local function floor(root)
	local f = Instance.new("Model")
	f.Name = "Floor"
	f.Parent = root
	local light, dark = C(74, 70, 86), C(46, 44, 58)
	local top = mk(f, "Plate", "block", V3(PLATE_W, 2, PLATE_D), CFrame.new(CX, TOP - 1, CZ), light, Enum.Material.Slate)
	top.CanCollide = true
	mk(f, "Plinth", "block", V3(PLATE_W + 12, 8, PLATE_D + 12), CFrame.new(CX, TOP - 6, CZ), dark, Enum.Material.Slate)
	mk(f, "Base", "block", V3(PLATE_W + 24, 6, PLATE_D + 24), CFrame.new(CX, TOP - 13, CZ), dark:Lerp(C(0, 0, 0), 0.3), Enum.Material.Slate)
	local podH = TOP - 16 + 20
	mk(f, "Podium", "block", V3(PLATE_W - 30, podH, PLATE_D - 30), CFrame.new(CX, TOP - 16 - podH / 2, CZ), dark:Lerp(C(0, 0, 0), 0.45), Enum.Material.Slate)
	-- неоновая кромка по всем четырём краям
	for _, dz in ipairs({ PLATE_D / 2 - 1.2, -PLATE_D / 2 + 1.2 }) do
		local s = mk(f, "Edge", "block", V3(PLATE_W, 0.5, 1.6), CFrame.new(CX, TOP + 0.05, CZ + dz), C(96, 205, 255), Enum.Material.Neon)
		s.Transparency = 0.3
	end
	for _, dx in ipairs({ PLATE_W / 2 - 1.2, -PLATE_W / 2 + 1.2 }) do
		local s = mk(f, "Edge", "block", V3(1.6, 0.5, PLATE_D), CFrame.new(CX + dx, TOP + 0.05, CZ), C(96, 205, 255), Enum.Material.Neon)
		s.Transparency = 0.3
	end
	-- стойки с колпаками по углам
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local x, z = CX + sx * (PLATE_W / 2 - 10), CZ + sz * (PLATE_D / 2 - 10)
			mk(f, "Post", "block", V3(4, 22, 4), CFrame.new(x, TOP + 11, z), C(48, 46, 54), Enum.Material.Slate)
			mk(f, "Cap", "block", V3(5.2, 1.6, 5.2), CFrame.new(x, TOP + 22.8, z), C(236, 230, 214), Enum.Material.SmoothPlastic)
			local lamp = mk(f, "Lamp", "block", V3(3.2, 3.2, 3.2), CFrame.new(x, TOP + 25.2, z), C(96, 205, 255), Enum.Material.Neon)
			lamp.Transparency = 0.1
		end
	end
	return f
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

----------------------------------------------------------------
local T = {}

function T.clear()
	local old = workspace:FindFirstChild(ROOT_NAME)
	if old then
		local n = count(old)
		old:Destroy()
		return "снесено, деталей было " .. n
	end
	return "витрины не было"
end

function T.build()
	local Plants, Burrow, Styles, Config, done = fresh()
	T.clear()
	local root = Instance.new("Model")
	root.Name = ROOT_NAME
	root.Parent = workspace
	floor(root)
	local labels = Instance.new("Model")
	labels.Name = "Labels"
	labels.Parent = root

	local sizes = Config.spotSizes
	local soilOf = Config.themeSoil

	----------------------------------------------------------------
	-- Ряд A: пять размеров одного венца (луг)
	----------------------------------------------------------------
	local rowA = Instance.new("Model")
	rowA.Name = "Sizes"
	rowA.Parent = root
	do
		-- шаг по фактическому диаметру: у колоссальной он в двенадцать раз
		-- больше крошечной, ровный шаг склеил бы мелкие и разорвал крупную
		local gap, manGap = 26, 24
		local xs = {}
		local x = 0
		for i, s in ipairs(sizes) do
			x += s.d * 0.6
			xs[i] = x
			x += s.d * 0.6 + gap
		end
		local hx = x - gap + manGap
		-- ряд считается от нуля, потом целиком сдвигается на центр плиты
		local shift = CX - (xs[1] - sizes[1].d * 0.6 + hx + 2) / 2
		for i = 1, #xs do
			xs[i] += shift
		end
		hx += shift
		-- плашки на ОДНОЙ линии под рядом, ширина — по зазору до соседа
		local labelZ = CZ + ROW_A + math.max(46, sizes[#sizes].d * 0.6 + 26)
		for i, s in ipairs(sizes) do
			local z = CZ + ROW_A
			local m = Burrow.build(s.r, 1000 + i * 37, soilOf.meadow, true, "meadow_mole")
			Burrow.place(m, xs[i], TOP, z)
			m.Name = "Size_" .. s.label
			m.Parent = rowA
			local left = (i > 1) and (xs[i] - xs[i - 1]) or 60
			local right = (i < #sizes) and (xs[i + 1] - xs[i]) or (hx - xs[i])
			local w = math.max(30, math.min(left, right) - 6)
			plate(rowA, xs[i], labelZ, w, 13,
				string.upper(s.label) .. " " .. string.format("%.1f", s.d), C(38, 36, 46))
			tag(labels, V3(xs[i], TOP + math.max(14, s.d * 0.8) + 8, z), string.upper(s.label), C(255, 228, 140), 0.8)
		end
		-- столбик роста персонажа: 4 в ширину, 5.5 в высоту
		mk(rowA, "Human", "block", V3(4, 5.5, 4), CFrame.new(hx, TOP + 2.75, CZ + ROW_A), C(236, 230, 214), Enum.Material.SmoothPlastic)
		mk(rowA, "HumanHead", "block", V3(2.6, 2.6, 2.6), CFrame.new(hx, TOP + 6.6, CZ + ROW_A), C(255, 214, 160), Enum.Material.SmoothPlastic)
		plate(rowA, hx, labelZ, 34, 13, "PLAYER 5.5", C(38, 36, 46), C(200, 226, 255))
		tag(labels, V3(hx, TOP + 12, CZ + ROW_A), "PLAYER 5.5", C(200, 226, 255), 0.7)
	end

	----------------------------------------------------------------
	-- Ряд B: десять венцов по локациям, над каждым семечко
	----------------------------------------------------------------
	local rowB = Instance.new("Model")
	rowB.Name = "Crowns"
	rowB.Parent = root
	local seedsPlaced, missing = 0, {}
	do
		local n = #Styles.list
		local step = (PLATE_W - 80) / n
		local x0 = CX - (n - 1) * step / 2
		for i, e in ipairs(Styles.list) do
			local x, z = x0 + (i - 1) * step, CZ + ROW_B
			-- своя земля локации под норой
			local g = mk(rowB, "Ground", "block", V3(step - 6, 1.4, 58), CFrame.new(x, TOP + 0.7, z), e.ground[1], e.ground[2])
			g.CanCollide = true
			local m = Burrow.build(sizes[3].r, 500 + i * 91, soilOf[e.biome], true, e.key)
			Burrow.place(m, x, TOP + 1.4, z)
			m.Name = "Crown_" .. e.key
			m.Parent = rowB
			-- семечко локации парит над жерлом на луче
			local zone = Config.zones[i]
			local set = Plants.biomes[i]
			local seedName = set and set.order and set.order[1] and set.order[1].seed
			if seedName then
				local sm = Plants.build(i, "seeds", seedName)
				if sm then
					local _, size = sm:GetBoundingBox()
					local scale = math.min(1, 13 / math.max(size.Y, 1))
					sm:ScaleTo(scale)
					local _, s2 = sm:GetBoundingBox()
					sm:PivotTo(CFrame.new(x, TOP + 18 + s2.Y / 2, z))
					sm.Name = "Seed_" .. seedName
					sm.Parent = rowB
					for _, p in ipairs(sm:GetDescendants()) do
						if p:IsA("BasePart") then
							p.Anchored, p.CanCollide, p.CastShadow = true, false, false
						end
					end
					local beam = mk(rowB, "Ray", "cyl", V3(16, 2.2, 2.2),
						CFrame.new(x, TOP + 9, z) * CFrame.Angles(0, 0, rad(90)), C(255, 246, 210), Enum.Material.Neon)
					beam.Transparency = 0.72
					seedsPlaced += 1
				else
					table.insert(missing, i .. ":" .. seedName)
				end
			else
				table.insert(missing, i .. ":нет order")
			end
			plate(rowB, x, z + 40, step - 6, 14,
				i .. " · " .. string.upper(zone and zone.title or e.biome), C(38, 36, 46))
			tag(labels, V3(x, TOP + 34, z), e.ru, C(255, 228, 140), 0.85)
		end
	end

	----------------------------------------------------------------
	-- Ряд C: цвет свечения по редкости плюс радуга мутации
	----------------------------------------------------------------
	local rowC = Instance.new("Model")
	rowC.Name = "Glow"
	rowC.Parent = root
	do
		local n = #RARITY + 1
		local step = 56
		local x0 = CX - (n - 1) * step / 2
		for i, r in ipairs(RARITY) do
			local x, z = x0 + (i - 1) * step, CZ + ROW_C
			local m = Burrow.build(sizes[3].r, 200 + i * 53, soilOf.meadow, true, "meadow_mole")
			Burrow.place(m, x, TOP, z)
			Burrow.glow(m, r.color)
			Burrow.tint(m, r.color, r.dark)
			m.Name = "Glow_" .. r.key
			m.Parent = rowC
			plate(rowC, x, z + 26, step - 6, 13, string.upper(r.key), C(38, 36, 46), r.ink or r.color)
			tag(labels, V3(x, TOP + 26, z), string.upper(r.key), r.ink or r.color, 0.75)
		end
		-- седьмая: обычная по редкости, но с меткой мутации (радуга)
		local x, z = x0 + #RARITY * step, CZ + ROW_C
		local m = Burrow.build(sizes[3].r, 999, soilOf.meadow, true, "meadow_mole")
		Burrow.place(m, x, TOP, z)
		Burrow.glow(m, C(52, 122, 240))
		Burrow.tint(m, C(52, 122, 240), false)
		Burrow.mark(m)
		m.Name = "Glow_Mutated"
		m.Parent = rowC
		plate(rowC, x, z + 26, step - 6, 13, "MUTATED", C(38, 36, 46), C(255, 180, 220))
		tag(labels, V3(x, TOP + 26, z), "MUTATED", C(255, 180, 220), 0.75)
	end

	-- заголовок витрины
	tag(labels, V3(CX, TOP + 58, CZ - PLATE_D / 2 + 18), "BURROWS & SEEDS", C(255, 240, 200), 1.6)
	plate(root, CX, CZ + PLATE_D / 2 - 18, 280, 18, "BURROWS  &  SEEDS", C(30, 28, 38), C(255, 240, 200))

	done()
	local msg = string.format("BurrowStand: %d деталей, семечек %d/10, центр (%d, %d)",
		count(root), seedsPlaced, CX, CZ)
	if #missing > 0 then
		msg = msg .. " | без семечка: " .. table.concat(missing, ", ")
	end
	return msg
end

function T.layout()
	return string.format(
		"вся витрина: (%d, 260, %d) → (%d, 10, %d)\nряд венцов: (%d, 70, %d) → (%d, 12, %d)\nряд размеров: (%d, 60, %d) → (%d, 8, %d)",
		CX, CZ + 330, CX, CZ - 20,
		CX, CZ + ROW_B + 130, CX, CZ + ROW_B,
		CX, CZ + ROW_A + 120, CX, CZ + ROW_A)
end

return T
