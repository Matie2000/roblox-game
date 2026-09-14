--!nocheck
-- ЩИТЫ С ДЕТСКИМИ СТИЛЯМИ МЕНЮ: Testbed.MENU_KIDS (Z −6700, между
-- MENU_STYLES и SHOP_STYLES). Владелец (сентябрь 2026): «предложи, как
-- будет выглядеть менюшка: более детский вариант — не как сделано,
-- а дизайн: цвета, формы. Формат меня устраивает, менять только дизайн».
--
-- ФОРМАТ ТОТ ЖЕ, что в живом HUD: две книги (MENU слева, GARDEN справа),
-- корешок-иконка у края, закладки-иконки над обложкой, крестик на
-- обложке, страница с шапкой в цвет книги. Меняются ЦВЕТА И ФОРМЫ:
-- три стиля в трёх колонках, в каждой два щита — сверху MENU на витрине
-- SHOP, снизу GARDEN на GROWING (в каждом видно и корешок второй книги,
-- и весь HUD: таймер, счётчики, замок, хотбар).
--
--   A · МАРМЕЛАД — светлые кремовые страницы, леденцовые цвета, всё
--       круглое до таблетки, глянцевый блик сверху, закладки — пузыри,
--       чернильно-синяя обводка вместо чёрной. Fredoka One.
--   B · КОМИКС — стикеры: белая кайма плюс шоколадная обводка, жёсткая
--       тень со сдвигом, закладки чуть повёрнуты, звезда NEW!, шрифт
--       Luckiest Guy, оранжевая MENU и лаймовая GARDEN.
--   C · ОГОРОД — крашеные дощатые обложки (синяя и зелёная), травяная
--       бахрома понизу, солнце в углу, закладки — деревянные бирки на
--       гвоздиках, тёплые кремовые страницы, коричневая обводка.
--
-- Щит 96×54 студа, SurfaceGui на холсте 1920×1080 — ровно экран, UIScale
-- 1.35 от базы 1422×800, как в игре на 1080p. Миниатюры в гнёздах —
-- НАСТОЯЩИЕ модели перед щитом (вьюпорт в SurfaceGui в Edit не рисуется).
-- Кликать нельзя, это только посмотреть.
--
-- Запуск: скопировать ОДНИМ файлом в src/shared/MenuKidsTool.luau, дать
-- Rojo секунды две, в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.MenuKidsTool:Clone(); c.Parent = workspace; require(c)(); c:Destroy()
-- после — файл удалить (файл, не папку). Смотреть со стороны большего Z.
return function()
	local RS = game:GetService("ReplicatedStorage")
	-- require кеширует модуль на сессию: Shops из кеша был без прайс-листа
	-- за Robux. Свежий экземпляр — клоном.
	local function fresh(mod)
		local c = mod:Clone(); c.Parent = workspace
		local m = require(c)
		c:Destroy()
		return m
	end
	local Icons = fresh(RS.Shared.Icons)
	local Seeds = fresh(RS.Shared.Seeds)
	local Plants = fresh(RS.Shared.Plants)
	local ShopList = fresh(RS.Shared.Shops)

	local W, H = 1422, 800
	local SCALE = 1.35
	local WHITE = Color3.new(1, 1, 1)
	local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
	local function lighten(c, k) return c:Lerp(WHITE, k) end
	local function darken(c, k) return c:Lerp(Color3.new(0, 0, 0), k) end

	local function create(className, props, children)
		local inst = Instance.new(className)
		local parent
		for k, v in pairs(props or {}) do
			if k == "Parent" then parent = v else inst[k] = v end
		end
		for _, c in ipairs(children or {}) do c.Parent = inst end
		if parent then inst.Parent = parent end
		return inst
	end
	local function corner(r) return create("UICorner", { CornerRadius = UDim.new(0, r) }) end
	local function stroke(color, th) return create("UIStroke", { Color = color, Thickness = th, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end

	----------------------------------------------------------------
	-- стили
	----------------------------------------------------------------
	-- Цвет гнезда под иконку: иконки набора светлые (под тёмное гнездо),
	-- на белом они пропали бы. В детских стилях гнездо — цветной кружок,
	-- иконка на нём БЕЛАЯ; тон кружка свой у каждой иконки.
	local TONE = {
		timer = rgb(255, 178, 46), speed = rgb(255, 150, 48), money = rgb(64, 196, 96), income = rgb(140, 206, 56),
		shop = rgb(255, 110, 150), index = rgb(72, 160, 250), speedup = rgb(255, 190, 40), daily = rgb(255, 106, 106),
		settings = rgb(140, 152, 176), seed = rgb(124, 200, 72), bag = rgb(236, 150, 60), store = rgb(190, 130, 70),
		plot = rgb(232, 186, 70), lock = rgb(150, 160, 180), bat = rgb(206, 148, 88),
	}
	local STYLES = {
		{
			id = "candy", title = "A · МАРМЕЛАД", font = Enum.Font.FredokaOne, textStroke = 2.6,
			ink = rgb(38, 46, 88), outline = 4, radius = 20, pill = true, wellRound = true,
			page = rgb(255, 251, 240), card = rgb(255, 255, 255), cardAlt = rgb(236, 241, 252),
			text = rgb(52, 60, 104), textDim = rgb(136, 144, 180), onColor = WHITE,
			gloss = 0.5, gradient = true, shadow = 0, sticker = 0,
			second = rgb(255, 255, 255), secondText = rgb(52, 60, 104),
			danger = rgb(255, 92, 108), money = rgb(48, 190, 92), robux = rgb(66, 196, 96),
			speed = rgb(255, 150, 48), growing = rgb(96, 200, 80), hud = rgb(255, 255, 255),
			books = {
				menu = { accent = rgb(78, 166, 255), deep = rgb(46, 122, 240) },
				garden = { accent = rgb(118, 214, 76), deep = rgb(78, 176, 52) },
			},
			tab = "circle", spine = "circle",
		},
		{
			id = "comic", title = "B · КОМИКС", font = Enum.Font.LuckiestGuy, textStroke = 3,
			ink = rgb(64, 34, 24), outline = 4, radius = 14, pill = false, wellRound = false,
			page = rgb(255, 246, 212), card = rgb(255, 255, 255), cardAlt = rgb(255, 236, 190),
			text = rgb(64, 34, 24), textDim = rgb(164, 126, 96), onColor = WHITE,
			gloss = 0.68, gradient = true, shadow = 6, sticker = 4,
			second = rgb(255, 255, 255), secondText = rgb(64, 34, 24),
			danger = rgb(240, 62, 62), money = rgb(64, 190, 92), robux = rgb(72, 204, 96),
			speed = rgb(255, 150, 48), growing = rgb(110, 200, 70), hud = rgb(255, 255, 255),
			books = {
				menu = { accent = rgb(255, 150, 42), deep = rgb(236, 108, 24) },
				garden = { accent = rgb(118, 208, 66), deep = rgb(72, 168, 44) },
			},
			tab = "sticker", spine = "sticker",
		},
		{
			id = "garden", title = "C · ОГОРОД", font = Enum.Font.FredokaOne, textStroke = 2.6,
			ink = rgb(84, 50, 26), outline = 4, radius = 16, pill = true, wellRound = true,
			page = rgb(252, 246, 226), card = rgb(255, 255, 250), cardAlt = rgb(236, 244, 214),
			text = rgb(84, 50, 26), textDim = rgb(160, 132, 100), onColor = rgb(255, 252, 236),
			gloss = 0.62, gradient = true, shadow = 4, sticker = 0,
			second = rgb(236, 206, 150), secondText = rgb(84, 50, 26),
			danger = rgb(228, 78, 66), money = rgb(92, 178, 64), robux = rgb(92, 190, 80),
			speed = rgb(250, 176, 40), growing = rgb(104, 192, 64), hud = rgb(255, 255, 250),
			books = {
				menu = { accent = rgb(84, 172, 240), deep = rgb(48, 130, 210) },
				garden = { accent = rgb(112, 196, 66), deep = rgb(76, 156, 46) },
			},
			tab = "tag", spine = "sign",
		},
	}

	----------------------------------------------------------------
	-- кирпичики, параметризованные стилем
	----------------------------------------------------------------
	-- Блок: обёртка (без фона) → [тень со сдвигом] → [белая кайма стикера]
	-- → лицо с цветом, скруглением, обводкой, градиентом и бликом.
	-- Дети кладутся В ЛИЦО, размер/позиция/порядок — у обёртки.
	local function block(st, props, o)
		o = o or {}
		local color = o.color or st.card
		local radius = o.pill and 999 or (o.radius or st.radius)
		local shadow = o.shadow == false and 0 or (o.shadow or st.shadow)
		local sticker = o.sticker or 0
		props.BackgroundTransparency = 1
		props.BorderSizePixel = 0
		local wrap = create("Frame", props)
		if shadow > 0 then
			create("Frame", { Name = "Shadow", Size = UDim2.new(1, 0, 1, -shadow), Position = UDim2.fromOffset(0, shadow),
				BackgroundColor3 = st.ink, BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 1, Parent = wrap }, { corner(radius + sticker) })
		end
		local faceSize, facePos = UDim2.new(1, 0, 1, -shadow), UDim2.new()
		if sticker > 0 then
			create("Frame", { Name = "Sticker", Size = faceSize, BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2, Parent = wrap },
				{ corner(radius + sticker), stroke(st.ink, st.outline) })
			faceSize = UDim2.new(1, -2 * sticker, 1, -shadow - 2 * sticker)
			facePos = UDim2.fromOffset(sticker, sticker)
		end
		local face = create("Frame", { Name = "Face", Size = faceSize, Position = facePos, BackgroundColor3 = color,
			BorderSizePixel = 0, ZIndex = 3, ClipsDescendants = o.clip == true, Parent = wrap }, { corner(radius) })
		if sticker == 0 and o.outline ~= false then stroke(st.ink, o.outline or st.outline).Parent = face end
		if o.gradient ~= false and st.gradient and o.color then
			create("UIGradient", { Color = ColorSequence.new(lighten(color, 0.14), darken(color, 0.12)), Rotation = 90, Parent = face })
		end
		if o.gloss and st.gloss then
			create("Frame", { Name = "Gloss", Size = UDim2.new(1, -14, 0.4, 0), Position = UDim2.fromOffset(7, 4), BackgroundColor3 = WHITE,
				BackgroundTransparency = st.gloss, BorderSizePixel = 0, Parent = face }, { corner(math.max(6, radius - 6)) })
		end
		return face, wrap
	end

	-- Текст: On = true — белый с обводкой цвета чернил (на цветном);
	-- иначе тёмный без обводки (на светлой странице).
	local function label(st, props)
		local on, max = props.On, props.MaxTextSize
		props.On, props.MaxTextSize = nil, nil
		props.BackgroundTransparency = 1
		props.BorderSizePixel = 0
		props.Font = props.Font or st.font
		props.TextColor3 = props.TextColor3 or (on and st.onColor or st.text)
		props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center
		local l = create("TextLabel", props)
		-- у текста обводка КОНТЕКСТНАЯ (по буквам): Border обводит
		-- прямоугольник самой надписи
		if on then create("UIStroke", { Color = st.ink, Thickness = st.textStroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = l }) end
		if props.TextScaled and max then create("UITextSizeConstraint", { MaxTextSize = max, MinTextSize = 9, Parent = l }) end
		return l
	end

	-- Кнопка трёх (плюс денежных) родов: main — цвет книги, second — белая
	-- с тёмным текстом, danger — красная, money/robux — зелёные.
	local function button(st, props, o)
		local kind = o.kind or "main"
		local color = kind == "danger" and st.danger or kind == "second" and st.second or kind == "money" and st.money
			or kind == "robux" and st.robux or (o.accent or st.books.menu.accent)
		local face, wrap = block(st, props, { color = color, pill = st.pill, gloss = true, sticker = o.sticker, radius = o.radius })
		label(st, { Text = o.text, Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), TextScaled = true,
			MaxTextSize = o.max or 18, On = kind ~= "second", TextColor3 = kind == "second" and st.secondText or nil, Parent = face })
		return face, wrap
	end

	-- Гнездо под иконку: цветной кружок (тон по иконке), иконка белая.
	local function well(st, props, glyph, o)
		o = o or {}
		local tone = o.tone or TONE[glyph] or st.cardAlt
		local face, wrap = block(st, props, { color = tone, pill = st.wellRound, radius = 10, outline = o.outline or 2.5, shadow = false, gloss = o.gloss })
		if glyph then
			local icon = Icons.get(glyph)
			if icon then
				create("ImageLabel", { Name = "Glyph", Image = icon.id, ImageColor3 = o.iconColor or WHITE, BackgroundTransparency = 1,
					ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), Parent = face })
			else
				label(st, { Text = glyph, Font = Enum.Font.SourceSansBold, Size = UDim2.fromScale(1, 1), TextScaled = true,
					MaxTextSize = o.max or 30, On = true, Parent = face })
			end
		end
		return face, wrap
	end

	local function bar(st, props, fill, accent)
		local face = block(st, props, { color = st.cardAlt, pill = true, outline = 2, shadow = false, gradient = false })
		create("Frame", { Name = "Fill", Size = UDim2.fromScale(math.clamp(fill, 0, 1), 1), BackgroundColor3 = accent, BorderSizePixel = 0, Parent = face }, { corner(999) })
		return face
	end

	local function hlist(parent, pad, align, valign)
		return create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, pad or 8),
			HorizontalAlignment = align or Enum.HorizontalAlignment.Center, VerticalAlignment = valign or Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent })
	end
	local function vlist(parent, pad, align)
		return create("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, pad or 8),
			HorizontalAlignment = align or Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Top,
			SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent })
	end
	local function dot(parent, x, y, d, color, alpha, z)
		return create("Frame", { Size = UDim2.fromOffset(d, d), Position = UDim2.fromOffset(x, y), AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = color, BackgroundTransparency = alpha or 0, BorderSizePixel = 0, ZIndex = z or 4, Parent = parent }, { corner(999) })
	end

	----------------------------------------------------------------
	-- модели в гнёздах: перед щитом, по AbsolutePosition гнезда
	----------------------------------------------------------------
	local pending = {}
	local function thumb(w, biome, slot, kind, big)
		table.insert(pending, { well = w, biome = biome, slot = slot, kind = kind, big = big })
	end
	local function trim(model, maxParts)
		local parts = {}
		for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") then table.insert(parts, d) end end
		if #parts <= maxParts then return end
		table.sort(parts, function(a, b) return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z end)
		for i = maxParts + 1, #parts do parts[i]:Destroy() end
	end
	local function placeModels(board, folder)
		local cw, ch = board.Size.X * 20, board.Size.Y * 20
		for _, p in ipairs(pending) do
			local ap, as = p.well.AbsolutePosition, p.well.AbsoluteSize
			if as.X < 4 or as.Y < 4 then continue end
			local info = Seeds.info(p.biome, p.slot)
			if not info then continue end
			local prev = Plants.Common.detail
			Plants.Common.detail = 0.35
			local ok, m = pcall(Plants.build, p.biome, p.kind == "seed" and "seeds" or "plants", p.kind == "seed" and info.seed or info.plant)
			Plants.Common.detail = prev
			if not ok or typeof(m) ~= "Instance" then continue end
			trim(m, p.big and 140 or 44)
			local _, size = m:GetBoundingBox()
			local big = math.max(size.X, size.Y, size.Z)
			local fit = math.min(as.X, as.Y) / 20 * 0.82
			m:ScaleTo(fit / math.max(0.01, big))
			local _, sz = m:GetBoundingBox()
			local lx = -((ap.X + as.X / 2) - cw / 2) / 20
			local ly = -((ap.Y + as.Y / 2) - ch / 2) / 20
			local lz = -(board.Size.Z / 2 + math.max(sz.X, sz.Z) / 2 + 0.3)
			m:PivotTo(board.CFrame * CFrame.new(lx, ly, lz) * CFrame.Angles(0, math.rad(-28), 0))
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanQuery = false; d.CastShadow = false end
			end
			m.Name = ("Thumb_%s_%d_%d"):format(p.kind, p.biome, p.slot)
			m.Parent = folder
		end
		table.clear(pending)
	end

	----------------------------------------------------------------
	-- фон «игры»: небо, земля, аллея, два огорода
	----------------------------------------------------------------
	local function backdrop(root)
		create("Frame", { Name = "Sky", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(120, 190, 250), BorderSizePixel = 0, ZIndex = 0, Parent = root },
			{ create("UIGradient", { Color = ColorSequence.new(rgb(88, 162, 246), rgb(198, 232, 255)), Rotation = 90 }) })
		create("Frame", { Name = "Ground", Size = UDim2.new(1, 0, 0.36, 0), Position = UDim2.fromScale(0, 0.64), BackgroundColor3 = rgb(106, 182, 86), BorderSizePixel = 0, ZIndex = 0, Parent = root },
			{ create("UIGradient", { Color = ColorSequence.new(rgb(122, 200, 96), rgb(84, 150, 70)), Rotation = 90 }) })
		create("Frame", { Size = UDim2.new(0, 260, 0.36, 0), Position = UDim2.new(0.5, -130, 0.64, 0), BackgroundColor3 = rgb(214, 206, 186), BorderSizePixel = 0, ZIndex = 0, Parent = root })
		for _, sx in ipairs({ -1, 1 }) do
			local x = sx < 0 and 90 or W - 90 - 380
			create("Frame", { Size = UDim2.fromOffset(380, 210), Position = UDim2.new(0, x, 0.64, 20), BackgroundColor3 = rgb(150, 210, 240),
				BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 0, Parent = root }, { stroke(rgb(40, 44, 56), 4) })
			create("Frame", { Size = UDim2.fromOffset(340, 120), Position = UDim2.new(0, x + 20, 0.64, 90), BackgroundColor3 = rgb(96, 68, 48), BorderSizePixel = 0, ZIndex = 0, Parent = root })
		end
	end

	----------------------------------------------------------------
	-- HUD: таймер, счётчики, замок, хотбар, корешки
	----------------------------------------------------------------
	local function timerBrick(st, root)
		local face = block(st, { Name = "Timer", Size = UDim2.fromOffset(214, 52), Position = UDim2.new(0.5, 0, 0, 12), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 2, Parent = root },
			{ color = st.hud, pill = st.pill, gradient = false })
		local row = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = face })
		hlist(row, 9)
		well(st, { LayoutOrder = 1, Size = UDim2.fromOffset(36, 36) }, "timer").Parent.Parent = row
		label(st, { Text = "in 4m 33s", LayoutOrder = 2, Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, TextSize = 26, Parent = row })
	end
	local function lockBrick(st, root)
		local face = block(st, { Name = "Lock", Size = UDim2.fromOffset(148, 46), Position = UDim2.new(1, -12, 1, -12), AnchorPoint = Vector2.new(1, 1), ZIndex = 2, Parent = root },
			{ color = st.hud, pill = st.pill, gradient = false })
		local row = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = face })
		hlist(row, 9)
		well(st, { LayoutOrder = 1, Size = UDim2.fromOffset(32, 32) }, "lock").Parent.Parent = row
		label(st, { Text = "1:12", LayoutOrder = 2, Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, TextSize = 26, Parent = row })
	end
	local STATS = {
		{ "speed", "12,021,000", "speed", true },
		{ "money", "$ 1.84M", "money", true },
		{ "income", "+$ 309 /s", "growing", false },
	}
	local function statsBox(st, root)
		local plate = block(st, { Name = "Stats", Size = UDim2.fromOffset(272, 46 * 3 + 24), Position = UDim2.new(0, 12, 1, -12), AnchorPoint = Vector2.new(0, 1), ZIndex = 2, Parent = root },
			{ color = st.page, gradient = false })
		local list = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = plate })
		vlist(list, 6, Enum.HorizontalAlignment.Center)
		create("UIPadding", { PaddingTop = UDim.new(0, 8), Parent = list })
		for i, s in ipairs(STATS) do
			local card = block(st, { LayoutOrder = i, Size = UDim2.fromOffset(272 - 16, 46) }, { color = st.card, pill = st.pill, outline = 2.5, gradient = false, shadow = false })
			card.Parent.Parent = list
			well(st, { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(6, 6) }, s[1]).Parent.Parent = card
			label(st, { Text = s[2], Size = UDim2.new(1, s[4] and -104 or -58, 1, 0), Position = UDim2.fromOffset(48, 0), TextXAlignment = Enum.TextXAlignment.Left,
				TextScaled = true, MaxTextSize = 22, TextColor3 = st[s[3]], Parent = card })
			if s[4] then
				local _, bw = button(st, { Size = UDim2.fromOffset(38, 32), Position = UDim2.new(1, -44, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5) }, { kind = "main", accent = st[s[3]], text = "+", max = 24 })
				bw.Parent = card
			end
		end
	end
	-- хотбар: три занятых слота (бита и два семечка), пустые скрыты, как в игре
	local function hotbar(st, root)
		local row = create("Frame", { Name = "Hotbar", Size = UDim2.fromOffset(400, 70), Position = UDim2.new(0.5, 0, 1, -10), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = root })
		hlist(row, 8)
		local bagBtn = well(st, { LayoutOrder = 0, Size = UDim2.fromOffset(44, 44) }, "bag", { outline = 3 })
		bagBtn.Parent.Parent = row
		for i = 1, 3 do
			local slot = block(st, { LayoutOrder = i, Size = UDim2.fromOffset(64, 64) }, { color = st.card, outline = 3, gradient = false, shadow = false })
			slot.Parent.Parent = row
			local chip = block(st, { Size = UDim2.fromOffset(20, 18), Position = UDim2.fromOffset(4, 4), ZIndex = 5 }, { color = st.ink, pill = true, outline = false, gradient = false, shadow = false })
			label(st, { Text = tostring(i), Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = 13, TextColor3 = WHITE, Parent = chip })
			if i == 1 then
				local icon = Icons.get("bat")
				create("ImageLabel", { Image = icon.id, ImageColor3 = TONE.bat, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
					Size = UDim2.new(1, -16, 1, -16), Position = UDim2.fromOffset(8, 8), Parent = slot })
			else
				thumb(slot, i == 2 and 1 or 5, i == 2 and 1 or 8, "seed", false)
			end
		end
	end

	-- корешок закрытой книги у края экрана
	local function spine(st, root, book, left)
		local acc = st.books[book.key]
		local pos = left and UDim2.new(0, 12, 0.5, 0) or UDim2.new(1, -12, 0.5, 0)
		local anchor = Vector2.new(left and 0 or 1, 0.5)
		local face, wrap
		if st.spine == "circle" then
			face, wrap = block(st, { Name = "Spine", Size = UDim2.fromOffset(74, 74), Position = pos, AnchorPoint = anchor, ZIndex = 2, Parent = root },
				{ color = acc.accent, pill = true, gloss = true, sticker = 4 })
		elseif st.spine == "sticker" then
			face, wrap = block(st, { Name = "Spine", Size = UDim2.fromOffset(74, 74), Position = pos, AnchorPoint = anchor, ZIndex = 2, Parent = root },
				{ color = acc.accent, gloss = true, sticker = 4 })
			wrap.Rotation = left and -5 or 5
		else
			-- дощечка на столбике
			face, wrap = block(st, { Name = "Spine", Size = UDim2.fromOffset(78, 66), Position = pos, AnchorPoint = anchor, ZIndex = 2, Parent = root },
				{ color = acc.accent, radius = 10, gloss = true })
			create("Frame", { Size = UDim2.fromOffset(12, 26), Position = UDim2.new(0.5, 0, 1, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = rgb(150, 100, 58),
				BorderSizePixel = 0, ZIndex = 1, Parent = wrap }, { corner(3), stroke(st.ink, 3) })
			dot(face, 10, 9, 7, st.ink, 0.35)
			dot(face, 68, 9, 7, st.ink, 0.35)
		end
		local icon = Icons.get(book.glyph)
		create("ImageLabel", { Image = icon.id, ImageColor3 = WHITE, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.new(1, -22, 1, -22), Position = UDim2.fromOffset(11, 11), ZIndex = 4, Parent = face })
	end

	----------------------------------------------------------------
	-- книга: обложка, закладки, шапка страницы, тело
	----------------------------------------------------------------
	local BOOKS = {
		menu = { key = "menu", title = "MENU", glyph = "index", tabs = { "shop", "index", "speedup", "daily", "settings" } },
		garden = { key = "garden", title = "GARDEN", glyph = "plot", tabs = { "seed", "bag", "store", "plot" } },
	}
	local BW, BH = 940, 580
	local BX, BY = (W - BW) / 2, (H - BH) / 2 + 40

	-- украшения обложки — своё у каждого стиля
	local DECOR = {}
	function DECOR.candy(st, face, book)
		-- пузыри по углам и звёздочки
		for _, b in ipairs({ { 880, 60, 46 }, { 912, 96, 22 }, { 848, 30, 18 }, { 40, 550, 40 }, { 74, 566, 20 }, { 22, 520, 14 } }) do
			dot(face, b[1], b[2], b[3], WHITE, 0.8, 4)
		end
		for _, s in ipairs({ { 806, 30, 22 }, { 100, 24, 18 }, { 900, 540, 20 } }) do
			label(st, { Text = "★", Font = Enum.Font.SourceSansBold, Size = UDim2.fromOffset(s[3], s[3]), Position = UDim2.fromOffset(s[1], s[2]), AnchorPoint = Vector2.new(0.5, 0.5),
				TextScaled = true, TextColor3 = WHITE, TextTransparency = 0.25, ZIndex = 4, Parent = face })
		end
	end
	function DECOR.comic(st, face, book)
		-- звезда NEW! в левом верхнем углу, крупные точки растра в правом нижнем
		local star = create("Frame", { Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(-8, -14), BackgroundTransparency = 1, ZIndex = 5, Rotation = -12, Parent = face })
		for _, r in ipairs({ 0, 30, 60 }) do
			create("Frame", { Size = UDim2.fromScale(0.72, 0.72), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = rgb(255, 222, 48),
				BorderSizePixel = 0, Rotation = r, Parent = star }, { stroke(st.ink, 3) })
		end
		label(st, { Text = "NEW!", Size = UDim2.fromScale(1, 0.4), Position = UDim2.fromScale(0, 0.3), TextScaled = true, MaxTextSize = 24, On = true, ZIndex = 6, Parent = star })
		for i = 0, 3 do
			for j = 0, 2 do
				dot(face, BW - 40 - i * 22, BH - 34 - j * 22, 10 - j * 2, st.ink, 0.86, 4)
			end
		end
	end
	function DECOR.garden(st, face, book)
		-- крашеные доски: швы через 96, гвоздики по краям; травяная бахрома
		-- понизу; солнце в левом верхнем углу
		for y = 96, BH - 40, 96 do
			create("Frame", { Size = UDim2.new(1, -8, 0, 3), Position = UDim2.fromOffset(4, y), BackgroundColor3 = st.ink, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 4, Parent = face })
			create("Frame", { Size = UDim2.new(1, -8, 0, 2), Position = UDim2.fromOffset(4, y + 3), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 4, Parent = face })
			dot(face, 6, y - 48, 6, st.ink, 0.4); dot(face, BW - 6, y - 48, 6, st.ink, 0.4)
		end
		-- травяные пучки перед нижней кромкой: узкие скруглённые стебли
		-- с наклоном туда-сюда (ряд шариков читался бусами, не травой)
		for k = 0, math.floor((BW - 20) / 16) do
			local x = 12 + k * 16
			local h = 20 + (k % 3) * 6
			create("Frame", { Size = UDim2.fromOffset(7, h), Position = UDim2.fromOffset(x, BH + 6), AnchorPoint = Vector2.new(0.5, 1),
				BackgroundColor3 = (k % 2 == 0) and rgb(96, 186, 60) or rgb(122, 206, 72), BorderSizePixel = 0, Rotation = ((k % 4) - 1.5) * 12,
				ZIndex = 8, Parent = face }, { corner(4), stroke(st.ink, 2) })
		end
		-- солнце выглядывает из-за верхней кромки правее закладок (в левом
		-- углу оно накрывало первую закладку). Rotation крутит кадр вокруг
		-- ЕГО центра, не вокруг якоря, поэтому луч ставится по косинусу-синусу
		local sun = dot(face, 470, 0, 62, rgb(255, 214, 48), 0, 5)
		stroke(st.ink, 3).Parent = sun
		for k = 0, 7 do
			local a = math.rad(k * 45)
			create("Frame", { Size = UDim2.fromOffset(7, 18), Position = UDim2.fromScale(0.5 + math.cos(a) * 0.76, 0.5 + math.sin(a) * 0.76), AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = rgb(255, 214, 48), BorderSizePixel = 0, Rotation = k * 45 + 90, ZIndex = 4, Parent = sun }, { corner(3), stroke(st.ink, 2) })
		end
	end

	-- закладка: форма по стилю, активная — цвет книги и выше
	local function tab(st, parent, book, i, glyph, active)
		local acc = st.books[book.key]
		local face, wrap
		if st.tab == "circle" then
			local d = active and 68 or 58
			face, wrap = block(st, { LayoutOrder = i, Size = UDim2.fromOffset(d, d), ZIndex = active and 7 or 5, Parent = parent },
				{ color = active and acc.accent or st.card, pill = true, gloss = active, sticker = active and 4 or 0, shadow = false })
		elseif st.tab == "sticker" then
			face, wrap = block(st, { LayoutOrder = i, Size = UDim2.fromOffset(68, active and 62 or 54), ZIndex = active and 7 or 5, Parent = parent },
				{ color = active and acc.accent or st.card, gloss = active, sticker = 4, radius = 12, shadow = false })
			wrap.Rotation = active and 0 or ((i % 2 == 0) and 4 or -4)
		else
			face, wrap = block(st, { LayoutOrder = i, Size = UDim2.fromOffset(64, active and 62 or 54), ZIndex = active and 7 or 5, Parent = parent },
				{ color = active and acc.accent or rgb(222, 178, 118), radius = 8, gloss = active, shadow = false })
			dot(face, 9, 8, 6, st.ink, 0.4); dot(face, 55, 8, 6, st.ink, 0.4)
		end
		local icon = Icons.get(glyph)
		-- неактивная закладка — иконка в своём тоне, а не серая: детям
		-- нужна цветная
		create("ImageLabel", { Image = icon.id, ImageColor3 = active and WHITE or (TONE[glyph] or st.textDim),
			BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(1, -20, 1, -20), Position = UDim2.fromOffset(10, 10), ZIndex = 4, Parent = face })
		return wrap
	end

	-- открытая книга: возвращает тело страницы и шапку
	local function openBook(st, root, book, activeTab, headerTitle, headerGlyph)
		local acc = st.books[book.key]
		local rootF = create("Frame", { Name = book.title .. "Book", Size = UDim2.fromOffset(BW, BH), Position = UDim2.fromOffset(BX, BY), BackgroundTransparency = 1, ZIndex = 6, Parent = root })
		local tabs = create("Frame", { Name = "Tabs", Size = UDim2.new(1, -30, 0, 74), Position = UDim2.fromOffset(14, -66), BackgroundTransparency = 1, ZIndex = 5, Parent = rootF })
		hlist(tabs, 10, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom)
		for i, g in ipairs(book.tabs) do tab(st, tabs, book, i, g, i == activeTab) end
		local cover, coverWrap = block(st, { Name = "Cover", Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = rootF },
			{ color = acc.accent, radius = st.radius + 6, sticker = st.sticker > 0 and 6 or 0, shadow = st.shadow > 0 and 8 or 0 })
		if DECOR[st.id] then DECOR[st.id](st, cover, book) end
		label(st, { Name = "Title", Text = book.title, Size = UDim2.fromOffset(260, 34), Position = UDim2.new(1, -70, 0, 8), AnchorPoint = Vector2.new(1, 0),
			TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 30, On = true, ZIndex = 7, Parent = cover })
		local _, xw = button(st, { Name = "Close", Size = UDim2.fromOffset(44, 40), Position = UDim2.new(1, -10, 0, 6), AnchorPoint = Vector2.new(1, 0), ZIndex = 7 }, { kind = "danger", text = "X", max = 26, sticker = st.sticker > 0 and 3 or nil })
		xw.Parent = cover
		-- шапка страницы отдельной плашкой, тело — под ней
		local head = block(st, { Name = "Header", Size = UDim2.new(1, -24, 0, 54), Position = UDim2.fromOffset(12, 50), ZIndex = 7, Parent = cover },
			{ color = acc.accent, radius = st.radius, gloss = true, sticker = st.sticker > 0 and 3 or 0, shadow = false })
		well(st, { Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(9, 8) }, headerGlyph, { tone = WHITE, iconColor = acc.deep }).Parent.Parent = head
		label(st, { Text = headerTitle, Size = UDim2.new(1, -320, 1, 0), Position = UDim2.fromOffset(58, 0), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 27, On = true, Parent = head })
		local body = block(st, { Name = "Body", Size = UDim2.new(1, -24, 1, -118), Position = UDim2.fromOffset(12, 110), ZIndex = 7, Parent = cover },
			{ color = st.page, radius = st.radius, shadow = false, sticker = st.sticker > 0 and 3 or 0 })
		local inner = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body }, { create("UIPadding", {
			PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
		return inner, head
	end

	----------------------------------------------------------------
	-- страницы: SHOP (MENU) и GROWING (GARDEN)
	----------------------------------------------------------------
	local function shopPage(st, root)
		local book = BOOKS.menu
		local inner = openBook(st, root, book, 1, "SHOP", "shop")
		local list = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = inner })
		vlist(list, 6, Enum.HorizontalAlignment.Left)
		local order = 0
		local function shelf(title, perRow, cellH)
			order += 1
			label(st, { Text = title, LayoutOrder = order, Size = UDim2.new(1, -10, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 19, TextColor3 = st.textDim, Parent = list })
			order += 1
			local rows = create("Frame", { LayoutOrder = order, Size = UDim2.new(1, -4, 0, cellH), BackgroundTransparency = 1, Parent = list })
			create("UIGridLayout", { CellSize = UDim2.new(1 / perRow, -8, 0, cellH), CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = rows })
			return rows
		end
		local rows = shelf("BOOSTS", 3, 200)
		for i, b in ipairs(ShopList.robux.boosts) do
			if i > 3 then break end
			local cell = block(st, { LayoutOrder = i }, { color = st.card, outline = 3, gradient = false })
			cell.Parent.Parent = rows
			well(st, { Size = UDim2.fromOffset(52, 52), Position = UDim2.new(0.5, 0, 0, 10), AnchorPoint = Vector2.new(0.5, 0) }, b.glyph, { tone = b.accent, gloss = true }).Parent.Parent = cell
			label(st, { Text = b.name, Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 68), TextScaled = true, MaxTextSize = 19, Parent = cell })
			label(st, { Text = b.gain, Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(6, 92), TextScaled = true, MaxTextSize = 13, TextColor3 = darken(b.accent, 0.25), Parent = cell })
			label(st, { Text = b.blurb, Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 110), TextWrapped = true, TextSize = 12, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = st.textDim, Parent = cell })
			local _, bw = button(st, { Size = UDim2.new(1, -24, 0, 36), Position = UDim2.new(0, 12, 1, -46) }, { kind = "robux", text = ("R$ %d"):format(b.price), max = 18 })
			bw.Parent = cell
		end
		rows = shelf("SPEED POINTS", 5, 148)
		for i, p in ipairs(ShopList.robux.speed) do
			local cell = block(st, { LayoutOrder = i }, { color = st.card, outline = 3, gradient = false })
			cell.Parent.Parent = rows
			well(st, { Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0) }, "speed", { gloss = true }).Parent.Parent = cell
			label(st, { Text = ("+%s"):format(Seeds.count(p.points)), Size = UDim2.new(1, -8, 0, 22), Position = UDim2.fromOffset(4, 56), TextScaled = true, MaxTextSize = 18, Parent = cell })
			label(st, { Text = "speed points", Size = UDim2.new(1, -8, 0, 14), Position = UDim2.fromOffset(4, 78), TextScaled = true, MaxTextSize = 12, TextColor3 = st.textDim, Parent = cell })
			local _, bw = button(st, { Size = UDim2.new(1, -16, 0, 32), Position = UDim2.new(0, 8, 1, -40) }, { kind = "robux", text = ("R$ %d"):format(p.price), max = 16 })
			bw.Parent = cell
		end
	end

	local GROW = {
		{ biome = 1, slot = 1, mutation = "none", ripe = true },
		{ biome = 2, slot = 3, mutation = "golden", frac = 0.62, left = "1m 48s" },
		{ biome = 5, slot = 8, mutation = "plasma", frac = 0.18, left = "39m 06s" },
		{ biome = 3, slot = 4, mutation = "none", ripe = true },
		{ biome = 6, slot = 2, mutation = "diamond", frac = 0.85, left = "21s" },
	}
	local function growingPage(st, root)
		local book = BOOKS.garden
		local inner, head = openBook(st, root, book, 1, "GROWING", "seed")
		label(st, { Text = "5 / 8", Size = UDim2.fromOffset(80, 26), Position = UDim2.new(1, -262, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), TextScaled = true, MaxTextSize = 20, On = true, Parent = head })
		local _, gw = button(st, { Size = UDim2.fromOffset(166, 36), Position = UDim2.new(1, -176, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5) }, { kind = "robux", text = "GROW ALL  R$ 99", max = 16 })
		gw.Parent = head
		local list = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = inner })
		vlist(list, 6, Enum.HorizontalAlignment.Left)
		for i, g in ipairs(GROW) do
			local info = Seeds.info(g.biome, g.slot)
			local row = block(st, { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 78) }, { color = st.card, outline = 3, gradient = false, shadow = false })
			row.Parent.Parent = list
			local w = block(st, { Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(7, 7) }, { color = st.cardAlt, outline = 2.5, gradient = false, shadow = false, radius = 12 })
			w.Parent.Parent = row
			thumb(w, g.biome, g.slot, g.ripe and "plant" or "seed", false)
			local mut = g.mutation ~= "none" and Seeds.mutation(g.mutation) or nil
			local title = g.ripe and info.label or "???"
			if mut then title = title .. ('  <font color="#%s">%s</font>'):format(darken(mut.color, 0.15):ToHex(), mut.label) end
			label(st, { Text = title, RichText = true, Size = UDim2.new(1, -330, 0, 26), Position = UDim2.fromOffset(84, 10), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 21, Parent = row })
			bar(st, { Size = UDim2.new(1, -350, 0, 16), Position = UDim2.fromOffset(84, 46) }, g.ripe and 1 or g.frac, g.ripe and st.money or st.growing).Parent.Parent = row
			label(st, { Text = g.ripe and ("+$%s/s"):format(Seeds.rate(info.income)) or g.left, Size = UDim2.fromOffset(120, 30), Position = UDim2.new(1, -240, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
				TextScaled = true, MaxTextSize = 20, TextColor3 = g.ripe and st.money or st.growing, Parent = row })
			if g.ripe then
				local _, cw = button(st, { Size = UDim2.fromOffset(108, 38), Position = UDim2.new(1, -116, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5) }, { kind = "money", text = "COLLECT", max = 17 })
				cw.Parent = row
			end
		end
	end

	----------------------------------------------------------------
	-- экран целиком
	----------------------------------------------------------------
	local function screen(st, root, which)
		backdrop(root)
		timerBrick(st, root)
		statsBox(st, root)
		lockBrick(st, root)
		hotbar(st, root)
		if which == "menu" then
			spine(st, root, BOOKS.garden, false)
			shopPage(st, root)
		else
			spine(st, root, BOOKS.menu, true)
			growingPage(st, root)
		end
	end

	----------------------------------------------------------------
	-- стена щитов: колонки — стили, ряды — MENU/SHOP сверху, GARDEN/GROWING снизу
	----------------------------------------------------------------
	local tb = workspace:FindFirstChild("Testbed") or workspace
	local old = tb:FindFirstChild("MENU_KIDS"); if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "MENU_KIDS"; root.Parent = tb
	local Z = -6700
	local SW, SH = 96, 54          -- 20 пикселей холста на студ
	local floor = Instance.new("Part")
	floor.Name = "Floor"; floor.Anchored = true; floor.Size = Vector3.new(340, 1, 60)
	floor.Position = Vector3.new(0, 0.5, Z + 10); floor.Color = Color3.fromRGB(60, 66, 80); floor.Material = Enum.Material.Slate; floor.Parent = root

	local function plate(x, y, w, h, text, size)
		local tag = Instance.new("Part"); tag.Anchored = true; tag.CanCollide = false
		tag.Size = Vector3.new(w, h, 0.6); tag.Color = Color3.fromRGB(20, 24, 32); tag.Material = Enum.Material.SmoothPlastic
		tag.CFrame = CFrame.new(x, y, Z) * CFrame.Angles(0, math.pi, 0); tag.Parent = root
		local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Front; sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		sg.CanvasSize = Vector2.new(w * 20, h * 20); sg.LightInfluence = 0; sg.Parent = tag
		local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.fromScale(1, 1); lbl.BackgroundTransparency = 1; lbl.TextScaled = true
		lbl.Font = Enum.Font.FredokaOne; lbl.TextColor3 = Color3.new(1, 1, 1); lbl.Text = text; lbl.Parent = sg
		local s = Instance.new("UIStroke"); s.Thickness = 3; s.Color = Color3.fromRGB(8, 12, 18); s.Parent = lbl
	end

	for col, st in ipairs(STYLES) do
		local x = (col - 2) * (SW + 12)
		for rowI, which in ipairs({ "menu", "garden" }) do
			local y = 12 + SH / 2 + (2 - rowI) * (SH + 6)
			local board = Instance.new("Part")
			board.Name = ("Board_%s_%s"):format(st.id, which); board.Anchored = true; board.CanCollide = false
			board.Size = Vector3.new(SW, SH, 1); board.Color = Color3.fromRGB(20, 24, 32); board.Material = Enum.Material.SmoothPlastic
			board.CFrame = CFrame.new(x, y, Z) * CFrame.Angles(0, math.pi, 0)
			board.Parent = root
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			gui.CanvasSize = Vector2.new(SW * 20, SH * 20)
			gui.LightInfluence = 0
			gui.Brightness = 1
			gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			gui.Parent = board
			local scr = create("Frame", { Name = "Screen", Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, ClipsDescendants = true, Parent = gui },
				{ create("UIScale", { Scale = SCALE }) })
			local ok, err = pcall(screen, st, scr, which)
			if not ok then warn(("[MenuKids] %s/%s: %s"):format(st.id, which, tostring(err))) end
			task.wait(); task.wait()
			local models = Instance.new("Folder"); models.Name = board.Name .. "_models"; models.Parent = root
			placeModels(board, models)
		end
		plate(x, 12 - 3.2, SW, 5, st.title, 5)
	end
	print("[MenuKids] MENU_KIDS built")
end
