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
	studLine   = Color3.fromRGB( 96, 106, 130),   -- шов между студами
	text       = Color3.fromRGB(255, 255, 255),
	textDim    = Color3.fromRGB(176, 188, 208),

	shop       = Color3.fromRGB(124, 224,  60),
	index      = Color3.fromRGB( 78, 208, 250),
	speed      = Color3.fromRGB(255, 202,  40),
	settings   = Color3.fromRGB(168, 178, 196),
	growing    = Color3.fromRGB(150, 226, 110),
	storage    = Color3.fromRGB(240, 158,  70),
	garden     = Color3.fromRGB(112, 206, 226),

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
	{ id = "electrified", label = "Electrified", color = Color3.fromRGB( 96, 226, 250) },
}

-- Square corners everywhere. The reference HUD has no radius at all, and a
-- 90 degree corner is what makes a panel read as a stack of bricks.
Theme.corner = 0
Theme.stud = 26           -- сторона студа в пикселях
Theme.outline = 3.5       -- thick black border
Theme.gap = 8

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
