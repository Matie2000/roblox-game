--!strict
-- Palette and sizing for the whole HUD. Chunky pixel look: flat saturated
-- fills, thick black outlines, bold white text with a hard shadow.

local Theme = {}

Theme.font = Enum.Font.FredokaOne
Theme.fontIcon = Enum.Font.SourceSansBold

Theme.color = {
	ink        = Color3.fromRGB(  8,  12,  18),   -- outline / text shadow
	panel      = Color3.fromRGB( 38,  46,  62),
	panelDeep  = Color3.fromRGB( 26,  32,  44),
	panelLight = Color3.fromRGB( 54,  64,  84),
	stud       = Color3.fromRGB( 44,  50,  64),   -- плита под сеткой студов
	studLine   = Color3.fromRGB(108, 120, 148),   -- шов между студами
	well       = Color3.fromRGB( 20,  25,  36),   -- гнездо под иконку, вдавленное
	text       = Color3.fromRGB(255, 255, 255),
	textDim    = Color3.fromRGB(176, 188, 208),

	shop       = Color3.fromRGB( 96, 200,  44),
	index      = Color3.fromRGB( 46, 168, 232),
	speed      = Color3.fromRGB(246, 176,  28),
	settings   = Color3.fromRGB(126, 138, 160),
	growing    = Color3.fromRGB(104, 196,  76),
	storage    = Color3.fromRGB(228, 130,  42),
	garden     = Color3.fromRGB( 68, 176, 202),

	money      = Color3.fromRGB( 96, 232, 116),
	robux      = Color3.fromRGB(124, 224,  60),
	danger     = Color3.fromRGB(238,  68,  68),
	locked     = Color3.fromRGB( 92, 100, 118),
}

-- Rarity tint for the index grid
Theme.mutation = {
	{ id = "none",        label = "None",        color = Color3.fromRGB(196, 202, 214) },
	{ id = "golden",      label = "Golden",      color = Color3.fromRGB(250, 190,  56) },
	{ id = "diamond",     label = "Diamond",     color = Color3.fromRGB( 96, 210, 250) },
	{ id = "plasma",      label = "Plasma",      color = Color3.fromRGB(226,  86, 226) },
	{ id = "molten",      label = "Molten",      color = Color3.fromRGB(250, 104,  52) },
	{ id = "radioactive", label = "Radioactive", color = Color3.fromRGB(186, 246,  74) },
	{ id = "shadow",      label = "Shadow",      color = Color3.fromRGB( 44,  48,  60) },
}

-- Углы СКРУГЛЕНЫ (сентябрь 2026). Референс был с прямыми углами, и они
-- держались до слов владельца «всё слишком квадратное — это относится
-- ко всему меню и ко всему UI». Радиус общий и один: кирпич, кнопка,
-- гнездо и плита берут его из Widgets.corner(); огранка (кромка, блик,
-- фаска) скругляется тем же радиусом, иначе её прямые углы торчат
-- из-под скруглённой плиты.
Theme.corner = 10
Theme.stud = 26           -- сторона студа в пикселях
Theme.outline = 4         -- thick black border
Theme.gap = 8

-- Пластиковая огранка кирпичика. Пастель бралась не из палитры, а отсюда:
-- блик на всю верхнюю половину при 0.82 выбеливал заливку целиком. Теперь
-- блик узкий, зато снизу тёмная фаска, а по верхней кромке светлая линия —
-- те же три полосы, по которым читается деталь конструктора.
Theme.sheen = { height = 0.38, alpha = 0.87 }
Theme.bevel = { height = 7, alpha = 0.52 }
Theme.edge = { height = 2, alpha = 0.62 }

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
