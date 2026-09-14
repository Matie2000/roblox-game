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
	-- Декор проходим насквозь, как и всё, что строится здесь деталями:
	-- игрок бежит через кораллы и грибы, не спотыкаясь (владелец:
	-- «декорации все должны быть прозрачными, чтобы игрок мог пробегать
	-- сквозь них»). Шаблон из Store мог прийти твёрдым — снимаем явно.
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide, d.CanTouch = false, false
			if color then d.Color = color end
		end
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
local function crack(decor, rng, side, z, y, len, tone, wid, mat)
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
			local c = part(decor, BLOCK, Vector3.new(wid or 0.5, wid or 0.5, d.Magnitude + 0.3), CFrame.lookAt(p0 + d * 0.5, p1), tone, mat or NEON)
			if not mat then c.Transparency = 0.1 end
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
	local Z0, Z1 = 720, 1095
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
-- ТРОПИКИ = ПУСТЫНЯ (Z 885..1306.5): владелец видит здесь пустыню, и стена
-- одета под неё — солнца и полосы иероглифов в камне, осыпавшаяся
-- штукатурка, ящерицы; у подножия наносы песка, кактусы, амфоры, черепа,
-- перекати-поле, указатели. Пальмовые листья через карниз остались редко —
-- оазис.
----------------------------------------------------------------
local function tropics()
	local folder = Scenery["2_tropics"]
	clear(folder, "tropics")
	local decor = Instance.new("Model"); decor.Name = "tropics_decor"
	local rng = Random.new(2001)
	local Z0, Z1 = 1095, 1516.5
	local SAND, SAND_D, STONE_D, STONE_L = C(232,208,160), C(206,178,132), C(190,160,112), C(240,222,184)
	local CACTUS = { C(84,146,76), C(70,128,66), C(98,160,84) }
	local CLAY, CLAY_D = C(190,110,70), C(150,84,54)
	along(rng, Z0, Z1, 4.5, 8, function(side, z)
		local r = rng:NextNumber()
		if r < 0.16 then
			-- солнце в камне: диск и лучи-клинья
			local y = rng:NextNumber(10, 36)
			local cf = wallCF(side, z, y, 0)
			local rr = rng:NextNumber(3, 5)
			part(decor, CYL, Vector3.new(0.7, rr * 2, rr * 2), cf * CFrame.new(0, 0, 0.35) * CFrame.Angles(0, math.pi / 2, 0), STONE_D, Enum.Material.Sandstone)
			part(decor, CYL, Vector3.new(0.7, rr * 1.3, rr * 1.3), cf * CFrame.new(0, 0, 0.7) * CFrame.Angles(0, math.pi / 2, 0), STONE_L, Enum.Material.Sandstone)
			for k = 0, 7 do
				local a = k / 8 * math.pi * 2
				part(decor, WEDGE, Vector3.new(0.6, rr * 0.9, rr * 0.7), cf * CFrame.Angles(0, 0, a) * CFrame.new(0, rr * 1.45, 0.3) * CFrame.Angles(math.rad(-90), 0, 0), STONE_D, Enum.Material.Sandstone)
			end
		elseif r < 0.36 then
			-- полоса иероглифов: ряд мелких знаков в углублённой ленте
			local y = rng:NextNumber(6, 38)
			local len = rng:NextNumber(10, 22)
			local cf = wallCF(side, z, y, 0)
			part(decor, BLOCK, Vector3.new(len, 4.2, 0.5), cf * CFrame.new(0, 0, 0.2), STONE_D, Enum.Material.Sandstone)
			local x = -len / 2 + 1.6
			while x < len / 2 - 1.2 do
				local kind = rng:NextInteger(1, 4)
				local g = cf * CFrame.new(x, rng:NextNumber(-0.6, 0.6), 0.7)
				if kind == 1 then
					part(decor, BLOCK, Vector3.new(1.0, 2.4, 0.5), g, STONE_L, Enum.Material.Sandstone)
				elseif kind == 2 then
					part(decor, CYL, Vector3.new(0.5, 1.8, 1.8), g * CFrame.Angles(0, math.pi / 2, 0), STONE_L, Enum.Material.Sandstone)
				elseif kind == 3 then
					part(decor, WEDGE, Vector3.new(0.5, 2.0, 1.8), g * CFrame.Angles(math.rad(-90), 0, 0), STONE_L, Enum.Material.Sandstone)
				else
					part(decor, BLOCK, Vector3.new(2.0, 0.6, 0.5), g * CFrame.new(0, 0.8, 0), STONE_L, Enum.Material.Sandstone)
					part(decor, BLOCK, Vector3.new(2.0, 0.6, 0.5), g * CFrame.new(0, -0.8, 0), STONE_L, Enum.Material.Sandstone)
				end
				x += rng:NextNumber(2.4, 3.4)
			end
		elseif r < 0.56 then
			-- осыпавшаяся штукатурка: светлые пятна и тёмные трещины
			local y = rng:NextNumber(4, 38)
			for k = 1, rng:NextInteger(2, 4) do
				part(decor, BALL, Vector3.new(rng:NextNumber(4, 10), rng:NextNumber(3, 6), 0.5), wallCF(side, z + rng:NextNumber(-5, 5), y + rng:NextNumber(-3, 3), 0.1), STONE_L, Enum.Material.Sandstone)
			end
			for k = 1, rng:NextInteger(1, 3) do
				crack(decor, rng, side, z + rng:NextNumber(-4, 4), y + rng:NextNumber(-4, 4), rng:NextNumber(5, 10), C(120,96,66), 0.3, Enum.Material.Sandstone)
			end
		elseif r < 0.68 then
			-- ящерица на стене: тело, голова, хвост, лапки
			local y = rng:NextNumber(4, 36)
			local cf = wallCF(side, z, y, 0.4) * CFrame.Angles(0, 0, rng:NextNumber(0, 6.28))
			local tone = ({ C(230,150,80), C(200,170,90), C(120,170,90) })[rng:NextInteger(1, 3)]
			part(decor, BALL, Vector3.new(1.6, 4.2, 1.0), cf, tone, PLASTIC)
			part(decor, BALL, Vector3.new(1.3, 1.6, 0.9), cf * CFrame.new(0, 2.8, 0), tone, PLASTIC)
			part(decor, BALL, Vector3.new(0.6, 4.0, 0.5), cf * CFrame.new(0.4, -3.8, 0) * CFrame.Angles(0, 0, 0.3), tone, PLASTIC)
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					part(decor, BALL, Vector3.new(1.8, 0.5, 0.5), cf * CFrame.new(sx * 1.2, sy * 1.3, 0) * CFrame.Angles(0, 0, sx * sy * 0.5), tone, PLASTIC)
				end
			end
		elseif r < 0.8 then
			-- пальмовые листья через карниз: оазис, редко
			for k = 1, rng:NextInteger(2, 3) do
				local cf = wallCF(side, z + rng:NextNumber(-5, 5), TOP + 0.8, 0)
				local len = rng:NextNumber(12, 20)
				part(decor, BALL, Vector3.new(3.6, 1.2, len), cf * CFrame.new(0, -len * 0.25, len * 0.3) * CFrame.Angles(math.rad(rng:NextNumber(35, 60)), 0, math.rad(rng:NextNumber(-15, 15))), CACTUS[rng:NextInteger(1, 3)], GRASS)
			end
		else
			-- нанос песка у подножия
			local w = rng:NextNumber(8, 18)
			local face = faceAt(side, z)
			part(decor, BALL, Vector3.new(w * 0.6, rng:NextNumber(2, 4), w), CFrame.new(face - side * w * 0.2, 0.2, z) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0), SAND, Enum.Material.Sand)
		end
	end)
	-- пол у стены: кактусы, амфоры, черепа, перекати-поле, указатели, сухая трава
	along(rng, Z0, Z1, 10, 18, function(side, z)
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(4, 12))
		local r = rng:NextNumber()
		if r < 0.3 then
			-- сагуаро: ствол и рука-другая
			local h = rng:NextNumber(7, 14)
			local d = rng:NextNumber(2.2, 3.2)
			local tone = CACTUS[rng:NextInteger(1, 3)]
			part(decor, CYL, Vector3.new(h, d, d), CFrame.new(x, h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), tone, GRASS)
			part(decor, BALL, Vector3.new(d, d, d), CFrame.new(x, h, z), tone, GRASS)
			for k = 1, rng:NextInteger(1, 2) do
				local sx = (k == 1) and 1 or -1
				local ay = h * rng:NextNumber(0.4, 0.65)
				local reach = d * 1.6
				part(decor, CYL, Vector3.new(reach, d * 0.7, d * 0.7), CFrame.new(x + sx * reach / 2, ay, z), tone, GRASS)
				local up = rng:NextNumber(3, 6)
				part(decor, CYL, Vector3.new(up, d * 0.7, d * 0.7), CFrame.new(x + sx * reach, ay + up / 2, z) * CFrame.Angles(0, 0, math.rad(90)), tone, GRASS)
				part(decor, BALL, Vector3.new(d * 0.7, d * 0.7, d * 0.7), CFrame.new(x + sx * reach, ay + up, z), tone, GRASS)
			end
			if rng:NextNumber() < 0.4 then part(decor, BALL, Vector3.new(1.6, 1.2, 1.6), CFrame.new(x, h + d * 0.4, z), C(255,120,140), PLASTIC) end
		elseif r < 0.45 then
			-- бочковидный кактус с цветком
			local d = rng:NextNumber(3, 5)
			part(decor, BALL, Vector3.new(d, d * 0.85, d), CFrame.new(x, d * 0.4, z), CACTUS[2], GRASS)
			for k = 0, 7 do
				local a = k / 8 * math.pi * 2
				part(decor, BALL, Vector3.new(0.4, d * 0.8, 0.5), CFrame.new(x + math.cos(a) * d * 0.5, d * 0.42, z + math.sin(a) * d * 0.5) * CFrame.Angles(0, -a, 0), C(60,110,58), GRASS)
			end
			part(decor, BALL, Vector3.new(1.8, 1.0, 1.8), CFrame.new(x, d * 0.85, z), C(255,200,70), PLASTIC)
		elseif r < 0.6 then
			-- амфоры
			for k = 1, rng:NextInteger(1, 3) do
				local h = rng:NextNumber(3, 5.5)
				local px, pz = x + rng:NextNumber(-3, 3), z + rng:NextNumber(-3, 3)
				local tone = (k % 2 == 0) and CLAY or CLAY_D
				part(decor, BALL, Vector3.new(h * 0.7, h * 0.8, h * 0.7), CFrame.new(px, h * 0.42, pz), tone, PLASTIC)
				part(decor, CYL, Vector3.new(h * 0.35, h * 0.32, h * 0.32), CFrame.new(px, h * 0.85, pz) * CFrame.Angles(0, 0, math.rad(90)), tone, PLASTIC)
				part(decor, CYL, Vector3.new(0.4, h * 0.42, h * 0.42), CFrame.new(px, h * 1.02, pz) * CFrame.Angles(0, 0, math.rad(90)), CLAY_D, PLASTIC)
			end
		elseif r < 0.7 then
			-- череп с рогами
			local cf = CFrame.new(x, 1.2, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			part(decor, BALL, Vector3.new(3.2, 2.4, 3.6), cf, C(240,232,214), PLASTIC)
			part(decor, BALL, Vector3.new(2.0, 1.4, 2.0), cf * CFrame.new(0, -0.5, 2.0), C(240,232,214), PLASTIC)
			for sx = -1, 1, 2 do
				part(decor, BALL, Vector3.new(0.8, 0.7, 0.5), cf * CFrame.new(sx * 0.8, 0.3, 1.6), C(60,50,40), PLASTIC)
				part(decor, CYL, Vector3.new(3.0, 0.7, 0.7), cf * CFrame.new(sx * 2.8, 0.6, -0.4) * CFrame.Angles(0, 0, sx * math.rad(20)), C(210,196,170), PLASTIC)
			end
		elseif r < 0.8 then
			-- перекати-поле: клубок веток
			local d = rng:NextNumber(3, 5)
			local cf = CFrame.new(x, d / 2, z)
			for k = 1, 8 do
				part(decor, CYL, Vector3.new(d, 0.3, 0.3), cf * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), rng:NextNumber(0, 3)), C(150,120,70), WOOD)
			end
		elseif r < 0.9 then
			-- указатель: столб и две стрелки
			local h = rng:NextNumber(6, 9)
			part(decor, CYL, Vector3.new(h, 0.8, 0.8), CFrame.new(x, h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), C(120,90,56), WOOD)
			for k = 0, 1 do
				local yaw = rng:NextNumber(0, 6.28)
				part(decor, BLOCK, Vector3.new(5, 1.2, 0.5), CFrame.new(x, h - 1 - k * 1.8, z) * CFrame.Angles(0, yaw, 0) * CFrame.new(2, 0, 0), C(160,124,80), WOOD)
				part(decor, WEDGE, Vector3.new(0.5, 1.2, 1.0), CFrame.new(x, h - 1 - k * 1.8, z) * CFrame.Angles(0, yaw, 0) * CFrame.new(5.0, 0, 0) * CFrame.Angles(0, math.rad(90), 0), C(160,124,80), WOOD)
			end
		else
			tuft(decor, rng, x, z, rng:NextNumber(2, 4), C(200,180,100))
			rock(decor, rng, x + 3, z + 2, rng:NextNumber(2.5, 5), C(190,170,130), Enum.Material.Sandstone)
		end
	end)
	specks(decor, rng, Z0, Z1, 20, C(255,240,180), 3, 14, 20)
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
	local Z0, Z1 = 1516.5, 1995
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
	local Z0, Z1 = 1995, 2539.5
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
	local Z0, Z1 = 2539.5, 3148.5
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
	local Z0, Z1 = 3148.5, 3841.5
	local shelfTones = { C(214,168,96), C(196,140,76), C(232,206,150), C(176,120,64), C(224,184,120), C(160,104,60) }
	local mossTones = { C(70,140,96), C(96,168,110), C(60,120,92), C(120,190,140) }
	local glow = C(120,240,220)
	local fillers = { "mushroom_red", "mushroom_trio", "mushroom_blue", "mushroom_brown" }
	along(rng, Z0, Z1, 4.5, 8, function(side, z)
		local r = rng:NextNumber()
		if r < 0.16 then
			-- ярусы полок: крупные и редкие, по просьбе владельца
			local y = rng:NextNumber(4, 26)
			local w = rng:NextNumber(16, 28)
			local lean = rng:NextNumber(-1.6, 1.6)
			for t = 1, rng:NextInteger(2, 3) do
				local lit = rng:NextNumber() < 0.3
				local thick = shelf(decor, rng, side, z + lean * t, y, w * rng:NextNumber(0.7, 1.1), shelfTones[rng:NextInteger(1, #shelfTones)], lit and glow or C(240,226,190), lit and NEON or nil)
				y += thick * 0.6 + rng:NextNumber(4, 8)
				if y > TOP - 4 then break end
			end
		elseif r < 0.4 then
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
	-- пол у стены: грибные домики, пни с грибами, брёвна, улитки, фонарные
	-- столбы, светящиеся лужи — крупное и не из набора игры
	local capTones = { C(214,120,70), C(120,88,150), C(96,150,170), C(220,180,90), C(180,80,100) }
	along(rng, Z0, Z1, 12, 22, function(side, z)
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(5, 14))
		local r = rng:NextNumber()
		if r < 0.22 then
			-- грибной домик: ножка-дом с дверью и окном, шляпка-крыша
			local h = rng:NextNumber(9, 14)
			local cap = capTones[rng:NextInteger(1, #capTones)]
			-- дверь и окно смотрят в коридор: та же рама, что у wallCF
			local yaw = (side > 0) and -math.pi / 2 or math.pi / 2
			local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
			part(decor, CYL, Vector3.new(h * 0.62, h * 0.55, h * 0.55), cf * CFrame.new(0, h * 0.31, 0) * CFrame.Angles(0, 0, math.rad(90)), C(240,226,196), PLASTIC)
			part(decor, BALL, Vector3.new(h * 1.1, h * 0.55, h * 1.1), cf * CFrame.new(0, h * 0.72, 0), cap, PLASTIC)
			for k = 1, rng:NextInteger(3, 5) do
				local a = rng:NextNumber(0, 6.28)
				local d = rng:NextNumber(0.2, 0.45) * h
				part(decor, BALL, Vector3.new(1.6, 0.8, 1.6), cf * CFrame.new(math.cos(a) * d, h * 0.72 + h * 0.25 * (1 - (d / (h * 0.55)) ^ 2), math.sin(a) * d), C(250,246,236), PLASTIC)
			end
			part(decor, BLOCK, Vector3.new(2.2, 3.4, 0.5), cf * CFrame.new(0, 1.7, h * 0.27), C(120,80,50), WOOD)
			part(decor, BALL, Vector3.new(2.2, 2.2, 0.5), cf * CFrame.new(0, 3.4, h * 0.27), C(120,80,50), WOOD)
			local win = part(decor, CYL, Vector3.new(0.5, 1.8, 1.8), cf * CFrame.new(h * 0.18, h * 0.42, h * 0.24) * CFrame.Angles(0, math.pi / 2, 0), C(255,236,160), NEON)
			win.Transparency = 0.2
		elseif r < 0.4 then
			-- пень с грибами и мхом
			local d = rng:NextNumber(5, 8)
			part(decor, CYL, Vector3.new(3.2, d, d), CFrame.new(x, 1.6, z) * CFrame.Angles(0, 0, math.rad(90)), C(96,70,50), WOOD)
			part(decor, CYL, Vector3.new(0.4, d * 0.8, d * 0.8), CFrame.new(x, 3.35, z) * CFrame.Angles(0, 0, math.rad(90)), C(150,116,80), WOOD)
			part(decor, BALL, Vector3.new(d * 0.7, 1.4, d * 0.5), CFrame.new(x + d * 0.3, 3.4, z), mossTones[2], GRASS)
			for k = 1, rng:NextInteger(2, 4) do
				mesh(decor, fillers[rng:NextInteger(1, #fillers)], x + rng:NextNumber(-d * 0.3, d * 0.3), z + rng:NextNumber(-d * 0.3, d * 0.3), rng:NextNumber(0, 6.28), rng:NextNumber(2, 4), nil, 3.3)
			end
		elseif r < 0.56 then
			-- бревно с грибами
			local len = rng:NextNumber(12, 20)
			local cf = CFrame.new(x, 2.2, z) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0)
			part(decor, CYL, Vector3.new(len, 4.4, 4.4), cf, C(78,56,44), WOOD)
			part(decor, CYL, Vector3.new(len * 0.3, 4.5, 4.5), cf * CFrame.new(len * 0.2, 0, 0), C(62,44,34), WOOD)
			for k = 1, rng:NextInteger(3, 5) do
				local at = cf * CFrame.new(rng:NextNumber(-len * 0.4, len * 0.4), 2.2, rng:NextNumber(-0.8, 0.8))
				mesh(decor, fillers[rng:NextInteger(1, #fillers)], at.X, at.Z, rng:NextNumber(0, 6.28), rng:NextNumber(2, 4), nil, at.Y)
			end
		elseif r < 0.7 then
			-- улитка с раковиной
			local d = rng:NextNumber(4, 7)
			local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			part(decor, BALL, Vector3.new(d * 1.4, d * 0.5, d * 0.6), cf * CFrame.new(0, d * 0.25, 0), C(200,180,120), PLASTIC)
			part(decor, BALL, Vector3.new(d, d, d * 0.7), cf * CFrame.new(-d * 0.2, d * 0.6, 0), capTones[rng:NextInteger(1, #capTones)], PLASTIC)
			part(decor, BALL, Vector3.new(d * 0.5, d * 0.5, d * 0.35), cf * CFrame.new(-d * 0.2, d * 0.6, d * 0.3), C(250,240,220), PLASTIC)
			for sx = -1, 1, 2 do
				part(decor, CYL, Vector3.new(d * 0.5, 0.35, 0.35), cf * CFrame.new(d * 0.65, d * 0.55, sx * 0.4) * CFrame.Angles(0, 0, math.rad(60)), C(200,180,120), PLASTIC)
				part(decor, BALL, Vector3.new(0.7, 0.7, 0.7), cf * CFrame.new(d * 0.78, d * 0.78, sx * 0.4), C(40,30,30), PLASTIC)
			end
		elseif r < 0.84 then
			-- фонарный столб со светящейся шляпкой
			local h = rng:NextNumber(8, 12)
			part(decor, CYL, Vector3.new(h, 0.9, 0.9), CFrame.new(x, h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), C(90,66,48), WOOD)
			local lamp = part(decor, BALL, Vector3.new(4.2, 2.4, 4.2), CFrame.new(x, h + 0.8, z), glow, NEON)
			lamp.Transparency = 0.15
			part(decor, BALL, Vector3.new(4.6, 1.2, 4.6), CFrame.new(x, h + 1.6, z), capTones[2], PLASTIC)
		else
			-- светящаяся лужа и мох
			local w = rng:NextNumber(6, 11)
			local pool = part(decor, CYL, Vector3.new(0.3, w, w * 0.8), CFrame.new(x, 0.18, z) * CFrame.Angles(0, rng:NextNumber(0, 3), math.rad(90)), C(140,230,210), NEON)
			pool.Transparency = 0.5
			part(decor, BALL, Vector3.new(w * 0.8, 1.2, w * 0.6), CFrame.new(x + w * 0.5, 0.1, z + 2), mossTones[1], GRASS)
		end
	end)
	-- крупное: гигантские зонтики, грибные арки, дуплистые брёвна — раз в
	-- полсотни студов, у стены, чтобы локация не читалась пустой
	local function giant(x, z, h, cap, stem)
		local d = h * 0.22
		part(decor, CYL, Vector3.new(h * 0.62, d, d), CFrame.new(x, h * 0.31, z) * CFrame.Angles(0, 0, math.rad(90)), stem, PLASTIC)
		part(decor, BALL, Vector3.new(d * 1.4, d * 0.8, d * 1.4), CFrame.new(x, 0.3, z), stem, PLASTIC)
		part(decor, BALL, Vector3.new(h * 0.95, h * 0.42, h * 0.95), CFrame.new(x, h * 0.66, z), cap, PLASTIC)
		part(decor, BALL, Vector3.new(h * 0.86, h * 0.2, h * 0.86), CFrame.new(x, h * 0.6, z), C(240,226,196), PLASTIC)
		for k = 1, rng:NextInteger(5, 9) do
			local a = rng:NextNumber(0, 6.28)
			local r = rng:NextNumber(0.1, 0.42) * h
			local sp = rng:NextNumber(1.6, 3.2)
			part(decor, BALL, Vector3.new(sp, sp * 0.45, sp), CFrame.new(x + math.cos(a) * r, h * 0.66 + h * 0.2 * math.sqrt(math.max(0, 1 - (r / (h * 0.47)) ^ 2)), z + math.sin(a) * r), C(250,246,236), PLASTIC)
		end
	end
	local bigTones = { C(96,150,210), C(214,120,70), C(140,90,170), C(80,170,160), C(220,170,80) }
	local zb = Z0 + 40
	local i = 0
	while zb < Z1 - 40 do
		local side = (i % 2 == 0) and 1 or -1
		local face = faceAt(side, zb)
		local r = rng:NextNumber()
		if r < 0.45 then
			giant(side * (math.abs(face) - rng:NextNumber(9, 14)), zb, rng:NextNumber(18, 30), bigTones[rng:NextInteger(1, #bigTones)], C(236,222,196))
			giant(side * (math.abs(face) - rng:NextNumber(5, 9)), zb + rng:NextNumber(-12, 12), rng:NextNumber(9, 14), bigTones[rng:NextInteger(1, #bigTones)], C(236,222,196))
		elseif r < 0.75 then
			-- арка: два стебля навстречу, шляпки сомкнуты над проходом вдоль стены
			local h = rng:NextNumber(18, 24)
			local cap = bigTones[rng:NextInteger(1, #bigTones)]
			local x0, x1 = side * (math.abs(face) - 4), side * (math.abs(face) - 18)
			for k, px in ipairs({ x0, x1 }) do
				local lean = (k == 1) and -side or side
				local cf = CFrame.new(px, 0, zb) * CFrame.Angles(0, 0, lean * math.rad(18))
				part(decor, CYL, Vector3.new(h, 4.2, 4.2), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), C(236,222,196), PLASTIC)
				part(decor, BALL, Vector3.new(14, 6, 14), cf * CFrame.new(0, h + 1, 0), cap, PLASTIC)
				part(decor, BALL, Vector3.new(12, 3, 12), cf * CFrame.new(0, h, 0), C(240,226,196), PLASTIC)
			end
		else
			-- дуплистое бревно вдоль стены
			local len = rng:NextNumber(20, 30)
			local cf = CFrame.new(side * (math.abs(face) - 9), 4.2, zb) * CFrame.Angles(0, math.rad(90 + rng:NextNumber(-8, 8)), 0)
			part(decor, CYL, Vector3.new(len, 8.4, 8.4), cf, C(84,60,46), WOOD)
			part(decor, CYL, Vector3.new(len + 0.4, 5.6, 5.6), cf, C(30,22,20), WOOD)
			part(decor, BALL, Vector3.new(len * 0.5, 2.4, 7), cf * CFrame.new(0, 3.6, 0), mossTones[1], GRASS)
			for k = 1, 3 do
				local at = cf * CFrame.new(rng:NextNumber(-len * 0.4, len * 0.4), 4.2, rng:NextNumber(-2, 2))
				mesh(decor, fillers[rng:NextInteger(1, #fillers)], at.X, at.Z, rng:NextNumber(0, 6.28), rng:NextNumber(3, 5), nil, at.Y)
			end
		end
		zb += rng:NextNumber(48, 64)
		i += 1
	end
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
	local Z0, Z1 = 3841.5, 4629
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
				d.CanCollide, d.CanTouch = false, false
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
	-- пол у стены: рудник — крепи, вагонетка на рельсах, кирки, большие друзы,
	-- сталагмиты, жеоды-валуны, фонари на столбах
	local rockTones = { C(126,134,168), C(108,116,152), C(140,148,184) }
	local WOODT, WOODD = C(120,90,58), C(90,66,42)
	along(rng, Z0, Z1, 12, 22, function(side, z)
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(4, 14))
		local r = rng:NextNumber()
		if r < 0.18 then
			-- крепь: два столба и перекладина у стены
			local h = rng:NextNumber(12, 20)
			local px = side * (math.abs(face) - 3.2)
			for k = -1, 1, 2 do
				part(decor, BLOCK, Vector3.new(1.6, h, 1.6), CFrame.new(px, h / 2, z + k * 5), WOODT, WOOD)
			end
			part(decor, BLOCK, Vector3.new(2.0, 1.6, 13), CFrame.new(px, h + 0.6, z), WOODD, WOOD)
			part(decor, BLOCK, Vector3.new(1.2, 1.2, 7), CFrame.new(px, h * 0.55, z) * CFrame.Angles(math.rad(35), 0, 0), WOODD, WOOD)
		elseif r < 0.34 then
			-- вагонетка на рельсах с самоцветами
			local yaw = (side > 0) and 0 or math.pi
			local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw + rng:NextNumber(-0.15, 0.15), 0)
			for k = -1, 1, 2 do
				part(decor, BLOCK, Vector3.new(0.5, 0.5, 22), cf * CFrame.new(k * 2.2, 0.35, 0), C(90,90,100), Enum.Material.Metal)
			end
			for k = -4, 4 do
				part(decor, BLOCK, Vector3.new(6, 0.4, 1.0), cf * CFrame.new(0, 0.15, k * 2.4), WOODD, WOOD)
			end
			part(decor, BLOCK, Vector3.new(4.6, 3.2, 6.4), cf * CFrame.new(0, 2.8, 0), C(70,60,66), Enum.Material.Metal)
			part(decor, BLOCK, Vector3.new(5.0, 0.4, 6.8), cf * CFrame.new(0, 4.4, 0), C(90,80,86), Enum.Material.Metal)
			for k = -1, 1, 2 do
				for j = -1, 1, 2 do
					part(decor, CYL, Vector3.new(0.6, 1.6, 1.6), cf * CFrame.new(k * 2.5, 0.9, j * 2.2), C(50,46,50), Enum.Material.Metal)
				end
			end
			local col = tint()
			for k = 1, 5 do
				shard(cf * CFrame.new(rng:NextNumber(-1.4, 1.4), 4.4, rng:NextNumber(-2.2, 2.2)) * CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-25, 25))), rng:NextNumber(1.6, 3.2), col, k == 1)
			end
		elseif r < 0.5 then
			-- большая друза
			local col = tint()
			for k = 1, rng:NextInteger(3, 5) do
				shard(CFrame.new(x + rng:NextNumber(-4, 4), 0, z + rng:NextNumber(-4, 4)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), 0, math.rad(rng:NextNumber(-25, 25))), rng:NextNumber(6, 16), col, k == 1)
			end
		elseif r < 0.64 then
			-- сталагмиты
			for k = 1, rng:NextInteger(2, 4) do
				local h = rng:NextNumber(6, 16)
				local w = h * rng:NextNumber(0.35, 0.5)
				local px, pz = x + rng:NextNumber(-4, 4), z + rng:NextNumber(-4, 4)
				local tone = rockTones[rng:NextInteger(1, 3)]
				part(decor, BALL, Vector3.new(w, h * 0.7, w), CFrame.new(px, h * 0.28, pz), tone, SLATE)
				part(decor, BALL, Vector3.new(w * 0.55, h, w * 0.55), CFrame.new(px, h * 0.5, pz), tone, SLATE)
			end
		elseif r < 0.78 then
			-- жеода-валун: тёмный камень, сверху друза
			local d = rng:NextNumber(5, 9)
			part(decor, BALL, Vector3.new(d, d * 0.8, d * 0.9), CFrame.new(x, d * 0.35, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), C(70,74,96), SLATE)
			local col = tint()
			for k = 1, rng:NextInteger(3, 5) do
				shard(CFrame.new(x + rng:NextNumber(-d * 0.3, d * 0.3), d * 0.7, z + rng:NextNumber(-d * 0.3, d * 0.3)) * CFrame.Angles(math.rad(rng:NextNumber(-30, 30)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-30, 30))), rng:NextNumber(2, 4.5), col, k == 1)
			end
		elseif r < 0.9 then
			-- фонарь на столбе: кристалл в клетке
			local h = rng:NextNumber(8, 12)
			part(decor, CYL, Vector3.new(h, 0.9, 0.9), CFrame.new(x, h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), WOODD, WOOD)
			part(decor, BLOCK, Vector3.new(2.6, 0.5, 2.6), CFrame.new(x, h + 0.2, z), C(70,66,70), Enum.Material.Metal)
			shard(CFrame.new(x, h + 0.5, z), 3.2, tint(), true)
			part(decor, BLOCK, Vector3.new(2.6, 0.5, 2.6), CFrame.new(x, h + 3.9, z), C(70,66,70), Enum.Material.Metal)
		else
			-- кирка у стены и куча породы
			local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			part(decor, CYL, Vector3.new(6, 0.6, 0.6), cf * CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, math.rad(70)), WOODT, WOOD)
			part(decor, BLOCK, Vector3.new(4.2, 0.8, 0.8), cf * CFrame.new(1.0, 5.8, 0), C(90,90,100), Enum.Material.Metal)
			for k = 1, rng:NextInteger(3, 6) do
				rock(decor, rng, x + rng:NextNumber(-3, 3), z + rng:NextNumber(-3, 3), rng:NextNumber(1.5, 3), C(70,74,96), SLATE)
			end
		end
	end)
	-- крупное: шпили кристаллов, каменные арки, гроты-жеоды, порталы штолен,
	-- колонны от пола до карниза
	local zb = Z0 + 40
	local i = 0
	while zb < Z1 - 40 do
		local side = (i % 2 == 0) and 1 or -1
		local face = faceAt(side, zb)
		local r = rng:NextNumber()
		if r < 0.3 then
			local col = tint()
			for k = 1, rng:NextInteger(3, 5) do
				shard(CFrame.new(side * (math.abs(face) - rng:NextNumber(5, 15)), 0, zb + rng:NextNumber(-8, 8)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(math.rad(rng:NextNumber(-15, 15)), 0, math.rad(rng:NextNumber(-15, 15))), rng:NextNumber(16, 30), col, k == 1)
			end
		elseif r < 0.55 then
			-- каменная арка вдоль стены с кристаллами по своду
			local x0, x1 = side * (math.abs(face) - 4), side * (math.abs(face) - 18)
			local h = rng:NextNumber(16, 22)
			for _, px in ipairs({ x0, x1 }) do
				part(decor, BALL, Vector3.new(7, h * 0.75, 7), CFrame.new(px, h * 0.3, zb), rockTones[1], SLATE)
				part(decor, BALL, Vector3.new(5, h, 5), CFrame.new(px, h * 0.5, zb), rockTones[2], SLATE)
			end
			local prev = Vector3.new(x0, h - 1, zb)
			for k = 1, 6 do
				local t = k / 6
				local at = Vector3.new(x0 + (x1 - x0) * t, h - 1 + math.sin(t * math.pi) * 6, zb)
				local d = at - prev
				part(decor, BALL, Vector3.new(4.6, 4.6, d.Magnitude + 2), CFrame.lookAt(prev + d * 0.5, at), rockTones[3], SLATE)
				if k % 2 == 0 then shard(CFrame.new(at) * CFrame.Angles(math.pi, 0, rng:NextNumber(0, 6.28)), rng:NextNumber(4, 7), tint(), true) end
				prev = at
			end
		elseif r < 0.75 then
			-- грот: полусфера камня к стене, внутри друза
			local rr = rng:NextNumber(10, 15)
			local cx = side * (math.abs(face) - rr * 0.5)
			part(decor, BALL, Vector3.new(rr * 2, rr * 1.4, rr * 2), CFrame.new(cx, rr * 0.2, zb), rockTones[2], SLATE)
			part(decor, BALL, Vector3.new(rr * 1.5, rr * 1.0, rr * 1.5), CFrame.new(cx - side * rr * 0.35, rr * 0.25, zb), C(14,12,18), Enum.Material.Basalt)
			local col = tint()
			for k = 1, rng:NextInteger(5, 8) do
				shard(CFrame.new(cx - side * rr * rng:NextNumber(0.3, 0.7), 0, zb + rng:NextNumber(-rr * 0.5, rr * 0.5)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), 0, 0), rng:NextNumber(4, 9), col, k % 2 == 0)
			end
		elseif r < 0.9 then
			-- портал штольни: брус, за ним тьма
			local px = side * (math.abs(face) - 2.4)
			local h = rng:NextNumber(14, 18)
			part(decor, BLOCK, Vector3.new(4.6, h * 0.9, 12), CFrame.new(px, h * 0.45, zb), C(10,8,12), Enum.Material.Basalt)
			for k = -1, 1, 2 do
				part(decor, BLOCK, Vector3.new(2.2, h, 2.2), CFrame.new(px - side * 2.8, h / 2, zb + k * 6.4), WOODT, WOOD)
			end
			part(decor, BLOCK, Vector3.new(2.6, 2.2, 16), CFrame.new(px - side * 2.8, h + 0.8, zb), WOODD, WOOD)
			part(decor, BLOCK, Vector3.new(2.0, 1.4, 9), CFrame.new(px - side * 2.8, h - 3.4, zb), WOODD, WOOD)
			shard(CFrame.new(px - side * 3.4, h + 1.9, zb), 3.6, tint(), true)
		else
			-- колонна от пола до карниза
			local px = side * (math.abs(face) - rng:NextNumber(6, 12))
			part(decor, BALL, Vector3.new(9, 30, 9), CFrame.new(px, 12, zb), rockTones[1], SLATE)
			part(decor, BALL, Vector3.new(7, 30, 7), CFrame.new(px, 30, zb), rockTones[2], SLATE)
			part(decor, BALL, Vector3.new(12, 10, 12), CFrame.new(px, 2, zb), rockTones[3], SLATE)
		end
		zb += rng:NextNumber(48, 64)
		i += 1
	end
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
	local Z0, Z1 = 4629, 5511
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
	-- пол у стены: столбы базальта, обгорелые деревья, обсидиановые монолиты,
	-- жерла с дымом и серной коркой, озёра, крупные угли
	local function column(x, z, w, h, yaw)
		for k = 0, 2 do
			part(decor, BLOCK, Vector3.new(w, h, w * 0.577), CFrame.new(x, h / 2, z) * CFrame.Angles(0, yaw + k * math.pi / 3, 0), (k == 1) and C(58,48,48) or C(66,54,54), Enum.Material.Basalt)
		end
		if rng:NextNumber() < 0.3 then
			local cap = part(decor, CYL, Vector3.new(0.3, w * 0.9, w * 0.9), CFrame.new(x, h + 0.1, z) * CFrame.Angles(0, 0, math.rad(90)), LAVA, NEON)
			cap.Transparency = 0.2
		end
	end
	along(rng, Z0, Z1, 12, 22, function(side, z)
		local face = faceAt(side, z)
		local x = side * (math.abs(face) - rng:NextNumber(4, 14))
		local r = rng:NextNumber()
		if r < 0.2 then
			local n = rng:NextInteger(4, 8)
			for k = 1, n do
				local a = k / n * math.pi * 2
				local d = rng:NextNumber(0, 6)
				column(x + math.cos(a) * d, z + math.sin(a) * d, rng:NextNumber(3, 4.6), rng:NextNumber(4, 16), rng:NextNumber(0, 1))
			end
		elseif r < 0.36 then
			-- обгорелое дерево: чёрный ствол, три голые ветки
			local h = rng:NextNumber(10, 18)
			local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			part(decor, CYL, Vector3.new(h, 2.4, 2.4), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), C(30,24,24), WOOD)
			for k = 1, 3 do
				local a = k * 2.1
				local len = rng:NextNumber(5, 9)
				local by = h * rng:NextNumber(0.55, 0.9)
				part(decor, CYL, Vector3.new(len, 1.2, 1.2), cf * CFrame.new(0, by, 0) * CFrame.Angles(0, a, math.rad(rng:NextNumber(30, 55))) * CFrame.new(len / 2, 0, 0), C(36,28,28), WOOD)
			end
			local ember = part(decor, BALL, Vector3.new(1.2, 1.2, 1.2), cf * CFrame.new(0.6, h * 0.5, 1.0), LAVA, NEON)
			ember.Transparency = 0.2
		elseif r < 0.5 then
			-- обсидиановый монолит
			local h = rng:NextNumber(8, 16)
			part(decor, WEDGE, Vector3.new(h * 0.45, h, h * 0.35), CFrame.new(x, h / 2, z) * CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-10, 10))), C(22,18,24), PLASTIC)
			part(decor, WEDGE, Vector3.new(h * 0.3, h * 0.6, h * 0.25), CFrame.new(x + 2, h * 0.3, z + 1.5) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(12)), C(28,22,30), PLASTIC)
		elseif r < 0.66 then
			-- жерло с дымом и серной коркой
			local h = rng:NextNumber(5, 9)
			part(decor, BALL, Vector3.new(h * 1.6, h * 1.3, h * 1.5), CFrame.new(x, h * 0.2, z), CRUST, Enum.Material.Basalt)
			local mouth = part(decor, CYL, Vector3.new(0.6, h * 0.55, h * 0.5), CFrame.new(x, h * 0.86, z) * CFrame.Angles(0, 0, math.rad(90)), LAVA_H, NEON)
			mouth.Transparency = 0.1
			for k = 1, rng:NextInteger(3, 5) do
				local a = rng:NextNumber(0, 6.28)
				part(decor, BALL, Vector3.new(rng:NextNumber(3, 6), 0.5, rng:NextNumber(2, 4)), CFrame.new(x + math.cos(a) * h * 0.9, 0.15, z + math.sin(a) * h * 0.9) * CFrame.Angles(0, a, 0), C(220,200,80), Enum.Material.Sand)
			end
			smoke(x, z, h * 0.9, 22)
		elseif r < 0.82 then
			pool(x, z, rng:NextNumber(6, 11), false)
		else
			local w = rng:NextNumber(4, 8)
			local cf = CFrame.new(x, w * 0.3, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
			part(decor, BALL, Vector3.new(w, w * 0.7, w * 0.85), cf, CRUST, Enum.Material.Basalt)
			for c = 1, 2 do
				local cr = part(decor, BALL, Vector3.new(w * 0.7, 0.3, 0.45), cf * CFrame.new(0, w * 0.12, 0) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), (c == 1) and LAVA_H or LAVA, NEON)
				cr.Transparency = 0.1
			end
		end
	end)
	-- крупное: органные трубы базальта, конусы-вулканчики с кратером и дымом,
	-- обсидиановые шпили, арки с лавой сквозь свод
	local zb = Z0 + 40
	local i = 0
	while zb < Z1 - 40 do
		local side = (i % 2 == 0) and 1 or -1
		local face = faceAt(side, zb)
		local r = rng:NextNumber()
		if r < 0.3 then
			-- орган: ряд столбов по росту
			local n = rng:NextInteger(7, 11)
			for k = 1, n do
				local t = (k - 1) / (n - 1)
				local h = 10 + math.sin(t * math.pi) * rng:NextNumber(12, 18)
				column(side * (math.abs(face) - 5 - (k % 2) * 4), zb - 14 + t * 28, rng:NextNumber(3.6, 4.6), h, rng:NextNumber(0, 1))
			end
		elseif r < 0.55 then
			-- вулканчик: конус, кратер, дым
			local h = rng:NextNumber(14, 20)
			local cx = side * (math.abs(face) - rng:NextNumber(10, 14))
			for k = 0, 3 do
				local t = k / 4
				local w = h * 1.5 * (1 - t * 0.7)
				part(decor, BALL, Vector3.new(w, h * 0.5, w), CFrame.new(cx, h * (0.1 + t * 0.26), zb), (k % 2 == 0) and CRUST or CRUST_D, Enum.Material.Basalt)
			end
			local mouth = part(decor, CYL, Vector3.new(1.0, h * 0.5, h * 0.5), CFrame.new(cx, h * 0.92, zb) * CFrame.Angles(0, 0, math.rad(90)), LAVA_H, NEON)
			mouth.Transparency = 0.1
			for k = 1, 3 do
				local a = rng:NextNumber(0, 6.28)
				local len = rng:NextNumber(5, 9)
				local st = part(decor, BALL, Vector3.new(2, 1.2, len), CFrame.new(cx + math.cos(a) * h * 0.4, h * 0.75, zb + math.sin(a) * h * 0.4) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(35), 0, 0), LAVA, NEON)
				st.Transparency = 0.15
			end
			smoke(cx, zb, h * 0.95, 30)
		elseif r < 0.8 then
			-- обсидиановые шпили
			for k = 1, rng:NextInteger(3, 5) do
				local h = rng:NextNumber(14, 24)
				part(decor, WEDGE, Vector3.new(h * 0.4, h, h * 0.3), CFrame.new(side * (math.abs(face) - rng:NextNumber(5, 14)), h / 2, zb + rng:NextNumber(-8, 8)) * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-8, 8))), C(22,18,24), PLASTIC)
			end
		else
			-- арка с лавой сквозь свод
			local x0, x1 = side * (math.abs(face) - 4), side * (math.abs(face) - 18)
			local h = rng:NextNumber(16, 22)
			for _, px in ipairs({ x0, x1 }) do
				part(decor, BALL, Vector3.new(7, h * 0.75, 7), CFrame.new(px, h * 0.3, zb), CRUST, Enum.Material.Basalt)
				part(decor, BALL, Vector3.new(5, h, 5), CFrame.new(px, h * 0.5, zb), CRUST_D, Enum.Material.Basalt)
			end
			local prev = Vector3.new(x0, h - 1, zb)
			for k = 1, 6 do
				local t = k / 6
				local at = Vector3.new(x0 + (x1 - x0) * t, h - 1 + math.sin(t * math.pi) * 6, zb)
				local d = at - prev
				part(decor, BALL, Vector3.new(4.6, 4.6, d.Magnitude + 2), CFrame.lookAt(prev + d * 0.5, at), CRUST, Enum.Material.Basalt)
				prev = at
			end
			local mid = (x0 + x1) / 2
			local sheet = part(decor, BLOCK, Vector3.new(3.0, h + 3, 0.7), CFrame.new(mid, (h + 3) / 2, zb), LAVA, NEON)
			sheet.Transparency = 0.15
			part(decor, BLOCK, Vector3.new(1.4, h + 3, 0.5), CFrame.new(mid, (h + 3) / 2, zb - 0.2), LAVA_H, NEON)
			pool(mid, zb, 6, false)
		end
		zb += rng:NextNumber(48, 64)
		i += 1
	end
	specks(decor, rng, Z0, Z1, 70, LAVA, 2, 30, 24)
	decor.Parent = folder
	return count(decor)
end

----------------------------------------------------------------
-- ДОРОЖКА: своя на каждой локации. Камни в Map.Path перекрашиваются
-- по Z и получают по одной мелочи в тон: не подробно и не крупно.
-- В океане мост, камни под водой не трогаем; база (Z < 510) и луг —
-- кремовый камень как был.
----------------------------------------------------------------
local function paths()
	local Path = workspace.Map.Path
	local old = Path:FindFirstChild("path_decor"); if old then old:Destroy() end
	local decor = Instance.new("Model"); decor.Name = "path_decor"
	local rng = Random.new(9001)
	local n = 0
	local function zoneOf(z)
		if z < 1095 then return "meadow" elseif z < 1516.5 then return "tropics" elseif z < 1995 then return "jungle"
		elseif z < 2539.5 then return "ocean" elseif z < 3148.5 then return "sakura" elseif z < 3841.5 then return "mushroom"
		elseif z < 4629 then return "crystal" else return "volcano" end
	end
	for _, p in ipairs(Path:GetChildren()) do
		if p:IsA("BasePart") and p.Position.Z >= 720 then
			local zone = zoneOf(p.Position.Z)
			local cf, size = p.CFrame, p.Size
			n += 1
			if zone == "meadow" then
				p.Shape, p.Material, p.Color = BLOCK, Enum.Material.Sandstone, C(236,226,206)
			elseif zone == "tropics" then
				p.Shape, p.Material = BLOCK, Enum.Material.Sandstone
				p.Color = (n % 3 == 0) and C(200,150,104) or C(222,190,140)
			elseif zone == "jungle" then
				p.Shape, p.Material, p.Color = BLOCK, SLATE, C(118,126,108)
				if rng:NextNumber() < 0.45 then
					part(decor, BALL, Vector3.new(size.X * rng:NextNumber(0.4, 0.7), 0.5, size.Z * rng:NextNumber(0.4, 0.7)), cf * CFrame.new(rng:NextNumber(-1, 1), size.Y / 2 + 0.1, rng:NextNumber(-1, 1)), C(80,150,70), GRASS)
				end
			elseif zone == "ocean" then
				-- под водой: мокрый песчаный камень
				p.Shape, p.Material, p.Color = BLOCK, Enum.Material.Sand, C(196,184,150)
			elseif zone == "sakura" then
				-- круглые шаговые камни на подсыпке светлого гравия
				local d = math.max(size.X, size.Z) * 1.05
				p.Shape, p.Material, p.Color = CYL, SLATE, C(96,96,104)
				p.Size = Vector3.new(size.Y + 0.2, d, d)
				p.CFrame = CFrame.new(cf.Position) * CFrame.Angles(0, 0, math.rad(90))
				part(decor, CYL, Vector3.new(0.25, d * 1.5, d * 1.5), CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2 + 0.05, cf.Position.Z) * CFrame.Angles(0, 0, math.rad(90)), C(230,228,220), Enum.Material.Sand)
			elseif zone == "mushroom" then
				p.Shape, p.Material, p.Color = BLOCK, SLATE, C(120,96,132)
				for k = 1, rng:NextInteger(1, 3) do
					local sp = part(decor, BALL, Vector3.new(0.5, 0.25, 0.5), cf * CFrame.new(rng:NextNumber(-size.X * 0.4, size.X * 0.4), size.Y / 2 + 0.05, rng:NextNumber(-size.Z * 0.4, size.Z * 0.4)), C(150,255,230), NEON)
					sp.Transparency = 0.1
				end
			elseif zone == "crystal" then
				p.Shape, p.Material, p.Color = BLOCK, SLATE, C(140,150,186)
				if rng:NextNumber() < 0.5 then
					local ch = part(decor, BLOCK, Vector3.new(0.6, 0.25, rng:NextNumber(1.5, 3)), cf * CFrame.new(rng:NextNumber(-1, 1), size.Y / 2 + 0.05, 0) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), C(160,230,255), NEON)
					ch.Transparency = 0.1
				end
			elseif zone == "volcano" then
				p.Shape, p.Material, p.Color = BLOCK, Enum.Material.Basalt, C(36,30,32)
				if rng:NextNumber() < 0.5 then
					local ch = part(decor, BLOCK, Vector3.new(0.4, 0.25, rng:NextNumber(2, size.Z)), cf * CFrame.new(rng:NextNumber(-1, 1), size.Y / 2 + 0.05, 0) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0), C(255,130,40), NEON)
					ch.Transparency = 0.1
				end
			end
		end
	end
	decor.Parent = Path
	return n
end

local ZONE_FN = { paths = paths, meadow = meadow, tropics = tropics, jungle = jungle, ocean = ocean, sakura = sakura, mushroom = mushroom, crystal = crystal, volcano = volcano }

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
