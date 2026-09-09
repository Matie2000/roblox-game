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

-- Kept for call sites, but the radius is zero: the HUD has square corners
-- everywhere on purpose.
function Widgets.corner(radius: number?): UICorner
	return create("UICorner", { CornerRadius = UDim.new(0, radius or Theme.corner) })
end

-- Studded backing plate. The reference HUD lays its panels on a lattice of
-- seams, and that lattice is what makes a flat frame read as brick. Lines are
-- built to cover the largest panel and clipped by the parent, so one block
-- works at any size without measuring.
function Widgets.studs(props: { [string]: any }): Frame
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.color.stud
	props.BorderSizePixel = 0
	props.ClipsDescendants = true
	local frame = create("Frame", props)
	local cell = Theme.stud
	for i = 1, 36 do
		create("Frame", {
			Size = UDim2.new(0, 2, 1, 0), Position = UDim2.fromOffset(i * cell - 1, 0),
			BackgroundColor3 = Theme.color.studLine, BackgroundTransparency = 0.38,
			BorderSizePixel = 0, Parent = frame,
		})
	end
	for i = 1, 24 do
		create("Frame", {
			Size = UDim2.new(1, 0, 0, 2), Position = UDim2.fromOffset(0, i * cell - 1),
			BackgroundColor3 = Theme.color.studLine, BackgroundTransparency = 0.46,
			BorderSizePixel = 0, Parent = frame,
		})
	end
	return frame
end

-- Тёмная фаска по низу блока. Одна полоса, а плоская заливка превращается
-- в кирпичик: именно объёма не хватало интерфейсу, а не цвета.
function Widgets.bevel(height: number?): Frame
	return create("Frame", {
		Name = "Bevel", Size = UDim2.new(1, 0, 0, height or Theme.bevel.height),
		Position = UDim2.new(0, 0, 1, 0), AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Theme.color.ink, BackgroundTransparency = Theme.bevel.alpha,
		BorderSizePixel = 0, ZIndex = 0,
	})
end

-- Светлая кромка по самому верху. Вместе с фаской снизу даёт ту самую
-- огранку, по которой деталь конструктора отличается от плоского
-- прямоугольника. Без неё блок читается наклейкой.
function Widgets.edge(height: number?): Frame
	return create("Frame", {
		Name = "Edge", Size = UDim2.new(1, 0, 0, height or Theme.edge.height),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = Theme.edge.alpha,
		BorderSizePixel = 0, ZIndex = 0,
	})
end

-- Гнездо под иконку: тёмный квадрат с тенью сверху, читается вдавленным.
-- Противоположность фаске, поэтому иконка не сливается с плиткой.
function Widgets.inset(props: { [string]: any }): Frame
	local glyph = props.Glyph
	local maxSize = props.MaxTextSize or 26
	props.Glyph, props.MaxTextSize = nil, nil
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.color.well
	props.BorderSizePixel = 0
	local frame = create("Frame", props, {
		Widgets.outline(2.5),
		create("Frame", {
			Name = "Shade", Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Theme.color.ink,
			BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 0,
		}),
		create("Frame", {
			Name = "Lip", Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, 0),
			AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.84, BorderSizePixel = 0, ZIndex = 0,
		}),
	})
	if glyph then
		Widgets.label({
			Name = "Glyph", Text = glyph, Font = Theme.fontIcon,
			Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = maxSize,
			Shadow = false, Parent = frame,
		})
	end
	return frame
end

-- Lighter top half: the plastic-brick shading the reference uses on every
-- coloured block.
function Widgets.sheen(height: number?): Frame
	return create("Frame", {
		Name = "Sheen", Size = UDim2.new(1, 0, height or Theme.sheen.height, 0),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = Theme.sheen.alpha,
		BorderSizePixel = 0, ZIndex = 0,
	})
end

-- Огранка целиком: кромка, блик, фаска. Одним вызовом, чтобы каждый блок
-- не собирал их вручную и не расходился по толщине.
function Widgets.facets(): { Instance }
	return { Widgets.edge(), Widgets.sheen(), Widgets.bevel() }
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
	local kids = { Widgets.outline(props.Outline) }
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

-- Кнопка меню: цветной кирпич, иконка в тёмном гнезде слева, подпись рядом.
-- Гнездо и есть главная правка: эмодзи, лежащий прямо на заливке, читается
-- наклейкой на плашке, а утопленный в гнездо — деталью интерфейса.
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

	local kids = Widgets.facets()
	table.insert(kids, Widgets.outline())
	table.insert(kids, create("UISizeConstraint", { MinSize = Vector2.new(44, 44) }))
	table.insert(kids, create("Frame", {
		Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1, BorderSizePixel = 0,
	}))
	local button = create("TextButton", props, kids)

	Widgets.inset({
		Name = "Well", Glyph = glyph, MaxTextSize = 30,
		Size = UDim2.new(0, 42, 1, -16), Position = UDim2.fromOffset(8, 8), Parent = button,
	})
	-- Подпись по центру оставшегося места, а не прижата к гнезду. Прижатая
	-- влево оставляла справа пустую треть, и кнопка читалась строкой списка.
	Widgets.label({
		Name = "Label", Text = text,
		Size = UDim2.new(1, -62, sub and 0.52 or 1, 0),
		Position = UDim2.new(0, 56, 0, sub and 6 or 0),
		TextScaled = true, MaxTextSize = 24, Parent = button,
	})
	if sub then
		Widgets.label({
			Name = "Sub", Text = sub,
			Size = UDim2.new(1, -62, 0.32, 0), Position = UDim2.new(0, 56, 0.56, 0),
			TextColor3 = Theme.color.text,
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

	local kids = { Widgets.edge(2), Widgets.sheen(0.40), Widgets.bevel(5) }
	table.insert(kids, Widgets.outline(3))
	table.insert(kids, create("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 9 }))
	table.insert(kids, create("Frame", {
		Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1, BorderSizePixel = 0,
	}))
	local btn = create("TextButton", props, kids)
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
		Widgets.outline(2.5),
		create("Frame", {
			Name = "Fill", Size = UDim2.fromScale(math.clamp(fill, 0, 1), 1),
			BackgroundColor3 = accent, BorderSizePixel = 0,
		}),
	})
end

return Widgets
