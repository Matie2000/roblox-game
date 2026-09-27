--!strict
-- Кирпичики HUD в стиле «студы»: тёмные плиты в студах с чёрной обводкой,
-- цветные глянцевые шапки, объёмные кнопки с тёмной полосой понизу,
-- цветные плитки товара с лучами, белый текст с чёрной обводкой.
-- Ничего игрового здесь нет.

local TweenService = game:GetService("TweenService")
local Audio = require(game:GetService("ReplicatedStorage").Shared.Audio)
local Icons = require(game:GetService("ReplicatedStorage").Shared.Icons)
local Theme = require(script.Parent.Theme)
local Juice = require(script.Parent.Juice)

local Widgets = {}

local PILL = 999
Widgets.PILL = PILL

local WHITE = Color3.new(1, 1, 1)

-- Текстуры свои, залиты в это место: бесшовный тайл студов (четыре
-- по стороне, прозрачный фон, блик сверху и фаска снизу каждого студа)
-- и лучи-солнце для плитки товара (белые сектора с затуханием к краю).
local STUD_TEXTURE = "rbxassetid://112813519628253"
local STUD_TILE = 34
local RAYS_TEXTURE = "rbxassetid://136343927628080"
Widgets.ROBUX_ICON = "rbxasset://textures/ui/common/robux.png"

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

-- Вертикальный градиент-множитель: сверху как есть, снизу темнее на depth.
function Widgets.gradient(depth: number?): UIGradient
	local d = 1 - (depth or 0.14)
	return create("UIGradient", {
		Color = ColorSequence.new(WHITE, Color3.new(d, d, d)), Rotation = 90,
	})
end

-- Объём кнопки: жёсткая ступень в градиенте — верх как есть, нижняя
-- пятая часть темнее. Множитель, поэтому переживает перекраску кнопки.
function Widgets.band(): UIGradient
	local d = 0.6
	local edge = 1 - Theme.band
	return create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE),
			ColorSequenceKeypoint.new(edge, WHITE),
			ColorSequenceKeypoint.new(edge + 0.004, Color3.new(d, d, d)),
			ColorSequenceKeypoint.new(1, Color3.new(d, d, d)),
		}),
		Rotation = 90,
	})
end

-- Обводка текста по буквам. На одном объекте живёт вместе с обводкой
-- по краю (Border) — проверено.
function Widgets.textStroke(thickness: number?): UIStroke
	return create("UIStroke", {
		Color = Theme.color.ink, Thickness = thickness or Theme.textStroke,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
	})
end

-- Толщина обводки ПО РАЗМЕРУ ШРИФТА (27 сентября 2026; владелец: «в буквах
-- белые вставки — "your gate is open" и везде»): на светлых плитах белая
-- буква с тонкой обводкой показывает плиту в своих кружках (О, 9, 6, А).
-- Обводка в 0.18 кегля закрывает кружки у Fredoka (замерено на цифрах
-- слева: 28 px — 3.4 мало, 5 хватает).
function Widgets.strokeFor(size: number?): number
	return math.clamp((size or 18) * 0.18, 2.4, 6)
end

local FACET = { Fill = true, Shade = true, Lip = true, Studs = true, Rays = true, Gloss = true, Bevel = true, Edge = true }

local function rounded(frame: GuiObject, radius: number?)
	local r = radius or Theme.corner
	if r <= 0 then return frame end
	if not frame:FindFirstChildOfClass("UICorner") then Widgets.corner(r).Parent = frame end
	for _, c in ipairs(frame:GetChildren()) do
		if (c:IsA("Frame") or c:IsA("ImageLabel") or c:IsA("CanvasGroup")) and FACET[c.Name] and not c:FindFirstChildOfClass("UICorner") then
			Widgets.corner(r).Parent = c
		end
	end
	return frame
end
Widgets.rounded = rounded

-- Слой студов поверх любой заливки
function Widgets.studLayer(alpha: number?): ImageLabel
	return create("ImageLabel", {
		Name = "Studs", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		Image = STUD_TEXTURE, ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(STUD_TILE, STUD_TILE),
		ImageTransparency = alpha or Theme.studAlpha, ZIndex = 0,
		-- студы сняты везде (27 сентября 2026; владелец: «не нравится, что
		-- оно в стад-текстуре»); слой остаётся пустым — его ищут по имени
		Visible = false,
	})
end

-- Слой лучей (солнце из центра) поверх цветной плитки. Лучи медленно
-- КРУТЯТСЯ (27 сентября 2026; владелец: «лучи на карточках пусть не быстро
-- проворачиваются»): квадратная картинка «Spin» крупнее плитки вращается
-- внутри CanvasGroup — повёрнутые детали ClipsDescendants не режет,
-- а группа режет всё. Квадрат считается в долях от плитки, а не пикселях:
-- UIScale HUD умножил бы пиксели второй раз.
function Widgets.rays(alpha: number?): CanvasGroup
	local group = create("CanvasGroup", {
		Name = "Rays", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0,
	})
	local spin = create("ImageLabel", {
		Name = "Spin", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.5, 1.5), BackgroundTransparency = 1,
		Image = RAYS_TEXTURE, ScaleType = Enum.ScaleType.Stretch,
		ImageTransparency = alpha or Theme.raysAlpha, ZIndex = 0, Parent = group,
	})
	local function fit()
		local sz = group.AbsoluteSize
		if sz.X <= 0 or sz.Y <= 0 then return end
		local m = math.max(sz.X, sz.Y) * 1.5
		spin.Size = UDim2.fromScale(m / sz.X, m / sz.Y)
	end
	group:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	Juice.spin(spin, 9)
	return group
end

-- Плита в студах: тёмная заливка, студы поверх, скругление
function Widgets.studs(props: { [string]: any }): Frame
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.color.stud
	props.BorderSizePixel = 0
	props.ClipsDescendants = true
	local frame = create("Frame", props)
	Widgets.studLayer().Parent = frame
	return rounded(frame)
end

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

-- Лёгкий блик по верху: чуть светлее верхняя половина
function Widgets.sheen(height: number?): Frame
	return create("Frame", {
		Name = "Sheen", Size = UDim2.new(1, 0, height or Theme.sheen.height, 0),
		BackgroundColor3 = WHITE, BackgroundTransparency = Theme.sheen.alpha,
		BorderSizePixel = 0, ZIndex = 0,
	})
end

-- Глянец шапки: две косые светлые полосы. Не повёрнутые кадры —
-- ClipsDescendants повёрнутое НЕ режет, и полосы торчали за шапку, —
-- а одна белая накладка с косым градиентом прозрачности: полосы
-- перпендикулярны оси градиента и обрезаются краями самой накладки.
function Widgets.gloss(): { Instance }
	return {
		create("Frame", {
			Name = "Gloss", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE,
			BorderSizePixel = 0, ZIndex = 0,
		}, {
			create("UIGradient", {
				Rotation = 24,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.56, 1),
					NumberSequenceKeypoint.new(0.565, 0.7), NumberSequenceKeypoint.new(0.62, 0.7),
					NumberSequenceKeypoint.new(0.625, 1), NumberSequenceKeypoint.new(0.68, 1),
					NumberSequenceKeypoint.new(0.685, 0.76), NumberSequenceKeypoint.new(0.8, 0.76),
					NumberSequenceKeypoint.new(0.805, 1), NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		}),
	}
end

-- Огранка целиком: у цветного блока — градиент и блик
function Widgets.facets(): { Instance }
	return { Widgets.gradient(0.16), Widgets.sheen(0.5) }
end

-- Цветная шапка окна: градиент, косой глянец, обводка, скругление
function Widgets.header(props: { [string]: any }): Frame
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.color.shop
	props.BorderSizePixel = 0
	local kids = { Widgets.gradient(0.2), Widgets.outline(props.Outline or Theme.outline) }
	props.Outline = nil
	for _, g in ipairs(Widgets.gloss()) do table.insert(kids, g) end
	return rounded(create("Frame", props, kids))
end

-- Цветная плитка товара: заливка, лучи из центра, студы, обводка
function Widgets.tile(props: { [string]: any }, children: { Instance }?): Frame
	local kids = { Widgets.outline(props.Outline or 2.5), Widgets.rays(), Widgets.studLayer(0.6) }
	props.Outline = nil
	for _, c in ipairs(children or {}) do table.insert(kids, c) end
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.color.tile
	props.BorderSizePixel = 0
	props.ClipsDescendants = true
	return rounded(create("Frame", props, kids))
end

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

-- Гнездо под иконку: на референсе иконки лежат прямо на цвете, без
-- гнёзд, поэтому по умолчанию гнездо ПРОЗРАЧНОЕ — только картинка
-- (иконка в своём цвете, на тёмном и цветном она читается). Своя
-- заливка (BackgroundColor3) даёт тёмный ящик с обводкой — под поле
-- ввода.
function Widgets.inset(props: { [string]: any }): Frame
	local glyph = props.Glyph
	if glyph == "" then glyph = nil end
	local maxSize = props.MaxTextSize or 26
	props.Glyph, props.MaxTextSize = nil, nil
	local icon = Icons.get(glyph)
	local iconColor = props.IconColor
	props.IconColor = nil
	local boxed = props.BackgroundColor3 ~= nil
	props.BackgroundTransparency = boxed and 0 or 1
	-- цвет стоит и у прозрачного гнезда: хотбар приоткрывает его сам
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.color.well
	props.BorderSizePixel = 0
	local frame = create("Frame", props, boxed and { Widgets.corner(), Widgets.outline(2.5) } or {})
	if icon then
		create("ImageLabel", {
			Name = "Glyph", Image = icon.id, ImageColor3 = iconColor or icon.color,
			BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), Parent = frame,
		})
	elseif glyph then
		Widgets.label({
			Name = "Glyph", Text = glyph, Font = Theme.fontIcon,
			Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = maxSize,
			Shadow = false, Parent = frame,
		})
	end
	return frame
end

-- Текст: белый с чёрной обводкой по буквам. Shadow = false снимает обводку.
function Widgets.label(props: { [string]: any }): TextLabel
	local maxSize = props.MaxTextSize
	local shadow = props.Shadow
	props.Shadow, props.MaxTextSize = nil, nil

	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Theme.font
	props.TextColor3 = props.TextColor3 or Theme.color.text
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center
	if shadow == nil then shadow = true end

	local textSize = props.TextSize
	local lbl = create("TextLabel", props)
	if shadow then
		Widgets.textStroke(Widgets.strokeFor(maxSize or textSize)).Parent = lbl
	end
	if props.TextScaled and maxSize then
		create("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 10, Parent = lbl })
	end
	return lbl
end

-- Тёмная карточка с обводкой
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
-- Вне раскладки кнопка ещё и чуть подрастает под курсором и сжимается
-- на нажатии (владелец: «каждая кнопочка при наведении чуть меняется»);
-- в раскладке — только заливка: масштаб переложил бы соседей. Кнопку,
-- которую ведёт Juice.hover (закладки, корешки), не трогаем: у неё свой.
local function pressable(button: GuiButton, fill: Frame)
	local base = fill.BackgroundTransparency
	local function to(alpha: number, time: number)
		TweenService:Create(fill, TweenInfo.new(time, Enum.EasingStyle.Quad), { BackgroundTransparency = alpha }):Play()
	end
	local function grow(k: number, time: number, style: Enum.EasingStyle?)
		if button:GetAttribute("Juiced") or Juice.inLayout(button) then return end
		Juice.tween(Juice.scaleOf(button), time, { Scale = k }, style)
	end
	button.Activated:Connect(function() Audio.play("ui_click") end)
	button.MouseEnter:Connect(function() to(base + 0.12, 0.1); grow(1.05, 0.16, Enum.EasingStyle.Back) end)
	button.MouseLeave:Connect(function() to(base, 0.1); grow(1, 0.14) end)
	button.MouseButton1Down:Connect(function() to(base - 0.18, 0.05); grow(0.94, 0.06) end)
	button.MouseButton1Up:Connect(function() to(base + 0.12, 0.08); grow(1.05, 0.12, Enum.EasingStyle.Back) end)
end

-- Кнопка меню: цветной блок, иконка слева, подпись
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

	local kids = { Widgets.band(), Widgets.outline() }
	table.insert(kids, create("UISizeConstraint", { MinSize = Vector2.new(44, 44) }))
	table.insert(kids, create("Frame", {
		Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE,
		BackgroundTransparency = 1, BorderSizePixel = 0,
	}))
	local button = rounded(create("TextButton", props, kids))

	Widgets.inset({
		Name = "Well", Glyph = glyph, MaxTextSize = 30, IconColor = WHITE,
		Size = UDim2.new(0, 42, 1, -16), Position = UDim2.fromOffset(8, 6), Parent = button,
	})
	Widgets.label({
		Name = "Label", Text = text,
		Size = UDim2.new(1, -62, sub and 0.52 or 0.8, 0),
		Position = UDim2.new(0, 56, 0, sub and 6 or 0),
		TextScaled = true, MaxTextSize = 24, Parent = button,
	})
	if sub then
		Widgets.label({
			Name = "Sub", Text = sub,
			Size = UDim2.new(1, -62, 0.32, 0), Position = UDim2.new(0, 56, 0.56, 0),
			TextScaled = true, MaxTextSize = 17, Parent = button,
		})
	end

	pressable(button, button:FindFirstChild("Fill") :: Frame)
	return button
end

-- Объёмная кнопка: цвет Accent, тёмная полоса понизу (band), чёрная
-- обводка, белый текст с обводкой; текст не заходит на полосу
-- (UIPadding снизу). Icon — картинка слева от текста (значок Robux).
-- Погашенная — серая, размер тот же: кнопка, которая растёт или
-- сжимается, уезжает из-под курсора в раскладке.
function Widgets.button(props: { [string]: any }): TextButton
	local accent = props.Accent or Theme.color.shop
	local maxSize = props.MaxTextSize or 20
	local enabled = props.Enabled ~= false
	local icon, iconColor = props.Icon, props.IconColor
	props.Accent, props.MaxTextSize, props.Enabled, props.Icon, props.IconColor = nil, nil, nil, nil, nil
	props.BackgroundColor3 = enabled and accent or Theme.color.locked
	props.AutoButtonColor = false
	props.Font = Theme.font
	props.TextColor3 = enabled and Theme.color.text or Theme.color.textDim
	props.Active = enabled
	props.BorderSizePixel = 0
	props.TextScaled = props.TextScaled ~= false

	local kids = { Widgets.band(), Widgets.outline(2.5), Widgets.textStroke(Widgets.strokeFor(maxSize) * 0.9) }
	table.insert(kids, create("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 9 }))
	table.insert(kids, create("UIPadding", {
		PaddingBottom = UDim.new(Theme.band, 0), PaddingTop = UDim.new(0, 2),
		PaddingLeft = UDim.new(0, icon and 26 or 4), PaddingRight = UDim.new(0, 4),
	}))
	table.insert(kids, create("Frame", {
		Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE,
		BackgroundTransparency = 1, BorderSizePixel = 0,
	}))
	local btn = rounded(create("TextButton", props, kids))
	if icon then
		create("ImageLabel", {
			Name = "Icon", Image = icon, ImageColor3 = iconColor or WHITE, BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.new(0, 20, 0.6, 0), Position = UDim2.new(0, -20, 0.4, 0), AnchorPoint = Vector2.new(0, 0.5),
			Parent = btn,
		})
	end
	-- Погашенной отклик не нужен: подсветка под курсором обещает нажатие,
	-- которого не будет.
	if enabled then pressable(btn, btn:FindFirstChild("Fill") :: Frame) end
	return btn
end

-- Полоса: тёмная дорожка, цветная заливка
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
	}), 4)
end

return Widgets
