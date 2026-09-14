--!strict
-- Кирпичики HUD в стиле «мармелад»: белые карточки на кремовой странице,
-- цветные блоки с вертикальным градиентом и глянцевой таблеткой сверху,
-- чернильно-синяя обводка, тёмный текст на светлом и белый с обводкой
-- на цветном. Ничего игрового здесь нет.

local TweenService = game:GetService("TweenService")
local Audio = require(game:GetService("ReplicatedStorage").Shared.Audio)
local Icons = require(game:GetService("ReplicatedStorage").Shared.Icons)
local Theme = require(script.Parent.Theme)

local Widgets = {}

-- Радиус «таблетки»: любой блок с ним скругляется до полукругов по бокам.
local PILL = 999
Widgets.PILL = PILL

local WHITE = Color3.new(1, 1, 1)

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

-- Воспринимаемая яркость: по ней текст и иконка решают, тёмными им быть
-- или белыми. Светлое — всё выше 0.8: белая карточка, кремовая страница,
-- голубоватое гнездо; цветные блоки (синий, зелёный, оранжевый, красный)
-- лежат ниже.
local function bright(c: Color3): number
	return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
end
local function isLight(c: Color3): boolean
	return bright(c) > 0.8
end
Widgets.isLight = isLight

function Widgets.corner(radius: number?): UICorner
	return create("UICorner", { CornerRadius = UDim.new(0, radius or Theme.corner) })
end

-- Вертикальный градиент: умножает цвет заливки, сверху как есть, снизу
-- темнее на depth. Множитель, а не свои цвета: заливку кнопки меняют
-- на лету (погасить, подсветить), и градиент обязан пережить это.
function Widgets.gradient(depth: number?): UIGradient
	local d = 1 - (depth or 0.14)
	return create("UIGradient", {
		Color = ColorSequence.new(WHITE, Color3.new(d, d, d)), Rotation = 90,
	})
end

-- Обводка текста по буквам (Contextual): Border обводит прямоугольник
-- самой надписи. Две обводки на одном объекте живут вместе — проверено:
-- у кнопки Border по краю и Contextual по буквам рисуются обе.
function Widgets.textStroke(thickness: number?): UIStroke
	return create("UIStroke", {
		Color = Theme.color.ink, Thickness = thickness or Theme.textStroke,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
	})
end

-- Что скругляется вместе с блоком: накладки во всю площадь. У блика свой
-- радиус, он не трогается.
local FACET = { Fill = true, Shade = true, Lip = true, Studs = true, Bevel = true, Edge = true }

-- Скруглить готовый блок и его накладки. Радиус общий (Theme.corner);
-- нулевой радиус вернёт прямые углы, и все места вызова это переживут.
local function rounded(frame: GuiObject, radius: number?)
	local r = radius or Theme.corner
	if r <= 0 then return frame end
	if not frame:FindFirstChildOfClass("UICorner") then Widgets.corner(r).Parent = frame end
	for _, c in ipairs(frame:GetChildren()) do
		if (c:IsA("Frame") or c:IsA("ImageLabel")) and FACET[c.Name] and not c:FindFirstChildOfClass("UICorner") then
			Widgets.corner(r).Parent = c
		end
	end
	return frame
end
Widgets.rounded = rounded

-- Плита под панелью: кремовая страница с обводкой. Имя осталось от прежней
-- студовой плиты: студов на ней больше нет, текстура снята вместе с тёмным
-- стилем, а вызовы по всему HUD те же.
function Widgets.studs(props: { [string]: any }): Frame
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.color.stud
	props.BorderSizePixel = 0
	props.ClipsDescendants = true
	return rounded(create("Frame", props))
end

-- Фаска и кромка прежней огранки — пустышки ради старых вызовов: на белой
-- карточке тёмная полоса снизу читалась бы грязью, светлая сверху невидима.
function Widgets.bevel(_height: number?): Frame
	return create("Frame", {
		Name = "Bevel", Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0,
	})
end

function Widgets.edge(_height: number?): Frame
	return create("Frame", {
		Name = "Edge", Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0,
	})
end

-- Глянец: белая таблетка в верхней части блока, с полями, чтобы не касаться
-- обводки. Аргумент — доля высоты, как у прежнего блика.
function Widgets.sheen(height: number?): Frame
	return create("Frame", {
		Name = "Sheen", Size = UDim2.new(1, -14, height or Theme.sheen.height, 0),
		Position = UDim2.fromOffset(7, 4), BackgroundColor3 = WHITE,
		BackgroundTransparency = Theme.sheen.alpha, BorderSizePixel = 0, ZIndex = 0,
	}, { Widgets.corner(12) })
end

-- Огранка целиком: теперь это глянец и градиент. Одним вызовом, чтобы
-- цветной блок не собирал их вручную.
function Widgets.facets(): { Instance }
	return { Widgets.sheen(), Widgets.gradient() }
end

-- Обводка блока. Толщина в пикселях намеренно: ScaledSize вместе с UIScale
-- на том же поддереве раздувает обводку в кляксы.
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

-- Гнездо под иконку: цветной кружок своего тона (Theme.tone) с белой
-- иконкой. Без иконки — светлый скруглённый квадрат под миниатюру модели.
-- Своя заливка (BackgroundColor3) уважается: на светлой иконка тёмная,
-- на тёмной белая.
function Widgets.inset(props: { [string]: any }): Frame
	local glyph = props.Glyph
	if glyph == "" then glyph = nil end
	local maxSize = props.MaxTextSize or 26
	props.Glyph, props.MaxTextSize = nil, nil
	local icon = Icons.get(glyph)
	local tone = icon and Theme.tone[glyph] or nil
	local custom = props.BackgroundColor3 ~= nil
	local fill = props.BackgroundColor3 or tone or Theme.color.well
	props.BackgroundColor3 = fill
	props.BorderSizePixel = 0
	local frame = create("Frame", props, {
		Widgets.corner(glyph and PILL or math.max(6, Theme.corner - 6)),
		Widgets.outline(2.5),
	})
	if not isLight(fill) then Widgets.gradient(0.16).Parent = frame end
	if icon then
		create("ImageLabel", {
			Name = "Glyph", Image = icon.id,
			ImageColor3 = isLight(fill) and Theme.color.text or Theme.color.onColor,
			BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), Parent = frame,
		})
	elseif glyph then
		-- эмодзи (биомы, подарок) — там, где у иконки ещё нет картинки
		Widgets.label({
			Name = "Glyph", Text = glyph, Font = Theme.fontIcon,
			Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = maxSize,
			TextColor3 = isLight(fill) and Theme.color.text or Theme.color.onColor,
			Shadow = false, Parent = frame,
		})
	end
	if custom then
		-- гнездо перекрашивают на лету (погасить, подсветить): иконка следует
		frame:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
			local g = frame:FindFirstChild("Glyph")
			local light = isLight(frame.BackgroundColor3)
			if g and g:IsA("ImageLabel") then g.ImageColor3 = light and Theme.color.text or Theme.color.onColor end
			if g and g:IsA("TextLabel") then g.TextColor3 = light and Theme.color.text or Theme.color.onColor end
		end)
	end
	return frame
end

-- Текст. По умолчанию тёмный без обводки — он лежит на светлой странице.
-- Белый (onColor) или с явным Shadow = true — с чернильной обводкой по
-- буквам: так текст держится на цветном блоке.
function Widgets.label(props: { [string]: any }): TextLabel
	local maxSize = props.MaxTextSize
	local shadow = props.Shadow
	props.Shadow, props.MaxTextSize = nil, nil

	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Theme.font
	props.TextColor3 = props.TextColor3 or Theme.color.text
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center
	if shadow == nil then shadow = props.TextColor3 == Theme.color.onColor end

	local lbl = create("TextLabel", props)
	if shadow then
		Widgets.textStroke().Parent = lbl
	end
	if props.TextScaled and maxSize then
		create("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 10, Parent = lbl })
	end
	return lbl
end

-- Карточка: белая, с обводкой, скруглённая
function Widgets.card(props: { [string]: any }, children: { Instance }?): Frame
	local kids = { Widgets.outline(props.Outline) }
	for _, c in ipairs(children or {}) do table.insert(kids, c) end
	local radius = props.Radius
	props.Radius, props.Outline = nil, nil
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.color.panel
	props.BorderSizePixel = 0
	return rounded(create("Frame", props, kids), radius)
end

-- Press feedback that never changes Size: inside a UIListLayout a resize
-- reflows the column and the button slides out from under the finger.
local function pressable(button: GuiButton, fill: Frame)
	local base = fill.BackgroundTransparency
	local function to(alpha: number, time: number)
		TweenService:Create(fill, TweenInfo.new(time, Enum.EasingStyle.Quad), { BackgroundTransparency = alpha }):Play()
	end
	-- Один хук на все кнопки проекта: pressable вешается и в menuButton,
	-- и в Widgets.button, других кнопок в интерфейсе нет.
	button.Activated:Connect(function() Audio.play("ui_click") end)
	button.MouseEnter:Connect(function() to(base + 0.12, 0.1) end)
	button.MouseLeave:Connect(function() to(base, 0.1) end)
	button.MouseButton1Down:Connect(function() to(base - 0.18, 0.05) end)
	button.MouseButton1Up:Connect(function() to(base + 0.12, 0.08) end)
end

-- Обводка букв на кнопке живёт, пока текст белый: погашенная кнопка
-- (серый текст на светлой заливке) обводки не носит. Кнопки гасят и
-- зажигают на лету прямой записью TextColor3, поэтому — слушатель.
local function followText(btn: TextButton, stroke: UIStroke)
	local function apply()
		stroke.Transparency = (btn.TextColor3 == Theme.color.onColor) and 0 or 1
	end
	apply()
	btn:GetPropertyChangedSignal("TextColor3"):Connect(apply)
end

-- Кнопка меню: цветной блок, иконка в гнезде слева, подпись рядом.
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
		Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE,
		BackgroundTransparency = 1, BorderSizePixel = 0,
	}))
	local button = rounded(create("TextButton", props, kids), PILL)

	Widgets.inset({
		Name = "Well", Glyph = glyph, MaxTextSize = 30,
		Size = UDim2.new(0, 42, 1, -16), Position = UDim2.fromOffset(8, 8), Parent = button,
	})
	Widgets.label({
		Name = "Label", Text = text,
		Size = UDim2.new(1, -62, sub and 0.52 or 1, 0),
		Position = UDim2.new(0, 56, 0, sub and 6 or 0),
		TextScaled = true, MaxTextSize = 24, TextColor3 = Theme.color.onColor, Parent = button,
	})
	if sub then
		Widgets.label({
			Name = "Sub", Text = sub,
			Size = UDim2.new(1, -62, 0.32, 0), Position = UDim2.new(0, 56, 0.56, 0),
			TextColor3 = Theme.color.onColor,
			TextScaled = true, MaxTextSize = 17, Parent = button,
		})
	end

	pressable(button, button:FindFirstChild("Fill") :: Frame)
	return button
end

-- Кнопка: таблетка цвета Accent с градиентом, глянцем и белым текстом
-- в обводке. Погашенная — светло-серая с серым текстом, размер тот же:
-- кнопка, которая растёт или сжимается, уезжает из-под курсора в раскладке.
function Widgets.button(props: { [string]: any }): TextButton
	local accent = props.Accent or Theme.color.shop
	local maxSize = props.MaxTextSize or 20
	local enabled = props.Enabled ~= false
	props.Accent, props.MaxTextSize, props.Enabled = nil, nil, nil
	props.BackgroundColor3 = enabled and accent or Theme.color.panelDeep
	props.AutoButtonColor = false
	props.Font = Theme.font
	props.TextColor3 = enabled and Theme.color.onColor or Theme.color.locked
	props.Active = enabled
	props.BorderSizePixel = 0
	props.TextScaled = props.TextScaled ~= false

	local stroke = Widgets.textStroke(Theme.textStroke * 0.85)
	local kids = { Widgets.sheen(0.40), Widgets.gradient(0.16), Widgets.outline(3), stroke }
	table.insert(kids, create("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 9 }))
	table.insert(kids, create("Frame", {
		Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE,
		BackgroundTransparency = 1, BorderSizePixel = 0,
	}))
	local btn = rounded(create("TextButton", props, kids), PILL)
	followText(btn, stroke)
	-- Погашенной отклик не нужен: подсветка под курсором обещает нажатие,
	-- которого не будет.
	if enabled then pressable(btn, btn:FindFirstChild("Fill") :: Frame) end
	return btn
end

-- Полоса: светлая дорожка, цветная заливка, обе таблеткой
function Widgets.bar(props: { [string]: any }): Frame
	local fill = props.Fill or 0.5
	local accent = props.Accent or Theme.color.growing
	props.Fill, props.Accent = nil, nil
	props.BackgroundColor3 = Theme.color.panelDeep
	props.BorderSizePixel = 0
	return rounded(create("Frame", props, {
		Widgets.outline(2.5),
		create("Frame", {
			Name = "Fill", Size = UDim2.fromScale(math.clamp(fill, 0, 1), 1),
			BackgroundColor3 = accent, BorderSizePixel = 0,
		}),
	}), PILL)
end

return Widgets
