--!nocheck
-- ОБРАЗЦЫ ОДЕЖДЫ ДЛЯ БОЛЬШИХ СТЕН БАЗЫ: Testbed.BASE_WALLS (Z −7500, за
-- площадкой оград). Владелец: «стены вокруг всей территории с огородами
-- и магазинчиками сейчас полые, без кубиков, без кирпичей, как на других
-- локациях; сделай пару примеров, чтобы этот большой куб тоже был
-- в стенах». Стены базы — Map.Walls, Z < 720: сегменты 8×45 из Rock
-- (172,146,112), грань по X ±300, задняя на Z 45, передняя на Z 716.
--
-- Четыре куска стены базы (90×45×8, тот же камень) в ряд, лицом в +Z,
-- на каждом своя одежда по внутренней грани, как кладка локаций
-- (`tools/build-masonry.lua`: тёмная подложка, ряды длинных блоков
-- с шагом 7.4, карниз):
--   A · ПЕСЧАНИК — та же кладка, что на лугу за порогом: тёплый песчаник,
--       кремовый карниз — база продолжает коридор.
--   B · КРЕПОСТЬ — светлый камень крупнее, зубцы по верху, бойницы,
--       факелы и знамёна цвета контура огородов: дом, который защищают.
--   C · САДОВАЯ КИРПИЧНАЯ — тёплый кирпич мельче и в восемь рядов, плющ
--       и вьющиеся розы, ящики с цветами на кронштейнах, фонарики.
--   D · БЕЛЫЙ КАМЕНЬ — кремовые плиты, пилястры через тридцать студов
--       с капителями, фриз и светящаяся лента по верху в цвет огородов —
--       под витрины и стекло огородов.
--
-- Запуск: одним файлом в src/shared/BaseWallTool.luau, в консоли (Edit):
--   local c = game.ReplicatedStorage.Shared.BaseWallTool:Clone(); c.Parent = workspace; print(require(c)()); c:Destroy()
-- после — файл удалить. Смотреть с +Z.
return function()
	local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
	local SP, NE, WP = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.WoodPlanks
	local SAND, ROCK, SLATE, BRICK, CONCRETE, METAL, FABRIC, GRASS = Enum.Material.Sandstone, Enum.Material.Rock, Enum.Material.Slate, Enum.Material.Brick, Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.Grass
	local BALL, CYL = { Shape = Enum.PartType.Ball }, { Shape = Enum.PartType.Cylinder }
	local GLOW = rgb(96, 205, 255)        -- контур огородов
	local WALL = rgb(172, 146, 112)       -- камень стен базы

	local function part(parent, name, size, cf, color, mat, props)
		local p = Instance.new(props and props.Wedge and "WedgePart" or "Part")
		p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
		p.Material = mat or SP
		p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in pairs(props or {}) do if k ~= "Wedge" then p[k] = v end end
		p.Parent = parent
		return p
	end

	-- Ряды блоков по грани z = face, лицом в +Z, от x0 до x1. opts: rows,
	-- step, row0, h (высота блока), len {min,max}, gap, tones, mat, thick.
	local function masonry(m, x0, x1, face, o, rng)
		local rows, step, row0 = o.rows or 6, o.step or 7.4, o.row0 or 3.8
		local thick = o.thick or 2
		for row = 0, rows - 1 do
			local y = row0 + row * step
			local x = x0 + 0.6
			local first = (row % 2 == 1) and rng:NextNumber(o.len[1] * 0.35, o.len[1] * 0.7) or nil
			while x < x1 - 3 do
				local len = first or rng:NextNumber(o.len[1], o.len[2])
				first = nil
				local e = math.min(x + len, x1 - 0.6)
				if e - x >= 3 then
					local tone = o.tones[rng:NextInteger(1, #o.tones)]
					part(m, "Block", Vector3.new(e - x, o.h, thick), CFrame.new((x + e) / 2, y, face + thick / 2), tone, o.mat)
				end
				x = e + o.gap
			end
		end
	end
	local function backing(m, x0, x1, face, color)
		part(m, "Backing", Vector3.new(x1 - x0, 45, 0.6), CFrame.new((x0 + x1) / 2, 22.5, face + 0.3), color, SLATE)
	end
	local function cornice(m, x0, x1, face, color, mat, y, out)
		part(m, "Cornice", Vector3.new(x1 - x0, 1.8, out or 4), CFrame.new((x0 + x1) / 2, y or 44.6, face + (out or 4) / 2), color, mat)
	end
	local function lantern(m, x, y, face, color)
		part(m, "Bracket", Vector3.new(0.6, 0.6, 3.2), CFrame.new(x, y, face + 1.6), rgb(50, 44, 42), METAL)
		part(m, "Cage", Vector3.new(2.2, 3.0, 2.2), CFrame.new(x, y - 1.2, face + 3.2), rgb(50, 44, 42), METAL)
		part(m, "Glow", Vector3.new(1.5, 2.2, 1.5), CFrame.new(x, y - 1.2, face + 3.2), color or rgb(255, 220, 150), NE)
		part(m, "Roof", Vector3.new(2.8, 0.5, 2.8), CFrame.new(x, y + 0.5, face + 3.2), rgb(50, 44, 42), METAL)
	end

	----------------------------------------------------------------
	local STYLES = {}

	-- A · ПЕСЧАНИК (луг)
	STYLES[1] = { ru = "A · Песчаник, как в локациях", build = function(m, x0, x1, face, rng)
		backing(m, x0, x1, face, rgb(96, 78, 58))
		masonry(m, x0, x1, face, { rows = 6, h = 6.6, len = { 20, 30 }, gap = 1.4, mat = SAND,
			tones = { rgb(206, 184, 148), rgb(192, 170, 134), rgb(218, 198, 162), rgb(180, 158, 122), rgb(200, 178, 142) } }, rng)
		cornice(m, x0, x1, face, rgb(214, 194, 158), SAND)
	end }

	-- B · КРЕПОСТЬ
	STYLES[2] = { ru = "B · Крепость", build = function(m, x0, x1, face, rng)
		backing(m, x0, x1, face, rgb(70, 66, 64))
		masonry(m, x0, x1, face, { rows = 5, step = 8.6, row0 = 4.4, h = 7.8, len = { 12, 20 }, gap = 1.0, mat = SLATE, thick = 2.4,
			tones = { rgb(178, 174, 166), rgb(164, 160, 152), rgb(190, 186, 178), rgb(152, 148, 140), rgb(172, 168, 160) } }, rng)
		-- боевой ход: карниз и зубцы
		cornice(m, x0, x1, face, rgb(196, 192, 184), CONCRETE, 44.2, 5)
		local x = x0 + 4
		while x < x1 - 4 do
			part(m, "Merlon", Vector3.new(5, 4.2, 5.6), CFrame.new(x + 2.5, 47.6, face + 2.8), rgb(180, 176, 168), SLATE)
			x += 10
		end
		-- бойницы во втором ряду сверху
		for bx = x0 + 15, x1 - 10, 30 do
			part(m, "Slit", Vector3.new(1.0, 4.0, 0.6), CFrame.new(bx, 34, face + 2.7), rgb(22, 20, 24), SP)
		end
		-- факелы и знамёна
		for tx = x0 + 15, x1 - 10, 30 do
			part(m, "Ring", Vector3.new(1.2, 0.6, 1.4), CFrame.new(tx, 20, face + 3.0), rgb(50, 44, 42), METAL)
			part(m, "Torch", Vector3.new(0.7, 3.6, 0.7), CFrame.new(tx, 21.2, face + 3.6) * CFrame.Angles(math.rad(-14), 0, 0), rgb(96, 68, 42), WP)
			part(m, "Flame", Vector3.new(1.6, 2.4, 1.6), CFrame.new(tx, 23.6, face + 4.2), rgb(255, 160, 40), NE, BALL)
			part(m, "Flame", Vector3.new(0.9, 1.3, 0.9), CFrame.new(tx, 24.8, face + 4.2), rgb(255, 230, 120), NE, BALL)
		end
		for bx = x0 + 30, x1 - 20, 30 do
			part(m, "Rod", Vector3.new(0.5, 0.5, 4.2), CFrame.new(bx, 40, face + 2.1), rgb(50, 44, 42), METAL)
			part(m, "Banner", Vector3.new(6, 14, 0.3), CFrame.new(bx, 33, face + 3.9), GLOW, FABRIC)
			part(m, "Emblem", Vector3.new(3.2, 3.2, 0.4), CFrame.new(bx, 35, face + 4.1), rgb(255, 255, 255), SP, BALL)
			part(m, "Fringe", Vector3.new(6.4, 0.8, 0.5), CFrame.new(bx, 25.7, face + 3.9), rgb(255, 200, 70), SP)
		end
	end }

	-- C · САДОВАЯ КИРПИЧНАЯ
	STYLES[3] = { ru = "C · Садовый кирпич", build = function(m, x0, x1, face, rng)
		backing(m, x0, x1, face, rgb(92, 56, 44))
		masonry(m, x0, x1, face, { rows = 8, step = 5.4, row0 = 2.9, h = 4.4, len = { 9, 16 }, gap = 0.9, mat = BRICK,
			tones = { rgb(178, 96, 74), rgb(164, 84, 66), rgb(192, 108, 84), rgb(150, 76, 60), rgb(184, 102, 80) } }, rng)
		cornice(m, x0, x1, face, rgb(214, 194, 158), SAND)
		-- плющ: пятна листвы от карниза вниз
		for vx = x0 + 8, x1 - 8, 22 do
			local top = rng:NextNumber(30, 44)
			local y = top
			local drift = 0
			-- всё на стене крупнее, чем кажется за столом: ком листвы 5–8
			-- в ширину, внахлёст, иначе плющ читался пунктиром
			while y > 8 do
				part(m, "Ivy", Vector3.new(rng:NextNumber(5.0, 8.0), rng:NextNumber(3.4, 5.0), 2.0), CFrame.new(vx + drift, y, face + 2.8), (rng:NextNumber() < 0.5) and rgb(76, 150, 60) or rgb(94, 172, 72), GRASS, BALL)
				y -= rng:NextNumber(2.4, 3.2)
				drift += rng:NextNumber(-2.0, 2.0)
			end
			-- розы на верхней трети
			for _ = 1, 4 do
				part(m, "Rose", Vector3.new(1.8, 1.8, 1.8), CFrame.new(vx + rng:NextNumber(-3, 3), rng:NextNumber(top - 14, top - 2), face + 4.2), rgb(240, 70, 100), SP, BALL)
			end
		end
		-- ящики с цветами на кронштейнах и фонарики
		for bx = x0 + 19, x1 - 10, 22 do
			part(m, "Bracket", Vector3.new(0.6, 0.6, 3.0), CFrame.new(bx - 2.4, 14.6, face + 1.5), rgb(50, 44, 42), METAL)
			part(m, "Bracket", Vector3.new(0.6, 0.6, 3.0), CFrame.new(bx + 2.4, 14.6, face + 1.5), rgb(50, 44, 42), METAL)
			part(m, "Box", Vector3.new(10, 3.0, 3.6), CFrame.new(bx, 16.2, face + 3.8), rgb(124, 84, 50), WP)
			part(m, "Soil", Vector3.new(9.2, 0.6, 3.0), CFrame.new(bx, 17.9, face + 3.8), rgb(88, 60, 40), Enum.Material.Ground)
			for k = -1, 1 do
				part(m, "Leaf", Vector3.new(3.4, 1.8, 3.2), CFrame.new(bx + k * 3.0, 18.6, face + 3.8), rgb(96, 172, 72), GRASS, BALL)
				part(m, "Bloom", Vector3.new(2.3, 2.3, 2.3), CFrame.new(bx + k * 3.0, 19.9, face + 3.8), k == 0 and rgb(255, 214, 60) or rgb(240, 96, 120), SP, BALL)
			end
			lantern(m, bx, 26, face, rgb(255, 220, 150))
		end
	end }

	-- D · БЕЛЫЙ КАМЕНЬ С ПИЛЯСТРАМИ
	STYLES[4] = { ru = "D · Белый камень, пилястры, лента", build = function(m, x0, x1, face, rng)
		backing(m, x0, x1, face, rgb(150, 142, 130))
		masonry(m, x0, x1, face, { rows = 4, step = 9.6, row0 = 5.0, h = 8.8, len = { 26, 40 }, gap = 0.8, mat = CONCRETE, thick = 1.6,
			tones = { rgb(236, 228, 210), rgb(226, 218, 200), rgb(244, 236, 220), rgb(218, 210, 192) } }, rng)
		-- фриз: полоса с ромбами
		part(m, "Frieze", Vector3.new(x1 - x0, 3.0, 2.2), CFrame.new((x0 + x1) / 2, 40.4, face + 1.1), rgb(206, 196, 176), CONCRETE)
		for dx = x0 + 6, x1 - 6, 12 do
			part(m, "Diamond", Vector3.new(1.8, 1.8, 0.5), CFrame.new(dx, 40.4, face + 2.4) * CFrame.Angles(0, 0, math.rad(45)), GLOW, NE)
		end
		cornice(m, x0, x1, face, rgb(244, 236, 220), CONCRETE, 43.4, 4.6)
		-- светящаяся лента впереди карниза
		local n = part(m, "Strip", Vector3.new(x1 - x0, 1.2, 1.2), CFrame.new((x0 + x1) / 2, 44.9, face + 3.4), GLOW, NE)
		n.Transparency = 0.05
		-- пилястры с базой и капителью через тридцать
		for px = x0 + 15, x1 - 10, 30 do
			part(m, "Pilaster", Vector3.new(4.6, 36, 3.2), CFrame.new(px, 20, face + 1.6), rgb(238, 230, 214), CONCRETE)
			part(m, "Base", Vector3.new(6.0, 2.2, 4.2), CFrame.new(px, 1.1, face + 2.1), rgb(214, 204, 186), CONCRETE)
			part(m, "Capital", Vector3.new(6.0, 2.0, 4.2), CFrame.new(px, 39, face + 2.1), rgb(214, 204, 186), CONCRETE)
			part(m, "Groove", Vector3.new(0.5, 30, 0.4), CFrame.new(px - 1.2, 20, face + 3.3), rgb(196, 186, 168), CONCRETE)
			part(m, "Groove", Vector3.new(0.5, 30, 0.4), CFrame.new(px + 1.2, 20, face + 3.3), rgb(196, 186, 168), CONCRETE)
			lantern(m, px, 28, face, GLOW)
		end
	end }

	----------------------------------------------------------------
	local tb = workspace.Testbed
	local old = tb:FindFirstChild("BASE_WALLS"); if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "BASE_WALLS"; root.Parent = tb
	local Z = -7500
	local SEG, PITCH = 90, 110
	local total = #STYLES * PITCH
	local floor = Instance.new("Part")
	floor.Name = "Floor"; floor.Anchored = true; floor.Size = Vector3.new(total + 40, 1, 120)
	floor.Position = Vector3.new(0, 0.5, Z + 20); floor.Color = Color3.fromRGB(106, 182, 86); floor.Material = Enum.Material.Grass; floor.Parent = root

	local out = {}
	for i, st in ipairs(STYLES) do
		local cx = -total / 2 + (i - 1) * PITCH + PITCH / 2
		local x0, x1 = cx - SEG / 2, cx + SEG / 2
		local m = Instance.new("Model"); m.Name = st.ru; m.Parent = root
		-- сама стена базы: тот же камень, лицо в +Z на z = Z
		part(m, "Wall", Vector3.new(SEG, 45, 8), CFrame.new(cx, 22.5, Z - 4), WALL, ROCK, { CanCollide = true })
		local rng = Random.new(100 + i)
		st.build(m, x0, x1, Z, rng)
		-- плашка с именем
		local tag = Instance.new("Part"); tag.Anchored = true; tag.CanCollide = false
		tag.Size = Vector3.new(SEG, 1.2, 12); tag.Color = Color3.fromRGB(20, 24, 32); tag.Material = Enum.Material.SmoothPlastic
		tag.Position = Vector3.new(cx, 1.2, Z + 30); tag.Parent = root
		local gui = Instance.new("SurfaceGui"); gui.Face = Enum.NormalId.Top; gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(12 * 8, SEG * 8); gui.Parent = tag
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromOffset(SEG * 8, 12 * 8); t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromScale(0.5, 0.5); t.Rotation = 90; t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne; t.TextScaled = true; t.TextColor3 = Color3.fromRGB(240, 240, 248); t.Text = st.ru; t.Parent = gui
		local s = Instance.new("UIStroke"); s.Thickness = 6; s.Color = Color3.fromRGB(10, 10, 14); s.Parent = t
		local n = 0
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
		out[#out + 1] = ("%s: %d деталей на 90 студов"):format(st.ru, n)
	end
	return table.concat(out, "\n")
end
