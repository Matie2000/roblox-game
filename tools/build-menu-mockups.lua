--!nonstrict
-- Щиты с макетами меню: Testbed.MENU_STYLES (Z −6500), три варианта
-- на выбор владельца, у каждого два состояния — открыт INDEX и открыт
-- BACKPACK. Щит 96×54 студа с SurfaceGui на холсте 1920×1080 — ровно экран;
-- макет собран из тех же кирпичиков, что живой HUD (Widgets/Theme/Thumb),
-- и на том же масштабе, что игра даёт на 1080p (UIScale 1.35 от базы
-- 1422×800). Кликать по щитам нельзя, это только посмотреть.
--
-- Миниатюры растений на щите — НАСТОЯЩИЕ модели, стоящие в воздухе перед
-- щитом в тех местах, где в игре гнёзда с ViewportFrame: вьюпорт внутри
-- SurfaceGui во вьюпорте Edit не рисуется вовсе (проверено красным кубом),
-- а картинок у растений нет. Модель ставится по AbsolutePosition гнезда,
-- двадцать пикселей холста на студ.
--
-- Запуск: скопировать ОДНИМ файлом в src/shared/MenuMockTool.luau, дать
-- Rojo секунды две, в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.MenuMockTool:Clone(); c.Parent = workspace; require(c)(); c:Destroy()
-- после — файл удалить (файл, не папку).
--
-- Ряды сверху вниз: 1 ярусная витрина, 2 боковой док, 3 книга-планшет.
-- Колонки: слева INDEX, справа BACKPACK. Смотреть со стороны большего Z.
return function()
	local RS = game:GetService("ReplicatedStorage")
	local UI = game:GetService("StarterPlayer").StarterPlayerScripts.Client.UI
	local Theme = require(UI.Theme)
	local Widgets = require(UI.Widgets)
	local Seeds = require(RS.Shared.Seeds)
	local Plants = require(RS.Shared.Plants)
	local create = Widgets.create
	local C = Theme.color

	local W, H = 1422, 800          -- база, как в игре при 1.35
	local SCALE = 1.35
	local BIOME_GLYPH = { "🌾", "🌴", "🌿", "🌊", "🌸", "🍄", "💎", "🌋" }
	local RARITY = {
		Common = C.textDim, Uncommon = Color3.fromRGB(126, 220, 128), Rare = Color3.fromRGB(104, 186, 250),
		Epic = Color3.fromRGB(206, 132, 250), Legendary = Color3.fromRGB(250, 196, 72),
	}
	-- что открыто в индексе луга у «нашего» игрока
	local KNOWN = { [1] = true, [2] = true, [3] = true, [6] = true }
	-- содержимое рюкзака
	local BAG = {
		{ biome = 1, slot = 1, mutation = "none", size = 1 },
		{ biome = 1, slot = 2, mutation = "golden", size = 2 },
		{ biome = 2, slot = 3, mutation = "none", size = 1, slotted = true },
		{ biome = 5, slot = 8, mutation = "plasma", size = 5 },
		{ biome = 3, slot = 4, mutation = "none", size = 3 },
		{ biome = 6, slot = 2, mutation = "diamond", size = 2 },
		{ biome = 1, slot = 6, mutation = "none", size = 1 },
		{ biome = 4, slot = 5, mutation = "shadow", size = 4 },
		{ biome = 7, slot = 1, mutation = "none", size = 1 },
		{ biome = 8, slot = 3, mutation = "molten", size = 3 },
	}
	local SIZE_LABEL = { "tiny", "small", "medium", "large", "colossal" }
	local MENU = {
		{ glyph = "shop", label = "Shop", accent = C.shop },
		{ glyph = "index", label = "Index", accent = C.index },
		{ glyph = "speedup", label = "x2 Speed", accent = C.speed },
		{ glyph = "daily", label = "Daily", accent = C.growing },
		{ glyph = "settings", label = "Settings", accent = C.settings },
		{ glyph = "seed", label = "Growing", accent = C.growing },
		{ glyph = "bag", label = "Backpack", accent = C.storage },
		{ glyph = "store", label = "Storage", accent = C.money },
		{ glyph = "plot", label = "Garden", accent = C.garden },
	}

	----------------------------------------------------------------
	-- кирпичики
	----------------------------------------------------------------
	local function label(props)
		return Widgets.label(props)
	end
	local function brick(props, kids)
		local k = Widgets.facets()
		for _, c in ipairs(kids or {}) do table.insert(k, c) end
		return Widgets.card(props, k)
	end
	local function plate(props)
		local p = Widgets.studs(props)
		Widgets.outline(4).Parent = p
		Widgets.edge(2).Parent = p
		Widgets.bevel(6).Parent = p
		return p
	end
	local function hlist(parent, pad, align)
		return create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, pad or 8),
			HorizontalAlignment = align or Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent,
		})
	end
	local function vlist(parent, pad, align)
		return create("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, pad or 8),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = align or Enum.VerticalAlignment.Top, SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent,
		})
	end
	-- гнёзда, куда после раскладки встанут модели: { well, biome, slot, kind, big }
	local pending = {}
	local function thumbOr(well, biome, slot, kind, opts)
		table.insert(pending, { well = well, biome = biome, slot = slot, kind = kind, big = not (opts and opts.small) })
	end
	local function trim(model, maxParts)
		local parts = {}
		for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") then table.insert(parts, d) end end
		if #parts <= maxParts then return end
		table.sort(parts, function(a, b) return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z end)
		for i = maxParts + 1, #parts do parts[i]:Destroy() end
	end
	-- поставить модели перед щитом по гнёздам. board — деталь щита,
	-- лицо на её локальной −Z; холст 20 px/студ, начало в центре щита.
	local function placeModels(board, folder)
		local cw, ch = board.Size.X * 20, board.Size.Y * 20
		for _, p in ipairs(pending) do
			local ap, as = p.well.AbsolutePosition, p.well.AbsoluteSize
			if as.X < 4 or as.Y < 4 then continue end
			local prev = Plants.Common.detail
			Plants.Common.detail = 0.35
			local ok, m = pcall(Plants.build, p.biome, p.kind == "seed" and "seeds" or "plants", p.kind == "seed" and Seeds.info(p.biome, p.slot).seed or Seeds.info(p.biome, p.slot).plant)
			Plants.Common.detail = prev
			if not ok or typeof(m) ~= "Instance" then continue end
			trim(m, p.big and 140 or 44)
			local _, size = m:GetBoundingBox()
			local big = math.max(size.X, size.Y, size.Z)
			-- вписать в гнездо с полем, как Thumb: по большей стороне
			local fit = math.min(as.X, as.Y) / 20 * 0.86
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
	local function question(well, size)
		label({ Text = "?", Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = size or 58,
			TextColor3 = C.locked, Parent = well })
	end

	-- фон «игры»: небо, земля, пара огородов — чтобы интерфейс лежал
	-- на чём-то похожем на кадр, а не на чёрном
	local function backdrop(root)
		create("Frame", { Name = "Sky", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(120, 190, 250),
			BorderSizePixel = 0, ZIndex = 0, Parent = root }, {
			create("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(88, 162, 246), Color3.fromRGB(198, 232, 255)), Rotation = 90 }),
		})
		create("Frame", { Name = "Ground", Size = UDim2.new(1, 0, 0.36, 0), Position = UDim2.fromScale(0, 0.64),
			BackgroundColor3 = Color3.fromRGB(106, 182, 86), BorderSizePixel = 0, ZIndex = 0, Parent = root }, {
			create("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(122, 200, 96), Color3.fromRGB(84, 150, 70)), Rotation = 90 }),
		})
		-- аллея
		create("Frame", { Size = UDim2.new(0, 260, 0.36, 0), Position = UDim2.new(0.5, -130, 0.64, 0),
			BackgroundColor3 = Color3.fromRGB(214, 206, 186), BorderSizePixel = 0, ZIndex = 0, Parent = root })
		-- два огорода по бокам аллеи: стойки, стекло, грядка
		for _, sx in ipairs({ -1, 1 }) do
			local x = sx < 0 and 90 or W - 90 - 380
			create("Frame", { Size = UDim2.fromOffset(380, 210), Position = UDim2.new(0, x, 0.64, 20),
				BackgroundColor3 = Color3.fromRGB(150, 210, 240), BackgroundTransparency = 0.45,
				BorderSizePixel = 0, ZIndex = 0, Parent = root }, { Widgets.outline(4, Color3.fromRGB(40, 44, 56)) })
			create("Frame", { Size = UDim2.fromOffset(340, 120), Position = UDim2.new(0, x + 20, 0.64, 90),
				BackgroundColor3 = Color3.fromRGB(96, 68, 48), BorderSizePixel = 0, ZIndex = 0, Parent = root })
		end
	end

	----------------------------------------------------------------
	-- общие куски HUD
	----------------------------------------------------------------
	local function timerBrick(parent, pos, anchor)
		local bar = Widgets.card({ Name = "Timer", Size = UDim2.fromOffset(214, 52), Position = pos,
			AnchorPoint = anchor or Vector2.new(0.5, 0), BackgroundColor3 = C.panelDeep, Parent = parent },
			{ Widgets.edge(2), Widgets.bevel(6) })
		local row = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = bar })
		hlist(row, 9)
		Widgets.inset({ Glyph = "timer", MaxTextSize = 24, LayoutOrder = 1, Size = UDim2.fromOffset(34, 34), Parent = row })
		label({ Text = "in 4m 33s", LayoutOrder = 2, Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, TextSize = 26, Parent = row })
		return bar
	end
	local function lockBrick(parent, pos, anchor)
		local bar = Widgets.card({ Name = "Lock", Size = UDim2.fromOffset(148, 44), Position = pos,
			AnchorPoint = anchor or Vector2.new(1, 1), BackgroundColor3 = C.panelDeep, Parent = parent },
			{ Widgets.edge(2), Widgets.bevel(6) })
		local row = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = bar })
		hlist(row, 9)
		Widgets.inset({ Glyph = "lock", MaxTextSize = 22, LayoutOrder = 1, Size = UDim2.fromOffset(30, 30), Parent = row })
		label({ Text = "1:12", LayoutOrder = 2, Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, TextSize = 26, Parent = row })
		return bar
	end
	local STATS = {
		{ "speed", "12,021,000", C.speed, true },
		{ "money", "$ 1.84M", C.money, true },
		{ "income", "+$ 309 /s", C.growing, false },
	}
	local function statRow(parent, order, w, h, glyph, text, accent, plus)
		local card = Widgets.card({ LayoutOrder = order, Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = C.panelDeep, Outline = 3, Parent = parent }, { Widgets.edge(2), Widgets.bevel(4) })
		Widgets.inset({ Glyph = glyph, MaxTextSize = 24, Size = UDim2.fromOffset(h - 12, h - 12), Position = UDim2.fromOffset(6, 6), Parent = card })
		label({ Text = text, Size = UDim2.new(1, plus and -(h + 58) or -(h + 16), 1, 0), Position = UDim2.fromOffset(h + 2, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 22, TextColor3 = accent, Parent = card })
		if plus then
			Widgets.button({ Text = "+", Size = UDim2.fromOffset(38, h - 14), Position = UDim2.new(1, -44, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5), MaxTextSize = 26, Accent = accent, Parent = card })
		end
		return card
	end
	-- стопка из трёх, как в игре сейчас (слева снизу)
	local function statsBox(parent, pos, anchor)
		local box = plate({ Name = "Stats", Size = UDim2.fromOffset(272, 46 * 3 + 21), Position = pos, AnchorPoint = anchor, Parent = parent })
		local list = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = box })
		vlist(list, 5, Enum.VerticalAlignment.Center)
		for i, s in ipairs(STATS) do statRow(list, i, 272 - 14, 46, s[1], s[2], s[3], s[4]) end
		return box
	end
	-- те же три — в строку
	local function statsStrip(parent, pos, anchor, w)
		local box = plate({ Name = "Stats", Size = UDim2.fromOffset(w or 3 * 200 + 2 * 6 + 14, 58), Position = pos, AnchorPoint = anchor, Parent = parent })
		local list = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = box })
		hlist(list, 6)
		for i, s in ipairs(STATS) do statRow(list, i, 200, 44, s[1], s[2], s[3], s[4]) end
		return box
	end

	-- шапка панели: цвет, гнездо с иконкой, заголовок, крестик, счётчик
	local function header(parent, title, glyph, accent, h, badge)
		local head = Widgets.card({ Name = "Header", Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = accent, Outline = 4, Parent = parent },
			{ Widgets.edge(2), Widgets.sheen() })
		Widgets.inset({ Glyph = glyph, MaxTextSize = 28, Size = UDim2.fromOffset(h - 14, h - 14), Position = UDim2.fromOffset(9, 7), Parent = head })
		label({ Text = title, Size = UDim2.new(1, -220, 1, 0), Position = UDim2.fromOffset(h + 4, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 26, Parent = head })
		if badge then
			label({ Text = badge, Size = UDim2.fromOffset(120, 26), Position = UDim2.new(1, -182, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
				TextScaled = true, MaxTextSize = 20, Parent = head })
		end
		Widgets.button({ Text = "X", Size = UDim2.fromOffset(40, 32), Position = UDim2.new(1, -50, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5), MaxTextSize = 22, Accent = C.danger, Parent = head })
		create("Frame", { Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 1, 0), AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = C.ink, BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = head })
		return head
	end

	-- клетка индекса, как в игре: гнездо с моделью или «?», имя, редкость,
	-- плашка с доходом и шансом. rim — цвет рамки (у витрины по редкости)
	local function indexCell(parent, biome, slot, w, h, rim)
		local info = Seeds.info(biome, slot)
		if not info then return nil end
		local have = KNOWN[slot] == true
		local rare = RARITY[info.rarity] or C.textDim
		local cell = Widgets.card({ Size = UDim2.fromOffset(w, h), LayoutOrder = slot,
			BackgroundColor3 = have and C.panel or C.panelDeep, Outline = have and 4 or 3, Parent = parent },
			{ Widgets.edge(2), Widgets.sheen(have and 0.3 or 0.55) })
		if rim and have then
			local st = cell:FindFirstChildOfClass("UIStroke"); if st then st.Color = rare; st.Thickness = 5 end
		end
		local wellH = h - 84
		local well = Widgets.inset({ Size = UDim2.new(1, -16, 0, wellH), Position = UDim2.fromOffset(8, 8), Parent = cell })
		if have then thumbOr(well, biome, slot, "plant", { spin = true }) else question(well) end
		label({ Text = have and info.label or "???", Size = UDim2.new(1, -10, 0, 22), Position = UDim2.fromOffset(5, wellH + 12),
			TextScaled = true, MaxTextSize = 16, TextColor3 = have and C.text or C.textDim, Parent = cell })
		label({ Text = info.rarity, Size = UDim2.new(1, -10, 0, 16), Position = UDim2.fromOffset(5, wellH + 34),
			TextScaled = true, MaxTextSize = 12, TextColor3 = rare, Parent = cell })
		local pl = Widgets.card({ Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, wellH + 52),
			BackgroundColor3 = C.well, Outline = 2, Parent = cell })
		label({ Text = ("$%s/s"):format(Seeds.rate(info.income)), Size = UDim2.new(0.55, 0, 1, 0), Position = UDim2.fromOffset(4, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 14, TextColor3 = C.money, Parent = pl })
		label({ Text = Seeds.oddsText(Seeds.odds(biome, slot)), Size = UDim2.new(0.45, -6, 1, 0), Position = UDim2.new(0.55, 0, 0, 0),
			TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 12, TextColor3 = C.textDim, Parent = pl })
		return cell
	end

	-- карточка рюкзака, как в игре: гнездо с семечком, «???», мутация,
	-- «Plant it to find out», кнопки. mode: "two" — EQUIP и PLANT,
	-- "one" — большая PLANT и гнездо-иконка EQUIP в углу
	local function bagCard(parent, item, w, h, mode, order)
		local mut = Seeds.mutation(item.mutation)
		local cell = Widgets.card({ Size = UDim2.fromOffset(w, h), LayoutOrder = order,
			BackgroundColor3 = item.slotted and C.panelDeep or C.panel, Outline = 3, Parent = parent },
			{ Widgets.edge(2), Widgets.sheen(0.3) })
		local btnH = mode == "one" and 40 or 44
		local wellH = h - (mode == "one" and 116 or 138)
		local well = Widgets.inset({ Size = UDim2.new(1, -22, 0, wellH), Position = UDim2.fromOffset(11, 8), Parent = cell })
		thumbOr(well, item.biome, item.slot, "seed", { small = true })
		local y = wellH + 12
		label({ Text = "???", Size = UDim2.new(1, -6, 0, 22), Position = UDim2.fromOffset(3, y), TextScaled = true, MaxTextSize = 17,
			TextColor3 = item.slotted and C.textDim or C.text, Parent = cell })
		local sub = item.slotted and "IN YOUR SLOTS" or (item.mutation ~= "none" and ("Unknown · " .. mut.label) or "Unknown seed")
		label({ Text = sub, Size = UDim2.new(1, -6, 0, 16), Position = UDim2.fromOffset(3, y + 23), TextScaled = true, MaxTextSize = 13,
			TextColor3 = item.slotted and C.locked or (item.mutation ~= "none" and mut.color or C.textDim), Parent = cell })
		label({ Text = ("Plant it to find out · %s"):format(SIZE_LABEL[item.size] or "tiny"), Size = UDim2.new(1, -16, 0, 18),
			Position = UDim2.fromOffset(8, y + 42), TextScaled = true, MaxTextSize = 13, TextColor3 = C.textDim, Parent = cell })
		local by = h - btnH - 10
		if item.slotted then
			Widgets.button({ Text = "STOW", Size = UDim2.new(1, -20, 0, btnH), Position = UDim2.fromOffset(10, by), MaxTextSize = 15, Accent = C.danger, Parent = cell })
		elseif mode == "one" then
			Widgets.button({ Text = "PLANT", Size = UDim2.new(1, -20, 0, btnH), Position = UDim2.fromOffset(10, by), MaxTextSize = 17, Accent = C.growing, Parent = cell })
			-- экипировать — маленькое гнездо с сумкой в углу гнезда модели
			local eq = Widgets.button({ Text = "", Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -14, 0, 12), AnchorPoint = Vector2.new(1, 0),
				MaxTextSize = 14, Accent = C.storage, Parent = cell })
			Widgets.inset({ Glyph = "bag", MaxTextSize = 20, Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(4, 4), Parent = eq })
		else
			Widgets.button({ Text = "EQUIP", Size = UDim2.new(0.5, -13, 0, btnH), Position = UDim2.fromOffset(10, by), MaxTextSize = 15, Accent = C.storage, Parent = cell })
			Widgets.button({ Text = "PLANT", Size = UDim2.new(0.5, -13, 0, btnH), Position = UDim2.new(0.5, 3, 0, by), MaxTextSize = 15, Accent = C.growing, Parent = cell })
		end
		return cell
	end

	-- полоса слотов внизу панели рюкзака
	local function hotbarStrip(parent)
		local strip = Widgets.card({ Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 1, -34), ZIndex = 3,
			BackgroundColor3 = C.panel, Outline = 3, Parent = parent }, { Widgets.edge(2) })
		label({ Text = "SLOTS  3 / 10", Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(10, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 17, TextColor3 = C.textDim, Parent = strip })
		Widgets.button({ Text = "CLEAR SLOTS", Size = UDim2.fromOffset(134, 26), Position = UDim2.new(1, -142, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5), MaxTextSize = 14, Accent = C.danger, Parent = strip })
		return strip
	end

	-- вкладка биома: смайлик и имя, активная — цветом индекса
	local function biomeChip(parent, i, w, h, active, nameless)
		local name = Plants.biomes[i] and Plants.biomes[i].name or ("Zone " .. i)
		return Widgets.button({ LayoutOrder = i, Text = nameless and BIOME_GLYPH[i] or ("%s %s"):format(BIOME_GLYPH[i], name),
			Size = UDim2.fromOffset(w, h), MaxTextSize = nameless and 22 or 14, Accent = C.index, Enabled = true, Parent = parent,
			BackgroundColor3 = active and C.index or C.panelDeep })
	end
	local function fixChip(btn, active)
		btn.BackgroundColor3 = active and C.index or C.panelDeep
		btn.TextColor3 = active and C.text or C.textDim
	end

	----------------------------------------------------------------
	-- ВАРИАНТ 1: ярусная витрина
	----------------------------------------------------------------
	local function showcase(root, state)
		-- верх: статы в строку слева, таймер по центру, замок справа
		statsStrip(root, UDim2.fromOffset(12, 10), Vector2.new(0, 0))
		timerBrick(root, UDim2.new(0.5, 0, 0, 10))
		lockBrick(root, UDim2.new(1, -12, 0, 14), Vector2.new(1, 0))

		-- полка снизу: студовая плита во всю ширину, на ней девять полок-вкладок
		local shelfH = 100
		local shelf = plate({ Name = "Shelf", Size = UDim2.new(1, 0, 0, shelfH), Position = UDim2.new(0, 0, 1, 0), AnchorPoint = Vector2.new(0, 1), Parent = root })
		local row = create("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Parent = shelf })
		hlist(row, 10)
		local activeIdx = state == "index" and 2 or 7
		for i, m in ipairs(MENU) do
			local active = i == activeIdx
			local tab = brick({ LayoutOrder = i, Size = UDim2.fromOffset(104, active and 88 or 72),
				BackgroundColor3 = m.accent, Outline = active and 5 or 4, Parent = row })
			if active then
				local st = tab:FindFirstChildOfClass("UIStroke"); if st then st.Color = Color3.fromRGB(255, 244, 200) end
			end
			Widgets.inset({ Glyph = m.glyph, MaxTextSize = 30, Size = UDim2.fromOffset(active and 46 or 38, active and 46 or 38),
				Position = UDim2.new(0.5, 0, 0, 7), AnchorPoint = Vector2.new(0.5, 0), Parent = tab })
			label({ Text = m.label, Size = UDim2.new(1, -8, 0, 18), Position = UDim2.new(0, 4, 1, -22), TextScaled = true, MaxTextSize = 14, Parent = tab })
		end
		-- активная полка поднята: список выравнивает по центру, поэтому
		-- у неё просто больше высоты — верх выступает над соседями

		-- сцена над полкой
		local stageW, stageH = 1180, 552
		local stage = Widgets.card({ Name = "Stage", Size = UDim2.fromOffset(stageW, stageH), Position = UDim2.new(0.5, 0, 1, -(shelfH + 12)),
			AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = C.panelDeep, Outline = 4, Parent = root })
		local m = MENU[activeIdx]
		header(stage, state == "index" and "INDEX" or "BACKPACK", m.glyph, m.accent, 52, state == "bag" and "10 / 50" or nil)
		local body = plate({ Size = UDim2.new(1, -16, 1, -64), Position = UDim2.fromOffset(8, 56), Parent = stage })
		body:FindFirstChildOfClass("UIStroke").Thickness = 3
		local inner = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body }, { Widgets.padding(10) })

		if state == "index" then
			-- ряд вкладок биомов сверху, крупный
			local chips = create("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Parent = inner })
			hlist(chips, 6, Enum.HorizontalAlignment.Left)
			for i = 1, 8 do fixChip(biomeChip(chips, i, 138, 40, i == 1), i == 1) end
			-- сетка 4×2 крупных карточек, рамка по редкости
			local grid = create("Frame", { Size = UDim2.new(1, 0, 1, -50), Position = UDim2.fromOffset(0, 50), BackgroundTransparency = 1, Parent = inner })
			create("UIGridLayout", { CellSize = UDim2.fromOffset(276, 200), CellPadding = UDim2.fromOffset(12, 12),
				SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = grid })
			for slot = 1, 8 do indexCell(grid, 1, slot, 276, 200, true) end
		else
			local grid = create("Frame", { Size = UDim2.new(1, 0, 1, -44), BackgroundTransparency = 1, Parent = inner })
			create("UIGridLayout", { CellSize = UDim2.fromOffset(218, 176), CellPadding = UDim2.fromOffset(12, 12),
				SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = grid })
			for i, item in ipairs(BAG) do bagCard(grid, item, 218, 176, "one", i) end
			hotbarStrip(inner)
		end
	end

	----------------------------------------------------------------
	-- ВАРИАНТ 2: боковой док
	----------------------------------------------------------------
	local function dock(root, state)
		-- верхняя полоса: деньги, доход, скорость слева; таймер по центру; замок справа
		local bar = plate({ Name = "TopBar", Size = UDim2.new(1, 0, 0, 62), Parent = root })
		local left = create("Frame", { Size = UDim2.fromOffset(640, 62), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1, Parent = bar })
		hlist(left, 6, Enum.HorizontalAlignment.Left)
		for i, s in ipairs(STATS) do statRow(left, i, 204, 44, s[1], s[2], s[3], s[4]) end
		timerBrick(bar, UDim2.new(0.5, 40, 0.5, 0), Vector2.new(0.5, 0.5))
		lockBrick(bar, UDim2.new(1, -12, 0.5, 0), Vector2.new(1, 0.5))

		-- док: плита слева, девять квадратных кнопок с иконкой и подписью
		local dockW, btn = 92, 68
		local dockH = #MENU * (btn + 6) + 10
		local dk = plate({ Name = "Dock", Size = UDim2.fromOffset(dockW, dockH), Position = UDim2.new(0, 12, 0, 62 + (H - 62 - dockH) / 2), Parent = root })
		local list = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = dk })
		vlist(list, 6, Enum.VerticalAlignment.Center)
		local activeIdx = state == "index" and 2 or 7
		local activeY
		for i, m in ipairs(MENU) do
			local active = i == activeIdx
			local b = brick({ LayoutOrder = i, Size = UDim2.fromOffset(btn + 8, btn), BackgroundColor3 = active and m.accent or C.panelDeep,
				Outline = active and 5 or 3, Parent = list })
			if active then
				local st = b:FindFirstChildOfClass("UIStroke"); if st then st.Color = Color3.fromRGB(255, 244, 200) end
			end
			Widgets.inset({ Glyph = m.glyph, MaxTextSize = 26, Size = UDim2.fromOffset(38, 38), Position = UDim2.new(0.5, 0, 0, 5), AnchorPoint = Vector2.new(0.5, 0), Parent = b })
			label({ Text = m.label, Size = UDim2.new(1, -4, 0, 16), Position = UDim2.new(0, 2, 1, -19), TextScaled = true, MaxTextSize = 11,
				TextColor3 = active and C.text or C.textDim, Parent = b })
			if active then activeY = 62 + (H - 62 - dockH) / 2 + 8 + (i - 1) * (btn + 6) end
		end

		-- панель прижата к доку, центр экрана свободен
		local px, py = 12 + dockW + 10, 74
		local pw, ph = 620, H - py - 12
		local m = MENU[activeIdx]
		-- язычок от активной кнопки к панели
		create("Frame", { Size = UDim2.fromOffset(16, 40), Position = UDim2.fromOffset(px - 12, activeY + btn / 2 - 20),
			BackgroundColor3 = m.accent, BorderSizePixel = 0, Parent = root }, { Widgets.outline(3) })
		local panel = Widgets.card({ Name = "Panel", Size = UDim2.fromOffset(pw, ph), Position = UDim2.fromOffset(px, py),
			BackgroundColor3 = C.panelDeep, Outline = 4, Parent = root })
		header(panel, state == "index" and "INDEX" or "BACKPACK", m.glyph, m.accent, 52, state == "bag" and "10 / 50" or nil)
		local body = plate({ Size = UDim2.new(1, -16, 1, -64), Position = UDim2.fromOffset(8, 56), Parent = panel })
		body:FindFirstChildOfClass("UIStroke").Thickness = 3
		local inner = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body }, { Widgets.padding(10) })

		if state == "index" then
			local chips = create("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Parent = inner })
			hlist(chips, 5, Enum.HorizontalAlignment.Left)
			for i = 1, 8 do fixChip(biomeChip(chips, i, 68, 40, i == 1, true), i == 1) end
			label({ Text = "Meadow", Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 46), TextScaled = true, MaxTextSize = 18,
				TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.index, Parent = inner })
			local grid = create("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -74), Position = UDim2.fromOffset(0, 74), BackgroundTransparency = 1,
				BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = C.textDim, CanvasSize = UDim2.fromOffset(0, 620), Parent = inner })
			create("UIGridLayout", { CellSize = UDim2.fromOffset(186, 196), CellPadding = UDim2.fromOffset(10, 10),
				SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Left, Parent = grid })
			for slot = 1, 8 do indexCell(grid, 1, slot, 186, 196, false) end
		else
			local grid = create("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -44), BackgroundTransparency = 1,
				BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = C.textDim, CanvasSize = UDim2.fromOffset(0, 820), Parent = inner })
			create("UIGridLayout", { CellSize = UDim2.fromOffset(186, 196), CellPadding = UDim2.fromOffset(10, 10),
				SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Left, Parent = grid })
			for i, item in ipairs(BAG) do bagCard(grid, item, 186, 196, "two", i) end
			hotbarStrip(inner)
		end
	end

	----------------------------------------------------------------
	-- ВАРИАНТ 3: книга-планшет
	----------------------------------------------------------------
	local function book(root, state)
		-- HUD как сейчас: таймер сверху, статы слева снизу, замок справа снизу
		timerBrick(root, UDim2.new(0.5, 0, 0, 12))
		statsBox(root, UDim2.new(0, 12, 1, -12), Vector2.new(0, 1))
		lockBrick(root, UDim2.new(1, -12, 1, -12))
		-- одна кнопка вместо двух колонок: корешок книги у левого края
		local open = brick({ Name = "Open", Size = UDim2.fromOffset(56, 150), Position = UDim2.new(0, 10, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = C.index, Outline = 4, Parent = root })
		Widgets.inset({ Glyph = "index", MaxTextSize = 26, Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0), Parent = open })
		label({ Text = "M\nE\nN\nU", Size = UDim2.new(1, 0, 1, -56), Position = UDim2.fromOffset(0, 52), TextScaled = true, MaxTextSize = 18, Parent = open })

		-- книга по центру
		-- книга не ниже 620: снизу слева стоит стопка статов, как в игре
		local bw, bh = 1150, 520
		local bx, by = (W - bw) / 2, 96
		-- закладки сверху: девять, активная выше и сшита со страницей
		local activeIdx = state == "index" and 2 or 7
		local tabW, tabH, tabGap = 118, 44, 6
		local tx = bx + (bw - (#MENU * tabW + (#MENU - 1) * tabGap)) / 2
		for i, m in ipairs(MENU) do
			local active = i == activeIdx
			local tab = brick({ LayoutOrder = i, Size = UDim2.fromOffset(tabW, active and tabH + 14 or tabH),
				Position = UDim2.fromOffset(tx + (i - 1) * (tabW + tabGap), by - (active and tabH + 10 or tabH - 4)),
				BackgroundColor3 = active and m.accent or C.panel, Outline = active and 4 or 3, ZIndex = active and 3 or 1, Parent = root })
			Widgets.inset({ Glyph = m.glyph, MaxTextSize = 20, Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(8, 6), Parent = tab })
			label({ Text = m.label, Size = UDim2.new(1, -46, 0, tabH - 12), Position = UDim2.fromOffset(40, 6), TextScaled = true, MaxTextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = active and C.text or C.textDim, Parent = tab })
		end
		local m = MENU[activeIdx]
		local bookF = Widgets.card({ Name = "Book", Size = UDim2.fromOffset(bw, bh), Position = UDim2.fromOffset(bx, by),
			BackgroundColor3 = m.accent, Outline = 4, ZIndex = 2, Parent = root }, { Widgets.edge(2), Widgets.bevel(8) })
		-- закрыть — в правом верхнем углу обложки
		Widgets.button({ Text = "X", Size = UDim2.fromOffset(40, 32), Position = UDim2.new(1, -10, 0, 8), AnchorPoint = Vector2.new(1, 0),
			MaxTextSize = 22, Accent = C.danger, ZIndex = 3, Parent = bookF })
		label({ Text = state == "index" and "INDEX" or "BACKPACK  ·  10 / 50", Size = UDim2.new(0.5, 0, 0, 30), Position = UDim2.fromOffset(18, 8),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 22, ZIndex = 3, Parent = bookF })
		-- разворот: две страницы на плитах, корешок между
		local pageY, pageH = 46, bh - 58
		local pageW = (bw - 24 - 28 - 24) / 2
		local leftP = plate({ Name = "Left", Size = UDim2.fromOffset(pageW, pageH), Position = UDim2.fromOffset(12, pageY), ZIndex = 2, Parent = bookF })
		local rightP = plate({ Name = "Right", Size = UDim2.fromOffset(pageW, pageH), Position = UDim2.fromOffset(12 + pageW + 28, pageY), ZIndex = 2, Parent = bookF })
		local spine = create("Frame", { Size = UDim2.fromOffset(16, pageH - 20), Position = UDim2.fromOffset(12 + pageW + 6, pageY + 10),
			BackgroundColor3 = C.ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 2, Parent = bookF })
		for k = 0, 3 do
			create("Frame", { Size = UDim2.fromOffset(22, 10), Position = UDim2.fromOffset(-3, 40 + k * ((pageH - 100) / 3)),
				BackgroundColor3 = Color3.fromRGB(190, 196, 210), BorderSizePixel = 0, ZIndex = 3, Parent = spine }, { Widgets.outline(2) })
		end
		local L = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3, Parent = leftP }, { Widgets.padding(10) })
		local R = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3, Parent = rightP }, { Widgets.padding(12) })

		-- строка списка: гнездо, имя, подпись, число справа
		local function rowItem(parent, order, h, selected, accent, fill)
			local r = Widgets.card({ LayoutOrder = order, Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = selected and accent or C.panel,
				Outline = selected and 4 or 2, ZIndex = 3, Parent = parent }, { Widgets.edge(2), Widgets.sheen(selected and 0.45 or 0.3) })
			local well = Widgets.inset({ Size = UDim2.fromOffset(h - 10, h - 10), Position = UDim2.fromOffset(5, 5), ZIndex = 3, Parent = r })
			fill(r, well)
			return r
		end

		if state == "index" then
			-- слева: столбец биомов и список пород луга
			local col = create("Frame", { Size = UDim2.new(0, 130, 1, 0), BackgroundTransparency = 1, ZIndex = 3, Parent = L })
			vlist(col, 5)
			for i = 1, 8 do fixChip(biomeChip(col, i, 130, 40, i == 1), i == 1) end
			local lst = create("Frame", { Size = UDim2.new(1, -140, 1, 0), Position = UDim2.fromOffset(140, 0), BackgroundTransparency = 1, ZIndex = 3, Parent = L })
			vlist(lst, 6)
			for slot = 1, 8 do
				local info = Seeds.info(1, slot)
				if info then
					local have = KNOWN[slot] == true
					rowItem(lst, slot, 48, slot == 1, C.index, function(r, well)
						if have then thumbOr(well, 1, slot, "plant", { small = true }) else question(well, 30) end
						label({ Text = have and info.label or "???", Size = UDim2.new(1, -150, 0, 22), Position = UDim2.fromOffset(58, 6),
							TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 17, TextColor3 = have and C.text or C.textDim, ZIndex = 3, Parent = r })
						label({ Text = info.rarity, Size = UDim2.new(1, -150, 0, 16), Position = UDim2.fromOffset(58, 30),
							TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 12, TextColor3 = RARITY[info.rarity] or C.textDim, ZIndex = 3, Parent = r })
						label({ Text = ("$%s/s"):format(Seeds.rate(info.income)), Size = UDim2.fromOffset(90, 22), Position = UDim2.new(1, -96, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
							TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 15, TextColor3 = C.money, ZIndex = 3, Parent = r })
					end)
				end
			end
			-- справа: крупная модель выбранного, имя, цифры, фильтр мутаций
			local info = Seeds.info(1, 1)
			local big = Widgets.inset({ Size = UDim2.new(1, 0, 0, 210), ZIndex = 3, Parent = R })
			thumbOr(big, 1, 1, "plant", { spin = true })
			label({ Text = info.label, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 216), TextScaled = true, MaxTextSize = 28, ZIndex = 3, Parent = R })
			label({ Text = ("%s  ·  Meadow  ·  slot 1"):format(info.rarity), Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 250),
				TextScaled = true, MaxTextSize = 14, TextColor3 = RARITY[info.rarity], ZIndex = 3, Parent = R })
			local stats = {
				{ "Income", ("$%s /s"):format(Seeds.rate(info.income)), C.money },
				{ "Sells for", "$ " .. Seeds.cash(info.sell), C.money },
				{ "Grows in", ("%d s"):format(info.grow), C.text },
				{ "Chance", Seeds.oddsText(Seeds.odds(1, 1)), C.textDim },
			}
			for i, s in ipairs(stats) do
				local rr = Widgets.card({ Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 276 + (i - 1) * 36), BackgroundColor3 = C.well, Outline = 2, ZIndex = 3, Parent = R })
				label({ Text = s[1], Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(8, 0), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 15, TextColor3 = C.textDim, ZIndex = 3, Parent = rr })
				label({ Text = s[2], Size = UDim2.new(0.5, -8, 1, 0), Position = UDim2.new(0.5, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 15, TextColor3 = s[3], ZIndex = 3, Parent = rr })
			end
			-- фильтр мутаций
			local muts = create("Frame", { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 1, -30), BackgroundTransparency = 1, ZIndex = 3, Parent = R })
			hlist(muts, 4, Enum.HorizontalAlignment.Left)
			for i, mm in ipairs(Theme.mutation) do
				local b = Widgets.button({ LayoutOrder = i, Text = mm.label, Size = UDim2.fromOffset(i == 1 and 58 or 66, 28), MaxTextSize = 11,
					Accent = mm.color, ZIndex = 3, Parent = muts })
				if i > 1 then b.BackgroundColor3 = C.panelDeep; b.TextColor3 = mm.color end
			end
		else
			-- слева: список семечек, справа — выбранное крупно и кнопки
			local lst = create("Frame", { Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1, ZIndex = 3, Parent = L })
			vlist(lst, 5)
			for i, item in ipairs(BAG) do
				local mut = Seeds.mutation(item.mutation)
				rowItem(lst, i, 34, i == 2, C.storage, function(r, well)
					thumbOr(well, item.biome, item.slot, "seed", { small = true })
					label({ Text = "???", Size = UDim2.fromOffset(60, 22), Position = UDim2.fromOffset(50, 4), TextXAlignment = Enum.TextXAlignment.Left,
						TextScaled = true, MaxTextSize = 17, TextColor3 = item.slotted and C.textDim or C.text, ZIndex = 3, Parent = r })
					label({ Text = item.slotted and "IN YOUR SLOTS" or (item.mutation ~= "none" and ("Unknown · " .. mut.label) or "Unknown seed"),
						Size = UDim2.new(1, -140, 0, 14), Position = UDim2.fromOffset(50, 27), TextXAlignment = Enum.TextXAlignment.Left,
						TextScaled = true, MaxTextSize = 12, TextColor3 = item.slotted and C.locked or (item.mutation ~= "none" and mut.color or C.textDim), ZIndex = 3, Parent = r })
					label({ Text = SIZE_LABEL[item.size], Size = UDim2.fromOffset(80, 20), Position = UDim2.new(1, -86, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
						TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 13, TextColor3 = C.textDim, ZIndex = 3, Parent = r })
				end)
			end
			hotbarStrip(L)
			local item = BAG[2]
			local mut = Seeds.mutation(item.mutation)
			local big = Widgets.inset({ Size = UDim2.new(1, 0, 0, 210), ZIndex = 3, Parent = R })
			thumbOr(big, item.biome, item.slot, "seed", { spin = true })
			label({ Text = "???", Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 216), TextScaled = true, MaxTextSize = 28, ZIndex = 3, Parent = R })
			label({ Text = ("Unknown · %s  ·  %s"):format(mut.label, SIZE_LABEL[item.size]), Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 250),
				TextScaled = true, MaxTextSize = 14, TextColor3 = mut.color, ZIndex = 3, Parent = R })
			label({ Text = "Plant it to find out", Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 272),
				TextScaled = true, MaxTextSize = 14, TextColor3 = C.textDim, ZIndex = 3, Parent = R })
			local rr = Widgets.card({ Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 300), BackgroundColor3 = C.well, Outline = 2, ZIndex = 3, Parent = R })
			label({ Text = "Mutation", Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(8, 0), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 15, TextColor3 = C.textDim, ZIndex = 3, Parent = rr })
			label({ Text = ("%s ×%d"):format(mut.label, mut.mult), Size = UDim2.new(0.5, -8, 1, 0), Position = UDim2.new(0.5, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 15, TextColor3 = mut.color, ZIndex = 3, Parent = rr })
			Widgets.button({ Text = "PLANT", Size = UDim2.new(1, 0, 0, 56), Position = UDim2.new(0, 0, 1, -124), MaxTextSize = 24, Accent = C.growing, ZIndex = 3, Parent = R })
			Widgets.button({ Text = "EQUIP TO SLOTS", Size = UDim2.new(1, 0, 0, 48), Position = UDim2.new(0, 0, 1, -56), MaxTextSize = 20, Accent = C.storage, ZIndex = 3, Parent = R })
		end
	end

	----------------------------------------------------------------
	-- щиты
	----------------------------------------------------------------
	local tb = workspace:FindFirstChild("Testbed") or workspace
	local old = tb:FindFirstChild("MENU_STYLES"); if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "MENU_STYLES"; root.Parent = tb
	local Z = -6500
	local BW, BH = 96, 54          -- 20 пикселей холста на студ
	local variants = {
		{ "1 · Ярусная витрина", showcase },
		{ "2 · Боковой док", dock },
		{ "3 · Книга-планшет", book },
	}
	local states = { { "index", "INDEX" }, { "bag", "BACKPACK" } }
	local floor = Instance.new("Part")
	floor.Name = "Floor"; floor.Anchored = true; floor.Size = Vector3.new(300, 1, 60)
	floor.Position = Vector3.new(0, 0.5, Z + 10); floor.Color = Color3.fromRGB(60, 66, 80); floor.Material = Enum.Material.Slate; floor.Parent = root

	for r, v in ipairs(variants) do
		for c, st in ipairs(states) do
			local x = (c - 1.5) * (BW + 12)
			local y = 8 + (BH / 2) + (3 - r) * (BH + 10)
			local board = Instance.new("Part")
			board.Name = ("Board_%d_%s"):format(r, st[1]); board.Anchored = true; board.CanCollide = false
			board.Size = Vector3.new(BW, BH, 1); board.Color = Color3.fromRGB(20, 24, 32); board.Material = Enum.Material.SmoothPlastic
			-- лицо на +Z: Front у Part смотрит в −Z, поэтому разворот
			board.CFrame = CFrame.new(x, y, Z) * CFrame.Angles(0, math.pi, 0)
			board.Parent = root
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			gui.CanvasSize = Vector2.new(BW * 20, BH * 20)
			gui.LightInfluence = 0
			gui.Brightness = 1
			gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			gui.Parent = board
			local screen = create("Frame", { Name = "Screen", Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, ClipsDescendants = true, Parent = gui },
				{ create("UIScale", { Scale = SCALE }) })
			backdrop(screen)
			local ok, err = pcall(v[2], screen, st[1])
			if not ok then warn(("[MenuMock] %s / %s: %s"):format(v[1], st[1], tostring(err))) end
			-- модели в гнёздах: раскладка считается кадром позже
			task.wait()
			task.wait()
			local models = Instance.new("Folder"); models.Name = board.Name .. "_models"; models.Parent = root
			placeModels(board, models)
			-- подпись под щитом: плита с текстом, а не билборд — билборд
			-- в пикселях с расстояния накрывал соседние щиты
			local tag = Instance.new("Part"); tag.Anchored = true; tag.CanCollide = false
			tag.Size = Vector3.new(BW, 4, 0.6); tag.Color = Color3.fromRGB(20, 24, 32); tag.Material = Enum.Material.SmoothPlastic
			tag.CFrame = CFrame.new(x, y - BH / 2 - 2.6, Z) * CFrame.Angles(0, math.pi, 0); tag.Parent = root
			local sg = Instance.new("SurfaceGui"); sg.Face = Enum.NormalId.Front; sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			sg.CanvasSize = Vector2.new(BW * 20, 80); sg.LightInfluence = 0; sg.Parent = tag
			local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.fromScale(1, 1); lbl.BackgroundTransparency = 1; lbl.TextScaled = true
			lbl.Font = Enum.Font.FredokaOne; lbl.TextColor3 = Color3.new(1, 1, 1); lbl.Text = ("%s  —  %s"):format(v[1], st[2]); lbl.Parent = sg
			local s = Instance.new("UIStroke"); s.Thickness = 3; s.Color = Color3.fromRGB(8, 12, 18); s.Parent = lbl
		end
	end
	print("[MenuMock] MENU_STYLES built")
end
