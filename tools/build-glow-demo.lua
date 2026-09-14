--!nocheck
-- ПРОБА «МОЛНИИ ПО ОРУЖИЮ»: Testbed.GLOW_DEMO (X 180, Z −4300, правее
-- площадки гира). Владелец показал чужой посох — тёмное древко, по нему
-- ползут серебристые ветвистые молнии — и спросил, можно ли такое нам.
-- Можно, и это НЕ текстура на самой палке: это `Beam`-ы с картинкой
-- молнии между двумя `Attachment` (рукоять → конец), по три ленты
-- на предмет со сдвигом вокруг оси и разной скоростью — ленты всегда
-- развёрнуты к камере, и три ленты со сдвигом читаются как дуги,
-- обвивающие древко. `LightEmission = 1` даёт свечение под блумом,
-- `TextureSpeed` — движение; сверху искры `ParticleEmitter` и `PointLight`
-- для отсвета на руках. Лента — не деталь: в сборку персонажа не входит,
-- дюжину деталей на предмет не тратит, по цене — как трейл.
--
-- Картинка молнии своя: белая ветвистая полоса на прозрачном фоне
-- 256×1024, нарисована скриптом (scratchpad, чистый Python без PIL)
-- и залита через upload_image: rbxassetid://115065503335017.
--
-- Четыре постамента, ×4 к игровому размеру: золотая бита (уровень 5)
-- с серебром, тёмная бита с серебром (ближе всего к показанному),
-- золотая бита с фиолетовым, посох грома с голубым.
--
-- Запуск: одним файлом в src/shared/GlowDemoTool.luau, в консоли (Edit):
--   local c = game.ReplicatedStorage.Shared.GlowDemoTool:Clone(); c.Parent = workspace; print(require(c)()); c:Destroy()
-- после — файл удалить. Смотреть с +Z.
return function()
	local LIGHTNING = "rbxassetid://115065503335017"
	local SCALE = 4
	local X0, Z = 180, -4300
	local tb = workspace.Testbed
	local old = tb:FindFirstChild("GLOW_DEMO"); if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "GLOW_DEMO"; root.Parent = tb

	local floor = Instance.new("Part")
	floor.Name = "Floor"; floor.Anchored = true; floor.Size = Vector3.new(120, 1, 60)
	floor.Position = Vector3.new(X0, 0.5, Z); floor.Color = Color3.fromRGB(60, 66, 80); floor.Material = Enum.Material.Slate; floor.Parent = root

	-- Коробка по МИРОВЫМ осям: GetBoundingBox отдаёт коробку в осях пивота
	-- и после поворота модели показывает те же стороны, что до него.
	local function aabb(m)
		local mn, mx
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				local cf, sz = d.CFrame, d.Size / 2
				for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz2 in ipairs({ -1, 1 }) do
					local c = cf:PointToWorldSpace(Vector3.new(sx * sz.X, sy * sz.Y, sz2 * sz.Z))
					mn = mn and Vector3.new(math.min(mn.X, c.X), math.min(mn.Y, c.Y), math.min(mn.Z, c.Z)) or c
					mx = mx and Vector3.new(math.max(mx.X, c.X), math.max(mx.Y, c.Y), math.max(mx.Z, c.Z)) or c
				end end end
			end
		end
		return CFrame.new((mn + mx) / 2), mx - mn
	end

	-- Поставить шаблон стоймя: длинная ось коробки — вверх, низ на y.
	local function stand(template, x, y, dark)
		local m = template:Clone()
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true; d.CanCollide = false
				if dark then
					-- у меша с текстурой Color не виден: текстуру снять
					if d:IsA("MeshPart") then d.TextureID = "" end
					d.Color = Color3.fromRGB(38, 36, 44); d.Material = Enum.Material.Metal
				end
			elseif d:IsA("Script") or d:IsA("LocalScript") then d:Destroy() end
		end
		m.Parent = root
		m:ScaleTo(SCALE)
		local cf, size = aabb(m)
		-- какая ось коробки длиннее — та встаёт вертикально
		local rot
		if size.X >= size.Y and size.X >= size.Z then rot = CFrame.Angles(0, 0, math.rad(90))
		elseif size.Z >= size.Y then rot = CFrame.Angles(math.rad(90), 0, 0)
		else rot = CFrame.new() end
		m.WorldPivot = cf
		m:PivotTo(CFrame.new(x, y, Z) * rot)
		local cf2, size2 = aabb(m)
		m:PivotTo(m:GetPivot() + Vector3.new(0, y - (cf2.Position.Y - size2.Y / 2) + 0.2, 0))
		local cf3, size3 = aabb(m)
		return m, cf3, size3
	end

	-- Молнии: три ленты от рукояти до конца (и чуть дальше), со сдвигом
	-- вокруг оси; искры и лампа на конце.
	local function lightning(m, box, size, color)
		local anchor = Instance.new("Part")
		anchor.Name = "Anchor"; anchor.Anchored = true; anchor.CanCollide = false; anchor.Transparency = 1
		anchor.Size = Vector3.new(0.5, 0.5, 0.5); anchor.CFrame = box; anchor.Parent = m
		local h = size.Y
		-- ленты чуть снаружи древка: у толстой биты радиус 0.36 толщины
		-- уходил внутрь меша, и молний не было видно
		local thick = math.max(size.X, size.Z)
		local r = thick * 0.5 + 0.3
		for i = 0, 2 do
			local a = i * 2 * math.pi / 3
			local dx, dz = math.cos(a) * r, math.sin(a) * r
			local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(dx, -h * 0.42, dz); a0.Parent = anchor
			local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(-dx * 0.6, h * 0.56, -dz * 0.6); a1.Parent = anchor
			local beam = Instance.new("Beam")
			beam.Name = "Lightning" .. i
			beam.Attachment0, beam.Attachment1 = a0, a1
			beam.Texture = LIGHTNING
			beam.TextureMode = Enum.TextureMode.Wrap
			beam.TextureLength = h * 0.55
			beam.TextureSpeed = 0.8 + i * 0.5
			beam.Width0, beam.Width1 = thick * 0.9 + 0.6, thick * 0.75 + 0.5
			-- ZOffset подвигает ленту к камере: дуга ложится ПОВЕРХ древка,
			-- с какой стороны ни смотри, — как на показанном посохе
			beam.ZOffset = r
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Color = ColorSequence.new(color)
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.5, 0.05), NumberSequenceKeypoint.new(1, 0.4) })
			beam.FaceCamera = true
			beam.Segments = 12
			beam.CurveSize0, beam.CurveSize1 = r * 0.7 * ((i % 2 == 0) and 1 or -1), -r * 0.7 * ((i % 2 == 0) and 1 or -1)
			beam.Parent = anchor
		end
		local tip = Instance.new("Attachment"); tip.Position = Vector3.new(0, h * 0.5, 0); tip.Parent = anchor
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(color)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new(0.1)
		pe.Lifetime = NumberRange.new(0.25, 0.6)
		pe.Rate = 14
		pe.Speed = NumberRange.new(3, 7)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Acceleration = Vector3.new(0, -12, 0)
		pe.Parent = tip
		local light = Instance.new("PointLight")
		light.Color = color; light.Range = 14; light.Brightness = 1.2; light.Parent = tip
	end

	local GM = game.ServerStorage.GearMeshes
	local SILVER, VIOLET, CYAN = Color3.fromRGB(214, 220, 236), Color3.fromRGB(190, 110, 255), Color3.fromRGB(110, 220, 255)
	local items = {
		{ GM.bat4, false, SILVER, "золотая бита · серебро" },
		{ GM.bat2, true, SILVER, "тёмная бита · серебро (как на картинке)" },
		{ GM.bat4, false, VIOLET, "золотая бита · фиолет" },
		{ GM.thunder, false, CYAN, "посох грома · голубой" },
	}
	local out = {}
	for i, it in ipairs(items) do
		local x = X0 - 54 + (i - 1) * 36
		local ped = Instance.new("Part")
		ped.Name = "Pedestal"; ped.Anchored = true; ped.Shape = Enum.PartType.Cylinder
		ped.Material = Enum.Material.Marble; ped.Color = Color3.fromRGB(120, 124, 140)
		ped.Size = Vector3.new(2, 14, 14); ped.CFrame = CFrame.new(x, 2, Z) * CFrame.Angles(0, 0, math.rad(90)); ped.Parent = root
		local m, box, size = stand(it[1], x, 3, it[2])
		lightning(m, box, size, it[3])
		-- подпись
		local p = Instance.new("Part"); p.Anchored = true; p.CanCollide = false; p.Transparency = 1
		p.Size = Vector3.new(1, 1, 1); p.Position = Vector3.new(x, 1.5, Z + 9); p.Parent = root
		local b = Instance.new("BillboardGui"); b.Size = UDim2.fromOffset(190, 30); b.MaxDistance = 300; b.Parent = p
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne; t.TextScaled = true; t.TextColor3 = Color3.fromRGB(255, 240, 200); t.Text = it[4]; t.Parent = b
		local s = Instance.new("UIStroke"); s.Thickness = 3; s.Color = Color3.fromRGB(8, 8, 12); s.Parent = t
		out[#out + 1] = ("%d %s: %.1f высоты"):format(i, it[4], size.Y)
	end
	return table.concat(out, "\n")
end
