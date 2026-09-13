--!nonstrict
-- Мутация на самом дереве — ТОЛЬКО эффектами, само растение не трогается.
-- Первая версия перекрашивала модель (тон, материал, часть листвы в неон);
-- владелец: «чтобы вокруг растения летали частицы и было характерное
-- небольшое свечение или туман, но само растение оставалось того же
-- раскраса, и мутацию должно быть явно видно». Поэтому `Mutate.apply` не
-- меняет ни одной детали: он ставит внутрь модели две невидимые коробки —
-- «крону» (верхние две трети) и «подножие» (диск у земли) — и вешает на них
-- эмиттеры. Частицы гаснут сами, сервер ничего не тикает.
--
-- У каждой мутации ОДИН узнаваемый признак, и они не пересекаются:
-- золото — тёплые искры вверх и золотые блики; алмаз — холодная пыль,
-- ПАДАЮЩАЯ с кроны, и бледно-голубая дымка; плазма — фиолетовые языки
-- огня и быстрые электрические искры; расплав — оранжевые угли, летящие
-- вверх, и тёмный дым; радиация — зелёные споры, ПАРЯЩИЕ на месте, и ядовитый
-- туман; тень — чёрный дым и редкие фиолетовые огоньки. Под каждым —
-- светящаяся лужа тумана в цвет мутации: её видно с другого конца сада.
-- Размеры и скорости считаются от коробки модели, поэтому одно описание
-- служит и семечку в земле, и колоссальному дереву, и ноше в руках.

local Mutate = {}

local function C(r, g, b) return Color3.fromRGB(r, g, b) end

local TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",   -- многолучевая звезда
	puff = "rbxasset://textures/particles/smoke_main.dds",       -- мягкий клуб
	flame = "rbxasset://textures/particles/fire_main.dds",       -- язык огня
	orb = "rbxasset://textures/particles/explosion01_implosion_main.dds", -- мягкий шарик
	core = "rbxasset://textures/particles/explosion01_core_main.dds",     -- горящий комок
}

local SPHERE, DISC = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShape.Disc
local SURFACE, VOLUME = Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeStyle.Volume

-- Поля описания эмиттера: tex — текстура; color/color2 — цвет по жизни;
-- glow — LightEmission (1 — светится, 0 — тень); bright — HDR-яркость;
-- rate — частиц в секунду на взрослое дерево; life — секунд; speed, up,
-- size, size2 — доли от габарита модели S; drag — торможение; style —
-- с поверхности кроны (по умолчанию) или из её объёма; alpha/alpha2 —
-- прозрачность в начале и середине жизни; spin — вращение.
--
-- Всё летит С ПОВЕРХНОСТИ кроны наружу, а не из её объёма: внутри кроны
-- частицу съедает листва, и первая версия с объёмными эмиттерами
-- показывала расплав без единого угля. И всё крупнее, чем кажется
-- правильным за столом: искра в звезду 3–4 студа, клуб тумана в треть
-- кроны — на тридцать студов с калитки мельче не читается.
local LOOK = {
	golden = {
		crown = {
			{ name = "Sparks", tex = "spark", color = C(255, 214, 60), color2 = C(255, 150, 20), bright = 1.6,
				rate = 16, life = 2.4, speed = 0.05, up = 0.025, drag = 0.5, spread = 40,
				size = 0.09, size2 = 0.03, alpha = 0.0, alpha2 = 0.3, spin = 80 },
			{ name = "Glints", tex = "spark", color = C(255, 236, 120), bright = 2.0,
				rate = 1.6, life = 0.7, speed = 0.0, size = 0.13, size2 = 0.0, alpha = 0.0, spin = 0 },
		},
		pool = { color = C(255, 196, 60) },
		-- без лампы: золото и алмаз частые, лампы им не по бюджету
	},
	diamond = {
		crown = {
			-- бледно-голубое свечение на фоне неба пропадает: небо и так белое.
			-- Поэтому алмаз — не свет, а ЦВЕТ: насыщенно-синие звёзды и голубая
			-- дымка с малым свечением, они кроются поверх неба, а не складываются
			-- с ним
			{ name = "Glitter", tex = "spark", color = C(110, 175, 255), color2 = C(50, 110, 255), glow = 0.5, bright = 1.2,
				rate = 22, life = 3.0, speed = 0.03, up = -0.03, drag = 1.0, spread = 30,
				size = 0.11, size2 = 0.03, alpha = 0.0, alpha2 = 0.25, spin = 120 },
			{ name = "Frost", tex = "puff", color = C(120, 180, 255), glow = 0.3,
				rate = 3.5, life = 3.6, speed = 0.02, spread = 40,
				size = 0.18, size2 = 0.32, alpha = 0.45, alpha2 = 0.55, spin = 6 },
		},
		pool = { color = C(100, 175, 255), glow = 0.5 },
	},
	plasma = {
		crown = {
			{ name = "Flames", tex = "flame", color = C(240, 110, 255), color2 = C(130, 40, 240), bright = 1.6,
				rate = 20, life = 1.0, speed = 0.07, up = 0.09, spread = 15,
				size = 0.26, size2 = 0.1, alpha = 0.0, alpha2 = 0.3, spin = 0 },
			{ name = "Arcs", tex = "spark", color = C(255, 180, 255), bright = 2.4,
				rate = 18, life = 0.45, speed = 0.3, drag = 8, spread = 60,
				size = 0.05, size2 = 0.0, alpha = 0.0, spin = 400 },
		},
		pool = { color = C(210, 90, 255) },
		light = { color = C(226, 86, 226), range = 16, brightness = 0.9 },
	},
	molten = {
		crown = {
			{ name = "Embers", tex = "core", color = C(255, 200, 80), color2 = C(255, 60, 10), bright = 1.8,
				rate = 20, life = 2.2, speed = 0.06, up = 0.12, drag = 0.8, spread = 35,
				size = 0.08, size2 = 0.02, alpha = 0.0, alpha2 = 0.2, spin = 200 },
			{ name = "Smoke", tex = "puff", color = C(46, 38, 36), color2 = C(20, 18, 18), glow = 0, lit = 0,
				rate = 4, life = 3.4, speed = 0.06, up = 0.05, spread = 25,
				size = 0.18, size2 = 0.36, alpha = 0.35, alpha2 = 0.5, spin = 14 },
		},
		pool = { color = C(255, 110, 20), glow = 0.7 },
		light = { color = C(255, 120, 30), range = 16, brightness = 1.0 },
	},
	radioactive = {
		crown = {
			{ name = "Spores", tex = "orb", color = C(150, 240, 50), bright = 1.1,
				rate = 12, life = 4.5, speed = 0.02, up = 0.005, drag = 0.4, spread = 90,
				size = 0.045, size2 = 0.045, alpha = 0.0, alpha2 = 0.1, spin = 10 },
			{ name = "Fog", tex = "puff", color = C(110, 230, 60), glow = 0.5,
				rate = 4, life = 4.2, speed = 0.015, spread = 40,
				size = 0.24, size2 = 0.42, alpha = 0.6, alpha2 = 0.7, spin = 8 },
		},
		pool = { color = C(150, 245, 60) },
		light = { color = C(150, 240, 70), range = 16, brightness = 0.9 },
	},
	shadow = {
		crown = {
			{ name = "Smoke", tex = "puff", color = C(22, 10, 34), color2 = C(4, 2, 8), glow = 0, lit = 0,
				rate = 6, life = 3.2, speed = 0.03, up = 0.015, spread = 35,
				size = 0.16, size2 = 0.3, alpha = 0.3, alpha2 = 0.45, spin = 12 },
			{ name = "Wisps", tex = "spark", color = C(160, 90, 255), bright = 1.8,
				rate = 5, life = 2.6, speed = 0.04, drag = 0.6, spread = 45,
				size = 0.08, size2 = 0.02, alpha = 0.0, alpha2 = 0.3, spin = 40 },
		},
		pool = { color = C(60, 16, 100), glow = 0.2, alpha = 0.3 },
		light = { color = C(120, 60, 220), range = 12, brightness = 0.6 },
	},
}

Mutate.looks = LOOK

local function seq(a, b, c)
	if c then
		return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.5, b), NumberSequenceKeypoint.new(1, c) })
	end
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

-- Невидимая коробка под эмиттеры. Целиком внутри коробки модели: садовый
-- код меряет модель по габариту, и выступ сдвинул бы посадку.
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

-- S — габарит модели (наибольшая сторона): все размеры и скорости в долях
-- от него, чтобы описание одинаково служило семечку и дереву.
local function emit(parent, spec, S, k, locked)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = spec.name or "FX"
	pe.Texture = TEX[spec.tex or "spark"]
	pe.Color = spec.color2 and ColorSequence.new(spec.color, spec.color2) or ColorSequence.new(spec.color)
	pe.LightEmission = spec.glow or 1
	pe.LightInfluence = spec.lit or 0
	pe.Brightness = spec.bright or 1
	pe.Rate = spec.rate * k
	pe.Lifetime = NumberRange.new(spec.life * 0.7, spec.life)
	pe.Speed = NumberRange.new(spec.speed * S * 0.5, spec.speed * S)
	pe.SpreadAngle = Vector2.new(spec.spread or 25, spec.spread or 25)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Acceleration = Vector3.new(0, (spec.up or 0) * S, 0)
	pe.Drag = spec.drag or 0
	pe.Shape = spec.shape or SPHERE
	pe.ShapeStyle = spec.style or SURFACE
	pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	pe.Size = seq(spec.size * S, spec.size2 * S)
	pe.Transparency = seq(spec.alpha or 0, spec.alpha2 or ((spec.alpha or 0) + 1) / 2, 1)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-(spec.spin or 0), spec.spin or 0)
	-- flat: плоскость частицы поперёк её скорости — летящий вверх клуб
	-- лежит на земле блином, а не стоит билбордом, который пол режет
	-- пополам ровной линией
	if spec.flat then pe.Orientation = Enum.ParticleOrientation.VelocityPerpendicular end
	pe.LockedToPart = locked == true
	pe.Parent = parent
	return pe
end

-- Светящаяся лужа тумана у подножия: плоские клубы в цвет мутации со всего
-- диска, медленно всплывающие слоями. Читается с расстояния лучше искр.
local function pool(parent, spec, S, k, locked)
	return emit(parent, {
		name = "Pool", tex = "puff", color = spec.color, glow = spec.glow or 0.6,
		rate = 4 * (spec.rate or 1), life = 3.2, speed = 0.012, spread = 0, flat = true,
		shape = DISC, style = VOLUME,
		size = 0.26, size2 = 0.42, alpha = spec.alpha or 0.4, alpha2 = (spec.alpha or 0.4) + 0.12, spin = 8,
	}, S, k, locked)
end

-- opts.lights — можно ли поставить лампу (на грядке да, в руках нет);
-- opts.particles = false — без эффектов вовсе; opts.rate — множитель
-- частоты (колоссальное дерево втрое выше, искр ему нужно больше);
-- opts.locked — частицы едут вместе с моделью (ноша в руках);
-- opts.pool = false — без лужи у подножия.
function Mutate.apply(model: Model, id: string?, opts: any?): Model
	local look = id and LOOK[id]
	if not look then return model end
	opts = opts or {}
	if opts.particles == false then return model end

	local cf, size = model:GetBoundingBox()
	if size.Magnitude < 0.01 then return model end
	local S = math.max(size.X, size.Y, size.Z)
	local k = opts.rate or 1
	local locked = opts.locked == true
	local bottom = cf.Position.Y - size.Y / 2

	-- Крона: верхние две трети коробки во всю её ширину — эмиттеры сидят
	-- на поверхности вписанного эллипсоида, то есть по самому краю листвы,
	-- и частицы выходят из неё наружу, а не рождаются внутри, где их не видно.
	local crownH = size.Y * 0.62
	local crown = box(model, "MutationFX",
		CFrame.new(cf.Position.X, bottom + size.Y - crownH / 2, cf.Position.Z),
		Vector3.new(size.X, crownH, size.Z))
	for _, spec in ipairs(look.crown) do
		emit(crown, spec, S, k, locked)
	end

	if look.pool and opts.pool ~= false then
		local d = math.max(size.X, size.Z) * 0.9
		local base = box(model, "MutationPool",
			CFrame.new(cf.Position.X, bottom + 0.3, cf.Position.Z),
			Vector3.new(d, 0.6, d))
		pool(base, look.pool, S, k, locked)
	end

	-- Лампа в центре кроны. `ScaleTo` дальность лампы НЕ масштабирует
	-- (проверено: размер и скорость частиц — да, Range — нет), поэтому она
	-- растёт вместе с множителем частоты: он и есть высота дерева в базовых
	-- (колоссальное — втрое выше крошечного, и лампа на шестнадцать студов
	-- в его кроне не доставала бы до земли).
	if opts.lights and look.light then
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Shadows = look.light.color, look.light.brightness, false
		l.Range = look.light.range * math.clamp(k, 1, 3)
		l.Parent = crown
	end
	return model
end

return Mutate
