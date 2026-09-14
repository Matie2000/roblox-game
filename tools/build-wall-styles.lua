--!nocheck
-- ТРИ ОГРАДЫ ОГОРОДА НА ВЫБОР: Testbed.DECOR_STYLES, копии Variant1..3
-- (Z −4900 / −5160 / −5420, калитка смотрит в +X). Владелец: «как-то
-- поменял стены вокруг огородов». Сейчас стены — стеклянные панели
-- в 24 студа между тёмными стойками с фонарями и неоновой лентой по верху.
-- Здесь у каждой копии снимаются Frame и Glass (стойки, стекло, лента),
-- калитка (Gate) и невидимый щит (Shield) остаются как есть: физику держит
-- щит, ограда — только картинка.
--
--   A · ШТАКЕТНИК — белый деревянный заборчик в 7 студов: острые штакетины
--       на двух перекладинах, столбики с шариком, на углах и у калитки —
--       фонарики; у подножия цветы в тон огорода.
--   B · КАМЕНЬ И КОВКА — низкая кладка в 3 студа, столбы-пилоны с плитой
--       и фонарём, между ними чёрная кованая решётка с золотыми пиками
--       и волной по верху, плющ на столбах.
--   C · МАРМЕЛАД — под новое меню: круглые пастельные штакетины
--       (мята, роза, небо, лимон) с шариками, белая «желейная» перекладина,
--       столбы цвета огорода с большим глянцевым шаром, на углах леденцы.
--
-- Запуск: скопировать ОДНИМ файлом в src/shared/WallStyleTool.luau, дать
-- Rojo секунды две, в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.WallStyleTool:Clone(); c.Parent = workspace; print(require(c)()); c:Destroy()
-- после — файл удалить (файл, не папку). Смотреть с +X (со стороны калитки)
-- или с угла.
return function()
	local SP, NE, WP, GL = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.WoodPlanks, Enum.Material.Glass
	local SLATE, CONCRETE, METAL = Enum.Material.Slate, Enum.Material.Concrete, Enum.Material.Metal
	local FLOOR_TOP = 2
	local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

	local function part(parent, name, size, cf, color, mat, props)
		local p = Instance.new(props and props.Wedge and "WedgePart" or "Part")
		p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
		p.Material = mat or SP
		p.Anchored, p.CanCollide, p.CastShadow = true, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in pairs(props or {}) do if k ~= "Wedge" then p[k] = v end end
		p.Parent = parent
		return p
	end
	local BALL, CYL = { Shape = Enum.PartType.Ball }, { Shape = Enum.PartType.Cylinder }

	-- Рама отрезка ограды: начало в p0, +X вдоль отрезка к p1, +Y вверх.
	-- Все детали отрезка кладутся в ней, и один код служит всем четырём
	-- сторонам.
	local function segFrame(p0, p1)
		local dir = (p1 - p0)
		local len = dir.Magnitude
		local x = dir.Unit
		local z = x:Cross(Vector3.yAxis)
		return CFrame.fromMatrix(p0, x, Vector3.yAxis, z), len
	end

	-- Острая макушка штакетины: два клина носами врозь. Высокая грань клина
	-- смотрит на его +Z; после поворота на ±90° вокруг Y она ложится
	-- к середине штакетины, склон уходит наружу.
	local function peak(parent, cf, w, h, th, color, mat)
		part(parent, "Peak", Vector3.new(th, h, w / 2), cf * CFrame.new(-w / 4, 0, 0) * CFrame.Angles(0, math.rad(90), 0), color, mat, { Wedge = true })
		part(parent, "Peak", Vector3.new(th, h, w / 2), cf * CFrame.new(w / 4, 0, 0) * CFrame.Angles(0, math.rad(-90), 0), color, mat, { Wedge = true })
	end

	----------------------------------------------------------------
	-- A · ШТАКЕТНИК
	----------------------------------------------------------------
	local function picketPost(parent, at, accent, lantern)
		local w = 2.2
		part(parent, "Post", Vector3.new(w, 8.4, w), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 4.2, 0)), rgb(252, 248, 236), WP)
		part(parent, "Cap", Vector3.new(w + 1.0, 0.8, w + 1.0), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 8.7, 0)), rgb(236, 226, 206), SP)
		if lantern then
			part(parent, "Stem", Vector3.new(0.6, 1.2, 0.6), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 9.6, 0)), rgb(60, 52, 48), SP)
			part(parent, "Lantern", Vector3.new(1.8, 2.0, 1.8), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 11.1, 0)), rgb(255, 224, 150), NE)
			part(parent, "Roof", Vector3.new(2.6, 0.5, 2.6), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 12.3, 0)), rgb(60, 52, 48), SP)
			part(parent, "Knob", Vector3.new(0.8, 0.8, 0.8), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 12.9, 0)), rgb(60, 52, 48), SP, BALL)
		else
			part(parent, "Ball", Vector3.new(1.9, 1.9, 1.9), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 9.9, 0)), accent, SP, BALL)
		end
	end
	local function picketFill(parent, p0, p1, accent)
		local f, len = segFrame(p0, p1)
		-- две перекладины
		for _, y in ipairs({ 2.6, 5.4 }) do
			part(parent, "Rail", Vector3.new(len - 2.2, 0.9, 0.6), f * CFrame.new(len / 2, FLOOR_TOP + y, 0), rgb(246, 240, 226), WP)
		end
		local step = 2.7
		local n = math.floor((len - 3.0) / step)
		local x0 = (len - (n - 1) * step) / 2
		for i = 0, n - 1 do
			local x = x0 + i * step
			part(parent, "Picket", Vector3.new(1.5, 6.2, 0.5), f * CFrame.new(x, FLOOR_TOP + 3.1, 0), rgb(255, 252, 242), SP)
			peak(parent, f * CFrame.new(x, FLOOR_TOP + 6.8, 0), 1.5, 1.2, 0.5, rgb(255, 252, 242), SP)
		end
		-- цветы у подножия СНАРУЖИ (локальный +Z рамы смотрит внутрь
		-- огорода): кустик и три соцветия в тон огорода
		for _, t in ipairs({ 0.22, 0.5, 0.78 }) do
			local cf = f * CFrame.new(len * t, 0, -1.9)
			part(parent, "Bush", Vector3.new(4.2, 3.0, 3.4), cf * CFrame.new(0, FLOOR_TOP + 1.2, 0), rgb(88, 168, 66), SP, BALL)
			part(parent, "Bush", Vector3.new(3.0, 2.4, 2.6), cf * CFrame.new(1.2, FLOOR_TOP + 2.0, -0.4), rgb(108, 190, 82), SP, BALL)
			for k = -1, 1 do
				part(parent, "Bloom", Vector3.new(1.0, 1.0, 1.0), cf * CFrame.new(k * 1.2, FLOOR_TOP + 2.8 + (k % 2) * 0.4, 0.3), accent, SP, BALL)
			end
		end
	end

	----------------------------------------------------------------
	-- B · КАМЕНЬ И КОВКА
	----------------------------------------------------------------
	local STONE = { rgb(172, 168, 160), rgb(156, 150, 142), rgb(186, 182, 172), rgb(164, 158, 150) }
	local IRON, GOLD = rgb(44, 42, 48), rgb(228, 178, 70)
	local function stonePost(parent, at, accent, lantern)
		local w = 4.2
		part(parent, "Pillar", Vector3.new(w, 10, w), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 5, 0)), rgb(160, 154, 146), SLATE)
		-- пояс из блоков посередине и плита сверху
		for k = 0, 3 do
			local a = k * math.pi / 2
			part(parent, "Block", Vector3.new(w + 0.6, 1.4, 1.2), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 5, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, w / 2), STONE[k % 2 + 1], SLATE)
		end
		part(parent, "Base", Vector3.new(w + 1.4, 1.2, w + 1.4), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 0.6, 0)), rgb(134, 128, 122), SLATE)
		part(parent, "Slab", Vector3.new(w + 1.6, 0.9, w + 1.6), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 10.45, 0)), rgb(196, 192, 184), CONCRETE)
		part(parent, "Slab", Vector3.new(w - 0.6, 0.8, w - 0.6), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 11.3, 0)), rgb(184, 180, 172), CONCRETE)
		if lantern then
			-- клетка фонаря: четыре угловых прута, свет внутри виден
			for _, o in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
				part(parent, "Cage", Vector3.new(0.35, 3.0, 0.35), CFrame.new(at + Vector3.new(o[1] * 1.15, FLOOR_TOP + 13.2, o[2] * 1.15)), IRON, METAL)
			end
			part(parent, "Glow", Vector3.new(1.9, 2.3, 1.9), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 13.2, 0)), rgb(255, 214, 140), NE)
			part(parent, "Floor", Vector3.new(2.8, 0.4, 2.8), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 11.9, 0)), IRON, METAL)
			part(parent, "Roof", Vector3.new(3.2, 0.5, 3.2), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 14.9, 0)), IRON, METAL)
			part(parent, "Tip", Vector3.new(1.0, 1.0, 1.0), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 15.5, 0)), GOLD, SP, BALL)
		else
			part(parent, "Urn", Vector3.new(2.6, 2.6, 2.6), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 12.9, 0)), rgb(176, 172, 164), CONCRETE, BALL)
			part(parent, "Ivy", Vector3.new(3.4, 2.0, 3.4), CFrame.new(at + Vector3.new(0.4, FLOOR_TOP + 13.6, -0.3)), rgb(80, 150, 62), SP, BALL)
			part(parent, "Ivy", Vector3.new(2.2, 1.6, 2.2), CFrame.new(at + Vector3.new(-1.0, FLOOR_TOP + 13.0, 0.9)), rgb(98, 172, 74), SP, BALL)
		end
		-- плющ по столбу
		part(parent, "Ivy", Vector3.new(2.2, 4.0, 1.2), CFrame.new(at + Vector3.new(-w / 2 - 0.3, FLOOR_TOP + 4.0, 0.6)) * CFrame.Angles(0, 0, math.rad(12)), rgb(74, 140, 58), SP, BALL)
		part(parent, "Ivy", Vector3.new(1.6, 2.6, 1.0), CFrame.new(at + Vector3.new(-w / 2 - 0.4, FLOOR_TOP + 6.9, -0.5)), rgb(92, 164, 70), SP, BALL)
	end
	local function stoneFill(parent, p0, p1)
		local f, len = segFrame(p0, p1)
		-- кладка: три ряда блоков со сдвигом, поверх — плита
		local rows = { 0.0, 1.1, 2.2 }
		for r, y in ipairs(rows) do
			local blk = 5.0
			local off = (r % 2 == 0) and blk / 2 or 0
			local x = 2.4 + off
			while x < len - 2.4 do
				local w = math.min(blk, len - 2.4 - x)
				if w > 1.2 then
					part(parent, "Stone", Vector3.new(w - 0.25, 1.05, 1.7), f * CFrame.new(x + w / 2, FLOOR_TOP + 0.55 + y, 0), STONE[(r + math.floor(x / blk)) % #STONE + 1], SLATE)
				end
				x = x + blk
			end
		end
		part(parent, "Coping", Vector3.new(len - 4.4, 0.6, 2.2), f * CFrame.new(len / 2, FLOOR_TOP + 3.6, 0), rgb(198, 194, 186), CONCRETE)
		-- решётка: прутья с пиками, две перекладины, волна по верху
		local step = 2.0
		local n = math.floor((len - 5.0) / step)
		local x0 = (len - (n - 1) * step) / 2
		for i = 0, n - 1 do
			local x = x0 + i * step
			part(parent, "Bar", Vector3.new(0.45, 6.6, 0.45), f * CFrame.new(x, FLOOR_TOP + 3.9 + 3.3, 0), IRON, METAL)
			part(parent, "Spike", Vector3.new(0.8, 0.8, 0.8), f * CFrame.new(x, FLOOR_TOP + 10.6, 0), GOLD, SP, BALL)
		end
		for _, y in ipairs({ 4.6, 9.2 }) do
			part(parent, "Rail", Vector3.new(len - 4.6, 0.5, 0.5), f * CFrame.new(len / 2, FLOOR_TOP + y, 0), IRON, METAL)
		end
		-- кольца-завитки между перекладинами через одно
		for i = 0, n - 2, 2 do
			local x = x0 + i * step + step / 2
			part(parent, "Scroll", Vector3.new(0.35, 1.7, 1.7), f * CFrame.new(x, FLOOR_TOP + 8.2, 0) * CFrame.Angles(0, math.rad(90), 0), IRON, METAL, CYL)
			part(parent, "ScrollDot", Vector3.new(0.5, 0.7, 0.7), f * CFrame.new(x, FLOOR_TOP + 8.2, 0) * CFrame.Angles(0, math.rad(90), 0), GOLD, SP, CYL)
		end
	end

	----------------------------------------------------------------
	-- C · МАРМЕЛАД
	----------------------------------------------------------------
	local PASTEL = { rgb(150, 235, 190), rgb(255, 170, 205), rgb(150, 205, 255), rgb(255, 235, 140) }
	local DEEP = { rgb(96, 200, 150), rgb(236, 120, 170), rgb(96, 160, 236), rgb(236, 200, 80) }
	local function candyPost(parent, at, accent, lollipop)
		part(parent, "Post", Vector3.new(8.6, 3.2, 3.2), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 4.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), accent, SP, CYL)
		part(parent, "Stripe", Vector3.new(0.9, 3.5, 3.5), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 3.0, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(255, 255, 255), SP, CYL)
		part(parent, "Stripe", Vector3.new(0.9, 3.5, 3.5), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 6.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(255, 255, 255), SP, CYL)
		if lollipop then
			part(parent, "Stick", Vector3.new(0.8, 3.2, 0.8), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 10.2, 0)), rgb(255, 255, 255), SP)
			-- леденец стоит диском вертикально, лицом вдоль X (ось цилиндра — X)
			part(parent, "Candy", Vector3.new(1.4, 5.2, 5.2), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 13.6, 0)), rgb(255, 120, 170), SP, CYL)
			part(parent, "Swirl", Vector3.new(1.5, 3.2, 3.2), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 13.6, 0)), rgb(255, 255, 255), SP, CYL)
			part(parent, "Swirl", Vector3.new(1.6, 1.4, 1.4), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 13.6, 0)), rgb(255, 120, 170), SP, CYL)
		else
			part(parent, "Ball", Vector3.new(4.4, 4.4, 4.4), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 10.4, 0)), accent, SP, BALL)
			part(parent, "Shine", Vector3.new(1.3, 1.3, 1.3), CFrame.new(at + Vector3.new(-0.9, FLOOR_TOP + 11.6, -0.9)), rgb(255, 255, 255), SP, BALL)
		end
	end
	local function candyFill(parent, p0, p1)
		local f, len = segFrame(p0, p1)
		part(parent, "Rail", Vector3.new(len - 2.6, 1.3, 1.3), f * CFrame.new(len / 2, FLOOR_TOP + 3.4, 0), rgb(255, 255, 255), SP, CYL)
		local step = 3.0
		local n = math.floor((len - 3.6) / step)
		local x0 = (len - (n - 1) * step) / 2
		for i = 0, n - 1 do
			local x = x0 + i * step
			local k = (i % #PASTEL) + 1
			part(parent, "Picket", Vector3.new(5.6, 1.6, 1.6), f * CFrame.new(x, FLOOR_TOP + 2.8, 0) * CFrame.Angles(0, 0, math.rad(90)), PASTEL[k], SP, CYL)
			part(parent, "Ball", Vector3.new(2.3, 2.3, 2.3), f * CFrame.new(x, FLOOR_TOP + 6.2, 0), DEEP[k], SP, BALL)
			part(parent, "Shine", Vector3.new(0.7, 0.7, 0.7), f * CFrame.new(x - 0.5, FLOOR_TOP + 6.8, -0.5), rgb(255, 255, 255), SP, BALL)
		end
		-- звёздочки-конфетти на перекладине
		for _, t in ipairs({ 0.3, 0.7 }) do
			part(parent, "Star", Vector3.new(1.4, 1.4, 0.5), f * CFrame.new(len * t, FLOOR_TOP + 4.6, 0) * CFrame.Angles(0, 0, math.rad(45)), rgb(255, 214, 60), SP)
			part(parent, "Star", Vector3.new(1.4, 1.4, 0.5), f * CFrame.new(len * t, FLOOR_TOP + 4.6, 0), rgb(255, 214, 60), SP)
		end
	end

	local STYLES = {
		{ id = "picket", post = picketPost, fill = picketFill },
		{ id = "stone", post = stonePost, fill = stoneFill },
		{ id = "candy", post = candyPost, fill = candyFill },
	}

	----------------------------------------------------------------
	-- обход периметра: стойки по углам и через 30, заполнение между ними,
	-- проём калитки — средняя треть торца, что смотрит в аллею
	----------------------------------------------------------------
	local function build(plot, style)
		local c = plot:GetAttribute("Center")
		local W = plot:GetAttribute("Width") or 150
		local D = plot:GetAttribute("Depth") or 90
		local s = plot:GetAttribute("Side") or 1
		local accent = plot:GetAttribute("Accent") or rgb(96, 205, 255)
		local x0, x1 = c.X - W / 2, c.X + W / 2
		local z0, z1 = c.Z - D / 2, c.Z + D / 2
		local gx = c.X + s * W / 2
		local bx = c.X - s * W / 2
		local span, zspan = W / 5, D / 3
		local fence = plot:FindFirstChild("Frame")
		if fence then fence:ClearAllChildren() else fence = Instance.new("Folder"); fence.Name = "Frame"; fence.Parent = plot end
		local glass = plot:FindFirstChild("Glass")
		if glass then glass:ClearAllChildren() end
		local y = c.Y
		local function P(x, z) return Vector3.new(x, y, z) end
		-- стойки: углы с фонарём/леденцом, промежуточные простые
		for i = 0, 5 do
			local corner = (i == 0 or i == 5)
			style.post(fence, P(x0 + i * span, z0), accent, corner)
			style.post(fence, P(x0 + i * span, z1), accent, corner)
		end
		for j = 1, 2 do
			style.post(fence, P(bx, z0 + j * zspan), accent, false)
			style.post(fence, P(gx, z0 + j * zspan), accent, true)
		end
		-- заполнение: длинные стороны по пять пролётов
		for i = 0, 4 do
			style.fill(fence, P(x0 + i * span, z0), P(x0 + (i + 1) * span, z0), accent)
			style.fill(fence, P(x0 + (i + 1) * span, z1), P(x0 + i * span, z1), accent)
		end
		-- задний торец: три пролёта; торец с калиткой: два крайних
		for j = 0, 2 do
			if s > 0 then
				style.fill(fence, P(bx, z0 + (j + 1) * zspan), P(bx, z0 + j * zspan), accent)
			else
				style.fill(fence, P(bx, z0 + j * zspan), P(bx, z0 + (j + 1) * zspan), accent)
			end
			if j ~= 1 then
				if s > 0 then
					style.fill(fence, P(gx, z0 + j * zspan), P(gx, z0 + (j + 1) * zspan), accent)
				else
					style.fill(fence, P(gx, z0 + (j + 1) * zspan), P(gx, z0 + j * zspan), accent)
				end
			end
		end
		local n = 0
		for _, d in ipairs(fence:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
		return n
	end

	local ds = workspace.Testbed.DECOR_STYLES
	local out = {}
	for i, st in ipairs(STYLES) do
		local plot = ds:FindFirstChild("Variant" .. i)
		if plot then
			local n = build(plot, st)
			out[#out + 1] = ("Variant%d %s: %d деталей"):format(i, st.id, n)
		end
	end
	return table.concat(out, "\n")
end
