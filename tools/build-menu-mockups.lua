--!nonstrict
-- Щиты с макетами меню: Testbed.MENU_STYLES (Z −6500). Сначала здесь
-- стояли три варианта (ярусная витрина, боковой док, книга-планшет —
-- в git до 615522b); владелец выбрал книгу и попросил ДВЕ: слева MENU,
-- справа GARDEN, «дизайн выразительнее и понятнее, кнопки в одном
-- стиле». Три щита: закрытое состояние (корешки по краям), MENU
-- на индексе, GARDEN на рюкзаке. Щит 96×54 студа с SurfaceGui на холсте
-- 1920×1080 — ровно экран;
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
-- Смотреть со стороны большего Z.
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
	-- ДВЕ КНИГИ: MENU слева, GARDEN справа. Один стиль на всё:
	-- вкладка, кнопка, плашка — один и тот же кирпич с огранкой, иконка
	-- всегда в тёмном гнезде; у книги ОДИН цвет (синий у MENU, зелёный
	-- у GARDEN), вкладки различаются иконкой, а не цветом; кнопки трёх
	-- родов — главная (цвет книги), вторая (тёмная), опасная (красная:
	-- закрыть, убрать, очистить) — и никаких других.
	----------------------------------------------------------------
	local BOOKS = {
		menu = { title = "MENU", accent = C.index, glyph = "index", side = -1, tabs = {
			{ glyph = "shop", label = "Shop" }, { glyph = "index", label = "Index" },
			{ glyph = "speedup", label = "Speed" }, { glyph = "daily", label = "Daily" }, { glyph = "settings", label = "Settings" },
		} },
		garden = { title = "GARDEN", accent = C.growing, glyph = "plot", side = 1, tabs = {
			{ glyph = "seed", label = "Growing" }, { glyph = "bag", label = "Backpack" },
			{ glyph = "store", label = "Storage" }, { glyph = "plot", label = "Garden" },
		} },
	}

	-- кнопка одного стиля: kind = "main" (цвет книги), "second" (тёмная), "danger"
	local function ubutton(parent, text, w, h, kind, accent, extra)
		local props = { Text = text, Size = UDim2.fromOffset(w, h), MaxTextSize = extra and extra.max or 17, Parent = parent,
			Accent = kind == "main" and accent or (kind == "danger" and C.danger or C.panel) }
		for k, v in pairs(extra or {}) do if k ~= "max" then props[k] = v end end
		local b = Widgets.button(props)
		if kind == "second" then b.TextColor3 = C.text end
		return b
	end

	-- корешки на краях экрана в закрытом состоянии: одна вертикальная
	-- плашка на сторону, иконка в гнезде и слово буквами вниз
	local function spine(root, book)
		local left = book.side < 0
		local b = brick({ Name = book.title, Size = UDim2.fromOffset(62, 176), Position = UDim2.new(left and 0 or 1, left and 8 or -8, 0.5, 0),
			AnchorPoint = Vector2.new(left and 0 or 1, 0.5), BackgroundColor3 = book.accent, Outline = 4, Parent = root })
		Widgets.inset({ Glyph = book.glyph, MaxTextSize = 26, Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0.5, 0, 0, 9), AnchorPoint = Vector2.new(0.5, 0), Parent = b })
		local letters = {}
		for ch in book.title:gmatch(".") do table.insert(letters, ch) end
		label({ Text = table.concat(letters, "\n"), Size = UDim2.new(1, 0, 1, -62), Position = UDim2.fromOffset(0, 58), TextScaled = true, MaxTextSize = 17, Parent = b })
		return b
	end

	-- сама книга: обложка в цвет, закладки сверху одной формы, разворот
	local function openBook(root, book, activeTab)
		local bw, bh = 1150, 500
		local bx, by = (W - bw) / 2, 120
		local tabW, tabH, tabGap = 150, 46, 8
		local n = #book.tabs
		local tx = bx + 14
		for i, t in ipairs(book.tabs) do
			local active = i == activeTab
			local tab = brick({ Size = UDim2.fromOffset(tabW, active and tabH + 12 or tabH),
				Position = UDim2.fromOffset(tx + (i - 1) * (tabW + tabGap), by - (active and tabH + 8 or tabH - 4)),
				BackgroundColor3 = active and book.accent or C.panelDeep, Outline = 4, ZIndex = active and 3 or 1, Parent = root })
			Widgets.inset({ Glyph = t.glyph, MaxTextSize = 22, Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(9, 7), Parent = tab })
			label({ Text = t.label, Size = UDim2.new(1, -52, 0, tabH - 12), Position = UDim2.fromOffset(46, 6), TextScaled = true, MaxTextSize = 17,
				TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = active and C.text or C.textDim, Parent = tab })
		end
		local cover = Widgets.card({ Name = "Book", Size = UDim2.fromOffset(bw, bh), Position = UDim2.fromOffset(bx, by),
			BackgroundColor3 = book.accent, Outline = 4, ZIndex = 2, Parent = root }, { Widgets.edge(2), Widgets.bevel(8) })
		-- заголовок книги справа сверху, рядом крестик: закладки заняли левый край
		label({ Text = book.title, Size = UDim2.fromOffset(200, 30), Position = UDim2.new(1, -66, 0, 8), AnchorPoint = Vector2.new(1, 0),
			TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 24, ZIndex = 3, Parent = cover })
		ubutton(cover, "X", 40, 32, "danger", book.accent, { Position = UDim2.new(1, -10, 0, 8), AnchorPoint = Vector2.new(1, 0), ZIndex = 3, max = 22 })
		local pageY, pageH = 46, bh - 58
		local pageW = (bw - 24 - 28 - 24) / 2
		local leftP = plate({ Name = "Left", Size = UDim2.fromOffset(pageW, pageH), Position = UDim2.fromOffset(12, pageY), ZIndex = 2, Parent = cover })
		local rightP = plate({ Name = "Right", Size = UDim2.fromOffset(pageW, pageH), Position = UDim2.fromOffset(12 + pageW + 28, pageY), ZIndex = 2, Parent = cover })
		local sp = create("Frame", { Size = UDim2.fromOffset(16, pageH - 20), Position = UDim2.fromOffset(12 + pageW + 6, pageY + 10),
			BackgroundColor3 = C.ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 2, Parent = cover })
		for k = 0, 3 do
			create("Frame", { Size = UDim2.fromOffset(22, 10), Position = UDim2.fromOffset(-3, 40 + k * ((pageH - 100) / 3)),
				BackgroundColor3 = Color3.fromRGB(190, 196, 210), BorderSizePixel = 0, ZIndex = 3, Parent = sp }, { Widgets.outline(2) })
		end
		local L = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3, Parent = leftP }, { Widgets.padding(10) })
		local R = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3, Parent = rightP }, { Widgets.padding(12) })
		return L, R, pageW - 20, pageH - 20
	end

	-- строка списка одного стиля: гнездо, имя, подпись, число справа
	local function rowItem(parent, order, h, selected, accent, fill)
		local r = Widgets.card({ LayoutOrder = order, Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = selected and accent or C.panel,
			Outline = selected and 4 or 2, ZIndex = 3, Parent = parent }, { Widgets.edge(2), Widgets.sheen(selected and 0.45 or 0.3) })
		local well = Widgets.inset({ Size = UDim2.fromOffset(h - 10, h - 10), Position = UDim2.fromOffset(5, 5), ZIndex = 3, Parent = r })
		fill(r, well)
		return r
	end
	-- строка цифр на правой странице
	local function statLine(parent, i, name, value, color)
		local rr = Widgets.card({ Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, i), BackgroundColor3 = C.well, Outline = 2, ZIndex = 3, Parent = parent })
		label({ Text = name, Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(8, 0), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 15, TextColor3 = C.textDim, ZIndex = 3, Parent = rr })
		label({ Text = value, Size = UDim2.new(0.5, -8, 1, 0), Position = UDim2.new(0.5, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 15, TextColor3 = color, ZIndex = 3, Parent = rr })
	end
	-- чип (биом, мутация): тот же кирпич-кнопка, активный — цвет книги
	local function chip(parent, i, text, w, h, active, accent, textColor)
		local b = ubutton(parent, text, w, h, active and "main" or "second", accent, { LayoutOrder = i, ZIndex = 3, max = 14 })
		if not active and textColor then b.TextColor3 = textColor end
		return b
	end

	-- HUD, общий для всех трёх щитов: таймер сверху, статы слева снизу,
	-- замок справа снизу, корешки книг по краям
	local function hud(root, open)
		timerBrick(root, UDim2.new(0.5, 0, 0, 12))
		statsBox(root, UDim2.new(0, 12, 1, -12), Vector2.new(0, 1))
		lockBrick(root, UDim2.new(1, -12, 1, -12))
		if open ~= "menu" then spine(root, BOOKS.menu) end
		if open ~= "garden" then spine(root, BOOKS.garden) end
	end

	local function closedState(root)
		hud(root, nil)
	end

	local function menuIndex(root)
		hud(root, "menu")
		local book = BOOKS.menu
		local L, R, pw, ph = openBook(root, book, 2)
		local col = create("Frame", { Size = UDim2.new(0, 132, 1, 0), BackgroundTransparency = 1, ZIndex = 3, Parent = L })
		vlist(col, 5)
		for i = 1, 8 do
			local name = Plants.biomes[i] and Plants.biomes[i].name or ("Zone " .. i)
			chip(col, i, ("%s %s"):format(BIOME_GLYPH[i], name), 132, 40, i == 1, book.accent)
		end
		local lst = create("Frame", { Size = UDim2.new(1, -142, 1, 0), Position = UDim2.fromOffset(142, 0), BackgroundTransparency = 1, ZIndex = 3, Parent = L })
		vlist(lst, 6)
		for slot = 1, 8 do
			local info = Seeds.info(1, slot)
			if info then
				local have = KNOWN[slot] == true
				rowItem(lst, slot, 46, slot == 1, book.accent, function(r, well)
					if have then thumbOr(well, 1, slot, "plant", { small = true }) else question(well, 26) end
					label({ Text = have and info.label or "???", Size = UDim2.new(1, -150, 0, 20), Position = UDim2.fromOffset(50, 4),
						TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 16, TextColor3 = have and C.text or C.textDim, ZIndex = 3, Parent = r })
					label({ Text = info.rarity, Size = UDim2.new(1, -150, 0, 15), Position = UDim2.fromOffset(50, 26),
						TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 12, TextColor3 = RARITY[info.rarity] or C.textDim, ZIndex = 3, Parent = r })
					label({ Text = ("$%s/s"):format(Seeds.rate(info.income)), Size = UDim2.fromOffset(90, 20), Position = UDim2.new(1, -96, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
						TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 14, TextColor3 = C.money, ZIndex = 3, Parent = r })
				end)
			end
		end
		local info = Seeds.info(1, 1)
		local big = Widgets.inset({ Size = UDim2.new(1, 0, 0, 176), ZIndex = 3, Parent = R })
		thumbOr(big, 1, 1, "plant", { spin = true })
		label({ Text = info.label, Size = UDim2.new(1, 0, 0, 32), Position = UDim2.fromOffset(0, 182), TextScaled = true, MaxTextSize = 26, ZIndex = 3, Parent = R })
		label({ Text = ("%s  ·  Meadow  ·  slot 1"):format(info.rarity), Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 214),
			TextScaled = true, MaxTextSize = 13, TextColor3 = RARITY[info.rarity], ZIndex = 3, Parent = R })
		statLine(R, 238, "Income", ("$%s /s"):format(Seeds.rate(info.income)), C.money)
		statLine(R, 272, "Sells for", "$ " .. Seeds.cash(info.sell), C.money)
		statLine(R, 306, "Grows in", ("%d s"):format(info.grow), C.text)
		statLine(R, 340, "Chance", Seeds.oddsText(Seeds.odds(1, 1)), C.textDim)
		local muts = create("Frame", { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 1, -30), BackgroundTransparency = 1, ZIndex = 3, Parent = R })
		hlist(muts, 4, Enum.HorizontalAlignment.Left)
		for i, mm in ipairs(Theme.mutation) do chip(muts, i, mm.label, i == 1 and 58 or 66, 28, i == 1, book.accent, mm.color) end
	end

	local function gardenBackpack(root)
		hud(root, "garden")
		local book = BOOKS.garden
		local L, R, pw, ph = openBook(root, book, 2)
		local lst = create("Frame", { Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1, ZIndex = 3, Parent = L })
		vlist(lst, 5)
		for i, item in ipairs(BAG) do
			local mut = Seeds.mutation(item.mutation)
			rowItem(lst, i, 34, i == 2, book.accent, function(r, well)
				thumbOr(well, item.biome, item.slot, "seed", { small = true })
				label({ Text = "???", Size = UDim2.fromOffset(60, 18), Position = UDim2.fromOffset(40, 2), TextXAlignment = Enum.TextXAlignment.Left,
					TextScaled = true, MaxTextSize = 15, TextColor3 = item.slotted and C.textDim or C.text, ZIndex = 3, Parent = r })
				label({ Text = item.slotted and "IN YOUR SLOTS" or (item.mutation ~= "none" and ("Unknown · " .. mut.label) or "Unknown seed"),
					Size = UDim2.new(1, -130, 0, 12), Position = UDim2.fromOffset(40, 20), TextXAlignment = Enum.TextXAlignment.Left,
					TextScaled = true, MaxTextSize = 11, TextColor3 = item.slotted and C.locked or (item.mutation ~= "none" and mut.color or C.textDim), ZIndex = 3, Parent = r })
				label({ Text = SIZE_LABEL[item.size], Size = UDim2.fromOffset(80, 18), Position = UDim2.new(1, -86, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
					TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 12, TextColor3 = C.textDim, ZIndex = 3, Parent = r })
			end)
		end
		-- полоса слотов: счётчик и одна опасная кнопка
		local strip = Widgets.card({ Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 1, -34), ZIndex = 3,
			BackgroundColor3 = C.panel, Outline = 3, Parent = L }, { Widgets.edge(2) })
		label({ Text = "SLOTS  3 / 10  ·  BAG  10 / 50", Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(10, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 15, TextColor3 = C.textDim, ZIndex = 3, Parent = strip })
		ubutton(strip, "CLEAR SLOTS", 134, 26, "danger", book.accent, { Position = UDim2.new(1, -142, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), ZIndex = 3, max = 14 })
		local item = BAG[2]
		local mut = Seeds.mutation(item.mutation)
		local big = Widgets.inset({ Size = UDim2.new(1, 0, 0, 176), ZIndex = 3, Parent = R })
		thumbOr(big, item.biome, item.slot, "seed", { spin = true })
		label({ Text = "???", Size = UDim2.new(1, 0, 0, 32), Position = UDim2.fromOffset(0, 182), TextScaled = true, MaxTextSize = 26, ZIndex = 3, Parent = R })
		label({ Text = "Plant it to find out", Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 214),
			TextScaled = true, MaxTextSize = 13, TextColor3 = C.textDim, ZIndex = 3, Parent = R })
		statLine(R, 238, "Mutation", ("%s ×%d"):format(mut.label, mut.mult), mut.color)
		statLine(R, 272, "Weight", SIZE_LABEL[item.size], C.text)
		ubutton(R, "PLANT", pw, 52, "main", book.accent, { Position = UDim2.new(0, 0, 1, -114), ZIndex = 3, max = 22 })
		ubutton(R, "EQUIP TO SLOTS", pw, 48, "second", book.accent, { Position = UDim2.new(0, 0, 1, -54), ZIndex = 3, max = 18 })
	end

	----------------------------------------------------------------
	-- щиты: три в ряд — закрыто, MENU на индексе, GARDEN на рюкзаке
	----------------------------------------------------------------
	local tb = workspace:FindFirstChild("Testbed") or workspace
	local old = tb:FindFirstChild("MENU_STYLES"); if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "MENU_STYLES"; root.Parent = tb
	local Z = -6500
	local BW, BH = 96, 54          -- 20 пикселей холста на студ
	local boards = {
		{ "Закрыто — корешки по краям", closedState },
		{ "MENU — INDEX", menuIndex },
		{ "GARDEN — BACKPACK", gardenBackpack },
	}
	local floor = Instance.new("Part")
	floor.Name = "Floor"; floor.Anchored = true; floor.Size = Vector3.new(340, 1, 60)
	floor.Position = Vector3.new(0, 0.5, Z + 10); floor.Color = Color3.fromRGB(60, 66, 80); floor.Material = Enum.Material.Slate; floor.Parent = root

	for i, b in ipairs(boards) do
		local x = (i - 2) * (BW + 12)
		local y = 8 + BH / 2
		local board = Instance.new("Part")
		board.Name = ("Board_%d"):format(i); board.Anchored = true; board.CanCollide = false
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
		local ok, err = pcall(b[2], screen)
		if not ok then warn(("[MenuMock] %s: %s"):format(b[1], tostring(err))) end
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
		lbl.Font = Enum.Font.FredokaOne; lbl.TextColor3 = Color3.new(1, 1, 1); lbl.Text = b[1]; lbl.Parent = sg
		local s = Instance.new("UIStroke"); s.Thickness = 3; s.Color = Color3.fromRGB(8, 12, 18); s.Parent = lbl
	end
	print("[MenuMock] MENU_STYLES built")
end
