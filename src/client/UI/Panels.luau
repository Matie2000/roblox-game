--!strict
-- Panel contents. Numbers here are placeholders: this is the look, not the game.
-- Panels size themselves with scale plus min/max limits so they fit any screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Net = require(ReplicatedStorage.Shared.Net)
local Audio = require(ReplicatedStorage.Shared.Audio)
local ShopList = require(ReplicatedStorage.Shared.Shops)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Config = require(ReplicatedStorage.Shared.Config)
local Burrow = require(ReplicatedStorage.Shared.Burrow)
local GearModels = require(ReplicatedStorage.Shared.GearModels)
local SpotSizes = require(ReplicatedStorage.Shared.Config).spotSizes
local DailyPlan = require(ReplicatedStorage.Shared.Config).daily
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local State = require(script.Parent.State)
local Thumb = require(script.Parent.Thumb)
local Responsive = require(script.Parent.Responsive)
local ClientOptions = require(script.Parent.Parent.Options)
local Tutorial = require(script.Parent.Tutorial)
local create = Widgets.create

local Panels = {}

-- Своего значка у каждого из 64 видов нет и не будет до своей художки,
-- поэтому строка опознаётся по биому: этого хватает, чтобы отличить
-- вулканическое от лугового одним взглядом.
-- Коралл 🪸 в шрифте Roblox не рисуется вовсе — вкладка океана выходила
-- пустой. Проверять любой новый эмодзи надо глазами, а не по таблице
-- Unicode: наличие символа в стандарте ничего не обещает про шрифт.
local BIOME_GLYPH = { "🌾", "🌴", "🌿", "🌊", "🌸", "🍄", "💎", "🌋", "🌌", "☁️" }
-- Редкость: и цвет подписи, и цвет плитки в индексе (референс красит
-- клетку питомца по редкости: серая, зелёная, синяя, лиловая, жёлтая).
local RARITY_COLOR = Theme.rarity
local RARITY_INK = Theme.rarityInk   -- текст редкости на тёмном (секрет — не чёрным)

-- Названо ли то, что лежит перед игроком. Семечко — НИКОГДА, растение —
-- всегда.
--
-- Семечки неотличимы друг от друга: пока порода не проросла, узнать её
-- не по чему, и открытая коллекция тут ничего не меняет. Взято с той же
-- игры про яйца, откуда и весь приём: имя яйца закрыто ВСЕГДА, даже когда
-- ты уже вывел из такого же питомца, — коллекцию заполняет то, что
-- вылупилось, а не то, что нашёл.
--
-- Индекс от этого не обесценивается: он про ПОРОДЫ, а не про экземпляры.
-- Открытая порода стоит там с именем и картинкой; семечко в рюкзаке
-- остаётся «???» до самой посадки, сколько бы их ни прошло через руки.
--
-- Растения закрывать нечем и незачем: чтобы собрать растение, его пришлось
-- сначала вырастить, то есть увидеть.
local function isKnown(kind): boolean
	return kind ~= "seed"
end

-- Деньги пишутся коротко: «$2.45M», а не «$2,450,000». Полное прохождение
-- теперь стоит около тридцати миллиардов, и тринадцать знаков с запятыми
-- в ячейке склада TextScaled ужимает до нечитаемой полоски. Правило и сам
-- форматтер живут в Seeds — одно место на весь проект.
local money = Seeds.cash
Panels.money = money   -- деньги, коротко: $2.45M
Panels.count = Seeds.count   -- очки и счётчики, целиком: 44,778,552
Panels.biomeGlyph = BIOME_GLYPH

local MIN_PANEL = Vector2.new(300, 230)
-- узор фона окна: белые искры и точки (tools/ui-art.py), цвет — ImageColor3
local PATTERN = "rbxassetid://95280571082509"
local MAX_PANEL = Vector2.new(820, 520)

-- Coloured header, black outline, close button. Returns the root and the body.
-- Панелям с кнопками в ячейках нужен свой минимум: на трёхстах пикселях
-- ячейка сжимается до шестидесяти, и кнопка в ней перестаёт быть тач-целью.
local ITEM_PANEL = Vector2.new(420, 320)

local function shell(title: string, glyph: string, accent: Color3, wide: boolean?, min: Vector2?, thumb: { [string]: any }?): (Frame, Frame, Frame)
	-- Окно под PS99 (27 сентября 2026; владелец по кадру Exclusive Shop:
	-- «сделай более мультяшный дизайн менюшки, без студ-текстуры, вот такое
	-- плюс-минус»): светлая плита с толстой тёмной обводкой и крупным
	-- скруглением, заголовок крупными белыми буквами в обводке СИДИТ НА
	-- ВЕРХНЕЙ КРОМКЕ, иконка налезает на левый угол, красный квадрат-
	-- крестик торчит из правого. Плита не режет своих детей — иначе
	-- заголовок и крестик срезало бы по кромке; прокрутки режут сами.
	-- Цвет шапки (accent) остался полоской под заголовком.
	local root = create("Frame", {
		Name = "Panel",
		Size = UDim2.fromScale(wide and 0.78 or 0.66, 0.66),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.color.sheet, BorderSizePixel = 0,
		Visible = false,
	}, {
		Widgets.corner(Theme.sheetCorner),
		Widgets.outline(Theme.sheetOutline),
		create("UIGradient", {
			Rotation = 90,
			-- книзу плита уходит в цвет окна: у каждого своё настроение
			Color = ColorSequence.new(Theme.color.sheet, accent:Lerp(Theme.color.sheetLow, 0.72)),
		}),
	})
	create("UISizeConstraint", { MinSize = min or MIN_PANEL, MaxSize = wide and Vector2.new(880, 520) or MAX_PANEL, Parent = root })
	-- узор искрами и точками по всей плите, в тон окна (владелец: «очень
	-- пустой задний фон, просто белый — что-то добавь»); свой UICorner,
	-- иначе квадратные углы плитки торчали бы из скруглённой рамки
	create("ImageLabel", {
		Name = "Pattern", Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2),
		BackgroundTransparency = 1, Image = PATTERN, ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(96, 96), ImageColor3 = accent,
		ImageTransparency = 0.6, ZIndex = 1, Parent = root,
	}, { Widgets.corner(Theme.sheetCorner - 2) })

	-- шапка — прозрачная полоса под заголовком: в неё панели кладут
	-- счётчики и кнопки (GROW ALL, +1 SLOT), и её ищут по имени Header
	local header = create("Frame", {
		Name = "Header", Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1,
		BackgroundColor3 = accent, ZIndex = 2, Parent = root,
	})
	-- цветная ленточка под заголовком: прежняя шапка в одну полоску
	create("Frame", {
		Name = "Ribbon", Size = UDim2.new(1, -24, 0, 6), Position = UDim2.new(0, 12, 1, -8),
		BackgroundColor3 = accent, BorderSizePixel = 0, Parent = header,
	}, { Widgets.corner(Widgets.PILL) })
	local icon = Icons.get(glyph)
	-- SEEDS и PLANTS — настоящие модели в углу (семечко яблони и яблоня):
	-- рюкзак и сундук из набора иконок читались не тем (владелец)
	local vp = thumb and Thumb.make(header, thumb.biome, thumb.slot, thumb.kind, { small = true, zIndex = 4 })
	if vp then
		vp.Name = "Badge"
		vp.Size = UDim2.fromOffset(70, 70)
		vp.Position = UDim2.fromOffset(-20, -36)
		vp.Rotation = -8
	elseif icon then
		create("ImageLabel", {
			Name = "Badge", Image = icon.id, ImageColor3 = icon.color, BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(-20, -34),
			Rotation = -10, ZIndex = 4, Parent = header,
		})
	else
		Widgets.inset({
			Name = "Well", Glyph = glyph, MaxTextSize = 34, Size = UDim2.fromOffset(56, 56),
			Position = UDim2.fromOffset(-12, -26), ZIndex = 4, Parent = header,
		})
	end
	local titleLabel = Widgets.label({
		Name = "Title", Text = title, Size = UDim2.new(1, -190, 0, 56), Position = UDim2.fromOffset(58, -30),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 46,
		TextColor3 = Theme.color.onColor, Rotation = -1.5, ZIndex = 4, Parent = header,
	})
	local stroke = titleLabel:FindFirstChildOfClass("UIStroke")
	if stroke then stroke.Thickness = 4.5 end
	local close = Widgets.button({
		Name = "Close", Text = "X", Size = UDim2.fromOffset(52, 52),
		Position = UDim2.new(1, 18, 0, -18), AnchorPoint = Vector2.new(1, 0),
		MaxTextSize = 34, Accent = Theme.color.danger, ZIndex = 5, Parent = header,
	})
	local rim = close:FindFirstChildOfClass("UIStroke")
	if rim then rim.Thickness = 4 end
	close.Activated:Connect(function() root.Visible = false end)

	local body = create("Frame", {
		Name = "Inner", Size = UDim2.new(1, -16, 1, -70), Position = UDim2.fromOffset(8, 64),
		BackgroundTransparency = 1, Parent = root,
	}, { Widgets.padding(6) })

	return root, body, header
end

local function scroller(parent: Instance, props: { [string]: any }?): ScrollingFrame
	local p = props or {}
	p.Size = p.Size or UDim2.fromScale(1, 1)
	p.BackgroundTransparency = 1
	p.BorderSizePixel = 0
	p.ScrollBarThickness = 6
	p.ScrollBarImageColor3 = Theme.color.textDim
	p.CanvasSize = UDim2.new()
	p.AutomaticCanvasSize = Enum.AutomaticSize.Y
	p.Parent = parent
	-- поля внутри прокрутки: обводка карточек лежит СНАРУЖИ их рамки,
	-- и у верхнего и левого края её срезало (владелец: «обрезаны края
	-- во всех менюшках»); справа ещё место под полосу прокрутки
	return create("ScrollingFrame", p, {
		create("UIPadding", {
			PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 10),
		}),
	})
end

----------------------------------------------------------------
-- Shop
----------------------------------------------------------------
-- ПОКУПКА ЗА ROBUX с любой кнопки: витрина SHOP, «GROW ALL» в шапке роста,
-- «+1 SLOT» в шапке сада. ProductId берётся из Shops.robux.products; ноль —
-- товар ещё не заведён владельцем, кнопка коротко пишет SOON. Выдачу делает
-- сервер по квитанции (Robux.luau), клиент только открывает окно оплаты.
-- Продаётся ли этому игроку случайное (LUCKY SEED): политика Roblox
-- ArePaidRandomItemsRestricted, ответ сервера лежит в State.policy
-- (Robux.luau, ремоут GetPolicy). Пока ответа нет — не продаётся.
local function randomRestricted(): boolean
	return State.policy.paidRandomRestricted ~= false
end

-- Шансы LUCKY SEED для ЭТОГО игрока — по его самой глубокой донесённой
-- локации, теми же числами, что бросает сервер (Seeds.luckyOdds): по
-- правилам Roblox о платных случайных предметах они стоят на карточке
-- до покупки, и «Legendary 90 %» для новичка с лугом было бы враньём —
-- там секретов нет и легендарка идёт всегда.
local function luckyText(): string
	local snap = State.get()
	local biome = math.clamp(math.floor(tonumber(snap.daily and snap.daily.deepest) or 1), 1, Seeds.biomeCount)
	local zone = Config.zones[biome] and Config.zones[biome].title or ("Zone " .. biome)
	local parts = {}
	for _, o in ipairs(Seeds.luckyOdds(biome)) do
		local p = o.share * 100
		parts[#parts + 1] = ("%s %s%%"):format(o.rarity, p >= 99.5 and "100" or (p % 1 < 0.05 and ("%d"):format(p) or ("%.1f"):format(p)))
	end
	return ("%s · %s · large 50%% / colossal 50%% · mutation odds: INDEX › MUTATIONS"):format(zone, table.concat(parts, " · "))
end

-- ОКНА ЛАВОК В БАЗОВЫХ ПИКСЕЛЯХ HUD (27 сентября 2026; владелец: «меню
-- оптимизировал в целом, а менюшки в магазинах нет»). Тот же приём, что у
-- книги в Hud: UIScale от Responsive (один множитель на экран), размер —
-- в пикселях базы 1280×720, окно помещается между кнопками сверху и слотами
-- снизу. Прежние доли экрана с UISizeConstraint на телефоне вылезали за
-- край и ложились под хотбар.
local function fitWindow(root: GuiObject, maxW: number, maxH: number)
	for _, c in ipairs(root:GetChildren()) do
		if c:IsA("UISizeConstraint") then c:Destroy() end
	end
	local fit = Responsive.attach(root)
	local TOP, BOTTOM = 96, 96
	local function layout()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local f = math.max(0.3, fit.Scale)
		local bw, bh = vp.X / f, vp.Y / f
		local w = math.clamp(bw - 60, 520, maxW)
		local h = math.clamp(bh - TOP - BOTTOM, 300, maxH)
		root.AnchorPoint = Vector2.new(0.5, 0.5)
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
end

-- перекрасить окно под лавку: ленточка, узор и низ градиента
local function tintShell(root: Frame, accent: Color3)
	local header = root:FindFirstChild("Header")
	local ribbon = header and header:FindFirstChild("Ribbon")
	if ribbon and ribbon:IsA("Frame") then ribbon.BackgroundColor3 = accent end
	local pattern = root:FindFirstChild("Pattern")
	if pattern and pattern:IsA("ImageLabel") then pattern.ImageColor3 = accent end
	local grad = root:FindFirstChildOfClass("UIGradient")
	if grad then grad.Color = ColorSequence.new(Theme.color.sheet, accent:Lerp(Theme.color.sheetLow, 0.72)) end
end

function Panels.robuxBuy(id: string, button: TextButton?)
	local item = ShopList.robuxItem(id)
	local productId = ShopList.robux.products[id] or 0
	-- платный случайный предмет запрещён этому игроку: карточка погашена,
	-- но кнопка — не единственный путь сюда
	if item and item.random and randomRestricted() then
		Audio.play("bad")
		if button then
			local was = button.Text
			button.Text = "UNAVAILABLE"
			task.delay(1.4, function() if button.Parent then button.Text = was end end)
		end
		return
	end
	-- купленное навсегда второй раз не продаётся
	if item and item.forever and ShopList.boostForever(State.get(), id) then
		Audio.play("bad")
		return
	end
	if not item or productId == 0 then
		Audio.play("bad")
		if button then
			local was = button.Text
			button.Text = "SOON"
			task.delay(1.4, function() if button.Parent then button.Text = was end end)
		end
		return
	end
	local ok, err = pcall(function()
		MarketplaceService:PromptProductPurchase(Players.LocalPlayer, productId)
	end)
	if not ok then warn("[Panels] Robux: " .. tostring(err)) end
end

-- Сколько минут буста осталось, или nil; для купленного навсегда — "forever".
local function boostLeft(id: string): (number | string)?
	local snap = State.get()
	local until_ = snap.boosts and snap.boosts[id]
	if until_ == ShopList.FOREVER then return "forever" end
	if type(until_) ~= "number" or until_ <= os.time() then return nil end
	return math.ceil((until_ - os.time()) / 60)
end

-- Витрина за Robux (владелец: «в шопе будут продаваться штучки за робуксы:
-- бусты, пять пачек скорости, пять пачек денег, и что ещё можно»). Три
-- полки: бусты (три в ряд), очки скорости и деньги (по пять в ряд).
-- Цены в прайс-листе Shops.robux, там же ID товаров.
function Panels.shop(): Frame
	local root, body = shell("SHOP", "shop", Theme.color.shop)
	local list = scroller(body)
	create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local ROBUX = Theme.color.robux

	local order = 0
	local function shelf(title: string, perRow: number, cellH: number)
		order += 1
		-- заголовок полки как «SPEED» на референсе: голубой, по центру
		Widgets.label({
			Name = "Shelf_" .. title, Text = title, LayoutOrder = order, Size = UDim2.new(1, -10, 0, 30),
			TextScaled = true, MaxTextSize = 26,
			TextColor3 = Theme.color.index, Parent = list,
		})
		order += 1
		local rows = create("Frame", {
			LayoutOrder = order, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, Parent = list,
		})
		create("UIGridLayout", {
			CellSize = UDim2.new(1 / perRow, -8, 0, cellH), CellPadding = UDim2.new(0, 8, 0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder, Parent = rows,
		})
		return rows
	end

	local function card(parent, i, spec, glyph, accent, name, gain, priceText, blurb)
		-- Карточка товара референса: синяя плитка с лучами и студами,
		-- картинка по центру, подпись, зелёная объёмная кнопка со значком
		-- Robux и ценой.
		local cell = Widgets.tile({ LayoutOrder = i, Outline = 3, Parent = parent })
		Widgets.inset({
			Glyph = glyph, MaxTextSize = 40, IconColor = Theme.color.onColor,
			Size = UDim2.fromOffset(62, 62), Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0), Parent = cell,
		})
		Widgets.label({
			Text = name, Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 72),
			TextScaled = true, MaxTextSize = 19, Parent = cell,
		})
		Widgets.label({
			Text = gain, Size = UDim2.new(1, -12, 0, 18), Position = UDim2.fromOffset(6, 97),
			TextScaled = true, MaxTextSize = 14, TextColor3 = accent, Parent = cell,
		})
		local blurbLabel
		if blurb then
			-- своя высота от 118 до кнопки: карточка 236, кнопка с 188 —
			-- 70 px, пять строк по 13; шансы LUCKY SEED на узкой книге
			-- занимают четыре, и под кнопку ничего не уходит
			blurbLabel = Widgets.label({
				Text = blurb, Size = UDim2.new(1, -16, 1, -166), Position = UDim2.fromOffset(8, 118),
				TextWrapped = true, TextSize = 13, TextScaled = false, TextYAlignment = Enum.TextYAlignment.Top,
				ClipsDescendants = true, TextColor3 = Theme.color.text, Parent = cell,
			})
		end
		local btn = Widgets.button({
			Text = priceText, Size = UDim2.new(1, -20, 0, 40), Position = UDim2.new(0, 10, 1, -48),
			MaxTextSize = 20, Accent = ROBUX, Icon = Widgets.ROBUX_ICON, Parent = cell,
		})
		btn.Activated:Connect(function() Panels.robuxBuy(spec.id, btn) end)
		return cell, btn, blurbLabel
	end

	local boostBtns = {}
	local randomBtns = {}
	local rows = shelf("BOOSTS", 3, 236)
	for i, b in ipairs(ShopList.robux.boosts) do
		local _, btn, blurbLabel = card(rows, i, b, b.glyph, b.accent, b.name, b.gain, ("%d"):format(b.price), b.blurb)
		if b.minutes or b.forever then boostBtns[#boostBtns + 1] = { id = b.id, btn = btn, price = b.price } end
		if b.random then randomBtns[#randomBtns + 1] = { btn = btn, blurb = blurbLabel, price = b.price } end
	end
	-- Платные случайные предметы (LUCKY SEED): кому запрещено политикой
	-- Roblox — кнопка серая и без цены (ответ политики приходит позже
	-- постройки панели); шансы — по глубине игрока, живут со слепком.
	local function paintRandom()
		local off = randomRestricted()
		for _, r in ipairs(randomBtns) do
			r.btn.Text = off and "NOT AVAILABLE" or ("%d"):format(r.price)
			r.btn.Active = not off
			r.btn.BackgroundColor3 = off and Theme.color.locked or ROBUX
			if r.blurb then r.blurb.Text = luckyText() end
		end
	end
	paintRandom()
	State.policyChanged:Connect(paintRandom)
	State.changed:Connect(paintRandom)
	rows = shelf("SPEED POINTS", 5, 150)
	for i, p in ipairs(ShopList.robux.speed) do
		card(rows, i, p, "speed", Theme.color.speed, ("+%s"):format(Seeds.count(p.points)), "speed points", ("%d"):format(p.price))
	end
	rows = shelf("MONEY", 5, 150)
	for i, p in ipairs(ShopList.robux.money) do
		card(rows, i, p, "money", Theme.color.money, ("$ %s"):format(Seeds.cash(p.cash)), "to your wallet", ("%d"):format(p.price))
	end
	order += 1
	Widgets.label({
		Text = "2x MONEY and 2x GROWTH are one-time purchases, forever. +1 GARDEN SLOT can be bought three times; everything else as often as you like. Bought money does not count on the TOP EARNED board.",
		LayoutOrder = order, Size = UDim2.new(1, -10, 0, 34), TextWrapped = true, TextScaled = true, MaxTextSize = 13,
		TextColor3 = Theme.color.textDim, Parent = list,
	})

	-- активный буст — на кнопке остаток, а не цена
	local function paint()
		for _, b in ipairs(boostBtns) do
			local left = boostLeft(b.id)
			if left == "forever" then
				b.btn.Text = "OWNED"
				b.btn.Active = false
				b.btn.BackgroundColor3 = Theme.color.locked
			elseif left then
				b.btn.Text = ("ACTIVE %dm"):format(left)
			else
				b.btn.Text = ("%d"):format(b.price)
			end
		end
	end
	paint()
	State.changed:Connect(paint)
	task.spawn(function()
		while not root.Parent do task.wait() end
		while root.Parent do
			if root.Visible then paint() end
			task.wait(5)
		end
	end)
	return root
end

----------------------------------------------------------------
-- Index: species grid with category tabs and mutation filters
----------------------------------------------------------------
-- Индекс: каталог всех шестидесяти четырёх видов.
--
-- Был макетом с выдуманными породами — «Grape», «Cactus», «Pepper», —
-- которых нет ни в одном биоме. Теперь читает настоящий реестр: восемь
-- биомов по восемь слотов, доход и шанс считаются теми же формулами,
-- что и в игре.
--
-- КАРТИНКА — НАСТОЯЩАЯ МОДЕЛЬ, а не снимок. Соседние игры кладут в индекс
-- фотографии питомцев, и это работает, но шестьдесят три снимка — это
-- шестьдесят три загрузки, и любая правка строителя молча превращает их
-- во враньё. ViewportFrame рисует ту самую модель, что вырастет на грядке.
-- Строятся только восемь видимых карточек одного биома, см. Thumb.
local IDX_MIN = Vector2.new(660, 400)
local IDX_TABS = 122
local IDX_TAB_H = 30 -- высота закладки индекса: двенадцать штук в 400 по высоте

function Panels.index(): Frame
	local root, body = shell("INDEX", "index", Theme.color.index, true, IDX_MIN)

	-- Слева вкладки биомов: восемь штук, по одной на локацию коридора.
	local tabs = create("Frame", {
		Name = "Biomes", Size = UDim2.new(0, IDX_TABS, 1, 0), BackgroundTransparency = 1, Parent = body,
	}, {
		-- двенадцать закладок (десять локаций + SIZES + MUTATIONS) в 400
		-- по высоте: 12 × 30 + 11 × 3 = 393 (при восьми были 36 и зазор 4)
		create("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local gridHost = create("Frame", {
		Name = "Grid", Size = UDim2.new(1, -(IDX_TABS + 10), 1, 0),
		Position = UDim2.fromOffset(IDX_TABS + 10, 0), BackgroundTransparency = 1, Parent = body,
	})
	-- НАГРАДА ЗА ИНДЕКС (17 сентября 2026): полоса под сеткой локации —
	-- сколько пород открыто, что даст полный индекс, кнопка CLAIM.
	-- Награда видна ДО того, как заработана: это и делает индекс целью.
	local STRIP = 46
	local grid = scroller(gridHost, { Size = UDim2.new(1, 0, 1, -(STRIP + 6)) })
	create("UIGridLayout", {
		CellSize = UDim2.new(0.242, -6, 0, 186), CellPadding = UDim2.new(0.01, 0, 0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid,
	})
	local strip = Widgets.card({
		Name = "Reward", Size = UDim2.new(1, 0, 0, STRIP), Position = UDim2.new(0, 0, 1, -STRIP),
		BackgroundColor3 = Theme.color.panelLight, Outline = 3, Parent = gridHost,
	}, { Widgets.edge(2) })
	local stripProgress = Widgets.label({
		Text = "", Size = UDim2.new(0, 150, 1, -8), Position = UDim2.fromOffset(10, 4),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 16,
		TextColor3 = Theme.color.text, Parent = strip,
	})
	local stripReward = Widgets.label({
		Text = "", Size = UDim2.new(1, -290, 1, -8), Position = UDim2.fromOffset(164, 4),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 14,
		TextColor3 = Theme.color.money, Parent = strip,
	})
	-- Кнопка пересоздаётся на каждую перестройку: Widgets.button решает
	-- «погашена или нет» при создании, переключателя у неё нет.
	local stripBtn: TextButton? = nil
	local claiming = false
	local function stripButton(text: string, can: boolean, biomeId: number)
		local old = stripBtn
		if old then old:Destroy() end
		stripBtn = Widgets.button({
			Text = text, Enabled = can, Size = UDim2.fromOffset(108, 36), Position = UDim2.new(1, -8, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5), MaxTextSize = 16, Accent = Theme.color.money, Parent = strip,
		})
		local btn = stripBtn
		if can and btn then
			btn.Activated:Connect(function()
				if claiming then return end
				claiming = true
				task.spawn(function()
					pcall(function() Net.fn("ClaimIndex"):InvokeServer(biomeId) end)
					task.wait(0.3)
					claiming = false
				end)
			end)
		end
	end

	local biome = 1
	-- Что показывает сетка: локация (biome) или справочник —
	-- "sizes" (норы) / "mutations" (мутации). Владелец, 15 сентября 2026:
	-- «вкладка с размерами и вкладка с мутациями: какой x и как редко,
	-- без нашёл/не нашёл — чтобы игрок знал».
	local mode = "biome"
	local cells: { Instance } = {}
	local tabBtns: { [any]: TextButton } = {}
	local rebuild

	-- Справочная плитка: цветная, заголовок, гнездо с моделью или знаком,
	-- две строки чисел и подпись шанса внизу.
	local function infoTile(order: number, color: Color3, name: string, big: string, line2: string, chance: string): Frame
		local cell = Widgets.tile({ LayoutOrder = order, BackgroundColor3 = color, Outline = 3, Parent = grid })
		Widgets.label({
			Text = name, Size = UDim2.new(1, -10, 0, 24), Position = UDim2.fromOffset(5, 6),
			TextScaled = true, MaxTextSize = 17, Parent = cell,
		})
		local well = Widgets.inset({ Size = UDim2.new(1, -16, 0, 96), Position = UDim2.fromOffset(8, 30), Parent = cell })
		Widgets.label({
			Text = big, Size = UDim2.new(1, -10, 0, 16), Position = UDim2.fromOffset(5, 130),
			TextScaled = true, MaxTextSize = 14, Parent = cell,
		})
		local plate = Widgets.card({
			Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 152),
			BackgroundColor3 = Theme.color.panelDeep, Outline = 2, Parent = cell,
		})
		Widgets.label({
			Text = line2, Size = UDim2.new(0.55, 0, 1, 0), Position = UDim2.fromOffset(4, 0),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 14,
			TextColor3 = Theme.color.money, Parent = plate,
		})
		Widgets.label({
			Text = chance, Size = UDim2.new(0.45, -6, 1, 0), Position = UDim2.new(0.55, 0, 0, 0),
			TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 12,
			TextColor3 = Theme.color.textDim, Parent = plate,
		})
		table.insert(cells, cell)
		return well
	end

	local function pct(x: number): string
		if x >= 0.1 then return ("%.0f%%"):format(x * 100)
		elseif x >= 0.01 then return ("%.1f%%"):format(x * 100)
		else return ("%.2f%%"):format(x * 100) end
	end

	-- РАЗМЕРЫ НОР: пять плиток, в гнезде настоящая нора того размера
	-- (Burrow.build, венец луга), под ней — множитель денег и во сколько
	-- раз растение выше, справа шанс норы. Редкости здесь больше нет:
	-- размер и редкость — независимые броски (Seeds.rarityWeights),
	-- любой размер может нести любое семечко; редкость показывает цвет
	-- света в норе, и он на карте, а не на этой плитке. Плитки одного
	-- цвета, свечение белое — как у обычного семечка.
	-- Множители теперь дробные (×1.5, ×2.5 — 16 сентября 2026): «%d»
	-- на 1.5 в Luau падает («number has no integer representation»),
	-- пишем «x1.5» / «x3» через %.3g.
	local function xmult(m: number): string
		return "x" .. ("%.3g"):format(m)
	end
	local function buildSizes()
		local totalW = 0
		for _, sp in ipairs(Config.spotSizes) do totalW += sp.weight end
		for i, sp in ipairs(Config.spotSizes) do
			local mult = Config.sizeMult and Config.sizeMult[i] or 1
			local grow = Config.plantGrow and Config.plantGrow[i] or 1
			local well = infoTile(i, Theme.color.tile,
				sp.label:sub(1, 1):upper() .. sp.label:sub(2), ("money %s  ·  plant x%.2g"):format(xmult(mult), grow),
				xmult(mult), sp.pct or pct(sp.weight / totalW))
			local ok, model = pcall(Burrow.build, sp.r, 7, Config.themeSoil.meadow, true, "meadow_mole")
			if ok and model then
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("Beam") or d:IsA("ParticleEmitter") then d:Destroy() end
				end
				Thumb.fromModel(well, model, { spin = true })
			end
		end
	end

	-- МУТАЦИИ: плитка в цвет мутации, крупный множитель в гнезде, шанс.
	local function buildMutations()
		for i, mu in ipairs(Seeds.mutations) do
			local chance = mu.weight / Seeds.mutationTotal
			local well = infoTile(i, mu.color, mu.label, mu.id == "none" and "no mutation" or ("money %s"):format(xmult(mu.mult)),
				"", pct(chance))
			Widgets.label({
				Text = xmult(mu.mult), Size = UDim2.fromScale(1, 1),
				TextScaled = true, MaxTextSize = 52, TextColor3 = mu.color:Lerp(Color3.new(1, 1, 1), 0.35), Parent = well,
			})
		end
	end

	local function biomeName(i: number): string
		local set = require(ReplicatedStorage.Shared.Plants).biomes[i]
		return set and set.name or ("Zone " .. i)
	end

	rebuild = function()
		for _, c in ipairs(cells) do c:Destroy() end
		table.clear(cells)
		local snap = State.get()

		-- Открытые виды приезжают с сервера: вид открывается в тот момент,
		-- когда порода ВЫРОСЛА до зрелости в саду. Выводить это из рюкзака
		-- нельзя — там лежат как раз загадки.
		local owned = type(snap.known) == "table" and snap.known or {}

		for _, btn in pairs(tabBtns) do
			btn.BackgroundColor3 = Theme.color.panelDeep
			btn.TextColor3 = Theme.color.textDim
		end
		local on = tabBtns[mode == "biome" and biome or mode]
		if on then
			on.BackgroundColor3 = Theme.color.index
			on.TextColor3 = Theme.color.onColor
		end
		strip.Visible = mode == "biome"
		grid.Size = UDim2.new(1, 0, 1, mode == "biome" and -(STRIP + 6) or 0)
		if mode == "sizes" then buildSizes(); return end
		if mode == "mutations" then buildMutations(); return end

		-- полоса награды этой локации
		do
			local found, total = Seeds.indexProgress(owned, biome)
			local reward = Seeds.indexReward(biome)
			local claimed = type(snap.indexClaimed) == "table" and snap.indexClaimed[tostring(biome)] ~= nil
			local zone = Config.zones[biome]
			stripProgress.Text = ("%s  ·  %d / %d"):format((zone and zone.title or biomeName(biome)):upper(), found, total)
			stripProgress.TextColor3 = found >= total and Theme.color.money or Theme.color.text
			local allButThis = true
			for b = 1, Seeds.biomeCount do
				if b ~= biome and not (type(snap.indexClaimed) == "table" and snap.indexClaimed[tostring(b)]) then
					allButThis = false
					break
				end
			end
			stripReward.Text = ("Reward: +%d garden spot  ·  $%s  ·  %s speed%s"):format(
				reward.slots, money(reward.money), Seeds.count(reward.points),
				(allButThis and not claimed) and "  ·  + a SECRET seed for the full index" or "")
			stripReward.TextColor3 = claimed and Theme.color.textDim or Theme.color.money
			local can = found >= total and not claimed
			stripButton(claimed and "CLAIMED" or (can and "CLAIM" or "LOCKED"), can, biome)
		end

		-- слоты 9 и 10 — секреты (есть с джунглей), их клетки чёрные
		for slot = 1, 10 do
			local info = Seeds.info(biome, slot)
			if not info then continue end
			local have = owned[("%d:%d"):format(biome, slot)] == true
			local rare = RARITY_COLOR[info.rarity] or Theme.color.textDim

			-- Клетка — цветная плитка редкости с лучами и студами (референс:
			-- клетка питомца), имя сверху, модель по центру, снизу тёмная
			-- полоска с доходом и шансом. Закрытая — серая.
			local cell = Widgets.tile({
				LayoutOrder = slot,
				BackgroundColor3 = have and rare or Theme.color.panelLight,
				Outline = 3, Parent = grid,
			})

			local well = Widgets.inset({
				Size = UDim2.new(1, -16, 0, 96), Position = UDim2.fromOffset(8, 30), Parent = cell,
			})
			-- Неоткрытое НЕ РИСУЕТСЯ ВОВСЕ. Тёмный силуэт был ошибкой:
			-- порода узнаётся по одной форме — сакура не спутается
			-- с кристаллом, кувшин непентеса ни с чем не спутается вообще, —
			-- и коллекция оказывалась разгаданной ещё до первой посадки.
			-- Закрытая клетка — это вопросительный знак и больше ничего:
			-- картинка появляется ровно в тот же миг, что и имя.
			--
			-- Побочная выгода настоящая. Закрытая клетка не стоит ни одной
			-- трёхмерной сцены, а на старте закрыты все: индекс новичка
			-- не строит ни единой модели.
			if have then
				if not Thumb.make(well, biome, slot, "plant", { spin = true }) then
					Widgets.label({
						Text = BIOME_GLYPH[biome] or "🌱", Size = UDim2.fromScale(1, 1),
						Font = Theme.fontIcon, TextScaled = true, MaxTextSize = 40,
						Shadow = false, Parent = well,
					})
				end
			else
				Widgets.label({
					Name = "Locked", Text = "?", Size = UDim2.fromScale(1, 1),
					TextScaled = true, MaxTextSize = 58,
					TextColor3 = Theme.color.locked, Parent = well,
				})
			end

			Widgets.label({
				Text = have and info.label or "???",
				Size = UDim2.new(1, -10, 0, 24), Position = UDim2.fromOffset(5, 6),
				TextScaled = true, MaxTextSize = 17, Parent = cell,
			})
			Widgets.label({
				Text = info.rarity, Size = UDim2.new(1, -10, 0, 16), Position = UDim2.fromOffset(5, 130),
				TextScaled = true, MaxTextSize = 13, TextColor3 = have and Theme.color.text or rare, Parent = cell,
			})
			local plate = Widgets.card({
				Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 152),
				BackgroundColor3 = Theme.color.panelDeep, Outline = 2, Parent = cell,
			})
			Widgets.label({
				Text = ("$%s/s"):format(Seeds.rate(info.income)),
				Size = UDim2.new(0.55, 0, 1, 0), Position = UDim2.fromOffset(4, 0),
				TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 14,
				TextColor3 = Theme.color.money, Parent = plate,
			})
			Widgets.label({
				Text = Seeds.oddsText(Seeds.odds(biome, slot)),
				Size = UDim2.new(0.45, -6, 1, 0), Position = UDim2.new(0.55, 0, 0, 0),
				TextXAlignment = Enum.TextXAlignment.Right, TextScaled = true, MaxTextSize = 12,
				TextColor3 = Theme.color.textDim, Parent = plate,
			})
			table.insert(cells, cell)
		end
	end

	for i = 1, Seeds.biomeCount do
		-- закладка локации: своя иконка слева (Icons.biomeN), имя справа
		local ic = Icons.get("biome" .. i)
		local btn = Widgets.button({
			Name = "Biome" .. i, LayoutOrder = i, Text = biomeName(i),
			Size = UDim2.new(1, 0, 0, IDX_TAB_H), MaxTextSize = 14,
			Icon = ic and ic.id or nil, IconColor = ic and ic.color or nil,
			Accent = Theme.color.index, Parent = tabs,
		})
		btn.Activated:Connect(function()
			if mode == "biome" and biome == i then return end
			mode, biome = "biome", i
			rebuild()
		end)
		tabBtns[i] = btn
	end
	-- Справочники: размеры нор и мутации
	for j, ref in ipairs({ { key = "sizes", text = "SIZES", glyph = "seed" }, { key = "mutations", text = "MUTATIONS", glyph = "speedup" } }) do
		local ic = Icons.get(ref.glyph)
		local btn = Widgets.button({
			Name = "Tab_" .. ref.key, LayoutOrder = Seeds.biomeCount + j, Text = ref.text,
			Size = UDim2.new(1, 0, 0, IDX_TAB_H), MaxTextSize = 14,
			Icon = ic and ic.id or nil, IconColor = ic and ic.color or nil,
			Accent = Theme.color.index, Parent = tabs,
		})
		btn.Activated:Connect(function()
			if mode == ref.key then return end
			mode = ref.key
			rebuild()
		end)
		tabBtns[ref.key] = btn
	end

	-- Слепок меняется при каждой покупке и каждом сборе, но перестраивать
	-- закрытую панель незачем: восемь миниатюр это восемь трёхмерных сцен.
	local stale = false
	State.changed:Connect(function()
		if root.Visible then rebuild() else stale = true end
	end)
	-- ...зато открывать её с устаревшими данными НЕЛЬЗЯ. Панель строится
	-- на старте, когда слепок ещё пуст, а кнопка меню только переключает
	-- Visible и ничего не пересобирает: индекс показывал бы вечные «???»
	-- даже по открытым видам.
	root:GetPropertyChangedSignal("Visible"):Connect(function()
		if root.Visible and stale then
			stale = false
			rebuild()
		end
	end)
	rebuild()
	return root
end

----------------------------------------------------------------
-- Speed: one step at a time, no picking a tier
----------------------------------------------------------------
function Panels.speed(): Frame
	local root, body = shell("SPEED", "speedup", Theme.color.speed)

	-- Ступень читается из слепка и перерисовывается на каждый: купил x2 —
	-- панель тут же зовёт x4. Кнопка BUY — настоящий промпт покупки
	-- (Panels.robuxBuy по id ступени из Shops.robux.tiers).
	local function render()
		for _, c in ipairs(body:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local snap = State.get()
		local owned = snap.speedTier or 0
		local next_ = Theme.speedTiers[owned + 1]

		local ownedMult = owned > 0 and Theme.speedTiers[owned].mult or 0
		local badge = Widgets.card({
			Size = UDim2.new(0, 150, 0, 62), Position = UDim2.fromScale(0.5, 0.04),
			AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Theme.color.panelDeep, Outline = 3, Parent = body,
		})
		Widgets.label({
			Text = "NOW", Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 6),
			TextScaled = true, MaxTextSize = 14, TextColor3 = Theme.color.textDim, Parent = badge,
		})
		Widgets.label({
			Text = "x" .. ownedMult, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 22),
			TextScaled = true, MaxTextSize = 32,
			TextColor3 = ownedMult > 0 and Theme.color.speed or Theme.color.locked, Parent = badge,
		})

		if next_ then
			Widgets.label({
				Text = string.format("NEXT:  x%d", next_.mult),
				Size = UDim2.new(1, 0, 0.15, 0), Position = UDim2.fromScale(0, 0.36),
				TextScaled = true, MaxTextSize = 38, Parent = body,
			})
			Widgets.label({
				Text = "Multiplies your speed points. Permanent.",
				Size = UDim2.new(1, 0, 0.1, 0), Position = UDim2.fromScale(0, 0.51),
				TextScaled = true, MaxTextSize = 18, TextColor3 = Theme.color.textDim, Parent = body,
			})
			local btn = Widgets.button({
				Text = string.format("BUY  R$ %d", next_.robux),
				Size = UDim2.new(0.6, 0, 0.15, 0), Position = UDim2.fromScale(0.5, 0.65),
				AnchorPoint = Vector2.new(0.5, 0), MaxTextSize = 26, Icon = Widgets.ROBUX_ICON,
				Accent = Theme.color.robux, Parent = body,
			})
			btn.Activated:Connect(function() Panels.robuxBuy(next_.id, btn) end)
		else
			Widgets.label({
				Text = "MAX SPEED REACHED", Size = UDim2.new(1, 0, 0.2, 0), Position = UDim2.fromScale(0, 0.4),
				TextScaled = true, MaxTextSize = 32, TextColor3 = Theme.color.money, Parent = body,
			})
		end

		-- ladder progress: one pip per step, bought ones lit
		local pips = create("Frame", {
			Name = "Ladder", Size = UDim2.new(0.8, 0, 0.1, 0), Position = UDim2.fromScale(0.5, 0.86),
			AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Parent = body,
		}, {
			create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		for i, tier in ipairs(Theme.speedTiers) do
			local bought = i <= owned
			Widgets.card({
				LayoutOrder = i, Size = UDim2.fromOffset(56, 26),
				BackgroundColor3 = bought and Theme.color.speed or Theme.color.panel,
				Outline = 2.5, Parent = pips,
			}, {
				Widgets.label({
					Text = "x" .. tier.mult, Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = 15,
					TextColor3 = bought and Theme.color.onColor or Theme.color.locked,
				}),
			})
		end
	end
	render()
	State.changed:Connect(render)
	return root
end

----------------------------------------------------------------
-- Settings
----------------------------------------------------------------
-- Настройки. Раньше здесь лежал макет: пять строк, у каждой тумблер
-- из двух Widgets.card — то есть из Frame, а Frame не нажимается вовсе.
-- Ни одного обработчика, ни одного живого значения.
--
-- Из тех пяти строк выжили не все, и это честнее, чем оставить нарисованное:
--   Music        вернулся, когда появился трек (сентябрь 2026): ступени громкости
--   Low graphics стал LOW DETAIL — настоящее качество рендера нам не
--                принадлежит, `Lighting.Technology` и `SavedQualityLevel`
--                закрыты от игровых скриптов; зато наша косметика — наша
--   Sound, Shadows, Show names — работают.
--
-- Громкость ступенями, а не ползунком и не тумблером. Ползунок на тач-экране
-- требует точности, которой там нет, и тянет за собой перетаскивание; тумблер
-- «вкл/выкл» грубее, чем нужно. Четыре кнопки уже несут огранку, обводку,
-- гашение и звук нажатия даром — и это ровно тот же приём, которым сделана
-- сортировка на рынке.
local STEPS = { { "OFF", 0 }, { "LOW", 0.35 }, { "MID", 0.7 }, { "FULL", 1 } }
local ROW_H = 64

function Panels.settings(): Frame
	local root, body = shell("SETTINGS", "settings", Theme.color.settings)
	local list = scroller(body)
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

	local painters: { () -> () } = {}

	local function row(order: number, title: string, note: string?): Frame
		local card = Widgets.card({
			LayoutOrder = order, Size = UDim2.new(1, -10, 0, ROW_H),
			BackgroundColor3 = Theme.color.panelLight, Outline = 3, Parent = list,
		}, { Widgets.edge(2) })
		Widgets.label({
			Text = title, Size = UDim2.new(0.44, -14, 0, 26), Position = UDim2.fromOffset(14, 8),
			TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 19, Parent = card,
		})
		if note then
			Widgets.label({
				Text = note, Size = UDim2.new(0.44, -14, 0, 20), Position = UDim2.fromOffset(14, 34),
				TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 14,
				TextColor3 = Theme.color.textDim, Parent = card,
			})
		end
		return card
	end

	-- Ступенчатый переключатель. Кнопки пересоздаются на каждой перерисовке:
	-- у Widgets.button погашенное состояние печётся при постройке, и менять
	-- его на живой кнопке значит городить второй путь для тех же трёх полос
	-- огранки. Ровно так же поступает витрина прилавка.
	local function steps(card: Frame, name: string, choices, accent: Color3)
		local holder = create("Frame", {
			Name = "Steps", Size = UDim2.new(0.56, -14, 0, 46),
			Position = UDim2.new(0.44, 0, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1, Parent = card,
		}, {
			create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local function paint()
			holder:ClearAllChildren()
			create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
				SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder,
			})
			local now = ClientOptions.get(name)
			for i, choice in ipairs(choices) do
				local on = math.abs((tonumber(now) or 0) - choice[2]) < 0.01
				local btn = Widgets.button({
					Text = choice[1], LayoutOrder = i, Enabled = not on,
					Size = UDim2.new(1 / #choices, -5, 1, 0), MaxTextSize = 15,
					Accent = accent, Parent = holder,
				})
				-- Выбранная ступень ГОРИТ, остальные притушены. Widgets.button
				-- красит погашенную в locked, и без этой правки читалось бы
				-- наоборот: активной выглядела бы любая, кроме нынешней.
				if on then
					btn.BackgroundColor3 = accent
					btn.TextColor3 = Theme.color.onColor
				else
					btn.BackgroundColor3 = Theme.color.panelDeep
					btn.TextColor3 = Theme.color.textDim
				end
				if not on then
					btn.Activated:Connect(function()
						ClientOptions.set(name, choice[2])
						for _, f in ipairs(painters) do f() end
					end)
				end
			end
		end
		table.insert(painters, paint)
		paint()
	end

	-- Тумблер. Widgets.card отдаёт Frame, поэтому поверх кладётся прозрачная
	-- кнопка во всю площадь — тот же приём, которым нажимаются карточки рынка.
	-- Скругления нет намеренно: Widgets.card его и так выбрасывает, а прямой
	-- угол — это язык интерфейса, «пилюля» сразу уводит панель в мобильное
	-- приложение.
	local function toggle(card: Frame, name: string, accent: Color3)
		local track = Widgets.card({
			Name = "Track", Size = UDim2.fromOffset(86, 36),
			Position = UDim2.new(1, -100, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = Theme.color.well, Outline = 3, Parent = card,
		}, { Widgets.bevel(4) })
		local knob = Widgets.card({
			Name = "Knob", Size = UDim2.fromOffset(38, 28),
			Position = UDim2.fromOffset(4, 4), BackgroundColor3 = accent, Outline = 2, Parent = track,
		}, { Widgets.edge(2), Widgets.sheen(0.45) })
		local function paint()
			local on = ClientOptions.get(name) == true
			knob.Position = UDim2.fromOffset(on and 44 or 4, 4)
			knob.BackgroundColor3 = on and accent or Theme.color.locked
		end
		table.insert(painters, paint)
		paint()
		local hit = create("TextButton", {
			Name = "Hit", Text = "", Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 4, Parent = card,
		})
		hit.Activated:Connect(function()
			ClientOptions.set(name, not (ClientOptions.get(name) == true))
			paint()
		end)
	end

	-- Обучение открывается снова отсюда: семь слайдов первого входа.
	local how = row(0, "HOW TO PLAY", "The seven slides from your first visit")
	local howBtn = Widgets.button({
		Name = "Open", Text = "OPEN", Size = UDim2.fromOffset(110, 42),
		Position = UDim2.new(1, -124, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		MaxTextSize = 18, Accent = Theme.color.index, Parent = how,
	})
	howBtn.Activated:Connect(function() Tutorial.show(1) end)

	steps(row(1, "SOUND", "Everything the game plays"), "sfx", STEPS, Theme.color.shop)
	-- Музыка настоящая с сентября 2026: «Relaxed Scene» (APM) фоном,
	-- своя группа громкости — те же четыре ступени.
	steps(row(2, "MUSIC", "Background track"), "music", STEPS, Theme.color.storage)
	steps(row(3, "DETAIL", "Draw other players' vines and load"), "detail",
		{ { "LOW", 0 }, { "FULL", 1 } }, Theme.color.index)
	toggle(row(4, "SHADOWS"), "shadows", Theme.color.speed)
	toggle(row(5, "PLAYER NAMES"), "names", Theme.color.garden)
	toggle(row(6, "PLOT TAGS", "Owner signs above gardens"), "plotTags", Theme.color.storage)
	-- Телефонный пресет (17 сентября 2026): то, что ставит выбор устройства
	-- при входе; здесь его можно включить и выключить руками.
	toggle(row(7, "LITE GRAPHICS", "Phone preset: no bloom, no far effects"), "lite", Theme.color.index)
	-- небо за картой: день, мягкие облака, ночь (27 сентября 2026)
	steps(row(8, "SKY", "Background behind the map"), "sky",
		{ { "DAY", 0 }, { "SOFT", 0.5 }, { "NIGHT", 1 } }, Theme.color.garden)

	----------------------------------------------------------------
	-- Коды: секция ВНИЗУ того же списка, а не вкладка
	----------------------------------------------------------------
	-- Вкладка на две позиции в узкой панели съедает 44 пикселя высоты
	-- и прячет половину содержимого за нажатием. Разделитель и заголовок
	-- стоят дешевле и показывают всё сразу — и просили именно «снизу
	-- под всеми настройками».
	create("Frame", {
		Name = "Rule", LayoutOrder = 90, Size = UDim2.new(1, -10, 0, 4),
		BackgroundColor3 = Theme.color.textDim, BackgroundTransparency = 0.5,
		BorderSizePixel = 0, Parent = list,
	})
	Widgets.label({
		Text = "REDEEM CODE", LayoutOrder = 91, Size = UDim2.new(1, -10, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 18,
		TextColor3 = Theme.color.textDim, Parent = list,
	})

	local codeRow = create("Frame", {
		Name = "Code", LayoutOrder = 92, Size = UDim2.new(1, -10, 0, 52),
		BackgroundTransparency = 1, Parent = list,
	})
	local well = Widgets.inset({
		Name = "Field", Size = UDim2.new(1, -124, 1, 0), BackgroundColor3 = Theme.color.well, Parent = codeRow,
	})
	local box = create("TextBox", {
		Name = "Box", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		Font = Theme.font, TextSize = 18, TextColor3 = Theme.color.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		PlaceholderText = "Enter code", PlaceholderColor3 = Theme.color.textDim,
		Text = "", ClearTextOnFocus = false, MultiLine = false,
		ClipsDescendants = true, Parent = well,
	}, { Widgets.padding(10) })
	-- У TextBox нет свойства длины вообще: зажимаем руками. Рекурсии нет,
	-- второй проход видит длину в пределах и выходит.
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > 24 then box.Text = box.Text:sub(1, 24) end
	end)

	local send = Widgets.button({
		Name = "Redeem", Text = "GO", Size = UDim2.fromOffset(114, 52),
		Position = UDim2.new(1, -114, 0, 0), MaxTextSize = 20,
		Accent = Theme.color.shop, Parent = codeRow,
	})

	local busy = false
	local function submit()
		if busy then return end
		local text = box.Text
		if text == "" then return end
		busy = true
		send.Text = "..."
		task.spawn(function()
			local ok = false
			pcall(function() ok = Net.fn("RedeemCode"):InvokeServer(text) end)
			-- Поле чистим ТОЛЬКО на успехе: после отказа игрок правит
			-- опечатку, а не набирает всё заново.
			if ok then box.Text = "" end
			task.wait(0.25)
			send.Text = "GO"
			busy = false
		end)
	end
	-- Только по enterPressed: иначе каждый клик мимо поля жёг бы попытку.
	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then submit() end
	end)
	send.Activated:Connect(submit)
	-- Клавиатура на телефоне закрывает низ прокрутки, а поле стоит внизу.
	box.Focused:Connect(function()
		list.CanvasPosition = Vector2.new(0, list.AbsoluteCanvasSize.Y)
	end)

	----------------------------------------------------------------
	-- Авторство: game-icons.net отдаёт силуэты под CC BY 3.0, и строка
	-- с указанием авторов — условие лицензии, а не любезность. Пак
	-- @gvesster и партнёрские библиотеки Store этого не требуют, но
	-- стоят рядом: одна строка на всё, что взято снаружи.
	----------------------------------------------------------------
	create("Frame", {
		Name = "Rule2", LayoutOrder = 95, Size = UDim2.new(1, -10, 0, 4),
		BackgroundColor3 = Theme.color.textDim, BackgroundTransparency = 0.5,
		BorderSizePixel = 0, Parent = list,
	})
	Widgets.label({
		Text = "CREDITS", LayoutOrder = 96, Size = UDim2.new(1, -10, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 18,
		TextColor3 = Theme.color.textDim, Parent = list,
	})
	Widgets.label({
		Text = "Icons: game-icons.net (CC BY 3.0) · Free Icon Pack by @gvesster\nMusic & sounds: APM Music, Pro Sound Effects, Roblox — via Creator Store",
		LayoutOrder = 97, Size = UDim2.new(1, -10, 0, 40), TextWrapped = true, TextScaled = false, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Theme.color.textDim, Shadow = false, Parent = list,
	})

	State.changed:Connect(function()
		for _, f in ipairs(painters) do f() end
	end)
	return root
end

----------------------------------------------------------------
-- Growing on your plot
----------------------------------------------------------------
function Panels.growing(): Frame
	local root, body, header = shell("GROWING", "seed", Theme.color.growing)

	-- вырастить всё разом: покупка за Robux, поэтому кнопка живёт в шапке
	local growAll = Widgets.button({
		Name = "GrowAll", Text = ("GROW ALL  R$ %d"):format(ShopList.robuxItem("growall").price), Size = UDim2.fromOffset(150, 34),
		Position = UDim2.new(1, -216, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		MaxTextSize = 17, Accent = Theme.color.storage, Parent = header,
	})
	growAll.Activated:Connect(function() Panels.robuxBuy("growall", growAll) end)
	local count = Widgets.label({
		Name = "Count", Text = "0 / 3", Size = UDim2.fromOffset(80, 26),
		Position = UDim2.new(1, -304, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		TextScaled = true, MaxTextSize = 18, TextColor3 = Theme.color.onColor, Parent = header,
	})

	local list = scroller(body)
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

	local empty = Widgets.label({
		Name = "Empty", Text = "Nothing planted.\nOpen BACKPACK, press EQUIP, stand on your plot and press F.",
		Size = UDim2.new(1, -20, 0, 80), Position = UDim2.fromOffset(10, 20),
		TextScaled = true, MaxTextSize = 18, TextColor3 = Theme.color.textDim, Parent = body,
	})

	local rows: { any } = {}
	local collecting = false

	local function rebuild()
		for _, r in ipairs(rows) do r.row:Destroy() end
		table.clear(rows)
		local snap = State.get()
		count.Text = ("%d / %d"):format(#snap.garden, snap.slots)
		empty.Visible = #snap.garden == 0

		-- Строка выше и картинка крупнее, текста меньше (владелец: «в Growing
		-- очень много текста, увеличил бы картинки»): имя, мутация СВОИМ
		-- цветом, полоса и справа — доход в секунду, а не цена продажи.
		for i, g in ipairs(snap.garden) do
			local row = Widgets.card({
				LayoutOrder = i, Size = UDim2.new(1, -10, 0, 84),
				BackgroundColor3 = Theme.color.panelLight, Outline = 3, Parent = list,
			}, { Widgets.edge(2), Widgets.sheen(0.3) })
			-- Пока растёт — показываем СЕМЕЧКО, после созревания растение:
			-- ровно то, что стоит на грядке в эту секунду.
			local ripe = g.age and g.grow and g.age >= g.grow
			local well = Widgets.inset({
				Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(7, 7), Parent = row,
			})
			if not Thumb.make(well, g.biome, g.slot, ripe and "plant" or "seed", { small = true }) then
				Widgets.label({
					Text = BIOME_GLYPH[g.biome] or "🌱", Size = UDim2.fromScale(1, 1),
					Font = Theme.fontIcon, TextScaled = true, MaxTextSize = 36,
					Shadow = false, Parent = well,
				})
			end
			-- Название открывается вместе с породой: посадил загадку —
			-- узнал, когда выросло.
			local open = isKnown(ripe and "plant" or "seed")
			local mut = (g.mutation and g.mutation ~= "none") and Seeds.mutation(g.mutation) or nil
			local title = open and g.label or "???"
			if mut then title = title .. ('  <font color="#%s">%s</font>'):format(mut.color:ToHex(), mut.label) end
			Widgets.label({ Text = title, RichText = true,
				Size = UDim2.new(1, -230, 0, 26), Position = UDim2.fromOffset(86, 12),
				TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 21, Parent = row })
			local bar = Widgets.bar({ Size = UDim2.new(1, -350, 0, 14), Position = UDim2.fromOffset(86, 50),
				Fill = 0, Accent = Theme.color.growing, Parent = row })
			local clock = Widgets.label({ Text = "", Size = UDim2.fromOffset(120, 30), Position = UDim2.new(1, -240, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5), TextScaled = true, MaxTextSize = 20,
				TextColor3 = Theme.color.growing, Parent = row })
			-- Созрело — снять на склад прямо отсюда (владелец: «кнопочка, чтобы
			-- быстро снять растения себе в инвентарь»). Тот же CollectPlant,
			-- что у подсказки над грядкой; пока растёт, кнопки нет.
			local take = Widgets.button({
				Name = "Collect", Text = "COLLECT", Size = UDim2.fromOffset(104, 36),
				Position = UDim2.new(1, -112, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
				MaxTextSize = 16, Accent = Theme.color.money, Visible = false, Parent = row,
			})
			take.Activated:Connect(function()
				if collecting then return end
				collecting = true
				take.Text = "..."
				task.spawn(function()
					pcall(function() Net.fn("CollectPlant"):InvokeServer(g.id) end)
					task.wait(0.3)
					collecting = false
				end)
			end)
			table.insert(rows, { row = row, bar = bar, clock = clock, take = take, entry = g })
		end
	end

	-- Полоски дотикивают локально: сервер шлёт слепок только когда что-то
	-- меняется, а между посылками таймер должен идти.
	local function ticker()
		for _, r in ipairs(rows) do
			local age = State.age(r.entry)
			local grow = math.max(1, r.entry.grow)
			local left = grow - age
			r.bar.Fill.Size = UDim2.fromScale(math.clamp(age / grow, 0, 1), 1)
			if left <= 0 then
				-- Созрело: справа доход в секунду (владелец: «если это цена
				-- продажи — поменяй на то, что приносит в секунду»).
				r.clock.Text = "+$" .. Seeds.rate(r.entry.income or 0) .. "/s"
				r.clock.TextColor3 = Theme.color.money
				r.bar.Fill.BackgroundColor3 = Theme.color.money
				r.take.Visible = true
			else
				local s = math.floor(left)
				r.clock.Text = s >= 60 and ("%dm %02ds"):format(s // 60, s % 60) or ("%ds"):format(s)
			end
		end
	end

	rebuild()
	State.changed:Connect(rebuild)
	task.spawn(function()
		-- Ждём, пока панель попадёт в дерево. Раньше цикл начинался
		-- с проверки root.Parent, а панель парентится в HUD уже ПОСЛЕ
		-- постройки — условие было ложно сразу, и тело не выполнялось
		-- ни разу: таймеры и полоски в панели роста были мертвы с рождения.
		while not root.Parent do task.wait() end
		while root.Parent do
			-- Закрытую панель считать незачем.
			if root.Visible then ticker() end
			task.wait(0.25)
		end
	end)
	return root
end

----------------------------------------------------------------
-- Рюкзак и склад
----------------------------------------------------------------
-- Две панели одного устройства, поэтому собираются одним строителем.
--
-- Главное правило: одна и та же вещь не показывается в двух местах.
-- Здесь лежит только то, у чего stored=true; экипированное живёт в нижних
-- слотах и в сетке не дублируется. Кнопка EQUIP отправляет вещь в слоты,
-- кнопка PLANT сажает её прямо отсюда, не заходя в слоты вообще.
local CELL = UDim2.new(0.315, 0, 0, 190)
local CELL_PAD = UDim2.new(0.0125, 0, 0, 12)
local BTN_Y, BTN_H = 136, 44

local function itemPanel(cfg: { [string]: any }): Frame
	local root, body, header = shell(cfg.title, cfg.glyph, cfg.accent, false, ITEM_PANEL, cfg.thumb)
	local badge = Widgets.label({
		Name = "Count", Text = "", Size = UDim2.fromOffset(cfg.badgeWidth, 26),
		Position = UDim2.new(1, -(cfg.badgeWidth + 72), 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		TextScaled = true, MaxTextSize = 20, TextColor3 = cfg.badgeColor or Theme.color.onColor,
		Parent = header,
	})

	-- ВВЕРХУ полоса со счётчиком нижних слотов и сортировкой (27 сентября
	-- 2026; владелец: «сортировка должна быть сверху, а под ней уже то,
	-- что у тебя есть»). В шапке ей места нет: там уже стоят счётчик
	-- и крестик, и на узкой панели третья плашка налезет на заголовок.
	local strip = Widgets.card({
		Name = "Hotbar", Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = Theme.color.panelLight, Outline = 3, Parent = body,
	}, { Widgets.edge(2) })
	-- подпись SLOTS берёт всё, что остаётся слева от кнопок (RIGHT ниже:
	-- CLEAR SLOTS + три сортировки; у растений ещё EQUIP BEST)
	local stripText = Widgets.label({
		Text = "", Size = UDim2.new(1, -(118 + 84 * 3 + 16 + (cfg.equipBest and 108 or 0)), 1, 0),
		Position = UDim2.fromOffset(10, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = true, MaxTextSize = 17, Parent = strip,
	})
	-- СОРТИРОВКА (владелец: «неудобно смотреть семечки — кнопка сортировки
	-- по редкости и по дате»): кнопки в полосе, активная — цветом
	-- панели. По редкости — редкие сверху, при равной — мутация дороже
	-- выше; по дате — новые сверху (номер записи растёт со временем);
	-- VALUE (17 сентября 2026; владелец: «сортировка — растение, которое
	-- приносит больше всего денег, так же как Rarest и Newest») — по доходу
	-- в секунду с размером норы и мутацией, дороже сверху.
	local sortMode = "date"
	local sortBtns = {}
	local rebuildRef
	local MODES = { { id = "date", text = "NEWEST" }, { id = "value", text = "VALUE" }, { id = "rarity", text = "RAREST" } }
	-- Все кнопки полосы — ОТ ПРАВОГО КРАЯ (17 сентября 2026): EQUIP BEST
	-- стоял от левого, и на телефоне (полоса 620–680) ложился под NEWEST.
	local SORT_W, SORT_STEP = 78, 84
	local RIGHT = 118 + SORT_STEP * #MODES   -- CLEAR SLOTS + три сортировки
	for i, mode in ipairs(MODES) do
		local b = Widgets.button({
			Name = "Sort_" .. mode.id, Text = mode.text, Size = UDim2.fromOffset(SORT_W, 26),
			Position = UDim2.new(1, -118 - SORT_STEP * (#MODES + 1 - i), 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
			MaxTextSize = 13, Accent = cfg.accent, Parent = strip,
		})
		sortBtns[mode.id] = b
		b.Activated:Connect(function()
			sortMode = mode.id
			if rebuildRef then rebuildRef() end
		end)
	end
	-- EQUIP BEST — только у растений (владелец: «чтобы автоматически на
	-- огород размещались самые дорогие растения, и ставились рандомно»):
	-- сервер (Garden.equipBest) сам выбирает верх по доходу и точки.
	if cfg.equipBest then
		local best = Widgets.button({
			Name = "EquipBest", Text = "EQUIP BEST", Size = UDim2.fromOffset(100, 26),
			Position = UDim2.new(1, -(RIGHT + 8 + 100), 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
			MaxTextSize = 13, Accent = Theme.color.growing, Parent = strip,
		})
		local busyBest = false
		best.Activated:Connect(function()
			if busyBest then return end
			busyBest = true
			Audio.play("ui_click")
			task.spawn(function()
				pcall(function() Net.fn("EquipBest"):InvokeServer() end)
				task.wait(0.5)
				busyBest = false
			end)
		end)
	end
	-- Убрать всё разом. Без этой кнопки игрок с полным хотбаром обязан
	-- экипировать по одному и десять раз нажать G: механика есть,
	-- а пользоваться ей невозможно.
	local stowAll = Widgets.button({
		Name = "StowAll", Text = "CLEAR SLOTS",
		Size = UDim2.fromOffset(110, 26), Position = UDim2.new(1, -118, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5), MaxTextSize = 14,
		Accent = Theme.color.danger, Parent = strip,
	})

	local list = scroller(body, { Size = UDim2.new(1, 0, 1, -40), Position = UDim2.fromOffset(0, 40) })
	create("UIGridLayout", {
		CellSize = CELL, CellPadding = CELL_PAD,
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = list,
	})
	local empty = Widgets.label({
		Name = "Empty", Text = cfg.empty,
		Size = UDim2.new(1, -20, 0, 80), Position = UDim2.fromOffset(10, 20),
		TextScaled = true, MaxTextSize = 18, TextColor3 = Theme.color.textDim, Parent = body,
	})

	-- Замок держится в замыкании панели, а не в ячейке: ответ сервера — это
	-- ProfileChanged, а он пересобирает сетку, и ячейка вместе с флагом гибнет
	-- прямо посреди обработчика.
	local busy = false
	local function ask(remote: string, uid: number | string)
		if busy then return end
		busy = true
		task.spawn(function()
			pcall(function() Net.fn(remote):InvokeServer(uid) end)
			task.wait(0.2)
			busy = false
		end)
	end

	stowAll.Activated:Connect(function() ask("StowItem", "all") end)

	local RANK = { Legendary = 5, Epic = 4, Rare = 3, Uncommon = 2, Common = 1 }
	local function sorted(items)
		local out = table.clone(items)
		if sortMode == "value" then
			table.sort(out, function(a, b)
				local ia, ib = a.income or a.sell or 0, b.income or b.sell or 0
				if ia ~= ib then return ia > ib end
				return (a.uid or 0) > (b.uid or 0)
			end)
		elseif sortMode == "rarity" then
			table.sort(out, function(a, b)
				local ra, rb = RANK[a.rarity] or 0, RANK[b.rarity] or 0
				if ra ~= rb then return ra > rb end
				local ma = (Seeds.mutation(a.mutation) or {}).mult or 1
				local mb = (Seeds.mutation(b.mutation) or {}).mult or 1
				if ma ~= mb then return ma > mb end
				return (a.uid or 0) > (b.uid or 0)
			end)
		else
			table.sort(out, function(a, b) return (a.uid or 0) > (b.uid or 0) end)
		end
		return out
	end

	local cells: { Instance } = {}
	local function rebuild()
		for _, c in ipairs(cells) do c:Destroy() end
		table.clear(cells)
		for id, b in pairs(sortBtns) do
			b.BackgroundColor3 = (id == sortMode) and cfg.accent or Theme.color.panelDeep
		end
		local snap = State.get()
		badge.Text = cfg.badge(snap)
		local used, max = snap.hotbarUsed or 0, snap.hotbarMax or 10
		local full = used >= max
		stripText.Text = ("SLOTS  %d / %d"):format(used, max)
		stripText.TextColor3 = full and Theme.color.danger or Theme.color.textDim
		stowAll.Visible = used > 0

		local shown = 0
		-- Карточка одна и та же, различается только нижним рядом кнопок:
		-- у лежащего это EQUIP и PLANT, у стоящего в слотах — один STOW.
		local function card(s, slotted: boolean)
			shown += 1
			local cell = Widgets.card({
				LayoutOrder = shown,
				BackgroundColor3 = slotted and Theme.color.panelDeep or Theme.color.panel,
				Outline = 3, Parent = list,
			}, { Widgets.edge(2), Widgets.sheen(0.3) })
			-- В гнезде теперь НАСТОЯЩАЯ модель, и у семечка — модель СЕМЕЧКА,
			-- а не будущего растения: игрок держит в руках именно её.
			local well = Widgets.inset({
				Name = "Well", Size = UDim2.new(1, -22, 0, 52), Position = UDim2.fromOffset(11, 8), Parent = cell,
			})
			-- Перетянуть карточку прямо в нижний слот (Hotbar.dragFrom):
			-- ловит нажатие по гнезду и подписи, кнопки ниже — свои.
			if not slotted then
				local grab = create("TextButton", {
					Name = "Grab", Text = "", BackgroundTransparency = 1, AutoButtonColor = false,
					Size = UDim2.new(1, 0, 0, 110), Position = UDim2.fromOffset(0, 0), ZIndex = 4, Parent = cell,
				})
				grab.InputBegan:Connect(function(input)
					if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
					local Hotbar = require(script.Parent.Hotbar)
					if Hotbar.dragFrom then
						Hotbar.dragFrom(s.uid, s.kind or "plant", cell, Vector2.new(input.Position.X, input.Position.Y))
					end
				end)
			end
			local open = isKnown(s.kind)
			if not Thumb.make(well, s.biome, s.slot, s.kind or "plant", { small = true }) then
				Widgets.label({
					Text = BIOME_GLYPH[s.biome] or "🌱", Size = UDim2.fromScale(1, 1),
					Font = Theme.fontIcon, TextScaled = true, MaxTextSize = 38,
					Shadow = false, Parent = well,
				})
			end

			Widgets.label({ Text = open and s.label or "???",
				Size = UDim2.new(1, -6, 0, 22), Position = UDim2.fromOffset(3, 64),
				TextScaled = true, MaxTextSize = 17,
				TextColor3 = slotted and Theme.color.textDim or Theme.color.text, Parent = cell })
			-- Мутация — СВОИМ цветом, редкость — своим (владелец: «мутации
			-- отображаются жёлтым, а я хочу, чтобы каждая своим цветом»).
			-- Две краски в одной строке — RichText.
			local sub
			local mut = (s.mutation and s.mutation ~= "none") and Seeds.mutation(s.mutation) or nil
			local function tint(text, color)
				return ('<font color="#%s">%s</font>'):format(color:ToHex(), text)
			end
			-- Размер норы рядом с редкостью, как в быстром рюкзаке — «Epic
			-- (tiny)» (владелец, 17 сентября 2026: «чтобы рядом с Legendary,
			-- Epic показывало ещё размер вместе с мутацией»).
			local spot = SpotSizes[math.clamp(s.size or 1, 1, #SpotSizes)]
			local sizeTag = spot and (" (" .. spot.label .. ")") or ""
			if slotted then
				sub = "IN YOUR SLOTS"
			elseif not open then
				-- Мутация не скрывается: она видна на самом семечке цветом,
				-- прятать её значило бы врать глазам. Локация и редкость
				-- (владелец, 15 сентября 2026: «в семечках показывать, какой
				-- локации семечко», «писать редкость») породу не выдают:
				-- редкость и так читается по размеру норы.
				local zone = Config.zones[s.biome] and Config.zones[s.biome].title or "?"
				local rare = tint((s.rarity or "?") .. sizeTag, RARITY_INK[s.rarity] or Theme.color.textDim)
				sub = zone .. " · " .. rare .. (mut and (" · " .. tint(mut.label, mut.color)) or "")
				-- выкопанное с грядки — с остатком срока роста
				if s.left and s.left > 0 then sub = sub .. (" · %ds left"):format(s.left) end
			else
				local rare = tint(s.rarity .. sizeTag, RARITY_INK[s.rarity] or Theme.color.textDim)
				sub = mut and (rare .. " · " .. tint(mut.label, mut.color)) or rare
			end
			Widgets.label({ Text = sub, RichText = true, Size = UDim2.new(1, -6, 0, 16), Position = UDim2.fromOffset(3, 87),
				TextScaled = true, MaxTextSize = 13,
				TextColor3 = slotted and Theme.color.locked or Theme.color.textDim,
				Parent = cell })
			if open then
				Widgets.label({ Text = "$ " .. money(s.sell), Size = UDim2.new(1, -16, 0, 18),
					Position = UDim2.fromOffset(8, 103), TextScaled = true, MaxTextSize = 16,
					TextColor3 = Theme.color.money, Parent = cell })
				-- Шанс РОВНО такого экземпляра: размер норы, из которой он
				-- пришёл, и его мутация (владелец: «чтобы процент считался
				-- вместе с мутацией и с размером»).
				Widgets.label({
					Text = Seeds.oddsText(Seeds.oddsExact(s.biome, s.slot, s.mutation, s.size)),
					-- Строка шанса упиралась в кнопки: цена кончалась на 124,
					-- шанс начинался на 122, а кнопки стоят на 136.
					Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 120),
					TextScaled = true, MaxTextSize = 12,
					TextColor3 = Theme.color.textDim, Parent = cell })
			else
				-- Цену и шанс прячем вместе с названием: по ним породу
				-- вычислить не сложнее, чем прочитать её прямо.
				Widgets.label({ Text = "Plant it to find out",
					Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 108),
					TextScaled = true, MaxTextSize = 14,
					TextColor3 = Theme.color.textDim, Parent = cell })
			end

			local uid = s.uid
			if slotted then
				-- Убрать конкретный предмет, не экипируя его: иначе вернуть
				-- вещь из слотов можно только взяв её в руки.
				local back = Widgets.button({
					Text = "STORE", Size = UDim2.new(1, -20, 0, BTN_H),
					Position = UDim2.fromOffset(10, BTN_Y), MaxTextSize = 15,
					Accent = Theme.color.danger, Parent = cell,
				})
				back.Activated:Connect(function() ask("StowItem", uid) end)
			else
				-- Только EQUIP (владелец: «убрал бы PLANT — сажаем с рук»):
				-- посадка идёт из хотбара по прицелу, см. Placer.
				local equip = Widgets.button({
					Text = full and "FULL" or "EQUIP", Enabled = not full,
					Size = UDim2.new(1, -20, 0, BTN_H), Position = UDim2.fromOffset(10, BTN_Y),
					MaxTextSize = 15, Accent = cfg.accent, Parent = cell,
				})
				if not full then
					equip.Activated:Connect(function() ask("EquipItem", uid) end)
				end
			end
			table.insert(cells, cell)
		end

		-- Стоящее в слотах идёт ПЕРВЫМ: это то, чем игрок пользуется прямо
		-- сейчас, и искать его в хвосте длинной сетки неудобно. Внизу под
		-- ним — запас, который лежит в панели.
		local rest = {}
		for _, s in ipairs(sorted(cfg.list(snap) or {})) do
			if s.stored == false then card(s, true) else table.insert(rest, s) end
		end
		for _, s in ipairs(rest) do card(s, false) end
		empty.Visible = shown == 0
	end
	rebuildRef = rebuild

	rebuild()
	State.changed:Connect(rebuild)
	return root
end

-- Рюкзак: только семечки. Собранные растения лежат на складе — одной кучей
-- они читались бы кашей, и непонятно, что из этого несёшь в лавку.
function Panels.backpack(): Frame
	return itemPanel({
		title = "SEEDS", glyph = "seedling", accent = Theme.color.storage,
		badgeWidth = 90,
		badge = function(snap) return ("%d / %d"):format(snap.bagUsed or 0, snap.bagSize or 0) end,
		list = function(snap) return snap.backpack end,
		empty = "No seeds yet.\nGo dig one up in the corridor.",
	})
end

-- Склад: то, что уже собрано с грядок и ждёт продажи в лавке на площади.
-- Отсюда растение можно и взять в слоты, и пересадить обратно на грядку.
function Panels.storage(): Frame
	return itemPanel({
		title = "PLANTS", glyph = "leaf", accent = Theme.color.money,
		badgeWidth = 200, badgeColor = Theme.color.money,
		-- У склада своего счётчика заполнения не было вовсе: игрок узнавал
		-- о потолке только отказом при сборе урожая. Теперь оба числа рядом,
		-- как в рюкзаке, плюс стоимость — она и есть смысл склада.
		badge = function(snap)
			return ("%d/%d  ·  $%s"):format(
				snap.storeUsed or 0, snap.storeSize or 0, money(snap.storageWorth or 0))
		end,
		list = function(snap) return snap.storage end,
		equipBest = true,
		empty = "Nothing harvested yet.\nGrow something, then sell it at SELL on the plaza.",
	})
end

function Panels.garden(): Frame
	local root, body, header = shell("MY GARDEN", "plot", Theme.color.garden)

	-- Сколько мест занято и покупка ещё одного за Robux. Товар за Robux
	-- не заведён (Game Pass делает владелец в Creator Dashboard), кнопка —
	-- витрина того, что будет; всё остальное в панели настоящее.
	local slotsLabel = Widgets.label({
		Name = "Slots", Text = "0 / 3 ACTIVE", Size = UDim2.fromOffset(150, 28),
		Position = UDim2.new(1, -384, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		TextScaled = true, MaxTextSize = 19, TextColor3 = Theme.color.onColor, Parent = header,
	})
	local addSlot = Widgets.button({
		Name = "AddSlot", Text = ("+1 SLOT  R$ %d"):format(ShopList.robuxItem("slot").price), Size = UDim2.fromOffset(158, 34),
		Position = UDim2.new(1, -224, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		MaxTextSize = 16, Accent = Theme.color.storage, Parent = header,
	})
	addSlot.Activated:Connect(function() Panels.robuxBuy("slot", addSlot) end)

	local list = scroller(body, { Size = UDim2.new(1, 0, 1, -40) })
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

	local empty = Widgets.label({
		Name = "Empty", Text = "Your plot is empty.\nOpen BACKPACK, press EQUIP, stand on your plot and press F.",
		Size = UDim2.new(1, -20, 0, 80), Position = UDim2.fromOffset(10, 20),
		TextScaled = true, MaxTextSize = 18, TextColor3 = Theme.color.textDim, Parent = body,
	})

	-- Итог внизу: сколько капает со всей грядки в секунду. Это и есть
	-- главные деньги игры, и панель сада — то место, где они видны одним числом.
	local total = Widgets.label({
		Name = "Total", Text = "$0/s", Size = UDim2.new(0, 220, 0, 30),
		Position = UDim2.new(0, 6, 1, -2), AnchorPoint = Vector2.new(0, 1),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 20,
		TextColor3 = Theme.color.money, Parent = body,
	})

	-- Сбор из панели зовёт тот же CollectPlant, что и подсказка над грядкой:
	-- сервер сам решает, созрело ли и есть ли место на складе, и отвечает
	-- слепком, который пересобирает список. Замок — в замыкании панели,
	-- а не в строке: строка гибнет вместе с ответом.
	local busy = false
	local function collect(id: number)
		if busy then return end
		busy = true
		task.spawn(function()
			pcall(function() Net.fn("CollectPlant"):InvokeServer(id) end)
			task.wait(0.2)
			busy = false
		end)
	end

	local rows: { any } = {}
	local function rebuild()
		for _, r in ipairs(rows) do r.row:Destroy() end
		table.clear(rows)
		local snap = State.get()
		local garden = snap.garden or {}
		slotsLabel.Text = ("%d / %d ACTIVE"):format(#garden, snap.slots or 0)
		empty.Visible = #garden == 0
		total.Text = ("$%s/s"):format(Seeds.rate(snap.income or 0))

		-- Созревшее первым: за ним и открывают панель.
		local sorted = table.clone(garden)
		table.sort(sorted, function(a, b)
			local ra, rb = State.age(a) >= (a.grow or 0), State.age(b) >= (b.grow or 0)
			if ra ~= rb then return ra end
			return (a.income or 0) > (b.income or 0)
		end)

		for i, g in ipairs(sorted) do
			local ripe = State.age(g) >= (g.grow or 0)
			-- Строка выше, картинка крупнее, мутация своим цветом в имени
			-- (владелец: «в Garden поменять цвета мутаций, увеличить картинки»).
			local row = Widgets.card({
				LayoutOrder = i, Size = UDim2.new(1, -10, 0, 70),
				BackgroundColor3 = Theme.color.panelLight, Outline = 3, Parent = list,
			}, { Widgets.sheen(0.3) })
			-- Та же модель, что стоит на грядке: пока растёт — семечко,
			-- созрело — растение.
			local well = Widgets.inset({
				Size = UDim2.fromOffset(58, 58), Position = UDim2.fromOffset(6, 6), Parent = row,
			})
			if not Thumb.make(well, g.biome, g.slot, ripe and "plant" or "seed", { small = true }) then
				Widgets.label({
					Text = BIOME_GLYPH[g.biome] or "🌱", Size = UDim2.fromScale(1, 1),
					Font = Theme.fontIcon, TextScaled = true, MaxTextSize = 32,
					Shadow = false, Parent = well,
				})
			end
			local open = isKnown(ripe and "plant" or "seed")
			local mutInfo = (g.mutation and g.mutation ~= "none") and Seeds.mutation(g.mutation) or nil
			local title = open and g.label or "???"
			if mutInfo then title = title .. ('  <font color="#%s">%s</font>'):format(mutInfo.color:ToHex(), mutInfo.label) end
			Widgets.label({ Text = title, RichText = true, Size = UDim2.new(1, -240, 0, 24), Position = UDim2.fromOffset(72, 9),
				TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 20, Parent = row })
			-- «×2» у каждого растущего, пока куплен 2x GROWTH (владелец:
			-- «купил 2x роста — пусть стоит у каждого семечка»); доход
			-- созревшего в слепке уже с множителем 2x MONEY.
			local fast = (snap.growMult or 1) > 1 and ("  ×%d"):format(snap.growMult) or ""
			local function subText(): string
				if ripe then return ("$%s/s"):format(Seeds.rate(g.income or 0)) end
				local left = math.max(0, math.floor((g.grow or 0) - State.age(g)))
				return (left >= 60 and ("grows in %dm %02ds"):format(left // 60, left % 60)
					or ("grows in %ds"):format(left)) .. fast
			end
			local sub = Widgets.label({ Text = subText(), Size = UDim2.new(1, -240, 0, 20),
				Position = UDim2.fromOffset(72, 38), TextXAlignment = Enum.TextXAlignment.Left,
				TextScaled = true, MaxTextSize = 16,
				TextColor3 = ripe and Theme.color.money or (RARITY_INK[g.rarity] or Theme.color.textDim), Parent = row })
			local btn = Widgets.button({ Text = ripe and "COLLECT" or "GROWING", Size = UDim2.fromOffset(96, 32),
				Position = UDim2.new(1, -102, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
				MaxTextSize = 15, Accent = Theme.color.growing, Enabled = ripe, Parent = row })
			if ripe then
				btn.Activated:Connect(function() collect(g.id) end)
			end
			table.insert(rows, { row = row, sub = sub, subText = subText, entry = g, ripe = ripe })
		end
	end

	-- Секунды дотикивают в подписи, а не пересборкой: строка с миниатюрой —
	-- это трёхмерная сцена, и пересобирать восемь таких раз в секунду
	-- незачем. Пересборка — только когда что-то созрело: у строки меняются
	-- и модель, и кнопка.
	local function ticker()
		for _, r in ipairs(rows) do
			local ripe = State.age(r.entry) >= (r.entry.grow or 0)
			if ripe ~= r.ripe then
				rebuild()
				return
			end
			if not ripe then r.sub.Text = r.subText() end
		end
	end

	rebuild()
	State.changed:Connect(rebuild)
	task.spawn(function()
		while not root.Parent do task.wait() end
		while root.Parent do
			-- Закрытую панель считать незачем.
			if root.Visible then ticker() end
			task.wait(1)
		end
	end)
	return root
end

----------------------------------------------------------------
-- Витрина прилавка: ряд карточек, а не коробка с одним товаром
----------------------------------------------------------------
-- Раньше у каждого прилавка была коробка 372x246 ровно с одним товаром
-- и одной кнопкой: «следующий трейл, столько-то». Что будет дальше, сколько
-- ступеней всего и чем одна лучше другой, игрок не видел вообще — а это
-- ровно то, ради чего витрина и нужна. Купленное гасится подписью OWNED,
-- следующее подсвечивается, дальнее показывается заблокированным: игрок
-- должен видеть, что его ждёт.
--
-- Один строитель на пять прилавков. UPGRADES слит из трёх бывших: рюкзак,
-- склад и места в саду. Порознь они занимали три постамента из шести под
-- три одинаковые кнопки, а трейлам витрины не досталось вовсе.
local BOARD_MIN = Vector2.new(560, 350)
local BOARD_MAX = Vector2.new(980, 460)
local BOARD_FOOT = 46

-- Ряд листается вбок (владелец, сентябрь 2026: «добавим ещё три
-- велосипеда и три трейла — чтобы можно было листать, вправо небольшой
-- ползунок»). Карточка ФИКСИРОВАННОЙ ширины: на минимуме плиты (560)
-- в строку входит четыре целиком, на максимуме (980) — семь; меньше —
-- ряд по центру без полосы, больше — полоса снизу и прокрутка.
local BOARD_CARD_W = 120
local BOARD_GAP = 8
local BOARD_PAD = 6
local BOARD_SCROLL_RESERVE = 14 -- снизу под ползунок, чтобы не лез на BUY

-- Что показывает прилавок. Цены берутся из общего прайс-листа, остатки —
-- из слепка профиля: два источника, оба уже есть, и ни одного нового
-- ремоута ради строки текста.
--
-- state: "buy" — можно купить, "poor" — не хватает денег, "owned" — уже
-- твоё, "locked" — сначала предыдущее, "maxed" — потолок.
-- КАРТИНКА ТРЕЙЛА — мультяшная заставка (27 сентября 2026; владелец: «в трейл
-- шопе заставки так себе — придумай новые; в гирях красиво, видно, что
-- будет»). Во вьюпорте ни Trail, ни частицы не рисуются, поэтому всё — детали:
-- цветной кроссовок в прыжке (+X — вперёд), за ним три закрученные ленты
-- трубками в цветах трейла (к хвосту тоньше и светлее) и КРУПНЫЕ приметы
-- ступени: облачка пыли, звёзды, снежинки, языки пламени, чёрная дыра,
-- огненное крыло, голова кометы, нимб с крыльями. Сцена в плоскости XY,
-- камера Thumb смотрит с +Z.
local function trailPicture(spec): Model
	local m = Instance.new("Model")
	m.Name = "Trail_" .. tostring(spec.id)
	local SP, NE = Enum.Material.SmoothPlastic, Enum.Material.Neon
	local function part(size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?, mat: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Size, p.CFrame, p.Color = size, cf, color
		p.Material = mat or SP
		p.Shape = shape or Enum.PartType.Block
		p.Anchored, p.CanCollide, p.CastShadow = true, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	-- эллипсоид: Ball рисует шар по наименьшей стороне, поэтому перья
	-- и крылышки — блок с мешем-сферой
	local function egg(size: Vector3, cf: CFrame, color: Color3)
		local p = part(size, cf, color)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end
	local function ball(d: number, pos: Vector3, color: Color3, mat: Enum.Material?)
		return part(Vector3.new(d, d, d), CFrame.new(pos), color, Enum.PartType.Ball, mat)
	end
	-- цилиндр от a до b (ось цилиндра — локальная X)
	local function tube(a: Vector3, b: Vector3, d: number, color: Color3, mat: Enum.Material?)
		local len = (b - a).Magnitude
		if len < 0.01 then return end
		part(Vector3.new(len, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color, Enum.PartType.Cylinder, mat)
	end
	local W = Color3.new(1, 1, 1)
	local main = spec.color
	local light = main:Lerp(W, 0.55)
	local deep = main:Lerp(Color3.new(0, 0, 0), 0.3)
	local id = spec.id

	-- ленты: три трубки волной от пятки кроссовка назад
	local streaks = {
		{ dy = 0.95, col = main, d = 1.15, ph = 0.0 },
		{ dy = 0.0, col = light, d = 1.35, ph = 0.9 },
		{ dy = -0.95, col = deep, d = 1.0, ph = 1.8 },
	}
	if id == 5 then
		streaks[2].col = Color3.fromRGB(40, 14, 70)
	end
	for _, s in ipairs(streaks) do
		local prev: Vector3? = nil
		local n = 12
		for i = 0, n do
			local t = i / n
			local x = -1.8 - t * 7.4
			local y = 1.3 + s.dy * (1 - 0.35 * t) + math.sin(t * 5.4 + s.ph) * 0.55 * t
			local p = Vector3.new(x, y, -0.2 - math.abs(s.dy) * 0.1)
			local d = s.d * (1 - 0.78 * t)
			local c = s.col:Lerp(W, 0.5 * t)
			ball(d, p, c)
			if prev then tube(prev, p, d, c) end
			prev = p
		end
	end

	-- кроссовок: гладкий, из эллипсоидов (блочный читался коробкой) —
	-- подошва, верх в цвет трейла, носок, пятка, шнурки, молния на боку
	local shoeCol = id == 5 and Color3.fromRGB(120, 70, 200) or main
	local shoe = CFrame.new(1.9, 1.4, 0.3) * CFrame.Angles(0, 0, math.rad(12))
	local SS = 1.35
	local function at(x: number, y: number, z: number): CFrame
		return shoe * CFrame.new(x * SS, y * SS, z * SS)
	end
	part(Vector3.new(4.4, 0.55, 1.9) * SS, at(0.1, -0.95, 0), W)
	egg(Vector3.new(1.3, 0.62, 1.95) * SS, at(2.1, -0.95, 0), W)
	egg(Vector3.new(1.1, 0.62, 1.95) * SS, at(-2.0, -0.95, 0), W)
	part(Vector3.new(4.5, 0.22, 1.92) * SS, at(0.1, -1.28, 0), Color3.fromRGB(70, 74, 92))
	egg(Vector3.new(3.6, 1.9, 1.8) * SS, at(-0.3, -0.1, 0), shoeCol)
	egg(Vector3.new(2.2, 1.3, 1.75) * SS, at(1.3, -0.4, 0), shoeCol)
	egg(Vector3.new(0.9, 1.5, 1.82) * SS, at(-1.75, -0.05, 0), deep)
	egg(Vector3.new(1.6, 0.9, 1.5) * SS, at(-0.6, 0.75, 0), W)
	for k = 0, 2 do
		egg(Vector3.new(0.3, 0.25, 1.45) * SS, at(-0.1 + k * 0.5, 0.55 - k * 0.12, 0), W)
	end
	part(Vector3.new(1.5, 0.32, 0.1) * SS, at(-0.4, -0.05, 0.9) * CFrame.Angles(0, 0, math.rad(25)), W)

	local r = Random.new(id * 131)
	local function around(k: number): Vector3
		local t = (k - 0.5) / 6
		return Vector3.new(-2.5 - t * 8, 1.3 + r:NextNumber(-2.4, 2.6), 0.6)
	end
	-- ПРИМЕТЫ СТУПЕНИ
	if id == 1 then
		-- пыль: облачка из трёх-четырёх шаров
		for k = 1, 6 do
			local c = around(k)
			local s = r:NextNumber(0.9, 1.4)
			for j = 0, 3 do
				ball(s * (1 - j * 0.15), c + Vector3.new(j * 0.55 * s, math.sin(j * 2) * 0.3 * s, 0), main:Lerp(W, 0.3 + j * 0.1))
			end
		end
	elseif id == 2 or id == 8 then
		-- звёзды-искры: крест из двух ромбов и квадрат в центре
		for k = 1, 6 do
			local c = around(k)
			local s = r:NextNumber(1.2, 2.0)
			local col = (k % 2 == 0) and Color3.fromRGB(255, 226, 90) or Color3.fromRGB(255, 180, 40)
			part(Vector3.new(s * 0.28, s, 0.2), CFrame.new(c), col)
			part(Vector3.new(s, s * 0.28, 0.2), CFrame.new(c), col)
			part(Vector3.new(s * 0.4, s * 0.4, 0.22), CFrame.new(c) * CFrame.Angles(0, 0, math.rad(45)), W)
		end
	elseif id == 3 then
		-- снежинки: три перекрещенные спицы и шарик в центре
		for k = 1, 6 do
			local c = around(k)
			local s = r:NextNumber(1.3, 2.1)
			for a = 0, 2 do
				part(Vector3.new(s, 0.22, 0.2), CFrame.new(c) * CFrame.Angles(0, 0, math.rad(a * 60)), Color3.fromRGB(236, 250, 255))
				for side = -1, 1, 2 do
					part(Vector3.new(0.35 * s, 0.16, 0.18), CFrame.new(c) * CFrame.Angles(0, 0, math.rad(a * 60))
						* CFrame.new(side * 0.32 * s, 0, 0) * CFrame.Angles(0, 0, math.rad(45 * side)), Color3.fromRGB(200, 236, 255))
				end
			end
			ball(0.35 * s, c, W)
		end
	elseif id == 4 or id == 6 then
		-- языки пламени: капли из шаров снизу вверх, красный → жёлтый
		-- язык пламени: вытянутая капля, внутри вторая жёлтая, остриё чуть
		-- назад (шары стопкой читались снеговиками)
		for k = 1, 6 do
			local c = around(k)
			local s = r:NextNumber(1.0, 1.5)
			local lean = CFrame.Angles(0, 0, math.rad(18))
			egg(Vector3.new(1.3 * s, 2.3 * s, 0.5), CFrame.new(c) * lean, Color3.fromRGB(236, 60, 34))
			egg(Vector3.new(0.9 * s, 1.6 * s, 0.5), CFrame.new(c + Vector3.new(0, -0.25 * s, 0.12)) * lean, Color3.fromRGB(255, 140, 40))
			egg(Vector3.new(0.5 * s, 0.9 * s, 0.5), CFrame.new(c + Vector3.new(0, -0.45 * s, 0.24)) * lean, Color3.fromRGB(255, 226, 90))
			-- острый кончик пламени, загнут назад
			egg(Vector3.new(0.55 * s, 1.5 * s, 0.45), CFrame.new(c) * lean * CFrame.new(0, 1.35 * s, 0) * CFrame.Angles(0, 0, math.rad(22)), Color3.fromRGB(236, 60, 34))
		end
		if id == 6 then
			-- огненное крыло веером над кроссовком
			for j = 0, 4 do
				local a = math.rad(70 + j * 22)
				local col = ({ Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 170, 50), Color3.fromRGB(255, 120, 40), Color3.fromRGB(240, 70, 30), Color3.fromRGB(200, 40, 30) })[j + 1]
				egg(Vector3.new(4.2 - j * 0.35, 0.9, 0.25), CFrame.new(0.6, 2.8, -0.1) * CFrame.Angles(0, 0, a) * CFrame.new(2.0, 0, 0), col)
			end
		end
	elseif id == 5 then
		-- бездна: чёрная дыра — диск с кольцами и звёзды
		local c = Vector3.new(-6.5, 2.0, 0.4)
		local rings = { { 3.6, Color3.fromRGB(178, 110, 250) }, { 2.8, Color3.fromRGB(120, 60, 200) }, { 2.0, Color3.fromRGB(60, 20, 110) }, { 1.3, Color3.fromRGB(12, 6, 20) } }
		for j, rr in ipairs(rings) do
			part(Vector3.new(0.2, rr[1], rr[1]), CFrame.new(c + Vector3.new(0, 0, j * 0.06)) * CFrame.Angles(0, math.rad(90), 0), rr[2], Enum.PartType.Cylinder)
		end
		for k = 1, 8 do
			local p = around(k)
			local s = r:NextNumber(0.35, 0.7)
			part(Vector3.new(s, s, 0.2), CFrame.new(p) * CFrame.Angles(0, 0, math.rad(45)), (k % 2 == 0) and W or Color3.fromRGB(230, 190, 255))
		end
	elseif id == 7 then
		-- комета: ледяная голова с сиянием и звёздная крошка
		local c = Vector3.new(-5.6, 3.4, 0.5)
		ball(3.0, c, Color3.fromRGB(190, 236, 255))
		ball(2.2, c + Vector3.new(0.3, 0.2, 0.5), W)
		for j = 1, 5 do
			tube(c, c + Vector3.new(-3.2 - j * 0.3, -1.4 + j * 0.55, -0.3), 0.9 - j * 0.1, Color3.fromRGB(150, 220, 255):Lerp(W, j * 0.1))
		end
		for k = 1, 6 do
			local p = around(k)
			local s = r:NextNumber(0.4, 0.8)
			part(Vector3.new(s, s, 0.2), CFrame.new(p) * CFrame.Angles(0, 0, math.rad(45)), (k % 3 == 0) and Color3.fromRGB(200, 160, 255) or W)
		end
	end
	if id == 8 then
		-- нимб над кроссовком: кольцо золотых бусин и два белых крылышка
		local c = Vector3.new(1.0, 4.4, 0.3)
		for j = 0, 13 do
			local a = j / 14 * math.pi * 2
			ball(0.55, c + Vector3.new(math.cos(a) * 1.8, math.sin(a) * 0.6, math.sin(a) * 0.4), Color3.fromRGB(255, 214, 70))
		end
		for side = -1, 1, 2 do
			for j = 0, 2 do
				egg(Vector3.new(2.4 - j * 0.5, 0.7, 0.2), CFrame.new(1.0 + side * 1.2, 1.9 + j * 0.35, 1.2)
					* CFrame.Angles(0, 0, math.rad(side * (25 + j * 18))) * CFrame.new(side * 1.0, 0, 0), W)
			end
		end
	end
	return m
end

-- Запас кадра для гира: плитка узкая, а вещь длинная и крутится —
-- см. opts.fit у Thumb.fromModel.
local GEAR_FIT = 1.4
-- Габарит модели ПО МИРОВЫМ осям, по углам коробок деталей. Ни
-- GetBoundingBox, ни GetExtentsSize так не умеют: обе берут ориентацию
-- пивота или какой-то детали, и бита, стоящая в мире стоймя, отдавала
-- длину по Z — по оси своего меша.
local function worldExtents(model: Model): Vector3
	local lo, hi
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local cf, h = d.CFrame, d.Size * 0.5
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local c = cf:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
						lo = lo and Vector3.new(math.min(lo.X, c.X), math.min(lo.Y, c.Y), math.min(lo.Z, c.Z)) or c
						hi = hi and Vector3.new(math.max(hi.X, c.X), math.max(hi.Y, c.Y), math.max(hi.Z, c.Z)) or c
					end
				end
			end
		end
	end
	if not lo then return Vector3.zero end
	return hi - lo
end

-- КАРТИНКА ВЕЩИ ГИРА (владелец, 18 сентября 2026: «в гир шопе пофоткай
-- предметы наши и вставь туда картинку, как в магазине великов»): не
-- снимок, а ТА ЖЕ модель, что ложится в руку, — GearModels строит Tool
-- по шаблону из ReplicatedStorage.GearMeshes (копию с ServerStorage кладёт
-- Gear.start; без папки — запасная сборка из деталей, та же, что и в игре),
-- Thumb.toolModel снимает с него видимые детали. Тот же путь, что
-- у миниатюры убранного гира в хотбаре: поправил модель — витрина
-- поправилась сама. Бита — того уровня, который покупаешь (level).
-- Все вещи в цвете: гир — не лестница, серый силуэт «следующего» тут
-- ни к чему.
local function gearPicture(id: string, level: number?): Model?
	local build = (GearModels :: any)[id]
	if type(build) ~= "function" then return nil end
	local tool = Instance.new("Tool")
	tool.Name = id
	local ok, err = pcall(build, tool, level)
	if not ok then
		warn("[Panels] gear picture " .. id .. ": " .. tostring(err))
	end
	local model = ok and Thumb.toolModel(tool) or nil
	tool:Destroy()
	-- Плоское поперёк руки — пистолеты и посохи, у которых профиль лежит
	-- в плоскости YZ (−Z ручки — вперёд), — кладётся ПРОФИЛЕМ к камере:
	-- та смотрит с +Z, и ствол глядел бы прямо в неё — луч, тазер и крюк
	-- читались комком с торца. Признак — тоньше всего по X. Бите стоймя
	-- поворот безразличен, коробчатое (плащ, часы) остаётся как есть.
	-- Картинка крутится, это только первый кадр — но по нему и узнают вещь.
	if model then
		local size = worldExtents(model)
		if size.X < 0.55 * math.max(size.Y, size.Z) then
			-- поворот В МИРЕ, слева от пивота: у модели без PrimaryPart пивот
			-- повёрнут как одна из деталей, и голый PivotTo(Angles) клал
			-- вертикальную биту набок
			model:PivotTo(CFrame.Angles(0, math.rad(-90), 0) * model:GetPivot())
		end
	end
	return model
end

local function boardSpec(id: string, snap)
	local cash = snap.money or 0

	if id == "upgrades" then
		local slots = snap.slotsBought or snap.slots or ShopList.slotStart
		local store = snap.storeSize or ShopList.storeStart
		local bag = snap.bagSize or ShopList.bagStart
		local function step(cost: number, maxed: boolean)
			if maxed then return "maxed" end
			return cash >= cost and "buy" or "poor"
		end
		local lock = snap.lockSeconds or ShopList.lockStart
		local slotCost = ShopList.slotCost(slots)
		local storeCost = ShopList.storeCost(store)
		local bagCost = ShopList.bagCost(bag)
		local lockCost = ShopList.lockCost(lock)
		return {
			title = "UPGRADES", glyph = "bag", accent = Theme.color.storage,
			foot = ("You have $%s"):format(money(cash)),
			-- Сад первым: это единственная покупка в игре, которая поднимает
			-- потолок ДОХОДА, всё остальное лишь ускоряет дорогу к нему.
			cards = {
				{
					what = "slots", glyph = "plot", accent = Theme.color.garden,
					name = "GARDEN PLOT", gain = "+1 planting spot",
					note = ("Now %d of %d"):format(slots, ShopList.slotMax),
					blurb = "The only upgrade that raises your income ceiling. Everything else just gets you there faster.",
					cost = slotCost, state = step(slotCost, slots >= ShopList.slotMax),
				},
				{
					what = "store", glyph = "store", accent = Theme.color.shop,
					name = "STORAGE", gain = ("+%d plant slots"):format(ShopList.storeStep),
					note = ("Now %d  ·  used %d"):format(store, snap.storeUsed or 0),
					blurb = "Harvested plants wait here for the market. A full store means you cannot pick anything.",
					cost = storeCost, state = step(storeCost, store >= ShopList.storeMax),
				},
				{
					what = "bag", glyph = "bag", accent = Theme.color.storage,
					name = "BACKPACK", gain = ("+%d seed slots"):format(ShopList.bagStep),
					note = ("Now %d  ·  used %d"):format(bag, snap.bagUsed or 0),
					blurb = "Seeds you carried home wait here to be planted. A full bag means you cannot dig.",
					cost = bagCost, state = step(bagCost, bag >= ShopList.bagMax),
				},
				{
					what = "lock", glyph = "lock", accent = Theme.color.danger,
					name = "GATE TIMER", gain = ("+%d s of lasers"):format(ShopList.lockStep),
					note = ("Now %d:%02d  ·  max %d:%02d"):format(lock // 60, lock % 60, ShopList.lockMax // 60, ShopList.lockMax % 60),
					blurb = "How long the gate stays locked after you press the button. Longer runs need a longer lock.",
					cost = lockCost, state = step(lockCost, lock >= ShopList.lockMax),
				},
			},
		}
	end

	if id == "trails" then
		local owned = snap.trail or 0
		local rate = ShopList.lift(snap.lift or 0)
		local cards = {}
		for _, t in ipairs(ShopList.trails) do
			local state
			if t.id <= owned then state = "owned"
			elseif t.id > owned + 1 then state = "locked"
			else state = cash >= t.cost and "buy" or "poor" end
			table.insert(cards, {
				what = "", glyph = "trail", accent = t.color, picture = function() return trailPicture(t) end,
				name = t.name:upper(), gain = ("x%.2f training"):format(t.mult),
				-- Главное число на карточке — не икс, а итог: сколько очков
				-- в секунду даст ЭТА связка с твоим нынешним снарядом.
				note = rate and ("%s pts/s with your lift"):format(Seeds.count(rate.rate * t.mult))
					or "buy a lift first",
				cost = t.cost, state = state,
				blurb = state == "owned" and "Already trailing behind you."
					or state == "locked" and "Buy the one before it first."
					or "Adds no speed by itself. Multiplies what your lift earns.",
			})
		end
		return {
			title = "TRAIL SHOP", glyph = "trail", accent = Theme.color.speed,
			foot = ("Now %s pts/s  ·  you have $%s"):format(
				Seeds.count(ShopList.trainGain(snap)), money(cash)),
			cards = cards,
		}
	end

	-- СНАРЯДЫ вместо велосипедов (26 сентября 2026): та же лестница «видно
	-- своё и следующий серым, дальше — ???», картинка — шаблон из
	-- ReplicatedStorage.LiftMeshes.<key> (Lifts.start кладёт его туда)
	if id == "lifts" then
		local owned = snap.lift or 0
		local trail = ShopList.trail(snap.trail)
		local mult = trail and trail.mult or 1
		local cards = {}
		for _, b in ipairs(ShopList.lifts) do
			local state
			if b.id <= owned then state = "owned"
			elseif b.id > owned + 1 then state = "locked"
			else state = cash >= b.cost and "buy" or "poor" end
			local hidden = state == "locked"
			table.insert(cards, {
				what = "", glyph = "lift", accent = b.color,
				model = (not hidden) and ("lift:" .. b.key) or nil,
				grey = state ~= "owned",
				name = hidden and "???" or b.name:upper(),
				gain = hidden and "" or ("+%s speed / s"):format(Seeds.count(b.rate)),
				note = hidden and "Buy the previous lift to reveal" or ("%s pts/s with your trail"):format(Seeds.count(b.rate * mult)),
				cost = b.cost, state = state,
				blurb = (state == "owned" and b.cost == 0)
						and "Yours from the start. Hold it on the base and squat."
					or state == "owned" and "In your slots — hold it on the base and squat."
					or state == "locked" and "Buy the one before it first."
					or "Squat with it on the base (not in your garden). Your trail multiplies the points.",
			})
		end
		return {
			title = "LIFT SHOP", glyph = "lift", accent = Theme.color.index,
			foot = ("Now %s pts/s  ·  you have $%s"):format(
				Seeds.count(ShopList.trainGain(snap)), money(cash)),
			cards = cards,
		}
	end

	-- ГИР: одна лавка на всё (владелец: «в крайнем левом продаются все гиры,
	-- и бита — плюс одна прокачка: купил, пишет ещё плюс один»). Первая
	-- карточка — бита СЛЕДУЮЩЕГО уровня с числами этого уровня, дальше
	-- полка вещей, каждая покупается один раз, порядок — порядок цен.
	if id == "gear" then
		local owned = snap.gear or {}
		local level = snap.batLevel or 0
		-- форма карточки гира своя (need, fit, picture с возможным nil):
		-- строгий вывод не сводит её с карточками других прилавков
		local cards: { any } = {}
		local maxLevel = #ShopList.bat.costs
		local nextL = math.min(level + 1, maxLevel)
		local st = ShopList.batStats(nextL)
		local cost = ShopList.bat.costs[nextL]
		local batState
		if level >= maxLevel then batState = "maxed"
		else batState = cash >= cost and "buy" or "poor" end
		table.insert(cards, {
			what = "up", glyph = "bat", accent = Theme.color.storage,
			-- на карточке та бита, что получишь: следующий уровень, у потолка — последняя
			picture = function() return gearPicture("bat", nextL) end,
			fit = GEAR_FIT,
			name = level >= maxLevel and "BAT +5" or ("BAT +%d"):format(nextL),
			gain = level >= maxLevel and ("reach %d  ·  knock %d"):format(ShopList.batStats(level).range, ShopList.batStats(level).knock)
				or ("reach %d  ·  knock %d"):format(st.range, st.knock),
			note = level >= maxLevel and "Fully upgraded"
				or ("Now +%d: reach %d, knock %d"):format(level, ShopList.batStats(level).range, ShopList.batStats(level).knock),
			cost = cost or 0, state = batState,
			blurb = nextL == 2 and "The barrel goes steel and the swing reaches past the gate posts."
				or nextL == 3 and "Halfway: red barrel, neon ring. Everyone sees what you are swinging."
				or nextL == 5 and "The last one glows. Nobody carrying your plant gets out of the garden."
				or "Longer reach, harder shove. A hit knocks a stolen plant out of the thief's hands.",
		})
		-- РАСТЕНИЕ В УПЛАТУ (17 сентября 2026): у вещи есть порода
		-- (Shops.gear[].plant), без неё кнопка гаснет в NEED PLANT, строка
		-- под ценой красит породу зелёным, если такая лежит на складе или
		-- в слотах, красным — если нет. Мутация и размер любые.
		local function havePlant(need): boolean
			for _, s in ipairs(snap.storage or {}) do
				if s.kind == "plant" and s.biome == need[1] and s.slot == need[2] then return true end
			end
			return false
		end
		for _, g in ipairs(ShopList.gear) do
			local state
			local need = nil
			if g.plant then
				local info = Seeds.info(g.plant[1], g.plant[2])
				need = { label = info and info.label or "?", rarity = info and info.rarity, have = havePlant(g.plant) }
			end
			if owned[g.id] then state = "owned"
			elseif cash < g.cost then state = "poor"
			elseif need and not need.have then state = "plant"
			else state = "buy" end
			local gid = g.id
			table.insert(cards, {
				what = g.id, glyph = g.glyph, accent = g.color,
				picture = function() return gearPicture(gid) end,
				fit = GEAR_FIT,
				name = g.name:upper(), gain = g.gain,
				note = g.charges and ("%d charges"):format(g.charges) or ("cooldown %d s"):format(g.cooldown),
				cost = g.cost, state = state, need = need,
				blurb = g.blurb,
			})
		end
		local n = 0
		for _ in pairs(owned) do n += 1 end
		return {
			title = "GEAR SHOP", glyph = "bat", accent = Theme.color.danger,
			foot = ("Bat +%d  ·  %d of %d tools  ·  you have $%s"):format(level, n, #ShopList.gear, money(cash)),
			cards = cards,
		}
	end
	return nil
end

local VERB = { buy = "BUY", poor = "NOT ENOUGH", owned = "OWNED", locked = "LOCKED", maxed = "MAXED", plant = "NEED PLANT" }

-- Возвращает окно и две ручки: показать по имени прилавка и убрать.
-- Клон шаблона для картинки в лавке: скрипты и подсказки вон, всё
-- заякорено. Шаблоны кладёт сервер в ReplicatedStorage.BikeMeshes
-- (Bikes.start); нет папки — карточка остаётся с иконкой.
local function pictureOf(name: string): Model?
	-- "lift:<key>" — снаряд из LiftMeshes; иначе — прежние BikeMeshes
	local folder, key
	if name:sub(1, 5) == "lift:" then
		folder, key = ReplicatedStorage:FindFirstChild("LiftMeshes"), name:sub(6)
	else
		folder, key = ReplicatedStorage:FindFirstChild("BikeMeshes"), name
	end
	local tpl = folder and folder:FindFirstChild(key)
	if not tpl then return nil end
	local m = tpl:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide = true, false
		elseif d:IsA("LuaSourceContainer") or d:IsA("ProximityPrompt") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	return m
end

-- Какую карточку показать при открытии/смене прилавка: первую, которую
-- можно купить прямо сейчас или почти можно (buy/poor) — это и есть
-- следующая покупка. Не нашлось (всё owned) — первую непогашенную;
-- всё погашено (потолок) — первую.
local function boardTargetIndex(cards: { any }): number
	for i, card in ipairs(cards) do
		if card.state == "buy" or card.state == "poor" then return i end
	end
	for i, card in ipairs(cards) do
		if card.state ~= "owned" and card.state ~= "locked" then return i end
	end
	return 1
end

function Panels.board(): (Frame, (string) -> (), () -> ())
	-- тот же каркас, что у окон книги (shell): светлая плита с узором,
	-- заголовок на кромке, крестик в углу
	local root, body, header = shell("SHOP", "bag", Theme.color.shop, true)
	root.Name = "Board"
	fitWindow(root, BOARD_MAX.X, BOARD_MAX.Y)
	local title = header:FindFirstChild("Title") :: TextLabel
	local close = header:FindFirstChild("Close") :: TextButton

	-- Строка листается вбок, а не растягивает карточки под своё число:
	-- гир (девять вещей) иначе резал бы каждую до полоски. Карточки
	-- фиксированной ширины, ряд по центру, пока их немного, и по левому
	-- краю с полосой прокрутки снизу, как только они перестают влезать.
	local rowLayout = create("UIListLayout", {
		Name = "Layout",
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, BOARD_GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	})
	local row = create("ScrollingFrame", {
		Name = "Row", Size = UDim2.new(1, 0, 1, -BOARD_FOOT - 6),
		BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		ElasticBehavior = Enum.ElasticBehavior.Always,
		ScrollingEnabled = true,
		ScrollBarThickness = 10,
		HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		-- полоса в стиле «студы»: тёмный акцент плиты, лёгкая прозрачность
		ScrollBarImageColor3 = Theme.color.studLine,
		ScrollBarImageTransparency = 0.2,
		Parent = body,
	}, {
		rowLayout,
		-- поля: обводка карточек лежит СНАРУЖИ рамки, и у левого и верхнего
		-- края ряда её срезало (владелец по кадру TRAIL SHOP)
		create("UIPadding", {
			PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, BOARD_PAD), PaddingRight = UDim.new(0, BOARD_PAD),
		}),
	})
	local foot = Widgets.card({
		Name = "Foot", Size = UDim2.new(1, 0, 0, BOARD_FOOT), Position = UDim2.new(0, 0, 1, -BOARD_FOOT),
		BackgroundColor3 = Theme.color.panelLight, Outline = 3, Parent = body,
	}, { Widgets.edge(2) })
	local footLbl = Widgets.label({
		Text = "", Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 20,
		TextColor3 = Theme.color.money, Parent = foot,
	})

	local current: string? = nil
	local busy = false
	local cells: { Instance } = {}
	-- Прилавок, для которого уже наведён скролл. Слепок перерисовывает
	-- карточки на каждую покупку (State.changed), и дёргать прокрутку
	-- на каждой из них нельзя — игрок листает, а его отбрасывает назад.
	-- Прыгаем к следующей покупке только когда прилавок ДЕЙСТВИТЕЛЬНО
	-- сменился; на том же прилавке CanvasPosition остаётся как есть.
	local scrollId: string? = nil

	local function hide()
		current = nil
		root.Visible = false
	end
	close.Activated:Connect(hide)

	local function paint()
		local id = current
		if not id then return end
		local spec = boardSpec(id, State.get())
		if not spec then return end
		tintShell(root, spec.accent)
		local badge = header:FindFirstChild("Badge")
		local icon = Icons.get(spec.glyph)
		if badge and badge:IsA("ImageLabel") and icon then
			badge.Image = icon.id
			badge.ImageColor3 = icon.color
		end
		title.Text = spec.title
		footLbl.Text = spec.foot

		for _, c in ipairs(cells) do c:Destroy() end
		table.clear(cells)

		local n = math.max(1, #spec.cards)
		-- Карточки четырёх прилавков — таблицы разной формы (need у гира,
		-- model/grey у велосипедов, fit у гира); строгий вывод их в один
		-- тип не сводит, поэтому здесь они читаются как есть.
		for i, card in ipairs(spec.cards :: { any }) do
			local dead = card.state == "locked" or card.state == "owned" or card.state == "maxed"
			-- плитка референса: синяя с лучами и студами, погашенная — серая
			local cell = Widgets.tile({
				LayoutOrder = i,
				Size = UDim2.new(0, BOARD_CARD_W, 1, -BOARD_SCROLL_RESERVE),
				BackgroundColor3 = dead and Theme.color.tileDone or Theme.color.tile,
				Outline = card.state == "buy" and 4 or 3, Parent = row,
			})
			-- КАРТИНКА ТОВАРА, если у него есть модель (велосипеды: владелец —
			-- «в магазин картинки, как выглядит велик, без них некрасиво»;
			-- гир: «пофоткай предметы наши и вставь туда картинку, как
			-- в магазине великов»): гнездо выше, в нём настоящая модель —
			-- шаблон из ReplicatedStorage.BikeMeshes или вещь из GearModels —
			-- через Thumb.fromModel, крутится. Без модели — иконка, как было.
			local pic = (card.model and pictureOf(card.model)) or (card.picture and card.picture())
			local wellH = pic and 96 or 56
			local well = Widgets.inset({
				Glyph = pic and "" or card.glyph, MaxTextSize = 36,
				-- Гнездо НЕЙТРАЛЬНОЕ. Раньше оно красилось в цвет товара —
				-- тогда значок у всех был один и цвет был единственным
				-- отличием. Теперь цвет несёт сама иконка, а подкрашенное
				-- гнездо её бы топило: жёлтая молния в жёлтом гнезде.
				-- Студы: иконка белая прямо на плитке, без гнезда
				IconColor = Theme.color.onColor,
				-- Гнездо картинки во всю ширину плитки минус кромка: угол
				-- обзора вьюпорта вертикальный, и в узкой плитке (гир —
				-- девять в ряд) длинная вещь поперёк вылезала бы за края.
				Size = pic and UDim2.new(1, -12, 0, wellH) or UDim2.fromOffset(wellH, wellH),
				Position = pic and UDim2.fromOffset(6, 12) or UDim2.new(0.5, 0, 0, 12),
				AnchorPoint = pic and Vector2.new(0, 0) or Vector2.new(0.5, 0), Parent = cell,
			})
			if pic then
				-- серый силуэт: цвет по яркости, без текстур и материалов —
				-- форму видно, раскраску узнаешь, когда купишь
				if card.grey then
					for _, d in ipairs(pic:GetDescendants()) do
						if d:IsA("BasePart") then
							local c = d.Color
							local l = 0.25 + (0.299 * c.R + 0.587 * c.G + 0.114 * c.B) * 0.45
							d.Color = Color3.new(l, l, l * 1.05)
							d.Material = Enum.Material.SmoothPlastic
							if d:IsA("MeshPart") then d.TextureID = "" end
						elseif d:IsA("Decal") or d:IsA("Texture") or d:IsA("ParticleEmitter") or d:IsA("PointLight") then
							d:Destroy()
						end
					end
				end
				local vp = Thumb.fromModel(well, pic, { spin = true, zIndex = 3, fit = card.fit })
				if vp and dead then vp.ImageTransparency = 0.45 end
			end
			local y0 = 16 + wellH
			-- Полоска в тон товара: по ней ряд читается как ряд, а не как
			-- пять одинаковых серых плиток.
			create("Frame", {
				Size = UDim2.new(1, -34, 0, 5), Position = UDim2.fromOffset(17, y0),
				BackgroundColor3 = card.accent, BackgroundTransparency = dead and 0.55 or 0,
				BorderSizePixel = 0, Parent = cell,
			})
			Widgets.label({
				Text = card.name, Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, y0 + 12),
				TextScaled = true, MaxTextSize = 18,
				TextColor3 = dead and Theme.color.textDim or Theme.color.text, Parent = cell,
			})
			Widgets.label({
				Text = card.gain, Size = UDim2.new(1, -12, 0, 20), Position = UDim2.fromOffset(6, y0 + 38),
				TextScaled = true, MaxTextSize = 16, TextColor3 = card.accent, Parent = cell,
			})
			Widgets.label({
				Text = card.note, Size = UDim2.new(1, -12, 0, 18), Position = UDim2.fromOffset(6, y0 + 60),
				TextScaled = true, MaxTextSize = 14, TextColor3 = Theme.color.textDim, Parent = cell,
			})
			-- Между подписью и ценой оставалась дыра во всю свободную высоту.
			-- Занимает её не распорка, а то, чего в интерфейсе не хватало:
			-- зачем эта покупка вообще нужна. У карточки с картинкой дыры
			-- нет — её заняла картинка.
			if card.blurb and not pic then
				Widgets.label({
					Text = card.blurb, Size = UDim2.new(1, -20, 1, -(y0 + 180 + (card.need and 20 or 0))),
					Position = UDim2.fromOffset(10, y0 + 84),
					TextWrapped = true, TextSize = 14, TextScaled = false,
					TextYAlignment = Enum.TextYAlignment.Top,
					TextColor3 = Theme.color.textDim, Parent = cell,
				})
			end
			-- строка «+ порода» над ценой: растение в уплату за гир
			if card.need then
				local have = card.need.have or card.state == "owned"
				Widgets.label({
					Text = "+ " .. card.need.label,
					Size = UDim2.new(1, -20, 0, 18), Position = UDim2.new(0, 10, 1, -112),
					TextScaled = true, MaxTextSize = 14,
					TextColor3 = dead and Theme.color.textDim
						or (have and Theme.color.money or Theme.color.danger),
					Parent = cell,
				})
			end
			local plate2 = Widgets.card({
				Size = UDim2.new(1, -20, 0, 32), Position = UDim2.new(0, 10, 1, -92),
				BackgroundColor3 = Theme.color.panelDeep, Outline = 3, Parent = cell,
			}, { Widgets.edge(2) })
			Widgets.label({
				-- Плитка цены не повторяет надпись кнопки: два «OWNED» подряд
				-- читаются сбоем вёрстки, а не состоянием.
				-- «PAID» на бесплатном товаре читается ошибкой вёрстки:
				-- стартовый велосипед никто не покупал.
				Text = card.state == "owned" and (card.cost == 0 and "FREE" or "PAID")
					or card.state == "maxed" and "—"
					or ("$ " .. money(card.cost)),
				Size = UDim2.fromScale(1, 1), TextScaled = true, MaxTextSize = 18,
				TextColor3 = dead and Theme.color.textDim or Theme.color.money, Parent = plate2,
			})
			local btn = Widgets.button({
				Text = VERB[card.state] or "BUY", Enabled = card.state == "buy",
				Size = UDim2.new(1, -20, 0, 48), Position = UDim2.new(0, 10, 1, -56),
				MaxTextSize = 20, Accent = card.accent, Parent = cell,
			})
			if card.state == "buy" then
				local what = card.what
				btn.Activated:Connect(function()
					if busy then return end
					busy = true
					task.spawn(function()
						pcall(function() Net.fn("ShopBuy"):InvokeServer(id, what) end)
						task.wait(0.25)
						busy = false
					end)
				end)
			end
			table.insert(cells, cell)
		end

		-- Влезли все целиком — ряд по центру, как раньше и без полосы
		-- (CanvasSize короче окна, Roblox сам не рисует ползунок). Не
		-- влезли — по левому краю, и вот тогда виден и сам ползунок.
		local total = n * BOARD_CARD_W + math.max(0, n - 1) * BOARD_GAP
		local avail = row.AbsoluteSize.X - 2 * BOARD_PAD
		rowLayout.HorizontalAlignment = (total <= avail)
			and Enum.HorizontalAlignment.Center
			or Enum.HorizontalAlignment.Left

		-- Прилавок сменился (не просто перерисовался тем же слепком) —
		-- подвинуть ряд так, чтобы в кадре была следующая покупка.
		-- Считаем сами, по номеру карточки: ждать, пока Roblox досчитает
		-- AbsoluteContentSize/CanvasSize после AutomaticCanvasSize, не
		-- надо — всё нужное (ширина карточки, зазор, число карточек) уже
		-- известно нам самим в момент постройки.
		if id ~= scrollId then
			scrollId = id
			local idx = boardTargetIndex(spec.cards)
			local maxScroll = math.max(0, total - avail)
			local cardX = (idx - 1) * (BOARD_CARD_W + BOARD_GAP)
			local target = cardX - (avail - BOARD_CARD_W) / 2
			row.CanvasPosition = Vector2.new(math.clamp(target, 0, maxScroll), 0)
		end
	end

	local function show(id: string)
		if not boardSpec(id, State.get()) then return end
		current = id
		root.Visible = true
		paint()
	end

	-- Слепок приходит после каждой покупки: цена, остаток и состояние карточек
	-- обязаны обновиться, иначе игрок жмёт BUY по стоимости, которой уже нет.
	State.changed:Connect(function()
		if current then paint() end
	end)

	return root, show, hide
end

----------------------------------------------------------------
-- Ежедневная награда: неделя одним рядом
----------------------------------------------------------------
-- Своя панель, а не ветка витрины прилавка. Семь карточек не влезают
-- в её габариты: при минимуме 560 на ячейку остаётся 67 пикселей, гнездо
-- иконки ужимается до 33, а собственное правило темы — тач-цель не меньше
-- сорока четырёх. Плюс у витрины намертво зашит вызов ShopBuy и плитка
-- цены, которой у награды нет вовсе. Прецедент отдельного минимума
-- в проекте уже есть: рюкзаку и складу задан свой по той же причине.
local DAILY_MIN = Vector2.new(700, 330)
local DAILY_MAX = Vector2.new(900, 372)

local function dailyLeft(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 3600 then return ("%dh %dm"):format(s // 3600, (s % 3600) // 60) end
	if s >= 60 then return ("%dm %02ds"):format(s // 60, s % 60) end
	return ("%ds"):format(s)
end

-- Что показывает карточка дня. Ровно те же числа, по которым сервер
-- и выдаёт: Config.daily — общий модуль, и два места, считающие одно,
-- разъехаться не могут.
local function dailyCard(day: number, snap)
	local d = snap.daily or {}
	local money = DailyPlan.money[day]
	local points = DailyPlan.points[day]
	local seed = DailyPlan.seed[day]
	local income = snap.income or 0
	local biome = d.deepest or 1
	if money then
		local n = math.floor(math.max(money.pol, income * money.sec))
		return { glyph = "money", accent = Theme.color.money, gain = "$" .. Panels.money(n),
			note = ("floor $%s"):format(Panels.money(money.pol)) }
	end
	if points then
		local n = math.floor(points * ShopList.deliverPoints(biome, 1))
		return { glyph = "speedup", accent = Theme.color.speed, gain = Panels.count(n) .. " SPEED",
			note = ("x%d delivery"):format(points) }
	end
	if seed then
		local band = SpotSizes[math.clamp(seed, 1, #SpotSizes)]
		return { glyph = BIOME_GLYPH[biome] or "🌱", accent = Theme.color.growing,
			gain = (band and band.label:upper() or "SEED") .. " SEED",
			note = "from your deepest zone" }
	end
	return { glyph = "daily", accent = Theme.color.panel, gain = "—", note = "" }
end

function Panels.daily(): Frame
	local root, body = shell("DAILY REWARD", "daily", Theme.color.growing, true, DAILY_MIN)
	local size = root:FindFirstChildWhichIsA("UISizeConstraint")
	if size then size.MaxSize = DAILY_MAX end

	-- Неделя — ряд компактных карточек по центру, а не семь колонн во всю
	-- высоту (владелец: «слоты слишком огромные, уменьшить, пусть будет
	-- свободное место, иконки меньше»).
	local row = create("Frame", {
		Name = "Week", Size = UDim2.new(1, -16, 0, 196), Position = UDim2.new(0.5, 0, 0.5, -30),
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = body,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})
	local foot = Widgets.card({
		Name = "Foot", Size = UDim2.new(1, 0, 0, 52), Position = UDim2.new(0, 0, 1, -52),
		BackgroundColor3 = Theme.color.panelLight, Outline = 3, Parent = body,
	}, { Widgets.edge(2) })
	local streakLbl = Widgets.label({
		Text = "", Size = UDim2.new(1, -180, 1, 0), Position = UDim2.fromOffset(12, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 18,
		TextColor3 = Theme.color.textDim, Parent = foot,
	})
	local claimHolder = create("Frame", {
		Name = "Action", Size = UDim2.fromOffset(160, 42),
		Position = UDim2.new(1, -170, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1, Parent = foot,
	})

	local busy = false
	local cells: { Instance } = {}
	local claim: TextButton? = nil

	local function paint()
		local snap = State.get()
		local d = snap.daily or {}
		local today = d.day or 1
		local ready = d.claimable == true

		for _, c in ipairs(cells) do c:Destroy() end
		table.clear(cells)

		for day = 1, 7 do
			-- Три состояния, и они не про покупку: сегодняшний ждёт нажатия,
			-- пройденные отмечены, будущие ждут своей очереди.
			local state = day == today and (ready and "ready" or "done")
				or (day < today and "done" or "soon")
			local dim = state ~= "ready"
			local info = dailyCard(day, snap)
			-- сегодняшний день — золотая плитка с лучами; будущие — тёмные;
			-- ЗАБРАННЫЕ — ещё темнее, серым (владелец: «забранные дейлики
			-- другим цветом, каким-то более тёмно-серым»)
			local cell = Widgets.tile({
				LayoutOrder = day, Size = UDim2.new(1 / 7, -8, 1, 0),
				BackgroundColor3 = (state == "done" and Color3.fromRGB(28, 30, 38))
					or (dim and Theme.color.panelLight or Theme.color.speed),
				Outline = state == "ready" and 4 or 3, Parent = row,
			}, { create("UISizeConstraint", { MaxSize = Vector2.new(112, 196), MinSize = Vector2.new(64, 150) }) })
			if state == "done" then
				-- у забранного и лучи, и студы приглушены: плитка спит
				for _, layer in ipairs({ "Rays", "Studs" }) do
					local l = cell:FindFirstChild(layer)
					if l and l:IsA("CanvasGroup") then l = l:FindFirstChild("Spin") end
					if l and l:IsA("ImageLabel") then l.ImageTransparency = 0.85 end
				end
			end
			Widgets.label({
				Text = "DAY " .. day, Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 6),
				TextScaled = true, MaxTextSize = 13,
				TextColor3 = dim and Theme.color.textDim or Theme.color.text, Parent = cell,
			})
			-- иконки цветные (пак), поэтому забранный день гасится
			-- прозрачностью картинки, а не цветом: умножение на серый
			-- только грязнит цветную иконку
			local gwell = Widgets.inset({
				Glyph = info.glyph, MaxTextSize = 24, IconColor = Theme.color.onColor,
				Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0.5, 0, 0, 26), AnchorPoint = Vector2.new(0.5, 0), Parent = cell,
			})
			local gimg = gwell:FindFirstChild("Glyph")
			if dim and gimg and gimg:IsA("ImageLabel") then gimg.ImageTransparency = 0.55 end
			Widgets.label({
				Text = info.gain, Size = UDim2.new(1, -6, 0, 30), Position = UDim2.fromOffset(3, 70),
				TextWrapped = true, TextScaled = false, TextSize = 12,
				TextColor3 = dim and Theme.color.textDim or info.accent, Parent = cell,
			})
			Widgets.label({
				Text = info.note, Size = UDim2.new(1, -6, 0, 26), Position = UDim2.fromOffset(3, 100),
				TextWrapped = true, TextScaled = false, TextSize = 10,
				TextColor3 = Theme.color.textDim, Parent = cell,
			})
			-- Состояние внизу отдельной строкой: это не про награду, а про то,
			-- взял ты её или нет.
			Widgets.label({
				Text = state == "done" and "CLAIMED" or (state == "ready" and "TODAY" or ""),
				Size = UDim2.new(1, -8, 0, 18), Position = UDim2.new(0, 4, 1, -24),
				TextScaled = true, MaxTextSize = 12,
				TextColor3 = state == "ready" and Theme.color.money or Theme.color.locked,
				Parent = cell,
			})
			table.insert(cells, cell)
		end

		streakLbl.Text = ("Streak %d  ·  best %d"):format(d.streak or 0, d.best or 0)

		if claim then claim:Destroy() end
		claim = Widgets.button({
			Text = ready and "CLAIM" or dailyLeft((d.nextAt or 0) - os.time()),
			Enabled = ready, Size = UDim2.fromScale(1, 1), MaxTextSize = 20,
			Accent = Theme.color.growing, Parent = claimHolder,
		})
		if ready and claim then
			claim.Activated:Connect(function()
				if busy then return end
				busy = true
				task.spawn(function()
					pcall(function() Net.fn("ClaimDaily"):InvokeServer() end)
					task.wait(0.3)
					busy = false
				end)
			end)
		end
	end

	State.changed:Connect(function() if root.Visible then paint() end end)
	-- Обратный отсчёт на кнопке тикает сам: слепок ради секунды гонять
	-- незачем, а «можно забрать» всё равно приезжает с сервера.
	task.spawn(function()
		while root.Parent == nil do task.wait(0.2) end
		while root.Parent do
			if root.Visible and not (State.get().daily or {}).claimable then paint() end
			task.wait(1)
		end
	end)
	paint()
	return root
end

----------------------------------------------------------------
-- Рынок: выбрать, отсортировать, продать
----------------------------------------------------------------
-- Раньше продажа была одной кнопкой «SELL ALL», которая сносила весь склад
-- разом. Выбрать, что оставить, было нельзя вообще — а редкое растение
-- с мутацией продать по ошибке легко.
--
-- Карточка обязана быть кнопкой, а Widgets.card отдаёт Frame, поэтому
-- поверх неё кладётся прозрачный TextButton во всю площадь: так карточка
-- остаётся кирпичиком проекта и при этом нажимается.
local SELL_MIN = Vector2.new(520, 420)
local SELL_MAX = Vector2.new(920, 660)
local SORT_W = 132          -- левая колонка
local FOOT_H = 56           -- подвал с итогом
local SCELL = UDim2.new(0.235, 0, 0, 168)

function Panels.market(): (Frame, () -> (), () -> ())
	-- Рынок зовётся SELL и красный (владелец: «маркет переименуем как sell
	-- и сделаем более красным, что там продаёшь растения»). Каркас — shell,
	-- как у окон книги.
	local root, body, header = shell("SELL", "money", Theme.color.danger, true)
	root.Name = "Market"
	fitWindow(root, SELL_MAX.X, SELL_MAX.Y)
	local close = header:FindFirstChild("Close") :: TextButton

	----------------------------------------------------------------
	-- Состояние
	----------------------------------------------------------------
	-- Выбор живёт по НОМЕРУ предмета, а не по ссылке на карточку: слепок
	-- приходит после каждой покупки и сносит всю сетку вместе с ячейками.
	local picked: { [number]: boolean } = {}
	local tab = "plant"          -- растения продают чаще, с них и открываем
	local sortBy = "value"
	local desc = true
	local busy = false
	local rebuild

	----------------------------------------------------------------
	-- Левая колонка сортировки
	----------------------------------------------------------------
	local sortCol = create("Frame", {
		Name = "Sort", Size = UDim2.new(0, SORT_W, 1, -FOOT_H - 6),
		BackgroundTransparency = 1, Parent = body,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}),
	})
	Widgets.label({
		Text = "Sort By:", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 18,
		TextColor3 = Theme.color.textDim, Parent = sortCol,
	})

	local sortBtns: { [string]: TextButton } = {}
	local function sortButton(order: number, key: string, label: string)
		local btn = Widgets.button({
			Name = key, Text = label, LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 44), MaxTextSize = 17,
			Accent = Theme.color.shop, Parent = sortCol,
		})
		btn.Activated:Connect(function()
			-- Повторное нажатие переворачивает порядок, как на референсе.
			if sortBy == key then desc = not desc else sortBy, desc = key, true end
			rebuild()
		end)
		sortBtns[key] = btn
		return btn
	end
	sortButton(2, "weight", "Weight")
	sortButton(3, "value", "Value")

	local pickAll = Widgets.button({
		Name = "All", Text = "Select All", LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, 44), MaxTextSize = 16,
		Accent = Theme.color.growing, Parent = sortCol,
	})

	----------------------------------------------------------------
	-- Вкладки SEEDS / PLANTS — В ШАПКЕ, между заголовком и крестиком
	----------------------------------------------------------------
	-- Первая версия вешала их СНАРУЖИ панели справа (Position 1, +10),
	-- а плита в студах режет всё за своей рамкой (Widgets.studs ставит
	-- ClipsDescendants): вкладок не видел никто, окно всегда открывалось
	-- на растениях, и семечки было «нельзя продать» (владелец, 16 сентября
	-- 2026: «сделай так, чтобы семечки можно было продавать»). Всё, что
	-- должно быть видно, лежит ВНУТРИ плиты.
	local tabs = create("Frame", {
		Name = "Tabs", Size = UDim2.fromOffset(2 * 104 + 8, 40),
		Position = UDim2.new(1, -64, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1, Parent = header,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
			FillDirection = Enum.FillDirection.Horizontal,
		}),
	})
	local tabBtns: { [string]: TextButton } = {}
	local function tabButton(order: number, key: string, label: string)
		local btn = Widgets.button({
			Name = key, Text = label, LayoutOrder = order,
			Size = UDim2.fromOffset(104, 40), MaxTextSize = 18,
			Accent = Theme.color.storage, Parent = tabs,
		})
		btn.Activated:Connect(function()
			if tab == key then return end
			tab = key
			table.clear(picked)
			rebuild()
		end)
		tabBtns[key] = btn
	end
	tabButton(1, "seed", "SEEDS")
	tabButton(2, "plant", "PLANTS")

	----------------------------------------------------------------
	-- Сетка
	----------------------------------------------------------------
	local list = scroller(body, {
		Size = UDim2.new(1, -SORT_W - 10, 1, -FOOT_H - 6),
		Position = UDim2.fromOffset(SORT_W + 10, 0),
	})
	create("UIGridLayout", {
		CellSize = SCELL, CellPadding = UDim2.new(0.012, 0, 0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = list,
	})
	local empty = Widgets.label({
		Name = "Empty", Text = "", Size = UDim2.new(1, -SORT_W - 20, 0, 70),
		Position = UDim2.fromOffset(SORT_W + 10, 30), TextScaled = true, MaxTextSize = 18,
		TextColor3 = Theme.color.textDim, Parent = body,
	})

	----------------------------------------------------------------
	-- Подвал
	----------------------------------------------------------------
	local foot = Widgets.card({
		Name = "Foot", Size = UDim2.new(1, 0, 0, FOOT_H), Position = UDim2.new(0, 0, 1, -FOOT_H),
		BackgroundColor3 = Theme.color.panelLight, Outline = 3, Parent = body,
	}, { Widgets.edge(2) })
	Widgets.label({
		Text = "Total Value:", Size = UDim2.fromOffset(150, FOOT_H), Position = UDim2.fromOffset(12, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 20,
		TextColor3 = Theme.color.textDim, Parent = foot,
	})
	local totalLbl = Widgets.label({
		Name = "Total", Text = "$ 0", Size = UDim2.new(1, -340, 1, 0), Position = UDim2.fromOffset(166, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 26,
		TextColor3 = Theme.color.money, Parent = foot,
	})
	local sellHolder = create("Frame", {
		Name = "SellHolder", Size = UDim2.fromOffset(150, 42),
		Position = UDim2.new(1, -160, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1, Parent = foot,
	})
	local sellBtn: TextButton? = nil

	----------------------------------------------------------------
	local function rows(snap)
		local out = {}
		for _, s in ipairs((tab == "plant" and snap.storage or snap.backpack) or {}) do
			if s.stored ~= false then table.insert(out, s) end
		end
		local dir = desc and 1 or -1
		table.sort(out, function(a, b)
			if sortBy == "weight" then
				local wa, wb = a.size or 1, b.size or 1
				if wa ~= wb then return (wa - wb) * dir > 0 end
				return a.sell > b.sell
			end
			if a.sell ~= b.sell then return (a.sell - b.sell) * dir > 0 end
			return (a.uid or 0) < (b.uid or 0)
		end)
		return out
	end

	local cells: { Instance } = {}
	rebuild = function()
		for _, c in ipairs(cells) do c:Destroy() end
		table.clear(cells)
		local snap = State.get()
		local items = rows(snap)

		for key, btn in pairs(sortBtns) do
			btn.Text = key == "weight" and "Weight" or "Value"
			if sortBy == key then btn.Text ..= desc and "  ↓" or "  ↑" end
		end
		for key, btn in pairs(tabBtns) do
			btn.BackgroundColor3 = tab == key and Theme.color.storage or Theme.color.panelDeep
		end

		local total = 0
		for i, s in ipairs(items) do
			if i > 48 then break end     -- дальше сетка не читается, а стоит дорого
			local on = picked[s.uid] == true
			if on then total += s.sell end
			-- Выбранная — белая с зелёной обводкой и лёгким зелёным тоном,
			-- не зелёная целиком: на зелёной заливке тёмный текст карточки
			-- не читался бы.
			local cell = Widgets.card({
				LayoutOrder = i,
				BackgroundColor3 = on and Theme.color.growing:Lerp(Theme.color.panel, 0.55) or Theme.color.panelLight,
				Outline = on and 4 or 3, Parent = list,
			})
			if on then
				local rim = cell:FindFirstChildOfClass("UIStroke")
				if rim then rim.Color = Theme.color.growing end
			end
			-- Вес: у нас это размер норы, из которой семечко выкопали.
			-- Честнее выдуманных килограммов и уже влияет на скорость бега.
			local spec = SpotSizes[math.clamp(s.size or 1, 1, #SpotSizes)]
			Widgets.label({ Text = ("(%s)"):format(spec and spec.label:upper() or "TINY"),
				Size = UDim2.new(1, -6, 0, 16), Position = UDim2.fromOffset(3, 5),
				TextScaled = true, MaxTextSize = 13, TextColor3 = Theme.color.textDim, Parent = cell })
			local mwell = Widgets.inset({
				Size = UDim2.new(1, -22, 0, 46), Position = UDim2.fromOffset(11, 23), Parent = cell,
			})
			if not Thumb.make(mwell, s.biome, s.slot, s.kind or "plant", { small = true }) then
				Widgets.label({
					Text = BIOME_GLYPH[s.biome] or "🌱", Size = UDim2.fromScale(1, 1),
					Font = Theme.fontIcon, TextScaled = true, MaxTextSize = 34,
					Shadow = false, Parent = mwell,
				})
			end
			local mopen = isKnown(s.kind)
			Widgets.label({ Text = mopen and s.label or "???",
				Size = UDim2.new(1, -6, 0, 20), Position = UDim2.fromOffset(3, 73),
				TextScaled = true, MaxTextSize = 16, Parent = cell })
			Widgets.label({ Text = ("$%s/s"):format(Seeds.rate(s.income or 0)),
				Size = UDim2.new(1, -6, 0, 18), Position = UDim2.fromOffset(3, 94),
				TextScaled = true, MaxTextSize = 15, TextColor3 = Theme.color.money, Parent = cell })
			local price = Widgets.card({
				Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 118),
				BackgroundColor3 = Theme.color.panelDeep, Outline = 3, Parent = cell,
			}, { Widgets.edge(2) })
			Widgets.label({ Text = "$ " .. money(s.sell), Size = UDim2.fromScale(1, 1),
				TextScaled = true, MaxTextSize = 18, TextColor3 = Theme.color.money, Parent = price })

			-- Прозрачная кнопка во всю карточку: Widgets.card отдаёт Frame,
			-- а нажимать надо всю плитку, а не отдельный уголок.
			local uid = s.uid
			-- Номер на самой ячейке: по нему её видно в Explorer, и проверка
			-- продажи не требует разбирать подписи глазами.
			cell:SetAttribute("Uid", uid)
			local hit = create("TextButton", {
				Name = "Hit", Text = "", Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 3, Parent = cell,
			})
			hit.Activated:Connect(function()
				picked[uid] = not picked[uid] or nil
				rebuild()
			end)
			table.insert(cells, cell)
		end

		empty.Visible = #items == 0
		empty.Text = tab == "plant"
			and "Storage is empty.\nHarvest something from your garden."
			or "No seeds in your backpack.\nGo dig one up in the corridor."
		totalLbl.Text = "$ " .. money(total)

		if sellBtn then sellBtn:Destroy() end
		sellBtn = Widgets.button({
			Text = total > 0 and "SELL" or "PICK SOME", Enabled = total > 0,
			Size = UDim2.fromScale(1, 1), MaxTextSize = 22,
			Accent = Theme.color.shop, Parent = sellHolder,
		})
		if total > 0 and sellBtn then
			sellBtn.Activated:Connect(function()
				if busy then return end
				busy = true
				local list_ = {}
				for uid in pairs(picked) do table.insert(list_, uid) end
				table.clear(picked)
				task.spawn(function()
					pcall(function() Net.fn("SellItems"):InvokeServer(list_) end)
					task.wait(0.25)
					busy = false
				end)
			end)
		end
	end

	pickAll.Activated:Connect(function()
		local items = rows(State.get())
		-- Второе нажатие снимает выбор: иначе снять его можно только
		-- по одной карточке, а их бывает полсотни.
		local anyOff = false
		for i, s in ipairs(items) do
			if i <= 48 and not picked[s.uid] then anyOff = true break end
		end
		table.clear(picked)
		if anyOff then
			for i, s in ipairs(items) do
				if i > 48 then break end
				picked[s.uid] = true
			end
		end
		rebuild()
	end)

	local function hide() root.Visible = false end
	local function show()
		table.clear(picked)
		root.Visible = true
		rebuild()
	end
	close.Activated:Connect(hide)
	State.changed:Connect(function() if root.Visible then rebuild() end end)
	rebuild()
	return root, show, hide
end

return Panels
