--!nonstrict
-- ПОГОДА ЛОКАЦИИ — у себя на клиенте (22 сентября 2026; владелец: «нужен
-- эффект жизни на карте: стоишь на месте, смотришь вокруг — всё движется;
-- где-то снег сверху падает, в океане дождь идёт, в сакуре листики
-- падают; чтобы было видно, но не мешало зрению — просто дополнение»).
--
-- Устроено как погода событий (`Weather.luau`), только повод другой:
-- не атрибут события, а ГДЕ СТОИТ ИГРОК. Зона берётся по Z из
-- `Config.zones`, ближе порога — база. У каждой темы свой набор слоёв,
-- каждый слой — ParticleEmitter на аттачменте над камерой; якорь один,
-- его таскает за камерой один CFrame в кадр. Сервер об этом не знает
-- и ничего не шлёт: то, что видно только тебе, живёт у тебя.
--
-- Три правила, из которых выведены все числа:
--   • НЕ МЕШАТЬ ЗРЕНИЮ. Дождь локации вдвое реже дождя события (34 против
--     70), у всего прозрачность от 0.35, крупное (облака, туман) —
--     прозрачнее 0.8. Ничего не родится в двух студах перед лицом:
--     слои живут на высоте 6…44 над камерой и разлетаются в стороны.
--   • СОБЫТИЕ ГЛАВНЕЕ. Пока идёт событие со своей погодой (дождь,
--     шторм, золотой час), погода локации молчит: два дождя разом —
--     это уже не сигнал, а каша.
--   • LITE — ТЕЛЕФОН. В lite остаётся ОДИН первый слой темы и вдвое
--     меньшая частота: движение на экране есть, кадр не просаживается.
--
-- Смена локации на бегу: старые эмиттеры гаснут сразу, якорь живёт ещё
-- три секунды (летящее дотекает, а не пропадает кадром) — как у Weather.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local EventCatalog = require(ReplicatedStorage.Shared.EventCatalog)
local ClientOptions = require(script.Parent.Parent.Options)

local Zone = {}

local TEX = {
	star = "rbxasset://textures/particles/sparkles_main.dds",
	dot = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	ember = "rbxasset://textures/particles/explosion01_core_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	leaf = "rbxassetid://6602421253",         -- лист (он же лепесток в розовом)
	feather = "rbxassetid://13326678344",     -- перо
	twinkle = "rbxassetid://10598374841",     -- четырёхлучевая звезда, мигает Squash-ом
	star5 = "rbxassetid://1851669703",        -- пятилучевая звезда
	star4 = "rbxassetid://15268038689",
	snowflake = "rbxassetid://14197923174",   -- снежинка попроще
	snowflake2 = "rbxassetid://12389944487",  -- резная снежинка
	traces = "rbxassetid://8099322194",       -- чёрточки разлёта
	speck = "rbxassetid://8068783649",        -- крупинка-искра
	residue = "rbxassetid://4509687978",      -- мягкая точка
	cloudSoft = "rbxassetid://15271738362",   -- мягкое облако
	bubble = "rbxassetid://6201773939",
	puffWhite = "rbxassetid://15268194490",  -- мягкий белый пшик (брызги дождя)
}

-- Слой: tex/цвет/частота/размер/скорость/жизнь/направление/разброс/высота
-- над камерой (+ squash — вытянуть по скорости, rotSpeed, glow, bright,
-- transparency, fb — флипбук 4×4).
local PRESETS = {
	-- БАЗА: тёплая пыльца над огородами и лепестки с деревьев
	base = {
		{ tex = "star", color = Color3.fromRGB(255, 240, 170), rate = 16, size = { 0.7, 1.6 },
			speed = { 0.6, 2 }, life = { 4, 7 }, dir = Enum.NormalId.Top, spread = 70, height = 7, transparency = 0.25 },
		{ tex = "leaf", color = Color3.fromRGB(180, 236, 150), rate = 7, size = { 1.6, 2.6 },
			speed = { 1.5, 3 }, life = { 4, 6 }, dir = Enum.NormalId.Bottom, spread = 60, height = 22,
			rotSpeed = 90, transparency = 0.1 },
	},
	-- ЛУГ: пух одуванчиков вверх, пыльца и семена по ветру
	meadow = {
		{ tex = "dot", color = Color3.fromRGB(255, 255, 240), rate = 20, size = { 1.0, 2.0 },
			speed = { 1, 2.6 }, life = { 5, 8 }, dir = Enum.NormalId.Top, spread = 80, height = 6, transparency = 0.2 },
		{ tex = "star", color = Color3.fromRGB(255, 232, 130), rate = 12, size = { 0.6, 1.3 },
			speed = { 0.8, 2 }, life = { 4, 6 }, dir = Enum.NormalId.Top, spread = 70, height = 10, transparency = 0.25 },
		{ tex = "leaf", color = Color3.fromRGB(150, 230, 120), rate = 5, size = { 1.2, 2.0 },
			speed = { 6, 11 }, life = { 2.5, 4 }, dir = Enum.NormalId.Left, spread = 30, height = 5,
			rotSpeed = 160, transparency = 0.15 },
	},
	-- ПУСТЫНЯ: песчаная позёмка, пыльная дымка и вихри
	tropics = {
		{ tex = "traces", color = Color3.fromRGB(246, 222, 166), rate = 26, size = { 3.0, 6.0 },
			speed = { 22, 36 }, life = { 1.6, 2.6 }, dir = Enum.NormalId.Left, spread = 12, height = 5,
			squash = 0.5, rotation = -90, transparency = 0.35 },
		{ tex = "smoke", color = Color3.fromRGB(238, 214, 168), rate = 6, size = { 10, 20 },
			speed = { 3, 6 }, life = { 5, 8 }, dir = Enum.NormalId.Left, spread = 30, height = 4, transparency = 0.78 },
		{ tex = "speck", color = Color3.fromRGB(255, 236, 190), rate = 14, size = { 0.5, 1.1 },
			speed = { 10, 18 }, life = { 2, 3.5 }, dir = Enum.NormalId.Left, spread = 45, height = 2, transparency = 0.3 },
	},
	-- ДЖУНГЛИ: крупные листья валятся, светляки роятся, влажная дымка
	jungle = {
		{ tex = "leaf", color = Color3.fromRGB(126, 214, 92), rate = 14, size = { 2.2, 3.6 },
			speed = { 2, 4 }, life = { 4, 6 }, dir = Enum.NormalId.Bottom, spread = 55, height = 26,
			rotSpeed = 110, transparency = 0.08 },
		{ tex = "residue", color = Color3.fromRGB(198, 255, 130), rate = 16, size = { 0.7, 1.4 },
			speed = { 0.6, 1.6 }, life = { 3, 5 }, dir = Enum.NormalId.Top, spread = 85, height = 8,
			glow = 1, bright = 2.2, transparency = 0.1 },
		{ tex = "smoke", color = Color3.fromRGB(190, 240, 200), rate = 3, size = { 12, 22 },
			speed = { 0.6, 1.6 }, life = { 6, 9 }, dir = Enum.NormalId.Top, spread = 60, height = 3, transparency = 0.86 },
	},
	-- ОКЕАН: ливень, брызги у ног и водяная пыль
	ocean = {
		{ tex = "dot", color = Color3.fromRGB(196, 222, 255), rate = 90, size = { 0.3, 0.45 },
			speed = { 52, 66 }, life = { 0.9, 1.2 }, dir = Enum.NormalId.Bottom, spread = 5, height = 44,
			squash = 7, transparency = 0.25 },
		{ tex = "puffWhite", color = Color3.fromRGB(226, 244, 255), rate = 26, size = { 0.8, 1.8 },
			speed = { 2, 5 }, life = { 0.5, 0.9 }, dir = Enum.NormalId.Top, spread = 80, height = -7, transparency = 0.45 },
		{ tex = "bubble", color = Color3.fromRGB(210, 244, 255), rate = 8, size = { 0.8, 1.6 },
			speed = { 1.5, 3.5 }, life = { 2.5, 4 }, dir = Enum.NormalId.Top, spread = 80, height = 3, transparency = 0.4 },
	},
	-- САКУРА: густой лепестковый снег, кружится и метёт по земле
	sakura = {
		{ tex = "leaf", color = Color3.fromRGB(255, 186, 216), rate = 34, size = { 1.6, 2.8 },
			speed = { 1.6, 3.4 }, life = { 5, 8 }, dir = Enum.NormalId.Bottom, spread = 60, height = 28,
			rotSpeed = 160, transparency = 0.05 },
		{ tex = "leaf", color = Color3.fromRGB(255, 226, 240), rate = 14, size = { 1.0, 2.0 },
			speed = { 8, 14 }, life = { 2, 3.5 }, dir = Enum.NormalId.Left, spread = 25, height = 3,
			rotSpeed = 220, transparency = 0.12 },
		{ tex = "star", color = Color3.fromRGB(255, 226, 240), rate = 8, size = { 0.5, 1.1 },
			speed = { 0.5, 1.5 }, life = { 4, 6 }, dir = Enum.NormalId.Top, spread = 80, height = 8, transparency = 0.3 },
	},
	-- ГРИБЫ: облака спор, светящаяся пыль и лёгкий туман
	mushroom = {
		{ tex = "dot", color = Color3.fromRGB(214, 168, 255), rate = 22, size = { 1.2, 2.6 },
			speed = { 0.8, 2.2 }, life = { 5, 8 }, dir = Enum.NormalId.Top, spread = 80, height = 5,
			glow = 1, bright = 1.8, transparency = 0.2 },
		{ tex = "residue", color = Color3.fromRGB(166, 255, 214), rate = 14, size = { 0.6, 1.3 },
			speed = { 0.4, 1.4 }, life = { 4, 7 }, dir = Enum.NormalId.Top, spread = 85, height = 12,
			glow = 1, bright = 2, transparency = 0.15 },
		{ tex = "smoke", color = Color3.fromRGB(196, 160, 236), rate = 3, size = { 12, 22 },
			speed = { 0.5, 1.4 }, life = { 6, 9 }, dir = Enum.NormalId.Top, spread = 60, height = 2, transparency = 0.85 },
	},
	-- ПЕЩЕРА: снег кристальной крошки, искры и морозная дымка
	crystal = {
		{ tex = "snowflake", color = Color3.fromRGB(216, 244, 255), rate = 34, size = { 1.0, 2.0 },
			speed = { 3.5, 7 }, life = { 4, 6 }, dir = Enum.NormalId.Bottom, spread = 25, height = 34,
			rotSpeed = 60, glow = 0.8, transparency = 0.1 },
		{ tex = "twinkle", color = Color3.fromRGB(180, 232, 255), rate = 8, size = { 1.6, 2.8 },
			speed = { 0.2, 0.8 }, life = { 1.0, 1.6 }, dir = Enum.NormalId.Top, spread = 85, height = 10,
			squash = { -0.8, 0.7, -0.8 }, bright = 2, transparency = 0.05 },
		{ tex = "smoke", color = Color3.fromRGB(180, 214, 244), rate = 3, size = { 12, 20 },
			speed = { 0.5, 1.2 }, life = { 6, 9 }, dir = Enum.NormalId.Top, spread = 60, height = 2, transparency = 0.86 },
	},
	-- ВУЛКАН: пепел валит, угли летят вверх, дым стелется
	volcano = {
		{ tex = "smoke", color = Color3.fromRGB(150, 138, 132), rate = 26, size = { 1.0, 2.2 },
			speed = { 3, 6 }, life = { 4, 6 }, dir = Enum.NormalId.Bottom, spread = 35, height = 32,
			rotSpeed = 40, glow = 0, transparency = 0.3 },
		{ tex = "ember", color = Color3.fromRGB(255, 142, 52), rate = 20, size = { 0.7, 1.5 },
			speed = { 4, 9 }, life = { 2.5, 4 }, dir = Enum.NormalId.Top, spread = 70, height = 3,
			glow = 1, bright = 2.5, transparency = 0.1 },
		{ tex = "smoke", color = Color3.fromRGB(96, 78, 74), rate = 4, size = { 14, 26 },
			speed = { 0.6, 1.6 }, life = { 6, 10 }, dir = Enum.NormalId.Top, spread = 50, height = 2, transparency = 0.82 },
		-- жар от земли и трассы искр (22 сентября 2026: «на локе с лавой
		-- пофикси эффекты, чтобы красивее и детальнее»)
		{ tex = "residue", color = Color3.fromRGB(255, 176, 96), rate = 7, size = { 8, 16 },
			speed = { 1.4, 3.2 }, life = { 2.4, 4 }, dir = Enum.NormalId.Top, spread = 40, height = 1,
			glow = 0.6, transparency = 0.86 },
		{ tex = "traces", color = Color3.fromRGB(255, 122, 40), rate = 5, size = { 2.6, 5 },
			speed = { 12, 22 }, life = { 1.2, 2.2 }, dir = Enum.NormalId.Top, spread = 55, height = 2,
			squash = 1.4, glow = 1, bright = 3, transparency = 0.08 },
		{ tex = "speck", color = Color3.fromRGB(120, 104, 100), rate = 6, size = { 2.2, 4.4 },
			speed = { 2, 4 }, life = { 5, 8 }, dir = Enum.NormalId.Bottom, spread = 45, height = 34,
			rotSpeed = 25, transparency = 0.25 },
	},
	-- КОСМОС: звёздная пыль, метеоры и медленные блики
	cosmos = {
		{ tex = "star5", color = Color3.fromRGB(226, 226, 255), rate = 14, size = { 0.9, 2.0 },
			speed = { 0.3, 1.2 }, life = { 5, 8 }, dir = Enum.NormalId.Top, spread = 85, height = 14,
			rotSpeed = 25, glow = 1, transparency = 0.12 },
		{ tex = "traces", color = Color3.fromRGB(180, 210, 255), rate = 4, size = { 4, 8 },
			speed = { 40, 60 }, life = { 1.0, 1.6 }, dir = Enum.NormalId.Bottom, spread = 16, height = 40,
			squash = 1.6, glow = 1, bright = 2.5, transparency = 0.1 },
		{ tex = "twinkle", color = Color3.fromRGB(200, 180, 255), rate = 6, size = { 1.4, 2.6 },
			speed = { 0.1, 0.5 }, life = { 1.2, 1.8 }, dir = Enum.NormalId.Top, spread = 85, height = 12,
			squash = { -0.8, 0.7, -0.8 }, bright = 2, transparency = 0.08 },
		-- туманность полосами и цветные искры: голая пыль читалась крапом
		{ tex = "cloudSoft", color = Color3.fromRGB(150, 96, 220), rate = 2, size = { 26, 44 },
			speed = { 0.4, 1.2 }, life = { 10, 16 }, dir = Enum.NormalId.Left, spread = 25, height = 20,
			rotSpeed = 6, glow = 0.35, transparency = 0.88 },
		{ tex = "cloudSoft", color = Color3.fromRGB(70, 190, 230), rate = 2, size = { 20, 34 },
			speed = { 0.4, 1.1 }, life = { 10, 16 }, dir = Enum.NormalId.Right, spread = 25, height = 26,
			rotSpeed = 5, glow = 0.35, transparency = 0.9 },
		{ tex = "star4", color = Color3.fromRGB(255, 150, 230), rate = 5, size = { 1.2, 2.4 },
			speed = { 0.2, 0.8 }, life = { 3, 5 }, dir = Enum.NormalId.Top, spread = 85, height = 16,
			glow = 1, bright = 2.2, transparency = 0.1 },
	},
	-- НЕБО: перья, облачный пух и золотые искры
	sky = {
		{ tex = "feather", color = Color3.fromRGB(255, 252, 246), rate = 12, size = { 1.8, 3.0 },
			speed = { 1.2, 2.6 }, life = { 6, 9 }, dir = Enum.NormalId.Bottom, spread = 55, height = 30,
			rotSpeed = 70, transparency = 0.1 },
		{ tex = "cloudSoft", color = Color3.fromRGB(255, 255, 255), rate = 3, size = { 14, 26 },
			speed = { 1, 2.4 }, life = { 8, 12 }, dir = Enum.NormalId.Left, spread = 30, height = 14, transparency = 0.8 },
		{ tex = "twinkle", color = Color3.fromRGB(255, 238, 176), rate = 9, size = { 1.4, 2.6 },
			speed = { 0.2, 0.8 }, life = { 1.0, 1.6 }, dir = Enum.NormalId.Top, spread = 85, height = 9,
			squash = { -0.8, 0.7, -0.8 }, bright = 2, transparency = 0.1 },
	},
}

local emitters: { ParticleEmitter } = {}
local anchor: Attachment? = nil
local followConn: RBXScriptConnection? = nil
local currentKey: string? = nil
local currentLite: boolean? = nil

local function seq3(a: number, b: number, c: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.5, b), NumberSequenceKeypoint.new(1, c),
	})
end

local function layer(root: Attachment, spec, lite: boolean): ParticleEmitter
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(0, spec.height or 10, 0)
	a.Parent = root
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = TEX[spec.tex] or TEX.star
	pe.Color = ColorSequence.new(spec.color)
	pe.LightEmission = spec.glow or (spec.tex == "smoke" and 0.1 or 0.7)
	pe.LightInfluence = 0.2
	pe.Brightness = spec.bright or 1
	pe.Rate = spec.rate * (lite and 0.55 or 1)
	pe.Lifetime = NumberRange.new(spec.life[1], spec.life[2])
	pe.Speed = NumberRange.new(spec.speed[1], spec.speed[2])
	pe.SpreadAngle = Vector2.new(spec.spread, spec.spread)
	pe.EmissionDirection = spec.dir
	pe.Rotation = spec.rotation and NumberRange.new(spec.rotation, spec.rotation) or NumberRange.new(0, 360)
	pe.RotSpeed = spec.rotSpeed and NumberRange.new(-spec.rotSpeed, spec.rotSpeed) or NumberRange.new(-20, 20)
	pe.Size = seq3(spec.size[1], spec.size[2], spec.size[1] * 0.6)
	local t0 = spec.transparency or 0.35
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, t0),
		NumberSequenceKeypoint.new(0.8, t0), NumberSequenceKeypoint.new(1, 1),
	})
	if typeof(spec.squash) == "table" then
		pe.Squash = seq3(spec.squash[1], spec.squash[2], spec.squash[3])
	elseif spec.squash then
		pe.Squash = NumberSequence.new(spec.squash)
		pe.Orientation = Enum.ParticleOrientation.VelocityParallel
	end
	pe.Parent = a
	return pe
end

local function stop()
	if followConn then
		followConn:Disconnect()
		followConn = nil
	end
	for _, pe in ipairs(emitters) do
		pe.Enabled = false
	end
	emitters = {}
	local a = anchor
	if a then
		task.delay(3, function()
			a:Destroy()
		end)
	end
	anchor = nil
end

local function start(specs, lite: boolean)
	stop()
	local a = Instance.new("Attachment")
	a.Name = "ZoneWeather"
	a.Parent = workspace.Terrain
	anchor = a
	local wide = false
	for i, spec in ipairs(specs) do
		if lite and i > 2 then
			break
		end
		table.insert(emitters, layer(a, spec, lite))
		if spec.dir == Enum.NormalId.Bottom and (spec.speed[2] or 0) > 20 then
			wide = true
		end
	end
	-- У аттачмента нет объёма: «коробку» вокруг камеры даёт случайный сдвиг
	-- точки каждый кадр (один CFrame в кадр). Дождь — шире, чтобы не лился
	-- ровной колонкой над головой.
	local rng = Random.new()
	local spreadXZ = wide and 34 or 16
	followConn = RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if cam and a.Parent then
			a.WorldCFrame = CFrame.new(cam.CFrame.Position
				+ Vector3.new(rng:NextNumber(-spreadXZ, spreadXZ), 0, rng:NextNumber(-spreadXZ, spreadXZ)))
		end
	end)
end

-- Где стоит игрок: персонаж надёжнее камеры (та уезжает при зуме),
-- но до его появления берётся камера.
local function whereAmI(): number?
	local plr = Players.LocalPlayer
	local ch = plr and plr.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if root then
		return root.Position.Z
	end
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.Position.Z or nil
end

local function keyFor(z: number?): string?
	if not z then
		return nil
	end
	if z < Config.threshold then
		return "base"
	end
	for _, zone in ipairs(Config.zones) do
		if z >= zone.z0 and z < zone.z1 then
			return zone.theme
		end
	end
	return nil
end

local function refresh()
	-- событие со своей погодой главнее: два дождя разом — каша
	local e = EventCatalog.active()
	local busy = e ~= nil and e.sky ~= nil
	local lite = ClientOptions.get("lite") == true
	local key = busy and nil or keyFor(whereAmI())
	if key == currentKey and lite == currentLite then
		return
	end
	currentKey, currentLite = key, lite
	local preset = key and PRESETS[key] or nil
	if preset then
		start(preset, lite)
	else
		stop()
	end
end

function Zone.start()
	task.spawn(function()
		while true do
			pcall(refresh)
			task.wait(0.5)
		end
	end)
end

-- Для проверки глазами: включить тему руками (Zone.preview("ocean"))
function Zone.preview(theme: string?)
	currentKey = "-"
	local preset = theme and PRESETS[theme] or nil
	if preset then
		start(preset, false)
	else
		stop()
	end
	return theme or "снято"
end

return Zone
