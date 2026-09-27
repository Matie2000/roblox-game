--!strict
-- Persistent HUD: respawn timer, two books (MENU and GARDEN), speed and money.

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Shared.Audio)
local ClientOptions = require(script.Parent.Parent.Options)
local Config = require(ReplicatedStorage.Shared.Config)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local EventCatalog = require(ReplicatedStorage.Shared.EventCatalog)
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local Juice = require(script.Parent.Juice)
local Thumb = require(script.Parent.Thumb)
local Panels = require(script.Parent.Panels)
local Responsive = require(script.Parent.Responsive)
local State = require(script.Parent.State)
local Hotbar = require(script.Parent.Hotbar)
local Tutorial = require(script.Parent.Tutorial)
local DevicePrompt = require(script.Parent.DevicePrompt)
local create = Widgets.create

local Hud = {}

local RESET_PERIOD = Config.zoneCycle  -- то же число, что у сервера (Config.zoneCycle) между раскладками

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
local function makeTimer(parent: Instance): (TextLabel, Frame)
	-- Тёмная плита под таймером: на референсе её нет, но без неё владелец
	-- увидел «бэкграунд слетел» — плашка остаётся.
	local bar = Widgets.card({
		Name = "Timer",
		Size = UDim2.fromOffset(214, 52),
		Position = UDim2.new(0.5, 0, 0, 12),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.color.panel, BackgroundTransparency = 0.15,
		Parent = parent,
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
		Name = "Icon", Glyph = "timer", MaxTextSize = 24, LayoutOrder = 1,
		Size = UDim2.fromOffset(34, 34), Parent = row,
	})
	-- AutomaticSize вместо TextScaled: строка должна мерить сама себя, иначе
	-- раскладке нечего центрировать.
	local value = Widgets.label({
		Name = "Value", Text = "in 5m 00s", LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X,
		TextSize = 30, Parent = row,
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
		Size = UDim2.fromOffset(160, 44),
		Position = UDim2.new(1, -12, 1, touch and -132 or -12),
		AnchorPoint = Vector2.new(1, 1),
		BackgroundColor3 = Theme.color.panel, BackgroundTransparency = 0.15,
		Visible = false,
		Parent = parent,
	})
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
		TextSize = 30, Parent = row,
	})
	return value, bar, well
end

----------------------------------------------------------------
-- Две книги: MENU слева и GARDEN справа.
----------------------------------------------------------------
-- Прежде было две выдвижные колонки по семь кнопок разных цветов, и каждая
-- панель — своё окно со своей шапкой. Владелец: «много кнопок, все в разном
-- стиле, выглядит плохо; сделаем две книги — слева MENU, справа GARDEN,
-- формат панелей тот же, дизайн выразительнее и в одном стиле».
--
-- Книга — это обложка ОДНОГО цвета (синий у MENU, зелёный у GARDEN)
-- с закладками сверху одной формы, различаются они иконкой, а не цветом.
-- Панели остались теми же (`Panels.*`): книга берёт готовую панель,
-- кладёт её на разворот и только перекрашивает её шапку в цвет книги
-- и прячет крестик — крестик у книги один, на обложке. Так все кнопки,
-- счётчики и покупки за Robux в шапках панелей остались на месте.
--
-- В закрытом состоянии от книги на экране только корешок у края —
-- вертикальная плашка с иконкой и словом; он и открывает книгу.
-- Открыта всегда одна: открытие второй закрывает первую.
type Tab = { glyph: string, label: string, sub: string?, thumb: { biome: number, slot: number, kind: string }?, panel: () -> Frame }
type Book = { title: string, glyph: string, accent: Color3, side: number, tabs: { Tab } }

local TAB_H = 50          -- квадрат закладки; активный на шесть крупнее

local books: { any } = {}

local function closeBooks()
	for _, b in ipairs(books) do b.close() end
end

local TAB_W = 50

local function makeBook(parent: Instance, book: Book)
	local left = book.side < 0
	local accent = book.accent

	-- Корешок у края экрана: ОДНА ИКОНКА, без слова (владелец: «слева
	-- просто иконку книжечки, справа иконку огорода»). Студы: объёмная
	-- квадратная кнопка цвета книги, как боковые кнопки на референсе.
	local spine = Widgets.button({
		Name = book.title .. "Spine", Text = "", Size = UDim2.fromOffset(66, 66),
		Position = left and UDim2.new(0, 10, 0.5, 0) or UDim2.new(1, -10, 0.5, 0),
		AnchorPoint = Vector2.new(left and 0 or 1, 0.5), Accent = accent, Parent = parent,
	})
	local spineIcon = Icons.get(book.glyph)
	if spineIcon then
		local glyph = create("ImageLabel", {
			Name = "Glyph", Image = spineIcon.id, ImageColor3 = Theme.color.onColor, BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(1, -16, 1, -14), Position = UDim2.fromOffset(8, 6), Parent = spine,
		})
		-- иконка корешка чуть покачивается и в покое: кнопка живая
		Juice.idle(glyph, 5)
	end
	-- наведение: подрастает, иконка кивает, сбоку подпись (владелец:
	-- «навожусь на книжечку — вылазит и показывается, что это»)
	local spineTip = book.title:sub(1, 1) .. book.title:sub(2):lower()
	Juice.hover(spine, { tip = spineTip, side = left and "right" or "left", scale = 1.1 })

	-- Книга — окно по центру: обложки нет, окно и есть сама панель
	-- (тёмная плита в студах с цветной шапкой), закладки над ним.
	-- Книга живёт в тех же «базовых» пикселях 1280×720, что и весь HUD
	-- (Responsive: один множитель на экран), и сама подбирает размер под
	-- то, что осталось между кнопками сверху и слотами снизу (27 сентября
	-- 2026; владелец: «меню не оптимизировано под все устройства»). Прежние
	-- доли экрана с минимумом 640×400 на телефоне вылезали за край
	-- и ложились под слоты.
	local root = create("Frame", {
		Name = book.title .. "Book", Size = UDim2.fromOffset(860, 470),
		Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1, Visible = false, ZIndex = 6, Parent = parent,
	})
	local fit = Responsive.attach(root)
	-- сверху: таймер с кнопками (~68) и ряд закладок с запасом на подъём (~72);
	-- снизу: слоты хотбара (~96)
	local TOP, BOTTOM = 140, 96
	local function layout()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local f = math.max(0.3, fit.Scale)
		local bw, bh = vp.X / f, vp.Y / f
		local w = math.clamp(bw - 60, 560, 900)
		local h = math.clamp(bh - TOP - BOTTOM, 300, 480)
		root.Size = UDim2.fromOffset(w, h)
		root.Position = UDim2.new(0.5, 0, 0, (TOP + h / 2) * f)
	end
	fit:GetPropertyChangedSignal("Scale"):Connect(layout)
	local function watchCam()
		local cam = workspace.CurrentCamera
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
	end
	watchCam()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() watchCam(); layout() end)
	layout()
	local pages = create("Frame", {
		Name = "Pages", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7, Parent = root,
	})
	-- закладки: объёмные квадраты своего цвета, активная — с белой
	-- обводкой и чуть выше, как кнопки-вкладки World/Limited на референсе
	-- ряд закладок прижат ВПРАВО (27 сентября 2026): слева на кромке окна
	-- теперь сидит крупный заголовок с иконкой, справа из угла торчит
	-- крестик — ему оставлено место
	local tabs = create("Frame", {
		Name = "Tabs", Size = UDim2.new(1, -110, 0, TAB_H + 14), Position = UDim2.new(0, 14, 0, -(TAB_H + 6)),
		BackgroundTransparency = 1, ZIndex = 5, Parent = root,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
			HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	local buttons: { TextButton } = {}
	local panels: { Frame } = {}
	local active = 0

	local juicy: { any } = {}
	local function pick(i: number)
		active = i
		for k, panel in ipairs(panels) do panel.Visible = (k == i) end
		for k, btn in ipairs(buttons) do
			local on = k == i
			local tone = Theme.tone[book.tabs[k].glyph] or accent
			btn.BackgroundColor3 = on and tone or tone:Lerp(Theme.color.panelDeep, 0.55)
			local rim = btn:FindFirstChildOfClass("UIStroke")
			if rim then rim.Color = on and Theme.color.onColor or Theme.color.ink end
			-- активная ВИСИТ поднятой и крупнее (владелец: «нажимаешь — она
			-- вверх такая висит»); размер не меняется, её слот держит место
			if juicy[k] then juicy[k]:setActive(on) end
			local slot = btn.Parent
			if slot and slot:IsA("GuiObject") then slot.ZIndex = on and 7 or 5 end
			btn.ZIndex = on and 7 or 5
		end
	end

	local function open(i: number)
		closeBooks()
		root.Visible = true
		spine.Visible = false
		pick(i)
	end
	local function closeBook()
		if not root.Visible then return end
		root.Visible = false
		spine.Visible = true
		for _, panel in ipairs(panels) do panel.Visible = false end
	end

	for i, tab in ipairs(book.tabs) do
		local panel = tab.panel()
		-- Панель во всё окно, без своих ограничителей; её шапка и есть
		-- шапка окна, её крестик закрывает книгу.
		panel.Size = UDim2.fromScale(1, 1)
		panel.Position = UDim2.new()
		panel.AnchorPoint = Vector2.new(0, 0)
		panel.ZIndex = 7
		local limit = panel:FindFirstChildOfClass("UISizeConstraint")
		if limit then limit:Destroy() end
		local header = panel:FindFirstChild("Header")
		local x = header and header:FindFirstChild("Close")
		if x and x:IsA("GuiButton") then
			x.Activated:Connect(function()
				Audio.play("ui_close")
				closeBook()
			end)
		end
		panel.Visible = false
		panel.Parent = pages
		panels[i] = panel

		-- ЗАКЛАДКА — ОДНА ИКОНКА, без слов. Подпись и подстрочник остаются
		-- в дереве невидимыми: по ним paint() обновляет счётчики.
		-- закладка стоит в своём слоте: слот держит место в раскладке,
		-- а сама кнопка внутри может подниматься и расти, не толкая соседей
		local slot = create("Frame", {
			Name = "Slot" .. i, LayoutOrder = i, Size = UDim2.fromOffset(TAB_W + 6, TAB_H + 6),
			BackgroundTransparency = 1, ZIndex = 5, Parent = tabs,
		})
		local btn = Widgets.button({
			Name = "Tab" .. i, Text = "", Size = UDim2.fromOffset(TAB_W, TAB_H),
			Position = UDim2.new(0.5, 0, 1, 0), AnchorPoint = Vector2.new(0.5, 1),
			Accent = Theme.tone[tab.glyph] or accent, ZIndex = 5, Parent = slot,
		})
		local icon = Icons.get(tab.glyph)
		-- Seeds и Plants — настоящие модели, семечко яблони и яблоня, как
		-- в быстром рюкзаке (владелец: «рюкзак на семечку, сундучок на
		-- растение, чтобы было понятно»)
		local vp = tab.thumb and Thumb.make(btn, tab.thumb.biome, tab.thumb.slot, tab.thumb.kind, { small = true, zIndex = 6 })
		if vp then
			vp.Name = "Glyph"
			vp.Size = UDim2.new(1, -6, 1, -8)
			vp.Position = UDim2.fromOffset(3, 1)
		elseif icon then
			create("ImageLabel", {
				Name = "Glyph", Image = icon.id, ImageColor3 = Theme.color.onColor,
				BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
				Size = UDim2.new(1, -14, 1, -12), Position = UDim2.fromOffset(7, 5), Parent = btn,
			})
		else
			Widgets.inset({
				Name = "Well", Glyph = tab.glyph, MaxTextSize = 26, Size = UDim2.fromOffset(34, 34),
				Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), Parent = btn,
			})
		end
		Widgets.label({
			Name = "Label", Text = tab.label, Size = UDim2.new(1, 0, 0, 20), Visible = false, Parent = btn,
		})
		if tab.sub then
			Widgets.label({ Name = "Sub", Text = tab.sub, Size = UDim2.new(1, 0, 0, 14), Visible = false, Parent = btn })
		end
		btn.Activated:Connect(function()
			pick(i)
		end)
		-- подпись снизу берёт живой текст: у Speed он «x4 Speed» и меняется
		local labelObj = btn:FindFirstChild("Label")
		juicy[i] = Juice.hover(btn, {
			tip = function() return labelObj and labelObj:IsA("TextLabel") and labelObj.Text or tab.label end,
			side = "below", lift = 5, scale = 1.08, activeLift = 8, activeScale = 1.1,
		})
		buttons[i] = btn
	end
	-- закладка по умолчанию — первая, но страницы до открытия спрятаны:
	-- панель с хуком на Visible (индекс) не должна строиться вхолостую
	pick(1)
	for _, panel in ipairs(panels) do panel.Visible = false end

	spine.Activated:Connect(function()
		Audio.play("ui_open")
		open(math.max(active, 1))
	end)

	local handle = {
		spine = spine, root = root, buttons = buttons, panels = panels,
		open = open, close = closeBook, isOpen = function() return root.Visible end,
		activeTab = function() return active end,
	}
	table.insert(books, handle)
	return handle
end

----------------------------------------------------------------
-- Всплывающая строка обратной связи: выкопал, посадил, не влезло.
-- Стопка под таймером, каждая гаснет сама.
----------------------------------------------------------------
local TONE = { good = Color3.fromRGB(126, 220, 128), bad = Color3.fromRGB(238, 110, 110), legendary = Color3.fromRGB(255, 200, 70), secret = Color3.fromRGB(190, 184, 206) }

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
			BackgroundColor3 = Theme.color.panel, Outline = 3, Parent = stack,
		})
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
-- ОЧЕРЕДЬ (17 сентября 2026, события): объявление легендарной норы идёт
-- через 0.35 с после начала раскладки, объявление события — когда падают
-- блоки, метеоры — каждые 14 с; прежний makeBanner сносил текущую плиту
-- любым новым вызовом. Теперь плита держится не меньше MIN_SHOW, следующая
-- ждёт в очереди (не длиннее двух: третья вытесняет самую старую).
local BANNER_MIN_SHOW = 2.5
local function makeBanner(parent: Instance): (text: string, seconds: number, tone: string?) -> ()
	local slot = create("Frame", {
		Name = "Banner", Size = UDim2.fromOffset(560, 64),
		Position = UDim2.new(0.5, 0, 0, 72), AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1, ZIndex = 21, Parent = parent,
	})
	local current: Frame? = nil
	local shownAt = 0
	local queue: { { text: string, seconds: number, tone: string? } } = {}
	local show
	local function next_()
		local item = table.remove(queue, 1)
		if item then show(item.text, item.seconds, item.tone) end
	end
	show = function(text: string, seconds: number, tone: string?)
		if current then current:Destroy(); current = nil end
		shownAt = os.clock()
		local accent = TONE[tone or ""] or Theme.color.text
		-- Полупрозрачная плита (владелец: «полупрозрачным, но не сильно»):
		-- объявление лежит поверх мира и не должно закрывать его целиком.
		local card = Widgets.studs({
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.42, Parent = slot,
		})
		local studsLayer = card:FindFirstChild("Studs")
		if studsLayer and studsLayer:IsA("ImageLabel") then studsLayer.ImageTransparency = 0.75 end
		Widgets.outline(4).Parent = card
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
			next_()
		end)
	end
	return function(text: string, seconds: number, tone: string?)
		if current and os.clock() - shownAt < BANNER_MIN_SHOW then
			table.insert(queue, { text = text, seconds = seconds, tone = tone })
			while #queue > 2 do table.remove(queue, 1) end
			return
		end
		show(text, seconds, tone)
	end
end

----------------------------------------------------------------
-- Чип события, справа сверху (17 сентября 2026)
----------------------------------------------------------------
-- Пока идёт событие: иконка, имя цветом события, отсчёт и строка «что
-- делать» — ребёнок должен понять за секунду, зачем это. За `Config.events.reveal`
-- секунд до следующего — «NEXT: RAIN SHOWER · 0:45». Всё читается из
-- атрибутов EventState (EventCatalog), сервер ничего не шлёт по кадрам.
local function makeEventChip(parent: Instance)
	local bar = Widgets.card({
		Name = "Event", Size = UDim2.fromOffset(262, 66),
		Position = UDim2.new(1, -12, 0, 12), AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Theme.color.panel, BackgroundTransparency = 0.15,
		Visible = false, Parent = parent,
	})
	-- полоса-пилюля ВНУТРИ плиты (владелец: «золотая полоска не входит
	-- в кубик»): квадратная во всю высоту торчала из скруглённых углов
	local stripe = create("Frame", {
		Name = "Stripe", Size = UDim2.new(0, 6, 1, -16), Position = UDim2.fromOffset(7, 8),
		BackgroundColor3 = Theme.color.index, BorderSizePixel = 0, Parent = bar,
	}, { Widgets.corner(Widgets.PILL) })
	local well = Widgets.inset({
		Name = "Icon", Glyph = "seed", MaxTextSize = 24,
		Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(14, 8), Parent = bar,
	})
	local name = Widgets.label({
		Name = "Name", Text = "", Size = UDim2.new(1, -124, 0, 24), Position = UDim2.fromOffset(56, 6),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 18, Parent = bar,
	})
	local left = Widgets.label({
		Name = "Left", Text = "", Size = UDim2.fromOffset(62, 24), Position = UDim2.new(1, -8, 0, 6),
		AnchorPoint = Vector2.new(1, 0), TextXAlignment = Enum.TextXAlignment.Right,
		TextScaled = true, MaxTextSize = 20, Parent = bar,
	})
	local action = Widgets.label({
		Name = "Action", Text = "", Size = UDim2.new(1, -66, 0, 22), Position = UDim2.fromOffset(56, 34),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 13,
		TextColor3 = Theme.color.textDim, Parent = bar,
	})
	-- тот же множитель масштаба, что у таймера и замка (Responsive);
	-- «выскок» при появлении — от 0.8 его к нему, а не к единице
	local pop = Responsive.attach(bar)
	local shownId: string? = nil
	-- иконка — своим цветом (пак цветной, умножать его цветом события
	-- значит красить купюры в оливковый); цвет события несут полоса и имя
	local function paintIcon(glyph: string)
		local g = well:FindFirstChild("Glyph")
		if g then g:Destroy() end
		local ic = Icons.get(glyph)
		if ic then
			create("ImageLabel", {
				Name = "Glyph", Image = ic.id, ImageColor3 = ic.color, BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), Parent = well,
			})
		end
	end
	local function set(e, key: string, mode: string, seconds: number)
		if shownId ~= key then
			shownId = key
			stripe.BackgroundColor3 = e.color
			name.TextColor3 = e.color
			paintIcon(e.glyph or "seed")
			name.Text = mode == "next" and ("NEXT: " .. e.name) or e.name
			action.Text = mode == "next" and "Get ready — starts when the burrows respawn" or e.action
			bar.Visible = true
			local target = pop.Scale
			pop.Scale = target * 0.8
			TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = target }):Play()
		end
		local sec = math.max(0, math.floor(seconds))
		left.Text = ("%d:%02d"):format(sec // 60, sec % 60)
		left.TextColor3 = (mode == "on" and seconds <= 15) and Theme.color.danger or Theme.color.text
	end
	return function()
		local now = workspace:GetServerTimeNow()
		local e, untilT = EventCatalog.active()
		if e and untilT then
			set(e, "on:" .. e.id, "on", untilT - now)
			return
		end
		local f = EventCatalog.state()
		local nextId, nextAt = f and f:GetAttribute("NextId"), f and f:GetAttribute("NextAt")
		local ne = EventCatalog.get(nextId)
		local reveal = (Config.events and Config.events.reveal) or 60
		if ne and type(nextAt) == "number" and nextAt - now <= reveal and nextAt - now > -1 then
			set(ne, "next:" .. ne.id, "next", nextAt - now)
			return
		end
		if bar.Visible then bar.Visible = false; shownId = nil end
	end
end

----------------------------------------------------------------
-- Скорость и деньги, слева внизу, над стандартным рюкзаком.
--
-- Раньше это были две отдельные пилюли, висевшие сами по себе, и читались
-- они строками из приложения. Теперь обе лежат на одной студовой плите
-- с общей рамкой: один предмет вместо двух, и тот же язык, что у колонок.
----------------------------------------------------------------
-- Чуть меньше прежних 272×46 (владелец: «показатели скорости и денег чуть
-- поменьше, не сильно»): пятнадцать знаков с запятыми на потолке всё ещё
-- влезают при 19 кегле.
-- Три цифры слева снизу на тёмной плите в студах: строки — тёмные
-- карточки с иконкой, цветной цифрой и объёмным «+». Референс держит
-- цифры прямо на мире, но без плиты владелец увидел «бэкграунд слетел».
local STAT_W, STAT_H = 262, 42

local CHIP_W = 38
local function chip(card: Instance, plus: boolean): Frame
	local c = Widgets.card({
		Name = "Mult", Visible = false, ZIndex = 3,
		Size = UDim2.fromOffset(CHIP_W, 22), Position = UDim2.new(1, -(plus and 44 or 8), 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Theme.color.speed, Outline = 2, Parent = card,
	}, { Widgets.band() })
	Widgets.label({
		Name = "Text", Text = "x2", Size = UDim2.fromScale(1, 1), ZIndex = 4,
		TextScaled = true, MaxTextSize = 16, TextColor3 = Theme.color.onColor, Parent = c,
	})
	return c
end

-- Показать множитель или спрятать; число под ним ужимается, чтобы
-- пятнадцать знаков на потолке не заезжали под чип.
local function setChip(c: Frame, value: TextLabel, plus: boolean, text: string?)
	local lbl = c:FindFirstChild("Text") :: TextLabel?
	if text and lbl then lbl.Text = text end
	c.Visible = text ~= nil
	local pad = (plus and 44 or 8) + (text and (CHIP_W + 6) or 0)
	value.Size = UDim2.new(1, -(STAT_H + pad), 1, 0)
end

-- БЕЗ ПЛИТ (27 сентября 2026; владелец: «не нравится, что в кубике —
-- просто кроссовки и число, без белого фона; икс и плюсики остаются»):
-- как у PS99 — крупная иконка и цифра в обводке прямо поверх мира.
local function makeStats(parent: Instance, speedText: string): (Frame, TextLabel, TextLabel, TextLabel, Frame, TextButton?, Frame, Frame, TextButton?, TextButton)
	local box = create("Frame", {
		Name = "Stats", Size = UDim2.fromOffset(STAT_W, STAT_H * 3 + 24),
		Position = UDim2.new(0, 12, 1, -12), AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 1, Parent = parent,
	})

	local list = create("Frame", {
		Name = "List", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = box,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})

	-- у каждой строки СВОЙ плюсик: раньше оба писались в одну переменную,
	-- наружу уходил плюсик денег, и он открывал скорость, а плюсик скорости
	-- не делал ничего
	local pluses: { [string]: TextButton } = {}
	local function row(order: number, glyph: string, text: string, accent: Color3, plus: boolean?): TextLabel
		local card = create("Frame", {
			Name = glyph, LayoutOrder = order, Size = UDim2.fromOffset(STAT_W - 16, STAT_H),
			BackgroundTransparency = 1, Parent = list,
		})
		Widgets.inset({
			Name = "Well", Glyph = glyph, MaxTextSize = 28,
			Size = UDim2.fromOffset(STAT_H + 4, STAT_H + 4), Position = UDim2.new(0, -2, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5), Parent = card,
		})
		local value = Widgets.label({
			Name = "Value", Text = text,
			Size = UDim2.new(1, plus and -(STAT_H + 44) or -(STAT_H + 8), 1, 0), Position = UDim2.fromOffset(STAT_H + 4, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 28,
			TextColor3 = accent, Parent = card,
		})
		-- обводка 5: при 3.4 в кружках 9, 6, 0 просвечивал мир (владелец:
		-- «в девятках, шестёрках осталась беленькая часть»)
		local stroke = value:FindFirstChildOfClass("UIStroke")
		if stroke then stroke.Thickness = 5 end
		if plus then
			pluses[glyph] = Widgets.button({
				Text = "+", Size = UDim2.fromOffset(32, 30), Position = UDim2.new(1, -38, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5), MaxTextSize = 24, Accent = accent, Parent = card,
			})
		end
		return value
	end

	local speed = row(1, "speed", speedText, Theme.color.speed, true)
	-- Лента «STOLEN PLANT · SLOWED» поверх счётчика: пока несёшь чужое
	-- растение, число гаснет в серый, а над ним ложится красная плашка.
	-- Число не врёт — очки при краже никуда не деваются, — но игрок обязан
	-- видеть, что прямо сейчас они почти ничего не значат.
	local slow = Widgets.card({
		Name = "Slow", Visible = false, ZIndex = 3,
		Size = UDim2.new(1, -(STAT_H + 44), 0, 26), Position = UDim2.new(0, STAT_H + 2, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Theme.color.danger, Outline = 2.5, Parent = speed.Parent,
	}, { Widgets.band() })
	Widgets.label({
		Text = "STOLEN PLANT · SLOWED", Size = UDim2.fromScale(1, 1), ZIndex = 4,
		TextScaled = true, MaxTextSize = 15, TextColor3 = Theme.color.onColor, Parent = slow,
	})
	local money = row(2, "money", "$ 0", Theme.color.money, true)
	-- Третья строка — ради чего всё: сколько сад приносит в секунду. Без неё
	-- игрок сажает вслепую и не видит разницы между рядовым видом и редким.
	local income = row(3, "income", "+$ 0 /s", Theme.color.growing)
	-- ЧИП МНОЖИТЕЛЯ (15 сентября 2026; владелец: «купил x2 скорости —
	-- пишет x2; пусть так же пишет и 2x денег»): золотая плашка «x2» у правого
	-- края строки — у скорости перед «+», у дохода у самого края. Пока
	-- множителя нет, чипа нет, и строка занимает всю ширину.
	local speedChip = chip(speed.Parent, true)
	local incomeChip = chip(income.Parent, false)
	-- по самой цифре денег тоже можно кликнуть: прозрачная кнопка поверх
	-- иконки и числа (плюсик остаётся своим)
	local moneyHit = create("TextButton", {
		Name = "Hit", Text = "", BackgroundTransparency = 1, AutoButtonColor = false,
		Size = UDim2.new(1, -44, 1, 0), ZIndex = 2, Parent = money.Parent,
	})
	return box, speed, money, income, slow, pluses.speed, speedChip, incomeChip, pluses.money, moneyHit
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
	-- слой подписей при наведении — поверх всего HUD
	Juice.attach(gui)

	local timerValue, timerBar = makeTimer(gui)
	-- КНОПКА «К КИОСКАМ» слева от таймера (владелец, сентябрь 2026): один
	-- клик — и ты на площади лицом к коридору. С ношей в руках гаснет
	-- в серый, а сервер отказывает и без картинки (Teleport).
	-- Живёт ВНУТРИ плиты таймера, слева от неё: так она едет с тем же
	-- UIScale и на любом экране стоит на одном зазоре (владелец: «кнопка
	-- чуть залазит на таймер» — отдельная кнопка с своим масштабом на его
	-- экране съезжала под плиту).
	-- 140×50 с иконкой в 32 (владелец, 15 сентября 2026: «иконки слишком
	-- маленькие, чуть больше»); штатная кнопка ставит иконку в 20.
	local TP_W = 140
	local function tpButton(name: string, text: string, glyph: string, accent: Color3, x: number, where: string)
		local btn = Widgets.button({
			Name = name, Text = text, Size = UDim2.fromOffset(TP_W, 50),
			Position = UDim2.new(0, x, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
			MaxTextSize = 22, Accent = accent, Icon = Icons.get(glyph) and Icons.get(glyph).id or nil,
			ZIndex = 4, Parent = timerBar,
		})
		local icon = btn:FindFirstChild("Icon")
		local pad = btn:FindFirstChildWhichIsA("UIPadding")
		if icon and icon:IsA("ImageLabel") and pad then
			pad.PaddingLeft = UDim.new(0, 42)
			icon.Size = UDim2.new(0, 32, 0.84, 0)
			icon.Position = UDim2.new(0, -36, 0.42, 0)
		end
		btn.Activated:Connect(function()
			local ch = player.Character
			if ch and ch:GetAttribute("CarryBiome") ~= nil then
				Audio.play("bad")
				return
			end
			-- отказ сервер сам присылает тостом (Notify)
			task.spawn(function() pcall(function() Net.fn("Teleport"):InvokeServer(where) end) end)
		end)
		return btn
	end
	local tpShops = tpButton("ToShops", "SHOPS", "store", Theme.color.shop, -(TP_W + 26), "shops")
	Juice.hover(tpShops, { tip = "Teleport to the shops", side = "below", scale = 1.06 })
	-- GARDEN — СПРАВА от таймера, к своей калитке (владелец: «слева SHOPS,
	-- справа GARDEN, с теми же правилами»)
	local tpGarden = tpButton("ToGarden", "GARDEN", "plot", Theme.color.garden, 214 + 26, "garden")
	Juice.hover(tpGarden, { tip = "Teleport to your garden", side = "below", scale = 1.06 })
	local function tpPaint()
		local ch = player.Character
		local carrying = ch ~= nil and ch:GetAttribute("CarryBiome") ~= nil
		tpShops.BackgroundColor3 = carrying and Theme.color.locked or Theme.color.shop
		tpGarden.BackgroundColor3 = carrying and Theme.color.locked or Theme.color.garden
	end
	task.spawn(function()
		while gui.Parent do
			pcall(tpPaint)
			task.wait(0.3)
		end
	end)
	local lockValue, lockBar, lockWell = makeLockBar(gui)

	local host = create("Frame", {
		Name = "Panels", Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, ZIndex = 5, Parent = gui,
	})

	-- Speed is bought one step at a time, so the button always shows the next step.
	-- Ускорения на старте нет, поэтому первая покупка это x2.
	local ownedTier = 0
	local nextTier = Theme.speedTiers[ownedTier + 1]

	local menuBook = makeBook(gui, {
		title = "MENU", glyph = "index", accent = Theme.book.menu.accent, side = -1, tabs = {
			{ glyph = "shop", label = "Shop", panel = Panels.shop },
			{ glyph = "index", label = "Index", panel = Panels.index },
			{ glyph = "speedup", label = nextTier and string.format("x%d Speed", nextTier.mult) or "Max Speed",
			  sub = nextTier and string.format("R$ %d", nextTier.robux) or nil, panel = Panels.speed },
			{ glyph = "daily", label = "Daily", sub = "", panel = Panels.daily },
			{ glyph = "settings", label = "Settings", panel = Panels.settings },
		},
	})
	local gardenBook = makeBook(gui, {
		title = "GARDEN", glyph = "plot", accent = Theme.book.garden.accent, side = 1, tabs = {
			{ glyph = "seed", label = "Growing", sub = "0 / 3", panel = Panels.growing },
			{ glyph = "seedling", label = "Seeds", sub = "0 / 5", panel = Panels.backpack },
			{ glyph = "leaf", label = "Plants", sub = "$ 0", panel = Panels.storage },
			{ glyph = "plot", label = "Garden", panel = Panels.garden },
		},
	})
	local leftMenu, leftButtons = menuBook.spine, menuBook.buttons
	local rightMenu, rightButtons = gardenBook.spine, gardenBook.buttons
	-- Отладочная дверь: из консоли Studio ни клика, ни клавиши не сделать,
	-- а книги живут в замыканиях. `gui.OpenBook:Invoke("GARDEN", 2)`
	-- открывает книгу на закладке, без номера — закрывает.
	local hook = Instance.new("BindableFunction")
	hook.Name = "OpenBook"
	hook.Parent = gui
	hook.OnInvoke = function(title, tab)
		local b = title == "GARDEN" and gardenBook or menuBook
		if tab then b.open(tab) else b.close() end
		return b.isOpen()
	end

	-- множитель рядом со скоростью это уже купленная ступень, на старте нулевая
	local statsBox, speedValue, moneyValue, incomeValue, slowStrip, speedPlus, speedChip, incomeChip, moneyPlus, moneyHit = makeStats(gui, "0")
	-- «+» у счётчика скорости открывает книгу MENU на ступенях за Robux
	-- «+» у скорости — вкладка Speed (ступени x2…x32 за Robux); деньги
	-- (и «+», и сама цифра) — SHOP, прокрученный к полке MONEY
	if speedPlus then
		speedPlus.Activated:Connect(function() hook:Invoke("MENU", 3) end)
	end
	local function openShopMoney()
		hook:Invoke("MENU", 1)
		-- после пружинки открытия (0.3 с): пока окно растёт, координаты врут
		task.delay(0.32, function()
			local shelf = menuBook.panels[1] and menuBook.panels[1]:FindFirstChild("Shelf_MONEY", true)
			local scroll = shelf and shelf:FindFirstAncestorWhichIsA("ScrollingFrame")
			if not (shelf and scroll and shelf:IsA("GuiObject")) then return end
			-- CanvasPosition в пикселях разметки, AbsolutePosition — экрана:
			-- масштаб HUD берётся с самой полки (в разметке она 30)
			local k = math.max(0.1, shelf.AbsoluteSize.Y / 30)
			local y = (shelf.AbsolutePosition.Y - scroll.AbsolutePosition.Y) / k + scroll.CanvasPosition.Y - 6
			TweenService:Create(scroll, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { CanvasPosition = Vector2.new(0, math.max(0, y)) }):Play()
		end)
	end
	if moneyPlus then moneyPlus.Activated:Connect(openShopMoney) end
	moneyHit.Activated:Connect(openShopMoney)
	local toast = makeToasts(gui)
	local banner = makeBanner(gui)
	local tickEventChip = makeEventChip(gui)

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
				local wasPremium = inZone == "premium"
				inZone = found
				hideBoard()
				hideMarket()
				-- PREMIUM — не доска с карточками, а книга MENU на витрине
				-- за Robux: товаров шестнадцать, в ряд доски не лезут.
				if wasPremium and found ~= "premium" then menuBook.close() end
				if found == "market" then
					showMarket()
					Audio.play("ui_open")
				elseif found == "premium" then
					menuBook.open(1)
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
	-- Свой хотбар с быстрым рюкзаком вместо штатной нижней панели; сам
	-- вешает себе UIScale, поэтому до Responsive.start.
	local ok, err = pcall(Hotbar.start, gui)
	if not ok then warn("[Hud] хотбар: " .. tostring(err)) end
	if ok and Hotbar.avoid then Hotbar.avoid(statsBox) end
	Responsive.start(gui)

	----------------------------------------------------------------
	-- Живые данные
	----------------------------------------------------------------
	State.start()
	-- Выбор устройства на КАЖДОМ входе (DevicePrompt, ZIndex 40), следом
	-- обучение на первом входе: ждёт первый слепок профиля и показывает
	-- семь слайдов, если флага tutorialDone ещё нет. Поверх всего (ZIndex 30).
	do
		local ok2, err2 = pcall(DevicePrompt.start, gui, function()
			local ok3, err3 = pcall(Tutorial.start, gui)
			if not ok3 then warn("[Hud] обучение: " .. tostring(err3)) end
		end)
		if not ok2 then
			warn("[Hud] выбор устройства: " .. tostring(err2))
			pcall(Tutorial.start, gui)
		end
	end
	Net.event("Notify").OnClientEvent:Connect(function(text, tone)
		-- Тон уведомления и есть звук. Десять строк озвучивают всю обратную
		-- связь игры разом: отказы, покупки, доставку, потерю ноши.
		Audio.play(tostring(tone or "info"))
		toast(tostring(text), tone)
	end)
	-- Тот же тост для отказов, которые клиент знает сам, без сервера
	-- (Placer: сад полон, слишком близко): `Hud.LocalNotify:Fire(text, tone)`.
	local localNotify = Instance.new("BindableEvent")
	localNotify.Name = "LocalNotify"
	localNotify.Parent = gui
	localNotify.Event:Connect(function(text, tone)
		Audio.play(tostring(tone or "info"))
		toast(tostring(text), tone)
	end)
	-- Объявление на весь сервер: легендарная нора и где она.
	Net.event("Banner").OnClientEvent:Connect(function(text, seconds, tone, sound)
		-- фанфара доставки: событие на весь сервер, а не личный «динь»;
		-- четвёртый аргумент — своё имя звука или false (конец события — тихо)
		if sound ~= false then Audio.play(type(sound) == "string" and sound or "deliver_big") end
		banner(tostring(text), tonumber(seconds) or 5, tone)
		-- и строкой в чат (владелец: «оповещение сверху и в чате»):
		-- плита гаснет через пять секунд, чат помнит. Системное сообщение
		-- в общий канал TextChatService; без канала (старый чат) — тихо.
		-- в чат — только крупное (от пяти секунд на экране): начало события,
		-- легендарная нора; конец события и каждый метеор чат не засоряют
		if (tonumber(seconds) or 5) < 5 then return end
		pcall(function()
			local channels = TextChatService:FindFirstChild("TextChannels")
			local general = channels and channels:FindFirstChild("RBXGeneral")
			if general and general:IsA("TextChannel") then
				local hex = tone == "secret" and "beb8ce" or "ffc83d"
				general:DisplaySystemMessage(('<font color="#%s">%s</font>'):format(hex, tostring(text)))
			end
		end)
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
		speedValue.Text = Seeds.countLive(livePoints())
		-- С краденым растением в руках счётчик гаснет, поверх — лента.
		local ch = player.Character
		local stealing = (ch and ch:GetAttribute("CarryKind") == "plant") == true
		slowStrip.Visible = stealing
		speedValue.TextColor3 = stealing and Theme.color.locked or Theme.color.speed
	end

	local function paint()
		local snap = State.get()
		shownPoints, shownAt = snap.speedPoints or 0, os.clock()
		moneyValue.Text = "$ " .. Seeds.countLive(math.floor(snap.money or 0))
		-- Тот же формат, что на табличке над грядкой: Seeds.rate держит три
		-- значащих цифры, а Panels.money округлил бы первое выращенное
		-- растение до честного нуля.
		incomeValue.Text = "+$ " .. Seeds.rate(snap.income or 0) .. " /s"
		-- Множители: у дохода — 2x MONEY (доход в слепке уже с ним, чип
		-- объясняет число), у скорости — купленная ступень x2…x32.
		local moneyMult = snap.moneyMult or 1
		setChip(incomeChip, incomeValue, false, moneyMult > 1 and ("x%d"):format(moneyMult) or nil)
		local tier = Theme.speedTiers[snap.speedTier or 0]
		setChip(speedChip, speedValue, true, tier and ("x%d"):format(tier.mult) or nil)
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
		moneyValue.Text = "$ " .. Seeds.countLive(math.floor(money or 0))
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
	local BAG_TAB = 2   -- закладки книги GARDEN: Growing, Backpack, Storage, Garden
	ContextActionService:BindAction("OpenBackpack", function(_, inputState)
		if inputState ~= Enum.UserInputState.Begin then return end
		if gardenBook.isOpen() and gardenBook.activeTab() == BAG_TAB then
			gardenBook.close()
		else
			gardenBook.open(BAG_TAB)
		end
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
	-- Перераскладка (Config.zoneCycle) выносит всех из коридора домой, и до сих
	-- пор это был беззвучный телепорт. Отсчёт звучит только ТАМ, где он что-то
	-- значит: за порогом. На базе перераскладка ни на что не влияет, и звонить
	-- там незачем.
	local beeped: { [number]: boolean } = {}
	-- ОТКРЫТАЯ КАЛИТКА СВЕТИТСЯ КРАСНЫМ (27 сентября 2026; владелец: «таймер
	-- справа снизу — красным контуром светиться, чтобы игрок понимал, что
	-- у него открыто»): обводка плашки пульсирует красным и толщиной, над
	-- кнопкой в огороде в это время прыгает стрелка (GateArrow).
	local gateOpen = false
	do
		local lockStroke = lockBar:FindFirstChildOfClass("UIStroke")
		local baseColor = lockStroke and lockStroke.Color
		local baseThick = lockStroke and lockStroke.Thickness
		local glow = create("UIStroke", {
			Name = "OpenGlow", Color = Theme.color.danger, Thickness = 0, Transparency = 0.2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Enabled = false,
		})
		-- второй контур шире — «свечение» вокруг плашки; у UIStroke на одном
		-- кадре работает один, поэтому свечение живёт на подложке-рамке
		local halo = create("Frame", {
			Name = "OpenHalo", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
			ZIndex = 0, Parent = lockBar,
		}, { Widgets.corner(Theme.corner), glow })
		game:GetService("RunService").RenderStepped:Connect(function()
			if not lockStroke then return end
			if gateOpen and lockBar.Visible then
				local k = 0.5 + 0.5 * math.sin(os.clock() * 6)
				lockStroke.Color = Theme.color.danger
				lockStroke.Thickness = 3 + 1.5 * k
				glow.Enabled = true
				glow.Thickness = 6 + 6 * k
				glow.Transparency = 0.25 + 0.5 * k
			else
				lockStroke.Color = baseColor :: Color3
				lockStroke.Thickness = baseThick :: number
				glow.Enabled = false
			end
		end)
		local _ = halo
	end
	task.spawn(function()
		while gui.Parent do
			local left = RESET_PERIOD - (workspace:GetServerTimeNow() % RESET_PERIOD)
			timerValue.Text = formatLeft(left)
			timerValue.TextColor3 = (left <= 15) and Theme.color.danger or Theme.color.text
			pcall(tickEventChip)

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
				-- красится иконка замка вместе с числом
				local glyph = lockWell:FindFirstChild("Glyph")
				local function tint(c: Color3)
					if glyph and glyph:IsA("ImageLabel") then glyph.ImageColor3 = c end
				end
				if on and held then
					lockValue.Text = "HELD"
					lockValue.TextColor3 = Color3.fromRGB(255, 176, 60)
					tint(Color3.fromRGB(255, 176, 60))
				elseif on then
					local rest = math.max(0, (mine:GetAttribute("LockUntil") or 0) - workspace:GetServerTimeNow())
					lockValue.Text = ("%d:%02d"):format(math.ceil(rest) // 60, math.ceil(rest) % 60)
					-- Тот же порог, что у таймера перераскладки наверху.
					lockValue.TextColor3 = rest <= 15 and Theme.color.danger or Theme.color.text
					tint(rest <= 15 and Theme.color.danger or Theme.color.text)
				else
					lockValue.Text = "OPEN"
					lockValue.TextColor3 = Theme.color.danger
					tint(Theme.color.danger)
				end
				gateOpen = not on
			else
				lockBar.Visible = false
				gateOpen = false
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
