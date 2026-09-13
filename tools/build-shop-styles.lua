--!nonstrict
-- Площадка выбора лавок: Testbed.SHOP_STYLES (Z −7000). Три ряда — три
-- стиля прилавка, в каждом ряду все шесть лавок площади с их именами,
-- цветами и кругом на подходе, расстановка как на площади (шаг 55).
-- Владелец: «переделай магазинчики и точно так же на платформе предложи».
--
--   1  КИОСК       — язык огородов: тёмные стойки со светлыми колпаками,
--                    неоновая лента по крыше, стекло с косым бликом,
--                    вывеска-плита с иконкой, товар на прилавке
--   2  ШАТЁР       — ярмарка: полосатый навес на центральном шесте,
--                    прилавок из бочек и ящиков, гирлянда фонариков,
--                    подвесная деревянная вывеска, флажок с иконкой
--   3  АВТОМАТ     — аркадный шкаф: корпус в цвет лавки, огромный экран
--                    с названием и иконкой, неоновые рёбра, лоток выдачи,
--                    бегущая строка сверху
--
-- Запуск: скопировать ОДНИМ файлом в src/shared/ShopStyleTool.luau, дать
-- Rojo секунды две, в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.ShopStyleTool:Clone(); c.Parent = workspace; require(c)(); c:Destroy()
-- после — файл удалить (файл, не папку). Смотреть со стороны большего Z.
return function()
	local RS = game:GetService("ReplicatedStorage")
	local ShopList = require(RS.Shared.Shops)
	local Icons = require(RS.Shared.Icons)

	local INK = Color3.fromRGB(18, 22, 30)
	local POST = Color3.fromRGB(40, 44, 56)
	local CAP = Color3.fromRGB(236, 230, 214)
	local WOOD = Color3.fromRGB(112, 78, 50)
	local WOOD_D = Color3.fromRGB(88, 60, 38)
	local CREAM = Color3.fromRGB(244, 238, 222)
	local GLASS = Color3.fromRGB(190, 226, 250)
	local STEEL = Color3.fromRGB(196, 202, 214)
	local SKIN = Color3.fromRGB(238, 200, 158)
	local CLOTH = Color3.fromRGB(58, 62, 78)

	local function part(parent, size, cf, color, material, shape)
		local p = Instance.new("Part")
		p.Size = size
		p.CFrame = cf
		p.Color = color or CREAM
		p.Material = material or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if shape then p.Shape = shape end
		p.Parent = parent
		return p
	end
	local function neon(parent, size, cf, color)
		return part(parent, size, cf, color, Enum.Material.Neon)
	end
	local function lighten(c, k) return c:Lerp(Color3.new(1, 1, 1), k) end
	local function darken(c, k) return c:Lerp(INK, k) end

	-- вывеска: SurfaceGui с названием, подзаголовком и иконкой (картинка
	-- из Icons или смайлик)
	local function sign(board, title, sub, accent, glyph, opts)
		opts = opts or {}
		local gui = Instance.new("SurfaceGui")
		-- рамы прилавков не повёрнуты, зритель стоит на +Z, а +Z детали — её Back
		gui.Face = opts.face or Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 26
		gui.LightInfluence = opts.lit or 0
		gui.Parent = board
		local iconW = glyph and 0.22 or 0
		if glyph then
			local icon = Icons.get(glyph)
			local well = Instance.new("Frame")
			well.Size = UDim2.fromScale(iconW, 0.8); well.Position = UDim2.fromScale(0.03, 0.1)
			well.BackgroundColor3 = Color3.fromRGB(20, 25, 36); well.BorderSizePixel = 0; well.Parent = gui
			local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = INK; st.Parent = well
			local ar = Instance.new("UIAspectRatioConstraint"); ar.AspectRatio = 1; ar.Parent = well
			if icon then
				local img = Instance.new("ImageLabel"); img.Size = UDim2.fromScale(0.8, 0.8); img.Position = UDim2.fromScale(0.1, 0.1)
				img.BackgroundTransparency = 1; img.Image = icon.id; img.ImageColor3 = icon.color; img.ScaleType = Enum.ScaleType.Fit; img.Parent = well
			else
				local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true
				t.Font = Enum.Font.SourceSansBold; t.Text = glyph; t.TextColor3 = Color3.new(1, 1, 1); t.Parent = well
			end
		end
		local x0 = glyph and 0.28 or 0.04
		local t = Instance.new("TextLabel")
		t.Size, t.Position = UDim2.fromScale(0.96 - x0, sub and 0.54 or 0.8), UDim2.fromScale(x0, sub and 0.06 or 0.1)
		t.BackgroundTransparency, t.TextScaled = 1, true
		t.Font, t.TextColor3, t.Text = Enum.Font.FredokaOne, opts.titleColor or Color3.new(1, 1, 1), title
		t.TextXAlignment = glyph and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
		t.Parent = gui
		local st = Instance.new("UIStroke"); st.Thickness = 4; st.Color = INK; st.Parent = t
		if sub then
			local s = Instance.new("TextLabel")
			s.Size, s.Position = UDim2.fromScale(0.96 - x0, 0.3), UDim2.fromScale(x0, 0.62)
			s.BackgroundTransparency, s.TextScaled = 1, true
			s.Font, s.TextColor3, s.Text = Enum.Font.FredokaOne, opts.subColor or accent, sub
			s.TextXAlignment = t.TextXAlignment
			s.Parent = gui
			local st2 = Instance.new("UIStroke"); st2.Thickness = 3; st2.Color = INK; st2.Parent = s
		end
	end

	-- продавец: блочный человечек без Humanoid, как на площади
	local function keeper(parent, base, accent)
		part(parent, Vector3.new(2.6, 3.0, 1.6), base * CFrame.new(0, 1.5, 0), CLOTH, Enum.Material.Fabric)
		part(parent, Vector3.new(2.8, 0.9, 1.8), base * CFrame.new(0, 3.2, 0), accent)
		part(parent, Vector3.new(1.9, 1.9, 1.9), base * CFrame.new(0, 4.6, 0), SKIN)
		part(parent, Vector3.new(2.1, 0.7, 2.1), base * CFrame.new(0, 5.6, 0), accent)
		part(parent, Vector3.new(2.1, 0.28, 1.0), base * CFrame.new(0, 5.3, -1.1), accent)
		for side = -1, 1, 2 do
			part(parent, Vector3.new(0.42, 0.42, 0.42), base * CFrame.new(side * 0.45, 4.75, -0.98), Color3.fromRGB(24, 26, 34))
			part(parent, Vector3.new(0.8, 2.4, 0.8), base * CFrame.new(side * 1.75, 1.9, -0.2) * CFrame.Angles(math.rad(-24), 0, 0), SKIN)
		end
	end

	-- светящийся круг на подходе, как на площади (13 студов перед прилавком)
	local function zone(parent, cf, accent)
		local ringCF = cf * CFrame.new(0, 0.12, 13) * CFrame.Angles(0, 0, math.rad(90))
		for i, layer in ipairs({
			{ d = 18, t = 0.22, c = accent, a = 0.35 }, { d = 16.4, t = 0.26, c = Color3.new(1, 1, 1), a = 0.62 }, { d = 13, t = 0.30, c = accent, a = 0.5 },
		}) do
			local disc = neon(parent, Vector3.new(layer.t, layer.d, layer.d), ringCF * CFrame.new(i * 0.05, 0, 0), layer.c)
			disc.Shape = Enum.PartType.Cylinder
			disc.Transparency = layer.a
		end
	end

	-- товар на прилавке: по три предмета на лавку, узнаётся с подхода
	local function props(parent, cf, id, accent)
		local y = cf
		if id == "bat" then
			for i = -1, 1 do
				part(parent, Vector3.new(0.7, 6, 0.7), y * CFrame.new(i * 2.2, 3, 0) * CFrame.Angles(0, 0, math.rad(12 * i)), i == 0 and Color3.fromRGB(230, 190, 90) or WOOD, Enum.Material.Wood, Enum.PartType.Cylinder)
			end
		elseif id == "market" then
			for i = -1, 1 do
				part(parent, Vector3.new(3, 1.6, 3), y * CFrame.new(i * 3.4, 0.8, 0), WOOD_D, Enum.Material.WoodPlanks)
				for k = 1, 4 do
					local a = k * math.pi / 2
					part(parent, Vector3.new(1.1, 1.1, 1.1), y * CFrame.new(i * 3.4 + math.cos(a) * 0.7, 1.9, math.sin(a) * 0.7),
						({ Color3.fromRGB(230, 60, 60), Color3.fromRGB(250, 190, 40), Color3.fromRGB(120, 200, 80) })[(i + 2)], nil, Enum.PartType.Ball)
				end
			end
		elseif id == "upgrades" then
			part(parent, Vector3.new(3.2, 3.2, 2.2), y * CFrame.new(-2.6, 1.6, 0), Color3.fromRGB(196, 150, 96), Enum.Material.Fabric)
			part(parent, Vector3.new(1.4, 0.6, 1.4), y * CFrame.new(-2.6, 3.4, 0), WOOD_D)
			part(parent, Vector3.new(2.8, 2.4, 2.8), y * CFrame.new(1.8, 1.2, 0), WOOD, Enum.Material.WoodPlanks)
			part(parent, Vector3.new(3.0, 0.4, 3.0), y * CFrame.new(1.8, 2.6, 0), WOOD_D, Enum.Material.WoodPlanks)
		elseif id == "trails" then
			for i = 0, 7 do
				local a = i / 7 * math.pi
				neon(parent, Vector3.new(1.2, 0.5, 0.5), y * CFrame.new(math.cos(a) * 4 - 0, 1.2 + math.sin(a) * 2.6, 0) * CFrame.Angles(0, 0, a + math.pi / 2), lighten(accent, i / 10))
			end
		elseif id == "bikes" then
			local wheel = part(parent, Vector3.new(0.6, 4.2, 4.2), y * CFrame.new(0, 2.2, 0), Color3.fromRGB(34, 34, 40), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			part(parent, Vector3.new(0.7, 3.2, 3.2), y * CFrame.new(0, 2.2, 0), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder)
			part(parent, Vector3.new(0.8, 0.8, 0.8), y * CFrame.new(0, 2.2, 0), accent, nil, Enum.PartType.Cylinder)
			for i = 0, 5 do
				part(parent, Vector3.new(0.2, 3.0, 0.2), y * CFrame.new(0, 2.2, 0) * CFrame.Angles(i * math.pi / 6, 0, 0), STEEL, Enum.Material.Metal)
			end
		elseif id == "gear" then
			part(parent, Vector3.new(2.4, 3.2, 0.6), y * CFrame.new(-2.2, 1.6, 0), accent)
			neon(parent, Vector3.new(0.9, 2.6, 0.7), y * CFrame.new(1.4, 1.5, 0) * CFrame.Angles(0, 0, math.rad(-18)), Color3.fromRGB(250, 220, 60))
			neon(parent, Vector3.new(0.9, 1.6, 0.7), y * CFrame.new(2.1, 2.9, 0) * CFrame.Angles(0, 0, math.rad(20)), Color3.fromRGB(250, 220, 60))
		end
	end

	----------------------------------------------------------------
	-- 1. КИОСК
	----------------------------------------------------------------
	local function kiosk(parent, spec, cf)
		local a = spec.accent
		part(parent, Vector3.new(30, 1.2, 14), cf * CFrame.new(0, 0.6, 0), POST)                           -- плинтус
		part(parent, Vector3.new(30, 0.3, 14), cf * CFrame.new(0, 1.35, 0), lighten(POST, 0.2))
		-- тумба прилавка: цвет лавки, светлая кромка сверху, тёмная фаска снизу
		part(parent, Vector3.new(26, 5.2, 8), cf * CFrame.new(0, 3.8, 2), a)
		part(parent, Vector3.new(26, 0.5, 8), cf * CFrame.new(0, 6.15, 2), lighten(a, 0.45))
		part(parent, Vector3.new(26, 0.7, 8.02), cf * CFrame.new(0, 1.55, 2), darken(a, 0.45))
		part(parent, Vector3.new(27, 0.6, 9), cf * CFrame.new(0, 6.6, 2), CAP)                            -- столешница
		-- стойки с колпаками по углам, как у огорода
		for _, dx in ipairs({ -13.5, 13.5 }) do
			for _, dz in ipairs({ -5.5, 5.5 }) do
				part(parent, Vector3.new(1.4, 15, 1.4), cf * CFrame.new(dx, 8.7, dz), POST)
				part(parent, Vector3.new(1.9, 0.9, 1.9), cf * CFrame.new(dx, 16.5, dz), CAP)
				neon(parent, Vector3.new(1.5, 0.25, 1.5), cf * CFrame.new(dx, 17.05, dz), lighten(a, 0.3))
			end
		end
		-- задняя стенка со стеклом и косым бликом
		part(parent, Vector3.new(27, 10, 0.6), cf * CFrame.new(0, 11.2, -5.5), darken(a, 0.55))
		local glass = part(parent, Vector3.new(24, 7.5, 0.4), cf * CFrame.new(0, 11.2, -5.0), GLASS, Enum.Material.Glass)
		glass.Transparency = 0.45
		local glint = part(parent, Vector3.new(6, 9, 0.2), cf * CFrame.new(-6, 11.2, -4.7) * CFrame.Angles(0, 0, math.rad(22)), Color3.new(1, 1, 1))
		glint.Transparency = 0.7
		-- крыша с неоновой лентой по кромке
		part(parent, Vector3.new(30, 1.4, 14), cf * CFrame.new(0, 17.2, 0), darken(a, 0.35))
		neon(parent, Vector3.new(30.4, 0.5, 0.5), cf * CFrame.new(0, 17.2, 7.2), a)
		neon(parent, Vector3.new(0.5, 0.5, 14), cf * CFrame.new(15.2, 17.2, 0), a)
		neon(parent, Vector3.new(0.5, 0.5, 14), cf * CFrame.new(-15.2, 17.2, 0), a)
		-- вывеска-плита над крышей с иконкой
		local board = part(parent, Vector3.new(26, 6.2, 1.2), cf * CFrame.new(0, 21.4, 2), INK)
		part(parent, Vector3.new(27.2, 7.4, 0.8), cf * CFrame.new(0, 21.4, 1.6), a)
		sign(board, spec.title, spec.sub, a, spec.glyph)
		props(parent, cf * CFrame.new(0, 6.9, 2), spec.id, a)
		-- продавец на приступке: за прилавком в 6.6 без неё видна одна кепка
		part(parent, Vector3.new(4, 2.4, 3), cf * CFrame.new(0, 2.7, -3.2), POST)
		keeper(parent, cf * CFrame.new(0, 3.9, -3.2), a)
		zone(parent, cf, a)
	end

	----------------------------------------------------------------
	-- 2. ШАТЁР
	----------------------------------------------------------------
	local function tent(parent, spec, cf)
		local a = spec.accent
		part(parent, Vector3.new(30, 1.0, 16), cf * CFrame.new(0, 0.5, 0), Color3.fromRGB(150, 140, 122), Enum.Material.WoodPlanks)   -- настил
		-- центральный шест и навес из восьми клиньев, полосы через один
		part(parent, Vector3.new(1.2, 26, 1.2), cf * CFrame.new(0, 13, -1), WOOD_D, Enum.Material.Wood)
		part(parent, Vector3.new(2, 2, 2), cf * CFrame.new(0, 26.6, -1), a, nil, Enum.PartType.Ball)
		for i = 0, 11 do
			local ang = i / 12 * math.pi * 2
			local c = i % 2 == 0 and a or CREAM
			part(parent, Vector3.new(13, 0.5, 5.0), cf * CFrame.new(0, 19, -1) * CFrame.Angles(0, ang, 0) * CFrame.new(6.9, 0, 0) * CFrame.Angles(0, 0, math.rad(-24)), c, Enum.Material.Fabric)
			-- фестон по краю
			part(parent, Vector3.new(1.6, 1.4, 4.8), cf * CFrame.new(0, 19, -1) * CFrame.Angles(0, ang, 0) * CFrame.new(13.1, -2.9, 0), c, Enum.Material.Fabric)
		end
		-- гирлянда фонариков по кромке
		for i = 0, 15 do
			local ang = i / 16 * math.pi * 2
			neon(parent, Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(0, 15.4, -1) * CFrame.Angles(0, ang, 0) * CFrame.new(13.3, 0, 0), i % 2 == 0 and Color3.fromRGB(255, 226, 120) or lighten(a, 0.4), nil, Enum.PartType.Ball)
		end
		-- прилавок из бочек и ящиков полукругом
		for i = -2, 2 do
			local ang = i * math.rad(28)
			local pos = cf * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, 6.5)
			if i % 2 == 0 then
				part(parent, Vector3.new(3.6, 3.4, 3.6), pos * CFrame.new(0, 2.7, 0) * CFrame.Angles(0, 0, math.rad(90)), WOOD, Enum.Material.Wood, Enum.PartType.Cylinder)
				part(parent, Vector3.new(0.4, 3.7, 3.7), pos * CFrame.new(0, 2.7, 0) * CFrame.Angles(0, 0, math.rad(90)), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder)
			else
				part(parent, Vector3.new(3.4, 3.0, 3.4), pos * CFrame.new(0, 2.5, 0), WOOD_D, Enum.Material.WoodPlanks)
			end
		end
		part(parent, Vector3.new(16, 0.6, 3.4), cf * CFrame.new(0, 4.9, 6.3), WOOD, Enum.Material.Wood)        -- доска-прилавок
		-- подвесная вывеска на цепях под навесом
		for _, dx in ipairs({ -7, 7 }) do
			part(parent, Vector3.new(0.3, 3.4, 0.3), cf * CFrame.new(dx, 14.6, 5.2), STEEL, Enum.Material.Metal)
		end
		local board = part(parent, Vector3.new(18, 4.6, 0.8), cf * CFrame.new(0, 10.8, 5.2), WOOD, Enum.Material.Wood)
		part(parent, Vector3.new(19, 5.6, 0.5), cf * CFrame.new(0, 10.8, 4.9), WOOD_D, Enum.Material.Wood)
		sign(board, spec.title, spec.sub, lighten(a, 0.2), spec.glyph)
		-- флажок
		local flag = part(parent, Vector3.new(4.2, 2.4, 0.3), cf * CFrame.new(2.2, 25.2, -1), a, Enum.Material.Fabric)
		sign(flag, "", nil, a, spec.glyph)
		props(parent, cf * CFrame.new(0, 5.2, 6.3), spec.id, a)
		keeper(parent, cf * CFrame.new(0, 1.0, 1.2), a)
		zone(parent, cf, a)
	end

	----------------------------------------------------------------
	-- 3. АВТОМАТ
	----------------------------------------------------------------
	local function cabinet(parent, spec, cf)
		local a = spec.accent
		part(parent, Vector3.new(30, 1.2, 14), cf * CFrame.new(0, 0.6, 0), POST)
		-- корпус: широкий низ, экран под наклоном
		part(parent, Vector3.new(22, 9, 9), cf * CFrame.new(0, 5.7, -1), a)
		part(parent, Vector3.new(22, 0.5, 9), cf * CFrame.new(0, 10.4, -1), lighten(a, 0.45))
		part(parent, Vector3.new(22, 0.8, 9.02), cf * CFrame.new(0, 1.6, -1), darken(a, 0.45))
		part(parent, Vector3.new(22, 12, 8), cf * CFrame.new(0, 16.3, -1.5), darken(a, 0.15))
		part(parent, Vector3.new(22, 0.5, 8), cf * CFrame.new(0, 22.5, -1.5), lighten(a, 0.45))
		-- неоновые рёбра
		for _, dx in ipairs({ -11.2, 11.2 }) do
			neon(parent, Vector3.new(0.5, 21, 0.5), cf * CFrame.new(dx, 12, 3), lighten(a, 0.3))
		end
		neon(parent, Vector3.new(22.6, 0.5, 0.5), cf * CFrame.new(0, 22.75, 2.6), lighten(a, 0.3))
		-- экран
		local screen = part(parent, Vector3.new(19, 9.5, 0.6), cf * CFrame.new(0, 16.3, 2.6) * CFrame.Angles(math.rad(-8), 0, 0), Color3.fromRGB(14, 16, 24))
		sign(screen, spec.title, spec.sub, a, spec.glyph, { titleColor = lighten(a, 0.55), subColor = Color3.new(1, 1, 1) })
		local glow = neon(parent, Vector3.new(19.6, 10.1, 0.3), cf * CFrame.new(0, 16.3, 2.45) * CFrame.Angles(math.rad(-8), 0, 0), a)
		glow.Transparency = 0.6
		-- бегущая строка сверху
		local marquee = part(parent, Vector3.new(22, 3.2, 1.0), cf * CFrame.new(0, 24.4, 2.4), INK)
		sign(marquee, spec.sub:upper(), nil, a, nil, { titleColor = a })
		-- панель с кнопками и лоток выдачи
		part(parent, Vector3.new(19, 3.4, 2.2), cf * CFrame.new(0, 9.2, 4.2) * CFrame.Angles(math.rad(-30), 0, 0), darken(a, 0.5))
		for i = -2, 2 do
			neon(parent, Vector3.new(1.6, 0.7, 1.6), cf * CFrame.new(i * 3.2, 9.9, 4.6) * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
				({ Color3.fromRGB(230, 60, 60), Color3.fromRGB(250, 190, 40), Color3.fromRGB(120, 200, 80), Color3.fromRGB(86, 210, 250), Color3.fromRGB(226, 86, 226) })[i + 3], Enum.PartType.Cylinder)
		end
		part(parent, Vector3.new(9, 3.2, 1.2), cf * CFrame.new(0, 4.2, 3.6), INK)                                  -- лоток
		part(parent, Vector3.new(8, 0.4, 2.4), cf * CFrame.new(0, 2.8, 4.2), STEEL, Enum.Material.Metal)
		props(parent, cf * CFrame.new(0, 3.0, 4.2), spec.id, a)
		-- робот-продавец на крыше вместо человечка
		part(parent, Vector3.new(2.6, 2.2, 2.4), cf * CFrame.new(-7.5, 24.4, -2.5), STEEL, Enum.Material.Metal)
		neon(parent, Vector3.new(1.8, 0.5, 0.3), cf * CFrame.new(-7.5, 24.6, -1.25), a)
		part(parent, Vector3.new(0.3, 1.4, 0.3), cf * CFrame.new(-7.5, 26.2, -2.5), STEEL, Enum.Material.Metal)
		neon(parent, Vector3.new(0.6, 0.6, 0.6), cf * CFrame.new(-7.5, 27.1, -2.5), a, Enum.PartType.Ball)
		zone(parent, cf, a)
	end

	----------------------------------------------------------------
	-- площадка
	----------------------------------------------------------------
	local tb = workspace:FindFirstChild("Testbed") or workspace
	local old = tb:FindFirstChild("SHOP_STYLES"); if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "SHOP_STYLES"; root.Parent = tb
	local rows = { { "1 · Киоск", kiosk }, { "2 · Шатёр", tent }, { "3 · Автомат", cabinet } }
	local Z0 = -7000
	for r, row in ipairs(rows) do
		local z = Z0 - (r - 1) * 110
		local floor = Instance.new("Part")
		floor.Name = "Floor" .. r; floor.Anchored = true; floor.Size = Vector3.new(400, 1, 70)
		floor.Position = Vector3.new(0, 0.5, z + 8); floor.Color = Color3.fromRGB(196, 190, 176); floor.Material = Enum.Material.Concrete; floor.Parent = root
		local rf = Instance.new("Folder"); rf.Name = ("Row%d_%s"):format(r, row[2] == kiosk and "kiosk" or row[2] == tent and "tent" or "cabinet"); rf.Parent = root
		for _, spec in ipairs(ShopList.stands) do
			local m = Instance.new("Model"); m.Name = spec.id; m.Parent = rf
			-- лицом к большему Z: прилавок смотрит на зрителя
			row[2](m, spec, CFrame.new(spec.x, 1, z))
		end
		-- подпись ряда
		local tag = Instance.new("Part"); tag.Anchored = true; tag.CanCollide = false
		tag.Size = Vector3.new(60, 6, 0.6); tag.Color = INK; tag.Material = Enum.Material.SmoothPlastic
		tag.CFrame = CFrame.new(-230, 4, z + 10); tag.Parent = root
		local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Back; sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		sg.CanvasSize = Vector2.new(1200, 120); sg.LightInfluence = 0; sg.Parent = tag
		local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.fromScale(1, 1); lbl.BackgroundTransparency = 1; lbl.TextScaled = true
		lbl.Font = Enum.Font.FredokaOne; lbl.TextColor3 = Color3.new(1, 1, 1); lbl.Text = row[1]; lbl.Parent = sg
		local s = Instance.new("UIStroke"); s.Thickness = 3; s.Color = INK; s.Parent = lbl
	end
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	print(("[ShopStyles] SHOP_STYLES built, %d parts"):format(n))
end
