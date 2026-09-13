-- Убранство локаций коридора: все восемь; грибы, кристаллы и вулкан
-- пересобираются целиком, у остальных прежний декор остаётся, добавляются
-- герои и наполнение.
-- Запуск: скопировать ОДНИМ ФАЙЛОМ в src/shared/SceneryTool.luau (Rojo
-- синхронизирует, каталог заводить нельзя), в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.SceneryTool:Clone(); c.Parent = workspace
--   require(c)({ "mushroom", "crystal", "volcano" }); c:Destroy()
-- Файл из src/shared после этого удалить: в игре ему делать нечего.
-- Сносит старые модели <тема>_wall и <тема>_field в Scenery/<n>_<тема>
-- (кладку не трогает)
-- и раскладывает новые: герои — те же строители, что у растений игры
-- (`Plants.build`, плотность 0.3, свет вырезан, деталей не больше HERO_CAP),
-- наполнение — дешёвые формы отсюда и меши из Creator Store, вшитые
-- в ServerStorage.SceneryMeshes (mushroom_red/trio/blue/brown, crystal_a).
--
-- Правила: декор у стен, центр коридора пустой; ничего не висит; норы
-- держатся в 18 студах от грани, поэтому всё выше колена стоит не дальше
-- 26 студов от стены. Грань стены считается по фактическому сегменту.

local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local CHS = game:GetService("ChangeHistoryService")

local Scenery = workspace.Map.Scenery
local Walls = workspace.Map.Walls
local Meshes = SS:FindFirstChild("SceneryMeshes")

-- свежий модуль растений: require кеширует на сессию
local pc = RS.Shared.Plants:Clone(); pc.Name = "PlantsSceneryClone"; pc.Parent = workspace
local Plants = require(pc)
local Common = Plants.Common

local HERO_DETAIL = 0.3
local HERO_CAP = 170

local BLOCK, BALL, CYL, WEDGE = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, "wedge"
local function C(r, g, b) return Color3.fromRGB(r, g, b) end

----------------------------------------------------------------
-- набор
----------------------------------------------------------------
local function part(parent, shape, size, cf, color, mat, extra)
	local p
	if shape == WEDGE then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		p.Shape = shape
	end
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or Enum.Material.SmoothPlastic
	if shape == BALL and (size.X ~= size.Y or size.Y ~= size.Z) then
		p.Shape = BLOCK
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	if extra then for k, v in pairs(extra) do p[k] = v end end
	p.Parent = parent
	return p
end

-- сегменты стены: { z0, z1, face } по стороне, face со знаком
local function segments(side)
	local list = {}
	for _, p in ipairs(Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Size.Y > 40 and p.Size.Z > 20 and (p.Position.X > 0) == (side > 0) and p.Position.Z > 500 then
			local face = side > 0 and (p.Position.X - p.Size.X / 2) or (p.Position.X + p.Size.X / 2)
			table.insert(list, { z0 = p.Position.Z - p.Size.Z / 2, z1 = p.Position.Z + p.Size.Z / 2, face = face })
		end
	end
	table.sort(list, function(a, b) return a.z0 < b.z0 end)
	return list
end
local SEGS = { [1] = segments(1), [-1] = segments(-1) }
local function faceAt(side, z)
	local best, bd = nil, math.huge
	for _, s in ipairs(SEGS[side]) do
		if z >= s.z0 and z <= s.z1 then return s.face end
		local d = math.min(math.abs(z - s.z0), math.abs(z - s.z1))
		if d < bd then bd, best = d, s.face end
	end
	return best
end

-- посадить модель низом коробки на y
local function seat(model, x, y, z, yaw)
	model:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, yaw or 0, 0))
	local cf, size = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() + Vector3.new(x - cf.Position.X, y - (cf.Position.Y - size.Y / 2), z - cf.Position.Z))
end

local function trim(model, cap)
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") then table.insert(parts, d) end end
	if #parts <= cap then return end
	table.sort(parts, function(a, b) return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z end)
	for i = cap + 1, #parts do parts[i]:Destroy() end
end

-- герой: строитель растения в декоративном размере
local function hero(parent, biome, name, x, z, yaw, height, keepLight, cap)
	local prev = Common.detail
	Common.detail = HERO_DETAIL
	local ok, model = pcall(Plants.build, biome, "plants", name)
	Common.detail = prev
	if not ok or typeof(model) ~= "Instance" then warn("hero failed", name, model) return nil end
	-- срез по объёму: у цветущего дерева он выбросил бы все цветки и оставил
	-- голые ветки, поэтому у таких героев свой потолок (третье поле списка)
	trim(model, cap or HERO_CAP)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("PointLight") and not keepLight then d:Destroy() end
		if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanTouch = true, false, false end
	end
	for _ = 1, 3 do
		local _, box = model:GetBoundingBox()
		if box.Y < 0.01 then break end
		model:ScaleTo(model:GetScale() * height / box.Y)
	end
	model.Name = "hero_" .. name
	model.Parent = parent
	seat(model, x, 0, z, yaw)
	return model
end

-- меш из Store, нормированный на 10 по большей стороне, низом на y=0
local function mesh(parent, key, x, z, yaw, size, color)
	local tpl = Meshes and Meshes:FindFirstChild(key)
	if not tpl then return nil end
	local m = tpl:Clone()
	m:ScaleTo(m:GetScale() * size / 10)
	if color then
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.Color = color end end
	end
	m.Parent = parent
	seat(m, x, 0, z, yaw)
	return m
end

-- all=true сносит и старые модели <тема>_wall/_field (леденцы грибов,
-- лавопады вулкана); без него — только своё, <тема>_decor
local function clear(folder, theme, all)
	for _, m in ipairs(folder:GetChildren()) do
		if m.Name == theme .. "_decor" or (all and (m.Name == theme .. "_wall" or m.Name == theme .. "_field")) then m:Destroy() end
	end
end

local function count(folder)
	local n = 0
	for _, d in ipairs(folder:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	return n
end

----------------------------------------------------------------
-- ГРИБЫ  (Z 2938.5..3631.5)
----------------------------------------------------------------
local function mushroom()
	local folder = Scenery["6_mushroom"]
	clear(folder, "mushroom", true)
	local decor = Instance.new("Model"); decor.Name = "mushroom_decor"
	local rng = Random.new(6001)
	local Z0, Z1 = 2938.5, 3631.5
	local fillers = { "mushroom_red", "mushroom_trio", "mushroom_blue", "mushroom_brown" }
	local function filler(x, z, size)
		return mesh(decor, fillers[rng:NextInteger(1, #fillers)], x, z, rng:NextNumber(0, 6.28), size)
	end

	-- герои: крупно, ровно те грибы, что растут у игрока на грядке
	local heroes = {
		{ "Toadstool", 30 }, { "GlowCap", 32 }, { "ButtonCap", 20 }, { "LanternShroom", 36 },
		{ "SporeTower", 36 }, { "CoralFungus", 22 }, { "Puffball", 16 }, { "ShelfFungus", 28 },
	}
	local z = Z0 + 30
	local i = 0
	while z < Z1 - 28 do
		local side = (i % 2 == 0) and 1 or -1
		local h = heroes[i % #heroes + 1]
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(13, 18))
		-- лампа остаётся только у двух фонарей на локацию: свет по бюджету
		hero(decor, 6, h[1], x, z, rng:NextNumber(0, 6.28), h[2] * rng:NextNumber(0.85, 1.15), h[1] == "LanternShroom" and i < 12)
		-- семейка помельче у ног
		for k = 1, rng:NextInteger(3, 5) do
			filler(side * (math.abs(face) - rng:NextNumber(4, 28)), z + rng:NextNumber(-18, 18), rng:NextNumber(3.5, 8))
		end
		z += rng:NextNumber(36, 48)
		i += 1
	end
	-- наполнители по стенам между героями
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 12
		while zz < Z1 - 12 do
			local face = faceAt(side, zz)
			filler(side * (math.abs(face) - rng:NextNumber(4, 24)), zz, rng:NextNumber(2.5, 6.5))
			zz += rng:NextNumber(12, 22)
		end
	end

	-- трутовики на кладке: полукруглые полки-купола, половина в стене
	local shelfTones = { C(214,168,96), C(196,140,76), C(232,206,150), C(176,120,64), C(224,184,120), C(160,104,60) }
	local rimTone = C(120,240,220)
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 20
		while zz < Z1 - 16 do
			local face = faceAt(side, zz)
			local tiers = rng:NextInteger(2, 4)
			local y = rng:NextNumber(6, 24)
			local w = rng:NextNumber(10, 18)
			local lean = rng:NextNumber(-1.2, 1.2)
			for t = 1, tiers do
				local tw = w * rng:NextNumber(0.7, 1.15)
				local depth = tw * 0.7
				local thick = tw * rng:NextNumber(0.3, 0.42)
				local tone = shelfTones[rng:NextInteger(1, #shelfTones)]
				-- центр чуть внутри стены: наружу смотрит купол, а не тарелка
				local cf = CFrame.new(face + side * depth * 0.12, y, zz + lean * t) * CFrame.Angles(0, 0, side * math.rad(rng:NextNumber(-8, 4)))
				part(decor, BALL, Vector3.new(depth * 1.2, thick, tw), cf, tone, Enum.Material.SmoothPlastic)
				-- светлое подбрюшье, чуть меньше и ниже
				local under = part(decor, BALL, Vector3.new(depth * 1.1, thick * 0.35, tw * 0.94), cf * CFrame.new(-side * 0.3, -thick * 0.36, 0),
					(rng:NextNumber() < 0.3) and rimTone or C(240,226,190), (rng:NextNumber() < 0.3) and Enum.Material.Neon or Enum.Material.SmoothPlastic)
				y += thick * 0.6 + rng:NextNumber(3, 6)
			end
			zz += rng:NextNumber(30, 52)
		end
	end

	-- мох на кладке: кусты из нескольких пятен, а не одна наклейка
	local mossTones = { C(70,140,96), C(96,168,110), C(60,120,92), C(120,190,140) }
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 8
		while zz < Z1 - 8 do
			local face = faceAt(side, zz)
			local y = rng:NextNumber(1.5, 18)
			for k = 1, rng:NextInteger(2, 4) do
				local w, h = rng:NextNumber(3, 8), rng:NextNumber(2.5, 6)
				part(decor, BALL, Vector3.new(1.4, h, w), CFrame.new(face - side * 2.4, y + rng:NextNumber(-3, 3), zz + rng:NextNumber(-5, 5)), mossTones[rng:NextInteger(1, 4)], Enum.Material.Grass)
			end
			zz += rng:NextNumber(12, 26)
		end
	end

	-- земля: моховые куртины, лужи, брёвна с грибами, споры в воздухе
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 10
		while zz < Z1 - 10 do
			local face = faceAt(side, zz)
			local x = side * (math.abs(face) - rng:NextNumber(4, 30))
			for k = 1, rng:NextInteger(2, 4) do
				local w = rng:NextNumber(5, 14)
				part(decor, BALL, Vector3.new(w, 1.2, w * rng:NextNumber(0.6, 1.1)), CFrame.new(x + rng:NextNumber(-6, 6), 0.1, zz + rng:NextNumber(-6, 6)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), mossTones[rng:NextInteger(1, 4)], Enum.Material.Grass)
			end
			zz += rng:NextNumber(16, 30)
		end
		local zp = Z0 + 40
		while zp < Z1 - 40 do
			local face = faceAt(side, zp)
			local x = side * (math.abs(face) - rng:NextNumber(8, 26))
			local w = rng:NextNumber(7, 13)
			local pool = part(decor, CYL, Vector3.new(0.3, w, w * 0.8), CFrame.new(x, 0.18, zp) * CFrame.Angles(0, rng:NextNumber(0, 3), math.rad(90)), C(120,150,190), Enum.Material.Glass)
			pool.Transparency = 0.35; pool.Reflectance = 0.3
			zp += rng:NextNumber(90, 150)
		end
		local zl = Z0 + 60
		while zl < Z1 - 40 do
			local face = faceAt(side, zl)
			local x = side * (math.abs(face) - rng:NextNumber(7, 18))
			local len = rng:NextNumber(14, 24)
			local yaw = rng:NextNumber(-0.5, 0.5) + (rng:NextNumber() < 0.5 and 0 or 1.2)
			local cf = CFrame.new(x, 2.2, zl) * CFrame.Angles(0, yaw, 0)
			part(decor, CYL, Vector3.new(len, 4.4, 4.4), cf, C(78,56,44), Enum.Material.Wood)
			part(decor, CYL, Vector3.new(len * 0.3, 4.5, 4.5), cf * CFrame.new(len * 0.2, 0, 0), C(62,44,34), Enum.Material.Wood)
			for k = 1, rng:NextInteger(2, 4) do
				local at = cf * CFrame.new(rng:NextNumber(-len * 0.4, len * 0.4), 2.2, rng:NextNumber(-0.8, 0.8))
				local m = filler(at.X, at.Z, rng:NextNumber(1.8, 3.2))
				if m then m:PivotTo(m:GetPivot() + Vector3.new(0, at.Y, 0)) end
			end
			zl += rng:NextNumber(110, 170)
		end
	end
	for k = 1, 110 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 10, Z1 - 10)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(3, 44))
		local d = rng:NextNumber(0.35, 0.9)
		local s = part(decor, BALL, Vector3.new(d, d, d), CFrame.new(x, rng:NextNumber(3, 26), zz), C(190,255,230), Enum.Material.Neon)
		s.Transparency = 0.2
	end
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- КРИСТАЛЛЫ  (Z 3631.5..4419) — пещера самоцветов
----------------------------------------------------------------
local function crystal()
	local folder = Scenery["7_crystal"]
	clear(folder, "crystal", true)
	local decor = Instance.new("Model"); decor.Name = "crystal_decor"
	local rng = Random.new(7001)
	local Z0, Z1 = 3631.5, 4419
	local tints = { C(120,230,255), C(96,170,255), C(178,120,255), C(240,140,220), C(150,255,240), C(200,220,255) }
	local function tint() return tints[rng:NextInteger(1, #tints)] end
	-- меш кристалла из Store: одна деталь, красится и наклоняется
	local function shard(x, y, z, size, pitch, yaw, roll, color, neonish)
		local tpl = Meshes and Meshes:FindFirstChild("crystal_a")
		if not tpl then return nil end
		local m = tpl:Clone()
		m:ScaleTo(m:GetScale() * size / 10)
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Color = color or tint()
				d.Material = neonish and Enum.Material.Neon or Enum.Material.Glass
				d.Transparency = neonish and 0.15 or 0.05
				d.Reflectance = 0.15
			end
		end
		-- пивот шаблона в подошве: поворот вокруг неё
		m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll))
		m.Parent = decor
		return m
	end

	-- герои: те же кристаллы, что вырастают у игрока
	local heroes = {
		{ "QuartzCluster", 28 }, { "AmethystSpire", 34 }, { "GeodeBloom", 24 }, { "SkyshardTree", 34 },
		{ "ObsidianShard", 30 }, { "PrismFern", 22 },
	}
	local z = Z0 + 30
	local i = 0
	while z < Z1 - 28 do
		local side = (i % 2 == 0) and 1 or -1
		local h = heroes[i % #heroes + 1]
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(13, 18))
		hero(decor, 7, h[1], x, z, rng:NextNumber(0, 6.28), h[2] * rng:NextNumber(0.85, 1.15), h[1] == "SkyshardTree" and i < 8)
		-- друза помельче у подножия
		for k = 1, rng:NextInteger(2, 4) do
			shard(side * (math.abs(face) - rng:NextNumber(5, 26)), 0, z + rng:NextNumber(-16, 16), rng:NextNumber(4, 10),
				math.rad(rng:NextNumber(-18, 18)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-18, 18)))
		end
		z += rng:NextNumber(40, 54)
		i += 1
	end
	-- друзы по стенам между героями, по 2–4 кристалла кучкой
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 12
		while zz < Z1 - 12 do
			local face = faceAt(side, zz)
			local cx = side * (math.abs(face) - rng:NextNumber(4, 22))
			local col = tint()
			for k = 1, rng:NextInteger(2, 4) do
				shard(cx + rng:NextNumber(-4, 4), 0, zz + rng:NextNumber(-4, 4), rng:NextNumber(3, 9),
					math.rad(rng:NextNumber(-25, 25)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-25, 25)), col, k == 1)
			end
			zz += rng:NextNumber(16, 28)
		end
	end
	-- кристаллы, растущие ИЗ кладки: наклонены от стены, подошва в стене
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 16
		while zz < Z1 - 16 do
			local face = faceAt(side, zz)
			local y = rng:NextNumber(7, 34)
			local n = rng:NextInteger(1, 3)
			local col = tint()
			for k = 1, n do
				-- наклон от стены: локальный +Y кристалла уходит к центру коридора
				local out = math.rad(rng:NextNumber(50, 80))
				shard(face - side * 0.6, y + rng:NextNumber(-3, 3), zz + rng:NextNumber(-3, 3), rng:NextNumber(4, 9),
					0, (side > 0) and math.pi / 2 or -math.pi / 2, -out, col, k == 1)
			end
			zz += rng:NextNumber(18, 34)
		end
	end
	-- сталактиты с карниза: остриём вниз
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 20
		while zz < Z1 - 20 do
			local face = faceAt(side, zz)
			for k = 1, rng:NextInteger(1, 3) do
				shard(face - side * rng:NextNumber(2.5, 5), 44.5, zz + rng:NextNumber(-5, 5), rng:NextNumber(4, 9),
					math.pi + math.rad(rng:NextNumber(-8, 8)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-8, 8)), tint(), k == 1)
			end
			zz += rng:NextNumber(24, 48)
		end
	end
	-- сталагмиты камня: два яйца, широкое и острое
	local rockTones = { C(126,134,168), C(108,116,152), C(140,148,184) }
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 24
		while zz < Z1 - 20 do
			local face = faceAt(side, zz)
			local x = side * (math.abs(face) - rng:NextNumber(5, 20))
			local h = rng:NextNumber(6, 16)
			local w = h * rng:NextNumber(0.35, 0.5)
			local tone = rockTones[rng:NextInteger(1, 3)]
			part(decor, BALL, Vector3.new(w, h * 0.7, w), CFrame.new(x, h * 0.28, zz), tone, Enum.Material.Slate)
			part(decor, BALL, Vector3.new(w * 0.55, h, w * 0.55), CFrame.new(x, h * 0.5, zz), tone, Enum.Material.Slate)
			zz += rng:NextNumber(34, 70)
		end
	end
	-- осколки в земле, иней, искры
	for k = 1, 90 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(3, 34))
		local h = rng:NextNumber(1.5, 4)
		local p = part(decor, BLOCK, Vector3.new(h * 0.35, h, h * 0.35), CFrame.new(x, h * 0.3, zz) * CFrame.Angles(math.rad(rng:NextNumber(-30, 30)), rng:NextNumber(0, 3), math.rad(rng:NextNumber(-30, 30))), tint(), Enum.Material.Neon)
		p.Transparency = 0.2
	end
	for k = 1, 40 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(4, 30))
		local w = rng:NextNumber(6, 16)
		local p = part(decor, BALL, Vector3.new(w, 0.7, w * rng:NextNumber(0.6, 1)), CFrame.new(x, 0.1, zz) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), C(214,226,250), Enum.Material.SmoothPlastic)
		p.Transparency = 0.3
	end
	for k = 1, 80 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(2, 40))
		local d = rng:NextNumber(0.3, 0.7)
		local s = part(decor, BALL, Vector3.new(d, d, d), CFrame.new(x, rng:NextNumber(3, 30), zz), tint(), Enum.Material.Neon)
		s.Transparency = 0.15
	end
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- ВУЛКАН  (Z 4419..5301) — пещера с лавой
----------------------------------------------------------------
local function volcano()
	local folder = Scenery["8_volcano"]
	clear(folder, "volcano", true)
	local decor = Instance.new("Model"); decor.Name = "volcano_decor"
	local rng = Random.new(8001)
	local Z0, Z1 = 4419, 5301
	local LAVA, LAVA_H, CRUST, CRUST_D, ASH = C(255,120,30), C(255,196,60), C(52,40,40), C(34,26,26), C(150,140,136)
	local lights = 0

	-- лавовое озеро: пятно из перекрывающихся эллипсоидов, корка по краю
	local function pool(x, z, r, withLight)
		local n = rng:NextInteger(5, 8)
		for k = 1, n do
			local a = k / n * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
			local d = r * rng:NextNumber(0.25, 0.55)
			local w = r * rng:NextNumber(0.7, 1.1)
			local p = part(decor, BALL, Vector3.new(w, 0.5, w * rng:NextNumber(0.7, 1)), CFrame.new(x + math.cos(a) * d, 0.12, z + math.sin(a) * d) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
				(k % 3 == 0) and LAVA_H or LAVA, Enum.Material.Neon)
		end
		-- корка: тёмные плиты по кромке и пара островков
		local m = rng:NextInteger(7, 11)
		for k = 1, m do
			local a = k / m * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
			local d = r * rng:NextNumber(0.95, 1.2)
			local w = r * rng:NextNumber(0.35, 0.6)
			part(decor, BALL, Vector3.new(w, rng:NextNumber(0.8, 1.6), w * rng:NextNumber(0.6, 1)), CFrame.new(x + math.cos(a) * d, 0.25, z + math.sin(a) * d) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
				(k % 2 == 0) and CRUST or CRUST_D, Enum.Material.Basalt)
		end
		for k = 1, rng:NextInteger(1, 3) do
			local w = r * rng:NextNumber(0.18, 0.32)
			part(decor, BALL, Vector3.new(w, 0.7, w * 0.8), CFrame.new(x + rng:NextNumber(-r * 0.5, r * 0.5), 0.3, z + rng:NextNumber(-r * 0.5, r * 0.5)), CRUST_D, Enum.Material.Basalt)
		end
		if withLight and lights < 4 then
			lights += 1
			local core = part(decor, BALL, Vector3.new(1, 1, 1), CFrame.new(x, 2, z), LAVA, Enum.Material.Neon)
			core.Transparency = 1
			local l = Instance.new("PointLight"); l.Color = LAVA; l.Range = 42; l.Brightness = 1.2; l.Shadows = false; l.Parent = core
		end
	end
	-- дым: стопка серых шаров, всё шире и прозрачнее кверху
	local function smoke(x, z, y0, h)
		for k = 0, 5 do
			local t = k / 5
			local d = 2.2 + t * 7
			local p = part(decor, BALL, Vector3.new(d, d * 0.85, d), CFrame.new(x + math.sin(t * 5) * 1.5, y0 + t * h, z + math.cos(t * 4) * 1.5), C(96 + k * 12, 92 + k * 12, 92 + k * 12), Enum.Material.SmoothPlastic)
			p.Transparency = 0.45 + t * 0.4
		end
	end
	-- шестигранный столб базальта: три повёрнутых блока
	local function column(x, z, w, h, yaw)
		for k = 0, 2 do
			part(decor, BLOCK, Vector3.new(w, h, w * 0.577), CFrame.new(x, h / 2, z) * CFrame.Angles(0, yaw + k * math.pi / 3, 0), (k == 1) and C(58,48,48) or C(66,54,54), Enum.Material.Basalt)
		end
		-- горячий верх у части столбов
		if rng:NextNumber() < 0.3 then
			local cap = part(decor, CYL, Vector3.new(0.3, w * 0.9, w * 0.9), CFrame.new(x, h + 0.1, z) * CFrame.Angles(0, 0, math.rad(90)), LAVA, Enum.Material.Neon)
			cap.Transparency = 0.2
		end
	end
	-- лавопад с жерла в стене до озера у подножия: ЛИСТ, не цепочка шаров
	local function fall(side, z)
		local face = faceAt(side, z)
		local top = rng:NextNumber(18, 30)
		local w = rng:NextNumber(3, 5)
		-- жерло: чёрный овал в стене с горячей губой
		part(decor, BALL, Vector3.new(2.4, w * 1.3, w * 1.9), CFrame.new(face - side * 2.4, top, z), C(20,14,14), Enum.Material.Basalt)
		local lip = part(decor, BALL, Vector3.new(1.4, w * 0.5, w * 1.7), CFrame.new(face - side * 3.4, top - w * 0.5, z), LAVA_H, Enum.Material.Neon)
		-- лист: два слоя разной ширины и прозрачности
		local h = top - w * 0.4
		local sheet = part(decor, BLOCK, Vector3.new(0.8, h, w * 1.5), CFrame.new(face - side * 3.6, h / 2, z), LAVA, Enum.Material.Neon)
		sheet.Transparency = 0.15
		local core = part(decor, BLOCK, Vector3.new(0.5, h * 0.96, w * 0.7), CFrame.new(face - side * 4.0, h / 2, z), LAVA_H, Enum.Material.Neon)
		core.Transparency = 0.1
		-- всплеск и озеро у подножия
		pool(face - side * rng:NextNumber(9, 13), z, rng:NextNumber(7, 11), true)
		smoke(face - side * 5, z, 3, 26)
	end

	-- герои: то, что растёт у игрока в вулкане
	local heroes = {
		{ "BasaltColumn", 26 }, { "EmberShrub", 20 }, { "AshPalm", 30 }, { "CinderFlower", 22 },
		{ "SulfurBloom", 20 }, { "MagmaVine", 30 },
	}
	local z = Z0 + 30
	local i = 0
	while z < Z1 - 28 do
		local side = (i % 2 == 0) and 1 or -1
		local h = heroes[i % #heroes + 1]
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(14, 19))
		hero(decor, 8, h[1], x, z, rng:NextNumber(0, 6.28), h[2] * rng:NextNumber(0.85, 1.15))
		z += rng:NextNumber(42, 56)
		i += 1
	end
	-- лавопады: по четыре на стену, между героями
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 60 + (side > 0 and 0 or 55)
		while zz < Z1 - 60 do
			fall(side, zz)
			zz += rng:NextNumber(170, 230)
		end
	end
	-- ручей лавы: цепочка плоских пятен от подножия стены к озеру
	local function stream(side, z, tx, tz)
		local face = faceAt(side, z)
		local x = face - side * 1.5
		local n = rng:NextInteger(4, 7)
		for k = 1, n do
			local t = k / n
			local nx = x + (tx - x) * t + rng:NextNumber(-2, 2)
			local nz = z + (tz - z) * t + rng:NextNumber(-3, 3)
			local w = rng:NextNumber(2.4, 4.2)
			part(decor, BALL, Vector3.new(w * 1.6, 0.4, w), CFrame.lookAt(Vector3.new(nx, 0.1, nz), Vector3.new(tx, 0.1, tz)) * CFrame.Angles(0, math.pi / 2, 0), (k % 2 == 0) and LAVA_H or LAVA, Enum.Material.Neon)
		end
		-- источник: горячая щель у самого подножия
		local slit = part(decor, BALL, Vector3.new(1.6, 2.2, 5), CFrame.new(face - side * 1.2, 1.0, z), LAVA_H, Enum.Material.Neon)
		slit.Transparency = 0.1
	end
	-- озёра у стен, каждое второе с ручьём от стены
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 90 + (side > 0 and 30 or 0)
		local k = 0
		while zz < Z1 - 40 do
			local face = faceAt(side, zz)
			local px, pz = side * (math.abs(face) - rng:NextNumber(12, 26)), zz
			pool(px, pz, rng:NextNumber(7, 14), false)
			if k % 2 == 0 then stream(side, zz + rng:NextNumber(-6, 6), px, pz) end
			if rng:NextNumber() < 0.6 then smoke(px + rng:NextNumber(-4, 4), pz + rng:NextNumber(-4, 4), 1, 18) end
			zz += rng:NextNumber(70, 105)
			k += 1
		end
	end
	-- жерла: тёмный конус с горячим зевом и дымом
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 130 + (side > 0 and 0 or 60)
		while zz < Z1 - 60 do
			local face = faceAt(side, zz)
			local x = side * (math.abs(face) - rng:NextNumber(6, 18))
			local h = rng:NextNumber(5, 10)
			part(decor, BALL, Vector3.new(h * 1.6, h * 1.3, h * 1.5), CFrame.new(x, h * 0.2, zz), CRUST, Enum.Material.Basalt)
			part(decor, BALL, Vector3.new(h * 1.1, h * 1.2, h), CFrame.new(x + 1, h * 0.35, zz - 1), CRUST_D, Enum.Material.Basalt)
			local mouth = part(decor, CYL, Vector3.new(0.6, h * 0.55, h * 0.5), CFrame.new(x, h * 0.86, zz) * CFrame.Angles(0, 0, math.rad(90)), LAVA_H, Enum.Material.Neon)
			mouth.Transparency = 0.1
			smoke(x, zz, h * 0.9, 24)
			zz += rng:NextNumber(150, 220)
		end
	end
	-- базальтовые столбы кучками
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 40
		while zz < Z1 - 30 do
			local face = faceAt(side, zz)
			local cx = side * (math.abs(face) - rng:NextNumber(5, 16))
			local n = rng:NextInteger(3, 7)
			for k = 1, n do
				local a = k / n * math.pi * 2
				local d = rng:NextNumber(0, 6)
				local w = rng:NextNumber(3, 4.6)
				column(cx + math.cos(a) * d, zz + math.sin(a) * d, w, rng:NextNumber(3, 15), rng:NextNumber(0, 1))
			end
			zz += rng:NextNumber(60, 110)
		end
	end
	-- тлеющие камни: тёмный ком с огненными трещинами
	for k = 1, 70 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(3, 30))
		local w = rng:NextNumber(3, 9)
		local cf = CFrame.new(x, w * 0.32, zz) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		part(decor, BALL, Vector3.new(w, w * 0.75, w * 0.85), cf, (k % 2 == 0) and CRUST or CRUST_D, Enum.Material.Basalt)
		for c = 1, rng:NextInteger(1, 3) do
			local crack = part(decor, BALL, Vector3.new(w * 0.7, 0.35, 0.5), cf * CFrame.new(0, w * 0.1, 0) * CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), rng:NextNumber(0, 3), math.rad(rng:NextNumber(-30, 30))), (c == 1) and LAVA_H or LAVA, Enum.Material.Neon)
			crack.Transparency = 0.1
		end
	end
	-- трещины в земле: ломаные цепочки светящихся полос
	for k = 1, 56 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 10, Z1 - 10)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(4, 36))
		local a = rng:NextNumber(0, math.pi)
		for s = 1, rng:NextInteger(4, 8) do
			local len = rng:NextNumber(4, 9)
			a += rng:NextNumber(-0.7, 0.7)
			local nx, nz = x + math.cos(a) * len, zz + math.sin(a) * len
			local c = part(decor, BLOCK, Vector3.new(0.8, 0.25, len + 0.6), CFrame.lookAt(Vector3.new((x + nx) / 2, 0.08, (zz + nz) / 2), Vector3.new(nx, 0.08, nz)), (s % 2 == 0) and LAVA_H or LAVA, Enum.Material.Neon)
			c.Transparency = 0.1
			x, zz = nx, nz
		end
	end
	-- пепел у подножия стен и обсидиановые сколы
	for k = 1, 40 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(2, 14))
		local w = rng:NextNumber(6, 16)
		part(decor, BALL, Vector3.new(w, rng:NextNumber(0.8, 1.6), w * rng:NextNumber(0.5, 0.9)), CFrame.new(x, 0.1, zz) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), ASH, Enum.Material.Sand)
	end
	for k = 1, 30 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(3, 28))
		local h = rng:NextNumber(2, 6)
		-- отражение выше 0.1 красит чёрное стекло в небо — синие плиты
		local w = part(decor, WEDGE, Vector3.new(h * 0.5, h, h * 0.4), CFrame.new(x, h * 0.4, zz) * CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-25, 25))), C(24,20,28), Enum.Material.Glass)
		w.Reflectance = 0.04
	end
	-- искры в воздухе
	for k = 1, 80 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(2, 40))
		local d = rng:NextNumber(0.3, 0.7)
		local s = part(decor, BALL, Vector3.new(d, d, d), CFrame.new(x, rng:NextNumber(2, 28), zz), (k % 3 == 0) and LAVA_H or LAVA, Enum.Material.Neon)
		s.Transparency = 0.15
	end
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- общее для «зелёных» локаций
----------------------------------------------------------------
-- герои вдоль стен, стороны вразбежку; list = { {name, height}, ... }
local function heroesAlong(decor, rng, biome, list, Z0, Z1, gap0, gap1, lights)
	local z = Z0 + 30
	local i = 0
	while z < Z1 - 28 do
		local side = (i % 2 == 0) and 1 or -1
		local h = list[i % #list + 1]
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(12, 18))
		hero(decor, biome, h[1], x, z, rng:NextNumber(0, 6.28), h[2] * rng:NextNumber(0.85, 1.15), lights and lights[h[1]] and i < 6, h[3])
		z += rng:NextNumber(gap0, gap1)
		i += 1
	end
end
-- кустик: два-три шара листвы
local function bush(decor, rng, x, z, w, tones)
	for k = 1, rng:NextInteger(2, 3) do
		local d = w * rng:NextNumber(0.6, 1)
		part(decor, BALL, Vector3.new(d, d * 0.8, d), CFrame.new(x + rng:NextNumber(-w * 0.3, w * 0.3), d * 0.36, z + rng:NextNumber(-w * 0.3, w * 0.3)), tones[rng:NextInteger(1, #tones)], Enum.Material.Grass)
	end
end
-- цветок: стебель и головка
local function flower(decor, rng, x, z, h, color)
	part(decor, CYL, Vector3.new(h, 0.35, 0.35), CFrame.new(x, h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), C(90,150,70), Enum.Material.Grass)
	part(decor, BALL, Vector3.new(1.4, 0.7, 1.4), CFrame.new(x, h, z), color, Enum.Material.SmoothPlastic)
	part(decor, BALL, Vector3.new(0.5, 0.5, 0.5), CFrame.new(x, h + 0.25, z), C(255,220,80), Enum.Material.SmoothPlastic)
end
-- пучок травы: три-пять лезвий
local function tuft(decor, rng, x, z, h, tone)
	for k = 1, rng:NextInteger(3, 5) do
		local a = rng:NextNumber(0, 6.28)
		local hh = h * rng:NextNumber(0.6, 1.1)
		part(decor, BALL, Vector3.new(0.5, hh, 1.1), CFrame.new(x + math.cos(a) * 0.6, hh * 0.45, z + math.sin(a) * 0.6) * CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), a, math.rad(rng:NextNumber(-20, 20))), tone, Enum.Material.Grass)
	end
end
local function rock(decor, rng, x, z, w, tone, mat)
	part(decor, BALL, Vector3.new(w, w * rng:NextNumber(0.5, 0.75), w * rng:NextNumber(0.7, 1)), CFrame.new(x, w * 0.25, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), tone, mat or Enum.Material.Slate)
end
local function specks(decor, rng, Z0, Z1, n, color, y0, y1, reach)
	for k = 1, n do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(2, reach or 36))
		local d = rng:NextNumber(0.3, 0.6)
		local s = part(decor, BALL, Vector3.new(d, d, d), CFrame.new(x, rng:NextNumber(y0, y1), zz), color, Enum.Material.Neon)
		s.Transparency = 0.2
	end
end

----------------------------------------------------------------
-- ЛУГ (Z 510..885)
----------------------------------------------------------------
local function meadow()
	local folder = Scenery["1_meadow"]
	clear(folder, "meadow")
	local decor = Instance.new("Model"); decor.Name = "meadow_decor"
	local rng = Random.new(1001)
	local Z0, Z1 = 510, 885
	heroesAlong(decor, rng, 1, { { "AppleTree", 26 }, { "Sunflower", 18 }, { "CherryTree", 24, 260 }, { "WheatStalk", 14 }, { "DaisyCluster", 9 }, { "StrawberryBush", 9 }, { "LuckyClover", 9 } }, Z0, Z1, 30, 40)
	local greens = { C(96,176,80), C(120,196,96), C(80,150,70) }
	local petals = { C(255,120,140), C(255,200,70), C(240,240,255), C(200,120,255), C(255,150,60) }
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 8
		while zz < Z1 - 8 do
			local face = faceAt(side, zz)
			local r = rng:NextNumber()
			local x = side * (math.abs(face) - rng:NextNumber(3, 26))
			if r < 0.35 then
				bush(decor, rng, x, zz, rng:NextNumber(4, 8), greens)
			elseif r < 0.7 then
				for k = 1, rng:NextInteger(3, 7) do
					flower(decor, rng, x + rng:NextNumber(-4, 4), zz + rng:NextNumber(-4, 4), rng:NextNumber(2, 4), petals[rng:NextInteger(1, #petals)])
				end
			elseif r < 0.85 then
				tuft(decor, rng, x, zz, rng:NextNumber(2.5, 4.5), greens[rng:NextInteger(1, 3)])
			else
				rock(decor, rng, x, zz, rng:NextNumber(3, 6), C(150,140,120))
			end
			zz += rng:NextNumber(8, 16)
		end
	end
	-- бабочки и пыльца
	specks(decor, rng, Z0, Z1, 40, C(255,240,150), 3, 14, 40)
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- ТРОПИКИ (Z 885..1306.5)
----------------------------------------------------------------
local function tropics()
	local folder = Scenery["2_tropics"]
	clear(folder, "tropics")
	local decor = Instance.new("Model"); decor.Name = "tropics_decor"
	local rng = Random.new(2001)
	local Z0, Z1 = 885, 1306.5
	heroesAlong(decor, rng, 2, { { "CoconutPalm", 30 }, { "HibiscusBush", 14 }, { "BananaTree", 22 }, { "Pineapple", 10 }, { "MangoTree", 24 }, { "DragonfruitCactus", 16 }, { "PapayaTree", 22 } }, Z0, Z1, 32, 44)
	local greens = { C(70,160,80), C(96,190,90), C(50,130,70) }
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 8
		while zz < Z1 - 8 do
			local face = faceAt(side, zz)
			local r = rng:NextNumber()
			local x = side * (math.abs(face) - rng:NextNumber(3, 24))
			if r < 0.4 then
				bush(decor, rng, x, zz, rng:NextNumber(4, 9), greens)
			elseif r < 0.6 then
				-- факел тики: столб, чаша, огонь
				local h = rng:NextNumber(7, 10)
				part(decor, CYL, Vector3.new(h, 0.9, 0.9), CFrame.new(x, h / 2, zz) * CFrame.Angles(0, 0, math.rad(90)), C(110,78,50), Enum.Material.Wood)
				part(decor, BALL, Vector3.new(2.2, 1.6, 2.2), CFrame.new(x, h, zz), C(70,50,34), Enum.Material.Wood)
				local fl = part(decor, BALL, Vector3.new(1.6, 3.2, 1.6), CFrame.new(x, h + 1.8, zz), C(255,150,40), Enum.Material.Neon)
				fl.Transparency = 0.15
				part(decor, BALL, Vector3.new(0.8, 1.8, 0.8), CFrame.new(x, h + 2.3, zz), C(255,230,120), Enum.Material.Neon)
			elseif r < 0.8 then
				-- раковины и кораллы у стены
				part(decor, BALL, Vector3.new(2.2, 1.0, 1.8), CFrame.new(x, 0.4, zz) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), C(250,230,210), Enum.Material.SmoothPlastic)
				tuft(decor, rng, x + 3, zz + 2, rng:NextNumber(2, 4), greens[2])
			else
				rock(decor, rng, x, zz, rng:NextNumber(3, 7), C(190,170,130), Enum.Material.Sandstone)
			end
			zz += rng:NextNumber(9, 18)
		end
	end
	specks(decor, rng, Z0, Z1, 30, C(255,240,180), 3, 14, 40)
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- ДЖУНГЛИ (Z 1306.5..1785)
----------------------------------------------------------------
local function jungle()
	local folder = Scenery["3_jungle"]
	clear(folder, "jungle")
	local decor = Instance.new("Model"); decor.Name = "jungle_decor"
	local rng = Random.new(3001)
	local Z0, Z1 = 1306.5, 1785
	heroesAlong(decor, rng, 3, { { "KapokTree", 34 }, { "GiantFern", 18 }, { "BambooCluster", 30 }, { "PitcherPlant", 14 }, { "LianaVine", 24, 300 }, { "Rafflesia", 9 }, { "Orchid", 12 }, { "VenusFlytrap", 12 } }, Z0, Z1, 32, 44)
	local greens = { C(40,120,60), C(60,150,70), C(30,100,50), C(90,180,90) }
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 8
		while zz < Z1 - 8 do
			local face = faceAt(side, zz)
			local r = rng:NextNumber()
			local x = side * (math.abs(face) - rng:NextNumber(3, 24))
			if r < 0.45 then
				bush(decor, rng, x, zz, rng:NextNumber(5, 10), greens)
			elseif r < 0.7 then
				tuft(decor, rng, x, zz, rng:NextNumber(3, 6), greens[rng:NextInteger(1, 4)])
			elseif r < 0.85 then
				-- мшистый валун
				rock(decor, rng, x, zz, rng:NextNumber(4, 8), C(110,110,100), Enum.Material.Slate)
				part(decor, BALL, Vector3.new(4, 1.2, 3.5), CFrame.new(x, 2.6, zz), greens[2], Enum.Material.Grass)
			else
				-- упавший ствол
				local len = rng:NextNumber(10, 18)
				local cf = CFrame.new(x, 1.6, zz) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
				part(decor, CYL, Vector3.new(len, 3.2, 3.2), cf, C(84,60,44), Enum.Material.Wood)
				part(decor, BALL, Vector3.new(len * 0.5, 1.4, 3.4), cf * CFrame.new(0, 1.4, 0), greens[1], Enum.Material.Grass)
			end
			zz += rng:NextNumber(8, 16)
		end
	end
	-- светлячки
	specks(decor, rng, Z0, Z1, 60, C(200,255,120), 3, 18, 40)
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- ОКЕАН (Z 1785..2329.5) — мелкая лагуна, вода 0..4.4
----------------------------------------------------------------
local function ocean()
	local folder = Scenery["4_ocean"]
	clear(folder, "ocean")
	local decor = Instance.new("Model"); decor.Name = "ocean_decor"
	local rng = Random.new(4001)
	local Z0, Z1 = 1785, 2329.5
	heroesAlong(decor, rng, 4, { { "KelpFrond", 28 }, { "BrainCoral", 14 }, { "SeaFan", 22, 300 }, { "GiantClam", 12 }, { "BubbleWeed", 24 }, { "SeaAnemone", 14 }, { "SeagrassBed", 12 } }, Z0, Z1, 34, 46)
	local corals = { "coral_red", "coral_p1", "coral_p2", "coral_p3", "coral_p4", "coral_p5" }
	local tints = { C(255,110,120), C(255,170,60), C(200,120,255), C(80,220,200), C(255,220,90), C(120,180,255) }
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 10
		while zz < Z1 - 10 do
			local face = faceAt(side, zz)
			local x = side * (math.abs(face) - rng:NextNumber(3, 26))
			local r = rng:NextNumber()
			if r < 0.55 then
				for k = 1, rng:NextInteger(2, 4) do
					local key = corals[rng:NextInteger(1, #corals)]
					mesh(decor, key, x + rng:NextNumber(-5, 5), zz + rng:NextNumber(-5, 5), rng:NextNumber(0, 6.28), rng:NextNumber(4, 9), (key ~= "coral_red") and tints[rng:NextInteger(1, #tints)] or nil)
				end
			elseif r < 0.8 then
				-- морская трава
				for k = 1, rng:NextInteger(3, 6) do
					tuft(decor, rng, x + rng:NextNumber(-4, 4), zz + rng:NextNumber(-4, 4), rng:NextNumber(4, 7), C(60,160,110))
				end
			else
				rock(decor, rng, x, zz, rng:NextNumber(4, 9), C(170,160,140), Enum.Material.Rock)
				-- морская звезда на камне
				local sx, sz = x, zz
				for k = 0, 4 do
					local a = k / 5 * math.pi * 2
					part(decor, BALL, Vector3.new(2.2, 0.5, 0.8), CFrame.new(sx + math.cos(a) * 0.9, 2.3, sz + math.sin(a) * 0.9) * CFrame.Angles(0, -a, 0), C(255,120,80), Enum.Material.SmoothPlastic)
				end
			end
			zz += rng:NextNumber(9, 18)
		end
	end
	-- пузыри
	for k = 1, 70 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(2, 40))
		local d = rng:NextNumber(0.5, 1.4)
		local b = part(decor, BALL, Vector3.new(d, d, d), CFrame.new(x, rng:NextNumber(1, 4.2), zz), C(230,250,255), Enum.Material.Glass)
		b.Transparency = 0.4
	end
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- САКУРА (Z 2329.5..2938.5)
----------------------------------------------------------------
local function sakura()
	local folder = Scenery["5_sakura"]
	clear(folder, "sakura")
	local decor = Instance.new("Model"); decor.Name = "sakura_decor"
	local rng = Random.new(5001)
	local Z0, Z1 = 2329.5, 2938.5
	heroesAlong(decor, rng, 5, { { "SakuraTree", 28, 260 }, { "Peony", 12 }, { "PlumBlossom", 26, 460 }, { "BonsaiPine", 16 }, { "MapleTree", 26 }, { "Wisteria", 24, 420 } }, Z0, Z1, 36, 48, { GoldenSakura = true })
	local pinks = { C(255,190,210), C(255,160,190), C(250,220,230) }
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 10
		while zz < Z1 - 10 do
			local face = faceAt(side, zz)
			local x = side * (math.abs(face) - rng:NextNumber(3, 24))
			local r = rng:NextNumber()
			if r < 0.3 then
				-- каменный фонарь
				local h = rng:NextNumber(5, 8)
				local st = C(150,150,156)
				part(decor, BLOCK, Vector3.new(2.6, 0.8, 2.6), CFrame.new(x, 0.4, zz), st, Enum.Material.Slate)
				part(decor, CYL, Vector3.new(h * 0.55, 1.1, 1.1), CFrame.new(x, 0.8 + h * 0.27, zz) * CFrame.Angles(0, 0, math.rad(90)), st, Enum.Material.Slate)
				part(decor, BLOCK, Vector3.new(2.2, 0.5, 2.2), CFrame.new(x, 0.8 + h * 0.55, zz), st, Enum.Material.Slate)
				local box = part(decor, BLOCK, Vector3.new(1.8, 1.8, 1.8), CFrame.new(x, 0.8 + h * 0.55 + 1.15, zz), C(255,236,190), Enum.Material.Neon)
				box.Transparency = 0.2
				part(decor, BLOCK, Vector3.new(3.2, 0.5, 3.2), CFrame.new(x, 0.8 + h * 0.55 + 2.3, zz), st, Enum.Material.Slate)
				part(decor, BALL, Vector3.new(1.0, 1.0, 1.0), CFrame.new(x, 0.8 + h * 0.55 + 3.0, zz), st, Enum.Material.Slate)
			elseif r < 0.6 then
				-- лепестки на земле
				for k = 1, rng:NextInteger(6, 12) do
					part(decor, BALL, Vector3.new(0.9, 0.15, 0.6), CFrame.new(x + rng:NextNumber(-6, 6), 0.08, zz + rng:NextNumber(-6, 6)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), pinks[rng:NextInteger(1, 3)], Enum.Material.SmoothPlastic)
				end
			elseif r < 0.8 then
				rock(decor, rng, x, zz, rng:NextNumber(3, 7), C(140,140,150), Enum.Material.Slate)
				tuft(decor, rng, x + 2.5, zz + 2, rng:NextNumber(2, 3.5), C(120,170,90))
			else
				bush(decor, rng, x, zz, rng:NextNumber(3, 6), { C(110,170,90), C(140,190,100) })
			end
			zz += rng:NextNumber(10, 20)
		end
	end
	-- лепестки в воздухе
	for k = 1, 70 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(2, 40))
		part(decor, BALL, Vector3.new(0.9, 0.15, 0.6), CFrame.new(x, rng:NextNumber(2, 18), zz) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0), pinks[rng:NextInteger(1, 3)], Enum.Material.SmoothPlastic)
	end
	decor.Parent = folder
	return count(decor)
end

local ZONE_FN = { meadow = meadow, tropics = tropics, jungle = jungle, ocean = ocean, sakura = sakura, mushroom = mushroom, crystal = crystal, volcano = volcano }

-- which: список тем, например { "mushroom", "crystal", "volcano" }
return function(which)
	CHS:SetWaypoint("scenery before")
	local report = {}
	for _, theme in ipairs(which) do
		local fn = ZONE_FN[theme]
		if fn then
			local ok, res = pcall(fn)
			table.insert(report, ("%s: %s"):format(theme, ok and tostring(res) or ("FAIL " .. tostring(res))))
		end
	end
	CHS:SetWaypoint("scenery after")
	pc:Destroy()
	print(table.concat(report, "  "))
	return table.concat(report, "  ")
end
