--!nonstrict
-- КОРОБКА ЛОКАЦИЙ 9 (КОСМОС) И 10 (НЕБЕСНЫЕ ОСТРОВА) — земля, стены, изнанка,
-- тропа, торец (20 сентября 2026; владелец: «добавим две локации: космос
-- и небесные острова — сначала космическую, потом с небесными островами;
-- длину рассчитай, как у нас в сравнении с другими»). Замысел локаций —
-- docs/sky-cosmos.md. Здесь ТОЛЬКО коридор: убранство, кладку (см.
-- tools/build-masonry.lua, зоны cosmos и sky) и норы кладут другие
-- строители после.
--
-- Запуск: скопировать ОДНИМ ФАЙЛОМ в src/shared/ZonesBuildTool.luau (Rojo
-- синхронизирует, каталог заводить нельзя), в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.ZonesBuildTool:Clone(); c.Parent = workspace
--   print(require(c)()); c:Destroy()        -- обе локации
--   print(require(c)(10)); c:Destroy()      -- одна (9 или 10)
-- Файл из src/shared после этого удалить (файл, не папку): в игре ему
-- делать нечего. Из песочницы MCP (execute_luau) `require` недоступен:
-- модуль гоняется через loadstring(Source) + setfenv с подменённым
-- require, который читает Config так же, по Source. Границы локаций
-- берутся из Config.zones (космос 9170.5…11210.5, небо …13620.5).
-- ChangeHistoryService:SetWaypoint до и после — откат одним Ctrl+Z.
--
-- Идемпотентно: всё своё помечено атрибутами Zone = 9|10 и Built =
-- "zones-9-10", перед постройкой сносится и кладётся заново. Чужое
-- не трогается, кроме трёх швов с вулканом: торцевая стена вулкана
-- (Part на Z 9176 с брусом) СНОСИТСЯ — торец теперь у неба; сегмент
-- стены и слой изнанки вулкана, что заходили под старый торец за 9170.5,
-- ОБРЕЗАЮТСЯ по границе локации (правило шва: сегмент кончается ровно
-- на границе, как у пещеры/вулкана на 7443.2).
--
-- Что строится, в нынешних координатах места (карта ужата ×0.8):
--   * ЗЕМЛЯ — плиты по 44 вдоль Z, толщина 4, верх на Y 0, ширина —
--     внутренняя ширина коридора (до граней стен, как у вулкана: 192).
--     Коридор расширяется ТРЕМЯ УСТУПАМИ на первой трети локации: космос
--     192 → 208 (ступени по 2.67 на сторону на Z 9397 / 9624 / 9850),
--     небо 208 → 225.6 (по 2.93 на Z 11478 / 11746 / 12014). Уступ — это
--     торец узкого сегмента стены (2.7 студа): поперечных деталей на нём
--     не нужно, ступень меньше толщины стены (6.4), сегменты перекрываются
--     по X. Плита никогда не пересекает уступ: полосы между уступами
--     режутся на плиты сами. На границах локаций — ЖЁСТКИЙ срез цвета.
--   * СТЕНЫ — сегменты 6.4 × 36 на Y 18 (низ на 0), по ~94 вдоль Z, стык
--     в стык без щелей и без нахлёста, CanCollide; поверх — брус 6.4 × 6.4
--     на Y 36, повёрнутый на 90° (длина на локальной X — «карнизы стены
--     повёрнуты», правило в NOTES.md), проходимый, во всю длину сегмента.
--     Торец — стена 12.43 в толщину во всю ширину неба плюс стены, брус
--     поверх, внутренняя грань ровно на конце неба (13620.5).
--   * ИЗНАНКА — три слоя, как у всех локаций: Y −9.6 (ширина + 12.8, до
--     внешних граней стен, на всю длину и до внешней грани торца),
--     Y −24 (ширина − 24, короче на 60 с каждого конца), Y −40 (ширина
--     − 60, короче на 145), Rock, проходимые; слой длиннее 2000 режется
--     плитками — у детали потолок 2048 на ось, и слой на всё небо (2423)
--     молча ужимался до 2048 (космос 2 + 1 + 1 плитки, небо 2 + 2 + 2).
--   * ТРОПА — камни Map.Path: продолжение кривой от последних камней
--     вулкана (положение и наклон снимаются линейной подгонкой по камням
--     последних 160 студов, чтобы шов не рвался), дальше — сумма трёх
--     синусоид той же амплитуды (±30 около оси), две дорожки по ±2.6
--     от кривой, шаг ~6, камни 4.5–7.2 × 0.56 × 5–11, кое-где галька;
--     CanCollide = false. Цвет базовый (космос — тёмный сланец, небо —
--     кремовый), строитель убранства перекрасит.
--   * Map.Layout.ZoneEnd = конец неба, ZoneCount = 10; пустые папки
--     Map.Scenery/9_cosmos и 10_sky, если их нет.

local CHS = game:GetService("ChangeHistoryService")
local Map = workspace.Map
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local TAG = "zones-9-10"
local WALL_T = 6.4                 -- толщина стены (Layout.WallThickness)
local WALL_H = 36                  -- высота стены (Layout.WallHeight)
local END_T = 12.43                -- толщина торца — как у снесённого торца вулкана
local PLATE = 44.06                -- плита земли вдоль Z, как у вулкана
local SEG = 93.6                   -- сегмент стены вдоль Z, как у вулкана
local STEPS, WIDEN_SHARE = 3, 1 / 3 -- три уступа на первой трети локации

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local SLATE, BASALT, CONCRETE, ROCK = Enum.Material.Slate, Enum.Material.Basalt, Enum.Material.Concrete, Enum.Material.Rock

-- Ширина — итоговая внутренняя (между гранями стен); прежняя ширина
-- снимается с последней плиты земли перед локацией. Цвета — из
-- docs/sky-cosmos.md: космос — сине-фиолетовая пыль с редкими плитами
-- посветлее, стены тёмный базальт; небо — белый камень с кремовыми
-- плитами, стены светлый «облачный» камень.
local ZONES = {
	{ n = 9, theme = "cosmos", width = 208,
	  ground = { base = C(26, 24, 46), light = C(34, 32, 60), lightShare = 0.18, mat = SLATE },
	  wall = { color = C(20, 18, 36), mat = BASALT },
	  path = { color = C(40, 38, 60), mat = SLATE } },
	{ n = 10, theme = "sky", width = 225.6,
	  ground = { base = C(232, 228, 220), light = C(240, 234, 222), lightShare = 0.3, mat = CONCRETE },
	  wall = { color = C(214, 206, 190), mat = CONCRETE },
	  path = { color = C(222, 216, 200), mat = CONCRETE }, endWall = true },
}
for _, zone in ipairs(ZONES) do
	for _, cz in ipairs(Config.zones) do
		if cz.theme == zone.theme then
			zone.z0, zone.z1 = cz.z0, cz.z1
		end
	end
	assert(zone.z0 and zone.z1, "нет границ в Config.zones: " .. zone.theme)
end
local FIRST_Z0 = ZONES[1].z0       -- шов с вулканом: здесь старый торец и обрезка

local function mine(p)
	return p:GetAttribute("Built") == TAG
end

local function part(parent, name, size, cf, color, mat, zone, collide)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = collide == true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
	p:SetAttribute("Zone", zone)
	p:SetAttribute("Built", TAG)
	p.Parent = parent
	return p
end

----------------------------------------------------------------
-- швы с вулканом: снос старого торца, обрезка сегментов по границе
----------------------------------------------------------------
-- Торец: широкий по X (во всю ширину коридора), высокий, у границы.
local function removeEndWallNear(z)
	local removed = 0
	for _, p in ipairs(Map.Walls:GetChildren()) do
		if p:IsA("BasePart") and not mine(p) and p.Size.X > 150 and math.abs(p.Position.Z - z) < 30 then
			p:Destroy()
			removed += 1
		end
	end
	return removed
end

-- Обрезка по Z: деталь, чей дальний край заходит за `z`, укорачивается
-- так, чтобы кончаться ровно на `z`. Сдвиг — от ИСХОДНОГО центра
-- (правило из NOTES.md про разрез деталей).
local function trimTo(p, z)
	local half = p.Size.Z / 2
	local zMin, zMax = p.Position.Z - half, p.Position.Z + half
	if zMax <= z + 0.3 or zMin >= z then return false end
	local len = z - zMin
	p.Size = Vector3.new(p.Size.X, p.Size.Y, len)
	p.CFrame = p.CFrame + Vector3.new(0, 0, (zMin + len / 2) - p.Position.Z)
	return true
end

local function trimOverhangs(z)
	local n = 0
	for _, p in ipairs(Map.Walls:GetChildren()) do
		-- только тела боковых стен, лежащие вдоль Z (брус повёрнут, у него
		-- длина на локальной X — его не трогаем, он короче сегмента)
		if p:IsA("BasePart") and not mine(p) and p.Size.Y > 30 and p.Size.Z > p.Size.X and math.abs(p.Orientation.Y) < 1 then
			if trimTo(p, z) then
				n += 1
			end
		end
	end
	for _, p in ipairs(Map.Underside:GetChildren()) do
		if p:IsA("BasePart") and not mine(p) and trimTo(p, z) then
			n += 1
		end
	end
	return n
end

----------------------------------------------------------------
-- полосы ширины: прежняя ширина → своя тремя уступами на первой трети
----------------------------------------------------------------
local function widthBefore(z)
	local best, bestZ = nil, -math.huge
	for _, p in ipairs(Map.Ground:GetChildren()) do
		if p:IsA("BasePart") and p.Position.Z < z and p.Position.Z > bestZ and p.Size.X > 60 then
			best, bestZ = p, p.Position.Z
		end
	end
	return best and best.Size.X or nil
end

local function bands(zone, prevWidth)
	local L = zone.z1 - zone.z0
	local list = {}
	local zs = zone.z0
	for k = 1, STEPS do
		local ze = zone.z0 + L * WIDEN_SHARE * k / STEPS
		table.insert(list, { z0 = zs, z1 = ze, width = prevWidth + (zone.width - prevWidth) * (k - 1) / STEPS })
		zs = ze
	end
	table.insert(list, { z0 = zs, z1 = zone.z1, width = zone.width })
	return list
end

-- полоса [z0, z1] режется на n равных кусков по ~step
local function slices(z0, z1, step)
	local n = math.max(1, math.floor((z1 - z0) / step + 0.5))
	local len = (z1 - z0) / n
	local out = {}
	for i = 0, n - 1 do
		out[#out + 1] = { z0 + i * len, z0 + (i + 1) * len }
	end
	return out
end

----------------------------------------------------------------
-- земля
----------------------------------------------------------------
local function ground(zone, list, rng)
	local n = 0
	for _, b in ipairs(list) do
		for _, s in ipairs(slices(b.z0, b.z1, PLATE)) do
			local len = s[2] - s[1]
			local tone = rng:NextNumber(0, 1) < zone.ground.lightShare and zone.ground.light or zone.ground.base
			part(Map.Ground, "Ground", Vector3.new(b.width, 4, len), CFrame.new(0, -2, (s[1] + s[2]) / 2), tone, zone.ground.mat, zone.n, true)
			n += 1
		end
	end
	return n
end

----------------------------------------------------------------
-- стены: сегменты стык в стык, брус поверх, торец у последней локации
----------------------------------------------------------------
local function walls(zone, list)
	local n = 0
	for _, side in ipairs({ 1, -1 }) do
		for _, b in ipairs(list) do
			local x = side * (b.width / 2 + WALL_T / 2)
			for _, s in ipairs(slices(b.z0, b.z1, SEG)) do
				local len = s[2] - s[1]
				local zc = (s[1] + s[2]) / 2
				part(Map.Walls, "Wall", Vector3.new(WALL_T, WALL_H, len), CFrame.new(x, WALL_H / 2, zc), zone.wall.color, zone.wall.mat, zone.n, true)
				-- брус: длина на локальной X, поворот на 90° вокруг Y
				part(Map.Walls, "WallCap", Vector3.new(len, WALL_T, WALL_T), CFrame.new(x, WALL_H, zc) * CFrame.Angles(0, math.rad(90), 0), zone.wall.color, zone.wall.mat, zone.n, false)
				n += 2
			end
		end
	end
	if zone.endWall then
		local w = zone.width + 2 * WALL_T
		local zc = zone.z1 + END_T / 2
		part(Map.Walls, "EndWall", Vector3.new(w, WALL_H, END_T), CFrame.new(0, WALL_H / 2, zc), zone.wall.color, zone.wall.mat, zone.n, true)
		part(Map.Walls, "EndCap", Vector3.new(w, WALL_T, 12), CFrame.new(0, WALL_H, zc), zone.wall.color, zone.wall.mat, zone.n, false)
		n += 2
	end
	return n
end

----------------------------------------------------------------
-- изнанка: три слоя по схеме прежних локаций
----------------------------------------------------------------
-- У детали Roblox потолок 2048 студов на ось: слой на всё небо (2423)
-- молча ужался до 2048 и лёг посередине — торцы локации остались без
-- изнанки (та же яма, что была у крыши Bounds). Слой длиннее MAX_LEN
-- режется на равные плитки стык в стык.
local MAX_LEN = 2000
local function tiles(a, b)
	local n = math.max(1, math.ceil((b - a) / MAX_LEN))
	local len = (b - a) / n
	local out = {}
	for i = 0, n - 1 do
		out[#out + 1] = { a + i * len, a + (i + 1) * len }
	end
	return out
end

local function underside(zone)
	local z1 = zone.z1 + (zone.endWall and END_T + 0.5 or 0)  -- под торец, до его внешней грани
	local w = zone.width
	local layers = {
		{ y = -9.6, h = 14.4, w = w + 12.8, inset = 0,   color = C(124, 98, 76) },
		{ y = -24,  h = 16,   w = w - 24,   inset = 60,  color = C(96, 74, 58) },
		{ y = -40,  h = 19.2, w = w - 60,   inset = 145, color = C(96, 74, 58) },
	}
	local n = 0
	for i, l in ipairs(layers) do
		for _, t in ipairs(tiles(zone.z0 + l.inset, z1 - l.inset)) do
			part(Map.Underside, "Under" .. i, Vector3.new(l.w, l.h, t[2] - t[1]), CFrame.new(0, l.y, (t[1] + t[2]) / 2), l.color, ROCK, zone.n, false)
			n += 1
		end
	end
	return n
end

----------------------------------------------------------------
-- тропа: кривая продолжает последние камни, две дорожки, галька
----------------------------------------------------------------
-- Кривая — сумма трёх синусоид: длинная волна ±22 (период 2600), средняя
-- ±8 (950) и рябь ±4 (300). Фаза длинной и уровень C подбираются так,
-- чтобы в точке шва совпали положение и наклон с подгонкой по камням
-- вулкана — иначе на 9170.5 тропа ломалась бы углом.
local function curveFrom(x0, slope, zStart)
	local a, k1 = 22, 2 * math.pi / 2600
	local b, k2 = 8, 2 * math.pi / 950
	local c, k3 = 4, 2 * math.pi / 300
	local cosPhi = math.clamp((slope - b * k2) / (a * k1), -1, 1)
	local phi = math.acos(cosPhi)            -- sin(phi) ≥ 0: уровень C уходит к оси, не от неё
	local level = x0 - a * math.sin(phi) - c
	return function(z)
		local u = z - zStart
		return level + a * math.sin(k1 * u + phi) + b * math.sin(k2 * u) + c * math.cos(k3 * u)
	end
end

-- линейная подгонка X по Z камней в [z − span, z]: положение и наклон на шве
local function pathFit(z, span)
	local sx, sz, sxz, szz, n = 0, 0, 0, 0, 0
	for _, p in ipairs(Map.Path:GetChildren()) do
		if p:IsA("BasePart") and not mine(p) and p.Size.X >= 4 and p.Position.Z > z - span and p.Position.Z <= z then
			local px, pz = p.Position.X, p.Position.Z - z
			sx += px
			sz += pz
			sxz += px * pz
			szz += pz * pz
			n += 1
		end
	end
	if n < 4 then return 33, 0.03 end     -- камней нет: продолжаем как кончался вулкан
	local mz, mx = sz / n, sx / n
	local slope = (sxz - n * mz * mx) / math.max(szz - n * mz * mz, 1e-6)
	return mx + slope * (0 - mz), slope
end

local function path(zone, curve, rng)
	local n = 0
	local z = zone.z0 + rng:NextNumber(2, 5)
	local track = 1
	local nextPebble = zone.z0 + rng:NextNumber(8, 20)
	while z < zone.z1 - 4 do
		local x = curve(z)
		local dir = math.deg(math.atan((curve(z + 1) - curve(z - 1)) / 2))
		-- две дорожки: камни ложатся то правее, то левее кривой
		local off = track * 2.6 + rng:NextNumber(-1.2, 1.2)
		track = -track
		local size = Vector3.new(rng:NextNumber(4.5, 7.2), 0.56, rng:NextNumber(5, 11))
		-- локальная Z камня (длина) ложится по касательной: поворот вокруг Y
		-- на угол касательной от оси Z (+X — положительный), плюс разброс
		local cf = CFrame.new(x + off, 0.28, z) * CFrame.Angles(0, math.rad(dir + rng:NextNumber(-25, 25)), 0)
		part(Map.Path, "Stone", size, cf, zone.path.color, zone.path.mat, zone.n, false)
		n += 1
		if z >= nextPebble then
			local side = rng:NextNumber(0, 1) < 0.5 and -1 or 1
			local pcf = CFrame.new(x + side * rng:NextNumber(4, 6.5), 0.24, z + rng:NextNumber(-2, 2)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
			part(Map.Path, "Pebble", Vector3.new(rng:NextNumber(2.2, 2.6), 0.48, rng:NextNumber(2.1, 2.5)), pcf, zone.path.color, zone.path.mat, zone.n, false)
			n += 1
			nextPebble = z + rng:NextNumber(18, 26)
		end
		z += rng:NextNumber(5, 7)
	end
	return n
end

----------------------------------------------------------------
-- сборка
----------------------------------------------------------------
local function clear(zoneN)
	local n = 0
	for _, folder in ipairs({ Map.Ground, Map.Walls, Map.Underside, Map.Path }) do
		for _, p in ipairs(folder:GetChildren()) do
			if mine(p) and (zoneN == nil or p:GetAttribute("Zone") == zoneN) then
				p:Destroy()
				n += 1
			end
		end
	end
	return n
end

local function build(zone, curve)
	local prev = widthBefore(zone.z0 + 0.5)
	assert(prev, "нет плиты земли перед локацией " .. zone.theme)
	local list = bands(zone, prev)
	local rng = Random.new(zone.n * 100 + 3)
	local counts = {
		ground = ground(zone, list, rng),
		walls = walls(zone, list),
		underside = underside(zone),
		path = path(zone, curve, rng),
	}
	local steps = {}
	for i = 2, #list do
		steps[#steps + 1] = string.format("%.1f→±%.2f", list[i].z0, list[i].width / 2)
	end
	local folder = Map.Scenery:FindFirstChild(("%d_%s"):format(zone.n, zone.theme))
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = ("%d_%s"):format(zone.n, zone.theme)
		folder.Parent = Map.Scenery
	end
	return string.format("%s [%.1f…%.1f] ширина %.1f→%.1f, уступы %s: земля %d, стены %d, изнанка %d, тропа %d",
		zone.theme, zone.z0, zone.z1, prev, zone.width, table.concat(steps, " "),
		counts.ground, counts.walls, counts.underside, counts.path)
end

-- Без аргумента — обе локации; с номером — только одна (`f(10)`).
-- Тропа неба продолжает тропу космоса, поэтому одна локация без другой
-- строится по той же кривой (кривая считается от шва с вулканом).
return function(only)
	CHS:SetWaypoint("zones 9-10 before")
	local report = {}
	local removed = clear(only)
	local x0, slope = pathFit(FIRST_Z0, 160)
	local curve = curveFrom(x0, slope, FIRST_Z0)
	if only == nil or only == ZONES[1].n then
		local endWalls = removeEndWallNear(FIRST_Z0)
		local trimmed = trimOverhangs(FIRST_Z0)
		table.insert(report, string.format("шов с вулканом: снесён торец (%d), обрезано по %.1f: %d; тропа от X %.1f, наклон %.3f",
			endWalls, FIRST_Z0, trimmed, x0, slope))
	end
	for _, zone in ipairs(ZONES) do
		if only == nil or zone.n == only then
			local ok, res = pcall(build, zone, curve)
			table.insert(report, ok and res or ("FAIL " .. zone.theme .. ": " .. tostring(res)))
		end
	end
	local layout = Map:FindFirstChild("Layout")
	if layout then
		layout:SetAttribute("ZoneEnd", Config.zones[#Config.zones].z1)
		layout:SetAttribute("ZoneCount", #Config.zones)
	end
	CHS:SetWaypoint("zones 9-10 after")
	local text = ("снесено своего: %d | "):format(removed) .. table.concat(report, " | ")
	print(text)
	return text
end
