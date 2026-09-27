--!strict
-- Палитра и размеры всего HUD. Стиль «СТУДЫ» (сентябрь 2026, снят один
-- в один с чужой игры по трём скринам владельца — «попробуй точно всё
-- скопировать стиль этого меню… всё одного стиля, всё в этих студах»):
-- тёмные плиты в студах с чёрной обводкой, цветная глянцевая шапка
-- с крупным белым заголовком, красный крестик, объёмные кнопки с тёмной
-- полосой понизу, карточки товара — цветные плитки с лучами и студами,
-- весь текст белый с чёрной обводкой, цифры HUD прямо поверх мира без
-- плашек. Шрифт Fredoka One.
--
-- Мармелад (кремовые страницы, таблетки) — в git до этой правки,
-- и до него — первый студовый стиль.

local Theme = {}

Theme.font = Enum.Font.FredokaOne
Theme.fontIcon = Enum.Font.SourceSansBold

Theme.color = {
	ink        = Color3.fromRGB( 10,  10,  14),   -- обводка блоков и текста
	-- СВЕТЛЫЕ плиты под PS99 (27 сентября 2026; владелец: «более мультяшный
	-- дизайн, без студ-текстуры»); до этого 44,47,60 / 34,36,47 / 58,62,78
	panel      = Color3.fromRGB(226, 232, 248),   -- карточки в окне
	panelDeep  = Color3.fromRGB(198, 206, 230),   -- глубже: слот, дорожка полосы, погашенное
	panelLight = Color3.fromRGB(240, 244, 255),   -- светлее: строка, выбранное
	stud       = Color3.fromRGB(246, 248, 255),   -- плиты HUD
	sheet      = Color3.fromRGB(255, 255, 255),   -- окно: верх
	sheetLow   = Color3.fromRGB(226, 234, 255),   -- окно: низ
	studLine   = Color3.fromRGB( 70,  74,  92),
	well       = Color3.fromRGB(214, 220, 238),   -- поле ввода
	text       = Color3.fromRGB(255, 255, 255),
	textDim    = Color3.fromRGB(196, 200, 214),
	onColor    = Color3.fromRGB(255, 255, 255),
	tile       = Color3.fromRGB( 52, 168, 240),   -- синяя плитка товара с лучами
	-- купленное / недоступное в лавках: светло-серая плитка, лучи на ней
	-- видны (было panelLight — почти белая, и владелец решил, что лучи стоят)
	tileDone   = Color3.fromRGB(164, 172, 194),

	shop       = Color3.fromRGB( 74, 214,  58),
	index      = Color3.fromRGB( 52, 192, 246),
	speed      = Color3.fromRGB(244, 190,  32),
	settings   = Color3.fromRGB(128, 140, 164),
	growing    = Color3.fromRGB( 74, 214,  58),
	storage    = Color3.fromRGB(240, 140,  40),
	garden     = Color3.fromRGB( 52, 192, 246),

	money      = Color3.fromRGB( 66, 224,  66),
	robux      = Color3.fromRGB( 74, 214,  58),
	danger     = Color3.fromRGB(232,  44,  44),
	locked     = Color3.fromRGB(120, 124, 140),
}

-- Кнопки-корешки книг у краёв экрана
Theme.book = {
	menu   = { accent = Color3.fromRGB( 52, 192, 246), deep = Color3.fromRGB( 30, 150, 220) },
	garden = { accent = Color3.fromRGB( 74, 214,  58), deep = Color3.fromRGB( 44, 170,  50) },
}

-- Цвет кнопки-закладки и цифры HUD по иконке
Theme.tone = {
	timer = Color3.fromRGB(255, 255, 255), speed = Color3.fromRGB(244, 190, 32),
	money = Color3.fromRGB(66, 224, 66), income = Color3.fromRGB(150, 236, 70),
	shop = Color3.fromRGB(74, 214, 58), index = Color3.fromRGB(52, 192, 246),
	speedup = Color3.fromRGB(244, 190, 32), daily = Color3.fromRGB(232, 74, 90),
	settings = Color3.fromRGB(128, 140, 164), seed = Color3.fromRGB(74, 214, 58),
	bag = Color3.fromRGB(240, 140, 40), store = Color3.fromRGB(190, 130, 70),
	plot = Color3.fromRGB(52, 192, 246), trail = Color3.fromRGB(176, 120, 255),
	bike = Color3.fromRGB(64, 170, 240), lift = Color3.fromRGB(64, 170, 240), leaf = Color3.fromRGB(96, 186, 60),
	seedling = Color3.fromRGB(226, 150, 70),
	lock = Color3.fromRGB(150, 160, 180), bat = Color3.fromRGB(206, 148, 88),
	shovel = Color3.fromRGB(150, 160, 180), sprinkler = Color3.fromRGB(80, 180, 240),
	wateringcan = Color3.fromRGB(96, 196, 176), greenhouse = Color3.fromRGB(124, 200, 96),
}

-- Цвета мутаций для интерфейса — под тёмную плиту, яркие
Theme.mutation = {
	{ id = "none",        label = "None",        color = Color3.fromRGB(196, 202, 214) },
	{ id = "golden",      label = "Golden",      color = Color3.fromRGB(250, 190,  56) },
	{ id = "molten",      label = "Molten",      color = Color3.fromRGB(250, 104,  52) },
	{ id = "diamond",     label = "Diamond",     color = Color3.fromRGB( 96, 210, 250) },
	{ id = "plasma",      label = "Plasma",      color = Color3.fromRGB(226,  86, 226) },
	{ id = "radioactive", label = "Radioactive", color = Color3.fromRGB(186, 246,  74) },
	{ id = "shadow",      label = "Shadow",      color = Color3.fromRGB(160, 160, 184) },
}

-- Скругление малое (на референсе углы почти прямые), обводка чёрная
-- и толстая, у кнопки понизу тёмная полоса в пятую часть высоты.
-- Редкость: цвет подписи в рюкзаке, быстром рюкзаке и складе и цвет
-- плитки в индексе (референс красит клетку питомца по редкости: серая,
-- зелёная, синяя, лиловая, жёлтая; секрет — красная).
Theme.rarity = {
	Common = Color3.fromRGB(136, 142, 156),
	Uncommon = Color3.fromRGB(78, 204, 60),
	Rare = Color3.fromRGB(52, 122, 240),
	Epic = Color3.fromRGB(178, 62, 224),
	Legendary = Color3.fromRGB(240, 194, 30),
	-- секрет — ЧЁРНЫЙ (22 сентября 2026; владелец: «сделай её чёрной, а не
	-- красной»): плитки, постаменты и свет норы — этим; ТЕКСТ на тёмных
	-- плитах — Theme.rarityInk.Secret, иначе чёрное по чёрному
	Secret = Color3.fromRGB(28, 26, 36),
}
-- цвет ТЕКСТА редкости на тёмной плите: у секрета плитка чёрная, а надпись
-- графитово-серебряная, чтобы читалась (чёрный с чёрной обводкой невидим)
Theme.rarityInk = setmetatable({ Secret = Color3.fromRGB(176, 170, 190) }, { __index = Theme.rarity })

Theme.corner = 10         -- было 6: под PS99 углы мягче
Theme.sheetCorner = 18    -- окно
Theme.sheetOutline = 5    -- окно: толстая тёмная обводка
Theme.stud = 26
Theme.outline = 3
Theme.gap = 8
Theme.band = 0.2            -- доля высоты кнопки под тёмную полосу (объём)
Theme.textStroke = 2.6      -- обводка текста
Theme.studAlpha = 0.45      -- прозрачность студов на плите
Theme.raysAlpha = 0.28      -- прозрачность лучей на плитке товара

-- Огранка прежних стилей — в API пустышками
Theme.sheen = { height = 0.5, alpha = 0.88 }
Theme.bevel = { height = 0, alpha = 1 }
Theme.edge = { height = 0, alpha = 1 }

-- Speed ladder: multiplier and price both double each step.
-- Bought strictly in order, no picking a tier.
-- Первая ступень 4 R$, а не 8 (владелец, сентябрь 2026: «скорость за
-- Robux начинается от четырёх»); дальше по-прежнему удваивается.
-- Источник один — Shops.robux.tiers (там же id товара для покупки);
-- здесь лишь удобная форма для кнопок.
Theme.speedTiers = {}
for i, t in ipairs(require(game:GetService("ReplicatedStorage").Shared.Shops).robux.tiers) do
	Theme.speedTiers[i] = { mult = t.mult, robux = t.price, id = t.id }
end

return Theme
