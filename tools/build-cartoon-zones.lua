--!nocheck
-- МУЛЬТЯШНЫЕ ЛОКАЦИИ 1…10 — третий шаг переделки карты под стиль Pet
-- Simulator (21 сентября 2026; см. docs/cartoon-style.md, база —
-- tools/build-cartoon-base.lua, огороды — tools/build-cartoon-plots.lua).
--
-- Что делает T.build({ 1, 2, … }) для каждой локации:
--   • земля (плиты Map.Ground в границах локации) — плоский цвет темы,
--     SmoothPlastic, точки на верхней грани в тон;
--   • стены — тела Map.Walls остаются (коллизия, Bounds, Zones.readWalls),
--     красятся в «шовный» тон темы (у вулкана и космоса — неон: в зазорах
--     между чанками светятся лава и туманность), брусья поверх снесены;
--     старая кладка `<тема>_masonry` СНЕСЕНА, вместо неё утёс: три ряда
--     скруглённых чанков разной длины и выноса, шапка поверх, деревья темы
--     на шапке; уступы коридора закрываются короткими пролётами — грань
--     берётся с каждого тела стены;
--   • тропа из камней в локации снесена, вместо неё СПЛОШНАЯ дорожка
--     по осевой линии камней (осевая снимается с камней до сноса:
--     корзины по Z, средний X): скруглённые плиты между точками и диски
--     в узлах, чтобы стыки не рвались;
--   • старое убранство (`<тема>_decor/_wall/_field/_floor`, sakura_garden,
--     path_decor) СНЕСЕНО; `overhead` остаётся, материалы — в SmoothPlastic;
--   • новое убранство темы у стен (деревья, кусты, камни, кораллы, кактусы,
--     грибы, кристаллы, лавовые лужи, облака…) со случайным шагом, без
--     зеркала, плюс редкая мелочь на полу не ближе 14 к дорожке. Всё
--     проходимо, CanQuery ВКЛЮЧЁН — норы обходят декор через
--     GetPartBoundsInBox (Zones.clutterAt);
--   • океан: вода, пена и песок Scenery.Sea — плоский цвет, мост —
--     SmoothPlastic.
-- Всё новое — в Map.Scenery.<n>_<тема>.cartoon. Скруглённые меши —
-- шаблоны ServerStorage.CartoonMeshes (bevel/blob), см. базу.
--
-- Запуск: копия одним файлом в src/shared/CartoonZonesTool.luau, загрузчик
-- по Source из песочницы MCP, T.build({ 1 }) — одна локация, T.build() —
-- все десять (≈ по 1–2 с на локацию); waypoint до/после. Файл удалить после.

local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local CHS = game:GetService("ChangeHistoryService")
local V3 = Vector3.new
local C = Color3.fromRGB
local rad = math.rad

local MAP = workspace:WaitForChild("Map")
local Config = require(RS.Shared.Config)
local WALL_H = MAP.Layout:GetAttribute("WallHeight") or 36
local TEX_DOTS = "rbxassetid://140616373326751"
local PATH_W = 18

local SP, NE = Enum.Material.SmoothPlastic, Enum.Material.Neon

-- Палитры тем: ground/dots — земля, cliff — тона чанков, seam — тело стены
-- в зазорах (neonSeam — светится), cap — шапка, path/pathJoint — дорожка,
-- trunk/leaf — дерево темы
local THEMES = {
	meadow = { fruit = C(226, 62, 58), ground = C(104, 206, 78), dots = C(168, 240, 132), cliff = { C(226, 188, 132), C(210, 170, 116), C(236, 200, 146), C(218, 180, 124) }, seam = C(150, 116, 78), cap = C(96, 200, 72), path = C(156, 166, 224), trunk = C(146, 98, 62), leaf = { C(84, 196, 60), C(112, 222, 84), C(140, 236, 106) } },
	tropics = { ground = C(238, 208, 140), dots = C(250, 232, 180), cliff = { C(226, 150, 92), C(206, 130, 76), C(238, 170, 112), C(214, 140, 84) }, seam = C(140, 80, 48), cap = C(244, 216, 150), path = C(204, 190, 222), trunk = C(160, 110, 70), leaf = { C(92, 190, 80), C(120, 210, 96), C(150, 226, 116) } },
	-- джунгли: тёмная трава, глинистая тропа, мшистый утёс, лианы с шапки
	jungle = { fruit = C(255, 170, 60), ground = C(60, 152, 62), dots = C(96, 190, 96), cliff = { C(118, 150, 104), C(98, 130, 88), C(136, 166, 120), C(108, 140, 96) }, seam = C(42, 60, 42), cap = C(48, 140, 56), path = C(160, 118, 76), trunk = C(112, 74, 46), leaf = { C(38, 128, 48), C(58, 158, 64), C(88, 186, 84) } },
	ocean = { ground = C(226, 208, 168), dots = C(244, 232, 200), cliff = { C(152, 172, 204), C(132, 152, 188), C(170, 190, 218), C(142, 162, 196) }, seam = C(80, 100, 140), cap = C(70, 190, 176), path = C(204, 196, 168), trunk = C(120, 140, 170), leaf = { C(255, 130, 140), C(255, 170, 90), C(255, 210, 110) } },
	sakura = { fruit = C(255, 182, 214), ground = C(232, 224, 214), dots = C(246, 240, 232), cliff = { C(212, 192, 198), C(196, 174, 182), C(226, 206, 212), C(204, 184, 190) }, seam = C(116, 90, 100), cap = C(110, 200, 110), path = C(118, 118, 132), trunk = C(120, 82, 60), leaf = { C(240, 150, 190), C(250, 175, 205), C(255, 200, 222) } },
	mushroom = { capStep = { 40, 75 }, ground = C(122, 98, 140), dots = C(160, 136, 180), cliff = { C(142, 102, 142), C(122, 86, 124), C(162, 122, 162), C(132, 94, 134) }, seam = C(64, 40, 70), cap = C(90, 190, 150), path = C(178, 152, 200), trunk = C(226, 214, 190), leaf = { C(230, 70, 80), C(150, 90, 220), C(250, 160, 60) } },
	crystal = { capStep = { 40, 75 }, ground = C(122, 134, 178), dots = C(160, 172, 210), cliff = { C(112, 122, 164), C(96, 104, 146), C(130, 140, 182), C(104, 114, 156) }, seam = C(50, 50, 82), cap = C(200, 222, 244), path = C(96, 106, 150), trunk = C(150, 180, 230), leaf = { C(120, 200, 255), C(170, 140, 255), C(210, 230, 255) } },
	volcano = { capStep = { 40, 75 }, ground = C(58, 50, 54), dots = C(92, 76, 72), cliff = { C(80, 72, 76), C(64, 58, 62), C(96, 86, 90), C(72, 64, 68) }, seam = C(255, 110, 40), neonSeam = true, cap = C(118, 58, 50), path = C(52, 46, 50), trunk = C(46, 38, 40), leaf = { C(60, 50, 52), C(72, 60, 62), C(84, 70, 72) } },
	cosmos = { capStep = { 40, 75 }, ground = C(38, 32, 66), dots = C(92, 80, 140), cliff = { C(72, 62, 112), C(58, 50, 94), C(90, 78, 132), C(66, 56, 104) }, seam = C(160, 70, 230), neonSeam = true, cap = C(96, 88, 152), path = C(88, 82, 138), trunk = C(120, 110, 170), leaf = { C(90, 200, 230), C(160, 120, 255), C(220, 140, 255) } },
	-- небо: белый пол читался снегом — земля мятная трава, утёсы облачные, кайма золото
	sky = { capStep = { 40, 75 }, ground = C(138, 222, 156), dots = C(190, 242, 200), cliff = { C(246, 242, 236), C(230, 226, 222), C(252, 250, 246), C(238, 234, 230) }, seam = C(180, 190, 220), cap = C(255, 214, 120), path = C(176, 196, 240), trunk = C(196, 150, 100), leaf = { C(110, 218, 122), C(150, 236, 150), C(196, 246, 184) } },
}
local ROCK = { C(150, 160, 196), C(128, 138, 178) }
local WHITE = C(250, 250, 250)

local T = {}

----------------------------------------------------------------
-- Кирпичики
----------------------------------------------------------------
local function tmpl(kind)
	local f = SS:FindFirstChild("CartoonMeshes")
	local m = f and f:FindFirstChild(kind)
	if not m then error("ServerStorage.CartoonMeshes." .. kind .. " не найден") end
	return m
end

local function finish(p, parent, name, color, props)
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = true -- норы обходят декор по коробкам
	p.CanTouch = false
	p.CastShadow = true
	p.Material = SP
	p.Color = color
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = parent
	return p
end
local function bevel(parent, name, size, cf, color, props)
	local p = tmpl("bevel"):Clone()
	p.Size, p.CFrame = size, cf
	return finish(p, parent, name, color, props)
end
local function blob(parent, name, size, cf, color, props)
	local p = tmpl("blob"):Clone()
	p.Size, p.CFrame = size, cf
	return finish(p, parent, name, color, props)
end
local function box(parent, name, size, cf, color, props)
	local p = Instance.new("Part")
	p.Size, p.CFrame = size, cf
	return finish(p, parent, name, color, props)
end
local function ball(parent, name, d, cf, color, props)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size, p.CFrame = V3(d, d, d), cf
	return finish(p, parent, name, color, props)
end
-- ОСЬ ЦИЛИНДРА — ЛОКАЛЬНАЯ Y РАМЫ cf (стоймя без поворота; вдоль X рамы —
-- Angles(0, 0, 90°), вдоль Z рамы — Angles(90°, 0, 0)). Половина вещей на стенах
-- 6…10 была собрана в обратном допущении: столб маяка и стойка ветряка лежали,
-- бревно стояло, солнце-барельеф было плитой плашмя, кронштейны — столбиками
local function cyl(parent, name, d, h, cf, color, props)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = V3(h, d, d)
	p.CFrame = cf * CFrame.Angles(0, 0, rad(90))
	return finish(p, parent, name, color, props)
end
local function pick(rng, list) return list[rng:NextInteger(1, #list)] end
-- лёгкий наклон: ничего не стоит ровно (владелец: «чтобы фигуры не ровно стояли»)
local function tilt(rng, deg)
	return CFrame.Angles(rad(rng:NextNumber(-deg, deg)), rng:NextNumber(0, math.pi * 2), rad(rng:NextNumber(-deg, deg)))
end
local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

----------------------------------------------------------------
-- Набор убранства (все на pos = точка на земле)
----------------------------------------------------------------
local function tree(parent, pos, s, rng, th)
	local m = model(parent, "Tree")
	local trunkH = 8 * s
	-- ствол с наклоном до 6°, крона уезжает вслед за макушкой
	local lean = rad(rng:NextNumber(2, 6))
	local leanA = rng:NextNumber(0, math.pi * 2)
	local leanDir = V3(math.cos(leanA), 0, math.sin(leanA))
	local frame = CFrame.new(pos) * CFrame.Angles(0, -leanA, 0) * CFrame.Angles(0, 0, -lean) * CFrame.Angles(0, leanA, 0)
	local dark = th.trunk:Lerp(C(0, 0, 0), 0.22)
	cyl(m, "Trunk", 3.2 * s, trunkH + 1, frame * CFrame.new(0, trunkH / 2 - 0.5, 0), th.trunk)
	-- НАПЛЫВ КОРНЕЙ: без него ствол читается трубой, воткнутой в землю
	for i = 1, 4 do
		local a = leanA + i * math.pi / 2 + rng:NextNumber(-0.3, 0.3)
		blob(m, "Root", V3(2.0, 1.5, 3.0) * s,
			CFrame.new(pos + V3(math.cos(a) * 1.7 * s, 0.5 * s, math.sin(a) * 1.7 * s))
				* CFrame.Angles(0, -a, rad(12)), th.trunk)
	end
	-- пояс коры и дупло
	cyl(m, "Bark", 3.35 * s, 0.6 * s, frame * CFrame.new(0, trunkH * 0.46, 0), dark)
	if rng:NextNumber() < 0.45 then
		blob(m, "Hollow", V3(1.4, 1.8, 0.9) * s, frame * CFrame.new(0, trunkH * 0.62, 1.5 * s), dark)
	end
	pos = pos + leanDir * math.sin(lean) * trunkH
	local yaw = rng:NextNumber(0, math.pi * 2)
	-- ветка из-под кроны: силуэт перестаёт быть «леденцом на палке»
	local ba = yaw + rng:NextNumber(0, math.pi)
	local bl = 5.4 * s
	blob(m, "Branch", V3(bl, 1.1 * s, 1.1 * s),
		CFrame.new(pos + V3(math.cos(ba) * bl * 0.45, trunkH - 2.4 * s, math.sin(ba) * bl * 0.45))
			* CFrame.Angles(0, -ba, rad(24)), th.trunk)
	local tiers = {
		{ d = 15, h = 9, y = trunkH - 1.5 * s, off = 0 },
		{ d = 12, h = 8, y = trunkH + 4.5 * s, off = 2.4 },
		{ d = 8.5, h = 6, y = trunkH + 9.5 * s, off = 1.2 },
	}
	local tops = {}
	for i, t in ipairs(tiers) do
		local a = yaw + i * 2.1
		local off = V3(math.cos(a) * t.off * s, 0, math.sin(a) * t.off * s)
		local c = pos + off + V3(0, t.y + t.h * s / 2, 0)
		blob(m, "Leaf", V3(t.d * s, t.h * s, t.d * s * rng:NextNumber(0.9, 1.05)), CFrame.new(c) * tilt(rng, 7), th.leaf[i])
		-- ДЕТАЛИ КРОНЫ (26 сентября 2026; владелец: «луг и джунгли — объекты
		-- есть, но не детализированы»): вокруг каждого яруса 3–4 пухлых клока
		-- по краю, светлые «блики» сверху, тёмные снизу — крона перестаёт быть
		-- тремя одинаковыми эллипсоидами
		for k = 1, (i == 3) and 3 or 4 do
			local ka = a + k * (math.pi * 2 / 4) + rng:NextNumber(-0.3, 0.3)
			local kd = t.d * s * rng:NextNumber(0.34, 0.46)
			blob(m, "Tuft", V3(kd, kd * 0.72, kd), CFrame.new(c + V3(math.cos(ka) * t.d * s * 0.42, rng:NextNumber(-0.6, 0.8) * s, math.sin(ka) * t.d * s * 0.42)) * tilt(rng, 10),
				(k % 2 == 0) and th.leaf[i] or th.leaf[math.max(1, i - 1)])
		end
		blob(m, "Shine", V3(t.d * s * 0.45, t.h * s * 0.34, t.d * s * 0.4), CFrame.new(c + V3(-0.2 * t.d * s, t.h * s * 0.3, -0.12 * t.d * s)) * tilt(rng, 6),
			th.leaf[i]:Lerp(C(255, 255, 255), 0.22))
		tops[i] = { c = c, d = t.d * s }
	end
	-- вторая ветка и сучок
	local b2 = ba + math.pi * rng:NextNumber(0.7, 1.3)
	blob(m, "Branch", V3(bl * 0.8, 0.9 * s, 0.9 * s),
		CFrame.new(pos + V3(math.cos(b2) * bl * 0.36, trunkH - 3.4 * s, math.sin(b2) * bl * 0.36)) * CFrame.Angles(0, -b2, rad(30)), th.trunk)
	blob(m, "Knot", V3(1.0, 1.0, 0.7) * s, frame * CFrame.new(0.8 * s, trunkH * 0.3, 1.45 * s), dark)
	-- гнездо или скворечник у каждого третьего
	if rng:NextNumber() < 0.3 then
		local na = yaw + 0.8
		local np = pos + V3(math.cos(na) * 1.9 * s, trunkH - 2.2 * s, math.sin(na) * 1.9 * s)
		blob(m, "Nest", V3(2.2, 0.9, 2.2) * s, CFrame.new(np), C(150, 110, 70))
		for e = 0, 2 do
			ball(m, "Egg", 0.55 * s, CFrame.new(np + V3((e - 1) * 0.5 * s, 0.4 * s, 0)), C(170, 220, 240))
		end
	end
	-- плоды или цветы СНАРУЖИ кроны (правило: на радиусе листвы их съедает)
	if th.fruit then
		for i = 1, 5 do
			local a = yaw * 1.7 + i * 1.31
			local t = tops[rng:NextInteger(1, 3)]
			local r = t.d * 0.46
			blob(m, "Fruit", V3(1.5, 1.5, 1.5) * s,
				CFrame.new(t.c + V3(math.cos(a) * r, rng:NextNumber(-1, 0.6) * s, math.sin(a) * r)), th.fruit)
		end
	end
	-- мох у комля и опавшая листва
	blob(m, "Moss", V3(6.5, 1.0, 5.5) * s, CFrame.new(pos + V3(0, 0.25, 0)) * tilt(rng, 6), th.leaf[1]:Lerp(C(0, 0, 0), 0.12))
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(3.5, 7) * s
		blob(m, "Litter", V3(1.6, 0.3, 1.2) * s,
			CFrame.new(pos + V3(math.cos(a) * r, 0.2, math.sin(a) * r)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
			th.leaf[rng:NextInteger(1, #th.leaf)])
	end
	return m
end

local function bush(parent, pos, s, rng, th, bloom)
	local m = model(parent, "Bush")
	local n = rng:NextInteger(3, 4)
	for i = 1, n do
		local d = (4.2 + rng:NextNumber(0, 1.8)) * s
		local a = rng:NextNumber(0, math.pi * 2)
		local r = (i == 1) and 0 or 1.6 * s
		blob(m, "Leaf", V3(d, d * 0.75, d),
			CFrame.new(pos + V3(math.cos(a) * r, d * 0.75 / 2 - 0.3, math.sin(a) * r)) * tilt(rng, 10),
			th.leaf[rng:NextInteger(1, 2)])
	end
	-- веточки изнутри и подстилка: куст перестаёт быть комом
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		cyl(m, "Twig", 0.4 * s, 3.4 * s,
			CFrame.new(pos + V3(math.cos(a) * 1.2 * s, 1.7 * s, math.sin(a) * 1.2 * s))
				* CFrame.Angles(0, -a, rad(rng:NextNumber(10, 26))), th.trunk)
	end
	blob(m, "Base", V3(5.4, 0.9, 4.6) * s, CFrame.new(pos + V3(0, 0.3, 0)) * tilt(rng, 8), th.leaf[2]:Lerp(C(0, 0, 0), 0.18))
	-- клоки по краю и светлая макушка: куст из четырёх шаров читался горкой
	for i = 1, 4 do
		local a = i * 1.57 + rng:NextNumber(-0.4, 0.4)
		local d = rng:NextNumber(1.8, 2.6) * s
		blob(m, "Tuft", V3(d, d * 0.7, d), CFrame.new(pos + V3(math.cos(a) * 2.6 * s, rng:NextNumber(1.2, 2.4) * s, math.sin(a) * 2.6 * s)) * tilt(rng, 12), th.leaf[rng:NextInteger(1, 2)])
	end
	blob(m, "Shine", V3(2.8, 1.2, 2.4) * s, CFrame.new(pos + V3(-0.4 * s, 3.4 * s, -0.3 * s)), th.leaf[1]:Lerp(C(255, 255, 255), 0.24))
	if not bloom and rng:NextNumber() < 0.45 then
		for i = 1, 6 do
			local a = i * 1.05 + rng:NextNumber(0, 0.5)
			ball(m, "Berry", 0.6 * s, CFrame.new(pos + V3(math.cos(a) * 2.5 * s, rng:NextNumber(1.4, 2.8) * s, math.sin(a) * 2.5 * s)), C(226, 60, 80))
		end
	end
	if bloom then
		for i = 1, 5 do
			local a = i * 1.26 + rng:NextNumber(0, 1)
			local rr = rng:NextNumber(1.2, 2.2) * s
			blob(m, "Bloom", V3(1.1, 0.9, 1.1) * s,
				CFrame.new(pos + V3(math.cos(a) * rr, rng:NextNumber(2.4, 3.6) * s, math.sin(a) * rr)), bloom)
		end
	end
	return m
end

local function rock(parent, pos, s, rng, tones)
	local m = model(parent, "Rock")
	local col = pick(rng, tones or ROCK)
	local d = (2.6 + rng:NextNumber(0, 3)) * s
	blob(m, "Body", V3(d, d * 0.62, d * rng:NextNumber(0.8, 1.2)),
		CFrame.new(pos + V3(0, d * 0.31 - 0.5, 0)) * tilt(rng, 14), col)
	-- скол, мох и крошка вокруг: одинокий ком читался картофелиной
	blob(m, "Chip", V3(d * 0.5, d * 0.34, d * 0.44),
		CFrame.new(pos + V3(d * 0.3, d * 0.42, -d * 0.2)) * tilt(rng, 22), col:Lerp(WHITE, 0.18))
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
	-- второй камень поменьше вплотную и травка у подножия
	blob(m, "Body2", V3(d * 0.6, d * 0.46, d * 0.55),
		CFrame.new(pos + V3(-d * 0.45, d * 0.2 - 0.3, d * 0.3)) * tilt(rng, 18), col:Lerp(C(0, 0, 0), 0.1))
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Grass", V3(0.5, 1.4, 0.5) * s, CFrame.new(pos + V3(math.cos(a) * d * 0.55, 0.5 * s, math.sin(a) * d * 0.55)) * CFrame.Angles(rad(rng:NextNumber(-20, 20)), 0, rad(rng:NextNumber(-20, 20))), C(104, 206, 78))
	end
	return m
end

local FLOWER = { C(255, 118, 168), C(255, 220, 84), WHITE, C(150, 190, 255), C(255, 150, 80) }
local FLOWER = { C(255, 118, 168), C(255, 220, 84), WHITE, C(150, 190, 255), C(255, 150, 80) }
local function flowers(parent, pos, s, rng, colors)
	local m = model(parent, "Flowers")
	colors = colors or FLOWER
	local col = pick(rng, colors)
	local n = rng:NextInteger(5, 7)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(0, 0.6)
		local r = rng:NextNumber(0.8, 2.4) * s
		local d = rng:NextNumber(1.1, 1.6) * s
		local hh = rng:NextNumber(1.1, 1.8) * s
		local c = pos + V3(math.cos(a) * r, 0, math.sin(a) * r)
		cyl(m, "Stem", 0.36 * s, hh, CFrame.new(c + V3(0, hh / 2, 0)) * CFrame.Angles(0, 0, rad(rng:NextNumber(-8, 8))), C(112, 222, 84))
		local top = c + V3(0, hh, 0)
		local cc = (rng:NextNumber() < 0.75) and col or pick(rng, colors)
		-- венчик: шесть лепестков вокруг сердцевины вместо одного шарика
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
	-- листья у земли и пара бутонов
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Leaf", V3(2.2, 0.35, 1.2) * s,
			CFrame.new(pos + V3(math.cos(a) * 1.4 * s, 0.25, math.sin(a) * 1.4 * s)) * CFrame.Angles(0, -a, rad(8)), C(104, 206, 78))
	end
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		local c = pos + V3(math.cos(a) * 2.2 * s, 0, math.sin(a) * 2.2 * s)
		cyl(m, "Stem", 0.3 * s, 1.0 * s, CFrame.new(c + V3(0, 0.5 * s, 0)), C(112, 222, 84))
		blob(m, "Bud", V3(0.8, 1.1, 0.8) * s, CFrame.new(c + V3(0, 1.2 * s, 0)), col)
	end
	return m
end

local MUSH = { C(240, 70, 60), C(255, 170, 60), C(120, 150, 255), C(200, 90, 230) }
local MUSH = { C(240, 70, 60), C(255, 170, 60), C(120, 150, 255), C(200, 90, 230) }
local function mushroom(parent, pos, s, rng, glow)
	local m = model(parent, "Mushroom")
	local h = 2.0 * s
	local lean = rad(rng:NextNumber(-8, 8))
	cyl(m, "Stem", 1.0 * s, h, CFrame.new(pos + V3(0, h / 2 - 0.2, 0)) * CFrame.Angles(0, 0, lean), C(246, 236, 214))
	-- вольва у земли и юбка под шляпкой: ножка перестаёт быть палкой
	blob(m, "Volva", V3(1.7, 0.7, 1.7) * s, CFrame.new(pos + V3(0, 0.25 * s, 0)), C(238, 228, 204))
	cyl(m, "Ring", 1.6 * s, 0.34 * s, CFrame.new(pos + V3(0, h * 0.72, 0)), C(252, 244, 226))
	local cd = 2.8 * s
	local capY = h - 0.2 + cd * 0.2
	local cap = blob(m, "Cap", V3(cd, cd * 0.6, cd), CFrame.new(pos + V3(0, capY, 0)) * tilt(rng, 12), pick(rng, MUSH))
	if glow then cap.Material = NE end
	-- пластинки снизу — видно, когда подходишь вплотную
	local gills = cyl(m, "Gills", cd * 0.82, 0.3 * s, CFrame.new(pos + V3(0, capY - cd * 0.22, 0)), C(255, 240, 216))
	if glow then gills.Material = NE end
	for i = 1, 4 do
		local a = i * 1.6 + rng:NextNumber(0, 1)
		local rr = cd * rng:NextNumber(0.2, 0.34)
		blob(m, "Dot", V3(0.7, 0.4, 0.7) * s,
			CFrame.new(pos + V3(math.cos(a) * rr, capY + cd * 0.2 - (rr / cd) * cd * 0.3, math.sin(a) * rr)), WHITE)
	end
	-- травинки у ножки
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Tuft", V3(1.4, 0.8, 1.0) * s,
			CFrame.new(pos + V3(math.cos(a) * 1.3 * s, 0.35, math.sin(a) * 1.3 * s)) * tilt(rng, 12), C(104, 206, 78))
	end
	return m
end

local function stump(parent, pos, s, rng, th)
	local m = model(parent, "Stump")
	local d, h = 3.6 * s, 1.8 * s
	cyl(m, "Wood", d, h, CFrame.new(pos + V3(0, h / 2 - 0.2, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), th.trunk)
	-- годовые кольца на срезе: три диска вместо одной крышки
	cyl(m, "Top", d * 0.86, 0.3, CFrame.new(pos + V3(0, h - 0.1, 0)), C(214, 168, 112))
	cyl(m, "Ring", d * 0.58, 0.34, CFrame.new(pos + V3(0, h - 0.02, 0)), C(226, 186, 132))
	cyl(m, "Core", d * 0.26, 0.38, CFrame.new(pos + V3(0, h + 0.04, 0)), C(198, 150, 98))
	-- корни, трутовик и мох
	for i = 1, 3 do
		local a = i * 2.1 + rng:NextNumber(0, 0.8)
		blob(m, "Root", V3(1.8, 1.0, 2.6) * s,
			CFrame.new(pos + V3(math.cos(a) * 1.9 * s, 0.4 * s, math.sin(a) * 1.9 * s)) * CFrame.Angles(0, -a, rad(10)), th.trunk)
	end
	if rng:NextNumber() < 0.6 then
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Shelf", V3(2.4, 0.5, 1.6) * s,
			CFrame.new(pos + V3(math.cos(a) * d * 0.5, h * 0.6, math.sin(a) * d * 0.5)) * CFrame.Angles(0, -a, 0), C(226, 176, 120))
	end
	blob(m, "Moss", V3(d * 0.9, 0.5, d * 0.7), CFrame.new(pos + V3(0, h - 0.1, 0)) * tilt(rng, 8), C(108, 176, 96))
	-- борозды коры по кругу и грибки у комля
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		box(m, "BarkRidge", V3(0.5, h * 0.9, 0.7) * V3(s, 1, s), CFrame.new(pos + V3(math.cos(a) * d * 0.5, h * 0.45 - 0.2, math.sin(a) * d * 0.5)) * CFrame.Angles(0, -a, 0), th.trunk:Lerp(C(0, 0, 0), 0.2))
	end
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		local c = pos + V3(math.cos(a) * d * 0.72, 0, math.sin(a) * d * 0.72)
		cyl(m, "ShroomStem", 0.4 * s, 0.9 * s, CFrame.new(c + V3(0, 0.45 * s, 0)), C(246, 236, 214))
		blob(m, "ShroomCap", V3(1.2, 0.6, 1.2) * s, CFrame.new(c + V3(0, 1.0 * s, 0)), pick(rng, MUSH))
	end
	return m
end

-- пальма: ствол с наклоном, пять листьев-лопастей веером
local function palm(parent, pos, s, rng, th)
	local m = model(parent, "Palm")
	local h = 13 * s
	local lean = rng:NextNumber(-0.12, 0.12)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local top = pos + V3(math.cos(yaw) * lean * h, h, math.sin(yaw) * lean * h)
	local mid = (pos + top) / 2
	local t = Instance.new("Part") t.Shape = Enum.PartType.Cylinder t.Size = V3(h + 1, 2.4 * s, 2.4 * s)
	t.CFrame = CFrame.lookAt(mid, top) * CFrame.Angles(0, rad(90), 0)
	finish(t, m, "Trunk", th.trunk)
	-- кольца коры по стволу: голый конус читался трубой
	for k = 1, 6 do
		local f = k / 7
		local c = pos:Lerp(top, f)
		cyl(m, "Ring", (2.6 - f * 0.5) * s, 0.42 * s, CFrame.new(c), th.trunk:Lerp(C(0, 0, 0), 0.18))
	end
	-- комель и подстилка
	blob(m, "Foot", V3(4.0, 1.4, 4.0) * s, CFrame.new(pos + V3(0, 0.5 * s, 0)), th.trunk)
	blob(m, "Sand", V3(6.0, 0.5, 5.0) * s, CFrame.new(pos + V3(0, 0.2, 0)) * tilt(rng, 6), C(228, 206, 156))
	blob(m, "Crown", V3(3.6, 3.0, 3.6) * s, CFrame.new(top), th.leaf[1])
	for i = 1, 6 do
		local a = yaw + i * (math.pi * 2 / 6)
		local len = 9 * s
		local droop = (i % 2 == 0) and -26 or -14
		local c = top + V3(math.cos(a) * len * 0.45, 0.6 * s, math.sin(a) * len * 0.45)
		local f = CFrame.new(c) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(droop))
		blob(m, "Leaf", V3(len, 1.4 * s, 3.2 * s), f, th.leaf[(i % 2) + 2])
		-- перья по листу: сплошная пластина читается доской
		for k = -1, 1, 2 do
			blob(m, "Frond", V3(len * 0.7, 0.7 * s, 1.5 * s),
				f * CFrame.new(len * 0.12, -0.2 * s, k * 1.5 * s) * CFrame.Angles(rad(k * 16), 0, 0), th.leaf[3])
		end
	end
	-- кокосы гроздью под кроной
	for i = 1, 3 do
		local a = yaw + i * 2.1
		ball(m, "Coconut", 1.5 * s, CFrame.new(top + V3(math.cos(a) * 1.5 * s, -1.4 * s, math.sin(a) * 1.5 * s)), C(126, 88, 58))
	end
	return m
end

local function cactus(parent, pos, s, rng)
	local m = model(parent, "Cactus")
	local h = rng:NextNumber(6, 10) * s
	local g, gd = C(88, 176, 96), C(64, 140, 78)
	blob(m, "Body", V3(3.0 * s, h, 3.0 * s), CFrame.new(pos + V3(0, h / 2 - 0.3, 0)), g)
	blob(m, "Crown", V3(2.8, 1.8, 2.8) * s, CFrame.new(pos + V3(0, h - 0.6 * s, 0)), g)
	-- РЁБРА: без них кактус — зелёная колбаса
	for k = 1, 6 do
		local a = k * math.pi / 3
		blob(m, "Rib", V3(0.5 * s, h * 0.86, 0.5 * s),
			CFrame.new(pos + V3(math.cos(a) * 1.45 * s, h / 2 - 0.3, math.sin(a) * 1.45 * s)), gd)
	end
	local yaw = rng:NextNumber(0, math.pi)
	local arms = {}
	for i = 1, rng:NextInteger(1, 2) do
		local a = yaw + i * 2.4
		local ax = pos + V3(math.cos(a) * 2.6 * s, h * rng:NextNumber(0.4, 0.6), math.sin(a) * 2.6 * s)
		blob(m, "Arm", V3(3.2 * s, 1.8 * s, 1.8 * s), CFrame.new(ax) * CFrame.Angles(0, -a, 0), g)
		local up = ax + V3(math.cos(a) * 1.2 * s, 1.6 * s, math.sin(a) * 1.2 * s)
		blob(m, "Arm", V3(1.8 * s, 4.0 * s, 1.8 * s), CFrame.new(up), g)
		blob(m, "ArmTop", V3(1.7, 1.2, 1.7) * s, CFrame.new(up + V3(0, 2.0 * s, 0)), g)
		arms[#arms + 1] = up + V3(0, 2.0 * s, 0)
	end
	-- колючки пучками и цветы на макушках
	for i = 1, 8 do
		local a = i * 0.9
		local yy = 1.0 * s + (i / 8) * (h - 2 * s)
		blob(m, "Spine", V3(0.9 * s, 0.22 * s, 0.22 * s),
			CFrame.new(pos + V3(math.cos(a) * 1.7 * s, yy, math.sin(a) * 1.7 * s)) * CFrame.Angles(0, -a, 0), C(248, 240, 208))
	end
	blob(m, "Bloom", V3(1.6, 1.1, 1.6) * s, CFrame.new(pos + V3(0, h + 0.2 * s, 0)), C(255, 120, 170))
	for _, a in ipairs(arms) do
		if rng:NextNumber() < 0.6 then
			blob(m, "Bloom", V3(1.2, 0.9, 1.2) * s, CFrame.new(a + V3(0, 0.6 * s, 0)), C(255, 190, 90))
		end
	end
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Pebble", V3(1.0, 0.5, 0.8) * s,
			CFrame.new(pos + V3(math.cos(a) * 3.0 * s, 0.25, math.sin(a) * 3.0 * s)) * tilt(rng, 16), C(198, 166, 128))
	end
	return m
end

local CORAL = { C(255, 120, 130), C(255, 160, 80), C(255, 210, 100), C(200, 100, 230), C(90, 220, 200) }
local CORAL = { C(255, 120, 130), C(255, 160, 80), C(255, 210, 100), C(200, 100, 230), C(90, 220, 200) }
local function coral(parent, pos, s, rng)
	local m = model(parent, "Coral")
	local col = pick(rng, CORAL)
	-- корка-подошва: коралл растёт из чего-то, а не воткнут в песок
	blob(m, "Crust", V3(6.5, 1.0, 5.5) * s, CFrame.new(pos + V3(0, 0.3, 0)) * tilt(rng, 8), C(226, 206, 170))
	for i = 1, rng:NextInteger(4, 6) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = (i == 1) and 0 or rng:NextNumber(1.2, 2.6) * s
		local w = rng:NextNumber(1.6, 3.0) * s
		local h = rng:NextNumber(3, 7) * s
		local c = pos + V3(math.cos(a) * r, h / 2 - 0.3, math.sin(a) * r)
		local cc = (rng:NextNumber() < 0.8) and col or pick(rng, CORAL)
		local f = CFrame.new(c) * CFrame.Angles(rad(rng:NextNumber(-14, 14)), a, rad(rng:NextNumber(-14, 14)))
		blob(m, "Branch", V3(w, h, w), f, cc)
		-- отростки и светлые кончики
		if rng:NextNumber() < 0.7 then
			blob(m, "Twig", V3(w * 0.6, h * 0.5, w * 0.6),
				f * CFrame.new(w * 0.5, h * 0.25, 0) * CFrame.Angles(0, 0, rad(26)), cc)
		end
		blob(m, "Tip", V3(w * 0.8, w * 0.7, w * 0.8), CFrame.new(c + V3(0, h / 2, 0)), cc:Lerp(WHITE, 0.4))
		for k = 1, 3 do
			local pa = k * 2.1 + i
			blob(m, "Polyp", V3(0.55, 0.55, 0.55) * s,
				CFrame.new(c + V3(math.cos(pa) * w * 0.5, rng:NextNumber(-0.3, 0.3) * h, math.sin(pa) * w * 0.5)), cc:Lerp(WHITE, 0.55))
		end
	end
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Shell", V3(1.4, 0.6, 1.1) * s,
			CFrame.new(pos + V3(math.cos(a) * 3.4 * s, 0.4, math.sin(a) * 3.4 * s)) * tilt(rng, 18), C(250, 238, 216))
	end
	return m
end

local function seaweed(parent, pos, s, rng)
	local m = model(parent, "Seaweed")
	blob(m, "Holdfast", V3(3.2, 0.9, 2.8) * s, CFrame.new(pos + V3(0, 0.3, 0)) * tilt(rng, 8), C(58, 140, 92))
	for i = 1, rng:NextInteger(4, 6) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0, 2.2) * s
		local h = rng:NextNumber(6, 11) * s
		local c = pos + V3(math.cos(a) * r, h / 2 - 0.3, math.sin(a) * r)
		local f = CFrame.new(c) * CFrame.Angles(rad(rng:NextNumber(-10, 10)), a, rad(rng:NextNumber(-10, 10)))
		blob(m, "Blade", V3(1.3 * s, h, 0.8 * s), f, C(70, 190, 120))
		-- загнутый кончик и воздушный пузырь: ламинария, а не палки
		blob(m, "Tip", V3(1.1 * s, h * 0.32, 0.7 * s),
			f * CFrame.new(0.4 * s, h * 0.56, 0) * CFrame.Angles(0, 0, rad(rng:NextNumber(18, 34))), C(88, 210, 136))
		if rng:NextNumber() < 0.6 then
			ball(m, "Bladder", 1.0 * s, f * CFrame.new(0, h * 0.28, 0.5 * s), C(180, 230, 150))
		end
	end
	return m
end

local function starfish(parent, pos, s, rng)
	local m = model(parent, "Starfish")
	local col = pick(rng, { C(255, 140, 90), C(255, 110, 130), C(255, 200, 80) })
	local yaw = rng:NextNumber(0, math.pi)
	blob(m, "Core", V3(2.0, 0.9, 2.0) * s, CFrame.new(pos + V3(0, 0.3, 0)), col)
	for i = 1, 5 do
		local a = yaw + i * math.pi * 2 / 5
		local f = CFrame.new(pos + V3(math.cos(a) * 1.7 * s, 0.25, math.sin(a) * 1.7 * s)) * CFrame.Angles(0, -a, 0)
		blob(m, "Arm", V3(3.0 * s, 0.8 * s, 1.1 * s), f, col)
		blob(m, "Tip", V3(0.9, 0.55, 0.8) * s, f * CFrame.new(1.5 * s, 0.05, 0), col:Lerp(WHITE, 0.3))
		-- точки по лучу — видно, что это животное, а не звезда из бумаги
		for k = 1, 2 do
			blob(m, "Dot", V3(0.4, 0.3, 0.4) * s, f * CFrame.new(k * 0.7 * s - 0.2, 0.3 * s, 0), col:Lerp(WHITE, 0.55))
		end
	end
	blob(m, "Center", V3(0.9, 0.5, 0.9) * s, CFrame.new(pos + V3(0, 0.7 * s, 0)), col:Lerp(WHITE, 0.4))
	return m
end

local function lantern(parent, pos, s, rng)
	local m = model(parent, "Lantern")
	local st, dk = C(190, 186, 190), C(126, 122, 128)
	-- камни в основании, пояса на стойке, ставни и крючки по карнизу
	bevel(m, "Base", V3(3.4, 1.0, 3.4) * s, CFrame.new(pos + V3(0, 0.3, 0)), st)
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Stone", V3(1.4, 0.8, 1.2) * s,
			CFrame.new(pos + V3(math.cos(a) * 2.0 * s, 0.35, math.sin(a) * 2.0 * s)) * tilt(rng, 16), dk)
	end
	cyl(m, "Pole", 1.4 * s, 4.0 * s, CFrame.new(pos + V3(0, 2.6 * s, 0)), st)
	cyl(m, "Collar", 1.8 * s, 0.4 * s, CFrame.new(pos + V3(0, 1.4 * s, 0)), dk)
	cyl(m, "Collar", 1.7 * s, 0.4 * s, CFrame.new(pos + V3(0, 3.6 * s, 0)), dk)
	bevel(m, "House", V3(2.8, 2.4, 2.8) * s, CFrame.new(pos + V3(0, 5.6 * s, 0)), st)
	for k = 0, 3 do
		local a = k * math.pi / 2 + rad(45)
		blob(m, "Mullion", V3(0.32 * s, 2.5 * s, 0.32 * s),
			CFrame.new(pos + V3(math.cos(a) * 1.4 * s, 5.6 * s, math.sin(a) * 1.4 * s)), dk)
	end
	ball(m, "Light", 1.5 * s, CFrame.new(pos + V3(0, 5.6 * s, 0)), C(255, 220, 140), { Material = NE })
	bevel(m, "Roof", V3(4.2, 0.9, 4.2) * s, CFrame.new(pos + V3(0, 7.2 * s, 0)), st)
	bevel(m, "Roof2", V3(3.2, 0.7, 3.2) * s, CFrame.new(pos + V3(0, 7.8 * s, 0)), st)
	for k = 0, 3 do
		local a = k * math.pi / 2
		blob(m, "Hook", V3(0.5, 0.9, 0.5) * s, CFrame.new(pos + V3(math.cos(a) * 2.0 * s, 6.9 * s, math.sin(a) * 2.0 * s)), dk)
	end
	blob(m, "Top", V3(1.2, 1.0, 1.2) * s, CFrame.new(pos + V3(0, 8.4 * s, 0)), st)
	return m
end

-- СУХОЙ САД САКУРЫ (22 сентября 2026; владелец: «добавь на сакуру сады,
-- что у нас были»): расчёсанный песок — светлая плита с бороздами-полосами,
-- концентрические круги СТОПКОЙ ДИСКОВ (сверху кольца, с земли ровный
-- песок — то же правило, что у прежнего sakura_garden), два-три стоячих
-- камня с мхом, каменный фонарик, лепестки. Плоское ниже 0.6 — норам
-- не помеха, камни — помеха (Zones.clutterAt).
local function dryGarden(parent, pos, s, rng)
	local m = model(parent, "DryGarden")
	-- песок ЗАМЕТНО темнее и теплее земли сакуры (232,224,214): в её тон
	-- плита пропадала на первом же прогоне
	local SAND, SAND_D, SAND_L = C(200, 182, 146), C(174, 156, 122), C(226, 210, 178)
	local w = 24 * s
	local yaw = rng:NextNumber(0, math.pi * 2)
	local base = CFrame.new(pos + V3(0, 0.12, 0)) * CFrame.Angles(0, yaw, 0)
	bevel(m, "Sand", V3(w, 0.3, w * 0.8), base, SAND)
	bevel(m, "Rim", V3(w + 1.6, 0.22, w * 0.8 + 1.6), base * CFrame.new(0, -0.05, 0), C(140, 126, 110))
	-- борозды поперёк
	for k = 1, 7 do
		local zz = (k - 4) * w * 0.1
		bevel(m, "Furrow", V3(w * 0.9, 0.14, 0.5), base * CFrame.new(0, 0.18, zz), SAND_D)
	end
	-- круги вокруг каждого камня: стопка дисков с шагом по Y
	for i = 1, rng:NextInteger(2, 3) do
		local a = yaw + i * 2.1 + rng:NextNumber(-0.4, 0.4)
		local r = rng:NextNumber(0.2, 0.34) * w
		local c = pos + V3(math.cos(a) * r, 0, math.sin(a) * r)
		local rr = rng:NextNumber(3.6, 5.4) * s
		for k = 1, 5 do
			local d = rr * 2 * (1 - (k - 1) * 0.16)
			cyl(m, "Ring", d, 0.14, CFrame.new(c + V3(0, 0.22 + k * 0.03, 0)), (k % 2 == 0) and SAND_L or SAND_D)
		end
		local d = rng:NextNumber(2.2, 3.6) * s
		blob(m, "Stone", V3(d, d * 1.3, d * 0.8), CFrame.new(c + V3(0, d * 0.6, 0)) * tilt(rng, 10), pick(rng, { C(150, 156, 170), C(128, 138, 160), C(170, 172, 182) }))
		blob(m, "Moss", V3(d * 0.7, d * 0.3, d * 0.6), CFrame.new(c + V3(d * 0.15, d * 1.15, -d * 0.1)), C(126, 186, 104))
	end
	if rng:NextNumber() < 0.5 then
		lantern(m, pos + V3(math.cos(yaw) * w * 0.42, 0, math.sin(yaw) * w * 0.34), 0.8, rng)
	end
	for k = 1, rng:NextInteger(4, 7) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0.2, 0.46) * w
		blob(m, "Petal", V3(1.4, 0.3, 1.1), CFrame.new(pos + V3(math.cos(a) * r, 0.36, math.sin(a) * r * 0.8)) * CFrame.Angles(0, a, 0), pick(rng, { C(250, 175, 205), C(255, 200, 222) }))
	end
	return m
end

local function bamboo(parent, pos, s, rng)
	local m = model(parent, "Bamboo")
	local g, gd = C(140, 200, 110), C(112, 170, 90)
	for i = 1, rng:NextInteger(4, 6) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0.6, 2.6) * s
		local h = rng:NextNumber(10, 16) * s
		local c = pos + V3(math.cos(a) * r, 0, math.sin(a) * r)
		local lean = rad(rng:NextNumber(-5, 5))
		cyl(m, "Stalk", 1.0 * s, h, CFrame.new(c + V3(0, h / 2 - 0.2, 0)) * CFrame.Angles(0, 0, lean), g)
		-- узлы по стволу и листья ближе к макушке
		local nodes = math.max(3, math.floor(h / (3 * s)))
		for k = 1, nodes do
			cyl(m, "Node", 1.25 * s, 0.4 * s, CFrame.new(c + V3(0, k * h / (nodes + 1), 0)), gd)
		end
		for k = 1, 3 do
			local la = a + k * 2.1
			local ly = h * rng:NextNumber(0.62, 0.95)
			blob(m, "Leaf", V3(3.4 * s, 0.5 * s, 1.1 * s),
				CFrame.new(c + V3(math.cos(la) * 1.6 * s, ly, math.sin(la) * 1.6 * s))
					* CFrame.Angles(0, -la, rad(rng:NextNumber(-22, 4))), g)
		end
	end
	-- срубленные стволы и побеги у земли
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		local c = pos + V3(math.cos(a) * 3.2 * s, 0, math.sin(a) * 3.2 * s)
		cyl(m, "Cut", 1.0 * s, 1.6 * s, CFrame.new(c + V3(0, 0.8 * s, 0)), g)
		cyl(m, "CutTop", 0.9 * s, 0.2 * s, CFrame.new(c + V3(0, 1.6 * s, 0)), C(236, 226, 190))
	end
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Shoot", V3(0.9, 2.2, 0.9) * s,
			CFrame.new(pos + V3(math.cos(a) * 2.4 * s, 1.1 * s, math.sin(a) * 2.4 * s)) * tilt(rng, 12), gd)
	end
	return m
end

local function bigMushroom(parent, pos, s, rng)
	local m = model(parent, "BigMushroom")
	local h = rng:NextNumber(7, 12) * s
	local lean = rad(rng:NextNumber(-7, 7))
	cyl(m, "Stem", 3.2 * s, h, CFrame.new(pos + V3(0, h / 2 - 0.3, 0)) * CFrame.Angles(0, 0, lean), C(240, 226, 200))
	-- вольва с чешуйками у земли и юбка на ножке
	blob(m, "Volva", V3(5.2, 1.8, 5.2) * s, CFrame.new(pos + V3(0, 0.7 * s, 0)), C(232, 218, 190))
	for k = 1, 5 do
		local a = k * 1.26
		blob(m, "Scale", V3(1.3, 0.7, 1.3) * s,
			CFrame.new(pos + V3(math.cos(a) * 2.1 * s, 1.3 * s, math.sin(a) * 2.1 * s)) * tilt(rng, 14), WHITE)
	end
	pos = pos + V3(-math.sin(lean) * h, 0, 0)
	cyl(m, "Ring", 4.6 * s, 0.6 * s, CFrame.new(pos + V3(0, h * 0.68, 0)), C(250, 240, 218))
	local cd = rng:NextNumber(10, 14) * s
	local col = pick(rng, MUSH)
	local capY = h - 0.3 + cd * 0.16
	blob(m, "Cap", V3(cd, cd * 0.5, cd), CFrame.new(pos + V3(0, capY, 0)) * tilt(rng, 9), col)
	blob(m, "Lip", V3(cd * 1.02, cd * 0.2, cd * 1.02), CFrame.new(pos + V3(0, capY - cd * 0.16, 0)), col:Lerp(C(0, 0, 0), 0.16))
	blob(m, "Shine", V3(cd * 0.42, cd * 0.2, cd * 0.34), CFrame.new(pos + V3(-cd * 0.16, capY + cd * 0.2, -cd * 0.12)), col:Lerp(WHITE, 0.4))
	local skirt = blob(m, "Gills", V3(cd * 0.7, 1.2 * s, cd * 0.7), CFrame.new(pos + V3(0, h - 0.6, 0)), C(255, 240, 200))
	skirt.Material = NE
	-- ПЛАСТИНКИ под шляпкой: снизу гриб перестаёт быть зонтом из двух кусков
	for k = 1, 12 do
		local a = k * math.pi / 6
		local bl = blob(m, "Gill", V3(cd * 0.34, 0.5 * s, 0.5 * s),
			CFrame.new(pos + V3(math.cos(a) * cd * 0.26, h - 0.5, math.sin(a) * cd * 0.26)) * CFrame.Angles(0, -a, 0), C(255, 236, 198))
		bl.Material = NE
	end
	for i = 1, 7 do
		local a = i * 1.26 + rng:NextNumber(0, 0.8)
		local rr = cd * rng:NextNumber(0.15, 0.36)
		blob(m, "Dot", V3(1.6, 0.6, 1.6) * s, CFrame.new(pos + V3(math.cos(a) * rr, capY + cd * 0.2 - (rr / cd) * cd * 0.22, math.sin(a) * rr)), WHITE)
	end
	-- грибки-спутники у комля
	for i = 1, rng:NextInteger(2, 3) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(4, 6.5) * s
		mushroom(m, pos + V3(math.cos(a) * r, 0, math.sin(a) * r), s * rng:NextNumber(0.7, 1.1), rng, true)
	end
	return m
end

local CRYS = { C(120, 200, 255), C(170, 140, 255), C(90, 230, 210), C(255, 150, 220) }
local CRYS = { C(120, 200, 255), C(170, 140, 255), C(90, 230, 210), C(255, 150, 220) }
local function crystals(parent, pos, s, rng)
	local m = model(parent, "Crystals")
	local col = pick(rng, CRYS)
	-- каменная подошва: призмы растут из породы, а не из пола
	blob(m, "Base", V3(8.0, 1.6, 6.5) * s, CFrame.new(pos + V3(0, 0.5, 0)) * tilt(rng, 8), C(96, 104, 128))
	for i = 1, rng:NextInteger(4, 6) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = (i == 1) and 0 or rng:NextNumber(1.2, 3.0) * s
		local h = ((i == 1) and rng:NextNumber(7, 11) or rng:NextNumber(3, 7)) * s
		local w = h * 0.28
		local c = pos + V3(math.cos(a) * r, 0, math.sin(a) * r)
		local lean = (i == 1) and 0 or rng:NextNumber(8, 24)
		local cf = CFrame.new(c) * CFrame.Angles(0, a, 0) * CFrame.Angles(0, 0, rad(lean)) * CFrame.new(0, h / 2 - 0.5, 0)
		bevel(m, "Shard", V3(w, h, w), cf * CFrame.Angles(0, rad(45), 0), col, { Transparency = 0.12 })
		bevel(m, "Core", V3(w * 0.45, h * 0.7, w * 0.45), cf * CFrame.Angles(0, rad(45), 0), col:Lerp(WHITE, 0.4), { Material = NE })
		-- макушка клином и блик по ребру
		bevel(m, "Tip", V3(w * 0.8, w * 1.2, w * 0.8), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, rad(45), 0), col:Lerp(WHITE, 0.25), { Transparency = 0.1 })
		blob(m, "Glint", V3(w * 0.2, h * 0.5, w * 0.2), cf * CFrame.new(w * 0.4, 0, 0), col:Lerp(WHITE, 0.65), { Material = NE })
		-- воротник крошки у подножия призмы
		for k = 1, 3 do
			local pa = k * 2.1 + i
			bevel(m, "Chip", V3(w * 0.3, w * 0.5, w * 0.3),
				CFrame.new(c + V3(math.cos(pa) * w * 0.9, w * 0.25, math.sin(pa) * w * 0.9)) * tilt(rng, 24), col, { Transparency = 0.12 })
		end
	end
	return m
end

local function lavaPool(parent, pos, rx, rz, rng)
	local m = model(parent, "LavaPool")
	bevel(m, "Rim", V3(rx * 2 + 3, 1.2, rz * 2 + 3), CFrame.new(pos + V3(0, -0.1, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), C(58, 50, 54))
	bevel(m, "Lava", V3(rx * 2, 0.9, rz * 2), CFrame.new(pos + V3(0, 0.1, 0)), C(255, 120, 40), { Material = NE })
	for i = 1, 5 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Crust", V3(rng:NextNumber(1.5, 3), 0.5, rng:NextNumber(1.5, 3)), CFrame.new(pos + V3(math.cos(a) * rx * 0.5, 0.55, math.sin(a) * rz * 0.5)), C(70, 60, 64))
	end
	-- пузыри на поверхности и обод камней: лужа перестаёт быть оранжевой плитой
	for i = 1, 4 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(0.9, 1.8)
		ball(m, "Bubble", d, CFrame.new(pos + V3(math.cos(a) * rx * 0.45, 0.4, math.sin(a) * rz * 0.45)), C(255, 190, 90), { Material = NE })
	end
	local n = math.max(6, math.floor((rx + rz) * 0.6))
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local d = rng:NextNumber(1.6, 2.8)
		blob(m, "Stone", V3(d, d * 0.6, d * 0.8),
			CFrame.new(pos + V3(math.cos(a) * (rx + 1.4), d * 0.25, math.sin(a) * (rz + 1.4))) * CFrame.Angles(0, -a, 0), C(52, 46, 50))
	end
	return m
end

local function deadTree(parent, pos, s, rng, th)
	local m = model(parent, "DeadTree")
	local h = 10 * s
	cyl(m, "Trunk", 2.6 * s, h, CFrame.new(pos + V3(0, h / 2 - 0.3, 0)) * CFrame.Angles(0, 0, rad(rng:NextNumber(-6, 6))), th.trunk)
	-- корни и обугленные наплывы
	for i = 1, 4 do
		local a = i * math.pi / 2 + rng:NextNumber(-0.3, 0.3)
		blob(m, "Root", V3(1.6, 1.2, 2.6) * s,
			CFrame.new(pos + V3(math.cos(a) * 1.6 * s, 0.5 * s, math.sin(a) * 1.6 * s)) * CFrame.Angles(0, -a, rad(12)), th.trunk)
	end
	for i = 1, 3 do
		local a = i * 2.1 + rng:NextNumber(0, 1)
		local y = h * rng:NextNumber(0.5, 0.9)
		local f = CFrame.new(pos + V3(math.cos(a) * 2.4 * s, y, math.sin(a) * 2.4 * s)) * CFrame.Angles(0, -a, rad(30))
		blob(m, "Branch", V3(5 * s, 1.1 * s, 1.1 * s), f, th.trunk)
		-- сучья на конце ветки: голая палка читалась трубой
		for k = -1, 1, 2 do
			blob(m, "Twig", V3(2.4 * s, 0.6 * s, 0.6 * s),
				f * CFrame.new(2.4 * s, 0.4 * s, 0) * CFrame.Angles(0, rad(k * 34), rad(18)), th.trunk)
		end
	end
	-- трещины по коре, у вулкана — светящиеся
	local hot = th.neonSeam and th.seam or nil
	for i = 1, 4 do
		local a = rng:NextNumber(0, math.pi * 2)
		local yy = h * rng:NextNumber(0.2, 0.8)
		local cr = blob(m, "Crack", V3(0.4 * s, 2.2 * s, 0.4 * s),
			CFrame.new(pos + V3(math.cos(a) * 1.3 * s, yy, math.sin(a) * 1.3 * s)) * CFrame.Angles(0, -a, rad(rng:NextNumber(-16, 16))),
			hot or th.trunk:Lerp(C(0, 0, 0), 0.3))
		if hot then cr.Material = NE end
	end
	if rng:NextNumber() < 0.6 then
		ball(m, "Ember", 1.0 * s, CFrame.new(pos + V3(0, h + 0.4, 0)), C(255, 130, 50), { Material = NE })
	end
	return m
end

local function crater(parent, pos, r, rng)
	local m = model(parent, "Crater")
	bevel(m, "Floor", V3(r * 2, 0.6, r * 2), CFrame.new(pos + V3(0, -0.1, 0)), C(28, 24, 50))
	bevel(m, "Inner", V3(r * 1.25, 0.7, r * 1.25), CFrame.new(pos + V3(0, 0.06, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), C(38, 32, 62))
	local n = math.floor(r * 1.4)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local d = rng:NextNumber(1.8, 3.4)
		blob(m, "Rim", V3(d, d * 0.7, d * 1.3), CFrame.new(pos + V3(math.cos(a) * r, d * 0.3, math.sin(a) * r)) * CFrame.Angles(0, -a, 0), pick(rng, { C(78, 66, 118), C(62, 52, 98) }))
		-- второй ярус вала: кольцо из одного ряда комьев читалось блином
		if i % 2 == 0 then
			blob(m, "Rim2", V3(d * 0.7, d * 0.5, d * 0.9),
				CFrame.new(pos + V3(math.cos(a) * r * 1.16, d * 0.22, math.sin(a) * r * 1.16)) * CFrame.Angles(0, -a, 0), C(52, 44, 84))
		end
	end
	-- обломок в середине и пыль по дну
	blob(m, "Shard", V3(r * 0.4, r * 0.3, r * 0.3), CFrame.new(pos + V3(0, r * 0.15, 0)) * tilt(rng, 22), C(88, 76, 128))
	for i = 1, 4 do
		local a = rng:NextNumber(0, math.pi * 2)
		local rr = rng:NextNumber(0.2, 0.7) * r
		blob(m, "Dust", V3(rng:NextNumber(1, 2), 0.3, rng:NextNumber(1, 2)),
			CFrame.new(pos + V3(math.cos(a) * rr, 0.22, math.sin(a) * rr)) * tilt(rng, 12), C(46, 40, 74))
	end
	return m
end

local function planet(parent, pos, s, rng)
	local m = model(parent, "Planet")
	local col = pick(rng, { C(255, 160, 90), C(120, 200, 255), C(200, 120, 255), C(120, 230, 160) })
	rock(m, pos, 1.2 * s, rng, { C(78, 66, 118) })
	local d = 4.5 * s
	local c = pos + V3(0, 2.2 + d / 2, 0)
	-- кронштейн от камня к шару: планета не висит сама по себе
	cyl(m, "Mount", 0.7 * s, 2.4 * s, CFrame.new(pos + V3(0, 1.6, 0)), C(96, 88, 132))
	ball(m, "Body", d, CFrame.new(c), col)
	-- материки/полосы по коже шара и шапки на полюсах
	for i = 1, 5 do
		local a = rng:NextNumber(0, math.pi * 2)
		local t = rng:NextNumber(-0.7, 0.7)
		local rr = d / 2 * math.sqrt(1 - t * t)
		blob(m, "Spot", V3(d * 0.3, d * 0.16, d * 0.24),
			CFrame.new(c + V3(math.cos(a) * rr, t * d / 2, math.sin(a) * rr)) * CFrame.Angles(0, -a, 0), col:Lerp(WHITE, 0.35))
	end
	blob(m, "Cap", V3(d * 0.42, d * 0.16, d * 0.42), CFrame.new(c + V3(0, d * 0.46, 0)), col:Lerp(WHITE, 0.6))
	local yaw, pitch = rng:NextNumber(0, math.pi), rad(90 - rng:NextNumber(15, 35))
	for k = 1, 2 do
		local ring = Instance.new("Part") ring.Shape = Enum.PartType.Cylinder
		ring.Size = V3(0.3, d * (1.9 + k * 0.35), d * (1.9 + k * 0.35))
		ring.CFrame = CFrame.new(c) * CFrame.Angles(0, yaw, pitch)
		finish(ring, m, "Ring", col:Lerp(WHITE, 0.5 - k * 0.15), { Transparency = 0.2 + k * 0.12 })
	end
	-- луна на своей орбите
	local ma = rng:NextNumber(0, math.pi * 2)
	ball(m, "Moon", d * 0.3, CFrame.new(c + V3(math.cos(ma) * d * 1.3, d * 0.35, math.sin(ma) * d * 1.3)), C(220, 216, 228))
	return m
end

local function cloud(parent, pos, s, rng)
	local m = model(parent, "Cloud")
	-- плоское дно: клубы без него читаются комом ваты
	blob(m, "Base", V3(10 * s, 1.6 * s, 7 * s), CFrame.new(pos + V3(0, 0.8 * s, 0)) * tilt(rng, 5), WHITE)
	for i = 1, rng:NextInteger(5, 7) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = (i == 1) and 0 or rng:NextNumber(1.8, 4.0) * s
		local d = ((i == 1) and 6 or rng:NextNumber(3.2, 4.8)) * s
		blob(m, "Puff", V3(d, d * 0.7, d), CFrame.new(pos + V3(math.cos(a) * r, d * 0.35 - 0.2 + 0.6 * s, math.sin(a) * r)) * tilt(rng, 12), WHITE)
	end
	-- голубая тень понизу и золотые искры по кромке
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Shade", V3(4.2 * s, 1.0 * s, 3.4 * s),
			CFrame.new(pos + V3(math.cos(a) * 2.2 * s, 0.6 * s, math.sin(a) * 2.2 * s)) * tilt(rng, 8), C(206, 226, 250))
	end
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		ball(m, "Glint", 0.9 * s, CFrame.new(pos + V3(math.cos(a) * 4.2 * s, 2.6 * s, math.sin(a) * 4.2 * s)), C(255, 226, 150), { Material = NE })
	end
	return m
end

local function goldFlowers(parent, pos, s, rng)
	return flowers(parent, pos, s, rng, { C(255, 214, 90), C(255, 240, 160), WHITE, C(180, 220, 255) })
end

----------------------------------------------------------------
-- УБРАНСТВО НА СТЕНАХ И ГУЩЕ НА ПОЛУ — локации 6…10 (владелец: «начиная
-- с грибов подобавлять больше деталей на локацию и больше внимания
-- к стенам»). Вещь на стене строится в раме wcf(p, n): p — точка на
-- НОМИНАЛЬНОМ лице стены (грань тела), n — в коридор; local −Z = n.
-- Чанки ряда выступают от outMin до outMax: всё, что «растёт из стены»,
-- начинается ЗА самым утопленным чанком (−outMin + 0.6 в стене) и видимо
-- от outMax — из любого чанка ряда вещь выходит, а не висит перед ним.
----------------------------------------------------------------
local function wcf(p, n)
	return CFrame.lookAt(p, p + n)
end
-- полка-трутовик: 2–4 полукруглых кронштейна стопкой, кромка светится
local function shelfFungus(parent, p, n, outMin, outMax, rng, cols)
	local m = model(parent, "ShelfFungus")
	local base = wcf(p, n)
	local w = rng:NextNumber(8, 14)
	local cnt = rng:NextInteger(2, 4)
	local col = pick(rng, cols)
	for i = 1, cnt do
		local y = (i - 1) * rng:NextNumber(2.8, 3.8)
		local ww = w * rng:NextNumber(0.7, 1.05)
		local d = ww * 0.55
		-- полка: от глубины в стене до outMax + d
		local depth = (outMax + d) - (-outMin + 0.6)
		local cz = (-outMin + 0.6 + outMax + d) / 2
		blob(m, "Shelf", V3(ww, 1.6, depth), base * CFrame.new(rng:NextNumber(-1, 1), y, -cz) * CFrame.Angles(rad(rng:NextNumber(-6, 4)), 0, rad(rng:NextNumber(-5, 5))), (i % 2 == 0) and col or col:Lerp(WHITE, 0.25))
		blob(m, "Glow", V3(ww * 0.7, 0.45, d * 0.55), base * CFrame.new(0, y - 0.8, -(outMax + d * 0.55)), col:Lerp(WHITE, 0.5), { Material = NE })
	end
	return m
end
-- грибки, растущие из стены боком: ножка вдоль n, шляпка на конце
local function wallMushrooms(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "WallMushrooms")
	local base = wcf(p, n)
	for i = 1, rng:NextInteger(2, 3) do
		local s = rng:NextNumber(1.3, 2.0)
		local ox, oy = rng:NextNumber(-3.5, 3.5), rng:NextNumber(-2.4, 2.4)
		local len = outMax + 1.6 * s + outMin - 0.6
		local cz = (-outMin + 0.6 + outMax + 1.6 * s) / 2
		local lean = CFrame.Angles(rad(rng:NextNumber(-14, 14)), rad(rng:NextNumber(-14, 14)), 0)
		local f = base * CFrame.new(ox, oy, 0) * lean
		cyl(m, "Stem", 0.9 * s, len, f * CFrame.new(0, 0, -cz) * CFrame.Angles(rad(90), 0, 0), C(246, 236, 214))
		local cd = 2.6 * s
		local cap = blob(m, "Cap", V3(cd, cd, cd * 0.55), f * CFrame.new(0, 0, -(outMax + 1.6 * s + cd * 0.15)), pick(rng, MUSH))
		if rng:NextNumber() < 0.5 then cap.Material = NE end
		for k = 1, 2 do
			local a = k * 2.4 + rng:NextNumber(0, 1)
			blob(m, "Dot", V3(0.6, 0.6, 0.35) * s, f * CFrame.new(math.cos(a) * cd * 0.26, math.sin(a) * cd * 0.26, -(outMax + 1.6 * s + cd * 0.4)), WHITE)
		end
	end
	return m
end
-- споры/огоньки на тёмной подушке мха, вросшей в стену
local function sporePatch(parent, p, n, outMin, outMax, rng, cols)
	local m = model(parent, "SporePatch")
	local base = wcf(p, n)
	local w, h = rng:NextNumber(6, 10), rng:NextNumber(4, 6)
	local depth = (outMax + 0.9) - (-outMin + 0.6)
	blob(m, "Moss", V3(w, h, depth), base * CFrame.new(0, 0, -(-outMin + 0.6 + outMax + 0.9) / 2) * CFrame.Angles(0, 0, rad(rng:NextNumber(-12, 12))), pick(rng, { C(70, 120, 110), C(60, 104, 96) }))
	for i = 1, rng:NextInteger(5, 8) do
		local d = rng:NextNumber(0.8, 1.4)
		ball(m, "Spore", d, base * CFrame.new(rng:NextNumber(-w * 0.42, w * 0.42), rng:NextNumber(-h * 0.4, h * 0.4), -(outMax + 0.8 + d * 0.2)), pick(rng, cols), { Material = NE })
	end
	return m
end
-- пряди мха/лишайника из-под шапки
local function mossBeard(parent, p, n, out, rng, cols)
	local m = model(parent, "MossBeard")
	local base = wcf(p, n)
	for i = 1, rng:NextInteger(3, 5) do
		local len = rng:NextNumber(5, 11)
		local ox = (i - 3) * 1.7 + rng:NextNumber(-0.4, 0.4)
		blob(m, "Strand", V3(1.4, len, 1.0), base * CFrame.new(ox, -len / 2 + 0.4, -(out + 0.5)) * CFrame.Angles(rad(rng:NextNumber(-4, 4)), 0, rad(rng:NextNumber(-6, 6))), pick(rng, cols))
	end
	return m
end
-- кристаллы, растущие из стены веером вокруг n
local function wallCrystals(parent, p, n, outMin, outMax, rng, cols)
	local m = model(parent, "WallCrystals")
	local base = wcf(p, n)
	local col = pick(rng, cols)
	for i = 1, rng:NextInteger(2, 4) do
		local len = ((i == 1) and rng:NextNumber(9, 14) or rng:NextNumber(5, 9))
		local w = len * 0.26
		local ang = (i == 1) and 0 or rad(rng:NextNumber(14, 34))
		local roll = rng:NextNumber(0, math.pi * 2)
		local f = base * CFrame.new(rng:NextNumber(-2, 2), rng:NextNumber(-2, 2), 0) * CFrame.Angles(0, 0, roll) * CFrame.Angles(ang, 0, 0)
		local total = len + outMin - 0.6 + outMax
		local cz = (-outMin + 0.6 + outMax + len) / 2
		bevel(m, "Shard", V3(w, w, total), f * CFrame.new(0, 0, -cz) * CFrame.Angles(0, 0, rad(45)), col, { Transparency = 0.12 })
		bevel(m, "Core", V3(w * 0.45, w * 0.45, total * 0.8), f * CFrame.new(0, 0, -cz) * CFrame.Angles(0, 0, rad(45)), col:Lerp(WHITE, 0.4), { Material = NE })
	end
	return m
end
-- карман-жеода: тёмный валун вросший в стену, внутри мелкие кристаллы
local function geodePocket(parent, p, n, outMin, outMax, rng, cols, rockCol)
	local m = model(parent, "GeodePocket")
	local base = wcf(p, n)
	local w = rng:NextNumber(6, 9)
	local depth = (outMax + 1.4) - (-outMin + 0.6)
	blob(m, "Rock", V3(w, w * 0.8, depth), base * CFrame.new(0, 0, -(-outMin + 0.6 + outMax + 1.4) / 2) * CFrame.Angles(0, 0, rad(rng:NextNumber(0, 40))), rockCol)
	local col = pick(rng, cols)
	for i = 1, rng:NextInteger(3, 5) do
		local len = rng:NextNumber(2, 4)
		local f = base * CFrame.new(rng:NextNumber(-w * 0.3, w * 0.3), rng:NextNumber(-w * 0.22, w * 0.22), -(outMax + 1.1)) * CFrame.Angles(rad(rng:NextNumber(-25, 25)), rad(rng:NextNumber(-25, 25)), rng:NextNumber(0, math.pi))
		bevel(m, "Gem", V3(len * 0.32, len * 0.32, len), f * CFrame.new(0, 0, -len / 2) * CFrame.Angles(0, 0, rad(45)), col:Lerp(WHITE, 0.3), { Material = NE })
	end
	return m
end
-- сосульки-кристаллы из-под шапки
local function stalactites(parent, p, n, out, rng, cols, opaque)
	local m = model(parent, "Stalactites")
	local base = wcf(p, n)
	local col = pick(rng, cols)
	for i = 1, rng:NextInteger(2, 4) do
		local len = rng:NextNumber(5, 10)
		local w = len * 0.24
		local ox = (i - 2.5) * 2.2 + rng:NextNumber(-0.5, 0.5)
		local f = base * CFrame.new(ox, 0.6, -(out + rng:NextNumber(0.6, 2.4))) * CFrame.Angles(rad(180 + rng:NextNumber(-6, 6)), 0, rad(rng:NextNumber(-5, 5)))
		bevel(m, "Icicle", V3(w, len, w), f * CFrame.new(0, len / 2, 0) * CFrame.Angles(0, rad(45), 0), col, opaque and nil or { Transparency = 0.12 })
		if not opaque then
			bevel(m, "Core", V3(w * 0.45, len * 0.7, w * 0.45), f * CFrame.new(0, len / 2, 0) * CFrame.Angles(0, rad(45), 0), col:Lerp(WHITE, 0.4), { Material = NE })
		end
	end
	return m
end
-- лавовый карман: светящаяся жила в стене, из неё капли вниз
local function lavaPocket(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "LavaPocket")
	local base = wcf(p, n)
	local w = rng:NextNumber(4.5, 7)
	local depth = (outMax + 0.9) - (-outMin + 0.6)
	blob(m, "Lava", V3(w, w * 0.6, depth), base * CFrame.new(0, 0, -(-outMin + 0.6 + outMax + 0.9) / 2) * CFrame.Angles(0, 0, rad(rng:NextNumber(-20, 20))), C(255, 120, 40), { Material = NE })
	for i = 1, rng:NextInteger(1, 3) do
		local len = rng:NextNumber(3, 7)
		local ox = rng:NextNumber(-w * 0.35, w * 0.35)
		blob(m, "Drip", V3(1.1, len, 0.9), base * CFrame.new(ox, -w * 0.3 - len / 2 + 0.3, -(outMax + 0.55)), C(255, 140, 50), { Material = NE })
		ball(m, "Drop", 1.4, base * CFrame.new(ox, -w * 0.3 - len + 0.2, -(outMax + 0.6)), C(255, 170, 60), { Material = NE })
	end
	return m
end
-- жерло: тёмное кольцо вросшее в стену, тлеющее ядро, угли рядом
local function emberVent(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "EmberVent")
	local base = wcf(p, n)
	local d = rng:NextNumber(5, 7.5)
	local depth = (outMax + 1.2) - (-outMin + 0.6)
	blob(m, "Rim", V3(d, d, depth), base * CFrame.new(0, 0, -(-outMin + 0.6 + outMax + 1.2) / 2), C(44, 38, 42))
	ball(m, "Core", d * 0.5, base * CFrame.new(0, 0, -(outMax + 0.9)), C(255, 110, 40), { Material = NE })
	for i = 1, rng:NextInteger(2, 4) do
		ball(m, "Ember", rng:NextNumber(0.8, 1.4), base * CFrame.new(rng:NextNumber(-d * 0.7, d * 0.7), rng:NextNumber(-d * 0.7, d * 0.7), -(outMax + 0.6)), C(255, 150, 60), { Material = NE })
	end
	return m
end
-- обсидиановые шипы из стены
local function wallSpikes(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "WallSpikes")
	local base = wcf(p, n)
	for i = 1, rng:NextInteger(2, 3) do
		local len = rng:NextNumber(7, 12)
		local w = len * 0.22
		local f = base * CFrame.new(rng:NextNumber(-2.5, 2.5), rng:NextNumber(-2.5, 2.5), 0) * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi * 2)) * CFrame.Angles(rad(rng:NextNumber(10, 32)), 0, 0)
		local total = len + outMin - 0.6 + outMax
		local cz = (-outMin + 0.6 + outMax + len) / 2
		bevel(m, "Spike", V3(w, w, total), f * CFrame.new(0, 0, -cz) * CFrame.Angles(0, 0, rad(45)), pick(rng, { C(34, 30, 38), C(48, 42, 50) }))
		bevel(m, "Vein", V3(w * 0.3, w * 0.3, total * 0.7), f * CFrame.new(0, 0, -cz) * CFrame.Angles(0, 0, rad(45)), C(255, 120, 40), { Material = NE })
	end
	return m
end
-- туманность: тёмная подушка в стене со звёздами и парой лучей
local function nebulaPatch(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "NebulaPatch")
	local base = wcf(p, n)
	local w, h = rng:NextNumber(7, 12), rng:NextNumber(5, 8)
	local depth = (outMax + 0.8) - (-outMin + 0.6)
	blob(m, "Nebula", V3(w, h, depth), base * CFrame.new(0, 0, -(-outMin + 0.6 + outMax + 0.8) / 2) * CFrame.Angles(0, 0, rad(rng:NextNumber(-15, 15))), pick(rng, { C(60, 40, 110), C(90, 40, 120), C(40, 60, 120) }))
	local pts = {}
	for i = 1, rng:NextInteger(4, 7) do
		local q = V3(rng:NextNumber(-w * 0.42, w * 0.42), rng:NextNumber(-h * 0.4, h * 0.4), -(outMax + 0.75))
		table.insert(pts, q)
		ball(m, "Star", rng:NextNumber(0.7, 1.3), base * CFrame.new(q), pick(rng, { WHITE, C(200, 230, 255), C(255, 230, 160) }), { Material = NE })
	end
	for i = 1, #pts - 1 do
		if rng:NextNumber() < 0.6 then
			local a, b = pts[i], pts[i + 1]
			local mid, len = (a + b) / 2, (b - a).Magnitude
			local f = base * CFrame.new(mid) * CFrame.Angles(0, 0, math.atan2(b.Y - a.Y, b.X - a.X))
			box(m, "Line", V3(len, 0.22, 0.22), f, C(200, 220, 255), { Material = NE, Transparency = 0.2 })
		end
	end
	return m
end
-- планета на кронштейне: тёмный стержень из стены, шар с кольцом
local function orbitBracket(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "OrbitBracket")
	local base = wcf(p, n)
	local reach = outMax + rng:NextNumber(5, 8)
	local total = reach + outMin - 0.6
	cyl(m, "Rod", 1.0, total, base * CFrame.new(0, 0, -(-outMin + 0.6 + reach) / 2) * CFrame.Angles(rad(90), 0, 0), C(52, 46, 84))
	local d = rng:NextNumber(4, 6.5)
	local col = pick(rng, { C(255, 160, 90), C(120, 200, 255), C(200, 120, 255), C(120, 230, 160) })
	local pc = base * CFrame.new(0, d * 0.35, -reach)
	ball(m, "Planet", d, pc, col)
	local ring = Instance.new("Part") ring.Shape = Enum.PartType.Cylinder ring.Size = V3(0.25, d * 1.8, d * 1.8)
	ring.CFrame = pc * CFrame.Angles(rad(rng:NextNumber(-25, 25)), rad(rng:NextNumber(-30, 30)), rad(90 - rng:NextNumber(12, 30)))
	finish(ring, m, "Ring", col:Lerp(WHITE, 0.5), { Transparency = 0.2 })
	return m
end
-- антенна: кронштейн, тарелка под углом, огонёк
local function antenna(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "Antenna")
	local base = wcf(p, n)
	local reach = outMax + 3.5
	cyl(m, "Rod", 0.9, reach + outMin - 0.6, base * CFrame.new(0, 0, -(-outMin + 0.6 + reach) / 2) * CFrame.Angles(rad(90), 0, 0), C(150, 150, 170))
	local d = rng:NextNumber(5, 7.5)
	local f = base * CFrame.new(0, 0, -reach) * CFrame.Angles(rad(rng:NextNumber(-30, 30)), rad(rng:NextNumber(-40, 40)), 0)
	cyl(m, "Dish", d, 0.5, f * CFrame.new(0, 0, -0.3) * CFrame.Angles(rad(90), 0, 0), C(220, 224, 236))
	cyl(m, "Feed", 0.3, d * 0.5, f * CFrame.new(0, 0, -d * 0.3) * CFrame.Angles(rad(90), 0, 0), C(150, 150, 170))
	ball(m, "Light", 1.1, f * CFrame.new(0, 0, -d * 0.55), C(255, 80, 80), { Material = NE })
	return m
end
-- метеорит, вросший в стену: тёмный ком со светящейся трещиной
local function meteorite(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "Meteorite")
	local base = wcf(p, n)
	local d = rng:NextNumber(5, 8)
	local depth = (outMax + d * 0.45) - (-outMin + 0.6)
	blob(m, "Rock", V3(d, d * 0.85, depth), base * CFrame.new(0, 0, -(-outMin + 0.6 + outMax + d * 0.45) / 2) * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi)), pick(rng, { C(58, 50, 66), C(72, 62, 80) }))
	for i = 1, 2 do
		box(m, "Crack", V3(d * 0.6, 0.28, 0.28), base * CFrame.new(rng:NextNumber(-1, 1), rng:NextNumber(-1.2, 1.2), -(outMax + d * 0.42)) * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi)), C(255, 120, 200), { Material = NE })
	end
	return m
end
-- облачные шапки, прилипшие к стене
local function wallClouds(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "WallClouds")
	local base = wcf(p, n)
	for i = 1, rng:NextInteger(2, 4) do
		local d = rng:NextNumber(4.5, 7.5)
		local depth = (outMax + d * 0.5) - (-outMin + 0.6)
		blob(m, "Puff", V3(d, d * 0.75, depth), base * CFrame.new(rng:NextNumber(-4.5, 4.5), rng:NextNumber(-2.2, 2.2), -(-outMin + 0.6 + outMax + d * 0.5) / 2) * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi)), WHITE)
	end
	return m
end
-- фонарь на кронштейне (небо): золотой короб с тёплым ядром
local function lanternBracket(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "LanternBracket")
	local base = wcf(p, n)
	local reach = outMax + 4.2
	cyl(m, "Rod", 0.7, reach + outMin - 0.6, base * CFrame.new(0, 0, -(-outMin + 0.6 + reach) / 2) * CFrame.Angles(rad(90), 0, 0), C(196, 150, 100))
	local f = base * CFrame.new(0, -2.4, -reach)
	cyl(m, "Chain", 0.35, 2.4, f * CFrame.new(0, 2.0, 0), C(120, 100, 80))
	bevel(m, "Box", V3(2.6, 3.4, 2.6), f, C(255, 200, 90), { Transparency = 0.35 })
	bevel(m, "Core", V3(1.6, 2.2, 1.6), f, C(255, 240, 180), { Material = NE })
	bevel(m, "Roof", V3(3.2, 0.7, 3.2), f * CFrame.new(0, 2.0, 0), C(200, 140, 70))
	return m
end
-- скворечник на кронштейне
local function birdhouse(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "Birdhouse")
	local base = wcf(p, n)
	local reach = outMax + 2.4
	box(m, "Shelf", V3(4.0, 0.7, reach + outMin - 0.6), base * CFrame.new(0, -1.9, -(-outMin + 0.6 + reach) / 2), C(196, 150, 100))
	local f = base * CFrame.new(0, 0, -reach + 0.2) * CFrame.Angles(0, rad(rng:NextNumber(-12, 12)), 0)
	bevel(m, "Body", V3(3.4, 3.7, 3.1), f, pick(rng, { C(255, 214, 120), C(150, 220, 255), C(255, 170, 190) }))
	bevel(m, "Roof", V3(4.3, 0.8, 4.0), f * CFrame.new(0, 2.15, 0) * CFrame.Angles(0, 0, rad(8)), C(200, 90, 80))
	cyl(m, "Hole", 1.4, 0.3, f * CFrame.new(0, 0.3, -1.55) * CFrame.Angles(rad(90), 0, 0), C(60, 50, 44))
	cyl(m, "Perch", 0.35, 1.5, f * CFrame.new(0, -0.9, -2.2) * CFrame.Angles(rad(90), 0, 0), C(120, 100, 80))
	return m
end
-- солнце-барельеф: жёлтый диск в стене, лучи вокруг
local function sunRelief(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "SunRelief")
	local base = wcf(p, n)
	local d = rng:NextNumber(6, 8.5)
	local depth = (outMax + 0.6) - (-outMin + 0.6)
	cyl(m, "Disc", d, depth, base * CFrame.new(0, 0, -(-outMin + 0.6 + outMax + 0.6) / 2) * CFrame.Angles(rad(90), 0, 0), C(255, 214, 90))
	cyl(m, "Glow", d * 0.6, 0.3, base * CFrame.new(0, 0, -(outMax + 0.7)) * CFrame.Angles(rad(90), 0, 0), C(255, 240, 170), { Material = NE })
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local rl = d * rng:NextNumber(0.5, 0.75)
		blob(m, "Ray", V3(rl, 1.1, depth * 0.8), base * CFrame.new(math.cos(a) * (d / 2 + rl / 2), math.sin(a) * (d / 2 + rl / 2), -(-outMin + 0.6 + outMax + 0.3) / 2) * CFrame.Angles(0, 0, a), C(255, 190, 70))
	end
	return m
end
-- лоза с цветами из-под шапки (небо): та же лоза джунглей в белом и золоте
local function skyVine(parent, p, n, len, rng)
	local m = model(parent, "SkyVine")
	local drift = V3(rng:NextNumber(-0.25, 0.25), 0, rng:NextNumber(-0.25, 0.25))
	local segs = math.max(4, math.floor(len / 2.4))
	for i = 0, segs do
		local t = i / segs
		local c = p + n * (3.4 + math.sin(t * math.pi) * 0.8) + drift * (t * len) - V3(0, t * len, 0)
		local d = 1.3 - t * 0.4
		blob(m, "Vine", V3(d, 2.8, d), CFrame.new(c) * tilt(rng, 8), pick(rng, { C(110, 218, 122), C(150, 236, 150) }))
		if i % 2 == 1 then
			blob(m, "Leaf", V3(2.2, 0.5, 1.3), CFrame.new(c + n * 0.9) * CFrame.Angles(0, rng:NextNumber(0, math.pi), rad(20)), C(150, 236, 150))
		end
		if i % 3 == 2 then
			blob(m, "Bloom", V3(1.3, 1.1, 1.3), CFrame.new(c + n * 1.1), pick(rng, { WHITE, C(255, 214, 90), C(180, 220, 255) }))
		end
	end
	return m
end

-- ГУЩЕ НА ПОЛУ И У СТЕН (6…10)
-- ведьмино кольцо
local function fairyRing(parent, pos, s, rng)
	local m = model(parent, "FairyRing")
	local r = rng:NextNumber(3, 5) * s
	local n = rng:NextInteger(6, 9)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		mushroom(m, pos + V3(math.cos(a) * r, 0, math.sin(a) * r), rng:NextNumber(0.5, 0.8) * s, rng, rng:NextNumber() < 0.4)
	end
	bevel(m, "Ring", V3(r * 2 + 2, 0.35, r * 2 + 2), CFrame.new(pos + V3(0, 0.05, 0)), C(150, 126, 170))
	return m
end
-- бревно с трутовиками
local function logFungi(parent, pos, s, rng)
	local m = model(parent, "LogFungi")
	local len = rng:NextNumber(7, 11) * s
	local d = 2.4 * s
	local a = rng:NextNumber(0, math.pi)
	local f = CFrame.new(pos + V3(0, d / 2 - 0.3, 0)) * CFrame.Angles(0, a, 0)
	-- ось цилиндра у cyl — локальная Y рамы: бревно вдоль X рамы кладётся
	-- поворотом на 90° вокруг Z
	cyl(m, "Log", d, len, f * CFrame.Angles(0, 0, rad(90)), C(120, 90, 100))
	cyl(m, "End", d * 0.8, 0.3, f * CFrame.new(len / 2, 0, 0) * CFrame.Angles(0, 0, rad(90)), C(200, 176, 150))
	for i = 1, rng:NextInteger(2, 4) do
		local x = rng:NextNumber(-len * 0.4, len * 0.4)
		local ww = rng:NextNumber(1.6, 2.8) * s
		local col = pick(rng, MUSH)
		blob(m, "Shelf", V3(ww, 0.6, ww * 0.8), f * CFrame.new(x, d * 0.25, -d * 0.45 - ww * 0.3) * CFrame.Angles(rad(rng:NextNumber(-10, 10)), 0, 0), col)
		blob(m, "Glow", V3(ww * 0.7, 0.25, ww * 0.5), f * CFrame.new(x, d * 0.25 - 0.35, -d * 0.45 - ww * 0.3), col:Lerp(WHITE, 0.5), { Material = NE })
	end
	return m
end
-- светящаяся лужа
local function glowPuddle(parent, pos, s, rng, col)
	local m = model(parent, "GlowPuddle")
	local rx, rz = rng:NextNumber(2.5, 4.5) * s, rng:NextNumber(2, 3.5) * s
	bevel(m, "Rim", V3(rx * 2 + 1.6, 0.5, rz * 2 + 1.6), CFrame.new(pos + V3(0, -0.05, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), C(64, 40, 70))
	bevel(m, "Pool", V3(rx * 2, 0.4, rz * 2), CFrame.new(pos + V3(0, 0.1, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), col, { Material = NE, Transparency = 0.15 })
	return m
end
-- споры в воздухе над землёй
local function sporePuffs(parent, pos, s, rng, cols)
	local m = model(parent, "SporePuffs")
	for i = 1, rng:NextInteger(3, 5) do
		ball(m, "Spore", rng:NextNumber(0.5, 1.0) * s, CFrame.new(pos + V3(rng:NextNumber(-3, 3), rng:NextNumber(2, 6), rng:NextNumber(-3, 3))), pick(rng, cols), { Material = NE, Transparency = 0.2 })
	end
	return m
end
-- жеода на полу: расколотый валун, внутри кристаллы
local function geode(parent, pos, s, rng, cols, rockCol)
	local m = model(parent, "Geode")
	local d = rng:NextNumber(4, 6) * s
	local a = rng:NextNumber(0, math.pi * 2)
	local f = CFrame.new(pos + V3(0, d * 0.3, 0)) * CFrame.Angles(0, a, 0)
	blob(m, "Rock", V3(d, d * 0.7, d * 0.9), f * CFrame.Angles(0, 0, rad(-25)), rockCol)
	local col = pick(rng, cols)
	for i = 1, rng:NextInteger(4, 6) do
		local len = rng:NextNumber(1.2, 2.8) * s
		local g = f * CFrame.new(d * 0.3, rng:NextNumber(-d * 0.15, d * 0.2), rng:NextNumber(-d * 0.25, d * 0.25)) * CFrame.Angles(rad(rng:NextNumber(-30, 30)), 0, rad(-60 + rng:NextNumber(-25, 25)))
		bevel(m, "Gem", V3(len * 0.3, len, len * 0.3), g * CFrame.new(0, len / 2, 0) * CFrame.Angles(0, rad(45), 0), col:Lerp(WHITE, 0.3), { Material = NE })
	end
	return m
end
-- базальтовые столбы разной высоты кучкой
local function basaltColumns(parent, pos, s, rng)
	local m = model(parent, "Basalt")
	for i = 1, rng:NextInteger(3, 5) do
		local a = i * 1.3 + rng:NextNumber(0, 0.8)
		local r = (i == 1) and 0 or rng:NextNumber(1.6, 3.2) * s
		local h = rng:NextNumber(2, 6) * s
		local w = rng:NextNumber(1.6, 2.4) * s
		local c = pos + V3(math.cos(a) * r, h / 2 - 0.4, math.sin(a) * r)
		bevel(m, "Column", V3(w, h, w), CFrame.new(c) * CFrame.Angles(0, rng:NextNumber(0, math.pi), rad(rng:NextNumber(-4, 4))), pick(rng, { C(58, 52, 58), C(46, 40, 46), C(70, 62, 66) }))
		if rng:NextNumber() < 0.4 then
			bevel(m, "Ember", V3(w * 0.7, 0.3, w * 0.7), CFrame.new(c + V3(0, h / 2 + 0.1, 0)), C(255, 120, 40), { Material = NE })
		end
	end
	return m
end
-- вулканчик-конус с кратером
local function ventCone(parent, pos, s, rng)
	local m = model(parent, "VentCone")
	local h = rng:NextNumber(4, 7) * s
	for i = 1, 4 do
		local t = (i - 1) / 4
		local d = (7 - t * 4.5) * s
		blob(m, "Layer", V3(d, h * 0.34, d), CFrame.new(pos + V3(0, t * h * 0.78 + h * 0.12, 0)) * tilt(rng, 4), pick(rng, { C(64, 56, 60), C(78, 68, 72) }))
	end
	cyl(m, "Crater", 2.6 * s, 0.5, CFrame.new(pos + V3(0, h * 0.78 + h * 0.2, 0)), C(255, 120, 40), { Material = NE })
	for i = 1, 3 do
		local a = i * 2.1
		blob(m, "Flow", V3(1.0 * s, 0.5, rng:NextNumber(2, 4) * s), CFrame.new(pos + V3(math.cos(a) * 2.2 * s, h * 0.5, math.sin(a) * 2.2 * s)) * CFrame.Angles(rad(-40), -a, 0), C(255, 130, 50), { Material = NE })
	end
	return m
end
-- маяк: стержень с шаром (космос)
local function beacon(parent, pos, s, rng)
	local m = model(parent, "Beacon")
	local h = rng:NextNumber(6, 10) * s
	cyl(m, "Base", 2.4 * s, 0.8, CFrame.new(pos + V3(0, 0.2, 0)), C(52, 46, 84))
	cyl(m, "Pole", 0.6 * s, h, CFrame.new(pos + V3(0, h / 2, 0)), C(150, 150, 170))
	ball(m, "Lamp", 1.6 * s, CFrame.new(pos + V3(0, h + 0.6, 0)), pick(rng, { C(90, 200, 230), C(220, 140, 255), C(255, 200, 90) }), { Material = NE })
	for i = 1, 2 do
		cyl(m, "Ring", 1.8 * s, 0.3, CFrame.new(pos + V3(0, h * (0.35 + i * 0.2), 0)), C(220, 140, 255), { Material = NE })
	end
	return m
end
-- лунный камень с кратерами
local function moonRock(parent, pos, s, rng)
	local m = model(parent, "MoonRock")
	local d = rng:NextNumber(3.5, 6) * s
	local f = CFrame.new(pos + V3(0, d * 0.3, 0)) * tilt(rng, 10)
	blob(m, "Rock", V3(d, d * 0.7, d * 0.9), f, pick(rng, { C(150, 140, 170), C(120, 112, 140) }))
	for i = 1, rng:NextInteger(2, 4) do
		local a = rng:NextNumber(0, math.pi * 2)
		local cd = rng:NextNumber(0.9, 1.6) * s
		blob(m, "Crater", V3(cd, cd * 0.4, cd), f * CFrame.new(math.cos(a) * d * 0.3, d * 0.3, math.sin(a) * d * 0.3), C(90, 82, 108))
	end
	return m
end
-- облачко-островок с цветами, парит низко (небо)
local function cloudIsle(parent, pos, s, rng)
	local m = model(parent, "CloudIsle")
	local y = rng:NextNumber(3, 6)
	local base = pos + V3(0, y, 0)
	for i = 1, rng:NextInteger(4, 6) do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = (i == 1) and 0 or rng:NextNumber(1.6, 3.4) * s
		local d = ((i == 1) and 5.5 or rng:NextNumber(3, 4.4)) * s
		blob(m, "Puff", V3(d, d * 0.6, d), CFrame.new(base + V3(math.cos(a) * r, -0.2, math.sin(a) * r)) * tilt(rng, 8), WHITE)
	end
	-- порода под травой и свисающие корни: остров, а не блин
	blob(m, "Rock", V3(5.6 * s, 2.2 * s, 4.6 * s), CFrame.new(base + V3(0, 0.6 * s, 0)) * tilt(rng, 6), C(214, 206, 196))
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		blob(m, "Root", V3(0.6 * s, rng:NextNumber(1.6, 3.2) * s, 0.6 * s),
			CFrame.new(base + V3(math.cos(a) * 1.8 * s, -0.8 * s, math.sin(a) * 1.8 * s)) * tilt(rng, 14), C(168, 132, 92))
	end
	blob(m, "Grass", V3(5 * s, 1.0, 4.2 * s), CFrame.new(base + V3(0, 1.4 * s, 0)), C(150, 236, 150))
	goldFlowers(m, base + V3(0, 1.8 * s, 0), 0.7 * s, rng)
	-- домик с трубой или деревце на макушке; деревце реже (владелец:
	-- «на летающих островах убрать 40–50 % деревьев»)
	if rng:NextNumber() < 0.8 then
		local c = base + V3(rng:NextNumber(-1, 1) * s, 1.9 * s, rng:NextNumber(-1, 1) * s)
		local yaw = rng:NextNumber(0, math.pi * 2)
		bevel(m, "Hut", V3(2.6, 2.2, 2.4) * s, CFrame.new(c + V3(0, 1.1 * s, 0)) * CFrame.Angles(0, yaw, 0), C(250, 240, 226))
		bevel(m, "Roof", V3(3.2, 1.0, 3.0) * s, CFrame.new(c + V3(0, 2.6 * s, 0)) * CFrame.Angles(0, yaw, 0), C(226, 108, 96))
		blob(m, "Door", V3(0.9, 1.3, 0.2) * s, CFrame.new(c + V3(0, 0.9 * s, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, 1.25 * s), C(168, 132, 92))
		ball(m, "Window", 0.7 * s, CFrame.new(c + V3(0, 1.5 * s, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.new(0.9 * s, 0, 1.2 * s), C(255, 226, 150), { Material = NE })
		cyl(m, "Chimney", 0.7 * s, 1.4 * s, CFrame.new(c + V3(0.8 * s, 3.2 * s, 0)), C(198, 166, 128))
	else
		cyl(m, "Trunk", 0.8 * s, 3.0 * s, CFrame.new(base + V3(0.6 * s, 3.2 * s, 0)), C(168, 132, 92))
		blob(m, "Leaf", V3(4.0, 3.0, 4.0) * s, CFrame.new(base + V3(0.6 * s, 5.2 * s, 0)) * tilt(rng, 8), C(150, 236, 150))
	end
	return m
end
-- ветрячок
-- ВЕТРЯК: башенка на растяжках, решётчатые крылья с планками, хвост-руль
-- и флюгер. Вращается только под-модель `Windmill` (её крутит клиент
-- `Life`) — башня и хвост стоят.
local function windmill(parent, pos, s, rng)
	local outer = model(parent, "Mill")
	local h = rng:NextNumber(7, 10) * s
	local wood, dark = C(196, 150, 100), C(150, 108, 70)
	local col = pick(rng, { C(255, 214, 120), C(150, 220, 255), C(255, 150, 170), WHITE })
	-- опора: четыре ноги решёткой вместо одной палки
	for k = 0, 3 do
		local a = k * math.pi / 2 + rad(45)
		local foot = pos + V3(math.cos(a) * 1.6 * s, 0, math.sin(a) * 1.6 * s)
		local top = pos + V3(math.cos(a) * 0.5 * s, h - 1.2 * s, math.sin(a) * 0.5 * s)
		local mid = (foot + top) / 2
		local len = (top - foot).Magnitude
		local leg = Instance.new("Part") leg.Shape = Enum.PartType.Cylinder
		leg.Size = V3(len, 0.42 * s, 0.42 * s)
		leg.CFrame = CFrame.lookAt(mid, top) * CFrame.Angles(0, rad(90), 0)
		finish(leg, outer, "Leg", wood)
		blob(outer, "Pad", V3(1.0, 0.4, 1.0) * s, CFrame.new(foot + V3(0, 0.2, 0)), dark)
	end
	for k = 1, 2 do
		local y = h * (0.3 + k * 0.24)
		local rr = 1.35 * s - k * 0.3 * s
		for j = 0, 3 do
			local a = j * math.pi / 2
			blob(outer, "Brace", V3(2.2 * rr, 0.3 * s, 0.3 * s),
				CFrame.new(pos + V3(math.cos(a) * rr * 0.7, y, math.sin(a) * rr * 0.7)) * CFrame.Angles(0, -a + rad(45), 0), dark)
		end
	end
	cyl(outer, "Post", 0.9 * s, h, CFrame.new(pos + V3(0, h / 2 - 0.2, 0)), wood)
	-- головка с хвостом-рулём и флюгером
	local a = rng:NextNumber(0, math.pi * 2)
	local head = CFrame.new(pos + V3(0, h, 0)) * CFrame.Angles(0, a, 0)
	bevel(outer, "Head", V3(1.7, 1.5, 3.0) * s, head, dark)
	blob(outer, "Tail", V3(0.3 * s, 2.2 * s, 3.4 * s), head * CFrame.new(0, 0.3 * s, 2.8 * s), col)
	cyl(outer, "TailArm", 0.35 * s, 2.6 * s, head * CFrame.new(0, 0, 1.8 * s) * CFrame.Angles(0, rad(90), 0), wood)
	cyl(outer, "Mast", 0.3 * s, 2.2 * s, CFrame.new(pos + V3(0, h + 1.6 * s, 0)), dark)
	blob(outer, "Vane", V3(1.6 * s, 0.9 * s, 0.25 * s), CFrame.new(pos + V3(0, h + 2.4 * s, 0)) * CFrame.Angles(0, a, 0), col)
	ball(outer, "Knob", 0.7 * s, CFrame.new(pos + V3(0, h + 2.9 * s, 0)), C(255, 214, 120))
	-- РОТОР: своя модель, её и крутит Life
	local m = model(outer, "Windmill")
	local hub = head * CFrame.new(0, 0, -1.7 * s)
	ball(m, "Hub", 1.2 * s, hub, C(200, 90, 80))
	cyl(m, "Cap", 0.8 * s, 0.6 * s, hub * CFrame.new(0, 0, -0.6 * s) * CFrame.Angles(rad(90), 0, 0), C(255, 214, 120))
	for i = 1, 4 do
		local r = i * math.pi / 2 + rng:NextNumber(0, 0.3)
		local arm = hub * CFrame.Angles(0, 0, r)
		-- рама крыла: две жерди и планки между ними
		blob(m, "Spar", V3(0.34 * s, 4.4 * s, 0.34 * s), arm * CFrame.new(-0.6 * s, 2.3 * s, 0), wood)
		blob(m, "Spar", V3(0.34 * s, 4.4 * s, 0.34 * s), arm * CFrame.new(0.9 * s, 2.3 * s, 0), wood)
		for k = 1, 5 do
			blob(m, "Slat", V3(1.7 * s, 0.3 * s, 0.22 * s), arm * CFrame.new(0.15 * s, 0.7 * s + k * 0.8 * s, 0), col)
		end
		blob(m, "Sail", V3(1.5 * s, 1.3 * s, 0.12 * s), arm * CFrame.new(0.15 * s, 1.3 * s, -0.24 * s), col)
		blob(m, "Sail", V3(1.5 * s, 1.3 * s, 0.12 * s), arm * CFrame.new(0.15 * s, 3.2 * s, -0.24 * s), col)
		ball(m, "Tip", 0.5 * s, arm * CFrame.new(0.15 * s, 4.5 * s, 0), C(255, 214, 120))
	end
	m.PrimaryPart = m:FindFirstChild("Hub") :: BasePart
	return outer
end

-- ОКЕАН НА СТЕНАХ: коралл ветвями из стены, усоногие (трубочки на тёмной
-- подушке), морская звезда на лице, пряди ламинарии из-под шапки
local CORAL = { C(255, 110, 130), C(255, 160, 90), C(255, 210, 110), C(200, 90, 230) }
local function wallCoral(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "WallCoral")
	local base = wcf(p, n)
	local col = pick(rng, CORAL)
	local reach = outMax + rng:NextNumber(3, 5)
	local total = reach + outMin - 0.6
	cyl(m, "Base", 2.4, total, base * CFrame.new(0, 0, (outMin - 0.6 - reach) / 2) * CFrame.Angles(rad(90), 0, 0), col)
	for i = 1, rng:NextInteger(4, 6) do
		local f = base * CFrame.new(0, 0, -(reach - rng:NextNumber(0.5, 2.5))) * CFrame.Angles(rad(rng:NextNumber(-70, 70)), rad(rng:NextNumber(-70, 70)), 0)
		local len = rng:NextNumber(3, 6)
		cyl(m, "Branch", 1.5, len, f * CFrame.new(0, 0, -len / 2) * CFrame.Angles(rad(90), 0, 0), col)
		ball(m, "Tip", 2.0, f * CFrame.new(0, 0, -len), col:Lerp(WHITE, 0.3))
	end
	return m
end
local function barnaclePatch(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "Barnacles")
	local base = wcf(p, n)
	local w, h = rng:NextNumber(9, 14), rng:NextNumber(6, 9)
	local depth = (outMax + 0.7) - (-outMin + 0.6)
	blob(m, "Crust", V3(w, h, depth), base * CFrame.new(0, 0, -(-outMin + 0.6 + outMax + 0.7) / 2) * CFrame.Angles(0, 0, rad(rng:NextNumber(-15, 15))), pick(rng, { C(96, 112, 140), C(84, 98, 124) }))
	for i = 1, rng:NextInteger(5, 8) do
		local d = rng:NextNumber(2.0, 3.4)
		local f = base * CFrame.new(rng:NextNumber(-w * 0.38, w * 0.38), rng:NextNumber(-h * 0.32, h * 0.32), -(outMax + 0.6))
		cyl(m, "Tube", d, 2.6, f * CFrame.new(0, 0, -1.3) * CFrame.Angles(rad(90), 0, 0), C(226, 220, 204))
		cyl(m, "Mouth", d * 0.5, 0.3, f * CFrame.new(0, 0, -2.65) * CFrame.Angles(rad(90), 0, 0), C(60, 70, 96))
	end
	return m
end
local function wallStarfish(parent, p, n, outMin, outMax, rng)
	local m = model(parent, "WallStarfish")
	local base = wcf(p, n)
	local col = pick(rng, { C(255, 120, 80), C(255, 170, 70), C(230, 90, 150) })
	local s = rng:NextNumber(1.6, 2.6)
	local f = base * CFrame.new(0, 0, -(outMax + 0.3)) * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi))
	ball(m, "Core", 2.2 * s, f, col)
	for k = 1, 5 do
		local a = k * math.pi * 2 / 5
		blob(m, "Arm", V3(4.4 * s, 1.4 * s, 1.1 * s), f * CFrame.Angles(0, 0, a) * CFrame.new(2.4 * s, 0, 0), col)
	end
	return m
end
local function kelpStrands(parent, p, n, out, rng)
	local m = model(parent, "Kelp")
	local base = wcf(p, n)
	for i = 1, rng:NextInteger(3, 5) do
		local len = rng:NextNumber(8, 18)
		local ox = (i - 3) * 2.0 + rng:NextNumber(-0.5, 0.5)
		local col = pick(rng, { C(60, 150, 90), C(80, 176, 100), C(50, 130, 110) })
		local segs = math.max(3, math.floor(len / 4))
		for k = 0, segs - 1 do
			local y = -k * 4 - 2
			blob(m, "Strand", V3(1.2, 4.6, 0.9), base * CFrame.new(ox + math.sin(k * 1.3) * 0.6, y, -(out + 0.8)) * CFrame.Angles(rad(rng:NextNumber(-6, 6)), 0, rad(rng:NextNumber(-8, 8))), col)
			blob(m, "Leaf", V3(2.8, 1.6, 0.5), base * CFrame.new(ox + ((k % 2 == 0) and 1.6 or -1.6), y - 1, -(out + 1.0)) * CFrame.Angles(0, 0, rad((k % 2 == 0) and 25 or -25)), col:Lerp(WHITE, 0.15))
		end
	end
	return m
end

-- КРУПНОЕ ДЛЯ 6…10 (владелец: «очень пусто»): грибной домик, обсидиановый
-- монолит, разбитая тарелка, небесные ворота
local function mushroomHouse(parent, pos, s, rng)
	local m = model(parent, "MushroomHouse")
	local h = 9 * s
	cyl(m, "Stem", 7 * s, h, CFrame.new(pos + V3(0, h / 2 - 0.3, 0)), C(240, 226, 200))
	local a = rng:NextNumber(0, math.pi * 2)
	local f = CFrame.new(pos) * CFrame.Angles(0, a, 0)
	-- ОКНА И ДВЕРЬ ПРИЛЕГАЮТ К НОЖКЕ (22 сентября 2026, владелец: «и тут
	-- то бы окна прилегали»). Ножка — цилиндр, а дверь с окном стояли
	-- на своих координатах в плоскости: у края поверхность отходит
	-- (при радиусе R и полуширине w зазор R − √(R²−w²)), и окно висело
	-- в воздухе перед стенкой. Теперь всё сидит в РАДИАЛЬНОЙ раме
	-- и утоплено глубже этого зазора.
	local R = 3.5 * s
	local function onStem(ang, y, sink)
		return f * CFrame.Angles(0, ang, 0) * CFrame.new(0, y, -(R - sink))
	end
	bevel(m, "Door", V3(2.6 * s, 4 * s, 1.0 * s), onStem(0, 2.0 * s, 0.25 * s), C(120, 84, 60))
	bevel(m, "DoorArch", V3(3.2 * s, 0.5 * s, 0.9 * s), onStem(0, 4.1 * s, 0.25 * s), C(96, 66, 46))
	ball(m, "Knob", 0.5 * s, onStem(0, 2.0 * s, -0.3 * s) * CFrame.new(0.8 * s, 0, 0), C(255, 214, 90))
	-- окно — ИЛЛЮМИНАТОР: обод утоплен в ножку, стекло выходит из него
	-- наружу. Со стеклом внутри обода с земли читался коричневый блин.
	for _, w in ipairs({ { rad(-48), 6.2 * s }, { rad(54), 5.0 * s } }) do
		local wf = onStem(w[1], w[2], 0.3 * s)
		cyl(m, "WinFrame", 2.7 * s, 0.6 * s, wf * CFrame.Angles(rad(90), 0, 0), C(120, 84, 60))
		local win = cyl(m, "Window", 2.0 * s, 0.7 * s, wf * CFrame.new(0, 0, -0.2 * s) * CFrame.Angles(rad(90), 0, 0), C(255, 236, 160))
		win.Material = NE
		bevel(m, "Sill", V3(3.1 * s, 0.4 * s, 0.7 * s), wf * CFrame.new(0, -1.55 * s, -0.05 * s), C(96, 66, 46))
	end
	local cd = 14 * s
	local col = pick(rng, MUSH)
	blob(m, "Cap", V3(cd, cd * 0.55, cd), CFrame.new(pos + V3(0, h - 0.3 + cd * 0.18, 0)) * tilt(rng, 5), col)
	for i = 1, 5 do
		local b = i * 1.26 + rng:NextNumber(0, 0.6)
		local rr = cd * rng:NextNumber(0.18, 0.36)
		blob(m, "Dot", V3(2.0, 0.7, 2.0) * s, CFrame.new(pos + V3(math.cos(b) * rr, h - 0.3 + cd * 0.36 - (rr / cd) * cd * 0.24, math.sin(b) * rr)), WHITE)
	end
	cyl(m, "Chimney", 1.4 * s, 3 * s, CFrame.new(pos + V3(cd * 0.18, h + cd * 0.3, -cd * 0.1)), C(120, 84, 60))
	blob(m, "Path", V3(4 * s, 0.4, 5 * s), f * CFrame.new(0, 0.1, -6 * s), C(178, 152, 200))
	return m
end
local function obsidianMonolith(parent, pos, s, rng)
	local m = model(parent, "Monolith")
	local h = rng:NextNumber(12, 18) * s
	local w = h * 0.28
	local f = CFrame.new(pos + V3(0, h / 2 - 0.4, 0)) * CFrame.Angles(rad(rng:NextNumber(-6, 6)), rng:NextNumber(0, math.pi), rad(rng:NextNumber(-6, 6)))
	local bf = f * CFrame.Angles(0, rad(45), 0)
	bevel(m, "Body", V3(w, h, w), bf, C(34, 30, 38))
	-- жилы лавы — ломаной из трёх звеньев по двум граням (внутри тела жила невидима)
	for _, face in ipairs({ CFrame.new(0, 0, -w / 2), CFrame.Angles(0, rad(90), 0) * CFrame.new(0, 0, -w / 2) }) do
		local y = -h * 0.35
		for k = 1, 3 do
			local seg = h * 0.24
			local sx = (k % 2 == 0) and -w * 0.12 or w * 0.12
			bevel(m, "Vein", V3(w * 0.14, seg, 0.6), bf * face * CFrame.new(sx, y + seg / 2, 0) * CFrame.Angles(0, 0, rad((k % 2 == 0) and 18 or -18)), C(255, 120, 40), { Material = NE })
			y = y + seg * 0.92
		end
	end
	for i = 1, 3 do
		local a = i * 2.1
		blob(m, "Rock", V3(3, 2, 2.4) * s, CFrame.new(pos + V3(math.cos(a) * w * 0.8, 0.6, math.sin(a) * w * 0.8)) * tilt(rng, 12), C(64, 58, 62))
	end
	return m
end
local function crashedUfo(parent, pos, s, rng)
	local m = model(parent, "CrashedUfo")
	local a = rng:NextNumber(0, math.pi * 2)
	local f = CFrame.new(pos + V3(0, 2.6 * s, 0)) * CFrame.Angles(0, a, 0) * CFrame.Angles(rad(-18), 0, rad(8))
	local d = 14 * s
	blob(m, "Disc", V3(d, 2.6 * s, d), f, C(150, 160, 190))
	blob(m, "Belly", V3(d * 0.6, 2.2 * s, d * 0.6), f * CFrame.new(0, -1.2 * s, 0), C(110, 118, 150))
	local dome = blob(m, "Dome", V3(d * 0.45, d * 0.28, d * 0.45), f * CFrame.new(0, 1.6 * s, 0), C(120, 230, 210), { Transparency = 0.25 })
	dome.Material = SP
	for i = 1, 8 do
		local b = i * math.pi / 4
		ball(m, "Light", 1.1 * s, f * CFrame.new(math.cos(b) * d * 0.44, 0.2, math.sin(b) * d * 0.44), (i % 2 == 0) and C(255, 90, 90) or C(90, 200, 230), { Material = NE })
	end
	-- борозда и комья позади
	blob(m, "Furrow", V3(6 * s, 0.6, 16 * s), CFrame.new(pos + V3(0, 0.1, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 10 * s), C(28, 24, 50))
	for i = 1, 4 do
		blob(m, "Clod", V3(2.4, 1.6, 2.0) * s, CFrame.new(pos) * CFrame.Angles(0, a, 0) * CFrame.new((i % 2 == 0) and 4 * s or -4 * s, 0.8, (4 + i * 3) * s) * tilt(rng, 14), C(62, 52, 98))
	end
	ball(m, "Smoke", 3 * s, f * CFrame.new(d * 0.25, 2.8 * s, 0), C(200, 200, 210), { Transparency = 0.4 })
	return m
end
local function skyGate(parent, pos, s, rng)
	local m = model(parent, "SkyGate")
	local a = rng:NextNumber(0, math.pi)
	local f = CFrame.new(pos) * CFrame.Angles(0, a, 0)
	local h = 14 * s
	for k = -1, 1, 2 do
		cyl(m, "Column", 2.6 * s, h, f * CFrame.new(k * 6 * s, h / 2 - 0.3, 0), C(246, 242, 236))
		bevel(m, "Cap", V3(3.6 * s, 1.2 * s, 3.6 * s), f * CFrame.new(k * 6 * s, h, 0), C(255, 214, 120))
		bevel(m, "Foot", V3(3.8 * s, 1.0 * s, 3.8 * s), f * CFrame.new(k * 6 * s, 0.3, 0), C(230, 226, 222))
	end
	blob(m, "Arch", V3(15 * s, 3.2 * s, 2.4 * s), f * CFrame.new(0, h + 1.8 * s, 0), C(255, 214, 120))
	ball(m, "Orb", 2.6 * s, f * CFrame.new(0, h + 4.4 * s, 0), C(255, 240, 180), { Material = NE })
	for k = -1, 1, 2 do
		blob(m, "Cloud", V3(5 * s, 2.4 * s, 4 * s), f * CFrame.new(k * 6 * s, h + 1.4 * s, 0) * tilt(rng, 6), WHITE)
	end
	return m
end

-- ДЖУНГЛИ: дерево-великан — высокий ствол, три-четыре широких плоских
-- яруса кроны (нижний самый широкий), у макушки светлее
local function jungleTree(parent, pos, s, rng, th)
	-- ДЕРЕВО-ВЕЛИКАН ПОДРОБНЕЕ (26 сентября 2026; владелец: «джунгли —
	-- объекты не детализированы»): контрфорсы досками от ствола, кольца
	-- и мох по стволу, лианы с кроны, эпифиты-бромелии на сучьях, ярусы
	-- кроны с клоками по краю и светлыми бликами, плоды гроздью.
	local m = model(parent, "JungleTree")
	local h = rng:NextNumber(12, 17) * s
	local lean = rad(rng:NextNumber(1, 5))
	local leanA = rng:NextNumber(0, math.pi * 2)
	local frame = CFrame.new(pos) * CFrame.Angles(0, -leanA, 0) * CFrame.Angles(0, 0, -lean) * CFrame.Angles(0, leanA, 0)
	local dark = th.trunk:Lerp(C(0, 0, 0), 0.24)
	cyl(m, "Trunk", 3.6 * s, h + 1, frame * CFrame.new(0, h / 2 - 0.5, 0), th.trunk)
	for k = 1, 3 do
		cyl(m, "Ring", 3.8 * s, 0.4 * s, frame * CFrame.new(0, h * k / 4, 0), dark)
	end
	for k = 1, 3 do
		local a = k * 2.1 + rng:NextNumber(0, 0.6)
		blob(m, "Moss", V3(1.6, 3.4, 1.2) * s, frame * CFrame.new(math.cos(a) * 1.7 * s, h * (0.2 + k * 0.18), math.sin(a) * 1.7 * s) * CFrame.Angles(0, -a, 0), C(90, 170, 80))
	end
	-- контрфорсы: плоские доски от ствола к земле
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local rl = 4.6 * s
		local p = Instance.new("WedgePart")
		p.Size = V3(0.9 * s, 3.8 * s, rl)
		p.CFrame = CFrame.new(pos + V3(math.cos(a) * (1.6 * s + rl / 2), 1.9 * s - 0.2, math.sin(a) * (1.6 * s + rl / 2)))
			* CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(0, math.pi, 0)
		finish(p, m, "Buttress", th.trunk)
	end
	local top = pos + V3(math.cos(leanA), 0, math.sin(leanA)) * math.sin(lean) * h
	-- сучья под кроной с бромелиями
	for k = 1, 2 do
		local a = leanA + k * math.pi + rng:NextNumber(-0.5, 0.5)
		local bp = top + V3(math.cos(a) * 3 * s, h - 4 * s, math.sin(a) * 3 * s)
		blob(m, "Bough", V3(6, 1.2, 1.2) * s, CFrame.new(bp) * CFrame.Angles(0, -a, rad(22)), th.trunk)
		local ep = top + V3(math.cos(a) * 5.4 * s, h - 2.6 * s, math.sin(a) * 5.4 * s)
		for q = 1, 4 do
			local qa = q * 1.57
			blob(m, "Bromeliad", V3(0.7, 2.2, 0.7) * s, CFrame.new(ep + V3(math.cos(qa) * 0.5 * s, 0.9 * s, math.sin(qa) * 0.5 * s)) * CFrame.Angles(math.sin(qa) * 0.5, 0, -math.cos(qa) * 0.5), C(220, 60, 90))
		end
	end
	local tiers = rng:NextInteger(3, 4)
	for i = 1, tiers do
		local t = (i - 1) / (tiers - 1)
		local d = (24 - t * 12) * s
		local hh = (5.5 - t * 1.5) * s
		local y = h - 3 * s + (i - 1) * 4.2 * s
		local a = rng:NextNumber(0, math.pi * 2)
		local off = V3(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0, 3) * s * (1 - t)
		local c = top + off + V3(0, y, 0)
		local col = th.leaf[math.min(3, i)]
		blob(m, "Canopy", V3(d, hh, d * rng:NextNumber(0.85, 1.0)), CFrame.new(c) * tilt(rng, 5), col)
		for k = 1, 5 do
			local ka = a + k * 1.256
			local kd = d * rng:NextNumber(0.22, 0.3)
			blob(m, "Tuft", V3(kd, hh * 0.8, kd), CFrame.new(c + V3(math.cos(ka) * d * 0.46, -hh * 0.15, math.sin(ka) * d * 0.46)) * tilt(rng, 12), col:Lerp(C(0, 0, 0), (k % 2) * 0.1))
		end
		blob(m, "Shine", V3(d * 0.4, hh * 0.35, d * 0.36), CFrame.new(c + V3(-d * 0.14, hh * 0.35, -d * 0.1)), col:Lerp(C(255, 255, 255), 0.22))
		-- лианы с нижнего яруса
		if i == 1 then
			for k = 1, 4 do
				local ka = a + k * 1.57 + 0.4
				local vp = c + V3(math.cos(ka) * d * 0.4, -hh * 0.4, math.sin(ka) * d * 0.4)
				local len = rng:NextNumber(4, 8) * s
				cyl(m, "Liana", 0.4 * s, len, CFrame.new(vp - V3(0, len / 2, 0)), C(70, 150, 60))
				blob(m, "LianaLeaf", V3(1.2, 0.4, 0.8) * s, CFrame.new(vp - V3(0, len * 0.6, 0)) * CFrame.Angles(0, ka, rad(20)), C(96, 196, 88))
			end
			-- плоды гроздью под ярусом
			for k = 1, 4 do
				ball(m, "Fruit", 1.1 * s, CFrame.new(c + V3(math.cos(a + 2.4) * 2 * s + k * 0.6 * s, -hh * 0.55, math.sin(a + 2.4) * 2 * s)), C(255, 170, 60))
			end
		end
	end
	-- подстилка: листья и корешки
	for i = 1, 4 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(4, 7) * s
		blob(m, "Litter", V3(1.8, 0.3, 1.2) * s, CFrame.new(pos + V3(math.cos(a) * r, 0.2, math.sin(a) * r)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), th.leaf[rng:NextInteger(1, #th.leaf)])
	end
	return m
end

-- папоротник: веер вай, каждая с перьями по обе стороны и загнутым
-- кончиком, в центре молодые «улитки» и земля с мхом
local function fern(parent, pos, s, rng)
	local m = model(parent, "Fern")
	local n = rng:NextInteger(6, 8)
	local col = pick(rng, { C(60, 168, 70), C(80, 190, 84), C(48, 150, 60) })
	local light = col:Lerp(C(255, 255, 255), 0.2)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(0, 0.5)
		local len = rng:NextNumber(4, 6.5) * s
		local pitch = rad(rng:NextNumber(28, 48))
		local c = pos + V3(math.cos(a) * len * 0.42, math.sin(pitch) * len * 0.42 + 0.3, math.sin(a) * len * 0.42)
		local fr = CFrame.new(c) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, pitch)
		blob(m, "Rachis", V3(len, 0.35 * s, 0.4 * s), fr, col:Lerp(C(0, 0, 0), 0.2))
		for k = -2, 2 do
			for e = -1, 1, 2 do
				blob(m, "Pinna", V3(0.8 * s, 0.25 * s, (1.6 - math.abs(k) * 0.25) * s), fr * CFrame.new(k * len * 0.18, 0.05 * s, e * 0.7 * s) * CFrame.Angles(rad(e * 12), rad(e * 20), 0), (k % 2 == 0) and col or light)
			end
		end
		blob(m, "Tip", V3(0.9, 0.3, 0.7) * s, fr * CFrame.new(len * 0.5, 0.2 * s, 0) * CFrame.Angles(0, 0, rad(-30)), light)
	end
	for k = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		local c = pos + V3(math.cos(a) * 0.6 * s, 1.4 * s, math.sin(a) * 0.6 * s)
		cyl(m, "Fiddle", 0.3 * s, 1.6 * s, CFrame.new(c - V3(0, 0.6 * s, 0)), light)
		blob(m, "Curl", V3(0.9, 0.9, 0.5) * s, CFrame.new(c + V3(0, 0.4 * s, 0)), light)
	end
	blob(m, "Soil", V3(3.4, 0.6, 3.0) * s, CFrame.new(pos + V3(0, 0.2, 0)), C(90, 150, 70))
	return m
end

-- «слоновьи уши»: огромные листья на стеблях — с центральной жилкой,
-- боковыми прожилками, светлой кромкой; у подножия клубень и росток
local function bigLeaf(parent, pos, s, rng)
	local m = model(parent, "BigLeaf")
	for i = 1, rng:NextInteger(2, 4) do
		local a = rng:NextNumber(0, math.pi * 2)
		local h = rng:NextNumber(4, 7) * s
		local c = pos + V3(math.cos(a) * 1.2, 0, math.sin(a) * 1.2)
		cyl(m, "Stem", 0.6 * s, h, CFrame.new(c + V3(0, h / 2 - 0.2, 0)) * CFrame.Angles(0, -a, rad(-22)), C(70, 150, 60))
		local tip = c + V3(math.cos(a) * math.sin(rad(22)) * h, math.cos(rad(22)) * h - 0.2, math.sin(a) * math.sin(rad(22)) * h)
		local col = pick(rng, { C(46, 140, 56), C(64, 164, 66) })
		local lf = CFrame.new(tip + V3(math.cos(a) * 2.5 * s, 0, math.sin(a) * 2.5 * s)) * CFrame.Angles(0, -a, rad(-18))
		blob(m, "Leaf", V3(7 * s, 0.6 * s, 5 * s), lf, col)
		blob(m, "LeafEdge", V3(7.3 * s, 0.4 * s, 5.3 * s), lf * CFrame.new(0, -0.12 * s, 0), col:Lerp(C(255, 255, 255), 0.25))
		box(m, "Midrib", V3(6.2 * s, 0.2 * s, 0.35 * s), lf * CFrame.new(0, 0.3 * s, 0), C(150, 210, 120))
		for k = -1, 1 do
			for e = -1, 1, 2 do
				box(m, "Vein", V3(1.8 * s, 0.18 * s, 0.22 * s), lf * CFrame.new(k * 1.6 * s + 0.5 * s, 0.28 * s, e * 1.0 * s) * CFrame.Angles(0, rad(e * 40), 0), C(130, 196, 104))
			end
		end
	end
	blob(m, "Corm", V3(2.4, 1.2, 2.2) * s, CFrame.new(pos + V3(0, 0.4, 0)), C(120, 96, 70))
	return m
end

-- лиана: цепочка комочков с шапки утёса вниз по лицу стены, чуть вбок
local function vine(parent, top, n, len, rng)
	local m = model(parent, "Vine")
	local drift = V3(rng:NextNumber(-0.25, 0.25), 0, rng:NextNumber(-0.25, 0.25))
	local segs = math.max(4, math.floor(len / 2.4))
	for i = 0, segs do
		local t = i / segs
		-- перед чанками верхних рядов (вынос до 3.8), не внутри них
		local c = top + n * (3.6 + math.sin(t * math.pi) * 0.8) + drift * (t * len) - V3(0, t * len, 0)
		local d = 1.5 - t * 0.5
		blob(m, "Vine", V3(d, 2.8, d), CFrame.new(c) * tilt(rng, 8), pick(rng, { C(58, 150, 64), C(80, 176, 80) }))
		if i % 2 == 1 then
			blob(m, "Leaf", V3(2.4, 0.5, 1.4), CFrame.new(c + n * 0.9) * CFrame.Angles(0, rng:NextNumber(0, math.pi), rad(20)), C(96, 196, 88))
		end
	end
	if rng:NextNumber() < 0.4 then
		blob(m, "Bloom", V3(1.6, 1.3, 1.6), CFrame.new(top + n * 3.8 + drift * len - V3(0, len, 0)), pick(rng, { C(255, 90, 110), C(255, 160, 60) }))
	end
	return m
end

-- Что стоит у стен и на полу в каждой теме: {функция, вес, масштаб от, до}
local function kits(theme, th)
	local K = {}
	if theme == "meadow" then
		K.wall = { { function(p, pos, rng) return tree(p, pos, rng:NextNumber(0.9, 1.4), rng, th) end, 5 }, { function(p, pos, rng) return bush(p, pos, rng:NextNumber(0.8, 1.2), rng, th, rng:NextNumber() < 0.4 and pick(rng, FLOWER) or nil) end, 4 }, { function(p, pos, rng) return rock(p, pos, 1, rng) end, 2 }, { function(p, pos, rng) return stump(p, pos, 1, rng, th) end, 1 }, { function(p, pos, rng) return mushroom(p, pos, 1, rng) end, 1 } }
		K.floor = { { function(p, pos, rng) return flowers(p, pos, 1, rng) end, 4 }, { function(p, pos, rng) return rock(p, pos, 0.8, rng) end, 2 }, { function(p, pos, rng) return bush(p, pos, 0.8, rng, th) end, 2 } }
		K.spacing, K.floorSpacing, K.floorBoth = { 14, 26 }, { 30, 52 }, true
	elseif theme == "tropics" then
		K.wall = { { function(p, pos, rng) return palm(p, pos, rng:NextNumber(0.9, 1.3), rng, th) end, 4 }, { function(p, pos, rng) return cactus(p, pos, rng:NextNumber(0.9, 1.4), rng) end, 4 }, { function(p, pos, rng) return rock(p, pos, 1.3, rng, { C(226, 150, 92), C(206, 130, 76) }) end, 3 }, { function(p, pos, rng) return blob(p, "Dune", V3(12, 3.2, 8) * rng:NextNumber(0.8, 1.3), CFrame.new(pos + V3(0, 1.0, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), C(246, 220, 156)) end, 2 } }
		K.floor = { { function(p, pos, rng) return cactus(p, pos, 0.8, rng) end, 3 }, { function(p, pos, rng) return rock(p, pos, 0.9, rng, { C(226, 150, 92), C(206, 130, 76) }) end, 3 } }
		K.spacing, K.floorSpacing, K.floorBoth = { 14, 26 }, { 30, 52 }, true
	elseif theme == "jungle" then
		K.wall = { { function(p, pos, rng) return jungleTree(p, pos, rng:NextNumber(1.0, 1.5), rng, th) end, 6 }, { function(p, pos, rng) return palm(p, pos, rng:NextNumber(1.1, 1.5), rng, th) end, 2 }, { function(p, pos, rng) return fern(p, pos, rng:NextNumber(1.0, 1.6), rng) end, 4 }, { function(p, pos, rng) return bigLeaf(p, pos, rng:NextNumber(1.0, 1.5), rng) end, 3 }, { function(p, pos, rng) return bush(p, pos, rng:NextNumber(1.0, 1.5), rng, th, rng:NextNumber() < 0.6 and pick(rng, { C(255, 90, 110), C(255, 160, 60), C(255, 220, 70) }) or nil) end, 3 }, { function(p, pos, rng) return rock(p, pos, 1.1, rng, { C(110, 140, 100), C(90, 118, 84) }) end, 1 } }
		K.floor = { { function(p, pos, rng) return fern(p, pos, rng:NextNumber(0.8, 1.2), rng) end, 4 }, { function(p, pos, rng) return bigLeaf(p, pos, 0.9, rng) end, 2 }, { function(p, pos, rng) return flowers(p, pos, 1.2, rng, { C(255, 90, 110), C(255, 160, 60), C(255, 220, 70), C(200, 90, 230) }) end, 3 }, { function(p, pos, rng) return mushroom(p, pos, 1.2, rng) end, 1 }, { function(p, pos, rng) return stump(p, pos, 1.2, rng, th) end, 1 } }
		K.spacing = { 11, 20 }
		K.floorSpacing = { 28, 48 }
		K.floorBoth = true
		K.vines = true
	elseif theme == "ocean" then
		K.wall = { { function(p, pos, rng) return coral(p, pos, rng:NextNumber(1.0, 1.8), rng) end, 5 }, { function(p, pos, rng) return seaweed(p, pos, rng:NextNumber(1.0, 1.5), rng) end, 4 }, { function(p, pos, rng) return rock(p, pos, 1.2, rng, { C(152, 172, 204), C(132, 152, 188) }) end, 3 } }
		K.floor = { { function(p, pos, rng) return starfish(p, pos, 1, rng) end, 3 }, { function(p, pos, rng) return coral(p, pos, 0.8, rng) end, 2 }, { function(p, pos, rng) return rock(p, pos, 0.8, rng, { C(152, 172, 204) }) end, 2 } }
		-- стены океана (владелец: «что-то на стены для локации с океаном»)
		K.onWall = { { wallCoral, 4 }, { barnaclePatch, 3 }, { wallStarfish, 3 } }
		K.hanging = { { kelpStrands, 1 } }
		K.spacing, K.floorSpacing, K.floorBoth = { 13, 24 }, { 28, 50 }, true
	elseif theme == "sakura" then
		K.wall = { { function(p, pos, rng) return tree(p, pos, rng:NextNumber(0.9, 1.4), rng, th) end, 5 }, { function(p, pos, rng) return lantern(p, pos, rng:NextNumber(0.9, 1.2), rng) end, 2 }, { function(p, pos, rng) return bamboo(p, pos, rng:NextNumber(0.9, 1.3), rng) end, 3 }, { function(p, pos, rng) return rock(p, pos, 1.2, rng, { C(190, 186, 190), C(160, 156, 164) }) end, 2 } }
		K.floor = { { function(p, pos, rng) return flowers(p, pos, 1, rng, { C(250, 175, 205), C(255, 200, 222), WHITE }) end, 3 }, { function(p, pos, rng) return rock(p, pos, 0.9, rng, { C(190, 186, 190), C(160, 156, 164) }) end, 2 }, { function(p, pos, rng) return dryGarden(p, pos, rng:NextNumber(0.9, 1.3), rng) end, 5 } }
		K.spacing, K.floorSpacing, K.floorBoth = { 14, 26 }, { 32, 56 }, true
	elseif theme == "mushroom" then
		local SPORE = { C(120, 240, 220), C(255, 150, 220), C(180, 255, 150) }
		K.wall = { { function(p, pos, rng) return bigMushroom(p, pos, rng:NextNumber(0.9, 1.4), rng) end, 5 }, { function(p, pos, rng) return mushroom(p, pos, rng:NextNumber(1.2, 1.8), rng, true) end, 3 }, { function(p, pos, rng) return bush(p, pos, 1.0, rng, { leaf = { C(90, 160, 120), C(120, 180, 140) }, trunk = th.trunk }) end, 2 }, { function(p, pos, rng) return stump(p, pos, 1.3, rng, { trunk = C(120, 90, 100) }) end, 2 }, { function(p, pos, rng) return logFungi(p, pos, rng:NextNumber(0.9, 1.3), rng) end, 3 }, { function(p, pos, rng) return fairyRing(p, pos, rng:NextNumber(0.8, 1.1), rng) end, 2 }, { function(p, pos, rng) return glowPuddle(p, pos, 1, rng, C(110, 230, 210)) end, 2 }, { function(p, pos, rng) return mushroomHouse(p, pos, rng:NextNumber(0.9, 1.3), rng) end, 2 }, { function(p, pos, rng) return bigMushroom(p, pos, rng:NextNumber(1.8, 2.4), rng) end, 1 } }
		K.floor = { { function(p, pos, rng) return mushroom(p, pos, rng:NextNumber(0.8, 1.2), rng, rng:NextNumber() < 0.5) end, 5 }, { function(p, pos, rng) return bigMushroom(p, pos, rng:NextNumber(0.8, 1.2), rng) end, 2 }, { function(p, pos, rng) return logFungi(p, pos, 0.9, rng) end, 2 }, { function(p, pos, rng) return rock(p, pos, 0.8, rng, { C(120, 96, 130) }) end, 1 }, { function(p, pos, rng) return fairyRing(p, pos, rng:NextNumber(0.7, 1.0), rng) end, 2 }, { function(p, pos, rng) return sporePuffs(p, pos, 1, rng, SPORE) end, 2 }, { function(p, pos, rng) return glowPuddle(p, pos, 0.8, rng, C(110, 230, 210)) end, 1 } }
		K.onWall = { { function(p, q, n, a, b, rng) return shelfFungus(p, q, n, a, b, rng, MUSH) end, 5 }, { wallMushrooms, 4 }, { function(p, q, n, a, b, rng) return sporePatch(p, q, n, a, b, rng, SPORE) end, 3 } }
		K.hanging = { { function(p, q, n, o, rng) return mossBeard(p, q, n, o, rng, { C(90, 160, 120), C(70, 130, 110) }) end, 1 } }
		K.spacing, K.floorSpacing, K.floorBoth = { 11, 20 }, { 21, 36 }, true
	elseif theme == "crystal" then
		local RK = { C(112, 122, 164), C(96, 104, 146) }
		K.wall = { { function(p, pos, rng) return crystals(p, pos, rng:NextNumber(1.0, 1.8), rng) end, 6 }, { function(p, pos, rng) return rock(p, pos, 1.3, rng, RK) end, 3 }, { function(p, pos, rng) return geode(p, pos, rng:NextNumber(0.9, 1.3), rng, CRYS, RK[1]) end, 3 }, { function(p, pos, rng) return glowPuddle(p, pos, 1, rng, C(120, 200, 255)) end, 2 }, { function(p, pos, rng) return crystals(p, pos, rng:NextNumber(2.4, 3.2), rng) end, 2 }, { function(p, pos, rng) return geode(p, pos, rng:NextNumber(1.8, 2.4), rng, CRYS, RK[1]) end, 1 } }
		K.floor = { { function(p, pos, rng) return crystals(p, pos, rng:NextNumber(0.7, 1.1), rng) end, 4 }, { function(p, pos, rng) return crystals(p, pos, rng:NextNumber(1.4, 2.0), rng) end, 3 }, { function(p, pos, rng) return glowPuddle(p, pos, 0.8, rng, C(120, 200, 255)) end, 1 }, { function(p, pos, rng) return rock(p, pos, 0.9, rng, RK) end, 2 }, { function(p, pos, rng) return geode(p, pos, 0.8, rng, CRYS, RK[2]) end, 2 }, { function(p, pos, rng) return glowPuddle(p, pos, 0.7, rng, C(120, 200, 255)) end, 1 } }
		K.onWall = { { function(p, q, n, a, b, rng) return wallCrystals(p, q, n, a, b, rng, CRYS) end, 5 }, { function(p, q, n, a, b, rng) return geodePocket(p, q, n, a, b, rng, CRYS, RK[2]) end, 4 } }
		K.hanging = { { function(p, q, n, o, rng) return stalactites(p, q, n, o, rng, CRYS) end, 1 } }
		K.spacing, K.floorSpacing, K.floorBoth = { 11, 20 }, { 28, 48 }, true
	elseif theme == "volcano" then
		K.wall = { { function(p, pos, rng) return rock(p, pos, 1.5, rng, { C(80, 72, 76), C(64, 58, 62) }) end, 3 }, { function(p, pos, rng) return deadTree(p, pos, rng:NextNumber(0.9, 1.3), rng, th) end, 3 }, { function(p, pos, rng) return lavaPool(p, pos, rng:NextNumber(5, 8), rng:NextNumber(4, 6), rng) end, 3 }, { function(p, pos, rng) return basaltColumns(p, pos, rng:NextNumber(0.9, 1.4), rng) end, 4 }, { function(p, pos, rng) return ventCone(p, pos, rng:NextNumber(0.9, 1.3), rng) end, 2 }, { function(p, pos, rng) return obsidianMonolith(p, pos, rng:NextNumber(0.9, 1.3), rng) end, 2 }, { function(p, pos, rng) return ventCone(p, pos, rng:NextNumber(1.8, 2.4), rng) end, 1 } }
		K.floor = { { function(p, pos, rng) return rock(p, pos, 0.9, rng, { C(80, 72, 76) }) end, 3 }, { function(p, pos, rng) return obsidianMonolith(p, pos, 0.7, rng) end, 1 }, { function(p, pos, rng) return ventCone(p, pos, 0.8, rng) end, 1 }, { function(p, pos, rng) return lavaPool(p, pos, rng:NextNumber(3, 5), rng:NextNumber(2.5, 4), rng) end, 2 }, { function(p, pos, rng) return ball(p, "Ember", rng:NextNumber(0.8, 1.4), CFrame.new(pos + V3(0, 0.5, 0)), C(255, 130, 50), { Material = NE }) end, 2 }, { function(p, pos, rng) return basaltColumns(p, pos, 0.8, rng) end, 2 } }
		K.onWall = { { lavaPocket, 4 }, { emberVent, 3 }, { wallSpikes, 3 } }
		K.hanging = { { function(p, q, n, o, rng) return stalactites(p, q, n, o, rng, { C(34, 30, 38), C(48, 42, 50) }, true) end, 1 } }
		K.spacing, K.floorSpacing, K.floorBoth = { 11, 20 }, { 21, 36 }, true
	elseif theme == "cosmos" then
		local RK = { C(72, 62, 112), C(58, 50, 94) }
		K.wall = { { function(p, pos, rng) return crystals(p, pos, rng:NextNumber(1.0, 1.6), rng) end, 3 }, { function(p, pos, rng) return rock(p, pos, 1.4, rng, RK) end, 3 }, { function(p, pos, rng) return planet(p, pos, rng:NextNumber(0.9, 1.4), rng) end, 2 }, { function(p, pos, rng) return beacon(p, pos, rng:NextNumber(0.9, 1.3), rng) end, 3 }, { function(p, pos, rng) return moonRock(p, pos, rng:NextNumber(0.9, 1.3), rng) end, 3 }, { function(p, pos, rng) return crashedUfo(p, pos, rng:NextNumber(0.9, 1.3), rng) end, 1 }, { function(p, pos, rng) return planet(p, pos, rng:NextNumber(1.8, 2.4), rng) end, 1 } }
		K.floor = { { function(p, pos, rng) return crater(p, pos, rng:NextNumber(4, 7), rng) end, 3 }, { function(p, pos, rng) return beacon(p, pos, 0.8, rng) end, 1 }, { function(p, pos, rng) return crashedUfo(p, pos, 0.7, rng) end, 1 }, { function(p, pos, rng) return crystals(p, pos, 0.6, rng) end, 2 }, { function(p, pos, rng) return rock(p, pos, 0.8, rng, RK) end, 2 }, { function(p, pos, rng) return moonRock(p, pos, 0.8, rng) end, 2 } }
		K.onWall = { { nebulaPatch, 4 }, { orbitBracket, 3 }, { antenna, 2 }, { meteorite, 3 } }
		K.hanging = { { function(p, q, n, o, rng) return stalactites(p, q, n, o, rng, { C(160, 120, 255), C(90, 200, 230) }) end, 1 } }
		K.spacing, K.floorSpacing, K.floorBoth = { 11, 20 }, { 21, 36 }, true
		K.wallStep = { 14, 25 }
	elseif theme == "sky" then
		-- стена неба самая высокая и широкая — всё у неё в полтора раза крупнее
		K.wall = { { function(p, pos, rng) return tree(p, pos, rng:NextNumber(1.3, 1.9), rng, th) end, 2 }, { function(p, pos, rng) return cloud(p, pos, rng:NextNumber(1.4, 2.2), rng) end, 3 }, { function(p, pos, rng) return goldFlowers(p, pos, 1.6, rng) end, 2 }, { function(p, pos, rng) return rock(p, pos, 1.5, rng, { C(230, 226, 222), C(210, 214, 230) }) end, 1 }, { function(p, pos, rng) return windmill(p, pos, rng:NextNumber(1.4, 1.9), rng) end, 2 }, { function(p, pos, rng) return cloudIsle(p, pos, rng:NextNumber(1.3, 1.8), rng) end, 3 }, { function(p, pos, rng) return skyGate(p, pos, rng:NextNumber(1.2, 1.6), rng) end, 2 }, { function(p, pos, rng) return cloudIsle(p, pos, rng:NextNumber(2.2, 2.8), rng) end, 1 } }
		K.floor = { { function(p, pos, rng) return goldFlowers(p, pos, 1.3, rng) end, 4 }, { function(p, pos, rng) return cloud(p, pos, 1.0, rng) end, 2 }, { function(p, pos, rng) return cloudIsle(p, pos, 1.1, rng) end, 2 }, { function(p, pos, rng) return windmill(p, pos, 1.2, rng) end, 1 } }
		K.onWall = { { wallClouds, 4 }, { lanternBracket, 3 }, { birdhouse, 2 }, { sunRelief, 2 } }
		K.hanging = { { function(p, q, n, _, rng) return skyVine(p, q, n, rng:NextNumber(8, 18), rng) end, 1 } }
		K.spacing, K.floorSpacing, K.floorBoth = { 12, 22 }, { 28, 48 }, true
	end
	local caps = {
		meadow = function(p, pos, rng) return tree(p, pos, rng:NextNumber(0.9, 1.3), rng, th) end,
		tropics = function(p, pos, rng) return palm(p, pos, rng:NextNumber(0.9, 1.2), rng, th) end,
		jungle = function(p, pos, rng) return jungleTree(p, pos, rng:NextNumber(0.9, 1.3), rng, th) end,
		ocean = function(p, pos, rng) return coral(p, pos, rng:NextNumber(1.2, 1.8), rng) end,
		sakura = function(p, pos, rng) return tree(p, pos, rng:NextNumber(0.9, 1.3), rng, th) end,
		mushroom = function(p, pos, rng) return bigMushroom(p, pos, rng:NextNumber(0.8, 1.2), rng) end,
		crystal = function(p, pos, rng) return crystals(p, pos, rng:NextNumber(1.2, 1.8), rng) end,
		volcano = function(p, pos, rng) return deadTree(p, pos, rng:NextNumber(0.9, 1.3), rng, th) end,
		cosmos = function(p, pos, rng) return crystals(p, pos, rng:NextNumber(1.0, 1.6), rng) end,
		sky = function(p, pos, rng) return tree(p, pos, rng:NextNumber(0.9, 1.3), rng, th) end,
	}
	K.cap = caps[theme]
	return K
end

local function weighted(rng, list)
	local total = 0
	for _, e in ipairs(list) do total += e[2] end
	local r = rng:NextNumber(0, total)
	for _, e in ipairs(list) do
		r -= e[2]
		if r <= 0 then return e[1] end
	end
	return list[#list][1]
end

----------------------------------------------------------------
-- Стены: пролёты и утёсы
----------------------------------------------------------------
local function wallBodies(z0, z1)
	local out = {}
	for _, p in ipairs(MAP.Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Size.Y >= 20 then
			local za, zb = p.Position.Z - p.Size.Z / 2, p.Position.Z + p.Size.Z / 2
			-- торец карты стоит сразу за z1 — берётся тоже
			if zb > z0 + 0.5 and za < z1 + 1 then
				table.insert(out, p)
			end
		end
	end
	return out
end

-- Пролёты: тела вдоль Z сгруппированы по стороне и грани, соседние с одной
-- гранью сливаются; поперечные (уступы, торцы) — отдельно
local function runs(bodies, z0, z1)
	local list, cross = {}, {}
	for _, p in ipairs(bodies) do
		if p.Size.Z > p.Size.X then
			local side = p.Position.X > 0 and 1 or -1
			local face = p.Position.X - side * p.Size.X / 2
			table.insert(list, { side = side, face = face, za = math.max(p.Position.Z - p.Size.Z / 2, z0), zb = math.min(p.Position.Z + p.Size.Z / 2, z1), part = p })
		else
			table.insert(cross, p)
		end
	end
	table.sort(list, function(a, b)
		if a.side ~= b.side then return a.side < b.side end
		return a.za < b.za
	end)
	local merged = {}
	for _, r in ipairs(list) do
		local last = merged[#merged]
		if last and last.side == r.side and math.abs(last.face - r.face) < 0.15 and r.za <= last.zb + 0.6 then
			last.zb = math.max(last.zb, r.zb)
		else
			table.insert(merged, { side = r.side, face = r.face, za = r.za, zb = r.zb })
		end
	end
	for _, r in ipairs(merged) do
		r.a, r.b, r.n = V3(r.face, 0, r.za), V3(r.face, 0, r.zb), V3(-r.side, 0, 0)
	end
	-- широкие поперечные тела (торец карты) — пролёт вдоль X, лицом к базе
	local wide, narrow = {}, {}
	local entrance = {}
	for _, p in ipairs(cross) do
		local face = p.Position.Z - p.Size.Z / 2
		if face < z0 + 1 then
			-- передняя стена базы: лицом в базу её одевает build-cartoon-base,
			-- а её ТЫЛ между проёмом и гранью коридора (коридор шире проёма
			-- с 21 сентября 2026) — короткий пролёт лицом в коридор
			if p.Size.X > 30 then
				local sign = p.Position.X > 0 and 1 or -1
				local inner = p.Position.X - sign * p.Size.X / 2
				local back = p.Position.Z + p.Size.Z / 2
				table.insert(entrance, { sign = sign, inner = inner, back = back })
			end
		elseif p.Size.X > 30 then
			table.insert(wide, { a = V3(p.Position.X - p.Size.X / 2, 0, face), b = V3(p.Position.X + p.Size.X / 2, 0, face), n = V3(0, 0, -1), side = 0 })
		else
			table.insert(narrow, p)
		end
	end
	-- тыл передней стены: от проёма до грани первого пролёта той же стороны
	for _, e in ipairs(entrance) do
		local face
		for _, r in ipairs(merged) do
			if r.side == e.sign and r.za <= z0 + 1 then face = r.face end
		end
		if face and math.abs(face) > math.abs(e.inner) + 4 then
			table.insert(wide, { a = V3(e.inner, 0, e.back), b = V3(face, 0, e.back), n = V3(0, 0, 1), side = 0, noTrees = true })
		end
	end
	return merged, narrow, wide
end

-- run = { a, b, n }: от a к b вдоль стены, n — внутрь коридора
local function cliffRun(parent, run, rng, th, capH, treeFn)
	local a, b, n = run.a, run.b, run.n
	local len = (b - a).Magnitude
	-- обрезок тела на границе локаций короче 3 — шапка-крошка и чанк-крошка
	-- в плоскостях соседей; пропускается, соседний пролёт его накрывает
	if len < 3 then return nil end
	local m = model(parent, "Cliff")
	local u = (b - a).Unit
	local alongX = math.abs(u.X) > 0.5
	local IN = 4.5
	-- чанк чуть повёрнут и чуть выше/ниже соседа: швы не в одну линию,
	-- грани не в одной плоскости (владелец: «чтобы не было 90 градусов»)
	local function place(s, out, y, l, h, color)
		local depth = out + IN
		local c = a + u * s + n * ((out - IN) / 2)
		local size = alongX and V3(l, h, depth) or V3(depth, h, l)
		-- поворот только вокруг вертикали и малый, по высоте ±0.25, ряды со швом
		-- 1.0 вместо нахлёста: чанки не заходят друг в друга (владелец
		-- по базе: «чтобы фигуры не налазили друг на друга»)
		local jitter = CFrame.Angles(0, rad(rng:NextNumber(-1.2, 1.2)), 0)
		return bevel(m, "Chunk", size, CFrame.new(c.X, y + rng:NextNumber(-0.25, 0.25), c.Z) * jitter, color)
	end
	local H = WALL_H
	local rows = {
		{ y0 = -1.5, y1 = H * 0.36 - 0.5, outs = { 3.0, 4.6, 3.8, 5.2 }, lmin = 14, lmax = 28, gap = 1.4, start = 0 },
		{ y0 = H * 0.36 + 0.5, y1 = H * 0.69 - 0.5, outs = { 1.8, 3.2, 2.4, 3.8 }, lmin = 12, lmax = 26, gap = 1.4, start = rng:NextNumber(7, 13) },
		{ y0 = H * 0.69 + 0.5, y1 = H + 0.3, outs = { 1.0, 2.2, 1.6, 2.8 }, lmin = 10, lmax = 24, gap = 1.4, start = rng:NextNumber(3, 9) },
	}
	for _, row in ipairs(rows) do
		local s = math.min(row.start, math.max(0, len - 4))
		local lastOut
		if s > row.gap + 3 then
			local l0 = s - row.gap
			lastOut = pick(rng, row.outs)
			place(l0 / 2, lastOut, (row.y0 + row.y1) / 2, l0, row.y1 - row.y0, pick(rng, th.cliff))
		end
		while s < len - 2 do
			local l = math.min(rng:NextNumber(row.lmin, row.lmax), len - s)
			if l < 3 then break end
			local out = pick(rng, row.outs)
			if out == lastOut then out = pick(rng, row.outs) end
			lastOut = out
			place(s + l / 2, out, (row.y0 + row.y1) / 2, l, row.y1 - row.y0, pick(rng, th.cliff))
			s = s + l + row.gap
		end
	end
	-- шапка: 3.6 внутрь от лица (верхний ряд выступает до 2.8 — при 2.6
	-- кромка шапки была в одной плоскости с гранью чанка и мерцала),
	-- 1.0 наружу за тыл (стена 6.4) — ширина 11
	-- вдоль стены шапка на 0.5 короче пролёта с каждого конца: торец шапки
	-- и торец последнего чанка (или шапка соседней локации) в одной плоскости
	-- мерцали бы полоской на каждой границе локаций
	-- соседние пролёты уступов смыкаются навесами шапок; толщины 3.0 / 3.3 / 3.6
	-- давали общий низ на 35.6 (мерцание с любого ракурса снизу-сбоку), поэтому
	-- 3.3 на 0.5 выше, 3.6 (торец, тыл передней стены) на 1.0 ниже: ни низ,
	-- ни верх соседних шапок не совпадают ближе 0.4
	local lift = 0
	if capH > 3.15 and capH < 3.45 then lift = 0.5 elseif capH >= 3.45 then lift = -1.0 end
	local capC = (a + b) / 2 - n * 1.9
	bevel(m, "Cap", alongX and V3(math.max(len - 1.0, 1), capH, 11) or V3(11, capH, math.max(len - 1.0, 1)), CFrame.new(capC.X, H + capH / 2 - 0.4 + lift, capC.Z), th.cap)
	-- деревья темы на шапке
	if treeFn and len > 40 then
		local ts = rng:NextNumber(14, 40)
		while ts < len - 14 do
			local c = a + u * ts - n * 1.5
			treeFn(m, V3(c.X, H + capH - 0.6, c.Z), rng)
			local cs = th.capStep or { 70, 120 }
			ts = ts + rng:NextNumber(cs[1], cs[2])
		end
	end
	return m
end

----------------------------------------------------------------
-- Дорожка по осевой линии камней
----------------------------------------------------------------
local function pathLine(z0, z1)
	local buckets = {}
	for _, p in ipairs(MAP.Path:GetChildren()) do
		if p:IsA("BasePart") and p.Position.Z >= z0 and p.Position.Z < z1 then
			local k = math.floor((p.Position.Z - z0) / 14)
			local b = buckets[k] or { x = 0, n = 0, z = 0 }
			b.x += p.Position.X
			b.z += p.Position.Z
			b.n += 1
			buckets[k] = b
		end
	end
	local pts = {}
	local keys = {}
	for k in pairs(buckets) do table.insert(keys, k) end
	table.sort(keys)
	for _, k in ipairs(keys) do
		local b = buckets[k]
		table.insert(pts, V3(b.x / b.n, 0, b.z / b.n))
	end
	-- сгладить: среднее с соседями
	local sm = {}
	for i, p in ipairs(pts) do
		local prev, nxt = pts[math.max(1, i - 1)], pts[math.min(#pts, i + 1)]
		sm[i] = V3((prev.X + p.X * 2 + nxt.X) / 4, 0, p.Z)
	end
	if #sm >= 1 then
		sm[1] = V3(sm[1].X, 0, z0)
		sm[#sm] = V3(sm[#sm].X, 0, z1)
	end
	return sm
end

-- lift: у чётных локаций дорожка на 0.12 выше (27 сентября 2026; владелец
-- по кадрам: «стык дорожек багается — каша»). На шве плита одной локации
-- и узел следующей лежали в одной плоскости (0.40 и 0.41) и мерцали двумя
-- цветами; теперь одна плита чисто перекрывает другую, узла на шве нет.
local function buildPath(parent, pts, th, lift)
	lift = lift or 0
	local m = model(parent, "Path")
	m:SetAttribute("Lift", lift)
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local d = b - a
		local len = d.Magnitude
		local mid = (a + b) / 2
		-- плита 0.7 в высоту: выше порога «плоское не помеха» (0.6)
		-- в Zones.clutterAt — норы на дорожку не ложатся
		local cf = CFrame.lookAt(mid, b) * CFrame.new(0, 0.05 + lift, 0)
		local p = bevel(m, "Slab", V3(PATH_W, 0.7, len + 1.0), cf, th.path, { CanCollide = true })
		p.CanQuery = true
		if i > 1 then
			local j = cyl(m, "Joint", PATH_W + 1.2, 0.7, CFrame.new(a.X, 0.06 + lift, a.Z), th.path, { CanCollide = true })
			j.CanQuery = true
		end
	end
	return m
end

----------------------------------------------------------------
-- Локация
----------------------------------------------------------------
local function zoneFolder(z)
	return MAP.Scenery:FindFirstChild(z.id .. "_" .. z.theme)
end

local function buildZone(z, rng, report)
	local th = THEMES[z.theme]
	local z0, z1 = z.z0, z.z1
	local folder = zoneFolder(z)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = z.id .. "_" .. z.theme
		folder.Parent = MAP.Scenery
	end
	local removed = 0
	-- 1. старое убранство
	for _, c in ipairs(folder:GetChildren()) do
		if c.Name ~= "overhead" then
			for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then removed += 1 end end
			c:Destroy()
		end
	end
	local over = folder:FindFirstChild("overhead")
	if over then
		for _, d in ipairs(over:GetDescendants()) do
			if d:IsA("BasePart") and d.Material ~= NE and d.Material ~= Enum.Material.Glass and d.Material ~= Enum.Material.ForceField then
				d.Material = SP
			end
		end
	end
	local root = model(folder, "cartoon")

	-- 2. земля
	local ground = 0
	for _, p in ipairs(MAP.Ground:GetChildren()) do
		if p:IsA("BasePart") and p.Position.Z >= z0 - 0.5 and p.Position.Z < z1 + 0.5 and p.Size.X > 60 then
			p.Material = SP
			p.Color = th.ground
			local old = p:FindFirstChild("Dots")
			if old then old:Destroy() end
			local t = Instance.new("Texture")
			t.Name = "Dots"
			t.Face = Enum.NormalId.Top
			t.Texture = TEX_DOTS
			t.StudsPerTileU, t.StudsPerTileV = 9.6, 9.6
			t.Color3 = th.dots
			t.Transparency = 0.62
			t.Parent = p
			ground += 1
		end
	end

	-- 3. стены
	local bodies = wallBodies(z0, z1)
	local beams = 0
	for _, p in ipairs(MAP.Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Size.Y < 20 and p.Position.Z > z0 and p.Position.Z < z1 then
			p:Destroy()
			beams += 1
		end
	end
	for _, p in ipairs(bodies) do
		p.Material = th.neonSeam and NE or SP
		p.Color = th.seam
	end
	local rl, cross, wide = runs(bodies, z0, z1)
	local cliffs = model(root, "Cliffs")
	local capFn = kits(z.theme, th).cap
	for i, run in ipairs(rl) do
		cliffRun(cliffs, run, rng, th, 3.0 + (i % 2) * 0.3, capFn)
	end
	for i, run in ipairs(wide) do
		cliffRun(cliffs, run, rng, th, 3.6, (not run.noTrees) and capFn or nil)
	end
	-- поперечные тела (уступы, торец): угловой массив
	for _, p in ipairs(cross) do
		local d = math.max(12, math.min(22, p.Size.X * 1.6))
		local h = WALL_H + 8
		blob(cliffs, "Corner", V3(d, h, d), CFrame.new(p.Position.X, h / 2 - 1.5, p.Position.Z) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), pick(rng, th.cliff))
		blob(cliffs, "CornerTop", V3(d * 0.78, 5, d * 0.78), CFrame.new(p.Position.X, h - 1.5 + 1.2, p.Position.Z), th.cap)
	end

	-- 4. дорожка (осевая линия запоминается на папке локации: камней после
	-- первого прогона уже нет)
	local pts = pathLine(z0, z1)
	if #pts >= 2 then
		local enc = {}
		for _, q in ipairs(pts) do table.insert(enc, string.format("%.2f,%.2f", q.X, q.Z)) end
		folder:SetAttribute("PathLine", table.concat(enc, ";"))
	else
		local saved = folder:GetAttribute("PathLine")
		if saved and #saved > 0 then
			pts = {}
			for x, zz in string.gmatch(saved, "([-%d%.]+),([-%d%.]+)") do
				table.insert(pts, V3(tonumber(x), 0, tonumber(zz)))
			end
		end
	end
	local stones = 0
	for _, p in ipairs(MAP.Path:GetChildren()) do
		if p:IsA("BasePart") and p.Position.Z >= z0 and p.Position.Z < z1 then p:Destroy() stones += 1 end
	end
	local pd = MAP.Path:FindFirstChild("path_decor")
	if pd then
		for _, p in ipairs(pd:GetDescendants()) do
			if p:IsA("BasePart") and p.Position.Z >= z0 and p.Position.Z < z1 then p:Destroy() end
		end
	end
	if #pts >= 2 then buildPath(root, pts, th, (z.id % 2 == 0) and 0.12 or 0) end
	local function pathX(zz)
		for i = 1, #pts - 1 do
			if zz >= pts[i].Z and zz <= pts[i + 1].Z then
				local t = (zz - pts[i].Z) / math.max(0.01, pts[i + 1].Z - pts[i].Z)
				return pts[i].X + (pts[i + 1].X - pts[i].X) * t
			end
		end
		return 0
	end
	local function faceAt(side, zz)
		local best
		for _, r in ipairs(rl) do
			if r.side == side and zz >= r.za - 1 and zz <= r.zb + 1 then best = r.face end
		end
		return best
	end

	-- 5. убранство у стен и на полу
	local K = kits(z.theme, th)
	local dec = model(root, "Decor")
	local placed = 0
	local sp = K.spacing or { 24, 46 }
	local fsp = K.floorSpacing or { 50, 90 }
	-- НИЧЕГО ДРУГ В ДРУГЕ (владелец: «детали друг в друге не лежат»): у каждой
	-- поставленной вещи след по XZ (круг по коробке), новая вещь, чей круг
	-- заходит в чужой глубже чем на 1.5, сносится и не считается
	local taken = {}
	local function claim(inst)
		if not inst then return true end
		local cf, size
		if inst:IsA("Model") then
			cf, size = inst:GetBoundingBox()
		elseif inst:IsA("BasePart") then
			cf, size = inst.CFrame, inst.Size
		else
			return true
		end
		local r = math.max(size.X, size.Z) / 2
		local c = cf.Position
		for _, t in ipairs(taken) do
			local d = (V3(c.X, 0, c.Z) - V3(t.x, 0, t.z)).Magnitude
			if d < r + t.r - 1.5 then
				inst:Destroy()
				return false
			end
		end
		table.insert(taken, { x = c.X, z = c.Z, r = r })
		return true
	end
	for _, side in ipairs({ -1, 1 }) do
		local groundZ = {}
		local zz = z0 + rng:NextNumber(10, 30)
		while zz < z1 - 12 do
			local face = faceAt(side, zz)
			if face then
				local off = rng:NextNumber(5, 16)
				local x = face - side * off
				-- не на дорожку
				if math.abs(x - pathX(zz)) > PATH_W / 2 + 8 then
					if claim(weighted(rng, K.wall)(dec, V3(x, 0, zz), rng)) then
						placed += 1
						table.insert(groundZ, zz)
					end
				end
			end
			zz = zz + rng:NextNumber(sp[1], sp[2])
		end
		-- ВЕЩИ НА СТЕНЕ (локации 6…10): в раме лица, в полосе одного ряда
		-- чанков (выносы ряда известны — вещь растёт из любого чанка ряда);
		-- нижний ряд — не над убранством у подножия (шляпка гриба в 12 студов
		-- доставала бы до полки на стене)
		if K.onWall then
			local bands = { { 5, 10, 3.0, 5.2, 3 }, { 15.5, 22, 1.8, 3.8, 3 }, { 27, 31, 1.0, 2.8, 2 } }
			local wz = z0 + rng:NextNumber(6, 16)
			while wz < z1 - 6 do
				local face = faceAt(side, wz)
				if face then
					local band = bands[rng:NextInteger(1, 3)]
					if band[5] == 2 and rng:NextNumber() < 0.35 then band = bands[2] end
					local ok = true
					if band == bands[1] then
						for _, gz in ipairs(groundZ) do
							if math.abs(gz - wz) < 8 then ok = false break end
						end
					end
					if ok then
						local y = rng:NextNumber(band[1], band[2])
						weighted(rng, K.onWall)(dec, V3(face, y, wz), V3(-side, 0, 0), band[3], band[4], rng)
						placed += 1
					end
				end
				wz = wz + rng:NextNumber(K.wallStep and K.wallStep[1] or 11, K.wallStep and K.wallStep[2] or 19)
			end
		end
		-- свисающее из-под шапки (сосульки, мох, лозы)
		if K.hanging then
			local hz = z0 + rng:NextNumber(8, 24)
			while hz < z1 - 8 do
				local face = faceAt(side, hz)
				if face then
					weighted(rng, K.hanging)(dec, V3(face, WALL_H - 0.4, hz), V3(-side, 0, 0), 2.8, rng)
					placed += 1
				end
				hz = hz + rng:NextNumber(24, 44)
			end
		end
		-- лианы с шапки по лицу стены (джунгли)
		if K.vines then
			local vz = z0 + rng:NextNumber(6, 20)
			while vz < z1 - 6 do
				local face = faceAt(side, vz)
				if face then
					vine(dec, V3(face, WALL_H + 2.2, vz), V3(-side, 0, 0), rng:NextNumber(9, 22), rng)
				end
				vz = vz + rng:NextNumber(14, 30)
			end
		end
	end
	-- пол: редко, низкое, не ближе 14 к дорожке и 20 к стене
	local zz = z0 + rng:NextNumber(20, 60)
	while zz < z1 - 20 do
		-- у широких локаций (6…10) — по обе стороны на каждом шаге (владелец:
		-- «очень пусто»), у остальных — одна случайная сторона
		local sides = K.floorBoth and { -1, 1 } or { (rng:NextNumber() < 0.5) and -1 or 1 }
		for _, side in ipairs(sides) do
			local face = faceAt(side, zz)
			if face then
				local half = math.abs(face)
				local x = side * rng:NextNumber(PATH_W / 2 + 14, math.max(PATH_W / 2 + 16, half - 20))
				if math.abs(x - pathX(zz)) > PATH_W / 2 + 12 then
					if claim(weighted(rng, K.floor)(dec, V3(x, 0, zz), rng)) then
						placed += 1
					end
				end
			end
		end
		zz = zz + rng:NextNumber(fsp[1], fsp[2])
	end

	-- 6. океан: вода СТУПЕНЯМИ и мост
	if z.theme == "ocean" then
		local sea = MAP.Scenery:FindFirstChild("Sea")
		if sea then
			-- МОРЕ — ОДНО ТЕЛО, МЕЛКОВОДЬЕ ЦВЕТОМ (22 сентября 2026; владелец:
			-- «вода не стыкуется друг с другом»). Прежняя версия резала море
			-- на ступени: у каждой своя плита, своя ПРОЗРАЧНОСТЬ (0.35 − i·0.02)
			-- и перехлёст по Z в 0.4 — на каждом стыке две прозрачности
			-- складывались в чёткую полосу, а ширина бралась от ПРОШЛОЙ плиты
			-- (±121 при стене на 108): на глубине вода уезжала в стену,
			-- у берега не доставала до неё на два десятка студов.
			--
			-- Теперь: одна плита воды во всю длину и во всю ширину коридора
			-- (стыковаться нечему), под ней тёмное дно, а мелководье у торцов
			-- рисуется СТОПКОЙ СВЕТЛЫХ ПОЛОС ПО ПОВЕРХНОСТИ — тот же приём,
			-- что у кругов на песке: четыре полосы разной длины, каждая
			-- на пару сотых выше предыдущей (иначе z-fighting), и к берегу
			-- вода светлеет ступенями, а не обрывается.
			local TOP, BOT = 3.5, 0.35
			local SH, STEPS = 150, 4
			-- ширина — ПО СТЕНАМ, а не по прошлой воде: коридор внутри
			-- океана расширяется уступами, поэтому берётся самая широкая
			-- грань плюс запас, лишнее прячется в теле стены
			local face = 0
			for _, p in ipairs(MAP.Walls:GetChildren()) do
				if p:IsA("BasePart") and p.Size.Y >= 30 and p.Size.Z > p.Size.X then
					local pz0, pz1 = p.Position.Z - p.Size.Z / 2, p.Position.Z + p.Size.Z / 2
					if pz1 > z.z0 and pz0 < z.z1 then
						face = math.max(face, math.abs(p.Position.X) - p.Size.X / 2)
					end
				end
			end
			local half = (face > 0) and (face + 6) or 120
			for _, d in ipairs(sea:GetChildren()) do
				if d:IsA("BasePart") and (d.Name == "Water" or d.Name == "WaterDeep"
					or d.Name == "Foam" or d.Name == "WetSand" or d.Name == "Shoal") then
					d:Destroy()
				end
			end
			local function water(name, cf, size, col, alpha)
				local pt = Instance.new("Part")
				pt.Name = name
				pt.Size = size
				pt.CFrame = cf
				pt.Anchored = true
				pt.CanCollide = false
				pt.CanQuery = false
				pt.CanTouch = false
				pt.CastShadow = false
				pt.Material = SP
				pt.Color = col
				pt.Transparency = alpha
				pt.Parent = sea
				return pt
			end
			local len = z.z1 - z.z0
			local mid = (z.z0 + z.z1) / 2
			-- дно и одно тело воды на всю локацию
			water("WaterDeep", CFrame.new(0, BOT / 2, mid),
				V3(half * 2, BOT, math.max(len - SH * 1.4, 40)), C(46, 132, 206), 0.1)
			water("Water", CFrame.new(0, (TOP + BOT) / 2, mid),
				V3(half * 2, TOP - BOT, len), C(80, 186, 238), 0.35)
			for side = -1, 1, 2 do
				local edge = (side < 0) and z.z0 or z.z1
				for i = 1, STEPS do
					-- полоса i тянется от берега внутрь: чем ближе к берегу,
					-- тем больше полос друг на друге и тем светлее вода
					local lenI = SH * (STEPS - i + 1) / STEPS
					local c = C(80, 186, 238):Lerp(C(168, 230, 246), (i / STEPS) * 0.8)
					water("Shoal", CFrame.new(0, TOP + 0.02 * i, edge - side * lenI / 2),
						V3(half * 2, 0.12, lenI), c, 0.72)
					-- пена по кромке полосы прячет ступень цвета
					water("Foam", CFrame.new(0, TOP + 0.02 * i + 0.04, edge - side * lenI),
						V3(half * 2, 0.16, 1.8), WHITE, 0.55)
				end
				-- пенная кромка у самого берега и мокрый песок
				water("Foam", CFrame.new(0, TOP + 0.12, edge - side * 3),
					V3(half * 2, 0.2, 6), WHITE, 0.3)
				water("WetSand", CFrame.new(0, 0.35, edge - side * 12),
					V3(half * 2, 0.7, 24), C(214, 196, 156), 0)
			end
			for _, d in ipairs(sea:GetDescendants()) do
				if d:IsA("BasePart") then
					if d.Name == "Water" or d.Name == "WaterDeep" then
						d.Material = SP
						d.Color = d.Name == "Water" and C(80, 186, 238) or C(56, 150, 220)
					elseif d.Name == "Foam" then
						d.Material = SP
						d.Color = WHITE
					elseif d.Name == "WetSand" then
						d.Material = SP
						d.Color = C(214, 196, 156)
					elseif d.Material ~= NE and d.Material ~= Enum.Material.Glass then
						d.Material = SP
					end
				end
			end
		end
	end

	local n = 0
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	table.insert(report, string.format("%d %s: снесено %d (+%d камней, %d брусьев), земля %d, пролётов %d, убранства %d, новых деталей %d",
		z.id, z.theme, removed, stones, beams, ground, #rl, placed, n))
end

-- Задник за стенами (Map.Backdrop: острова, шары, горы; overhead/far
-- космоса и неба) — снести: владелец, 21 сентября 2026: «убери бэкграунд»
function T.clearBackdrop()
	local n = 0
	local bd = MAP:FindFirstChild("Backdrop")
	if bd then
		for _, d in ipairs(bd:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
		bd:Destroy()
	end
	for _, f in ipairs(MAP.Scenery:GetChildren()) do
		local over = f:FindFirstChild("overhead")
		local far = over and over:FindFirstChild("far")
		if far then
			for _, d in ipairs(far:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
			far:Destroy()
		end
	end
	return "задник снесён: " .. n .. " деталей"
end

function T.build(ids)
	local rng = Random.new(31)
	local want = {}
	if ids then for _, i in ipairs(ids) do want[i] = true end end
	CHS:SetWaypoint("cartoon zones: before")
	local report = {}
	for _, z in ipairs(Config.zones) do
		if not ids or want[z.id] then
			buildZone(z, rng, report)
		end
	end
	CHS:SetWaypoint("cartoon zones: after")
	return table.concat(report, "\n")
end

-- ШВЫ ДОРОЖКИ (27 сентября 2026; владелец: «дорожки на территории с семечками
-- не соединяются — должны состыковываться друг с другом»). Осевая каждой
-- локации снималась со своих камней, и на границе конец одной и начало
-- следующей стояли на разных X: 2–19 студов, на шве космос/небо 43.
-- T.seams(): на каждом шве общий X = среднее двух концов, точки обеих
-- осевых в SEAM_R студах от шва плавно (smoothstep) сводятся к нему,
-- PathLine переписывается, дорожка локации строится заново (только модель
-- Path, убранство не трогается), декор, на который наехала новая дорожка,
-- сносится. Шов с океаном не трогается: мост лежит по концам джунглей
-- и сакуры. Вход с базы сводится к X 0 — середине проёма.
local SEAM_R = 110
local function readLine(folder)
	local pts = {}
	local saved = folder and folder:GetAttribute("PathLine")
	if saved then
		for x, zz in string.gmatch(saved, "([-%d%.]+),([-%d%.]+)") do
			table.insert(pts, V3(tonumber(x), 0, tonumber(zz)))
		end
	end
	return pts
end
local function bend(pts, zSeam, dx)
	for i, q in ipairs(pts) do
		local d = math.abs(q.Z - zSeam)
		if d < SEAM_R then
			local t = 1 - d / SEAM_R
			t = t * t * (3 - 2 * t)
			pts[i] = V3(q.X + dx * t, 0, q.Z)
		end
	end
end
function T.seams()
	CHS:SetWaypoint("path seams: before")
	local lines, folders = {}, {}
	for _, z in ipairs(Config.zones) do
		folders[z.id] = zoneFolder(z)
		lines[z.id] = readLine(folders[z.id])
	end
	local report = {}
	-- вход с базы — к середине проёма
	local first = lines[Config.zones[1].id]
	if #first > 0 then
		local dx = 0 - first[1].X
		bend(first, first[1].Z, dx)
		table.insert(report, string.format("вход: %.1f", dx))
	end
	for k = 1, #Config.zones - 1 do
		local a, b = Config.zones[k], Config.zones[k + 1]
		local la, lb = lines[a.id], lines[b.id]
		if a.theme ~= "ocean" and b.theme ~= "ocean" and #la > 0 and #lb > 0 then
			local ea, sb = la[#la], lb[1]
			local mid = (ea.X + sb.X) / 2
			bend(la, ea.Z, mid - ea.X)
			bend(lb, sb.Z, mid - sb.X)
			table.insert(report, string.format("%s|%s: %.1f → %.1f", a.theme, b.theme, ea.X - sb.X, 0))
		end
	end
	local swept = 0
	for _, z in ipairs(Config.zones) do
		local f, pts = folders[z.id], lines[z.id]
		local root = f and f:FindFirstChild("cartoon")
		if root and #pts >= 2 then
			local enc = {}
			for _, q in ipairs(pts) do table.insert(enc, string.format("%.2f,%.2f", q.X, q.Z)) end
			f:SetAttribute("PathLine", table.concat(enc, ";"))
			local old = root:FindFirstChild("Path")
			if old then old:Destroy() end
			local m = buildPath(root, pts, THEMES[z.theme], (z.id % 2 == 0) and 0.12 or 0)
			-- декор, на который наехала дорожка
			local decor = root:FindFirstChild("Decor")
			if decor then
				local op = OverlapParams.new()
				op.FilterType = Enum.RaycastFilterType.Include
				op.FilterDescendantsInstances = { decor }
				for _, slab in ipairs(m:GetChildren()) do
					if slab:IsA("BasePart") then
						for _, hit in ipairs(workspace:GetPartBoundsInBox(slab.CFrame + V3(0, 3, 0), slab.Size + V3(0, 6, 0), op)) do
							local top = hit
							while top.Parent and top.Parent ~= decor do top = top.Parent end
							if top.Parent == decor then top:Destroy() swept += 1 end
						end
					end
				end
			end
		end
	end
	CHS:SetWaypoint("path seams: after")
	table.insert(report, "декора снесено с дорожки: " .. swept)
	return table.concat(report, "\n")
end

function T.clear(ids)
	local want = {}
	if ids then for _, i in ipairs(ids) do want[i] = true end end
	for _, z in ipairs(Config.zones) do
		if not ids or want[z.id] then
			local f = zoneFolder(z)
			local c = f and f:FindFirstChild("cartoon")
			if c then c:Destroy() end
		end
	end
	return "ok"
end

return T
