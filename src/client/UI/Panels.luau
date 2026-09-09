--!strict
-- Panel contents. Numbers here are placeholders: this is the look, not the game.
-- Panels size themselves with scale plus min/max limits so they fit any screen.

local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local State = require(script.Parent.State)
local create = Widgets.create

local Panels = {}

-- Своего значка у каждого из 64 видов нет и не будет до своей художки,
-- поэтому строка опознаётся по биому: этого хватает, чтобы отличить
-- вулканическое от лугового одним взглядом.
local BIOME_GLYPH = { "🌾", "🌴", "🌿", "🪸", "🌸", "🍄", "💎", "🌋" }
local RARITY_COLOR = {
	Common = Theme.color.textDim,
	Uncommon = Color3.fromRGB(126, 220, 128),
	Rare = Color3.fromRGB(104, 186, 250),
	Epic = Color3.fromRGB(206, 132, 250),
	Legendary = Color3.fromRGB(250, 196, 72),
}

local function money(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
Panels.money = money
Panels.biomeGlyph = BIOME_GLYPH

local MIN_PANEL = Vector2.new(300, 230)
local MAX_PANEL = Vector2.new(820, 520)

-- Coloured header, black outline, close button. Returns the root and the body.
local function shell(title: string, glyph: string, accent: Color3, wide: boolean?): (Frame, Frame, Frame)
	local root = Widgets.card({
		Name = "Panel",
		Size = UDim2.fromScale(wide and 0.78 or 0.66, 0.66),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.color.panelDeep,
		Outline = 4,
		Visible = false,
	}, {
		create("UISizeConstraint", { MinSize = MIN_PANEL, MaxSize = wide and Vector2.new(880, 520) or MAX_PANEL }),
	})

	local header = Widgets.card({
		Name = "Header", Size = UDim2.new(1, 0, 0, 52),
		BackgroundColor3 = accent, Outline = 4, Parent = root,
	}, { Widgets.edge(2), Widgets.sheen() })
	-- иконка шапки в таком же гнезде, как на кнопках меню: иначе она одна
	-- во всём интерфейсе лежит наклейкой прямо на заливке
	Widgets.inset({
		Name = "Well", Glyph = glyph, MaxTextSize = 28,
		Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(9, 7), Parent = header,
	})
	Widgets.label({
		Text = title, Size = UDim2.new(1, -116, 1, 0), Position = UDim2.fromOffset(56, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 26, Parent = header,
	})
	local close = Widgets.button({
		Name = "Close", Text = "X", Size = UDim2.fromOffset(40, 32),
		Position = UDim2.new(1, -50, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		MaxTextSize = 22, Accent = Theme.color.danger, Parent = header,
	})
	close.Activated:Connect(function() root.Visible = false end)
	create("Frame", {
		Name = "Rule", Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 1, 0),
		AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Theme.color.ink,
		BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = header,
	})

	-- тело лежит на студовой плите, как в референсе
	local plate = Widgets.studs({
		Name = "Body", Size = UDim2.new(1, -16, 1, -64), Position = UDim2.fromOffset(8, 56), Parent = root,
	})
	Widgets.outline(3).Parent = plate
	local body = create("Frame", {
		Name = "Inner", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = plate,
	}, { Widgets.padding(10) })

	return root, body, header
end

local function scroller(parent: Instance, props: { [string]: any }?): ScrollingFrame
	local p = props or {}
	p.Size = p.Size or UDim2.fromScale(1, 1)
	p.BackgroundTransparency = 1
	p.BorderSizePixel = 0
	p.ScrollBarThickness = 6
	p.ScrollBarImageColor3 = Theme.color.textDim
	p.CanvasSize = UDim2.new()
	p.AutomaticCanvasSize = Enum.AutomaticSize.Y
	p.Parent = parent
	return create("ScrollingFrame", p)
end

----------------------------------------------------------------
-- Shop
----------------------------------------------------------------
function Panels.shop(): Frame
	local root, body = shell("SHOP", "🛒", Theme.color.shop)
	local list = scroller(body)
	-- ширина ячейки в долях: четыре в ряд при любом размере панели.
	-- Фиксированные пиксели наезжали друг на друга на узком экране.
	create("UIGridLayout", {
		CellSize = UDim2.new(0.232, 0, 0, 162),
		CellPadding = UDim2.new(0.019, 0, 0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = list,
	})

	local goods = {
		{ "Bat",        "1,200",   "🏏", false },
		{ "Shovel",     "3,500",   "🪓", false },
		{ "Boots",      "8,000",   "👟", false },
		{ "Backpack +5","24,000",  "🎒", false },
		{ "Sprinkler",  "60,000",  "💧", false },
		{ "Lock +30s",  "150,000", "🔒", false },
		{ "Watering Can","420,000","🚿", true  },
		{ "Greenhouse", "1,800,000","🏠", true },
	}
	for i, g in ipairs(goods) do
		local locked = g[4]
		local cell = Widgets.card({
			LayoutOrder = i, BackgroundColor3 = Theme.color.panel, Outline = 3, Parent = list,
		}, { Widgets.sheen(0.26) })

		local slot = Widgets.inset({
			Size = UDim2.new(1, -20, 0, 62), Position = UDim2.fromOffset(10, 10), Parent = cell,
		})
		Widgets.label({
			Text = locked and "🔒" or g[3], Size = UDim2.fromScale(1, 1), Font = Theme.fontIcon,
			TextScaled = true, MaxTextSize = 44, Shadow = false,
			TextTransparency = locked and 0.45 or 0, Parent = slot,
		})
		Widgets.label({
			Text = g[1], Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 78),
			TextScaled = true, MaxTextSize = 18,
			TextColor3 = locked and Theme.color.locked or Theme.color.text, Parent = cell,
		})
		if locked then
			-- заблокированный товар остаётся видимым, но не кликабельным:
			-- игрок должен понимать, что его ждёт дальше
			local tag = Widgets.card({
				Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 110),
				BackgroundColor3 = Theme.color.panelDeep, Outline = 3, Parent = cell,
			})
			Widgets.label({
				Text = "LOCKED", Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = 16,
				TextColor3 = Theme.color.locked, Parent = tag,
			})
		else
			Widgets.button({
				Text = "$ " .. g[2], Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 110),
				MaxTextSize = 18, Accent = Theme.color.money, Parent = cell,
			})
		end
	end
	return root
end

----------------------------------------------------------------
-- Index: species grid with category tabs and mutation filters
----------------------------------------------------------------
function Panels.index(): Frame
	local root, body = shell("INDEX", "📖", Theme.color.shop, true)

	local TAB_W, FILTER_W = 96, 118

	-- category tabs on the left
	local tabs = create("Frame", {
		Name = "Tabs", Size = UDim2.new(0, TAB_W, 1, -34), BackgroundTransparency = 1, Parent = body,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, t in ipairs({ { "Regular", Theme.color.settings }, { "Event", Theme.color.speed } }) do
		Widgets.button({
			LayoutOrder = i, Text = t[1], Size = UDim2.new(1, 0, 0, 38),
			MaxTextSize = 18, Accent = t[2], Parent = tabs,
		})
	end

	-- mutation filters on the right
	local filters = create("Frame", {
		Name = "Filters", Size = UDim2.new(0, FILTER_W, 1, -34),
		Position = UDim2.new(1, -FILTER_W, 0, 0), BackgroundTransparency = 1, Parent = body,
	})
	local filterList = scroller(filters)
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = filterList })
	for i, m in ipairs(Theme.mutation) do
		local dark = (m.color.R + m.color.G + m.color.B) / 3 < 0.4
		local btn = Widgets.button({
			LayoutOrder = i, Text = m.label, Size = UDim2.new(1, -8, 0, 32),
			MaxTextSize = 16, Accent = m.color, Parent = filterList,
		})
		btn.TextColor3 = dark and Theme.color.text or Theme.color.ink
		local s = btn:FindFirstChildOfClass("UIStroke")
		if s then s.Enabled = dark end
	end

	-- the grid itself
	local gridHost = create("Frame", {
		Name = "Grid", Size = UDim2.new(1, -(TAB_W + FILTER_W + 20), 1, -34),
		Position = UDim2.fromOffset(TAB_W + 10, 0), BackgroundTransparency = 1, Parent = body,
	})
	local grid = scroller(gridHost)
	create("UIGridLayout", {
		CellSize = UDim2.new(0.183, 0, 0, 118), CellPadding = UDim2.new(0.018, 0, 0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid,
	})

	local species = {
		{ "🍎", "Apple",     "$2/s",  true  }, { "🍒", "Cherry",  "$3/s",  true  },
		{ "🍇", "Grape",     "$3/s",  false }, { "🌻", "Sunflower","$4/s", true  },
		{ "🌵", "Cactus",    "$5/s",  false }, { "🍄", "Mushroom","$6/s",  false },
		{ "🌴", "Palm",      "$7/s",  true  }, { "🪸", "Coral",   "$7/s",  false },
		{ "💎", "Crystal",   "$15/s", false }, { "🌶", "Pepper",  "$17/s", false },
		{ "🍍", "Pineapple", "$17/s", true  }, { "🥥", "Coconut", "$18/s", false },
	}
	for i, s in ipairs(species) do
		local known = s[4]
		local cell = Widgets.card({
			LayoutOrder = i, BackgroundColor3 = known and Theme.color.panel or Theme.color.panelDeep,
			Outline = 3, Parent = grid,
		})
		Widgets.label({
			Text = s[3], Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 4),
			TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 15,
			TextColor3 = Theme.color.money, Parent = cell,
		})
		Widgets.label({
			Text = known and s[1] or "?", Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 22),
			Font = Theme.fontIcon, TextScaled = true, MaxTextSize = 44,
			TextColor3 = known and Theme.color.text or Theme.color.locked,
			Shadow = not known, Parent = cell,
		})
		Widgets.label({
			Text = known and s[2] or "???", Size = UDim2.new(1, -6, 0, 18), Position = UDim2.fromOffset(3, 78),
			TextScaled = true, MaxTextSize = 15,
			TextColor3 = known and Theme.color.text or Theme.color.locked, Parent = cell,
		})
	end

	-- selection strip along the bottom
	Widgets.card({
		Name = "Selected", Size = UDim2.new(1, 0, 0, 28), Position = UDim2.new(0, 0, 1, -28),
		BackgroundColor3 = Theme.color.panel, Outline = 3, Parent = body,
	}, {
		Widgets.label({ Text = "SELECTED: NONE", Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = 17 }),
	})

	return root
end

----------------------------------------------------------------
-- Speed: one step at a time, no picking a tier
----------------------------------------------------------------
function Panels.speed(): Frame
	local root, body = shell("SPEED", "⚡", Theme.color.speed)

	-- ускорения ещё нет: первая покупка это x2 за 8 Robux
	local owned = 0
	local next_ = Theme.speedTiers[owned + 1]

	local ownedMult = owned > 0 and Theme.speedTiers[owned].mult or 0
	local badge = Widgets.card({
		Size = UDim2.new(0, 150, 0, 62), Position = UDim2.fromScale(0.5, 0.04),
		AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Theme.color.panelDeep, Outline = 3, Parent = body,
	})
	Widgets.label({
		Text = "NOW", Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 6),
		TextScaled = true, MaxTextSize = 14, TextColor3 = Theme.color.textDim, Parent = badge,
	})
	Widgets.label({
		Text = "x" .. ownedMult, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 22),
		TextScaled = true, MaxTextSize = 32,
		TextColor3 = ownedMult > 0 and Theme.color.speed or Theme.color.locked, Parent = badge,
	})

	if next_ then
		Widgets.label({
			Text = string.format("NEXT:  x%d", next_.mult),
			Size = UDim2.new(1, 0, 0.15, 0), Position = UDim2.fromScale(0, 0.36),
			TextScaled = true, MaxTextSize = 38, Parent = body,
		})
		Widgets.label({
			Text = "Doubles your run speed. Permanent.",
			Size = UDim2.new(1, 0, 0.1, 0), Position = UDim2.fromScale(0, 0.51),
			TextScaled = true, MaxTextSize = 18, TextColor3 = Theme.color.textDim, Parent = body,
		})
		Widgets.button({
			Text = string.format("BUY  R$ %d", next_.robux),
			Size = UDim2.new(0.6, 0, 0.15, 0), Position = UDim2.fromScale(0.5, 0.65),
			AnchorPoint = Vector2.new(0.5, 0), MaxTextSize = 26,
			Accent = Theme.color.robux, Parent = body,
		})
	else
		Widgets.label({
			Text = "MAX SPEED REACHED", Size = UDim2.new(1, 0, 0.2, 0), Position = UDim2.fromScale(0, 0.4),
			TextScaled = true, MaxTextSize = 32, TextColor3 = Theme.color.money, Parent = body,
		})
	end

	-- ladder progress: one pip per step, bought ones lit
	local pips = create("Frame", {
		Name = "Ladder", Size = UDim2.new(0.8, 0, 0.1, 0), Position = UDim2.fromScale(0.5, 0.86),
		AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Parent = body,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, tier in ipairs(Theme.speedTiers) do
		local bought = i <= owned
		Widgets.card({
			LayoutOrder = i, Size = UDim2.fromOffset(56, 26),
			BackgroundColor3 = bought and Theme.color.speed or Theme.color.panel,
			Outline = 2.5, Parent = pips,
		}, {
			Widgets.label({
				Text = "x" .. tier.mult, Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = 15,
				TextColor3 = bought and Theme.color.ink or Theme.color.locked, Shadow = not bought,
			}),
		})
	end

	return root
end

----------------------------------------------------------------
-- Settings
----------------------------------------------------------------
function Panels.settings(): Frame
	local root, body = shell("SETTINGS", "⚙", Theme.color.settings)
	local list = scroller(body)
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

	local options = { { "Music", true }, { "Sound", true }, { "Shadows", true }, { "Low graphics", false }, { "Show names", true } }
	for i, o in ipairs(options) do
		local row = Widgets.card({
			LayoutOrder = i, Size = UDim2.new(1, -10, 0, 46),
			BackgroundColor3 = Theme.color.panel, Outline = 3, Parent = list,
		})
		Widgets.label({
			Text = o[1], Size = UDim2.new(1, -110, 1, 0), Position = UDim2.fromOffset(14, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 19, Parent = row,
		})
		local on = o[2]
		local track = Widgets.card({
			Size = UDim2.fromOffset(72, 30), Position = UDim2.new(1, -86, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5), Radius = 15, Outline = 3,
			BackgroundColor3 = on and Theme.color.shop or Theme.color.panelDeep, Parent = row,
		})
		Widgets.card({
			Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(on and 44 or 4, 3),
			Radius = 12, Outline = 2.5, BackgroundColor3 = Theme.color.text, Parent = track,
		})
	end
	return root
end

----------------------------------------------------------------
-- Growing on your plot
----------------------------------------------------------------
function Panels.growing(): Frame
	local root, body, header = shell("GROWING", "🌱", Theme.color.growing)

	-- вырастить всё разом: покупка за Robux, поэтому кнопка живёт в шапке
	Widgets.button({
		Name = "GrowAll", Text = "GROW ALL  R$ 99", Size = UDim2.fromOffset(150, 32),
		Position = UDim2.new(1, -196, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		MaxTextSize = 17, Accent = Theme.color.storage, Parent = header,
	})
	local count = Widgets.label({
		Name = "Count", Text = "0 / 3", Size = UDim2.fromOffset(80, 24),
		Position = UDim2.new(1, -284, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		TextScaled = true, MaxTextSize = 18, Parent = header,
	})

	local list = scroller(body)
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

	local empty = Widgets.label({
		Name = "Empty", Text = "Nothing planted.\nDig a seed, stand on your plot and press E.",
		Size = UDim2.new(1, -20, 0, 80), Position = UDim2.fromOffset(10, 20),
		TextScaled = true, MaxTextSize = 18, TextColor3 = Theme.color.textDim, Parent = body,
	})

	local rows: { any } = {}

	local function rebuild()
		for _, r in ipairs(rows) do r.row:Destroy() end
		table.clear(rows)
		local snap = State.get()
		count.Text = ("%d / %d"):format(#snap.garden, snap.slots)
		empty.Visible = #snap.garden == 0

		for i, g in ipairs(snap.garden) do
			local row = Widgets.card({
				LayoutOrder = i, Size = UDim2.new(1, -10, 0, 62),
				BackgroundColor3 = Theme.color.panel, Outline = 3, Parent = list,
			}, { Widgets.edge(2), Widgets.sheen(0.3) })
			Widgets.inset({
				Glyph = BIOME_GLYPH[g.biome] or "🌱", MaxTextSize = 30,
				Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(7, 7), Parent = row,
			})
			Widgets.label({ Text = g.label, Size = UDim2.new(1, -230, 0, 22), Position = UDim2.fromOffset(63, 6),
				TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 19, Parent = row })
			local sub = (g.mutation and g.mutation ~= "none") and (g.rarity .. " · " .. g.mutation) or g.rarity
			Widgets.label({ Text = sub, Size = UDim2.new(1, -230, 0, 16), Position = UDim2.fromOffset(63, 27),
				TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 14,
				TextColor3 = RARITY_COLOR[g.rarity] or Theme.color.textDim, Parent = row })
			local bar = Widgets.bar({ Size = UDim2.new(1, -240, 0, 11), Position = UDim2.fromOffset(63, 46),
				Fill = 0, Accent = Theme.color.growing, Parent = row })
			local clock = Widgets.label({ Text = "", Size = UDim2.fromOffset(96, 26), Position = UDim2.new(1, -104, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5), TextScaled = true, MaxTextSize = 18,
				TextColor3 = Theme.color.growing, Parent = row })
			table.insert(rows, { row = row, bar = bar, clock = clock, entry = g })
		end
	end

	-- Полоски дотикивают локально: сервер шлёт слепок только когда что-то
	-- меняется, а между посылками таймер должен идти.
	local function ticker()
		for _, r in ipairs(rows) do
			local age = State.age(r.entry)
			local grow = math.max(1, r.entry.grow)
			local left = grow - age
			r.bar.Fill.Size = UDim2.fromScale(math.clamp(age / grow, 0, 1), 1)
			if left <= 0 then
				r.clock.Text = "$ " .. money(r.entry.sell)
				r.clock.TextColor3 = Color3.fromRGB(140, 240, 130)
				r.bar.Fill.BackgroundColor3 = Color3.fromRGB(140, 240, 130)
			else
				local s = math.floor(left)
				r.clock.Text = s >= 60 and ("%dm %02ds"):format(s // 60, s % 60) or ("%ds"):format(s)
			end
		end
	end

	rebuild()
	State.changed:Connect(rebuild)
	task.spawn(function()
		while root.Parent do
			ticker()
			task.wait(0.25)
		end
	end)
	return root
end

----------------------------------------------------------------
-- Storage: plants that did not fit on the plot
----------------------------------------------------------------
function Panels.backpack(): Frame
	local root, body, header = shell("BACKPACK", "🎒", Theme.color.storage)
	local count = Widgets.label({
		Name = "Count", Text = "0 / 5", Size = UDim2.fromOffset(90, 26),
		Position = UDim2.new(1, -152, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		TextScaled = true, MaxTextSize = 20, Parent = header,
	})

	local list = scroller(body)
	create("UIGridLayout", {
		CellSize = UDim2.new(0.232, 0, 0, 148), CellPadding = UDim2.new(0.019, 0, 0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = list,
	})
	local empty = Widgets.label({
		Name = "Empty", Text = "Backpack is empty.\nGo dig up a seed.",
		Size = UDim2.new(1, -20, 0, 70), Position = UDim2.fromOffset(10, 24),
		TextScaled = true, MaxTextSize = 18, TextColor3 = Theme.color.textDim, Parent = body,
	})

	local cells: { Instance } = {}
	local function rebuild()
		for _, c in ipairs(cells) do c:Destroy() end
		table.clear(cells)
		local snap = State.get()
		count.Text = ("%d / %d"):format(snap.bagUsed, snap.bagSize)
		empty.Visible = snap.bagUsed == 0

		for i, s in ipairs(snap.backpack) do
			local cell = Widgets.card({
				LayoutOrder = i, BackgroundColor3 = Theme.color.panel, Outline = 3, Parent = list,
			}, { Widgets.edge(2), Widgets.sheen(0.3) })
			Widgets.inset({
				Glyph = BIOME_GLYPH[s.biome] or "🌱", MaxTextSize = 38,
				Size = UDim2.new(1, -22, 0, 52), Position = UDim2.fromOffset(11, 8), Parent = cell,
			})
			Widgets.label({ Text = s.label, Size = UDim2.new(1, -6, 0, 22), Position = UDim2.fromOffset(3, 64),
				TextScaled = true, MaxTextSize = 17, Parent = cell })
			Widgets.label({ Text = s.rarity, Size = UDim2.new(1, -6, 0, 16), Position = UDim2.fromOffset(3, 86),
				TextScaled = true, MaxTextSize = 14,
				TextColor3 = RARITY_COLOR[s.rarity] or Theme.color.textDim, Parent = cell })
			local mut = (s.mutation and s.mutation ~= "none") and s.mutation or "—"
			Widgets.label({ Text = mut, Size = UDim2.new(1, -6, 0, 15), Position = UDim2.fromOffset(3, 103),
				TextScaled = true, MaxTextSize = 13, TextColor3 = Theme.color.textDim, Parent = cell })
			Widgets.label({ Text = "$ " .. money(s.sell), Size = UDim2.new(1, -16, 0, 24),
				Position = UDim2.fromOffset(8, 119), TextScaled = true, MaxTextSize = 17,
				TextColor3 = Theme.color.money, Parent = cell })
			table.insert(cells, cell)
		end
	end

	rebuild()
	State.changed:Connect(rebuild)
	return root
end

----------------------------------------------------------------
-- Plants standing on your plot
----------------------------------------------------------------
-- Склад: то, что уже собрано с грядок и ждёт продажи в лавке на площади.
-- Отдельно от рюкзака намеренно: в рюкзаке семечки, которые сажают, здесь
-- растения, которые продают. Одна куча из них читалась бы кашей.
function Panels.storage(): Frame
	local root, body, header = shell("STORAGE", "📦", Theme.color.money)
	local worth = Widgets.label({
		Name = "Worth", Text = "$ 0", Size = UDim2.fromOffset(150, 26),
		Position = UDim2.new(1, -212, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		TextScaled = true, MaxTextSize = 20, TextColor3 = Theme.color.money, Parent = header,
	})

	local list = scroller(body)
	create("UIGridLayout", {
		CellSize = UDim2.new(0.232, 0, 0, 130), CellPadding = UDim2.new(0.019, 0, 0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = list,
	})
	local empty = Widgets.label({
		Name = "Empty", Text = "Nothing harvested yet.\nGrow something, then sell it at the MARKET on the plaza.",
		Size = UDim2.new(1, -20, 0, 80), Position = UDim2.fromOffset(10, 20),
		TextScaled = true, MaxTextSize = 17, TextColor3 = Theme.color.textDim, Parent = body,
	})

	local cells: { Instance } = {}
	local function rebuild()
		for _, c in ipairs(cells) do c:Destroy() end
		table.clear(cells)
		local snap = State.get()
		worth.Text = "$ " .. money(snap.storageWorth or 0)
		empty.Visible = #(snap.storage or {}) == 0
		for i, s in ipairs(snap.storage or {}) do
			local cell = Widgets.card({
				LayoutOrder = i, BackgroundColor3 = Theme.color.panel, Outline = 3, Parent = list,
			}, { Widgets.edge(2), Widgets.sheen(0.3) })
			Widgets.inset({
				Glyph = BIOME_GLYPH[s.biome] or "🌱", MaxTextSize = 36,
				Size = UDim2.new(1, -22, 0, 48), Position = UDim2.fromOffset(11, 8), Parent = cell,
			})
			Widgets.label({ Text = s.label, Size = UDim2.new(1, -6, 0, 21), Position = UDim2.fromOffset(3, 60),
				TextScaled = true, MaxTextSize = 17, Parent = cell })
			local sub = (s.mutation and s.mutation ~= "none") and (s.rarity .. " · " .. s.mutation) or s.rarity
			Widgets.label({ Text = sub, Size = UDim2.new(1, -6, 0, 16), Position = UDim2.fromOffset(3, 81),
				TextScaled = true, MaxTextSize = 13,
				TextColor3 = RARITY_COLOR[s.rarity] or Theme.color.textDim, Parent = cell })
			Widgets.label({ Text = "$ " .. money(s.sell), Size = UDim2.new(1, -16, 0, 24),
				Position = UDim2.fromOffset(8, 100), TextScaled = true, MaxTextSize = 18,
				TextColor3 = Theme.color.money, Parent = cell })
			table.insert(cells, cell)
		end
	end

	rebuild()
	State.changed:Connect(rebuild)
	return root
end

function Panels.garden(): Frame
	local root, body, header = shell("MY GARDEN", "🌴", Theme.color.garden)

	-- сколько мест занято и покупка ещё одного за Robux
	Widgets.label({
		Name = "Slots", Text = "11 / 15 ACTIVE", Size = UDim2.fromOffset(150, 28),
		Position = UDim2.new(1, -320, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		TextScaled = true, MaxTextSize = 19, Parent = header,
	})
	Widgets.button({
		Name = "AddSlot", Text = "+1 SLOT  R$ 149", Size = UDim2.fromOffset(158, 32),
		Position = UDim2.new(1, -160, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		MaxTextSize = 16, Accent = Theme.color.storage, Parent = header,
	})

	local list = scroller(body, { Size = UDim2.new(1, 0, 1, -40) })
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

	local planted = {
		{ "🍎", "Apple Tree",  "Wet",    "$1.2K/s"  },
		{ "🌻", "Sunflower",   "Golden", "$640/s"   },
		{ "🍒", "Cherry",      "Normal", "$3.4K/s"  },
		{ "🍍", "Pineapple",   "Frozen", "$8.1K/s"  },
		{ "🌸", "Sakura",      "Normal", "$24.6K/s" },
		{ "💎", "Diamond",     "Plasma", "$1.9M/s"  },
	}
	for i, p in ipairs(planted) do
		local row = Widgets.card({
			LayoutOrder = i, Size = UDim2.new(1, -10, 0, 54),
			BackgroundColor3 = Theme.color.panel, Outline = 3, Parent = list,
		}, { Widgets.sheen(0.3) })
		local slot = Widgets.card({
			Size = UDim2.fromOffset(42, 42), Position = UDim2.fromOffset(6, 6),
			BackgroundColor3 = Theme.color.panelDeep, Outline = 3, Parent = row,
		})
		Widgets.label({ Text = p[1], Size = UDim2.fromScale(1, 1), Font = Theme.fontIcon,
			TextScaled = true, MaxTextSize = 30, Shadow = false, Parent = slot })
		Widgets.label({ Text = p[2], Size = UDim2.new(1, -230, 0, 20), Position = UDim2.fromOffset(55, 6),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 18, Parent = row })
		Widgets.label({ Text = ("%s   %s"):format(p[3], p[4]), Size = UDim2.new(1, -230, 0, 18),
			Position = UDim2.fromOffset(55, 27), TextXAlignment = Enum.TextXAlignment.Left,
			TextScaled = true, MaxTextSize = 15, TextColor3 = Theme.color.money, Parent = row })
		Widgets.button({ Text = "INFO", Size = UDim2.fromOffset(62, 32),
			Position = UDim2.new(1, -160, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
			MaxTextSize = 16, Accent = Theme.color.index, Parent = row })
		Widgets.button({ Text = "UNEQUIP", Size = UDim2.fromOffset(88, 32),
			Position = UDim2.new(1, -94, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
			MaxTextSize = 15, Accent = Theme.color.danger, Parent = row })
	end

	Widgets.button({
		Name = "EquipBest", Text = "EQUIP BEST", Size = UDim2.new(0, 168, 0, 34),
		Position = UDim2.new(1, -4, 1, -2), AnchorPoint = Vector2.new(1, 1),
		MaxTextSize = 19, Accent = Theme.color.shop, Parent = body,
	})
	return root
end

return Panels
