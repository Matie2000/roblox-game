--!nonstrict
-- Эффекты: трейлы за спиной, ауры велосипедов, бита, удары. Одно место
-- на весь проект, как Audio для звука и Icons для картинок: текстуры,
-- цвета и рецепты лежат здесь, а сервер и клиент только зовут рецепт
-- по имени. Иначе трейл собирался бы в Trails, аура в Bikes, слэш
-- в GearModels, и три файла считали бы «искру» по-своему.
--
-- Ни одной ДЕТАЛИ: только Attachment, Trail, Beam, ParticleEmitter
-- и PointLight. Всё это без массы и коллизий, в физическую сборку
-- персонажа не входит, поэтому строить можно и на персонаже, и с сервера
-- (правило «сервер не трогает физику персонажа» не нарушается).
--
-- Текстуры — из пака Alex's VFX Texture Pack (Creator Store, картинки
-- публичны, id не протухают) и из клиента Roblox. Подбирались по каталогу
-- в Studio (сентябрь 2026): каждая строка ниже — то, что было видно
-- на плите, а не догадка по названию.
--
-- Кто что зовёт:
--   FX.trail(torso, id)          — сервер, Trails.give: лента + частицы за спиной
--   FX.bikeAura(model, id, seat) — сервер, Bikes: частицы на велосипеде, выключены;
--                                  включает клиент (Pedals), пока кто-то сидит
--   FX.bat(tool, handle, level)  — GearModels.bat: слэш по стволу (выключен,
--                                  включает клиент на замах) и огонь на торце
--   FX.burst(part, kind)         — клиент (Fx.luau): вспышка удара по атрибуту
--                                  HitFx, которую сервер ставит на жертву
--   FX.status(character, kind)   — клиент: звёзды стана, иней замедления

local Debris = game:GetService("Debris")

local FX = {}

----------------------------------------------------------------
-- Текстуры
----------------------------------------------------------------
local T = {
	-- клиент Roblox
	star = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	puff = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	ember = "rbxasset://textures/particles/explosion01_core_main.dds",
	-- ленты (Beams and Trails)
	wisps = "rbxassetid://15271478606",     -- три дымные пряди
	streak = "rbxassetid://2316283203",     -- искристая полоса
	energy = "rbxassetid://11624551967",    -- прядь с бликами
	swirl = "rbxassetid://15271472826",     -- дымный завиток
	lines = "rbxassetid://255161091",       -- тонкие вертикальные линии
	bolt = "rbxassetid://1277456789",       -- молния
	flames = "rbxassetid://9035800962",     -- языки пламени
	flames2 = "rbxassetid://9035801067",    -- пламя гуще
	iceShards = "rbxassetid://12788947795", -- ледяные осколки (голубые)
	iceCrystal = "rbxassetid://12788927812",-- ледяной кристалл
	smokeDots = "rbxassetid://12788868051", -- дым с крапом
	sparkChain = "rbxassetid://12781856168",-- цепочка искр
	softBar = "rbxassetid://1849531275",    -- мягкая светящаяся полоса
	wideBar = "rbxassetid://3517446796",    -- широкая мягкая полоса
	plasma = "rbxassetid://14050886838",    -- плазменные волны
	waves = "rbxassetid://14050889274",     -- широкие волны
	lightning = "rbxassetid://115065503335017", -- своя молния (бита +5)
	chain = "rbxassetid://12721435220",     -- цепь
	-- слэши, вспышки
	crescent = "rbxassetid://15268220856",
	crescentWide = "rbxassetid://4543893907",
	arcRing = "rbxassetid://6250126210",
	pill = "rbxassetid://7145698111",
	slashes3 = "rbxassetid://7216852545",
	burstRed = "rbxassetid://15268143321",
	burstOrange = "rbxassetid://15268160420",
	burstYellow = "rbxassetid://15268159215",
	burstCyan = "rbxassetid://15268162583",
	glowBall = "rbxassetid://15267994078",
	glowBright = "rbxassetid://15268173441",
	whirl = "rbxassetid://14050424199",
	galaxy = "rbxassetid://12389944306",
	puffWhite = "rbxassetid://15268194490",
	smokeGreen = "rbxassetid://15268195798",
	magicCircle = "rbxassetid://564938805",
	fireBall = "rbxassetid://15268190977",
	violetBurst = "rbxassetid://1038410267",
	blueFlame = "rbxassetid://15268193369",
	-- звёзды, лучи, прочее
	star4 = "rbxassetid://15268038689",
	star4b = "rbxassetid://13948669435",
	star4c = "rbxassetid://14197583306",
	flare = "rbxassetid://14032952906",     -- линза, цветная
	rays = "rbxassetid://12363861398",
	fanRays = "rbxassetid://14196884170",
	firework = "rbxassetid://14191976356",
	cloud = "rbxassetid://14050361514",
	cloudSoft = "rbxassetid://15271738362",
	cone = "rbxassetid://14198337838",      -- голубой конус прожектора
	leaf = "rbxassetid://6602421253",
	feather = "rbxassetid://13326678344",
	-- флипбуки 4×4
	fbRing = "rbxassetid://12800314611",    -- расходящиеся кольца
	fbSmoke = "rbxassetid://12800315821",   -- клубы дыма
	fbSmokeGray = "rbxassetid://14198246675",
	fbFireSparks = "rbxassetid://11862032588", -- оранжевые искры (цветной)
	fbLava = "rbxassetid://11205713751",    -- лавовые серпы (цветной)
	fbFire = "rbxassetid://15270314900",    -- взрыв пламени (цветной)
	fbFireYellow = "rbxassetid://17451596749",
	fbBolt = "rbxassetid://12800313372",    -- молнии
	fbBolt2 = "rbxassetid://11817592243",
	fbRocks = "rbxassetid://12800314151",   -- камни
	fbChunks = "rbxassetid://14200333672",  -- белые осколки взрыва
	fbBubbles = "rbxassetid://11861733639", -- пузыри 8×8
	fbShock = "rbxassetid://12800350652",   -- ударное кольцо 2×2
}
FX.TEX = T

----------------------------------------------------------------
-- Помощники
----------------------------------------------------------------
local function ns(...): NumberSequence
	local a = { ... }
	if #a == 1 then return NumberSequence.new(a[1]) end
	local kp = {}
	for i = 1, #a, 2 do table.insert(kp, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(kp)
end
FX.ns = ns

local function cs(...): ColorSequence
	local a = { ... }
	if #a == 1 then return ColorSequence.new(a[1]) end
	if #a == 2 then return ColorSequence.new(a[1], a[2]) end
	local kp = {}
	for i = 1, #a, 2 do table.insert(kp, ColorSequenceKeypoint.new(a[i], a[i + 1])) end
	return ColorSequence.new(kp)
end
FX.cs = cs

local function lighten(c: Color3, k: number): Color3 return c:Lerp(Color3.new(1, 1, 1), k) end
local function darken(c: Color3, k: number): Color3 return c:Lerp(Color3.new(0, 0, 0), k) end
FX.lighten, FX.darken = lighten, darken

local function att(parent: Instance, name: string, pos: Vector3?): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	if pos then a.Position = pos end
	a.Parent = parent
	return a
end
FX.att = att

-- Эмиттер по таблице свойств. Числа для Size/Transparency/Squash идут
-- как есть, NumberSequence — как есть, {t, v, t, v} — парами ключей;
-- Lifetime и Speed — {a, b} или число; Color — Color3 или ColorSequence.
-- Всё, что не названо, остаётся по умолчанию движка.
local RANGE = { Lifetime = true, Speed = true, RotSpeed = true, Rotation = true, FlipbookFramerate = true }
local SEQ = { Size = true, Transparency = true, Squash = true }
local function emitter(parent: Instance, p: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence = 0
	e.Rate = 0
	for k, v in pairs(p) do
		if RANGE[k] then
			if typeof(v) == "table" then v = NumberRange.new(v[1], v[2]) elseif typeof(v) == "number" then v = NumberRange.new(v, v) end
		elseif SEQ[k] then
			if typeof(v) == "table" then v = ns(table.unpack(v)) elseif typeof(v) == "number" then v = ns(v) end
		elseif k == "Color" and typeof(v) == "Color3" then
			v = ColorSequence.new(v)
		elseif k == "Color" and typeof(v) == "table" then
			v = cs(table.unpack(v))
		elseif k == "Flipbook" then
			e.FlipbookLayout = v == 8 and Enum.ParticleFlipbookLayout.Grid8x8 or (v == 2 and Enum.ParticleFlipbookLayout.Grid2x2 or Enum.ParticleFlipbookLayout.Grid4x4)
			if not p.FlipbookMode then e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot end
			if not p.FlipbookFramerate then e.FlipbookFramerate = NumberRange.new(16, 16) end
			continue
		end
		e[k] = v
	end
	e.Parent = parent
	return e
end
FX.emitter = emitter

local function trail(a0: Attachment, a1: Attachment, p: { [string]: any }): Trail
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.LightInfluence = 0
	t.FaceCamera = true
	t.MinLength = 0.5
	for k, v in pairs(p) do
		if k == "Color" and typeof(v) == "Color3" then v = ColorSequence.new(v)
		elseif k == "Color" and typeof(v) == "table" then v = cs(table.unpack(v))
		elseif (k == "Transparency" or k == "WidthScale") and typeof(v) == "table" then v = ns(table.unpack(v))
		elseif (k == "Transparency" or k == "WidthScale") and typeof(v) == "number" then v = ns(v) end
		t[k] = v
	end
	t.Parent = a0.Parent
	return t
end
FX.trail = trail

local function light(parent: Instance, color: Color3, range: number, bright: number): PointLight
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
	l.Parent = parent
	return l
end
FX.light = light

----------------------------------------------------------------
-- ТРЕЙЛЫ. Лента между двумя аттачментами за спиной плюс частицы: чем
-- дороже трейл, тем больше слоёв — та же лестница, что у мутаций.
-- Всё живёт в папке TrailFx на торсе; Trails.clear сносит её целиком.
-- Эмиттеры «от ног» (пыль, угли) включает клиент только на бегу
-- (Fx.luau по скорости персонажа): стоя, пылить незачем.
----------------------------------------------------------------
-- ПЕРСОНАЖ СМОТРИТ ПО МИНУС Z торса (лицо — грань Front, а Front это −Z;
-- то же у хвата ноши и биты в Pose/BatPose). Значит спина — ПЛЮС Z,
-- и всё «за спиной» здесь лежит на +Z, а EmissionDirection.Back
-- (+Z аттачмента) дует назад. Прежний Trails.luau держал аттачменты
-- на −Z с комментарием «за спиной»: лента-след разницы не показывает
-- (она рисует путь), а эмиттеры показали бы сразу.
local TOP, BOTTOM, BACK = 1.5, -1.5, 1.1

-- Стандартная лента: полосой во весь рост торса, тает к хвосту.
local function ribbon(folder: Folder, torso: BasePart, spec, p)
	local a0 = att(folder, "TrailTop", Vector3.new(0, TOP * (p.height or 1), BACK + (p.back or 0)))
	local a1 = att(folder, "TrailBottom", Vector3.new(0, BOTTOM * (p.height or 1), BACK + (p.back or 0)))
	a0.Parent, a1.Parent = torso, torso
	local t = trail(a0, a1, {
		Name = p.name or "SpeedTrail",
		Color = p.color or cs(spec.color, lighten(spec.color, 0.55)),
		Transparency = p.alpha or { 0, 0.15, 0.6, 0.55, 1, 1 },
		WidthScale = p.width or { 0, 1, 1, 0.25 },
		Lifetime = p.life or (0.7 + spec.id * 0.12),
		LightEmission = p.emission or 0.6,
		Texture = p.texture or "",
		TextureMode = p.mode or Enum.TextureMode.Wrap,
		TextureLength = p.texLen or 4,
		Brightness = p.bright or 1,
	})
	t.Parent = folder
	return t
end

-- Точка «за спиной» и точка «у ног» — откуда идут частицы.
local function backAt(folder: Folder, torso: BasePart, name: string, pos: Vector3): Attachment
	local a = att(torso, name, pos)
	a:SetAttribute("TrailFx", true)
	return a
end

local TRAILS = {}

-- 1 · DUST — пыль из-под ног и мягкая бежевая лента. Первая покупка,
-- читаться должна скромно: пыльный шлейф, как за бегуном по просёлку.
TRAILS[1] = function(folder, torso, spec)
	ribbon(folder, torso, spec, { texture = T.smokeDots, texLen = 5, alpha = { 0, 0.35, 0.5, 0.7, 1, 1 }, emission = 0.2, life = 0.75,
		color = cs(lighten(spec.color, 0.2), spec.color) })
	local feet = backAt(folder, torso, "FxFeet", Vector3.new(0, -2.3, 0.6))
	emitter(feet, {
		Name = "Dust", Texture = T.puffWhite, Color = cs(spec.color, lighten(spec.color, 0.35)),
		Size = { 0, 1.4, 0.4, 3.0, 1, 4.0 }, Transparency = { 0, 0.25, 0.5, 0.55, 1, 1 },
		Lifetime = { 0.7, 1.1 }, Rate = 20, Speed = { 2, 4 }, SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 2, 0), Drag = 2.5,
		RotSpeed = { -40, 40 }, Rotation = { 0, 360 }, Enabled = false,
	}):SetAttribute("Run", true)
	emitter(feet, {
		Name = "Grit", Texture = T.fbRocks, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = darken(spec.color, 0.45), Size = { 0, 0.3, 1, 0.18 }, Transparency = { 0, 0, 0.8, 0.2, 1, 1 },
		Lifetime = { 0.4, 0.7 }, Rate = 10, Speed = { 6, 10 }, SpreadAngle = Vector2.new(35, 35),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -28, 0), Enabled = false,
	}):SetAttribute("Run", true)
end

-- 2 · SPARK — золотая искристая лента и звёзды, слетающие со спины.
TRAILS[2] = function(folder, torso, spec)
	ribbon(folder, torso, spec, { name = "Body", texture = "", emission = 0.45, life = 0.8, height = 0.8, back = 0.1, bright = 1.1,
		color = cs(lighten(spec.color, 0.25), spec.color), alpha = { 0, 0.5, 0.5, 0.8, 1, 1 } })
	ribbon(folder, torso, spec, { texture = T.streak, texLen = 3, emission = 0.45, life = 0.85, height = 1.05, bright = 1.15,
		color = cs(0, Color3.fromRGB(255, 240, 170), 0.4, spec.color, 1, Color3.fromRGB(220, 140, 30)), alpha = { 0, 0.05, 0.6, 0.4, 1, 1 } })
	ribbon(folder, torso, spec, { name = "Core", texture = T.energy, texLen = 3, height = 0.5, back = 0.05, color = cs(Color3.new(1, 1, 1), lighten(spec.color, 0.5)), alpha = { 0, 0.1, 1, 1 }, life = 0.5, emission = 0.45 })
	local back = backAt(folder, torso, "FxBack", Vector3.new(0, 0, 1.3))
	emitter(back, {
		Name = "Stars", Texture = T.star4, Color = cs(Color3.new(1, 1, 1), spec.color),
		Size = { 0, 1.3, 0.3, 1.0, 1, 0 }, Transparency = { 0, 0, 0.7, 0.1, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.5, 0.9 }, Rate = 26, Speed = { 2, 5 }, SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -6, 0), Drag = 1,
		RotSpeed = { -180, 180 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Sparks", Texture = T.star, Color = lighten(spec.color, 0.3),
		Size = { 0, 0.45, 1, 0 }, LightEmission = 1, Lifetime = { 0.3, 0.6 }, Rate = 22,
		Speed = { 4, 9 }, SpreadAngle = Vector2.new(40, 40), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -12, 0), Enabled = true,
	})
end

-- 3 · FROST — лента из ледяных осколков, снежинки, стелющийся холодный
-- туман у ног.
TRAILS[3] = function(folder, torso, spec)
	ribbon(folder, torso, spec, { name = "Body", texture = "", emission = 0.3, life = 0.85, height = 0.75, back = 0.12,
		color = cs(lighten(spec.color, 0.45), spec.color), alpha = { 0, 0.5, 0.5, 0.8, 1, 1 } })
	ribbon(folder, torso, spec, { texture = T.iceShards, texLen = 3.5, emission = 0.45, life = 0.95, height = 1.05,
		color = cs(0, Color3.fromRGB(215, 245, 255), 0.4, spec.color, 1, Color3.fromRGB(90, 170, 240)), alpha = { 0, 0.15, 0.6, 0.5, 1, 1 }, width = { 0, 1, 1, 0.4 } })
	ribbon(folder, torso, spec, { name = "Core", texture = T.lines, texLen = 2, height = 0.55, back = 0.05,
		color = cs(Color3.new(1, 1, 1), spec.color), alpha = { 0, 0.3, 1, 1 }, life = 0.5, emission = 0.45 })
	local back = backAt(folder, torso, "FxBack", Vector3.new(0, 0.2, 1.3))
	emitter(back, {
		Name = "Flakes", Texture = T.star4b, Color = cs(Color3.new(1, 1, 1), spec.color),
		Size = { 0, 0.8, 0.5, 1.0, 1, 0 }, Transparency = { 0, 0.1, 0.8, 0.2, 1, 1 }, LightEmission = 0.9,
		Lifetime = { 0.9, 1.4 }, Rate = 14, Speed = { 1, 3 }, SpreadAngle = Vector2.new(90, 90),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -3.5, 0), Drag = 1.5,
		RotSpeed = { -120, 120 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Shards", Texture = T.burstCyan, Color = Color3.new(1, 1, 1),
		Size = { 0, 0.6, 0.4, 2.0, 1, 0.3 }, Transparency = { 0, 0.3, 0.4, 0.1, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.35, 0.55 }, Rate = 6, Speed = { 0.5, 1.5 }, SpreadAngle = Vector2.new(90, 90),
		EmissionDirection = Enum.NormalId.Back, RotSpeed = { -60, 60 }, Rotation = { 0, 360 }, Enabled = true,
	})
	local feet = backAt(folder, torso, "FxFeet", Vector3.new(0, -2.5, 0.5))
	emitter(feet, {
		Name = "Mist", Texture = T.puffWhite, Color = cs(Color3.fromRGB(235, 250, 255), lighten(spec.color, 0.3)),
		Size = { 0, 1.2, 0.5, 2.8, 1, 3.6 }, Transparency = { 0, 0.45, 0.6, 0.75, 1, 1 }, LightEmission = 0.3,
		Lifetime = { 0.9, 1.4 }, Rate = 8, Speed = { 1, 2 }, SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 0.6, 0), Drag = 2,
		RotSpeed = { -20, 20 }, Rotation = { 0, 360 }, Enabled = false,
	}):SetAttribute("Run", true)
end

-- 4 · EMBER — огненная лента, угли вверх, дым и языки пламени из-под ног,
-- тёплая лампа: вечером такого игрока видно с площади.
TRAILS[4] = function(folder, torso, spec)
	ribbon(folder, torso, spec, { name = "Body", texture = "", emission = 0.35, life = 0.9, height = 0.85, back = 0.12,
		color = cs(0, Color3.fromRGB(255, 150, 40), 0.5, Color3.fromRGB(230, 60, 20), 1, Color3.fromRGB(110, 20, 10)), alpha = { 0, 0.45, 0.5, 0.75, 1, 1 } })
	ribbon(folder, torso, spec, { texture = T.flames, texLen = 2.6, emission = 0.45, life = 0.95, height = 1.25,
		color = cs(0, Color3.fromRGB(255, 170, 50), 0.4, Color3.fromRGB(240, 80, 25), 1, Color3.fromRGB(140, 25, 10)),
		alpha = { 0, 0.05, 0.5, 0.4, 1, 1 }, width = { 0, 1, 1, 0.35 }, bright = 1.1 })
	ribbon(folder, torso, spec, { name = "Core", texture = T.flames2, texLen = 2.2, height = 0.55, back = 0.05,
		color = cs(Color3.fromRGB(255, 230, 140), Color3.fromRGB(255, 150, 50)), alpha = { 0, 0.3, 1, 1 }, life = 0.5, emission = 0.45, bright = 1.1 })
	local back = backAt(folder, torso, "FxBack", Vector3.new(0, 0, 1.2))
	emitter(back, {
		Name = "Embers", Texture = T.ember, Color = cs(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 90, 30)),
		Size = { 0, 0.45, 0.7, 0.35, 1, 0 }, LightEmission = 1, Lifetime = { 0.7, 1.3 }, Rate = 30,
		Speed = { 3, 7 }, SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, 7, 0), Drag = 1.2, Enabled = true,
	})
	emitter(back, {
		Name = "Smoke", Texture = T.fbSmokeGray, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 10, 14 },
		Color = cs(Color3.fromRGB(70, 60, 60), Color3.fromRGB(40, 36, 40)),
		Size = { 0, 1.2, 1, 3.6 }, Transparency = { 0, 0.55, 0.5, 0.75, 1, 1 }, ZOffset = -0.5,
		Lifetime = { 0.9, 1.5 }, Rate = 7, Speed = { 1, 2 }, SpreadAngle = Vector2.new(40, 40),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 2.5, 0), Drag = 1.5,
		RotSpeed = { -30, 30 }, Rotation = { 0, 360 }, Enabled = true,
	})
	local feet = backAt(folder, torso, "FxFeet", Vector3.new(0, -2.4, 0.6))
	emitter(feet, {
		Name = "Fire", Texture = T.fire, Color = cs(0, Color3.fromRGB(255, 230, 120), 0.4, Color3.fromRGB(255, 130, 30), 1, Color3.fromRGB(200, 40, 10)),
		Size = { 0, 1.6, 0.5, 1.1, 1, 0.2 }, Transparency = { 0, 0.15, 0.6, 0.4, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.4, 0.6 }, Rate = 22, Speed = { 2, 4 }, SpreadAngle = Vector2.new(45, 45),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 6, 0), Drag = 2,
		Rotation = { -25, 25 }, Enabled = false,
	}):SetAttribute("Run", true)
	light(back, spec.color, 11, 1.2)
end

-- 5 · VOID — две ленты (плазма поверх чёрного дыма), звёзды, втягиваемые
-- в спину, чёрный дым, галактика-ореол за спиной и фиолетовая лампа.
TRAILS[5] = function(folder, torso, spec)
	ribbon(folder, torso, spec, { name = "Shadow", texture = T.swirl, texLen = 4, height = 1.45, back = 0.15, life = 1.15,
		color = cs(Color3.fromRGB(28, 12, 44), Color3.fromRGB(10, 6, 18)), alpha = { 0, 0.2, 0.6, 0.5, 1, 1 }, emission = 0, width = { 0, 1, 1, 0.5 } })
	ribbon(folder, torso, spec, { texture = T.plasma, texLen = 3, emission = 0.45, life = 1.0, height = 1.1,
		color = cs(0, spec.color, 0.45, Color3.fromRGB(120, 50, 220), 1, Color3.fromRGB(40, 10, 80)),
		alpha = { 0, 0.05, 0.55, 0.4, 1, 1 }, width = { 0, 1, 1, 0.3 }, bright = 1.1 })
	ribbon(folder, torso, spec, { name = "Core", texture = T.bolt, texLen = 2.5, height = 0.4, back = 0.03,
		color = cs(Color3.new(1, 1, 1), lighten(spec.color, 0.3)), alpha = { 0, 0.1, 1, 1 }, life = 0.4, emission = 0.45, bright = 1.15 })
	local back = backAt(folder, torso, "FxBack", Vector3.new(0, 0, 1.0))
	-- звёзды рождаются в кильватере, в трёх студах за спиной, и летят
	-- К спине: эмиттер на аттачменте — точка, сферы у него нет, поэтому
	-- «втягивание» делается точкой рождения позади и скоростью вперёд.
	local wake = backAt(folder, torso, "FxWake", Vector3.new(0, 0.3, 3.6))
	emitter(wake, {
		Name = "Pull", Texture = T.star4c, Color = cs(lighten(spec.color, 0.4), Color3.new(1, 1, 1)),
		Size = { 0, 0.2, 0.5, 0.9, 1, 0.15 }, Transparency = { 0, 0.6, 0.3, 0, 1, 0.4 }, LightEmission = 1,
		Lifetime = { 0.45, 0.7 }, Rate = 22, Speed = { 5, 8 }, SpreadAngle = Vector2.new(28, 28),
		EmissionDirection = Enum.NormalId.Front, RotSpeed = { -200, 200 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Smoke", Texture = T.fbSmokeGray, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 8, 12 },
		Color = cs(Color3.fromRGB(60, 24, 90), Color3.fromRGB(14, 6, 24)),
		Size = { 0, 1.4, 1, 3.6 }, Transparency = { 0, 0.4, 0.5, 0.65, 1, 1 }, ZOffset = -0.6,
		Lifetime = { 1.0, 1.6 }, Rate = 9, Speed = { 1, 2.5 }, SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 1.5, 0), Drag = 1.2,
		RotSpeed = { -40, 40 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Halo", Texture = T.galaxy, Color = cs(lighten(spec.color, 0.2), spec.color),
		Size = { 0, 4.0, 0.5, 6.0, 1, 7.0 }, Transparency = { 0, 1, 0.15, 0.25, 0.7, 0.45, 1, 1 }, LightEmission = 1,
		Lifetime = 1.6, Rate = 0.75, Speed = 0, LockedToPart = true, ZOffset = -1.5,
		RotSpeed = { 70, 70 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Motes", Texture = T.star, Color = lighten(spec.color, 0.2),
		Size = { 0, 0.5, 1, 0 }, LightEmission = 1, Lifetime = { 0.4, 0.8 }, Rate = 20,
		Speed = { 3, 8 }, SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -4, 0), Enabled = true,
	})
	light(back, spec.color, 12, 1.4)
end

-- Строит трейл на торсе. Возвращает папку TrailFx (в ней Trail-ы; аттачменты
-- сидят на торсе и помечены атрибутом TrailFx — Trails.clear снимает и их).
function FX.trail(torso: BasePart, spec): Folder
	local folder = Instance.new("Folder")
	folder.Name = "TrailFx"
	folder:SetAttribute("Trail", spec.id)
	local build = TRAILS[spec.id] or TRAILS[1]
	build(folder, torso, spec)
	folder.Parent = torso
	return folder
end

function FX.clearTrail(torso: BasePart)
	local f = torso:FindFirstChild("TrailFx")
	if f then f:Destroy() end
	for _, c in ipairs(torso:GetChildren()) do
		if c:IsA("Attachment") and (c:GetAttribute("TrailFx") or c.Name == "TrailTop" or c.Name == "TrailBottom") then c:Destroy() end
	end
	local old = torso:FindFirstChild("SpeedTrail")
	if old then old:Destroy() end
end

----------------------------------------------------------------
-- АУРЫ ВЕЛОСИПЕДОВ. Папка Aura в модели велосипеда, все эмиттеры
-- выключены; клиент (Pedals) включает их, пока на сиденье кто-то есть.
-- Аттачменты сидят на седле (`seat`, повёрнуто на 180: седок смотрит
-- по МИНУС Z седла, значит «вперёд» велосипеда — минус Z седла) и на оси
-- каретки. Размеры — от велосипеда в 6–8 студов длиной и седока на нём.
----------------------------------------------------------------
local AURAS = {}

-- Общий слой: полосы скорости, летящие назад мимо седока, в цвет велосипеда.
local function speedLines(seat: BasePart, color: Color3, rate: number)
	local a = att(seat, "AuraFront", Vector3.new(0, 1.0, -2.6))
	emitter(a, {
		Name = "SpeedLines", Texture = T.pill, Color = cs(Color3.new(1, 1, 1), color),
		Size = { 0, 0.5, 1, 0.3 }, Transparency = { 0, 0.5, 0.3, 0.15, 1, 1 }, LightEmission = 0.8,
		Squash = { 0, 4.5, 1, 6 }, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Lifetime = { 0.25, 0.4 }, Rate = rate, Speed = { 24, 34 }, SpreadAngle = Vector2.new(22, 22),
		EmissionDirection = Enum.NormalId.Back, Enabled = false,
	})
	-- EmissionDirection считается в осях аттачмента, аттачмент — в осях седла:
	-- Back седла = +Z седла = НАЗАД велосипеда. Так и надо.
end

-- ЭФФЕКТЫ В ПОКОЕ (15 сентября 2026; владелец по четырём чужим
-- велосипедам: «молнии и кольца бури, золотая пыль, двигатели, светящееся
-- жало с искрами и пламенем — не точь-в-точь, по примеру»). Аттачмент
-- с атрибутом Idle горит ВСЕГДА, пока велосипед виден: FX.setAura его
-- не трогает, а Pedals у чужого пустого велосипеда гасит вместе с
-- деталями. Ставки низкие — это подсветка у калитки, а не фейерверк.
local function idle(parent: Instance, name: string, pos: Vector3?): Attachment
	local a = att(parent, name, pos)
	a:SetAttribute("Idle", true)
	return a
end

-- 0 · GYM TRAINER — капли пота с седока и пар от маховика.
AURAS[0] = function(model, seat, spec)
	local head = att(seat, "AuraHead", Vector3.new(0, 4.6, 0))
	emitter(head, {
		Name = "Sweat", Texture = T.pill, Color = cs(Color3.fromRGB(190, 225, 255), Color3.fromRGB(120, 180, 255)),
		Size = { 0, 0.18, 1, 0.12 }, Squash = { 0, 1.8, 1, 2.6 }, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Transparency = { 0, 0.2, 1, 0.6 }, Lifetime = { 0.5, 0.8 }, Rate = 5, Speed = { 2, 4 },
		SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -30, 0), Enabled = false,
	})
	local fly = att(seat, "AuraWheel", Vector3.new(0, -1.2, -2.2))
	emitter(fly, {
		Name = "Steam", Texture = T.puffWhite, Color = Color3.fromRGB(235, 240, 250),
		Size = { 0, 0.6, 1, 2.0 }, Transparency = { 0, 0.7, 1, 1 }, Lifetime = { 0.6, 1.0 }, Rate = 7,
		Speed = { 1.5, 3 }, SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, 1.5, 0), RotSpeed = { -40, 40 }, Enabled = false,
	})
	speedLines(seat, spec.color, 6)
end

-- 1 · SAMURAI — лепестки сакуры кружат вокруг, красный ветер по клинку.
AURAS[1] = function(model, seat, spec)
	local c = att(seat, "AuraCenter", Vector3.new(0, 1.5, 0))
	emitter(c, {
		Name = "Petals", Texture = T.leaf, Color = cs(Color3.fromRGB(255, 190, 215), Color3.fromRGB(250, 130, 170)),
		Size = { 0, 0.5, 1, 0.42 }, Transparency = { 0, 0.4, 0.2, 0, 0.8, 0.1, 1, 1 },
		Lifetime = { 1.4, 2.2 }, Rate = 20, Speed = { 2, 4 },
		Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		Acceleration = Vector3.new(0, -1.8, 0), Drag = 1.2, RotSpeed = { -240, 240 }, Rotation = { 0, 360 }, Enabled = false,
	})
	c:SetAttribute("Cyl", true)
	local blade = att(seat, "AuraBlade", Vector3.new(0.8, 0.8, 0.6))
	emitter(blade, {
		Name = "Wind", Texture = T.crescentWide, Color = cs(Color3.fromRGB(255, 120, 120), Color3.fromRGB(200, 30, 40)),
		Size = { 0, 1.2, 1, 2.4 }, Transparency = { 0, 0.4, 0.5, 0.2, 1, 1 }, LightEmission = 0.9,
		Lifetime = { 0.35, 0.5 }, Rate = 6, Speed = { 10, 16 }, SpreadAngle = Vector2.new(15, 15),
		EmissionDirection = Enum.NormalId.Back, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		RotSpeed = { -90, 90 }, Enabled = false,
	})
	speedLines(seat, Color3.fromRGB(255, 90, 90), 10)
	-- в покое: редкие лепестки и красный блик по клинку
	local calm = idle(seat, "IdlePetals", Vector3.new(0, 1.5, 0))
	emitter(calm, {
		Name = "Petals", Texture = T.leaf, Color = cs(Color3.fromRGB(255, 190, 215), Color3.fromRGB(250, 130, 170)),
		Size = { 0, 0.45, 1, 0.4 }, Transparency = { 0, 0.5, 0.2, 0.05, 0.8, 0.15, 1, 1 },
		Lifetime = { 1.8, 2.6 }, Rate = 4, Speed = { 1, 2 },
		Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		Acceleration = Vector3.new(0, -1.4, 0), Drag = 1.2, RotSpeed = { -200, 200 }, Rotation = { 0, 360 }, Enabled = true,
	})
	local edge = idle(seat, "IdleBlade", Vector3.new(0.8, 0.8, 0.6))
	emitter(edge, {
		Name = "Glint", Texture = T.star4c, Color = cs(Color3.new(1, 1, 1), Color3.fromRGB(255, 120, 120)),
		Size = { 0, 0, 0.4, 0.8, 1, 0 }, Transparency = { 0, 0.2, 1, 0.2 }, LightEmission = 1,
		Lifetime = { 0.4, 0.6 }, Rate = 1.5, Speed = 0, Shape = Enum.ParticleEmitterShape.Box, RotSpeed = { -60, 60 }, Enabled = true,
	})
end

-- 2 · JELLYFISH — пузыри вверх, пульс биолюминесценции, бирюзовая лампа.
AURAS[2] = function(model, seat, spec)
	local c = att(seat, "AuraCenter", Vector3.new(0, 0.6, 0))
	local glow = Color3.fromRGB(110, 230, 255)
	emitter(c, {
		Name = "Bubbles", Texture = T.fbBubbles, Flipbook = 8, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 12, 16 },
		Color = cs(Color3.fromRGB(200, 245, 255), glow), Size = { 0, 0.25, 1, 0.6 }, Transparency = { 0, 0.3, 0.8, 0.4, 1, 1 },
		LightEmission = 0.7, Lifetime = { 1.4, 2.2 }, Rate = 16, Speed = { 1.5, 3 },
		Shape = Enum.ParticleEmitterShape.Box, Acceleration = Vector3.new(0, 2.5, 0), Drag = 0.5,
		SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top, Enabled = false,
	})
	emitter(c, {
		Name = "Pulse", Texture = T.glowBall, Color = cs(glow, Color3.fromRGB(60, 120, 255)),
		Size = { 0, 3, 0.5, 7, 1, 8 }, Transparency = { 0, 0.6, 0.5, 0.85, 1, 1 }, LightEmission = 1,
		Lifetime = 1.2, Rate = 1.3, Speed = 0, LockedToPart = true, ZOffset = -2, Enabled = false,
	})
	emitter(c, {
		Name = "Motes", Texture = T.star, Color = cs(Color3.new(1, 1, 1), glow),
		Size = { 0, 0.35, 1, 0 }, LightEmission = 1, Lifetime = { 0.8, 1.4 }, Rate = 14, Speed = { 0.5, 1.5 },
		Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1, 0), Enabled = false,
	})
	light(c, glow, 12, 1.4).Enabled = false
	speedLines(seat, glow, 8)
	-- в покое: БУРЯ — дуги молний бегают по куполу, у земли расходятся
	-- электрические кольца, редкие бирюзовые огоньки (референс владельца
	-- с молниями и кольцами вокруг колёс)
	local storm = idle(seat, "IdleStorm", Vector3.new(0, 1.4, 0))
	emitter(storm, {
		Name = "Arcs", Texture = T.fbBolt, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 20, 28 },
		Color = cs(Color3.new(1, 1, 1), glow), Size = { 0, 1.6, 1, 2.4 }, Transparency = { 0, 0.1, 0.7, 0.2, 1, 1 },
		LightEmission = 1, Lifetime = { 0.18, 0.3 }, Rate = 5, Speed = { 0, 0.5 },
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, SpreadAngle = Vector2.new(180, 180),
		Rotation = { 0, 360 }, RotSpeed = { -30, 30 }, Enabled = true,
	})
	local ring = idle(seat, "IdleRings", Vector3.new(0, -2.3, 0))
	emitter(ring, {
		Name = "Rings", Texture = T.fbRing, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 6, 8 },
		Color = cs(glow, Color3.fromRGB(80, 140, 255)), Size = { 0, 3, 1, 8 }, Transparency = { 0, 0.45, 1, 1 },
		LightEmission = 1, Lifetime = { 0.9, 1.1 }, Rate = 0.9, Speed = 0, LockedToPart = true,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Enabled = true,
	})
	emitter(storm, {
		Name = "Glow", Texture = T.star, Color = cs(Color3.new(1, 1, 1), glow), Size = { 0, 0.3, 1, 0 },
		LightEmission = 1, Lifetime = { 0.8, 1.4 }, Rate = 5, Speed = { 0.4, 1 }, Shape = Enum.ParticleEmitterShape.Sphere,
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.8, 0), Enabled = true,
	})
end

-- 3 · OCTOPUS — чернильные клубы позади, пузыри, лиловые искры.
AURAS[3] = function(model, seat, spec)
	local ink = Color3.fromRGB(70, 30, 110)
	local back = att(seat, "AuraBack", Vector3.new(0, 0.8, 2.4))
	emitter(back, {
		Name = "Ink", Texture = T.fbSmokeGray, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 8, 12 },
		Color = cs(ink, Color3.fromRGB(20, 8, 36)), Size = { 0, 1.2, 1, 4.2 }, Transparency = { 0, 0.35, 0.6, 0.6, 1, 1 },
		Lifetime = { 1.0, 1.7 }, Rate = 8, Speed = { 2, 4 }, SpreadAngle = Vector2.new(45, 45),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 0.8, 0), Drag = 1.5,
		RotSpeed = { -40, 40 }, Rotation = { 0, 360 }, Enabled = false,
	})
	local c = att(seat, "AuraCenter", Vector3.new(0, 0.6, 0))
	emitter(c, {
		Name = "Bubbles", Texture = T.fbBubbles, Flipbook = 8, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 12, 16 },
		Color = cs(Color3.fromRGB(230, 210, 255), Color3.fromRGB(180, 140, 255)), Size = { 0, 0.2, 1, 0.5 }, Transparency = { 0, 0.3, 1, 1 },
		LightEmission = 0.6, Lifetime = { 1.2, 2.0 }, Rate = 12, Speed = { 1.5, 3 }, Shape = Enum.ParticleEmitterShape.Box,
		Acceleration = Vector3.new(0, 2.5, 0), SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top, Enabled = false,
	})
	emitter(c, {
		Name = "Sparks", Texture = T.star4, Color = cs(Color3.new(1, 1, 1), Color3.fromRGB(200, 120, 255)),
		Size = { 0, 0.6, 1, 0 }, LightEmission = 1, Lifetime = { 0.6, 1.0 }, Rate = 8, Speed = { 1, 3 },
		Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), RotSpeed = { -180, 180 }, Enabled = false,
	})
	light(c, Color3.fromRGB(170, 100, 255), 11, 1.1).Enabled = false
	speedLines(seat, Color3.fromRGB(190, 130, 255), 8)
	-- в покое: ДВА СИФОНА-ДВИГАТЕЛЯ — осьминог и есть реактивный: две
	-- струи водяной дымки назад из-под мантии с бирюзовым ядром (референс
	-- владельца с двигателями), плюс редкие пузыри
	for _, side in ipairs({ -1, 1 }) do
		local jet = idle(seat, side < 0 and "IdleJetL" or "IdleJetR", Vector3.new(side * 0.9, 0.2, 2.0))
		emitter(jet, {
			Name = "Jet", Texture = T.softBar, Color = cs(Color3.fromRGB(120, 240, 255), Color3.fromRGB(90, 60, 200)),
			Size = { 0, 0.35, 0.3, 0.6, 1, 0.1 }, Squash = { 0, 2.5, 1, 4 }, Orientation = Enum.ParticleOrientation.VelocityParallel,
			Transparency = { 0, 0.2, 0.6, 0.45, 1, 1 }, LightEmission = 0.9, Lifetime = { 0.35, 0.55 }, Rate = 10,
			Speed = { 6, 9 }, SpreadAngle = Vector2.new(6, 6), EmissionDirection = Enum.NormalId.Back, Enabled = true,
		})
		emitter(jet, {
			Name = "Core", Texture = T.glowBall, Color = Color3.fromRGB(150, 240, 255), Size = { 0, 0.55, 1, 0.4 },
			Transparency = { 0, 0.3, 1, 0.6 }, LightEmission = 1, Lifetime = 0.5, Rate = 2, Speed = 0, LockedToPart = true, Enabled = true,
		})
	end
	local slow = idle(seat, "IdleBubbles", Vector3.new(0, 0.8, 0))
	emitter(slow, {
		Name = "Bubbles", Texture = T.fbBubbles, Flipbook = 8, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 12, 16 },
		Color = cs(Color3.fromRGB(230, 210, 255), Color3.fromRGB(180, 140, 255)), Size = { 0, 0.2, 1, 0.45 }, Transparency = { 0, 0.4, 1, 1 },
		LightEmission = 0.6, Lifetime = { 1.4, 2.2 }, Rate = 3, Speed = { 1, 2 }, Shape = Enum.ParticleEmitterShape.Box,
		Acceleration = Vector3.new(0, 2, 0), SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top, Enabled = true,
	})
end

-- 4 · VALKYRIE — золотые перья, лучи света, искры, золотая лампа.
AURAS[4] = function(model, seat, spec)
	local gold = Color3.fromRGB(255, 214, 110)
	local c = att(seat, "AuraCenter", Vector3.new(0, 2.2, 0))
	emitter(c, {
		Name = "Feathers", Texture = T.feather, Color = cs(Color3.fromRGB(255, 245, 210), gold),
		Size = { 0, 0.9, 1, 0.8 }, Transparency = { 0, 0.5, 0.15, 0, 0.8, 0.1, 1, 1 }, LightEmission = 0.5,
		Lifetime = { 1.6, 2.4 }, Rate = 10, Speed = { 2, 4 }, Shape = Enum.ParticleEmitterShape.Sphere,
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -2.2, 0), Drag = 1.8,
		RotSpeed = { -160, 160 }, Rotation = { 0, 360 }, Enabled = false,
	})
	emitter(c, {
		Name = "Rays", Texture = T.rays, Color = cs(Color3.fromRGB(255, 240, 190), gold),
		Size = { 0, 5, 0.5, 11, 1, 13 }, Transparency = { 0, 0.7, 0.4, 0.35, 1, 1 }, LightEmission = 1,
		Lifetime = 1.4, Rate = 1.2, Speed = 0, LockedToPart = true, ZOffset = -2.5,
		RotSpeed = { 25, 25 }, Rotation = { 0, 360 }, Enabled = false,
	})
	emitter(c, {
		Name = "Sparkle", Texture = T.star4, Color = cs(Color3.new(1, 1, 1), gold),
		Size = { 0, 0.9, 0.4, 0.7, 1, 0 }, LightEmission = 1, Lifetime = { 0.6, 1.1 }, Rate = 18, Speed = { 1, 3 },
		Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1.5, 0),
		RotSpeed = { -120, 120 }, Enabled = false,
	})
	light(c, gold, 13, 1.5).Enabled = false
	speedLines(seat, gold, 10)
	-- в покое: ЗОЛОТАЯ ПЫЛЬ — облако золотых пылинок, медленно всплывающих
	-- вокруг всего велосипеда, и мягкое сияние (референс владельца)
	local dust = idle(seat, "IdleDust", Vector3.new(0, 0.6, 0))
	emitter(dust, {
		Name = "Dust", Texture = T.star, Color = cs(Color3.fromRGB(255, 240, 190), gold), Size = { 0, 0, 0.3, 0.32, 1, 0 },
		Transparency = { 0, 0.3, 1, 0.5 }, LightEmission = 1, Lifetime = { 1.6, 2.6 }, Rate = 16, Speed = { 0.3, 0.9 },
		Shape = Enum.ParticleEmitterShape.Box, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.6, 0),
		Drag = 0.5, RotSpeed = { -90, 90 }, Enabled = true,
	})
	emitter(dust, {
		Name = "Halo", Texture = T.glowBall, Color = cs(gold, Color3.fromRGB(255, 170, 60)), Size = { 0, 5, 0.5, 6.5, 1, 5 },
		Transparency = { 0, 0.88, 0.5, 0.8, 1, 0.88 }, LightEmission = 1, Lifetime = 2, Rate = 0.5, Speed = 0, LockedToPart = true, ZOffset = -3, Enabled = true,
	})
end

-- 5 · SCORPION — яд с жала, красные искры, багровый дым, песок из-под
-- колёс, красная лампа.
AURAS[5] = function(model, seat, spec)
	local red = Color3.fromRGB(255, 60, 50)
	local venom = Color3.fromRGB(190, 255, 70)
	local tail = att(seat, "AuraTail", Vector3.new(0, 4.4, 2.2))
	emitter(tail, {
		Name = "Venom", Texture = T.pill, Color = cs(venom, Color3.fromRGB(120, 200, 40)),
		Size = { 0, 0.2, 1, 0.14 }, Squash = { 0, 1.6, 1, 2.4 }, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Transparency = { 0, 0.1, 1, 0.5 }, LightEmission = 0.8, Lifetime = { 0.5, 0.8 }, Rate = 4, Speed = { 0.5, 1.5 },
		SpreadAngle = Vector2.new(20, 20), EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -26, 0), Enabled = false,
	})
	emitter(tail, {
		Name = "VenomGlow", Texture = T.glowBall, Color = venom, Size = { 0, 0.9, 0.5, 1.4, 1, 0.9 },
		Transparency = { 0, 0.5, 0.5, 0.35, 1, 0.6 }, LightEmission = 1, Lifetime = 0.8, Rate = 1.25, Speed = 0, LockedToPart = true, Enabled = false,
	})
	local c = att(seat, "AuraCenter", Vector3.new(0, 1.2, 0))
	emitter(c, {
		Name = "Smoke", Texture = T.fbSmokeGray, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 8, 12 },
		Color = cs(Color3.fromRGB(120, 20, 30), Color3.fromRGB(30, 8, 12)), Size = { 0, 1.2, 1, 3.8 }, Transparency = { 0, 0.4, 0.6, 0.65, 1, 1 },
		Lifetime = { 1.0, 1.6 }, Rate = 8, Speed = { 1, 2.5 }, Shape = Enum.ParticleEmitterShape.Box,
		SpreadAngle = Vector2.new(40, 40), EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 1.2, 0), Drag = 1.2,
		RotSpeed = { -40, 40 }, Rotation = { 0, 360 }, Enabled = false,
	})
	emitter(c, {
		Name = "Sparks", Texture = T.ember, Color = cs(Color3.fromRGB(255, 200, 120), red),
		Size = { 0, 0.3, 1, 0 }, LightEmission = 1, Lifetime = { 0.5, 0.9 }, Rate = 18, Speed = { 3, 7 },
		Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -6, 0), Drag = 1, Enabled = false,
	})
	local ground = att(seat, "AuraGround", Vector3.new(0, -2.4, 1.6))
	emitter(ground, {
		Name = "Sand", Texture = T.fbSmoke, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 12, 16 },
		Color = cs(Color3.fromRGB(180, 150, 110), Color3.fromRGB(120, 100, 80)), Size = { 0, 0.8, 1, 2.6 }, Transparency = { 0, 0.4, 1, 1 },
		Lifetime = { 0.6, 1.0 }, Rate = 10, Speed = { 3, 6 }, SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, 1.5, 0), Drag = 2, RotSpeed = { -50, 50 }, Enabled = false,
	})
	light(c, red, 12, 1.4).Enabled = false
	speedLines(seat, red, 12)
	-- в покое: ЖАЛО ГОРИТ — на аттачменте StingerTip (его ставит BikeDecor
	-- на корпусе) искры, язычок пламени и пульс свечения; глаза тлеют.
	-- Референс владельца: светящееся жало с искрами и огнём.
	local sting = model:FindFirstChild("StingerTip", true)
	if sting and sting:IsA("Attachment") then
		sting:SetAttribute("Idle", true)
		emitter(sting, {
			Name = "Sparks", Texture = T.ember, Color = cs(Color3.fromRGB(255, 220, 140), red), Size = { 0, 0.22, 1, 0 },
			LightEmission = 1, Lifetime = { 0.5, 0.9 }, Rate = 9, Speed = { 1.5, 3.5 }, SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -5, 0), Drag = 1, Enabled = true,
		})
		emitter(sting, {
			Name = "Flame", Texture = T.fire, Color = cs(Color3.fromRGB(255, 120, 60), red), Size = { 0, 0.5, 1, 0.15 },
			Transparency = { 0, 0.15, 1, 1 }, LightEmission = 1, Lifetime = { 0.25, 0.4 }, Rate = 14, Speed = { 1, 2 },
			SpreadAngle = Vector2.new(12, 12), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 4, 0), Enabled = true,
		})
		emitter(sting, {
			Name = "Glow", Texture = T.glowBall, Color = red, Size = { 0, 0.9, 0.5, 1.5, 1, 0.9 },
			Transparency = { 0, 0.5, 0.5, 0.3, 1, 0.6 }, LightEmission = 1, Lifetime = 0.7, Rate = 1.4, Speed = 0, LockedToPart = true, Enabled = true,
		})
	end
	for _, name in ipairs({ "EyeL", "EyeR" }) do
		local eye = model:FindFirstChild(name, true)
		if eye and eye:IsA("Attachment") then
			eye:SetAttribute("Idle", true)
			emitter(eye, {
				Name = "EyeGlow", Texture = T.glowBall, Color = red, Size = { 0, 0.5, 0.5, 0.8, 1, 0.5 },
				Transparency = { 0, 0.55, 0.5, 0.35, 1, 0.6 }, LightEmission = 1, Lifetime = 0.9, Rate = 1.1, Speed = 0, LockedToPart = true, Enabled = true,
			})
		end
	end
	-- редкие угли из-под панциря — тлеет и без седока
	local coals = idle(seat, "IdleCoals", Vector3.new(0, 0.4, 0.4))
	emitter(coals, {
		Name = "Coals", Texture = T.ember, Color = cs(Color3.fromRGB(255, 160, 80), Color3.fromRGB(120, 20, 20)), Size = { 0, 0.2, 1, 0 },
		LightEmission = 1, Lifetime = { 0.8, 1.3 }, Rate = 3, Speed = { 0.5, 1.5 }, Shape = Enum.ParticleEmitterShape.Box,
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1.2, 0), Enabled = true,
	})
end

-- Строит ауру на велосипеде: эмиттеры выключены, включает Pedals на клиенте.
-- Аттачменты помечены атрибутом Aura — по нему клиент их и находит.
function FX.bikeAura(model: Model, seat: BasePart, spec)
	local build = AURAS[spec.id] or AURAS[0]
	local before = {}
	for _, c in ipairs(seat:GetChildren()) do before[c] = true end
	build(model, seat, spec)
	for _, c in ipairs(seat:GetChildren()) do
		if c:IsA("Attachment") and not before[c] then c:SetAttribute("Aura", true) end
	end
end

-- Включить/выключить всё, что аура повесила на седло (эмиттеры и лампы).
function FX.setAura(seat: BasePart, on: boolean)
	for _, a in ipairs(seat:GetChildren()) do
		if a:IsA("Attachment") and a:GetAttribute("Aura") and not a:GetAttribute("Idle") then
			for _, e in ipairs(a:GetChildren()) do
				if e:IsA("ParticleEmitter") or e:IsA("PointLight") then e.Enabled = on end
			end
		end
	end
end

-- Эффекты покоя всей модели (аттачменты Idle — на седле и на корпусе):
-- Pedals гасит их у чужого пустого велосипеда вместе с деталями.
function FX.setIdle(model: Model, on: boolean)
	for _, a in ipairs(model:GetDescendants()) do
		if a:IsA("Attachment") and a:GetAttribute("Idle") then
			for _, e in ipairs(a:GetChildren()) do
				if e:IsA("ParticleEmitter") then e.Enabled = on end
			end
		end
	end
end

----------------------------------------------------------------
-- БИТА. Слэш — Trail между двумя аттачментами вдоль ствола (от середины
-- к торцу): выключен в покое, каждый клиент включает его на время замаха
-- (Fx.luau по атрибуту Swing, свой — по нажатию). Плюс огонь на торце
-- у уровней 2–4: уровень должен быть виден в чужих руках и в покое.
-- Ручка стоит стоймя (BAT_UP): бита лежит вдоль +Y ручки.
----------------------------------------------------------------
local BAT = {
	[0] = { slash = Color3.fromRGB(255, 250, 230), alpha = 0.55, width = 0.85, life = 0.16, bright = 1 },
	[1] = { slash = Color3.fromRGB(255, 240, 200), alpha = 0.45, width = 0.9, life = 0.18, bright = 1 },
	[2] = { slash = Color3.fromRGB(230, 240, 255), alpha = 0.2, width = 1, life = 0.2, bright = 1.6, tip = "steel" },
	[3] = { slash = Color3.fromRGB(255, 90, 60), alpha = 0.1, width = 1.1, life = 0.24, bright = 2, tip = "red", texture = T.flames },
	[4] = { slash = Color3.fromRGB(255, 220, 90), alpha = 0.05, width = 1.2, life = 0.26, bright = 2.2, tip = "gold", texture = T.energy },
	[5] = { slash = Color3.fromRGB(200, 120, 255), alpha = 0.0, width = 1.3, life = 0.3, bright = 2.4, tip = nil, texture = T.plasma },
}

function FX.bat(tool: Tool, handle: BasePart, level: number, minY: number, maxY: number, thick: number)
	local p = BAT[math.clamp(level or 0, 0, 5)]
	local len = maxY - minY
	local a0 = att(handle, "SlashA", Vector3.new(0, minY + len * 0.42, 0))
	local a1 = att(handle, "SlashB", Vector3.new(0, maxY + 0.15, 0))
	local t = trail(a0, a1, {
		Name = "Slash", Enabled = false,
		Color = cs(Color3.new(1, 1, 1), p.slash),
		Transparency = { 0, p.alpha, 0.5, p.alpha + 0.25, 1, 1 },
		WidthScale = { 0, p.width, 1, 0.3 },
		Lifetime = p.life, LightEmission = 1, Brightness = p.bright,
		Texture = p.texture or T.wideBar, TextureMode = Enum.TextureMode.Stretch, TextureLength = 1,
		MinLength = 0.05,
	})
	t.Parent = handle
	if p.tip then
		local tip = att(handle, "BatTip", Vector3.new(0, maxY - 0.2, 0))
		if p.tip == "steel" then
			emitter(tip, {
				Name = "Glint", Texture = T.star4c, Color = Color3.new(1, 1, 1), Size = { 0, 0, 0.4, 0.7, 1, 0 },
				Transparency = { 0, 0.3, 1, 0.3 }, LightEmission = 1, Lifetime = { 0.35, 0.5 }, Rate = 2.5, Speed = 0,
				Shape = Enum.ParticleEmitterShape.Box, RotSpeed = { -60, 60 }, Enabled = true,
			})
		elseif p.tip == "red" then
			emitter(tip, {
				Name = "Heat", Texture = T.fire, Color = cs(Color3.fromRGB(255, 200, 120), Color3.fromRGB(255, 60, 30)),
				Size = { 0, 0.55, 1, 0.1 }, Transparency = { 0, 0.3, 1, 1 }, LightEmission = 1, Lifetime = { 0.3, 0.5 }, Rate = 14,
				Speed = { 0.5, 1.5 }, Shape = Enum.ParticleEmitterShape.Box, Acceleration = Vector3.new(0, 3, 0), Enabled = true,
			})
			emitter(tip, {
				Name = "Embers", Texture = T.ember, Color = cs(Color3.fromRGB(255, 180, 90), Color3.fromRGB(255, 60, 30)),
				Size = { 0, 0.22, 1, 0 }, LightEmission = 1, Lifetime = { 0.4, 0.8 }, Rate = 8, Speed = { 1, 3 },
				SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1.5, 0), Enabled = true,
			})
			light(tip, Color3.fromRGB(255, 90, 50), 7, 0.8)
		elseif p.tip == "gold" then
			emitter(tip, {
				Name = "Sparkle", Texture = T.star4, Color = cs(Color3.new(1, 1, 1), Color3.fromRGB(255, 210, 90)),
				Size = { 0, 0.55, 0.4, 0.45, 1, 0 }, LightEmission = 1, Lifetime = { 0.5, 0.9 }, Rate = 10, Speed = { 0.8, 2 },
				Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -2, 0),
				RotSpeed = { -150, 150 }, Enabled = true,
			})
			emitter(tip, {
				Name = "Glow", Texture = T.glowBall, Color = Color3.fromRGB(255, 220, 120), Size = { 0, 1.2, 0.5, 1.8, 1, 1.2 },
				Transparency = { 0, 0.6, 0.5, 0.45, 1, 0.6 }, LightEmission = 1, Lifetime = 1, Rate = 1, Speed = 0, LockedToPart = true, Enabled = true,
			})
			light(tip, Color3.fromRGB(255, 200, 90), 8, 0.9)
		end
	end
end

-- Включить слэш на время замаха. Зовёт клиент.
function FX.slash(tool: Tool, seconds: number)
	local h = tool:FindFirstChild("Handle")
	local t = h and h:FindFirstChild("Slash")
	if not t then return end
	t.Enabled = true
	task.delay(seconds, function()
		if t.Parent then t.Enabled = false end
	end)
end

----------------------------------------------------------------
-- ВСПЫШКИ УДАРОВ. Зовёт клиент по атрибуту HitFx на жертве (сервер пишет
-- «kind:время»); каждый клиент рисует у себя: эмиттер на 0.25 с с высокой
-- Rate, потом гаснет и сносится Debris — Emit() с сервера не реплицируется,
-- а атрибут приходит всем один раз.
----------------------------------------------------------------
local function flash(a: Attachment, p, seconds: number)
	local e = emitter(a, p)
	e.Enabled = true
	task.delay(seconds, function() if e.Parent then e.Enabled = false end end)
	return e
end

local HITS = {}

-- бита: белые звёзды, три полосы и ударное кольцо; цвет — уровень биты
HITS.bat = function(a, color)
	color = color or Color3.fromRGB(255, 240, 200)
	flash(a, { Name = "Ring", Texture = T.fbRing, Flipbook = 4, FlipbookFramerate = { 28, 28 }, Color = cs(Color3.new(1, 1, 1), color),
		Size = { 0, 2.5, 1, 6 }, Transparency = { 0, 0.2, 1, 1 }, LightEmission = 1, Lifetime = 0.35, Rate = 12, Speed = 0, LockedToPart = true }, 0.1)
	flash(a, { Name = "Slashes", Texture = T.slashes3, Color = Color3.new(1, 1, 1), Size = { 0, 2.5, 1, 4.5 },
		Transparency = { 0, 0, 0.6, 0.2, 1, 1 }, LightEmission = 1, Lifetime = 0.22, Rate = 12, Speed = 0, Rotation = { 0, 360 }, LockedToPart = true }, 0.1)
	flash(a, { Name = "Stars", Texture = T.star4, Color = cs(Color3.new(1, 1, 1), color), Size = { 0, 0.9, 1, 0 }, LightEmission = 1,
		Lifetime = { 0.4, 0.7 }, Rate = 90, Speed = { 8, 16 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -20, 0),
		Drag = 2, RotSpeed = { -300, 300 } }, 0.12)
end

-- тазер: молнии по телу и жёлтые искры
HITS.taser = function(a)
	local y = Color3.fromRGB(255, 240, 90)
	flash(a, { Name = "Bolts", Texture = T.fbBolt, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 24, 32 },
		Color = cs(Color3.new(1, 1, 1), y), Size = { 0, 3.5, 1, 4.5 }, Transparency = { 0, 0.1, 0.8, 0.2, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.3, 0.5 }, Rate = 30, Speed = 0, Shape = Enum.ParticleEmitterShape.Box, Rotation = { 0, 360 }, LockedToPart = true }, 0.6)
	flash(a, { Name = "Sparks", Texture = T.star, Color = y, Size = { 0, 0.5, 1, 0 }, LightEmission = 1, Lifetime = { 0.3, 0.6 }, Rate = 80,
		Speed = { 6, 14 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -25, 0) }, 0.5)
end

-- луч замедления: иней и ледяная вспышка
HITS.ray = function(a)
	local ice = Color3.fromRGB(150, 225, 255)
	flash(a, { Name = "Burst", Texture = T.burstCyan, Color = Color3.new(1, 1, 1), Size = { 0, 2, 0.4, 5, 1, 5.5 },
		Transparency = { 0, 0.1, 0.5, 0.2, 1, 1 }, LightEmission = 1, Lifetime = 0.45, Rate = 10, Speed = 0, RotSpeed = { -90, 90 }, LockedToPart = true }, 0.1)
	flash(a, { Name = "Flakes", Texture = T.star4b, Color = cs(Color3.new(1, 1, 1), ice), Size = { 0, 0.7, 1, 0 }, LightEmission = 0.9,
		Lifetime = { 0.5, 0.9 }, Rate = 70, Speed = { 3, 8 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -6, 0),
		Drag = 2, RotSpeed = { -200, 200 } }, 0.15)
end

-- крюк: рывок — полосы скорости к ловцу
HITS.grapple = function(a)
	flash(a, { Name = "Lines", Texture = T.pill, Color = Color3.fromRGB(255, 220, 160), Size = { 0, 0.4, 1, 0.2 }, Squash = { 0, 3, 1, 5 },
		Orientation = Enum.ParticleOrientation.VelocityParallel, Transparency = { 0, 0.2, 1, 1 }, LightEmission = 0.8, Lifetime = { 0.25, 0.4 },
		Rate = 60, Speed = { 12, 20 }, SpreadAngle = Vector2.new(180, 180) }, 0.2)
end

-- гром: столб молнии сверху и жёлтая вспышка
HITS.thunder = function(a)
	local sky = Color3.fromRGB(150, 210, 255)
	local top = att(a.Parent, "ThunderTop", a.Position + Vector3.new(0, 42, 0))
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = top, a
	beam.Texture = T.lightning; beam.TextureMode = Enum.TextureMode.Wrap; beam.TextureLength = 8; beam.TextureSpeed = 3
	beam.Width0, beam.Width1 = 3.5, 2.2; beam.LightEmission = 1; beam.LightInfluence = 0; beam.FaceCamera = true; beam.Segments = 10
	beam.Color = cs(Color3.new(1, 1, 1), sky); beam.Brightness = 3
	beam.Transparency = ns(0, 0, 1, 0.2)
	beam.CurveSize0, beam.CurveSize1 = 6, -6
	beam.Parent = a.Parent
	Debris:AddItem(beam, 0.28); Debris:AddItem(top, 0.4)
	flash(a, { Name = "Burst", Texture = T.burstYellow, Color = Color3.new(1, 1, 1), Size = { 0, 3, 0.4, 7, 1, 8 },
		Transparency = { 0, 0, 0.5, 0.2, 1, 1 }, LightEmission = 1, Lifetime = 0.4, Rate = 10, Speed = 0, LockedToPart = true }, 0.1)
	flash(a, { Name = "Bolts", Texture = T.fbBolt2, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 24, 32 },
		Color = cs(Color3.new(1, 1, 1), sky), Size = { 0, 4, 1, 5 }, Transparency = { 0, 0.1, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.3, 0.5 }, Rate = 24, Speed = 0, Shape = Enum.ParticleEmitterShape.Box, Rotation = { 0, 360 }, LockedToPart = true }, 0.5)
	flash(a, { Name = "Sparks", Texture = T.star, Color = sky, Size = { 0, 0.6, 1, 0 }, LightEmission = 1, Lifetime = { 0.4, 0.8 }, Rate = 100,
		Speed = { 8, 18 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -20, 0) }, 0.2)
	local l = light(a, sky, 20, 3); Debris:AddItem(l, 0.25)
end

-- остановка времени: часовое кольцо расходится от заклинателя
HITS.timestop = function(a)
	local c = Color3.fromRGB(190, 215, 255)
	flash(a, { Name = "Circle", Texture = T.magicCircle, Color = c, Size = { 0, 4, 1, 40 }, Transparency = { 0, 0.2, 0.7, 0.5, 1, 1 },
		LightEmission = 1, Lifetime = 1.2, Rate = 10, Speed = 0.05, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		LockedToPart = true, RotSpeed = { 40, 40 }, EmissionDirection = Enum.NormalId.Top }, 0.1)
	flash(a, { Name = "Ring", Texture = T.fbRing, Flipbook = 4, FlipbookFramerate = { 20, 20 }, Color = Color3.new(1, 1, 1),
		Size = { 0, 4, 1, 60 }, Transparency = { 0, 0.3, 1, 1 }, LightEmission = 1, Lifetime = 0.8, Rate = 10, Speed = 0, LockedToPart = true }, 0.1)
end

-- лазеры калитки: красная вспышка, искры и дым — так гибнет чужак
HITS.laser = function(a)
	local red = Color3.fromRGB(255, 70, 60)
	flash(a, { Name = "Burst", Texture = T.burstRed, Color = Color3.new(1, 1, 1), Size = { 0, 3, 0.4, 7, 1, 7.5 },
		Transparency = { 0, 0, 0.5, 0.2, 1, 1 }, LightEmission = 1, Lifetime = 0.45, Rate = 10, Speed = 0, LockedToPart = true }, 0.1)
	flash(a, { Name = "Bolts", Texture = T.fbBolt, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 24, 32 },
		Color = cs(Color3.new(1, 1, 1), red), Size = { 0, 3.5, 1, 4.5 }, Transparency = { 0, 0.1, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.3, 0.5 }, Rate = 24, Speed = 0, Shape = Enum.ParticleEmitterShape.Box, Rotation = { 0, 360 }, LockedToPart = true }, 0.5)
	flash(a, { Name = "Sparks", Texture = T.ember, Color = cs(Color3.fromRGB(255, 220, 150), red), Size = { 0, 0.4, 1, 0 }, LightEmission = 1,
		Lifetime = { 0.5, 0.9 }, Rate = 90, Speed = { 6, 14 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -18, 0), Drag = 1 }, 0.25)
	flash(a, { Name = "Smoke", Texture = T.fbSmokeGray, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 10, 14 },
		Color = cs(Color3.fromRGB(60, 50, 50), Color3.fromRGB(30, 26, 30)), Size = { 0, 1.5, 1, 5 }, Transparency = { 0, 0.4, 1, 1 },
		Lifetime = { 1.2, 1.8 }, Rate = 14, Speed = { 2, 4 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 3, 0), Drag = 1.5, RotSpeed = { -40, 40 } }, 0.4)
	local l = light(a, red, 14, 2.5); Debris:AddItem(l, 0.3)
end

-- ловушка: зелёные брызги клея
HITS.trap = function(a)
	local g = Color3.fromRGB(140, 230, 86)
	flash(a, { Name = "Goo", Texture = T.puff, Color = cs(lighten(g, 0.2), g), Size = { 0, 0.6, 1, 0.2 }, Transparency = { 0, 0.1, 1, 0.6 },
		Lifetime = { 0.5, 0.8 }, Rate = 60, Speed = { 4, 9 }, SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -25, 0) }, 0.2)
	flash(a, { Name = "Ring", Texture = T.fbRing, Flipbook = 4, FlipbookFramerate = { 24, 24 }, Color = g, Size = { 0, 2, 1, 7 },
		Transparency = { 0, 0.3, 1, 1 }, LightEmission = 0.8, Lifetime = 0.4, Rate = 10, Speed = 0.05, LockedToPart = true,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top }, 0.1)
end

-- плащ: фиолетовая дымка при исчезновении
HITS.cloak = function(a)
	local v = Color3.fromRGB(190, 130, 255)
	flash(a, { Name = "Veil", Texture = T.fbSmokeGray, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 10, 14 },
		Color = cs(v, darken(v, 0.6)), Size = { 0, 1.5, 1, 4.5 }, Transparency = { 0, 0.3, 1, 1 }, LightEmission = 0.5,
		Lifetime = { 0.8, 1.3 }, Rate = 30, Speed = { 1, 3 }, Shape = Enum.ParticleEmitterShape.Box, SpreadAngle = Vector2.new(180, 180), RotSpeed = { -40, 40 } }, 0.3)
	flash(a, { Name = "Stars", Texture = T.star4, Color = cs(Color3.new(1, 1, 1), v), Size = { 0, 0.7, 1, 0 }, LightEmission = 1,
		Lifetime = { 0.5, 0.9 }, Rate = 50, Speed = { 2, 5 }, SpreadAngle = Vector2.new(180, 180), RotSpeed = { -200, 200 } }, 0.25)
end

-- Вспышка на детали. Зовёт клиент; kind — имя из HITS, color — необязательный
-- тон (у биты — цвет уровня). Всё гибнет само через две секунды.
function FX.burst(part: BasePart, kind: string, color: Color3?)
	local build = HITS[kind]
	if not build then return end
	local a = att(part, "Hit_" .. kind, Vector3.new(0, 0, 0))
	build(a, color)
	Debris:AddItem(a, 2.5)
	return a
end

----------------------------------------------------------------
-- СТАТУСЫ: звёзды над головой у оглушённого, иней у замедленного. Клиент
-- ставит по атрибутам StunUntil / SlowUntil и снимает, когда срок вышел.
----------------------------------------------------------------
function FX.status(head: BasePart, kind: string): Attachment?
	local name = "Status_" .. kind
	if head:FindFirstChild(name) then return nil end
	local a = att(head, name, Vector3.new(0, 1.3, 0))
	if kind == "stun" then
		emitter(a, {
			Name = "Stars", Texture = T.star4, Color = cs(Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 200, 60)),
			Size = { 0, 0, 0.2, 0.75, 0.8, 0.75, 1, 0 }, LightEmission = 1, Lifetime = 1.2, Rate = 5, Speed = 0,
			Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, LockedToPart = true,
			RotSpeed = { 240, 240 }, Rotation = { 0, 360 }, Enabled = true,
		})
		emitter(a, {
			Name = "Dizzy", Texture = T.arcRing, Color = Color3.fromRGB(255, 230, 120), Size = 3.2, Transparency = { 0, 0.5, 1, 0.5 },
			LightEmission = 1, Lifetime = 1, Rate = 1, Speed = 0.05, LockedToPart = true, RotSpeed = { 300, 300 },
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Enabled = true,
		})
	elseif kind == "slow" then
		a.Position = Vector3.new(0, -1.5, 0)
		emitter(a, {
			Name = "Frost", Texture = T.star4b, Color = cs(Color3.new(1, 1, 1), Color3.fromRGB(150, 225, 255)),
			Size = { 0, 0.5, 1, 0 }, LightEmission = 0.9, Lifetime = { 0.8, 1.3 }, Rate = 10, Speed = { 0.5, 1.5 },
			Shape = Enum.ParticleEmitterShape.Box, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -3, 0),
			RotSpeed = { -150, 150 }, Enabled = true,
		})
		emitter(a, {
			Name = "Mist", Texture = T.puffWhite, Color = Color3.fromRGB(200, 235, 255), Size = { 0, 1.5, 1, 3 },
			Transparency = { 0, 0.6, 1, 1 }, Lifetime = { 0.8, 1.2 }, Rate = 5, Speed = { 0.5, 1 }, Shape = Enum.ParticleEmitterShape.Box,
			SpreadAngle = Vector2.new(180, 180), RotSpeed = { -30, 30 }, Enabled = true,
		})
	end
	return a
end

function FX.clearStatus(head: BasePart, kind: string)
	local a = head:FindFirstChild("Status_" .. kind)
	if a then a:Destroy() end
end

----------------------------------------------------------------
-- ЛУЧ МЕЖДУ ДВУМЯ ПЕРСОНАЖАМИ: луч замедления, тазер, трос крюка. Строит
-- сервер (видеть должны все), живёт доли секунды. Beam, не деталь:
-- лента всегда повёрнута к камере и с текстурой, а цилиндр из неона —
-- палка.
----------------------------------------------------------------
local LINKS = {
	ray = { tex = T.softBar, len = 4, speed = 6, w = 1.6, color = Color3.fromRGB(120, 220, 255), life = 0.3, bright = 2 },
	taser = { tex = T.bolt, len = 5, speed = 12, w = 1.4, color = Color3.fromRGB(255, 240, 90), life = 0.22, bright = 2.5, curve = 3 },
	grapple = { tex = T.chain, len = 1.6, speed = 0, w = 0.55, color = Color3.fromRGB(210, 200, 180), life = 0.45, bright = 1, emission = 0.2 },
}

function FX.link(from: BasePart, to: BasePart, kind: string)
	local p = LINKS[kind]
	if not p then return end
	local a0 = att(from, "Link0", Vector3.new(0, 0.8, 0))
	local a1 = att(to, "Link1", Vector3.new(0, 0.3, 0))
	local b = Instance.new("Beam")
	b.Name = "Link_" .. kind
	b.Attachment0, b.Attachment1 = a0, a1
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = p.tex, Enum.TextureMode.Wrap, p.len, p.speed
	b.Width0, b.Width1 = p.w, p.w * 0.8
	b.Color = cs(Color3.new(1, 1, 1), p.color)
	b.Transparency = ns(0, 0, 0.8, 0.1, 1, 0.5)
	b.LightEmission, b.LightInfluence, b.FaceCamera, b.Brightness = p.emission or 1, 0, true, p.bright
	b.Segments = 10
	if p.curve then b.CurveSize0, b.CurveSize1 = p.curve, -p.curve end
	b.Parent = from
	Debris:AddItem(b, p.life); Debris:AddItem(a0, p.life + 0.1); Debris:AddItem(a1, p.life + 0.1)
	return b
end

-- Цвет уровня биты — один на GearModels (ствол), слэш и вспышку удара.
local BAT_COLOR = {
	[0] = Color3.fromRGB(255, 250, 230), [1] = Color3.fromRGB(255, 240, 200), [2] = Color3.fromRGB(230, 240, 255),
	[3] = Color3.fromRGB(255, 90, 60), [4] = Color3.fromRGB(255, 220, 90), [5] = Color3.fromRGB(200, 120, 255),
}
function FX.batColor(level: number?): Color3
	return BAT_COLOR[math.clamp(level or 0, 0, 5)]
end

return FX
