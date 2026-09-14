--!strict
-- Палитра и размеры всего HUD. Стиль «МАРМЕЛАД» (сентябрь 2026, выбран
-- владельцем из трёх на Testbed.MENU_KIDS: «более детский вариант, цвета
-- и формы; формат устраивает»): светлые кремовые страницы и белые
-- карточки, леденцовые цвета, всё скруглено до таблетки, глянцевый блик
-- поверх каждой кнопки, обводка не чёрная, а чернильно-синяя. Текст
-- на странице ТЁМНЫЙ без обводки; белый с обводкой — только на цветном
-- (`onColor`). Иконка сидит в цветном кружке своего тона (`Theme.tone`),
-- сама белая: иконки набора бледные, на белом гнезде они пропадали бы.
--
-- Прежний тёмный «пиксельный» стиль (тёмно-синие плиты в студах, чёрная
-- обводка, огранка кромка/блик/фаска) — в git до этой правки.

local Theme = {}

Theme.font = Enum.Font.FredokaOne
Theme.fontIcon = Enum.Font.SourceSansBold

Theme.color = {
	ink        = Color3.fromRGB( 38,  46,  88),   -- обводка блоков и белого текста
	panel      = Color3.fromRGB(255, 255, 255),   -- карточка, строка, белая кнопка
	panelDeep  = Color3.fromRGB(236, 241, 252),   -- тоном глубже: неактивная закладка, погашенная кнопка, дорожка полосы
	panelLight = Color3.fromRGB(255, 255, 255),
	stud       = Color3.fromRGB(255, 251, 240),   -- страница: кремовая плита под панелью
	studLine   = Color3.fromRGB(236, 241, 252),
	well       = Color3.fromRGB(236, 241, 252),   -- гнездо без тона (миниатюры моделей)
	text       = Color3.fromRGB( 52,  60, 104),   -- основной текст — тёмный, на светлом
	textDim    = Color3.fromRGB(136, 144, 180),
	onColor    = Color3.fromRGB(255, 255, 255),   -- текст на цветном блоке: белый с обводкой ink

	shop       = Color3.fromRGB( 76, 200,  92),
	index      = Color3.fromRGB( 78, 166, 255),   -- и обложка MENU
	speed      = Color3.fromRGB(255, 150,  48),
	settings   = Color3.fromRGB(140, 152, 176),
	growing    = Color3.fromRGB( 88, 190,  72),
	storage    = Color3.fromRGB(236, 150,  60),
	garden     = Color3.fromRGB( 68, 186, 210),

	money      = Color3.fromRGB( 48, 190,  92),
	robux      = Color3.fromRGB( 66, 196,  96),
	danger     = Color3.fromRGB(255,  92, 108),
	locked     = Color3.fromRGB(150, 158, 184),
}

-- Обложки книг: у книги ОДИН цвет, закладки и шапки берут его.
Theme.book = {
	menu   = { accent = Color3.fromRGB( 78, 166, 255), deep = Color3.fromRGB( 46, 122, 240) },
	garden = { accent = Color3.fromRGB(118, 214,  76), deep = Color3.fromRGB( 78, 176,  52) },
}

-- Тон гнезда под иконку: кружок этого цвета, иконка на нём белая.
Theme.tone = {
	timer = Color3.fromRGB(255, 178, 46), speed = Color3.fromRGB(255, 150, 48),
	money = Color3.fromRGB(64, 196, 96), income = Color3.fromRGB(140, 206, 56),
	shop = Color3.fromRGB(255, 110, 150), index = Color3.fromRGB(72, 160, 250),
	speedup = Color3.fromRGB(255, 190, 40), daily = Color3.fromRGB(255, 106, 106),
	settings = Color3.fromRGB(140, 152, 176), seed = Color3.fromRGB(124, 200, 72),
	bag = Color3.fromRGB(236, 150, 60), store = Color3.fromRGB(190, 130, 70),
	plot = Color3.fromRGB(232, 186, 70), trail = Color3.fromRGB(176, 120, 255),
	bike = Color3.fromRGB(64, 170, 240), leaf = Color3.fromRGB(96, 186, 60),
	lock = Color3.fromRGB(150, 160, 180), bat = Color3.fromRGB(206, 148, 88),
	shovel = Color3.fromRGB(150, 160, 180), sprinkler = Color3.fromRGB(80, 180, 240),
	wateringcan = Color3.fromRGB(96, 196, 176), greenhouse = Color3.fromRGB(124, 200, 96),
}

-- Цвета мутаций для интерфейса: темнее, чем на частицах, — на белой
-- карточке бледная лазурь алмаза и лаймовая радиация не читались.
Theme.mutation = {
	{ id = "none",        label = "None",        color = Color3.fromRGB(150, 158, 184) },
	{ id = "golden",      label = "Golden",      color = Color3.fromRGB(222, 160,  24) },
	{ id = "diamond",     label = "Diamond",     color = Color3.fromRGB( 40, 160, 222) },
	{ id = "plasma",      label = "Plasma",      color = Color3.fromRGB(196,  60, 200) },
	{ id = "molten",      label = "Molten",      color = Color3.fromRGB(236,  84,  32) },
	{ id = "radioactive", label = "Radioactive", color = Color3.fromRGB(104, 186,  28) },
	{ id = "shadow",      label = "Shadow",      color = Color3.fromRGB( 60,  64,  84) },
}

-- Скругление: карточки и плиты — Theme.corner, кнопки, закладки и гнёзда
-- с иконкой — таблетка (Widgets.PILL). Радиус общий: огранка (блик)
-- скругляется своим, меньшим, чтобы не вылезать из-под плиты.
Theme.corner = 18
Theme.stud = 26           -- сторона студа в пикселях (плита больше не в студах, число живёт для Hotbar)
Theme.outline = 4         -- обводка блока, в пикселях
Theme.gap = 8

-- Глянец: белая таблетка в верхней части блока. Кромка и фаска прежней
-- огранки остались в API пустышками — на белой карточке тёмная фаска
-- читалась бы грязной кромкой, а светлая линия на белом невидима.
Theme.sheen = { height = 0.40, alpha = 0.50 }
Theme.bevel = { height = 0, alpha = 1 }
Theme.edge = { height = 0, alpha = 1 }
Theme.textStroke = 2.6    -- обводка белого текста на цветном

-- Speed ladder: multiplier and price both double each step.
-- Bought strictly in order, no picking a tier.
Theme.speedTiers = {
	{ mult = 2,  robux = 8   },
	{ mult = 4,  robux = 16  },
	{ mult = 8,  robux = 32  },
	{ mult = 16, robux = 64  },
	{ mult = 32, robux = 128 },
}

return Theme
