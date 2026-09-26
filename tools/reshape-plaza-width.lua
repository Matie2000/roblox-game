--!nocheck
-- ПЛОЩАДЬ КОРОЧЕ, КОРИДОР ШИРЕ (21 сентября 2026; владелец: «серую платформу
-- чуть меньше, сжать эту территорию — чтобы не так растянута была длина
-- от первого огорода до входа в локации» и «локации чуть шире, в полраза»).
--
-- Одноразовый переезд, два действия в одном вызове:
--   1. ПОЛОСА БАЗЫ Z 528…576 ВЫРЕЗАНА (SHIFT = 48): всё в карте с центром
--      за 572 (передняя стена базы с косяками, весь коридор — земля, стены,
--      изнанка, убранство, море, мост, overhead) едет на −48; что тянется
--      через срез (плиты площади, земля и изнанка базы) — укорачивается;
--      сегменты боковых стен базы внутри полосы сносятся, задевающий срез —
--      режется. Площадь 424…568 → 424…520 (96 в глубину), порог 576 → 528,
--      конец карты 11011.6 → 10963.6. Осевые дорожек (атрибут PathLine) — −48.
--   2. КОРИДОР ×WIDEN (1.5) ПО ШИРИНЕ: боковые сегменты стен — грань
--      ×1.5 (луг 52 → 78, небо 112.8 → 169.2), поперечные уступы и торец —
--      x и Size.X ×1.5, плиты земли и изнанки коридора — Size.X ×1.5.
--      Убранство, утёсы и дорожки локаций потом пересобираются
--      build-cartoon-zones (грань берётся со стен), база — build-cartoon-base.
--   3. Море океана заново: старые полосы воды, пена и песок снесены, вместо
--      них одна плоская полупрозрачная плита воды во всю новую ширину
--      (Y 0.5…3.5, дно 0), мост как был.
--   4. Старые норы в месте (Map.DigSpots) снесены — сервер кладёт свои.
--   5. Layout: BaseZ1 528, PlazaZ1 520, ZoneEnd −48.
-- Код правится руками ПОСЛЕ: Config.threshold 528, Config.zones z0/z1 −48,
-- Shops.slotZ, Board.BOARD_Z; тулы базы берут границы из Layout.
--
-- Запуск: копия одним файлом в src/shared/ReshapeTool.luau, загрузчик
-- по Source из песочницы MCP, T.run() — ОДИН РАЗ (не идемпотентно!);
-- waypoint до/после; файл удалить.

local CHS = game:GetService("ChangeHistoryService")
local V3 = Vector3.new
local MAP = workspace:WaitForChild("Map")
local L = MAP.Layout

local SHIFT = 48
local CUT = 576 - SHIFT            -- 528: новый порог
local OLD_FRONT = 572              -- всё с центром за этой Z — коридор и передняя стена
local WIDEN = 1.5
local SEA_Z0, SEA_Z1 = 2370.1 - SHIFT, 3072.6 - SHIFT

local T = {}

local function partsOf(inst)
	local out = {}
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(out, d) end
	end
	return out
end

-- укоротить деталь по мировой Z: сохранить minZ, новый maxZ
local function clipMax(p, newMax)
	local minZ = p.Position.Z - p.Size.Z / 2
	local len = newMax - minZ
	if len <= 0.5 then
		p:Destroy()
		return
	end
	p.Size = V3(p.Size.X, p.Size.Y, len)
	p.CFrame = p.CFrame - p.Position + V3(p.Position.X, p.Position.Y, minZ + len / 2)
end

function T.run()
	if L:GetAttribute("BaseZ1") ~= 576 then
		return "уже переезжало (BaseZ1 = " .. tostring(L:GetAttribute("BaseZ1")) .. ")"
	end
	CHS:SetWaypoint("reshape: before")
	local report = {}

	-- 0. Витрина и превью — снести, пересоберутся тулами
	local base = MAP.Scenery:FindFirstChild("0_base")
	local c = base and base:FindFirstChild("cartoon")
	if c then c:Destroy() end
	local kp = workspace:FindFirstChild("KioskPreview")
	if kp then kp:Destroy() end
	local ds = MAP:FindFirstChild("DigSpots")
	if ds then ds:ClearAllChildren() end

	-- 1. Стены базы: полоса 528…576 боковых стен
	local cut, clipped = 0, 0
	for _, p in ipairs(MAP.Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Position.Z <= OLD_FRONT and p.Size.Z > p.Size.X then
			local minZ, maxZ = p.Position.Z - p.Size.Z / 2, p.Position.Z + p.Size.Z / 2
			if minZ >= CUT - 0.1 then
				p:Destroy()
				cut += 1
			elseif maxZ > CUT + 0.1 then
				clipMax(p, CUT)
				clipped += 1
			end
		end
	end
	-- 2. Плиты через срез: площадь, земля и изнанка базы
	local function clipStraddlers(folder)
		for _, p in ipairs(partsOf(folder)) do
			if p.Position.Z <= OLD_FRONT and p.Position.Z + p.Size.Z / 2 > CUT + 0.1 then
				clipMax(p, p.Position.Z + p.Size.Z / 2 - SHIFT)
				clipped += 1
			end
		end
	end
	clipStraddlers(MAP.Ground)
	clipStraddlers(MAP.Underside)
	table.insert(report, string.format("база: снесено сегментов %d, укорочено %d", cut, clipped))

	-- 3. Переезд коридора на −48 (всё с центром за 572) и расширение ×1.5
	local moved, widened = 0, 0
	local function shiftAll(folder)
		for _, p in ipairs(partsOf(folder)) do
			if p.Position.Z > OLD_FRONT then
				p.CFrame = p.CFrame - V3(0, 0, SHIFT)
				moved += 1
			end
		end
	end
	for _, name in ipairs({ "Ground", "Walls", "Underside", "Scenery", "Path" }) do
		local f = MAP:FindFirstChild(name)
		if f then shiftAll(f) end
	end
	-- стены коридора: боковые — грань ×1.5, поперечные — x и ширина ×1.5
	for _, p in ipairs(MAP.Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Position.Z > CUT + 4 then
			if p.Size.Z > p.Size.X then
				local side = p.Position.X > 0 and 1 or -1
				local face = math.abs(p.Position.X) - p.Size.X / 2
				local nx = side * (face * WIDEN + p.Size.X / 2)
				p.CFrame = p.CFrame - p.Position + V3(nx, p.Position.Y, p.Position.Z)
				widened += 1
			else
				p.Size = V3(p.Size.X * WIDEN, p.Size.Y, p.Size.Z)
				p.CFrame = p.CFrame - p.Position + V3(p.Position.X * WIDEN, p.Position.Y, p.Position.Z)
				widened += 1
			end
		end
	end
	for _, name in ipairs({ "Ground", "Underside" }) do
		for _, p in ipairs(partsOf(MAP[name])) do
			if p.Position.Z > CUT + 4 then
				p.Size = V3(p.Size.X * WIDEN, p.Size.Y, p.Size.Z)
				p.CFrame = p.CFrame - p.Position + V3(p.Position.X * WIDEN, p.Position.Y, p.Position.Z)
				widened += 1
			end
		end
	end
	table.insert(report, string.format("коридор: переехало %d, расширено %d", moved, widened))

	-- 4. Осевые дорожек
	local lines = 0
	for _, f in ipairs(MAP.Scenery:GetChildren()) do
		local s = f:GetAttribute("PathLine")
		if s and #s > 0 then
			local enc = {}
			for x, z in string.gmatch(s, "([-%d%.]+),([-%d%.]+)") do
				table.insert(enc, string.format("%.2f,%.2f", tonumber(x), tonumber(z) - SHIFT))
			end
			f:SetAttribute("PathLine", table.concat(enc, ";"))
			lines += 1
		end
	end
	table.insert(report, "осевых дорожек сдвинуто: " .. lines)

	-- 5. Море заново: плоская вода во всю ширину океана
	local sea = MAP.Scenery:FindFirstChild("Sea")
	if sea then
		local gone = 0
		for _, ch in ipairs(sea:GetChildren()) do
			if ch.Name ~= "Bridge" then
				ch:Destroy()
				gone += 1
			end
		end
		local half = 0
		for _, p in ipairs(MAP.Walls:GetChildren()) do
			if p:IsA("BasePart") and p.Size.Z > p.Size.X and p.Position.Z > SEA_Z0 and p.Position.Z < SEA_Z1 then
				half = math.max(half, math.abs(p.Position.X) - p.Size.X / 2)
			end
		end
		local w = Instance.new("Part")
		w.Name = "Water"
		w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch = true, false, false, false
		w.Material = Enum.Material.SmoothPlastic
		w.Color = Color3.fromRGB(80, 186, 238)
		w.Transparency = 0.35
		w.Size = V3(half * 2 + 8, 3.0, SEA_Z1 - SEA_Z0)
		w.CFrame = CFrame.new(0, 2.0, (SEA_Z0 + SEA_Z1) / 2)
		w.CastShadow = false
		w.Parent = sea
		local deep = w:Clone()
		deep.Name = "WaterDeep"
		deep.Size = V3(half * 2 + 8, 0.6, SEA_Z1 - SEA_Z0)
		deep.CFrame = CFrame.new(0, 0.2, (SEA_Z0 + SEA_Z1) / 2)
		deep.Color = Color3.fromRGB(56, 150, 220)
		deep.Transparency = 0.2
		deep.Parent = sea
		table.insert(report, string.format("море: снесено %d, вода плитой на полуширину %.1f", gone, half))
	end

	-- 6. Layout
	L:SetAttribute("BaseZ1", CUT)
	L:SetAttribute("PlazaZ1", (L:GetAttribute("PlazaZ1") or 568) - SHIFT)
	L:SetAttribute("ZoneEnd", (L:GetAttribute("ZoneEnd") or 11011.6) - SHIFT)
	CHS:SetWaypoint("reshape: after")
	table.insert(report, "Layout: BaseZ1 " .. CUT .. ", PlazaZ1 " .. L:GetAttribute("PlazaZ1") .. ", ZoneEnd " .. L:GetAttribute("ZoneEnd"))
	return table.concat(report, "\n")
end

return T
