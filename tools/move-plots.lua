--!nocheck
-- ОГОРОДЫ ЧУТЬ БЛИЖЕ. Переезд, не пересборка: каждый огород едет целиком
-- со всеми атрибутами (Center, Lock.Spot, границы ярусов), геометрия
-- не меняется. Велосипеды и доски считаются кодом от Center и порога —
-- не трогаются. База, площадь и порог стоят где стояли.
--
-- Шаги (сентябрь 2026), каждый — по слову владельца «чуть-чуть ближе»:
--   1. после базы ×2: X ±185 → ±170, ряды Z 105 / 323 / 541 →
--      105 / 300 / 495 (аллея между крыльцами 160 → 130, зазор между
--      рядами 102 → 79);
--   2. «чуть-чуть ещё ближе»: X ±170 → ±160, ряды 105 / 300 / 495 →
--      105 / 288 / 471 (аллея 130 → 110, зазор между рядами 80 → 68;
--      первый ряд остаётся на месте — его убранство и так стоит у задней
--      стены на Z 47, последний ряд теперь кончается на ~529 при площади
--      с 610);
--   3. «ещё ближе чуть-чуть»: X ±160 → ±150, ряды 105 / 288 / 471 →
--      105 / 278 / 451 (аллея 110 → 90, зазор между рядами 68 → 58,
--      последний ряд кончается на ~509).
--
-- ЗАПУСК: вставить целиком в консоль Studio (Edit) и вызвать с шагом:
-- `f(2)`; без аргумента — последний шаг. Откат — Ctrl+Z, пока Studio
-- открыта (ChangeHistoryService:SetWaypoint до и после).
local STEPS = {
	{ old = { plotX = 185, rows = { 105, 323, 541 } }, new = { plotX = 170, rows = { 105, 300, 495 } } },
	{ old = { plotX = 170, rows = { 105, 300, 495 } }, new = { plotX = 160, rows = { 105, 288, 471 } } },
	{ old = { plotX = 160, rows = { 105, 288, 471 } }, new = { plotX = 150, rows = { 105, 278, 451 } } },
}
return function(step)
	local CHS = game:GetService("ChangeHistoryService")
	local S = STEPS[step or #STEPS]
	local OLD, NEW = S.old, S.new
	CHS:SetWaypoint("plots closer: before")
	local map = workspace.Map
	local moved = 0
	for _, p in ipairs(map.Plots:GetChildren()) do
		local c = p:GetAttribute("Center")
		if c then
			local row
			for i, rz in ipairs(OLD.rows) do if math.abs(c.Z - rz) < 1 then row = i end end
			if not row then return "row not found for " .. p.Name .. " at " .. tostring(c) end
			if math.abs(math.abs(c.X) - OLD.plotX) > 1 then return "unexpected X for " .. p.Name .. " at " .. tostring(c) end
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
