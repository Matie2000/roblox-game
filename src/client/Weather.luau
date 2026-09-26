--!nonstrict
-- ПОГОДА СОБЫТИЙ — у себя на клиенте (17 сентября 2026). Событие должно
-- быть видно из любой точки карты без единого чипа: золотой свет, дождь,
-- лиловый шторм с молниями, ночь со звёздами. Всё читается из атрибутов
-- EventState (EventCatalog), меняется по GetAttributeChangedSignal —
-- сервер ничего не шлёт.
--
-- Что трогается и как возвращается: СВОЙ ColorCorrectionEffect «EventTint»
-- в Lighting (чужие пресеты — Bloom, Grade, Atmosphere — не трогаются,
-- у них есть хозяин в месте), твин за секунду в пресет и обратно
-- в ноль; частицы — один ParticleEmitter на аттачменте, который каждый
-- кадр ставится над камерой (Terrain — самый дешёвый носитель); молнии
-- шторма — короткая вспышка яркости того же эффекта и раскат
-- (gear_thunder, плоский, тихий). В LITE (Options «lite») — без частиц
-- и вспышек: телефон. Тон экрана снят вовсе (TINT_ENABLED ниже).
--
-- Частицы из паков владельца (18 сентября 2026): золотой час — четырёх-
-- лучевые «твинклы» с сжатием (читаются крупнее звёзд), ночь — пяти-
-- лучевые звёзды с мерцанием, шторм — при каждой вспышке cel-молния
-- в 24 студа встаёт над камерой (FacingCameraWorldUp) и бьёт голубой
-- разряд, турбо — чёрточки скорости, метеор — крупинки-угли, вытянутые
-- по скорости. У пресета может быть несколько слоёв (particles — список).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Audio = require(ReplicatedStorage.Shared.Audio)
local EventCatalog = require(ReplicatedStorage.Shared.EventCatalog)
local ClientOptions = require(script.Parent.Options)

local Weather = {}

local TEX = {
	star = "rbxasset://textures/particles/sparkles_main.dds",
	dot = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	ember = "rbxasset://textures/particles/explosion01_core_main.dds",
	-- из паков владельца (те же id, что в FX.TEX)
	twinkle = "rbxassetid://10598374841",    -- четырёхлучевая звезда, мигает Squash-ом
	star5 = "rbxassetid://1851669703",       -- пятилучевая звезда
	boltTall = "rbxassetid://13771290435",   -- cel-столб молнии 4×4
	bolt = "rbxassetid://16664675233",       -- cel-разряд 4×4
	traces = "rbxassetid://8099322194",      -- чёрточки скорости
	speck = "rbxassetid://8068783649",       -- крупинка-искра
	snowflake = "rbxassetid://14197923174",  -- снежинка
}

-- Пресеты: tint — цвет и яркость ColorCorrection; particles — что сыплется
-- вокруг камеры (rate/размер/скорость/текстура/цвет/направление; список —
-- несколько слоёв; fb — флипбук 4×4 в петле, squash — мигание сжатием,
-- rotSpeed — вращение, bright — HDR-яркость, glow — LightEmission);
-- lightning — вспышки раз в столько секунд, bolt — при вспышке встаёт
-- cel-молния над камерой.
local PRESETS = {
	golden = {
		tint = { color = Color3.fromRGB(255, 232, 180), brightness = 0.05, saturation = 0.12 },
		particles = {
			{ tex = "star", color = Color3.fromRGB(255, 214, 90), rate = 8, size = { 0.5, 1.1 },
				speed = { 1, 3 }, life = { 3, 5 }, dir = Enum.NormalId.Top, spread = 60, height = 6 },
			{ tex = "twinkle", color = Color3.fromRGB(255, 236, 160), rate = 5, size = { 1.2, 2.2 },
				speed = { 0.3, 1 }, life = { 0.5, 0.8 }, dir = Enum.NormalId.Top, spread = 80, height = 5,
				squash = { -0.8, 0.7, -0.8 }, bright = 1.6, transparency = 0.15 },
		},
	},
	rain = {
		tint = { color = Color3.fromRGB(196, 210, 234), brightness = -0.06, saturation = -0.05 },
		particles = { tex = "dot", color = Color3.fromRGB(190, 215, 255), rate = 70, size = { 0.16, 0.24 },
			speed = { 55, 70 }, life = { 0.9, 1.2 }, dir = Enum.NormalId.Bottom, spread = 4, height = 44, squash = 6, transparency = 0.45 },
	},
	storm = {
		tint = { color = Color3.fromRGB(210, 178, 240), brightness = -0.05, contrast = 0.08, saturation = -0.05 },
		particles = {
			{ tex = "dot", color = Color3.fromRGB(214, 170, 255), rate = 40, size = { 0.16, 0.24 },
				speed = { 50, 65 }, life = { 0.9, 1.2 }, dir = Enum.NormalId.Bottom, spread = 8, height = 44, squash = 5, transparency = 0.5 },
			-- редкие лиловые разряды в воздухе — шторм мутаций трещит
			{ tex = "bolt", fb = 4, color = Color3.fromRGB(230, 170, 255), rate = 1.2, size = { 3, 4.5 },
				speed = { 0.5, 2 }, life = { 0.4, 0.6 }, dir = Enum.NormalId.Top, spread = 90, height = 12, bright = 2, transparency = 0.1 },
		},
		lightning = { 7, 14 },
		-- cel-столб молнии над камерой при каждой вспышке
		bolt = { tex = "boltTall", color = Color3.fromRGB(200, 160, 255), size = 26, height = 26 },
	},
	dust = {
		tint = { color = Color3.fromRGB(255, 226, 184), brightness = 0.02, saturation = 0.05 },
		particles = { tex = "smoke", color = Color3.fromRGB(226, 196, 140), rate = 6, size = { 3, 6 },
			speed = { 1, 2 }, life = { 5, 8 }, dir = Enum.NormalId.Right, spread = 40, height = 4, transparency = 0.85 },
	},
	night = {
		tint = { color = Color3.fromRGB(160, 178, 240), brightness = -0.14, saturation = -0.08 },
		particles = {
			{ tex = "star5", color = Color3.fromRGB(240, 236, 200), rate = 5, size = { 0.8, 1.6 },
				speed = { 0.2, 0.8 }, life = { 4, 7 }, dir = Enum.NormalId.Top, spread = 80, height = 30, rotSpeed = 15 },
			-- мерцающие звёзды высоко над головой: «счастливые звёзды» — твинкл
			-- со сжатием (флипбук 8733226116 — пиксельный крест, снят)
			{ tex = "twinkle", color = Color3.fromRGB(255, 240, 180), rate = 4, size = { 1.4, 2.0 },
				speed = { 0.1, 0.4 }, life = { 1.2, 1.8 }, dir = Enum.NormalId.Top, spread = 90, height = 34, bright = 1.6, transparency = 0.1,
				squash = { -0.8, 0.7, -0.8 } },
		},
	},
	turbo = {
		tint = { color = Color3.fromRGB(206, 250, 244), brightness = 0.03, saturation = 0.08 },
		particles = {
			{ tex = "star", color = Color3.fromRGB(120, 240, 220), rate = 6, size = { 0.4, 0.9 },
				speed = { 14, 22 }, life = { 1.2, 1.8 }, dir = Enum.NormalId.Left, spread = 12, height = 5 },
			-- чёрточки скорости мимо камеры
			{ tex = "traces", color = Color3.fromRGB(160, 255, 235), rate = 10, size = { 2, 4 },
				speed = { 40, 60 }, life = { 0.5, 0.8 }, dir = Enum.NormalId.Left, spread = 10, height = 4, squash = 0.4, rotation = -90, glow = 1 },
		},
	},
	meteor = {
		tint = { color = Color3.fromRGB(255, 214, 190), brightness = 0.02, saturation = 0.06 },
		particles = {
			{ tex = "ember", color = Color3.fromRGB(255, 150, 70), rate = 6, size = { 0.5, 1.0 },
				speed = { 8, 14 }, life = { 1.5, 2.5 }, dir = Enum.NormalId.Bottom, spread = 30, height = 40 },
			-- крупинки-угли, вытянутые по скорости, крутятся на лету
			{ tex = "speck", color = Color3.fromRGB(255, 90, 30), rate = 12, size = { 0.5, 0.9 },
				speed = { 14, 26 }, life = { 1.2, 2.2 }, dir = Enum.NormalId.Bottom, spread = 25, height = 44, squash = 2, rotSpeed = 700, glow = 1, bright = 2 },
		},
	},
}

local tint: ColorCorrectionEffect? = nil
local emitters: { ParticleEmitter } = {}
local boltEmitter: ParticleEmitter? = nil
local anchor: Attachment? = nil
local currentSky: string? = nil
local lightningThread: thread? = nil
local followConn: RBXScriptConnection? = nil

local function getTint(): ColorCorrectionEffect
	if tint and tint.Parent then return tint end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "EventTint"
	cc.TintColor = Color3.new(1, 1, 1)
	cc.Brightness, cc.Contrast, cc.Saturation = 0, 0, 0
	cc.Parent = Lighting
	tint = cc
	return cc
end

-- ТОНА ЭКРАНА БОЛЬШЕ НЕТ (20 сентября 2026; владелец: «когда какой-то
-- ивент в игре, экран становится жёлтым — надо убрать такое»): золотой
-- час красил весь экран в жёлтый, шторм — в лиловый, и это читалось
-- поломкой, а не погодой. Пресеты `tint` оставлены как запись замысла,
-- но в экран не идут: эффект EventTint держится на нуле — он всё ещё
-- нужен молниям шторма (вспышка яркости), поэтому не удаляется. Событие
-- теперь видно по частицам, молниям, чипу и объявлению.
local TINT_ENABLED = false

local function tweenTint(to, seconds: number)
	local cc = getTint()
	if not TINT_ENABLED then to = {} end
	TweenService:Create(cc, TweenInfo.new(seconds, Enum.EasingStyle.Sine), {
		TintColor = to.color or Color3.new(1, 1, 1),
		Brightness = to.brightness or 0,
		Contrast = to.contrast or 0,
		Saturation = to.saturation or 0,
	}):Play()
end

-- Эмиттеры гаснут сразу, якорь живёт ещё три секунды: летящие капли
-- дотекают, а не пропадают кадром.
local function stopParticles()
	if followConn then followConn:Disconnect(); followConn = nil end
	for _, pe in ipairs(emitters) do
		pe.Enabled = false
	end
	emitters = {}
	boltEmitter = nil
	local a = anchor
	if a then task.delay(3, function() a:Destroy() end) end
	anchor = nil
end

local function seq3(a, b, c): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.5, b), NumberSequenceKeypoint.new(1, c) })
end

-- Один слой погоды на своём аттачменте-спутнике якоря: у каждого слоя
-- своя высота над камерой, а якорь один (его и таскают за камерой).
local function layer(root: Attachment, spec): ParticleEmitter
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(0, spec.height or 10, 0)
	a.Parent = root
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = TEX[spec.tex] or TEX.star
	pe.Color = ColorSequence.new(spec.color)
	pe.LightEmission = spec.glow or (spec.tex == "smoke" and 0.1 or 0.8)
	pe.LightInfluence = 0.2
	pe.Brightness = spec.bright or 1
	pe.Rate = spec.rate
	pe.Lifetime = NumberRange.new(spec.life[1], spec.life[2])
	pe.Speed = NumberRange.new(spec.speed[1], spec.speed[2])
	pe.SpreadAngle = Vector2.new(spec.spread, spec.spread)
	pe.EmissionDirection = spec.dir
	pe.Rotation = spec.rotation and NumberRange.new(spec.rotation, spec.rotation) or NumberRange.new(0, 360)
	pe.RotSpeed = spec.rotSpeed and NumberRange.new(-spec.rotSpeed, spec.rotSpeed) or NumberRange.new(-20, 20)
	pe.Size = seq3(spec.size[1], spec.size[2], spec.size[1] * 0.6)
	local t0 = spec.transparency or 0.25
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, t0),
		NumberSequenceKeypoint.new(0.8, t0), NumberSequenceKeypoint.new(1, 1),
	})
	if typeof(spec.squash) == "table" then
		-- мигание сжатием: широкая → высокая → широкая, звезда «твинкает»
		pe.Squash = seq3(spec.squash[1], spec.squash[2], spec.squash[3])
	elseif spec.squash then
		pe.Squash = NumberSequence.new(spec.squash)
		pe.Orientation = Enum.ParticleOrientation.VelocityParallel
	end
	if spec.fb then
		pe.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		pe.FlipbookMode = spec.fbRate and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot
		pe.FlipbookFramerate = NumberRange.new(spec.fbRate or 16, spec.fbRate or 16)
	end
	pe.Parent = a
	return pe
end

local function startParticles(specs, bolt)
	stopParticles()
	local a = Instance.new("Attachment")
	a.Name = "EventWeather"
	a.Parent = workspace.Terrain
	anchor = a
	if specs.tex then
		specs = { specs }
	end
	local wide = false
	for _, spec in ipairs(specs) do
		table.insert(emitters, layer(a, spec))
		if spec.dir == Enum.NormalId.Bottom then
			wide = true
		end
	end
	if bolt then
		-- столб молнии: Rate 0, Emit(1) на вспышке (клиент — Emit законен);
		-- стоймя к камере, центр на своей высоте, низ у горизонта камеры
		local b = layer(a, { tex = bolt.tex, color = bolt.color, rate = 0, size = { bolt.size, bolt.size },
			speed = { 0, 0 }, life = { 0.5, 0.5 }, dir = Enum.NormalId.Top, spread = 0, height = bolt.height, fb = 4, bright = 2.5, transparency = 0, glow = 1 })
		b.Size = NumberSequence.new(bolt.size)
		b.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
		b.Rotation = NumberRange.new(0, 0)
		b.RotSpeed = NumberRange.new(0, 0)
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0),
			NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) })
		boltEmitter = b
	end
	-- У аттачмента нет объёма: «коробку» вокруг камеры даёт случайный сдвиг
	-- точки каждый кадр (один CFrame в кадр — копейки), дождь — шире.
	local rng = Random.new()
	local spreadXZ = wide and 34 or 14
	followConn = RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if cam and a.Parent then
			a.WorldCFrame = CFrame.new(cam.CFrame.Position
				+ Vector3.new(rng:NextNumber(-spreadXZ, spreadXZ), 0, rng:NextNumber(-spreadXZ, spreadXZ)))
		end
	end)
end

local function stopLightning()
	if lightningThread then pcall(task.cancel, lightningThread); lightningThread = nil end
end

local function startLightning(gap)
	stopLightning()
	lightningThread = task.spawn(function()
		local rng = Random.new()
		while true do
			task.wait(rng:NextNumber(gap[1], gap[2]))
			local cc = getTint()
			local was = cc.Brightness
			-- молния стоймя где-то в стороне от камеры, одна на вспышку
			local b = boltEmitter
			if b and b.Parent then
				b:Emit(1)
			end
			cc.Brightness = was + 0.35
			task.wait(0.06)
			cc.Brightness = was + 0.12
			task.wait(0.05)
			cc.Brightness = was
			Audio.play("gear_thunder", { volume = 0.5 })
		end
	end)
end

local currentLite: boolean? = nil
local function apply(sky: string?)
	local lite = ClientOptions.get("lite") == true
	if sky == currentSky and lite == currentLite then return end
	currentSky, currentLite = sky, lite
	local preset = sky and PRESETS[sky] or nil
	if preset then
		tweenTint(preset.tint, 1.0)
		if not lite and preset.particles then startParticles(preset.particles, preset.bolt) else stopParticles() end
		if not lite and preset.lightning then startLightning(preset.lightning) else stopLightning() end
	else
		tweenTint({}, 1.2)
		stopParticles()
		stopLightning()
	end
end

local function refresh()
	local e = EventCatalog.active()
	apply(e and e.sky or nil)
end

function Weather.start()
	local function watch(f: Instance)
		f:GetAttributeChangedSignal("Id"):Connect(refresh)
		f:GetAttributeChangedSignal("Until"):Connect(refresh)
	end
	local f = ReplicatedStorage:FindFirstChild(EventCatalog.FOLDER)
	if f then watch(f) else
		ReplicatedStorage.ChildAdded:Connect(function(c)
			if c.Name == EventCatalog.FOLDER then watch(c); refresh() end
		end)
	end
	-- срок кончается без смены атрибута: проверять раз в секунду
	task.spawn(function()
		while true do
			task.wait(1)
			pcall(refresh)
		end
	end)
	refresh()
end

return Weather
