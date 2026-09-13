--!strict
-- Persistent HUD: respawn timer, two sliding menus, speed and money.
-- Placeholder data for now — this is the layout and the look.

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Shared.Audio)
local ClientOptions = require(script.Parent.Parent.Options)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local Panels = require(script.Parent.Panels)
local Responsive = require(script.Parent.Responsive)
local State = require(script.Parent.State)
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
-- ПЛИТА ТАЙМЕРА ПОЛУПРОЗРАЧНАЯ, и это единственное исключение из кирпичного
-- языка. Переход на кирпичи сделал сплошными все плашки разом, и таймер
-- уехал вместе с ними — а он, в отличие от панелей, висит поверх МИРА
-- и никуда не убирается: ни крестика, ни кнопки. Сплошной он закрывает кусок
-- коридора ровно посередине верхней кромки экрана, куда игрок и смотрит
-- на бегу. 0.42 — то самое число, что стояло здесь до кирпичей.
local TIMER_GHOST = 0.42

-- Прозрачность НАКЛАДЫВАЕТСЯ поверх собственной, а не заменяет её. У кромки
-- своя альфа 0.62, у фаски 0.52: присвоить им 0.42 значило бы сделать огранку
-- ЯРЧЕ, чем она была на сплошной плите, — ровно наоборот тому, о чём просят.
local function ghost(o: Instance, a: number)
	if o:IsA("UIStroke") then
		o.Transparency = 1 - (1 - o.Transparency) * (1 - a)
	elseif o:IsA("GuiObject") then
		o.BackgroundTransparency = 1 - (1 - o.BackgroundTransparency) * (1 - a)
	end
end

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
	-- Гаснет ПЛИТА со всей огранкой, а содержимое остаётся сплошным: гнездо
	-- с иконкой и строка отсчёта. Так было и до кирпичей — прозрачность
	-- стояла на самой плашке, а текст поверх неё читался в полную силу.
	ghost(bar, TIMER_GHOST)
	for _, d in ipairs(bar:GetChildren()) do ghost(d, TIMER_GHOST) end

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
		Name = "Icon", Glyph = "timer", MaxTextSize = 24, LayoutOrder = 1,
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

-- Таймер СВОЕЙ калитки, справа снизу. Та же плита, что у таймера
-- перераскладки, и та же полупрозрачность: висит поверх мира и никуда
-- не убирается. Показывает, сколько держатся лазеры дома; когда они
-- погасли — красным зовёт закрыть; когда держатся ношей — янтарным.
local function makeLockBar(parent: Instance): (TextLabel, Frame, Frame)
	-- На тач-экране правый нижний угол занят штатной кнопкой прыжка:
	-- плашка поднимается над ней, иначе таймер под пальцем.
	local touch = game:GetService("UserInputService").TouchEnabled
	local bar = Widgets.card({
		Name = "Lock",
		Size = UDim2.fromOffset(148, 44),
		Position = UDim2.new(1, -12, 1, touch and -132 or -12),
		AnchorPoint = Vector2.new(1, 1),
		BackgroundColor3 = Theme.color.panelDeep,
		Visible = false,
		Parent = parent,
	}, {
		Widgets.edge(2),
		Widgets.bevel(6),
	})
	ghost(bar, TIMER_GHOST)
	for _, d in ipairs(bar:GetChildren()) do ghost(d, TIMER_GHOST) end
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
	local well = Widgets.inset({
		Name = "Icon", Glyph = "lock", MaxTextSize = 22, LayoutOrder = 1,
		Size = UDim2.fromOffset(30, 30), Parent = row,
	})
	local value = Widgets.label({
		Name = "Value", Text = "1:30", LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X,
		TextSize = 26, Parent = row,
	})
	return value, bar, well
end

----------------------------------------------------------------
-- Sliding menu. side = -1 on the left, 1 on the right.
-- The arrow always stays fully on screen; only the column slides away,
-- otherwise the tap target sits half outside the viewport and gets lost.
----------------------------------------------------------------
type Entry = { glyph: string, label: string, sub: string?, accent: Color3, panel: () -> Frame }

local function makeMenu(parent: Instance, side: number, entries: { Entry }, host: Frame): (Frame, { TextButton }, { Frame })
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

	local buttons: { TextButton } = {}
	local panels: { Frame } = {}
	for i, entry in ipairs(entries) do
		local panel = entry.panel()
		panel.Parent = host
		panels[i] = panel
		local btn = Widgets.menuButton({
			Name = "Btn" .. i, LayoutOrder = i, Size = UDim2.fromOffset(BTN_W, BTN_H),
			Glyph = entry.glyph, Label = entry.label, Sub = entry.sub,
			Accent = entry.accent, Parent = list,
		})
		-- Activated covers mouse, touch and gamepad in one event
		buttons[i] = btn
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

	return container, buttons, panels
end

----------------------------------------------------------------
-- Всплывающая строка обратной связи: выкопал, посадил, не влезло.
-- Стопка под таймером, каждая гаснет сама.
----------------------------------------------------------------
local TONE = { good = Color3.fromRGB(126, 220, 128), bad = Color3.fromRGB(238, 110, 110), legendary = Color3.fromRGB(255, 200, 70) }

local function makeToasts(parent: Instance): (text: string, tone: string?) -> ()
	-- Выше рамки панелей (ZIndex 5): иначе объяснение отказа уезжает ПОД
	-- открытую панель, и кнопка PLANT на карточке отбивает молча.
	local stack = create("Frame", {
		Name = "Toasts", Size = UDim2.fromOffset(300, 160),
		Position = UDim2.new(0.5, 0, 0, 144), AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1, ZIndex = 20, Parent = parent,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}),
	})
	local order = 0
	return function(text: string, tone: string?)
		order += 1
		local card = Widgets.card({
			LayoutOrder = order, Size = UDim2.fromOffset(300, 34),
			BackgroundColor3 = Theme.color.panelDeep, Outline = 3, Parent = stack,
		}, { Widgets.edge(2), Widgets.bevel(4) })
		Widgets.label({
			Text = text, Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = 19,
			TextColor3 = TONE[tone or ""] or Theme.color.text, Parent = card,
		})
		task.delay(2.4, function()
			if not card.Parent then return end
			local fade = TweenInfo.new(0.35, Enum.EasingStyle.Quad)
			TweenService:Create(card, fade, { BackgroundTransparency = 1 }):Play()
			for _, d in ipairs(card:GetDescendants()) do
				if d:IsA("TextLabel") then TweenService:Create(d, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play() end
				if d:IsA("UIStroke") then TweenService:Create(d, fade, { Transparency = 1 }):Play() end
				if d:IsA("Frame") then TweenService:Create(d, fade, { BackgroundTransparency = 1 }):Play() end
			end
			task.wait(0.4)
			card:Destroy()
		end)
	end
end

-- Объявление на весь сервер: широкая плита под таймером, держится
-- N секунд и гаснет. Отдельно от тостов: тост — личная строка на две
-- секунды, объявление — событие для всех, крупнее и дольше.
local function makeBanner(parent: Instance): (text: string, seconds: number, tone: string?) -> ()
	local slot = create("Frame", {
		Name = "Banner", Size = UDim2.fromOffset(560, 64),
		Position = UDim2.new(0.5, 0, 0, 72), AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1, ZIndex = 21, Parent = parent,
	})
	local current: Frame? = nil
	return function(text: string, seconds: number, tone: string?)
		if current then current:Destroy(); current = nil end
		local accent = TONE[tone or ""] or Theme.color.text
		local card = Widgets.card({
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.color.panelDeep, Outline = 4, Parent = slot,
		}, { Widgets.edge(2), Widgets.bevel(6), Widgets.sheen(0.25) })
		current = card
		create("Frame", {
			Name = "Stripe", Size = UDim2.new(0, 8, 1, 0), BackgroundColor3 = accent, BorderSizePixel = 0, Parent = card,
		})
		Widgets.label({
			Text = text, Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(16, 0),
			TextScaled = true, MaxTextSize = 26, TextColor3 = accent, Parent = card,
		})
		task.delay(math.max(1, seconds or 5), function()
			if card.Parent == nil or current ~= card then return end
			local fade = TweenInfo.new(0.5, Enum.EasingStyle.Quad)
			TweenService:Create(card, fade, { BackgroundTransparency = 1 }):Play()
			for _, d in ipairs(card:GetDescendants()) do
				if d:IsA("TextLabel") then TweenService:Create(d, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play() end
				if d:IsA("UIStroke") then TweenService:Create(d, fade, { Transparency = 1 }):Play() end
				if d:IsA("Frame") then TweenService:Create(d, fade, { BackgroundTransparency = 1 }):Play() end
			end
			task.wait(0.55)
			if current == card then current = nil end
			card:Destroy()
		end)
	end
end

----------------------------------------------------------------
-- Скорость и деньги, слева внизу, над стандартным рюкзаком.
--
-- Раньше это были две отдельные пилюли, висевшие сами по себе, и читались
-- они строками из приложения. Теперь обе лежат на одной студовой плите
-- с общей рамкой: один предмет вместо двух, и тот же язык, что у колонок.
----------------------------------------------------------------
local STAT_W, STAT_H = 272, 46

local function makeStats(parent: Instance, speedText: string): (Frame, TextLabel, TextLabel, TextLabel, Frame)
	local box = Widgets.studs({
		Name = "Stats", Size = UDim2.fromOffset(STAT_W, STAT_H * 3 + 21),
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

	local function row(order: number, glyph: string, text: string, accent: Color3, plus: boolean?): TextLabel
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
			Size = UDim2.new(1, plus and -100 or -58, 1, 0), Position = UDim2.fromOffset(48, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 22,
			TextColor3 = accent, Parent = card,
		})
		if plus then
			Widgets.button({
				Text = "+", Size = UDim2.fromOffset(38, 32), Position = UDim2.new(1, -44, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5), MaxTextSize = 26, Accent = accent, Parent = card,
			})
		end
		return value
	end

	local speed = row(1, "speed", speedText, Theme.color.speed, true)
	-- Лента «STOLEN PLANT · SLOWED» поверх счётчика: пока несёшь чужое
	-- растение, число гаснет в серый, а над ним ложится красная плашка.
	-- Число не врёт — очки при краже никуда не деваются, — но игрок обязан
	-- видеть, что прямо сейчас они почти ничего не значат. Ложится ровно
	-- на поле числа, кнопка «+» справа остаётся открытой.
	local slow = Widgets.card({
		Name = "Slow", Visible = false, ZIndex = 3,
		Size = UDim2.new(1, -100, 0, 30), Position = UDim2.new(0, 48, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Theme.color.danger, Outline = 3, Parent = speed.Parent,
	}, { Widgets.edge(2), Widgets.bevel(3) })
	Widgets.label({
		Text = "STOLEN PLANT · SLOWED", Size = UDim2.fromScale(1, 1), ZIndex = 4,
		TextScaled = true, MaxTextSize = 15, TextColor3 = Theme.color.text, Parent = slow,
	})
	local money = row(2, "money", "$ 0", Theme.color.money, true)
	-- Третья строка — ради чего всё: сколько сад приносит в секунду. Без неё
	-- игрок сажает вслепую и не видит разницы между рядовым видом и редким.
	local income = row(3, "income", "+$ 0 /s", Theme.color.growing)
	return box, speed, money, income, slow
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
	local lockValue, lockBar, lockWell = makeLockBar(gui)

	local host = create("Frame", {
		Name = "Panels", Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, ZIndex = 5, Parent = gui,
	})

	-- Speed is bought one step at a time, so the button always shows the next step.
	-- Ускорения на старте нет, поэтому первая покупка это x2.
	local ownedTier = 0
	local nextTier = Theme.speedTiers[ownedTier + 1]

	local leftMenu, leftButtons = makeMenu(gui, -1, {
		{ glyph = "shop", label = "Shop",     accent = Theme.color.shop,     panel = Panels.shop },
		{ glyph = "index", label = "Index",    accent = Theme.color.index,    panel = Panels.index },
		{ glyph = "speedup", label = nextTier and string.format("x%d Speed", nextTier.mult) or "Max Speed",
		  sub = nextTier and string.format("R$ %d", nextTier.robux) or nil,
		  accent = Theme.color.speed,    panel = Panels.speed },
		{ glyph = "daily", label = "Daily", accent = Theme.color.growing, panel = Panels.daily },
		{ glyph = "settings", label = "Settings", accent = Theme.color.settings, panel = Panels.settings },
	}, host)

	local rightMenu, rightButtons, rightPanels = makeMenu(gui, 1, {
		{ glyph = "seed", label = "Growing",  sub = "0 / 3", accent = Theme.color.growing, panel = Panels.growing },
		{ glyph = "bag", label = "Backpack", sub = "0 / 5", accent = Theme.color.storage, panel = Panels.backpack },
		{ glyph = "store", label = "Storage",  sub = "$ 0",   accent = Theme.color.money,   panel = Panels.storage },
		{ glyph = "plot", label = "Garden",   accent = Theme.color.garden,  panel = Panels.garden },
	}, host)

	-- множитель рядом со скоростью это уже купленная ступень, на старте нулевая
	local statsBox, speedValue, moneyValue, incomeValue, slowStrip = makeStats(gui, "0")
	local toast = makeToasts(gui)
	local banner = makeBanner(gui)

	----------------------------------------------------------------
	-- Меню прилавка
	----------------------------------------------------------------
	-- Подошёл, нажал — снизу поднимается коробка с товаром. Факт «подошёл»
	-- и «отошёл» отдаёт сам ProximityPromptService: он уже считает расстояние
	-- за нас, и второй цикл по позиции игроку ничего не добавит.
	-- У рынка своё большое окно: там выбирают, сортируют и продают. Остальные
	-- три прилавка показывают ряд карточек — что куплено, что следующее
	-- и что ждёт дальше.
	local market, showMarket, hideMarket = Panels.market()
	market.ZIndex = 8
	market.Parent = gui

	local board, showBoard, hideBoard = Panels.board()
	-- НЕ в host: кнопка колонки гасит всех его детей-Frame, и меню лавки
	-- закрывалось бы любым нажатием на меню, а переоткрыть его, не выходя
	-- из круга, было бы нечем.
	board.ZIndex = 8
	board.Parent = gui

	-- Светящийся круг на земле вместо подсказки с клавишей: вошёл — меню
	-- открылось, вышел — закрылось.
	--
	-- Расстояние меряется от ПЕРСОНАЖА, а не от камеры. Это не придирка:
	-- ProximityPrompt считает от камеры, и на этом в проекте уже сгорел час
	-- отладки — механика была цела, врал тест со скриптовой камерой.
	--
	-- Touched здесь не работает в принципе: корневая деталь висит в двух
	-- с половиной студах над плоским диском и касается его только в прыжке.
	local inZone: string? = nil
	local function zoneLoop()
		local map = workspace:WaitForChild("Map", 30)
		local shops = map and map:WaitForChild("Shops", 30)
		while gui.Parent do
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local found: string? = nil
			if hrp and shops then
				for _, stand in ipairs(shops:GetChildren()) do
					local zone = stand:FindFirstChild("Zone")
					local spot = zone and zone:GetAttribute("Spot")
					if zone and typeof(spot) == "Vector3" then
						local r = zone:GetAttribute("Radius") or 9
						-- Гистерезис: выйти надо дальше, чем войти. Без него
						-- на самой кромке меню моргает каждый кадр.
						local edge = (inZone == zone:GetAttribute("Shop")) and (r + 2.5) or r
						local flat = Vector3.new(hrp.Position.X - spot.X, 0, hrp.Position.Z - spot.Z)
						if flat.Magnitude <= edge then found = zone:GetAttribute("Shop") end
					end
				end
			end
			if found ~= inZone then
				inZone = found
				hideBoard()
				hideMarket()
				if found == "market" then
					showMarket()
					Audio.play("ui_open")
				elseif found then
					showBoard(found)
					Audio.play("ui_open")
				else
					Audio.play("ui_close")
				end
			end
			task.wait(0.15)
		end
	end
	task.spawn(function()
		local ok, err = pcall(zoneLoop)
		if not ok then warn("[Hud] круги лавок: " .. tostring(err)) end
	end)

	-- Each cluster scales around its own anchor so nothing drifts off screen
	Responsive.attach(timerBar)
	Responsive.attach(lockBar)
	Responsive.attach(leftMenu)
	Responsive.attach(rightMenu)
	Responsive.attach(statsBox)
	Responsive.start(gui)

	----------------------------------------------------------------
	-- Живые данные
	----------------------------------------------------------------
	State.start()
	Net.event("Notify").OnClientEvent:Connect(function(text, tone)
		-- Тон уведомления и есть звук. Десять строк озвучивают всю обратную
		-- связь игры разом: отказы, покупки, доставку, потерю ноши.
		Audio.play(tostring(tone or "info"))
		toast(tostring(text), tone)
	end)
	-- Объявление на весь сервер: легендарная нора и где она.
	Net.event("Banner").OnClientEvent:Connect(function(text, seconds, tone)
		-- фанфара доставки: событие на весь сервер, а не личный «динь»
		Audio.play("deliver_big")
		banner(tostring(text), tonumber(seconds) or 5, tone)
	end)
	-- Личный звук без строки на экране: доставка, созревание, покупка.
	-- Имя приходит с сервера, громкость и тон живут в Audio.ids — на месте
	-- вызова их нет намеренно.
	Net.event("Sound").OnClientEvent:Connect(function(name, pitch)
		Audio.play(tostring(name), pitch and { pitch = pitch } or nil)
	end)

	----------------------------------------------------------------
	-- Счётчик скорости
	----------------------------------------------------------------
	-- Показываем ОЧКИ целиком, а мелкой строкой — сколько это студов
	-- в секунду. Число очков растёт в миллионы раз, скорость в четыре
	-- с половиной: игрок видит, что стал заметно быстрее, но карта
	-- не ломается и управление не разъезжается.
	--
	-- Между посылками слепка очки дотикиваются локально по атрибуту
	-- TrainGain, который сервер ставит на персонажа, пока тот на велосипеде.
	local shownPoints, shownAt = 0, os.clock()
	local function livePoints(): number
		local ch = player.Character
		local gain = ch and ch:GetAttribute("TrainGain")
		if not gain then return shownPoints end
		return shownPoints + gain * (os.clock() - shownAt)
	end

	local function paintSpeed()
		-- Очки пишутся ЦЕЛИКОМ, в отличие от денег. Это счётчик рекорда,
		-- и в нём важен каждый разряд: «12,021,000» читается как достижение,
		-- «12.0M» — как округление. Студов в секунду НЕ ПОКАЗЫВАЕМ: цифра
		-- «27.7» рядом с миллионами очков выдавала бы, что скорости на самом
		-- деле немного. Пусть игрок видит только, как растёт число.
		speedValue.Text = Panels.count(livePoints())
		-- С краденым растением в руках счётчик гаснет, поверх — лента.
		local ch = player.Character
		local stealing = (ch and ch:GetAttribute("CarryKind") == "plant") == true
		slowStrip.Visible = stealing
		speedValue.TextColor3 = stealing and Theme.color.locked or Theme.color.speed
	end

	local function paint()
		local snap = State.get()
		shownPoints, shownAt = snap.speedPoints or 0, os.clock()
		moneyValue.Text = "$ " .. Panels.money(snap.money)
		-- Тот же формат, что на табличке над грядкой: Seeds.rate держит три
		-- значащих цифры, а Panels.money округлил бы первое выращенное
		-- растение до честного нуля.
		incomeValue.Text = "+$ " .. Seeds.rate(snap.income or 0) .. " /s"
		paintSpeed()
		-- Кнопка награды говорит, есть ли что забрать. Левая колонка задвинута
		-- по умолчанию, поэтому одной подписи мало — при входе сервер шлёт
		-- ещё и тост, и вот он до игрока доходит всегда.
		local daily = snap.daily or {}
		local dailyBtn = leftButtons[4]
		if dailyBtn then
			local lbl = dailyBtn:FindFirstChild("Label") :: TextLabel?
			local sub = dailyBtn:FindFirstChild("Sub") :: TextLabel?
			if lbl then lbl.Text = ("Daily %d/7"):format(daily.day or 1) end
			if sub then
				sub.Text = daily.claimable and "READY" or "claimed"
				sub.TextColor3 = daily.claimable and Theme.color.money or Theme.color.textDim
			end
		end
		ClientOptions.adopt(snap)
		local growSub = rightButtons[1] and rightButtons[1]:FindFirstChild("Sub")
		if growSub then (growSub :: TextLabel).Text = ("%d / %d"):format(#snap.garden, snap.slots) end
		local bagSub = rightButtons[2] and rightButtons[2]:FindFirstChild("Sub")
		if bagSub then (bagSub :: TextLabel).Text = ("%d / %d"):format(snap.bagUsed, snap.bagSize) end
		local storeSub = rightButtons[3] and rightButtons[3]:FindFirstChild("Sub")
		if storeSub then (storeSub :: TextLabel).Text = "$ " .. Panels.money(snap.storageWorth or 0) end
		-- следующая ступень скорости, которую можно купить
		local nextStep = Theme.speedTiers[snap.speedTier + 1]
		local speedBtn = leftButtons[3]
		if speedBtn then
			local lbl = speedBtn:FindFirstChild("Label") :: TextLabel?
			local s = speedBtn:FindFirstChild("Sub") :: TextLabel?
			if lbl then lbl.Text = nextStep and ("x%d Training"):format(nextStep.mult) or "Max Training" end
			if s then s.Text = nextStep and ("R$ %d"):format(nextStep.robux) or "" end
		end
	end
	paint()
	State.changed:Connect(paint)
	task.spawn(function()
		while gui.Parent do
			paintSpeed()
			task.wait(0.25)
		end
	end)
	-- Деньги идут отдельным сообщением каждую секунду: полный слепок ради
	-- одного числа перестраивал бы все панели.
	State.moneyChanged:Connect(function(money)
		moneyValue.Text = "$ " .. Panels.money(money)
	end)

	----------------------------------------------------------------
	-- Посадка: клавиша F, а на телефоне своя кнопка от ContextActionService.
	--
	-- Не E: на E сидят все подсказки — копать, собирать, торговать, — а
	-- ContextActionService забирает клавишу себе и перебивает их все. С E тут
	-- переставали работать и нора, и прилавок.
	--
	-- Координаты клиент не шлёт — сервер берёт их с персонажа, иначе посадить
	-- можно было бы куда угодно.
	----------------------------------------------------------------
	local planting = false
	ContextActionService:BindAction("PlantSeed", function(_, inputState)
		if inputState ~= Enum.UserInputState.Begin or planting then return end
		planting = true
		task.spawn(function()
			pcall(function() Net.fn("PlantSeed"):InvokeServer() end)
			task.wait(0.25)
			planting = false
		end)
	end, true, Enum.KeyCode.F)
	ContextActionService:SetTitle("PlantSeed", "PLANT")
	ContextActionService:SetPosition("PlantSeed", UDim2.new(1, -140, 1, -150))

	----------------------------------------------------------------
	-- Убрать из рук: клавиша G, на телефоне своя кнопка.
	--
	-- Кнопка есть только пока в руках что-то есть: висящая всё время «STOW»
	-- обещает действие, которого нет, и занимает угол экрана под палец.
	----------------------------------------------------------------
	----------------------------------------------------------------
	-- Клавиша B открывает рюкзак
	----------------------------------------------------------------
	-- Роблоксовский инвентарь на «~» показывает Tool-ы из нижних слотов,
	-- а наш рюкзак — это отдельная панель, и добраться до неё можно было
	-- только мышкой по стрелке справа. На телефоне стрелка остаётся,
	-- на клавиатуре теперь есть привычная буква.
	local BAG_PANEL = 2   -- порядок в правой колонке: Growing, Backpack, Storage, Garden
	ContextActionService:BindAction("OpenBackpack", function(_, inputState)
		if inputState ~= Enum.UserInputState.Begin then return end
		local panel = rightPanels[BAG_PANEL]
		if not panel then return end
		local wasVisible = panel.Visible
		for _, other in ipairs(host:GetChildren()) do
			if other:IsA("Frame") then other.Visible = false end
		end
		panel.Visible = not wasVisible
	end, false, Enum.KeyCode.B)

	local stowing = false
	local stowBound = false
	local function bindStow(on: boolean)
		if on == stowBound then return end
		stowBound = on
		if not on then
			ContextActionService:UnbindAction("StowItem")
			return
		end
		ContextActionService:BindAction("StowItem", function(_, inputState)
			if inputState ~= Enum.UserInputState.Begin or stowing then return end
			stowing = true
			task.spawn(function()
				pcall(function() Net.fn("StowItem"):InvokeServer() end)
				task.wait(0.25)
				stowing = false
			end)
		end, true, Enum.KeyCode.G)
		ContextActionService:SetTitle("StowItem", "STOW")
		ContextActionService:SetPosition("StowItem", UDim2.new(1, -140, 1, -240))
	end

	-- Следим за самим персонажем: Tool лежит внутри него ровно тогда, когда
	-- предмет вынут в руки. Ссылку на персонажа каждый раз спрашиваем заново —
	-- взятая один раз, она переживает смерть и врёт до конца сессии.
	task.spawn(function()
		while gui.Parent do
			local char = player.Character
			bindStow(char ~= nil and char:FindFirstChildOfClass("Tool") ~= nil)
			task.wait(0.3)
		end
	end)

	-- One clock for everyone: server time modulo the period, no networking
	--
	-- Перераскладка каждые пять минут выносит всех из коридора домой, и до сих
	-- пор это был беззвучный телепорт. Отсчёт звучит только ТАМ, где он что-то
	-- значит: за порогом. На базе перераскладка ни на что не влияет, и звонить
	-- там незачем.
	local beeped: { [number]: boolean } = {}
	task.spawn(function()
		while gui.Parent do
			local left = RESET_PERIOD - (workspace:GetServerTimeNow() % RESET_PERIOD)
			timerValue.Text = formatLeft(left)
			timerValue.TextColor3 = (left <= 15) and Theme.color.danger or Theme.color.text

			-- Своя калитка: три атрибута на папке огорода, которые ставит
			-- Defense. Огород ищется по владельцу каждый такт — это шесть
			-- папок, и так плашка переживает переезд в другой огород.
			local mine
			local plots = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Plots")
			for _, p in ipairs(plots and plots:GetChildren() or {}) do
				if p:GetAttribute("Owner") == player.UserId then mine = p break end
			end
			if mine then
				lockBar.Visible = true
				local on, held = mine:GetAttribute("LockOn"), mine:GetAttribute("LockHeld")
				local glyph = lockWell:FindFirstChild("Glyph")
				if on and held then
					lockValue.Text = "HELD"
					lockValue.TextColor3 = Color3.fromRGB(255, 176, 60)
					if glyph and glyph:IsA("ImageLabel") then glyph.ImageColor3 = Color3.fromRGB(255, 176, 60) end
				elseif on then
					local rest = math.max(0, (mine:GetAttribute("LockUntil") or 0) - workspace:GetServerTimeNow())
					lockValue.Text = ("%d:%02d"):format(math.ceil(rest) // 60, math.ceil(rest) % 60)
					-- Тот же порог, что у таймера перераскладки наверху.
					lockValue.TextColor3 = rest <= 15 and Theme.color.danger or Theme.color.text
					if glyph and glyph:IsA("ImageLabel") then glyph.ImageColor3 = Theme.color.text end
				else
					lockValue.Text = "OPEN"
					lockValue.TextColor3 = Theme.color.danger
					if glyph and glyph:IsA("ImageLabel") then glyph.ImageColor3 = Theme.color.danger end
				end
			else
				lockBar.Visible = false
			end

			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local outside = hrp ~= nil and hrp.Position.Z > Config.threshold
			local whole = math.ceil(left)
			if left > 12 then table.clear(beeped) end
			for _, mark in ipairs({ 10, 5, 3 }) do
				if outside and whole == mark and not beeped[mark] then
					beeped[mark] = true
					Audio.play("zone_warn", { pitch = 0.9 + (10 - mark) * 0.05 })
				end
			end
			if outside and whole <= 1 and not beeped[0] then
				beeped[0] = true
				Audio.play("zone_shut")
			end
			task.wait(0.25)
		end
	end)
end

return Hud
