--!nocheck
-- КАНДИДАТЫ НА ЯБЛОНЮ И ВИШНЮ ЛУГА (21 сентября 2026; владелец: «левее
-- от яблони с вишней предложи варианты, на что их заменить, — модельки
-- мне вообще не нравятся; по 2 варианта на вишню и 2 на яблоню»).
-- Строит рядом с витриной для видео (workspace.VideoStand, платформа луга
-- на Z −260) СВОЮ плиту левее слота 1 (x −520 … −880) с четырьмя
-- постаментами: APPLE A «Леденец» (одна круглая крона, крупные яблоки
-- на черенках снизу), APPLE B «Ярусы» (три плоских яруса кроны, яблоки
-- по кромкам, ящик у комля), CHERRY A «В цвету» (розовая крона, вишни
-- парами свисают из-под неё), CHERRY B «Гроздь» (крона гроздью из семи
-- шаров, вишни по всей поверхности, корзина). Модели ×2, как на витрине.
-- Тот же кирпичик Common, что у живых растений: выбранный вариант
-- переезжает в src/shared/Plants/Meadow/<Имя>.luau как есть.
--
-- Запуск: копия одним файлом в src/shared/TreeCandidatesTool.luau,
-- загрузчик по Source из песочницы (require → load по ModuleScript),
-- T.build() / T.clear(); файл удалить после (файл, не папку).

local RS = game:GetService("ReplicatedStorage")
local V3 = Vector3.new
local C = Color3.fromRGB
local rad = math.rad

local Common = require(RS.Shared.Plants.Common)
local part, mound, many = Common.part, Common.mound, Common.many
local BALL, CYL, BLOCK = Common.BALL, Common.CYL, Common.BLOCK

local ROOT = "TreeCandidates"
local CZ = -260                -- платформа луга витрины
local FLOOR_TOP = 1.0
local PLANT_DZ, LABEL_DZ = -45, 78
local X0, STEP = -520, 120     -- колонки левее слота 1 (−360)
local SCALE = 2

----------------------------------------------------------------
-- Кандидаты (те же соглашения, что у Meadow/*.luau: return function(m))
----------------------------------------------------------------
local GRASS, GRASS_D = C(104, 206, 78), C(90, 186, 68)

-- APPLE A — «Леденец»: одна большая круглая крона с тремя буграми, толстый
-- ствол с наплывами корней, семь КРУПНЫХ яблок на черенках снизу кроны
local function appleA(m)
	local BARK, BARK_D = C(146, 98, 62), C(112, 74, 46)
	local LEAF, LEAF_D, LEAF_L = C(84, 196, 60), C(56, 160, 52), C(124, 226, 96)
	local RED, RED_L, STEM = C(236, 62, 58), C(255, 120, 100), C(96, 66, 40)
	local RX = 10
	mound(m, RX, GRASS, GRASS_D)
	local G = RX * (0.57 - Common.PAD)
	local H = 26
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(2), 0, rad(-3))
	part(m, CYL, V3(H, 9, 9), base * CFrame.new(0, H / 2, 0) * CFrame.Angles(0, 0, rad(90)), BARK)
	part(m, BALL, V3(12, 5, 12), base * CFrame.new(0, 1.2, 0), BARK)
	for i = 1, 4 do
		local a = i * 1.57 + 0.4
		part(m, BALL, V3(7, 3.8, 4.4), CFrame.new(math.cos(a) * 5.6, G + 0.8, math.sin(a) * 5.6) * CFrame.Angles(0, -a, rad(-18)), BARK_D)
	end
	local top = (base * CFrame.new(0, H, 0)).Position
	local cc = top + V3(0, 14, 0)
	local R = 17
	part(m, BALL, V3(R * 2, R * 2, R * 2), CFrame.new(cc), LEAF)
	part(m, BALL, V3(20, 20, 20), CFrame.new(cc + V3(9, 6, 4)), LEAF_L)
	part(m, BALL, V3(18, 18, 18), CFrame.new(cc + V3(-10, 4, -3)), LEAF_D)
	part(m, BALL, V3(16, 16, 16), CFrame.new(cc + V3(0, 12, 0)), LEAF_L)
	-- яблоки: на нижней половине шара, снаружи, на видимом черенке
	local n = many(7, 5)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.4
		local e = -0.25 - (i % 2) * 0.25
		local dir = V3(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
		local d = 6.2
		local at = cc + dir * (R + d * 0.2)
		part(m, CYL, V3(2.6, 0.5, 0.5), CFrame.lookAt(at + V3(0, d * 0.5 + 1.2, 0), cc) * CFrame.Angles(0, rad(90), 0), STEM)
		part(m, BALL, V3(d, d, d), CFrame.new(at), (i % 3 == 0) and RED_L or RED)
		part(m, BALL, V3(d * 0.42, d * 0.28, d * 0.42), CFrame.new(at + V3(-d * 0.22, d * 0.34, -d * 0.22)), RED_L)
		part(m, BALL, V3(2.4, 0.5, 1.3), CFrame.new(at + V3(1.0, d * 0.5 + 1.2, 0.3)) * CFrame.Angles(0, a, rad(20)), LEAF_L)
	end
	for i, p in ipairs({ { 8, 5 }, { -7, 6.5 } }) do
		part(m, BALL, V3(4.4, 4.4, 4.4), CFrame.new(p[1], G + 1.9, p[2]), (i == 2) and RED_L or RED)
	end
	for i = 1, 4 do
		local a = i * 1.57 + 0.9
		part(m, BALL, V3(3.2, 2.0, 2.6), CFrame.new(math.cos(a) * 9, G + 0.6, math.sin(a) * 9) * CFrame.Angles(0, -a, rad(10)), (i % 2 == 0) and LEAF_L or LEAF)
	end
end

-- APPLE B — «Ярусы»: три плоских яруса кроны один над другим, яблоки
-- сидят ПО КРОМКАМ ярусов (видны сверху и сбоку), ящик с яблоками у комля
local function appleB(m)
	local BARK, BARK_D = C(146, 98, 62), C(112, 74, 46)
	local LEAF, LEAF_D, LEAF_L = C(84, 196, 60), C(56, 160, 52), C(124, 226, 96)
	local RED, RED_L, STEM = C(236, 62, 58), C(255, 120, 100), C(96, 66, 40)
	local WOOD, WOOD_D = C(196, 150, 100), C(150, 108, 70)
	local RX = 10
	mound(m, RX, GRASS, GRASS_D)
	local G = RX * (0.57 - Common.PAD)
	local H = 34
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(-2), 0, rad(4))
	part(m, CYL, V3(H, 8, 8), base * CFrame.new(0, H / 2, 0) * CFrame.Angles(0, 0, rad(90)), BARK)
	part(m, BALL, V3(11, 4.5, 11), base * CFrame.new(0, 1.0, 0), BARK)
	for i = 1, 3 do
		local a = i * 2.1 + 0.3
		part(m, BALL, V3(6, 3.2, 4), CFrame.new(math.cos(a) * 5, G + 0.7, math.sin(a) * 5) * CFrame.Angles(0, -a, rad(-16)), BARK_D)
	end
	local layers = {
		{ y = 16, w = 36, h = 13, col = LEAF_D, apples = 5, s = 5.6 },
		{ y = 26, w = 28, h = 12, col = LEAF, apples = 4, s = 5.2 },
		{ y = 35, w = 18, h = 10, col = LEAF_L, apples = 2, s = 4.8 },
	}
	for k, L in ipairs(layers) do
		local c = (base * CFrame.new((k % 2 == 0) and 2 or -1.5, L.y, (k % 2 == 0) and -1.5 or 1)).Position
		part(m, BALL, V3(L.w, L.h, L.w * 0.94), CFrame.new(c) * CFrame.Angles(0, k * 0.7, rad((k % 2 == 0) and 3 or -3)), L.col)
		part(m, BALL, V3(L.w * 0.6, L.h * 0.55, L.w * 0.55), CFrame.new(c + V3(L.w * 0.12, L.h * 0.28, -L.w * 0.08)), (k == 3) and LEAF_L or L.col:Lerp(LEAF_L, 0.4))
		if k < 3 then
			-- сук от ствола к ярусу выше
			local from = (base * CFrame.new(0, L.y + 2, 0)).Position
			local to = (base * CFrame.new((k % 2 == 0) and -8 or 8, L.y + 8, (k % 2 == 0) and 5 or -5)).Position
			part(m, CYL, V3((to - from).Magnitude, 2.4, 2.4), CFrame.lookAt(from:Lerp(to, 0.5), to) * CFrame.Angles(0, rad(90), 0), BARK_D)
		end
		local n = many(L.apples, math.max(2, L.apples - 1))
		for i = 1, n do
			local a = i / n * math.pi * 2 + k * 0.9
			local r = L.w * 0.42
			local at = c + V3(math.cos(a) * r, L.h * 0.28, math.sin(a) * r * 0.94)
			part(m, BALL, V3(L.s, L.s, L.s), CFrame.new(at), (i % 3 == 0) and RED_L or RED)
			part(m, BALL, V3(L.s * 0.4, L.s * 0.26, L.s * 0.4), CFrame.new(at + V3(-L.s * 0.2, L.s * 0.34, -L.s * 0.2)), RED_L)
			part(m, CYL, V3(1.4, 0.45, 0.45), CFrame.new(at + V3(0, L.s * 0.55 + 0.5, 0)) * CFrame.Angles(0, 0, rad(80)), STEM)
		end
	end
	-- ящик с яблоками
	local bc = V3(9.5, G, 4)
	part(m, BLOCK, V3(7, 4, 5.5), CFrame.new(bc + V3(0, 2, 0)) * CFrame.Angles(0, rad(-20), 0), WOOD)
	part(m, BLOCK, V3(7.4, 0.6, 5.9), CFrame.new(bc + V3(0, 0.6, 0)) * CFrame.Angles(0, rad(-20), 0), WOOD_D)
	part(m, BLOCK, V3(7.4, 0.6, 5.9), CFrame.new(bc + V3(0, 3.7, 0)) * CFrame.Angles(0, rad(-20), 0), WOOD_D)
	for i, o in ipairs({ { -1.6, 0.4 }, { 1.4, -0.6 }, { 0, 1.2 } }) do
		part(m, BALL, V3(3.4, 3.4, 3.4), CFrame.new(bc + V3(o[1], 4.6, o[2])), (i == 2) and RED_L or RED)
	end
	for i = 1, 3 do
		local a = i * 2.1 + 0.6
		part(m, BALL, V3(3.2, 2.0, 2.6), CFrame.new(math.cos(a) * 8.5, G + 0.6, math.sin(a) * 8.5) * CFrame.Angles(0, -a, rad(10)), (i % 2 == 0) and LEAF_L or LEAF)
	end
end

-- CHERRY A — «В цвету»: розовая крона из пяти масс (как сакура), вишни
-- парами свисают из-под кроны на видимых черешках, лепестки на земле
local function cherryA(m)
	local BARK, BARK_D = C(128, 86, 58), C(96, 62, 40)
	local PK, PK_D, PK_L = C(244, 150, 190), C(230, 120, 168), C(255, 196, 220)
	local CHER, CHER_L, STEM = C(214, 30, 62), C(250, 90, 110), C(96, 140, 60)
	local RX = 9.5
	mound(m, RX, GRASS, GRASS_D)
	local G = RX * (0.57 - Common.PAD)
	local H = 24
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(3), 0, rad(-4))
	part(m, CYL, V3(H, 6, 6), base * CFrame.new(0, H / 2, 0) * CFrame.Angles(0, 0, rad(90)), BARK)
	part(m, BALL, V3(8.5, 4, 8.5), base * CFrame.new(0, 1.0, 0), BARK)
	local top = (base * CFrame.new(0, H, 0)).Position
	for _, s in ipairs({ { 1, 0.4 }, { -1, -0.5 } }) do
		local to = top + V3(s[1] * 9, 9, s[2] * 6)
		part(m, CYL, V3((to - top).Magnitude + 1, 3.2, 3.2), CFrame.lookAt(top:Lerp(to, 0.5), to) * CFrame.Angles(0, rad(90), 0), BARK_D)
		part(m, BALL, V3(3.8, 3.8, 3.8), CFrame.new(to), BARK_D)
	end
	local cy = top.Y + 11
	local crown = {
		{ 0, 0, 0, 30, 20, 28, PK },
		{ 9, 4, 6, 22, 15, 20, PK_L },
		{ -10, 3, -4, 22, 15, 20, PK_D },
		{ 2, -3, -11, 20, 13, 18, PK },
		{ -1, 8, 2, 20, 12, 18, PK_L },
		{ 6, -2, 10, 18, 12, 17, PK_D },
	}
	for _, c in ipairs(crown) do
		part(m, BALL, V3(c[4], c[5], c[6]), CFrame.new(c[1], cy + c[2], c[3]) * CFrame.Angles(0, c[1] * 0.1, rad(c[3] * 0.4)), c[7])
	end
	local function skin(dir)
		local best = 0
		for _, c in ipairs(crown) do
			local ck = V3(c[1], c[2], c[3])
			local r = V3(c[4], c[5], c[6]) / 2
			local d, o = dir / r, -ck / r
			local A, B, Cc = d:Dot(d), 2 * o:Dot(d), o:Dot(o) - 1
			local disc = B * B - 4 * A * Cc
			if disc > 0 then best = math.max(best, (-B + math.sqrt(disc)) / (2 * A)) end
		end
		return best
	end
	-- вишни парами из-под кроны: черешок вниз, две ягоды, лист
	local n = many(8, 6)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.5
		local e = -0.55 + (i % 2) * 0.2
		local dir = V3(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
		local root = V3(0, cy, 0) + dir * (skin(dir) - 0.6)
		local fork = root + V3(dir.X * 1.2, -3.2, dir.Z * 1.2)
		part(m, CYL, V3((fork - root).Magnitude + 0.4, 0.5, 0.5), CFrame.lookAt(root:Lerp(fork, 0.5), fork) * CFrame.Angles(0, rad(90), 0), STEM)
		local side = V3(-dir.Z, 0, dir.X).Unit
		for s2 = -1, 1, 2 do
			local at = fork + side * s2 * 1.7 - V3(0, 2.0, 0)
			part(m, CYL, V3((at - fork).Magnitude + 0.3, 0.4, 0.4), CFrame.lookAt(fork:Lerp(at, 0.5), at) * CFrame.Angles(0, rad(90), 0), STEM)
			local d = 3.0
			part(m, BALL, V3(d, d, d), CFrame.new(at), (s2 > 0) and CHER or CHER_L)
			part(m, BALL, V3(1.0, 0.65, 1.0), CFrame.new(at + V3(-0.6, 1.0, -0.6)), C(255, 170, 180))
		end
		part(m, BALL, V3(2.4, 0.5, 1.3), CFrame.new(fork + V3(0.8, 0.6, 0.4)) * CFrame.Angles(0, a, rad(25)), C(104, 210, 96))
	end
	-- лепестки и вишни на земле
	for i = 1, many(8, 5) do
		local a = i * 0.8 + 0.3
		local r = 4 + (i % 3) * 2.2
		part(m, BALL, V3(1.6, 0.4, 1.3), CFrame.new(math.cos(a) * r, G + 0.35, math.sin(a) * r) * CFrame.Angles(0, a, 0), (i % 2 == 0) and PK_L or PK)
	end
	for i = 1, 3 do
		local a = i * 2.2 + 0.9
		part(m, BALL, V3(2.4, 2.4, 2.4), CFrame.new(math.cos(a) * 7.5, G + 1.0, math.sin(a) * 7.5), (i % 2 == 0) and CHER_L or CHER)
	end
end

-- CHERRY B — «Гроздь»: короткий толстый ствол, крона гроздью из семи
-- шаров трёх тонов, вишни парами по всей наружной поверхности, корзина
local function cherryB(m)
	local BARK, BARK_D = C(128, 86, 58), C(96, 62, 40)
	local LEAF, LEAF_D, LEAF_L = C(64, 176, 70), C(44, 140, 60), C(104, 210, 96)
	local CHER, CHER_L, STEM = C(214, 30, 62), C(250, 90, 110), C(96, 140, 60)
	local WOOD, WOOD_D = C(196, 150, 100), C(150, 108, 70)
	local RX = 9.5
	mound(m, RX, GRASS, GRASS_D)
	local G = RX * (0.57 - Common.PAD)
	local H = 16
	part(m, CYL, V3(H, 9, 9), CFrame.new(0, G - 1 + H / 2, 0) * CFrame.Angles(0, 0, rad(90)), BARK)
	for i = 1, 3 do
		local a = i * 2.1 + 0.5
		part(m, BALL, V3(7, 4, 4.6), CFrame.new(math.cos(a) * 5.4, G + 0.9, math.sin(a) * 5.4) * CFrame.Angles(0, -a, rad(-18)), BARK_D)
	end
	local cy = G - 1 + H + 6
	local balls = {
		{ 0, 2, 0, 20, LEAF }, { 10, 0, 3, 16, LEAF_L }, { -10, 0, -2, 16, LEAF_D },
		{ 3, 8, -8, 15, LEAF_L }, { -4, 9, 7, 15, LEAF }, { 1, 15, 1, 14, LEAF_L }, { 8, 6, 9, 13, LEAF_D },
	}
	for _, b in ipairs(balls) do
		part(m, BALL, V3(b[4], b[4], b[4]), CFrame.new(b[1], cy + b[2], b[3]), b[5])
	end
	-- вишни парами на наружной поверхности каждого шара
	local n = many(10, 7)
	for i = 1, n do
		local b = balls[(i % #balls) + 1]
		local bc = V3(b[1], cy + b[2], b[3])
		local a = i * 2.39 + 0.7
		local e = math.sin(i * 1.9) * 0.6
		local dir = V3(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
		local root = bc + dir * (b[4] / 2 - 0.4)
		local fork = root + dir * 1.6 - V3(0, 1.4, 0)
		part(m, CYL, V3((fork - root).Magnitude + 0.3, 0.45, 0.45), CFrame.lookAt(root:Lerp(fork, 0.5), fork) * CFrame.Angles(0, rad(90), 0), STEM)
		local side = V3(-dir.Z, 0, dir.X).Unit
		for s2 = -1, 1, 2 do
			local at = fork + side * s2 * 1.6 + dir * 0.8 - V3(0, 1.4, 0)
			part(m, CYL, V3((at - fork).Magnitude + 0.3, 0.4, 0.4), CFrame.lookAt(fork:Lerp(at, 0.5), at) * CFrame.Angles(0, rad(90), 0), STEM)
			part(m, BALL, V3(3.2, 3.2, 3.2), CFrame.new(at), (s2 > 0) and CHER or CHER_L)
			part(m, BALL, V3(1.1, 0.7, 1.1), CFrame.new(at + V3(-0.65, 1.05, -0.65)), C(255, 170, 180))
		end
	end
	-- корзина с вишнями
	local kc = V3(-9, G, 5)
	part(m, CYL, V3(4.2, 6.5, 6.5), CFrame.new(kc + V3(0, 2.1, 0)) * CFrame.Angles(0, 0, rad(90)), WOOD)
	part(m, CYL, V3(0.7, 7.2, 7.2), CFrame.new(kc + V3(0, 4.0, 0)) * CFrame.Angles(0, 0, rad(90)), WOOD_D)
	part(m, CYL, V3(0.7, 7.2, 7.2), CFrame.new(kc + V3(0, 1.2, 0)) * CFrame.Angles(0, 0, rad(90)), WOOD_D)
	part(m, CYL, V3(7.5, 0.6, 0.6), CFrame.new(kc + V3(0, 5.6, 0)) * CFrame.Angles(0, 0, 0), WOOD_D)
	for i = 1, 5 do
		local a = i * 1.257
		part(m, BALL, V3(2.6, 2.6, 2.6), CFrame.new(kc + V3(math.cos(a) * 1.7, 4.6 + (i % 2) * 0.6, math.sin(a) * 1.7)), (i % 2 == 0) and CHER_L or CHER)
	end
	for i = 1, 4 do
		local a = i * 1.57 + 1.1
		part(m, BALL, V3(3.0, 1.8, 2.4), CFrame.new(math.cos(a) * 8.5, G + 0.5, math.sin(a) * 8.5) * CFrame.Angles(0, -a, rad(12)), LEAF_L)
	end
end

local CANDIDATES = {
	{ key = "AppleA", fn = appleA, title = "APPLE A · LOLLIPOP", note = "одна крона, крупные яблоки" },
	{ key = "AppleB", fn = appleB, title = "APPLE B · TIERS", note = "три яруса, яблоки по кромкам" },
	{ key = "CherryA", fn = cherryA, title = "CHERRY A · BLOSSOM", note = "розовая крона, вишни снизу" },
	{ key = "CherryB", fn = cherryB, title = "CHERRY B · BUNCH", note = "гроздь шаров, вишни везде" },
}

----------------------------------------------------------------
-- Плита и постаменты (как у витрины)
----------------------------------------------------------------
local function mk(parent, name, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape == "cyl" then p.Shape = Enum.PartType.Cylinder end
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local function label(parent, text, color)
	local sx, sz = parent.Size.X, parent.Size.Z
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(sz * 8, sx * 8)
	gui.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromOffset(sx * 8, sz * 8)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Rotation = 90
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.BuilderSansBold
	t.TextScaled = true
	t.TextColor3 = color or C(240, 240, 248)
	t.Text = text
	t.Parent = gui
	local s = Instance.new("UIStroke")
	s.Thickness = 6
	s.Color = C(10, 10, 14)
	s.Parent = t
end

local function tag(parent, at, text, color)
	local p = Instance.new("Part")
	p.Name = "Tag"
	p.Anchored, p.CanCollide, p.Transparency = true, false, 1
	p.Size = V3(1, 1, 1)
	p.Position = at
	p.Parent = parent
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromScale(52, 6.5)
	b.MaxDistance = 520
	b.AlwaysOnTop = false
	b.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.BuilderSansBold
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color or C(255, 228, 140)
	t.Parent = b
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = C(8, 8, 12)
	s.Parent = t
end

local T = {}

function T.clear()
	local r = workspace:FindFirstChild(ROOT)
	if r then r:Destroy() end
	return "снесено"
end

function T.build()
	T.clear()
	local root = Instance.new("Folder")
	root.Name = ROOT
	root.Parent = workspace
	local n = #CANDIDATES
	local plateX = n * STEP + 100
	local cx = X0 - (n - 1) * STEP / 2
	local light, dark = C(96, 150, 70), C(60, 96, 46)
	local top = mk(root, "Plate", "block", V3(plateX, 2, 330), CFrame.new(cx, FLOOR_TOP - 1, CZ), light, Enum.Material.Slate)
	top.CanCollide = true
	mk(root, "Plinth", "block", V3(plateX + 12, 8, 342), CFrame.new(cx, FLOOR_TOP - 6, CZ), dark, Enum.Material.Slate)
	mk(root, "Podium", "block", V3(plateX - 30, 20, 300), CFrame.new(cx, FLOOR_TOP - 16 - 10, CZ), dark:Lerp(C(0, 0, 0), 0.45), Enum.Material.Slate)
	local hdr = mk(root, "Header", "block", V3(math.min(560, plateX - 80), 1.2, 40), CFrame.new(cx, FLOOR_TOP + 0.6, CZ + 135), dark:Lerp(C(0, 0, 0), 0.35))
	label(hdr, "CANDIDATES · APPLE & CHERRY", C(250, 246, 236))
	local out = {}
	local prev = Common.detail
	Common.detail = 1
	for i, cnd in ipairs(CANDIDATES) do
		local x = X0 - (i - 1) * STEP
		local padCol = C(136, 142, 156)
		local padPart = mk(root, "Pad" .. i, "cyl", V3(3.6, 40, 40), CFrame.new(x, FLOOR_TOP + 1.8, CZ + PLANT_DZ) * CFrame.Angles(0, 0, rad(90)), padCol)
		padPart.CanCollide = true
		mk(root, "Rim", "cyl", V3(0.8, 43, 43), CFrame.new(x, FLOOR_TOP + 0.4, CZ + PLANT_DZ) * CFrame.Angles(0, 0, rad(90)), padCol:Lerp(C(0, 0, 0), 0.45))
		local pl = mk(root, "Plate" .. i, "block", V3(104, 1.2, 16), CFrame.new(x, FLOOR_TOP + 0.6, CZ + LABEL_DZ), dark:Lerp(C(0, 0, 0), 0.35))
		label(pl, cnd.title, C(250, 246, 236))
		local model = Instance.new("Model")
		model.Name = "Cand_" .. cnd.key
		local ok, err = pcall(cnd.fn, model)
		if not ok then
			out[#out + 1] = cnd.key .. " FAILED: " .. tostring(err)
			model:Destroy()
		else
			model.WorldPivot = CFrame.new()
			local box = model:GetBoundingBox()
			model.WorldPivot = CFrame.new(box.Position)
			local ground = model:GetAttribute("GroundY")
			local _, sz = model:GetBoundingBox()
			model:SetAttribute("Sink", ground and math.max(0, ground - (box.Position.Y - sz.Y / 2)) or 0)
			model:ScaleTo(SCALE)
			Common.seat(model, padPart)
			model.Parent = root
			local cf, size = model:GetBoundingBox()
			tag(root, V3(x, cf.Position.Y + size.Y / 2 + 14, CZ + PLANT_DZ), cnd.title, C(255, 228, 140))
			local cnt = 0
			for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") then cnt += 1 end end
			out[#out + 1] = string.format("%s: %d деталей, высота %.0f", cnd.key, cnt, size.Y / SCALE)
		end
	end
	Common.detail = prev
	return table.concat(out, "\n")
end

return T
