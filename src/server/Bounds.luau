--!strict
-- НЕВИДИМЫЕ СТЕНЫ И КРЫША ВОКРУГ ВСЕЙ КАРТЫ (16 сентября 2026; владелец:
-- «создай невидимые стенки, как на базе, вокруг всей карты, чтобы игрок
-- не вылетел — и крышу»). Стены коридора и базы 36 в высоту; на скорости
-- до 200 и с толчками гира этого мало для уверенности, а у огородов такой
-- щит уже есть (Plot/Shield до 68 плюс потолок).
--
-- Делается на сервере при старте, как твёрдые кирпичи (Masonry), а не
-- в месте: над КАЖДЫМ телом стены из Map.Walls ставится невидимый столб
-- того же следа от макушки стены до крыши, и одна невидимая плита-крыша
-- над всем следом карты. Стены правятся строителями и мышкой — щит
-- пересчитывается от них сам при каждом запуске, а не расходится с ними.
--
-- ЛУЧИ И КАМЕРА. Твёрдую деталь луч видит всегда — CanQuery = false
-- работает только у проходимых, так что спрятать щит от запросов нельзя.
-- Поэтому крыша лежит на 150: все лучи «земля подо мной» в игре стартуют
-- с Y 120 (Zones, Shops, Chests, Bikes, Board) и до крыши не достают,
-- столбы над стенами начинаются с макушки стены (36) — ниже них ни один
-- луч в стену не бьёт, а коробки проверок у земли (норы, приземление
-- семечка) до 36 не дотягиваются. Камера с зумом 128 (CameraMaxZoomDistance)
-- выше 133 не поднимается — крышу не задевает; у стен коридора она
-- теперь упирается и выше 36, то есть перестаёт заглядывать за стену
-- в пустоту — это к лучшему. CanTouch = false: о касании знать некому.
local Bounds = {}

Bounds.ROOF = 150      -- низ крыши; башни крепости ~98, щиты огородов 68, лучи с 120, камера до 133
Bounds.THICK = 6       -- толщина плиты-крыши
Bounds.MARGIN = 8      -- крыша шире следа стен на столько с каждой стороны

-- Мировая осевая коробка детали: стены осевые, но часть повёрнута на 90°
-- вокруг Y, и брать Size.X за длину по X нельзя.
local function worldBox(p: BasePart): (Vector3, Vector3)
	local cf, s = p.CFrame, p.Size
	local ex = cf.RightVector * s.X
	local ey = cf.UpVector * s.Y
	local ez = cf.LookVector * s.Z
	local size = Vector3.new(
		math.abs(ex.X) + math.abs(ey.X) + math.abs(ez.X),
		math.abs(ex.Y) + math.abs(ey.Y) + math.abs(ez.Y),
		math.abs(ex.Z) + math.abs(ey.Z) + math.abs(ez.Z))
	return cf.Position, size
end

function Bounds.start()
	local map = workspace:FindFirstChild("Map")
	if not map then return end
	local walls = map:FindFirstChild("Walls")
	local old = map:FindFirstChild("Bounds")
	if old then old:Destroy() end

	local folder = Instance.new("Folder")
	folder.Name = "Bounds"
	local n = 0
	local function ghost(name: string, size: Vector3, at: Vector3)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.new(at)
		p.Anchored = true
		p.CanCollide = true
		p.CanTouch = false
		p.Transparency = 1
		p.CastShadow = false
		p.Parent = folder
		n += 1
	end

	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	if walls then
		for _, w in ipairs(walls:GetDescendants()) do
			-- тела стен: твёрдые и высокие; брус поверх (6.4 × 6.4, проходимый)
			-- и мелочь не считаются
			if w:IsA("BasePart") and w.CanCollide and w.Size.Y >= 20 then
				local at, size = worldBox(w)
				minX = math.min(minX, at.X - size.X / 2); maxX = math.max(maxX, at.X + size.X / 2)
				minZ = math.min(minZ, at.Z - size.Z / 2); maxZ = math.max(maxZ, at.Z + size.Z / 2)
				local top = at.Y + size.Y / 2
				if Bounds.ROOF > top + 1 then
					ghost("Wall", Vector3.new(size.X, Bounds.ROOF - top, size.Z),
						Vector3.new(at.X, (top + Bounds.ROOF) / 2, at.Z))
				end
			end
		end
	end

	-- Крыша плитками: у детали Roblox потолок 2048 студов на ось, а карта
	-- 5300 в длину — одна плита молча ужалась бы до 2048 и легла посередине,
	-- оставив базу и вулкан без крыши (так и вышло в первой пробе).
	if minX < maxX and minZ < maxZ then
		local m = Bounds.MARGIN
		local x0, x1, z0, z1 = minX - m, maxX + m, minZ - m, maxZ + m
		local TILE = 2000
		local nx = math.ceil((x1 - x0) / TILE)
		local nz = math.ceil((z1 - z0) / TILE)
		local tx, tz = (x1 - x0) / nx, (z1 - z0) / nz
		for i = 0, nx - 1 do
			for j = 0, nz - 1 do
				ghost("Roof", Vector3.new(tx, Bounds.THICK, tz),
					Vector3.new(x0 + tx * (i + 0.5), Bounds.ROOF + Bounds.THICK / 2, z0 + tz * (j + 0.5)))
			end
		end
	end

	folder.Parent = map
	print(("[Bounds] щит карты: %d деталей, крыша на %d"):format(n, Bounds.ROOF))
end

return Bounds
