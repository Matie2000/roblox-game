--!strict
-- Мелкие кирпичики интерфейса. Ничего игрового, только форма.

local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)

local Widgets = {}

-- Короткая запись создания инстансов: create("Frame", {...}, { дети })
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

function Widgets.stroke(color: Color3?, thickness: number?): UIStroke
	return create("UIStroke", {
		Color = color or Theme.color.stroke,
		Thickness = thickness or Theme.stroke,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = 0.15,
	})
end

function Widgets.padding(all: number): UIPadding
	return create("UIPadding", {
		PaddingTop = UDim.new(0, all), PaddingBottom = UDim.new(0, all),
		PaddingLeft = UDim.new(0, all), PaddingRight = UDim.new(0, all),
	})
end

-- Тёмная плашка со скруглением и обводкой
function Widgets.card(props: { [string]: any }, children: { Instance }?): Frame
	local kids = { Widgets.corner(props.Radius), Widgets.stroke(props.StrokeColor, props.StrokeThickness) }
	for _, c in ipairs(children or {}) do table.insert(kids, c) end
	props.Radius, props.StrokeColor, props.StrokeThickness = nil, nil, nil
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.color.panel
	props.BorderSizePixel = 0
	return create("Frame", props, kids)
end

-- Текст с обводкой, чтобы читался на любом фоне
function Widgets.label(props: { [string]: any }): TextLabel
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Theme.font
	props.TextColor3 = props.TextColor3 or Theme.color.text
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center
	local outline = props.Outline ~= false
	props.Outline = nil
	local lbl = create("TextLabel", props)
	if outline then
		create("UIStroke", { Color = Color3.fromRGB(16, 20, 30), Thickness = 2, Transparency = 0.35, Parent = lbl })
	end
	return lbl
end

-- Квадратная кнопка с иконкой. Иконка пока символ, потом заменится картинкой.
function Widgets.iconButton(props: { [string]: any }): TextButton
	local accent = props.Accent or Theme.color.accent
	local glyph = props.Glyph or "?"
	props.Accent, props.Glyph = nil, nil

	props.BackgroundColor3 = Theme.color.panelLight
	props.AutoButtonColor = false
	props.Text = ""
	props.BorderSizePixel = 0

	local button = create("TextButton", props, {
		Widgets.corner(Theme.cornerSmall + 2),
		Widgets.stroke(accent, 2.5),
		create("Frame", {
			Name = "Tint", Size = UDim2.fromScale(1, 1), BackgroundColor3 = accent,
			BackgroundTransparency = 0.86, BorderSizePixel = 0,
		}, { Widgets.corner(Theme.cornerSmall + 2) }),
		Widgets.label({
			Name = "Glyph", Size = UDim2.fromScale(1, 1), Text = glyph,
			Font = Theme.fontIcon, TextScaled = true, ZIndex = 2,
		}),
	})

	-- Отклик без изменения размера: иначе UIListLayout перекладывает колонку
	-- и кнопка уезжает из-под курсора ещё до клика.
	local tint = button:FindFirstChild("Tint") :: Frame
	local stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	local function react(tintAlpha: number, thickness: number, time: number)
		TweenService:Create(tint, TweenInfo.new(time, Enum.EasingStyle.Quad), { BackgroundTransparency = tintAlpha }):Play()
		TweenService:Create(stroke, TweenInfo.new(time, Enum.EasingStyle.Quad), { Thickness = thickness }):Play()
	end
	button.MouseEnter:Connect(function() react(0.7, 4, 0.12) end)
	button.MouseLeave:Connect(function() react(0.86, 2.5, 0.12) end)
	button.MouseButton1Down:Connect(function() react(0.45, 5, 0.06) end)
	button.MouseButton1Up:Connect(function() react(0.7, 4, 0.08) end)

	return button
end

-- Широкая кнопка с подписью
function Widgets.button(props: { [string]: any }): TextButton
	local accent = props.Accent or Theme.color.accent
	props.Accent = nil
	props.BackgroundColor3 = accent
	props.AutoButtonColor = false
	props.Font = Theme.font
	props.TextColor3 = Color3.fromRGB(20, 26, 36)
	props.BorderSizePixel = 0
	local btn = create("TextButton", props, {
		Widgets.corner(Theme.cornerSmall),
		Widgets.stroke(Color3.fromRGB(255, 255, 255), 2),
	})
	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = accent:Lerp(Color3.new(1,1,1), 0.2) }):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = accent }):Play()
	end)
	return btn
end

-- Полоса прогресса
function Widgets.bar(props: { [string]: any }): Frame
	local fill = props.Fill or 0.5
	local accent = props.Accent or Theme.color.accent
	props.Fill, props.Accent = nil, nil
	props.BackgroundColor3 = Theme.color.panelDeep
	props.BorderSizePixel = 0
	return create("Frame", props, {
		Widgets.corner(8),
		create("Frame", {
			Name = "Fill", Size = UDim2.fromScale(math.clamp(fill, 0, 1), 1),
			BackgroundColor3 = accent, BorderSizePixel = 0,
		}, { Widgets.corner(8) }),
	})
end

return Widgets
