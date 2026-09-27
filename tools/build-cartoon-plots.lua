--!nocheck
-- МУЛЬТЯШНЫЕ ОГОРОДЫ — второй шаг переделки карты под стиль Pet Simulator
-- (21 сентября 2026; см. docs/cartoon-style.md и tools/build-cartoon-base.lua).
-- Наследник tools/build-plots.lua: те же папки и имена, на которые завязан
-- сервер (Tiers/TierK/Bed+Soil и их MinX…MaxZ, Gate/Header, Gate/Bar,
-- Gate/Mat, Gate/Field, Lock/Pad+Ring+Rim и атрибут Spot, Shield), тот же
-- размер (атрибуты Width/Depth/SoilTop огорода), но формы и палитра —
-- скруглённые меши и плоский цвет. Константы старого строителя были
-- ДО УЖАТИЯ карты ×0.8 — здесь всё умножено на Map.Scale.
--
-- Что стало: пол — скруглённая светло-лавандовая плита; грядка — три
-- яруса скруглённого коричневого грунта с деревянным ободом и перемычками
-- (SmoothPlastic, без Ground/WoodPlanks); стойки — кремовые цилиндры
-- с песчаниковой шапкой и светящимся шаром (цвет контура C.glow у всех);
-- стекло между ними осталось (оно и есть «стена», щит невидим), без
-- косых бликов; лента и лампочки по верху — как были; калитка — та же
-- перекладина (Header), лазеры (Bar), порог (Mat), поле (Field), поверх —
-- мягкая двойная крыша, фонари-шары; крыльцо — три скруглённые ступени,
-- щёчки, столбики с шарами, ящики с цветами; кнопка обороны — как была.
-- Ферма снаружи (decor-variant-2, ~900 деталей на огород) СНЕСЕНА: вместо
-- неё у каждого огорода СВОЙ набор мелочи (бочка, ящики, сено, указатель,
-- кусты, цветы, гриб, пень) — у всех шести разный, без зеркала.
--
-- Запуск: копия одним файлом в src/shared/CartoonPlotsTool.luau, загрузчик
-- по Source из песочницы MCP (см. build-cartoon-base.lua), T.build() —
-- все шесть, T.build(3) — один; waypoint до/после. Файл удалить после.

local SS = game:GetService("ServerStorage")
local CHS = game:GetService("ChangeHistoryService")
local V3 = Vector3.new
local C = Color3.fromRGB
local rad = math.rad

local MAP = workspace:WaitForChild("Map")
local Plots = MAP.Plots
local K = MAP:GetAttribute("Scale") or 0.8

local PAL = {
	floor = C(206, 212, 240),
	floorD = C(176, 182, 214),
	soil = C(118, 76, 44),
	bedWall = C(88, 56, 34),
	rim = C(178, 122, 70),
	divider = C(200, 146, 88),
	post = C(238, 232, 218),
	cap = C(216, 176, 124),
	glow = C(96, 205, 255),
	glass = C(200, 232, 248),
	iron = C(72, 78, 104),
	bar = C(255, 56, 52),
	mat = C(255, 84, 24),
	stone = C(226, 214, 190),
	stoneD = C(196, 182, 156),
	wood = C(190, 134, 82),
	woodD = C(146, 98, 62),
	leaf = { C(84, 196, 60), C(112, 222, 84) },
	hay = C(240, 206, 110),
	crate = C(214, 166, 104),
	rock = { C(150, 160, 196), C(128, 138, 178) },
}
local FLOWER = { C(255, 118, 168), C(255, 220, 84), C(250, 250, 250), C(150, 190, 255), C(255, 150, 80) }
local SP, GL, NE = Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Neon

local FLOOR_TOP = 2 * K
local GLASS_H = 24 * K
local GLASS_TOP = FLOOR_TOP + GLASS_H
local POST_H = 26 * K
local END_WALK, SIDE_WALK = 10 * K, 7 * K
local NOTCH_R = 12 * K

local T = {}

----------------------------------------------------------------
-- Кирпичики
----------------------------------------------------------------
local function tmpl(kind)
	local f = SS:FindFirstChild("CartoonMeshes")
	local m = f and f:FindFirstChild(kind)
	if not m then
		error("ServerStorage.CartoonMeshes." .. kind .. " не найден")
	end
	return m
end

local function finish(p, parent, name, color, props)
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
	p.Material = SP
	p.Color = color
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	if p.CanCollide then
		p.CanQuery = true
	end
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

-- цилиндр стоймя: d — диаметр, h — высота
local function cyl(parent, name, d, h, cf, color, props)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = V3(h, d, d)
	p.CFrame = cf * CFrame.Angles(0, 0, rad(90))
	return finish(p, parent, name, color, props)
end

-- цилиндр лёжа вдоль мировой Z
local function cylZ(parent, name, d, len, cf, color, props)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = V3(len, d, d)
	p.CFrame = cf * CFrame.Angles(0, rad(90), 0)
	return finish(p, parent, name, color, props)
end

local function at(x, y, z)
	return CFrame.new(x, y, z)
end

local function pick(rng, list)
	return list[rng:NextInteger(1, #list)]
end

----------------------------------------------------------------
-- Мелочь снаружи
----------------------------------------------------------------
local function bush(parent, pos, s, rng, bloom)
	local m = Instance.new("Model")
	m.Name = "Bush"
	m.Parent = parent
	for i = 1, rng:NextInteger(2, 3) do
		local d = (4.2 + rng:NextNumber(0, 1.8)) * s
		local a = rng:NextNumber(0, math.pi * 2)
		local r = (i == 1) and 0 or 1.6 * s
		blob(m, "Leaf", V3(d, d * 0.75, d), CFrame.new(pos + V3(math.cos(a) * r, d * 0.75 / 2 - 0.3, math.sin(a) * r)) * CFrame.Angles(0, a, 0), pick(rng, PAL.leaf))
	end
	if bloom then
		for i = 1, 3 do
			local a = i * 2.1
			blob(m, "Bloom", V3(1.1, 0.9, 1.1), CFrame.new(pos + V3(math.cos(a) * 1.6 * s, 3.2 * s, math.sin(a) * 1.6 * s)), bloom)
		end
	end
	return m
end

local function flowers(parent, pos, s, rng)
	local m = Instance.new("Model")
	m.Name = "Flowers"
	m.Parent = parent
	local col = pick(rng, FLOWER)
	local n = rng:NextInteger(4, 6)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(0, 0.6)
		local r = rng:NextNumber(0.8, 2.2) * s
		local d = rng:NextNumber(1.1, 1.5) * s
		local c = pos + V3(math.cos(a) * r, 0, math.sin(a) * r)
		cyl(m, "Stem", 0.36 * s, 1.3 * s, CFrame.new(c + V3(0, 0.45 * s, 0)), PAL.leaf[2])
		blob(m, "Bloom", V3(d, d * 0.8, d), CFrame.new(c + V3(0, 1.2 * s, 0)), (rng:NextNumber() < 0.75) and col or pick(rng, FLOWER))
	end
	return m
end

local function barrel(parent, pos, rng)
	local m = Instance.new("Model")
	m.Name = "Barrel"
	m.Parent = parent
	local d, h = 3.6, 4.2
	cyl(m, "Body", d, h, CFrame.new(pos + V3(0, h / 2 - 0.2, 0)), PAL.wood)
	for _, y in ipairs({ 0.9, 3.1 }) do
		cyl(m, "Hoop", d + 0.3, 0.5, CFrame.new(pos + V3(0, y, 0)), PAL.iron)
	end
	cyl(m, "Lid", d * 0.86, 0.3, CFrame.new(pos + V3(0, h - 0.2 + 0.1, 0)), PAL.woodD)
	return m
end

local function crates(parent, pos, rng)
	local m = Instance.new("Model")
	m.Name = "Crates"
	m.Parent = parent
	local a = rng:NextNumber(0, 0.6)
	bevel(m, "Crate", V3(3.2, 3.2, 3.2), CFrame.new(pos + V3(0, 1.4, 0)) * CFrame.Angles(0, a, 0), PAL.crate)
	bevel(m, "Crate", V3(2.6, 2.6, 2.6), CFrame.new(pos + V3(2.4, 1.1, 1.6)) * CFrame.Angles(0, a + 0.5, 0), PAL.wood)
	if rng:NextNumber() < 0.6 then
		bevel(m, "Crate", V3(2.4, 2.4, 2.4), CFrame.new(pos + V3(0.3, 4.2, 0.2)) * CFrame.Angles(0, a + 0.3, 0), PAL.crate)
	end
	return m
end

local function hay(parent, pos, rng)
	local m = Instance.new("Model")
	m.Name = "Hay"
	m.Parent = parent
	local yaw = rng:NextNumber(0, math.pi)
	local cf = CFrame.new(pos + V3(0, 1.8, 0)) * CFrame.Angles(0, yaw, 0)
	cylZ(m, "Bale", 4.0, 5.2, cf, PAL.hay)
	cylZ(m, "Band", 4.2, 0.5, cf * CFrame.new(0, 0, -1.2), PAL.woodD)
	cylZ(m, "Band", 4.2, 0.5, cf * CFrame.new(0, 0, 1.2), PAL.woodD)
	return m
end

local function signpost(parent, pos, side, rng)
	local m = Instance.new("Model")
	m.Name = "Signpost"
	m.Parent = parent
	cyl(m, "Pole", 0.8, 6.5, CFrame.new(pos + V3(0, 3.0, 0)), PAL.woodD)
	bevel(m, "Board", V3(0.6, 2.2, 5.2), CFrame.new(pos + V3(side * 0.3, 5.2, 0)) * CFrame.Angles(0, rad(side * 8), 0), PAL.wood)
	bevel(m, "Board", V3(0.6, 1.6, 4.2), CFrame.new(pos + V3(side * 0.2, 3.2, 0.4)) * CFrame.Angles(0, rad(-side * 12), 0), PAL.crate)
	return m
end

local function stump(parent, pos, rng)
	local m = Instance.new("Model")
	m.Name = "Stump"
	m.Parent = parent
	cyl(m, "Wood", 3.2, 1.8, CFrame.new(pos + V3(0, 0.7, 0)), PAL.woodD)
	cyl(m, "Top", 2.6, 0.3, CFrame.new(pos + V3(0, 1.7, 0)), C(214, 168, 112))
	return m
end

local MUSH = { C(240, 70, 60), C(255, 170, 60), C(120, 150, 255) }
local function mushroom(parent, pos, rng)
	local m = Instance.new("Model")
	m.Name = "Mushroom"
	m.Parent = parent
	local h = 2.0
	cyl(m, "Stem", 1.0, h, CFrame.new(pos + V3(0, h / 2 - 0.2, 0)), C(246, 236, 214))
	blob(m, "Cap", V3(2.8, 1.7, 2.8), CFrame.new(pos + V3(0, h + 0.36, 0)), pick(rng, MUSH))
	for i = 1, 3 do
		local a = i * 2.1
		blob(m, "Dot", V3(0.7, 0.4, 0.7), CFrame.new(pos + V3(math.cos(a) * 0.8, h + 0.95, math.sin(a) * 0.8)), C(250, 250, 250))
	end
	return m
end

local function rock(parent, pos, rng)
	local d = 2.2 + rng:NextNumber(0, 1.6)
	return blob(parent, "Rock", V3(d, d * 0.62, d * rng:NextNumber(0.8, 1.2)), CFrame.new(pos + V3(0, d * 0.31 - 0.4, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), pick(rng, PAL.rock))
end

-- Набор мелочи у КАЖДОГО огорода свой (по Index); координаты — доли
-- от центра: dx вглубь (+ к калитке), dz вдоль аллеи; всё снаружи стекла.
-- Место велосипеда (калитка +16 наружу, +24 по Z) обходится.
local SETS = {
	[1] = { { "barrel", 1.0, -0.62 }, { "crates", 1.0, -0.46 }, { "bush", -0.2, 0.62, 1.1, true }, { "flowers", 0.3, 0.64, 1.0 }, { "mush", -0.55, -0.6 }, { "signpost", 1.06, 0.36 } },
	[2] = { { "hay", 1.0, -0.6 }, { "bush", 1.0, -0.44, 0.9 }, { "flowers", -0.4, -0.62, 1.2 }, { "stump", 0.1, -0.64 }, { "bush", -0.6, 0.62, 1.2, true }, { "rock", 0.5, 0.64 } },
	[3] = { { "crates", 1.0, -0.64 }, { "barrel", 0.62, -0.62 }, { "flowers", 1.0, -0.42, 0.9 }, { "bush", -0.2, -0.62, 1.0 }, { "mush", 0.4, 0.62 }, { "bush", -0.5, 0.64, 1.1, true }, { "signpost", 1.06, -0.36 } },
	[4] = { { "bush", 1.0, -0.6, 1.2, true }, { "flowers", 1.0, -0.44, 1.1 }, { "hay", -0.3, 0.62 }, { "stump", 0.2, 0.64 }, { "rock", -0.6, -0.62 }, { "flowers", 0.5, -0.64, 0.9 } },
	[5] = { { "barrel", 1.0, -0.62 }, { "barrel", 1.0, -0.5 }, { "bush", 0.3, 0.62, 1.0 }, { "mush", 0.6, 0.64 }, { "crates", -0.5, 0.62 }, { "flowers", -0.2, -0.64, 1.1 }, { "signpost", 1.06, 0.36 } },
	[6] = { { "hay", 1.0, -0.6 }, { "crates", 1.0, -0.45 }, { "bush", -0.6, -0.62, 1.2, true }, { "flowers", 0.1, -0.64, 1.0 }, { "rock", 0.5, 0.64 }, { "bush", -0.1, 0.62, 0.9 }, { "stump", -0.6, 0.62 } },
}

----------------------------------------------------------------
-- Огород
----------------------------------------------------------------
local function rebuild(plot, rng)
	local c = plot:GetAttribute("Center")
	local W = plot:GetAttribute("Width") or 120
	local D = plot:GetAttribute("Depth") or 72
	local s = plot:GetAttribute("Side") or 1
	local A = plot:GetAttribute("Accent") or C(250, 214, 92)
	local idx = plot:GetAttribute("Index") or 1
	local x0, x1 = c.X - W / 2, c.X + W / 2
	local z0, z1 = c.Z - D / 2, c.Z + D / 2
	local gx = c.X + s * W / 2 -- торец с калиткой смотрит в аллею
	local soilHalfZ = D / 2 - SIDE_WALK
	local soilLen = W - 2 * END_WALK
	local tierLen = soilLen / 3
	local span, zspan = W / 5, D / 3
	local soilTop = plot:GetAttribute("SoilTop") or (3.8 * K)

	for _, ch in ipairs(plot:GetChildren()) do
		if ch:IsA("BasePart") then
			ch:Destroy()
		elseif ch.Name == "Frame" or ch.Name == "Glass" or ch.Name == "Gate" or ch.Name == "Lock" or ch.Name == "Decor" then
			ch:Destroy()
		end
	end
	local fence = Instance.new("Folder") fence.Name = "Frame" fence.Parent = plot
	local glass = Instance.new("Folder") glass.Name = "Glass" glass.Parent = plot
	local gate = Instance.new("Folder") gate.Name = "Gate" gate.Parent = plot
	local decor = Instance.new("Folder") decor.Name = "Decor" decor.Parent = plot

	-- ПОЛ: скруглённая плита, утоплена на 0.2 в траву
	bevel(plot, "Floor", V3(W, FLOOR_TOP + 0.2, D), at(c.X, (FLOOR_TOP - 0.2) / 2, c.Z), PAL.floor, { CanCollide = true })

	-- ГРЯДКА: три яруса подряд, верх земли ровно на SoilTop
	local bedH, soilH = 1.2 * K, 0.9 * K
	for k = 1, 3 do
		local tier = plot.Tiers:FindFirstChild("Tier" .. k)
		if tier then
			tier:ClearAllChildren()
			local near = gx - s * (END_WALK + (k - 1) * tierLen)
			local far = gx - s * (END_WALK + k * tierLen)
			local mid = (near + far) / 2
			bevel(tier, "Bed", V3(tierLen, bedH, soilHalfZ * 2), at(mid, FLOOR_TOP + bedH / 2 - 0.05, c.Z), PAL.bedWall, { CanCollide = true })
			bevel(tier, "Soil", V3(tierLen, soilH, soilHalfZ * 2 - 0.5), at(mid, soilTop - soilH / 2, c.Z), PAL.soil, { CanCollide = true })
			if k == 3 then
				far = far + s * (NOTCH_R + 2 * K)
			end
			tier:SetAttribute("MinX", math.min(near, far))
			tier:SetAttribute("MaxX", math.max(near, far))
			tier:SetAttribute("MinZ", c.Z - soilHalfZ)
			tier:SetAttribute("MaxZ", c.Z + soilHalfZ)
		end
	end
	-- обод: два длинных, передний целый, задний из двух кусков вокруг выемки
	-- обод ТВЁРДЫЙ (27 сентября 2026; владелец: «бортики вокруг огорода —
	-- физическими, чтобы наступал, а не проваливался»); 1.8 в высоту —
	-- гуманоид перешагивает сам
	local RIM_SOLID = { CanCollide = true }
	local rimT, rimH = 2.6 * K, 2.2 * K
	local rimY = FLOOR_TOP + rimH / 2 + 0.3
	for _, side in ipairs({ -1, 1 }) do
		bevel(decor, "Rim", V3(soilLen + 2 * rimT, rimH, rimT), at(c.X, rimY, c.Z + side * (soilHalfZ + rimT / 2)), PAL.rim, RIM_SOLID)
	end
	bevel(decor, "Rim", V3(rimT, rimH, soilHalfZ * 2 + 2 * rimT), at(c.X + s * (soilLen / 2 + rimT / 2), rimY, c.Z), PAL.rim, RIM_SOLID)
	local rimLen = soilHalfZ + rimT - NOTCH_R
	for _, side in ipairs({ -1, 1 }) do
		bevel(decor, "Rim", V3(rimT, rimH, rimLen), at(c.X - s * (soilLen / 2 + rimT / 2), rimY, c.Z + side * (NOTCH_R + rimLen / 2)), PAL.rim, RIM_SOLID)
	end
	for k = 1, 2 do
		bevel(decor, "Divider", V3(2.4 * K, 0.5 * K, soilHalfZ * 2), at(gx - s * (END_WALK + k * tierLen), soilTop + 0.5 * K / 2 - 0.05, c.Z), PAL.divider)
	end

	-- СТОЙКИ: кремовый цилиндр, песчаниковая шапка, светящийся шар
	local function post(x, z, big)
		local d = (big and 3.6 or 3.0) * K
		cyl(fence, "Plinth", d + 1.4, 0.8, at(x, FLOOR_TOP + 0.4, z), PAL.stoneD, { CanCollide = true })
		cyl(fence, "Post", d, POST_H, at(x, FLOOR_TOP + POST_H / 2, z), PAL.post, { CanCollide = true })
		blob(fence, "PostCap", V3(d + 1.2, 1.6, d + 1.2), at(x, FLOOR_TOP + POST_H + 0.6, z), PAL.cap)
		-- шара-фонаря на стойке больше нет (владелец: «свет по контуру не нравится»)
	end
	for i = 0, 5 do
		post(x0 + i * span, z0)
		post(x0 + i * span, z1)
	end
	for j = 1, 2 do
		post(x0, z0 + j * zspan, math.abs(x0 - gx) < 0.01)
		post(x1, z0 + j * zspan, math.abs(x1 - gx) < 0.01)
	end

	-- СТЕКЛО между стойками (щит невидим, стекло — картинка и стена на вид)
	local function pane(size, cf)
		local p = box(glass, "Pane", size, cf, PAL.glass, { CanCollide = true, Material = GL, Transparency = 0.55 })
		p.CastShadow = false
	end
	for i = 0, 4 do
		local mx = x0 + i * span + span / 2
		for _, z in ipairs({ z0, z1 }) do
			pane(V3(span, GLASS_H, 0.56), at(mx, FLOOR_TOP + GLASS_H / 2, z))
		end
	end
	for j = 0, 2 do
		local mz = z0 + j * zspan + zspan / 2
		for _, x in ipairs({ x0, x1 }) do
			if not (math.abs(x - gx) < 0.01 and j == 1) then
				pane(V3(0.56, GLASS_H, zspan), at(x, FLOOR_TOP + GLASS_H / 2, mz))
			end
		end
	end

	-- КОНТУРА НЕТ: неоновая лента по верху стекла и лампочки на ней сняты
	-- (владелец, 21 сентября 2026: «свет по контуру базы не нравится, убери»).

	-- КАЛИТКА
	local headerY = 24.4 * K
	bevel(gate, "Header", V3(2.2 * K, 1.5 * K, zspan), at(gx, headerY, c.Z), PAL.cap)
	bevel(gate, "Sill", V3(2.2 * K, 0.9 * K, zspan), at(gx, FLOOR_TOP + 0.3, c.Z), PAL.cap)
	for i = 1, 11 do
		local t = (i - 0.5) / 11
		box(gate, "Bar", V3(0.42 * K, 20 * K, 0.42 * K), at(gx, 13.5 * K, z0 + zspan + t * zspan), PAL.bar, { Material = NE, Transparency = 0.05 })
	end
	bevel(gate, "Threshold", V3(10.4 * K, 0.4, zspan - 1.6 * K), at(gx, FLOOR_TOP + 0.1, c.Z), PAL.iron)
	box(gate, "Mat", V3(8.2 * K, 0.24 * K, zspan - 3.6 * K), at(gx, FLOOR_TOP + 0.36, c.Z), PAL.mat, { Material = NE, Transparency = 0.12 })
	bevel(gate, "Lintel", V3(2.6 * K, 0.5 * K, zspan - 1 * K), at(gx, headerY - 0.9 * K, c.Z), PAL.glow, { Material = NE })
	-- мягкая двойная крыша над перекладиной (выше ленты контура — верхи не спорят)
	bevel(gate, "Roof", V3(4.4 * K, 1.4 * K, zspan + 6 * K), at(gx, headerY + 2.2 * K, c.Z), PAL.wood)
	bevel(gate, "Roof", V3(3.2 * K, 1.2 * K, zspan + 3 * K), at(gx, headerY + 3.4 * K, c.Z), PAL.woodD)
	-- фонари-шары на кронштейнах у стоек проёма, лицом в аллею
	for _, side in ipairs({ -1, 1 }) do
		local pz = c.Z + side * zspan / 2
		local ax = gx + s * 2.4 * K
		blob(gate, "Bracket", V3(3.0 * K, 0.6 * K, 0.6 * K), at(gx + s * 1.2 * K, 13.2 * K, pz), PAL.iron)
		blob(gate, "Cup", V3(2.0 * K, 0.8 * K, 2.0 * K), at(ax, 12.6 * K, pz), PAL.iron)
		ball(gate, "Lantern", 1.7 * K, at(ax, 11.5 * K, pz), PAL.glow, { Material = NE })
	end
	-- КРЫЛЬЦО: три ступени от пола огорода к аллее
	local porchW = zspan + 4 * K
	local stepD = 3.4 * K
	for i, h in ipairs({ 1.5 * K, 1.0 * K, 0.5 * K }) do
		local px = gx + s * ((i - 0.5) * stepD)
		bevel(gate, "Step", V3(stepD + 0.2, h + 0.2, porchW), at(px, h / 2 - 0.1, c.Z), (i % 2 == 1) and PAL.stone or PAL.stoneD, { CanCollide = true })
	end
	-- щёчные стенки, столбики с шарами, ящики с цветами
	for _, side in ipairs({ -1, 1 }) do
		local wz = c.Z + side * (porchW / 2 + 0.9 * K)
		local wx = gx + s * 5.6 * K
		bevel(gate, "Wing", V3(11.2 * K, 2.8 * K, 1.8 * K), at(wx, 1.4 * K - 0.1, wz), PAL.stoneD, { CanCollide = true })
		local px = gx + s * 10.4 * K
		cyl(gate, "Pillar", 2.4 * K, 4.4 * K, at(px, 2.2 * K + 2.2 * K, wz), PAL.stone, { CanCollide = true })
		blob(gate, "PillarCap", V3(3.0 * K, 0.9 * K, 3.0 * K), at(px, 6.6 * K, wz), PAL.cap)
		ball(gate, "Lamp", 1.5 * K, at(px, 7.7 * K, wz), PAL.glow, { Material = NE })
		local bx = gx + s * 3.2 * K
		bevel(gate, "Planter", V3(4.2 * K, 1.6 * K, 2.0 * K), at(bx, 2.8 * K + 0.6, wz), PAL.wood)
		bevel(gate, "Planter", V3(3.6 * K, 0.4 * K, 1.5 * K), at(bx, 3.6 * K + 0.6, wz), PAL.soil)
		for k, dx in ipairs({ -1.2, 0, 1.2 }) do
			blob(gate, "Leaf", V3(1.5 * K, 1.0 * K, 1.5 * K), at(bx + s * dx * K, 4.1 * K + 0.6, wz), PAL.leaf[(k % 2) + 1])
			blob(gate, "Bloom", V3(0.9 * K, 0.7 * K, 0.9 * K), at(bx + s * dx * K, 4.7 * K + 0.6, wz + (k - 2) * 0.3), A)
		end
	end
	-- ПОЛЕ ЛАЗЕРОВ — невидимый триггер во весь проём
	box(gate, "Field", V3(1.2 * K, 20 * K, zspan - 1 * K), at(gx, 13.5 * K, c.Z), PAL.bar, { Transparency = 1, CanTouch = true, CanQuery = true })

	-- КНОПКА ОБОРОНЫ — выемка в грядке у задней стены
	local lock = Instance.new("Folder") lock.Name = "Lock" lock.Parent = plot
	local bx = c.X - s * W / 2
	local padTop = soilTop + 0.1
	local padAt = V3(bx + s * NOTCH_R, padTop, c.Z)
	local padCF = CFrame.new(padAt) * CFrame.Angles(0, 0, rad(90))
	bevel(lock, "Riser", V3(END_WALK, padTop - FLOOR_TOP - 0.1, 2 * NOTCH_R), at(bx + s * END_WALK / 2, (FLOOR_TOP + padTop - 0.1) / 2, c.Z), PAL.floorD, { CanCollide = true })
	box(lock, "Well", V3(0.2, 2 * NOTCH_R, 2 * NOTCH_R), padCF, PAL.floorD, { Shape = Enum.PartType.Cylinder, CanCollide = true })
	box(lock, "Rim", V3(0.14, 19.5 * K, 19.5 * K), padCF * CFrame.new(0.17, 0, 0), A, { Shape = Enum.PartType.Cylinder, Material = NE, Transparency = 0.45 })
	box(lock, "Ring", V3(0.16, 16 * K, 16 * K), padCF * CFrame.new(0.32, 0, 0), Color3.new(1, 1, 1), { Shape = Enum.PartType.Cylinder, Material = NE, Transparency = 0.7 })
	box(lock, "Pad", V3(0.2, 11.5 * K, 11.5 * K), padCF * CFrame.new(0.5, 0, 0), C(120, 124, 132), { Shape = Enum.PartType.Cylinder, Material = NE, Transparency = 0.25 })
	lock:SetAttribute("Spot", padAt)
	-- МЕСТО КНОПКИ ОФОРМЛЕНО (27 сентября 2026; владелец: «место, где надо
	-- нажимать кнопку, слишком пустое»): по бокам выемки два столбика
	-- с красными фонарями, на стене над кнопкой табличка со значком замка.
	-- Всё проходимо; стрелку над кнопкой при открытой калитке рисует клиент
	-- (GateArrow).
	do
		local deco = Instance.new("Model") deco.Name = "LockDecor" deco.Parent = lock
		local STONE, CREAM, RED, RED_D, GOLD = C(214, 206, 196), C(246, 238, 222), C(226, 56, 56), C(160, 34, 40), C(255, 206, 70)
		local L = 1.6 -- в 1.6 раза: мельче с огорода 180×108 читалось крапом
		for _, side in ipairs({ -1, 1 }) do
			local px, pz = bx + s * 4.6, c.Z + side * (NOTCH_R + 4.2)
			blob(deco, "PostBase", V3(2.8, 1.4, 2.8) * L, at(px, FLOOR_TOP + 0.5 * L, pz), STONE)
			box(deco, "PostPole", V3(8 * L, 1.1 * L, 1.1 * L), CFrame.new(px, FLOOR_TOP + 5 * L, pz) * CFrame.Angles(0, 0, rad(90)), CREAM, { Shape = Enum.PartType.Cylinder })
			bevel(deco, "Lantern", V3(2.2, 2.6, 2.2) * L, at(px, FLOOR_TOP + 10 * L, pz), RED)
			box(deco, "LanternGlow", V3(1.4, 1.8, 2.3) * L, at(px, FLOOR_TOP + 10 * L, pz), C(255, 214, 150), { Material = NE })
			box(deco, "LanternGlow", V3(2.3, 1.8, 1.4) * L, at(px, FLOOR_TOP + 10 * L, pz), C(255, 214, 150), { Material = NE })
			blob(deco, "LanternCap", V3(3.0, 1.0, 3.0) * L, at(px, FLOOR_TOP + 11.7 * L, pz), RED_D)
			blob(deco, "LanternKnob", V3(0.9, 0.9, 0.9) * L, at(px, FLOOR_TOP + 12.4 * L, pz), GOLD)
			for j = 1, 3 do
				local a = j * 2.1
				blob(deco, "Bush", V3(2.6, 2.0, 2.6), at(px + math.cos(a) * 2.6, FLOOR_TOP + 0.8, pz + math.sin(a) * 2.6), C(90, 200, 80))
			end
		end
		local plateY = padTop + 17
		bevel(deco, "LockPlate", V3(1.0, 11, 11), at(bx + s * 1.0, plateY, c.Z), CREAM)
		local inner = bevel(deco, "LockPlateIn", V3(1.1, 9, 9), at(bx + s * 1.05, plateY, c.Z), RED)
		blob(deco, "PlateKnob", V3(1.6, 1.6, 1.6), at(bx + s * 1.1, plateY + 6.2, c.Z), GOLD)
		-- значок замка на красной вставке, лицом внутрь огорода
		local gui = Instance.new("SurfaceGui")
		gui.Face = s > 0 and Enum.NormalId.Right or Enum.NormalId.Left
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = inner
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(0.66, 0.66)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Image = "rbxassetid://75201843163864"
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = gui
	end

	-- ЩИТ: собирается ЦЕЛИКОМ от W/D (26 сентября 2026: огороды ×1.5 —
	-- прежний строитель трогал только стену с калиткой, а три глухие стены
	-- и потолок жили в месте по старому размеру)
	local shield = plot:FindFirstChild("Shield")
	if not shield then
		shield = Instance.new("Folder"); shield.Name = "Shield"; shield.Parent = plot
	end
	do
		shield:ClearAllChildren()
		-- щит до 148 (22 сентября 2026: колоссальное 82, у неба ×1.28 — 105,
		-- секрет ещё ×1.3 — 136; прежние 85·K = 68 упирали его в потолок);
		-- остальные стены щита в месте подняты до той же отметки правкой места
		local top = 185 * K
		local lintel = headerY - 0.75 * K
		local function wall(size, cf)
			local p = Instance.new("Part")
			p.Name, p.Size, p.CFrame = "Part", size, cf
			p.Transparency, p.CanCollide, p.Anchored, p.CastShadow = 1, true, true, false
			p.Parent = shield
		end
		wall(V3(1, top - 2, zspan), at(gx, (top + 2) / 2, z0 + zspan / 2))
		wall(V3(1, top - 2, zspan), at(gx, (top + 2) / 2, z1 - zspan / 2))
		wall(V3(1, top - lintel, zspan), at(gx, (top + lintel) / 2, c.Z))
		local bx = c.X - s * W / 2
		wall(V3(1, top - 2, D), at(bx, (top + 2) / 2, c.Z))
		wall(V3(W, top - 2, 1), at(c.X, (top + 2) / 2, z0))
		wall(V3(W, top - 2, 1), at(c.X, (top + 2) / 2, z1))
		wall(V3(W + 1, 2, D + 1), at(c.X, top + 1, c.Z))
	end

	-- МЕЛОЧЬ СНАРУЖИ — свой набор у каждого огорода
	local set = SETS[idx] or SETS[1]
	for _, it in ipairs(set) do
		local kind, fx, fz = it[1], it[2], it[3]
		-- |fx| >= 1 — у торца с калиткой (наружу на 6), fz — доля вдоль торца;
		-- иначе — за боковым стеклом (знак fz), fx — доля вдоль стекла
		local x, z
		if math.abs(fx) >= 1 then
			x = c.X + s * (W / 2 + 6 + rng:NextNumber(0, 2))
			z = c.Z + fz * (D / 2 + 2)
		else
			x = c.X + s * fx * (W / 2 - 8)
			z = c.Z + (fz < 0 and -1 or 1) * (D / 2 + 5.5 + rng:NextNumber(0, 2))
		end
		local pos = V3(x, 0, z)
		if kind == "barrel" then barrel(decor, pos, rng)
		elseif kind == "crates" then crates(decor, pos, rng)
		elseif kind == "hay" then hay(decor, pos, rng)
		elseif kind == "bush" then bush(decor, pos, it[4] or 1, rng, it[5] and A or nil)
		elseif kind == "flowers" then flowers(decor, pos, it[4] or 1, rng)
		elseif kind == "mush" then mushroom(decor, pos, rng)
		elseif kind == "stump" then stump(decor, pos, rng)
		elseif kind == "rock" then rock(decor, pos, rng)
		elseif kind == "signpost" then signpost(decor, pos, s, rng)
		end
	end
end

function T.build(which)
	local rng = Random.new(77)
	CHS:SetWaypoint("cartoon plots: before")
	local n, total = 0, 0
	for _, p in ipairs(Plots:GetChildren()) do
		if p:GetAttribute("Center") and (which == nil or p:GetAttribute("Index") == which) then
			rebuild(p, rng)
			n += 1
		end
	end
	for _, p in ipairs(Plots:GetChildren()) do
		for _, d in ipairs(p:GetDescendants()) do
			if d:IsA("BasePart") then total += 1 end
		end
	end
	CHS:SetWaypoint("cartoon plots: after")
	return ("пересобрано: %d огородов, %d деталей во всех"):format(n, total)
end

return T
