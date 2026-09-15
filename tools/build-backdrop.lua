--!nocheck
-- ЗАДНИК ЗА ЛОКАЦИЯМИ (сентябрь 2026). Владелец: «бэкграунд за локациями —
-- сферы и облака очень голые, надо больше дизайна, но не слишком много,
-- чтобы не напрягало сервер».
--
-- ЧТО БЫЛО. Карта висит в небе; вокруг — парящие острова (Backdrop.Near /
-- Far, «Isle»), 43 глыбы «гор» (Backdrop.Mountains) и облака. Острова,
-- глыбы и облака были собраны из Part с Shape = Ball и неравными
-- сторонами — а Ball всегда рисует ШАР по наименьшей стороне (правило
-- из NOTES.md), поэтому остров 82×23×63 рендерился шариком в 23 студа,
-- глыба 448×468×560 — шаром в 448: те самые «сферы». Первый шаг —
-- 542 таких детали переведены в эллипсоиды (Block + SpecialMesh Sphere).
--
-- ЧТО ВИДНО ИЗ КОРИДОРА. Стена 45 в сотне студов от середины: луч
-- взгляда через её кромку идёт вверх с наклоном ≈0.45, и на расстоянии
-- X видно только то, что выше 5 + 0.45·X. Горы на |x| 2400 нужно было бы
-- поднять за километр — их не видел никто. Поэтому всё новое либо
-- ВЫСОКО (парящие острова на y 180–300 при |x| 250–420, порог там 120–190),
-- либо ОГРОМНО (горы на |x| ≈ 1150 высотой 520–860 при пороге ≈ 520).
--
-- ЧТО СТРОИТ (всё Anchored, CanCollide/CanQuery/CanTouch = false):
--   Backdrop.Mountains — ГОРЫ СНЯТЫ. Цепи пирамид-гор (CornerWedgePart ×4
--     на пирамиду, 960 деталей размером в сотни студов) владелец
--     посмотрел и убрал: «горы очень лагают, оставь острова». Строитель
--     `mountains()` оставлен в файле, но не зовётся; старые 43 глыбы
--     из этой папки тоже удалены — из коридора их всё равно не было видно.
--   Backdrop.Sky — по локациям, над стенами: воздушные шары над лугом
--     и базой, остров с пирамидой и пальмами над пустыней, храм в кронах
--     над джунглями, дирижабль и маяк над океаном, пагода и розовые
--     деревья над сакурой, гигантские светящиеся грибы, парящие
--     кристаллы, остров-вулкан с кратером, лавой и дымом.
--   Backdrop.Birds — стайки птиц (две пластины углом), над джунглями
--     цветные попугаи.
-- Итого ~360 деталей неба и птиц, 3 лампы, 1 эмиттер.
--
-- ЗАПУСК: вставить в консоль (Edit) целиком; откат Ctrl+Z (два waypoint).
local CHS = game:GetService("ChangeHistoryService")
local map = workspace.Map
local bd = map.Backdrop
local rng = Random.new(20260915)

local BLOCK, BALL, CYL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local PLASTIC, NEON, GLASS, GRASS, WOOD, SAND = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Grass, Enum.Material.Wood, Enum.Material.Sand
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local UP = CFrame.Angles(0, 0, math.rad(90))   -- цилиндр стоймя

local function raw(parent, p, size, cf, color, mat)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or PLASTIC
	p.Parent = parent
	return p
end
local function part(parent, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Shape = shape
	if shape == BALL and (size.X ~= size.Y or size.Y ~= size.Z) then
		p.Shape = BLOCK
		local mesh = Instance.new("SpecialMesh"); mesh.MeshType = Enum.MeshType.Sphere; mesh.Parent = p
	end
	return raw(parent, p, size, cf, color, mat)
end
local function corner(parent, size, cf, color, mat)
	return raw(parent, Instance.new("CornerWedgePart"), size, cf, color, mat)
end
local function wedge(parent, size, cf, color, mat)
	return raw(parent, Instance.new("WedgePart"), size, cf, color, mat)
end
-- пирамида: четыре CornerWedgePart по квадрантам, низ основания в cf
local function pyramid(parent, w, h, cf, color, mat)
	for k = 0, 3 do
		local rot = CFrame.Angles(0, k * math.pi / 2, 0)
		corner(parent, Vector3.new(w / 2, h, w / 2), cf * rot * CFrame.new(-w / 4, h / 2, w / 4), color, mat)
	end
end
local function model(parent, name)
	local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m
end
local total = 0
local function count(m) for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then total += 1 end end end

----------------------------------------------------------------
-- горы
----------------------------------------------------------------
local MTN = { C(116, 132, 168), C(134, 150, 186), C(150, 166, 200) }
local SNOW = C(236, 242, 250)
local function mountain(parent, x, z, w, h, tone)
	local m = model(parent, "Mountain")
	local yaw = rng:NextNumber(0, math.pi)
	local base = CFrame.new(x, -220, z) * CFrame.Angles(0, yaw, 0)
	pyramid(m, w, h, base, tone)
	pyramid(m, w * 0.3, h * 0.3, base * CFrame.new(0, h * 0.7, 0), SNOW)
	local w2, h2 = w * rng:NextNumber(0.55, 0.75), h * rng:NextNumber(0.5, 0.7)
	local side = base * CFrame.new(w * rng:NextNumber(0.3, 0.45) * (rng:NextNumber() < 0.5 and 1 or -1), 0, w * rng:NextNumber(-0.25, 0.25)) * CFrame.Angles(0, rng:NextNumber(0, 1), 0)
	pyramid(m, w2, h2, side, tone)
	pyramid(m, w2 * 0.28, h2 * 0.28, side * CFrame.new(0, h2 * 0.72, 0), SNOW)
	return m
end
local function mountains()
	local folder = bd:FindFirstChild("Mountains")
	if folder then folder:ClearAllChildren() else folder = Instance.new("Folder"); folder.Name = "Mountains"; folder.Parent = bd end
	for side = -1, 1, 2 do
		local z = -300
		while z < 6400 do
			local far = rng:NextNumber() < 0.4
			local x = side * (far and rng:NextNumber(1350, 1550) or rng:NextNumber(1050, 1250))
			local h = far and rng:NextNumber(700, 900) or rng:NextNumber(520, 720)
			mountain(folder, x, z + rng:NextNumber(-60, 60), h * rng:NextNumber(0.75, 1.0), h, far and MTN[3] or MTN[rng:NextInteger(1, 2)])
			z += rng:NextNumber(230, 300)
		end
	end
	-- дальний торец за вулканом
	local x = -1300
	while x <= 1300 do
		local h = rng:NextNumber(600, 880)
		mountain(folder, x + rng:NextNumber(-40, 40), rng:NextNumber(6500, 6800), h * rng:NextNumber(0.75, 1.0), h, MTN[rng:NextInteger(1, 3)])
		x += rng:NextNumber(260, 320)
	end
	count(folder)
end

----------------------------------------------------------------
-- кирпичики неба
----------------------------------------------------------------
local ROCK, ROCK2 = C(112, 88, 70), C(96, 74, 58)
local function isle(parent, x, y, z, r, grass)
	local m = model(parent, "SkyIsle")
	part(m, BALL, Vector3.new(r * 2, r * 1.1, r * 1.8), CFrame.new(x, y, z), ROCK)
	part(m, BALL, Vector3.new(r * 1.15, r * 1.5, r * 1.05), CFrame.new(x + r * 0.05, y - r * 0.7, z - r * 0.05), ROCK2)
	part(m, BALL, Vector3.new(r * 0.6, r * 0.9, r * 0.55), CFrame.new(x - r * 0.35, y - r * 0.9, z + r * 0.3), ROCK2)
	part(m, BALL, Vector3.new(r * 2.1, r * 0.5, r * 1.9), CFrame.new(x, y + r * 0.45, z), grass or C(70, 140, 82), GRASS)
	-- пара валунов на кромке
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		part(m, BALL, Vector3.new(r * 0.25, r * 0.18, r * 0.22), CFrame.new(x + math.cos(a) * r * 0.8, y + r * 0.62, z + math.sin(a) * r * 0.7), C(140, 132, 128))
	end
	return m, y + r * 0.62
end
local function tree(m, x, y, z, h, crown, crown2)
	part(m, CYL, Vector3.new(h * 0.55, h * 0.16, h * 0.16), CFrame.new(x, y + h * 0.27, z) * UP, C(96, 72, 54), WOOD)
	part(m, BALL, Vector3.new(h * 0.9, h * 0.7, h * 0.9), CFrame.new(x, y + h * 0.72, z), crown, GRASS)
	part(m, BALL, Vector3.new(h * 0.6, h * 0.5, h * 0.6), CFrame.new(x + h * 0.15, y + h * 0.98, z - h * 0.1), crown2 or crown, GRASS)
end
local function balloon(parent, x, y, z, a, b)
	local m = model(parent, "Balloon")
	part(m, BALL, Vector3.new(24, 30, 24), CFrame.new(x, y, z), a)
	part(m, CYL, Vector3.new(6, 24.6, 24.6), CFrame.new(x, y, z) * UP, b)
	part(m, CYL, Vector3.new(3, 19, 19), CFrame.new(x, y + 12, z) * UP, b)
	part(m, BALL, Vector3.new(9, 6, 9), CFrame.new(x, y - 16, z), C(120, 90, 60))
	part(m, BLOCK, Vector3.new(6, 5, 6), CFrame.new(x, y - 26, z), C(150, 108, 66), WOOD)
	for i = 0, 3 do
		local sx, sz = (i % 2 == 0) and 2.4 or -2.4, (i < 2) and 2.4 or -2.4
		part(m, CYL, Vector3.new(9, 0.4, 0.4), CFrame.new(x + sx * 0.8, y - 19.5, z + sz * 0.8) * UP, C(80, 60, 40))
	end
	return m
end
local function palm(m, x, y, z, h)
	part(m, CYL, Vector3.new(h, h * 0.12, h * 0.12), CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.rad(80)), C(150, 110, 70), WOOD)
	for i = 0, 5 do
		local a = i * math.pi / 3
		part(m, BALL, Vector3.new(h * 0.7, h * 0.08, h * 0.22),
			CFrame.new(x + h * 0.08, y + h * 0.98, z) * CFrame.Angles(0, a, 0) * CFrame.new(h * 0.3, 0, 0) * CFrame.Angles(0, 0, math.rad(-20)), C(74, 160, 70), GRASS)
	end
end
local function birds(parent, cx, cy, cz, n, color)
	local m = model(parent, "Flock")
	for i = 1, n do
		local x, y, z = cx + rng:NextNumber(-30, 30), cy + rng:NextNumber(-8, 8), cz + rng:NextNumber(-30, 30)
		local yaw = rng:NextNumber(0, math.pi * 2)
		local cf = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
		for s = -1, 1, 2 do
			part(m, BLOCK, Vector3.new(3.2, 0.25, 0.9), cf * CFrame.new(s * 1.5, 0, 0) * CFrame.Angles(0, 0, s * math.rad(28)), color or C(28, 28, 34))
		end
	end
	return m
end

----------------------------------------------------------------
-- небо по локациям
----------------------------------------------------------------
local function sky()
	local old = bd:FindFirstChild("Sky"); if old then old:Destroy() end
	local sk = Instance.new("Folder"); sk.Name = "Sky"; sk.Parent = bd
	local oldB = bd:FindFirstChild("Birds"); if oldB then oldB:Destroy() end
	local bf = Instance.new("Folder"); bf.Name = "Birds"; bf.Parent = bd

	-- база и луг: воздушные шары
	balloon(sk, 380, 235, 320, C(232, 70, 70), C(250, 236, 200))
	balloon(sk, -400, 260, 560, C(60, 150, 236), C(250, 236, 200))
	balloon(sk, 290, 225, 790, C(250, 196, 50), C(232, 70, 70))
	balloon(sk, -270, 265, 1040, C(96, 200, 96), C(250, 236, 200))
	do
		local m, top = isle(sk, -340, 185, 900, 34)
		tree(m, -352, top, 892, 22, C(70, 150, 76))
		tree(m, -330, top, 912, 18, C(92, 172, 80))
		tree(m, -322, top, 884, 14, C(70, 150, 76))
	end
	birds(bf, 200, 150, 850, 5)
	-- пустыня: пирамида и пальмы
	do
		local m, top = isle(sk, 350, 200, 1300, 40, C(222, 196, 140))
		pyramid(m, 34, 30, CFrame.new(352, top - 1, 1304) * CFrame.Angles(0, 0.4, 0), C(214, 182, 118), SAND)
		palm(m, 322, top, 1284, 20)
		palm(m, 380, top, 1322, 16)
	end
	balloon(sk, -310, 250, 1200, C(250, 150, 50), C(250, 236, 200))
	birds(bf, -220, 140, 1420, 4)
	-- джунгли: храм в кронах
	do
		local m, top = isle(sk, -360, 205, 1750, 44, C(56, 128, 66))
		local ws = { 34, 26, 18, 10 }
		for i, w in ipairs(ws) do
			part(m, BLOCK, Vector3.new(w, 7, w), CFrame.new(-358, top + 3.5 + (i - 1) * 7, 1748), C(150, 140, 120), Enum.Material.Slate)
		end
		part(m, BLOCK, Vector3.new(6, 6, 6), CFrame.new(-358, top + 31, 1748), C(240, 196, 60), NEON)
		tree(m, -392, top, 1738, 22, C(46, 120, 60), C(60, 140, 66))
		tree(m, -330, top, 1770, 24, C(46, 120, 60), C(60, 140, 66))
		tree(m, -378, top, 1782, 16, C(60, 140, 66))
		tree(m, -338, top, 1722, 18, C(46, 120, 60))
	end
	do
		local m, top = isle(sk, 330, 240, 1900, 30, C(56, 128, 66))
		tree(m, 322, top, 1894, 24, C(46, 120, 60), C(60, 140, 66))
		tree(m, 344, top, 1912, 18, C(60, 140, 66))
	end
	birds(bf, 240, 165, 1650, 5, C(232, 60, 60))
	birds(bf, -200, 150, 1900, 4, C(60, 150, 236))
	-- океан: дирижабль и маяк
	do
		local m = model(sk, "Airship")
		local cf = CFrame.new(300, 265, 2250) * CFrame.Angles(0, math.rad(25), 0)
		part(m, BALL, Vector3.new(64, 20, 20), cf, C(196, 60, 60))
		part(m, BALL, Vector3.new(40, 21, 21), cf * CFrame.new(-6, 0, 0), C(236, 220, 190))
		part(m, BLOCK, Vector3.new(22, 6, 8), cf * CFrame.new(-2, -14, 0), C(120, 86, 56), WOOD)
		part(m, BLOCK, Vector3.new(4, 4, 8), cf * CFrame.new(2, -10.5, 0), C(90, 64, 42), WOOD)
		wedge(m, Vector3.new(2, 10, 12), cf * CFrame.new(-30, 6, 0) * CFrame.Angles(0, math.rad(90), 0), C(196, 60, 60))
		wedge(m, Vector3.new(12, 10, 2), cf * CFrame.new(-30, 0, 0) * CFrame.Angles(math.rad(90), 0, 0), C(196, 60, 60))
	end
	do
		local m, top = isle(sk, -340, 190, 2400, 26, C(84, 150, 92))
		part(m, CYL, Vector3.new(26, 8, 8), CFrame.new(-340, top + 13, 2400) * UP, C(240, 240, 244))
		part(m, CYL, Vector3.new(6, 8.4, 8.4), CFrame.new(-340, top + 9, 2400) * UP, C(220, 60, 60))
		part(m, CYL, Vector3.new(6, 8.4, 8.4), CFrame.new(-340, top + 19, 2400) * UP, C(220, 60, 60))
		local lamp = part(m, BLOCK, Vector3.new(6, 4, 6), CFrame.new(-340, top + 28, 2400), C(255, 240, 160), NEON)
		local l = Instance.new("PointLight"); l.Range = 40; l.Brightness = 1.2; l.Color = C(255, 240, 160); l.Parent = lamp
		pyramid(m, 9, 6, CFrame.new(-340, top + 30, 2400), C(200, 50, 50))
	end
	birds(bf, 160, 150, 2150, 6)
	-- сакура: пагода и розовые деревья
	do
		local m, top = isle(sk, 350, 210, 2850, 40, C(120, 168, 96))
		local y = top
		for i, w in ipairs({ 30, 24, 18 }) do
			part(m, BLOCK, Vector3.new(w * 0.55, 9, w * 0.55), CFrame.new(352, y + 4.5, 2852), C(200, 60, 60))
			pyramid(m, w, 7, CFrame.new(352, y + 8, 2852) * CFrame.Angles(0, 0.2, 0), C(58, 60, 76))
			y += 13
		end
		part(m, CYL, Vector3.new(7, 1.4, 1.4), CFrame.new(352, y + 4, 2852) * UP, C(240, 196, 60))
		tree(m, 318, top, 2836, 20, C(246, 168, 200), C(250, 190, 215))
		tree(m, 380, top, 2878, 17, C(246, 168, 200), C(250, 190, 215))
		tree(m, 330, top, 2884, 14, C(250, 190, 215))
	end
	do
		local m, top = isle(sk, -320, 250, 3000, 28, C(120, 168, 96))
		tree(m, -330, top, 2992, 22, C(246, 168, 200), C(250, 190, 215))
		tree(m, -306, top, 3012, 16, C(250, 190, 215))
	end
	balloon(sk, -260, 300, 2650, C(246, 150, 190), C(250, 236, 200))
	birds(bf, 200, 160, 2950, 5)
	-- грибы: гигантские светящиеся грибы
	local function bigMushroom(m, x, y, z, h, cap, spots)
		local d = h * 0.32
		part(m, CYL, Vector3.new(h, d, d), CFrame.new(x, y + h / 2, z) * UP, C(236, 226, 206))
		part(m, BALL, Vector3.new(d * 3.2, d * 1.4, d * 3.2), CFrame.new(x, y + h + d * 0.2, z), cap)
		part(m, CYL, Vector3.new(0.8, d * 3.0, d * 3.0), CFrame.new(x, y + h - 0.2, z) * UP, spots, NEON)
		for i = 1, 4 do
			local a = i * 1.57 + 0.5
			part(m, BALL, Vector3.new(d * 0.7, d * 0.35, d * 0.7), CFrame.new(x + math.cos(a) * d * 1.1, y + h + d * 0.75, z + math.sin(a) * d * 1.1), spots)
		end
	end
	do
		local m, top = isle(sk, -340, 200, 3500, 40, C(96, 84, 130))
		bigMushroom(m, -352, top, 3492, 26, C(214, 70, 70), C(250, 240, 220))
		bigMushroom(m, -318, top, 3520, 18, C(150, 90, 220), C(200, 240, 255))
	end
	do
		local m, top = isle(sk, 330, 230, 3700, 34, C(96, 84, 130))
		bigMushroom(m, 332, top, 3700, 32, C(80, 190, 220), C(210, 255, 240))
	end
	birds(bf, -180, 150, 3300, 4)
	-- кристаллы: парящие осколки
	local function shard(m, x, y, z, h, yaw, pitch, color, mat)
		part(m, BLOCK, Vector3.new(h * 0.22, h, h * 0.22), CFrame.new(x, y, z) * CFrame.Angles(pitch, yaw, 0) * CFrame.Angles(0, math.rad(45), 0), color, mat)
	end
	do
		local m = model(sk, "Crystals")
		for i = 1, 8 do
			local a = i * 0.785
			local r = rng:NextNumber(10, 34)
			shard(m, -320 + math.cos(a) * r, 230 + rng:NextNumber(-22, 22), 4200 + math.sin(a) * r, rng:NextNumber(22, 46), rng:NextNumber(0, 3), rng:NextNumber(-0.35, 0.35),
				(i % 3 == 0) and C(200, 120, 255) or C(120, 220, 255), (i % 2 == 0) and NEON or GLASS)
		end
		shard(m, -320, 232, 4200, 60, 0.3, 0, C(150, 230, 255), NEON)
	end
	do
		local m, top = isle(sk, 340, 190, 4400, 36, C(150, 170, 210))
		for i = 1, 6 do
			local a = i * 1.05
			shard(m, 340 + math.cos(a) * 14, top + 12, 4400 + math.sin(a) * 12, rng:NextNumber(18, 34), a, rng:NextNumber(-0.3, 0.3),
				(i % 2 == 0) and C(200, 120, 255) or C(120, 220, 255), (i % 3 == 0) and NEON or GLASS)
		end
	end
	birds(bf, 220, 160, 4050, 5)
	-- вулкан: остров с кратером, лавой и дымом
	do
		local m, top = isle(sk, 350, 200, 5100, 56, C(80, 70, 66))
		local base = CFrame.new(352, top - 2, 5102) * CFrame.Angles(0, 0.5, 0)
		pyramid(m, 92, 78, base, C(56, 50, 52))
		local crater = part(m, CYL, Vector3.new(3, 26, 26), base * CFrame.new(0, 78, 0) * UP, C(255, 120, 30), NEON)
		local l = Instance.new("PointLight"); l.Range = 60; l.Brightness = 1.4; l.Color = C(255, 120, 30); l.Parent = crater
		for i = 0, 2 do
			local a = i * 2.1 + 0.3
			part(m, BLOCK, Vector3.new(4, 1.2, 40), base * CFrame.new(0, 66, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, -14, 26) * CFrame.Angles(math.rad(-48), 0, 0), C(255, 100, 20), NEON)
		end
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(C(90, 84, 84), C(150, 146, 146))
		smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 12), NumberSequenceKeypoint.new(1, 40) })
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		smoke.Lifetime = NumberRange.new(6, 9)
		smoke.Rate = 3
		smoke.Speed = NumberRange.new(6, 10)
		smoke.SpreadAngle = Vector2.new(15, 15)
		smoke.Acceleration = Vector3.new(0, 1.5, 0)
		smoke.Parent = crater
	end
	do
		local m, top = isle(sk, -340, 225, 4850, 30, C(80, 70, 66))
		for i = 1, 5 do
			local a = i * 1.25
			shard(m, -340 + math.cos(a) * 12, top + 9, 4850 + math.sin(a) * 10, rng:NextNumber(14, 26), a, rng:NextNumber(-0.3, 0.3), C(36, 34, 44), PLASTIC)
		end
		local ember = part(m, CYL, Vector3.new(1, 22, 22), CFrame.new(-340, top + 0.4, 4850) * UP, C(255, 110, 20), NEON)
		local l = Instance.new("PointLight"); l.Range = 40; l.Brightness = 1.0; l.Color = C(255, 110, 20); l.Parent = ember
	end
	birds(bf, -200, 170, 5250, 4)
	count(sk); count(bf)
end

----------------------------------------------------------------
-- острова не круглые
----------------------------------------------------------------
-- Владелец (сентябрь 2026): «острова слишком круглые, всё на локациях
-- кругло — сделать фигуристее». К каждому острову (Near, Far, Sky)
-- прирастают угловатые скальные глыбы (повёрнутые блоки, Slate) снизу и по
-- кромке, пара клиньев-утёсов и плоские травяные плиты поверх купола,
-- ломающие эллипс. Считается от коробки острова, поэтому одинаково
-- работает и на старых, и на новых.
local ROCKS = { C(104, 82, 64), C(92, 72, 56), C(118, 94, 74) }
local function roughen(isle, n)
	local cf, size = isle:GetBoundingBox()
	local r = math.max(size.X, size.Z) / 2
	local top = cf.Position.Y + size.Y * 0.25
	local grass
	for _, d in ipairs(isle:GetDescendants()) do
		if d:IsA("BasePart") and d.Material == GRASS and (not grass or d.Size.X > grass.Size.X) then grass = d end
	end
	local gcol = grass and grass.Color or C(70, 140, 82)
	local gtop = grass and (grass.Position.Y + grass.Size.Y / 2) or top
	for i = 1, n do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = r * rng:NextNumber(0.55, 0.95)
		local s = r * rng:NextNumber(0.25, 0.5)
		part(isle, BLOCK, Vector3.new(s, s * rng:NextNumber(0.6, 1.3), s * rng:NextNumber(0.6, 1.2)),
			CFrame.new(cf.Position.X + math.cos(a) * d, cf.Position.Y - size.Y * rng:NextNumber(0.05, 0.35), cf.Position.Z + math.sin(a) * d)
				* CFrame.Angles(rng:NextNumber(-0.6, 0.6), a, rng:NextNumber(-0.5, 0.5)), ROCKS[rng:NextInteger(1, #ROCKS)], Enum.Material.Slate)
	end
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		wedge(isle, Vector3.new(r * 0.5, r * 0.35, r * 0.4),
			CFrame.new(cf.Position.X + math.cos(a) * r * 0.75, top - size.Y * 0.05, cf.Position.Z + math.sin(a) * r * 0.75) * CFrame.Angles(0, -a + math.pi / 2, 0),
			ROCKS[rng:NextInteger(1, #ROCKS)], Enum.Material.Slate)
	end
	for i = 1, 2 do
		local a = rng:NextNumber(0, math.pi * 2)
		local w = r * rng:NextNumber(0.5, 0.9)
		part(isle, BLOCK, Vector3.new(w, r * 0.06 + 0.4, w * rng:NextNumber(0.5, 0.8)),
			CFrame.new(cf.Position.X + math.cos(a) * r * 0.35, gtop - 0.1, cf.Position.Z + math.sin(a) * r * 0.35) * CFrame.Angles(0, a, 0), gcol, GRASS)
	end
end
local function roughenAll()
	local n = 0
	for _, folderName in ipairs({ "Near", "Far", "Sky" }) do
		local f = bd:FindFirstChild(folderName)
		if f then
			for _, isle in ipairs(f:GetChildren()) do
				if isle:IsA("Model") and (isle.Name == "Isle" or isle.Name == "SkyIsle") and not isle:GetAttribute("Rough") then
					roughen(isle, folderName == "Far" and 3 or 4)
					isle:SetAttribute("Rough", true)
					n += 1
				end
			end
		end
	end
	return n
end

CHS:SetWaypoint("backdrop: before")
do local m = bd:FindFirstChild("Mountains"); if m then m:Destroy() end end   -- горы сняты, см. шапку
sky()
local rough = roughenAll()
CHS:SetWaypoint("backdrop: after")
return ("backdrop rebuilt: %d parts, roughened %d isles"):format(total, rough)
