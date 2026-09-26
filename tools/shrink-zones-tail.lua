--!nocheck
-- ЛОКАЦИИ 6…10 КОРОЧЕ НА 28 % СРЕЗОМ ХВОСТА (21 сентября 2026; владелец:
-- «локации чуть-чуть покороче — переборщили, особенно начиная с грибов
-- очень длинные; потом пересчитать скорость»).
--
-- Мультяшная карта: убранство, утёсы и дорожки локаций живут в модели
-- `cartoon` и ПЕРЕСОБИРАЮТСЯ тулом локаций, поэтому переезжают только
-- тела стен, земля, изнанка и декор сверху (`overhead`):
--   • хвост локации (cut … z1): тела/плиты целиком в хвосте — снесены,
--     через срез — укорочены (макс. Z → cut); `cartoon` локации снесён
--     целиком; модели `overhead` с центром в хвосте — снесены;
--   • всё с центром за z1 (следующие локации, торец карты) едет на −delta;
--   • `PathLine` (осевая дорожки, атрибут папки локации) режется по срезу
--     с точкой ровно на нём, у следующих локаций сдвигается;
--   • `Layout.ZoneEnd` −Σdelta. Config.zones (z0/z1/spots/need) — руками
--     по отчёту тула, потом `build-cartoon-zones` для 6…10.
-- Море и мост (океан) не трогаются: океан не режется.
-- Не идемпотентен: проверяет, что Layout.ZoneEnd ещё 10963.6.
-- Запуск: копия одним файлом в src/shared/ShrinkTailTool.luau, загрузчик
-- по Source из песочницы MCP, T.run(); waypoint до/после; файл удалить.

local CHS = game:GetService("ChangeHistoryService")
local RS = game:GetService("ReplicatedStorage")
local V3 = Vector3.new
local MAP = workspace:WaitForChild("Map")
local L = MAP.Layout
local Config = require(RS.Shared.Config)

local FACTORS = { [6] = 0.72, [7] = 0.72, [8] = 0.72, [9] = 0.72, [10] = 0.72 }
local EXPECT_END = 10963.6

local T = {}

local function aabbZ(p)
	local cf, sz = p.CFrame, p.Size
	local hz = math.abs(cf.RightVector.Z) * sz.X / 2 + math.abs(cf.UpVector.Z) * sz.Y / 2 + math.abs(cf.LookVector.Z) * sz.Z / 2
	return p.Position.Z - hz, p.Position.Z + hz
end

-- укоротить деталь по мировой Z: сохранить minZ, новый maxZ (ось детали,
-- лежащая вдоль мировой Z, — X или Z; повёрнутые на 90° брусья — X)
local function clipMax(p, newMax)
	local minZ = select(1, aabbZ(p))
	local len = newMax - minZ
	if len <= 0.5 then
		p:Destroy()
		return false
	end
	local cf = p.CFrame
	local alongX = math.abs(cf.RightVector.Z) > 0.9
	if alongX then
		p.Size = V3(len, p.Size.Y, p.Size.Z)
	else
		p.Size = V3(p.Size.X, p.Size.Y, len)
	end
	p.CFrame = cf - cf.Position + V3(p.Position.X, p.Position.Y, minZ + len / 2)
	return true
end

local function shiftPart(p, delta)
	p.CFrame = p.CFrame - V3(0, 0, delta)
end

local function modelCenterZ(m)
	local cf = m:GetBoundingBox()
	return cf.Position.Z
end

function T.run()
	if math.abs((L:GetAttribute("ZoneEnd") or 0) - EXPECT_END) > 0.5 then
		return "уже резалось (ZoneEnd = " .. tostring(L:GetAttribute("ZoneEnd")) .. ")"
	end
	CHS:SetWaypoint("shrink tail: before")
	local report, newBounds = {}, {}
	local acc = 0 -- накопленный сдвиг
	local zones = {}
	for _, z in ipairs(Config.zones) do zones[z.id] = z end

	-- 0. cartoon всех режущихся локаций — снести (пересобираются)
	for id in pairs(FACTORS) do
		local f = MAP.Scenery:FindFirstChild(string.format("%d_%s", id, zones[id].theme))
		local c = f and f:FindFirstChild("cartoon")
		if c then c:Destroy() end
	end

	for id = 1, #Config.zones do
		local fct = FACTORS[id]
		if fct then
			local z = zones[id]
			local z0, z1 = z.z0 - acc, z.z1 - acc
			local cut = z0 + (z1 - z0) * fct
			local delta = z1 - cut
			local destroyed, clipped, shifted = 0, 0, 0
			-- 1. стены, земля, изнанка, тропа (если есть): хвост
			for _, fname in ipairs({ "Walls", "Ground", "Underside", "Path" }) do
				local folder = MAP:FindFirstChild(fname)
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
									if clipMax(p, cut) then clipped += 1 else destroyed += 1 end
								end
							end
						end
					end
				end
			end
			-- 2. overhead локации: модели с центром в хвосте — снести
			local zf = MAP.Scenery:FindFirstChild(string.format("%d_%s", id, z.theme))
			local oh = zf and zf:FindFirstChild("overhead")
			if oh then
				for _, ch in ipairs(oh:GetChildren()) do
					if ch:IsA("Model") then
						local cz = modelCenterZ(ch)
						if cz > cut and cz <= z1 + 0.5 then ch:Destroy(); destroyed += 1 end
					elseif ch:IsA("BasePart") then
						if ch.Position.Z > cut and ch.Position.Z <= z1 + 0.5 then ch:Destroy(); destroyed += 1 end
					end
				end
			end
			-- 3. переезд всего с центром за z1 на −delta
			for _, fname in ipairs({ "Walls", "Ground", "Underside", "Path", "Scenery" }) do
				local folder = MAP:FindFirstChild(fname)
				if folder then
					for _, p in ipairs(folder:GetDescendants()) do
						if p:IsA("BasePart") and p.Position.Z > z1 + 0.5 then
							shiftPart(p, delta)
							shifted += 1
						end
					end
				end
			end
			-- 4. осевая дорожки: своя — обрезать, следующие — сдвинуть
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
						for _, pt in ipairs(pts) do pt[2] = pt[2] - delta end
					end
					local enc = {}
					for _, pt in ipairs(pts) do table.insert(enc, string.format("%.2f,%.2f", pt[1], pt[2])) end
					f:SetAttribute("PathLine", table.concat(enc, ";"))
				end
			end
			acc += delta
			newBounds[id] = { z0, cut }
			table.insert(report, string.format("%d %s: %.1f…%.1f → …%.1f (−%.1f): снесено %d, укорочено %d, сдвинуто %d",
				id, z.theme, z0, z1, cut, delta, destroyed, clipped, shifted))
		elseif acc > 0 then
			newBounds[id] = { zones[id].z0 - acc, zones[id].z1 - acc }
		end
	end
	L:SetAttribute("ZoneEnd", EXPECT_END - acc)
	CHS:SetWaypoint("shrink tail: after")
	table.insert(report, "ZoneEnd " .. (EXPECT_END - acc))
	for id = 1, #Config.zones do
		if newBounds[id] then
			table.insert(report, string.format("Config %d: z0 = %.1f, z1 = %.1f", id, newBounds[id][1], newBounds[id][2]))
		end
	end
	return table.concat(report, "\n")
end

return T
