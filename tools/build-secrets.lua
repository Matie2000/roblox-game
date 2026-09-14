--!nocheck
-- СЕКРЕТНЫЕ РАСТЕНИЯ НА СТЕНДЕ. Достраивает отсеки 3…8 вправо (+X):
-- полоса пола в тёмно-лиловый тон, постаменты того же лилового мрамора,
-- на них кандидаты из `src/shared/Plants/Secrets.luau` (×2, как весь
-- стенд), подписи-плашки на земле и биллборды над макушкой:
-- «СЕКРЕТ A · Имя». Два постамента там, где секрет один (джунгли,
-- океан, сакура, грибы), четыре — где два (кристаллы, вулкан).
--
-- Запуск: скопировать ОДНИМ файлом в src/shared/SecretsTool.luau, дать
-- Rojo две секунды, в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.SecretsTool:Clone(); c.Parent = workspace; print(require(c)()); c:Destroy()
--   … или require(c)({ [7] = true }) — только один биом.
-- после — файл удалить (файл, не папку). Смотреть со стороны большего Z.
return function(only)
	local RS = game:GetService("ReplicatedStorage")
	local tb = workspace.Testbed
	-- свежие модули: require кеширует на сессию
	local pc = RS.Shared.Plants:Clone(); pc.Parent = workspace
	local Plants = require(pc)
	local sc = pc:FindFirstChild("Secrets")
	local Secrets = require(sc)
	local Common = Plants.Common
	Common.detail = 1

	local FOLDER = { [3] = "3_JUNGLE", [4] = "4_OCEAN", [5] = "5_SAKURA", [6] = "6_MUSHROOM", [7] = "7_CRYSTAL", [8] = "8_VOLCANO" }
	local FLOOR = Color3.fromRGB(58, 40, 78)
	local STAND = Color3.fromRGB(150, 122, 190)
	local PLATE = Color3.fromRGB(34, 22, 48)
	local LETTERS = { "A", "B", "C", "D" }
	local X0, STEP = 522, 116
	local out = {}

	-- Подпись на ВЕРХНЕЙ грани читается вдоль Z, а не X (см. NOTES.md,
	-- площадка гира): холст берётся (Z·8, X·8), а строка поворачивается
	-- на 90 с размером, поменянным местами (−90 читалось вверх ногами со стороны большего Z), — тогда она ложится вдоль
	-- длинной стороны плиты без искажений.
	local function label(parent, text)
		local sx, sz = parent.Size.X, parent.Size.Z
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(sz * 8, sx * 8)
		gui.Parent = parent
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromOffset(sx * 8, sz * 8); t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromScale(0.5, 0.5); t.Rotation = 90
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.BuilderSansBold; t.TextScaled = true
		t.TextColor3 = Color3.fromRGB(240, 240, 248); t.Text = text
		t.Parent = gui
		local s = Instance.new("UIStroke"); s.Thickness = 6; s.Color = Color3.fromRGB(10, 10, 14); s.Parent = t
	end
	local function tag(parent, at, text)
		local p = Instance.new("Part")
		p.Name = "SecretTag"; p.Anchored = true; p.CanCollide = false; p.Transparency = 1
		p.Size = Vector3.new(1, 1, 1); p.Position = at; p.Parent = parent
		local b = Instance.new("BillboardGui")
		b.Size = UDim2.fromOffset(360, 60); b.MaxDistance = 420; b.AlwaysOnTop = false; b.Parent = p
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
		t.Font = Enum.Font.BuilderSansBold; t.TextScaled = true
		t.TextColor3 = Color3.fromRGB(255, 228, 140); t.Text = text; t.Parent = b
		local s = Instance.new("UIStroke"); s.Thickness = 3; s.Color = Color3.fromRGB(8, 8, 12); s.Parent = t
	end

	for biome = 3, 8 do
		if not only or only[biome] then
			local f = tb[FOLDER[biome]]
			local list = Secrets.list[biome] or {}
			local cz = f:GetAttribute("CenterZ")
			local old = f:FindFirstChild("Secrets"); if old then old:Destroy() end
			local root = Instance.new("Folder"); root.Name = "Secrets"; root.Parent = f
			local n = #list
			if n > 0 then
				local x0 = X0 - STEP / 2 - 30
				local x1 = X0 + (n - 1) * STEP + STEP / 2 + 30
				local floor = Instance.new("Part")
				floor.Name = "Floor"; floor.Anchored = true; floor.Material = Enum.Material.SmoothPlastic
				floor.Color = FLOOR; floor.Size = Vector3.new(x1 - x0, 0.8, 260)
				floor.Position = Vector3.new((x0 + x1) / 2, 0.45, cz); floor.Parent = root
				local strip = Instance.new("Part")
				strip.Name = "Strip"; strip.Anchored = true; strip.Material = Enum.Material.Neon
				strip.Color = Color3.fromRGB(186, 120, 255); strip.Size = Vector3.new(x1 - x0, 1, 3)
				strip.Position = Vector3.new((x0 + x1) / 2, 0.6, cz - 6); strip.Parent = root
				local head = Instance.new("Part")
				head.Name = "Plate"; head.Anchored = true; head.Material = Enum.Material.SmoothPlastic
				head.Color = PLATE; head.Size = Vector3.new(x1 - x0 - 20, 1.2, 40)
				head.Position = Vector3.new((x0 + x1) / 2, 1.2, cz + 108); head.Parent = root
				label(head, "СЕКРЕТ · " .. (n > 2 and "выбрать два" or "выбрать один"))
			end
			for i, entry in ipairs(list) do
				local x = X0 + (i - 1) * STEP
				local pad = Instance.new("Part")
				pad.Name = "Secret" .. i; pad.Anchored = true; pad.Shape = Enum.PartType.Cylinder
				pad.Material = Enum.Material.Marble; pad.Color = STAND
				pad.Size = Vector3.new(6, 88, 88); pad.CFrame = CFrame.new(x, 3.4, cz - 60) * CFrame.Angles(0, 0, math.rad(90))
				pad.Parent = root
				local plate = Instance.new("Part")
				plate.Name = "Plate"; plate.Anchored = true; plate.Material = Enum.Material.SmoothPlastic
				plate.Color = PLATE; plate.Size = Vector3.new(110, 1.2, 34)
				plate.Position = Vector3.new(x, 1.2, cz + 22); plate.Parent = root
				label(plate, LETTERS[i] .. " · " .. entry.ru)

				local model = Instance.new("Model")
				model.Name = "Secret_" .. entry.id
				local ok, err = pcall(entry.build, model)
				if not ok then
					out[#out + 1] = ("%d %s FAILED: %s"):format(biome, entry.id, tostring(err))
					model:Destroy()
				else
					model.WorldPivot = CFrame.new()
					local box = model:GetBoundingBox()
					model.WorldPivot = CFrame.new(box.Position)
					model:ScaleTo(2)
					Common.seat(model, pad)
					model.Parent = root
					local cf, size = model:GetBoundingBox()
					local parts, lamps = 0, 0
					for _, d in ipairs(model:GetDescendants()) do
						if d:IsA("BasePart") then parts += 1 elseif d:IsA("PointLight") then lamps += 1 end
					end
					tag(root, Vector3.new(x, cf.Position.Y + size.Y / 2 + 14, cz - 60), "СЕКРЕТ " .. LETTERS[i] .. " · " .. entry.ru)
					out[#out + 1] = ("%d %s: %d деталей, %d ламп, %.0f×%.0f×%.0f"):format(biome, entry.id, parts, lamps, size.X / 2, size.Y / 2, size.Z / 2)
				end
			end
		end
	end
	pc:Destroy()
	return table.concat(out, "\n")
end
