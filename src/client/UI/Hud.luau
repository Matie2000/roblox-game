--!strict
-- Постоянный интерфейс: таймер, две выдвижные менюшки, скорость и деньги.
-- Пока это макет вида: кнопки открывают панели, но игровых данных за ними нет.

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local Panels = require(script.Parent.Panels)
local create = Widgets.create

local Hud = {}

local RESET_PERIOD = 300      -- пять минут между респавнами семечек
local COL_W = Theme.iconSize  -- ширина колонки иконок
local ARROW_W = 40
local GAP = 6
local HIDDEN = COL_W + GAP + 12  -- насколько колонка уезжает за экран, с запасом на обводку

local SLIDE = TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

----------------------------------------------------------------
local function makeTimer(parent: Instance): TextLabel
	local card = Widgets.card({
		Name = "Timer",
		Size = UDim2.fromOffset(190, 56),
		Position = UDim2.new(0.5, 0, 0, 12),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.color.panel,
		StrokeColor = Theme.color.seed,
		StrokeThickness = 3,
		Parent = parent,
	})
	Widgets.label({
		Text = "СЛЕДУЮЩИЙ СПАВН",
		Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 6),
		TextSize = 12, TextColor3 = Theme.color.textDim, Parent = card,
	})
	local value = Widgets.label({
		Name = "Value", Text = "5:00",
		Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 21),
		TextSize = 28, TextColor3 = Theme.color.seed, Parent = card,
	})
	return value
end

----------------------------------------------------------------
-- Выдвижная колонка с иконками. side = -1 слева, 1 справа.
----------------------------------------------------------------
type Entry = { glyph: string, accent: Color3, panel: () -> Frame }

local function makeMenu(parent: Instance, side: number, entries: { Entry }, host: Frame)
	local width = COL_W + GAP + ARROW_W
	local openX = 8
	local closedX = openX - HIDDEN

	local container = create("Frame", {
		Name = side < 0 and "LeftMenu" or "RightMenu",
		Size = UDim2.fromOffset(width, #entries * (Theme.iconSize + Theme.iconGap) + 20),
		Position = side < 0 and UDim2.new(0, closedX, 0.5, 0) or UDim2.new(1, -closedX, 0.5, 0),
		AnchorPoint = Vector2.new(side < 0 and 0 or 1, 0.5),
		BackgroundTransparency = 1,
		Parent = parent,
	})

	-- колонка иконок
	local column = create("Frame", {
		Name = "Column",
		Size = UDim2.fromOffset(COL_W, container.Size.Y.Offset),
		Position = side < 0 and UDim2.fromOffset(0, 0) or UDim2.new(1, -COL_W, 0, 0),
		BackgroundTransparency = 1,
		Parent = container,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, Theme.iconGap),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})

	for i, entry in ipairs(entries) do
		local panel = entry.panel()
		panel.Parent = host
		local btn = Widgets.iconButton({
			Name = "Icon" .. i, LayoutOrder = i,
			Size = UDim2.fromOffset(Theme.iconSize, Theme.iconSize),
			Glyph = entry.glyph, Accent = entry.accent, Parent = column,
		})
		btn.MouseButton1Click:Connect(function()
			local wasVisible = panel.Visible
			for _, other in ipairs(host:GetChildren()) do
				if other:IsA("Frame") then other.Visible = false end
			end
			panel.Visible = not wasVisible
		end)
	end

	-- стрелка
	local arrow = Widgets.card({
		Name = "Arrow",
		Size = UDim2.fromOffset(ARROW_W, 84),
		Position = side < 0 and UDim2.new(1, -ARROW_W, 0.5, 0) or UDim2.fromOffset(0, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Theme.color.panel,
		StrokeColor = Theme.color.stroke,
		StrokeThickness = 2.5,
		Radius = 12,
		Parent = container,
	})
	if side > 0 then
		arrow.Position = UDim2.new(0, 0, 0.5, 0)
	else
		arrow.Position = UDim2.new(1, -ARROW_W, 0.5, 0)
	end

	local glyph = Widgets.label({
		Name = "Glyph",
		Text = side < 0 and ">" or "<",
		Size = UDim2.fromScale(1, 1), TextSize = 30, Parent = arrow,
	})

	local hit = create("TextButton", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, Parent = arrow,
	})

	local open = false
	hit.MouseButton1Click:Connect(function()
		open = not open
		local x = open and openX or closedX
		TweenService:Create(container, SLIDE, {
			Position = side < 0 and UDim2.new(0, x, 0.5, 0) or UDim2.new(1, -x, 0.5, 0),
		}):Play()
		if side < 0 then
			glyph.Text = open and "<" or ">"
		else
			glyph.Text = open and ">" or "<"
		end
		if not open then
			for _, other in ipairs(host:GetChildren()) do
				if other:IsA("Frame") then other.Visible = false end
			end
		end
	end)
end

----------------------------------------------------------------
-- Скорость и деньги внизу слева
----------------------------------------------------------------
local function makeStat(parent: Instance, order: number, glyph: string, value: string, accent: Color3): TextLabel
	local card = Widgets.card({
		Name = "Stat" .. order,
		Size = UDim2.fromOffset(196, 42),
		Position = UDim2.new(0, 16, 1, -(24 + (order - 1) * 50)),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Theme.color.panel,
		StrokeColor = accent,
		StrokeThickness = 2.5,
		Radius = 21,
		Parent = parent,
	})
	Widgets.label({
		Text = glyph, Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(8, 6),
		Font = Theme.fontIcon, TextScaled = true, Parent = card,
	})
	local lbl = Widgets.label({
		Name = "Value", Text = value,
		Size = UDim2.new(1, -84, 1, 0), Position = UDim2.fromOffset(42, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextSize = 21,
		TextColor3 = accent, Parent = card,
	})
	Widgets.button({
		Text = "+", Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -38, 0, 5),
		TextSize = 24, Accent = accent, Parent = card,
	})
	return lbl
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

	local timerValue = makeTimer(gui)

	-- панели живут отдельным слоем поверх всего
	local host = create("Frame", {
		Name = "Panels", Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, ZIndex = 5, Parent = gui,
	})

	makeMenu(gui, -1, {
		{ glyph = "🛒", accent = Theme.color.accent,  panel = Panels.shop },
		{ glyph = "📖", accent = Theme.color.garden,  panel = Panels.index },
		{ glyph = "⚡", accent = Theme.color.speed,   panel = Panels.speed },
		{ glyph = "⚙", accent = Theme.color.textDim, panel = Panels.settings },
	}, host)

	makeMenu(gui, 1, {
		{ glyph = "🌱", accent = Theme.color.seed,    panel = Panels.growing },
		{ glyph = "🎒", accent = Theme.color.storage, panel = Panels.storage },
		{ glyph = "🌴", accent = Theme.color.garden,  panel = Panels.garden },
	}, host)

	makeStat(gui, 1, "💵", "$ 0", Theme.color.money)
	makeStat(gui, 2, "👟", "x1", Theme.color.speed)

	-- Таймер общий для всех: считаем от серверного времени, без сетевых сообщений
	task.spawn(function()
		while gui.Parent do
			local left = RESET_PERIOD - (workspace:GetServerTimeNow() % RESET_PERIOD)
			timerValue.Text = string.format("%d:%02d", math.floor(left / 60), math.floor(left % 60))
			timerValue.TextColor3 = (left <= 15) and Theme.color.danger or Theme.color.seed
			task.wait(0.25)
		end
	end)
end

return Hud
