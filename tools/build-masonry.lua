-- Кладка на стенах коридора: все восемь локаций одним приёмом.
-- Запуск: скопировать ОДНИМ ФАЙЛОМ в src/shared/MasonryTool.luau (Rojo
-- синхронизирует, каталог заводить нельзя), в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.MasonryTool:Clone(); c.Parent = workspace
--   require(c)(); c:Destroy()
-- Файл из src/shared после этого удалить: в игре ему делать нечего.
-- Сносит старую кладку локации (любую модель в Scenery/<n>_<тема>,
-- в которой есть тёмная подложка 0.6×45) и кладёт новую. Запускать ПОСЛЕ
-- любой правки самих стен: грань берётся с сегментов Map.Walls.
--
-- Приём снят с джунглей и сакуры, которые одобрил владелец: тонкая тёмная
-- подложка по грани каждого сегмента стены, поверх неё шесть рядов длинных
-- блоков с шагом 7.4 и швом по длине, у каждой локации свои пять тонов.
-- Блоки кладутся СКВОЗНЫМ циклом по всей локации, грань считается под
-- каждый блок по фактическому сегменту стены; блок, который налез бы на
-- уступ стены (стена расширяется ступенями по 48 студов), режется по
-- уступу — так ни один не висит и ни один не тонет.
--
-- Кладка не сталкивается с игроком: стена и так глухая, а на выступе
-- в два студа гуманоид умеет стоять — и лез бы по рядам наверх.

local CHS = game:GetService("ChangeHistoryService")
local Scenery = workspace.Map.Scenery
local Walls = workspace.Map.Walls

local STEP = 7.4      -- шаг рядов
local ROW0 = 3.8      -- центр нижнего ряда
local ROWS = 6

local function C(r, g, b) return Color3.fromRGB(r, g, b) end

local ZONES = {
	{ n = 1, theme = "meadow",   z0 = 720,    z1 = 1095,    h = 6.6, len = { 20, 30 }, gap = 1.4, mat = Enum.Material.Sandstone,
	  tones = { C(206,184,148), C(192,170,134), C(218,198,162), C(180,158,122), C(200,178,142) },
	  back = C(96,78,58), cornice = C(214,194,158) },
	{ n = 2, theme = "tropics",  z0 = 1095,    z1 = 1516.5, h = 6.6, len = { 24, 34 }, gap = 1.6, mat = Enum.Material.Sandstone,
	  tones = { C(228,204,160), C(214,188,142), C(238,214,172), C(206,178,132), C(222,198,154) },
	  back = C(128,100,64), cornice = C(236,212,170) },
	{ n = 3, theme = "jungle",   z0 = 1516.5, z1 = 1995,   h = 6.6, len = { 24, 34 }, gap = 2.0, mat = Enum.Material.Rock,
	  tones = { C(142,140,134), C(158,156,150), C(128,126,120), C(172,170,162), C(150,152,144) },
	  back = C(58,58,62), cornice = nil },
	{ n = 4, theme = "ocean",    z0 = 1995,   z1 = 2539.5, h = 6.6, len = { 24, 34 }, gap = 1.8, mat = Enum.Material.Sandstone,
	  tones = { C(180,196,204), C(166,184,194), C(194,208,214), C(156,174,186), C(174,190,200) },
	  back = C(52,76,90), cornice = C(190,206,212) },
	{ n = 5, theme = "sakura",   z0 = 2539.5, z1 = 3148.5, h = 7.1, len = { 30, 44 }, gap = 0.94, mat = Enum.Material.Concrete,
	  tones = { C(176,170,192), C(148,142,168), C(162,156,180), C(140,134,160), C(156,151,176) },
	  back = C(96,90,112), cornice = C(176,170,192), strip = C(255,234,196) },
	{ n = 6, theme = "mushroom", z0 = 3148.5, z1 = 3841.5, h = 6.6, len = { 22, 32 }, gap = 1.8, mat = Enum.Material.Rock,
	  tones = { C(104,84,118), C(92,74,106), C(116,96,130), C(84,66,96), C(98,80,112) },
	  back = C(30,22,38), cornice = C(112,92,126) },
	{ n = 7, theme = "crystal",  z0 = 3841.5, z1 = 4629,   h = 6.8, len = { 26, 38 }, gap = 1.2, mat = Enum.Material.Slate,
	  tones = { C(126,140,182), C(112,126,168), C(140,154,194), C(104,118,160), C(120,134,176) },
	  back = C(40,46,72), cornice = C(136,150,190), strip = C(190,230,255), chips = C(200,240,255) },
	{ n = 8, theme = "volcano",  z0 = 4629,   z1 = 5511,   h = 6.6, len = { 22, 32 }, gap = 2.0, mat = Enum.Material.Basalt,
	  tones = { C(66,54,54), C(58,46,46), C(76,62,60), C(50,40,40), C(70,58,56) },
	  back = C(24,16,16), cornice = C(72,58,56), strip = C(255,110,40), chips = C(255,140,50), endWall = true },
}

local function part(parent, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
	p.Parent = parent
	return p
end

-- сегменты стены локации по стороне: { z0, z1, face }, face — внутренняя грань (со знаком)
local function segments(zone, side)
	local list = {}
	for _, p in ipairs(Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Size.Y > 40 and p.Size.Z > 20 and (p.Position.X > 0) == (side > 0) then
			local z0, z1 = p.Position.Z - p.Size.Z / 2, p.Position.Z + p.Size.Z / 2
			local zc = p.Position.Z
			if zc >= zone.z0 - 1 and zc < zone.z1 + 1 and z1 > zone.z0 and z0 < zone.z1 then
				local face = side > 0 and (p.Position.X - p.Size.X / 2) or (p.Position.X + p.Size.X / 2)
				table.insert(list, { z0 = math.max(z0, zone.z0), z1 = math.min(z1, zone.z1), face = face })
			end
		end
	end
	table.sort(list, function(a, b) return a.z0 < b.z0 end)
	return list
end

local function faceAt(segs, z)
	for _, s in ipairs(segs) do
		if z >= s.z0 - 0.01 and z <= s.z1 + 0.01 then return s.face end
	end
	return segs[#segs] and segs[#segs].face or 0
end

-- ТОРЦЕВАЯ СТЕНА последней локации (владелец, сентябрь 2026: «самая
-- последняя стена в локации с лавой не покрашена»). Строитель одевал
-- только боковые стены — segments() берёт детали с длиной по Z, а торец
-- лежит поперёк (Size.X 256). Здесь та же кладка по X между внутренними
-- гранями боковых стен: подложка, шесть рядов, карниз, лента и крошки —
-- всё в палитре локации, лицом в −Z.
local function endWall(zone, model, rng)
	local wall
	for _, p in ipairs(Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Size.Y > 40 and p.Size.X > 150 and math.abs(p.Position.Z - zone.z1) < 30 then wall = p end
	end
	if not wall then return 0 end
	local face = wall.Position.Z - wall.Size.Z / 2
	local x1 = faceAt(segments(zone, 1), zone.z1 - 1)
	local x0 = faceAt(segments(zone, -1), zone.z1 - 1)
	if x1 <= x0 then return 0 end
	local len, xc = x1 - x0, (x0 + x1) / 2
	local count = 0
	part(model, Vector3.new(len, 45, 0.6), CFrame.new(xc, 22.5, face - 0.3), zone.back, Enum.Material.Slate)
	count += 1
	if zone.cornice then
		part(model, Vector3.new(len + 4, 1.8, 4), CFrame.new(xc, 44.6, face - 1.8), zone.cornice, zone.mat)
		count += 1
	end
	if zone.strip then
		local n = part(model, Vector3.new(len, 1.3, 1.3), CFrame.new(xc, 42.9, face - 3.5), zone.strip, Enum.Material.Neon)
		n.Transparency = 0.05
		count += 1
	end
	for row = 0, ROWS - 1 do
		local y = ROW0 + row * STEP
		local x = x0 + 0.6
		local first = (row % 2 == 1) and rng:NextNumber(zone.len[1] * 0.35, zone.len[1] * 0.7) or nil
		while x < x1 - 3 do
			local bl = first or rng:NextNumber(zone.len[1], zone.len[2])
			first = nil
			local e = math.min(x + bl, x1 - 0.6)
			if e - x >= 3 then
				local tone = zone.tones[rng:NextInteger(1, #zone.tones)]
				part(model, Vector3.new(e - x, zone.h, 2), CFrame.new((x + e) / 2, y, face - 1.6), tone, zone.mat)
				count += 1
			end
			x = e + zone.gap
		end
	end
	if zone.chips then
		local x = x0 + 10
		while x < x1 - 10 do
			local row = rng:NextInteger(0, ROWS - 2)
			local y = ROW0 + row * STEP + STEP / 2
			local n = part(model, Vector3.new(rng:NextNumber(2, 5), STEP - zone.h + 0.2, 0.5), CFrame.new(x, y, face - 1.6), zone.chips, Enum.Material.Neon)
			n.Transparency = 0.1
			count += 1
			x += rng:NextNumber(24, 44)
		end
	end
	return count
end

local function build(zone)
	local folder = Scenery[("%d_%s"):format(zone.n, zone.theme)]
	-- старую кладку долой: узнаём её по подложке 0.6×45
	for _, m in ipairs(folder:GetChildren()) do
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") and math.abs(d.Size.X - 0.6) < 0.01 and math.abs(d.Size.Y - 45) < 0.01 then
				m:Destroy()
				break
			end
		end
	end
	local model = Instance.new("Model")
	model.Name = zone.theme .. "_masonry"
	local rng = Random.new(zone.n * 1000 + 7)
	local count = 0
	for _, side in ipairs({ 1, -1 }) do
		local segs = segments(zone, side)
		-- подложка, карниз и лента — по сегментам
		for _, s in ipairs(segs) do
			local len = s.z1 - s.z0
			local zc = (s.z0 + s.z1) / 2
			part(model, Vector3.new(0.6, 45, len), CFrame.new(s.face - side * 0.3, 22.5, zc), zone.back, Enum.Material.Slate)
			if zone.cornice then
				part(model, Vector3.new(4, 1.8, len), CFrame.new(s.face - side * 1.8, 44.6, zc), zone.cornice, zone.mat)
			end
			if zone.strip then
				local n = part(model, Vector3.new(1.3, 1.3, len), CFrame.new(s.face - side * 3.5, 42.9, zc), zone.strip, Enum.Material.Neon)
				n.Transparency = 0.05
			end
			count += 1
		end
		-- уступы: где грань меняется
		local joints = {}
		for i = 2, #segs do
			if math.abs(segs[i].face - segs[i - 1].face) > 0.05 then table.insert(joints, segs[i].z0) end
		end
		for row = 0, ROWS - 1 do
			local y = ROW0 + row * STEP
			local z = zone.z0 + 0.6
			-- нечётные ряды начинаются с половинки: швы вразбежку
			local first = (row % 2 == 1) and rng:NextNumber(zone.len[1] * 0.35, zone.len[1] * 0.7) or nil
			while z < zone.z1 - 3 do
				local len = first or rng:NextNumber(zone.len[1], zone.len[2])
				first = nil
				local e = math.min(z + len, zone.z1 - 0.6)
				for _, j in ipairs(joints) do
					if j > z + 3 and j < e + zone.gap then
						e = j - zone.gap / 2
						break
					end
				end
				if e - z >= 3 then
					local zc = (z + e) / 2
					local face = faceAt(segs, zc)
					local tone = zone.tones[rng:NextInteger(1, #zone.tones)]
					part(model, Vector3.new(2, zone.h, e - z), CFrame.new(face - side * 1.6, y, zc), tone, zone.mat)
					count += 1
				end
				z = e + zone.gap
			end
		end
		-- светящиеся крошки в швах: кристалл и вулкан
		if zone.chips then
			local z = zone.z0 + 10
			while z < zone.z1 - 10 do
				local row = rng:NextInteger(0, ROWS - 2)
				local y = ROW0 + row * STEP + STEP / 2
				local face = faceAt(segs, z)
				local len = rng:NextNumber(2, 5)
				local n = part(model, Vector3.new(0.5, STEP - zone.h + 0.2, len), CFrame.new(face - side * 1.6, y, z), zone.chips, Enum.Material.Neon)
				n.Transparency = 0.1
				count += 1
				z += rng:NextNumber(24, 44)
			end
		end
	end
	if zone.endWall then count += endWall(zone, model, rng) end
	model.Parent = folder
	return count
end

-- Без аргумента — все восемь локаций; с номером — только одна (`f(8)`).
return function(only)
	CHS:SetWaypoint("masonry before")
	local report = {}
	for _, zone in ipairs(ZONES) do
		if only == nil or zone.n == only then
			local ok, res = pcall(build, zone)
			table.insert(report, ("%s: %s"):format(zone.theme, ok and tostring(res) or ("FAIL " .. tostring(res))))
		end
	end
	CHS:SetWaypoint("masonry after")
	print(table.concat(report, "  "))
	return table.concat(report, "  ")
end
