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
local BTN_W, BTN_H = 170, 52
local ARROW_W = 40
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
-- Timer: a translucent strip, no frame. Fades out towards both ends.
----------------------------------------------------------------
local function makeTimer(parent: Instance): (TextLabel, Frame)
	local bar = create("Frame", {
		Name = "Timer",
		Size = UDim2.fromOffset(230, 44),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(14, 18, 26),
		BackgroundTransparency = 0.42,
		BorderSizePixel = 0,
		Parent = parent,
	}, {
		Widgets.corner(10),
		create("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.22, 0),
				NumberSequenceKeypoint.new(0.78, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})

	-- placeholder icon, swapped for artwork later
	Widgets.label({
		Name = "Icon", Text = "🌙", Font = Theme.fontIcon,
		Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(14, 5),
		TextScaled = true, MaxTextSize = 30, Shadow = false, Parent = bar,
	})
	local value = Widgets.label({
		Name = "Value", Text = "in 5m 00s",
		Size = UDim2.new(1, -58, 1, 0), Position = UDim2.fromOffset(52, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = true, MaxTextSize = 28, Parent = bar,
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
	local width = BTN_W + GAP + ARROW_W
	local height = #entries * (BTN_H + GAP) + 12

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

	local COLUMN_OPEN, COLUMN_SHUT = at(0), at(-(BTN_W + 20))
	local ARROW_OPEN, ARROW_SHUT = at(BTN_W + GAP), at(0)

	local column = create("Frame", {
		Name = "Column", Size = UDim2.fromOffset(BTN_W, height),
		Position = COLUMN_SHUT, AnchorPoint = Vector2.new(edge, 0.5),
		BackgroundTransparency = 1, Parent = container,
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
			Accent = entry.accent, Parent = column,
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
		Name = "Arrow", Size = UDim2.fromOffset(ARROW_W, 76),
		Position = ARROW_SHUT, AnchorPoint = Vector2.new(edge, 0.5),
		BackgroundColor3 = Theme.color.panel, Outline = 3.5, Parent = container,
	}, {
		create("UISizeConstraint", { MinSize = Vector2.new(40, 44) }),
	})
	local glyph = Widgets.label({
		Name = "Glyph", Text = left and ">" or "<",
		Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = 30, Parent = arrow,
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
-- Speed and money, bottom left, above the default backpack
----------------------------------------------------------------
local function makeStats(parent: Instance, speedText: string): (Frame, TextLabel, TextLabel)
	local box = create("Frame", {
		Name = "Stats", Size = UDim2.fromOffset(210, 100),
		Position = UDim2.new(0, 12, 1, -12), AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 1, Parent = parent,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
		}),
	})

	local function row(order: number, glyph: string, text: string, accent: Color3): TextLabel
		local card = Widgets.card({
			LayoutOrder = order, Size = UDim2.fromOffset(210, 44),
			BackgroundColor3 = Theme.color.panelDeep, Radius = 22, Outline = 3.5, Parent = box,
		})
		Widgets.label({
			Text = glyph, Font = Theme.fontIcon, Size = UDim2.fromOffset(30, 30),
			Position = UDim2.fromOffset(9, 7), TextScaled = true, MaxTextSize = 26, Shadow = false, Parent = card,
		})
		local value = Widgets.label({
			Name = "Value", Text = text,
			Size = UDim2.new(1, -88, 1, 0), Position = UDim2.fromOffset(44, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 22,
			TextColor3 = accent, Parent = card,
		})
		Widgets.button({
			Text = "+", Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -40, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5), MaxTextSize = 26, Accent = accent, Parent = card,
		})
		return value
	end

	local speed = row(1, "👟", speedText, Theme.color.speed)
	local money = row(2, "💵", "$ 0", Theme.color.money)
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
