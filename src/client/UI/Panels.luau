--!strict
-- Содержимое панелей. Данные пока выдуманные: это макет вида, не рабочая механика.

local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local create = Widgets.create

local Panels = {}

local PANEL_SIZE = UDim2.fromOffset(560, 400)

-- Общая оболочка: шапка с названием, крестик, тело
local function shell(title: string, accent: Color3): (Frame, Frame)
	local root = Widgets.card({
		Name = "Panel",
		Size = PANEL_SIZE,
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.color.panel,
		StrokeColor = accent,
		StrokeThickness = 3,
		Visible = false,
	})

	local header = create("Frame", {
		Name = "Header", Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = accent,
		BorderSizePixel = 0, Parent = root,
	}, { Widgets.corner() })
	-- нижние углы шапки прямые
	create("Frame", {
		Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -16),
		BackgroundColor3 = accent, BorderSizePixel = 0, Parent = header,
	})

	Widgets.label({
		Text = title, Size = UDim2.new(1, -60, 1, 0), Position = UDim2.fromOffset(20, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextSize = 26,
		TextColor3 = Color3.fromRGB(22, 28, 38), Outline = false, Parent = header,
	})

	local close = Widgets.button({
		Name = "Close", Text = "X", Size = UDim2.fromOffset(34, 34),
		Position = UDim2.new(1, -44, 0, 9), TextSize = 20,
		Accent = Theme.color.danger, Parent = header,
	})
	close.MouseButton1Click:Connect(function() root.Visible = false end)

	local body = create("Frame", {
		Name = "Body", Size = UDim2.new(1, 0, 1, -52), Position = UDim2.fromOffset(0, 52),
		BackgroundTransparency = 1, Parent = root,
	}, { Widgets.padding(16) })

	return root, body
end

local function scroller(parent: Frame): ScrollingFrame
	return create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 5, ScrollBarImageColor3 = Theme.color.textDim,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = parent,
	})
end

local function grid(parent: Instance, cell: Vector2)
	create("UIGridLayout", {
		CellSize = UDim2.fromOffset(cell.X, cell.Y),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent,
	})
end

local function rows(parent: Instance, gap: number)
	create("UIListLayout", {
		Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent,
	})
end

----------------------------------------------------------------
-- Магазин
----------------------------------------------------------------
function Panels.shop(): Frame
	local root, body = shell("МАГАЗИН", Theme.color.accent)
	local list = scroller(body)
	grid(list, Vector2.new(160, 118))

	local goods = {
		{ "Бита",        "1 200",  "🏏" },
		{ "Лопата",      "3 500",  "🪓" },
		{ "Ботинки",     "8 000",  "👟" },
		{ "Рюкзак +5",   "24 000", "🎒" },
		{ "Лейка",       "60 000", "🪣" },
		{ "Замок +30с", "150 000", "🔒" },
	}
	for i, g in ipairs(goods) do
		local cell = Widgets.card({
			LayoutOrder = i, BackgroundColor3 = Theme.color.panelLight, Radius = 12, StrokeThickness = 2,
			StrokeColor = Theme.color.accent, Parent = list,
		})
		Widgets.label({ Text = g[3], Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 8),
			Font = Theme.fontIcon, TextScaled = true, Parent = cell })
		Widgets.label({ Text = g[1], Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 54),
			TextSize = 16, Parent = cell })
		Widgets.label({ Text = "$ " .. g[2], Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 76),
			TextSize = 16, TextColor3 = Theme.color.money, Parent = cell })
	end
	return root
end

----------------------------------------------------------------
-- Индекс: каталог видов
----------------------------------------------------------------
function Panels.index(): Frame
	local root, body = shell("ИНДЕКС", Theme.color.garden)
	local list = scroller(body)
	grid(list, Vector2.new(102, 102))

	local species = {
		{ "🍎", true }, { "🍒", true }, { "🍇", true }, { "🌻", true }, { "🌵", false },
		{ "🍄", false }, { "🌴", true }, { "🪸", false }, { "💎", false }, { "🌶", false },
		{ "🍍", false }, { "🥥", false },
	}
	for i, s in ipairs(species) do
		local known = s[2]
		local cell = Widgets.card({
			LayoutOrder = i, BackgroundColor3 = known and Theme.color.panelLight or Theme.color.panelDeep,
			Radius = 12, StrokeThickness = 2,
			StrokeColor = known and Theme.color.garden or Theme.color.locked, Parent = list,
		})
		Widgets.label({
			Text = known and s[1] or "?", Size = UDim2.fromScale(1, 1),
			Font = Theme.fontIcon, TextScaled = true,
			TextColor3 = known and Theme.color.text or Theme.color.locked, Parent = cell,
		}, nil)
		create("UIPadding", { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18), Parent = cell })
	end
	return root
end

----------------------------------------------------------------
-- Скорость за Robux. Лестница удваивается на каждом шаге.
----------------------------------------------------------------
function Panels.speed(): Frame
	local root, body = shell("СКОРОСТЬ", Theme.color.speed)
	local list = scroller(body)
	rows(list, 8)

	Widgets.label({
		LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 26), Text = "Множитель к скорости бега. Навсегда.",
		TextSize = 16, TextColor3 = Theme.color.textDim, TextXAlignment = Enum.TextXAlignment.Left, Parent = list,
	})

	-- множитель удваивается, цена тоже
	local tiers = { { 2, 8 }, { 4, 16 }, { 8, 32 }, { 16, 64 }, { 32, 128 } }
	local owned = 1   -- макет: первая ступень как будто куплена

	for i, t in ipairs(tiers) do
		local isOwned = i <= owned
		local row = Widgets.card({
			LayoutOrder = i, Size = UDim2.new(1, -6, 0, 54),
			BackgroundColor3 = Theme.color.panelLight, Radius = 12, StrokeThickness = 2,
			StrokeColor = isOwned and Theme.color.accent or Theme.color.speed, Parent = list,
		})
		Widgets.label({
			Text = "⚡", Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(8, 5),
			Font = Theme.fontIcon, TextScaled = true, Parent = row,
		})
		Widgets.label({
			Text = string.format("%dx скорость", t[1]), Size = UDim2.new(0, 200, 1, 0),
			Position = UDim2.fromOffset(58, 0), TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = 20, Parent = row,
		})
		if isOwned then
			Widgets.label({
				Text = "КУПЛЕНО", Size = UDim2.fromOffset(130, 34), Position = UDim2.new(1, -140, 0, 10),
				TextSize = 17, TextColor3 = Theme.color.accent, Parent = row,
			})
		else
			Widgets.button({
				Text = string.format("R$ %d", t[2]), Size = UDim2.fromOffset(130, 34),
				Position = UDim2.new(1, -140, 0, 10), TextSize = 18,
				Accent = Theme.color.robux, Parent = row,
			})
		end
	end
	return root
end

----------------------------------------------------------------
-- Настройки
----------------------------------------------------------------
function Panels.settings(): Frame
	local root, body = shell("НАСТРОЙКИ", Theme.color.textDim)
	local list = scroller(body)
	rows(list, 8)

	local options = { { "Музыка", true }, { "Звуки", true }, { "Тени", true }, { "Низкая графика", false }, { "Показывать ники", true } }
	for i, o in ipairs(options) do
		local row = Widgets.card({
			LayoutOrder = i, Size = UDim2.new(1, -6, 0, 48),
			BackgroundColor3 = Theme.color.panelLight, Radius = 12, StrokeThickness = 2,
			StrokeColor = Theme.color.panelLight, Parent = list,
		})
		Widgets.label({
			Text = o[1], Size = UDim2.new(1, -110, 1, 0), Position = UDim2.fromOffset(16, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextSize = 19, Parent = row,
		})
		local on = o[2]
		local track = create("Frame", {
			Size = UDim2.fromOffset(70, 30), Position = UDim2.new(1, -86, 0, 9),
			BackgroundColor3 = on and Theme.color.accent or Theme.color.panelDeep,
			BorderSizePixel = 0, Parent = row,
		}, { Widgets.corner(15) })
		create("Frame", {
			Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(on and 43 or 3, 3),
			BackgroundColor3 = Color3.fromRGB(250, 252, 255), BorderSizePixel = 0, Parent = track,
		}, { Widgets.corner(12) })
	end
	return root
end

----------------------------------------------------------------
-- Растущие семечки на базе
----------------------------------------------------------------
function Panels.growing(): Frame
	local root, body = shell("РАСТЁТ НА БАЗЕ", Theme.color.seed)
	local list = scroller(body)
	rows(list, 8)

	local growing = {
		{ "🍎", "Яблоня",     "Мокрая",   0.82, "2:14" },
		{ "🍒", "Вишня",      "Обычная",  0.45, "9:07" },
		{ "🌻", "Подсолнух",  "Золотая",  0.13, "27:40" },
	}
	for i, g in ipairs(growing) do
		local row = Widgets.card({
			LayoutOrder = i, Size = UDim2.new(1, -6, 0, 74),
			BackgroundColor3 = Theme.color.panelLight, Radius = 12, StrokeThickness = 2,
			StrokeColor = Theme.color.seed, Parent = list,
		})
		Widgets.label({ Text = g[1], Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(10, 11),
			Font = Theme.fontIcon, TextScaled = true, Parent = row })
		Widgets.label({ Text = g[2], Size = UDim2.new(0, 220, 0, 24), Position = UDim2.fromOffset(70, 10),
			TextXAlignment = Enum.TextXAlignment.Left, TextSize = 19, Parent = row })
		Widgets.label({ Text = g[3], Size = UDim2.new(0, 220, 0, 20), Position = UDim2.fromOffset(70, 32),
			TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, TextColor3 = Theme.color.textDim, Parent = row })
		Widgets.bar({ Size = UDim2.new(1, -170, 0, 10), Position = UDim2.fromOffset(70, 56),
			Fill = g[4], Accent = Theme.color.seed, Parent = row })
		Widgets.label({ Text = g[5], Size = UDim2.fromOffset(84, 30), Position = UDim2.new(1, -94, 0, 22),
			TextSize = 20, TextColor3 = Theme.color.seed, Parent = row })
	end
	return root
end

----------------------------------------------------------------
-- Склад: то, что не влезло на базу
----------------------------------------------------------------
function Panels.storage(): Frame
	local root, body = shell("СКЛАД", Theme.color.storage)
	local list = scroller(body)
	grid(list, Vector2.new(122, 140))

	local stock = {
		{ "🍎", "Яблоня",    "Крупная" }, { "🍇", "Виноград",  "Мокрый" },
		{ "🌵", "Кактус",    "Обычный" }, { "🍄", "Гриб",      "Светящийся" },
		{ "🌴", "Пальма",    "Гигант" },  { "🪸", "Коралл",    "Радужный" },
	}
	for i, s in ipairs(stock) do
		local cell = Widgets.card({
			LayoutOrder = i, BackgroundColor3 = Theme.color.panelLight, Radius = 12, StrokeThickness = 2,
			StrokeColor = Theme.color.storage, Parent = list,
		})
		Widgets.label({ Text = s[1], Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 8),
			Font = Theme.fontIcon, TextScaled = true, Parent = cell })
		Widgets.label({ Text = s[2], Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 56),
			TextSize = 16, Parent = cell })
		Widgets.label({ Text = s[3], Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 74),
			TextSize = 14, TextColor3 = Theme.color.textDim, Parent = cell })
		Widgets.button({ Text = "В РУКИ", Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 100),
			TextSize = 15, Accent = Theme.color.storage, Parent = cell })
	end
	return root
end

----------------------------------------------------------------
-- Растения, уже стоящие на базе
----------------------------------------------------------------
function Panels.garden(): Frame
	local root, body = shell("НА БАЗЕ", Theme.color.garden)
	local list = scroller(body)
	grid(list, Vector2.new(122, 140))

	local planted = {
		{ "🍎", "Яблоня",    "$ 1.2K/с" }, { "🌻", "Подсолнух", "$ 640/с" },
		{ "🍒", "Вишня",     "$ 3.4K/с" }, { "🍍", "Ананас",    "$ 8.1K/с" },
	}
	for i, p in ipairs(planted) do
		local cell = Widgets.card({
			LayoutOrder = i, BackgroundColor3 = Theme.color.panelLight, Radius = 12, StrokeThickness = 2,
			StrokeColor = Theme.color.garden, Parent = list,
		})
		Widgets.label({ Text = p[1], Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 8),
			Font = Theme.fontIcon, TextScaled = true, Parent = cell })
		Widgets.label({ Text = p[2], Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 56),
			TextSize = 16, Parent = cell })
		Widgets.label({ Text = p[3], Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 74),
			TextSize = 14, TextColor3 = Theme.color.money, Parent = cell })
		Widgets.button({ Text = "СНЯТЬ", Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 100),
			TextSize = 15, Accent = Theme.color.danger, Parent = cell })
	end
	return root
end

return Panels
