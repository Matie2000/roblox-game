--!nonstrict
-- Мутация на самом дереве. До этого её было видно только по цвету лоз на
-- игроке и по подписи над грядкой — само растение стояло обычным.
-- `Mutate.apply(model, id, opts)` перекрашивает уже собранную модель:
-- тон, материал, часть листвы в неон, частицы над кроной и, если позволено,
-- одна лампа. Модель может быть любого масштаба: всё считается от коробки.
--
-- Правило подбора: у каждой мутации ОДИН узнаваемый признак — золото
-- блестит, алмаз прозрачен, плазма горит фиолетовым, расплав — уголь
-- с огненными листьями, радиация — ядовитая зелень со спорами, тень —
-- чёрный силуэт с фиолетовыми жилами и дымом. Признаки не пересекаются,
-- чтобы с полусотни студов мутация читалась без подписи.

local Mutate = {}

local NEON, GLASS, METAL, PLASTIC, WOOD, BASALT =
	Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Metal,
	Enum.Material.SmoothPlastic, Enum.Material.Wood, Enum.Material.Basalt
local function C(r, g, b) return Color3.fromRGB(r, g, b) end

local LOOK = {
	golden = {
		-- полный залив в золото делал крону рыжим шаром: половина своего
		-- цвета остаётся, золото — блеск металла и жёлтые искры
		tint = C(255, 204, 70), amount = 0.48, mat = METAL, reflect = 0.3,
		woodTint = C(176, 124, 44), woodAmount = 0.55,
		neonShare = 0.06, neonColor = C(255, 226, 120),
		sparkle = { color = C(255, 226, 120), rate = 7, size = 1.1, speed = 2.5, life = 2.2 },
		-- без лампы: золото и алмаз частые, лампы им не по бюджету
	},
	diamond = {
		tint = C(150, 220, 255), amount = 0.62, mat = GLASS, reflect = 0.35, transparency = 0.18,
		woodTint = C(160, 200, 235), woodAmount = 0.7, woodMat = GLASS, woodTransparency = 0.12,
		neonShare = 0.05, neonColor = C(220, 245, 255),
		sparkle = { color = C(220, 245, 255), rate = 8, size = 1.0, speed = 2.0, life = 2.4 },
	},
	plasma = {
		tint = C(200, 60, 230), amount = 0.55, mat = PLASTIC,
		woodTint = C(90, 40, 120), woodAmount = 0.6,
		neonShare = 0.3, neonColor = C(226, 86, 226), neonTransparency = 0.15,
		sparkle = { color = C(240, 120, 255), rate = 6, size = 2.2, speed = 1.2, life = 3.0, transparency = 0.45 },
		light = { color = C(226, 86, 226), range = 16, brightness = 0.9 },
	},
	molten = {
		tint = C(34, 24, 22), amount = 0.88, mat = BASALT,
		woodTint = C(30, 22, 20), woodAmount = 0.85, woodMat = BASALT,
		neonShare = 0.22, neonColor = C(255, 120, 30), neonTransparency = 0.1,
		sparkle = { color = C(255, 150, 40), rate = 10, size = 0.7, speed = 4.0, life = 1.8, up = 3 },
		light = { color = C(255, 120, 30), range = 16, brightness = 1.0 },
	},
	radioactive = {
		tint = C(120, 230, 60), amount = 0.6, mat = PLASTIC,
		woodTint = C(70, 110, 40), woodAmount = 0.6,
		neonShare = 0.3, neonColor = C(186, 246, 74), neonTransparency = 0.12,
		sparkle = { color = C(186, 246, 74), rate = 8, size = 1.3, speed = 1.0, life = 3.2, transparency = 0.3 },
		light = { color = C(150, 240, 70), range = 16, brightness = 0.9 },
	},
	shadow = {
		tint = C(18, 14, 26), amount = 0.9, mat = PLASTIC,
		woodTint = C(12, 10, 16), woodAmount = 0.9,
		neonShare = 0.12, neonColor = C(120, 60, 220), neonTransparency = 0.25,
		sparkle = { color = C(150, 90, 255), rate = 6, size = 1.0, speed = 1.4, life = 2.6, transparency = 0.2 },
		smoke = { color = C(20, 12, 30), rate = 5, size = 3.2, speed = 1.0, life = 3.6 },
		light = { color = C(120, 60, 220), range = 12, brightness = 0.6 },
	},
}

Mutate.looks = LOOK

-- Частицы из объёма кроны: невидимая коробка размером в верхние две трети
-- модели, из неё летят искры. Частицы гаснут сами, сервер ничего не тикает.
local function emitter(anchor, spec, upward)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(spec.color)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Rate = spec.rate
	pe.Lifetime = NumberRange.new(spec.life * 0.7, spec.life)
	pe.Speed = NumberRange.new(spec.speed * 0.6, spec.speed)
	pe.SpreadAngle = Vector2.new(40, 40)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Acceleration = Vector3.new(0, spec.up or 0.6, 0)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, spec.size), NumberSequenceKeypoint.new(1, spec.size * 0.3) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, spec.transparency or 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.RotSpeed = NumberRange.new(-40, 40)
	pe.Parent = anchor
	return pe
end

local function smoke(anchor, spec)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(spec.color)
	pe.LightEmission = 0
	pe.Rate = spec.rate
	pe.Lifetime = NumberRange.new(spec.life * 0.7, spec.life)
	pe.Speed = NumberRange.new(spec.speed * 0.5, spec.speed)
	pe.SpreadAngle = Vector2.new(30, 30)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, spec.size * 0.6), NumberSequenceKeypoint.new(1, spec.size) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	pe.RotSpeed = NumberRange.new(-20, 20)
	pe.Parent = anchor
	return pe
end

-- opts.lights — можно ли поставить лампу (на грядке да, в руках и в
-- миниатюре нет); opts.particles = false выключает частицы (миниатюра).
function Mutate.apply(model: Model, id: string?, opts: any?): Model
	local look = id and LOOK[id]
	if not look then return model end
	opts = opts or {}

	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	if #parts == 0 then return model end

	-- Неон достаётся самым МЕЛКИМ деталям: это листья, лепестки, плоды,
	-- и светящаяся мелочь по кроне читается жилами, а не пятном. Крупные
	-- массы остаются телом.
	table.sort(parts, function(a, b)
		return a.Size.X * a.Size.Y * a.Size.Z < b.Size.X * b.Size.Y * b.Size.Z
	end)
	local rng = Random.new(#parts * 7 + 3)
	local neonN = math.floor(#parts * (look.neonShare or 0))
	local neonSet = {}
	-- из мелкой половины, вразнобой, чтобы не подряд
	local pool = math.max(neonN, math.floor(#parts * 0.55))
	local picked = 0
	while picked < neonN and picked < pool do
		local i = rng:NextInteger(1, pool)
		if not neonSet[i] then neonSet[i] = true; picked += 1 end
	end

	for i, p in ipairs(parts) do
		local wasNeon = p.Material == NEON
		local isWood = p.Material == WOOD
		if neonSet[i] and not isWood then
			p.Color = look.neonColor
			p.Material = NEON
			p.Transparency = look.neonTransparency or 0.1
			p.Reflectance = 0
		elseif isWood then
			p.Color = p.Color:Lerp(look.woodTint, look.woodAmount)
			p.Material = look.woodMat or WOOD
			if look.woodTransparency then p.Transparency = look.woodTransparency end
		else
			p.Color = p.Color:Lerp(look.tint, look.amount)
			if wasNeon then
				-- своё свечение вида остаётся неоном, но в тоне мутации
				p.Color = look.neonColor
			else
				p.Material = look.mat
				if look.reflect then p.Reflectance = look.reflect end
				if look.transparency then p.Transparency = math.max(p.Transparency, look.transparency) end
			end
		end
	end

	if opts.particles ~= false then
		local cf, size = model:GetBoundingBox()
		local anchor = Instance.new("Part")
		anchor.Name = "MutationFX"
		anchor.Size = Vector3.new(size.X * 0.8, size.Y * 0.6, size.Z * 0.8)
		anchor.CFrame = CFrame.new(cf.Position + Vector3.new(0, size.Y * 0.2, 0))
		anchor.Transparency = 1
		anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = true, false, false, false, false
		anchor.Parent = model
		if look.sparkle then emitter(anchor, look.sparkle) end
		if look.smoke then smoke(anchor, look.smoke) end
		if opts.lights and look.light then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = look.light.color, look.light.range, look.light.brightness, false
			l.Parent = anchor
		end
	end
	return model
end

return Mutate
