--!nocheck
-- ОГРАДЫ ОГОРОДА НА ВЫБОР. Владелец: «как-то поменял стены вокруг
-- огородов», потом «построй платформу с примерами стен». Сейчас стены —
-- стеклянные панели в 24 студа между тёмными стойками с фонарями
-- и неоновой лентой по верху.
--
-- Два места. ПЛОЩАДКА ОБРАЗЦОВ — `Testbed.WALL_STYLES` (Z −7300, за
-- SHOP_STYLES): шесть углов ограды в ряд, у каждого столб на углу, пролёт
-- в 36 студов вдоль X и пролёт в 30 вдоль Z, плашка с именем, — смотреть
-- с +Z и чуть с +X. Первый образец — нынешнее стекло, для сравнения.
-- И три КОПИИ ОГОРОДА целиком — `Testbed.DECOR_STYLES`, Variant1..3
-- (Z −4900 / −5160 / −5420, калитка в +X): у копии снимаются Frame
-- и Glass (стойки, стекло, лента), калитка (Gate) и невидимый щит
-- (Shield) остаются: физику держит щит, ограда — только картинка.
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
--   D · ЖИВАЯ ИЗГОРОДЬ — стриженый куст в 5 студов с цветами, каменные
--       столбики с фонарём.
--   E · КРЕПОСТЬ — каменная стена в 9 студов с зубцами и факелами,
--       на углах круглые башни: у огорода есть оборона и лазеры, стена
--       под стать.
--   0 · СТЕКЛО — то, что стоит сейчас: тёмные стойки с фонарями, стекло
--       в 24 студа, неоновая лента; на площадке первым, для сравнения.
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

	----------------------------------------------------------------
	-- 0 · СТЕКЛО (как сейчас, по build-plots)
	----------------------------------------------------------------
	local GLOW = rgb(96, 205, 255)
	local function glassPost(parent, at, _accent, big)
		local w = big and 3.6 or 3.0
		local H = 26
		part(parent, "Plinth", Vector3.new(w + 1.6, 1.3, w + 1.6), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 0.65, 0)), rgb(168, 164, 158), SP)
		part(parent, "Post", Vector3.new(w, H, w), CFrame.new(at + Vector3.new(0, FLOOR_TOP + H / 2, 0)), rgb(52, 44, 40), SP)
		for _, h in ipairs({ 7.5, 17 }) do
			part(parent, "Band", Vector3.new(w + 0.5, 0.7, w + 0.5), CFrame.new(at + Vector3.new(0, FLOOR_TOP + h, 0)), rgb(58, 56, 64), SP)
		end
		part(parent, "Cap", Vector3.new(w + 0.8, 1.6, w + 0.8), CFrame.new(at + Vector3.new(0, FLOOR_TOP + H + 0.8, 0)), rgb(236, 226, 206), SP)
		part(parent, "Lamp", Vector3.new(2.0, 2.0, 2.0), CFrame.new(at + Vector3.new(0, FLOOR_TOP + H + 2.6, 0)), GLOW, NE)
		part(parent, "Roof", Vector3.new(2.9, 0.45, 2.9), CFrame.new(at + Vector3.new(0, FLOOR_TOP + H + 3.8, 0)), rgb(40, 30, 24), SP)
		part(parent, "Finial", Vector3.new(0.9, 0.9, 0.9), CFrame.new(at + Vector3.new(0, FLOOR_TOP + H + 4.45, 0)), GLOW, NE, BALL)
	end
	local function glassFill(parent, p0, p1)
		local f, len = segFrame(p0, p1)
		part(parent, "Pane", Vector3.new(len, 24, 0.7), f * CFrame.new(len / 2, FLOOR_TOP + 12, 0), rgb(150, 210, 240), GL, { Transparency = 0.62 })
		part(parent, "Streak", Vector3.new(len * 1.1, 1.2, 0.25), f * CFrame.new(len / 2, FLOOR_TOP + 12, 0) * CFrame.Angles(0, 0, math.rad(-19)), rgb(255, 255, 255), SP, { Transparency = 0.62 })
		part(parent, "Rail", Vector3.new(len + 0.8, 0.55, 0.85), f * CFrame.new(len / 2, FLOOR_TOP + 24.4, 0), GLOW, NE)
		for i = 1, math.floor(len / 6) - 1 do
			part(parent, "Bulb", Vector3.new(1.3, 1.3, 1.3), f * CFrame.new(i * 6, FLOOR_TOP + 25.1, 0), GLOW, NE, BALL)
		end
	end

	----------------------------------------------------------------
	-- D · ЖИВАЯ ИЗГОРОДЬ
	----------------------------------------------------------------
	local function hedgePost(parent, at, accent, lantern)
		local w = 3.0
		part(parent, "Pillar", Vector3.new(w, 7.2, w), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 3.6, 0)), rgb(164, 158, 150), SLATE)
		part(parent, "Base", Vector3.new(w + 1.2, 1.0, w + 1.2), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 0.5, 0)), rgb(134, 128, 122), SLATE)
		part(parent, "Cap", Vector3.new(w + 1.0, 0.8, w + 1.0), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 7.6, 0)), rgb(196, 192, 184), CONCRETE)
		if lantern then
			part(parent, "Stem", Vector3.new(0.5, 1.4, 0.5), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 8.7, 0)), rgb(60, 52, 48), SP)
			part(parent, "Lantern", Vector3.new(1.8, 2.0, 1.8), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 10.3, 0)), rgb(255, 224, 150), NE)
			part(parent, "Roof", Vector3.new(2.6, 0.5, 2.6), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 11.5, 0)), rgb(60, 52, 48), SP)
		else
			part(parent, "Ball", Vector3.new(2.2, 2.2, 2.2), CFrame.new(at + Vector3.new(0, FLOOR_TOP + 9.0, 0)), rgb(196, 192, 184), CONCRETE, BALL)
		end
		part(parent, "Ivy", Vector3.new(2.0, 3.0, 1.2), CFrame.new(at + Vector3.new(w / 2 + 0.2, FLOOR_TOP + 3.2, 0.5)), rgb(80, 150, 62), SP, BALL)
	end
	local function hedgeFill(parent, p0, p1, accent)
		local f, len = segFrame(p0, p1)
		-- тело куста: длинный блок в траве, поверх — клубки листвы
		part(parent, "Hedge", Vector3.new(len - 2.4, 4.6, 3.0), f * CFrame.new(len / 2, FLOOR_TOP + 2.3, 0), rgb(76, 156, 58), Enum.Material.Grass)
		local step = 3.2
		local n = math.floor((len - 2.4) / step)
		local x0 = (len - (n - 1) * step) / 2
		for i = 0, n - 1 do
			local x = x0 + i * step
			local k = i % 3
			part(parent, "Clump", Vector3.new(3.8, 2.6, 3.6), f * CFrame.new(x, FLOOR_TOP + 4.9 + (k == 1 and 0.3 or 0), (k - 1) * 0.35), (k == 1) and rgb(98, 176, 72) or rgb(84, 164, 62), Enum.Material.Grass, BALL)
			if i % 4 == 2 then
				part(parent, "Bloom", Vector3.new(1.1, 1.1, 1.1), f * CFrame.new(x + 0.6, FLOOR_TOP + 5.9, -1.4), accent, SP, BALL)
				part(parent, "Bloom", Vector3.new(0.9, 0.9, 0.9), f * CFrame.new(x - 1.0, FLOOR_TOP + 5.4, -1.6), rgb(255, 255, 255), SP, BALL)
			end
		end
	end

	----------------------------------------------------------------
	-- E · КРЕПОСТЬ
	----------------------------------------------------------------
	local function castlePost(parent, at, _accent, big)
		local d = big and 6.2 or 5.2
		local H = big and 13 or 11.5
		part(parent, "Tower", Vector3.new(H, d, d), CFrame.new(at + Vector3.new(0, FLOOR_TOP + H / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(150, 144, 138), SLATE, CYL)
		part(parent, "Ring", Vector3.new(1.0, d + 1.2, d + 1.2), CFrame.new(at + Vector3.new(0, FLOOR_TOP + H - 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(170, 164, 156), SLATE, CYL)
		-- зубцы по кругу
		for k = 0, 5 do
			local a = k * math.pi / 3
			part(parent, "Merlon", Vector3.new(1.6, 1.8, 1.6), CFrame.new(at + Vector3.new(math.cos(a) * (d / 2 + 0.2), FLOOR_TOP + H + 1.1, math.sin(a) * (d / 2 + 0.2))) * CFrame.Angles(0, -a, 0), rgb(150, 144, 138), SLATE)
		end
		if big then
			-- флаг на башне
			part(parent, "Pole", Vector3.new(0.4, 6, 0.4), CFrame.new(at + Vector3.new(0, FLOOR_TOP + H + 4, 0)), rgb(60, 52, 48), SP)
			part(parent, "Flag", Vector3.new(4.0, 2.4, 0.2), CFrame.new(at + Vector3.new(2.0, FLOOR_TOP + H + 5.8, 0)), rgb(232, 44, 44), Enum.Material.Fabric)
		end
		-- окно-бойница
		part(parent, "Slit", Vector3.new(0.6, 2.4, 0.4), CFrame.new(at + Vector3.new(0, FLOOR_TOP + H * 0.6, -d / 2 - 0.1)), rgb(20, 18, 24), SP)
	end
	local function castleFill(parent, p0, p1)
		local f, len = segFrame(p0, p1)
		local H = 9
		part(parent, "Wall", Vector3.new(len - 3.6, H, 2.4), f * CFrame.new(len / 2, FLOOR_TOP + H / 2, 0), rgb(146, 140, 134), SLATE)
		-- ряды швов: тонкие тёмные полосы и вертикальные стыки со сдвигом
		for r = 1, 4 do
			local y = FLOOR_TOP + r * (H / 5)
			part(parent, "Seam", Vector3.new(len - 3.8, 0.22, 2.5), f * CFrame.new(len / 2, y, 0), rgb(96, 92, 88), SLATE)
			local blk = 4.5
			local off = (r % 2 == 0) and blk / 2 or 0
			local x = 3.0 + off
			while x < len - 3.0 do
				part(parent, "Joint", Vector3.new(0.22, H / 5 - 0.3, 2.5), f * CFrame.new(x, y - H / 10, 0), rgb(96, 92, 88), SLATE)
				x = x + blk
			end
		end
		-- зубцы по верху
		local step = 4.0
		local n = math.floor((len - 3.6) / step)
		local x0 = (len - (n - 1) * step) / 2
		for i = 0, n - 1 do
			local x = x0 + i * step
			part(parent, "Merlon", Vector3.new(2.2, 1.8, 2.6), f * CFrame.new(x, FLOOR_TOP + H + 0.9, 0), rgb(150, 144, 138), SLATE)
		end
		-- факел посередине пролёта с наружной стороны
		local mid = len / 2
		part(parent, "Bracket", Vector3.new(0.5, 0.5, 1.6), f * CFrame.new(mid, FLOOR_TOP + 6.2, -1.9), rgb(60, 56, 64), METAL)
		part(parent, "Torch", Vector3.new(0.6, 2.4, 0.6), f * CFrame.new(mid, FLOOR_TOP + 7.0, -2.6) * CFrame.Angles(math.rad(-16), 0, 0), rgb(90, 64, 40), WP)
		part(parent, "Flame", Vector3.new(1.3, 1.8, 1.3), f * CFrame.new(mid, FLOOR_TOP + 8.6, -3.0), rgb(255, 160, 40), NE, BALL)
		part(parent, "Flame", Vector3.new(0.7, 1.0, 0.7), f * CFrame.new(mid, FLOOR_TOP + 9.5, -3.0), rgb(255, 230, 120), NE, BALL)
	end

	local STYLES = {
		{ id = "picket", post = picketPost, fill = picketFill, ru = "A · Штакетник" },
		{ id = "stone", post = stonePost, fill = stoneFill, ru = "B · Камень и ковка" },
		{ id = "candy", post = candyPost, fill = candyFill, ru = "C · Мармелад" },
		{ id = "hedge", post = hedgePost, fill = hedgeFill, ru = "D · Живая изгородь" },
		{ id = "castle", post = castlePost, fill = castleFill, ru = "E · Крепость" },
	}
	local GLASS_STYLE = { id = "glass", post = glassPost, fill = glassFill, ru = "0 · Стекло (сейчас)" }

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

	----------------------------------------------------------------
	-- ПЛОЩАДКА ОБРАЗЦОВ: шесть углов в ряд — стекло и пять новых
	----------------------------------------------------------------
	local tb = workspace.Testbed
	local old = tb:FindFirstChild("WALL_STYLES"); if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "WALL_STYLES"; root.Parent = tb
	local Z = -7300
	local SAMPLES = { GLASS_STYLE }
	for _, st in ipairs(STYLES) do SAMPLES[#SAMPLES + 1] = st end
	local PITCH = 84
	local total = #SAMPLES * PITCH
	local floor = Instance.new("Part")
	floor.Name = "Floor"; floor.Anchored = true; floor.Size = Vector3.new(total + 40, 1, 120)
	floor.Position = Vector3.new(0, 0.5, Z); floor.Color = Color3.fromRGB(60, 66, 80); floor.Material = Enum.Material.Slate; floor.Parent = root
	-- пол огорода под каждым углом: серая плита, как в живом огороде (низ ограды на y = 2)
	local function label(x, text)
		local tag = Instance.new("Part"); tag.Anchored = true; tag.CanCollide = false
		tag.Size = Vector3.new(60, 1.2, 12); tag.Color = Color3.fromRGB(20, 24, 32); tag.Material = Enum.Material.SmoothPlastic
		tag.Position = Vector3.new(x + 18, 1.2, Z + 36); tag.Parent = root
		local gui = Instance.new("SurfaceGui"); gui.Face = Enum.NormalId.Top; gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(12 * 8, 60 * 8); gui.Parent = tag
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromOffset(60 * 8, 12 * 8); t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromScale(0.5, 0.5); t.Rotation = 90; t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne; t.TextScaled = true; t.TextColor3 = Color3.fromRGB(240, 240, 248); t.Text = text; t.Parent = gui
		local s = Instance.new("UIStroke"); s.Thickness = 6; s.Color = Color3.fromRGB(10, 10, 14); s.Parent = t
	end
	local accent = rgb(96, 205, 255)
	for i, st in ipairs(SAMPLES) do
		local cx = -total / 2 + (i - 1) * PITCH + 20
		local cz = Z + 20
		local f = Instance.new("Folder"); f.Name = st.id; f.Parent = root
		local slab = Instance.new("Part")
		slab.Name = "Slab"; slab.Anchored = true; slab.Size = Vector3.new(48, 2, 42)
		slab.Position = Vector3.new(cx + 18, 1, cz - 15); slab.Color = Color3.fromRGB(150, 150, 156); slab.Material = Enum.Material.SmoothPlastic; slab.Parent = f
		local function P(x, z) return Vector3.new(x, 0, z) end
		-- угол: столб с фонарём, пролёт вдоль X к зрителю лицом (+Z) и пролёт вдоль Z лицом в +X
		st.post(f, P(cx, cz), accent, true)
		st.post(f, P(cx + 36, cz), accent, false)
		st.post(f, P(cx, cz - 30), accent, false)
		st.fill(f, P(cx + 36, cz), P(cx, cz), accent)
		st.fill(f, P(cx, cz - 30), P(cx, cz), accent)
		label(cx, st.ru)
		local n = 0
		for _, d in ipairs(f:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
		out[#out + 1] = ("образец %s: %d деталей"):format(st.id, n)
	end
	return table.concat(out, "\n")
end
