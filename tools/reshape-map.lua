--!nocheck
-- КАРТА КОРОЧЕ И ШИРЕ (22 сентября 2026; владелец: «сделай короче, шире
-- карту всю чуть-чуть»). Два действия в одном проходе:
--   1. ШИРЕ ×WIDEN (1.15): у боковых тел стен коридора грань уезжает
--      наружу (луг 78 → 89.7, небо 156 → 179.4), поперечные куски
--      (уступы, торец) — x и Size.X ×WIDEN, плиты земли и изнанки
--      коридора — Size.X ×WIDEN. База не трогается, но проём передней
--      стены расширяется до новой грани луга, иначе бегущий вдоль стены
--      упирается в плечо (та же правка, что при расширении ×1.5).
--   2. КОРОЧЕ ×FACTOR (0.86) СРЕЗОМ ХВОСТА у КАЖДОЙ локации: приём
--      и все его тонкости — из `shrink-zones-tail.lua` (тела и плиты
--      целиком в хвосте сносятся, через срез укорачиваются, всё за z1
--      едет на −delta, `PathLine` режется с точкой ровно на срезе).
--      Убранство (`cartoon`), стены (`wallworks`) и декор сверху
--      пересобираются тулами — их модели сносятся целиком.
--
-- ОКЕАН — особый случай: через него идёт мост, а он из повторяющихся
-- звеньев по 12 студов. Поэтому delta океана округляется до кратной 12,
-- звенья внутри среза сносятся, остальное едет назад — шов ложится
-- ровно на стык досок, и мост не рвётся. Вода ставится заново по новым
-- границам и новой ширине.
--
-- Не идемпотентен: проверяет, что Layout.ZoneEnd ещё 8972.46.
-- Запуск: копия одним файлом в src/shared/ReshapeTool.luau, загрузчик
-- по Source из песочницы MCP, T.run(); waypoint до/после; файл удалить.
-- После: Config.zones (z0/z1/need/ref) руками по отчёту, потом
-- build-cartoon-zones, build-wall-features, build-cartoon-base,
-- build-overhead.

local CHS = game:GetService("ChangeHistoryService")
local RS = game:GetService("ReplicatedStorage")
local V3 = Vector3.new
local MAP = workspace:WaitForChild("Map")
local L = MAP.Layout
local Config = require(RS.Shared.Config)

local WIDEN = 1.15
local FACTOR = 0.86
local EXPECT_END = 8972.464
local BRIDGE_STEP = 12          -- шаг звеньев моста: delta океана кратна ему
local CORRIDOR_Z = Config.threshold + 6

local T = {}

local function aabbZ(p)
	local cf, sz = p.CFrame, p.Size
	local hz = math.abs(cf.RightVector.Z) * sz.X / 2
		+ math.abs(cf.UpVector.Z) * sz.Y / 2
		+ math.abs(cf.LookVector.Z) * sz.Z / 2
	return p.Position.Z - hz, p.Position.Z + hz
end

local function clipMax(p, newMax)
	local minZ = select(1, aabbZ(p))
	local len = newMax - minZ
	if len <= 0.5 then
		p:Destroy()
		return false
	end
	local cf = p.CFrame
	if math.abs(cf.RightVector.Z) > 0.9 then
		p.Size = V3(len, p.Size.Y, p.Size.Z)
	else
		p.Size = V3(p.Size.X, p.Size.Y, len)
	end
	p.CFrame = cf - cf.Position + V3(p.Position.X, p.Position.Y, minZ + len / 2)
	return true
end

local function modelCenterZ(m)
	local cf = m:GetBoundingBox()
	return cf.Position.Z
end

----------------------------------------------------------------
-- 1. ШИРЕ
----------------------------------------------------------------
local function widen()
	local wide, plates = 0, 0
	for _, p in ipairs(MAP.Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Position.Z > CORRIDOR_Z then
			if p.Size.Z > p.Size.X then
				-- боковое тело: грань наружу, толщина как была
				local side = p.Position.X > 0 and 1 or -1
				local face = math.abs(p.Position.X) - p.Size.X / 2
				local nx = side * (face * WIDEN + p.Size.X / 2)
				p.CFrame = p.CFrame - p.Position + V3(nx, p.Position.Y, p.Position.Z)
			else
				-- поперечное: уступ или торец карты
				p.Size = V3(p.Size.X * WIDEN, p.Size.Y, p.Size.Z)
				p.CFrame = p.CFrame - p.Position + V3(p.Position.X * WIDEN, p.Position.Y, p.Position.Z)
			end
			wide += 1
		end
	end
	for _, name in ipairs({ "Ground", "Underside" }) do
		local folder = MAP:FindFirstChild(name)
		if folder then
			for _, p in ipairs(folder:GetDescendants()) do
				if p:IsA("BasePart") and p.Position.Z > CORRIDOR_Z then
					p.Size = V3(p.Size.X * WIDEN, p.Size.Y, p.Size.Z)
					p.CFrame = p.CFrame - p.Position + V3(p.Position.X * WIDEN, p.Position.Y, p.Position.Z)
					plates += 1
				end
			end
		end
	end
	return wide, plates
end

-- проём базы под новую грань луга: плечо передней стены срезается,
-- Layout.GateHalf переписывается — тул базы берёт проём из него
local function widenGate()
	local half = (L:GetAttribute("GateHalf") or 78) * WIDEN
	local cut = 0
	for _, p in ipairs(MAP.Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Size.X > p.Size.Z and p.Position.Z < CORRIDOR_Z and p.Position.Z > 500 then
			local side = p.Position.X > 0 and 1 or -1
			local inner = math.abs(p.Position.X) - p.Size.X / 2
			local outer = math.abs(p.Position.X) + p.Size.X / 2
			if inner < half - 0.1 and outer > half then
				local len = outer - half
				p.Size = V3(len, p.Size.Y, p.Size.Z)
				p.CFrame = p.CFrame - p.Position + V3(side * (half + len / 2), p.Position.Y, p.Position.Z)
				cut += 1
			end
		end
	end
	L:SetAttribute("GateHalf", half)
	return half, cut
end

----------------------------------------------------------------
-- 2. КОРОЧЕ
----------------------------------------------------------------
function T.run()
	if math.abs((L:GetAttribute("ZoneEnd") or 0) - EXPECT_END) > 1 then
		return "уже переезжало (ZoneEnd = " .. tostring(L:GetAttribute("ZoneEnd")) .. ")"
	end
	CHS:SetWaypoint("reshape: before")
	local report = {}

	local wide, plates = widen()
	local half, jambs = widenGate()
	table.insert(report, string.format("ШИРЕ ×%.2f: тел стен %d, плит %d, проём базы %.1f (обрезано %d)",
		WIDEN, wide, plates, half, jambs))

	-- убранство и стены — снести целиком, пересоберутся тулами
	local sea = MAP.Scenery:FindFirstChild("Sea")
	for _, f in ipairs(MAP.Scenery:GetChildren()) do
		for _, name in ipairs({ "cartoon", "wallworks" }) do
			local m = f:FindFirstChild(name)
			if m then
				m:Destroy()
			end
		end
	end
	local ds = MAP:FindFirstChild("DigSpots")
	if ds then
		ds:ClearAllChildren()
	end

	local zones, bounds = {}, {}
	for _, z in ipairs(Config.zones) do
		zones[z.id] = z
	end
	local acc = 0
	for id = 1, #Config.zones do
		local z = zones[id]
		local z0, z1 = z.z0 - acc, z.z1 - acc
		local delta = (z1 - z0) * (1 - FACTOR)
		if z.theme == "ocean" then
			-- шов должен лечь на стык досок моста
			delta = math.floor(delta / BRIDGE_STEP + 0.5) * BRIDGE_STEP
		end
		local cut = z1 - delta
		local destroyed, clipped, shifted = 0, 0, 0

		-- хвост: тела стен, земля, изнанка, тропа, море и мост
		local folders = { MAP:FindFirstChild("Walls"), MAP:FindFirstChild("Ground"),
			MAP:FindFirstChild("Underside"), MAP:FindFirstChild("Path"), sea }
		for _, folder in ipairs(folders) do
			if folder then
				for _, p in ipairs(folder:GetDescendants()) do
					if p:IsA("BasePart") then
						local minZ, maxZ = aabbZ(p)
						local cz = p.Position.Z
						if cz <= z1 + 0.5 and cz >= z0 - 0.5 then
							if minZ >= cut - 0.05 then
								p:Destroy()
								destroyed += 1
							elseif maxZ > cut + 0.05 then
								-- мост режется не по детали, а по звену: доска,
								-- попавшая на срез, сносится целиком
								if folder == sea then
									p:Destroy()
									destroyed += 1
								elseif clipMax(p, cut) then
									clipped += 1
								else
									destroyed += 1
								end
							end
						end
					end
				end
			end
		end

		-- overhead: модели с центром в хвосте — снести
		local zf = MAP.Scenery:FindFirstChild(string.format("%d_%s", id, z.theme))
		local oh = zf and zf:FindFirstChild("overhead")
		if oh then
			for _, ch in ipairs(oh:GetChildren()) do
				local cz = ch:IsA("Model") and modelCenterZ(ch) or (ch:IsA("BasePart") and ch.Position.Z or nil)
				if cz and cz > cut and cz <= z1 + 0.5 then
					ch:Destroy()
					destroyed += 1
				end
			end
		end

		-- всё за z1 — назад на delta
		for _, name in ipairs({ "Walls", "Ground", "Underside", "Path", "Scenery" }) do
			local folder = MAP:FindFirstChild(name)
			if folder then
				for _, p in ipairs(folder:GetDescendants()) do
					if p:IsA("BasePart") and p.Position.Z > z1 + 0.5 then
						p.CFrame = p.CFrame - V3(0, 0, delta)
						shifted += 1
					end
				end
			end
		end

		-- осевые дорожек
		for _, f in ipairs(MAP.Scenery:GetChildren()) do
			local s = f:GetAttribute("PathLine")
			local fid = tonumber(f.Name:match("^(%d+)_"))
			if s and #s > 0 and fid then
				local pts = {}
				for x, zz in string.gmatch(s, "([-%d%.]+),([-%d%.]+)") do
					table.insert(pts, { tonumber(x), tonumber(zz) })
				end
				if fid == id then
					local kept = {}
					for i, pt in ipairs(pts) do
						if pt[2] <= cut then
							table.insert(kept, pt)
						else
							local prev = pts[i - 1]
							if prev and prev[2] < cut then
								local t = (cut - prev[2]) / (pt[2] - prev[2])
								table.insert(kept, { prev[1] + (pt[1] - prev[1]) * t, cut })
							end
							break
						end
					end
					pts = kept
				elseif fid > id then
					for _, pt in ipairs(pts) do
						pt[2] = pt[2] - delta
					end
				end
				local enc = {}
				for _, pt in ipairs(pts) do
					table.insert(enc, string.format("%.2f,%.2f", pt[1], pt[2]))
				end
				f:SetAttribute("PathLine", table.concat(enc, ";"))
			end
		end

		acc += delta
		bounds[id] = { z0, cut }
		table.insert(report, string.format("%d %s: %.0f…%.0f → …%.0f (−%.0f): снесено %d, укорочено %d, сдвинуто %d",
			id, z.theme, z0, z1, cut, delta, destroyed, clipped, shifted))
	end

	-- вода океана заново: по новым границам и новой ширине
	if sea then
		local oz = bounds[4]
		local face = 0
		for _, p in ipairs(MAP.Walls:GetChildren()) do
			if p:IsA("BasePart") and p.Size.Z > p.Size.X and p.Position.Z > oz[1] and p.Position.Z < oz[2] then
				face = math.max(face, math.abs(p.Position.X) - p.Size.X / 2)
			end
		end
		for _, ch in ipairs(sea:GetChildren()) do
			if ch:IsA("BasePart") and (ch.Name == "Water" or ch.Name == "WaterDeep") then
				ch:Destroy()
			end
		end
		local w = Instance.new("Part")
		w.Name = "Water"
		w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch = true, false, false, false
		w.Material = Enum.Material.SmoothPlastic
		w.Color = Color3.fromRGB(80, 186, 238)
		w.Transparency = 0.35
		w.CastShadow = false
		w.Size = V3(face * 2 + 8, 3.0, oz[2] - oz[1])
		w.CFrame = CFrame.new(0, 2.0, (oz[1] + oz[2]) / 2)
		w.Parent = sea
		local deep = w:Clone()
		deep.Name = "WaterDeep"
		deep.Size = V3(face * 2 + 8, 0.6, oz[2] - oz[1])
		deep.CFrame = CFrame.new(0, 0.2, (oz[1] + oz[2]) / 2)
		deep.Color = Color3.fromRGB(56, 150, 220)
		deep.Transparency = 0.2
		deep.Parent = sea
		table.insert(report, string.format("море заново: Z %.0f…%.0f, полуширина %.1f", oz[1], oz[2], face))
	end

	L:SetAttribute("ZoneEnd", EXPECT_END - acc)
	CHS:SetWaypoint("reshape: after")
	table.insert(report, "ZoneEnd " .. string.format("%.1f", EXPECT_END - acc))
	for id = 1, #Config.zones do
		local b = bounds[id]
		local road0 = zones[id].z1 - Config.threshold
		local road1 = b[2] - Config.threshold
		table.insert(report, string.format("Config %d: z0 = %.1f, z1 = %.1f | дорога %.0f → %.0f (×%.3f) — need ×%.3f",
			id, b[1], b[2], road0, road1, road1 / road0, road1 / road0))
	end
	return table.concat(report, "\n")
end

return T
