--!nonstrict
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
-- Границы локаций 9–10 — из Config.zones (20 сентября 2026, карта короче
-- ×0.8: космос и небо пересобраны на 1630 и 1930, и числа, зашитые
-- в cosmos()/sky(), одели бы пустоту за торцом). Локации 1–8 по-прежнему
-- со своими числами в старых координатах — их не трогали.
local Config = require(RS.Shared.Config)
local function zoneBounds(theme)
	for _, z in ipairs(Config.zones) do
		if z.theme == theme then return z.z0, z.z1 end
	end
	error("нет границ в Config.zones: " .. theme)
end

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

-- Тело стены — от 30 в высоту: после ужатия карты ×0.8 стены стали 36,
-- и прежний порог «> 40» не находил НИ ОДНОГО сегмента — wallCF падал
-- на nil у любой локации (та же яма, что была у Zones.readWalls).
local function segments(side)
	local list = {}
	for _, p in ipairs(Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Size.Y >= 30 and p.Size.Z > 20 and (p.Position.X > 0) == (side > 0) and p.Position.Z > 500 then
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
-- НЕБЕСНЫЕ ОСТРОВА (локация 10, Z 11210.5..13620.5 — финал карты).
-- Самый светлый биом: пол белого камня, кремовая кладка с лазурной
-- лентой. На белом читается ЦВЕТ, а не число деталей, поэтому всё
-- здесь крупное и редкое, а палитра — золото, лазурь, роза, лаванда
-- и свежая трава; кремовое держится темнее, чем хочется (Brightness 3
-- выбеливает всё светлее ~170, и кремовая статуя сливалась бы с кладкой).
-- Стены: облачные шапки поверх карниза с голубой тенью снизу, золотые
-- солнца-барельефы (светится только кромка), арфы, крылатые статуи
-- на консолях, ленты-вымпелы на золотых кронштейнах, плющ с белыми
-- цветами, фонари на цепях с карниза. Пол у стен: водопады в пустоту
-- (ЛИСТЫ стекла с губы в чашу, не цепочка шаров), золотые ворота,
-- колонны с плющом, ветряки, фонарные столбы, скамьи, кусты с цветами,
-- пятна травы (они же спасают пол от «снега»), низкие облачка-мостики.
-- Крупное раз в 70–90 студов, стороны чередуются: ворота с вымпелами,
-- ветряк с башней, статуя на пьедестале, фонтан-чаша с листами воды.
-- Кучки «в центре» — своей моделью sky_floor по приёму build-floor-decor
-- (не ближе 18 к камням тропы и 21 к стене, шаг 34–46). Ламп ≤ 4.
-- Координаты НЫНЕШНИЕ: стена 36, карниз 34.96..36.4, брус до 39.2,
-- кирпич выступает 2.1 — у локации свой SKY_TOP, общий TOP (44,
-- до ужатия) здесь не годится. Камни тропы перекрашиваются тут же
-- (paths() знает тот же цвет, но гонять его по всей карте незачем).
----------------------------------------------------------------
local function sky()
	local folder = Scenery["10_sky"]
	clear(folder, "sky")
	local oldFloor = folder:FindFirstChild("sky_floor")
	if oldFloor then
		oldFloor:Destroy()
	end
	local decor = Instance.new("Model")
	decor.Name = "sky_decor"
	local M = decor                          -- куда кладутся детали; на кучках — sky_floor
	local rng = Random.new(10001)
	local Z0, Z1 = zoneBounds("sky")
	local SKY_TOP = 35                       -- низ карниза: шапки выше него, фонари ниже
	local WHITE, CREAM, CREAM_D = C(248,246,242), C(232,222,200), C(212,198,170)
	local AZURE, AZURE_D, AZURE_L = C(120,200,255), C(84,156,224), C(178,224,255)
	local GOLD, GOLD_D, GOLD_L = C(250,205,80), C(200,150,48), C(255,236,160)
	local ROSE, LAVENDER = C(255,178,200), C(196,176,240)
	local RIBBONS = { AZURE, ROSE, LAVENDER, C(255,190,60) }   -- бледно-жёлтая лента тонула в кладке
	local GREENS = { C(120,200,96), C(100,180,80), C(140,214,110) }
	local MARBLE, MARBLE_S = C(226,226,224), C(186,198,218)
	local SHADOW = C(196,218,244)            -- голубая тень под облаком
	local BROWN = C(120,80,50)
	local UP = CFrame.Angles(0, 0, math.pi / 2)          -- цилиндр стоймя
	local FACE = CFrame.Angles(0, math.pi / 2, 0)        -- ось цилиндра в коридор (диск лицом)
	local lights, lampZs = 0, {}
	local MAX_LIGHTS = 4
	-- рама «на стене» через переменную: боковые стены — wallCF, на торце
	-- (последняя стена карты, лицом в −Z) подменяется своей рамой, и те же
	-- кирпичики одевают и его
	local WF = wallCF

	-- уступы стены: у их Z грань прыгает на 3, и предмет, посчитанный
	-- по узкому сегменту, повис бы перед широким
	local steps = {}
	for _, side in ipairs({ 1, -1 }) do
		local prev
		for _, s in ipairs(SEGS[side]) do
			if s.z0 > Z0 - 1 and s.z1 < Z1 + 1 then
				if prev and math.abs(prev.face - s.face) > 0.5 then
					table.insert(steps, s.z0)
				end
				prev = s
			end
		end
	end
	local function nearStep(z, r)
		for _, sz in ipairs(steps) do
			if math.abs(z - sz) < r then
				return true
			end
		end
		return false
	end

	-- отрезок цилиндром между точками; вертикаль — своей рамой, lookAt
	-- на ней вырождается
	local function seg(a, b, w, color, mat)
		local d = b - a
		local len = d.Magnitude
		if len < 0.05 then return nil end
		local cf
		if math.abs(d.Y) > len * 0.995 then
			cf = CFrame.new(a + d * 0.5) * UP
		else
			cf = CFrame.lookAt(a + d * 0.5, b) * FACE
		end
		return part(M, CYL, Vector3.new(len + w * 0.35, w, w), cf, color, mat)
	end
	local function chain(pts, w, color, mat, joints)
		for k = 2, #pts do
			seg(pts[k - 1], pts[k], w, color, mat)
			if joints and k < #pts then
				part(M, BALL, Vector3.new(w, w, w), CFrame.new(pts[k]), color, mat)
			end
		end
	end
	local function lamp(p, color, range, bright)
		if lights >= MAX_LIGHTS then return end
		lights += 1
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
		l.Parent = p
	end
	-- лампу получает фонарь не ближе четырёх сотен студов к любой другой:
	-- четыре на локацию, разнесены, а не горят у входа. Сверяется со ВСЕМИ
	-- выданными, не с последней: обходы пола и стены идут по Z заново,
	-- и «дальше последней» отдавал все лампы первому обходу
	local function lampSlot(z)
		if lights >= MAX_LIGHTS then
			return false
		end
		for _, lz in ipairs(lampZs) do
			if math.abs(lz - z) < 430 then
				return false
			end
		end
		table.insert(lampZs, z)
		return true
	end
	-- рама на полу у стены: +Z в коридор, +X вдоль стены, низ на y=0
	local function floorCF(side, z, d)
		local face = faceAt(side, z)
		return CFrame.new(side * (math.abs(face) - d), 0, z) * CFrame.Angles(0, side > 0 and -math.pi / 2 or math.pi / 2, 0)
	end
	local function floorX(side, z, d)
		return side * (math.abs(faceAt(side, z)) - d)
	end

	----------------------------------------------------------------
	-- стена
	----------------------------------------------------------------
	-- облачная шапка поверх карниза: клубки внахлёст, под ними голубая
	-- тень — без неё белое на кремовом карнизе не читалось
	local function cloudCap(side, z, len)
		local n = (rng:NextNumber() < 0.3) and 4 or 3
		for k = 1, n do
			local w = len / n * rng:NextNumber(1.3, 1.8)
			local h = w * rng:NextNumber(0.5, 0.72)
			local cf = WF(side, z - len / 2 + len * (k - 0.5) / n, 37.0 + h * 0.3 + rng:NextNumber(0, 1.2), rng:NextNumber(0.2, 1.6))
			part(M, BALL, Vector3.new(w, h, w * rng:NextNumber(0.7, 0.95)), cf, (k % 2 == 0) and WHITE or C(244,242,236), PLASTIC)
		end
		part(M, BALL, Vector3.new(len * 0.9, 1.4, 3.6), WF(side, z, 36.5, 0.6), SHADOW, PLASTIC)
	end

	-- золотое солнце-барельеф: диск лицом в коридор, лучи-лепестки
	-- эллипсоидами (клин дал бы пилу), светится только тонкая кромка;
	-- глаза и улыбка — солнце детское
	local function sun(side, z, y, d)
		local cf = WF(side, z, y, 0.1)
		local rim = part(M, CYL, Vector3.new(0.3, d + 1.0, d + 1.0), cf * CFrame.new(0, 0, -0.25) * FACE, GOLD_L, NEON)
		rim.Transparency = 0.15
		part(M, CYL, Vector3.new(0.9, d, d), cf * FACE, GOLD, PLASTIC)
		part(M, CYL, Vector3.new(0.5, d * 0.6, d * 0.6), cf * CFrame.new(0, 0, 0.55) * FACE, GOLD_L, PLASTIC)
		local n = 8
		for k = 0, n - 1 do
			local a = k / n * math.pi * 2 + math.pi / 8
			local long = k % 2 == 0
			local len = d * (long and 0.62 or 0.42)
			part(M, BALL, Vector3.new(len, d * (long and 0.2 or 0.15), 0.6), cf * CFrame.new(0, 0, -0.05) * CFrame.Angles(0, 0, a) * CFrame.new(d * 0.42 + len * 0.5, 0, 0), GOLD_D, PLASTIC)
		end
		for s = -1, 1, 2 do
			part(M, BALL, Vector3.new(d * 0.08, d * 0.11, 0.4), cf * CFrame.new(s * d * 0.13, d * 0.08, 0.85), C(120,80,30), PLASTIC)
		end
		-- улыбка: две половинки, концы приподняты — ровная чёрточка читалась
		-- скучным ртом
		for s = -1, 1, 2 do
			part(M, BALL, Vector3.new(d * 0.17, d * 0.05, 0.4), cf * CFrame.new(s * d * 0.075, -d * 0.11, 0.85) * CFrame.Angles(0, 0, s * math.rad(28)), C(120,80,30), PLASTIC)
		end
	end

	-- арфа: колонна, наклонный резонатор, дуга шеи и струны между ними;
	-- за струнами лавандовая дека — белая струна на кремовой кладке
	-- пропадала
	local function harp(side, z, y, h)
		local w = h * 0.62
		local cf = WF(side, z, y, 0.4)
		local function P(x, yy)
			return (cf * CFrame.new(x, yy, 0)).Position
		end
		local A, B, S = P(-w / 2, -h / 2), P(-w / 2, h / 2 - 0.4), P(w / 2, -h * 0.12)
		local Mc = P(w * 0.12, h / 2 + w * 0.12)
		local function neckAt(t)
			return (1 - t) ^ 2 * B + 2 * (1 - t) * t * Mc + t ^ 2 * S
		end
		part(M, BALL, Vector3.new(w * 0.8, h * 0.72, 0.3), cf * CFrame.new(w * 0.06, h * 0.06, -0.15), LAVENDER, PLASTIC)
		seg(A, B, 1.0, GOLD, PLASTIC)
		seg(A, S, 1.3, GOLD_D, PLASTIC)
		part(M, BALL, Vector3.new(1.6, 1.6, 1.6), CFrame.new(B), GOLD_L, PLASTIC)
		part(M, BALL, Vector3.new(1.3, 1.3, 1.3), CFrame.new(A), GOLD_L, PLASTIC)
		local neck = {}
		for k = 0, 4 do
			table.insert(neck, neckAt(k / 4))
		end
		chain(neck, 0.9, GOLD, PLASTIC)
		for k = 1, 5 do
			local t = k / 6
			seg(A + (S - A) * t, neckAt(t), 0.24, C(255,250,232), PLASTIC)
		end
	end

	-- крылатая фигура светлого мрамора: cf — рама с +Z к зрителю, низ
	-- фигуры на y=0 рамы, s — масштаб (1 = 8 в высоту без крыльев)
	local function figure(cf, s, wingTone)
		part(M, BALL, Vector3.new(2.6 * s, 4.8 * s, 2.0 * s), cf * CFrame.new(0, 2.4 * s, 0), MARBLE, PLASTIC)
		part(M, BALL, Vector3.new(1.9 * s, 2.2 * s, 1.5 * s), cf * CFrame.new(0, 5.2 * s, 0), MARBLE, PLASTIC)
		part(M, BALL, Vector3.new(1.3 * s, 1.4 * s, 1.3 * s), cf * CFrame.new(0, 6.9 * s, 0), MARBLE, PLASTIC)
		local halo = part(M, CYL, Vector3.new(0.16, 2.0 * s, 2.0 * s), cf * CFrame.new(0, 7.1 * s, -0.7 * s) * FACE, GOLD_L, NEON)
		halo.Transparency = 0.25
		part(M, BALL, Vector3.new(1.7 * s, 0.7 * s, 0.7 * s), cf * CFrame.new(0, 4.7 * s, 0.7 * s), MARBLE, PLASTIC)
		-- крылья: пластина назад и вверх (сначала крен наружу, потом
		-- разворот назад), поверх — перо-кончик
		for sd = -1, 1, 2 do
			local wcf = cf * CFrame.new(sd * 1.1 * s, 5.0 * s, -0.7 * s) * CFrame.Angles(0, sd * math.rad(25), 0) * CFrame.Angles(0, 0, -sd * math.rad(30))
			part(M, BALL, Vector3.new(3.0 * s, 5.4 * s, 0.5 * s), wcf * CFrame.new(sd * 1.3 * s, 1.2 * s, 0), wingTone or MARBLE, PLASTIC)
			part(M, BALL, Vector3.new(1.6 * s, 3.2 * s, 0.4 * s), wcf * CFrame.new(sd * 2.6 * s, 3.0 * s, 0), MARBLE_S, PLASTIC)
		end
	end
	-- статуя на консоли: клин вверх ногами под полкой, полка, тумба
	local function angel(side, z, y, s)
		local cf = WF(side, z, y, 0)
		part(M, WEDGE, Vector3.new(3.0 * s, 2.2 * s, 2.4 * s), cf * CFrame.new(0, -1.5 * s, 1.2 * s) * CFrame.Angles(math.pi, 0, 0), CREAM_D, PLASTIC)
		part(M, BLOCK, Vector3.new(4.6 * s, 0.7 * s, 3.4 * s), cf * CFrame.new(0, -0.05 * s, 1.5 * s), CREAM_D, PLASTIC)
		local pcf = cf * CFrame.new(0, 0.3 * s, 1.5 * s)
		part(M, CYL, Vector3.new(0.9 * s, 2.6 * s, 2.6 * s), pcf * CFrame.new(0, 0.45 * s, 0) * UP, MARBLE_S, PLASTIC)
		figure(pcf * CFrame.new(0, 0.9 * s, 0), s, nil)
	end

	-- лента: звенья вниз от точки at (−Y рамы — вниз), каждое повёрнуто;
	-- углы накапливаются, но держатся в ±24°, иначе через пять звеньев
	-- лента смотрела бы в стену
	local function ribbon(at, tone, n, w)
		local ax, az = 0, 0
		local cur = at
		for k = 1, n do
			local L = rng:NextNumber(1.7, 2.5)
			ax = math.clamp(ax + rng:NextNumber(-13, 13), -24, 24)
			az = math.clamp(az + rng:NextNumber(-13, 13), -24, 24)
			local rot = CFrame.Angles(math.rad(ax), 0, math.rad(az))
			local scf = cur * rot
			part(M, BLOCK, Vector3.new(w * (1 - (k - 1) / n * 0.45), L, 0.16), scf * CFrame.new(0, -L / 2, 0), tone, PLASTIC)
			cur = scf * CFrame.new(0, -L, 0) * rot:Inverse()
		end
	end
	-- вымпел: золотой кронштейн из стены, с его конца лента
	local function pennant(side, z, y, tone, n)
		local cf = WF(side, z, y, 0)
		part(M, CYL, Vector3.new(3.0, 0.5, 0.5), cf * CFrame.new(0, 0, 1.5) * FACE, GOLD, PLASTIC)
		part(M, BALL, Vector3.new(0.9, 0.9, 0.9), cf * CFrame.new(0, 0, 3.0), GOLD_L, PLASTIC)
		ribbon(cf * CFrame.new(0, -0.3, 2.9), tone, n, rng:NextNumber(1.2, 1.8))
	end

	-- фонарь: золотая клетка из четырёх прутьев (сплошной короб прятал
	-- бы свет), крышки, тёплое ядро; cf — центр, s — масштаб
	local function cage(cf, s, withLight)
		local h, w = 2.6 * s, 1.5 * s
		part(M, BLOCK, Vector3.new(w + 0.5 * s, 0.35 * s, w + 0.5 * s), cf * CFrame.new(0, h / 2, 0), GOLD_D, PLASTIC)
		part(M, BLOCK, Vector3.new(w + 0.3 * s, 0.3 * s, w + 0.3 * s), cf * CFrame.new(0, -h / 2, 0), GOLD_D, PLASTIC)
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				part(M, BLOCK, Vector3.new(0.22 * s, h, 0.22 * s), cf * CFrame.new(sx * w / 2, 0, sz * w / 2), GOLD, PLASTIC)
			end
		end
		local core = part(M, BALL, Vector3.new(w * 0.75, h * 0.6, w * 0.75), cf, C(255,214,120), NEON)
		core.Transparency = 0.1
		part(M, BALL, Vector3.new(0.5 * s, 0.5 * s, 0.5 * s), cf * CFrame.new(0, -h / 2 - 0.2 * s, 0), GOLD_L, PLASTIC)
		if withLight then
			lamp(core, C(255,210,130), 22 * s, 0.8)
		end
	end
	-- фонарь на цепи с карниза: крюк, плоские звенья через одно повёрнуты
	local function chainLantern(side, z, len, withLight)
		local cf = WF(side, z, SKY_TOP, 0.9)
		part(M, BALL, Vector3.new(0.7, 0.7, 0.7), cf, GOLD_D, PLASTIC)
		local n = math.max(2, math.floor(len / 1.05))
		for k = 1, n do
			part(M, BLOCK, Vector3.new(0.7, 1.25, 0.25), cf * CFrame.new(0, -k * 1.05 + 0.4, 0) * CFrame.Angles(0, (k % 2) * math.pi / 2, 0), GOLD_D, Enum.Material.Metal)
		end
		cage(cf * CFrame.new(0, -n * 1.05 - 1.4, 0), 1.2, withLight)
	end
	-- звезда: два скрещённых эллипсоида
	local function star(cf, s, tone)
		part(M, BALL, Vector3.new(s, s * 0.28, 0.35), cf, tone, NEON)
		part(M, BALL, Vector3.new(s * 0.28, s, 0.35), cf, tone, NEON)
	end

	----------------------------------------------------------------
	-- пол у стены
	----------------------------------------------------------------
	-- водопад в пустоту: каменная губа-жёлоб на стене, с неё ЛИСТЫ
	-- стекла до чаши, полосы пены поверх, внизу чаша с водой, пенное
	-- кольцо и всплеск (правило «падающая вода — лист, а не шары»)
	local function voidFall(side, z, w, yl)
		local cf = wallCF(side, z, yl, 0)
		part(M, BLOCK, Vector3.new(w + 1.6, 1.1, 2.6), cf * CFrame.new(0, 0, 1.0), CREAM_D, PLASTIC)
		part(M, BLOCK, Vector3.new(w + 1.6, 0.5, 0.8), cf * CFrame.new(0, 0.6, 2.0), MARBLE_S, PLASTIC)
		local water = part(M, BLOCK, Vector3.new(w + 0.8, 0.35, 1.6), cf * CFrame.new(0, 0.55, 1.2), AZURE_L, GLASS)
		water.Transparency = 0.3
		for k = 1, 3 do
			local ww = w * (k == 1 and 1 or rng:NextNumber(0.5, 0.8))
			local dx = (k > 1) and rng:NextNumber(-w * 0.15, w * 0.15) or 0
			-- первый лист насыщенной лазури: бледные стеклянные читались дверью
			local sheet = part(M, BLOCK, Vector3.new(ww, yl - 0.4, 0.3), cf * CFrame.new(dx, -yl / 2 + 0.3, 2.3 + (k - 1) * 0.35) * CFrame.Angles(math.rad(-2.5 * k), 0, 0), (k == 1) and AZURE or C(200,232,255), GLASS)
			sheet.Transparency = 0.25 + k * 0.1
		end
		for _ = 1, 4 do
			local foam = part(M, BLOCK, Vector3.new(rng:NextNumber(0.6, 1.2), yl * rng:NextNumber(0.4, 0.8), 0.22), cf * CFrame.new(rng:NextNumber(-w * 0.42, w * 0.42), -yl * rng:NextNumber(0.35, 0.55), 2.8), WHITE, PLASTIC)
			foam.Transparency = 0.1
		end
		-- валик пены на кромке губы: вода видимо переливается, а не начинается из ниоткуда
		local roll = part(M, BALL, Vector3.new(w + 0.6, 0.9, 1.3), cf * CFrame.new(0, 0.75, 2.3), WHITE, PLASTIC)
		roll.Transparency = 0.1
		local bcf = wallCF(side, z, 0, 0) * CFrame.new(0, 0, 3.0)
		local r = w * 0.75
		for k = 1, 7 do
			local a = k / 7 * math.pi + rng:NextNumber(-0.15, 0.15)
			local sw = rng:NextNumber(1.6, 2.6)
			part(M, BALL, Vector3.new(sw, sw * 0.6, sw * 0.8), bcf * CFrame.new(math.cos(a) * r, sw * 0.2, math.sin(a) * r * 0.8) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), (k % 2 == 0) and CREAM_D or MARBLE_S, SLATE)
		end
		local pool = part(M, CYL, Vector3.new(0.4, r * 2, r * 2), bcf * CFrame.new(0, 0.45, 0) * UP, AZURE, GLASS)
		pool.Transparency = 0.15
		for _ = 1, 4 do
			local f = part(M, BALL, Vector3.new(rng:NextNumber(1.2, 2.2), 0.5, rng:NextNumber(0.9, 1.4)), bcf * CFrame.new(rng:NextNumber(-w * 0.45, w * 0.45), 0.75, rng:NextNumber(-0.6, 0.4)), WHITE, PLASTIC)
			f.Transparency = 0.15
		end
		local splash = part(M, BALL, Vector3.new(1.4, 2.0, 1.2), bcf * CFrame.new(rng:NextNumber(-w * 0.3, w * 0.3), 1.4, -0.2), WHITE, PLASTIC)
		splash.Transparency = 0.3
	end

	-- золотые ворота: две колонны и арка, параллельно стене, лицом
	-- в коридор; замковый камень — лазурный
	local function gate(side, z, d, h, w, pennants)
		local cf = floorCF(side, z, d)
		local hc = h - w / 2
		for sx = -1, 1, 2 do
			local x = sx * w / 2
			part(M, BLOCK, Vector3.new(2.6, 0.8, 2.6), cf * CFrame.new(x, 0.4, 0), MARBLE_S, PLASTIC)
			part(M, CYL, Vector3.new(hc - 1.4, 1.9, 1.9), cf * CFrame.new(x, 0.8 + (hc - 1.4) / 2, 0) * UP, GOLD, PLASTIC)
			part(M, BLOCK, Vector3.new(2.6, 0.6, 2.6), cf * CFrame.new(x, hc - 0.3, 0), GOLD_D, PLASTIC)
		end
		local pts = {}
		for k = 0, 6 do
			local a = math.pi - k / 6 * math.pi
			table.insert(pts, (cf * CFrame.new(math.cos(a) * w / 2, hc + math.sin(a) * w / 2, 0)).Position)
		end
		chain(pts, 1.6, GOLD, PLASTIC, true)
		local key = part(M, BALL, Vector3.new(2.2, 2.2, 2.2), cf * CFrame.new(0, hc + w / 2 + 0.2, 0), AZURE, NEON)
		key.Transparency = 0.1
		if pennants then
			for sx = -1, 1, 2 do
				ribbon(cf * CFrame.new(sx * (w / 2 + 1.3), hc - 0.6, 0.4), RIBBONS[rng:NextInteger(1, #RIBBONS)], 5, 1.5)
			end
		end
	end

	-- колонна с плющом: ствол, база, капитель; листья спиралью наружу
	local function column(side, z, d, h)
		local cf = floorCF(side, z, d)
		part(M, BLOCK, Vector3.new(2.6, 0.8, 2.6), cf * CFrame.new(0, 0.4, 0), MARBLE_S, PLASTIC)
		part(M, CYL, Vector3.new(h - 1.6, 1.7, 1.7), cf * CFrame.new(0, 0.8 + (h - 1.6) / 2, 0) * UP, CREAM, PLASTIC)
		part(M, BLOCK, Vector3.new(2.6, 0.8, 2.6), cf * CFrame.new(0, h - 0.4, 0), CREAM_D, PLASTIC)
		local n = rng:NextInteger(6, 8)
		for k = 1, n do
			local a = k * 1.9 + rng:NextNumber(-0.3, 0.3)
			local y = 1.4 + (h - 3.0) * k / n
			local lcf = cf * CFrame.new(math.cos(a) * 0.9, y, math.sin(a) * 0.9) * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(math.rad(35), 0, 0)
			part(M, BALL, Vector3.new(1.6, 0.4, 2.4), lcf * CFrame.new(0, 0, 1.0), GREENS[rng:NextInteger(1, 3)], GRASS)
		end
		for _ = 1, 2 do
			local a = rng:NextNumber(0, 6.28)
			part(M, BALL, Vector3.new(1.4, 1.4, 1.0), cf * CFrame.new(math.cos(a) * 1.25, rng:NextNumber(2, h - 2), math.sin(a) * 1.25), WHITE, PLASTIC)
		end
	end

	-- ветряк: столб (или башенка с дверью и окном), ступица, четыре
	-- лопасти с парусами лицом в коридор
	local function windmill(side, z, d, h, tower)
		local cf = floorCF(side, z, d)
		local hub, R
		if tower then
			part(M, CYL, Vector3.new(h * 0.55, 6.4, 6.4), cf * CFrame.new(0, h * 0.275, 0) * UP, CREAM_D, PLASTIC)
			part(M, CYL, Vector3.new(0.9, 6.9, 6.9), cf * CFrame.new(0, h * 0.55, 0) * UP, AZURE_D, PLASTIC)   -- поясок: кремовая башня на кремовой стене иначе тонет
			part(M, CYL, Vector3.new(h * 0.42, 5.2, 5.2), cf * CFrame.new(0, h * 0.76, 0) * UP, CREAM, PLASTIC)
			part(M, BALL, Vector3.new(7.4, 3.6, 7.4), cf * CFrame.new(0, h * 0.97 + 0.4, 0), AZURE_D, PLASTIC)
			part(M, BLOCK, Vector3.new(2.4, 4.0, 0.5), cf * CFrame.new(0, 2.0, 3.1), BROWN, WOOD)
			local win = part(M, BALL, Vector3.new(1.4, 1.4, 0.5), cf * CFrame.new(0, h * 0.62, 2.7), GOLD_L, NEON)
			win.Transparency = 0.1
			hub, R = cf * CFrame.new(0, h * 0.8, 3.6), h * 0.42
		else
			part(M, BALL, Vector3.new(3.0, 1.2, 3.0), cf * CFrame.new(0, 0.3, 0), MARBLE_S, SLATE)
			part(M, CYL, Vector3.new(h, 0.9, 0.9), cf * CFrame.new(0, h / 2, 0) * UP, BROWN, WOOD)
			hub, R = cf * CFrame.new(0, h, 1.1), h * 0.5
		end
		part(M, BALL, Vector3.new(1.6, 1.6, 1.6), hub, GOLD_D, PLASTIC)
		local tilt = rng:NextNumber(0, 1.5)
		for k = 0, 3 do
			local bcf = hub * CFrame.new(0, 0, 0.4) * CFrame.Angles(0, 0, k * math.pi / 2 + tilt)
			part(M, BLOCK, Vector3.new(R, 0.35, 0.35), bcf * CFrame.new(R / 2, 0, 0), BROWN, WOOD)
			part(M, BLOCK, Vector3.new(R * 0.72, R * 0.3, 0.2), bcf * CFrame.new(R * 0.6, R * 0.12, 0.15), RIBBONS[(k % 2) + 1], PLASTIC)
		end
	end

	-- фонарный столб: столб, кронштейн в коридор, два звена, клетка
	local function lampPost(side, z, d, h, withLight)
		local cf = floorCF(side, z, d)
		part(M, BLOCK, Vector3.new(1.8, 0.7, 1.8), cf * CFrame.new(0, 0.35, 0), MARBLE_S, PLASTIC)
		part(M, CYL, Vector3.new(h, 0.7, 0.7), cf * CFrame.new(0, 0.7 + h / 2, 0) * UP, GOLD_D, PLASTIC)
		part(M, BALL, Vector3.new(1.0, 1.0, 1.0), cf * CFrame.new(0, h + 0.9, 0), GOLD_L, PLASTIC)
		part(M, CYL, Vector3.new(2.6, 0.45, 0.45), cf * CFrame.new(0, h + 0.4, 1.3) * FACE, GOLD_D, PLASTIC)
		for k = 1, 2 do
			part(M, BLOCK, Vector3.new(0.6, 1.0, 0.2), cf * CFrame.new(0, h + 0.6 - k * 0.9, 2.5) * CFrame.Angles(0, (k % 2) * math.pi / 2, 0), GOLD_D, Enum.Material.Metal)
		end
		cage(cf * CFrame.new(0, h - 2.9, 2.5), 1.1, withLight)
	end

	local function bench(side, z, d)
		local cf = floorCF(side, z, d) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0)
		for sx = -1, 1, 2 do
			part(M, BLOCK, Vector3.new(0.9, 1.4, 1.6), cf * CFrame.new(sx * 1.9, 0.7, 0), MARBLE_S, SLATE)
		end
		part(M, BLOCK, Vector3.new(5.4, 0.6, 1.8), cf * CFrame.new(0, 1.7, 0), CREAM_D, SLATE)
		part(M, BALL, Vector3.new(2.4, 0.7, 1.5), cf * CFrame.new(rng:NextNumber(-1.2, 1.2), 2.2, 0), RIBBONS[rng:NextInteger(1, 3)], PLASTIC)
	end

	-- куст с белыми или розовыми цветами (не из набора растений игры)
	local function flowerBush(x, z, w)
		bush(M, rng, x, z, w, GREENS)
		local tone = (rng:NextNumber() < 0.5) and WHITE or ROSE
		for _ = 1, rng:NextInteger(3, 5) do
			local a = rng:NextNumber(0, 6.28)
			local r = w * rng:NextNumber(0.15, 0.45)
			part(M, BALL, Vector3.new(1.3, 1.0, 1.3), CFrame.new(x + math.cos(a) * r, w * rng:NextNumber(0.55, 0.8), z + math.sin(a) * r), tone, PLASTIC)
		end
	end
	-- пятно травы: плоский эллипсоид, иногда второй и пучок
	local function grassPatch(x, z, w, withTuft)
		part(M, BALL, Vector3.new(w, 0.5, w * rng:NextNumber(0.6, 0.9)), CFrame.new(x, 0.12, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), GREENS[rng:NextInteger(1, 3)], GRASS)
		if rng:NextNumber() < 0.4 then
			part(M, BALL, Vector3.new(w * 0.6, 0.55, w * 0.5), CFrame.new(x + rng:NextNumber(-w * 0.3, w * 0.3), 0.14, z + rng:NextNumber(-w * 0.3, w * 0.3)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), GREENS[2], GRASS)
		end
		if withTuft then
			tuft(M, rng, x + rng:NextNumber(-1, 1), z + rng:NextNumber(-1, 1), rng:NextNumber(2.2, 3.4), GREENS[3])
		end
	end
	-- низкое облачко-мостик: клубки в ряд, снизу голубая тень
	local function cloudlet(x, z, len, h)
		local n = rng:NextInteger(3, 4)
		local yaw = rng:NextNumber(0, 3)
		for k = 1, n do
			local w = len / n * rng:NextNumber(1.3, 1.8)
			local hh = h * rng:NextNumber(0.7, 1.1)
			local off = (k - (n + 1) / 2) * len / n
			part(M, BALL, Vector3.new(w, hh, w * rng:NextNumber(0.65, 0.9)), CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0) * CFrame.new(off, hh * 0.35, rng:NextNumber(-0.6, 0.6)), (k % 2 == 0) and WHITE or C(240,240,236), PLASTIC)
		end
		part(M, BALL, Vector3.new(len * 1.05, 0.3, len * 0.6), CFrame.new(x, 0.08, z) * CFrame.Angles(0, yaw, 0), SHADOW, PLASTIC)
	end

	----------------------------------------------------------------
	-- крупное
	----------------------------------------------------------------
	-- фонтан-чаша: широкая нижняя чаша с бортиком, на ножке верхняя,
	-- с её кромки четыре листа воды вниз, струя вверх, пена по кольцу
	local function fountain(side, z, d)
		-- в первой сборке был 12 в высоту — против стены 36 читался поилкой
		local S = 1.45
		local cf = floorCF(side, z, d) * CFrame.new(0, 0, 0)
		local R = 5.5 * S
		for k = 1, 8 do
			local a = k / 8 * math.pi * 2
			-- камень вдоль кромки: Angles(0, −a, 0) кладёт длинную ось ПО РАДИУСУ,
			-- бортик из таких камней читался звездой; касательная — π/2 − a
			part(M, BLOCK, Vector3.new(3.6 * S, 1.4 * S, 1.2 * S), cf * CFrame.new(math.cos(a) * R, 0.7 * S, math.sin(a) * R) * CFrame.Angles(0, math.pi / 2 - a, 0), (k % 2 == 0) and CREAM_D or MARBLE_S, SLATE)
		end
		local pool = part(M, CYL, Vector3.new(0.5, R * 2, R * 2), cf * CFrame.new(0, 0.9 * S, 0) * UP, AZURE, GLASS)
		pool.Transparency = 0.25
		part(M, CYL, Vector3.new(5.2 * S, 1.6 * S, 1.6 * S), cf * CFrame.new(0, 3.6 * S, 0) * UP, MARBLE_S, PLASTIC)
		part(M, BALL, Vector3.new(6.4 * S, 2.4 * S, 6.4 * S), cf * CFrame.new(0, 6.4 * S, 0), CREAM_D, PLASTIC)
		local top = part(M, CYL, Vector3.new(0.4, 5.6 * S, 5.6 * S), cf * CFrame.new(0, 7.5 * S, 0) * UP, AZURE_L, GLASS)
		top.Transparency = 0.3
		local jet = part(M, BALL, Vector3.new(1.0 * S, 4.0 * S, 1.0 * S), cf * CFrame.new(0, 9.4 * S, 0), AZURE_L, GLASS)
		jet.Transparency = 0.3
		local drop = part(M, BALL, Vector3.new(1.6 * S, 1.6 * S, 1.6 * S), cf * CFrame.new(0, 11.4 * S, 0), WHITE, PLASTIC)
		drop.Transparency = 0.2
		for k = 0, 3 do
			local scf = cf * CFrame.Angles(0, -(k * math.pi / 2 + math.pi / 4), 0) * CFrame.new(3.0 * S, 0, 0)
			local sheet = part(M, BLOCK, Vector3.new(0.3, 6.2 * S, 2.4 * S), scf * CFrame.new(0.3 * S, 4.4 * S, 0) * CFrame.Angles(0, 0, math.rad(-4)), AZURE_L, GLASS)
			sheet.Transparency = 0.4
			local foam = part(M, BLOCK, Vector3.new(0.22, 4.0 * S, 0.5 * S), scf * CFrame.new(0.45 * S, 4.2 * S, rng:NextNumber(-0.8, 0.8) * S), WHITE, PLASTIC)
			foam.Transparency = 0.2
			local ring = part(M, BALL, Vector3.new(1.4 * S, 0.5, 2.8 * S), scf * CFrame.new(0.5 * S, 1.25 * S, 0), WHITE, PLASTIC)
			ring.Transparency = 0.15
		end
		local x = floorX(side, z, d)
		grassPatch(x + rng:NextNumber(-3, 3), z + 8.5 * S, rng:NextNumber(6, 9), false)
		grassPatch(x + rng:NextNumber(-3, 3), z - 8.5 * S, rng:NextNumber(6, 9), false)
	end
	-- статуя на пьедестале в три яруса, крылья с лазурью, цветы у ног
	local function statueHero(side, z, d, s)
		local cf = floorCF(side, z, d)
		part(M, CYL, Vector3.new(0.9, 7.0, 7.0), cf * CFrame.new(0, 0.45, 0) * UP, MARBLE_S, SLATE)
		part(M, CYL, Vector3.new(1.4, 5.2, 5.2), cf * CFrame.new(0, 1.6, 0) * UP, CREAM_D, SLATE)
		part(M, CYL, Vector3.new(1.0, 3.8, 3.8), cf * CFrame.new(0, 2.8, 0) * UP, MARBLE_S, SLATE)
		figure(cf * CFrame.new(0, 3.3, 0), s, AZURE_L)
		for k = 1, 4 do
			local a = k * 1.57 + rng:NextNumber(-0.4, 0.4)
			part(M, BALL, Vector3.new(1.6, 1.2, 1.6), cf * CFrame.new(math.cos(a) * 4.2, 1.4, math.sin(a) * 4.2), (k % 2 == 0) and ROSE or WHITE, PLASTIC)
		end
	end

	----------------------------------------------------------------
	-- раскладка
	----------------------------------------------------------------
	-- крупное первым: раз в 70–90 студов, стороны чередуются; остальной
	-- пол у стен обходит его стороной
	local heroes = { [1] = {}, [-1] = {} }
	local function nearHero(side, z, r)
		for _, hz in ipairs(heroes[side]) do
			if math.abs(hz - z) < r then
				return true
			end
		end
		return false
	end
	do
		local hz, hs, hi = Z0 + 60, 1, 0
		while hz < Z1 - 40 do
			if not nearStep(hz, 12) then
				hi += 1
				table.insert(heroes[hs], hz)
				local kind = hi % 4
				if kind == 1 then
					gate(hs, hz, 10, rng:NextNumber(20, 24), rng:NextNumber(9, 11), true)
				elseif kind == 2 then
					windmill(hs, hz, 10, rng:NextNumber(18, 22), true)
				elseif kind == 3 then
					statueHero(hs, hz, 9, rng:NextNumber(1.4, 1.7))
				else
					fountain(hs, hz, 9)
				end
				hs = -hs
			end
			hz += rng:NextNumber(70, 90)
		end
	end
	-- пол у стен: не дальше 14 от грани, крупное обходится. Идёт ДО стены:
	-- губа водопада сидит на кладке, и стена обходит её (солнце садилось
	-- на губу)
	local falls = { [1] = {}, [-1] = {} }
	local function nearFall(side, z, r)
		for _, fz in ipairs(falls[side]) do
			if math.abs(fz - z) < r then
				return true
			end
		end
		return false
	end
	along(rng, Z0, Z1, 40, 62, function(side, z)
		if nearHero(side, z, 26) then return end
		local d = rng:NextNumber(5, 12)
		local x = floorX(side, z, d)
		local r = rng:NextNumber()
		if r < 0.13 then
			voidFall(side, z, rng:NextNumber(5, 8), rng:NextNumber(13, 22))
			table.insert(falls[side], z)
		elseif r < 0.23 then
			gate(side, z, d, rng:NextNumber(13, 16), rng:NextNumber(7, 9), false)
		elseif r < 0.35 then
			column(side, z, d, rng:NextNumber(8, 12))
		elseif r < 0.45 then
			windmill(side, z, d, rng:NextNumber(9, 12), false)
		elseif r < 0.55 then
			lampPost(side, z, d, rng:NextNumber(7, 9), lampSlot(z))
		elseif r < 0.63 then
			bench(side, z, d)
		elseif r < 0.79 then
			flowerBush(x, z, rng:NextNumber(3.5, 5.5))
		elseif r < 0.9 then
			grassPatch(x, z, rng:NextNumber(5, 9), true)
		else
			cloudlet(x, z, rng:NextNumber(5, 8), rng:NextNumber(1.2, 2.0))
		end
	end)
	-- стена: крупное и редкое — на белом читается цвет, не число
	along(rng, Z0, Z1, 33, 46, function(side, z)
		if nearStep(z, 8) or nearFall(side, z, 11) then return end
		local r = rng:NextNumber()
		if r < 0.15 then
			sun(side, z, rng:NextNumber(12, 24), rng:NextNumber(6.5, 9))
		elseif r < 0.27 then
			harp(side, z, rng:NextNumber(9, 26), rng:NextNumber(8, 10.5))
		elseif r < 0.37 then
			angel(side, z, rng:NextNumber(8, 20), rng:NextNumber(1.05, 1.25))
		elseif r < 0.54 then
			pennant(side, z, rng:NextNumber(16, 31), RIBBONS[rng:NextInteger(1, #RIBBONS)], rng:NextInteger(4, 6))
			if rng:NextNumber() < 0.5 then
				pennant(side, z + rng:NextNumber(3, 5), rng:NextNumber(16, 31), RIBBONS[rng:NextInteger(1, #RIBBONS)], rng:NextInteger(4, 6))
			end
		elseif r < 0.60 then
			vine(M, rng, side, z, rng:NextNumber(1, 6), rng:NextNumber(11, 19), C(84,140,70), GREENS, WHITE)
		elseif r < 0.71 then
			chainLantern(side, z, rng:NextNumber(3.5, 7), lampSlot(z))
		else
			local y = rng:NextNumber(5, 30)
			for k = 1, rng:NextInteger(2, 3) do
				star(WF(side, z + rng:NextNumber(-3.5, 3.5), y + rng:NextNumber(-3.5, 3.5), 0.3), rng:NextNumber(2.8, 4.0), (k % 2 == 0) and GOLD_L or GOLD)
			end
		end
	end)
	-- облачные шапки по карнизу — отдельным обходом, они выше всего
	along(rng, Z0, Z1, 34, 48, function(side, z)
		if nearStep(z, 9) then return end
		cloudCap(side, z, rng:NextNumber(9, 15))
	end)
	-- ТОРЕЦ: последняя стена карты, и она не должна стоять голой —
	-- большое солнце по центру, статуи и арфы по бокам, вымпелы, звёзды,
	-- шапки облаков по всему карнизу. Второй аргумент рамы — X вдоль торца.
	do
		local EZ = Z1
		WF = function(_, x, y, out)
			return CFrame.new(x, y, EZ - 2.6 - (out or 0)) * CFrame.Angles(0, math.pi, 0)
		end
		sun(1, 0, 20, 15)
		for _, x in ipairs({ -34, 34 }) do
			angel(1, x, 12, 1.4)
		end
		for _, x in ipairs({ -54, 54 }) do
			pennant(1, x, 27, RIBBONS[rng:NextInteger(1, #RIBBONS)], 6)
			pennant(1, x + 5, 26, RIBBONS[rng:NextInteger(1, #RIBBONS)], 6)
		end
		for _, x in ipairs({ -78, 78 }) do
			harp(1, x, 15, 11)
		end
		for _, x in ipairs({ -18, 18, -96, 96 }) do
			for k = 1, 2 do
				star(WF(1, x + rng:NextNumber(-3, 3), 29 + rng:NextNumber(-3, 3), 0.3), rng:NextNumber(3, 4.2), (k % 2 == 0) and GOLD_L or GOLD)
			end
		end
		local x = -96
		while x < 96 do
			cloudCap(1, x, rng:NextNumber(10, 15))
			x += rng:NextNumber(26, 36)
		end
		WF = wallCF
	end
	-- пятна травы у стен отдельно, крупно и часто: они держат белый пол
	along(rng, Z0, Z1, 17, 27, function(side, z)
		local w = rng:NextNumber(7, 15)
		-- не ближе половины ширины к грани: первая сборка совала край пятна в стену
		grassPatch(floorX(side, z, math.max(rng:NextNumber(4, 16), w * 0.55 + 0.5)), z, w, rng:NextNumber() < 0.15)
	end)
	decor.Parent = folder
	local nDecor = count(decor)

	----------------------------------------------------------------
	-- кучки «в центре»: своя модель, по обе стороны тропы, не ближе
	-- 18 к камням тропы и 21 к стене, шаг 34–46
	----------------------------------------------------------------
	local floorM = Instance.new("Model")
	floorM.Name = "sky_floor"
	M = floorM
	-- кучкам свой генератор: иначе любая правка стены перетасовывала пол,
	-- и число его деталей гуляло на полторы сотни
	rng = Random.new(10002)
	local stones = {}
	for _, p in ipairs(workspace.Map.Path:GetChildren()) do
		if p:IsA("BasePart") and p.Position.Z >= Z0 - 20 and p.Position.Z <= Z1 + 20 then
			table.insert(stones, p)
		end
	end
	local function pathX(z)
		local best, bx = math.huge, 0
		for _, s in ipairs(stones) do
			local d = math.abs(s.Position.Z - z)
			if d < best then
				best, bx = d, s.Position.X
			end
		end
		return bx
	end
	-- зазор до тропы по ВСЕМ камням в ±12 по Z: тропа виляет, и ближайший
	-- по Z камень не самый близкий по X — кучка вставала в 16 от соседнего
	local function pathGap(x, z)
		local gap = math.huge
		for _, s in ipairs(stones) do
			if math.abs(s.Position.Z - z) < 12 then
				gap = math.min(gap, math.abs(x - s.Position.X))
			end
		end
		return gap
	end
	-- ромашка не из набора игры: стебель, пять лепестков одной рамой,
	-- жёлтая сердцевина; крупная — на полу в 220 студов ширины мелкое
	-- не читается
	local function daisy(x, z, h, d, tone)
		part(M, CYL, Vector3.new(h, 0.24, 0.24), CFrame.new(x, h / 2, z) * UP, C(96,168,80), GRASS)
		-- голова наклонена на 25–40°: плоская с уровня глаз читалась чёрточкой
		local head = CFrame.new(x, h, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(math.rad(rng:NextNumber(25, 40)), 0, 0)
		for k = 0, 4 do
			part(M, BALL, Vector3.new(d * 0.42, 0.4, d * 0.27), head * CFrame.Angles(0, k * math.pi * 0.4, 0) * CFrame.new(d * 0.3, 0, 0), tone, PLASTIC)
		end
		part(M, BALL, Vector3.new(d * 0.32, 0.7, d * 0.32), head * CFrame.new(0, 0.12, 0), C(255,214,70), PLASTIC)
	end
	local function daisies(x, z)
		grassPatch(x, z, rng:NextNumber(7, 11), false)
		daisy(x + rng:NextNumber(-1.5, 1.5), z + rng:NextNumber(-1.5, 1.5), rng:NextNumber(3.6, 5.0), rng:NextNumber(2.6, 3.4), WHITE)
		if rng:NextNumber() < 0.3 then
			daisy(x + rng:NextNumber(-3, 3), z + rng:NextNumber(-3, 3), rng:NextNumber(2.8, 4.0), rng:NextNumber(2.0, 2.6), ROSE)
		end
	end
	local function crumbs(x, z)
		grassPatch(x, z, rng:NextNumber(6, 9), false)
		for _ = 1, rng:NextInteger(4, 6) do
			local s = rng:NextNumber(0.4, 0.8)
			local c = part(M, BALL, Vector3.new(s, s * 0.6, s), CFrame.new(x + rng:NextNumber(-2.4, 2.4), 0.25, z + rng:NextNumber(-2, 2)), GOLD_L, NEON)
			c.Transparency = 0.1
		end
	end
	local function pebbles(x, z)
		for k = 1, rng:NextInteger(2, 3) do
			rock(M, rng, x + rng:NextNumber(-2.2, 2.2), z + rng:NextNumber(-2, 2), rng:NextNumber(1.4, 2.6), (k % 2 == 0) and MARBLE_S or CREAM_D, SLATE)
		end
		tuft(M, rng, x + rng:NextNumber(-1, 1), z + rng:NextNumber(-1, 1), rng:NextNumber(2.4, 3.6), GREENS[1])
	end
	local function flowers(x, z)
		grassPatch(x, z, rng:NextNumber(7, 10), false)
		for _ = 1, rng:NextInteger(3, 4) do
			local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(0.5, 2.4)
			part(M, BALL, Vector3.new(1.3, 1.0, 1.3), CFrame.new(x + math.cos(a) * r, 0.9, z + math.sin(a) * r), RIBBONS[rng:NextInteger(2, 4)], PLASTIC)
		end
	end
	local KIND = { daisies, cloudlet, crumbs, pebbles, flowers, daisies, cloudlet }
	local placed = {}
	local zc, i = Z0 + 40, 0
	while zc < Z1 - 30 do
		local hw = math.abs(faceAt(1, zc))
		-- луговины: большие плоские пятна травы по обе стороны тропы — самый
		-- дешёвый способ снять «снег» с белого пола (одна деталь на пятно)
		for _, s in ipairs({ -1, 1 }) do
			local mz = zc + rng:NextNumber(-14, 14)
			local mpx = pathX(mz)
			local mw = rng:NextNumber(12, 22)
			local lo, hi = (s < 0) and -(hw - 22 - mw / 2) or (mpx + 26 + mw / 2), (s < 0) and (mpx - 26 - mw / 2) or (hw - 22 - mw / 2)
			if hi > lo then
				local mx = rng:NextNumber(lo, hi)
				if pathGap(mx, mz) >= 22 + mw / 2 then
					grassPatch(mx, mz, mw, false)
				end
			end
		end
		for _, s in ipairs({ -1, 1 }) do
			-- слева кучка всегда, справа — в трёх случаях из десяти
			if s < 0 or rng:NextNumber() < 0.3 then
				local zz = zc + s * 9
				-- X тропы — на z самой кучки: на девяти студах тропа уходит вбок
				local px = pathX(zz)
				local x
				for _ = 1, 30 do
					local cand = s < 0 and rng:NextNumber(-(hw - 27), px - 25) or rng:NextNumber(px + 25, hw - 27)
					local ok = pathGap(cand, zz) >= 24
					for _, q in ipairs(placed) do
						if (Vector2.new(cand, zz) - q).Magnitude < 26 then
							ok = false
							break
						end
					end
					if ok then
						x = cand
						break
					end
				end
				if x then
					i += 1
					local kind = KIND[(i - 1) % #KIND + 1]
					if kind == cloudlet then
						cloudlet(x, zz, rng:NextNumber(5, 8), rng:NextNumber(1.2, 2.0))
					else
						kind(x, zz)
					end
					table.insert(placed, Vector2.new(x, zz))
				end
			end
		end
		zc += rng:NextNumber(38, 50)
	end
	floorM.Parent = folder
	-- камни тропы: на белом полу они были невидимы — тёплый песчаник
	-- (то же, что пишет paths(), но без прогона по всей карте)
	for k, p in ipairs(stones) do
		p.Shape, p.Material, p.Color = BLOCK, Enum.Material.Sandstone, (k % 3 == 0) and C(176,164,144) or C(186,176,158)
	end
	return ("%d decor + %d floor, %d lights, %d heroes"):format(nDecor, count(floorM), lights, #heroes[1] + #heroes[-1])
end

----------------------------------------------------------------
-- КОСМОС (локация 9, границы из Config.zones — НЫНЕШНИЕ координаты: стены 36,
-- кладка выступает на 2.6 × Map.Scale). Стены: неоновые созвездия
-- (точки и тонкие линии, восемь узнаваемых фигур на каждую сторону
-- плюс россыпи), кольца-орбиты у карниза, жилы бирюзы и мадженты,
-- карманы с друзами звёздных кристаллов, обломки станции, вросшие
-- в кладку, вымпелы, метеоритные желваки, кабели с фонарями. Пол
-- у стен: кратеры, плиты обсидиана и метеоритного железа, лужи тени
-- (ЧИСТАЯ ДЕКОРАЦИЯ, механики нет), кристаллы-звёзды, антенны, обломки,
-- флаги. Крупное раз в ~75 студов, по очереди: рухнувший спутник,
-- большая тарелка, монолит с жилами, арка из ферм через проход вдоль
-- стены. Кучки «в центре» (приём build-floor-decor) — cosmos_floor.
-- Ламп три: монолит, тарелка, спутник. Остальной тул написан в старых
-- студах (TOP 44, выступ 2.6, стены выше 40), эта локация построена уже
-- на ужатой карте — поэтому свои высоты, выступ и кирпичики стены она
-- держит при себе, из общего берёт part/faceAt/along/rock/specks/clear.
----------------------------------------------------------------
-- камень тропы в космосе: тёмный сланец и неоновая крошка сверху —
-- «космическая пыль». Зовётся и из cosmos(), и из paths(); крошка
-- помечена атрибутом Zone, чтобы cosmos() сносила только свою.
local function cosmosStone(decor, rng: Random, p: Part)
	p.Shape, p.Material, p.Color = BLOCK, SLATE, C(40,38,60)
	if rng:NextNumber() < 0.5 then
		for _ = 1, rng:NextInteger(1, 2) do
			local d = rng:NextNumber(0.3, 0.5)
			local sp = part(decor, BALL, Vector3.new(d, d, d), p.CFrame * CFrame.new(rng:NextNumber(-p.Size.X * 0.4, p.Size.X * 0.4), p.Size.Y / 2 + 0.05, rng:NextNumber(-p.Size.Z * 0.4, p.Size.Z * 0.4)), (rng:NextNumber() < 0.5) and C(80,240,240) or C(240,80,220), NEON)
			sp.Transparency = 0.1
			sp:SetAttribute("Zone", "cosmos")
		end
	end
end

local function cosmos()
	local folder = Scenery["9_cosmos"]
	clear(folder, "cosmos")
	local oldFloor = folder:FindFirstChild("cosmos_floor"); if oldFloor then oldFloor:Destroy() end
	local decor = Instance.new("Model"); decor.Name = "cosmos_decor"
	local rng = Random.new(9101)
	local Z0, Z1 = zoneBounds("cosmos")
	local PROT = 2.6 * (workspace.Map:GetAttribute("Scale") or 1)   -- выступ кирпичей кладки на этой карте
	local CEIL = 33                                                   -- выше — лента (34.3) и карниз (35) кладки
	-- уступы стены (крупное через них не кладём) — где грань сегмента
	-- прыгает, по фактическим стенам, как у sky(): числами они были
	-- от первой сборки на 9170.5…11210.5
	local STEPS = {}
	for _, side in ipairs({ 1, -1 }) do
		local prev
		for _, s in ipairs(SEGS[side]) do
			if s.z0 > Z0 - 1 and s.z1 < Z1 + 1 then
				if prev and math.abs(prev.face - s.face) > 0.5 then table.insert(STEPS, s.z0) end
				prev = s
			end
		end
	end
	-- палитра: тёмное держим тёмным — Brightness 3 в месте выбеливает всё выше ~170
	local VIOLET, CYAN, MAGENTA, STAR = C(110,60,200), C(80,240,240), C(240,80,220), C(236,240,255)
	local LINE = C(120,220,240)
	local DUST, DUST_L, DUST_D = C(30,28,54), C(44,40,74), C(20,18,38)
	local OBS, OBS_L = C(14,12,24), C(24,20,36)
	local STEEL, STEEL_D, STEEL_L = C(70,72,84), C(48,50,62), C(96,98,112)
	local CELL, CLOTH = C(24,32,84), C(58,36,110)   -- полотнище: тёмно-синее на тёмной стене не читалось
	local METAL = Enum.Material.Metal
	local lights = 0
	local NEONS = { CYAN, MAGENTA, STAR }
	local function neonTone() return NEONS[rng:NextInteger(1, #NEONS)] end
	local function glowTone() return (rng:NextNumber() < 0.5) and CYAN or MAGENTA end
	local function nearStep(z, m)
		for _, s in ipairs(STEPS) do if math.abs(z - s) < m then return true end end
		return false
	end

	-- рама «на стене» для этой карты: +Z в коридор, +X вдоль стены к большему Z
	local function wcf(side, z, y, out)
		local x = faceAt(side, z) - side * (PROT + (out or 0))
		return CFrame.new(x, y, z) * CFrame.Angles(0, side > 0 and -math.pi / 2 or math.pi / 2, 0)
	end
	local function star(parent, cf, d, tone, tr)
		local s = part(parent, BALL, Vector3.new(d, d, d), cf, tone or STAR, NEON)
		s.Transparency = tr or 0.05
		return s
	end
	-- луч между двумя точками: тонкий брусок; up подменяется на вертикали,
	-- иначе lookAt вырождается (Лебедь стоит ровно стоймя)
	local function beam(parent, p0, p1, wid, tone, tr)
		local d = p1 - p0
		local len = d.Magnitude
		if len < 0.2 then return nil end
		local up = (math.abs(d.Y) > len * 0.98) and Vector3.new(1, 0, 0) or Vector3.new(0, 1, 0)
		local b = part(parent, BLOCK, Vector3.new(wid, wid, len), CFrame.lookAt(p0 + d * 0.5, p1, up), tone, NEON)
		b.Transparency = tr or 0.6
		return b
	end
	-- прут между двумя точками: цилиндр лежит вдоль локальной X
	local function rod(parent, p0, p1, dia, color, mat, extra)
		local d = p1 - p0
		local len = d.Magnitude
		if len < 0.05 then return nil end
		local up = (math.abs(d.Y) > len * 0.98) and Vector3.new(1, 0, 0) or Vector3.new(0, 1, 0)
		return part(parent, CYL, Vector3.new(len + (extra or 0.2), dia, dia), CFrame.lookAt(p0 + d * 0.5, p1, up) * CFrame.Angles(0, math.pi / 2, 0), color, mat or METAL)
	end
	local function lamp(cf, color, range, bright)
		if lights >= 3 then return end
		lights += 1
		local core = part(decor, BALL, Vector3.new(1, 1, 1), cf, color, NEON)
		core.Transparency = 1
		local l = Instance.new("PointLight"); l.Color = color; l.Range = range; l.Brightness = bright; l.Shadows = false; l.Parent = core
	end
	-- звёздный кристалл: меш crystal_a, пивот в подошве, растёт по +Y
	local function shard(parent, cf, size, color, glow)
		local tpl = Meshes and Meshes:FindFirstChild("crystal_a")
		if not tpl then return nil end
		local m = tpl:Clone()
		m:ScaleTo(m:GetScale() * size / 10)
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Color, d.Material = color, glow and NEON or GLASS
				d.Transparency = glow and 0.12 or 0.05
				d.Reflectance = glow and 0 or 0.08   -- выше 0.1 стекло ловит небо
				d.CanCollide, d.CanTouch = false, false
			end
		end
		m:PivotTo(cf)
		m.Parent = parent
		return m
	end

	----------------------------------------------------------------
	-- стена
	----------------------------------------------------------------
	-- созвездия: точки (u вдоль стены, v вверх) и рёбра; первые big точек крупнее
	local FIGURES = {
		{ big = 2, pts = { {0,0}, {2.3,0.9}, {4.4,1.2}, {6.4,1.8}, {8.9,2.6}, {8.5,0.2}, {6.0,-0.2} }, lines = { {1,2},{2,3},{3,4},{4,5},{5,6},{6,7},{7,4} } },          -- ковш
		{ big = 1, pts = { {0,4}, {0,1.5}, {0,-3.5}, {-3,0.9}, {3,2.0}, {-1.6,1.2}, {1.6,1.8} }, lines = { {1,2},{2,3},{4,6},{6,2},{2,7},{7,5} } },                  -- лебедь
		{ big = 4, pts = { {-1.5,3.6}, {-1.2,2.0}, {-0.8,0.6}, {0,0}, {1.2,-0.6}, {2.4,-1.6}, {3.2,-2.8}, {3.4,-4.0}, {2.6,-4.9}, {1.5,-4.5}, {-2.6,4.2}, {-2.4,1.2} }, lines = { {11,1},{12,2},{1,2},{2,3},{3,4},{4,5},{5,6},{6,7},{7,8},{8,9},{9,10} } }, -- скорпион
		{ big = 2, pts = { {0,0}, {1.5,2.2}, {3,0.3}, {4.6,2.4}, {6.2,0.6} }, lines = { {1,2},{2,3},{3,4},{4,5} } },                                                  -- кассиопея
		{ big = 2, pts = { {0.2,4}, {3.8,4.2}, {1.5,1.7}, {2.1,1.5}, {2.7,1.3}, {0.6,-1.6}, {3.6,-1.4} }, lines = { {1,2},{1,3},{2,5},{3,4},{4,5},{3,6},{5,7},{6,7} } }, -- орион
		{ big = 1, pts = { {0,2.6}, {0.7,1.2}, {1.8,0.9}, {2.1,-0.7}, {1.0,-1.0} }, lines = { {1,2},{2,3},{3,4},{4,5},{5,2} } },                                     -- лира
		{ big = 1, pts = { {-3,2.2}, {-2,0.6}, {-0.8,-0.2}, {0.6,-0.3}, {1.9,0.4}, {2.8,1.6}, {3.2,3.0} }, lines = { {1,2},{2,3},{3,4},{4,5},{5,6},{6,7} } },        -- северная корона
		{ big = 1, pts = { {0,0}, {4,0.6}, {1.2,2.8} }, lines = { {1,2},{2,3},{3,1} } },                                                                            -- треугольник
	}
	-- каждая точка кладётся своей рамой wcf: фигура шириной в двадцать
	-- студов через уступ стены иначе легла бы половиной в камень
	local function figure(side, z, fig)
		local vmin, vmax = math.huge, -math.huge
		for _, p in ipairs(fig.pts) do vmin, vmax = math.min(vmin, p[2]), math.max(vmax, p[2]) end
		-- крупно, но чтобы фигура влезла между 5 и потолком: у Скорпиона девять единиц в высоту
		local s = math.min(rng:NextNumber(2.4, 3.2), (CEIL - 7) / (vmax - vmin))
		local y = rng:NextNumber(5 - vmin * s, CEIL - 1 - vmax * s)
		local mirror = (rng:NextNumber() < 0.5) and -1 or 1
		local a = math.rad(rng:NextNumber(-12, 12))
		local pos = {}
		for i, p in ipairs(fig.pts) do
			local u, v = p[1] * s * mirror, p[2] * s
			local ru, rv = u * math.cos(a) - v * math.sin(a), u * math.sin(a) + v * math.cos(a)
			pos[i] = wcf(side, z + ru, y + rv, 0.3).Position
			star(decor, CFrame.new(pos[i]), (i <= fig.big) and 1.9 or rng:NextNumber(1.0, 1.4), STAR, 0.05)
		end
		for _, l in ipairs(fig.lines) do beam(decor, pos[l[1]], pos[l[2]], 0.32, LINE, 0.45) end
	end
	-- россыпь из двух-четырёх звёзд, изредка с одним ребром
	local function asterism(side, z)
		local y = rng:NextNumber(4, CEIL - 2)
		local prev
		for k = 1, rng:NextInteger(2, 4) do
			local cf = wcf(side, z + rng:NextNumber(-4, 4), math.clamp(y + rng:NextNumber(-3, 3), 3, CEIL), 0.35)
			star(decor, cf, rng:NextNumber(0.9, 1.3), (k == 1) and STAR or neonTone(), 0.08)
			if prev and rng:NextNumber() < 0.35 then beam(decor, prev, cf.Position, 0.28, LINE, 0.5) end
			prev = cf.Position
		end
	end
	-- одна яркая звезда с двумя лучами-бликами
	local function flare(side, z)
		local cf = wcf(side, z, rng:NextNumber(4, CEIL - 2), 0.4)
		local d = rng:NextNumber(1.2, 1.7)
		star(decor, cf, d, STAR, 0.05)
		for k = 0, 1 do
			local r = part(decor, BLOCK, Vector3.new(0.18, d * rng:NextNumber(3, 4.5), 0.18), cf * CFrame.Angles(0, 0, k * math.pi / 2 + math.rad(rng:NextNumber(-12, 12))), STAR, NEON)
			r.Transparency = 0.5
		end
	end
	-- жила по кладке: излом, как crack, но в высотах этой стены
	local function vein(side, z, y, len, tone, wid)
		local zc, yc = z, y
		local a = rng:NextNumber(-0.6, 0.6)
		for _ = 1, rng:NextInteger(3, 5) do
			local seg = len / 4 * rng:NextNumber(0.5, 1.4)
			a += (rng:NextNumber() < 0.5 and 1 or -1) * rng:NextNumber(0.8, 1.6)
			local nz, ny = zc + math.sin(a) * seg, math.clamp(yc + math.cos(a) * seg, 2, CEIL)
			beam(decor, wcf(side, zc, yc, 0.15).Position, wcf(side, nz, ny, 0.15).Position, wid, tone, 0.1)
			zc, yc = nz, ny
		end
	end
	-- карман в кладке: тёмное жерло, венец комьев по кромке, внутри друза
	local function geode(side, z, y, r)
		if nearStep(z, r + 2) then return end
		local cf = wcf(side, z, y, -0.3)
		part(decor, BALL, Vector3.new(r * 2, r * 1.6, 2.0), cf, C(8,6,16), Enum.Material.Basalt)
		local n = rng:NextInteger(5, 7)
		for k = 1, n do
			local a = k / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
			local w = r * rng:NextNumber(0.3, 0.5)
			part(decor, BALL, Vector3.new(w * 1.3, w, 0.9), cf * CFrame.new(math.cos(a) * r * 0.98, math.sin(a) * r * 0.78, 0.5) * CFrame.Angles(0, 0, a), DUST_L, SLATE)
		end
		local col = (rng:NextNumber() < 0.6) and CYAN or STAR
		for k = 1, rng:NextInteger(2, 3) do
			local a = rng:NextNumber(0, 6.28)
			local d = rng:NextNumber(0, r * 0.5)
			shard(decor, cf * CFrame.new(math.cos(a) * d, math.sin(a) * d * 0.7, -0.5) * CFrame.Angles(math.rad(rng:NextNumber(55, 90)), 0, rng:NextNumber(0, 6.28)), rng:NextNumber(4, 7), col, k ~= 2)
		end
	end
	-- туманность: плоские пятна фиолета и синевы с парой искр
	local function nebula(side, z)
		local y = rng:NextNumber(4, CEIL - 3)
		-- стопка из трёх прозрачных эллипсоидов, к ядру ярче и меньше: одно
		-- пятно пластика бликовало воздушным шариком, одно пятно неона горело
		-- синим яйцом — дымку даёт только наложение полупрозрачных слоёв
		-- слои сдвинуты друг от друга на треть размера и повёрнуты каждый
		-- по-своему: концентрическая стопка читалась мишенью
		local w, h = rng:NextNumber(10, 15), rng:NextNumber(5, 8)
		local hue = rng:NextNumber() < 0.5
		local layers = {
			{ 1.0, hue and C(50,26,120) or C(26,40,120), 0.72, 0.15 },
			{ 0.7, hue and C(90,34,140) or C(34,70,160), 0.62, 0.25 },
			{ 0.5, hue and C(140,50,150) or C(50,110,180), 0.55, 0.35 },
			{ 0.26, hue and C(200,110,230) or C(120,200,240), 0.5, 0.45 },
		}
		for i, l in ipairs(layers) do
			local off = (i == 1) and 0 or w * 0.16
			local n = part(decor, BALL, Vector3.new(w * l[1], h * l[1] * rng:NextNumber(0.8, 1.2), 0.4), wcf(side, z + rng:NextNumber(-off, off), y + rng:NextNumber(-off * 0.5, off * 0.5), l[4]) * CFrame.Angles(0, 0, rng:NextNumber(0, 3)), l[2], NEON)
			n.Transparency = l[3]
		end
		star(decor, wcf(side, z + rng:NextNumber(-3, 3), y + rng:NextNumber(-2, 2), 0.6), rng:NextNumber(0.6, 0.9), neonTone(), 0.15)
	end
	-- вымпел на кронштейне: шест наружу и вверх, полотнище висит вдоль стены
	local function pennant(side, z)
		local cf = wcf(side, z, rng:NextNumber(8, 26), 0)
		part(decor, CYL, Vector3.new(0.5, 1.3, 1.3), cf * CFrame.new(0, 0, 0.5) * CFrame.Angles(0, math.pi / 2, 0), STEEL_D, METAL)
		local pole = cf * CFrame.new(0, 0, 0.8) * CFrame.Angles(math.rad(55), 0, 0)
		part(decor, CYL, Vector3.new(6.4, 0.45, 0.45), pole * CFrame.new(0, 3.0, 0) * CFrame.Angles(0, 0, math.rad(90)), STEEL_L, METAL)
		star(decor, pole * CFrame.new(0, 6.2, 0), 0.7, STAR, 0.1)
		local fw, fh = rng:NextNumber(3.0, 4.0), rng:NextNumber(3.6, 4.6)
		local cloth = pole * CFrame.new(0, 4.4, 0) * CFrame.Angles(math.rad(-55), 0, 0) * CFrame.new(0, -fh / 2 + 0.2, 0)
		part(decor, BLOCK, Vector3.new(fw, fh, 0.14), cloth, CLOTH, Enum.Material.Fabric)
		part(decor, BALL, Vector3.new(1.3, 1.3, 0.24), cloth * CFrame.new(0, fh * 0.12, 0.12), STAR, NEON)
	end
	-- метеоритный желвак, вросший в кладку, с парой светящихся сколов
	local function nodule(side, z)
		local w = rng:NextNumber(3, 6)
		local cf = wcf(side, z, rng:NextNumber(3, 30), -w * 0.25)
		local n = part(decor, BALL, Vector3.new(w, w * 0.8, w * 0.9), cf * CFrame.Angles(0, 0, rng:NextNumber(0, 3)), STEEL_D, METAL)
		n.Reflectance = 0.06
		for _ = 1, rng:NextInteger(1, 2) do
			local g = part(decor, BALL, Vector3.new(w * 0.7, 0.45, 0.5), cf * CFrame.new(rng:NextNumber(-w * 0.2, w * 0.2), rng:NextNumber(-w * 0.2, w * 0.2), w * 0.44) * CFrame.Angles(0, 0, rng:NextNumber(0, 3)), glowTone(), NEON)
			g.Transparency = 0.1
		end
	end
	-- кабель с кронштейна под лентой кладки (лента 33.8..34.8 — кронштейн
	-- ниже неё, не сквозь), провисает вдоль стены, на конце фонарь
	local function cable(side, z)
		local zc, y = z, 33.4
		part(decor, BLOCK, Vector3.new(1.0, 0.5, 1.2), wcf(side, zc, y, 0.4), STEEL_D, METAL)
		local prev = wcf(side, zc, y - 0.3, 0.5).Position
		local n = 3
		for k = 1, n do
			zc += rng:NextNumber(-2.2, 2.2)
			y -= rng:NextNumber(2.6, 3.6)
			local at = wcf(side, zc, y, 0.5 + math.sin(k / n * math.pi) * 1.2).Position
			rod(decor, prev, at, 0.28, C(30,30,42), PLASTIC)
			prev = at
		end
		part(decor, BALL, Vector3.new(0.9, 1.3, 0.9), CFrame.new(prev - Vector3.new(0, 0.7, 0)), STEEL_D, METAL)
		star(decor, CFrame.new(prev - Vector3.new(0, 1.5, 0)), 0.8, glowTone(), 0.1)
	end
	-- кольцо-орбита у карниза: обруч из звеньев тёмного металла (каждое третье
	-- светится), внутри планета, на обруче луна. Верх наклонён в коридор;
	-- центр вынесен ровно на столько, чтобы нижняя точка не ушла в стену.
	local function orbit(side, z)
		local r = rng:NextNumber(5.0, 6.8)
		local tilt = math.rad(rng:NextNumber(25, 42))
		local cf = wcf(side, z, rng:NextNumber(22, 26), r * math.sin(tilt) + 0.5) * CFrame.Angles(tilt, 0, math.rad(rng:NextNumber(-25, 25)))
		local n = 10
		local prev = (cf * CFrame.new(r, 0, 0)).Position
		for k = 1, n do
			local a = k / n * math.pi * 2
			local at = (cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0)).Position
			local glow = (k % 3 == 0)
			local seg = rod(decor, prev, at, glow and 0.5 or 0.42, glow and CYAN or STEEL_D, glow and NEON or METAL, 0.3)
			if seg and glow then seg.Transparency = 0.1 end
			prev = at
		end
		part(decor, BALL, Vector3.new(r * 0.8, r * 0.8, r * 0.8), cf, (rng:NextNumber() < 0.5) and C(36,30,84) or C(70,36,60), PLASTIC)
		local ma = rng:NextNumber(0, 6.28)
		star(decor, cf * CFrame.new(math.cos(ma) * r, math.sin(ma) * r, 0), 0.9, MAGENTA, 0.1)
		-- крепление: ничто не висит в воздухе — стойка от стены к верхней точке
		-- обруча и короткий кронштейн под нижней
		local top, low = (cf * CFrame.new(0, r, 0)).Position, (cf * CFrame.new(0, -r, 0)).Position
		rod(decor, wcf(side, z, top.Y - 1.5, -0.6).Position, top, 0.5, STEEL_D)
		rod(decor, wcf(side, z, low.Y, -0.6).Position, low, 0.5, STEEL_D)
	end
	-- обломок станции, вросший в кладку: панель с рёбрами, ячейки батареи,
	-- рваная ферма наружу, огонёк, копоть вокруг
	local function wreck(side, z)
		local y = rng:NextNumber(8, 24)
		local cf = wcf(side, z, y, 0.2) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-30, 30)))
		local w, h = rng:NextNumber(7, 10), rng:NextNumber(4.5, 6)
		part(decor, BLOCK, Vector3.new(w, h, 0.7), cf, STEEL, METAL)
		for k = -1, 1 do part(decor, BLOCK, Vector3.new(0.5, h + 0.4, 1.0), cf * CFrame.new(k * w * 0.4, 0, 0.5), STEEL_D, METAL) end
		for i = 0, 1 do
			for j = 0, 1 do
				part(decor, BLOCK, Vector3.new(w * 0.19, h * 0.38, 0.2), cf * CFrame.new(w * 0.1 + i * w * 0.21, (j - 0.5) * h * 0.42, 0.45), CELL, PLASTIC)
			end
		end
		local ln = part(decor, BLOCK, Vector3.new(w * 0.42, 0.08, 0.1), cf * CFrame.new(w * 0.2, 0, 0.58), CYAN, NEON); ln.Transparency = 0.5
		local tip = (cf * CFrame.new(-w * 0.3, h * 0.2, 5.5)).Position
		for k = -1, 1, 2 do
			rod(decor, (cf * CFrame.new(-w * 0.3 + k * 1.0, h * 0.2 + k * 0.6, 0.3)).Position, tip, 0.35, STEEL_D)
		end
		star(decor, CFrame.new(tip), 0.7, MAGENTA, 0.1)
		for _ = 1, 2 do
			local sc = part(decor, BALL, Vector3.new(rng:NextNumber(3, 6), rng:NextNumber(2, 4), 0.5), wcf(side, z + rng:NextNumber(-6, 6), y + rng:NextNumber(-4, 4), 0.1), C(10,8,14), PLASTIC)
			sc.Transparency = 0.25
		end
	end

	----------------------------------------------------------------
	-- пол: низкое и у стены
	----------------------------------------------------------------
	-- кратер: вмятина-диск темнее пыли и вал из комьев по кромке
	local function crater(parent, x, z, r)
		part(parent, CYL, Vector3.new(0.3, r * 1.5, r * 1.5), CFrame.new(x, 0.1, z) * CFrame.Angles(0, 0, math.rad(90)), DUST_D, SLATE)
		local n = rng:NextInteger(6, 8)
		for k = 1, n do
			local a = k / n * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
			local w = r * rng:NextNumber(0.35, 0.6)
			part(parent, BALL, Vector3.new(w * 1.4, w * 0.7, w), CFrame.new(x + math.cos(a) * r, w * 0.22, z + math.sin(a) * r) * CFrame.Angles(0, -a, 0), (k % 2 == 0) and DUST_L or DUST, SLATE)
		end
		if rng:NextNumber() < 0.4 then
			local g = part(parent, BALL, Vector3.new(r * 0.6, 0.2, r * 0.25), CFrame.new(x, 0.15, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), glowTone(), NEON)
			g.Transparency = 0.2
		end
	end
	-- плиты: обсидиан (эллипсоид) и метеоритное железо (плоский блок с бликом)
	local function plates(parent, x, z)
		for _ = 1, rng:NextInteger(2, 4) do
			local w = rng:NextNumber(2.5, 5)
			local iron = rng:NextNumber() < 0.5
			local cf = CFrame.new(x + rng:NextNumber(-3, 3), w * 0.09, z + rng:NextNumber(-3, 3)) * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), rng:NextNumber(0, 3), math.rad(rng:NextNumber(-8, 8)))
			local p = part(parent, iron and BLOCK or BALL, iron and Vector3.new(w, w * 0.22, w * 0.7) or Vector3.new(w, w * 0.3, w * 0.8), cf, iron and STEEL or OBS, iron and METAL or PLASTIC)
			p.Reflectance = iron and 0.08 or 0
		end
	end
	-- лужа тени: ЧИСТАЯ ДЕКОРАЦИЯ — стопка двух дисков, снизу фиолетовая кромка
	local function puddle(parent, x, z, r)
		part(parent, CYL, Vector3.new(0.12, r * 2, r * 2), CFrame.new(x, 0.06, z) * CFrame.Angles(0, 0, math.rad(90)), C(64,30,120), PLASTIC)
		part(parent, CYL, Vector3.new(0.12, r * 2 - 1.2, r * 2 - 1.2), CFrame.new(x, 0.14, z) * CFrame.Angles(0, 0, math.rad(90)), C(6,4,12), PLASTIC)
		if rng:NextNumber() < 0.5 then star(parent, CFrame.new(x + rng:NextNumber(-r * 0.4, r * 0.4), 0.9, z + rng:NextNumber(-r * 0.4, r * 0.4)), 0.35, VIOLET, 0.3) end
	end
	-- кристаллы-звёзды на камне, низкие
	local function starCrystals(parent, x, z, big)
		rock(parent, rng, x, z, rng:NextNumber(3, 5), DUST_L, SLATE)
		local col = (rng:NextNumber() < 0.65) and CYAN or STAR
		for k = 1, rng:NextInteger(2, 4) do
			local a = rng:NextNumber(0, 6.28)
			local d = rng:NextNumber(0, 1.8)
			shard(parent, CFrame.new(x + math.cos(a) * d, 0.6, z + math.sin(a) * d) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(math.rad(rng:NextNumber(-22, 22)), 0, math.rad(rng:NextNumber(-22, 22))), rng:NextNumber(big and 4 or 2.5, big and 7 or 4.5), col, k ~= 3)
		end
	end
	-- антенна: мачта на плите, наверху тарелка с приёмником или шар-маяк
	local function antenna(parent, x, z, h)
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		part(parent, BLOCK, Vector3.new(2.4, 0.8, 2.4), cf * CFrame.new(0, 0.4, 0), STEEL_D, METAL)
		part(parent, CYL, Vector3.new(h, 0.6, 0.6), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), STEEL, METAL)
		if rng:NextNumber() < 0.6 then
			local dd = rng:NextNumber(2.4, 3.6)
			local dish = cf * CFrame.new(0, h, 0) * CFrame.Angles(0, 0, math.rad(50))
			part(parent, CYL, Vector3.new(0.3, dd, dd), dish, STEEL_L, METAL)
			star(parent, dish * CFrame.new(dd * 0.35, 0, 0), 0.5, CYAN, 0.1)
		else
			star(parent, cf * CFrame.new(0, h + 0.5, 0), 1.0, MAGENTA, 0.1)
			part(parent, CYL, Vector3.new(0.25, 1.8, 1.8), cf * CFrame.new(0, h * 0.7, 0) * CFrame.Angles(0, 0, math.rad(90)), STEEL_L, METAL)
		end
	end
	-- панель батареи, воткнувшаяся в пыль наискось: ячейки, стойка, огонёк
	local function debrisPanel(parent, x, z)
		local w, h = rng:NextNumber(4, 7), rng:NextNumber(2.5, 4)
		local cf = CFrame.new(x, 0.9, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(math.rad(14), 0, 0)
		part(parent, BLOCK, Vector3.new(w, 0.3, h), cf, STEEL, METAL)
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				part(parent, BLOCK, Vector3.new(w * 0.4, 0.12, h * 0.4), cf * CFrame.new(i * w * 0.24, 0.2, j * h * 0.24), CELL, PLASTIC)
			end
		end
		rod(parent, (cf * CFrame.new(w * 0.3, 0, -h * 0.3)).Position, (cf * CFrame.new(w * 0.3, 3.2, -h * 0.5)).Position, 0.3, STEEL_L)
		star(parent, cf * CFrame.new(-w * 0.35, 0.5, h * 0.3), 0.5, MAGENTA, 0.15)
	end
	-- флаг на шесте: тёмное полотнище с бирюзовой звездой, у подножия камни
	local function flag(parent, x, z)
		local h = rng:NextNumber(6, 9)
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-6, 6)))
		part(parent, CYL, Vector3.new(h, 0.4, 0.4), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), STEEL_L, METAL)
		star(parent, cf * CFrame.new(0, h + 0.2, 0), 0.5, STAR, 0.1)
		local fw, fh = rng:NextNumber(3.2, 4.4), rng:NextNumber(2.2, 2.8)
		local cloth = cf * CFrame.new(fw / 2 + 0.2, h - fh / 2 - 0.3, 0)
		part(parent, BLOCK, Vector3.new(fw, fh, 0.12), cloth, CLOTH, Enum.Material.Fabric)
		part(parent, BALL, Vector3.new(0.9, 0.9, 0.22), cloth * CFrame.new(0, 0, 0.1), CYAN, NEON)
		for _ = 1, rng:NextInteger(2, 3) do rock(parent, rng, x + rng:NextNumber(-1.5, 1.5), z + rng:NextNumber(-1.5, 1.5), rng:NextNumber(1, 2), DUST_L, SLATE) end
	end

	----------------------------------------------------------------
	-- крупное: спутник, тарелка, монолит, арка из ферм
	----------------------------------------------------------------
	-- корпус лежит ВДОЛЬ стены: борозда падения тянется по Z, а не в стену,
	-- крылья — к стене и в коридор
	local function satellite(x, z)
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, ((rng:NextNumber() < 0.5) and 1 or -1) * math.pi / 2 + rng:NextNumber(-0.4, 0.4), 0)
		local L, D = rng:NextNumber(9, 12), rng:NextNumber(4, 5.2)
		local body = cf * CFrame.new(0, D * 0.4, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(4, 10)))
		part(decor, CYL, Vector3.new(L, D, D), body, STEEL, METAL)
		for k = -1, 1, 2 do
			part(decor, CYL, Vector3.new(L * 0.16, D * 1.04, D * 1.04), body * CFrame.new(k * L * 0.3, 0, 0), C(150,118,40), Enum.Material.Foil)
			part(decor, CYL, Vector3.new(0.5, D * 0.8, D * 0.8), body * CFrame.new(k * L * 0.52, 0, 0), STEEL_D, METAL)
		end
		-- крылья батарей: одно целое, второе надломлено и легло на пыль
		for k = -1, 1, 2 do
			local wl = rng:NextNumber(7, 9)
			local drop = (k == 1) and math.asin(math.min(1, (D * 0.5 - 0.3) / (wl + 0.8))) or 0
			local wing = body * CFrame.new(0, D * 0.1, k * (D * 0.5 + 0.4)) * CFrame.Angles(drop * k, 0, 0)
			part(decor, BLOCK, Vector3.new(0.5, 0.5, 1.2), wing * CFrame.new(0, 0, k * 0.4), STEEL_D, METAL)
			local pnl = wing * CFrame.new(0, 0, k * (wl / 2 + 0.8))
			part(decor, BLOCK, Vector3.new(4.2, 0.25, wl), pnl, CELL, PLASTIC)
			for j = -1, 1 do
				local ln = part(decor, BLOCK, Vector3.new(4.0, 0.08, 0.12), pnl * CFrame.new(0, 0.17, j * wl * 0.3), CYAN, NEON)
				ln.Transparency = 0.5
			end
			local sp = part(decor, BLOCK, Vector3.new(0.12, 0.08, wl * 0.96), pnl * CFrame.new(0, 0.17, 0), CYAN, NEON)
			sp.Transparency = 0.5
		end
		local top = body * CFrame.new(-L * 0.1, D * 0.5, 0)
		part(decor, CYL, Vector3.new(0.3, 3.2, 3.2), top * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(60)), STEEL_L, METAL)
		star(decor, top * CFrame.new(1.0, 2.6, 0), 0.6, CYAN, 0.1)
		part(decor, CYL, Vector3.new(5, 0.25, 0.25), body * CFrame.new(L * 0.3, D * 0.5 + 2.4, 0) * CFrame.Angles(0, 0, math.rad(90)), STEEL_L, METAL)
		star(decor, body * CFrame.new(L * 0.3, D * 0.5 + 5.0, 0), 0.7, MAGENTA, 0.1)
		-- борозда падения позади, комья вокруг, искры
		part(decor, BALL, Vector3.new(L * 1.2, 0.6, D * 1.1), cf * CFrame.new(-L * 0.9, 0.05, 0), DUST_D, SLATE)
		for _ = 1, 4 do rock(decor, rng, x + rng:NextNumber(-L * 0.6, L * 0.6), z + rng:NextNumber(-D, D), rng:NextNumber(1.2, 2.4), DUST_L, SLATE) end
		for _ = 1, 3 do star(decor, body * CFrame.new(rng:NextNumber(-L * 0.4, L * 0.4), D * rng:NextNumber(0.3, 0.7), rng:NextNumber(-D * 0.5, D * 0.5)), rng:NextNumber(0.3, 0.5), MAGENTA, 0.2) end
		lamp(body * CFrame.new(0, D * 0.9, 0), MAGENTA, 24, 0.8)
	end
	-- большая тарелка: лицом вверх и в коридор, приёмник на трёх стойках
	local function bigDish(x, z, side)
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, (side > 0) and math.pi or 0, 0) * CFrame.Angles(0, math.rad(rng:NextNumber(-25, 25)), 0)
		local h = rng:NextNumber(6, 8)
		part(decor, BLOCK, Vector3.new(4.4, 1.4, 4.4), cf * CFrame.new(0, 0.7, 0), STEEL_D, METAL)
		part(decor, BLOCK, Vector3.new(3.2, 0.8, 3.2), cf * CFrame.new(0, 1.8, 0), STEEL, METAL)
		part(decor, CYL, Vector3.new(h, 1.4, 1.4), cf * CFrame.new(0, h / 2 + 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), STEEL, METAL)
		part(decor, BLOCK, Vector3.new(2.2, 2.2, 2.2), cf * CFrame.new(0, h + 1.6, 0), STEEL_D, METAL)
		local dd = rng:NextNumber(10, 13)
		local dish = cf * CFrame.new(0, h + 2.2, 0) * CFrame.Angles(0, 0, math.pi / 2 - math.rad(rng:NextNumber(35, 50)))
		part(decor, CYL, Vector3.new(0.6, dd, dd), dish, STEEL, METAL)
		part(decor, CYL, Vector3.new(0.3, dd * 0.88, dd * 0.88), dish * CFrame.new(0.35, 0, 0), STEEL_L, METAL)
		local f = dish * CFrame.new(dd * 0.42, 0, 0)
		for k = 0, 2 do
			local a = k / 3 * math.pi * 2
			rod(decor, (dish * CFrame.new(0.3, math.cos(a) * dd * 0.44, math.sin(a) * dd * 0.44)).Position, f.Position, 0.22, STEEL_L)
		end
		star(decor, f, 1.1, CYAN, 0.1)
		for k = 0, 3 do
			local a = k / 4 * math.pi * 2 + 0.4
			star(decor, dish * CFrame.new(0.4, math.cos(a) * dd * 0.48, math.sin(a) * dd * 0.48), 0.45, (k % 2 == 0) and CYAN or MAGENTA, 0.15)
		end
		for _ = 1, 3 do rock(decor, rng, x + rng:NextNumber(-3, 3), z + rng:NextNumber(-3, 3), rng:NextNumber(1.2, 2.6), DUST_L, SLATE) end
		lamp(f, CYAN, 26, 0.7)
	end
	-- монолит: плита обсидиана лицом в коридор, по лицу зигзаг неоновых жил,
	-- у подножия комья и лужа тени
	local function monolith(x, z, side)
		local h = rng:NextNumber(16, 24)
		local w, d = h * rng:NextNumber(0.2, 0.26), h * 0.12
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, side > 0 and -math.pi / 2 or math.pi / 2, 0) * CFrame.Angles(0, math.rad(rng:NextNumber(-20, 20)), 0) * CFrame.Angles(math.rad(rng:NextNumber(-4, 4)), 0, math.rad(rng:NextNumber(-5, 5)))
		part(decor, BLOCK, Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), OBS, PLASTIC)
		part(decor, WEDGE, Vector3.new(w, h * 0.12, d), cf * CFrame.new(0, h + h * 0.06, 0) * CFrame.Angles(0, math.pi, 0), OBS_L, PLASTIC)
		local u, v = rng:NextNumber(-w * 0.3, w * 0.3), 1.2
		local tone = glowTone()
		while v < h - 2 do
			local nu, nv = math.clamp(u + rng:NextNumber(-w * 0.35, w * 0.35), -w * 0.42, w * 0.42), v + rng:NextNumber(2.5, 4.5)
			beam(decor, (cf * CFrame.new(u, v, d / 2 + 0.1)).Position, (cf * CFrame.new(nu, nv, d / 2 + 0.1)).Position, 0.3, tone, 0.1)
			if rng:NextNumber() < 0.35 then
				beam(decor, (cf * CFrame.new(nu, nv, d / 2 + 0.1)).Position, (cf * CFrame.new(nu + rng:NextNumber(-1.6, 1.6), nv + rng:NextNumber(1, 2.2), d / 2 + 0.1)).Position, 0.2, (tone == CYAN) and MAGENTA or CYAN, 0.15)
			end
			u, v = nu, nv
		end
		for _ = 1, rng:NextInteger(3, 4) do rock(decor, rng, x + rng:NextNumber(-w * 0.6, w * 0.6), z + rng:NextNumber(-w * 0.6, w * 0.6), rng:NextNumber(1.4, 3), DUST_L, SLATE) end
		puddle(decor, x - side * (w * 0.5 + 3), z + rng:NextNumber(-3, 3), rng:NextNumber(2.5, 3.5))
		lamp(cf * CFrame.new(0, h * 0.45, d / 2 + 3), VIOLET, 30, 0.9)
	end
	-- арка из ферм через проход вдоль стены: две башни, свод из звеньев,
	-- фонарь под сводом и оборванный лист батареи
	local function trussArch(zb, side)
		local face = math.abs(faceAt(side, zb))
		local x0, x1 = side * (face - 4), side * (face - 18)
		local h = rng:NextNumber(14, 18)
		-- прутья 0.45 читались садовой аркой: башни 0.9, рельсы свода 0.75,
		-- поперечины через одну неоновые, на башнях щитки с ячейками
		for _, px in ipairs({ x0, x1 }) do
			part(decor, BLOCK, Vector3.new(4.2, 1.2, 4.2), CFrame.new(px, 0.6, zb), STEEL_D, METAL)
			for k = -1, 1, 2 do
				part(decor, CYL, Vector3.new(h, 0.9, 0.9), CFrame.new(px, h / 2 + 1.0, zb + k * 1.5) * CFrame.Angles(0, 0, math.rad(90)), STEEL, METAL)
			end
			for j = 0, 3 do
				local glow = (j % 2 == 1)
				local cr = part(decor, CYL, Vector3.new(3.6, glow and 0.4 or 0.45, glow and 0.4 or 0.45), CFrame.new(px, 3 + j * (h - 4) / 3, zb) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, math.rad(38) * ((j % 2 == 0) and 1 or -1)), glow and CYAN or STEEL_L, glow and NEON or METAL)
				if glow then cr.Transparency = 0.15 end
			end
			part(decor, BLOCK, Vector3.new(2.6, h * 0.42, 0.3), CFrame.new(px, h * 0.45, zb - 1.9), STEEL_D, METAL)
			for j = -1, 1, 2 do part(decor, BLOCK, Vector3.new(1.0, h * 0.16, 0.16), CFrame.new(px + j * 0.7, h * 0.45, zb - 2.1), CELL, PLASTIC) end
		end
		local prev = { Vector3.new(x0, h + 1.0, zb - 1.5), Vector3.new(x0, h + 1.0, zb + 1.5) }
		for k = 1, 6 do
			local t = k / 6
			local px, py = x0 + (x1 - x0) * t, h + 1.0 + math.sin(t * math.pi) * 5
			local cur = { Vector3.new(px, py, zb - 1.5), Vector3.new(px, py, zb + 1.5) }
			for j = 1, 2 do rod(decor, prev[j], cur[j], 0.75, STEEL) end
			local glow = (k % 2 == 0)
			local cr = part(decor, CYL, Vector3.new(3.2, glow and 0.4 or 0.4, glow and 0.4 or 0.4), CFrame.new(px, py, zb) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, math.rad(glow and 30 or -30)), glow and CYAN or STEEL_L, glow and NEON or METAL)
			if glow then cr.Transparency = 0.15 end
			prev = cur
		end
		local mid = Vector3.new((x0 + x1) / 2, h + 1.0 + 5, zb)
		rod(decor, mid, mid - Vector3.new(0, 2.2, 0), 0.2, STEEL_D)
		star(decor, CFrame.new(mid - Vector3.new(0, 2.7, 0)), 1.1, CYAN, 0.1)
		local hang = Vector3.new(x0 + (x1 - x0) * 0.8, h + 1.0 + math.sin(0.8 * math.pi) * 5, zb + 1.5)
		rod(decor, hang, hang - Vector3.new(0, 3.0, 0), 0.15, STEEL_D)
		local sheet = CFrame.new(hang - Vector3.new(0, 4.3, 0)) * CFrame.Angles(math.rad(8), 0, math.rad(-10))
		part(decor, BLOCK, Vector3.new(3.4, 2.6, 0.2), sheet, CELL, PLASTIC)
		local ln = part(decor, BLOCK, Vector3.new(3.2, 0.1, 0.08), sheet * CFrame.new(0, 0, 0.14), CYAN, NEON); ln.Transparency = 0.5
	end

	----------------------------------------------------------------
	-- раскладка
	----------------------------------------------------------------
	-- крупное по очереди, стороны чередуются; пол у стен потом его обходит
	local bigAt = { [1] = {}, [-1] = {} }
	local function nearBig(side, z, m)
		for _, b in ipairs(bigAt[side]) do if math.abs(z - b) < m then return true end end
		return false
	end
	local BIG = { "satellite", "dish", "monolith", "arch" }
	local zb = Z0 + 45
	local i = 0
	while zb < Z1 - 45 do
		local side = (i % 2 == 0) and 1 or -1
		if nearStep(zb, 16) then zb += 16 end
		local face = math.abs(faceAt(side, zb))
		-- сдвиг на i//2: при side = i % 2 голый i % 4 прибивал бы каждый вид к одной стороне
		local kind = BIG[(i + math.floor(i / 2)) % 4 + 1]
		if kind == "satellite" then satellite(side * (face - rng:NextNumber(13, 15)), zb)
		elseif kind == "dish" then bigDish(side * (face - rng:NextNumber(9, 12)), zb, side)
		elseif kind == "monolith" then monolith(side * (face - rng:NextNumber(7, 12)), zb, side)
		else trussArch(zb, side) end
		table.insert(bigAt[side], zb)
		zb += rng:NextNumber(72, 92)
		i += 1
	end
	-- созвездия: восемь фигур по кругу, стороны начинают с разных
	for _, side in ipairs({ 1, -1 }) do
		local zf = Z0 + rng:NextNumber(40, 120)
		local idx = (side > 0) and 0 or 4
		while zf < Z1 - 60 do
			if nearStep(zf, 14) then zf += 14 end
			figure(side, zf, FIGURES[idx % #FIGURES + 1])
			idx += 1
			zf += rng:NextNumber(250, 330)
		end
	end
	-- кольца-орбиты у карниза
	for _, side in ipairs({ 1, -1 }) do
		local zr = Z0 + rng:NextNumber(30, 90)
		while zr < Z1 - 30 do
			if nearStep(zr, 8) then zr += 10 end
			orbit(side, zr)
			zr += rng:NextNumber(120, 160)
		end
	end
	-- обломки станции в кладке, по три на сторону
	for _, side in ipairs({ 1, -1 }) do
		local zw = Z0 + rng:NextNumber(120, 300)
		while zw < Z1 - 100 do
			if nearStep(zw, 10) then zw += 12 end
			wreck(side, zw)
			zw += rng:NextNumber(560, 760)
		end
	end
	-- обход стены
	along(rng, Z0, Z1, 9, 14, function(side, z)
		local r = rng:NextNumber()
		if r < 0.2 then asterism(side, z)
		elseif r < 0.34 then vein(side, z + rng:NextNumber(-3, 3), rng:NextNumber(3, 30), rng:NextNumber(6, 14), glowTone(), 0.5)
		elseif r < 0.4 then geode(side, z, rng:NextNumber(8, 28), rng:NextNumber(3.5, 6))
		elseif r < 0.56 then nebula(side, z)
		elseif r < 0.63 then pennant(side, z)
		elseif r < 0.75 then nodule(side, z)
		elseif r < 0.83 then cable(side, z)
		else flare(side, z) end
	end)
	-- пол у стен
	along(rng, Z0, Z1, 24, 36, function(side, z)
		if nearBig(side, z, 15) then return end
		local face = math.abs(faceAt(side, z))
		local r = rng:NextNumber()
		if r < 0.2 then
			local cr = rng:NextNumber(3, 5.5)
			crater(decor, side * (face - cr - rng:NextNumber(1.5, 6)), z, cr)
		elseif r < 0.36 then plates(decor, side * (face - rng:NextNumber(5, 12)), z)
		elseif r < 0.5 then
			local pr = rng:NextNumber(3, 5)
			puddle(decor, side * (face - pr - rng:NextNumber(1, 7)), z, pr)
		elseif r < 0.66 then starCrystals(decor, side * (face - rng:NextNumber(4, 12)), z, rng:NextNumber() < 0.3)
		elseif r < 0.8 then antenna(decor, side * (face - rng:NextNumber(4, 12)), z, rng:NextNumber(6, 9))
		elseif r < 0.9 then debrisPanel(decor, side * (face - rng:NextNumber(5, 12)), z)
		else flag(decor, side * (face - rng:NextNumber(4, 10)), z) end
	end)
	specks(decor, rng, Z0, Z1, 60, C(200,240,255), 2, 26, 22)
	decor.Parent = folder

	----------------------------------------------------------------
	-- кучки «в центре» — приём build-floor-decor: по обе стороны тропы,
	-- не ближе 18 к камням тропы, 21 к стене и 9 к оси коридора
	----------------------------------------------------------------
	local stones = {}
	for _, p in ipairs(workspace.Map.Path:GetChildren()) do
		if p:IsA("BasePart") and p.Position.Z >= Z0 and p.Position.Z <= Z1 then table.insert(stones, p) end
	end
	local function pathX(z)
		local best, bx = math.huge, 0
		for _, p in ipairs(stones) do
			local d = math.abs(p.Position.Z - z)
			if d < best then best, bx = d, p.Position.X end
		end
		return bx
	end
	local floorM = Instance.new("Model"); floorM.Name = "cosmos_floor"
	local SETS = {
		function(m, x, z) crater(m, x, z, rng:NextNumber(2.2, 3.4)) end,
		function(m, x, z)   -- россыпь звёздной пыли на тёмном пятне
			part(m, BALL, Vector3.new(rng:NextNumber(5, 7), 0.5, rng:NextNumber(4, 6)), CFrame.new(x, 0.08, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), DUST_D, SLATE)
			for _ = 1, rng:NextInteger(6, 9) do
				local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(0, 2.8)
				star(m, CFrame.new(x + math.cos(a) * d, rng:NextNumber(0.2, 1.1), z + math.sin(a) * d), rng:NextNumber(0.28, 0.5), neonTone(), 0.15)
			end
		end,
		function(m, x, z)   -- обломки: пара листов металла, прут, огонёк
			for k = 1, rng:NextInteger(2, 3) do
				local w = rng:NextNumber(2, 3.6)
				local p = part(m, BLOCK, Vector3.new(w, 0.4, w * rng:NextNumber(0.5, 0.8)), CFrame.new(x + rng:NextNumber(-2, 2), 0.3 + k * 0.15, z + rng:NextNumber(-2, 2)) * CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), rng:NextNumber(0, 3), math.rad(rng:NextNumber(-12, 12))), (k == 1) and STEEL or STEEL_D, METAL)
				p.Reflectance = 0.06
			end
			rod(m, Vector3.new(x - 1.5, 0.3, z + 1), Vector3.new(x + 1.8, 2.4, z - 0.6), 0.3, STEEL_L)
			star(m, CFrame.new(x + rng:NextNumber(-1, 1), 0.6, z + rng:NextNumber(-1, 1)), 0.45, MAGENTA, 0.15)
		end,
		function(m, x, z) starCrystals(m, x, z, false) end,
		function(m, x, z) puddle(m, x, z, rng:NextNumber(2.2, 3.6)) end,
	}
	local placed = {}
	local zc = Z0 + 40
	local ci = 0
	while zc < Z1 - 30 do
		local hw = math.abs(faceAt(1, zc))
		for _, s in ipairs({ -1, 1 }) do
			if rng:NextNumber() < 0.15 then continue end
			local zz = zc + s * 9
			local px = pathX(zz)
			local x
			local lo, hi = -(hw - 30), px - 26
			if s > 0 then lo, hi = px + 26, hw - 30 end
			if lo >= hi then continue end   -- тропа ушла к самой стене: с этой стороны места нет
			for _ = 1, 30 do
				local cand = rng:NextNumber(lo, hi)
				if math.abs(cand) < 13 then continue end
				local ok = true
				for _, q in ipairs(placed) do
					if (Vector2.new(cand, zz) - q).Magnitude < 24 then ok = false break end
				end
				if ok then x = cand break end
			end
			if x then
				ci += 1
				SETS[(ci - 1) % #SETS + 1](floorM, x, zz)
				table.insert(placed, Vector2.new(x, zz))
			end
		end
		zc += rng:NextNumber(32, 42)
	end
	floorM.Parent = folder

	-- дорожка: тёмный сланец и неоновая крошка — своя часть path_decor
	local Path = workspace.Map.Path
	local pdecor = Path:FindFirstChild("path_decor")
	if not pdecor then pdecor = Instance.new("Model"); pdecor.Name = "path_decor"; pdecor.Parent = Path end
	for _, d in ipairs(pdecor:GetChildren()) do if d:GetAttribute("Zone") == "cosmos" then d:Destroy() end end
	local before = #pdecor:GetChildren()
	for _, p in ipairs(stones) do cosmosStone(pdecor, rng, p) end
	return ("%d, floor %d, lights %d, big %d, path stones %d + specks %d"):format(count(decor), count(floorM), lights, i, #stones, #pdecor:GetChildren() - before)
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
		-- небо (локация 10) — в НЫНЕШНИХ координатах; лестница ниже — в старых
		if z >= 11210.5 then return "sky" end
		if z >= 9170.5 then return "cosmos" end   -- космос (локация 9), тоже нынешние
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
			elseif zone == "sky" then
				-- небо: на белом полу камень (222,216,200) не виден — тёплый песчаник
				-- двух тонов (то же делает sky() у себя, чтобы не гонять paths по всей карте)
				p.Shape, p.Material, p.Color = BLOCK, Enum.Material.Sandstone, (n % 3 == 0) and C(176,164,144) or C(186,176,158)
			elseif zone == "cosmos" then
				cosmosStone(decor, rng, p)
			end
		end
	end
	decor.Parent = Path
	return n
end

local ZONE_FN = { paths = paths, meadow = meadow, tropics = tropics, jungle = jungle, ocean = ocean, sakura = sakura, mushroom = mushroom, crystal = crystal, volcano = volcano, sky = sky, cosmos = cosmos }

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
