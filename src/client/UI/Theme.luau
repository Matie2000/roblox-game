--!strict
-- Единая палитра и размеры интерфейса. Меняешь здесь — меняется везде.

local Theme = {}

Theme.font = Enum.Font.FredokaOne
Theme.fontIcon = Enum.Font.SourceSansBold

Theme.color = {
	panel      = Color3.fromRGB( 30,  36,  52),
	panelLight = Color3.fromRGB( 46,  55,  76),
	panelDeep  = Color3.fromRGB( 22,  27,  40),
	stroke     = Color3.fromRGB(255, 255, 255),
	text       = Color3.fromRGB(244, 248, 253),
	textDim    = Color3.fromRGB(158, 170, 192),
	accent     = Color3.fromRGB(122, 222, 112),
	money      = Color3.fromRGB(118, 226, 128),
	speed      = Color3.fromRGB(255, 212,  88),
	robux      = Color3.fromRGB(122, 222, 112),
	danger     = Color3.fromRGB(246,  92,  92),
	seed       = Color3.fromRGB(150, 226, 110),
	storage    = Color3.fromRGB(214, 168,  96),
	garden     = Color3.fromRGB(112, 206, 226),
	locked     = Color3.fromRGB( 96, 104, 122),
}

Theme.corner = 14
Theme.cornerSmall = 10
Theme.stroke = 2.5
Theme.iconSize = 62
Theme.iconGap = 10

return Theme
