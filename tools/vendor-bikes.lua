--!nocheck
-- ВШИВАНИЕ ВЕЛОСИПЕДОВ. Берёт шесть моделей, выбранных владельцем
-- на `Testbed.BIKE_STYLES`, и кладёт их шаблонами в
-- `ServerStorage.BikeMeshes.bike0…bike5` для `Bikes.luau`.
--
-- Как запускать: положить файл ОДНИМ модулем в `src/shared/` (Rojo
-- синхронизирует, папку под `src/` создавать нельзя — Rojo 7.7 падает
-- на её удалении), из консоли Studio в Edit:
--
--   local c = game.ReplicatedStorage.Shared.VendorBikes:Clone(); c.Parent = workspace
--   local run = require(c); c:Destroy()
--   print(run())            -- все шесть
--   print(run({ 3 }))       -- только скорпион
--
-- Что делает с каждой моделью:
--   * клон со стенда, скрипты вон, всё заякорено и без коллизий;
--   * КАЖДОМУ MeshPart — CollisionFidelity = Box ДО масштабирования.
--     Первая попытка (Default-фиделити, ScaleTo уже в ServerStorage)
--     совпала с двумя падениями Studio подряд, segfault в рабочем потоке:
--     разбор меша на выпуклые куски идёт как раз там, и у мешей
--     из генератора он, похоже, не переживает новый размер. Коробки
--     хватает: сиденье — отдельный Seat, а сам меш ни с чем не сталкивается;
--   * масштаб к высоте H в WORKSPACE, потом переезд в ServerStorage;
--   * низ на y=0, центр XZ в нуле, нос по +Z (так стоят на стенде),
--     пивот в нуле — `Bikes.fromTemplate` делает `PivotTo(base)`;
--   * седло ищется лучами по средней линии: задняя треть, самая
--     высокая площадка — атрибут `SeatOffset`;
--   * самураю и скорпиону досыпаются детали из деталей (герб-кувагата,
--     сасимоно, катана, кисти; хвост с жалом, глаза): генератор берёт
--     форму и цвет, но теряет именно то, по чему тема узнаётся.

return function(only)
	local SS = game:GetService("ServerStorage")
	local tb = workspace.Testbed.BIKE_STYLES
	local picks = {
		[0] = tb["1_row"].Item2, -- Store: зальный тренажёр
		[1] = tb["1_row"].Item4, -- AI: самурай
		[2] = tb["2_row"].Item1, -- AI: медуза
		[3] = tb["2_row"].Item2, -- AI: скорпион
		[4] = tb["1_row"].Item5, -- AI: валькирия
		[5] = tb["1_row"].Item6, -- AI: осьминог
	}
	local H = 6.5
	local want = {}
	if only then
		for _, id in ipairs(only) do want[id] = true end
	else
		for id = 0, 5 do want[id] = true end
	end

	local folder = SS:FindFirstChild("BikeMeshes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "BikeMeshes"
		folder.Parent = SS
	end

	local function part(parent, shape, size, cf, color, mat)
		local p = Instance.new("Part")
		p.Shape = shape
		p.Size, p.CFrame, p.Color = size, cf, color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CastShadow = true, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = parent
		return p
	end
	local function limb(parent, a, b, dia, color, mat)
		local mid = a:Lerp(b, 0.5)
		return part(parent, Enum.PartType.Cylinder, Vector3.new((b - a).Magnitude + dia * 0.6, dia, dia),
			CFrame.lookAt(mid, b) * CFrame.Angles(0, math.rad(90), 0), color, mat)
	end
	local function tube(parent, pts, d0, d1, color, mat)
		for i = 1, #pts - 1 do
			local t = (i - 1) / math.max(1, #pts - 2)
			local d = d0 + (d1 - d0) * t
			limb(parent, pts[i], pts[i + 1], d, color, mat)
			part(parent, Enum.PartType.Ball, Vector3.new(d, d, d), CFrame.new(pts[i + 1]), color, mat)
		end
	end

	-- профиль верха по средней линии: y(z) лучами сверху вниз
	local function profile(m, size)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { m }
		local pts = {}
		local steps = 20
		for i = 0, steps do
			local z = -size.Z / 2 + size.Z * i / steps
			local best = 0
			for _, x in ipairs({ -0.5, 0, 0.5 }) do
				local hit = workspace:Raycast(Vector3.new(x, 40, z), Vector3.new(0, -60, 0), params)
				if hit then best = math.max(best, hit.Position.Y) end
			end
			pts[#pts + 1] = { z = z, y = best }
		end
		return pts
	end

	local out = {}
	for id = 0, 5 do
		if want[id] then
			local old = folder:FindFirstChild("bike" .. id)
			if old then old:Destroy() end
			local m = picks[id]:Clone()
			m.Name = "bike" .. id
			pcall(function() m:SetAttribute("Label", nil) end)
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("LuaSourceContainer") then d:Destroy() end
			end
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("MeshPart") then
					d.CollisionFidelity = Enum.CollisionFidelity.Box
				end
				if d:IsA("BasePart") then
					d.Anchored, d.CanCollide, d.CastShadow = true, false, false
					d.CanQuery = true
				end
			end
			-- масштаб и посадка — в Workspace, подальше от всего
			m.Parent = workspace
			local cf, size = m:GetBoundingBox()
			m:ScaleTo(m:GetScale() * H / size.Y)
			cf, size = m:GetBoundingBox()
			local delta = Vector3.new(-cf.Position.X, -(cf.Position.Y - size.Y / 2), -cf.Position.Z)
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then d.Position = d.Position + delta end
			end
			cf, size = m:GetBoundingBox()
			m.WorldPivot = CFrame.new()

			-- седло: задняя треть, самая высокая точка
			local prof = profile(m, size)
			local seatZ, seatY = -size.Z * 0.25, 0
			for _, p in ipairs(prof) do
				if p.z < -size.Z * 0.1 and p.y > seatY then seatY, seatZ = p.y, p.z end
			end
			-- руль: передняя треть, самая высокая точка
			local barZ, barY = size.Z * 0.3, 0
			for _, p in ipairs(prof) do
				if p.z > size.Z * 0.1 and p.y > barY then barY, barZ = p.y, p.z end
			end
			m:SetAttribute("SeatOffset", Vector3.new(0, seatY + 0.2, seatZ))
			m:SetAttribute("BarTop", Vector3.new(0, barY, barZ))

			if id == 1 then
				-- САМУРАЙ: кувагата на рулевой колонке, сасимоно за седлом,
				-- катана вдоль рамы, кисти на рогах руля
				local GOLD, RED, INK, WHITE = Color3.fromRGB(232, 190, 70), Color3.fromRGB(190, 30, 34), Color3.fromRGB(28, 26, 30), Color3.fromRGB(245, 240, 232)
				-- кувагата на передке рулевой колонки: рога в полтора студа,
				-- не в три — в первом заходе они торчали над рулём на треть
				-- высоты велосипеда и читались антеннами
				local head = Vector3.new(0, barY - 1.8, barZ + 0.1)
				for sx = -1, 1, 2 do
					local pts = {}
					for i = 0, 5 do
						local t = i / 5
						pts[i + 1] = head + Vector3.new(sx * (0.3 + t * 1.1), t * 1.5 + t * t * 0.4, 0.1 - t * 0.3)
					end
					tube(m, pts, 0.26, 0.12, GOLD, Enum.Material.Metal)
				end
				part(m, Enum.PartType.Cylinder, Vector3.new(0.24, 0.9, 0.9), CFrame.new(head + Vector3.new(0, 0.25, 0.15)) * CFrame.Angles(0, math.rad(90), 0), GOLD, Enum.Material.Metal)
				part(m, Enum.PartType.Ball, Vector3.new(0.42, 0.42, 0.42), CFrame.new(head + Vector3.new(0, 0.25, 0.3)), RED, Enum.Material.SmoothPlastic)
				-- сасимоно: шест за седлом и флаг с солнцем
				local pole0 = Vector3.new(0.9, seatY - 1.6, seatZ - 1.2)
				local pole1 = pole0 + Vector3.new(0, 5.6, -0.3)
				limb(m, pole0, pole1, 0.18, INK, Enum.Material.Metal)
				local flag = CFrame.new(pole1 + Vector3.new(0, -1.5, -0.05)) * CFrame.Angles(0, math.rad(6), 0)
				part(m, Enum.PartType.Block, Vector3.new(1.5, 2.6, 0.08), flag * CFrame.new(0.72, 0, 0), RED, Enum.Material.Fabric)
				part(m, Enum.PartType.Cylinder, Vector3.new(0.1, 1.2, 1.2), flag * CFrame.new(0.72, 0.2, 0) * CFrame.Angles(0, math.rad(90), 0), WHITE, Enum.Material.Fabric)
				limb(m, pole1 + Vector3.new(0, -0.2, 0), pole1 + Vector3.new(1.5, -0.2, 0), 0.1, INK, Enum.Material.Metal)
				-- катана в ножнах вдоль нижней трубы рамы
				local s0 = Vector3.new(-size.X * 0.42, seatY * 0.5, seatZ + 0.4)
				local s1 = s0 + Vector3.new(0, 1.2, 3.6)
				limb(m, s0, s1, 0.34, INK, Enum.Material.SmoothPlastic)
				part(m, Enum.PartType.Cylinder, Vector3.new(0.12, 0.8, 0.8), CFrame.lookAt(s1, s1 + (s1 - s0)) * CFrame.Angles(0, math.rad(90), 0), GOLD, Enum.Material.Metal)
				limb(m, s1, s1 + (s1 - s0).Unit * 1.3, 0.28, RED, Enum.Material.Fabric)
				part(m, Enum.PartType.Ball, Vector3.new(0.34, 0.34, 0.34), CFrame.new(s1 + (s1 - s0).Unit * 1.4), GOLD, Enum.Material.Metal)
				-- кисти на концах руля
				for sx = -1, 1, 2 do
					local at = Vector3.new(sx * size.X * 0.42, barY - 0.4, barZ)
					limb(m, at, at + Vector3.new(0, -1.3, 0.1), 0.14, GOLD, Enum.Material.Fabric)
					part(m, Enum.PartType.Ball, Vector3.new(0.5, 0.9, 0.5), CFrame.new(at + Vector3.new(0, -1.8, 0.1)), RED, Enum.Material.Fabric)
				end
			elseif id == 3 then
				-- СКОРПИОН: хвост из шести члеников дугой над седлом и жало,
				-- пара красных глаз на передке
				-- Хвост растёт из хвостовой стойки, поднимается за седлом на две
				-- высоты седока и заворачивает вперёд, жалом к его спине — но
				-- не над головой: седок садится в 4 студах над седлом, и жало,
				-- висящее над седлом, входило бы ему в грудь. Первый заход
				-- строил дугу в семь студов от макушки велосипеда — хвост парил
				-- отдельным предметом выше самого тренажёра
				local INK, RED = Color3.fromRGB(34, 30, 36), Color3.fromRGB(214, 44, 52)
				local zr = -size.Z / 2 + 0.3
				local root = Vector3.new(0, 1.6, zr)
				part(m, Enum.PartType.Ball, Vector3.new(1.6, 1.4, 1.6), CFrame.new(root), INK, Enum.Material.SmoothPlastic)
				local pts = {
					root,
					root + Vector3.new(0, 1.4, -0.5),
					root + Vector3.new(0, 2.9, -0.8),
					root + Vector3.new(0, 4.3, -0.7),
					root + Vector3.new(0, 5.5, -0.1),
					root + Vector3.new(0, 6.3, 0.9),
					root + Vector3.new(0, 6.5, 2.0),
				}
				tube(m, pts, 1.0, 0.5, INK, Enum.Material.SmoothPlastic)
				for i = 2, 7 do
					local d = 1.0 + (0.5 - 1.0) * ((i - 2) / 5)
					part(m, Enum.PartType.Ball, Vector3.new(d + 0.3, d * 0.7, d + 0.3), CFrame.new(pts[i]), RED, Enum.Material.SmoothPlastic)
				end
				local tip = pts[7]
				local sting = tip + Vector3.new(0, -0.5, 0.9)
				part(m, Enum.PartType.Ball, Vector3.new(0.9, 0.9, 1.5), CFrame.lookAt(tip:Lerp(sting, 0.4), sting), RED, Enum.Material.SmoothPlastic)
				limb(m, sting, sting + Vector3.new(0, -0.9, 0.5), 0.26, INK, Enum.Material.SmoothPlastic)
				part(m, Enum.PartType.Ball, Vector3.new(0.28, 0.28, 0.28), CFrame.new(sting + Vector3.new(0, -0.95, 0.55)), RED, Enum.Material.SmoothPlastic)
				for sx = -1, 1, 2 do
					part(m, Enum.PartType.Ball, Vector3.new(0.4, 0.4, 0.4), CFrame.new(sx * 0.5, barY - 0.9, barZ + 0.4), RED, Enum.Material.Neon)
				end
			end

			m.Parent = folder
			local n = 0
			for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
			out[#out + 1] = ("bike%d: %d parts %.1fx%.1fx%.1f seat=(%.1f,%.1f) bar=(%.1f,%.1f)"):format(id, n, size.X, size.Y, size.Z, seatY, seatZ, barY, barZ)
		end
	end
	return table.concat(out, "\n")
end
