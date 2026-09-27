--!nocheck
-- МУЛЬТЯШНАЯ БАЗА — первый шаг переделки всей карты под стиль Pet Simulator
-- (21 сентября 2026; владелец по скринам PS99: «полностью переделай дизайн,
-- начиная с карты, базы: яркий, мультяшный, без 90 градусов, всё в одном
-- стиле, детали друг в друге не лежат и не подлагивают»).
--
-- Что делает T.build():
--   • земля базы — ОДНА плита SmoothPlastic лаймовой травы (56 полос Grass
--     снесены) с бесшовной текстурой мягких точек на верхней грани;
--   • стены базы (Map.Walls, тела остаются — коллизия и Bounds) красятся
--     в тёмный песчаник, брусья поверх снесены, а лицо одевается
--     «утёсом»: два ряда чанков-валунов (скруглённые блоки, ряд шире ряда),
--     зелёная скруглённая шапка поверх, круглые массивы на углах и у проёма,
--     деревья и кусты на шапке — как скалы с травой в PS99;
--   • ТЕРРАСЫ за стенами: два объёмных яруса утёса с зелёными шапками
--     ступенями вверх и наружу, деревья и кусты на каждом; у коридора
--     передняя стена кончается лесенкой вниз;
--   • крепость и башни Scenery/0_base снесены целиком;
--   • тропа камнями на базе снесена, вместо неё ШИРОКАЯ лавандовая дорожка
--     со скруглёнными концами и белым пунктиром по кромкам: аллея от спавна
--     до площади и шесть веток к крыльцу каждого огорода;
--   • площадь — те же две плиты, но скруглённые меши лавандового тона;
--   • деревья-«капли» (ствол-цилиндр + три скруглённых кома листвы), кусты
--     и камни вдоль стен и у площади.
-- Всё новое лежит в Map.Scenery.0_base.cartoon, проходимо (кроме дорожек,
-- по ним ходят: они на 0.3 выше травы). Имён Block/Talus/Pier/… (Masonry
-- делает их твёрдыми) не использует.
--
-- Скруглённые меши — шаблоны в ServerStorage.CartoonMeshes: `bevel`
-- (Creator Store 9239461546, мягкая фаска — плиты, дорожки, чанки утёса)
-- и `blob` (9448180254, большой радиус — листва, кусты, камни, углы).
-- MeshId из скрипта не задаётся — только клон шаблона, Size тянет меш.
--
-- Правило стыков: НИ ОДНОЙ ПАРЫ КОМПЛАНАРНЫХ ГРАНЕЙ на виду. Всё, что
-- лежит на земле, утоплено на 0.2; шапки соседних стен разной высоты,
-- перекрытие в углу спрятано в угловой массив; чанки рядов не касаются
-- гранями (зазор 1, в зазоре видна тёмная стена — это шов).
--
-- Запуск: копия одним файлом в src/shared/CartoonBaseTool.luau (Rojo),
-- из песочницы MCP — загрузчик по Source:
--   local function load(ms) local f = loadstring(ms.Source)
--     setfenv(f, setmetatable({ script = ms, require = function(m) return load(m) end }, { __index = getfenv() }))
--     return f() end
--   local T = load(game.ReplicatedStorage.Shared.CartoonBaseTool)
--   print(T.build())    -- всё; T.build({ walls = true }) — только стены,
--                       -- { terraces = true } — террасы, { gate = true } — вход, и т. д.
--   print(T.clear())    -- снести модель cartoon (старое не вернёт — Ctrl+Z)
-- Файл из src/shared удалить после (файл, не папку).

local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local CHS = game:GetService("ChangeHistoryService")
local V3 = Vector3.new
local C = Color3.fromRGB
local rad = math.rad

-- Палитра PS99 (под наш свет: Brightness 3 и Grade поднимут ещё)
local PAL = {
	grass = C(104, 206, 78),
	grassDots = C(168, 240, 132),
	path = C(156, 166, 224),
	pathRim = C(134, 144, 204),
	dash = C(255, 255, 255),
	wall = C(150, 116, 78), -- тёмная стена в швах между чанками
	cliff = { C(226, 188, 132), C(206, 164, 108), C(236, 200, 146), C(216, 176, 120), C(196, 150, 96) },
	cap = C(96, 200, 72),
	trunk = C(146, 98, 62),
	leaf = { C(84, 196, 60), C(112, 222, 84), C(140, 236, 106) },
	bush = { C(90, 204, 68), C(120, 226, 92) },
	rock = { C(150, 160, 196), C(128, 138, 178) },
}
local TEX_DOTS = "rbxassetid://140616373326751"

local MAP = workspace:WaitForChild("Map")
local L = MAP.Layout
local HALF = L:GetAttribute("BaseHalfWidth") or 240      -- внутренняя грань боковых стен
local Z0 = L:GetAttribute("BaseZ0") or 36                 -- внутренняя грань задней стены
local WALL_H = L:GetAttribute("WallHeight") or 36
local BASE_Z1 = L:GetAttribute("BaseZ1") or 528          -- порог (528 с 21 сентября 2026, было 576)
local FRONT_Z = BASE_Z1 - 3.2                             -- внутренняя грань передней стены
-- полупроём в передней стене: с 21 сентября 2026 — 78, во всю ширину
-- коридора (владелец: «открой так, чтобы игрок свободно пробегал возле
-- стенки»); прежние 51.6 — атрибут Layout.GateHalf, если его нет
local GATE_X = L:GetAttribute("GateHalf") or 51.6
-- ОДНА ШИРИНА на все три полки террас за стенами (владелец по кадру
-- сверху: «и тут ширина одинаковая должна быть»): полка шапки стены,
-- полка первого и полка второго яруса — по LEDGE от лица до лица;
-- высота ярусов одна (TIER_H) — подъёмы лесенки ровные. Шапка стены
-- (cliffRun) и террасы считают от этих двух чисел
local LEDGE, TIER_H = 22, 20
local GROUND_Z1 = BASE_Z1 - 7.2                           -- край земли базы (дальше обод площади и порог)
local GROUND_TOP = 0

local T = {}

----------------------------------------------------------------
-- Кирпичики
----------------------------------------------------------------
local function tmpl(kind)
	local f = SS:FindFirstChild("CartoonMeshes")
	local m = f and f:FindFirstChild(kind)
	if not m then
		error("ServerStorage.CartoonMeshes." .. kind .. " не найден — вставить меши из Creator Store (см. шапку)")
	end
	return m
end

local function finish(p, parent, name, color, solid)
	p.Name = name
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanQuery = solid == true
	p.CanTouch = false
	p.CastShadow = true
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function bevel(parent, name, size, cf, color, solid)
	local p = tmpl("bevel"):Clone()
	p.Size, p.CFrame = size, cf
	return finish(p, parent, name, color, solid)
end

local function blob(parent, name, size, cf, color, solid)
	local p = tmpl("blob"):Clone()
	p.Size, p.CFrame = size, cf
	return finish(p, parent, name, color, solid)
end

local function box(parent, name, size, cf, color, solid)
	local p = Instance.new("Part")
	p.Size, p.CFrame = size, cf
	return finish(p, parent, name, color, solid)
end

local function cyl(parent, name, d, h, cf, color, solid)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = V3(h, d, d)
	p.CFrame = cf * CFrame.Angles(0, 0, rad(90)) -- стоймя
	return finish(p, parent, name, color, solid)
end

local function pick(rng, list)
	return list[rng:NextInteger(1, #list)]
end

-- лёгкий наклон: ничего не стоит ровно (владелец: «чтобы фигуры не ровно стояли»)
local function tilt(rng, deg)
	return CFrame.Angles(rad(rng:NextNumber(-deg, deg)), rng:NextNumber(0, math.pi * 2), rad(rng:NextNumber(-deg, deg)))
end

-- Дерево-«капля»: ствол и три скруглённых кома листвы, ярусами вверх и чуть
-- вбок; s — масштаб (1 = 18 студов в высоту).
-- ДЕРЕВО (26 сентября 2026; владелец: «деревья как-то модернизировать …
-- чтобы не было симметрии, чтобы было более живое»). Одна «стопка из трёх
-- капель» на всю базу читалась штамповкой — теперь у кроны четыре силуэта:
--   drop  — прежние три яруса капли;
--   round — крупный ком и 5–7 комьев поменьше вокруг, светлая макушка;
--   tall  — тополь: четыре сужающихся кома столбом, ствол ниже;
--   wide  — зонт: плоский ком на вилке из двух ветвей, комья по кромке.
-- Горизонтальный размах у всех ~7.5·s (на нём держится расстановка
-- на террасах), разница — в профиле. Низ кроны темнее, верх светлее.
local SHAPES = { "drop", "round", "round", "tall", "wide", "wide" }
local function tree(parent, pos, s, rng, th, shape)
	th = th or PAL
	shape = shape or th.shape or pick(rng, SHAPES)
	local m = Instance.new("Model")
	m.Name = "Tree"
	m.Parent = parent
	local trunkH = (shape == "tall" and 6.2 or shape == "wide" and 9.6 or 8) * s
	-- ствол с наклоном до 6°, крона уезжает вслед за макушкой
	local lean = rad(rng:NextNumber(2, 6))
	local leanA = rng:NextNumber(0, math.pi * 2)
	local frame = CFrame.new(pos) * CFrame.Angles(0, -leanA, 0) * CFrame.Angles(0, 0, -lean) * CFrame.Angles(0, leanA, 0)
	local dark = th.trunk:Lerp(C(0, 0, 0), 0.22)
	local tw = (shape == "tall" and 2.6 or 3.2) * s
	cyl(m, "Trunk", tw, trunkH + 1, frame * CFrame.new(0, trunkH / 2 - 0.5, 0), th.trunk)
	-- наплыв корней и пояс коры: голый цилиндр читался трубой в земле
	for i = 1, 4 do
		local a = leanA + i * math.pi / 2 + rng:NextNumber(-0.3, 0.3)
		blob(m, "Root", V3(2.0, 1.5, 3.0) * s,
			CFrame.new(pos + V3(math.cos(a) * 1.7 * s, 0.5 * s, math.sin(a) * 1.7 * s))
				* CFrame.Angles(0, -a, rad(12)), th.trunk)
	end
	cyl(m, "Bark", tw + 0.15 * s, 0.6 * s, frame * CFrame.new(0, trunkH * 0.46, 0), dark)
	pos = pos + V3(math.cos(leanA), 0, math.sin(leanA)) * math.sin(lean) * trunkH
	local yaw = rng:NextNumber(0, math.pi * 2)
	local L1, L2, L3 = th.leaf[1], th.leaf[2], th.leaf[3]
	local hi = L3:Lerp(C(255, 255, 255), 0.16)
	local blobs = {}
	local function lb(name, size, c, col)
		blob(m, name, size, CFrame.new(c) * tilt(rng, 8), col)
		table.insert(blobs, { c = c, d = math.min(size.X, size.Z) })
	end
	if shape == "wide" then
		-- вилка: две ветви вверх-врозь, зонт лежит на них
		for k = 0, 1 do
			local a = yaw + k * math.pi + rng:NextNumber(-0.25, 0.25)
			local bl = 5.2 * s
			blob(m, "Limb", V3(bl, 1.3 * s, 1.3 * s),
				CFrame.new(pos + V3(math.cos(a) * bl * 0.34, trunkH + 0.9 * s, math.sin(a) * bl * 0.34))
					* CFrame.Angles(0, -a, rad(38)), th.trunk)
		end
		local cy = trunkH + 3.6 * s
		lb("Leaf1", V3(15, 6.8, 14.4) * s, pos + V3(0, cy, 0), L2)
		local k = rng:NextInteger(4, 6)
		for i = 1, k do
			local a = yaw + i * 2 * math.pi / k + rng:NextNumber(-0.35, 0.35)
			local d = rng:NextNumber(5.2, 6.6) * s
			lb("Leaf", V3(d, d * 0.72, d), pos + V3(math.cos(a) * 4.6 * s, cy - rng:NextNumber(1.2, 2.2) * s, math.sin(a) * 4.6 * s), L1)
		end
		for i = 1, 2 do
			local a = yaw + i * 2.6
			local d = rng:NextNumber(6.5, 8) * s
			lb("LeafTop", V3(d, d * 0.6, d), pos + V3(math.cos(a) * 2 * s, cy + 2.4 * s, math.sin(a) * 2 * s), i == 1 and L3 or hi)
		end
	elseif shape == "tall" then
		for i = 1, 4 do
			local t = (i - 1) / 3
			local d = (9.6 - 4.8 * t) * s
			local a = yaw + i * 1.9
			local off = (i == 1 or i == 4) and 0 or 0.8 * s
			lb("Leaf" .. i, V3(d, 7.4 * s, d * rng:NextNumber(0.9, 1.05)),
				pos + V3(math.cos(a) * off, trunkH + 2.2 * s + (i - 1) * 5.2 * s, math.sin(a) * off),
				i == 1 and L1 or i == 4 and hi or (i == 2 and L2 or L3))
		end
		for i = 1, 3 do
			local a = yaw + i * 2.09 + rng:NextNumber(-0.3, 0.3)
			local d = rng:NextNumber(3.8, 4.8) * s
			lb("Tuft", V3(d, d * 0.85, d), pos + V3(math.cos(a) * 3.8 * s, trunkH + rng:NextNumber(4, 11) * s, math.sin(a) * 3.8 * s), L2)
		end
	elseif shape == "round" then
		local cy = trunkH + 5.2 * s
		lb("Leaf1", V3(12.4, 10.4, 12) * s, pos + V3(0, cy, 0), L2)
		local k = rng:NextInteger(5, 7)
		for i = 1, k do
			local a = yaw + i * 2 * math.pi / k + rng:NextNumber(-0.3, 0.3)
			local d = rng:NextNumber(6.4, 7.8) * s
			local y = rng:NextNumber(-3.2, 2.4) * s
			lb("Leaf", V3(d, d * 0.84, d), pos + V3(math.cos(a) * 3.8 * s, cy + y, math.sin(a) * 3.8 * s),
				y < -1 * s and L1 or (y > 1 * s and L3 or L2))
		end
		lb("LeafTop", V3(7, 5.4, 7) * s, pos + V3(math.cos(yaw) * 1.2 * s, cy + 5 * s, math.sin(yaw) * 1.2 * s), hi)
	else
		local ba = yaw + rng:NextNumber(0, math.pi)
		local bl = 5.4 * s
		blob(m, "Branch", V3(bl, 1.1 * s, 1.1 * s),
			CFrame.new(pos + V3(math.cos(ba) * bl * 0.45, trunkH - 2.4 * s, math.sin(ba) * bl * 0.45))
				* CFrame.Angles(0, -ba, rad(24)), th.trunk)
		local tiers = {
			{ d = 15 * s, h = 9 * s, y = trunkH - 1.5 * s, off = 0 },
			{ d = 12 * s, h = 8 * s, y = trunkH + 4.5 * s, off = 2.4 * s },
			{ d = 8.5 * s, h = 6 * s, y = trunkH + 9.5 * s, off = 1.2 * s },
		}
		for i, t in ipairs(tiers) do
			local a = yaw + i * 2.1
			local off = V3(math.cos(a) * t.off, 0, math.sin(a) * t.off)
			lb("Leaf" .. i, V3(t.d, t.h, t.d * rng:NextNumber(0.9, 1.05)), pos + off + V3(0, t.y + t.h / 2, 0), th.leaf[i])
		end
	end
	-- плоды СНАРУЖИ кроны (по лучу от оси ствола через ком), мох у комля,
	-- опавшая листва
	local fruit = th.fruit
	if fruit == nil and th == PAL then fruit = C(226, 62, 58) end
	if fruit then
		for i = 1, 5 do
			local b = blobs[rng:NextInteger(1, #blobs)]
			local h = V3(b.c.X - pos.X, 0, b.c.Z - pos.Z)
			local a = yaw * 1.7 + i * 1.31
			local dir = h.Magnitude > 0.5 and h.Unit or V3(math.cos(a), 0, math.sin(a))
			blob(m, "Fruit", V3(1.5, 1.5, 1.5) * s,
				CFrame.new(b.c + dir * b.d * 0.47 + V3(0, rng:NextNumber(-1, 0.6) * s, 0)), fruit)
		end
	end
	blob(m, "Moss", V3(6.5, 1.0, 5.5) * s, CFrame.new(pos + V3(0, 0.25, 0)) * tilt(rng, 6), L1:Lerp(C(0, 0, 0), 0.12))
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(3.5, 7) * s
		blob(m, "Litter", V3(1.6, 0.3, 1.2) * s,
			CFrame.new(pos + V3(math.cos(a) * r, 0.2, math.sin(a) * r)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
			th.leaf[rng:NextInteger(1, #th.leaf)])
	end
	return m
end

-- ДЕРЕВЬЯ С ЛОКАЦИЙ для террас (владелец: «сделай деревья разными — возьми
-- с разных локаций, которые стоят как декорации на локациях с семечками»):
-- палитры и формы сняты с tools/build-cartoon-zones.lua — капля луга
-- в тонах луга, джунглей, сакуры, неба, кристаллов, космоса и «осень»
-- (палитра листвы океана), пальма, дерево-великан джунглей с корнями
-- и плоскими ярусами, большой гриб. Смешиваются `mixTree` по весам.
local TREE_TH = {
	meadow = PAL,
	jungle = { trunk = C(112, 74, 46), leaf = { C(38, 128, 48), C(58, 158, 64), C(88, 186, 84) } },
	sakura = { trunk = C(120, 82, 60), leaf = { C(240, 150, 190), C(250, 175, 205), C(255, 200, 222) } },
	autumn = { trunk = C(120, 90, 60), leaf = { C(255, 130, 140), C(255, 170, 90), C(255, 210, 110) } },
	crystal = { trunk = C(150, 180, 230), leaf = { C(120, 200, 255), C(170, 140, 255), C(210, 230, 255) } },
	sky = { trunk = C(196, 150, 100), leaf = { C(110, 218, 122), C(150, 236, 150), C(196, 246, 184) } },
	cosmos = { trunk = C(120, 110, 170), leaf = { C(90, 200, 230), C(160, 120, 255), C(220, 140, 255) } },
	tropics = { trunk = C(160, 110, 70), leaf = { C(92, 190, 80), C(120, 210, 96), C(150, 226, 116) } },
}
local MUSH_BIG = { C(240, 70, 60), C(255, 170, 60), C(120, 150, 255), C(200, 90, 230) }

local function palm(parent, pos, s, rng, th)
	local m = Instance.new("Model")
	m.Name = "Palm"
	m.Parent = parent
	local h = 13 * s
	local lean = rng:NextNumber(-0.12, 0.12)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local top = pos + V3(math.cos(yaw) * lean * h, h, math.sin(yaw) * lean * h)
	local mid = (pos + top) / 2
	local t = Instance.new("Part")
	t.Shape = Enum.PartType.Cylinder
	t.Size = V3(h + 1, 2.4 * s, 2.4 * s)
	t.CFrame = CFrame.lookAt(mid, top) * CFrame.Angles(0, rad(90), 0)
	finish(t, m, "Trunk", th.trunk)
	blob(m, "Crown", V3(3.6, 3.0, 3.6) * s, CFrame.new(top), th.leaf[1])
	for i = 1, 5 do
		local a = yaw + i * (math.pi * 2 / 5)
		local len = 9 * s
		local c = top + V3(math.cos(a) * len * 0.45, 0.6 * s, math.sin(a) * len * 0.45)
		blob(m, "Leaf", V3(len, 1.4 * s, 3.2 * s), CFrame.new(c) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-18)), th.leaf[(i % 2) + 2])
	end
	return m
end

local function jungleTree(parent, pos, s, rng, th)
	local m = Instance.new("Model")
	m.Name = "JungleTree"
	m.Parent = parent
	local h = rng:NextNumber(12, 17) * s
	local lean = rad(rng:NextNumber(1, 5))
	local leanA = rng:NextNumber(0, math.pi * 2)
	local frame = CFrame.new(pos) * CFrame.Angles(0, -leanA, 0) * CFrame.Angles(0, 0, -lean) * CFrame.Angles(0, leanA, 0)
	cyl(m, "Trunk", 3.6 * s, h + 1, frame * CFrame.new(0, h / 2 - 0.5, 0), th.trunk)
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Root", V3(4.2 * s, 1.6 * s, 1.6 * s), CFrame.new(pos + V3(math.cos(a) * 2.6 * s, 0.5, math.sin(a) * 2.6 * s)) * CFrame.Angles(0, -a, rad(-14)), th.trunk)
	end
	local top = pos + V3(math.cos(leanA), 0, math.sin(leanA)) * math.sin(lean) * h
	local tiers = rng:NextInteger(3, 4)
	for i = 1, tiers do
		local t = (i - 1) / (tiers - 1)
		local d = (24 - t * 12) * s
		local hh = (5.5 - t * 1.5) * s
		local y = h - 3 * s + (i - 1) * 4.2 * s
		local a = rng:NextNumber(0, math.pi * 2)
		local off = V3(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0, 3) * s * (1 - t)
		blob(m, "Canopy", V3(d, hh, d * rng:NextNumber(0.85, 1.0)), CFrame.new(top + off + V3(0, y, 0)) * tilt(rng, 5), th.leaf[math.min(3, i)])
	end
	return m
end

local function bigMushroom(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "BigMushroom"
	m.Parent = parent
	local h = rng:NextNumber(7, 12) * s
	local lean = rad(rng:NextNumber(-7, 7))
	cyl(m, "Stem", 3.2 * s, h, CFrame.new(pos + V3(0, h / 2 - 0.3, 0)) * CFrame.Angles(0, 0, lean), C(240, 226, 200))
	pos = pos + V3(-math.sin(lean) * h, 0, 0)
	local cd = rng:NextNumber(10, 14) * s
	local col = pick(rng, MUSH_BIG)
	blob(m, "Cap", V3(cd, cd * 0.5, cd), CFrame.new(pos + V3(0, h - 0.3 + cd * 0.16, 0)) * tilt(rng, 9), col)
	local skirt = blob(m, "Gills", V3(cd * 0.7, 1.2 * s, cd * 0.7), CFrame.new(pos + V3(0, h - 0.6, 0)), C(255, 240, 200))
	skirt.Material = Enum.Material.Neon
	for i = 1, 5 do
		local a = i * 1.26 + rng:NextNumber(0, 0.8)
		local rr = cd * rng:NextNumber(0.15, 0.36)
		blob(m, "Dot", V3(1.6, 0.6, 1.6) * s, CFrame.new(pos + V3(math.cos(a) * rr, h - 0.3 + cd * 0.36 - rr * 0.22, math.sin(a) * rr)), C(250, 250, 250))
	end
	return m
end

-- дерево наугад из наборов локаций; s — масштаб капли луга, остальные
-- приведены к её росту
local MIX = {
	{ 3, function(p, pos, s, rng) return tree(p, pos, s, rng, TREE_TH.meadow) end },
	{ 2, function(p, pos, s, rng) return tree(p, pos, s, rng, TREE_TH.sakura) end },
	{ 2, function(p, pos, s, rng) return jungleTree(p, pos, s * 0.85, rng, TREE_TH.jungle) end },
	{ 2, function(p, pos, s, rng) return palm(p, pos, s * 1.1, rng, TREE_TH.tropics) end },
	{ 2, function(p, pos, s, rng) return bigMushroom(p, pos, s * 1.3, rng) end },
	{ 1, function(p, pos, s, rng) return tree(p, pos, s, rng, TREE_TH.autumn) end },
	{ 1, function(p, pos, s, rng) return tree(p, pos, s, rng, TREE_TH.sky) end },
	{ 1, function(p, pos, s, rng) return tree(p, pos, s, rng, TREE_TH.crystal) end },
	{ 1, function(p, pos, s, rng) return tree(p, pos, s, rng, TREE_TH.cosmos) end },
	{ 1, function(p, pos, s, rng) return tree(p, pos, s, rng, TREE_TH.jungle) end },
}
local MIX_TOTAL = 0
for _, e in ipairs(MIX) do MIX_TOTAL += e[1] end
local function mixTree(parent, pos, s, rng)
	local r = rng:NextNumber(0, MIX_TOTAL)
	for _, e in ipairs(MIX) do
		r -= e[1]
		if r <= 0 then return e[2](parent, pos, s, rng) end
	end
	return MIX[1][2](parent, pos, s, rng)
end

local function bush(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "Bush"
	m.Parent = parent
	local n = rng:NextInteger(3, 4)
	for i = 1, n do
		local d = (4.5 + rng:NextNumber(0, 2)) * s
		local a = rng:NextNumber(0, math.pi * 2)
		local r = (i == 1) and 0 or 1.8 * s
		blob(m, "Leaf", V3(d, d * 0.75, d), CFrame.new(pos + V3(math.cos(a) * r, d * 0.75 / 2 - 0.3, math.sin(a) * r)) * tilt(rng, 10),
			pick(rng, PAL.bush))
	end
	-- веточки и подстилка, у половины кустов ягоды
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		cyl(m, "Twig", 0.4 * s, 3.4 * s,
			CFrame.new(pos + V3(math.cos(a) * 1.2 * s, 1.7 * s, math.sin(a) * 1.2 * s))
				* CFrame.Angles(0, -a, rad(rng:NextNumber(10, 26))), PAL.trunk)
	end
	blob(m, "Base", V3(5.6, 0.9, 4.8) * s, CFrame.new(pos + V3(0, 0.3, 0)) * tilt(rng, 8), PAL.bush[#PAL.bush]:Lerp(C(0, 0, 0), 0.18))
	if rng:NextNumber() < 0.5 then
		local col = pick(rng, { C(226, 62, 58), C(255, 150, 80), C(150, 110, 220) })
		for i = 1, 5 do
			local a = i * 1.26 + rng:NextNumber(0, 1)
			local rr = rng:NextNumber(1.2, 2.2) * s
			blob(m, "Berry", V3(1.0, 0.9, 1.0) * s,
				CFrame.new(pos + V3(math.cos(a) * rr, rng:NextNumber(2.4, 3.6) * s, math.sin(a) * rr)), col)
		end
	end
	return m
end

local function rock(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "Rock"
	m.Parent = parent
	local col = pick(rng, PAL.rock)
	local d = (2.2 + rng:NextNumber(0, 1.6)) * s
	blob(m, "Body", V3(d, d * 0.62, d * rng:NextNumber(0.8, 1.2)),
		CFrame.new(pos + V3(0, d * 0.65 / 2 - 0.4, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), col)
	blob(m, "Chip", V3(d * 0.5, d * 0.34, d * 0.44),
		CFrame.new(pos + V3(d * 0.3, d * 0.42, -d * 0.2)) * tilt(rng, 22), col:Lerp(C(255, 255, 255), 0.18))
	if rng:NextNumber() < 0.6 then
		blob(m, "Moss", V3(d * 0.7, d * 0.18, d * 0.6),
			CFrame.new(pos + V3(-d * 0.1, d * 0.56, 0)) * tilt(rng, 10), C(108, 176, 96))
	end
	for i = 1, rng:NextInteger(2, 3) do
		local a = rng:NextNumber(0, math.pi * 2)
		local dd = d * rng:NextNumber(0.16, 0.3)
		blob(m, "Pebble", V3(dd, dd * 0.6, dd * 0.9),
			CFrame.new(pos + V3(math.cos(a) * d * 0.8, dd * 0.3, math.sin(a) * d * 0.8)) * tilt(rng, 20), col)
	end
	return m
end

-- Цветы: пятачок травы и 4–6 цветных комочков на нём
local FLOWER = { C(255, 118, 168), C(255, 220, 84), C(250, 250, 250), C(150, 190, 255), C(255, 150, 80) }
local function flowers(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "Flowers"
	m.Parent = parent
	local n = rng:NextInteger(5, 7)
	local col = pick(rng, FLOWER)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(0, 0.6)
		local r = rng:NextNumber(0.8, 2.4) * s
		local d = rng:NextNumber(1.1, 1.6) * s
		local c = pos + V3(math.cos(a) * r, 0, math.sin(a) * r)
		local hh = rng:NextNumber(1.1, 1.7) * s
		cyl(m, "Stem", 0.36 * s, hh, CFrame.new(c + V3(0, hh * 0.45, 0)), PAL.leaf[2])
		local top = c + V3(0, hh, 0)
		local cc = (rng:NextNumber() < 0.75) and col or pick(rng, FLOWER)
		-- венчик из шести лепестков: один шарик на стебле читался почкой
		if d > 1.2 * s then
			for k = 1, 6 do
				local pa = k * math.pi / 3 + a
				blob(m, "Petal", V3(d * 0.62, d * 0.3, d * 0.42),
					CFrame.new(top + V3(math.cos(pa) * d * 0.34, 0, math.sin(pa) * d * 0.34)) * CFrame.Angles(0, -pa, 0), cc)
			end
			blob(m, "Core", V3(d * 0.44, d * 0.34, d * 0.44), CFrame.new(top + V3(0, d * 0.1, 0)), C(255, 236, 140))
		else
			blob(m, "Bloom", V3(d, d * 0.8, d), CFrame.new(top), cc)
		end
	end
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Leaf", V3(2.2, 0.35, 1.2) * s,
			CFrame.new(pos + V3(math.cos(a) * 1.4 * s, 0.25, math.sin(a) * 1.4 * s)) * CFrame.Angles(0, -a, rad(8)), PAL.leaf[1])
	end
	return m
end

local function stump(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "Stump"
	m.Parent = parent
	local d, h = 3.6 * s, 1.8 * s
	cyl(m, "Wood", d, h, CFrame.new(pos + V3(0, h / 2 - 0.2, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), PAL.trunk)
	-- годовые кольца на срезе, корни, трутовик и мох
	cyl(m, "Top", d * 0.86, 0.3, CFrame.new(pos + V3(0, h - 0.1, 0)), C(214, 168, 112))
	cyl(m, "Ring", d * 0.58, 0.34, CFrame.new(pos + V3(0, h - 0.02, 0)), C(226, 186, 132))
	cyl(m, "Core", d * 0.26, 0.38, CFrame.new(pos + V3(0, h + 0.04, 0)), C(198, 150, 98))
	for i = 1, 3 do
		local a = i * 2.1 + rng:NextNumber(0, 0.8)
		blob(m, "Root", V3(1.8, 1.0, 2.6) * s,
			CFrame.new(pos + V3(math.cos(a) * 1.9 * s, 0.4 * s, math.sin(a) * 1.9 * s)) * CFrame.Angles(0, -a, rad(10)), PAL.trunk)
	end
	if rng:NextNumber() < 0.6 then
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Shelf", V3(2.4, 0.5, 1.6) * s,
			CFrame.new(pos + V3(math.cos(a) * d * 0.5, h * 0.6, math.sin(a) * d * 0.5)) * CFrame.Angles(0, -a, 0), C(226, 176, 120))
	end
	blob(m, "Moss", V3(d * 0.9, 0.5, d * 0.7), CFrame.new(pos + V3(0, h - 0.1, 0)) * tilt(rng, 8), C(108, 176, 96))
	return m
end

local MUSH = { C(240, 70, 60), C(255, 170, 60), C(120, 150, 255) }
local function mushroom(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "Mushroom"
	m.Parent = parent
	local h = 2.0 * s
	cyl(m, "Stem", 1.0 * s, h, CFrame.new(pos + V3(0, h / 2 - 0.2, 0)) * CFrame.Angles(0, 0, rad(rng:NextNumber(-8, 8))), C(246, 236, 214))
	blob(m, "Volva", V3(1.7, 0.7, 1.7) * s, CFrame.new(pos + V3(0, 0.25 * s, 0)), C(238, 228, 204))
	cyl(m, "Ring", 1.6 * s, 0.34 * s, CFrame.new(pos + V3(0, h * 0.72, 0)), C(252, 244, 226))
	local cd = 2.8 * s
	local capY = h - 0.2 + cd * 0.2
	blob(m, "Cap", V3(cd, cd * 0.6, cd), CFrame.new(pos + V3(0, capY, 0)) * tilt(rng, 12), pick(rng, MUSH))
	cyl(m, "Gills", cd * 0.82, 0.3 * s, CFrame.new(pos + V3(0, capY - cd * 0.22, 0)), C(255, 240, 216))
	for i = 1, 4 do
		local a = i * 1.6 + rng:NextNumber(0, 1)
		blob(m, "Dot", V3(0.7, 0.4, 0.7) * s, CFrame.new(pos + V3(math.cos(a) * cd * 0.28, capY + cd * 0.22, math.sin(a) * cd * 0.28)), C(250, 250, 250))
	end
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Tuft", V3(1.4, 0.8, 1.0) * s,
			CFrame.new(pos + V3(math.cos(a) * 1.3 * s, 0.35, math.sin(a) * 1.3 * s)) * tilt(rng, 12), C(104, 206, 78))
	end
	return m
end

-- Фонарь у аллеи: столбик, рожок, светящийся шар (без PointLight — бюджет ламп)
local function lamp(parent, pos, side)
	local m = Instance.new("Model")
	m.Name = "Lamp"
	m.Parent = parent
	local h = 9
	local iron = C(72, 78, 104)
	cyl(m, "Base", 2.2, 0.8, CFrame.new(pos + V3(0, 0.2, 0)), iron)
	cyl(m, "Pole", 1.0, h, CFrame.new(pos + V3(0, h / 2, 0)), iron)
	blob(m, "Arm", V3(3.2, 0.7, 0.7), CFrame.new(pos + V3(-side * 1.3, h - 0.3, 0)), iron)
	blob(m, "Cup", V3(2.4, 1.0, 2.4), CFrame.new(pos + V3(-side * 2.4, h - 0.9, 0)), iron)
	-- шар НЕ светится (27 сентября 2026; владелец: «фонарики на территории
	-- с огородами пусть будут, просто пусть не светятся»): тёплый пластик
	blob(m, "Glow", V3(2.0, 2.0, 2.0), CFrame.new(pos + V3(-side * 2.4, h - 1.9, 0)), C(255, 230, 160))
	return m
end

-- Пруд: голубая скруглённая плита в земле, обод из камней, кувшинки
local function pond(parent, pos, rx, rz, rng)
	local m = Instance.new("Model")
	m.Name = "Pond"
	m.Parent = parent
	bevel(m, "Bank", V3(rx * 2 + 3, 1.0, rz * 2 + 3), CFrame.new(pos + V3(0, -0.15, 0)), C(214, 176, 124))
	local w = bevel(m, "Water", V3(rx * 2, 0.8, rz * 2), CFrame.new(pos + V3(0, 0.05, 0)), C(96, 190, 236))
	w.Transparency = 0.15
	local n = math.floor((rx + rz) * 1.2)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local c = pos + V3(math.cos(a) * (rx + 0.6), 0, math.sin(a) * (rz + 0.6))
		local d = rng:NextNumber(1.6, 3.0)
		blob(m, "Stone", V3(d, d * 0.6, d * rng:NextNumber(0.8, 1.2)), CFrame.new(c + V3(0, d * 0.3 - 0.1, 0)) * CFrame.Angles(0, a, 0), pick(rng, PAL.rock))
	end
	for i = 1, 3 do
		local c = pos + V3(rng:NextNumber(-rx * 0.6, rx * 0.6), 0.5, rng:NextNumber(-rz * 0.6, rz * 0.6))
		cyl(m, "Lily", rng:NextNumber(1.8, 2.6), 0.2, CFrame.new(c), PAL.leaf[2])
		if i == 1 then
			blob(m, "Bloom", V3(1.2, 0.9, 1.2), CFrame.new(c + V3(0, 0.5, 0)), FLOWER[1])
		end
	end
	return m
end

-- Дорожка по ломаной pts: скруглённые плиты между точками и диски в узлах
-- (стыки не рвутся), белый пунктир по обеим кромкам каждого звена (у узлов
-- не кладётся — там звенья сходятся под углом). skip — список {z0, z1},
-- где пунктир не кладётся (стык с веткой). Твёрдая: по ней ходят.
local function path(parent, name, pts, width, dy, skip)
	dy = dy or 0
	skip = skip or {}
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local d = b - a
		local len = d.Magnitude
		local u = d.Unit
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(V3(mid.X, GROUND_TOP + 0.05 + dy, mid.Z), V3(b.X, GROUND_TOP + 0.05 + dy, b.Z))
		bevel(m, "Slab", V3(width, 0.5, len + 0.6), cf, PAL.path, true)
		if i > 1 then
			local j = cyl(m, "Joint", width + 1.0, 0.5, CFrame.new(a.X, GROUND_TOP + 0.06 + dy, a.Z), PAL.path, true)
			j.CanQuery = true
		end
		local side = V3(-u.Z, 0, u.X)
		local margin = (i == 1) and 3 or width / 2 + 1
		local marginB = (i == #pts - 1) and 3 or width / 2 + 1
		local usable = len - margin - marginB
		local dashN = math.floor((usable + 3.2) / 6.4)
		if dashN >= 1 then
			local start = margin + (usable - (dashN - 1) * 6.4) / 2
			for k = 0, dashN - 1 do
				local c = a + u * (start + k * 6.4)
				local skipped = false
				for _, r in ipairs(skip) do
					if c.Z > r[1] - 1.6 and c.Z < r[2] + 1.6 then skipped = true end
				end
				if not skipped then
					for _, sgn in ipairs({ -1, 1 }) do
						local q = c + side * sgn * (width / 2 - 1.4)
						box(m, "Dash", V3(0.9, 0.2, 3.2), CFrame.lookAt(V3(q.X, GROUND_TOP + 0.38 + dy, q.Z), V3(q.X + u.X, GROUND_TOP + 0.38 + dy, q.Z + u.Z)), PAL.dash)
					end
				end
			end
		end
	end
	return m
end

-- Живая изгородь: ряд кустов от a до b
local function hedge(parent, a, b, rng)
	local m = Instance.new("Model")
	m.Name = "Hedge"
	m.Parent = parent
	local d = (b - a)
	local len = d.Magnitude
	local u = d.Unit
	local s = 0
	while s < len do
		local w = rng:NextNumber(4.2, 5.6)
		local c = a + u * (s + w / 2)
		blob(m, "Leaf", V3(w, w * 0.8, w * 0.9), CFrame.new(c + V3(0, w * 0.4 - 0.3, 0)) * tilt(rng, 8), pick(rng, PAL.bush))
		s = s + w * 0.8
	end
	return m
end

-- Скамейка: сиденье, спинка, две ножки
local function bench(parent, pos, yaw, rng)
	local m = Instance.new("Model")
	m.Name = "Bench"
	m.Parent = parent
	local f = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	local wood, iron = C(196, 140, 86), C(72, 78, 104)
	bevel(m, "Seat", V3(6.4, 0.6, 2.0), f * CFrame.new(0, 2.0, 0), wood)
	bevel(m, "Back", V3(6.4, 1.8, 0.5), f * CFrame.new(0, 3.3, -0.9) * CFrame.Angles(rad(-10), 0, 0), wood)
	for _, dx in ipairs({ -2.4, 2.4 }) do
		bevel(m, "Leg", V3(0.7, 2.0, 1.8), f * CFrame.new(dx, 0.9, 0), iron)
	end
	return m
end

-- Клумба: скруглённая грядка с цветами
local function flowerbed(parent, pos, yaw, rng)
	local m = Instance.new("Model")
	m.Name = "Flowerbed"
	m.Parent = parent
	local f = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	bevel(m, "Rim", V3(9, 1.2, 4.2), f * CFrame.new(0, 0.4, 0), C(206, 150, 92))
	bevel(m, "Soil", V3(8.2, 0.5, 3.4), f * CFrame.new(0, 0.95, 0), C(118, 76, 44))
	local col = pick(rng, FLOWER)
	for i = 1, 5 do
		local x = -3.2 + (i - 1) * 1.6
		local d = rng:NextNumber(1.1, 1.5)
		local c = f * CFrame.new(x + rng:NextNumber(-0.3, 0.3), 1.0, rng:NextNumber(-0.9, 0.9))
		cyl(m, "Stem", 0.36, 1.2, c * CFrame.new(0, 0.6, 0), PAL.leaf[2])
		blob(m, "Bloom", V3(d, d * 0.8, d), c * CFrame.new(0, 1.4, 0), (rng:NextNumber() < 0.7) and col or pick(rng, FLOWER))
	end
	return m
end

-- Указатель: столб и две дощечки в разные стороны
local function signpost(parent, pos, rng)
	local m = Instance.new("Model")
	m.Name = "Signpost"
	m.Parent = parent
	cyl(m, "Pole", 0.9, 7.0, CFrame.new(pos + V3(0, 3.3, 0)), C(146, 98, 62))
	local a = rng:NextNumber(0, math.pi * 2)
	bevel(m, "Board", V3(5.4, 2.0, 0.6), CFrame.new(pos + V3(0, 5.6, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(1.2, 0, 0), C(214, 166, 104))
	bevel(m, "Board", V3(4.4, 1.6, 0.6), CFrame.new(pos + V3(0, 3.7, 0)) * CFrame.Angles(0, a + 2.2, 0) * CFrame.new(1.0, 0, 0), C(190, 134, 82))
	return m
end

-- Белый пунктир по прямоугольнику (x0..x1, z0..z1) на высоте y, с пропусками
local function dashedRect(parent, x0, x1, z0, z1, y, skips, inset)
	inset = inset or 1.2
	local m = Instance.new("Model")
	m.Name = "Border"
	m.Parent = parent
	local function line(a, b)
		local d = b - a
		local len = d.Magnitude
		local u = d.Unit
		local n = math.floor((len - 3) / 6.4)
		if n < 1 then return end
		local start = (len - (n - 1) * 6.4) / 2
		for k = 0, n - 1 do
			local c = a + u * (start + k * 6.4)
			local ok = true
			for _, r in ipairs(skips or {}) do
				if c.X > r[1] and c.X < r[2] and c.Z > r[3] and c.Z < r[4] then ok = false end
			end
			if ok then
				box(m, "Dash", V3(0.9, 0.2, 3.2), CFrame.lookAt(V3(c.X, y, c.Z), V3(c.X + u.X, y, c.Z + u.Z)), PAL.dash)
			end
		end
	end
	line(V3(x0 + inset, 0, z0 + inset), V3(x1 - inset, 0, z0 + inset))
	line(V3(x0 + inset, 0, z1 - inset), V3(x1 - inset, 0, z1 - inset))
	line(V3(x0 + inset, 0, z0 + inset), V3(x0 + inset, 0, z1 - inset))
	line(V3(x1 - inset, 0, z0 + inset), V3(x1 - inset, 0, z1 - inset))
	return m
end

----------------------------------------------------------------
-- Утёс по стене: run = { a = Vector3, b = Vector3, n = Vector3 (внутрь) }
----------------------------------------------------------------
local function cliffRun(parent, run, rng, capH)
	local m = Instance.new("Model")
	m.Name = "Cliff"
	m.Parent = parent
	local a, b, n = run.a, run.b, run.n
	local dir = (b - a)
	local len = dir.Magnitude
	local u = dir.Unit
	local alongX = math.abs(u.X) > 0.5
	local IN = 4.5 -- на сколько чанк уходит в тело стены
	local function place(s, out, y, l, h, color)
		-- s — от a вдоль стены, out — вынос лица чанка от лица стены внутрь;
		-- чанк тянется от -IN (в стене) до +out, центр на (out - IN) / 2;
		-- чуть повёрнут и чуть выше/ниже соседа — швы не в линию
		local depth = out + IN
		local c = a + u * s + n * ((out - IN) / 2)
		local size = alongX and V3(l, h, depth) or V3(depth, h, l)
		-- поворот только вокруг вертикали и малый, по высоте ±0.25: иначе
		-- чанки заходили друг в друга (владелец: «чтобы не налазило»)
		local jitter = CFrame.Angles(0, rad(rng:NextNumber(-1.2, 1.2)), 0)
		return bevel(m, "Chunk", size, CFrame.new(c.X, y + rng:NextNumber(-0.25, 0.25), c.Z) * jitter, color)
	end
	-- три ряда чанков-валунов: нижний выносится сильнее, соседние чанки
	-- в ряду выносятся по-разному (грани не на одной плоскости — тени
	-- рисуют швы), между рядами шов 1.0 (ряды НЕ перекрываются), швы рядов
	-- не совпадают
	local H = WALL_H
	local rows = {
		{ y0 = -1.5, y1 = H * 0.36 - 0.5, outs = { 3.0, 4.6, 3.8, 5.2 }, lmin = 14, lmax = 28, gap = 1.4, start = 0 },
		{ y0 = H * 0.36 + 0.5, y1 = H * 0.69 - 0.5, outs = { 1.8, 3.2, 2.4, 3.8 }, lmin = 12, lmax = 26, gap = 1.4, start = rng:NextNumber(7, 13) },
		{ y0 = H * 0.69 + 0.5, y1 = H + 0.3, outs = { 1.0, 2.2, 1.6, 2.8 }, lmin = 10, lmax = 24, gap = 1.4, start = rng:NextNumber(3, 9) },
	}
	for _, row in ipairs(rows) do
		local s = row.start
		local lastOut
		if s > row.gap + 3 then
			local l0 = s - row.gap
			lastOut = pick(rng, row.outs)
			place(l0 / 2, lastOut, (row.y0 + row.y1) / 2, l0, row.y1 - row.y0, pick(rng, PAL.cliff))
		end
		while s < len - 3 do
			local l = math.min(rng:NextNumber(row.lmin, row.lmax), len - s)
			local out = pick(rng, row.outs)
			if out == lastOut then
				out = pick(rng, row.outs)
			end
			lastOut = out
			place(s + l / 2, out, (row.y0 + row.y1) / 2, l, row.y1 - row.y0, pick(rng, PAL.cliff))
			s = s + l + row.gap
		end
	end
	-- шапка: зелёная скруглённая плита поверх стены: 3.6 внутрь от лица
	-- (верхний ряд выступает до 2.8 — при 2.6 кромка шапки ложилась в одну
	-- плоскость с гранью чанка и мерцала) и 9.5 наружу (на ней стоит полоса
	-- первого яруса террас: её чанки на 5.6…7.4 от лица) — ширина 13.1,
	-- центр на 2.95 за лицом
	-- ПОЛКА ШАПКИ СТЕНЫ той же ширины, что полки ярусов (LEDGE): от +3.6
	-- внутрь до LEDGE + 1.5 наружу (под чанки полосы первого яруса);
	-- опора под навесом — тело первого яруса от тела стены (terraceRun)
	local capW = LEDGE + 5.1
	local capC = (a + b) / 2 - n * ((LEDGE - 2.1) / 2)
	-- боковые стены (шапка 3.0) — на 0.5 ниже: на углах навесы шапок
	-- соседних стен перекрываются, низ и верх не должны совпасть (3.4 → 35.6/39.0,
	-- 3.0 → 35.1/38.1)
	local lift = (capH < 3.2) and -0.5 or 0
	bevel(m, "Cap", alongX and V3(len + 2, capH, capW) or V3(capW, capH, len + 2), CFrame.new(capC.X, WALL_H + capH / 2 - 0.4 + lift, capC.Z), PAL.cap)
	-- крупные валуны, вросшие в лицо стены на разной высоте, и травяные
	-- клоки, свисающие с кромки шапки — утёс не читается плиткой
	local bs = rng:NextNumber(20, 50)
	while bs < len - 14 do
		local d = rng:NextNumber(9, 15)
		local y = rng:NextNumber(6, WALL_H - 8)
		local c = a + u * bs + n * (d * 0.32)
		blob(m, "Boulder", V3(d, d * 0.8, d * 0.9), CFrame.new(c.X, y, c.Z) * tilt(rng, 16), pick(rng, PAL.cliff))
		bs = bs + rng:NextNumber(55, 95)
	end
	local gs = rng:NextNumber(6, 22)
	while gs < len - 6 do
		local c = a + u * gs + n * rng:NextNumber(2.4, 3.6)
		local d = rng:NextNumber(3.2, 5.2)
		blob(m, "Tuft", V3(d, d * 0.6, d * 0.8), CFrame.new(c.X, WALL_H + capH - 0.4 + d * 0.3 - 0.3, c.Z) * tilt(rng, 8), pick(rng, PAL.bush))
		gs = gs + rng:NextNumber(14, 34)
	end
	-- убранство на полке шапки (как на полках ярусов): кусты, камни, цветы
	-- на 4…14 наружу от лица — до чанков полосы первого яруса (LEDGE − 2.4)
	-- не достают; первые 14 студов свободны — там столб-башня входа
	local capTop = WALL_H + capH - 0.4 + lift
	local ls = rng:NextNumber(14, 30)
	while ls < len - 14 do
		local roll = rng:NextNumber()
		if roll < 0.45 then
			local sc = rng:NextNumber(0.8, 1.1)
			local c = a + u * ls - n * rng:NextNumber(5, LEDGE - 8 - 5 * sc)
			bush(m, V3(c.X, capTop - 0.5, c.Z), sc, rng)
		elseif roll < 0.78 then
			local sc = rng:NextNumber(0.9, 1.3)
			local c = a + u * ls - n * rng:NextNumber(4, LEDGE - 7 - 2 * sc)
			rock(m, V3(c.X, capTop - 0.4, c.Z), sc, rng)
		else
			local c = a + u * ls - n * rng:NextNumber(5, LEDGE - 9)
			flowers(m, V3(c.X, capTop - 0.5, c.Z), rng:NextNumber(1.0, 1.3), rng)
		end
		ls = ls + rng:NextNumber(22, 46)
	end
	-- валуны и кусты у подножия
	local s = rng:NextNumber(8, 20)
	while s < len - 8 do
		local c = a + u * s + n * rng:NextNumber(5, 9)
		local roll = rng:NextNumber()
		if roll < 0.45 then
			local d = rng:NextNumber(5, 9)
			blob(m, "Boulder", V3(d, d * 0.8, d * rng:NextNumber(0.8, 1.2)), CFrame.new(c.X, d * 0.8 / 2 - 0.8, c.Z) * tilt(rng, 12), pick(rng, PAL.cliff))
		elseif roll < 0.8 then
			bush(m, V3(c.X, GROUND_TOP, c.Z), rng:NextNumber(0.8, 1.2), rng)
		else
			rock(m, V3(c.X, GROUND_TOP, c.Z), rng:NextNumber(0.8, 1.3), rng)
		end
		s = s + rng:NextNumber(22, 40)
	end
	-- деревьев на шапке стены больше нет: крона с шапки в 10 студов врастала
	-- в полосу первого яруса за ней (владелец: «фигуры налазят друг на друга»),
	-- деревья живут на террасах
	return m
end

-- Угловой массив: круглый столб выше стены, с зелёной макушкой
local function cornerMass(parent, pos, rng, d)
	local m = Instance.new("Model")
	m.Name = "Corner"
	m.Parent = parent
	local h = WALL_H + 9
	blob(m, "Mass", V3(d, h, d), CFrame.new(pos.X, h / 2 - 1.5, pos.Z) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), pick(rng, PAL.cliff))
	blob(m, "Top", V3(d * 0.78, 5, d * 0.78), CFrame.new(pos.X, h - 1.5 + 1.2, pos.Z), PAL.cap)
	return m
end

----------------------------------------------------------------
-- ТЕРРАСЫ ЗА СТЕНАМИ БАЗЫ (21 сентября 2026; владелец по скрину PS99:
-- «попробуй что-то на стены добавить на территории огородов — посмотри,
-- что оно так ярусами сделано; хочу так же, но только на территории
-- огородов»; по своему кадру снаружи: «яруса два, но объёмными и лучше,
-- и чтобы гармонировало с территорией семечек — на фото видно, что там
-- пропасть»; и ещё раз по кадру: гладкое тело и круглые комы у коридора
-- обвёл — «удали это», а красным нарисовал, «чтобы оно лесенкой такой
-- заканчивалось»). За каждой стеной базы ступенями вверх и наружу уходят
-- ДВА яруса, каждый — цельный объём: тело от земли (Y −6) до низа полосы,
-- полоса утёса 18–22 в два ряда чанков с подложкой в тёмный шов
-- и вросшими валунами, поверх зелёная скруглённая шапка 26–32 в ширину
-- и 5 в толщину, на шапках крупные деревья, кусты, камни, цветы, клоки
-- травы с кромки. Наружный бок верхнего яруса (единственное тело, что
-- видно снаружи) одет такими же рядами чанков от земли до шапки — гладкой
-- плиты нет. Ярус k стоит на шапке яруса k−1 (низ утоплен на 1.5), лицо
-- отступает на ширину шапки. Высоты и ширины одни на все стены
-- (`tierTable`): полоса яруса вдоль стены продлена ровно на своё
-- расстояние от лица, на углу два яруса сходятся в точке, а квадрат-выемка
-- за ними закрыт круглым угловым массивом от земли до макушки выше шапок
-- (`terraceCorner`); тела не пересекаются, шапки соседних стен разной
-- толщины не компланарны. У КОРИДОРА террасы передней стены кончаются
-- ЛЕСЕНКОЙ (`stairs`): шесть ступеней по 14 вдоль стены от макушки
-- верхнего яруса до высоты стены луга (владелец: «но до размера стены
-- с территории с семечками»), каждая — два скруглённых блока
-- с зелёной плитой сверху; ярусы обрезаны там, где ступень поднимается
-- выше их шапки, срез полосы закрыт торцевым чанком. Всё проходимо
-- и без CanQuery: игроку туда не попасть (щит Bounds над стеной).
----------------------------------------------------------------
local TIER_CAP = 5.0
local BODY_Y0 = -6
-- ОДНА ШИРИНА на все три полки (владелец по кадру сверху: «и тут ширина
-- одинаковая должна быть»): полка шапки стены, полка первого и полка
-- второго яруса — по LEDGE от лица до лица; высота ярусов одна (TIER_H),
-- чтобы подъёмы лесенки вышли ровными
-- ЛЕСЕНКА — ТРИ БЛОКА по STEP_W вдоль стены (владелец по рисунку:
-- «3 ступеньки, чтобы гармонично смотрелось»)
local STEP_W, STEPS = 28, 3
-- СЕТКА РЯДОВ: все ряды чанков террас (полосы ярусов, подступенки,
-- лесенка, наружные бока) лежат на одной сетке — верх ряда на
-- GRID_TOP − k·GRID_PITCH; так швы соседних граней сходятся в линию,
-- а верх каждого блока лесенки попадает ровно на верх ряда.
-- Ставится в сборке террас по ярусам (шаг = половина подъёма яруса)
local ROW_H, ROW_SEAM = 13, 1.0
local GRID_TOP, GRID_PITCH = 100, ROW_H + ROW_SEAM

local function tierTable(rng)
	local tiers = {}
	local f = LEDGE                        -- лицо первой террасы: за полкой шапки стены
	local capTop = WALL_H + 3.4 - 0.4      -- верх шапки стены
	for k = 1, 2 do
		local h, w = TIER_H, LEDGE
		tiers[k] = { f = f, fn = f + w, y0 = capTop - 1.5, y1 = capTop + h }
		capTop = capTop + h + TIER_CAP - 0.4
		f = f + w
	end
	return tiers
end

-- Лесенка у коридора: ТРИ БЛОКА, уровни — верх шапок. Подъёмы от шапки
-- стены до шапки верхнего яруса ровные (четыре по ~12): первый блок —
-- посередине между полкой стены и первым ярусом, второй — НА УРОВНЕ
-- первого яруса (его шапка на 0.8 ниже шапки полосы: две плиты одной
-- высоты в одной плоскости мерцали бы), третий — посередине между
-- ярусами. Первые два блока во весь след (от полки стены до наружного
-- бока), третий — только в полосе верхнего яруса, а полоса первого
-- яруса идёт перед ним на своей высоте. ends[k] — где вдоль лесенки
-- начинается полоса яруса k
local function stairPlan(tiers, capH)
	local wallTop = WALL_H + 3.4 - 0.4
	local cap1 = tiers[1].y1 + capH - 0.4
	local top2 = tiers[2].y1 + capH - 0.4
	local tops = { (wallTop + cap1) / 2, cap1 - 0.8, (cap1 + top2) / 2 }
	local ends = { 2 * STEP_W, 3 * STEP_W }
	return tops, ends
end

-- Ряд чанков-валунов вдоль линии a → a + u·len лицом `face` (куда чанк
-- выступает на 0.6–2.4; на 4.5 уходит внутрь, в тёмную подложку), от y0
-- до y1 — тот же кирпичик, что у полос ярусов и утёсов стен. Ряд начинается
-- ровно в a (первый чанк — обрезок до startAt или целый) и кончается ровно
-- в a + u·len (хвост короче половины чанка уходит в последний чанк):
-- дырок тёмной подложки на концах ряда нет
local function cladRow(m, rng, a, u, len, face, y0, y1, lmin, lmax, startAt)
	local IN = 4.5
	local outs = { 0.6, 1.8, 1.2, 2.4 }
	local alongX = math.abs(u.X) > 0.5
	local function sz(l, h, d) return alongX and V3(l, h, d) or V3(d, h, l) end
	local s = startAt or rng:NextNumber(0, 9)
	if s > len - 3 then s = 0 end
	local lastOut
	if s > 4.4 then
		local l0 = s - 1.4
		lastOut = pick(rng, outs)
		local c = a + u * (l0 / 2) + face * ((lastOut - IN) / 2)
		bevel(m, "Chunk", sz(l0, y1 - y0, lastOut + IN), CFrame.new(c.X, (y0 + y1) / 2, c.Z), pick(rng, PAL.cliff))
	else
		s = 0
	end
	while s < len - 0.5 do
		local l = rng:NextNumber(lmin, lmax)
		if len - (s + l + 1.4) < 7 then l = len - s end
		local out = pick(rng, outs)
		if out == lastOut then out = pick(rng, outs) end
		lastOut = out
		local c = a + u * (s + l / 2) + face * ((out - IN) / 2)
		-- поворот только вокруг вертикали и малый: длинный чанк, повёрнутый
		-- на 3°, концом заходил в соседа (владелец: «чтобы фигуры не заходили
		-- друг на друга»)
		local jitter = CFrame.Angles(0, rad(rng:NextNumber(-1.2, 1.2)), 0)
		bevel(m, "Chunk", sz(l, y1 - y0, out + IN), CFrame.new(c.X, (y0 + y1) / 2 + rng:NextNumber(-0.25, 0.25), c.Z) * jitter, pick(rng, PAL.cliff))
		s = s + l + 1.4
	end
end

-- Ряды грани от y0 до y1 ПО ОБЩЕЙ СЕТКЕ (верх ряда k на GRID_TOP − k·GRID_PITCH,
-- между рядами шов ROW_SEAM — ряды НЕ перекрываются, в шве видна тёмная
-- подложка): грань режет сетку сверху и снизу, тонкий (< 3.5) верхний
-- обрезок уходит в следующий ряд, тонкий нижний — в предыдущий. Ряды
-- сверху вниз, у каждого поле k — номер в сетке
local function rowBands(y0, y1)
	local top = y1 + 0.3
	local rh = GRID_PITCH - ROW_SEAM
	local bands = {}
	local k = 0
	while GRID_TOP - k * GRID_PITCH - rh >= top do k += 1 end
	while true do
		local gt = GRID_TOP - k * GRID_PITCH
		local gb = gt - rh
		if gt <= y0 + 0.05 then break end
		table.insert(bands, { math.max(gb, y0), math.min(gt, top), k = k })
		if gb <= y0 then break end
		k += 1
	end
	if #bands == 0 then return { { y0, top, k = 0 } } end
	if top > bands[1][2] then bands[1][2] = top end
	if #bands >= 2 and bands[1][2] - bands[1][1] < 3.5 then
		bands[2][2] = bands[1][2]
		table.remove(bands, 1)
	end
	local n = #bands
	if n >= 2 and bands[n][2] - bands[n][1] < 3.5 then
		bands[n - 1][1] = bands[n][1]
		table.remove(bands, n)
	end
	return bands
end
-- trims = { at = "A"|"B", of = function(k) → студы }: ряд k начинается
-- (at = "A") или кончается (at = "B") на столько студов раньше — так две
-- грани в одной плоскости (полоса яруса и блок лесенки) стыкуются
-- в каждом ряду в СВОЁМ месте, а не одной вертикальной линией
local function cladFace(m, rng, a, u, len, face, y0, y1, sink, trims)
	local bands = rowBands(y0, y1)
	for i, b in ipairs(bands) do
		local ya = b[1] - (i == #bands and (sink or 0) or 0)
		local a2, l2 = a, len
		if trims then
			local t = trims.of(b.k) or 0
			if trims.at == "A" then a2 = a + u * t end
			l2 = len - t
		end
		if l2 > 2 then
			cladRow(m, rng, a2, u, l2, face, ya, b[2], 14, 30, rng:NextNumber(0, 12) + (b.k % 2) * 7)
		end
	end
end

-- run = { a, b, n } как у утёса; extA/extB — насколько ярус k продлён за концы
-- стены (функции от k, в студах вдоль стены; отрицательное — укоротить);
-- endA/endB — закрыть срез полосы торцевым чанком (у лесенки)
local function terraceRun(parent, run, rng, tiers, capH, extA, extB)
	local m = Instance.new("Model")
	m.Name = "Terrace"
	m.Parent = parent
	local a0, b0, n = run.a, run.b, run.n
	local u = (b0 - a0).Unit
	local alongX = math.abs(u.X) > 0.5
	local IN = 4.5
	local outs = { 0.6, 1.8, 1.2, 2.4 }
	local function sz(l, h, d) return alongX and V3(l, h, d) or V3(d, h, l) end
	for k, T in ipairs(tiers) do
		local ea, eb = extA(k), extB(k)
		local a = a0 - u * ea - n * T.f
		local b = b0 + u * eb - n * T.f
		local len = (b - a).Magnitude
		if len < 8 then continue end
		local mid = (a + b) / 2 + n * T.f
		local last = (k == #tiers)
		-- тело яруса от земли до низа полосы: у первого яруса — от тела стены
		-- (на 4 за лицом, стена 6.4–11.8: под полкой шапки стены сплошная
		-- опора), у второго — от лица минус 2 (в тело первого); до кромки
		-- шапки; у верхнего яруса наружный бок одет чанками — тело короче на них
		local bd0, bd1 = (k == 1) and 4 or (T.f - 2), last and (T.fn - 3.5) or (T.fn + 2)
		local bh = (T.y0 + 1) - BODY_Y0
		if k == 1 then
			-- ПОД ПОЛКОЙ ШАПКИ СТЕНЫ тело ниже шапки (26 сентября 2026; владелец:
			-- «на одной из стен травы не видно, наполовину песок»): у боковых
			-- стен шапка на 0.5 ниже задней, и тело с верхом T.y0 + 1 (38.5)
			-- выходило над ней (38.1) песчаной полосой во всю полку. Теперь
			-- тело режется: под полкой — до верха стены, под полосой яруса — как было
			local split = T.f - 2
			local lowH = WALL_H - BODY_Y0
			local c1 = mid - n * ((bd0 + split) / 2)
			bevel(m, "Body", sz(len, lowH, split - bd0), CFrame.new(c1.X, BODY_Y0 + lowH / 2, c1.Z), pick(rng, PAL.cliff))
			local c2 = mid - n * ((split + bd1) / 2)
			bevel(m, "Body", sz(len, bh, bd1 - split), CFrame.new(c2.X, BODY_Y0 + bh / 2, c2.Z), pick(rng, PAL.cliff))
		else
			local bcen = mid - n * ((bd0 + bd1) / 2)
			bevel(m, "Body", sz(len, bh, bd1 - bd0), CFrame.new(bcen.X, BODY_Y0 + bh / 2, bcen.Z), pick(rng, PAL.cliff))
		end
		if last then
			-- наружный бок: тёмная подложка и четыре ряда чанков лицом наружу
			local F = T.fn - 0.5
			local fl = mid - n * F
			local fh = (T.y1 - 0.4) - BODY_Y0
			local bk = mid - n * (F - 2.5)
			box(m, "Back", sz(len, fh + 3, 5), CFrame.new(bk.X, BODY_Y0 - 1.5 + (fh + 3) / 2, bk.Z), PAL.wall)
			-- у лесенки бок продолжает бок ступеней: стык рядов в своём месте
			-- в каждом ряду (run.join.flank), а не одной линией на x = 170
			local tr = run.join and { at = run.joinAt, of = function(kk) return run.join.flank[kk] or 0 end } or nil
			cladFace(m, rng, fl - u * (len / 2), u, len, -n, BODY_Y0 - 2.5, T.y1, 0, tr)
		end
		-- подложка полосы в тёмный шов: от лица яруса на 5 наружу
		local h = T.y1 - T.y0
		local bc = (a + b) / 2 - n * 2.5
		box(m, "Back", sz(len, h + 0.6, 5), CFrame.new(bc.X, (T.y0 + T.y1) / 2, bc.Z), PAL.wall)
		-- два ряда чанков-валунов лицом в базу, вынос разный, швы не в линию;
		-- у лесенки ряды, которые продолжает блок той же высоты, начинаются
		-- позже на run.join.tier[k] — стык с блоком не одной линией
		local tj = run.join and run.join.tier[k]
		local tr = tj and { at = run.joinAt, of = function(kk) return (kk >= tj.minK) and (tj[kk] or 0) or 0 end } or nil
		cladFace(m, rng, a, u, len, n, T.y0, T.y1, 0, tr)
		-- УБРАНСТВО НА ЛИЦЕ ЯРУСА (26 сентября 2026; владелец: «на стенах
		-- террас, которые несколько этажей, чтобы ещё что-то отображалось,
		-- не только деревья»): плющ каскадом с цветами, ящики с цветами на
		-- кронштейнах, фонари, скворечники и редкие водопадики в лужу на
		-- полке ниже. Всё перед чанками (вынос до 2.4 — ставим от 3.0).
		do
			local function ball(mm, nm, d, cf, col, props)
				local q = blob(mm, nm, V3(d, d, d), cf, col)
				for kk, vv in pairs(props or {}) do q[kk] = vv end
				return q
			end
			local FR = 3.0
			local mid2 = (T.y0 + T.y1) / 2
			local t = rng:NextNumber(8, 22)
			local look = CFrame.lookAt(Vector3.zero, n)
			while t < len - 8 do
				local p0 = a + u * t + n * FR
				local fp = a + u * t
				local kind = rng:NextNumber()
				-- каждая вещь — своя модель, увеличенная от точки на лице яруса:
				-- в первой сборке всё было в размер персонажа и с земли читалось
				-- крапом (правило: на стене всё крупнее, чем кажется за столом)
				local it = Instance.new("Model")
				it.Name = "FaceDecor"
				it.Parent = m
				local pivY, sc = mid2, 1.8
				if kind < 0.34 then
					-- плющ: цепочка листьев от шапки вниз, в конце цветы
					pivY = T.y1
					local drop = rng:NextNumber(0.28, 0.5) * (T.y1 - T.y0)
					local k = 0
					local y = T.y1 - 0.5
					while y > T.y1 - drop do
						local off = math.sin(k * 1.3) * 0.9
						blob(it, "Ivy", V3(1.9, 1.5, 1.2), CFrame.new(p0.X + u.X * off, y, p0.Z + u.Z * off) * look, pick(rng, PAL.bush))
						if k % 2 == 1 then
							ball(it, "IvyBloom", 0.8, CFrame.new(p0.X + u.X * (off + 0.8) + n.X * 0.6, y - 0.4, p0.Z + u.Z * (off + 0.8) + n.Z * 0.6), pick(rng, { C(255, 140, 180), C(255, 230, 120), C(250, 250, 255) }))
						end
						y = y - 1.3
						k = k + 1
					end
				elseif kind < 0.58 then
					-- ящик с цветами на двух кронштейнах
					local y = mid2 + rng:NextNumber(-2, 2)
					pivY = y
					box(it, "FlowerBox", V3(6, 1.8, 2.2), CFrame.new(p0.X, y, p0.Z) * look, C(168, 116, 68))
					box(it, "FlowerSoil", V3(5.4, 0.4, 1.7), CFrame.new(p0.X, y + 0.95, p0.Z) * look, C(110, 80, 56))
					for e = -1, 1, 2 do
						box(it, "Bracket", V3(0.5, 1.8, 1.6), CFrame.new(p0.X + u.X * e * 2.2 - n.X * 0.4, y - 1.6, p0.Z + u.Z * e * 2.2 - n.Z * 0.4) * look, C(120, 84, 56))
					end
					for q = -2, 2 do
						local cc = CFrame.new(p0.X + u.X * q * 1.1, y + 1.6, p0.Z + u.Z * q * 1.1)
						ball(it, "Bloom", 1.1, cc, pick(rng, { C(255, 118, 168), C(255, 220, 84), C(150, 190, 255), C(255, 150, 80) }))
						blob(it, "BoxLeaf", V3(1.2, 0.4, 0.8), cc * CFrame.new(0, -0.6, 0) * look, C(104, 206, 78))
					end
				elseif kind < 0.74 then
					-- фонарь на кронштейне
					pivY = T.y1
					local y = T.y1 - 3
					box(it, "LampArm", V3(0.5, 0.5, 2.6), CFrame.new(p0.X - n.X * 0.4, y, p0.Z - n.Z * 0.4) * look, C(60, 56, 64))
					local lp = p0 + n * 1.0
					box(it, "LampTop", V3(1.8, 0.5, 1.8), CFrame.new(lp.X, y - 0.8, lp.Z), C(60, 56, 64))
					ball(it, "LampGlow", 1.4, CFrame.new(lp.X, y - 2.0, lp.Z), C(255, 226, 150), { Material = Enum.Material.Neon })
					box(it, "LampFoot", V3(1.2, 0.4, 1.2), CFrame.new(lp.X, y - 3.0, lp.Z), C(60, 56, 64))
				elseif kind < 0.88 then
					-- скворечник
					pivY = mid2 + 2
					local y = mid2 + 2
					box(it, "BirdHouse", V3(2.4, 2.8, 2.2), CFrame.new(p0.X, y, p0.Z) * look, C(120, 190, 240))
					local roof = Instance.new("WedgePart")
					roof.Size = V3(3.0, 1.2, 1.4)
					roof.CFrame = CFrame.new(p0.X, y + 2.0, p0.Z) * look * CFrame.new(0, 0, -0.7)
					finish(roof, it, "BirdRoof", C(226, 90, 80))
					local roof2 = Instance.new("WedgePart")
					roof2.Size = V3(3.0, 1.2, 1.4)
					roof2.CFrame = CFrame.new(p0.X, y + 2.0, p0.Z) * look * CFrame.new(0, 0, 0.7) * CFrame.Angles(0, math.pi, 0)
					finish(roof2, it, "BirdRoof", C(226, 90, 80))
					ball(it, "BirdHole", 0.9, CFrame.new(p0.X + n.X * 1.05, y + 0.3, p0.Z + n.Z * 1.05), C(50, 40, 40))
				else
					-- водопадик в лужу на полке ниже
					sc = 1
					local h = T.y1 - T.y0
					blob(it, "FallLip", V3(9, 2, 3), CFrame.new(p0.X, T.y1 - 0.2, p0.Z) * look, pick(rng, PAL.cliff))
					box(it, "Fall", V3(6.4, h, 0.5), CFrame.new(p0.X + n.X * 0.4, T.y0 + h / 2, p0.Z + n.Z * 0.4) * look, C(120, 200, 255)).Transparency = 0.25
					box(it, "FallFoam", V3(1.2, h, 0.55), CFrame.new(p0.X + n.X * 0.75, T.y0 + h / 2, p0.Z + n.Z * 0.75) * look, C(236, 248, 255)).Transparency = 0.2
					local pc = p0 + n * 3.4
					blob(it, "Pool", V3(12, 0.6, 7), CFrame.new(pc.X, T.y0 + 1.0, pc.Z) * look, C(110, 190, 250))
					blob(it, "PoolFoam", V3(7, 0.7, 3), CFrame.new(pc.X - n.X * 1.4, T.y0 + 1.2, pc.Z - n.Z * 1.4) * look, C(236, 248, 255))
				end
				if sc ~= 1 then
					it.WorldPivot = CFrame.new(fp.X, pivY, fp.Z)
					it:ScaleTo(sc)
				end
				t = t + rng:NextNumber(16, 30)
			end
		end
		-- торцевые чанки: срез полосы у лесенки закрыт песчаником, не тёмной подложкой
		for _, e in ipairs({ { run.endA, a, -1 }, { run.endB, b, 1 } }) do
			if e[1] then
				local c = e[2] + u * (e[3] * 1.5) + n * ((1.2 - IN) / 2)
				bevel(m, "Chunk", sz(3.6, h + 0.3, 1.2 + IN), CFrame.new(c.X, (T.y0 + T.y1) / 2, c.Z), pick(rng, PAL.cliff))
			end
		end
		-- шапка: от лица минус 2.2 (нависает) до лица следующего яруса плюс 2
		-- навес шапки 3.4 в обе стороны: чанки выступают до 2.4, и при навесе
		-- 2.2 кромка шапки ложилась в одну плоскость с гранью чанка (0.2) —
		-- мерцала при движении камеры (владелец: «меняется текстурка»)
		local c0, c1 = T.f - 3.4, T.fn + 3.4
		local capW = c1 - c0
		local capTop = T.y1 + capH - 0.4
		-- вдоль стены шапка ровно по полосе; у боковых стен ещё короче на навес
		-- с каждого конца — иначе на углу её навес ложился на навес шапки
		-- поперечной стены той же высоты (две плоскости в одной)
		-- у остальных концов шапка на 0.5 короче полосы: торец шапки и торец
		-- последнего чанка в одной плоскости мерцали бы полоской
		local trim = (math.abs(n.X) > 0.5) and 3.4 or 0.5
		local exA, exB = -(run.endA and 1.0 or trim), -(run.endB and 1.0 or trim)
		local capC = mid - n * ((c0 + c1) / 2) + u * ((exB - exA) / 2)
		bevel(m, "Cap", sz(len + exA + exB, capH, capW), CFrame.new(capC.X, T.y1 + capH / 2 - 0.4, capC.Z), PAL.cap)
		-- вросших валунов в полосе нет: ком в чанках — фигура в фигуре
		-- травяные клоки ПОВЕРХ кромки шапки (утопленные на 0.8 читались плоскими
		-- лепёшками вровень с шапкой и мерцали — владелец: «лагают сильно»)
		local gs = rng:NextNumber(5, 20)
		while gs < len - 6 do
			local c = a + u * gs + n * rng:NextNumber(1.0, 2.0)
			local d = rng:NextNumber(3.6, 5.8)
			blob(m, "Tuft", V3(d, d * 0.6, d * 0.8), CFrame.new(c.X, capTop + d * 0.3 - 0.3, c.Z) * tilt(rng, 8), pick(rng, PAL.bush))
			gs = gs + rng:NextNumber(16, 36)
		end
		-- деревья, кусты и камни на шапке — так, чтобы крона и куст не доставали
		-- до полосы следующего яруса (её чанки выступают на 2.4) и до угловых
		-- массивов на концах пролёта
		local start = a0 - u * ea
		-- ГРУППАМИ, не строем (26 сентября 2026; владелец: «слишком симметрично
		-- все деревья стоят»): по одному, два или три дерева вплотную, между
		-- группами пустые куски от 38 до 125; масштаб 0.9–1.75, мелкое уходит
		-- глубже к следующему ярусу, крупное — к краю полки: линия рвётся
		local ts = rng:NextNumber(10, 45)
		while ts < len - 24 do
			local roll = rng:NextNumber()
			local cnt = roll < 0.3 and 1 or (roll < 0.75 and 2 or 3)
			local at = ts
			for _ = 1, cnt do
				if at > len - 24 then break end
				local sc = rng:NextNumber(0.9, 1.75)
				local reach = 7.5 * sc + 2.5           -- крона: радиус 7.5·s плюс сдвиг комьев
				local far = T.fn - 3 - reach
				if far < T.f + 3 then
					sc = (T.fn - T.f - 8.5) / 7.5
					far = T.f + 3
				end
				local c = start + u * at - n * rng:NextNumber(T.f + 3, far)
				mixTree(m, V3(c.X, capTop - 0.6, c.Z), sc, rng)
				at += rng:NextNumber(8, 15)
			end
			ts = at + rng:NextNumber(38, 125)
		end
		local ss = rng:NextNumber(14, 30)
		while ss < len - 14 do
			local roll = rng:NextNumber()
			if roll < 0.5 then
				local sc = rng:NextNumber(0.9, 1.3)
				local c = start + u * ss - n * rng:NextNumber(T.f + 4, T.fn - 5 - 6.5 * sc)
				bush(m, V3(c.X, capTop - 0.5, c.Z), sc, rng)
			elseif roll < 0.82 then
				local sc = rng:NextNumber(1.0, 1.6)
				local c = start + u * ss - n * rng:NextNumber(T.f + 3, T.fn - 5 - 2 * sc)
				rock(m, V3(c.X, capTop - 0.4, c.Z), sc, rng)
			else
				local c = start + u * ss - n * rng:NextNumber(T.f + 4, T.fn - 8)
				flowers(m, V3(c.X, capTop - 0.5, c.Z), rng:NextNumber(1.0, 1.3), rng)
			end
			ss = ss + rng:NextNumber(22, 46)
		end
	end
	return m
end

-- Угловой массив террас: квадрат-выемка между двумя стенами на каждом
-- ярусе. У верхнего яруса — тёмное тело от земли, две наружные грани
-- рядами чанков (как бок яруса), зелёная шапка чуть ниже шапок соседей
-- (не в одной плоскости), клоки и дерево; у нижнего яруса грани спрятаны
-- в теле верхнего — тело в тон утёса и круглая зелёная макушка.
-- o1/o2 — наружные направления стен
local function terraceCorner(parent, corner, o1, o2, tiers, rng)
	local m = Instance.new("Model")
	m.Name = "TerraceCorner"
	m.Parent = parent
	for k, T in ipairs(tiers) do
		local w = T.fn - T.f
		local mid = (T.f + T.fn) / 2
		local c = corner + o1 * mid + o2 * mid
		local capTop = T.y1 + TIER_CAP - 0.4
		if k == #tiers then
			local hh = (T.y1 - 0.4) - (BODY_Y0 - 3)
			box(m, "Body", V3(w, hh, w), CFrame.new(c.X, BODY_Y0 - 3 + hh / 2, c.Z), PAL.wall)
			-- две наружные грани: вдоль o2 лицом o1 и вдоль o1 лицом o2
			local F = T.fn - 0.5
			local a1 = corner + o1 * F + o2 * T.f
			cladFace(m, rng, a1, o2, w, o1, BODY_Y0 - 2.5, T.y1, 0)
			local a2 = corner + o2 * F + o1 * T.f
			cladFace(m, rng, a2, o1, w, o2, BODY_Y0 - 2.5, T.y1, 0)
			-- шапка угла: внутрь на 2.9 (за грани чанков 2.4, но на 0.5 внутри
			-- навеса шапок пролётов — не в одной плоскости с ним), наружу
			-- на 2.6 (за грани бока 1.9, но на 0.8 внутри навеса шапок пролётов)
			bevel(m, "Cap", V3(w + 5.5, TIER_CAP, w + 5.5), CFrame.new(c.X - (o1.X + o2.X) * 0.15, T.y1 + TIER_CAP / 2 - 0.9, c.Z - (o1.Z + o2.Z) * 0.15), PAL.cap)
			for i = 1, 3 do
				local d = rng:NextNumber(3.6, 5.6)
				local e = corner + o1 * (T.f + rng:NextNumber(2, w - 2)) + o2 * F + o2 * 1.5
				if i == 2 then e = corner + o2 * (T.f + rng:NextNumber(2, w - 2)) + o1 * F + o1 * 1.5 end
				blob(m, "Tuft", V3(d, d * 0.6, d * 0.8), CFrame.new(e.X, capTop - 0.5 + d * 0.3 - 0.3, e.Z) * tilt(rng, 8), pick(rng, PAL.bush))
			end
			mixTree(m, V3(c.X + rng:NextNumber(-3, 3), capTop - 1.1, c.Z + rng:NextNumber(-3, 3)), rng:NextNumber(1.3, 1.8), rng)
		else
			local hh = (T.y1 - 0.4) - BODY_Y0
			bevel(m, "Body", V3(w + 1, hh, w + 1), CFrame.new(c.X, BODY_Y0 + hh / 2, c.Z), pick(rng, PAL.cliff))
			local d = w * 1.2
			blob(m, "Top", V3(d, 5, d), CFrame.new(c.X, capTop - 1.0, c.Z), PAL.cap)
			if rng:NextNumber() < 0.7 then
				mixTree(m, V3(c.X + rng:NextNumber(-2, 2), capTop + 1.3, c.Z + rng:NextNumber(-2, 2)), rng:NextNumber(1.2, 1.6), rng)
			end
		end
	end
	return m
end

-- Лесенка у коридора: ТРИ БЛОКА вдоль передней стены от x0 (сразу за телом
-- стены луга) наружу от коридора (dir = ±1), ниже к коридору. Блок — ТОТ ЖЕ
-- ЯРУС, только короткий: тёмное тело, видимые грани одеты рядами чанков
-- по общей сетке — к базе над полкой под ним, подступенок к коридору над
-- предыдущим блоком, наружный бок от земли (одной гранью на все блоки,
-- ряды сквозные), — сверху зелёная шапка с навесом, клоки, куст или камень.
-- Первые два блока во весь след (от полки стены до наружного бока), третий —
-- в полосе верхнего яруса; полоса первого яруса начинается за вторым
-- блоком на своей высоте (ends[1]), верхнего — за третьим (ends[2]).
-- На стыках грань в грань (блок 2 → полоса первого яруса, блок 3 → полоса
-- второго, блок 1 → блок 2, бок → бок верхнего яруса) ряды переходят
-- с разным сдвигом (join): стык не читается вертикальной линией.
-- На углах ряд, что стоит ЗА плоскостью соседа, начинается на 0.6 позади
-- его лица: чанки двух рядов не входят друг в друга.
local function stairs(parent, rng, tiers, tops, ends, x0, dir, capH, join)
	local m = Instance.new("Model")
	m.Name = "Stairs"
	m.Parent = parent
	local T1, T2 = tiers[1], tiers[2]
	local cap1 = T1.y1 + capH - 0.4
	local fOut = T2.fn - 0.5                  -- наружный бок — как у верхнего яруса
	local zo = FRONT_Z + fOut
	local wallTop = WALL_H + 3.4 - 0.4        -- шапка передней стены базы (утёс кладёт её 3.4)
	local X = V3(dir, 0, 0)
	local prevCap = wallTop
	local blockTops, blockX = {}, {}
	for i, capTop in ipairs(tops) do
		local top = capTop - TIER_CAP + 0.4
		local full = (i - 1) * STEP_W < ends[1]
		local fIn = full and T1.f or T2.f      -- лицо к базе: за полкой стены или за полосой первого яруса
		local zi = FRONT_Z + fIn
		local below = full and wallTop or cap1 -- над чем стоит грань к базе
		local xa = x0 + dir * ((i - 1) * STEP_W)   -- ближе к коридору
		local xb = xa + dir * STEP_W
		local xmin = math.min(xa, xb)
		local xc = (xa + xb) / 2
		-- второй блок стоит на уровне первого яруса: тело и грани по его
		-- высоте (ряды один в один с полосой), шапка на 0.8 ниже — см. stairPlan
		local bodyTop = (i == 2) and T1.y1 or top
		blockTops[i], blockX[i] = bodyTop, xa
		-- тёмное тело: ЗА линией лица к базе (на 1 внутрь — чанки выступают
		-- на 0.6–2.4, тело выше шапки под ним торчало бы перед ними гладкой
		-- плитой) до наружного бока
		box(m, "Body", V3(STEP_W + 0.2, bodyTop - BODY_Y0 + 3, zo - zi - 1), CFrame.new(xc, BODY_Y0 - 1.5 + (bodyTop - BODY_Y0 + 3) / 2, (zi + 1 + zo) / 2), PAL.wall)
		if full then
			-- под полкой стены: от тела стены до лица блока, не выше шапки стены
			local zw = FRONT_Z + 4
			local uh = (T1.y0 + 1) - BODY_Y0
			box(m, "Body", V3(STEP_W + 0.2, uh, zi + 1.5 - zw), CFrame.new(xc, BODY_Y0 + uh / 2, (zw + zi + 1.5) / 2), PAL.wall)
		end
		if i == 1 then
			-- щель между телом стены луга и первым блоком (x 84.4…86): тёмный
			-- наполнитель ниже шапки стены луга — сверху не читается провалом
			box(m, "Body", V3(2.2, (WALL_H + 1.5) - BODY_Y0, zo - (FRONT_Z + 4)), CFrame.new(xa - dir * 1.0, BODY_Y0 + ((WALL_H + 1.5) - BODY_Y0) / 2, (FRONT_Z + 4 + zo) / 2), PAL.wall)
		end
		-- грань к базе над полкой под ней; ряды, которые продолжает сосед
		-- в той же плоскости (блок 2 → полоса яруса 1, блок 3 → полоса яруса 2,
		-- блок 1 → блок 2), тянутся за край блока на join — сосед начинает
		-- их там же
		if bodyTop - below > 2 then
			local tj = (i == 1) and join.b12 or (i == 2) and join.tier[1] or join.tier[2]
			local u1 = V3(1, 0, 0)
			for _, b in ipairs(rowBands(below - 1.5, bodyTop)) do
				local ext = (b.k >= tj.minK) and (tj[b.k] or 0) or 0
				if i == 2 then
					-- у блока 2 ряды и начинаются позже (за блоком 1), и тянутся дальше
					local sA = (join.b12.minK <= b.k) and (join.b12[b.k] or 0) or 0
					local x1 = (dir > 0) and (xmin + sA) or (xmin - ext)
					cladRow(m, rng, V3(x1, 0, zi), u1, STEP_W + ext - sA, V3(0, 0, -1), b[1], b[2], 14, 30, rng:NextNumber(0, 12) + (b.k % 2) * 7)
				else
					local x1 = (dir > 0) and xmin or (xmin - ext)
					cladRow(m, rng, V3(x1, 0, zi), u1, STEP_W + ext, V3(0, 0, -1), b[1], b[2], 14, 30, rng:NextNumber(0, 12) + (b.k % 2) * 7)
				end
			end
		end
		-- подступенок к коридору над предыдущим блоком (у первого — над шапкой
		-- стены луга); начинается на 0.6 позади лица к базе — угол держит
		-- чанк грани к базе
		cladFace(m, rng, V3(xa, 0, zi + 0.6), V3(0, 0, 1), zo - zi - 0.6, -X, prevCap - 1.5, bodyTop)
		-- шапка: навес 3.4 к базе, к коридору и наружу, а под следующий блок
		-- НЕ заходит (кончается за 0.5 до его подступенка): заходя на 3, её торец
		-- оказывался в зоне чанков соседа на одной плоскости с их гранями
		-- и мерцал (владелец: «если камеру двигать, меняется текстурка»)
		local capW = (zo + 3.4) - (zi - 3.4)
		bevel(m, "Cap", V3(STEP_W + 2.9, TIER_CAP, capW), CFrame.new(xa + dir * (STEP_W / 2 - 1.95), top + TIER_CAP / 2 - 0.4, (zi + zo) / 2), PAL.cap)
		-- клоки травы с кромок к базе и к коридору
		for _, e in ipairs({ { V3(xmin + 3, 0, zi - 1.6), V3(1, 0, 0), STEP_W - 6 }, { V3(xa - dir * 1.6, 0, zi + 3), V3(0, 0, 1), zo - zi - 6 } }) do
			local gs = rng:NextNumber(0, 6)
			while gs < e[3] do
				local c = e[1] + e[2] * gs
				local d = rng:NextNumber(3.4, 5.4)
				blob(m, "Tuft", V3(d, d * 0.6, d * 0.8), CFrame.new(c.X, capTop + d * 0.3 - 0.3, c.Z) * tilt(rng, 8), pick(rng, PAL.bush))
				gs = gs + rng:NextNumber(12, 24)
			end
		end
		-- убранство сверху: куст и камень, цветы — дерево кроной врастало бы
		-- в подступенок соседа
		local dz = rng:NextNumber(zi + 8, zo - 8)
		bush(m, V3(xa + dir * rng:NextNumber(6, 10), capTop - 0.5, dz), rng:NextNumber(0.7, 0.95), rng)
		local dz2 = rng:NextNumber(zi + 8, zo - 8)
		if math.abs(dz2 - dz) < 8 then dz2 = (dz2 > dz) and (dz + 8) or (dz - 8) end
		if rng:NextNumber() < 0.6 then
			rock(m, V3(xa + dir * rng:NextNumber(18, 23), capTop - 0.4, dz2), rng:NextNumber(0.9, 1.2), rng)
		else
			flowers(m, V3(xa + dir * rng:NextNumber(18, 23), capTop - 0.5, dz2), rng:NextNumber(1.0, 1.3), rng)
		end
		prevCap = capTop
	end
	-- наружный бок ЛЕСЕНКИ — одной гранью на все блоки, ряды сквозные:
	-- ряд сетки кладётся от первого блока, чей верх не ниже верха ряда,
	-- до стыка с боком верхнего яруса (join.flank — свой для каждого ряда)
	local xe = x0 + dir * (STEPS * STEP_W)
	for _, b in ipairs(rowBands(BODY_Y0 - 2.5, T2.y1)) do
		local first
		for i = 1, STEPS do
			if blockTops[i] + 0.5 >= b[2] then first = i break end
		end
		if first then
			local xs = blockX[first]
			local xj = xe + dir * (join.flank[b.k] or 0)
			cladRow(m, rng, V3(math.min(xs, xj), 0, zo), V3(1, 0, 0), math.abs(xj - xs), V3(0, 0, 1), b[1], b[2], 14, 30, rng:NextNumber(0, 12) + (b.k % 2) * 7)
		end
	end
	-- подступенок верхнего яруса над третьим блоком (полоса первого яруса
	-- над вторым блоком выше его шапки лишь на 0.8 — там только кромка шапки)
	cladFace(m, rng, V3(xe, 0, FRONT_Z + T2.f + 0.6), V3(0, 0, 1), (fOut - 0.6) - (T2.f + 0.6), -X, prevCap - 1.5, T2.y1)
	return m
end

----------------------------------------------------------------
-- Сборка
----------------------------------------------------------------
local function root()
	local sc = MAP.Scenery
	local base = sc:FindFirstChild("0_base")
	if not base then
		base = Instance.new("Folder")
		base.Name = "0_base"
		base.Parent = sc
	end
	return base
end

local function isBase(p)
	return p.Position.Z < FRONT_Z + 8 and p.Position.Z > Z0 - 20
end

function T.clear()
	local base = MAP.Scenery:FindFirstChild("0_base")
	local old = base and base:FindFirstChild("cartoon")
	if old then
		old:Destroy()
		return "cartoon снесён"
	end
	return "нечего сносить"
end

function T.build(opts)
	opts = opts or {}
	local all = next(opts) == nil
	local rng = Random.new(2026)
	CHS:SetWaypoint("cartoon base: before")
	local base = root()
	local report = {}

	-- 0. Задник за базой (острова, шары): владелец 21 сентября 2026 — «убери бэкграунд»
	if all or opts.walls then
		local bd = MAP:FindFirstChild("Backdrop")
		if bd then bd:Destroy() end
	end
	-- 1. Старое убранство базы: крепость, башни, донжон
	if all or opts.walls then
		for _, c in ipairs(base:GetChildren()) do
			if c.Name ~= "cartoon" then
				c:Destroy()
			end
		end
		-- брусья поверх стен базы и цвет тел
		local beams, bodies = 0, 0
		for _, p in ipairs(MAP.Walls:GetChildren()) do
			if p:IsA("BasePart") and isBase(p) then
				if p.Size.Y < 20 then
					p:Destroy()
					beams += 1
				else
					p.Material = Enum.Material.SmoothPlastic
					p.Color = PAL.wall
					bodies += 1
				end
			end
		end
		table.insert(report, string.format("стены: %d тел перекрашено, %d брусьев снесено", bodies, beams))
	end

	local model = base:FindFirstChild("cartoon")
	if all then
		if model then
			model:Destroy()
		end
		model = nil
	end
	if not model then
		model = Instance.new("Model")
		model.Name = "cartoon"
		model.Parent = base
	end

	-- 2. Земля: одна плита вместо полос
	if all or opts.ground then
		local old = model:FindFirstChild("Ground")
		if old then old:Destroy() end
		local strips = 0
		local prev = MAP.Ground:FindFirstChild("BaseGround")
		if prev then prev:Destroy() end
		for _, p in ipairs(MAP.Ground:GetChildren()) do
			if p:IsA("BasePart") and p.Name == "Part" and p.Position.Z < GROUND_Z1 and p.Size.X > 400 then
				p:Destroy()
				strips += 1
			end
		end
		local g = Instance.new("Part")
		g.Name = "BaseGround"
		g.Size = V3(HALF * 2 + 6.4, 4, GROUND_Z1 - Z0)
		g.CFrame = CFrame.new(0, GROUND_TOP - 2, (Z0 + GROUND_Z1) / 2)
		g.Anchored = true
		g.Material = Enum.Material.SmoothPlastic
		g.Color = PAL.grass
		g.TopSurface, g.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		g.Parent = MAP.Ground
		local t = Instance.new("Texture")
		t.Name = "Dots"
		t.Face = Enum.NormalId.Top
		t.Texture = TEX_DOTS
		t.StudsPerTileU, t.StudsPerTileV = 9.6, 9.6
		t.Color3 = PAL.grassDots
		t.Transparency = 0.62
		t.Parent = g
		-- площадь: те же плиты, скруглённые, лавандовые
		local plaza = MAP.Ground:FindFirstChild("Plaza")
		if plaza then
			for _, p in ipairs(plaza:GetChildren()) do
				if p:IsA("BasePart") then
					local rim = p.Size.X > 450
					local np = bevel(plaza, p.Name, p.Size, p.CFrame, rim and PAL.pathRim or PAL.path, true)
					np.CanQuery = true
					p:Destroy()
				end
			end
		end
		-- газоны под огородами: скруглённая плита чуть светлее травы с белым
		-- пунктиром по кромке — как площадки в PS99; пунктир рвётся у ветки
		local lawns = model:FindFirstChild("Lawns")
		if lawns then lawns:Destroy() end
		lawns = Instance.new("Model")
		lawns.Name = "Lawns"
		lawns.Parent = model
		for _, plot in ipairs(MAP.Plots:GetChildren()) do
			local c = plot:GetAttribute("Center")
			local W, D = plot:GetAttribute("Width") or 120, plot:GetAttribute("Depth") or 72
			local side = plot:GetAttribute("Side") or 1
			if c then
				local hw, hd = W / 2 + 9, D / 2 + 9
				-- верх газона на 0.18: ниже ветки дорожки (0.27), выше травы
				bevel(lawns, "Lawn", V3(hw * 2, 0.6, hd * 2), CFrame.new(c.X, GROUND_TOP - 0.12, c.Z), C(124, 222, 96))
				local gx = c.X + side * hw
				dashedRect(lawns, c.X - hw, c.X + hw, c.Z - hd, c.Z + hd, GROUND_TOP + 0.28,
					{ { gx - 3, gx + 3, c.Z - 13, c.Z + 13 } })
			end
		end
		-- кайма площади и кадки с цветами по углам
		local plazaZ0, plazaZ1 = L:GetAttribute("PlazaZ0") or 424, L:GetAttribute("PlazaZ1") or 568
		-- по верхней плите площади (448 в ширину, верх 1.6); у входа с аллеи
		-- и вдоль передней стены (доски, сундуки, проём) пунктира нет
		dashedRect(lawns, -224, 224, plazaZ0, plazaZ1, 1.72, { { -16, 16, plazaZ0 - 2, plazaZ0 + 4 }, { -134, 134, plazaZ1 - 4, plazaZ1 + 2 } }, 2.4)
		table.insert(report, string.format("земля: %d полос → 1 плита, площадь скруглена, 6 газонов", strips))
	end

	-- 3. Дорожки: аллея и ветки к огородам; камни тропы базы — снести
	if all or opts.paths then
		local old = model:FindFirstChild("Paths")
		if old then old:Destroy() end
		local stones = 0
		for _, p in ipairs(MAP.Path:GetChildren()) do
			if p:IsA("BasePart") and p.Position.Z < FRONT_Z then
				p:Destroy()
				stones += 1
			end
		end
		local pd = MAP.Path:FindFirstChild("path_decor")
		if pd then
			for _, p in ipairs(pd:GetDescendants()) do
				if p:IsA("BasePart") and p.Position.Z < FRONT_Z then p:Destroy() end
			end
		end
		local paths = Instance.new("Model")
		paths.Name = "Paths"
		paths.Parent = model
		local plazaZ0 = L:GetAttribute("PlazaZ0") or 424
		local skip = {}
		for _, plot in ipairs(MAP.Plots:GetChildren()) do
			local c = plot:GetAttribute("Center")
			if c then table.insert(skip, { c.Z - 10, c.Z + 10 }) end
		end
		-- аллея с лёгким изгибом (владелец: «не симметрично»)
		local alley = { V3(0, 0, Z0 + 10), V3(-3, 0, 120), V3(4, 0, 200), V3(-5, 0, 290), V3(3, 0, 370), V3(0, 0, plazaZ0 - 3) }
		path(paths, "Alley", alley, 28, 0, skip)
		local function alleyX(zz)
			for i = 1, #alley - 1 do
				if zz >= alley[i].Z and zz <= alley[i + 1].Z then
					local t = (zz - alley[i].Z) / (alley[i + 1].Z - alley[i].Z)
					return alley[i].X + (alley[i + 1].X - alley[i].X) * t
				end
			end
			return 0
		end
		for _, plot in ipairs(MAP.Plots:GetChildren()) do
			local c = plot:GetAttribute("Center")
			local side = plot:GetAttribute("Side") or (c.X < 0 and 1 or -1)
			if c then
				-- от кромки аллеи до нижней ступени крыльца (x ±53.2); на 0.03 ниже
				-- аллеи: конец ветки прячется под ней, верхние грани не спорят;
				-- ветка чуть косая — у каждой свой угол
				local ax = alleyX(c.Z)
				local dz = ({ -2.5, 3, -1.5, 2, -3, 1.5 })[plot:GetAttribute("Index") or 1] or 0
				path(paths, "Branch" .. plot.Name, { V3(ax - side * 12, 0, c.Z + dz), V3(-side * 54, 0, c.Z) }, 20, -0.03)
			end
		end
		table.insert(report, string.format("дорожки: %d камней тропы снесено, аллея и 6 веток", stones))
	end

	-- 4. Утёсы по стенам, углы, деревья
	if all or opts.walls then
		local old = model:FindFirstChild("Cliffs")
		if old then old:Destroy() end
		local cl = Instance.new("Model")
		cl.Name = "Cliffs"
		cl.Parent = model
		local runs = {
			{ a = V3(-HALF, 0, Z0), b = V3(HALF, 0, Z0), n = V3(0, 0, 1), capH = 3.4 },          -- задняя
			-- передние пролёты кончаются на 4 за проёмом: шапка стены (наружу
			-- на LEDGE) иначе входила бы в шапку первого пролёта луга (до x 81.6);
			-- лицо стены в этих 4 закрывает столб-башня входа
			{ a = V3(-HALF, 0, FRONT_Z), b = V3(-(GATE_X + 4), 0, FRONT_Z), n = V3(0, 0, -1), capH = 3.4 }, -- передняя слева
			{ a = V3(GATE_X + 4, 0, FRONT_Z), b = V3(HALF, 0, FRONT_Z), n = V3(0, 0, -1), capH = 3.4 },   -- передняя справа
			{ a = V3(-HALF, 0, Z0), b = V3(-HALF, 0, FRONT_Z), n = V3(1, 0, 0), capH = 3.0 },        -- запад
			{ a = V3(HALF, 0, Z0), b = V3(HALF, 0, FRONT_Z), n = V3(-1, 0, 0), capH = 3.0 },         -- восток
		}
		for _, r in ipairs(runs) do
			cliffRun(cl, r, rng, r.capH)
		end
		-- угловые массивы: чуть внутрь от угла, прячут стык шапок; все четыре
		-- разного размера, плюс один выступ посреди западной стены
		cornerMass(cl, V3(-HALF + 4, 0, Z0 + 4), rng, 26)
		cornerMass(cl, V3(HALF - 4, 0, Z0 + 4), rng, 18)
		cornerMass(cl, V3(-HALF + 4, 0, FRONT_Z - 4), rng, 20)
		cornerMass(cl, V3(HALF - 4, 0, FRONT_Z - 4), rng, 24)
		cornerMass(cl, V3(-HALF + 2, 0, 214), rng, 17)
		table.insert(report, "утёсы: 5 пролётов, 4 угла")
	end

	-- 4a. ВХОД В КОРИДОР (21 сентября 2026; владелец: «оформи вход, открой так,
	-- чтобы игрок свободно пробегал возле стенки»): проём расширен до ширины
	-- коридора (±78, тела стен в месте обрезаны, косяки снесены), по углам
	-- проёма — две башни-столба: круглый массив выше стены, зелёная макушка,
	-- столбик с фонарём-шаром; между макушками — гирлянда флажков с провисом;
	-- у подножий со стороны площади — клумбы, кусты и два фонаря аллейного
	-- образца. Всё проходимо; башня выступает в коридор на 2, в базу на 3 —
	-- бегущий вдоль стены её не задевает.
	if all or opts.gate then
		local old = model:FindFirstChild("Gate")
		if old then old:Destroy() end
		local g = Instance.new("Model")
		g.Name = "Gate"
		g.Parent = model
		local grng = Random.new(1201)
		local G = GROUND_TOP
		local PX, PZ, PD, PH = GATE_X + 6, FRONT_Z + 5, 16, WALL_H + 16
		local tops = {}
		for _, sx in ipairs({ -1, 1 }) do
			local x = sx * PX
			blob(g, "Pillar", V3(PD, PH, PD), CFrame.new(x, PH / 2 - 1.5, PZ) * CFrame.Angles(0, grng:NextNumber(0, math.pi), 0), pick(rng, PAL.cliff))
			blob(g, "PillarTop", V3(PD * 0.8, 5, PD * 0.8), CFrame.new(x, PH - 1.5 + 1.2, PZ), PAL.cap)
			local ty = PH - 1.5 + 3.2
			cyl(g, "LampPost", 1.2, 5, CFrame.new(x, ty + 2.5, PZ), C(72, 78, 104))
			blob(g, "LampCup", V3(3.2, 1.2, 3.2), CFrame.new(x, ty + 5.2, PZ), C(72, 78, 104))
			local lg = blob(g, "LampGlow", V3(2.8, 2.8, 2.8), CFrame.new(x, ty + 7.0, PZ), C(255, 236, 170))
			lg.Material = Enum.Material.Neon
			tops[sx] = V3(x, ty + 5.6, PZ)
			-- ТОРЕЦ ПЛЕЧА ПЕРЕДНЕЙ СТЕНЫ (26 сентября 2026; владелец по кадру
			-- с луга: «стена сломалась» — тёмная щель между башней входа и
			-- колонной луга). После расширения проёма до GateHalf торец плеча
			-- (x = ±GateHalf, от грани площади до грани луга) остался голым телом:
			-- одет теми же рядами чанков лицом в проём
			local wz0, wz1 = FRONT_Z - 0.4, BASE_Z1 + 8.8
			cladFace(g, grng, V3(sx * GATE_X, 0, wz0), V3(0, 0, 1), wz1 - wz0, V3(-sx, 0, 0), GROUND_TOP, WALL_H, 0)
			-- у подножия: клумба, кусты, фонарь (на площади, у стены)
			flowerbed(g, V3(sx * (GATE_X - 6), G, FRONT_Z - 6.5), sx * 0.35, grng)
			bush(g, V3(sx * (GATE_X + 17), G, FRONT_Z - 12), grng:NextNumber(0.9, 1.2), grng)
			bush(g, V3(sx * (GATE_X - 15), G, FRONT_Z - 5), grng:NextNumber(0.7, 0.9), grng)
			lamp(g, V3(sx * (GATE_X - 22), G, FRONT_Z - 9), sx)
		end
		-- гирлянда: верёвка с провисом между башнями, флажки через равный шаг
		local a, b = tops[-1], tops[1]
		local segs = 16
		local sag = 9
		local pts = {}
		for i = 0, segs do
			local t = i / segs
			local p = a:Lerp(b, t) - V3(0, sag * 4 * t * (1 - t), 0)
			table.insert(pts, p)
		end
		local ROPE = C(214, 166, 104)
		local FLAGS = { C(255, 118, 168), C(255, 220, 84), C(96, 205, 255), C(120, 226, 92), C(250, 250, 250) }
		for i = 1, segs do
			local p0, p1 = pts[i], pts[i + 1]
			local d = (p1 - p0)
			local cf = CFrame.lookAt((p0 + p1) / 2, p1) * CFrame.Angles(0, rad(90), 0)
			local rope = Instance.new("Part")
			rope.Shape = Enum.PartType.Cylinder
			rope.Size = V3(d.Magnitude + 0.3, 0.8, 0.8)
			rope.CFrame = cf
			finish(rope, g, "Rope", ROPE)
			-- флажок под серединой звена, по ходу верёвки
			local fc = (p0 + p1) / 2
			local along = V3(d.X, 0, d.Z).Unit
			-- флажок крупный: с земли под гирляндой в 45 студов мелкий читался крошкой
			local flag = bevel(g, "Flag", V3(4.2, 5.4, 0.3), CFrame.fromMatrix(fc - V3(0, 2.9, 0), along, V3(0, 1, 0)) * CFrame.Angles(0, 0, rad(grng:NextNumber(-6, 6))), FLAGS[(i % #FLAGS) + 1])
			flag.CanQuery = false
		end
		local cnt = 0
		for _, d in ipairs(g:GetDescendants()) do if d:IsA("BasePart") then cnt += 1 end end
		table.insert(report, string.format("вход: проём ±%.1f, две башни, гирлянда из %d флажков, %d деталей", GATE_X, segs, cnt))
	end

	-- 4b. Террасы за стенами: два объёмных яруса вверх и наружу, у коридора —
	-- лесенкой вниз
	if all or opts.terraces then
		local old = model:FindFirstChild("Terraces")
		if old then old:Destroy() end
		local tm = Instance.new("Model")
		tm.Name = "Terraces"
		tm.Parent = model
		local trng = Random.new(777)
		local tiers = tierTable(trng)
		-- сетка рядов: верх — верх полосы верхнего яруса, шаг — половина
		-- подъёма яруса (h + шапка): верх каждого блока лесенки — верх ряда
		GRID_TOP = tiers[2].y1 + 0.3
		GRID_PITCH = (tiers[2].y1 - tiers[1].y1) / 2
		local tops, ends = stairPlan(tiers, TIER_CAP)
		local function corner(k) return tiers[k].f end
		local STAIR_X = 86                                  -- первый блок сразу за телом стены луга (84.4)
		local function toStairs(k) return -(STAIR_X + ends[k] - 78) end
		-- сдвиги стыков рядов у лесенки, свои на каждую сторону и каждый ряд
		-- сетки (k): полоса яруса 1 ↔ блок 2 (ряды от k = 2), полоса яруса 2 ↔
		-- блок 3 (от k = 1), блок 1 ↔ блок 2 (от k = 3), бок яруса 2 ↔ бок
		-- лесенки (все ряды, кроме тех, что выше третьего блока)
		local function joinTable(minK)
			local t = { minK = minK }
			for k = 0, 9 do t[k] = trng:NextNumber(4, 12) end
			return t
		end
		local function joinsFor()
			local fl = joinTable(0)
			for k = 0, 9 do
				if GRID_TOP - k * GRID_PITCH > (tops[3] - TIER_CAP + 0.4) + 0.5 then fl[k] = 0 end
			end
			return { tier = { joinTable(2), joinTable(1) }, b12 = joinTable(3), flank = fl }
		end
		local joins = { [-1] = joinsFor(), [1] = joinsFor() }
		local runs = {
			-- шапки всех пролётов толщиной TIER_CAP — ту же толщину считает
			-- tierTable; с 3.4/3.0 низ следующей полосы висел над шапкой на 0.1–0.5
			{ a = V3(-HALF, 0, Z0), b = V3(HALF, 0, Z0), n = V3(0, 0, 1), capH = TIER_CAP, ea = corner, eb = corner },
			{ a = V3(-HALF, 0, Z0), b = V3(-HALF, 0, FRONT_Z), n = V3(1, 0, 0), capH = TIER_CAP, ea = corner, eb = corner },
			{ a = V3(HALF, 0, Z0), b = V3(HALF, 0, FRONT_Z), n = V3(-1, 0, 0), capH = TIER_CAP, ea = corner, eb = corner },
			-- передние: от лесенки до угла; торцевого чанка на срезе полосы нет —
			-- срез закрыт блоком лесенки той же высоты (ярус 1) или подступенком
			-- (ярус 2), а чанк входил бы в чанки подступенка
			{ a = V3(-HALF, 0, FRONT_Z), b = V3(-78, 0, FRONT_Z), n = V3(0, 0, -1), capH = TIER_CAP, ea = corner, eb = toStairs, join = joins[-1], joinAt = "B" },
			{ a = V3(78, 0, FRONT_Z), b = V3(HALF, 0, FRONT_Z), n = V3(0, 0, -1), capH = TIER_CAP, ea = toStairs, eb = corner, join = joins[1], joinAt = "A" },
		}
		for _, r in ipairs(runs) do
			terraceRun(tm, r, trng, tiers, r.capH, r.ea, r.eb)
		end
		terraceCorner(tm, V3(-HALF, 0, Z0), V3(-1, 0, 0), V3(0, 0, -1), tiers, trng)
		terraceCorner(tm, V3(HALF, 0, Z0), V3(1, 0, 0), V3(0, 0, -1), tiers, trng)
		terraceCorner(tm, V3(-HALF, 0, FRONT_Z), V3(-1, 0, 0), V3(0, 0, 1), tiers, trng)
		terraceCorner(tm, V3(HALF, 0, FRONT_Z), V3(1, 0, 0), V3(0, 0, 1), tiers, trng)
		stairs(tm, trng, tiers, tops, ends, -STAIR_X, -1, TIER_CAP, joins[-1])
		stairs(tm, trng, tiers, tops, ends, STAIR_X, 1, TIER_CAP, joins[1])
		-- подошва под террасами: тёмная плита в тон изнанки базы (Map.Underside,
		-- 124,98,76) от Y −15 до −4 — низ чанков тонет в неё, снизу остров
		-- читается цельным; четыре плиты без нахлёстов (нахлёст дал бы
		-- две подошвы в одной плоскости)
		local R = tiers[2].fn + 2
		local UC = C(124, 98, 76)
		local function plate(x0, x1, z0, z1)
			box(tm, "Under", V3(x1 - x0, 11, z1 - z0), CFrame.new((x0 + x1) / 2, -9.5, (z0 + z1) / 2), UC)
		end
		plate(-HALF - R, HALF + R, Z0 - R, Z0 + 2)
		plate(-HALF - R, -HALF + 2, Z0 + 2, FRONT_Z - 2)
		plate(HALF - 2, HALF + R, Z0 + 2, FRONT_Z - 2)
		plate(-HALF - R, -STAIR_X + 0.4, FRONT_Z - 2, FRONT_Z + R)
		plate(STAIR_X - 0.4, HALF + R, FRONT_Z - 2, FRONT_Z + R)
		local cnt = 0
		for _, d in ipairs(tm:GetDescendants()) do if d:IsA("BasePart") then cnt += 1 end end
		table.insert(report, string.format("террасы: 2 яруса по %d до Y %.0f, наружу до %.0f, лесенка %d блоков до x %d, %d деталей",
			LEDGE,
			tiers[2].y1 + TIER_CAP, tiers[2].fn + 2, STEPS, STAIR_X + STEPS * STEP_W, cnt))
	end

	-- 5. Убранство внутри базы — расставлено РУКАМИ, не зеркально
	-- (владелец: «не симметрично и чуть-чуть деталей»): запад — роща
	-- у заднего угла и одиночки, восток — пруд у стены, пара деревьев,
	-- больше цветов; фонари вдоль аллеи через разный шаг.
	if all or opts.trees then
		local old = model:FindFirstChild("Trees")
		if old then old:Destroy() end
		local tr = Instance.new("Model")
		tr.Name = "Trees"
		tr.Parent = model
		local G = GROUND_TOP
		-- ПОСТОЯННОЕ стоит на своих местах: пруд, скамейки, клумбы, указатели,
		-- изгороди, фонари. ЖИВОЕ — деревья, кусты, камни, цветы, грибы, пни —
		-- ГРУППАМИ наугад по свободной земле (26 сентября 2026; владелец:
		-- «вокруг огородов слишком симметрично все деревья стоят … чтобы не
		-- казалось игроку, что всё одинаково, чтобы было более живое»).
		-- Прежний ручной список держал деревья двумя столбиками вдоль боковых
		-- стен — сверху это читалось аллеей из одинаковых капель.
		local taken = {} -- { x, z, r }
		local function take(x, z, r) table.insert(taken, { x, z, r }) end
		-- Постоянное — ОТ РЯДОВ ОГОРОДОВ, а не числами: огороды росли ×1.5
		-- (26 сентября 2026), и пруд с изгородями по старым координатам
		-- оказались бы внутри огородов. rows — центры рядов по Z, gaps — середины
		-- проходов между рядами, px — середина огорода по X, ox — наружная
		-- кромка огорода (без газона)
		local rowSet, rows, PD, PW, PX = {}, {}, 72, 120, 120
		for _, p in ipairs(MAP.Plots:GetChildren()) do
			local c = p:GetAttribute("Center")
			if c then
				local key = math.floor(c.Z + 0.5)
				if not rowSet[key] then rowSet[key] = true; table.insert(rows, c.Z) end
				PD, PW, PX = p:GetAttribute("Depth") or PD, p:GetAttribute("Width") or PW, math.abs(c.X)
			end
		end
		table.sort(rows)
		local gaps = {}
		for i = 1, #rows - 1 do gaps[i] = (rows[i] + rows[i + 1]) / 2 end
		local ox = PX + PW / 2
		local g1, g2 = gaps[1] or 150, gaps[2] or gaps[1] or 290
		local zLast = (rows[#rows] or 360) + PD / 2
		pond(tr, V3(PX + 50, G, g2), 11, 8, rng) take(PX + 50, g2, 20)
		bench(tr, V3(-PX + 30, G, g1), 0, rng) take(-PX + 30, g1, 7)
		bench(tr, V3(PX - 50, G, g2), 3.14, rng) take(PX - 50, g2, 7)
		flowerbed(tr, V3(PX + 6, G, g1), 0, rng) take(PX + 6, g1, 8)
		flowerbed(tr, V3(-PX + 90, G, g2), 0.3, rng) take(-PX + 90, g2, 8)
		signpost(tr, V3(-26, G, Z0 + 24), rng) take(-26, Z0 + 24, 4)
		signpost(tr, V3(40, G, zLast + 8), rng) take(40, zLast + 8, 4)
		-- изгороди за огородами (между огородом и стеной), не у всех: не зеркально
		local hx = (ox + 9 + HALF) / 2
		for _, h in ipairs({ { -1, 1, -0.45, 0.15 }, { 1, 2, -0.3, 0.3 }, { -1, 3, -0.2, 0.4 }, { 1, 1, 0.05, 0.45 } }) do
			local rz = rows[h[2]] or rows[#rows] or 200
			local za, zb = rz + h[3] * PD, rz + h[4] * PD
			hedge(tr, V3(h[1] * hx, G, za), V3(h[1] * hx, G, zb), rng)
			for z = za, zb, 8 do take(h[1] * hx, z, 4) end
		end
		-- клумбы и фонари вдоль аллеи вперемешку
		for _, z in ipairs(rows) do flowerbed(tr, V3(-22, G, z + 2), 0, rng) end
		for _, z in ipairs(gaps) do flowerbed(tr, V3(22, G, z - 4), 0, rng) end
		flowerbed(tr, V3(22, G, zLast + 4), 0, rng)

		local rects = {}
		for _, p in ipairs(MAP.Plots:GetChildren()) do
			local c = p:GetAttribute("Center")
			local W, D = p:GetAttribute("Width") or 120, p:GetAttribute("Depth") or 72
			if c then
				table.insert(rects, { c.X - W / 2 - 8, c.X + W / 2 + 8, c.Z - D / 2 - 8, c.Z + D / 2 + 8 })
				-- ветка дорожки от аллеи к калитке и крыльцо: перед калиткой пусто
				local gx = c.X + (p:GetAttribute("Side") or 1) * W / 2
				table.insert(rects, { math.min(0, gx) - 2, math.max(0, gx) + 2, c.Z - 15, c.Z + 15 })
			end
		end
		local ZMAX = (L:GetAttribute("PlazaZ0") or 424) - 6
		local function free(x, z, r, gap)
			if math.abs(x) < 30 + r * 0.6 or math.abs(x) > HALF - 5 - r then return false end
			if z < Z0 + 5 + r or z > ZMAX - r * 0.5 then return false end
			for _, q in ipairs(rects) do
				local dx = math.max(q[1] - x, 0, x - q[2])
				local dz = math.max(q[3] - z, 0, z - q[4])
				if (dx == 0 and dz == 0) or dx * dx + dz * dz < (r * 0.8) ^ 2 then return false end
			end
			for _, t in ipairs(taken) do
				local need = (t[3] + r) * gap
				if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < need * need then return false end
			end
			return true
		end
		-- порода: в основном луг (форма кроны своя у каждого), изредка сакура
		-- и «осень» — пятна цвета, а не ряд
		local SPECIES = { TREE_TH.meadow, TREE_TH.meadow, TREE_TH.meadow, TREE_TH.meadow, TREE_TH.meadow, TREE_TH.sakura, TREE_TH.autumn }
		local R = { tree = 7.5, bush = 3.6, rock = 2.6, flowers = 3.2, stump = 2.6, mush = 2.2 }
		-- состав группы: { вид, масштаб от, до, разлёт от центра, вероятность }
		local KINDS = {
			{ 4, { { "tree", 1.2, 1.6, 0, 1 }, { "tree", 0.9, 1.3, 14, 1 }, { "tree", 0.8, 1.1, 17, 0.6 }, { "bush", 0.9, 1.3, 12, 1 }, { "bush", 0.8, 1.1, 13, 0.7 }, { "mush", 0.9, 1.2, 10, 0.6 } } },
			{ 3, { { "tree", 1.0, 1.4, 0, 1 }, { "tree", 0.85, 1.2, 12, 1 }, { "bush", 0.9, 1.2, 9, 1 }, { "rock", 0.9, 1.3, 11, 0.5 } } },
			{ 2, { { "tree", 1.5, 1.9, 0, 1 }, { "flowers", 1.0, 1.3, 11, 1 }, { "flowers", 0.9, 1.2, 12, 0.7 }, { "stump", 0.9, 1.1, 12, 0.5 } } },
			{ 3, { { "bush", 1.0, 1.3, 0, 1 }, { "bush", 0.9, 1.2, 7, 1 }, { "bush", 0.8, 1.1, 8, 0.7 }, { "rock", 1.0, 1.4, 8, 1 }, { "mush", 0.9, 1.2, 8, 0.6 }, { "flowers", 0.9, 1.2, 9, 0.6 } } },
			{ 2, { { "flowers", 1.0, 1.3, 0, 1 }, { "flowers", 0.9, 1.2, 8, 1 }, { "stump", 0.9, 1.2, 9, 0.8 }, { "mush", 0.9, 1.2, 8, 1 }, { "rock", 0.8, 1.1, 9, 0.6 } } },
		}
		local KW = 0
		for _, k in ipairs(KINDS) do KW += k[1] end
		local srng = Random.new(4242)
		local count, groups, tries = 0, 0, 0
		while groups < 24 and tries < 3000 do
			tries += 1
			-- стороны по очереди, всё прочее наугад: поровну, но не зеркально
			local side = (groups % 2 == 0) and -1 or 1
			local x = side * srng:NextNumber(30, HALF - 8)
			local z = srng:NextNumber(Z0 + 8, ZMAX)
			if free(x, z, 9, 1.25) then
				groups += 1
				local r0 = srng:NextNumber(0, KW)
				local kind = KINDS[1][2]
				for _, k in ipairs(KINDS) do
					r0 -= k[1]
					if r0 <= 0 then kind = k[2] break end
				end
				local ang = srng:NextNumber(0, math.pi * 2)
				for _, mb in ipairs(kind) do
					if srng:NextNumber() <= mb[5] then
						local what = mb[1]
						local sc = srng:NextNumber(mb[2], mb[3])
						local rr = R[what] * sc
						for _ = 1, 14 do
							ang += srng:NextNumber(0.9, 2.4)
							local d = mb[4] * srng:NextNumber(0.7, 1.15)
							local px, pz = x + math.cos(ang) * d, z + math.sin(ang) * d
							if free(px, pz, rr, what == "tree" and 0.62 or 0.5) then
								local pos = V3(px, G, pz)
								if what == "tree" then
									tree(tr, pos, sc, srng, SPECIES[srng:NextInteger(1, #SPECIES)])
									count += 1
								elseif what == "bush" then bush(tr, pos, sc, srng)
								elseif what == "rock" then rock(tr, pos, sc, srng)
								elseif what == "flowers" then flowers(tr, pos, sc, srng)
								elseif what == "stump" then stump(tr, pos, sc, srng)
								else mushroom(tr, pos, sc, srng)
								end
								take(px, pz, rr)
								break
							end
						end
					end
				end
			end
		end
		-- фонари вдоль аллеи: слева на один больше, чем справа, шаг гуляет;
		-- от задней стены до площади (длину базы задаёт Layout)
		local lz0, lz1 = Z0 + 34, ZMAX - 18
		local nl = math.max(4, math.floor((lz1 - lz0) / 64 + 0.5))
		local lrng = Random.new(515)
		for i = 0, nl do lamp(tr, V3(-17, G, lz0 + (lz1 - lz0) * i / nl + lrng:NextNumber(-6, 6)), -1) end
		for i = 0, nl - 1 do lamp(tr, V3(17, G, lz0 + (lz1 - lz0) * (i + 0.5) / nl + lrng:NextNumber(-6, 6)), 1) end
		-- крупного дерева у площади больше нет (владелец: «убери это дерево,
		-- которое одно» — оно стояло на площади перед левой доской лидеров)
		table.insert(report, string.format("убранство: %d групп, %d деревьев, пруд, 9 фонарей", groups, count))
	end

	CHS:SetWaypoint("cartoon base: after")
	local n = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then n += 1 end
	end
	table.insert(report, "деталей в cartoon: " .. n)
	return table.concat(report, "\n")
end

-- Точки камеры для кадров
function T.layout()
	return {
		overview = { V3(0, 120, -60), V3(0, 0, 300) },
		alley = { V3(30, 12, 330), V3(-140, 8, 210) },
		corner = { V3(-150, 14, 120), V3(-240, 20, 40) },
		plaza = { V3(0, 30, 380), V3(0, 4, 520) },
	}
end

return T
