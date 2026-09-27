--!nonstrict
-- СВОЙ ХОТБАР И БЫСТРЫЙ РЮКЗАК вместо штатной нижней панели Roblox.
--
-- ЗАЧЕМ. Штатный хотбар показывает только Tool.Name — гир там читался
-- подписью «Slow Ray 7s» вместо картинки, слоты были голыми серыми
-- квадратами, а «~» открывал роблоксовский инвентарь, который про наши
-- панели ничего не знает. Владелец: «гиры снизу картинками, а не
-- названиями; переключать их снизу; рюкзак на ё, куда перетянуть слоты,
-- чтобы они не занимали циферки; и оформить слоты, контур покрасивее».
-- Штатная панель выключается (SetCoreGuiEnabled Backpack), и вместе с ней
-- освобождаются цифры 1…0 и «`» — раньше их держал BindCoreAction.
--
-- ЧТО ЗДЕСЬ. Десять слотов у нижнего края: кирпичик с огранкой, номер
-- в уголке, в гнезде — НАСТОЯЩАЯ модель (семечко, растение или сама вещь
-- гира во вьюпорте), у гира поверх — тень отката с секундами и счётчик
-- зарядов ловушки. Взятое в руки — приподнято и обведено золотом.
-- «`» (и кнопка с рюкзаком слева на телефоне) открывает над хотбаром
-- сетку всего, что лежит в панелях (семечки и растения со stored=true).
-- Перетаскивание: слот ↔ слот — поменять местами; слот → сетка — убрать
-- в панель (StowItem); сетка → слот — экипировать (EquipItem) ровно в этот
-- слот; тап по слоту — взять в руки / убрать из рук; тап по карточке
-- сетки — экипировать в первый свободный.
--
-- ЧТО ЗДЕСЬ НЕ РЕШАЕТСЯ. Кто в слотах, а кто в панели, по-прежнему знает
-- только сервер (Items.sync: Tool есть — в слотах, нет — в панели). Хотбар
-- лишь показывает Tool-ы из Backpack и персонажа, а ПОРЯДОК слотов —
-- клиентский, на сессию: гир вперёд, потом предметы по номеру; перенос
-- переставляет ключи в этом списке. Экипировать в руки клиент вправе сам:
-- Humanoid:EquipTool с клиента реплицируется, так и работает штатная
-- панель. Порядок переживает смерть (ключи те же), но не перезаход.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local ShopList = require(ReplicatedStorage.Shared.Shops)
local GearModels = require(ReplicatedStorage.Shared.GearModels)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Config = require(ReplicatedStorage.Shared.Config)
local Audio = require(ReplicatedStorage.Shared.Audio)
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local Juice = require(script.Parent.Juice)
local Thumb = require(script.Parent.Thumb)
local State = require(script.Parent.State)
local Responsive = require(script.Parent.Responsive)

local Hotbar = {}

local player = Players.LocalPlayer
local create = Widgets.create

local N = 10
local SLOT, GAP = 60, 6
-- Полупрозрачность хотбара (владелец: «меню снизу полупрозрачное»):
-- на неё гасятся плита слота, огранка, гнездо и сама миниатюра.
local ALPHA = 0            -- слоты теперь непрозрачные (27 сентября 2026)
local LIFT = 8                       -- на сколько приподнят взятый в руки
local GOLD = Color3.fromRGB(255, 208, 72)
local DRAG_START = 10                -- пикселей до начала переноса
local GRID_COLS, GRID_ROWS = 8, 4
local CELL, CELL_H, CELL_GAP = 72, 96, 6   -- карточка: модель сверху, три строки подписи снизу
local CAPTION = 37                          -- высота подписи в карточке: имя, редкость и размер, мутация
local TABS_W = 68                   -- колонка закладок слева от сетки
local TAB = 48                      -- плитка закладки, над ней подпись
local HEAD = 40                     -- строка заголовка панели
-- ПАНЕЛЬ ПРОЗРАЧНАЯ (владелец, сентябрь 2026, по скрину чужой игры:
-- «открывается на ё, прозрачный, той же кнопкой закрывается»): тёмная
-- пелена поверх мира, сквозь неё видно огород, ни плиты, ни студов,
-- ни цветной шапки. Карточки — такие же полупрозрачные плашки
-- с именем и размером норы под моделью, как «Whale Shark (2,046Kg)»
-- на референсе.
local PANEL_ALPHA = 0.42
local CELL_ALPHA = 0.35
-- Закладки сетки: только семечки, только растения, только гир. Владелец:
-- «слева иконки, где переключиться между семечками, растениями и гирами,
-- и чтобы отображало только эти варианты».
-- Закладки семечек и растений показывают НАСТОЯЩИЕ МОДЕЛИ (семечко
-- яблони и яблоню, `thumb`), не иконки: росток и лист из набора были обе
-- зелёные и друг от друга не отличались (владелец: «смайлики не хорошо
-- подобраны, надо подобрать семечку и растение»). Гир — по-прежнему бита.
local TABS = {
	-- 27 сентября 2026: снова иконки, но СВОИ в стиле пака (семечко
	-- с ростком — tools/ui-art.py, лист — из пака); снимки моделей
	-- владелец счёл «не под стиль остальных картинок»
	{ id = "seed", glyph = "seedling", label = "Seeds", accent = Theme.color.growing },
	{ id = "plant", glyph = "leaf", label = "Plants", accent = Theme.color.money },
	{ id = "gear", glyph = "bat", accent = Theme.color.danger, label = "Gear" },
}

-- Ключ слота: гир по имени вещи, предмет по номеру. Один и тот же ключ
-- у Tool-а до смерти и после — порядок переживает респавн.
local function keyOf(tool: Tool): string?
	local gear = tool:GetAttribute("Gear")
	if gear then return "g:" .. tostring(gear) end
	local uid = tool:GetAttribute("Uid")
	if uid then return "i:" .. tostring(uid) end
	return nil
end

-- Все Tool-ы игрока: в рюкзаке движка и в руках.
local function tools(): { [string]: Tool }
	local out = {}
	local bag = player:FindFirstChildOfClass("Backpack")
	local ch = player.Character
	for _, holder in ipairs({ bag, ch }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") then
					local k = keyOf(t)
					if k then out[k] = t end
				end
			end
		end
	end
	return out
end

local function rankOf(key: string): number
	if key == "g:bat" then return 0 end
	if key:sub(1, 2) == "g:" then return 1 end
	return 2
end

----------------------------------------------------------------
-- Миниатюры
----------------------------------------------------------------
-- Вещь гира во вьюпорте: клон её деталей (без невидимой ручки), камера
-- по коробке, как у растений в Thumb. Дюжина деталей — дешевле картинки.
local function gearThumb(parent: Instance, tool: Tool): ViewportFrame?
	-- снаряд: деталей в Tool нет, картинка — шаблон из LiftMeshes
	if tool:GetAttribute("Gear") == "lift" then
		local dir = ReplicatedStorage:FindFirstChild("LiftMeshes")
		local tpl = dir and dir:FindFirstChild(tool:GetAttribute("LiftKey") or "")
		if not tpl then return nil end
		local m = tpl:Clone()
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("PointLight") or d:IsA("Trail") then d:Destroy() end
		end
		return Thumb.fromModel(parent, m, { spin = false })
	end
	local model = Instance.new("Model")
	local n = 0
	for _, p in ipairs(tool:GetChildren()) do
		if p:IsA("BasePart") and p.Transparency < 0.99 then
			local c = p:Clone()
			for _, d in ipairs(c:GetChildren()) do
				if not (d:IsA("SpecialMesh") or d:IsA("Decal") or d:IsA("Texture")) then d:Destroy() end
			end
			c.Anchored = true
			c.Parent = model
			n += 1
		end
	end
	if n == 0 then model:Destroy(); return nil end
	-- Кадр в Thumb не берёт детали мельче полутора студов (мошкара крон),
	-- а вещь гира вся из таких: увеличиваем клон вчетверо, вьюпорту всё равно.
	model:ScaleTo(4)
	return Thumb.fromModel(parent, model, { spin = false })
end

local function itemThumb(parent: Instance, tool: Tool): boolean
	local biome, slot = tool:GetAttribute("Biome"), tool:GetAttribute("Slot")
	local kind = tool:GetAttribute("Kind") or "seed"
	if not (biome and slot) then return false end
	return Thumb.make(parent, biome, slot, kind, { small = true }) ~= nil
end

----------------------------------------------------------------
-- Слот
----------------------------------------------------------------
-- Слот под PS99 (27 сентября 2026; владелец: «слоты снизу не нравятся —
-- поменяй»): светлая плитка с объёмом (градиент сверху вниз и тёмная
-- полоса понизу, как у кнопок), толстая тёмная обводка, крупное
-- скругление, номер — круглый жёлтый значок на углу, как счётчики PS99.
-- Под курсором слот чуть подрастает.
local function makeSlot(parent: Instance, index: number)
	local x = (index - 1) * (SLOT + GAP)
	local root = Widgets.card({
		Name = "Slot" .. index, Size = UDim2.fromOffset(SLOT, SLOT), Radius = 14,
		Position = UDim2.fromOffset(x, LIFT), BackgroundColor3 = Color3.fromRGB(255, 255, 255), Outline = 3.5,
		Parent = parent,
	}, {
		create("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
				ColorSequenceKeypoint.new(0.8, Color3.fromRGB(214, 226, 255)),
				ColorSequenceKeypoint.new(0.81, Color3.fromRGB(170, 186, 230)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 186, 230)),
			}),
		}),
	})
	local well = Widgets.inset({
		Name = "Well", Size = UDim2.new(1, -10, 1, -14), Position = UDim2.fromOffset(5, 4), Parent = root,
	})
	well.ClipsDescendants = true
	-- Номер: круглый жёлтый значок, налезающий на левый верхний угол
	local chip = create("Frame", {
		Name = "Chip", Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(-7, -7),
		BackgroundColor3 = Color3.fromRGB(255, 196, 46), BorderSizePixel = 0,
		ZIndex = 7, Parent = root,
	}, { Widgets.corner(Widgets.PILL), Widgets.outline(2.5) })
	Widgets.label({
		Name = "Num", Text = index == 10 and "0" or tostring(index), Size = UDim2.fromScale(1, 1),
		TextScaled = true, MaxTextSize = 14, TextColor3 = Theme.color.onColor,
		ZIndex = 8, Parent = chip,
	})
	-- Тень отката: тёмная плёнка снизу вверх и секунды.
	local veil = create("Frame", {
		Name = "Veil", Size = UDim2.fromScale(1, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Theme.color.ink, BackgroundTransparency = 0.45, BorderSizePixel = 0,
		Visible = false, ZIndex = 2, Parent = well,
	})
	local cool = Widgets.label({
		Name = "Cool", Text = "", Size = UDim2.new(1, -4, 0, 18), Position = UDim2.new(0, 2, 1, -19),
		TextScaled = true, MaxTextSize = 15, TextColor3 = Theme.color.onColor, Visible = false,
		ZIndex = 5, Parent = root,
	})
	local badge = Widgets.label({
		Name = "Badge", Text = "", Size = UDim2.fromOffset(26, 14), Position = UDim2.new(1, -28, 0, 2),
		TextScaled = true, MaxTextSize = 12, TextColor3 = GOLD, Visible = false,
		ZIndex = 5, Parent = root,
	})
	-- Кнопка во весь слот: и тап, и начало переноса.
	local button = create("TextButton", {
		Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = 6, Parent = root,
	})
	-- наведение: слот подрастает (масштаб своим UIScale — позицию ведёт такт)
	local grow = Juice.scaleOf(root)
	button.MouseEnter:Connect(function() Juice.tween(grow, 0.16, { Scale = 1.08 }, Enum.EasingStyle.Back) end)
	button.MouseLeave:Connect(function() Juice.tween(grow, 0.14, { Scale = 1 }) end)
	return { root = root, well = well, chip = chip, veil = veil, cool = cool, badge = badge, button = button,
		key = nil, tool = nil, thumbKey = nil, x = x }
end

----------------------------------------------------------------
-- Каркас: док со слотами, кнопка рюкзака, панель с сеткой. Чистый
-- интерфейс без поведения — им же пользуется Hotbar.preview в Edit.
----------------------------------------------------------------
local function buildDock(gui: ScreenGui)
	local touch = UserInputService.TouchEnabled
	local width = N * (SLOT + GAP) - GAP
	local dock = create("Frame", {
		Name = "Hotbar", Size = UDim2.fromOffset(width, SLOT + LIFT),
		Position = UDim2.new(0.5, 0, 1, touch and -20 or -10), AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1, ZIndex = 9, Parent = gui,
	})
	Responsive.attach(dock)

	local slots = {}
	for i = 1, N do slots[i] = makeSlot(dock, i) end

	-- Кнопка рюкзака слева от слотов — для тача, где «`» нет.
	local bagBtn = Widgets.card({
		Name = "Bag", Size = UDim2.fromOffset(SLOT * 0.7, SLOT * 0.7),
		Position = UDim2.fromOffset(-(SLOT * 0.7 + 10), LIFT + SLOT * 0.3),
		BackgroundColor3 = Theme.color.storage, Outline = 3, Parent = dock,
	}, { Widgets.edge(2), Widgets.sheen(0.34), Widgets.bevel(5) })
	Widgets.inset({ Glyph = "bag", Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), Parent = bagBtn })
	local bagHit = create("TextButton", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 6, Parent = bagBtn,
	})

	-- Сетка рюкзака над хотбаром: прозрачная пелена, строка заголовка
	-- (закладка, подсказка, счётчик слотов, CLEAR SLOTS), слева столбик
	-- закладок с подписями, справа сетка карточек.
	-- + поля сетки (5 слева, 10 справа под полосу, 5 сверху, 6 снизу)
	local gridW = GRID_COLS * (CELL + CELL_GAP) - CELL_GAP + 24 + TABS_W + 15
	local gridH = GRID_ROWS * (CELL_H + CELL_GAP) - CELL_GAP + 24 + HEAD + 11
	local panel = Widgets.card({
		Name = "Quick", Size = UDim2.fromOffset(gridW, gridH),
		Position = UDim2.new(0.5, 0, 0, -12), AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = Theme.color.panelDeep, BackgroundTransparency = PANEL_ALPHA,
		Outline = 2.5, Visible = false, ZIndex = 9, Parent = dock,
	})
	local pStroke = panel:FindFirstChildOfClass("UIStroke")
	if pStroke then pStroke.Transparency = 0.35 end
	-- фон как у окон книги (27 сентября 2026; владелец: «рюкзак снизу —
	-- так же, чтобы подходил к основной менюшке»): светлая плита, книзу
	-- в цвет рюкзака, и узор искрами поверх
	panel.BackgroundColor3 = Theme.color.sheet
	panel.BackgroundTransparency = 0.04
	create("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Theme.color.sheet, Theme.tone.bag:Lerp(Theme.color.sheetLow, 0.72)),
		Parent = panel,
	})
	create("ImageLabel", {
		Name = "Pattern", Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2),
		BackgroundTransparency = 1, Image = "rbxassetid://95280571082509", ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(96, 96), ImageColor3 = Theme.tone.bag, ImageTransparency = 0.6,
		ZIndex = 9, Parent = panel,
	}, { Widgets.corner(Theme.corner) })
	local header = create("Frame", {
		Name = "Header", Size = UDim2.new(1, -24, 0, HEAD), Position = UDim2.fromOffset(12, 0),
		BackgroundTransparency = 1, ZIndex = 10, Parent = panel,
	})
	Widgets.inset({ Glyph = "bag", Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(0, 6), ZIndex = 11, Parent = header })
	local title = Widgets.label({
		Name = "Title", Text = "SEEDS", Size = UDim2.fromOffset(110, HEAD), Position = UDim2.fromOffset(36, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 20,
		TextColor3 = Theme.color.onColor, ZIndex = 11, Parent = header,
	})
	-- Строка заголовка справа налево: CLEAR SLOTS, счётчик слотов, SORT,
	-- EQUIP BEST (только у растений); подсказке по наведению остаётся
	-- полоска между заголовком и кнопками.
	local hint = Widgets.label({
		Name = "Hint", Text = "", Size = UDim2.new(1, -566, 0, HEAD), Position = UDim2.fromOffset(150, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 13, RichText = true,
		TextColor3 = Theme.color.onColor, ZIndex = 11, Parent = header,
	})
	local counter = Widgets.label({
		Name = "Count", Text = "", Size = UDim2.fromOffset(68, HEAD), Position = UDim2.new(1, -184, 0, 0),
		TextScaled = true, MaxTextSize = 15, TextColor3 = Theme.color.onColor, ZIndex = 11, Parent = header,
	})
	local clearBtn = Widgets.button({
		Name = "Clear", Text = "CLEAR SLOTS", Size = UDim2.fromOffset(110, 26),
		Position = UDim2.new(1, -110, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), MaxTextSize = 12,
		Accent = Theme.color.danger, ZIndex = 11, Parent = header,
	})
	-- СОРТИРОВКА (17 сентября 2026; владелец по скрину: «безобразно
	-- раскиданы — кнопка сортировать сверху, где CLEAR SLOTS: по самым
	-- дорогим и по самым новым»): одна кнопка, по кругу NEWEST → VALUE →
	-- RAREST, те же правила, что у книги GARDEN.
	local sortBtn = Widgets.button({
		Name = "Sort", Text = "SORT: NEWEST", Size = UDim2.fromOffset(106, 26),
		Position = UDim2.new(1, -296, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), MaxTextSize = 12,
		Accent = Theme.color.index, ZIndex = 11, Parent = header,
	})
	local bestBtn = Widgets.button({
		Name = "Best", Text = "EQUIP BEST", Size = UDim2.fromOffset(106, 26),
		Position = UDim2.new(1, -408, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), MaxTextSize = 12,
		Accent = Theme.color.growing, ZIndex = 11, Visible = false, Parent = header,
	})
	-- Закладки: столбик плиток слева, подпись над каждой, активная —
	-- цветом своей закладки (как Pets / Eggs / Gear на референсе)
	local tabs = {}
	local tabStep = TAB + 18 + 8
	for i, t in ipairs(TABS) do
		local y = HEAD + 6 + (i - 1) * tabStep
		Widgets.label({
			Name = "TabLabel_" .. t.id, Text = t.label, Size = UDim2.fromOffset(TABS_W - 8, 16), Position = UDim2.fromOffset(4, y),
			TextScaled = true, MaxTextSize = 13, TextColor3 = Theme.color.onColor, ZIndex = 10, Parent = panel,
		})
		local b = Widgets.card({
			Name = "Tab_" .. t.id, Size = UDim2.fromOffset(TAB, TAB),
			Position = UDim2.fromOffset(12 + (TABS_W - 24 - TAB) / 2, y + 18),
			BackgroundColor3 = Theme.color.panelDeep, BackgroundTransparency = CELL_ALPHA, Outline = 2.5, ZIndex = 10, Parent = panel,
		})
		local well = Widgets.inset({ Glyph = t.thumb and "" or t.glyph, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), ZIndex = 10, Parent = b })
		if t.thumb and not Thumb.make(well, t.thumb.biome, t.thumb.slot, t.thumb.kind, { small = true, zIndex = 11 }) then
			local g = well:FindFirstChildWhichIsA("TextLabel")
			if g then g.Text = t.glyph end
		end
		local hit = create("TextButton", {
			Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 13, Parent = b,
		})
		tabs[i] = { root = b, hit = hit, spec = t }
	end
	local grid = create("ScrollingFrame", {
		Name = "Grid", Size = UDim2.new(1, -(24 + TABS_W), 1, -(HEAD + 12)), Position = UDim2.fromOffset(12 + TABS_W, HEAD + 6),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6,
		ScrollBarImageColor3 = Theme.color.studLine, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 10, Parent = panel,
	}, {
		create("UIGridLayout", {
			CellSize = UDim2.fromOffset(CELL, CELL_H), CellPadding = UDim2.fromOffset(CELL_GAP, CELL_GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		-- поля: обводка карточек лежит снаружи их рамки, и у левого
		-- и верхнего края сетки её срезало (владелец по кадру рюкзака)
		create("UIPadding", {
			PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 10),
		}),
	})
	local emptyLabel = Widgets.label({
		Name = "Empty", Text = "",
		Size = UDim2.new(1, -(40 + TABS_W), 0, 60), Position = UDim2.fromOffset(20 + TABS_W, HEAD + 50),
		TextScaled = true, MaxTextSize = 16, TextColor3 = Theme.color.textDim, ZIndex = 10, Parent = panel,
	})
	return {
		dock = dock, slots = slots, bagBtn = bagBtn, bagHit = bagHit, panel = panel, header = header, title = title,
		hint = hint, counter = counter, clearBtn = clearBtn, sortBtn = sortBtn, bestBtn = bestBtn,
		grid = grid, emptyLabel = emptyLabel, tabs = tabs,
	}
end

-- Карточка сетки: гнездо с моделью и точка мутации. Возвращает ячейку и её кнопку.
-- Гир, убранный в рюкзак, Tool-а не имеет: модель для миниатюры строится
-- на месте тем же GearModels по шаблону из ReplicatedStorage.GearMeshes.
local function stowedGearThumb(parent: Instance, id: string, level: number?): boolean
	local build = GearModels[id]
	if not build then return false end
	local tool = Instance.new("Tool")
	local ok = pcall(build, tool, level)
	local vp = ok and gearThumb(parent, tool) or nil
	tool:Destroy()
	return vp ~= nil
end

-- Подпись карточки — три строки: имя (семечко — «??? · Jungle», локация
-- породу не выдаёт), редкость цветом редкости и размер норы, откуда оно
-- выкопано, — наш аналог «(2,046Kg)» с референса, — и мутация своим
-- цветом (владелец, 15 сентября 2026: «писать редкость, не только цвет»,
-- «в семечках показывать локацию»). У гира — имя вещи.
local function caption(s): (string, string, Color3, string, Color3)
	if s.gear then
		local spec = ShopList.gearSpec(s.gear)
		local name = spec and spec.name or (s.gear == "bat" and ("Bat +" .. tostring(s.level or 0)))
			or (s.gear == "lift" and "Lift") or tostring(s.gear)
		return name, "", Theme.color.textDim, "", Theme.color.textDim
	end
	local name
	if s.kind ~= "seed" then
		name = s.label or "Plant"
	else
		local zone = Config.zones[s.biome] and Config.zones[s.biome].title or "?"
		name = "??? · " .. zone
	end
	local mut = (s.mutation and s.mutation ~= "none") and Seeds.mutation(s.mutation) or nil
	local sz = Config.spotSizes[s.size or 1]
	local rare = s.rarity or ""
	local sub = rare .. (sz and (" (" .. sz.label .. ")") or "")
	-- выкопанное с грядки семечко несёт остаток срока (Garden.uproot)
	if s.left and s.left > 0 then sub = sub .. (" · %ds left"):format(s.left) end
	return name, sub, Theme.rarityInk[rare] or Theme.color.textDim, mut and mut.label or "", mut and mut.color or Theme.color.textDim
end

local function makeCell(grid: Instance, i: number, s): (Frame, TextButton)
	local cell = Widgets.card({
		Name = "Cell", LayoutOrder = i, BackgroundColor3 = Theme.color.panelDeep, BackgroundTransparency = CELL_ALPHA,
		Outline = 2, ZIndex = 10, Parent = grid,
	})
	local well = Widgets.inset({ Size = UDim2.new(1, -8, 0, CELL_H - CAPTION - 6), Position = UDim2.fromOffset(4, 4), ZIndex = 10, Parent = cell })
	well.ClipsDescendants = true
	local name, sub, subColor, mutText, mutColor = caption(s)
	Widgets.label({
		Name = "Caption", Text = name, Size = UDim2.new(1, -4, 0, 13), Position = UDim2.new(0, 2, 1, -CAPTION),
		TextScaled = true, MaxTextSize = 11, TextColor3 = Theme.color.onColor, ZIndex = 11, Parent = cell,
	})
	Widgets.label({
		Name = "Sub", Text = sub, Size = UDim2.new(1, -4, 0, 11), Position = UDim2.new(0, 2, 1, -24),
		TextScaled = true, MaxTextSize = 10, TextColor3 = subColor, ZIndex = 11, Parent = cell,
	})
	Widgets.label({
		Name = "Mut", Text = mutText, Size = UDim2.new(1, -4, 0, 11), Position = UDim2.new(0, 2, 1, -13),
		TextScaled = true, MaxTextSize = 10, TextColor3 = mutColor, ZIndex = 11, Parent = cell,
	})
	local drawn
	if s.gear then
		drawn = stowedGearThumb(well, s.gear, s.level)
		if not drawn then
			local icon = Icons.get(s.gear)
			if icon then
				create("ImageLabel", { Name = "Glyph", Image = icon.id, ImageColor3 = Theme.color.text, BackgroundTransparency = 1,
					ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), ZIndex = 11, Parent = well })
				drawn = true
			end
		end
	else
		drawn = Thumb.make(well, s.biome, s.slot, s.kind or "seed", { small = true }) ~= nil
	end
	if not drawn then
		Widgets.label({ Text = s.gear and "⚔" or (s.kind == "plant" and "🌿" or "🌱"), Size = UDim2.fromScale(1, 1),
			Font = Theme.fontIcon, TextScaled = true, MaxTextSize = 28, Shadow = false, ZIndex = 11, Parent = well })
	end
	local mut = (s.mutation and s.mutation ~= "none") and Seeds.mutation(s.mutation) or nil
	if mut then
		create("Frame", {
			Name = "Mut", Size = UDim2.fromOffset(10, 10), Position = UDim2.new(1, -13, 0, 3),
			BackgroundColor3 = mut.color, BorderSizePixel = 0, ZIndex = 12, Parent = cell,
		}, { Widgets.outline(1.5) })
	end
	local hit = create("TextButton", {
		Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = 13, Parent = cell,
	})
	cell:SetAttribute("Uid", s.uid)
	cell:SetAttribute("Kind", s.kind)
	cell:SetAttribute("Gear", s.gear)
	return cell, hit
end

----------------------------------------------------------------
function Hotbar.start(gui: ScreenGui)
	-- Штатную панель — прочь, вместе с её захватом цифр и «`».
	task.spawn(function()
		for _ = 1, 20 do
			local ok = pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
			if ok then return end
			task.wait(0.5)
		end
	end)

	local ui = buildDock(gui)
	local dock, slots, bagHit, panel = ui.dock, ui.slots, ui.bagHit, ui.panel
	local hint, counter, clearBtn, grid, emptyLabel = ui.hint, ui.counter, ui.clearBtn, ui.grid, ui.emptyLabel
	local tabs, title = ui.tabs, ui.title
	local sortBtn, bestBtn = ui.sortBtn, ui.bestBtn
	local tab = "seed"       -- активная закладка сетки
	clearBtn.Activated:Connect(function()
		task.spawn(function() pcall(function() Net.fn("StowItem"):InvokeServer("all") end) end)
	end)
	-- порядок карточек: новые сверху / дороже сверху / реже сверху
	local SORTS = { { id = "date", text = "SORT: NEWEST" }, { id = "value", text = "SORT: VALUE" }, { id = "rarity", text = "SORT: RAREST" } }
	local sortIdx = 1
	local RANK = { Legendary = 5, Epic = 4, Rare = 3, Uncommon = 2, Common = 1 }
	local function sortItems(list)
		local mode = SORTS[sortIdx].id
		if mode == "value" then
			table.sort(list, function(a, b)
				local ia, ib = a.income or a.sell or 0, b.income or b.sell or 0
				if ia ~= ib then return ia > ib end
				return (a.uid or 0) > (b.uid or 0)
			end)
		elseif mode == "rarity" then
			table.sort(list, function(a, b)
				local ra, rb = RANK[a.rarity] or 0, RANK[b.rarity] or 0
				if ra ~= rb then return ra > rb end
				local ma = (Seeds.mutation(a.mutation) or {}).mult or 1
				local mb = (Seeds.mutation(b.mutation) or {}).mult or 1
				if ma ~= mb then return ma > mb end
				return (a.uid or 0) > (b.uid or 0)
			end)
		else
			table.sort(list, function(a, b) return (a.uid or 0) > (b.uid or 0) end)
		end
	end
	local busyBest = false
	bestBtn.Activated:Connect(function()
		if busyBest then return end
		busyBest = true
		Audio.play("ui_click")
		task.spawn(function()
			pcall(function() Net.fn("EquipBest"):InvokeServer() end)
			task.wait(0.5)
			busyBest = false
		end)
	end)

	local beginDrag   -- объявлен ниже, сетка зовёт его из своих ячеек
	local function describe(s): string
		if s.gear then
			local spec = ShopList.gearSpec(s.gear)
			return spec and spec.name or (s.gear == "bat" and ("Bat +" .. tostring(s.level or 0)) or s.gear)
		end
		local open = s.kind ~= "seed"
		local name = open and s.label or "???"
		local mut = (s.mutation and s.mutation ~= "none") and Seeds.mutation(s.mutation) or nil
		local text = name
		if mut then text = text .. ('  <font color="#%s">%s</font>'):format(mut.color:ToHex(), mut.label) end
		return text
	end
	local EMPTY = {
		seed = "No seeds put away.\nDig one up in the corridor.",
		plant = "No plants put away.\nHarvest something in your garden.",
		gear = "All your gear is in your slots.\nDrag a slot here to put a thing away.",
	}

	-- СЕТКА ПЕРЕСТРАИВАЕТСЯ ПО РАЗНИЦЕ, а не целиком (владелец, сентябрь
	-- 2026: «когда перетаскиваю из слотов в инвентарь — подлагивает,
	-- и обратно перемещается»). Каждый перенос заканчивается слепком
	-- с сервера, и сетка сносила все карточки и строила заново — полсотни
	-- вьюпортов с моделями за раз, вот и рывок. Теперь карточка живёт,
	-- пока её предмет есть в списке; строятся только новые, сносятся
	-- только пропавшие. Ключ карточки — номер предмета или имя гира.
	local cells: { [string]: Frame } = {}
	local gridDirty = true
	local gridTab = nil
	local function cellKey(s): string
		return s.gear and ("g:" .. tostring(s.gear)) or ("i:" .. tostring(s.uid))
	end
	local function rebuildGrid()
		if gridTab ~= tab then
			for _, c in pairs(cells) do c:Destroy() end
			table.clear(cells)
			gridTab = tab
		end
		local snap = State.get()
		local list = {}
		if tab == "seed" then
			for _, s in ipairs(snap.backpack or {}) do if s.stored ~= false then table.insert(list, s) end end
			sortItems(list)
		elseif tab == "plant" then
			for _, s in ipairs(snap.storage or {}) do if s.stored ~= false then table.insert(list, s) end end
			sortItems(list)
		else
			local ids = {}
			for id in pairs(snap.gearStowed or {}) do table.insert(ids, id) end
			table.sort(ids, function(a, b) return rankOf("g:" .. a) < rankOf("g:" .. b) or (rankOf("g:" .. a) == rankOf("g:" .. b) and a < b) end)
			for _, id in ipairs(ids) do table.insert(list, { gear = id, level = snap.batLevel }) end
		end
		for _, t in ipairs(tabs) do
			local on = t.spec.id == tab
			t.root.BackgroundColor3 = on and t.spec.accent or Theme.color.panelDeep
			t.root.BackgroundTransparency = on and 0.08 or CELL_ALPHA
			local stroke = t.root:FindFirstChildOfClass("UIStroke")
			if stroke then stroke.Color = on and Theme.color.onColor or Theme.color.ink end
			if on then title.Text = t.spec.label:upper() end
		end
		counter.Text = ("%d / %d"):format(snap.hotbarUsed or 0, snap.hotbarMax or N)
		sortBtn.Text = SORTS[sortIdx].text
		sortBtn.Visible = tab ~= "gear"
		bestBtn.Visible = tab == "plant"
		emptyLabel.Visible = #list == 0
		emptyLabel.Text = EMPTY[tab] or ""
		local keep = {}
		for i, s in ipairs(list) do
			local key = cellKey(s)
			keep[key] = true
			local cell = cells[key]
			if cell and cell:GetAttribute("Mutation") ~= (s.mutation or "none") then
				cell:Destroy(); cell = nil
			end
			if not cell then
				local hit
				cell, hit = makeCell(grid, i, s)
				cell:SetAttribute("Mutation", s.mutation or "none")
				hit.MouseEnter:Connect(function() hint.Text = describe(s) end)
				hit.MouseLeave:Connect(function() if hint.Text == describe(s) then hint.Text = "" end end)
				hit.InputBegan:Connect(function(input)
					if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
					beginDrag({ from = "grid", uid = s.uid, kind = s.kind, gear = s.gear }, cell, Vector2.new(input.Position.X, input.Position.Y))
				end)
				cells[key] = cell
			end
			cell.LayoutOrder = i
		end
		for key, cell in pairs(cells) do
			if not keep[key] then cell:Destroy(); cells[key] = nil end
		end
		gridDirty = false
	end

	local function setPanel(on: boolean)
		panel.Visible = on
		if on then
			if gridDirty then rebuildGrid() end
			Audio.play("ui_open")
		end
	end
	State.changed:Connect(function()
		gridDirty = true
		if panel.Visible then rebuildGrid() end
	end)
	for _, t in ipairs(tabs) do
		t.hit.Activated:Connect(function()
			if tab ~= t.spec.id then
				tab = t.spec.id
				Audio.play("ui_click")
				rebuildGrid()
			end
		end)
	end
	sortBtn.Activated:Connect(function()
		sortIdx = sortIdx % #SORTS + 1
		Audio.play("ui_click")
		rebuildGrid()
	end)

	----------------------------------------------------------------
	-- Порядок и отрисовка слотов
	----------------------------------------------------------------
	local order: { string } = {}       -- индекс слота → ключ
	local pending: { [string]: number } = {}   -- ключ → куда положить, когда появится

	local function indexOf(key: string): number?
		for i = 1, N do if order[i] == key then return i end end
		return nil
	end
	local function firstFree(): number?
		for i = 1, N do if order[i] == nil then return i end end
		return nil
	end
	local function place(key: string)
		if indexOf(key) then return end
		local want = pending[key]
		pending[key] = nil
		if want and order[want] then
			-- слот занят: занявший едет в первый свободный
			local free = firstFree()
			if free then order[free] = order[want] else want = nil end
		end
		if not want then want = firstFree() end
		if want then order[want] = key end
	end

	local function paintSlot(s, tool: Tool?)
		local key = tool and keyOf(tool) or nil
		if s.thumbKey ~= key then
			for _, c in ipairs(s.well:GetChildren()) do
				if c:IsA("ViewportFrame") or c.Name == "Glyph" then c:Destroy() end
			end
			s.thumbKey = key
			if tool then
				local ok = false
				if tool:GetAttribute("Gear") then
					ok = gearThumb(s.well, tool) ~= nil
				else
					ok = itemThumb(s.well, tool)
				end
				if not ok then
					local icon = Icons.get(tool:GetAttribute("Gear"))
					if icon then
						create("ImageLabel", { Name = "Glyph", Image = icon.id, ImageColor3 = Theme.color.text,
							BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
							Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), ZIndex = 2, Parent = s.well })
					else
						Widgets.label({ Name = "Glyph", Text = tool:GetAttribute("Kind") == "plant" and "🌿" or "🌱",
							Size = UDim2.fromScale(1, 1), Font = Theme.fontIcon, TextScaled = true, MaxTextSize = 26,
							Shadow = false, ZIndex = 2, Parent = s.well })
					end
				end
			end
		end
		s.tool = tool
		s.key = key
		s.root.BackgroundColor3 = tool and Theme.color.panelLight or Theme.color.panel
		local vp = s.well:FindFirstChildOfClass("ViewportFrame")
		if vp then vp.ImageTransparency = ALPHA * 0.5 end
	end

	-- ПУСТЫЕ СЛОТЫ НЕ ПОКАЗЫВАЮТСЯ (владелец: «в седьмом, восьмом, девятом
	-- и нулевом ничего не лежит — пусть не отображаются»). Занятые сдвигаются
	-- влево вплотную, номера на чипах остаются своими, док ужимается
	-- до занятых, и панель с кнопкой рюкзака едут за ним.
	local function layout()
		local shown = 0
		for i = 1, N do
			local s = slots[i]
			if s.tool then
				s.x = shown * (SLOT + GAP)
				s.root.Position = UDim2.fromOffset(s.x, s.lifted and 0 or LIFT)
				s.root.Visible = true
				shown += 1
			else
				s.root.Visible = false
			end
		end
		local width = math.max(1, shown) * (SLOT + GAP) - GAP
		dock.Size = UDim2.fromOffset(width, SLOT + LIFT)
	end

	-- ХОТБАР НЕ НАЕЗЖАЕТ НА СЧЁТЧИКИ. По центру экрана он стоит, пока
	-- слева хватает места; на узком экране сдвигается вправо, чтобы не
	-- закрывать плиту скорости и денег (`Hotbar.avoid`).
	local avoid: GuiObject? = nil
	local function reposition()
		local cam = workspace.CurrentCamera
		local vw = cam and cam.ViewportSize.X or 1280
		local half = dock.AbsoluteSize.X / 2
		local cx = vw / 2
		if avoid and avoid.Visible then
			local minLeft = avoid.AbsolutePosition.X + avoid.AbsoluteSize.X + 14 + (SLOT * 0.7 + 10) * (dock.AbsoluteSize.X / math.max(1, dock.Size.X.Offset))
			cx = math.max(cx, minLeft + half)
		end
		dock.Position = UDim2.new(0, cx, 1, UserInputService.TouchEnabled and -20 or -10)
	end
	function Hotbar.avoid(frame: GuiObject)
		avoid = frame
		reposition()
	end
	dock:GetPropertyChangedSignal("AbsoluteSize"):Connect(reposition)
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(reposition)
	end

	local held: Tool? = nil
	local function refresh()
		local have = tools()
		-- пропавшие — вон из порядка
		for i = 1, N do
			local k = order[i]
			if k and not have[k] then order[i] = nil end
		end
		-- новые — по рангу: бита, гир, предметы по номеру
		local fresh = {}
		for k in pairs(have) do if not indexOf(k) then table.insert(fresh, k) end end
		table.sort(fresh, function(a, b)
			local ra, rb = rankOf(a), rankOf(b)
			if ra ~= rb then return ra < rb end
			return a < b
		end)
		for _, k in ipairs(fresh) do place(k) end
		local ch = player.Character
		held = ch and ch:FindFirstChildOfClass("Tool") or nil
		for i = 1, N do
			local s = slots[i]
			local tool = order[i] and have[order[i]] or nil
			paintSlot(s, tool)
		end
		layout()
		-- отладке: порядок ключей одной строкой
		local keys = {}
		for i = 1, N do keys[i] = order[i] or "-" end
		dock:SetAttribute("Order", table.concat(keys, ","))
	end

	-- Кадровый такт: подсветка взятого, откаты, заряды.
	local function tick()
		local now = workspace:GetServerTimeNow()
		for i = 1, N do
			local s = slots[i]
			local tool = s.tool
			local inHand = tool ~= nil and tool.Parent == player.Character
			if s.lifted ~= inHand then
				s.lifted = inHand
				TweenService:Create(s.root, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Position = UDim2.fromOffset(s.x, inHand and 0 or LIFT) }):Play()
			end
			local stroke = s.root:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = inHand and GOLD or Theme.color.ink
				stroke.Thickness = inHand and 4.5 or 3.5
			end
			if tool and tool:GetAttribute("Gear") then
				local id = tool:GetAttribute("Gear")
				local spec = ShopList.gearSpec(id)
				local left = (tool:GetAttribute("ReadyAt") or 0) - now
				if left > 0 then
					local total = spec and spec.cooldown or (id == "bat" and 1.2 or 10)
					s.veil.Visible = true
					s.veil.Size = UDim2.fromScale(1, math.clamp(left / math.max(total, 0.1), 0, 1))
					s.cool.Visible = true
					s.cool.Text = ("%ds"):format(math.ceil(left))
				else
					s.veil.Visible = false
					s.cool.Visible = false
				end
				if id == "trap" then
					s.badge.Visible = true
					s.badge.Text = "x" .. tostring(tool:GetAttribute("Charges") or 0)
				elseif id == "bat" then
					local lvl = tool:GetAttribute("Level") or 0
					s.badge.Visible = lvl > 0
					s.badge.Text = "+" .. tostring(lvl)
				else
					s.badge.Visible = false
				end
			else
				s.veil.Visible = false
				s.cool.Visible = false
				s.badge.Visible = false
			end
		end
	end

	----------------------------------------------------------------
	-- Действия
	----------------------------------------------------------------
	local function humanoid(): Humanoid?
		local ch = player.Character
		return ch and ch:FindFirstChildWhichIsA("Humanoid") or nil
	end
	local function toggleSlot(i: number)
		local s = slots[i]
		local tool = s.tool
		local hum = humanoid()
		if not (tool and hum) then return end
		if tool.Parent == player.Character then
			hum:UnequipTools()
		else
			hum:EquipTool(tool)
		end
		Audio.play("ui_click")
	end
	-- Запросы к серверу — ОЧЕРЕДЬЮ, а не «занято — выбросить». Пока
	-- сервер отвечал на первый перенос, второй молча терялся, и предмет
	-- возвращался в слот — второй симптом того же «подлагивает».
	local queue = {}
	local pumping = false
	local function ask(remote: string, arg, extra)
		table.insert(queue, { remote, arg, extra })
		if pumping then return end
		pumping = true
		task.spawn(function()
			while #queue > 0 do
				local q = table.remove(queue, 1)
				pcall(function() Net.fn(q[1]):InvokeServer(q[2], q[3]) end)
			end
			pumping = false
		end)
	end

	----------------------------------------------------------------
	-- Перенос
	----------------------------------------------------------------
	local drag = nil      -- { from = "slot"|"grid", index?, uid?, kind?, key?, ghost, start: Vector2 }
	local ghostHolder = create("Frame", {
		Name = "Ghost", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 50, Parent = gui,
	})

	local function inside(obj: GuiObject, p: Vector2): boolean
		local a, sz = obj.AbsolutePosition, obj.AbsoluteSize
		return p.X >= a.X and p.X <= a.X + sz.X and p.Y >= a.Y and p.Y <= a.Y + sz.Y
	end
	local function slotAt(p: Vector2): number?
		for i = 1, N do if slots[i].root.Visible and inside(slots[i].root, p) then return i end end
		return nil
	end
	-- Бросили на док мимо видимого слота (пустые спрятаны) — в первый
	-- свободный. ДОК УЖИМАЕТСЯ ПОД ВИДИМЫЕ СЛОТЫ, поэтому «мимо» считается
	-- по полной ширине ряда в десять слотов, а не по коробке дока: с двумя
	-- занятыми слотами бросок на место третьего падал в никуда (владелец,
	-- 15 сентября 2026: «перетянуть в нижние слоты не получается, только
	-- нажатием»; проверено автоматикой мыши — призрак был, вещь не ложилась).
	local function slotOrFree(p: Vector2): number?
		local i = slotAt(p)
		if i then return i end
		local a, sz = dock.AbsolutePosition, dock.AbsoluteSize
		local scale = sz.Y / (SLOT + LIFT)
		local fullW = (N * (SLOT + GAP) - GAP) * scale
		if p.Y >= a.Y - 12 * scale and p.Y <= a.Y + sz.Y + 12 * scale and p.X >= a.X - 12 * scale and p.X <= a.X + fullW + 12 * scale then
			return firstFree()
		end
		return nil
	end
	local function makeGhost(source: Frame): Frame
		local g = Widgets.card({
			Size = UDim2.fromOffset(SLOT, SLOT), BackgroundColor3 = Theme.color.panelLight,
			BackgroundTransparency = 0.15, Outline = 3, ZIndex = 51, Parent = ghostHolder,
		}, { Widgets.edge(2), Widgets.sheen(0.34) })
		local well = source:FindFirstChild("Well")
		local vp = well and (well:FindFirstChildOfClass("ViewportFrame") or well:FindFirstChild("Glyph"))
		if vp then
			local c = vp:Clone()
			c.Size = UDim2.new(1, -12, 1, -12)
			c.Position = UDim2.fromOffset(6, 6)
			c.ZIndex = 52
			c.Parent = g
		end
		return g
	end

	beginDrag = function(spec, source: Frame, at: Vector2)
		drag = spec
		drag.armed = at
		drag.source = source
	end
	-- ПЕРЕНОС ИЗ КНИГИ (владелец, 15 сентября 2026: «из бэкпака семечко
	-- в нижний слот только нажатием — пусть и перетягиванием тоже»):
	-- карточка панели Seeds/Plants зовёт это на нажатии; бросок на слот —
	-- EquipItem ровно в него, тап без движения ничего не делает (у карточки
	-- свои кнопки).
	Hotbar.dragFrom = function(uid: number, kind: string, source: Frame, at: Vector2)
		beginDrag({ from = "grid", uid = uid, kind = kind, noTap = true }, source, at)
	end
	local function startGhost()
		if drag.ghost then return end
		drag.ghost = makeGhost(drag.source)
		if drag.from == "slot" then slots[drag.index].root.BackgroundTransparency = 0.5 end
	end
	local function endDrag(p: Vector2)
		local d = drag
		drag = nil
		if not d then return end
		if d.from == "slot" then slots[d.index].root.BackgroundTransparency = 0 end
		if not d.ghost then
			-- тап без переноса
			if d.noTap then return end
			if d.from == "slot" then toggleSlot(d.index)
			elseif d.from == "grid" and d.gear then
				pending["g:" .. d.gear] = firstFree()
				ask("StowGear", d.gear, false)
			elseif d.from == "grid" then
				pending["i:" .. tostring(d.uid)] = firstFree()
				ask("EquipItem", d.uid)
			end
			return
		end
		d.ghost:Destroy()
		local target = slotOrFree(p)
		if d.from == "slot" then
			if target and target ~= d.index then
				order[d.index], order[target] = order[target], order[d.index]
				refresh()
				Audio.play("ui_click")
			elseif not target and panel.Visible and inside(panel, p) then
				if d.key and d.key:sub(1, 2) == "i:" then
					ask("StowItem", tonumber(d.key:sub(3)))
				elseif d.key and d.key:sub(1, 2) == "g:" then
					-- Гир тоже убирается в рюкзак (владелец: «перетягивать
					-- биты и лазеры точно так же, как растения»).
					ask("StowGear", d.key:sub(3), true)
				end
			end
		elseif d.from == "grid" then
			if target and d.gear then
				pending["g:" .. d.gear] = target
				ask("StowGear", d.gear, false)
			elseif target then
				pending["i:" .. tostring(d.uid)] = target
				ask("EquipItem", d.uid)
			end
		end
	end

	-- Слоты: кнопка ловит нажатие, движение и отпускание смотрит UIS.
	for i = 1, N do
		slots[i].button.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			if not slots[i].tool then return end
			beginDrag({ from = "slot", index = i, key = slots[i].key }, slots[i].root, Vector2.new(input.Position.X, input.Position.Y))
		end)
	end
	UserInputService.InputChanged:Connect(function(input)
		if not drag then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local p = Vector2.new(input.Position.X, input.Position.Y)
		if not drag.ghost and (p - drag.armed).Magnitude >= DRAG_START then startGhost() end
		if drag.ghost then
			drag.ghost.Position = UDim2.fromOffset(p.X - SLOT / 2, p.Y - SLOT / 2)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if not drag then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		endDrag(Vector2.new(input.Position.X, input.Position.Y))
	end)

	bagHit.Activated:Connect(function() setPanel(not panel.Visible) end)

	-- Цифры и «`». Штатная панель выключена, поэтому клавиши свободны.
	local NUM = {
		[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
		[Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8,
		[Enum.KeyCode.Nine] = 9, [Enum.KeyCode.Zero] = 10,
	}
	-- Не по gameProcessed, а по фокусу: штатный скрипт рюкзака и выключенный
	-- может пометить цифру «обработанной», а нам важно одно — не ловить
	-- цифры, которые игрок печатает в поле кода.
	-- «`» — и «ё»: та же клавиша на русской раскладке Windows, а на Mac
	-- в раскладке «Русская» ё сидит на другой физической клавише, и KeyCode
	-- там не Backquote. Поэтому смотрим не только код, но и символ клавиши
	-- в текущей раскладке (GetStringForKeyCode). Открывает и закрывает,
	-- как штатный рюкзак.
	-- Владелец на Mac: «открывается только мышкой». В раскладке «Русская»
	-- на Mac ё стоит на клавише BackSlash (левее Return), а «§/±» слева
	-- от единицы на ISO-клавиатуре приходит кодом World0 — обе клавиши
	-- тоже открывают рюкзак: ничем другим в игре они не заняты.
	local TILDE = { ["`"] = true, ["~"] = true, ["ё"] = true, ["Ё"] = true, ["§"] = true, ["±"] = true, ["]"] = true }
	local BAG_KEYS = { [Enum.KeyCode.Backquote] = true, [Enum.KeyCode.BackSlash] = true, [Enum.KeyCode.World0] = true }
	local function isBackquote(key: Enum.KeyCode): boolean
		if BAG_KEYS[key] then return true end
		local ok, str = pcall(function() return UserInputService:GetStringForKeyCode(key) end)
		return ok and type(str) == "string" and TILDE[str] == true
	end
	-- ЗАМЕРЕНО НА MAC ВЛАДЕЛЬЦА (раскладка «Русская»): и ё, и клавиша слева
	-- от единицы приходят кодом None с ПУСТОЙ строкой GetStringForKeyCode —
	-- Roblox эти клавиши в такой раскладке не знает вовсе, при том что
	-- буквы и цифры приходят своими кодами (W, A, One…). Значит
	-- «неизвестная клавиша» и есть ё: других таких на клавиатуре нет,
	-- и рюкзак открывается по ней.
	local function isBagKey(input: InputObject): boolean
		local name = input.KeyCode.Name
		return name == "None" or name == "Unknown" or isBackquote(input.KeyCode)
	end
	-- Проба клавиш (15 сентября 2026) показала: ё на Mac владельца приходит
	-- кодом None с пустой строкой раскладки, а F2 — своим кодом F2. Значит
	-- «неизвестная клавиша» открывает рюкзак только для ё, F2 сюда не
	-- попадает; проба снята.
	UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if UserInputService:GetFocusedTextBox() then return end
		local i = NUM[input.KeyCode]
		if i then toggleSlot(i); return end
		if isBagKey(input) then setPanel(not panel.Visible) end
	end)

	----------------------------------------------------------------
	-- Подписки
	----------------------------------------------------------------
	local function watchHolder(holder: Instance)
		holder.ChildAdded:Connect(function(c) if c:IsA("Tool") then task.defer(refresh) end end)
		holder.ChildRemoved:Connect(function(c) if c:IsA("Tool") then task.defer(refresh) end end)
	end
	local function hookBag()
		local bag = player:FindFirstChildOfClass("Backpack")
		if bag then watchHolder(bag) end
	end
	hookBag()
	player.ChildAdded:Connect(function(c) if c:IsA("Backpack") then watchHolder(c); task.defer(refresh) end end)
	local function hookChar(ch: Model)
		watchHolder(ch)
		task.defer(refresh)
	end
	if player.Character then hookChar(player.Character) end
	player.CharacterAdded:Connect(hookChar)

	refresh()
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(tick)
		if not ok then warn("[Hotbar] " .. tostring(err)) end
	end)
	-- Страховка: раз в полсекунды сверяемся со списком Tool-ов — атрибуты
	-- (Uid, Gear) могут прийти на кадр позже ChildAdded.
	task.spawn(function()
		while gui.Parent do
			pcall(refresh)
			task.wait(0.5)
		end
	end)

	Hotbar.toggle = function() setPanel(not panel.Visible) end
	return dock
end

----------------------------------------------------------------
-- Превью в Edit: screen_capture работает только там, а хотбар живёт
-- в игре. Строит каркас в StarterGui с образцами: гир из шаблонов места
-- через GearModels, семечки и растения из реестра. Убирать за собой
-- в том же заходе — StarterGui уезжает в игру и в место.
--   local H = require(game.StarterPlayer.StarterPlayerScripts.Client.UI.Hotbar); H.preview()
--   … снимок …  game.StarterGui.HotbarPreview:Destroy()
----------------------------------------------------------------
function Hotbar.preview(): ScreenGui
	local old = StarterGui:FindFirstChild("HotbarPreview")
	if old then old:Destroy() end
	local gui = create("ScreenGui", { Name = "HotbarPreview", IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = StarterGui })
	local ui = buildDock(gui)
	local GearModels = require(ReplicatedStorage.Shared.GearModels)
	local sample = {
		{ gear = "bat", level = 3 }, { gear = "ray" }, { gear = "taser" }, { gear = "grapple" }, { gear = "trap" },
		{ item = { biome = 1, slot = 1, kind = "seed" } }, { item = { biome = 5, slot = 8, kind = "plant" } },
		{ item = { biome = 3, slot = 4, kind = "seed" } }, { item = { biome = 7, slot = 7, kind = "plant" } },
	}
	for i, sp in ipairs(sample) do
		local slot = ui.slots[i]
		slot.root.BackgroundColor3 = Theme.color.panelLight
		if sp.gear then
			local tool = Instance.new("Tool")
			local build = GearModels[sp.gear]
			if build then build(tool, sp.level) end
			gearThumb(slot.well, tool)
			tool:Destroy()
			if sp.gear == "trap" then slot.badge.Visible = true; slot.badge.Text = "x3" end
			if sp.gear == "bat" then slot.badge.Visible = true; slot.badge.Text = "+3" end
			if sp.gear == "taser" then
				slot.veil.Visible = true; slot.veil.Size = UDim2.fromScale(1, 0.6)
				slot.cool.Visible = true; slot.cool.Text = "12s"
			end
		else
			Thumb.make(slot.well, sp.item.biome, sp.item.slot, sp.item.kind, { small = true })
		end
	end
	ui.slots[10].well.BackgroundTransparency = 0.35
	-- взятое в руки: второй слот приподнят и в золоте
	local s2 = ui.slots[2]
	s2.root.Position = UDim2.fromOffset(s2.x, 0)
	local stroke = s2.root:FindFirstChildOfClass("UIStroke")
	if stroke then stroke.Color = GOLD; stroke.Thickness = 3.5 end
	-- сетка с образцами
	ui.panel.Visible = true
	ui.tabs[1].root.BackgroundColor3 = TABS[1].accent
	ui.counter.Text = "9 / 10"
	ui.hint.Text = 'Sunflower  <font color="#2c303c">Shadow</font>'
	ui.emptyLabel.Visible = false
	local muts = { "none", "golden", "diamond", "plasma", "molten", "radioactive", "shadow" }
	for i = 1, 23 do
		local biome = ((i - 1) % 8) + 1
		local slotN = ((i * 3) % 8) + 1
		makeCell(ui.grid, i, { uid = i, biome = biome, slot = slotN, kind = (i % 3 == 0) and "plant" or "seed", mutation = muts[(i % 7) + 1] })
	end
	return gui
end

return Hotbar
