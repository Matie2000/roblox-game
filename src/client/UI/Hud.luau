--!strict
-- Persistent HUD: respawn timer, two sliding menus, speed and money.
-- Placeholder data for now — this is the layout and the look.

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local Panels = require(script.Parent.Panels)
local Responsive = require(script.Parent.Responsive)
local create = Widgets.create

local Hud = {}

local RESET_PERIOD = 300          -- five minutes between seed respawns
local BTN_W, BTN_H = 178, 56
local COL_W = BTN_W + 14      -- плита выступает из-под кнопок рамкой
local ARROW_W = 46
local GAP = 8

local SLIDE = TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

local function formatLeft(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 60 then
		return string.format("in %dm %02ds", s // 60, s % 60)
	end
	return string.format("in %ds", s)
end

----------------------------------------------------------------
-- Таймер: такой же кирпич, как кнопки, а не полупрозрачная полоска.
--
-- Иконка и текст лежат в горизонтальной раскладке по центру, поэтому пара
-- всегда стоит симметрично коробке. Раньше иконка была приколочена к левому
-- краю, а текст выровнен влево: на «in 5m 00s» смотрелось терпимо, а на
-- «in 9s» справа зияла половина плашки.
----------------------------------------------------------------
local function makeTimer(parent: Instance): (TextLabel, Frame)
	local bar = Widgets.card({
		Name = "Timer",
		Size = UDim2.fromOffset(214, 52),
		Position = UDim2.new(0.5, 0, 0, 12),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.color.panelDeep,
		Parent = parent,
	}, {
		Widgets.edge(2),
		Widgets.bevel(6),
	})

	-- Раскладка живёт на своей рамке: UIListLayout расставляет всех детей
	-- подряд, и повешенный прямо на кирпич он утащил бы в строку кромку,
	-- блик и фаску.
	local row = create("Frame", {
		Name = "Row", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = bar,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 9),
		}),
	})

	-- Песочные часы вместо месяца: месяц был снят с чужой игры один в один.
	Widgets.inset({
		Name = "Icon", Glyph = "⏳", MaxTextSize = 24, LayoutOrder = 1,
		Size = UDim2.fromOffset(34, 34), Parent = row,
	})
	-- AutomaticSize вместо TextScaled: строка должна мерить сама себя, иначе
	-- раскладке нечего центрировать.
	local value = Widgets.label({
		Name = "Value", Text = "in 5m 00s", LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X,
		TextSize = 26, Parent = row,
	})
	return value, bar
end

----------------------------------------------------------------
-- Sliding menu. side = -1 on the left, 1 on the right.
-- The arrow always stays fully on screen; only the column slides away,
-- otherwise the tap target sits half outside the viewport and gets lost.
----------------------------------------------------------------
type Entry = { glyph: string, label: string, sub: string?, accent: Color3, panel: () -> Frame }

local function makeMenu(parent: Instance, side: number, entries: { Entry }, host: Frame): Frame
	local left = side < 0
	local width = COL_W + GAP + ARROW_W
	local height = #entries * (BTN_H + GAP) + 14

	local container = create("Frame", {
		Name = left and "LeftMenu" or "RightMenu",
		Size = UDim2.fromOffset(width, height),
		Position = left and UDim2.new(0, 10, 0.5, 0) or UDim2.new(1, -10, 0.5, 0),
		AnchorPoint = Vector2.new(left and 0 or 1, 0.5),
		BackgroundTransparency = 1,
		Parent = parent,
	})

	local edge = left and 0 or 1
	local function at(offset: number): UDim2
		return UDim2.new(edge, left and offset or -offset, 0.5, 0)
	end

	local COLUMN_OPEN, COLUMN_SHUT = at(0), at(-(COL_W + 20))
	local ARROW_OPEN, ARROW_SHUT = at(COL_W + GAP), at(0)

	-- Кнопки лежат на студовой плите, а не висят в воздухе: в зазорах между
	-- ними видны швы, и колонка читается кладкой, а не списком строк.
	local column = create("Frame", {
		Name = "Column", Size = UDim2.fromOffset(COL_W, height),
		Position = COLUMN_SHUT, AnchorPoint = Vector2.new(edge, 0.5),
		BackgroundTransparency = 1, Parent = container,
	})
	local plate = Widgets.studs({ Name = "Plate", Size = UDim2.fromScale(1, 1), Parent = column })
	Widgets.outline(4).Parent = plate
	Widgets.edge(2).Parent = plate
	Widgets.bevel(6).Parent = plate

	local list = create("Frame", {
		Name = "List", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = column,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})

	for i, entry in ipairs(entries) do
		local panel = entry.panel()
		panel.Parent = host
		local btn = Widgets.menuButton({
			Name = "Btn" .. i, LayoutOrder = i, Size = UDim2.fromOffset(BTN_W, BTN_H),
			Glyph = entry.glyph, Label = entry.label, Sub = entry.sub,
			Accent = entry.accent, Parent = list,
		})
		-- Activated covers mouse, touch and gamepad in one event
		btn.Activated:Connect(function()
			local wasVisible = panel.Visible
			for _, other in ipairs(host:GetChildren()) do
				if other:IsA("Frame") then other.Visible = false end
			end
			panel.Visible = not wasVisible
		end)
	end

	local arrow = Widgets.card({
		Name = "Arrow", Size = UDim2.fromOffset(ARROW_W, 92),
		Position = ARROW_SHUT, AnchorPoint = Vector2.new(edge, 0.5),
		BackgroundColor3 = Theme.color.panel, Outline = 4, Parent = container,
	}, {
		Widgets.edge(2),
		Widgets.bevel(6),
		create("UISizeConstraint", { MinSize = Vector2.new(44, 44) }),
	})
	-- насечка на язычке: три точки, за которые «берёшься», чтобы выдвинуть
	for i = -1, 1 do
		create("Frame", {
			Name = "Grip", Size = UDim2.fromOffset(5, 5),
			Position = UDim2.new(0.5, -2.5, 0.5, i * 9 + 20), BackgroundColor3 = Theme.color.ink,
			BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = arrow,
		})
	end
	local glyph = Widgets.label({
		Name = "Glyph", Text = left and ">" or "<",
		Size = UDim2.new(1, 0, 0.62, 0), Position = UDim2.fromOffset(0, 4),
		TextScaled = true, MaxTextSize = 34, Parent = arrow,
	})
	local hit = create("TextButton", {
		Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, Parent = arrow,
	})

	local open = false
	hit.Activated:Connect(function()
		open = not open
		TweenService:Create(column, SLIDE, { Position = open and COLUMN_OPEN or COLUMN_SHUT }):Play()
		TweenService:Create(arrow, SLIDE, { Position = open and ARROW_OPEN or ARROW_SHUT }):Play()
		glyph.Text = left == open and "<" or ">"
		if not open then
			for _, other in ipairs(host:GetChildren()) do
				if other:IsA("Frame") then other.Visible = false end
			end
		end
	end)

	return container
end

----------------------------------------------------------------
-- Скорость и деньги, слева внизу, над стандартным рюкзаком.
--
-- Раньше это были две отдельные пилюли, висевшие сами по себе, и читались
-- они строками из приложения. Теперь обе лежат на одной студовой плите
-- с общей рамкой: один предмет вместо двух, и тот же язык, что у колонок.
----------------------------------------------------------------
local STAT_W, STAT_H = 216, 46

local function makeStats(parent: Instance, speedText: string): (Frame, TextLabel, TextLabel)
	local box = Widgets.studs({
		Name = "Stats", Size = UDim2.fromOffset(STAT_W, STAT_H * 2 + 16),
		Position = UDim2.new(0, 12, 1, -12), AnchorPoint = Vector2.new(0, 1),
		Parent = parent,
	})
	Widgets.outline(4).Parent = box
	Widgets.edge(2).Parent = box
	Widgets.bevel(6).Parent = box

	local list = create("Frame", {
		Name = "List", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = box,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})

	local function row(order: number, glyph: string, text: string, accent: Color3): TextLabel
		local card = Widgets.card({
			LayoutOrder = order, Size = UDim2.fromOffset(STAT_W - 14, STAT_H),
			BackgroundColor3 = Theme.color.panelDeep, Outline = 3, Parent = list,
		}, {
			Widgets.edge(2),
			Widgets.bevel(4),
		})
		Widgets.inset({
			Name = "Well", Glyph = glyph, MaxTextSize = 24,
			Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(6, 6), Parent = card,
		})
		local value = Widgets.label({
			Name = "Value", Text = text,
			Size = UDim2.new(1, -100, 1, 0), Position = UDim2.fromOffset(48, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 22,
			TextColor3 = accent, Parent = card,
		})
		Widgets.button({
			Text = "+", Size = UDim2.fromOffset(38, 32), Position = UDim2.new(1, -44, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5), MaxTextSize = 26, Accent = accent, Parent = card,
		})
		return value
	end

	local speed = row(1, "👟", speedText, Theme.color.speed)
	local money = row(2, "💰", "$ 0", Theme.color.money)
	return box, speed, money
end

----------------------------------------------------------------
function Hud.start()
	local player = Players.LocalPlayer
	local gui = create("ScreenGui", {
		Name = "Hud",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})

	local timerValue, timerBar = makeTimer(gui)

	local host = create("Frame", {
		Name = "Panels", Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, ZIndex = 5, Parent = gui,
	})

	-- Speed is bought one step at a time, so the button always shows the next step.
	-- Ускорения на старте нет, поэтому первая покупка это x2.
	local ownedTier = 0
	local nextTier = Theme.speedTiers[ownedTier + 1]

	local leftMenu = makeMenu(gui, -1, {
		{ glyph = "🛒", label = "Shop",     accent = Theme.color.shop,     panel = Panels.shop },
		{ glyph = "📖", label = "Index",    accent = Theme.color.index,    panel = Panels.index },
		{ glyph = "⚡", label = nextTier and string.format("x%d Speed", nextTier.mult) or "Max Speed",
		  sub = nextTier and string.format("R$ %d", nextTier.robux) or nil,
		  accent = Theme.color.speed,    panel = Panels.speed },
		{ glyph = "⚙", label = "Settings", accent = Theme.color.settings, panel = Panels.settings },
	}, host)

	local rightMenu = makeMenu(gui, 1, {
		{ glyph = "🌱", label = "Growing", accent = Theme.color.growing, panel = Panels.growing },
		{ glyph = "🎒", label = "Storage", accent = Theme.color.storage, panel = Panels.storage },
		{ glyph = "🌴", label = "Garden",  accent = Theme.color.garden,  panel = Panels.garden },
	}, host)

	-- множитель рядом со скоростью это уже купленная ступень, на старте нулевая
	local ownedMult = ownedTier > 0 and Theme.speedTiers[ownedTier].mult or 0
	local statsBox = makeStats(gui, string.format("0 (x%d)", ownedMult))

	-- Each cluster scales around its own anchor so nothing drifts off screen
	Responsive.attach(timerBar)
	Responsive.attach(leftMenu)
	Responsive.attach(rightMenu)
	Responsive.attach(statsBox)
	Responsive.start(gui)

	-- One clock for everyone: server time modulo the period, no networking
	task.spawn(function()
		while gui.Parent do
			local left = RESET_PERIOD - (workspace:GetServerTimeNow() % RESET_PERIOD)
			timerValue.Text = formatLeft(left)
			timerValue.TextColor3 = (left <= 15) and Theme.color.danger or Theme.color.text
			task.wait(0.25)
		end
	end)
end

return Hud
