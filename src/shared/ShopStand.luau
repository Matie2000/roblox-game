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

--
-- МУЛЬТЯШНЫЙ КИОСК (21 сентября 2026; владелец: «и магазины» — вся карта
-- переведена в стиль Pet Simulator, см. docs/cartoon-style.md). Тот же
-- вход и выход (build(parent, spec, cf, opts) → подпись подзаголовка),
-- те же товар и продавец, но формы — скруглённые меши из
-- ServerStorage.CartoonMeshes (на клиенте их нет — тогда обычные детали),
-- материалы — только SmoothPlastic и Neon: `part` любой другой материал
-- сводит к SmoothPlastic. Из чего собран: скруглённая лавандовая площадка,
-- прилавок-«подушка» в цвет лавки с кремовой столешницей, четыре кремовые
-- стойки с шапками и светящимися шарами на передних, ПОЛОСАТЫЙ НАВЕС
-- с фестонами по краю, вывеска на двух столбиках над навесом (с тыла та
-- же), кадки с цветами по бокам, пара ящиков с одной стороны (не зеркально).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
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
local GLYPH = { market = "money", upgrades = "bag", trails = "trail", lifts = "lift", gear = "bat", premium = "R$" }
-- меловая табличка на фасаде: не повтор подзаголовка, а зазывалка
local CHALK_TEXT = { market = "BEST PRICES!", upgrades = "MORE ROOM ↑", trails = "×1.2 … ×4.6", lifts = "SQUAT & GROW", gear = "BAT +1 · VS PLAYERS", premium = "BOOSTS · R$" }

local function lighten(c, k) return c:Lerp(Color3.new(1, 1, 1), k) end
local function darken(c, k) return c:Lerp(INK, k) end

local function part(parent, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color or CREAM
	-- мультяшный стиль: фактурных материалов нет, только плоский цвет и неон
	p.Material = (material == Enum.Material.Neon) and Enum.Material.Neon or Enum.Material.SmoothPlastic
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
	elseif id == "lifts" then
		-- ГИРИ ВМЕСТО КОЛЕСА (26 сентября 2026; владелец: «переработать магазин,
		-- чтобы там было не колесо, а гиря»): две гири разного размера — шар,
		-- ручка дугой из трёх брусков, светлая полоса с числом, — и гантель
		-- на стойке
		local function kettle(at, r, col)
			part(parent, Vector3.new(r * 2, r * 2, r * 2), at * CFrame.new(0, r, 0), col, nil, Enum.PartType.Ball)
			part(parent, Vector3.new(r * 0.35, r * 2.02, r * 2.02), at * CFrame.new(0, r * 1.05, 0), lighten(col, 0.35), nil, Enum.PartType.Cylinder).CFrame = at * CFrame.new(0, r * 1.05, 0) * UPRIGHT
			part(parent, Vector3.new(r * 0.32, r * 0.9, r * 0.32), at * CFrame.new(-r * 0.62, r * 2.1, 0), INK)
			part(parent, Vector3.new(r * 0.32, r * 0.9, r * 0.32), at * CFrame.new(r * 0.62, r * 2.1, 0), INK)
			part(parent, Vector3.new(r * 1.56, r * 0.32, r * 0.32), at * CFrame.new(0, r * 2.5, 0), INK)
		end
		part(parent, Vector3.new(6.4, 0.4, 2.2), y * CFrame.new(0.8, 0.2, 0), WOOD_D, Enum.Material.Wood)
		kettle(y * CFrame.new(-0.9, 0.4, 0), 1.2, accent)
		kettle(y * CFrame.new(2.0, 0.4, 0), 0.8, Color3.fromRGB(236, 96, 80))
		-- гантель на стойке справа
		part(parent, Vector3.new(0.5, 2.6, 0.5), y * CFrame.new(4.6, 1.3, 0), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder).CFrame = y * CFrame.new(4.6, 1.3, 0) * UPRIGHT
		part(parent, Vector3.new(3.2, 0.36, 0.36), y * CFrame.new(4.6, 2.8, 0), STEEL, Enum.Material.Metal, Enum.PartType.Cylinder)
		for k = -1, 1, 2 do
			part(parent, Vector3.new(0.5, 1.4, 1.4), y * CFrame.new(4.6 + k * 1.3, 2.8, 0), INK, nil, Enum.PartType.Cylinder)
		end
	end
end

-- Скруглённые меши: bevel — фаска, blob — ком; без шаблонов (клиент) —
-- обычные детали той же формы
local function rounded(kind, parent, size, cf, color, material)
	local store = ServerStorage:FindFirstChild("CartoonMeshes")
	local tmpl = store and store:FindFirstChild(kind)
	if not tmpl then
		return part(parent, size, cf, color, material)
	end
	local p = tmpl:Clone()
	p.Size, p.CFrame = size, cf
	p.Color = color or CREAM
	p.Material = (material == Enum.Material.Neon) and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CastShadow = true, false, true
	p.Parent = parent
	return p
end
local function bevel(parent, size, cf, color, material) return rounded("bevel", parent, size, cf, color, material) end
local function blob(parent, size, cf, color, material) return rounded("blob", parent, size, cf, color, material) end

local LAVENDER = Color3.fromRGB(206, 212, 240)
local GLOW = Color3.fromRGB(96, 205, 255)
local IRON = Color3.fromRGB(72, 78, 104)
local FLOWERS = { Color3.fromRGB(255, 118, 168), Color3.fromRGB(255, 220, 84), Color3.fromRGB(250, 250, 250), Color3.fromRGB(150, 190, 255) }

-- opts.zone — рисовать ли круг подхода (стенд да, площадь сама ставит
-- свой с атрибутами). Возвращает подпись-подзаголовок вывески.
function ShopStand.build(parent: Instance, spec, cf: CFrame, opts)
	opts = opts or {}
	local a = spec.accent
	local rng = Random.new(#spec.id * 7 + (spec.x and math.floor(spec.x) or 0))
	local W, D = 30, 18
	local firstNew = #parent:GetChildren() + 1

	----------------------------------------------------------------
	-- площадка: скруглённая плита, утоплена в плитку
	----------------------------------------------------------------
	bevel(parent, Vector3.new(W + 2, 1.0, D + 2), cf * CFrame.new(0, 0.3, 0), LAVENDER)
	bevel(parent, Vector3.new(22, 0.3, 5), cf * CFrame.new(0, 0.9, 6.0), lighten(a, 0.5))            -- коврик

	----------------------------------------------------------------
	-- прилавок-«подушка»
	----------------------------------------------------------------
	local cz = 2.4
	bevel(parent, Vector3.new(24, 4.8, 6), cf * CFrame.new(0, 3.1, cz), a)
	bevel(parent, Vector3.new(24.4, 1.2, 0.9), cf * CFrame.new(0, 3.2, cz + 3.1), lighten(a, 0.5))  -- светлая полоса по фасаду
	bevel(parent, Vector3.new(25.6, 0.9, 7.2), cf * CFrame.new(0, 5.85, cz), CAP)                   -- столешница
	-- три круглые «кнопки» на фасаде — просто ради мультяшности
	for _, dx in ipairs({ -8, 0, 8 }) do
		blob(parent, Vector3.new(2.2, 2.2, 0.8), cf * CFrame.new(dx, 2.0, cz + 3.2), lighten(a, 0.3))
	end
	-- табличка-зазывалка на фасаде
	local chalk = bevel(parent, Vector3.new(7.4, 2.4, 0.5), cf * CFrame.new(-6.2, 4.4, cz + 3.25) * CFrame.Angles(0, 0, math.rad(-4)), CREAM)
	do
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		gui.Parent = chalk
		local t = Instance.new("TextLabel")
		t.Size, t.Position = UDim2.fromScale(0.9, 0.7), UDim2.fromScale(0.05, 0.15)
		t.BackgroundTransparency, t.TextScaled = 1, true
		t.Font, t.TextColor3 = Enum.Font.FredokaOne, darken(a, 0.35)
		t.Text = CHALK_TEXT[spec.id] or (spec.sub or "")
		t.Parent = gui
	end
	-- товар на столешнице, касса, продавец
	local top = cf * CFrame.new(0, 6.3, cz)
	props(parent, top, spec.id, a)
	bevel(parent, Vector3.new(2.4, 1.6, 2.0), cf * CFrame.new(9.6, 7.1, cz), IRON)
	blob(parent, Vector3.new(2.0, 0.6, 1.4), cf * CFrame.new(9.6, 8.0, cz - 0.2), lighten(a, 0.4))
	bevel(parent, Vector3.new(5, 1.0, 3.2), cf * CFrame.new(-3.2, 1.3, -1.6), lighten(a, 0.2))       -- приступка
	keeper(parent, cf * CFrame.new(-3.2, 1.8, -1.6), a)

	----------------------------------------------------------------
	-- стойки: кремовые цилиндры с шапкой, на передних светящиеся шары
	----------------------------------------------------------------
	-- навес наклонён к покупателю: передние стойки короче задних, навес
	-- лежит на них; шары-фонари под навесом на передних стойках
	local ay = 14.2
	local tiltA = math.rad(14)
	for _, dx in ipairs({ -13, 13 }) do
		for _, dz in ipairs({ -6.6, 6.6 }) do
			local H = ay - dz * math.sin(tiltA) - 0.35 - 0.8
			local c = part(parent, Vector3.new(H, 1.7, 1.7), cf * CFrame.new(dx, 0.8 + H / 2, dz) * UPRIGHT, CAP, nil, Enum.PartType.Cylinder)
			c.CanCollide = true
			-- светящихся шаров на стойках нет (владелец, 21 сентября 2026:
			-- «свет по контуру не нравится» — и с магазинов тоже)
		end
	end

	----------------------------------------------------------------
	-- полосатый навес с фестонами: шесть полос, наклон к покупателю
	----------------------------------------------------------------
	local awn = cf * CFrame.new(0, ay, 0.6) * CFrame.Angles(tiltA, 0, 0)
	for i = 0, 5 do
		local x = -12.5 + i * 5
		local tone = (i % 2 == 0) and a or CREAM
		bevel(parent, Vector3.new(5.1, 0.7, 15), awn * CFrame.new(x, 0, 0), tone)
		blob(parent, Vector3.new(5.1, 1.4, 2.6), awn * CFrame.new(x, -0.2, 7.6), tone)               -- фестон
	end
	bevel(parent, Vector3.new(31, 1.4, 1.8), awn * CFrame.new(0, 0.4, -7.2), darken(a, 0.25))       -- конёк

	----------------------------------------------------------------
	-- вывеска над навесом на двух столбиках, с тыла та же
	----------------------------------------------------------------
	local sy = ay + 6.0
	for _, dx in ipairs({ -9, 9 }) do
		part(parent, Vector3.new(4.2, 0.8, 0.8), cf * CFrame.new(dx, sy - 3.2, -4.0) * UPRIGHT, darken(a, 0.35), nil, Enum.PartType.Cylinder)
	end
	local board = bevel(parent, Vector3.new(24, 6.4, 1.4), cf * CFrame.new(0, sy, -4.0), darken(a, 0.55))
	bevel(parent, Vector3.new(25.2, 7.4, 1.0), cf * CFrame.new(0, sy, -4.4), lighten(a, 0.1))          -- рамка
	local subLabel = sign(board, spec.title, spec.sub, a, GLYPH[spec.id] or spec.glyph)
	local back = bevel(parent, Vector3.new(24, 6.4, 0.8), cf * CFrame.new(0, sy, -5.2), darken(a, 0.55))
	sign(back, spec.title, spec.sub, a, GLYPH[spec.id] or spec.glyph, { face = Enum.NormalId.Front })
	for _, dx in ipairs({ -12.6, 12.6 }) do
		blob(parent, Vector3.new(1.4, 1.4, 1.4), cf * CFrame.new(dx, sy + 3.4, -4.2), lighten(a, 0.2))   -- шишки по углам вывески, без свечения
	end

	----------------------------------------------------------------
	-- бока: кадки с цветами, с одной стороны ещё ящики — не зеркально
	----------------------------------------------------------------
	for _, dx in ipairs({ -15.5, 15.5 }) do
		bevel(parent, Vector3.new(3.4, 2.6, 3.4), cf * CFrame.new(dx, 1.9, 5.0), darken(a, 0.2))
		bevel(parent, Vector3.new(2.8, 0.4, 2.8), cf * CFrame.new(dx, 3.2, 5.0), Color3.fromRGB(118, 76, 44))
		local col = FLOWERS[rng:NextInteger(1, #FLOWERS)]
		for k = 1, 4 do
			local ang = k * 1.57 + rng:NextNumber(0, 0.5)
			blob(parent, Vector3.new(1.2, 1.0, 1.2), cf * CFrame.new(dx + math.cos(ang) * 0.8, 3.9, 5.0 + math.sin(ang) * 0.8), (k == 1) and FLOWERS[rng:NextInteger(1, #FLOWERS)] or col)
		end
	end
	local side = (rng:NextNumber() < 0.5) and -1 or 1
	bevel(parent, Vector3.new(3.0, 3.0, 3.0), cf * CFrame.new(side * 14.2, 2.3, -3.6) * CFrame.Angles(0, math.rad(12), 0), Color3.fromRGB(214, 166, 104))
	bevel(parent, Vector3.new(2.4, 2.4, 2.4), cf * CFrame.new(side * 14.4, 5.0, -3.4) * CFrame.Angles(0, math.rad(-8), 0), WOOD)
	local barrelCF = cf * CFrame.new(-side * 14.2, 2.6, -3.2) * UPRIGHT
	part(parent, Vector3.new(3.6, 3.2, 3.2), barrelCF, WOOD, nil, Enum.PartType.Cylinder)
	part(parent, Vector3.new(0.5, 3.5, 3.5), barrelCF * CFrame.new(-1.0, 0, 0), IRON, nil, Enum.PartType.Cylinder)
	part(parent, Vector3.new(0.5, 3.5, 3.5), barrelCF * CFrame.new(1.0, 0, 0), IRON, nil, Enum.PartType.Cylinder)

	if opts.zone then
		local ringCF = cf * CFrame.new(0, 0.2, 13) * UPRIGHT
		for i, layer in ipairs({ { d = 18, t = 0.22, c = a, tr = 0.35 }, { d = 16.4, t = 0.26, c = Color3.new(1, 1, 1), tr = 0.62 }, { d = 13, t = 0.3, c = a, tr = 0.5 } }) do
			local disc = neon(parent, Vector3.new(layer.t, layer.d, layer.d), ringCF * CFrame.new(i * 0.05, 0, 0), layer.c, Enum.PartType.Cylinder)
			disc.Transparency = layer.tr
		end
	end

	-- ТВЁРДОСТЬ: крупное и низкое — площадка, прилавок, стойки, кадки,
	-- ящики, продавец; навес, вывеска, шары и мелочь проходимы.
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
