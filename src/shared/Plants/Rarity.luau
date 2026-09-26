--!nonstrict
-- ЭФФЕКТЫ РЕДКОСТИ (15 сентября 2026; владелец: «секретным растениям —
-- эффекты „вау“, легендарным — тоже, но поменьше и попроще»). Как
-- и мутация (Mutate.luau), это слой ВОКРУГ растения: ни одна деталь модели
-- не трогается, всё висит на невидимых коробках-зонах и аттачментах,
-- размеры в долях от габарита S, поэтому одно описание служит и ноше
-- в семь студов, и колоссальному дереву. Зовётся там же, где Mutate.apply:
-- грядка (Garden), ноша (Held, locked), дерево гибели (Carry.wreck).
--
-- LEGENDARY — золото и покой: редкие золотые звёзды всплывают с кроны,
-- мягкий золотой пульс на макушке, изредка веер лучей (владелец: «лёгкий
-- мерцающий — неплохой»). SECRET — ВНИЗУ, у ствола и камня (владелец:
-- «поярче, но снизу, чтобы не мешало мутациям» — те живут в кроне):
-- АВРОРА кольцом вокруг подножия (восемь Beam по аттачментам на диске
-- подножия, глубокие пурпур/синий/фиолет, текстура волн бежит), духи
-- всплывают от земли, мерцание, расходящиеся кольца, лиловый туман
-- и лампа у корней. Мутация поверх остаётся своей: тень с авророй —
-- самое редкое, что может стоять на грядке.
--
-- Чуть богаче (18 сентября 2026, паки владельца): у легендарки —
-- четырёхлучевые «твинклы» по кроне (сжимаются Squash-ом, читаются
-- с площади) и золотой НИМБ — зубчатое кольцо, крутящееся над макушкой;
-- у секрета — РУНИЧЕСКИЙ КРУГ на земле под авророй и «святое» мерцание
-- звёздочек-ядер у ствола. Всё по-прежнему в долях от S и ничего
-- деталью выше макушки.

local Rarity = {}

local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local TEX = {
	star = "rbxasset://textures/particles/sparkles_main.dds",
	star4 = "rbxassetid://13948669435",
	glow = "rbxassetid://15267994078",
	rays = "rbxassetid://12363861398",
	ring = "rbxassetid://6250126210",
	puff = "rbxasset://textures/particles/smoke_main.dds",
	plasma = "rbxassetid://14050886838",
	waves = "rbxassetid://14050889274",
	-- из паков владельца (те же id, что в FX.TEX)
	twinkle = "rbxassetid://10598374841",    -- четырёхлучевая звезда-«твинкл»
	halo = "rbxassetid://17086022111",       -- зубчатое кольцо-нимб (RNG-Aura-02)
	rune = "rbxassetid://12781812529",       -- рунический круг (RNG-Aura-01)
	holy = "rbxassetid://1084970835",        -- звёздочка-ядро, мигает Squash-ом (HOLINESS)
}
local GOLD, GOLD2 = C(255, 214, 110), C(255, 170, 40)
local MAGENTA, CYAN, VIOLET = C(255, 90, 210), C(90, 240, 255), C(150, 80, 255)
-- ленты авроры — ГЛУБОКИЕ тона и полупрозрачность: светящаяся лента
-- на небе выбеливается (правило столба тени), пурпур с бирюзой аддитивом
-- складывались в белую полосу
local AUR1, AUR2, AUR3 = C(190, 30, 170), C(30, 150, 210), C(120, 50, 220)

local function seq(a, b, c)
	if c then
		return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.5, b), NumberSequenceKeypoint.new(1, c) })
	end
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local function box(model, name, cf, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = model
	return p
end

local function emit(parent, spec, S, k, locked)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = spec.name
	pe.Texture = TEX[spec.tex]
	pe.Color = spec.color2 and ColorSequence.new(spec.color, spec.color2) or ColorSequence.new(spec.color)
	pe.LightEmission = spec.glow or 1
	pe.LightInfluence = 0
	pe.Rate = spec.rate * k
	pe.Lifetime = NumberRange.new(spec.life * 0.7, spec.life)
	pe.Speed = NumberRange.new(spec.speed * S * 0.5, spec.speed * S)
	pe.SpreadAngle = Vector2.new(spec.spread or 25, spec.spread or 25)
	pe.EmissionDirection = spec.down and Enum.NormalId.Bottom or Enum.NormalId.Top
	pe.Acceleration = Vector3.new(0, (spec.up or 0) * S, 0)
	pe.Drag = spec.drag or 0
	pe.Shape = spec.shape or Enum.ParticleEmitterShape.Sphere
	pe.ShapeStyle = spec.style or Enum.ParticleEmitterShapeStyle.Surface
	pe.Size = spec.sizeMid and seq(spec.size * S, spec.sizeMid * S, spec.size2 * S) or seq(spec.size * S, spec.size2 * S)
	pe.Transparency = seq(spec.alpha or 0, spec.alpha2 or ((spec.alpha or 0) + 1) / 2, 1)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = spec.spinOne and NumberRange.new(spec.spin, spec.spin) or NumberRange.new(-(spec.spin or 0), spec.spin or 0)
	if spec.flat then pe.Orientation = Enum.ParticleOrientation.VelocityPerpendicular end
	if spec.squash then
		pe.Squash = seq(spec.squash[1], spec.squash[2], spec.squash[3])
	end
	if spec.zoff then
		pe.ZOffset = spec.zoff
	end
	if spec.bright then
		pe.Brightness = spec.bright
	end
	pe.LockedToPart = locked == true
	-- center: с ТОЧКИ в центре зоны, а не с её объёма (нимб, рунический
	-- круг): круг в ширину подножия, рождённый у края диска, торчал бы
	-- из-под дерева половиной; на аттачменте форма зоны не действует
	local host = parent
	if spec.center and parent:IsA("BasePart") then
		host = parent:FindFirstChild("Center")
		if not host then
			host = Instance.new("Attachment")
			host.Name = "Center"
			host.Parent = parent
		end
	end
	pe.Parent = host
	return pe
end

-- Аврора: кольцо из N лент между аттачментами на детали кроны, чуть шире
-- листвы, на высоте двух третей кроны. Beam между соседними точками —
-- лента, повёрнутая гранью к камере; текстура плазмы бежит по кольцу.
local function aurora(crown, S, radius, y, n)
	local atts = {}
	for i = 1, n do
		local a = Instance.new("Attachment")
		local ang = (i - 1) / n * math.pi * 2
		a.Position = Vector3.new(math.cos(ang) * radius, y, math.sin(ang) * radius)
		a.Parent = crown
		atts[i] = a
	end
	for i = 1, n do
		local b = Instance.new("Beam")
		b.Name = "Aurora"
		b.Attachment0, b.Attachment1 = atts[i], atts[i % n + 1]
		local c1 = (i % 2 == 0) and AUR1 or AUR2
		local c2 = (i % 2 == 0) and AUR3 or AUR1
		b.Color = ColorSequence.new(c1, c2)
		b.Width0, b.Width1 = S * 0.16, S * 0.16
		b.Texture = TEX.waves
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = S * 0.8
		b.TextureSpeed = 0.35
		b.LightEmission = 0.45
		b.LightInfluence = 0
		b.FaceCamera = true
		b.Transparency = NumberSequence.new(0.35)
		b.ZOffset = 0.2
		b.Parent = crown
	end
end

-- Зона: невидимая коробка по кроне (верхние 62 % коробки модели) — та же,
-- что у мутации, но своя, чтобы слои не мешали друг другу.
function Rarity.apply(model: Model, rarity: string?, opts: any?): Model
	if rarity ~= "Legendary" and rarity ~= "Secret" then return model end
	opts = opts or {}
	local cf, size = model:GetBoundingBox()
	if size.Magnitude < 0.01 then return model end
	local S = math.max(size.X, size.Y, size.Z)
	local k = opts.rate or 1
	local locked = opts.locked == true
	local bottom = cf.Position.Y - size.Y / 2
	local top = bottom + size.Y
	local cx, cz = cf.Position.X, cf.Position.Z
	if rarity == "Legendary" then
		local crownH = size.Y * 0.62
		local crown = box(model, "RarityFX", CFrame.new(cx, top - crownH / 2, cz), Vector3.new(size.X, crownH, size.Z))
		emit(crown, { name = "Gleam", tex = "star4", color = C(255, 245, 200), color2 = GOLD, rate = 5, life = 2.2,
			speed = 0.02, spread = 30, up = 0.01, drag = 0.6, size = 0.045, size2 = 0, alpha = 0.2, spin = 60 }, S, k, locked)
		emit(crown, { name = "Pulse", tex = "glow", color = GOLD, color2 = GOLD2, rate = 0.5, life = 1.6, speed = 0,
			shape = Enum.ParticleEmitterShape.Box, style = Enum.ParticleEmitterShapeStyle.Volume,
			size = 0.4, sizeMid = 0.9, size2 = 0.5, alpha = 0.75, alpha2 = 0.7 }, S, k, true)
		emit(crown, { name = "Rays", tex = "rays", color = GOLD, rate = 0.25, life = 2.4, speed = 0,
			shape = Enum.ParticleEmitterShape.Box, style = Enum.ParticleEmitterShapeStyle.Volume,
			size = 0.6, sizeMid = 1.3, size2 = 1.2, alpha = 0.75, alpha2 = 0.55, spin = 15 }, S, k, true)
		-- «твинклы»: широкая звезда сжимается в высокую и гаснет — короткая,
		-- но крупная, её видно с калитки
		emit(crown, { name = "Twinkle", tex = "twinkle", color = C(255, 245, 200), color2 = GOLD, bright = 1.8, rate = 2.5, life = 0.4,
			speed = 0, size = 0.15, size2 = 0.06, alpha = 0.5, alpha2 = 0.0, squash = { -0.8, 0.6, -0.8 }, zoff = 0.6 }, S, k, locked)
		-- нимб: зубчатое кольцо крутится над макушкой (верхняя десятая
		-- коробки — внутри габарита, деталью выше макушки ничего нет)
		local halo = box(model, "RarityHalo", CFrame.new(cx, top - size.Y * 0.05, cz), Vector3.new(size.X * 0.3, size.Y * 0.08, size.Z * 0.3))
		emit(halo, { name = "Halo", tex = "halo", color = GOLD, color2 = GOLD2, bright = 1.6, rate = 0.5, life = 2.0, speed = 0.002, spread = 0,
			flat = true, center = true,
			size = 0.3, sizeMid = 0.42, size2 = 0.3, alpha = 0.8, alpha2 = 0.2, spin = 120, spinOne = true, zoff = 0.4 }, S, k, true)
		return model
	end

	-- SECRET — всё ВНИЗУ, у ствола и камня (владелец: «поярче, но снизу,
	-- чтобы не мешало мутациям» — те живут в кроне). Аврора кольцом
	-- вокруг подножия, духи всплывают от земли до трети высоты, кольца
	-- расходятся по земле, лиловый туман, лампа у корней.
	local ground = model:GetAttribute("GroundY") or bottom
	local d = math.max(size.X, size.Z) * 0.9
	local base = box(model, "RarityPool", CFrame.new(cx, ground + 0.3, cz), Vector3.new(d, 0.6, d))
	aurora(base, S, math.max(size.X, size.Z) * 0.42, S * 0.11, 8)
	emit(base, { name = "Spirits", tex = "glow", color = C(220, 255, 255), color2 = MAGENTA, rate = 10, life = 2.4,
		speed = 0.05, spread = 12, up = 0.03, drag = 0.6, shape = Enum.ParticleEmitterShape.Disc, style = Enum.ParticleEmitterShapeStyle.Volume,
		size = 0.035, sizeMid = 0.05, size2 = 0, alpha = 0.2, alpha2 = 0.3 }, S, k, locked)
	-- звёзды мелкие и полупрозрачные: в 0.1·S они горели белыми кляксами
	emit(base, { name = "Twinkle", tex = "star", color = MAGENTA, color2 = CYAN, rate = 8, life = 1.1, speed = 0.01,
		spread = 30, shape = Enum.ParticleEmitterShape.Disc, style = Enum.ParticleEmitterShapeStyle.Volume,
		size = 0.025, sizeMid = 0.055, size2 = 0, alpha = 0.3, alpha2 = 0.4, spin = 90 }, S, k, locked)
	-- «святое» мерцание у ствола: звёздочки-ядра мигают Squash-ом −1→1
	emit(base, { name = "Holy", tex = "holy", color = C(255, 220, 255), color2 = CYAN, rate = 6, life = 0.4, speed = 0.02,
		spread = 40, up = 0.02, shape = Enum.ParticleEmitterShape.Disc, style = Enum.ParticleEmitterShapeStyle.Volume,
		size = 0.045, size2 = 0.045, alpha = 0.6, alpha2 = 0.1, squash = { -1, 0, 1 }, zoff = 0.3 }, S, k, locked)
	if opts.pool ~= false then
		-- рунический круг на земле: плоский, медленно крутится под авророй
		emit(base, { name = "Runes", tex = "rune", color = VIOLET, color2 = MAGENTA, rate = 0.45, life = 3.2, speed = 0.001, spread = 0,
			flat = true, center = true, glow = 0.9,
			size = 0.9, size2 = 1.05, alpha = 0.75, alpha2 = 0.3, spin = 20, spinOne = true, zoff = 0.25 }, S, k, true)
		emit(base, { name = "Rings", tex = "ring", color = MAGENTA, color2 = CYAN, rate = 0.8, life = 1.6, speed = 0,
			shape = Enum.ParticleEmitterShape.Disc, style = Enum.ParticleEmitterShapeStyle.Volume, flat = true,
			size = 0.5, size2 = 1.7, alpha = 0.25, alpha2 = 0.55 }, S, k, true)
		emit(base, { name = "Mist", tex = "puff", color = VIOLET, color2 = MAGENTA, rate = 3, life = 3.4, speed = 0.012,
			spread = 0, flat = true, shape = Enum.ParticleEmitterShape.Disc, style = Enum.ParticleEmitterShapeStyle.Volume,
			size = 0.26, size2 = 0.44, alpha = 0.55, alpha2 = 0.7, spin = 8, glow = 0.6 }, S, k, locked)
	end
	if opts.lights then
		local light = Instance.new("PointLight")
		light.Name = "RarityLight"
		light.Color = MAGENTA
		light.Range = math.clamp(S * 0.9, 10, 30)
		light.Brightness = 1.2
		light.Shadows = false
		light.Parent = base
	end
	return model
end

return Rarity
