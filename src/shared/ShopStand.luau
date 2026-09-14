--!nonstrict
-- Прилавок площади: киоск в языке огородов. Владелец выбрал его из трёх
-- на `Testbed.SHOP_STYLES` и попросил «намного, намного больше деталей,
-- чтобы органично смотрелось в игре» и снять серые опоры (постаменты
-- с тумбами из места — снесены, киоск стоит прямо на плитке).
--
-- Один строитель на два места: сервер (`Shops.buildStand`) ставит его
-- на площадь, стенд (`tools/build-shop-styles.lua`) — в ряд для осмотра,
-- и на площади стоит ровно то, что смотрели на стенде.
--
-- Рама: `cf` — центр киоска на уровне плитки, +Z — к покупателю (там
-- лежит круг), +X — вправо, если стоять лицом к прилавку. Вывески на грани
-- Back: у неповёрнутой детали +Z — это её Back.
--
-- Из чего собран, спереди назад: настил из досок с ковриком в цвет;
-- прилавок-кирпич (цвет лавки, светлая кромка, тёмная фаска, кремовая
-- столешница, ряд студов по фасаду, меловая табличка); товар на
-- столешнице и касса; четыре тёмные стойки со светлыми колпаками
-- и неоновыми огоньками (те же, что у огородов); боковые стенки
-- с иллюминаторами и ящиками цветов; задняя стенка со стеклом, косым
-- бликом и полками с банками; крыша с черепицей, неоновой лентой по
-- кромке и фестонами; вывеска-плита с иконкой на кронштейнах и табличка
-- OPEN на цепочках; фонари по углам; гирлянда флажков; ящики и бочка
-- по бокам; продавец за прилавком на приступке.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Icons = require(ReplicatedStorage.Shared.Icons)

local ShopStand = {}

local INK = Color3.fromRGB(18, 22, 30)
local CAP = Color3.fromRGB(236, 230, 214)
local CREAM = Color3.fromRGB(244, 238, 222)
local WOOD = Color3.fromRGB(150, 108, 70)
local WOOD_D = Color3.fromRGB(104, 72, 46)
local GLASS = Color3.fromRGB(190, 226, 250)
local STEEL = Color3.fromRGB(196, 202, 214)
local BRASS = Color3.fromRGB(222, 178, 84)
local SKIN = Color3.fromRGB(238, 200, 158)
local CLOTH = Color3.fromRGB(58, 62, 78)
local CHALK = Color3.fromRGB(38, 46, 48)
local LEAF = Color3.fromRGB(96, 178, 84)
local WARM = Color3.fromRGB(255, 226, 150)

-- иконка вывески: у стендов гира и рынка в прайс-листе стоят смайлики,
-- на вывеске нужна картинка из набора
local GLYPH = { market = "money", upgrades = "bag", trails = "trail", bikes = "bike", gear = "bat", premium = "R$" }
-- меловая табличка на фасаде: не повтор подзаголовка, а зазывалка
local CHALK_TEXT = { market = "BEST PRICES!", upgrades = "MORE ROOM ↑", trails = "×1.2 … ×2.6", bikes = "TRAIN & EARN", gear = "BAT +1 · VS PLAYERS", premium = "BOOSTS · R$" }

local function lighten(c, k) return c:Lerp(Color3.new(1, 1, 1), k) end
local function darken(c, k) return c:Lerp(INK, k) end

local function part(parent, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color or CREAM
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end
local function neon(parent, size, cf, color, shape)
	return part(parent, size, cf, color, Enum.Material.Neon, shape)
end
-- цилиндр вдоль мировой Z (ось цилиндра лежит по локальной X)
local ALONG_Z = CFrame.Angles(0, math.rad(90), 0)
-- стоймя
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

-- Вывеска: SurfaceGui с иконкой в тёмном гнезде, названием и подписью.
local function sign(board, title, sub, accent, glyph, opts)
	opts = opts or {}
	local gui = Instance.new("SurfaceGui")
	gui.Face = opts.face or Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 26
	gui.LightInfluence = 0
	gui.Parent = board
	local x0 = 0.04
	if glyph then
		local icon = Icons.get(glyph)
		local well = Instance.new("Frame")
		well.Size = UDim2.fromScale(0.22, 0.8); well.Position = UDim2.fromScale(0.03, 0.1)
		well.BackgroundColor3 = Color3.fromRGB(20, 25, 36); well.BorderSizePixel = 0; well.Parent = gui
		local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = INK; st.Parent = well
		local ar = Instance.new("UIAspectRatioConstraint"); ar.AspectRatio = 1; ar.Parent = well
		if icon then
			local img = Instance.new("ImageLabel"); img.Size = UDim2.fromScale(0.8, 0.8); img.Position = UDim2.fromScale(0.1, 0.1)
			img.BackgroundTransparency = 1; img.Image = icon.id; img.ImageColor3 = icon.color; img.ScaleType = Enum.ScaleType.Fit; img.Parent = well
		else
			local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true
			t.Font = Enum.Font.SourceSansBold; t.Text = glyph; t.TextColor3 = Color3.new(1, 1, 1); t.Parent = well
		end
		x0 = 0.28
	end
	local t = Instance.new("TextLabel")
	t.Size, t.Position = UDim2.fromScale(0.96 - x0, sub and 0.54 or 0.8), UDim2.fromScale(x0, sub and 0.06 or 0.1)
	t.BackgroundTransparency, t.TextScaled = 1, true
	t.Font, t.TextColor3, t.Text = Enum.Font.FredokaOne, opts.titleColor or Color3.new(1, 1, 1), title
	t.TextXAlignment = glyph and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
	t.Parent = gui
	local st = Instance.new("UIStroke"); st.Thickness = 4; st.Color = INK; st.Parent = t
	local s
	if sub then
		s = Instance.new("TextLabel")
		s.Size, s.Position = UDim2.fromScale(0.96 - x0, 0.3), UDim2.fromScale(x0, 0.62)
		s.BackgroundTransparency, s.TextScaled = 1, true
		s.Font, s.TextColor3, s.Text = Enum.Font.FredokaOne, opts.subColor or accent, sub
		s.TextXAlignment = t.TextXAlignment
		s.Parent = gui
		local st2 = Instance.new("UIStroke"); st2.Thickness = 3; st2.Color = INK; st2.Parent = s
	end
	return s
end

-- Продавец: блочный человечек без Humanoid — часть декорации, ходить
-- и падать ему незачем. Стоит на приступке, чтобы над прилавком было
-- видно грудь и лицо, а не одну кепку.
local function keeper(parent, base, accent)
	part(parent, Vector3.new(2.6, 3.0, 1.6), base * CFrame.new(0, 1.5, 0), CLOTH, Enum.Material.Fabric)
	part(parent, Vector3.new(2.8, 0.9, 1.8), base * CFrame.new(0, 3.2, 0), accent)
	-- фартук в цвет лавки с карманом
	part(parent, Vector3.new(2.2, 2.2, 0.2), base * CFrame.new(0, 1.6, 0.9), lighten(accent, 0.25), Enum.Material.Fabric)
	part(parent, Vector3.new(1.0, 0.7, 0.16), base * CFrame.new(0, 1.2, 1.02), darken(accent, 0.2), Enum.Material.Fabric)
	part(parent, Vector3.new(1.9, 1.9, 1.9), base * CFrame.new(0, 4.6, 0), SKIN)
	part(parent, Vector3.new(2.1, 0.7, 2.1), base * CFrame.new(0, 5.6, 0), accent)          -- кепка
	part(parent, Vector3.new(2.1, 0.28, 1.0), base * CFrame.new(0, 5.3, 1.1), accent)       -- козырёк вперёд, к покупателю
	for side = -1, 1, 2 do
		part(parent, Vector3.new(0.42, 0.42, 0.42), base * CFrame.new(side * 0.45, 4.75, 0.98), Color3.fromRGB(24, 26, 34))
		part(parent, Vector3.new(0.8, 2.4, 0.8), base * CFrame.new(side * 1.75, 1.9, 0.2) * CFrame.Angles(math.rad(24), 0, 0), SKIN)
	end
	-- улыбка
	part(parent, Vector3.new(0.9, 0.16, 0.2), base * CFrame.new(0, 4.25, 0.98), Color3.fromRGB(150, 70, 60))
end

-- Товар на прилавке: узнаётся с подхода, у каждой лавки своё.
local function props(parent, y, id, accent)
	if id == "gear" then
		-- гир и бита в одной лавке: стойка с тремя битами слева, щит,
		-- молния и мешок ловушек справа
		part(parent, Vector3.new(5, 0.4, 2.2), y * CFrame.new(-4.4, 0.2, 0), WOOD_D, Enum.Material.Wood)
		for i = -1, 1 do
			local tone = ({ WOOD, Color3.fromRGB(230, 190, 90), STEEL })[i + 2]
			part(parent, Vector3.new(0.7, 6, 0.7), y * CFrame.new(-4.4 + i * 1.6, 3.2, 0) * CFrame.Angles(0, 0, math.rad(10 * i)), tone, Enum.Material.Wood, Enum.PartType.Cylinder)
			part(parent, Vector3.new(0.5, 1.6, 0.5), y * CFrame.new(-4.4 + i * 1.6 - math.sin(math.rad(10 * i)) * 2.2, 0.9, 0) * CFrame.Angles(0, 0, math.rad(10 * i)), INK, nil, Enum.PartType.Cylinder)
		end
		part(parent, Vector3.new(2.2, 3.0, 0.6), y * CFrame.new(0.4, 1.5, 0), accent)
		part(parent, Vector3.new(1.3, 1.9, 0.3), y * CFrame.new(0.4, 1.5, 0.35), lighten(accent, 0.4))
		part(parent, Vector3.new(0.5, 0.5, 0.5), y * CFrame.new(0.4, 1.5, 0.55), BRASS, Enum.Material.Metal, Enum.PartType.Ball)
		neon(parent, Vector3.new(0.8, 2.4, 0.6), y * CFrame.new(2.8, 1.4, 0) * CFrame.Angles(0, 0, math.rad(-18)), Color3.fromRGB(250, 220, 60))
		neon(parent, Vector3.new(0.8, 1.4, 0.6), y * CFrame.new(3.4, 2.7, 0) * CFrame.Angles(0, 0, math.rad(20)), Color3.fromRGB(250, 220, 60))
		part(parent, Vector3.new(2.4, 2.0, 1.8), y * CFrame.new(5.6, 1.0, 0), Color3.fromRGB(140, 230, 86), Enum.Material.Fabric)
		part(parent, Vector3.new(0.9, 0.6, 0.9), y * CFrame.new(5.6, 2.2, 0), INK)
	elseif id == "premium" then
		-- за Robux: сундук с монетами, стопки монет, зелёный кристалл
		-- на подставке, светится — прилавок должен читаться «премиум» с подхода
		part(parent, Vector3.new(3.6, 2.0, 2.4), y * CFrame.new(-3.8, 1.0, 0), WOOD_D, Enum.Material.WoodPlanks)
		part(parent, Vector3.new(3.8, 0.9, 2.6), y * CFrame.new(-3.8, 2.35, -0.4) * CFrame.Angles(math.rad(-35), 0, 0), WOOD, Enum.Material.WoodPlanks)
		for _, dx in ipairs({ -1.2, 0, 1.2 }) do
			part(parent, Vector3.new(0.3, 2.0, 2.5), y * CFrame.new(-3.8 + dx, 1.0, 0), BRASS, Enum.Material.Metal)
		end
		for k = 1, 7 do
			local a = k * 0.9
			part(parent, Vector3.new(0.7, 0.16, 0.7), y * CFrame.new(-3.8 + math.cos(a) * 1.1, 2.1 + (k % 3) * 0.16, math.sin(a) * 0.7), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, Enum.PartType.Cylinder).CFrame = y * CFrame.new(-3.8 + math.cos(a) * 1.1, 2.1 + (k % 3) * 0.16, math.sin(a) * 0.7) * UPRIGHT
		end
		for i, h in ipairs({ 6, 4, 8 }) do
			for k = 0, h - 1 do
				local c = part(parent, Vector3.new(0.8, 0.16, 0.8), y * CFrame.new(-0.4 + i * 1.1, 0.08 + k * 0.17, 0.3 * (i % 2)), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, Enum.PartType.Cylinder)
				c.CFrame = c.CFrame * UPRIGHT
			end
		end
		part(parent, Vector3.new(2.0, 0.5, 2.0), y * CFrame.new(5.2, 0.25, 0), INK, nil, Enum.PartType.Cylinder).CFrame = y * CFrame.new(5.2, 0.25, 0) * UPRIGHT
		local gem = neon(parent, Vector3.new(1.4, 2.2, 1.4), y * CFrame.new(5.2, 1.8, 0) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(120, 230, 96))
		gem.Transparency = 0.1
		neon(parent, Vector3.new(1.0, 1.0, 1.0), y * CFrame.new(5.2, 3.2, 0) * CFrame.Angles(math.rad(45), math.rad(45), 0), Color3.fromRGB(180, 250, 160))
	elseif id == "market" then
		-- три ящика с плодами разного цвета и весы
		for i = -1, 1 do
			part(parent, Vector3.new(3, 1.6, 3), y * CFrame.new(i * 3.6, 0.8, 0), WOOD_D, Enum.Material.WoodPlanks)
			local tone = ({ Color3.fromRGB(230, 60, 60), Color3.fromRGB(250, 190, 40), Color3.fromRGB(120, 200, 80) })[i + 2]
			for k = 1, 5 do
				local a = k * math.pi * 2 / 5
				part(parent, Vector3.new(1.1, 1.1, 1.1), y * CFrame.new(i * 3.6 + math.cos(a) * 0.75, 1.9, math.sin(a) * 0.75), tone, nil, Enum.PartType.Ball)
			end
			part(parent, Vector3.new(1.0, 1.0, 1.0), y * CFrame.new(i * 3.6, 2.5, 0), tone, nil, Enum.PartType.Ball)
		end
		part(parent, Vector3.new(0.3, 2.8, 0.3), y * CFrame.new(6.4, 1.4, 0), BRASS, Enum.Material.Metal)
		part(parent, Vector3.new(2.6, 0.2, 0.3), y * CFrame.new(6.4, 2.8, 0), BRASS, Enum.Material.Metal)
		part(parent, Vector3.new(0.9, 0.2, 0.9), y * CFrame.new(5.2, 1.0, 0), BRASS, Enum.Material.Metal, Enum.PartType.Cylinder)
	elseif id == "upgrades" then
		-- мешок с биркой, ящик и сложенный рюкзак
		part(parent, Vector3.new(3.2, 3.2, 2.4), y * CFrame.new(-3.4, 1.6, 0), Color3.fromRGB(196, 150, 96), Enum.Material.Fabric)
		part(parent, Vector3.new(1.5, 0.7, 1.5), y * CFrame.new(-3.4, 3.4, 0), WOOD_D)
		part(parent, Vector3.new(1.0, 0.7, 0.1), y * CFrame.new(-2.2, 2.4, 1.2) * CFrame.Angles(0, 0, math.rad(15)), CREAM)
		part(parent, Vector3.new(2.8, 2.4, 2.8), y * CFrame.new(1.0, 1.2, 0), WOOD, Enum.Material.WoodPlanks)
		part(parent, Vector3.new(3.0, 0.4, 3.0), y * CFrame.new(1.0, 2.6, 0), WOOD_D, Enum.Material.WoodPlanks)
		part(parent, Vector3.new(2.2, 2.8, 1.4), y * CFrame.new(4.6, 1.4, 0), accent, Enum.Material.Fabric)
		part(parent, Vector3.new(1.6, 0.8, 1.5), y * CFrame.new(4.6, 2.7, 0), darken(accent, 0.3), Enum.Material.Fabric)
		part(parent, Vector3.new(0.3, 1.2, 0.3), y * CFrame.new(4.6, 3.6, 0), STEEL, Enum.Material.Metal)
	elseif id == "trails" then
		-- лента из огоньков дугой и три флакона
		for i = 0, 9 do
			local a = i / 9 * math.pi
			neon(parent, Vector3.new(1.4, 0.55, 0.55), y * CFrame.new(math.cos(a) * 4.5, 1.0 + math.sin(a) * 3.0, 0) * CFrame.Angles(0, 0, a + math.pi / 2), lighten(accent, i / 12))
		end
		for i = -1, 1 do
			local tone = ({ Color3.fromRGB(250, 196, 72), Color3.fromRGB(126, 216, 250), Color3.fromRGB(178, 110, 250) })[i + 2]
			local b = neon(parent, Vector3.new(1.1, 1.6, 1.1), y * CFrame.new(i * 1.8, 0.8, 0), tone, Enum.PartType.Cylinder)
			b.CFrame = b.CFrame * UPRIGHT
			part(parent, Vector3.new(0.6, 0.5, 0.6), y * CFrame.new(i * 1.8, 1.85, 0), INK, nil, Enum.PartType.Cylinder).CFrame = y * CFrame.new(i * 1.8, 1.85, 0) * UPRIGHT
		end
	elseif id == "bikes" then
		-- колесо на подставке и насос
		part(parent, Vector3.new(2.4, 0.4, 1.4), y * CFrame.new(0, 0.2, 0), WOOD_D, Enum.Material.Wood)
		part(parent, Vector3.new(0.6, 4.4, 4.4), y * CFrame.new(0, 2.5, 0), Color3.fromRGB(34, 34, 40), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		part(parent, Vector3.new(0.7, 3.2, 3.2), y * CFrame.new(0, 2.5, 0), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder)
		part(parent, Vector3.new(0.9, 0.9, 0.9), y * CFrame.new(0, 2.5, 0), accent, nil, Enum.PartType.Cylinder)
		for i = 0, 5 do
			part(parent, Vector3.new(0.2, 3.0, 0.2), y * CFrame.new(0, 2.5, 0) * CFrame.Angles(i * math.pi / 6, 0, 0), STEEL, Enum.Material.Metal)
		end
		part(parent, Vector3.new(0.5, 3.0, 0.5), y * CFrame.new(4.4, 1.5, 0), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder).CFrame = y * CFrame.new(4.4, 1.5, 0) * UPRIGHT
		part(parent, Vector3.new(1.8, 0.3, 0.3), y * CFrame.new(4.4, 3.1, 0), INK)
		part(parent, Vector3.new(1.6, 0.3, 0.8), y * CFrame.new(4.4, 0.15, 0), INK)
	end
end

-- opts.zone — рисовать ли круг подхода (стенд да, площадь сама ставит
-- свой с атрибутами). Возвращает подпись-подзаголовок вывески.
function ShopStand.build(parent: Instance, spec, cf: CFrame, opts)
	opts = opts or {}
	local a = spec.accent
	local post = darken(a, 0.62)
	local W, D = 30, 16
	local firstNew = #parent:GetChildren() + 1

	----------------------------------------------------------------
	-- настил и коврик
	----------------------------------------------------------------
	for i = 0, 9 do
		local tone = i % 2 == 0 and WOOD or lighten(WOOD, 0.08)
		part(parent, Vector3.new(W, 0.6, D / 10 - 0.1), cf * CFrame.new(0, 0.3, -D / 2 + D / 20 + i * D / 10), tone, Enum.Material.WoodPlanks)
	end
	part(parent, Vector3.new(W + 0.6, 0.3, 0.6), cf * CFrame.new(0, 0.45, D / 2), darken(WOOD, 0.3), Enum.Material.Wood)  -- кромка настила
	part(parent, Vector3.new(22, 0.16, 5), cf * CFrame.new(0, 0.68, 5.6), a, Enum.Material.Fabric)                          -- коврик
	part(parent, Vector3.new(20, 0.17, 3.4), cf * CFrame.new(0, 0.68, 5.6), lighten(a, 0.35), Enum.Material.Fabric)
	part(parent, Vector3.new(4, 0.18, 1.2), cf * CFrame.new(0, 0.68, 5.6), CREAM, Enum.Material.Fabric)

	----------------------------------------------------------------
	-- прилавок: кирпич в цвет лавки
	----------------------------------------------------------------
	local cz = 2.2
	part(parent, Vector3.new(26, 5.0, 6), cf * CFrame.new(0, 3.1, cz), a)
	part(parent, Vector3.new(26, 0.5, 6), cf * CFrame.new(0, 5.35, cz), lighten(a, 0.45))          -- светлая кромка
	part(parent, Vector3.new(26, 0.8, 6.02), cf * CFrame.new(0, 1.0, cz), darken(a, 0.45))         -- тёмная фаска
	part(parent, Vector3.new(27.4, 0.7, 7.2), cf * CFrame.new(0, 5.95, cz), CAP)                   -- столешница
	part(parent, Vector3.new(27.4, 0.2, 7.2), cf * CFrame.new(0, 6.4, cz), lighten(CAP, 0.4))
	-- студы по фасаду прилавка
	for i = -5, 5 do
		part(parent, Vector3.new(1.3, 1.3, 0.4), cf * CFrame.new(i * 2.2, 4.3, cz + 3.1), lighten(a, 0.2))
	end
	-- меловая табличка на фасаде
	local chalk = part(parent, Vector3.new(9, 2.4, 0.4), cf * CFrame.new(0, 2.4, cz + 3.15), CHALK)
	part(parent, Vector3.new(9.6, 3.0, 0.3), cf * CFrame.new(0, 2.4, cz + 3.0), WOOD_D, Enum.Material.Wood)
	sign(chalk, CHALK_TEXT[spec.id] or spec.sub, nil, a, nil, { titleColor = CREAM })
	-- латунные уголки
	for _, dx in ipairs({ -13.3, 13.3 }) do
		part(parent, Vector3.new(0.5, 5.2, 0.5), cf * CFrame.new(dx, 3.1, cz + 3.0), BRASS, Enum.Material.Metal)
	end

	----------------------------------------------------------------
	-- стойки с колпаками и огоньками
	----------------------------------------------------------------
	local H = 17
	for _, dx in ipairs({ -13.6, 13.6 }) do
		for _, dz in ipairs({ -6.4, 5.2 }) do
			part(parent, Vector3.new(1.5, H, 1.5), cf * CFrame.new(dx, H / 2, dz), post)
			part(parent, Vector3.new(1.9, 0.5, 1.9), cf * CFrame.new(dx, 1.0, dz), darken(post, 0.4))          -- башмак
			part(parent, Vector3.new(2.1, 0.9, 2.1), cf * CFrame.new(dx, H + 0.45, dz), CAP)                    -- колпак
			neon(parent, Vector3.new(1.5, 0.3, 1.5), cf * CFrame.new(dx, H + 1.05, dz), lighten(a, 0.3))       -- огонёк
		end
	end

	----------------------------------------------------------------
	-- боковые стенки: иллюминатор и ящик с цветами
	----------------------------------------------------------------
	for _, sx in ipairs({ -1, 1 }) do
		local x = sx * 13.6
		part(parent, Vector3.new(0.6, 9.5, 11), cf * CFrame.new(x, 11.2, -0.6), darken(a, 0.25))
		part(parent, Vector3.new(0.62, 0.4, 11), cf * CFrame.new(x, 15.75, -0.6), lighten(a, 0.4))
		local port = part(parent, Vector3.new(0.7, 3.4, 3.4), cf * CFrame.new(x, 11.4, -1.4), GLASS, Enum.Material.Glass, Enum.PartType.Cylinder)
		port.Transparency = 0.4
		part(parent, Vector3.new(0.8, 4.0, 4.0), cf * CFrame.new(x, 11.4, -1.4), BRASS, Enum.Material.Metal, Enum.PartType.Cylinder).Transparency = 0.15
		-- ящик с цветами снаружи
		part(parent, Vector3.new(1.6, 1.4, 6), cf * CFrame.new(x + sx * 1.1, 7.0, -0.6), WOOD_D, Enum.Material.WoodPlanks)
		part(parent, Vector3.new(1.2, 0.5, 5.6), cf * CFrame.new(x + sx * 1.1, 7.75, -0.6), Color3.fromRGB(78, 56, 40))
		for i = -2, 2 do
			part(parent, Vector3.new(1.0, 1.0, 1.0), cf * CFrame.new(x + sx * 1.1, 8.5, -0.6 + i * 1.15), LEAF, nil, Enum.PartType.Ball)
			part(parent, Vector3.new(0.75, 0.75, 0.75), cf * CFrame.new(x + sx * 1.3, 9.1, -0.6 + i * 1.15), i % 2 == 0 and lighten(a, 0.2) or CREAM, nil, Enum.PartType.Ball)
		end
		-- кронштейн под стенкой
		part(parent, Vector3.new(0.5, 0.5, 4), cf * CFrame.new(x, 6.2, -1), post)
	end

	----------------------------------------------------------------
	-- задняя стенка: стекло, блик, полки с товаром
	----------------------------------------------------------------
	part(parent, Vector3.new(27.8, 10.5, 0.6), cf * CFrame.new(0, 11.2, -6.4), darken(a, 0.55))
	part(parent, Vector3.new(27.8, 0.5, 0.62), cf * CFrame.new(0, 16.2, -6.4), lighten(a, 0.35))
	----------------------------------------------------------------
	-- ТЫЛ (владелец: «сзади магазинчик некрасиво отображается»): снаружи
	-- задняя стенка была голой крашеной плитой над пустотой. Теперь —
	-- цоколь под стенкой, крашеные доски внахлёст, закрытый ставень
	-- с петлями и ручкой, афиша, водосток с бочкой, ящики и мешки,
	-- фонарь на кронштейне и плющ по угловой стойке с цветами в тон.
	----------------------------------------------------------------
	part(parent, Vector3.new(27.8, 5.4, 0.6), cf * CFrame.new(0, 3.3, -6.4), darken(WOOD_D, 0.2), Enum.Material.WoodPlanks)   -- цоколь
	for i = 0, 5 do
		part(parent, Vector3.new(27.8, 1.55, 0.3), cf * CFrame.new(0, 6.6 + i * 1.7, -6.85), (i % 2 == 0) and darken(a, 0.42) or darken(a, 0.58), Enum.Material.WoodPlanks)
	end
	-- ставень: две створки с диагональю, петли и ручка
	for _, sx in ipairs({ -1, 1 }) do
		part(parent, Vector3.new(3.2, 6.4, 0.35), cf * CFrame.new(sx * 1.7, 11.2, -7.15), WOOD, Enum.Material.Wood)
		part(parent, Vector3.new(0.5, 6.8, 0.15), cf * CFrame.new(sx * 1.7, 11.2, -7.36) * CFrame.Angles(0, 0, math.rad(sx * 28)), WOOD_D, Enum.Material.Wood)
		for _, dy in ipairs({ -2.4, 2.4 }) do
			part(parent, Vector3.new(0.9, 0.5, 0.2), cf * CFrame.new(sx * 3.1, 11.2 + dy, -7.36), INK, Enum.Material.Metal)
		end
	end
	part(parent, Vector3.new(0.4, 1.4, 0.3), cf * CFrame.new(0, 11.2, -7.45), BRASS, Enum.Material.Metal)
	-- афиша слева: кремовый лист с полосой в цвет лавки
	part(parent, Vector3.new(5.4, 4.6, 0.2), cf * CFrame.new(-8.4, 11.6, -7.1), CREAM, Enum.Material.SmoothPlastic)
	part(parent, Vector3.new(4.6, 1.0, 0.1), cf * CFrame.new(-8.4, 13.1, -7.22), a, Enum.Material.SmoothPlastic)
	for k = 0, 2 do
		part(parent, Vector3.new(3.8 - k * 0.6, 0.35, 0.1), cf * CFrame.new(-8.8 + k * 0.3, 11.6 - k * 0.8, -7.22), Color3.fromRGB(120, 118, 126), Enum.Material.SmoothPlastic)
	end
	-- водосток: жёлоб по кромке крыши сзади и труба в бочку
	part(parent, Vector3.new(28.6, 0.5, 0.7), cf * CFrame.new(0, 16.9, -7.0), STEEL, Enum.Material.Metal)
	part(parent, Vector3.new(0.5, 11.5, 0.5), cf * CFrame.new(12.6, 11.0, -7.1), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder).CFrame = cf * CFrame.new(12.6, 11.0, -7.1) * UPRIGHT
	local barrel = part(parent, Vector3.new(3.4, 3.0, 3.0), cf * CFrame.new(12.6, 2.3, -8.6), WOOD_D, Enum.Material.Wood, Enum.PartType.Cylinder)
	barrel.CFrame = cf * CFrame.new(12.6, 2.3, -8.6) * UPRIGHT
	for _, dy in ipairs({ -1.0, 0.9 }) do
		local hoop = part(parent, Vector3.new(0.3, 3.1, 3.1), cf * CFrame.new(12.6, 2.3 + dy, -8.6), INK, Enum.Material.Metal, Enum.PartType.Cylinder)
		hoop.CFrame = cf * CFrame.new(12.6, 2.3 + dy, -8.6) * UPRIGHT
	end
	-- ящики и мешки у цоколя
	part(parent, Vector3.new(3.0, 2.6, 2.6), cf * CFrame.new(-11.6, 2.1, -8.4), WOOD, Enum.Material.WoodPlanks)
	part(parent, Vector3.new(2.6, 2.2, 2.2), cf * CFrame.new(-11.4, 4.5, -8.3) * CFrame.Angles(0, math.rad(12), 0), WOOD_D, Enum.Material.WoodPlanks)
	part(parent, Vector3.new(3.4, 2.4, 2.2), cf * CFrame.new(-6.4, 1.9, -8.2) * CFrame.Angles(0, math.rad(-10), 0), Color3.fromRGB(196, 150, 96), Enum.Material.Fabric, Enum.PartType.Ball)
	part(parent, Vector3.new(3.0, 2.2, 2.0), cf * CFrame.new(-3.6, 1.8, -8.6) * CFrame.Angles(0, math.rad(18), 0), Color3.fromRGB(178, 132, 84), Enum.Material.Fabric, Enum.PartType.Ball)
	-- фонарь на кронштейне справа
	part(parent, Vector3.new(0.4, 0.4, 2.2), cf * CFrame.new(9.6, 14.6, -7.6), post, Enum.Material.Metal)
	part(parent, Vector3.new(1.1, 1.5, 1.1), cf * CFrame.new(9.6, 13.5, -8.5), INK, Enum.Material.Metal)
	neon(parent, Vector3.new(0.7, 0.9, 0.7), cf * CFrame.new(9.6, 13.5, -8.5), WARM)
	-- плющ по левой задней стойке
	for k = 0, 7 do
		local t = k / 7
		local yy = 1.6 + t * 14
		local sway = math.sin(k * 1.9) * 0.5
		part(parent, Vector3.new(1.3, 1.1, 1.3), cf * CFrame.new(-13.4 + sway, yy, -7.2 - (k % 2) * 0.4), (k % 2 == 0) and LEAF or Color3.fromRGB(80, 150, 70), Enum.Material.Grass, Enum.PartType.Ball)
		if k % 3 == 1 then
			part(parent, Vector3.new(0.7, 0.7, 0.7), cf * CFrame.new(-13.4 + sway + 0.6, yy + 0.4, -7.6), lighten(a, 0.25), nil, Enum.PartType.Ball)
		end
	end
	local glass = part(parent, Vector3.new(24, 7.6, 0.4), cf * CFrame.new(0, 11.4, -6.0), GLASS, Enum.Material.Glass)
	glass.Transparency = 0.5
	local glint = part(parent, Vector3.new(5, 9, 0.2), cf * CFrame.new(-6.5, 11.4, -5.7) * CFrame.Angles(0, 0, math.rad(22)), Color3.new(1, 1, 1))
	glint.Transparency = 0.72
	local glint2 = part(parent, Vector3.new(1.6, 9, 0.2), cf * CFrame.new(-2.2, 11.4, -5.7) * CFrame.Angles(0, 0, math.rad(22)), Color3.new(1, 1, 1))
	glint2.Transparency = 0.8
	-- две полки с банками и коробками перед стеклом
	for r = 0, 1 do
		local yy = 8.6 + r * 3.4
		part(parent, Vector3.new(22, 0.4, 2.4), cf * CFrame.new(0, yy, -4.8), WOOD, Enum.Material.Wood)
		for i = -4, 4 do
			local tone = ({ lighten(a, 0.5), CREAM, a, Color3.fromRGB(250, 196, 72), lighten(a, 0.2) })[(i + 4) % 5 + 1]
			if (i + r) % 2 == 0 then
				local jar = part(parent, Vector3.new(1.4, 1.9, 1.4), cf * CFrame.new(i * 2.4, yy + 1.15, -4.8), tone, Enum.Material.Glass, Enum.PartType.Cylinder)
				jar.CFrame = jar.CFrame * UPRIGHT; jar.Transparency = 0.25
				part(parent, Vector3.new(0.9, 0.35, 0.9), cf * CFrame.new(i * 2.4, yy + 2.25, -4.8), INK, nil, Enum.PartType.Cylinder).CFrame = cf * CFrame.new(i * 2.4, yy + 2.25, -4.8) * UPRIGHT
			else
				part(parent, Vector3.new(1.6, 1.4, 1.4), cf * CFrame.new(i * 2.4, yy + 0.9, -4.8), tone)
				part(parent, Vector3.new(1.7, 0.3, 1.5), cf * CFrame.new(i * 2.4, yy + 1.6, -4.8), darken(tone, 0.3))
			end
		end
	end

	----------------------------------------------------------------
	-- крыша: наклонная плита, черепица, неон, фестоны
	----------------------------------------------------------------
	local roofCF = cf * CFrame.new(0, H + 1.9, -0.6) * CFrame.Angles(math.rad(7), 0, 0)
	part(parent, Vector3.new(W + 2, 1.2, D + 2), roofCF, darken(a, 0.3))
	part(parent, Vector3.new(W + 2, 0.3, D + 2), roofCF * CFrame.new(0, 0.7, 0), lighten(a, 0.15))
	-- черепица: пять рядов цилиндров вдоль X
	for r = 0, 4 do
		local tone = r % 2 == 0 and darken(a, 0.15) or darken(a, 0.4)
		part(parent, Vector3.new(W + 2.4, 1.1, 1.1), roofCF * CFrame.new(0, 0.9, -D / 2 + 1.6 + r * (D - 1) / 4.2), tone, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	end
	-- конёк
	part(parent, Vector3.new(W + 3, 1.0, 1.6), roofCF * CFrame.new(0, 1.2, -D / 2 - 0.2), lighten(a, 0.2))
	-- неоновая лента по передней кромке и бокам
	neon(parent, Vector3.new(W + 2.4, 0.5, 0.5), roofCF * CFrame.new(0, -0.1, D / 2 + 1.1), a)
	for _, dx in ipairs({ -(W / 2 + 1.1), W / 2 + 1.1 }) do
		neon(parent, Vector3.new(0.5, 0.5, D + 2), roofCF * CFrame.new(dx, -0.1, 0), a)
	end
	-- фестоны под передней кромкой: полукруги через один цвет
	for i = -6, 6 do
		local tone = i % 2 == 0 and a or CREAM
		local sc = part(parent, Vector3.new(0.5, 2.2, 2.2), roofCF * CFrame.new(i * 2.3, -1.5, D / 2 + 0.9), tone, Enum.Material.Fabric, Enum.PartType.Cylinder)
		sc.CFrame = sc.CFrame * ALONG_Z
		part(parent, Vector3.new(2.3, 1.2, 0.5), roofCF * CFrame.new(i * 2.3, -0.9, D / 2 + 0.9), tone, Enum.Material.Fabric)
	end
	-- труба-вентиляция на крыше
	part(parent, Vector3.new(1.6, 2.4, 1.6), roofCF * CFrame.new(9, 1.9, -3), STEEL, Enum.Material.Metal)
	part(parent, Vector3.new(2.2, 0.5, 2.2), roofCF * CFrame.new(9, 3.2, -3), darken(STEEL, 0.3), Enum.Material.Metal)

	----------------------------------------------------------------
	-- вывеска над крышей на кронштейнах
	----------------------------------------------------------------
	local sy = H + 7.2
	for _, dx in ipairs({ -10, 10 }) do
		part(parent, Vector3.new(0.6, 3.4, 0.6), cf * CFrame.new(dx, sy - 3.6, 0.2), post)
		part(parent, Vector3.new(0.5, 0.5, 2.6), cf * CFrame.new(dx, sy - 2.0, -1.0) * CFrame.Angles(math.rad(-40), 0, 0), post)
	end
	local board = part(parent, Vector3.new(26, 6.6, 1.2), cf * CFrame.new(0, sy, 0.2), INK)
	part(parent, Vector3.new(27.4, 8.0, 0.8), cf * CFrame.new(0, sy, -0.2), a)                          -- рамка
	part(parent, Vector3.new(27.4, 0.5, 0.82), cf * CFrame.new(0, sy + 3.75, -0.2), lighten(a, 0.45))
	for _, dx in ipairs({ -13.2, 13.2 }) do
		part(parent, Vector3.new(0.9, 0.9, 0.9), cf * CFrame.new(dx, sy + 3.5, 0.4), BRASS, Enum.Material.Metal, Enum.PartType.Ball)
		part(parent, Vector3.new(0.9, 0.9, 0.9), cf * CFrame.new(dx, sy - 3.5, 0.4), BRASS, Enum.Material.Metal, Enum.PartType.Ball)
	end
	neon(parent, Vector3.new(24, 0.3, 0.3), cf * CFrame.new(0, sy - 3.2, 0.9), lighten(a, 0.3))       -- подсветка снизу
	local subLabel = sign(board, spec.title, spec.sub, a, GLYPH[spec.id] or spec.glyph)
	-- И С ТЫЛА ТОЖЕ (владелец: «сзади смотришь — некрасиво»): вторая плита
	-- позади рамки с той же вывеской на грани Front — грань Front самой доски
	-- сидит внутри рамки и снаружи не видна.
	local back = part(parent, Vector3.new(26, 6.6, 0.6), cf * CFrame.new(0, sy, -0.9), INK)
	sign(back, spec.title, spec.sub, a, GLYPH[spec.id] or spec.glyph, { face = Enum.NormalId.Front })
	-- табличка OPEN на цепочках под кронштейном правого фонаря (под вывеской
	-- она попадала внутрь крыши)
	for _, dx in ipairs({ 11.2, 13.4 }) do
		part(parent, Vector3.new(0.2, 1.4, 0.2), cf * CFrame.new(dx, H - 2.3, 6.8), STEEL, Enum.Material.Metal)
	end
	local open = part(parent, Vector3.new(4.4, 1.7, 0.4), cf * CFrame.new(12.3, H - 3.9, 6.8) * CFrame.Angles(0, 0, math.rad(-5)), CREAM)
	part(parent, Vector3.new(4.8, 2.1, 0.25), cf * CFrame.new(12.3, H - 3.9, 6.6) * CFrame.Angles(0, 0, math.rad(-5)), a)
	sign(open, "OPEN", nil, a, nil, { titleColor = a })

	----------------------------------------------------------------
	-- фонари по передним углам и гирлянда флажков
	----------------------------------------------------------------
	for _, sx in ipairs({ -1, 1 }) do
		local x = sx * 13.6
		part(parent, Vector3.new(0.4, 0.4, 3.2), cf * CFrame.new(x, H - 1.4, 5.2 + 1.6), post)
		part(parent, Vector3.new(0.2, 1.4, 0.2), cf * CFrame.new(x, H - 2.3, 8.2), STEEL, Enum.Material.Metal)
		part(parent, Vector3.new(1.6, 0.4, 1.6), cf * CFrame.new(x, H - 3.2, 8.2), darken(a, 0.4))
		local lamp = part(parent, Vector3.new(1.3, 1.6, 1.3), cf * CFrame.new(x, H - 4.2, 8.2), WARM, Enum.Material.Glass)
		lamp.Transparency = 0.3
		neon(parent, Vector3.new(0.7, 0.9, 0.7), cf * CFrame.new(x, H - 4.2, 8.2), WARM)
		part(parent, Vector3.new(1.6, 0.3, 1.6), cf * CFrame.new(x, H - 5.15, 8.2), darken(a, 0.4))
	end
	-- флажки: от кронштейна вывески к колпакам передних стоек
	for _, sx in ipairs({ -1, 1 }) do
		for i = 1, 5 do
			local t = i / 6
			local x = sx * (10 + (13.6 - 10) * t)
			local yy = sy - 3.8 - math.sin(t * math.pi) * 1.6
			local z = 0.2 + (5.2 - 0.2) * t
			local tone = i % 2 == 0 and a or CREAM
			part(parent, Vector3.new(1.4, 1.5, 0.2), CFrame.new((cf * CFrame.new(x, yy, z)).Position) * CFrame.Angles(0, math.rad(35 * sx), 0), tone, Enum.Material.Fabric)
		end
	end

	----------------------------------------------------------------
	-- ящики и бочка по бокам, касса и растение на прилавке
	----------------------------------------------------------------
	part(parent, Vector3.new(3.2, 3.2, 3.2), cf * CFrame.new(-11.6, 2.2, 6.5), WOOD, Enum.Material.WoodPlanks)
	part(parent, Vector3.new(2.6, 2.6, 2.6), cf * CFrame.new(-11.2, 5.1, 6.9), WOOD_D, Enum.Material.WoodPlanks)
	local barrel = part(parent, Vector3.new(3.6, 3.2, 3.2), cf * CFrame.new(11.8, 2.4, 6.5), WOOD, Enum.Material.Wood, Enum.PartType.Cylinder)
	barrel.CFrame = barrel.CFrame * UPRIGHT
	for _, yy in ipairs({ 1.4, 3.4 }) do
		local hoop = part(parent, Vector3.new(0.3, 3.4, 3.4), cf * CFrame.new(11.8, yy, 6.5), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder)
		hoop.CFrame = hoop.CFrame * UPRIGHT
	end
	-- касса
	part(parent, Vector3.new(2.6, 1.6, 2.0), cf * CFrame.new(-10.5, 7.3, cz), darken(a, 0.5))
	part(parent, Vector3.new(2.0, 0.9, 0.3), cf * CFrame.new(-10.5, 8.4, cz + 0.6) * CFrame.Angles(math.rad(-30), 0, 0), lighten(a, 0.5))
	part(parent, Vector3.new(1.6, 0.5, 0.2), cf * CFrame.new(-10.5, 8.6, cz + 0.75) * CFrame.Angles(math.rad(-30), 0, 0), INK)
	-- горшок с растением
	local pot = part(parent, Vector3.new(1.6, 1.4, 1.6), cf * CFrame.new(10.6, 7.2, cz), Color3.fromRGB(196, 110, 70), nil, Enum.PartType.Cylinder)
	pot.CFrame = pot.CFrame * UPRIGHT
	part(parent, Vector3.new(2.0, 1.8, 2.0), cf * CFrame.new(10.6, 8.6, cz), LEAF, nil, Enum.PartType.Ball)
	part(parent, Vector3.new(0.7, 0.7, 0.7), cf * CFrame.new(10.9, 9.5, cz + 0.3), lighten(a, 0.2), nil, Enum.PartType.Ball)

	props(parent, cf * CFrame.new(0, 6.5, cz), spec.id, a)
	-- продавец на высокой приступке за прилавком, левее середины: по центру
	-- и вровень со столешницей его закрывал товар — голова обязана быть
	-- выше мешков и ящиков
	part(parent, Vector3.new(4, 4.4, 3), cf * CFrame.new(-7.5, 2.8, -2.6), post)
	part(parent, Vector3.new(4.4, 0.4, 3.4), cf * CFrame.new(-7.5, 5.2, -2.6), CAP)
	keeper(parent, cf * CFrame.new(-7.5, 5.4, -2.6), a)

	if opts.zone then
		local ringCF = cf * CFrame.new(0, 0.12, 13) * CFrame.Angles(0, 0, math.rad(90))
		for i, layer in ipairs({
			{ d = 18, t = 0.22, c = a, al = 0.35 }, { d = 16.4, t = 0.26, c = Color3.new(1, 1, 1), al = 0.62 }, { d = 13, t = 0.30, c = a, al = 0.5 },
		}) do
			local disc = neon(parent, Vector3.new(layer.t, layer.d, layer.d), ringCF * CFrame.new(i * 0.05, 0, 0), layer.c, Enum.PartType.Cylinder)
			disc.Transparency = layer.al
		end
	end
	-- КИОСК ТВЁРДЫЙ (владелец, сентябрь 2026: «сделаем витрины физическими,
	-- чтобы игрок сквозь них не мог проходить, а упирался»): настил,
	-- прилавок, стенки, стойки — всё крупное ниже десяти студов. Мелочь
	-- (флажки, банки, гирлянда, круг перед прилавком) остаётся проходимой,
	-- чтобы не цепляться за неё; на стенде (`opts.zone` нет) тоже твёрдо —
	-- по стенду ходят.
	local kids = parent:GetChildren()
	for i = firstNew, #kids do
		local p = kids[i]
		if p:IsA("BasePart") then
			local sz = p.Size
			local low = math.min(sz.X, sz.Y, sz.Z)
			local rel = cf:PointToObjectSpace(p.Position)
			if low >= 0.5 and math.max(sz.X, sz.Y, sz.Z) >= 3 and rel.Y <= 10 and p.Material ~= Enum.Material.Neon then
				p.CanCollide = true
			end
		end
	end
	return subLabel
end

return ShopStand
