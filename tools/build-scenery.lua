-- Убранство локаций коридора: ДЕКОР НА СТЕНАХ, пол почти пустой.
-- Владелец: «основная масса декораций должна быть на стенах, чтобы игрок
-- не терялся в декорациях на полу», а растения из набора игры на локациях
-- стоять не должны — игрок не должен знать наперёд, что здесь копается.
-- Поэтому героев-растений здесь нет вовсе, а всё, что на полу, — низкое,
-- редкое и у самой стены.
--
-- Запуск: скопировать ОДНИМ ФАЙЛОМ в src/shared/SceneryTool.luau (Rojo
-- синхронизирует, каталог заводить нельзя), в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.SceneryTool:Clone(); c.Parent = workspace
--   require(c)({ "meadow", "tropics", "jungle", "ocean", "sakura", "mushroom", "crystal", "volcano" }); c:Destroy()
-- Файл из src/shared после этого удалить: в игре ему делать нечего.
-- Сносит свою модель <тема>_decor; у грибов, кристаллов и вулкана ещё
-- и старые <тема>_wall/_field (леденцы, лавопады первой версии).
-- Кладку (<тема>_masonry) не трогает, грань стены берёт с сегментов
-- Map.Walls. Меши из Creator Store — в ServerStorage.SceneryMeshes
-- (mushroom_red/trio/blue/brown, crystal_a, coral_red, coral_p1..p5,
-- torch, lantern_wood, seaweed), нормированы: 10 по большей стороне,
-- низ на y=0, пивот в нуле.

local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local CHS = game:GetService("ChangeHistoryService")

local Scenery = workspace.Map.Scenery
local Walls = workspace.Map.Walls
local Meshes = SS:FindFirstChild("SceneryMeshes")

local BLOCK, BALL, CYL, WEDGE = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, "wedge"
local NEON, GLASS, PLASTIC, GRASS, WOOD, SLATE = Enum.Material.Neon, Enum.Material.Glass, Enum.Material.SmoothPlastic, Enum.Material.Grass, Enum.Material.Wood, Enum.Material.Slate
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local TOP = 44      -- низ карниза; выше кладки ничего не вешаем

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
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or PLASTIC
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
-- грань со знаком; в мировых координатах кладка выступает на 2.6 внутрь
local function faceAt(side, z)
	local best, bd = nil, math.huge
	for _, s in ipairs(SEGS[side]) do
		if z >= s.z0 and z <= s.z1 then return s.face end
		local d = math.min(math.abs(z - s.z0), math.abs(z - s.z1))
		if d < bd then bd, best = d, s.face end
	end
	return best
end
-- лицо кладки (перед блоками) и рама «на стене»: локальный +Z смотрит
-- в коридор, +X вдоль стены к большему Z, +Y вверх
local function wallCF(side, z, y, out)
	local face = faceAt(side, z)
	local x = face - side * (2.6 + (out or 0))
	return CFrame.new(x, y, z) * CFrame.Angles(0, side > 0 and -math.pi / 2 or math.pi / 2, 0), x
end

local function seat(model, x, y, z, yaw)
	model:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, yaw or 0, 0))
	local cf, size = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() + Vector3.new(x - cf.Position.X, y - (cf.Position.Y - size.Y / 2), z - cf.Position.Z))
end

-- меш из Store, нормированный на 10 по большей стороне, низом на y=0
local function mesh(parent, key, x, z, yaw, size, color, y)
	local tpl = Meshes and Meshes:FindFirstChild(key)
	if not tpl then return nil end
	local m = tpl:Clone()
	m:ScaleTo(m:GetScale() * size / 10)
	if color then
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.Color = color end end
	end
	m.Parent = parent
	seat(m, x, y or 0, z, yaw)
	return m
end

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
-- кирпичики стены
----------------------------------------------------------------
-- лоза по стене: ломаная из звеньев, лист на каждом стыке, цветок кое-где.
-- Идёт снизу вверх с наклоном, поэтому читается вьющейся, а не столбом.
local function vine(decor, rng, side, z, y0, y1, stem, leafTones, flowerTone)
	local n = math.max(4, math.floor((y1 - y0) / 3.2))
	local zc = z
	local prev = wallCF(side, zc, y0, 0.6).Position
	for k = 1, n do
		local y = y0 + (y1 - y0) * k / n
		zc = zc + rng:NextNumber(-2.4, 2.4)
		local at = wallCF(side, zc, y, 0.6).Position
		local d = at - prev
		part(decor, CYL, Vector3.new(d.Magnitude + 0.6, 1.0, 1.0), CFrame.lookAt(prev + d * 0.5, at) * CFrame.Angles(0, math.pi / 2, 0), stem, GRASS)
		part(decor, BALL, Vector3.new(1.0, 1.0, 1.0), CFrame.new(at), stem, GRASS)
		-- листья по обе стороны
		for s = -1, 1, 2 do
			local w = rng:NextNumber(2.6, 4.4)
			local cf = wallCF(side, zc + s * w * 0.6, y + rng:NextNumber(-0.6, 0.6), 0.8)
			part(decor, BALL, Vector3.new(w, w * 0.7, 0.7), cf * CFrame.Angles(0, 0, s * math.rad(rng:NextNumber(20, 50))), leafTones[rng:NextInteger(1, #leafTones)], GRASS)
		end
		if flowerTone and rng:NextNumber() < 0.6 then
			local cf = wallCF(side, zc + rng:NextNumber(-2, 2), y + rng:NextNumber(-1, 1), 1.4)
			part(decor, BALL, Vector3.new(2.4, 2.4, 1.2), cf, flowerTone, PLASTIC)
			part(decor, BALL, Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(0, 0, 0.7), C(255,224,90), PLASTIC)
		end
		prev = at
	end
end

-- висячая прядь с карниза: звенья вниз, к кончику тоньше
local function strand(decor, rng, side, z, len, tone, leafTone)
	local y = TOP
	local zc = z
	for k = 1, math.max(3, math.floor(len / 3)) do
		local seg = 3.2
		local at = wallCF(side, zc, y - seg / 2, 0.7 + k * 0.08).Position
		local w = 1.2 - k * 0.06
		part(decor, BALL, Vector3.new(w, seg + 0.6, w), CFrame.new(at), tone, GRASS)
		if leafTone and k % 2 == 0 then
			local cf = wallCF(side, zc + rng:NextNumber(-1.6, 1.6), y - seg / 2, 1.1)
			part(decor, BALL, Vector3.new(2.8, 1.8, 0.7), cf * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-40, 40))), leafTone, GRASS)
		end
		y -= seg
		zc += rng:NextNumber(-0.5, 0.5)
	end
end

-- пятно мха/лишайника: несколько плоских эллипсоидов на кладке
local function patch(decor, rng, side, z, y, w, h, tones, mat)
	for k = 1, rng:NextInteger(2, 4) do
		local cf = wallCF(side, z + rng:NextNumber(-w * 0.4, w * 0.4), y + rng:NextNumber(-h * 0.4, h * 0.4), 0.3)
		part(decor, BALL, Vector3.new(w * rng:NextNumber(0.5, 0.9), h * rng:NextNumber(0.5, 0.9), 0.9), cf, tones[rng:NextInteger(1, #tones)], mat or GRASS)
	end
end

-- полка трутовика: купол, центр чуть внутри стены; светлое подбрюшье
local function shelf(decor, rng, side, z, y, w, tone, underTone, underMat)
	local depth = w * 0.7
	local thick = w * rng:NextNumber(0.42, 0.6)
	local cf = wallCF(side, z, y, -depth * 0.5 + 0.2) * CFrame.Angles(math.rad(rng:NextNumber(-4, 8)), 0, 0)
	part(decor, BALL, Vector3.new(w, thick, depth * 1.2), cf, tone, PLASTIC)
	part(decor, BALL, Vector3.new(w * 0.94, thick * 0.35, depth * 1.1), cf * CFrame.new(0, -thick * 0.36, 0.3), underTone, underMat or PLASTIC)
	return thick
end

-- факел на кронштейне: кольцо, палка под углом, огонь
local function torch(decor, rng, side, z, y)
	local cf = wallCF(side, z, y, 0)
	-- кольцо на стене, палка от кольца вверх и наружу (наклон вокруг X),
	-- чаша и огонь на её конце
	part(decor, CYL, Vector3.new(0.5, 1.4, 1.4), cf * CFrame.new(0, 0, 0.6) * CFrame.Angles(0, math.pi / 2, 0), C(60,50,46), Enum.Material.Metal)
	local lean = CFrame.Angles(math.rad(-25), 0, 0)
	part(decor, CYL, Vector3.new(4.6, 0.7, 0.7), cf * CFrame.new(0, 0, 0.9) * lean * CFrame.new(0, 2.0, 0) * CFrame.Angles(0, 0, math.rad(90)), C(110,78,50), WOOD)
	local tip = cf * CFrame.new(0, 0, 0.9) * lean * CFrame.new(0, 4.3, 0)
	part(decor, BALL, Vector3.new(1.4, 1.2, 1.4), tip, C(70,50,34), WOOD)
	local fl = part(decor, BALL, Vector3.new(1.3, 2.6, 1.3), tip * CFrame.new(0, 1.4, 0), C(255,150,40), NEON)
	fl.Transparency = 0.15
	part(decor, BALL, Vector3.new(0.7, 1.5, 0.7), tip * CFrame.new(0, 1.8, 0), C(255,230,120), NEON)
end

-- ломаная светящаяся трещина на стене
local function crack(decor, rng, side, z, y, len, tone, wid)
	local zc, yc = z, y
	local a = rng:NextNumber(-0.6, 0.6)
	for s = 1, rng:NextInteger(3, 6) do
		local seg = len / 4 * rng:NextNumber(0.5, 1.4)
		-- излом, а не дуга: угол прыгает на четверть-половину оборота
		a += (rng:NextNumber() < 0.5 and 1 or -1) * rng:NextNumber(0.8, 1.6)
		local nz, ny = zc + math.sin(a) * seg, math.min(TOP - 1, math.max(1.5, yc + math.cos(a) * seg))
		local p0, p1 = wallCF(side, zc, yc, 0.15).Position, wallCF(side, nz, ny, 0.15).Position
		local d = p1 - p0
		if d.Magnitude > 0.3 then
			local c = part(decor, BLOCK, Vector3.new(wid or 0.5, wid or 0.5, d.Magnitude + 0.3), CFrame.lookAt(p0 + d * 0.5, p1), tone, NEON)
			c.Transparency = 0.1
		end
		zc, yc = nz, ny
	end
end

-- тёмная дыра в стене: жерло (кромка светится) или карман жеоды (кромка —
-- камень). Кромка — не диск, а венец из бугорков по краю: диск читался
-- жёлтой тарелкой с точкой посередине.
local function pocket(decor, rng, side, z, y, r, rimTone, rimMat)
	local cf = wallCF(side, z, y, -0.3)
	part(decor, BALL, Vector3.new(r * 2, r * 1.6, 2.0), cf, C(18,14,16), Enum.Material.Basalt)
	local n = rng:NextInteger(7, 10)
	for k = 1, n do
		local a = k / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local w = r * rng:NextNumber(0.28, 0.5)
		local b = part(decor, BALL, Vector3.new(w * 1.3, w, 0.9), cf * CFrame.new(math.cos(a) * r * 0.98, math.sin(a) * r * 0.78, 0.5) * CFrame.Angles(0, 0, a), rimTone, rimMat or NEON)
		if not rimMat then b.Transparency = 0.1 end
	end
	return cf
end

local function specks(decor, rng, Z0, Z1, n, color, y0, y1, reach)
	for k = 1, n do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(2, reach or 30))
		local d = rng:NextNumber(0.3, 0.6)
		local s = part(decor, BALL, Vector3.new(d, d, d), CFrame.new(x, rng:NextNumber(y0, y1), zz), color, NEON)
		s.Transparency = 0.2
	end
end

-- пол: только низкое и у стены
local function rock(decor, rng, x, z, w, tone, mat)
	part(decor, BALL, Vector3.new(w, w * rng:NextNumber(0.5, 0.75), w * rng:NextNumber(0.7, 1)), CFrame.new(x, w * 0.25, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), tone, mat or SLATE)
end
local function tuft(decor, rng, x, z, h, tone)
	for k = 1, rng:NextInteger(3, 5) do
		local a = rng:NextNumber(0, 6.28)
		local hh = h * rng:NextNumber(0.6, 1.1)
		part(decor, BALL, Vector3.new(0.5, hh, 1.1), CFrame.new(x + math.cos(a) * 0.6, hh * 0.45, z + math.sin(a) * 0.6) * CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), a, math.rad(rng:NextNumber(-20, 20))), tone, GRASS)
	end
end
local function bush(decor, rng, x, z, w, tones)
	for k = 1, rng:NextInteger(2, 3) do
		local d = w * rng:NextNumber(0.6, 1)
		part(decor, BALL, Vector3.new(d, d * 0.8, d), CFrame.new(x + rng:NextNumber(-w * 0.3, w * 0.3), d * 0.36, z + rng:NextNumber(-w * 0.3, w * 0.3)), tones[rng:NextInteger(1, #tones)], GRASS)
	end
end

-- обход стены: шаг по Z, на каждой точке вызов fn(side, z)
local function along(rng, Z0, Z1, g0, g1, fn)
	for _, side in ipairs({ 1, -1 }) do
		local z = Z0 + rng:NextNumber(6, 14)
		while z < Z1 - 8 do
			fn(side, z)
			z += rng:NextNumber(g0, g1)
		end
	end
end

----------------------------------------------------------------
-- ЛУГ (Z 510..885): плющ с цветами, ящики с цветами, гнёзда, бабочки
----------------------------------------------------------------
local function meadow()
	local folder = Scenery["1_meadow"]
	clear(folder, "meadow")
	local decor = Instance.new("Model"); decor.Name = "meadow_decor"
	local rng = Random.new(1001)
	local Z0, Z1 = 510, 885
	local greens = { C(96,176,80), C(120,196,96), C(80,150,70) }
	local petals = { C(255,120,140), C(255,200,70), C(240,240,255), C(200,120,255), C(255,150,60) }
	along(rng, Z0, Z1, 4.5, 8, function(side, z)
		local r = rng:NextNumber()
		if r < 0.44 then
			vine(decor, rng, side, z, rng:NextNumber(1, 14), rng:NextNumber(18, 42), C(70,120,56), greens, petals[rng:NextInteger(1, #petals)])
		elseif r < 0.56 then
			-- ящик с цветами на кронштейнах
			local y = rng:NextNumber(6, 32)
			local cf = wallCF(side, z, y, 0)
			part(decor, BLOCK, Vector3.new(9, 3.0, 3.2), cf * CFrame.new(0, 0, 1.6), C(120,84,52), WOOD)
			for k = -1, 1 do
				part(decor, WEDGE, Vector3.new(0.8, 2.2, 2.2), cf * CFrame.new(k * 3.6, -2.5, 1.1) * CFrame.Angles(0, math.pi, 0), C(96,66,40), WOOD)
			end
			part(decor, BLOCK, Vector3.new(8.4, 0.5, 2.8), cf * CFrame.new(0, 1.6, 1.6), C(74,52,36), Enum.Material.Ground)
			for k = 1, rng:NextInteger(7, 11) do
				local px, pz = rng:NextNumber(-3.8, 3.8), rng:NextNumber(-0.9, 0.9)
				local h = rng:NextNumber(1.6, 3.4)
				part(decor, CYL, Vector3.new(h, 0.4, 0.4), cf * CFrame.new(px, 1.6 + h / 2, 1.6 + pz) * CFrame.Angles(0, 0, math.rad(90)), C(90,150,70), GRASS)
				part(decor, BALL, Vector3.new(1.9, 1.1, 1.9), cf * CFrame.new(px, 1.6 + h, 1.6 + pz), petals[rng:NextInteger(1, #petals)], PLASTIC)
			end
		elseif r < 0.78 then
			patch(decor, rng, side, z, rng:NextNumber(2, 38), rng:NextNumber(6, 12), rng:NextNumber(4, 8), greens)
		elseif r < 0.9 then
			-- гнездо на карнизе и птица
			local cf = wallCF(side, z, TOP + 1.6, -1.2)
			part(decor, BALL, Vector3.new(4.6, 2.2, 4.6), cf, C(140,104,60), WOOD)
			part(decor, BALL, Vector3.new(3.2, 1.1, 3.2), cf * CFrame.new(0, 0.7, 0), C(90,66,40), WOOD)
			local bird = petals[rng:NextInteger(1, #petals)]
			part(decor, BALL, Vector3.new(1.9, 1.6, 2.6), cf * CFrame.new(0, 1.8, 0), bird, PLASTIC)
			part(decor, BALL, Vector3.new(1.3, 1.3, 1.3), cf * CFrame.new(0, 2.8, 0.9), bird, PLASTIC)
			part(decor, WEDGE, Vector3.new(0.4, 0.4, 0.7), cf * CFrame.new(0, 2.8, 1.8), C(255,190,60), PLASTIC)
		else
			-- бабочка на стене
			local cf = wallCF(side, z, rng:NextNumber(4, 40), 0.6)
			local tone = petals[rng:NextInteger(1, #petals)]
			for s = -1, 1, 2 do
				part(decor, BALL, Vector3.new(2.2, 2.8, 0.4), cf * CFrame.new(s * 1.1, 0, 0) * CFrame.Angles(0, s * math.rad(35), 0), tone, PLASTIC)
			end
			part(decor, BALL, Vector3.new(0.5, 2.4, 0.5), cf, C(50,40,40), PLASTIC)
		end
	end)
	-- пол: редкие кустики и пучки у самой стены
	along(rng, Z0, Z1, 22, 40, function(side, z)
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(3, 9))
		if rng:NextNumber() < 0.5 then bush(decor, rng, x, z, rng:NextNumber(3, 5), greens) else tuft(decor, rng, x, z, rng:NextNumber(2, 3.5), greens[2]) end
	end)
	specks(decor, rng, Z0, Z1, 30, C(255,240,150), 3, 14, 24)
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- ТРОПИКИ (Z 885..1306.5): факелы, листья через карниз, гибискус, маски
----------------------------------------------------------------
local function tropics()
	local folder = Scenery["2_tropics"]
	clear(folder, "tropics")
	local decor = Instance.new("Model"); decor.Name = "tropics_decor"
	local rng = Random.new(2001)
	local Z0, Z1 = 885, 1306.5
	local greens = { C(70,160,80), C(96,190,90), C(50,130,70) }
	along(rng, Z0, Z1, 4.5, 8, function(side, z)
		local r = rng:NextNumber()
		if r < 0.22 then
			torch(decor, rng, side, z, rng:NextNumber(8, 30))
		elseif r < 0.5 then
			-- пальмовые листья, свесившиеся через карниз
			for k = 1, rng:NextInteger(2, 4) do
				local cf = wallCF(side, z + rng:NextNumber(-5, 5), TOP + 0.8, 0)
				local len = rng:NextNumber(12, 20)
				part(decor, BALL, Vector3.new(3.6, 1.2, len), cf * CFrame.new(0, -len * 0.25, len * 0.3) * CFrame.Angles(math.rad(rng:NextNumber(35, 60)), 0, math.rad(rng:NextNumber(-15, 15))), greens[rng:NextInteger(1, 3)], GRASS)
			end
		elseif r < 0.72 then
			vine(decor, rng, side, z, rng:NextNumber(1, 16), rng:NextNumber(20, 42), C(60,110,50), greens, C(255,80,110))
		elseif r < 0.86 then
			-- тики-маска: щит, глаза, рот
			local y = rng:NextNumber(10, 36)
			local cf = wallCF(side, z, y, 0)
			local h = rng:NextNumber(8, 13)
			part(decor, BALL, Vector3.new(h * 0.7, h, 2.2), cf * CFrame.new(0, 0, 0.8), C(120,84,50), WOOD)
			for s = -1, 1, 2 do
				part(decor, BALL, Vector3.new(h * 0.18, h * 0.14, 0.6), cf * CFrame.new(s * h * 0.18, h * 0.18, 1.4), C(255,210,90), NEON)
			end
			part(decor, BLOCK, Vector3.new(h * 0.36, h * 0.1, 0.5), cf * CFrame.new(0, -h * 0.22, 1.4), C(40,28,24), WOOD)
			part(decor, BLOCK, Vector3.new(h * 0.5, h * 0.12, 0.5), cf * CFrame.new(0, h * 0.42, 1.2), C(220,60,60), WOOD)
		else
			-- гирлянда ракушек: нитка и бусины
			local y = rng:NextNumber(6, 38)
			for k = 0, 8 do
				local cf = wallCF(side, z - 10 + k * 2.5, y - math.sin(k / 8 * math.pi) * 3.2, 0.5)
				part(decor, BALL, Vector3.new(1.7, 1.4, 1.1), cf, (k % 2 == 0) and C(250,232,210) or C(255,180,150), PLASTIC)
			end
		end
	end)
	along(rng, Z0, Z1, 26, 44, function(side, z)
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(3, 8))
		if rng:NextNumber() < 0.5 then rock(decor, rng, x, z, rng:NextNumber(3, 5), C(190,170,130), Enum.Material.Sandstone) else tuft(decor, rng, x, z, rng:NextNumber(2, 4), greens[2]) end
	end)
	specks(decor, rng, Z0, Z1, 24, C(255,240,180), 3, 14, 24)
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- ДЖУНГЛИ (Z 1306.5..1785): лозы сверху, орхидеи, корни, барельефы
----------------------------------------------------------------
local function jungle()
	local folder = Scenery["3_jungle"]
	clear(folder, "jungle")
	local decor = Instance.new("Model"); decor.Name = "jungle_decor"
	local rng = Random.new(3001)
	local Z0, Z1 = 1306.5, 1785
	local greens = { C(40,120,60), C(60,150,70), C(30,100,50), C(90,180,90) }
	along(rng, Z0, Z1, 4.5, 8, function(side, z)
		local r = rng:NextNumber()
		if r < 0.3 then
			strand(decor, rng, side, z, rng:NextNumber(10, 30), C(50,110,50), greens[rng:NextInteger(1, 4)])
		elseif r < 0.5 then
			vine(decor, rng, side, z, rng:NextNumber(1, 6), rng:NextNumber(20, 42), C(48,96,44), greens, nil)
		elseif r < 0.66 then
			patch(decor, rng, side, z, rng:NextNumber(2, 38), rng:NextNumber(5, 12), rng:NextNumber(4, 8), greens)
		elseif r < 0.82 then
			-- орхидея на стене: розетка листьев и три-четыре цветка
			local y = rng:NextNumber(6, 38)
			local cf = wallCF(side, z, y, 0.4)
			for k = 1, 5 do
				part(decor, BALL, Vector3.new(1.8, 5.6, 0.7), cf * CFrame.Angles(0, 0, k * math.pi * 0.4 + 0.4) * CFrame.new(0, 2.4, 0), greens[1], GRASS)
			end
			local tone = ({ C(240,120,200), C(255,170,220), C(250,240,255) })[rng:NextInteger(1, 3)]
			for k = 1, rng:NextInteger(2, 4) do
				local fc = cf * CFrame.new(rng:NextNumber(-3, 3), rng:NextNumber(1, 5), 1.6)
				for p = 0, 4 do
					part(decor, BALL, Vector3.new(1.4, 2.6, 0.4), fc * CFrame.Angles(0, 0, p * math.pi * 0.4) * CFrame.new(0, 1.3, 0), tone, PLASTIC)
				end
				part(decor, BALL, Vector3.new(0.8, 0.8, 0.8), fc * CFrame.new(0, 0, 0.3), C(255,220,90), PLASTIC)
			end
		else
			-- барельеф: каменная плита с рамкой и «лицом»
			local y = rng:NextNumber(8, 36)
			local cf = wallCF(side, z, y, 0)
			local st = C(150,150,140)
			part(decor, BLOCK, Vector3.new(9, 10.5, 1.4), cf * CFrame.new(0, 0, 0.5), st, SLATE)
			part(decor, BLOCK, Vector3.new(7, 8.4, 0.8), cf * CFrame.new(0, 0, 1.4), C(120,122,112), SLATE)
			for s = -1, 1, 2 do part(decor, BLOCK, Vector3.new(1.6, 1.2, 0.6), cf * CFrame.new(s * 1.8, 1.8, 2.0), st, SLATE) end
			part(decor, BLOCK, Vector3.new(3.6, 1.0, 0.6), cf * CFrame.new(0, -2.1, 2.0), st, SLATE)
			part(decor, BLOCK, Vector3.new(1.2, 2.4, 0.6), cf * CFrame.new(0, 0, 2.0), st, SLATE)
			patch(decor, rng, side, z + rng:NextNumber(-3, 3), y + 3, 4, 2, greens)
		end
	end)
	along(rng, Z0, Z1, 26, 44, function(side, z)
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(3, 8))
		if rng:NextNumber() < 0.5 then bush(decor, rng, x, z, rng:NextNumber(3, 6), greens) else tuft(decor, rng, x, z, rng:NextNumber(3, 5), greens[rng:NextInteger(1, 4)]) end
	end)
	specks(decor, rng, Z0, Z1, 50, C(200,255,120), 3, 20, 24)
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- ОКЕАН (Z 1785..2329.5): кораллы на стене, водоросли, ракушки, звёзды
----------------------------------------------------------------
local function ocean()
	local folder = Scenery["4_ocean"]
	clear(folder, "ocean")
	local decor = Instance.new("Model"); decor.Name = "ocean_decor"
	local rng = Random.new(4001)
	local Z0, Z1 = 1785, 2329.5
	local corals = { "coral_red", "coral_p1", "coral_p2", "coral_p3", "coral_p4", "coral_p5" }
	local tints = { C(255,110,120), C(255,170,60), C(200,120,255), C(80,220,200), C(255,220,90), C(120,180,255) }
	along(rng, Z0, Z1, 4.5, 8, function(side, z)
		local r = rng:NextNumber()
		if r < 0.3 then
			-- коралл, растущий из стены: подошва в кладке, наклонён наружу
			local y = rng:NextNumber(4, 38)
			local key = corals[rng:NextInteger(1, #corals)]
			local m = mesh(decor, key, 0, 0, 0, rng:NextNumber(8, 16), (key ~= "coral_red") and tints[rng:NextInteger(1, #tints)] or nil)
			if m then
				local cf = wallCF(side, z, y, -1.4) * CFrame.Angles(math.rad(70), 0, rng:NextNumber(0, 6.28))
				m:PivotTo(cf)
			end
		elseif r < 0.5 then
			-- водоросли вверх по стене
			for k = 1, rng:NextInteger(2, 4) do
				local m = mesh(decor, "seaweed", 0, 0, 0, rng:NextNumber(12, 26), C(60 + rng:NextInteger(0, 40), 160, 110))
				if m then
					local cf = wallCF(side, z + rng:NextNumber(-3, 3), 0, 0.8) * CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), 0, math.rad(rng:NextNumber(-8, 8)))
					m:PivotTo(cf)
				end
			end
		elseif r < 0.68 then
			-- морская звезда на стене
			local y = rng:NextNumber(3, 38)
			local cf = wallCF(side, z, y, 0.3) * CFrame.Angles(0, 0, rng:NextNumber(0, 6.28))
			local tone = ({ C(255,120,80), C(255,170,60), C(230,90,140) })[rng:NextInteger(1, 3)]
			for k = 0, 4 do
				part(decor, BALL, Vector3.new(1.7, 5.0, 0.9), cf * CFrame.Angles(0, 0, k * math.pi * 0.4) * CFrame.new(0, 2.1, 0), tone, PLASTIC)
			end
		elseif r < 0.86 then
			-- усоногие: россыпь белых конусов
			local y = rng:NextNumber(2, 36)
			for k = 1, rng:NextInteger(8, 16) do
				local cf = wallCF(side, z + rng:NextNumber(-6, 6), y + rng:NextNumber(-4, 4), 0.2)
				local d = rng:NextNumber(1.0, 2.2)
				-- трубочка со срезом, а не шар с точкой: тот читался глазом
				part(decor, CYL, Vector3.new(d * 0.9, d, d), cf * CFrame.new(0, 0, d * 0.3) * CFrame.Angles(0, math.pi / 2, 0), C(236,232,220), PLASTIC)
				part(decor, CYL, Vector3.new(0.25, d * 0.55, d * 0.55), cf * CFrame.new(0, 0, d * 0.76) * CFrame.Angles(0, math.pi / 2, 0), C(120,112,108), PLASTIC)
			end
		else
			-- ракушка-гребешок
			local y = rng:NextNumber(3, 38)
			local cf = wallCF(side, z, y, 0.4) * CFrame.Angles(0, 0, rng:NextNumber(-0.5, 0.5))
			local tone = ({ C(250,232,210), C(255,200,180), C(240,220,255) })[rng:NextInteger(1, 3)]
			part(decor, BALL, Vector3.new(6.0, 5.2, 1.4), cf, tone, PLASTIC)
			for k = -2, 2 do
				part(decor, BALL, Vector3.new(0.9, 4.4, 0.6), cf * CFrame.new(k * 1.05, 0.5, 0.55) * CFrame.Angles(0, 0, k * 0.2), tone, PLASTIC)
			end
		end
	end)
	-- пол: кораллы кучкой у самого подножия, редко
	along(rng, Z0, Z1, 28, 46, function(side, z)
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(3, 8))
		for k = 1, rng:NextInteger(1, 3) do
			local key = corals[rng:NextInteger(1, #corals)]
			mesh(decor, key, x + rng:NextNumber(-3, 3), z + rng:NextNumber(-3, 3), rng:NextNumber(0, 6.28), rng:NextNumber(3, 6), (key ~= "coral_red") and tints[rng:NextInteger(1, #tints)] or nil)
		end
	end)
	for k = 1, 50 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(2, 24))
		local d = rng:NextNumber(0.5, 1.4)
		local b = part(decor, BALL, Vector3.new(d, d, d), CFrame.new(x, rng:NextNumber(1, 4.2), zz), C(230,250,255), GLASS)
		b.Transparency = 0.4
	end
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- САКУРА (Z 2329.5..2938.5): фонари на кронштейнах, ветви через карниз, гербы
----------------------------------------------------------------
local function sakura()
	local folder = Scenery["5_sakura"]
	clear(folder, "sakura")
	local decor = Instance.new("Model"); decor.Name = "sakura_decor"
	local rng = Random.new(5001)
	local Z0, Z1 = 2329.5, 2938.5
	local pinks = { C(255,190,210), C(255,160,190), C(250,220,230) }
	along(rng, Z0, Z1, 4.5, 8, function(side, z)
		local r = rng:NextNumber()
		if r < 0.26 then
			-- деревянный фонарь на кронштейне
			local y = rng:NextNumber(12, 34)
			local cf = wallCF(side, z, y, 0)
			part(decor, BLOCK, Vector3.new(1.0, 1.0, 6.0), cf * CFrame.new(0, 0, 3.0), C(80,50,36), WOOD)
			part(decor, BLOCK, Vector3.new(1.0, 4.4, 1.0), cf * CFrame.new(0, -2.0, 0.5), C(80,50,36), WOOD)
			local m = mesh(decor, "lantern_wood", 0, 0, 0, rng:NextNumber(6, 8))
			if m then
				local _, size = m:GetBoundingBox()
				m:PivotTo(cf * CFrame.new(0, -size.Y - 0.3, 5.4) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0))
			end
		elseif r < 0.52 then
			-- ветвь с цветами, перекинутая через карниз
			local cf = wallCF(side, z, TOP + 0.6, 0)
			local len = rng:NextNumber(12, 22)
			local tone = pinks[rng:NextInteger(1, 3)]
			local bcf = cf * CFrame.new(0, -len * 0.2, len * 0.28) * CFrame.Angles(math.rad(rng:NextNumber(40, 65)), 0, math.rad(rng:NextNumber(-20, 20)))
			part(decor, CYL, Vector3.new(len, 1.2, 1.2), bcf * CFrame.Angles(0, math.pi / 2, 0), C(80,56,44), WOOD)
			for k = 1, rng:NextInteger(8, 14) do
				local t = rng:NextNumber(-0.45, 0.45)
				local d = rng:NextNumber(2.4, 4.2)
				part(decor, BALL, Vector3.new(d, d * 0.8, d), bcf * CFrame.new(rng:NextNumber(-1.2, 1.2), rng:NextNumber(-1.2, 1.2), len * t), tone, GRASS)
			end
		elseif r < 0.7 then
			-- герб-мон: круг с лепестками
			local y = rng:NextNumber(10, 38)
			local cf = wallCF(side, z, y, 0.2)
			local tone = ({ C(200,50,60), C(40,40,48), C(230,190,80) })[rng:NextInteger(1, 3)]
			part(decor, CYL, Vector3.new(0.6, 7.6, 7.6), cf * CFrame.Angles(0, math.pi / 2, 0), tone, PLASTIC)
			part(decor, CYL, Vector3.new(0.6, 6.2, 6.2), cf * CFrame.new(0, 0, 0.14) * CFrame.Angles(0, math.pi / 2, 0), C(245,240,230), PLASTIC)
			for k = 0, 4 do
				part(decor, BALL, Vector3.new(1.7, 2.4, 0.5), cf * CFrame.new(0, 0, 0.36) * CFrame.Angles(0, 0, k * math.pi * 0.4) * CFrame.new(0, 1.6, 0), tone, PLASTIC)
			end
		elseif r < 0.86 then
			-- бамбуковые шесты, прислонённые к стене
			for k = 1, rng:NextInteger(2, 3) do
				local h = rng:NextNumber(14, 26)
				local cf = wallCF(side, z + k * 1.4, h / 2, 0.8) * CFrame.Angles(math.rad(6), 0, 0)
				part(decor, CYL, Vector3.new(h, 1.0, 1.0), cf * CFrame.Angles(0, 0, math.rad(90)), C(150,170,90), PLASTIC)
				for n = 1, math.floor(h / 4) do
					part(decor, CYL, Vector3.new(0.3, 1.15, 1.15), cf * CFrame.new(0, -h / 2 + n * 4, 0) * CFrame.Angles(0, 0, math.rad(90)), C(110,130,60), PLASTIC)
				end
			end
		else
			patch(decor, rng, side, z, rng:NextNumber(2, 36), 6, 4, { C(110,170,90), C(140,190,100) })
		end
	end)
	-- лепестки в воздухе у стен и редко на полу
	for k = 1, 60 do
		local side = (k % 2 == 0) and 1 or -1
		local zz = rng:NextNumber(Z0 + 8, Z1 - 8)
		local face = faceAt(side, zz)
		local x = side * (math.abs(face) - rng:NextNumber(2, 20))
		part(decor, BALL, Vector3.new(0.9, 0.15, 0.6), CFrame.new(x, rng:NextNumber(0.1, 18), zz) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0), pinks[rng:NextInteger(1, 3)], PLASTIC)
	end
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- ГРИБЫ (Z 2938.5..3631.5): трутовики, мицелий, бороды мха, слизь, споры
----------------------------------------------------------------
local function mushroom()
	local folder = Scenery["6_mushroom"]
	clear(folder, "mushroom", true)
	local decor = Instance.new("Model"); decor.Name = "mushroom_decor"
	local rng = Random.new(6001)
	local Z0, Z1 = 2938.5, 3631.5
	local shelfTones = { C(214,168,96), C(196,140,76), C(232,206,150), C(176,120,64), C(224,184,120), C(160,104,60) }
	local mossTones = { C(70,140,96), C(96,168,110), C(60,120,92), C(120,190,140) }
	local glow = C(120,240,220)
	local fillers = { "mushroom_red", "mushroom_trio", "mushroom_blue", "mushroom_brown" }
	along(rng, Z0, Z1, 4.5, 8, function(side, z)
		local r = rng:NextNumber()
		if r < 0.34 then
			-- ярусы полок
			local y = rng:NextNumber(4, 30)
			local w = rng:NextNumber(8, 16)
			local lean = rng:NextNumber(-1.2, 1.2)
			for t = 1, rng:NextInteger(2, 4) do
				local lit = rng:NextNumber() < 0.3
				local thick = shelf(decor, rng, side, z + lean * t, y, w * rng:NextNumber(0.7, 1.15), shelfTones[rng:NextInteger(1, #shelfTones)], lit and glow or C(240,226,190), lit and NEON or nil)
				y += thick * 0.6 + rng:NextNumber(3, 6)
				if y > TOP - 3 then break end
			end
		elseif r < 0.52 then
			-- мицелий: светящиеся нити ползут по кладке
			local y = rng:NextNumber(2, 36)
			for k = 1, rng:NextInteger(2, 4) do
				crack(decor, rng, side, z + rng:NextNumber(-3, 3), y, rng:NextNumber(6, 12), glow, 0.35)
			end
		elseif r < 0.7 then
			patch(decor, rng, side, z, rng:NextNumber(2, 38), rng:NextNumber(4, 9), rng:NextNumber(3, 7), mossTones)
		elseif r < 0.84 then
			strand(decor, rng, side, z, rng:NextNumber(8, 22), C(90,150,100), mossTones[2])
		else
			-- капли слизи: стеклянные слёзы на стене
			local y = rng:NextNumber(6, 40)
			for k = 1, rng:NextInteger(3, 6) do
				local cf = wallCF(side, z + rng:NextNumber(-3, 3), y - rng:NextNumber(0, 6), 0.3)
				local d = part(decor, BALL, Vector3.new(1.3, rng:NextNumber(2.4, 4.4), 1.0), cf, C(170,240,210), GLASS)
				d.Transparency = 0.35
			end
		end
	end)
	-- пол: грибочки у подножия, редко и мелко
	along(rng, Z0, Z1, 16, 30, function(side, z)
		local face = faceAt(side, z)
		mesh(decor, fillers[rng:NextInteger(1, #fillers)], side * (math.abs(face) - rng:NextNumber(3, 9)), z, rng:NextNumber(0, 6.28), rng:NextNumber(2.5, 6))
	end)
	specks(decor, rng, Z0, Z1, 90, C(190,255,230), 3, 26, 24)
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- КРИСТАЛЛЫ (Z 3631.5..4419): жеоды в стене, друзы, жилы, сталактиты
----------------------------------------------------------------
local function crystal()
	local folder = Scenery["7_crystal"]
	clear(folder, "crystal", true)
	local decor = Instance.new("Model"); decor.Name = "crystal_decor"
	local rng = Random.new(7001)
	local Z0, Z1 = 3631.5, 4419
	local tints = { C(120,230,255), C(96,170,255), C(178,120,255), C(240,140,220), C(150,255,240), C(200,220,255) }
	local function tint() return tints[rng:NextInteger(1, #tints)] end
	local function shard(cf, size, color, neonish)
		local tpl = Meshes and Meshes:FindFirstChild("crystal_a")
		if not tpl then return nil end
		local m = tpl:Clone()
		m:ScaleTo(m:GetScale() * size / 10)
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Color = color or tint()
				d.Material = neonish and NEON or GLASS
				d.Transparency = neonish and 0.15 or 0.05
				d.Reflectance = 0.15
			end
		end
		m:PivotTo(cf)
		m.Parent = decor
		return m
	end
	along(rng, Z0, Z1, 4.5, 8, function(side, z)
		local r = rng:NextNumber()
		if r < 0.3 then
			-- кристаллы из кладки, подошва в стене, наклонены наружу
			local y = rng:NextNumber(4, 36)
			local col = tint()
			for k = 1, rng:NextInteger(2, 4) do
				local cf = wallCF(side, z + rng:NextNumber(-3, 3), y + rng:NextNumber(-3, 3), -1.6) * CFrame.Angles(math.rad(rng:NextNumber(55, 85)), 0, rng:NextNumber(0, 6.28))
				shard(cf, rng:NextNumber(7, 16), col, k == 1)
			end
		elseif r < 0.48 then
			-- жеода: тёмный карман, внутри друза
			local y = rng:NextNumber(8, 36)
			local rr = rng:NextNumber(5, 9)
			local cf = pocket(decor, rng, side, z, y, rr, C(84,92,124), SLATE)
			local col = tint()
			for k = 1, rng:NextInteger(6, 10) do
				local a = rng:NextNumber(0, 6.28)
				local d = rng:NextNumber(0, rr * 0.7)
				shard(cf * CFrame.new(math.cos(a) * d, math.sin(a) * d * 0.7, -0.6) * CFrame.Angles(math.rad(rng:NextNumber(55, 90)), 0, rng:NextNumber(0, 6.28)), rng:NextNumber(3.5, 7.5), col, k % 2 == 0)
			end
		elseif r < 0.66 then
			-- светящаяся жила по швам
			for k = 1, rng:NextInteger(1, 3) do
				crack(decor, rng, side, z + rng:NextNumber(-4, 4), rng:NextNumber(3, 38), rng:NextNumber(8, 16), tint(), 0.45)
			end
		elseif r < 0.84 then
			-- сталактиты с карниза
			for k = 1, rng:NextInteger(1, 3) do
				local cf = wallCF(side, z + rng:NextNumber(-5, 5), TOP + 0.6, rng:NextNumber(0.5, 2.5)) * CFrame.Angles(math.pi + math.rad(rng:NextNumber(-8, 8)), 0, rng:NextNumber(0, 6.28))
				shard(cf, rng:NextNumber(6, 13), tint(), k == 1)
			end
		else
			-- иней: плоские бледные пятна, не облака
			for k = 1, rng:NextInteger(2, 4) do
				local fr = part(decor, BALL, Vector3.new(rng:NextNumber(4, 9), rng:NextNumber(2.5, 5), 0.5), wallCF(side, z + rng:NextNumber(-4, 4), rng:NextNumber(2, 38), 0.15), C(214,230,252), PLASTIC)
				fr.Transparency = 0.3
			end
		end
	end)
	-- пол: друзы у подножия
	along(rng, Z0, Z1, 20, 36, function(side, z)
		local face = faceAt(side, z)
		local cx = side * (math.abs(face) - rng:NextNumber(3, 9))
		local col = tint()
		for k = 1, rng:NextInteger(2, 3) do
			shard(CFrame.new(cx + rng:NextNumber(-3, 3), 0, z + rng:NextNumber(-3, 3)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), 0, math.rad(rng:NextNumber(-20, 20))), rng:NextNumber(3, 7), col, k == 1)
		end
	end)
	specks(decor, rng, Z0, Z1, 70, C(200,240,255), 3, 30, 24)
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- ВУЛКАН (Z 4419..5301): лавопады, жерла, трещины, капли, угли
----------------------------------------------------------------
local function volcano()
	local folder = Scenery["8_volcano"]
	clear(folder, "volcano", true)
	local decor = Instance.new("Model"); decor.Name = "volcano_decor"
	local rng = Random.new(8001)
	local Z0, Z1 = 4419, 5301
	local LAVA, LAVA_H, CRUST, CRUST_D = C(255,120,30), C(255,196,60), C(52,40,40), C(34,26,26)
	local lights = 0
	local function pool(x, z, r, withLight)
		local n = rng:NextInteger(5, 8)
		for k = 1, n do
			local a = k / n * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
			local d = r * rng:NextNumber(0.25, 0.55)
			local w = r * rng:NextNumber(0.7, 1.1)
			part(decor, BALL, Vector3.new(w, 0.5, w * rng:NextNumber(0.7, 1)), CFrame.new(x + math.cos(a) * d, 0.12, z + math.sin(a) * d) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), (k % 3 == 0) and LAVA_H or LAVA, NEON)
		end
		local m = rng:NextInteger(7, 11)
		for k = 1, m do
			local a = k / m * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
			local d = r * rng:NextNumber(0.95, 1.2)
			local w = r * rng:NextNumber(0.35, 0.6)
			part(decor, BALL, Vector3.new(w, rng:NextNumber(0.8, 1.6), w * rng:NextNumber(0.6, 1)), CFrame.new(x + math.cos(a) * d, 0.25, z + math.sin(a) * d) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), (k % 2 == 0) and CRUST or CRUST_D, Enum.Material.Basalt)
		end
		if withLight and lights < 4 then
			lights += 1
			local core = part(decor, BALL, Vector3.new(1, 1, 1), CFrame.new(x, 2, z), LAVA, NEON)
			core.Transparency = 1
			local l = Instance.new("PointLight"); l.Color = LAVA; l.Range = 42; l.Brightness = 1.2; l.Shadows = false; l.Parent = core
		end
	end
	local function smoke(x, z, y0, h)
		for k = 0, 5 do
			local t = k / 5
			local d = 2.2 + t * 7
			local p = part(decor, BALL, Vector3.new(d, d * 0.85, d), CFrame.new(x + math.sin(t * 5) * 1.5, y0 + t * h, z + math.cos(t * 4) * 1.5), C(96 + k * 12, 92 + k * 12, 92 + k * 12), PLASTIC)
			p.Transparency = 0.45 + t * 0.4
		end
	end
	-- лавопад с жерла в стене до озера у подножия: ЛИСТ, не цепочка шаров
	local function fall(side, z)
		local face = faceAt(side, z)
		local top = rng:NextNumber(18, 32)
		local w = rng:NextNumber(3, 5)
		pocket(decor, rng, side, z, top, w, LAVA_H)
		local h = top - w * 0.4
		local sheet = part(decor, BLOCK, Vector3.new(0.8, h, w * 1.5), CFrame.new(face - side * 3.6, h / 2, z), LAVA, NEON)
		sheet.Transparency = 0.15
		local core = part(decor, BLOCK, Vector3.new(0.5, h * 0.96, w * 0.7), CFrame.new(face - side * 4.0, h / 2, z), LAVA_H, NEON)
		core.Transparency = 0.1
		pool(face - side * rng:NextNumber(8, 11), z, rng:NextNumber(6, 9), true)
		smoke(face - side * 5, z, 3, 26)
	end
	along(rng, Z0, Z1, 4.5, 8, function(side, z)
		local r = rng:NextNumber()
		if r < 0.3 then
			for k = 1, rng:NextInteger(1, 2) do
				crack(decor, rng, side, z + rng:NextNumber(-4, 4), rng:NextNumber(3, 38), rng:NextNumber(8, 18), (k == 1) and LAVA_H or LAVA, 0.45)
			end
		elseif r < 0.48 then
			-- жерло с подтёком вниз
			local y = rng:NextNumber(10, 38)
			pocket(decor, rng, side, z, y, rng:NextNumber(3, 6), LAVA_H)
			local drop = rng:NextNumber(6, 18)
			local d = part(decor, BALL, Vector3.new(2.2, drop, 0.8), wallCF(side, z, y - drop / 2 - 1, 0.3), LAVA, NEON)
			d.Transparency = 0.1
			if rng:NextNumber() < 0.5 then smoke(faceAt(side, z) - side * 3, z, y + 1, 12) end
		elseif r < 0.64 then
			-- капли лавы с карниза: неоновые сталактиты
			for k = 1, rng:NextInteger(2, 4) do
				local len = rng:NextNumber(4, 12)
				local d = part(decor, BALL, Vector3.new(1.4, len, 1.4), wallCF(side, z + rng:NextNumber(-5, 5), TOP - len / 2 + 0.8, rng:NextNumber(0.3, 2.0)), (k == 1) and LAVA_H or LAVA, NEON)
				d.Transparency = 0.1
			end
		elseif r < 0.8 then
			-- тлеющий камень, вросший в кладку
			local y = rng:NextNumber(3, 36)
			local w = rng:NextNumber(5, 11)
			local cf = wallCF(side, z, y, -w * 0.3)
			part(decor, BALL, Vector3.new(w, w * 0.8, w), cf, CRUST, Enum.Material.Basalt)
			for c = 1, rng:NextInteger(1, 3) do
				local cr = part(decor, BALL, Vector3.new(w * 0.7, 0.35, 0.5), cf * CFrame.new(0, rng:NextNumber(-w * 0.2, w * 0.2), w * 0.42) * CFrame.Angles(0, 0, rng:NextNumber(0, 3)), (c == 1) and LAVA_H or LAVA, NEON)
				cr.Transparency = 0.1
			end
		else
			-- обсидиановые шипы из стены
			for k = 1, rng:NextInteger(2, 4) do
				local h = rng:NextNumber(5, 11)
				local cf = wallCF(side, z + rng:NextNumber(-3, 3), rng:NextNumber(4, 38), -0.5) * CFrame.Angles(math.rad(rng:NextNumber(50, 80)), 0, rng:NextNumber(0, 6.28))
				-- не стекло: Glass сам по себе ловит небо и красит чёрное в синий
				part(decor, WEDGE, Vector3.new(h * 0.5, h, h * 0.4), cf * CFrame.new(0, h / 2, 0), C(22,18,24), PLASTIC)
			end
		end
	end)
	-- лавопады по три на стену
	for _, side in ipairs({ 1, -1 }) do
		local zz = Z0 + 80 + (side > 0 and 0 or 120)
		while zz < Z1 - 60 do
			fall(side, zz)
			zz += rng:NextNumber(230, 300)
		end
	end
	-- пол: угли у подножия, редко
	along(rng, Z0, Z1, 22, 40, function(side, z)
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(3, 8))
		local w = rng:NextNumber(2.5, 5)
		local cf = CFrame.new(x, w * 0.3, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		part(decor, BALL, Vector3.new(w, w * 0.7, w * 0.85), cf, CRUST, Enum.Material.Basalt)
		local cr = part(decor, BALL, Vector3.new(w * 0.7, 0.3, 0.45), cf * CFrame.new(0, w * 0.12, 0) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), LAVA_H, NEON)
		cr.Transparency = 0.1
	end)
	specks(decor, rng, Z0, Z1, 70, LAVA, 2, 30, 24)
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
	print(table.concat(report, "  "))
	return table.concat(report, "  ")
end
