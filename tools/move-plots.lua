--!nocheck
-- ОГОРОДЫ ЧУТЬ БЛИЖЕ (сентябрь 2026). Владелец после базы ×2: «чуть-чуть
-- уменьшить расстояние между огородами». Переезд, не пересборка: каждый
-- огород едет целиком со всеми атрибутами (Center, Lock.Spot, границы
-- ярусов), геометрия не меняется. X ±185 → ±170 (аллея между крыльцами
-- 160 → 130), ряды Z 105 / 323 / 541 → 105 / 300 / 495 (зазор между
-- рядами 102 → 79). База, площадь и порог стоят где стояли: последний
-- ряд кончается на ~553, площадь начинается с 610.
--
-- Велосипеды и доски считаются кодом от Center и порога — не трогаются.
--
-- ЗАПУСК: вставить целиком в консоль Studio (Edit) и вызвать; откат —
-- Ctrl+Z, пока Studio открыта (ChangeHistoryService:SetWaypoint до и после).
return function()
	local CHS = game:GetService("ChangeHistoryService")
	CHS:SetWaypoint("plots closer: before")
	local map = workspace.Map
	local OLD = { plotX = 185, rows = { 105, 323, 541 } }
	local NEW = { plotX = 170, rows = { 105, 300, 495 } }
	local moved = 0
	for _, p in ipairs(map.Plots:GetChildren()) do
		local c = p:GetAttribute("Center")
		if c then
			local row
			for i, rz in ipairs(OLD.rows) do if math.abs(c.Z - rz) < 1 then row = i end end
			if not row then return "row not found for " .. p.Name .. " at " .. tostring(c) end
			local sgn = c.X > 0 and 1 or -1
			local nc = Vector3.new(sgn * NEW.plotX, c.Y, NEW.rows[row])
			local d = nc - c
			for _, inst in ipairs(p:GetDescendants()) do
				if inst:IsA("BasePart") then inst.Position += d end
			end
			p:SetAttribute("Center", nc)
			for _, t in ipairs(p.Tiers:GetChildren()) do
				for _, key in ipairs({ "MinX", "MaxX" }) do
					local v = t:GetAttribute(key); if v then t:SetAttribute(key, v + d.X) end
				end
				for _, key in ipairs({ "MinZ", "MaxZ" }) do
					local v = t:GetAttribute(key); if v then t:SetAttribute(key, v + d.Z) end
				end
			end
			local lock = p:FindFirstChild("Lock")
			if lock and lock:GetAttribute("Spot") then lock:SetAttribute("Spot", lock:GetAttribute("Spot") + d) end
			moved += 1
		end
	end
	CHS:SetWaypoint("plots closer: after")
	return ("plots moved %d"):format(moved)
end
