--!nonstrict
-- Мутация на самом дереве — ТОЛЬКО эффектами, само растение не трогается.
-- Первая версия перекрашивала модель (тон, материал, часть листвы в неон);
-- владелец: «чтобы вокруг растения летали частицы и было характерное
-- небольшое свечение или туман, но само растение оставалось того же
-- раскраса, и мутацию должно быть явно видно». Поэтому `Mutate.apply` не
-- меняет ни одной детали: он ставит внутрь модели невидимые коробки-зоны
-- и вешает на них эмиттеры. Частицы гаснут сами, сервер ничего не тикает.
--
-- Вторая правка владельца: «все мутации однотипные, меняется просто
-- подсветка; под каждую — свой эффект, и с каждой мутацией всё круче
-- и круче, чтобы тень была прям вау». Поэтому это ЛЕСТНИЦА: у каждой
-- следующей мутации своё движение и на слой больше.
--
--   golden      ×2   тёплые звёзды ВВЕРХ и золотые блики          2 слоя
--   diamond     ×4   снег-глиттер ВНИЗ, стелющийся иней, вспышки
--                    кристаллов, искрящееся кольцо у подножия      4 слоя
--   plasma      ×6   фиолетовые языки огня по кроне, дуги-искры,
--                    пульсирующие шары плазмы, контур, лампа        5 слоёв
--   molten      ×10  угли вверх, дым, СЕРЫЙ ПЕПЕЛ падает, капли
--                    лавы вниз, жар у подножия, контур, лампа       7 слоёв
--   radioactive ×20  МИГАЮЩИЕ зелёные звёзды, споры, ядовитый
--                    туман, ПУЛЬС радиации из сердцевины, кольцо
--                    у подножия, контур, лампа                      8 слоёв
--   shadow      ×35  дым, ВТЯГИВАЕМЫЙ в крону, чёрное пламя,
--                    фиолетовые огоньки, СТОЛБ ФИОЛЕТОВОГО СВЕТА
--                    в небо, звёзды, падающие с неба, искры бездны
--                    у подножия, контур, лампа                      10 слоёв
--
-- Под каждым — лужа тумана в цвет мутации: её видно с другого конца сада.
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

local SPHERE, DISC, BOX = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShape.Disc, Enum.ParticleEmitterShape.Box
local SURFACE, VOLUME = Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeStyle.Volume

-- Поля описания эмиттера: zone — откуда летит: "crown" (поверхность
-- эллипсоида кроны, по умолчанию), "top" (плоская коробка над кроной),
-- "core" (точка в сердце кроны), "sky" (коробка высоко над деревом),
-- "base" (диск у подножия), "ring" (обод этого диска); tex — текстура;
-- color/color2 — цвет по жизни; glow — LightEmission (1 — светится,
-- 0 — тень); bright — HDR-яркость; rate — частиц в секунду на взрослое
-- дерево; life — секунд; speed, up, size, size2 — доли от габарита
-- модели S (sizeMid — середина жизни, для мигания); drag — торможение;
-- alpha/alpha2 — прозрачность в начале и середине жизни; spin — вращение;
-- inward — лететь внутрь, а не наружу; down — направление вниз (для
-- "top"/"sky"); flat — плоскость частицы поперёк скорости (лужа).
--
-- Всё летит С ПОВЕРХНОСТИ кроны наружу, а не из её объёма: внутри кроны
-- частицу съедает листва, и первая версия с объёмными эмиттерами
-- показывала расплав без единого угля. И всё крупнее, чем кажется
-- правильным за столом: искра в звезду 3–4 студа, клуб тумана в треть
-- кроны — на тридцать студов с калитки мельче не читается.
local LOOK = {
	golden = {
		fx = {
			{ name = "Sparks", tex = "spark", color = C(255, 214, 60), color2 = C(255, 150, 20), bright = 1.6,
				rate = 16, life = 2.4, speed = 0.05, up = 0.025, drag = 0.5, spread = 40,
				size = 0.09, size2 = 0.03, alpha = 0.0, alpha2 = 0.3, spin = 80 },
			{ name = "Glints", tex = "spark", color = C(255, 236, 120), bright = 2.0,
				rate = 1.6, life = 0.7, speed = 0.0, size = 0.13, size2 = 0.0, alpha = 0.0, spin = 0 },
		},
		pool = { color = C(255, 196, 60) },
		-- без лампы и контура: золото и алмаз частые, лампы им не по бюджету
	},
	diamond = {
		fx = {
			-- бледно-голубое свечение на фоне неба пропадает: небо и так белое.
			-- Поэтому алмаз — не свет, а ЦВЕТ: насыщенно-синие звёзды и голубая
			-- дымка с малым свечением, они кроются поверх неба, а не складываются
			-- с ним. Глиттер ПАДАЕТ, как снег: движение противоположно золоту
			{ name = "Snow", tex = "spark", color = C(110, 175, 255), color2 = C(50, 110, 255), glow = 0.5, bright = 1.2,
				rate = 22, life = 3.0, speed = 0.03, up = -0.03, drag = 1.0, spread = 30,
				size = 0.11, size2 = 0.03, alpha = 0.0, alpha2 = 0.25, spin = 120 },
			-- иней стелется ВНИЗ по кроне и оседает к земле: холодный воздух тяжёлый
			{ name = "Frost", tex = "puff", color = C(120, 180, 255), glow = 0.3,
				rate = 3.5, life = 3.6, speed = 0.02, up = -0.012, spread = 40,
				size = 0.18, size2 = 0.32, alpha = 0.45, alpha2 = 0.55, spin = 6 },
			-- вспышки кристаллов: белая звезда вспыхнула и погасла
			{ name = "Flash", tex = "spark", color = C(235, 248, 255), bright = 2.6,
				rate = 2.2, life = 0.5, speed = 0.0, size = 0.0, sizeMid = 0.2, size2 = 0.0, alpha = 0.0, spin = 0 },
			-- искрящееся кольцо у подножия: алмазная пыль по ободу
			{ name = "Dust", zone = "ring", tex = "spark", color = C(180, 220, 255), bright = 1.6,
				rate = 10, life = 1.6, speed = 0.02, up = 0.01, spread = 20,
				size = 0.05, size2 = 0.01, alpha = 0.0, spin = 90 },
		},
		pool = { color = C(100, 175, 255), glow = 0.5 },
	},
	plasma = {
		fx = {
			{ name = "Flames", tex = "flame", color = C(240, 110, 255), color2 = C(130, 40, 240), bright = 1.6,
				rate = 20, life = 1.0, speed = 0.07, up = 0.09, spread = 15,
				size = 0.26, size2 = 0.1, alpha = 0.0, alpha2 = 0.3, spin = 0 },
			{ name = "Arcs", tex = "spark", color = C(255, 180, 255), bright = 2.4,
				rate = 18, life = 0.45, speed = 0.3, drag = 8, spread = 60,
				size = 0.05, size2 = 0.0, alpha = 0.0, spin = 400 },
			-- шары плазмы: всплывают из кроны, пульсируя размером
			{ name = "Orbs", tex = "orb", color = C(255, 140, 255), color2 = C(170, 70, 255), bright = 2.2,
				rate = 3, life = 2.6, speed = 0.03, up = 0.02, drag = 0.4, spread = 30,
				size = 0.05, sizeMid = 0.13, size2 = 0.04, alpha = 0.0, alpha2 = 0.1, spin = 30 },
		},
		pool = { color = C(210, 90, 255) },
		outline = { color = C(230, 110, 255), alpha = 0.35 },
		light = { color = C(226, 86, 226), range = 16, brightness = 0.9 },
	},
	molten = {
		fx = {
			{ name = "Embers", tex = "core", color = C(255, 200, 80), color2 = C(255, 60, 10), bright = 1.8,
				rate = 20, life = 2.2, speed = 0.06, up = 0.12, drag = 0.8, spread = 35,
				size = 0.08, size2 = 0.02, alpha = 0.0, alpha2 = 0.2, spin = 200 },
			{ name = "Smoke", zone = "top", tex = "puff", color = C(46, 38, 36), color2 = C(20, 18, 18), glow = 0, lit = 0,
				rate = 5, life = 3.4, speed = 0.06, up = 0.05, spread = 25,
				size = 0.18, size2 = 0.36, alpha = 0.25, alpha2 = 0.4, spin = 14 },
			-- серый пепел: сыплется сверху, медленно, кружась
			{ name = "Ash", zone = "top", down = true, tex = "puff", color = C(118, 110, 106), color2 = C(70, 66, 64), glow = 0, lit = 0,
				rate = 18, life = 3.6, speed = 0.015, up = -0.008, drag = 0.6, spread = 40,
				size = 0.05, size2 = 0.03, alpha = 0.0, alpha2 = 0.2, spin = 120 },
			-- капли лавы: срываются с кроны и падают, горя
			{ name = "Drips", tex = "core", color = C(255, 170, 40), color2 = C(220, 40, 10), bright = 2.0,
				rate = 4, life = 1.3, speed = 0.01, up = -0.16, spread = 10,
				size = 0.045, size2 = 0.02, alpha = 0.0, alpha2 = 0.1, spin = 0 },
			-- жар: волны горячего воздуха из лужи вверх
			{ name = "Heat", zone = "base", tex = "puff", color = C(255, 150, 60), glow = 0.9,
				rate = 3, life = 2.2, speed = 0.03, up = 0.02, spread = 15,
				size = 0.12, size2 = 0.3, alpha = 0.6, alpha2 = 0.75, spin = 10 },
		},
		pool = { color = C(255, 110, 20), glow = 0.7 },
		outline = { color = C(255, 130, 40), alpha = 0.25 },
		light = { color = C(255, 120, 30), range = 18, brightness = 1.1 },
	},
	radioactive = {
		fx = {
			-- мигающие зелёные звёзды: вспыхнула — погасла, по всей кроне
			{ name = "Stars", tex = "spark", color = C(140, 255, 70), color2 = C(210, 255, 120), bright = 2.6,
				rate = 24, life = 0.7, speed = 0.0, size = 0.0, sizeMid = 0.12, size2 = 0.0, alpha = 0.0, spin = 60 },
			{ name = "Spores", tex = "orb", color = C(150, 240, 50), bright = 1.1,
				rate = 12, life = 4.5, speed = 0.02, up = 0.005, drag = 0.4, spread = 90,
				size = 0.045, size2 = 0.045, alpha = 0.0, alpha2 = 0.1, spin = 10 },
			{ name = "Fog", tex = "puff", color = C(110, 230, 60), glow = 0.5,
				rate = 4, life = 4.2, speed = 0.015, spread = 40,
				size = 0.24, size2 = 0.42, alpha = 0.6, alpha2 = 0.7, spin = 8 },
			-- пульс радиации: шар из сердцевины кроны расходится и тает
			{ name = "Pulse", zone = "core", tex = "orb", color = C(150, 255, 80), glow = 0.8,
				rate = 0.6, life = 1.5, speed = 0.0, size = 0.15, size2 = 1.1, alpha = 0.5, alpha2 = 0.7, spin = 0 },
			-- кольцо у подножия: зелёные искры по ободу
			{ name = "Rim", zone = "ring", tex = "spark", color = C(170, 255, 90), bright = 1.8,
				rate = 9, life = 1.8, speed = 0.02, up = 0.015, spread = 15,
				size = 0.05, size2 = 0.01, alpha = 0.0, spin = 60 },
		},
		pool = { color = C(150, 245, 60) },
		outline = { color = C(170, 255, 90), alpha = 0.15 },
		light = { color = C(150, 240, 70), range = 20, brightness = 1.2 },
	},
	shadow = {
		fx = {
			-- дым ВТЯГИВАЕТСЯ в крону: единственная мутация, где всё летит внутрь
			{ name = "Vortex", tex = "puff", color = C(30, 14, 46), color2 = C(6, 2, 12), glow = 0, lit = 0, inward = true,
				rate = 10, life = 2.4, speed = 0.06, drag = 0.3, spread = 20,
				size = 0.2, size2 = 0.06, alpha = 0.25, alpha2 = 0.4, spin = 90 },
			-- чёрное пламя: языки тёмно-фиолетового огня
			{ name = "Fire", tex = "flame", color = C(90, 30, 150), color2 = C(20, 5, 40), glow = 0.6, bright = 1.4,
				rate = 14, life = 1.1, speed = 0.06, up = 0.08, spread = 15,
				size = 0.24, size2 = 0.08, alpha = 0.05, alpha2 = 0.3, spin = 0 },
			-- дым столбом над кроной
			{ name = "Smoke", zone = "top", tex = "puff", color = C(22, 10, 34), color2 = C(4, 2, 8), glow = 0, lit = 0,
				rate = 6, life = 3.2, speed = 0.04, up = 0.02, spread = 25,
				size = 0.18, size2 = 0.36, alpha = 0.3, alpha2 = 0.45, spin = 12 },
			{ name = "Wisps", tex = "spark", color = C(160, 90, 255), bright = 1.8,
				rate = 6, life = 2.6, speed = 0.04, drag = 0.6, spread = 45,
				size = 0.08, size2 = 0.02, alpha = 0.0, alpha2 = 0.3, spin = 40 },
			-- звёзды, падающие с неба
			{ name = "Rain", zone = "sky", down = true, tex = "spark", color = C(190, 120, 255), color2 = C(120, 60, 255), bright = 2.0,
				rate = 10, life = 3.0, speed = 0.05, up = -0.02, spread = 20,
				size = 0.06, size2 = 0.02, alpha = 0.0, alpha2 = 0.2, spin = 120 },
			-- искры бездны по ободу лужи, вверх
			{ name = "Rim", zone = "ring", tex = "spark", color = C(150, 80, 255), bright = 2.0,
				rate = 12, life = 2.0, speed = 0.03, up = 0.02, spread = 15,
				size = 0.06, size2 = 0.01, alpha = 0.0, spin = 80 },
		},
		pool = { color = C(70, 20, 120), glow = 0.3, alpha = 0.3 },
		-- столб фиолетового света в небо — то, что видно с другого конца базы
		pillar = { color = C(140, 60, 255), height = 1.4, width = 0.14 },
		outline = { color = C(170, 90, 255), alpha = 0.0 },
		light = { color = C(140, 60, 255), range = 24, brightness = 1.4 },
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
-- код меряет модель по габариту ПОСЛЕ `apply`, и выступ сдвинул бы посадку
-- (первая версия ставила над кроной коробку «неба», и коробка яблони
-- выросла с 57 до 83 — дерево село бы на полвысоты над грядкой). Всё,
-- что выше макушки — небо и столб, — сидит на `Attachment` кроны:
-- аттачменты в габарит не входят.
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
	pe.EmissionDirection = spec.down and Enum.NormalId.Bottom or Enum.NormalId.Top
	pe.Acceleration = Vector3.new(0, (spec.up or 0) * S, 0)
	pe.Drag = spec.drag or 0
	pe.Shape = spec.shape or SPHERE
	pe.ShapeStyle = spec.style or SURFACE
	pe.ShapeInOut = spec.inward and Enum.ParticleEmitterShapeInOut.Inward or Enum.ParticleEmitterShapeInOut.Outward
	if spec.sizeMid then
		pe.Size = seq(spec.size * S, spec.sizeMid * S, spec.size2 * S)
	else
		pe.Size = seq(spec.size * S, spec.size2 * S)
	end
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

-- Столб света из кроны в небо: тот же приём, что маяк норы, только в цвет
-- мутации. Beam, а не цилиндр: лента всегда к камере, с градиентом
-- прозрачности к вершине. Оба аттачмента на детали кроны, мачты нет:
-- деталь над макушкой раздула бы габарит. `ScaleTo` масштабирует
-- и аттачменты, и ширину.
local function pillar(mast, spec, S)
	local H, Wd = S * spec.height, S * spec.width
	local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(0, 0, 0); a0.Parent = mast
	local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(0, H, 0); a1.Parent = mast
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Color = ColorSequence.new(spec.color)
	beam.Width0, beam.Width1 = Wd, Wd * 0.5
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	-- на светлом небе светящаяся лента выбеливается: держать её
	-- полупрозрачной и в глубоком цвете, иначе столб читается белым
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.4, 0.65), NumberSequenceKeypoint.new(1, 1),
	})
	beam.Parent = mast
	local core = Instance.new("Beam")
	core.Attachment0, core.Attachment1 = a0, a1
	core.Color = ColorSequence.new(spec.color:Lerp(Color3.new(1, 1, 1), 0.15))
	core.Width0, core.Width1 = Wd * 0.35, Wd * 0.12
	core.FaceCamera = true
	core.LightEmission = 1
	core.LightInfluence = 0
	core.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 1),
	})
	core.Parent = mast
end

-- opts.lights — можно ли ставить лампу, контур и столб (на грядке да,
-- в руках нет); opts.particles = false — без эффектов вовсе; opts.rate —
-- множитель частоты (колоссальное дерево втрое выше, искр ему нужно
-- больше); opts.locked — частицы едут вместе с моделью (ноша в руках);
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
	local top = bottom + size.Y
	local cx, cz = cf.Position.X, cf.Position.Z

	-- Зоны строятся лениво: у золота нет ни неба, ни сердцевины, и лишних
	-- деталей в модели быть не должно. Крона — верхние две трети коробки
	-- во всю её ширину: эмиттеры сидят на поверхности вписанного
	-- эллипсоида, то есть по самому краю листвы, и частицы выходят из неё
	-- наружу, а не рождаются внутри, где их не видно.
	local zones = {}
	local crownH = size.Y * 0.62
	local function zone(name)
		if zones[name] then return zones[name] end
		local p
		if name == "crown" then
			p = box(model, "MutationFX", CFrame.new(cx, top - crownH / 2, cz), Vector3.new(size.X, crownH, size.Z))
		elseif name == "top" then
			p = box(model, "MutationTop", CFrame.new(cx, top - size.Y * 0.06, cz), Vector3.new(size.X * 0.7, size.Y * 0.1, size.Z * 0.7))
		elseif name == "core" then
			p = box(model, "MutationCore", CFrame.new(cx, top - crownH / 2, cz), Vector3.new(0.5, 0.5, 0.5))
		elseif name == "sky" then
			-- точка высоко над кроной на аттачменте: коробки не прибавляет,
			-- частицы летят вниз конусом (spread) и накрывают крону
			p = Instance.new("Attachment")
			p.Name = "MutationSky"
			p.Position = Vector3.new(0, crownH / 2 + S * 0.45, 0)
			p.Parent = zone("crown")
		elseif name == "base" or name == "ring" then
			local d = math.max(size.X, size.Z) * 0.9
			-- лужа у отметки земли модели, не у низа коробки: насыпь тонет
			-- в грядку (GroundY), и лужа на низе коробки ушла бы под землю
			local ground = model:GetAttribute("GroundY") or bottom
			p = box(model, "MutationPool", CFrame.new(cx, ground + 0.3, cz), Vector3.new(d, 0.6, d))
			zones.base, zones.ring = p, p
		end
		zones[name] = p
		return p
	end

	for _, spec in ipairs(look.fx) do
		local z = spec.zone or "crown"
		local s = spec
		if z == "ring" then
			-- обод диска: та же деталь, что лужа, но эмиттер по её поверхности
			s = table.clone(spec); s.shape, s.style = DISC, SURFACE
		elseif z == "top" or z == "core" then
			s = table.clone(spec); s.shape, s.style = BOX, VOLUME
		elseif z == "sky" then
			-- с аттачмента форма не нужна: точка, конус вниз пошире
			s = table.clone(spec); s.shape, s.style = BOX, VOLUME; s.spread = math.max(spec.spread or 0, 45)
		elseif z == "base" then
			s = table.clone(spec); s.shape, s.style = DISC, VOLUME
		end
		emit(zone(z), s, S, k, locked)
	end

	if look.pool and opts.pool ~= false then
		pool(zone("base"), look.pool, S, k, locked)
	end

	-- Лампа, контур и столб — только на грядке (opts.lights): в руках это
	-- картинка у руки, а Highlight-ов у Roblox не больше тридцати одного
	-- на экран, и уходят они редким четырём мутациям (≈ 6 % грядок).
	if opts.lights then
		if look.light then
			-- `ScaleTo` дальность лампы НЕ масштабирует (проверено: размер
			-- и скорость частиц — да, Range — нет), поэтому она растёт
			-- вместе с множителем частоты: он и есть высота дерева в базовых.
			local l = Instance.new("PointLight")
			l.Color, l.Brightness, l.Shadows = look.light.color, look.light.brightness, false
			l.Range = look.light.range * math.clamp(k, 1, 3)
			l.Parent = zone("crown")
		end
		if look.outline then
			-- Контур по силуэту дерева: обводка, не заливка — раскрас цел.
			-- Невидимые коробки зон Highlight не обводит (проверено).
			local h = Instance.new("Highlight")
			h.Name = "MutationOutline"
			h.FillTransparency = 1
			h.OutlineColor = look.outline.color
			h.OutlineTransparency = look.outline.alpha
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Parent = model
		end
		if look.pillar then
			pillar(zone("crown"), look.pillar, S)
		end
	end
	return model
end

return Mutate
