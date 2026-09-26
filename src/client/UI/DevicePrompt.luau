--!nonstrict
-- Выбор устройства при входе (17 сентября 2026; владелец: «перед заходом
-- спрашивать у игрока, на каком устройстве он играет — каждый раз, как
-- заходит: компьютер или телефон. Телефон — выключать большинство
-- настроек, делать всё проще; компьютер — всё включено, и игрок сам
-- выключает в настройках»).
--
-- Окно в стиле «студы» поверх всего (ZIndex 40, выше обучения): две
-- большие плитки — COMPUTER и PHONE, у каждой нарисованный значок
-- (монитор на ножке / телефон с кнопкой — иконок устройств в паке нет,
-- а два стиля иконок в одном окне мешать нельзя), заголовок и строка,
-- что даёт выбор. Плитка, которую подсказывает само устройство
-- (тач без клавиатуры → телефон), помечена RECOMMENDED; последний выбор
-- (options.lite) — рамкой. Выбор ставит пресет (Options.preset):
-- телефон — lite, detail 0, тени выкл; компьютер — всё включено.
--
-- ПОКАЗ — ПОСЛЕ ПЕРВОГО СЛЕПКА ПРОФИЛЯ, не раньше: Options.adopt при
-- первом слепке выравнивает настройки по сохранённым, и пресет, выбранный
-- до него, был бы затёрт. Обучение (Tutorial) идёт СЛЕДОМ за выбором —
-- Hud зовёт DevicePrompt.start(gui, function() Tutorial.start(gui) end).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Audio = require(ReplicatedStorage.Shared.Audio)
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local State = require(script.Parent.State)
local ClientOptions = require(script.Parent.Parent.Options)
local create = Widgets.create

local DevicePrompt = {}

local overlay: Frame? = nil
local onDone: (() -> ())? = nil

-- Значок монитора: экран со скруглением, ножка, подставка
local function monitorIcon(parent: Instance, color: Color3)
	local host = create("Frame", { Size = UDim2.fromOffset(96, 84), Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, ZIndex = 43, Parent = parent })
	local screen = create("Frame", { Size = UDim2.fromOffset(96, 60), BackgroundColor3 = color,
		BorderSizePixel = 0, ZIndex = 43, Parent = host }, { create("UICorner", { CornerRadius = UDim.new(0, 8) }), Widgets.outline(3) })
	create("Frame", { Size = UDim2.fromOffset(84, 48), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = Theme.color.panelDeep,
		BorderSizePixel = 0, ZIndex = 44, Parent = screen }, { create("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	-- «окно» на экране — светлый прямоугольник
	create("Frame", { Size = UDim2.fromOffset(40, 22), Position = UDim2.fromOffset(14, 14), BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.5),
		BorderSizePixel = 0, ZIndex = 45, Parent = screen }, { create("UICorner", { CornerRadius = UDim.new(0, 3) }) })
	create("Frame", { Size = UDim2.fromOffset(14, 12), Position = UDim2.new(0.5, 0, 0, 60), AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.color.panelDeep, BorderSizePixel = 0, ZIndex = 43, Parent = host }, { Widgets.outline(2.5) })
	create("Frame", { Size = UDim2.fromOffset(48, 10), Position = UDim2.new(0.5, 0, 0, 72), AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.color.panelDeep, BorderSizePixel = 0, ZIndex = 43, Parent = host },
		{ create("UICorner", { CornerRadius = UDim.new(0, 4) }), Widgets.outline(2.5) })
end

-- Значок телефона: высокий скруглённый корпус, экран, кнопка
local function phoneIcon(parent: Instance, color: Color3)
	local body = create("Frame", { Size = UDim2.fromOffset(50, 86), Position = UDim2.new(0.5, 0, 0, 8),
		AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 43, Parent = parent },
		{ create("UICorner", { CornerRadius = UDim.new(0, 10) }), Widgets.outline(3) })
	create("Frame", { Size = UDim2.fromOffset(40, 60), Position = UDim2.fromOffset(5, 8), BackgroundColor3 = Theme.color.panelDeep,
		BorderSizePixel = 0, ZIndex = 44, Parent = body }, { create("UICorner", { CornerRadius = UDim.new(0, 5) }) })
	create("Frame", { Size = UDim2.fromOffset(20, 12), Position = UDim2.fromOffset(12, 16), BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.5),
		BorderSizePixel = 0, ZIndex = 45, Parent = body }, { create("UICorner", { CornerRadius = UDim.new(0, 3) }) })
	create("Frame", { Size = UDim2.fromOffset(10, 10), Position = UDim2.new(0.5, 0, 1, -13), AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.color.panelDeep, BorderSizePixel = 0, ZIndex = 44, Parent = body },
		{ create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
end

local function choose(device: string)
	if not overlay or not overlay.Visible then return end
	Audio.play("ui_click")
	ClientOptions.preset(device)
	local ov = overlay
	local panel = ov:FindFirstChild("Panel")
	local pop = panel and panel:FindFirstChildWhichIsA("UIScale")
	if pop then
		TweenService:Create(pop, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.9 }):Play()
	end
	TweenService:Create(ov, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
	task.delay(0.2, function()
		ov.Visible = false
		if onDone then onDone() end
	end)
end

local function build(gui: ScreenGui)
	local ov = create("Frame", {
		Name = "DevicePrompt", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.color.ink,
		BackgroundTransparency = 0.5, BorderSizePixel = 0, Visible = false, Active = true,
		ZIndex = 40, Parent = gui,
	})
	overlay = ov
	local panel = Widgets.studs({
		Name = "Panel", Size = UDim2.fromScale(0.62, 0.62), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 41, Parent = ov,
	})
	Widgets.outline(3).Parent = panel
	create("UISizeConstraint", { MinSize = Vector2.new(520, 340), MaxSize = Vector2.new(720, 420), Parent = panel })
	create("UIScale", { Scale = 1, Parent = panel })

	local header = Widgets.header({
		Name = "Header", Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = Theme.color.index, ZIndex = 42, Parent = panel,
	})
	Widgets.inset({
		Name = "Well", Glyph = "settings", MaxTextSize = 30, IconColor = Theme.color.onColor,
		Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(12, 10), ZIndex = 43, Parent = header,
	})
	Widgets.label({
		Text = "HOW ARE YOU PLAYING?", Size = UDim2.new(1, -80, 1, -6), Position = UDim2.fromOffset(62, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 34,
		TextColor3 = Theme.color.onColor, ZIndex = 43, Parent = header,
	})

	local body = create("Frame", {
		Name = "Inner", Size = UDim2.new(1, -24, 1, -110), Position = UDim2.fromOffset(12, 70),
		BackgroundTransparency = 1, ZIndex = 42, Parent = panel,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14),
			HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local lastPhone = ClientOptions.get("lite") == true

	local function tile(order: number, device: string, color: Color3, title: string, note: string, recommended: boolean, last: boolean)
		local cell = Widgets.tile({
			LayoutOrder = order, Size = UDim2.new(0.5, -7, 1, 0), BackgroundColor3 = color,
			Outline = last and 5 or 3, ZIndex = 42, Parent = body,
		})
		if last then
			local stroke = cell:FindFirstChildWhichIsA("UIStroke")
			if stroke then stroke.Color = Theme.color.onColor end
		end
		if device == "pc" then monitorIcon(cell, Theme.color.onColor) else phoneIcon(cell, Theme.color.onColor) end
		-- заголовок и строка — ОТ НИЗА плитки, над кнопкой: на телефоне
		-- (окно 340 в высоту, плитка ~230) верстка от верха ложилась под PLAY
		Widgets.label({
			Text = title, Size = UDim2.new(1, -16, 0, 28), Position = UDim2.new(0, 8, 1, -128),
			TextScaled = true, MaxTextSize = 24, ZIndex = 43, Parent = cell,
		})
		Widgets.label({
			Text = note, Size = UDim2.new(1, -24, 0, 38), Position = UDim2.new(0, 12, 1, -98),
			TextWrapped = true, TextScaled = true, MaxTextSize = 14, TextColor3 = Theme.color.onColor,
			ZIndex = 43, Parent = cell,
		})
		if recommended then
			local tag = Widgets.card({
				Size = UDim2.fromOffset(118, 24), Position = UDim2.new(1, -8, 0, 8), AnchorPoint = Vector2.new(1, 0),
				BackgroundColor3 = Theme.color.speed, Outline = 2.5, ZIndex = 44, Parent = cell,
			})
			Widgets.label({
				Text = "RECOMMENDED", Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = 13,
				ZIndex = 45, Parent = tag,
			})
		end
		local btn = Widgets.button({
			Text = "PLAY", Size = UDim2.new(1, -24, 0, 44), Position = UDim2.new(0, 12, 1, -54),
			MaxTextSize = 20, Accent = Theme.color.shop, ZIndex = 44, Parent = cell,
		})
		btn.Activated:Connect(function() choose(device) end)
		-- вся плитка — кнопка: ребёнок жмёт на картинку, а не на надпись
		local hit = create("TextButton", {
			Name = "Hit", Text = "", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			AutoButtonColor = false, ZIndex = 43, Parent = cell,
		})
		hit.Activated:Connect(function() choose(device) end)
	end
	tile(1, "pc", Theme.color.tile, "COMPUTER", "All effects on. Turn things off in SETTINGS if you like.",
		not touchOnly, not lastPhone)
	tile(2, "phone", Theme.color.garden, "PHONE / TABLET", "Lighter graphics for a smooth game.",
		touchOnly, lastPhone)

	Widgets.label({
		Text = "You can change this any time: SETTINGS → LITE GRAPHICS",
		Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 12, 1, -32),
		TextScaled = true, MaxTextSize = 14, TextColor3 = Theme.color.textDim, ZIndex = 42, Parent = panel,
	})
end

function DevicePrompt.show()
	if not overlay then return end
	overlay.BackgroundTransparency = 0.5
	overlay.Visible = true
	Audio.play("ui_open")
	local panel = overlay:FindFirstChild("Panel")
	local pop = panel and panel:FindFirstChildWhichIsA("UIScale")
	if pop then
		pop.Scale = 0.86
		TweenService:Create(pop, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

function DevicePrompt.isOpen(): boolean
	return overlay ~= nil and overlay.Visible
end

-- Ждёт первый слепок с настройками, показывает окно, после выбора зовёт
-- `after` (обучение). Профиль не приехал за 20 с — окно всё равно
-- показывается: выбор важнее сохранённого пресета.
function DevicePrompt.start(gui: ScreenGui, after: (() -> ())?)
	onDone = after
	local decided = false
	local function go()
		if decided then return end
		decided = true
		build(gui)
		task.delay(0.6, function()
			if Players.LocalPlayer.Parent then DevicePrompt.show() end
		end)
	end
	local function consider(snap)
		local opts = snap and snap.options
		if type(opts) ~= "table" then return end
		go()
	end
	consider(State.get())
	State.changed:Connect(consider)
	task.delay(20, go)
end

return DevicePrompt
