--!nocheck
-- БАЗА ВДВОЕ БОЛЬШЕ (сентябрь 2026). Владелец: «между базами пространство
-- небольшое, сделать территорию с базами в два раза больше, чтобы огороды
-- ещё раз развести и вору было дальше нести». Одноразовый строитель:
-- переезд, а не пересборка — вся геометрия базы остаётся той же, меняются
-- только координаты и длины, а огороды потом пересобираются
-- `tools/build-plots.lua` и одеваются `tools/decor-variant-2.lua`.
--
-- ЧТО МЕНЯЕТСЯ. Аллея 110 → 220, зазор между рядами огородов 24 → 128,
-- отступ от стены 25 → 40: полуширина базы 230 → 300, глубина 45..510 →
-- 45..720, площадь ×1.9. Огороды с X ±130 на ±185, ряды Z 105 / 219 / 333
-- на 105 / 323 / 541 (позже стянуты `tools/move-plots.lua` на ±170
-- и 105 / 300 / 495). Площадь лавок, доски, входная стена и ВЕСЬ КОРИДОР
-- едут на +210 по Z как есть: порог 510 → 720. Стенд (Z < 0) не тронут —
-- расти назад было некуда, стенд стоит вплотную к задней стене.
--
-- ПРАВИЛО ПЕРЕЕЗДА. Всё с центром Z ≥ 400 переезжает на +210 целиком
-- (площадь, передняя стена, коридор, изнанка коридора, декор, ряд нор
-- в лугу). Полосы земли базы, боковые стены и изнанка базы ДОРАЩИВАЮТСЯ:
-- полосы клонируются в дыру 405..615, боковые сегменты и зубцы —
-- в дыру 404..614, изнанка растягивается. Камни тропы базы (Z < 510)
-- растягиваются по Z в 1.45 — та же кривая, длиннее; коридорные едут.
-- Ширина: полосы земли 460 → 600, задняя стена 476 → 616, передняя
-- в обе стороны на 70, плиты площади на 140.
--
-- ЗАПУСК. Скопировать ОДНИМ файлом в src/shared/BaseTool.luau, дать Rojo
-- две секунды, в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.BaseTool:Clone(); c.Parent = workspace; print(require(c)()); c:Destroy()
-- потом удалить файл (файл, не папку). Откат — Ctrl+Z, пока Studio открыта:
-- ChangeHistoryService:SetWaypoint до и после.
--
-- ПОСЛЕ: Config.threshold = 720, Config.zones +210, Shops.slotZ = 634,
-- Board BOARD_Z = 706, атрибуты Map.Layout, таблицы Z в tools/build-masonry,
-- tools/build-scenery, tools/pace.py, потом build-plots и decor-variant-2.
return function()
	local CHS = game:GetService("ChangeHistoryService")
	CHS:SetWaypoint("base x2: before")
	local map = workspace.Map

	local OLD = { half = 230, z1 = 510, plotX = 130, rows = { 105, 219, 333 } }
	local NEW = { half = 300, z1 = 720, plotX = 185, rows = { 105, 323, 541 }, plazaZ0 = 610, plazaZ1 = 710 }
	local DZ = NEW.z1 - OLD.z1              -- 210
	local DX = NEW.half - OLD.half          -- 70
	local CUT = 400                         -- всё с центром Z ≥ CUT едет
	local log = {}

	----------------------------------------------------------------
	-- 1. Коридор, площадь, передняя стена: переезд на +DZ
	----------------------------------------------------------------
	local moved = 0
	for _, folder in ipairs({ map.Ground, map.Walls, map.Underside, map.Scenery, map:FindFirstChild("BurrowPreview") }) do
		if folder then
			for _, d in ipairs(folder:GetDescendants()) do
				if d:IsA("BasePart") and d.Position.Z >= CUT then
					d.Position += Vector3.new(0, 0, DZ)
					moved += 1
				end
			end
		end
	end
	-- тропа: коридорные камни едут, камни базы растягиваются по Z
	local k = (NEW.z1 - 45) / (OLD.z1 - 45)
	local stretched = 0
	for _, d in ipairs(map.Path:GetDescendants()) do
		if d:IsA("BasePart") then
			local z = d.Position.Z
			if z >= OLD.z1 then
				d.Position += Vector3.new(0, 0, DZ); moved += 1
			else
				d.Position = Vector3.new(d.Position.X, d.Position.Y, 45 + (z - 45) * k); stretched += 1
			end
		end
	end
	log[#log + 1] = ("moved %d, stretched %d path stones"):format(moved, stretched)

	----------------------------------------------------------------
	-- 2. Земля базы: шире и в дыру
	----------------------------------------------------------------
	local strip = nil
	local strips = 0
	for _, d in ipairs(map.Ground:GetChildren()) do
		if d:IsA("BasePart") and math.abs(d.Size.X - 2 * OLD.half) < 0.5 and d.Position.Z < NEW.z1 then
			d.Size = Vector3.new(2 * NEW.half, d.Size.Y, d.Size.Z)
			strips += 1
			if not strip and math.abs(d.Position.Z - 399) < 1 then strip = d end
		end
	end
	assert(strip, "ground strip 393..405 not found")
	local z = 405
	local added = 0
	while z < 615 - 0.01 do
		local len = math.min(12, 615 - z)
		local c = strip:Clone()
		c.Size = Vector3.new(2 * NEW.half, strip.Size.Y, len)
		c.Position = Vector3.new(0, strip.Position.Y, z + len / 2)
		c.Parent = map.Ground
		z += len
		added += 1
	end
	-- плиты площади
	local plaza = map.Ground:FindFirstChild("Plaza")
	if plaza then
		for _, d in ipairs(plaza:GetDescendants()) do
			if d:IsA("BasePart") then d.Size = Vector3.new(d.Size.X + 2 * DX, d.Size.Y, d.Size.Z) end
		end
	end
	log[#log + 1] = ("ground: widened %d strips, added %d"):format(strips, added)

	----------------------------------------------------------------
	-- 3. Стены: боковые наружу, задняя и передняя шире, дыра заполняется
	----------------------------------------------------------------
	local segTpl, merlonTpl = nil, nil
	local sideN = 0
	for _, d in ipairs(map.Walls:GetChildren()) do
		if d:IsA("BasePart") then
			local ax = math.abs(d.Position.X)
			if math.abs(ax - 234) < 1 and d.Position.Z < NEW.z1 + 20 then
				-- боковой сегмент или зубец карниза
				local sgn = d.Position.X > 0 and 1 or -1
				d.Position = Vector3.new(sgn * (ax + DX), d.Position.Y, d.Position.Z)
				sideN += 1
				if math.abs(d.Position.Z - 393) < 1 then
					if d.Size.Y > 40 then segTpl = d else merlonTpl = d end
				end
			elseif math.abs(d.Position.Z - 41) < 1 and d.Size.X > 400 then
				-- задняя стена и её карниз
				d.Size = Vector3.new(d.Size.X + 2 * DX, d.Size.Y, d.Size.Z)
			elseif math.abs(d.Position.Z - (511 + DZ)) < 1 and d.Size.X > 100 then
				-- передняя стена (уже переехала): тянется к новой боковой
				local sgn = d.Position.X > 0 and 1 or -1
				local inner = ax - d.Size.X / 2
				local outer = NEW.half + 8
				d.Size = Vector3.new(outer - inner, d.Size.Y, d.Size.Z)
				d.Position = Vector3.new(sgn * (inner + outer) / 2, d.Position.Y, d.Position.Z)
			end
		end
	end
	assert(segTpl and merlonTpl, "side wall templates at Z 393 not found")
	local filled = 0
	for i = 0, 8 do
		local zc = 417 + 24 * i
		for _, sgn in ipairs({ -1, 1 }) do
			for _, tpl in ipairs({ segTpl, merlonTpl }) do
				local c = tpl:Clone()
				c.Position = Vector3.new(sgn * math.abs(tpl.Position.X), tpl.Position.Y, zc)
				c.Parent = map.Walls
				filled += 1
			end
		end
	end
	log[#log + 1] = ("walls: side parts moved %d, filled %d"):format(sideN, filled)

	----------------------------------------------------------------
	-- 4. Изнанка базы: три плиты уступами
	----------------------------------------------------------------
	local under = 0
	for _, d in ipairs(map.Underside:GetChildren()) do
		if d:IsA("BasePart") and d.Position.Z < OLD.z1 and d.Size.Z > 300 then
			local z0 = d.Position.Z - d.Size.Z / 2
			local z1 = d.Position.Z + d.Size.Z / 2 + DZ
			d.Size = Vector3.new(d.Size.X + 2 * DX, d.Size.Y, z1 - z0)
			d.Position = Vector3.new(0, d.Position.Y, (z0 + z1) / 2)
			under += 1
		end
	end
	log[#log + 1] = ("underside slabs resized %d"):format(under)

	----------------------------------------------------------------
	-- 5. Огороды: переезд целиком с атрибутами
	----------------------------------------------------------------
	local plotsMoved = 0
	for _, p in ipairs(map.Plots:GetChildren()) do
		local c = p:GetAttribute("Center")
		if c then
			local row = 1
			for i, rz in ipairs(OLD.rows) do if math.abs(c.Z - rz) < 1 then row = i end end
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
			plotsMoved += 1
		end
	end
	log[#log + 1] = ("plots moved %d"):format(plotsMoved)

	----------------------------------------------------------------
	-- 6. Разметка
	----------------------------------------------------------------
	local L = map:FindFirstChild("Layout")
	if L then
		L:SetAttribute("BaseHalfWidth", NEW.half)
		L:SetAttribute("BaseZ1", NEW.z1)
		L:SetAttribute("PlazaZ0", NEW.plazaZ0)
		L:SetAttribute("PlazaZ1", NEW.plazaZ1)
		local ze = L:GetAttribute("ZoneEnd"); if ze then L:SetAttribute("ZoneEnd", ze + DZ) end
	end
	CHS:SetWaypoint("base x2: after")
	return table.concat(log, "; ")
end
