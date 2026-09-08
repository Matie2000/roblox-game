--!strict
-- Chunky pixel-style building blocks: flat fills, thick black outlines,
-- bold white text with a hard shadow. Nothing game-specific lives here.

local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)

local Widgets = {}

-- Short form for building instances: create("Frame", { ... }, { children })
function Widgets.create(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	local parent = nil
	for key, value in pairs(props or {}) do
		if key == "Parent" then
			parent = value
		else
			(inst :: any)[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local create = Widgets.create

function Widgets.corner(radius: number?): UICorner
	return create("UICorner", { CornerRadius = UDim.new(0, radius or Theme.corner) })
end

-- Black border. Thickness stays in pixels on purpose: ScaledSize combined with
-- a UIScale on the same subtree blows the stroke up into huge black blobs.
function Widgets.outline(thickness: number?, color: Color3?): UIStroke
	return create("UIStroke", {
		Color = color or Theme.color.ink,
		Thickness = thickness or Theme.outline,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Widgets.padding(all: number): UIPadding
	return create("UIPadding", {
		PaddingTop = UDim.new(0, all), PaddingBottom = UDim.new(0, all),
		PaddingLeft = UDim.new(0, all), PaddingRight = UDim.new(0, all),
	})
end

-- Bold white text with a hard black edge, the way arcade UI reads.
function Widgets.label(props: { [string]: any }): TextLabel
	local shadow = props.Shadow ~= false
	local maxSize = props.MaxTextSize
	props.Shadow, props.MaxTextSize = nil, nil

	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Theme.font
	props.TextColor3 = props.TextColor3 or Theme.color.text
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center

	local lbl = create("TextLabel", props)
	if shadow then
		create("UIStroke", { Color = Theme.color.ink, Thickness = 2.4, Parent = lbl })
	end
	if props.TextScaled and maxSize then
		create("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 10, Parent = lbl })
	end
	return lbl
end

-- Flat panel with the black border
function Widgets.card(props: { [string]: any }, children: { Instance }?): Frame
	local kids = { Widgets.corner(props.Radius), Widgets.outline(props.Outline) }
	for _, c in ipairs(children or {}) do table.insert(kids, c) end
	props.Radius, props.Outline = nil, nil
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.color.panel
	props.BorderSizePixel = 0
	return create("Frame", props, kids)
end

-- Press feedback that never changes Size: inside a UIListLayout a resize
-- reflows the column and the button slides out from under the finger.
local function pressable(button: GuiButton, fill: Frame)
	local base = fill.BackgroundTransparency
	local function to(alpha: number, time: number)
		TweenService:Create(fill, TweenInfo.new(time, Enum.EasingStyle.Quad), { BackgroundTransparency = alpha }):Play()
	end
	button.MouseEnter:Connect(function() to(base + 0.12, 0.1) end)
	button.MouseLeave:Connect(function() to(base, 0.1) end)
	button.MouseButton1Down:Connect(function() to(base - 0.18, 0.05) end)
	button.MouseButton1Up:Connect(function() to(base + 0.12, 0.08) end)
end

-- Wide button: colour block, icon on the left, label next to it.
-- Minimum 44px tall so it stays tappable on phones.
function Widgets.menuButton(props: { [string]: any }): TextButton
	local accent = props.Accent or Theme.color.shop
	local glyph = props.Glyph or "?"
	local text = props.Label or ""
	local sub = props.Sub
	props.Accent, props.Glyph, props.Label, props.Sub = nil, nil, nil, nil

	props.BackgroundColor3 = accent
	props.AutoButtonColor = false
	props.Text = ""
	props.BorderSizePixel = 0

	local button = create("TextButton", props, {
		Widgets.corner(),
		Widgets.outline(),
		create("UISizeConstraint", { MinSize = Vector2.new(44, 44) }),
		-- lighter top half, the classic plastic-brick shading
		create("Frame", {
			Name = "Sheen", Size = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.82, BorderSizePixel = 0,
		}, { Widgets.corner() }),
		create("Frame", {
			Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1, BorderSizePixel = 0,
		}, { Widgets.corner() }),
	})

	Widgets.label({
		Name = "Glyph", Text = glyph, Font = Theme.fontIcon,
		Size = UDim2.new(0, 40, 0.72, 0), Position = UDim2.new(0, 8, 0.14, 0),
		TextScaled = true, MaxTextSize = 34, Shadow = false, Parent = button,
	})
	Widgets.label({
		Name = "Label", Text = text,
		Size = UDim2.new(1, -56, sub and 0.55 or 1, 0),
		Position = UDim2.new(0, 52, 0, sub and 4 or 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = true, MaxTextSize = 24, Parent = button,
	})
	if sub then
		Widgets.label({
			Name = "Sub", Text = sub,
			Size = UDim2.new(1, -56, 0.34, 0), Position = UDim2.new(0, 52, 0.58, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextScaled = true, MaxTextSize = 17, Parent = button,
		})
	end

	pressable(button, button:FindFirstChild("Fill") :: Frame)
	return button
end

-- Compact action button (Buy, Close, tabs)
function Widgets.button(props: { [string]: any }): TextButton
	local accent = props.Accent or Theme.color.shop
	local maxSize = props.MaxTextSize or 20
	props.Accent, props.MaxTextSize = nil, nil
	props.BackgroundColor3 = accent
	props.AutoButtonColor = false
	props.Font = Theme.font
	props.TextColor3 = Theme.color.text
	props.BorderSizePixel = 0
	props.TextScaled = props.TextScaled ~= false

	local btn = create("TextButton", props, {
		Widgets.corner(),
		Widgets.outline(3),
		create("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 9 }),
		create("Frame", {
			Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1, BorderSizePixel = 0,
		}, { Widgets.corner() }),
	})
	pressable(btn, btn:FindFirstChild("Fill") :: Frame)
	return btn
end

function Widgets.bar(props: { [string]: any }): Frame
	local fill = props.Fill or 0.5
	local accent = props.Accent or Theme.color.growing
	props.Fill, props.Accent = nil, nil
	props.BackgroundColor3 = Theme.color.panelDeep
	props.BorderSizePixel = 0
	return create("Frame", props, {
		Widgets.corner(6),
		Widgets.outline(2.5),
		create("Frame", {
			Name = "Fill", Size = UDim2.fromScale(math.clamp(fill, 0, 1), 1),
			BackgroundColor3 = accent, BorderSizePixel = 0,
		}, { Widgets.corner(6) }),
	})
end

return Widgets
