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
	-- УДАРЫ, СТАТУСЫ, ПОГОДА (18 сентября 2026) — из паков владельца
	-- (Particle effects by L0stCompass, VFX PACK Euphoric, Blue's kit,
	-- PDS Decals; лежат в workspace.VFXPacks). Каждая строка — то, что было
	-- видно на плите, id публичные. Мультяшные, cel-shaded: под детскую игру.
	hitStar = "rbxassetid://8096224517",     -- шипастая звезда-взрыв (HitEffect)
	hitCircle = "rbxassetid://8096254696",   -- тонкое кольцо удара
	hitBeams = "rbxassetid://8096273877",    -- лучи удара веером
	hitTraces = "rbxassetid://8099322194",   -- чёрточки разлёта (VelocityParallel)
	ringSoft = "rbxassetid://1084991215",    -- мягкое расходящееся кольцо (HitEff2)
	speedLines = "rbxassetid://6820680001",  -- аниме-спидлайны, чёрные
	starCartoon = "rbxassetid://244221535",  -- толстая 4-лучевая звезда с обводкой
	twinkle = "rbxassetid://10598374841",    -- 4-лучевая «твинкл», сжимается Squash-ом
	coreStar = "rbxassetid://1084970835",    -- звёздочка-ядро (Squash −1→1 — мигание)
	rayLine = "rbxassetid://1053548563",     -- одиночный луч (Shiny / Treasure)
	treasureRays = "rbxassetid://1084975295",-- веер лучей «сокровища»
	shinyCore = "rbxassetid://1075864321",   -- мягкий золотой шар
	star5 = "rbxassetid://1851669703",       -- пятилучевая звезда
	residue = "rbxassetid://4509687978",     -- мягкая точка (искры-остатки, ядро портала)
	boltPillar = "rbxassetid://10547286472", -- столб молнии 8×8 (LIGHTNING STRIKE A)
	boltPillar2 = "rbxassetid://10547263850",-- столб молнии 8×8 (B)
	fbBoltTall = "rbxassetid://13771290435", -- cel-столб молнии 4×4 (Lighting-01)
	fbLightning = "rbxassetid://16664675233",-- cel-разряд 4×4 (Anime Lighting-01)
	elecStar = "rbxassetid://12390081661",   -- электрическая звезда 8×8 (ELECTRICITY 04)
	elecBall = "rbxassetid://12390096354",   -- шарик разряда 8×8 (ELECTRICITY 05)
	stormDisc = "rbxassetid://16954586568",  -- энергодиск на земле с дугами
	stormDisc2 = "rbxassetid://16670162492", -- диск помельче
	stormDisc3 = "rbxassetid://16954602535", -- широкий диск, тонкие дуги
	shockBolts = "rbxassetid://1084955012",  -- разряды внутри пузыря (SHOCK BUBBLE)
	shockBubble = "rbxassetid://1084955488", -- сам пузырь
	snowflake = "rbxassetid://12389944487",  -- резная снежинка
	snowflake2 = "rbxassetid://14197923174", -- снежинка попроще
	bubble = "rbxassetid://6201773939",      -- пузырь
	fbBubblePop = "rbxassetid://12800351913",-- лопающийся пузырь 2×2
	fbSmokeCel = "rbxassetid://16669188960", -- cel-клуб пыли 4×4 (Anime Smoke-01)
	smokeDark = "rbxassetid://10180479311",  -- тёмный плотный клуб (Explosion-01)
	speck = "rbxassetid://8068783649",       -- крупинка-искра, вытянутая по скорости
	sparkStreak = "rbxassetid://6660412891", -- искра-полоса (Hit / Lvlup)
	streakOrange = "rbxassetid://6763809313",-- полоса разлёта взрыва
	debrisDot = "rbxassetid://6603835352",   -- крошка
	fbFireCel = "rbxassetid://11395089850",  -- cel-огонь 4×4 (Explosion-01 Fire1)
	fbFireCel2 = "rbxassetid://11395090403", -- cel-огонь 4×4 (Fire2)
	fbFireCel3 = "rbxassetid://11395118687", -- cel-огонь 4×4 (Fire3)
	crackFloor = "rbxassetid://16937229477", -- трещина на земле, мелкая (Crack-01 Floor1)
	crackFloor2 = "rbxassetid://16937144632",-- трещина-вспышка (Floor2)
	lavaCrack = "rbxassetid://17067057050",  -- лавовая трещина (Big-Crack-01)
	lavaCrackDark = "rbxassetid://17067103637", -- её тёмная подложка
	fbAsh = "rbxassetid://16955854038",      -- пепел 4×4
	impactRing = "rbxassetid://16957275379", -- ударное кольцо (Tornado Impact)
	windRing = "rbxassetid://16669803246",   -- кольцо вихря из линий
	windRing2 = "rbxassetid://16669903446",  -- второе кольцо вихря
	warp = "rbxassetid://14412529554",       -- сходящиеся спидлайны (Blue #21)
	shockwave = "rbxassetid://7216847765",   -- концентрическая ударная волна (Blue #11)
	charged = "rbxassetid://249902641",      -- заряженный диск
	orbitLines = "rbxassetid://10558425570", -- сфера из орбитальных линий (Pigs #15)
	hexField = "rbxassetid://11973936966",   -- гекс-сетка силового поля
	portalSmoke = "rbxassetid://11446801985",-- дымные пряди 8×8 loop (PORTAL B / VOID)
	portalStars = "rbxassetid://12250428891",-- звёзды 8×8 (PORTAL B)
	portalOutline = "rbxassetid://16951115765", -- контур портала (Portal-01)
	portalSuck = "rbxassetid://16951208736", -- «всасывание» к центру
	portalDisc = "rbxassetid://1084982817",  -- чёрный диск портала
	arcThin = "rbxassetid://8084911316",     -- тонкий серп (cresent 2 / CHARGE arcs)
	chargeDot = "rbxassetid://6865222957",   -- точка заряда
	healWave = "rbxassetid://8047533775",    -- закрученная дуга роста (Heal Wave 1)
	healWave2 = "rbxassetid://8047796070",   -- дуга роста 2
	healSpark = "rbxassetid://8611887361",   -- искра роста
	healStar = "rbxassetid://8611887703",    -- звёздочка роста
	magicRune = "rbxassetid://12781812529",  -- рунический круг (RNG-Aura-01)
	pentagon = "rbxassetid://8099267640",    -- магический пятиугольник
	circleThin = "rbxassetid://8099292743",  -- тонкая окружность
	punchInk = "rbxassetid://16678929169",   -- чернильная клякса-импакт 4×4 (Punch-02)
	punchStar = "rbxassetid://16937115673",  -- шипастая звезда-вспышка 2×2 (Punch-03)
	fbStarBlink = "rbxassetid://8733226116", -- мерцающая звезда 4×4 — ПИКСЕЛЬНЫЙ КРЕСТ, не брать (мерцание — twinkle + Squash)
	accretion = "rbxassetid://5726444189",   -- аккреционный диск чёрной дыры
	voidSmoke = "rbxassetid://11372606236",  -- чёрные размашистые пряди 4×4 (Blue #3)
	poisonSmoke = "rbxassetid://10034873151",-- ядовитый дым 8×8 loop (POISON)
	clover = "rbxassetid://14279114116",     -- четырёхлистный клевер
	fbButterfly = "rbxassetid://12800350363",-- бабочка 2×2
	crownCollide = "rbxassetid://17086022111", -- кольцо-нимб над головой (RNG-Aura-02)
	crownStars = "rbxassetid://17087151546", -- звёздная крошка нимба
	crownRay = "rbxassetid://12781800668",   -- луч нимба (Beam)
	-- ТРЕЙЛЫ И АУРЫ ВЕЛОСИПЕДОВ, второй проход (18 сентября 2026): то, чего
	-- в списке выше ещё нет (звезда-твинкл, снежинки, пузыри, диск, трещина,
	-- корона и cel-клуб берутся по именам выше — id общие)
	fluffRibbon = "rbxassetid://14191581119",  -- пушистая лента (Dust)
	starRibbon = "rbxassetid://426579110",     -- россыпь звёздочек лентой (Spark)
	boltRibbon = "rbxassetid://1277447946",    -- молния-кружево лентой (Void)
	lavaRibbon = "rbxassetid://12781828706",   -- жидкая лавовая лента (Lava-01)
	lavaRibbon2 = "rbxassetid://12781780964",  -- лава, второй рисунок
	rayFan2 = "rbxassetid://17087331428",      -- второй веер лучей короны, тоньше (Beam)
	runeFloor = "rbxassetid://16956569427",    -- руны на полу (RNG-Aura-01)
	runeFloor3 = "rbxassetid://16956497860",   -- руны, третий рисунок
	fbCelFlame = "rbxassetid://16676455805",   -- cel-язык пламени 4×4 (Fire-Aura-01)
	fbCelWater = "rbxassetid://16664715772",   -- cel-всплеск воды 4×4 (Water-Aura-01)
	fbCelFire = "rbxassetid://13818306392",    -- cel-огонь 4×4 (Lava-01)
	fireSpecks = "rbxassetid://11187840108",   -- искры лавы
	fbCelSmoke2 = "rbxassetid://13414392494",  -- растворяющийся cel-клуб 4×4
	fbFlameJet = "rbxassetid://12782553831",   -- струя огнемёта 4×4 (Flamethrower-01)
	fbArcSlash = "rbxassetid://11189077263",   -- серп-свуш 2×2 (F - ARC SLASHES 02)
	maple = "rbxassetid://915916073",          -- кленовый лист
	petal = "rbxassetid://6602413638",         -- лепесток
	starPop = "rbxassetid://14006783533",      -- звезда-шар у основания короны (RNG-Aura-02)
	-- ТРЕЙЛЫ 6–8 (20 сентября 2026): два id из Burrow.mark (GlintRing /
	-- GlintPulse), проверены декалями на зелёной плите — фон прозрачный
	chevrons = "rbxassetid://14051022203",     -- шевроны «»»» — бегут вдоль ленты (нимб Halo)
	ringGlow = "rbxassetid://8271495905",      -- мягкое кольцо с ПРОЗРАЧНЫМ фоном (ringSoft выше — с чёрным)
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

-- Лента Trail между двумя аттачментами по таблице свойств (слэш биты,
-- ленты трейла). Зовётся ribbonTrail, а не trail: имя trail у экспорта
-- FX.trail (строитель трейла за спиной), и одноимённый локальный хелпер
-- давал TypeError на переопределении.
local function ribbonTrail(a0: Attachment, a1: Attachment, p: { [string]: any }): Trail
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
FX.trailRibbon = ribbonTrail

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
	local a0 = att(folder, "TrailTop", Vector3.new(p.side or 0, TOP * (p.height or 1), BACK + (p.back or 0)))
	local a1 = att(folder, "TrailBottom", Vector3.new(p.side or 0, BOTTOM * (p.height or 1), BACK + (p.back or 0)))
	a0.Parent, a1.Parent = torso, torso
	local t = ribbonTrail(a0, a1, {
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

-- ВТОРОЙ ПРОХОД (18 сентября 2026; владелец: «улучши трейлы, удели большое
-- внимание спецэффектам — как в топовых играх»). Лестница стала круче:
-- у каждого трейла свой «знак» на земле или за спиной, которого нет
-- у предыдущего, и слоёв на два-три больше. Что общего у всех пяти:
--   • ленты — две-три, разной ширины и текстуры (тело + фактура + ядро),
--     LightEmission ≤ 0.45 (аддитив на светлой траве выбеливает цвет);
--   • ОРЕОЛ за спиной — LockedToPart с отрицательным ZOffset: рисуется
--     позади силуэта с любой стороны, и бегун читается «в ауре»;
--   • СЛЕД НА ЗЕМЛЕ — плоские частицы (VelocityPerpendicular, Speed ≈ 0,
--     не Locked) рождаются у ног и остаются лежать, где бегун пробежал:
--     ледяные кольца, выжженные трещины, руны — только на бегу (Run);
--   • всё крупнее, чем кажется правильным за столом (правило стен):
--     звезда 1.4, снежинка 1.0, руна 3.6 — с полусотни студов иначе мошкара.
-- Аттачмент у самой земли: пол на −3.2 от UpperTorso (промерено по ригу
-- R15 в Edit, персонаж 5.5), плоское кладётся на −3.05.
local GROUND = -3.05

-- Плоский знак на земле под ногами: рождается у ног, лежит горизонтально
-- и остаётся на месте — так бегун оставляет след. Только на бегу.
local function groundMark(a: Attachment, p: { [string]: any }): ParticleEmitter
	local e = emitter(a, {
		Name = p.Name, Texture = p.Texture, Color = p.Color, LightEmission = p.LightEmission or 1,
		Size = p.Size, Transparency = p.Transparency or { 0, 1, 0.15, 0.1, 0.6, 0.2, 1, 1 },
		Lifetime = p.Lifetime or { 0.8, 1.1 }, Rate = p.Rate, Speed = 0.02,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
		Rotation = p.Rotation or { 0, 360 }, RotSpeed = p.RotSpeed or 0, ZOffset = 0.05,
		Flipbook = p.Flipbook, FlipbookMode = p.FlipbookMode, FlipbookFramerate = p.FlipbookFramerate, Enabled = false,
	})
	e:SetAttribute("Run", true)
	return e
end

-- Ореол за спиной: одна крупная картинка, прибитая к торсу, позади силуэта.
local function halo(a: Attachment, p: { [string]: any }): ParticleEmitter
	return emitter(a, {
		Name = p.Name or "Halo", Texture = p.Texture, Color = p.Color, LightEmission = p.LightEmission or 1,
		Size = p.Size, Transparency = p.Transparency or { 0, 1, 0.2, 0.35, 0.7, 0.45, 1, 1 },
		Lifetime = p.Lifetime or 1.5, Rate = p.Rate or 0.8, Speed = 0, LockedToPart = true, ZOffset = p.ZOffset or -1.6,
		RotSpeed = p.RotSpeed or 0, Rotation = p.Rotation or { 0, 360 }, Squash = p.Squash, Enabled = true,
	})
end

local TRAILS = {}

-- 1 · DUST — пушистая бежевая лента, плотные мультяшные клубы пыли из-под
-- ног, крошка и редкие листья, поднятые бегом. Первая покупка, читается
-- скромно, но уже читается: прежняя пыль (мягкий puff) с полусотни студов
-- не была видна вовсе — cel-клуб плотнее и держит форму.
TRAILS[1] = function(folder, torso, spec)
	ribbon(folder, torso, spec, { texture = T.fluffRibbon, texLen = 4, alpha = { 0, 0.25, 0.5, 0.55, 1, 1 }, emission = 0.15, life = 0.8, height = 1.1,
		color = cs(lighten(spec.color, 0.25), spec.color), width = { 0, 1, 1, 0.35 } })
	ribbon(folder, torso, spec, { name = "Body", texture = "", alpha = { 0, 0.6, 0.5, 0.85, 1, 1 }, emission = 0.1, life = 0.6, height = 0.7, back = 0.08,
		color = cs(lighten(spec.color, 0.5), spec.color) })
	local feet = backAt(folder, torso, "FxFeet", Vector3.new(0, -2.3, 0.6))
	emitter(feet, {
		Name = "Dust", Texture = T.fbSmokeCel, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 14, 18 },
		Color = cs(lighten(spec.color, 0.2), spec.color),
		Size = { 0, 1.0, 0.4, 2.6, 1, 3.4 }, Transparency = { 0, 0.15, 0.5, 0.4, 1, 1 },
		Lifetime = { 0.8, 1.1 }, Rate = 14, Speed = { 2, 4 }, SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 2, 0), Drag = 2.5,
		RotSpeed = { -40, 40 }, Rotation = { 0, 360 }, Enabled = false,
	}):SetAttribute("Run", true)
	emitter(feet, {
		Name = "Grit", Texture = T.fbRocks, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = darken(spec.color, 0.45), Size = { 0, 0.3, 1, 0.18 }, Transparency = { 0, 0, 0.8, 0.2, 1, 1 },
		Lifetime = { 0.4, 0.7 }, Rate = 10, Speed = { 6, 10 }, SpreadAngle = Vector2.new(35, 35),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -28, 0), Enabled = false,
	}):SetAttribute("Run", true)
	-- листья, поднятые бегом: кружат и опадают за спиной
	emitter(feet, {
		Name = "Leaves", Texture = T.maple, Color = cs(Color3.fromRGB(190, 150, 70), Color3.fromRGB(120, 130, 60)),
		Size = { 0, 0.5, 1, 0.45 }, Transparency = { 0, 0.3, 0.2, 0, 0.8, 0.1, 1, 1 },
		Lifetime = { 1.0, 1.6 }, Rate = 3, Speed = { 3, 6 }, SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -3, 0), Drag = 2,
		RotSpeed = { -240, 240 }, Rotation = { 0, 360 }, Enabled = false,
	}):SetAttribute("Run", true)
end

-- 2 · SPARK — золотая лента с россыпью звёздочек, толстые мультяшные
-- звёзды со спины, редкие крупные «твинклы» (их видно с другого конца
-- аллеи), золотой шар-ореол за спиной и золотая крошка из-под ног.
TRAILS[2] = function(folder, torso, spec)
	ribbon(folder, torso, spec, { name = "Body", texture = "", emission = 0.45, life = 0.85, height = 0.85, back = 0.1, bright = 1.1,
		color = cs(lighten(spec.color, 0.25), spec.color), alpha = { 0, 0.45, 0.5, 0.75, 1, 1 } })
	ribbon(folder, torso, spec, { texture = T.starRibbon, texLen = 2.5, emission = 0.45, life = 0.95, height = 1.15, bright = 1.2,
		color = cs(0, Color3.fromRGB(255, 245, 190), 0.4, spec.color, 1, Color3.fromRGB(230, 140, 30)), alpha = { 0, 0.05, 0.6, 0.35, 1, 1 }, width = { 0, 1, 1, 0.4 } })
	ribbon(folder, torso, spec, { name = "Core", texture = T.energy, texLen = 3, height = 0.5, back = 0.05, color = cs(Color3.new(1, 1, 1), lighten(spec.color, 0.5)), alpha = { 0, 0.1, 1, 1 }, life = 0.5, emission = 0.45 })
	local back = backAt(folder, torso, "FxBack", Vector3.new(0, 0, 1.3))
	emitter(back, {
		Name = "Stars", Texture = T.starCartoon, Color = cs(lighten(spec.color, 0.3), spec.color),
		Size = { 0, 1.7, 0.3, 1.3, 1, 0 }, Transparency = { 0, 0, 0.7, 0.05, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.5, 0.9 }, Rate = 22, Speed = { 2, 5 }, SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -6, 0), Drag = 1,
		RotSpeed = { -180, 180 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Sparks", Texture = T.star, Color = lighten(spec.color, 0.3),
		Size = { 0, 0.45, 1, 0 }, LightEmission = 1, Lifetime = { 0.3, 0.6 }, Rate = 22,
		Speed = { 4, 9 }, SpreadAngle = Vector2.new(40, 40), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -12, 0), Enabled = true,
	})
	-- четырёхлучевой твинкл: вспыхивает крупно и схлопывается по Squash
	emitter(back, {
		Name = "Twinkle", Texture = T.twinkle, Color = cs(Color3.new(1, 1, 1), lighten(spec.color, 0.3)),
		Size = { 0, 0, 0.25, 2.6, 0.6, 1.8, 1, 0 }, Squash = { 0, 0, 0.3, -0.5, 0.6, 0.4, 1, 0 }, LightEmission = 1,
		Transparency = { 0, 0.3, 0.3, 0, 1, 1 }, Lifetime = { 0.45, 0.7 }, Rate = 3.5, Speed = { 0.5, 1.5 },
		SpreadAngle = Vector2.new(90, 90), EmissionDirection = Enum.NormalId.Back, Rotation = { -20, 20 }, Enabled = true,
	})
	halo(back, { Texture = T.shinyCore, Color = cs(lighten(spec.color, 0.3), spec.color),
		Size = { 0, 2.5, 0.5, 4.2, 1, 3.0 }, Transparency = { 0, 1, 0.3, 0.55, 0.7, 0.6, 1, 1 }, Lifetime = 1.2, Rate = 1.2, ZOffset = -1.3 })
	local feet = backAt(folder, torso, "FxFeet", Vector3.new(0, -2.3, 0.5))
	emitter(feet, {
		Name = "Glitter", Texture = T.star4, Color = cs(Color3.fromRGB(255, 250, 220), spec.color),
		Size = { 0, 0.55, 1, 0 }, LightEmission = 1, Lifetime = { 0.4, 0.7 }, Rate = 12,
		Speed = { 4, 8 }, SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -14, 0), RotSpeed = { -200, 200 }, Enabled = false,
	}):SetAttribute("Run", true)
end

-- 3 · FROST — лента из ледяных осколков, резные снежинки двух видов,
-- ледяные вспышки, мерцание, стелющийся туман у ног и ЛЕДЯНЫЕ КОЛЬЦА,
-- которые остаются на земле там, где бегун пробежал; за спиной медленно
-- вращается большая снежинка-мандала.
TRAILS[3] = function(folder, torso, spec)
	ribbon(folder, torso, spec, { name = "Body", texture = "", emission = 0.3, life = 0.9, height = 0.8, back = 0.12,
		color = cs(lighten(spec.color, 0.45), spec.color), alpha = { 0, 0.45, 0.5, 0.75, 1, 1 } })
	ribbon(folder, torso, spec, { texture = T.iceShards, texLen = 3.5, emission = 0.45, life = 1.0, height = 1.15,
		color = cs(0, Color3.fromRGB(215, 245, 255), 0.4, spec.color, 1, Color3.fromRGB(90, 170, 240)), alpha = { 0, 0.1, 0.6, 0.45, 1, 1 }, width = { 0, 1, 1, 0.4 } })
	ribbon(folder, torso, spec, { name = "Core", texture = T.lines, texLen = 2, height = 0.55, back = 0.05,
		color = cs(Color3.new(1, 1, 1), spec.color), alpha = { 0, 0.3, 1, 1 }, life = 0.5, emission = 0.45 })
	local back = backAt(folder, torso, "FxBack", Vector3.new(0, 0.2, 1.3))
	emitter(back, {
		Name = "Flakes", Texture = T.snowflake, Color = cs(Color3.new(1, 1, 1), lighten(spec.color, 0.2)),
		Size = { 0, 0.7, 0.5, 1.0, 1, 0.3 }, Transparency = { 0, 0.2, 0.7, 0.1, 1, 1 }, LightEmission = 0.8,
		Lifetime = { 0.9, 1.5 }, Rate = 10, Speed = { 1, 3 }, SpreadAngle = Vector2.new(90, 90),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -3, 0), Drag = 1.5,
		RotSpeed = { -100, 100 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Flakes2", Texture = T.snowflake2, Color = cs(Color3.fromRGB(230, 250, 255), spec.color),
		Size = { 0, 0.5, 0.5, 0.8, 1, 0.2 }, Transparency = { 0, 0.2, 0.7, 0.1, 1, 1 }, LightEmission = 0.8,
		Lifetime = { 1.0, 1.6 }, Rate = 8, Speed = { 0.5, 2 }, SpreadAngle = Vector2.new(120, 120),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -2.5, 0), Drag = 1.5,
		RotSpeed = { -140, 140 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Shards", Texture = T.burstCyan, Color = Color3.new(1, 1, 1),
		Size = { 0, 0.6, 0.4, 2.2, 1, 0.3 }, Transparency = { 0, 0.3, 0.4, 0.1, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.35, 0.55 }, Rate = 6, Speed = { 0.5, 1.5 }, SpreadAngle = Vector2.new(90, 90),
		EmissionDirection = Enum.NormalId.Back, RotSpeed = { -60, 60 }, Rotation = { 0, 360 }, Enabled = true,
	})
	-- мерцание: твинкл вспыхивает и схлопывается по Squash (флипбуки
	-- «моргающей звезды» 8733226116 / 8733414465 — пиксельный крест, снят)
	emitter(back, {
		Name = "Twinkle", Texture = T.twinkle, Color = cs(Color3.new(1, 1, 1), lighten(spec.color, 0.3)),
		Size = { 0, 0, 0.25, 1.8, 0.6, 1.3, 1, 0 }, Squash = { 0, 0, 0.3, -0.5, 0.6, 0.4, 1, 0 }, LightEmission = 1,
		Transparency = { 0, 0.3, 0.3, 0, 1, 1 }, Lifetime = { 0.45, 0.7 }, Rate = 5, Speed = { 0.5, 2 },
		SpreadAngle = Vector2.new(100, 100), EmissionDirection = Enum.NormalId.Back, Rotation = { -20, 20 }, Enabled = true,
	})
	halo(back, { Name = "Mandala", Texture = T.snowflake, Color = cs(lighten(spec.color, 0.5), spec.color),
		Size = { 0, 0, 0.25, 5.2, 1, 5.8 }, Transparency = { 0, 1, 0.25, 0.5, 0.7, 0.6, 1, 1 }, Lifetime = 1.8, Rate = 0.6, RotSpeed = 25, Rotation = { 0, 60 }, ZOffset = -1.6 })
	local feet = backAt(folder, torso, "FxFeet", Vector3.new(0, -2.5, 0.5))
	emitter(feet, {
		Name = "Mist", Texture = T.puffWhite, Color = cs(Color3.fromRGB(235, 250, 255), lighten(spec.color, 0.3)),
		Size = { 0, 1.2, 0.5, 2.8, 1, 3.6 }, Transparency = { 0, 0.45, 0.6, 0.75, 1, 1 }, LightEmission = 0.3,
		Lifetime = { 0.9, 1.4 }, Rate = 8, Speed = { 1, 2 }, SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 0.6, 0), Drag = 2,
		RotSpeed = { -20, 20 }, Rotation = { 0, 360 }, Enabled = false,
	}):SetAttribute("Run", true)
	local ground = backAt(folder, torso, "FxGround", Vector3.new(0, GROUND, 0.3))
	-- чистое кольцо (ringSoft), не флипбук колец: тот на траве почти не читался
	groundMark(ground, { Name = "IceRings", Texture = T.ringSoft, Color = cs(Color3.new(1, 1, 1), lighten(spec.color, 0.4)),
		Size = { 0, 1.5, 1, 6.5 }, Transparency = { 0, 0.1, 0.5, 0.3, 1, 1 }, Lifetime = { 0.8, 1.0 }, Rate = 1.8, RotSpeed = 0 })
end

-- 4 · EMBER — три лавовые ленты (широкая тёмная, жидкая оранжевая,
-- бело-жёлтое ядро — рецепт Lava-01: «жидкая» лента из трёх разной ширины
-- и тона), cel-языки пламени вокруг силуэта («горящий бегун»), угли вверх,
-- дым, искры лавы, огонь из-под ног, ВЫЖЖЕННЫЕ ТРЕЩИНЫ на земле по следу,
-- тёплая лампа: вечером такого игрока видно с площади.
TRAILS[4] = function(folder, torso, spec)
	ribbon(folder, torso, spec, { name = "Body", texture = "", emission = 0.35, life = 0.95, height = 0.95, back = 0.14,
		color = cs(0, Color3.fromRGB(255, 150, 40), 0.5, Color3.fromRGB(230, 60, 20), 1, Color3.fromRGB(110, 20, 10)), alpha = { 0, 0.55, 0.5, 0.8, 1, 1 } })
	ribbon(folder, torso, spec, { texture = T.lavaRibbon, texLen = 2.4, emission = 0.45, life = 1.0, height = 1.25, bright = 1.15,
		color = cs(0, Color3.fromRGB(255, 190, 60), 0.4, Color3.fromRGB(250, 90, 25), 1, Color3.fromRGB(150, 30, 10)),
		alpha = { 0, 0.05, 0.5, 0.35, 1, 1 }, width = { 0, 1, 1, 0.35 } })
	ribbon(folder, torso, spec, { name = "Core", texture = T.lavaRibbon2, texLen = 2, height = 0.55, back = 0.06,
		color = cs(Color3.fromRGB(255, 240, 170), Color3.fromRGB(255, 160, 50)), alpha = { 0, 0.2, 1, 1 }, life = 0.55, emission = 0.45, bright = 1.2 })
	local back = backAt(folder, torso, "FxBack", Vector3.new(0, 0, 1.2))
	-- cel-языки пламени вокруг силуэта — рецепт Fire-Aura-01, но на одном
	-- аттачменте вместо шести частей тела: прибиты к торсу, позади силуэта,
	-- ползут вверх; каждый кадр флипбука — один язык
	emitter(back, {
		Name = "Flames", Texture = T.fbCelFlame, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 16, 22 },
		Color = cs(Color3.fromRGB(255, 120, 30), Color3.fromRGB(255, 70, 20)), Size = { 0, 2.2, 0.5, 2.8, 1, 1.6 },
		Transparency = { 0, 1, 0.15, 0.1, 0.7, 0.2, 1, 1 }, LightEmission = 0.6, ZOffset = -1.4,
		Lifetime = { 0.6, 0.8 }, Rate = 9, Speed = { 1.5, 3 }, SpreadAngle = Vector2.new(35, 35),
		EmissionDirection = Enum.NormalId.Top, Shape = Enum.ParticleEmitterShape.Box, Acceleration = Vector3.new(0, 4, 0),
		Rotation = { -20, 20 }, Enabled = true,
	})
	emitter(back, {
		Name = "Embers", Texture = T.ember, Color = cs(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 90, 30)),
		Size = { 0, 0.45, 0.7, 0.35, 1, 0 }, LightEmission = 1, Lifetime = { 0.7, 1.3 }, Rate = 26,
		Speed = { 3, 7 }, SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, 7, 0), Drag = 1.2, Enabled = true,
	})
	emitter(back, {
		Name = "Specks", Texture = T.fireSpecks, Color = cs(Color3.fromRGB(255, 230, 150), Color3.fromRGB(230, 60, 15)),
		Size = { 0, 0, 0.25, 0.7, 1, 0 }, LightEmission = 1, Lifetime = { 0.5, 0.8 }, Rate = 18,
		Speed = { 4, 8 }, SpreadAngle = Vector2.new(80, 80), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -10, 0), Drag = 2, Enabled = true,
	})
	emitter(back, {
		Name = "Smoke", Texture = T.fbSmokeGray, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 10, 14 },
		Color = cs(Color3.fromRGB(70, 60, 60), Color3.fromRGB(40, 36, 40)),
		Size = { 0, 1.2, 1, 3.6 }, Transparency = { 0, 0.55, 0.5, 0.75, 1, 1 }, ZOffset = -0.5,
		Lifetime = { 0.9, 1.5 }, Rate = 7, Speed = { 1, 2 }, SpreadAngle = Vector2.new(40, 40),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 2.5, 0), Drag = 1.5,
		RotSpeed = { -30, 30 }, Rotation = { 0, 360 }, Enabled = true,
	})
	halo(back, { Texture = T.residue, Color = cs(Color3.fromRGB(255, 140, 50), Color3.fromRGB(255, 80, 20)),
		Size = { 0, 3.5, 0.5, 4.8, 1, 3.5 }, Transparency = { 0, 1, 0.3, 0.7, 0.7, 0.75, 1, 1 }, Lifetime = 1.1, Rate = 1.2, ZOffset = -1.8 })
	local feet = backAt(folder, torso, "FxFeet", Vector3.new(0, -2.4, 0.6))
	emitter(feet, {
		Name = "Fire", Texture = T.fire, Color = cs(0, Color3.fromRGB(255, 230, 120), 0.4, Color3.fromRGB(255, 130, 30), 1, Color3.fromRGB(200, 40, 10)),
		Size = { 0, 1.6, 0.5, 1.1, 1, 0.2 }, Transparency = { 0, 0.15, 0.6, 0.4, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.4, 0.6 }, Rate = 20, Speed = { 2, 4 }, SpreadAngle = Vector2.new(45, 45),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 6, 0), Drag = 2,
		Rotation = { -25, 25 }, Enabled = false,
	}):SetAttribute("Run", true)
	emitter(feet, {
		Name = "FirePops", Texture = T.fbCelFire, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 22, 30 },
		Color = cs(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 70, 20)), Size = { 0, 0.8, 0.3, 1.4, 1, 0.2 }, LightEmission = 0.8,
		Transparency = { 0, 0.1, 1, 0.6 }, Lifetime = { 0.45, 0.6 }, Rate = 8, Speed = { 3, 6 }, SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 3, 0), Drag = 3, Rotation = { -30, 30 }, Enabled = false,
	}):SetAttribute("Run", true)
	local ground = backAt(folder, torso, "FxGround", Vector3.new(0, GROUND, 0.3))
	-- у лавовой трещины ЧЁРНЫЙ фон: только полная эмиссия (аддитив чёрного
	-- невидим), при 0.85 на траве лежал тёмный квадрат
	groundMark(ground, { Name = "Cracks", Texture = T.lavaCrack, Color = cs(Color3.fromRGB(255, 140, 40), Color3.fromRGB(230, 40, 10)), LightEmission = 1,
		Size = { 0, 3.0, 0.3, 4.6, 1, 5.0 }, Transparency = { 0, 0.6, 0.15, 0, 0.6, 0.1, 1, 1 }, Lifetime = { 1.0, 1.3 }, Rate = 1.4 })
	light(back, spec.color, 11, 1.2)
end

-- 5 · VOID — четыре ленты (чёрный дым, плазма, молния-ядро и кружево
-- разрядов), звёзды, втягиваемые в спину, пряди бездны, АККРЕЦИОННЫЙ ДИСК
-- с чёрным ядром за спиной (галактика-ореол читалась пятном, диск —
-- дырой), кольца, расходящиеся позади бегуна, cel-разряды по спине, тёмный
-- туман у ног, РУНЫ на земле по следу и фиолетовая лампа. Самый дорогой
-- трейл игры — здесь всё, чего нет у остальных.
TRAILS[5] = function(folder, torso, spec)
	-- тень — ПЛОСКАЯ лента: завиток (T.swirl) с TextureLength 4 рвался
	-- на квадратные плитки, и на траве читались тёмные квадраты
	ribbon(folder, torso, spec, { name = "Shadow", texture = "", height = 1.5, back = 0.16, life = 1.2,
		color = cs(Color3.fromRGB(28, 12, 44), Color3.fromRGB(10, 6, 18)), alpha = { 0, 0.3, 0.6, 0.55, 1, 1 }, emission = 0, width = { 0, 1, 1, 0.5 } })
	ribbon(folder, torso, spec, { texture = T.plasma, texLen = 3, emission = 0.45, life = 1.05, height = 1.15,
		color = cs(0, spec.color, 0.45, Color3.fromRGB(120, 50, 220), 1, Color3.fromRGB(40, 10, 80)),
		alpha = { 0, 0.05, 0.55, 0.35, 1, 1 }, width = { 0, 1, 1, 0.3 }, bright = 1.1 })
	ribbon(folder, torso, spec, { name = "Lace", texture = T.boltRibbon, texLen = 2.2, height = 0.9, back = 0.08, life = 0.7,
		color = cs(Color3.fromRGB(240, 220, 255), lighten(spec.color, 0.2)), alpha = { 0, 0.15, 0.6, 0.5, 1, 1 }, emission = 0.45, width = { 0, 1, 1, 0.5 }, bright = 1.15 })
	ribbon(folder, torso, spec, { name = "Core", texture = T.bolt, texLen = 2.5, height = 0.4, back = 0.03,
		color = cs(Color3.new(1, 1, 1), lighten(spec.color, 0.3)), alpha = { 0, 0.1, 1, 1 }, life = 0.4, emission = 0.45, bright = 1.15 })
	local back = backAt(folder, torso, "FxBack", Vector3.new(0, 0, 1.0))
	-- звёзды рождаются в кильватере, в трёх студах за спиной, и летят
	-- К спине: эмиттер на аттачменте — точка, сферы у него нет, поэтому
	-- «втягивание» делается точкой рождения позади и скоростью вперёд.
	local wake = backAt(folder, torso, "FxWake", Vector3.new(0, 0.3, 3.8))
	emitter(wake, {
		Name = "Pull", Texture = T.star4c, Color = cs(spec.color, lighten(spec.color, 0.35)),
		Size = { 0, 0.2, 0.5, 0.75, 1, 0.1 }, Transparency = { 0, 0.6, 0.3, 0, 1, 0.4 }, LightEmission = 1,
		Lifetime = { 0.45, 0.7 }, Rate = 22, Speed = { 5, 8 }, SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Front, RotSpeed = { -200, 200 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Smoke", Texture = T.portalSmoke, Flipbook = 8, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 20, 28 },
		Color = cs(Color3.fromRGB(150, 60, 220), Color3.fromRGB(30, 8, 50)),
		Size = { 0, 1.6, 1, 4.2 }, Transparency = { 0, 0.35, 0.5, 0.6, 1, 1 }, ZOffset = -0.6,
		Lifetime = { 1.0, 1.6 }, Rate = 8, Speed = { 1, 2.5 }, SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 1.5, 0), Drag = 1.2,
		RotSpeed = { -40, 40 }, Rotation = { 0, 360 }, Enabled = true,
	})
	-- чёрное ядро — мягкое пятно БЕЗ свечения: аддитив чёрного невидим,
	-- альфа-смешение даёт тёмный провал позади силуэта
	halo(back, { Name = "Core", Texture = T.residue, Color = Color3.new(0, 0, 0), LightEmission = 0,
		Size = { 0, 2.0, 0.5, 3.0, 1, 2.2 }, Transparency = { 0, 1, 0.3, 0.3, 0.7, 0.35, 1, 1 }, Lifetime = 1.0, Rate = 1.5, ZOffset = -1.4 })
	halo(back, { Name = "Disk", Texture = T.accretion, Color = cs(lighten(spec.color, 0.25), Color3.fromRGB(200, 60, 255)),
		Size = { 0, 3.0, 0.3, 6.5, 1, 7.2 }, Transparency = { 0, 1, 0.2, 0.3, 0.7, 0.45, 1, 1 }, Lifetime = 1.5, Rate = 0.9, RotSpeed = 90, ZOffset = -1.7 })
	emitter(back, {
		Name = "Motes", Texture = T.star, Color = lighten(spec.color, 0.2),
		Size = { 0, 0.5, 1, 0 }, LightEmission = 1, Lifetime = { 0.4, 0.8 }, Rate = 18,
		Speed = { 3, 8 }, SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -4, 0), Enabled = true,
	})
	-- кольца, расходящиеся позади бегуна: лицом назад, растут и тают
	emitter(back, {
		Name = "Rings", Texture = T.shockwave, Color = cs(lighten(spec.color, 0.3), spec.color),
		Size = { 0, 0.8, 1, 5 }, Transparency = { 0, 0.25, 0.6, 0.55, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.45, 0.6 }, Rate = 1.8, Speed = { 2, 3 }, SpreadAngle = Vector2.new(4, 4),
		EmissionDirection = Enum.NormalId.Back, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		RotSpeed = { -300, 300 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Arcs", Texture = T.fbLightning, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 28, 36 },
		Color = cs(Color3.fromRGB(230, 200, 255), spec.color), Size = { 0, 2.4, 1, 2.0 }, LightEmission = 1,
		Transparency = { 0, 0.1, 0.7, 0.2, 1, 1 }, Lifetime = { 0.3, 0.45 }, Rate = 5, Speed = { 0.5, 1.5 },
		SpreadAngle = Vector2.new(180, 180), EmissionDirection = Enum.NormalId.Back, ZOffset = 0.4,
		Rotation = { 0, 360 }, Enabled = true,
	})
	local feet = backAt(folder, torso, "FxFeet", Vector3.new(0, -2.5, 0.5))
	emitter(feet, {
		Name = "Mist", Texture = T.fbSmokeGray, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 8, 12 },
		Color = cs(Color3.fromRGB(70, 30, 110), Color3.fromRGB(12, 4, 24)), Size = { 0, 1.2, 1, 3.4 }, Transparency = { 0, 0.4, 0.6, 0.7, 1, 1 },
		Lifetime = { 0.9, 1.3 }, Rate = 6, Speed = { 1, 2 }, SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 0.5, 0), Drag = 2,
		RotSpeed = { -30, 30 }, Rotation = { 0, 360 }, Enabled = false,
	}):SetAttribute("Run", true)
	local ground = backAt(folder, torso, "FxGround", Vector3.new(0, GROUND, 0.3))
	-- руны в ГЛУБОКОМ лиловом и с неполным свечением: на полной эмиссии
	-- лиловое поверх зелёной травы складывалось в белёсый круг
	groundMark(ground, { Name = "Runes", Texture = T.runeFloor, Color = cs(spec.color, Color3.fromRGB(120, 40, 210)), LightEmission = 0.4,
		Size = { 0, 0, 0.2, 3.8, 1, 4.2 }, Transparency = { 0, 1, 0.2, 0, 0.6, 0.15, 1, 1 }, Lifetime = { 0.9, 1.2 }, Rate = 1.2, RotSpeed = 40 })
	groundMark(ground, { Name = "Runes2", Texture = T.runeFloor3, Color = cs(lighten(spec.color, 0.15), Color3.fromRGB(140, 60, 230)), LightEmission = 0.4,
		Size = { 0, 0, 0.2, 3.2, 1, 3.6 }, Transparency = { 0, 1, 0.2, 0.05, 0.6, 0.2, 1, 1 }, Lifetime = { 0.8, 1.1 }, Rate = 0.9, RotSpeed = -60 })
	light(back, spec.color, 12, 1.4)
end

-- ЕЩЁ ТРИ (20 сентября 2026; владелец: «добавим ещё три трейла, придумай
-- дизайн»). Лестница продолжается выше Void: у каждого — свой знак, которого
-- нет ни у одного из пяти, и слоёв на один-два больше. Общее с первыми
-- пятью: аттачменты на торсе (спина — +Z), ленты ≤ 0.45 эмиссии, ореол
-- LockedToPart позади силуэта, след на земле только на бегу (Run),
-- всё крупнее, чем кажется правильным за столом. Нимб восьмого — ДВЕ
-- дуги Безье Beam по рецепту GlintRing из Burrow: Beam не деталь,
-- в сборку персонажа не входит, lite гасит его тем же путём (родитель —
-- аттачмент с TrailFx), Trails.clear сносит вместе с аттачментом.
-- Текстуры проверены декалями на зелёной плите (галерея, 20 сентября):
-- `feather` — это целое ПТИЧЬЕ КРЫЛО, не перо (для перьев — мелко и с
-- кувырком читается пером); `fanRays` симметричен по горизонтали,
-- поэтому пара Rotation 0 / 180 даёт зеркальные крылья при любом знаке
-- вращения; `treasureRays` и `speck` — с непрозрачным чёрным фоном
-- (только эмиссия 1); `star5` — не звезда, а россыпь точек.
local NIMBUS_Y = 2.9    -- макушка головы на +2.02 от UpperTorso (промерено по ригу R15), нимб на 0.9 выше

-- 6 · PHOENIX — четыре ленты огня (тёмное тело, языки пламени фигурной
-- каймой, золотое ядро, широкие «перья» тёплым градиентом позади), огненные
-- ПЕРЬЯ-крылышки и лепестки, тающие за спиной, угли и искры вверх, пепел
-- вниз, cel-языки пламени вокруг силуэта, огонь из-под ног, ВЫЖЖЕННЫЕ
-- ПЕРЬЯ на земле по следу и ОГНЕННАЯ ПТИЦА за спиной — два крыла из вееров
-- лучей и пылающее тело между ними; тёплая лампа.
TRAILS[6] = function(folder, torso, spec)
	local gold = Color3.fromRGB(255, 214, 90)
	local red = Color3.fromRGB(235, 60, 25)
	local dark = Color3.fromRGB(120, 20, 10)
	-- тело плотнее и дольше остальных четырёх трейлов с огнём: с полусотни
	-- студов оранжевое на зелёном — самый слабый из трёх цветов (первая
	-- проба: феникс читался тоньше кометы и нимба)
	ribbon(folder, torso, spec, { name = "Body", texture = "", emission = 0.35, life = 1.2, height = 1.05, back = 0.16,
		color = cs(0, spec.color, 0.5, red, 1, dark), alpha = { 0, 0.35, 0.5, 0.65, 1, 1 }, width = { 0, 1, 1, 0.4 } })
	ribbon(folder, torso, spec, { name = "Flames", texture = T.flames2, texLen = 3.4, emission = 0.45, life = 1.2, height = 1.3, bright = 1.1,
		color = cs(0, lighten(spec.color, 0.15), 0.4, spec.color, 1, red), alpha = { 0, 0.1, 0.55, 0.45, 1, 1 }, width = { 0, 1, 1, 0.35 } })
	ribbon(folder, torso, spec, { name = "Core", texture = T.lavaRibbon2, texLen = 2, height = 0.5, back = 0.06, life = 0.55, emission = 0.45, bright = 1.2,
		color = cs(Color3.fromRGB(255, 245, 190), gold), alpha = { 0, 0.15, 1, 1 } })
	-- «перья» — ПЛОСКАЯ широкая лента позади остальных с тёплым градиентом
	-- и долгим таянием: перо на Wrap-ленте рвалось бы на плитки (правило
	-- завитка у Void), а широкая мягкая полоса читается шлейфом хвоста
	ribbon(folder, torso, spec, { name = "Plumes", texture = "", height = 1.55, back = 0.24, life = 1.35, emission = 0.3,
		color = cs(0, Color3.fromRGB(255, 190, 100), 0.45, spec.color, 1, red), alpha = { 0, 0.7, 0.5, 0.82, 1, 1 }, width = { 0, 1, 0.5, 1, 1, 0.55 } })
	local back = backAt(folder, torso, "FxBack", Vector3.new(0, 0.1, 1.2))
	-- ПТИЦА за спиной: два крыла — веера лучей, зеркальные (0 / 180 —
	-- fanRays симметричен по горизонтали, знак вращения роли не играет),
	-- по бокам торса; между ними пылающее тело
	for _, side in ipairs({ -1, 1 }) do
		local wing = backAt(folder, torso, side < 0 and "FxWingL" or "FxWingR", Vector3.new(side * 1.6, 0.5, 1.0))
		halo(wing, { Name = "Wing", Texture = T.fanRays, Color = cs(0, gold, 0.5, spec.color, 1, red),
			Size = { 0, 2.6, 0.4, 4.6, 1, 3.6 }, Transparency = { 0, 1, 0.25, 0.3, 0.7, 0.45, 1, 1 },
			Lifetime = 1.1, Rate = 1.3, Rotation = { side < 0 and 180 or 0, side < 0 and 180 or 0 }, ZOffset = -1.5 })
	end
	halo(back, { Name = "Blaze", Texture = T.fireBall, Color = cs(Color3.new(1, 1, 1), lighten(spec.color, 0.2)),
		Size = { 0, 2.4, 0.5, 3.8, 1, 2.8 }, Transparency = { 0, 1, 0.3, 0.35, 0.7, 0.5, 1, 1 }, Lifetime = 0.9, Rate = 1.6, ZOffset = -1.2 })
	-- перья: крыло в студ-полтора с кувырком читается пером; летят из-за
	-- спины, чуть всплывают и тают
	emitter(back, {
		Name = "Plumes", Texture = T.feather, Color = cs(0, gold, 0.5, spec.color, 1, red),
		Size = { 0, 1.5, 0.6, 1.3, 1, 0.6 }, Transparency = { 0, 0.4, 0.2, 0, 0.7, 0.15, 1, 1 }, LightEmission = 0.7,
		Lifetime = { 1.0, 1.6 }, Rate = 7, Speed = { 2, 4 }, SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 1.5, 0), Drag = 1.5,
		RotSpeed = { -160, 160 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Flakes", Texture = T.petal, Color = cs(spec.color, red),
		Size = { 0, 0.7, 1, 0.45 }, Transparency = { 0, 0.3, 0.2, 0, 0.8, 0.2, 1, 1 }, LightEmission = 0.8,
		Lifetime = { 0.9, 1.4 }, Rate = 8, Speed = { 2, 5 }, SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -2.5, 0), Drag = 1.8,
		RotSpeed = { -240, 240 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Embers", Texture = T.ember, Color = cs(Color3.fromRGB(255, 230, 140), spec.color),
		Size = { 0, 0.45, 0.7, 0.35, 1, 0 }, LightEmission = 1, Lifetime = { 0.7, 1.3 }, Rate = 24,
		Speed = { 3, 7 }, SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, 7, 0), Drag = 1.2, Enabled = true,
	})
	emitter(back, {
		Name = "Specks", Texture = T.fireSpecks, Color = cs(Color3.fromRGB(255, 240, 170), red),
		Size = { 0, 0, 0.25, 0.7, 1, 0 }, LightEmission = 1, Lifetime = { 0.5, 0.8 }, Rate = 14,
		Speed = { 4, 8 }, SpreadAngle = Vector2.new(80, 80), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -8, 0), Drag = 2, Enabled = true,
	})
	emitter(back, {
		Name = "Flames", Texture = T.fbCelFlame, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 16, 22 },
		Color = cs(gold, spec.color), Size = { 0, 2.0, 0.5, 2.6, 1, 1.5 },
		Transparency = { 0, 1, 0.15, 0.1, 0.7, 0.2, 1, 1 }, LightEmission = 0.6, ZOffset = -1.3,
		Lifetime = { 0.6, 0.8 }, Rate = 8, Speed = { 1.5, 3 }, SpreadAngle = Vector2.new(35, 35),
		EmissionDirection = Enum.NormalId.Top, Shape = Enum.ParticleEmitterShape.Box, Acceleration = Vector3.new(0, 4, 0),
		Rotation = { -20, 20 }, Enabled = true,
	})
	-- пепел вниз: серый на фоне огня — единственное холодное в трейле,
	-- без него всё сливается в один оранжевый
	emitter(back, {
		Name = "Ash", Texture = T.fbAsh, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = cs(Color3.fromRGB(120, 110, 110), Color3.fromRGB(60, 50, 50)), Size = { 0, 0.35, 1, 0.5 },
		Transparency = { 0, 0.3, 0.7, 0.4, 1, 1 }, LightEmission = 0, Lifetime = { 1.2, 1.8 }, Rate = 5,
		Speed = { 1, 2.5 }, SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -2, 0), Drag = 1.5, RotSpeed = { -90, 90 }, Rotation = { 0, 360 }, Enabled = true,
	})
	local feet = backAt(folder, torso, "FxFeet", Vector3.new(0, -2.4, 0.6))
	emitter(feet, {
		Name = "Fire", Texture = T.fire, Color = cs(0, Color3.fromRGB(255, 235, 140), 0.4, spec.color, 1, red),
		Size = { 0, 1.6, 0.5, 1.1, 1, 0.2 }, Transparency = { 0, 0.15, 0.6, 0.4, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.4, 0.6 }, Rate = 18, Speed = { 2, 4 }, SpreadAngle = Vector2.new(45, 45),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 6, 0), Drag = 2,
		Rotation = { -25, 25 }, Enabled = false,
	}):SetAttribute("Run", true)
	emitter(feet, {
		Name = "FirePops", Texture = T.fbCelFire, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 22, 30 },
		Color = cs(gold, red), Size = { 0, 0.8, 0.3, 1.4, 1, 0.2 }, LightEmission = 0.8,
		Transparency = { 0, 0.1, 1, 0.6 }, Lifetime = { 0.45, 0.6 }, Rate = 8, Speed = { 3, 6 }, SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 3, 0), Drag = 3, Rotation = { -30, 30 }, Enabled = false,
	}):SetAttribute("Run", true)
	local ground = backAt(folder, torso, "FxGround", Vector3.new(0, GROUND, 0.3))
	-- выжженные перья: крыло плашмя на земле, из оранжевого гаснет в тёмно-
	-- красный. Фон у текстуры прозрачный, поэтому эмиссия НЕПОЛНАЯ: на
	-- полной след горел жёлтым и читался золотыми крыльями на траве,
	-- а не гарью (первая проба, 20 сентября)
	groundMark(ground, { Name = "Scorch", Texture = T.feather, Color = cs(0, spec.color, 0.35, red, 1, dark), LightEmission = 0.5,
		Size = { 0, 1.8, 0.3, 2.4, 1, 2.6 }, Transparency = { 0, 0.5, 0.15, 0.1, 0.6, 0.25, 1, 1 }, Lifetime = { 1.0, 1.4 }, Rate = 1.4 })
	light(back, spec.color, 12, 1.3)
end

-- 7 · COMET — длинный ледяной хвост: четыре ленты с долгой жизнью (лиловая
-- кайма шире и позади, бирюзовое тело, белое ядро, искристая полоса),
-- ГОЛОВА КОМЕТЫ за спиной — пульсирующее бело-бирюзовое ядро в лиловой
-- короне, — звёзды и твинклы, снежинки, ледяные осколки, звёздная пыль
-- и полосы, летящие назад, иней у ног и ИНЕЕВЫЕ КОЛЬЦА на земле по следу,
-- холодная лампа. Хвост дольше всех: ленты живут 1.3–1.5 с против 0.9–1.2
-- у Frost и Void.
TRAILS[7] = function(folder, torso, spec)
	local lilac = Color3.fromRGB(200, 160, 255)
	local violet = Color3.fromRGB(140, 100, 240)
	local white = Color3.fromRGB(240, 250, 255)
	-- тона ГЛУБЖЕ, чем хочется: на светлой траве бирюза с осветлением
	-- складывалась в белую полосу, и комета читалась белой (первая проба)
	ribbon(folder, torso, spec, { name = "Fringe", texture = "", height = 1.55, back = 0.2, life = 1.5, emission = 0.3,
		color = cs(0, violet, 0.5, Color3.fromRGB(110, 70, 220), 1, Color3.fromRGB(60, 30, 150)), alpha = { 0, 0.45, 0.5, 0.68, 1, 1 }, width = { 0, 1, 0.4, 1, 1, 0.5 } })
	ribbon(folder, torso, spec, { name = "Body", texture = "", height = 1.1, back = 0.12, life = 1.35, emission = 0.4,
		color = cs(0, spec.color, 0.5, Color3.fromRGB(70, 160, 240), 1, Color3.fromRGB(40, 90, 210)), alpha = { 0, 0.25, 0.5, 0.55, 1, 1 }, width = { 0, 1, 1, 0.3 } })
	-- ядро — плоская лента: «lines» с TextureLength 2 на узкой ленте
	-- читались глифами вдоль хвоста
	ribbon(folder, torso, spec, { name = "Core", texture = "", height = 0.5, back = 0.04, life = 0.8, emission = 0.45, bright = 1.2,
		color = cs(white, lighten(spec.color, 0.4)), alpha = { 0, 0.1, 0.6, 0.4, 1, 1 } })
	ribbon(folder, torso, spec, { name = "Sparkle", texture = T.streak, texLen = 3, height = 1.25, back = 0.02, life = 1.2, emission = 0.45, bright = 1.15,
		color = cs(white, lighten(spec.color, 0.2)), alpha = { 0, 0.1, 0.5, 0.45, 1, 1 }, width = { 0, 1, 1, 0.4 } })
	local back = backAt(folder, torso, "FxBack", Vector3.new(0, 0.2, 1.2))
	-- голова кометы: ядро дышит — каждая частица растёт и сжимается, при
	-- Rate 1.6 и жизни 0.9 они перекрываются и читаются пульсом
	halo(back, { Name = "Head", Texture = T.shinyCore, Color = cs(white, lighten(spec.color, 0.3)),
		Size = { 0, 2.6, 0.5, 4.4, 1, 2.8 }, Transparency = { 0, 1, 0.3, 0.3, 0.7, 0.45, 1, 1 }, Lifetime = 0.9, Rate = 1.6, ZOffset = -1.2 })
	halo(back, { Name = "Corona", Texture = T.residue, Color = cs(lilac, violet),
		Size = { 0, 4.5, 0.5, 6.5, 1, 5.0 }, Transparency = { 0, 1, 0.3, 0.6, 0.7, 0.7, 1, 1 }, Lifetime = 1.3, Rate = 1.1, ZOffset = -1.9 })
	emitter(back, {
		Name = "Twinkle", Texture = T.twinkle, Color = cs(Color3.new(1, 1, 1), lighten(spec.color, 0.3)),
		Size = { 0, 0, 0.25, 2.4, 0.6, 1.7, 1, 0 }, Squash = { 0, 0, 0.3, -0.5, 0.6, 0.4, 1, 0 }, LightEmission = 1,
		Transparency = { 0, 0.3, 0.3, 0, 1, 1 }, Lifetime = { 0.45, 0.7 }, Rate = 5, Speed = { 0.5, 2 },
		SpreadAngle = Vector2.new(100, 100), EmissionDirection = Enum.NormalId.Back, Rotation = { -20, 20 }, Enabled = true,
	})
	emitter(back, {
		Name = "Stars", Texture = T.star4b, Color = cs(white, spec.color),
		Size = { 0, 1.3, 0.4, 1.0, 1, 0 }, Transparency = { 0, 0, 0.7, 0.1, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.6, 1.0 }, Rate = 12, Speed = { 2, 5 }, SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -3, 0), Drag = 1,
		RotSpeed = { -150, 150 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Flakes", Texture = T.snowflake2, Color = cs(white, lilac),
		Size = { 0, 0.5, 0.5, 0.8, 1, 0.2 }, Transparency = { 0, 0.2, 0.7, 0.1, 1, 1 }, LightEmission = 0.8,
		Lifetime = { 1.0, 1.6 }, Rate = 8, Speed = { 0.5, 2 }, SpreadAngle = Vector2.new(120, 120),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -2.5, 0), Drag = 1.5,
		RotSpeed = { -140, 140 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Chunks", Texture = T.fbChunks, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = cs(white, lighten(spec.color, 0.2)), Size = { 0, 0.55, 1, 0.35 }, Transparency = { 0, 0.1, 0.8, 0.2, 1, 1 }, LightEmission = 0.6,
		Lifetime = { 0.6, 1.0 }, Rate = 9, Speed = { 2, 5 }, SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -7, 0), Drag = 1,
		RotSpeed = { -200, 200 }, Rotation = { 0, 360 }, Enabled = true,
	})
	-- звёздная пыль: много мелкого, медленно расплывается за спиной —
	-- это и есть «хвост» на расстоянии, ленты ближе к телу
	emitter(back, {
		Name = "Stardust", Texture = T.star, Color = cs(white, lighten(spec.color, 0.2)),
		Size = { 0, 0.35, 0.5, 0.45, 1, 0 }, LightEmission = 1, Lifetime = { 0.7, 1.3 }, Rate = 30,
		Speed = { 1, 3 }, SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, 0.5, 0), Drag = 1.5, Enabled = true,
	})
	-- полосы, улетающие назад вдоль движения — скорость кометы
	emitter(back, {
		Name = "Streaks", Texture = T.healSpark, Color = cs(white, lilac),
		Size = { 0, 1.6, 1, 0.5 }, Transparency = { 0, 0.2, 0.6, 0.3, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.3, 0.5 }, Rate = 10, Speed = { 8, 14 }, SpreadAngle = Vector2.new(20, 20),
		EmissionDirection = Enum.NormalId.Back, Orientation = Enum.ParticleOrientation.VelocityParallel, Enabled = true,
	})
	-- ледяные кольца, расходящиеся позади: лицом назад, растут и тают
	emitter(back, {
		Name = "Rings", Texture = T.ringGlow, Color = cs(white, spec.color),
		Size = { 0, 0.8, 1, 4.5 }, Transparency = { 0, 0.3, 0.6, 0.6, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.45, 0.6 }, Rate = 1.6, Speed = { 2, 3 }, SpreadAngle = Vector2.new(4, 4),
		EmissionDirection = Enum.NormalId.Back, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Rotation = { 0, 360 }, Enabled = true,
	})
	local feet = backAt(folder, torso, "FxFeet", Vector3.new(0, -2.5, 0.5))
	emitter(feet, {
		Name = "Mist", Texture = T.puffWhite, Color = cs(white, lighten(spec.color, 0.3)),
		Size = { 0, 1.2, 0.5, 2.6, 1, 3.4 }, Transparency = { 0, 0.45, 0.6, 0.75, 1, 1 }, LightEmission = 0.3,
		Lifetime = { 0.9, 1.4 }, Rate = 7, Speed = { 1, 2 }, SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 0.6, 0), Drag = 2,
		RotSpeed = { -20, 20 }, Rotation = { 0, 360 }, Enabled = false,
	}):SetAttribute("Run", true)
	local ground = backAt(folder, torso, "FxGround", Vector3.new(0, GROUND, 0.3))
	groundMark(ground, { Name = "IceRings", Texture = T.ringGlow, Color = cs(white, lighten(spec.color, 0.3)),
		Size = { 0, 1.5, 1, 6.5 }, Transparency = { 0, 0.1, 0.5, 0.3, 1, 1 }, Lifetime = { 0.8, 1.0 }, Rate = 1.8, RotSpeed = 0 })
	light(back, spec.color, 12, 1.3)
end

-- 8 · HALO — финал лестницы, золотое сияние: НИМБ над головой (кольцо из
-- двух дуг Безье Beam — мягкое золотое и бегущие по кругу шевроны), искры
-- с нимба, четыре ленты (кремовое сияние позади, золотое тело, белое ядро,
-- россыпь звёзд), золотые перья медленно падают позади, ЛУЧИ-«ШАЙН» веером
-- из-за спины (медленно крутятся), золотой шар-ореол, звёзды, твинклы и
-- пылинки, золотая крошка из-под ног, ЗОЛОТЫЕ КОЛЬЦА и печати на земле
-- по следу, золотая лампа.
TRAILS[8] = function(folder, torso, spec)
	local gold = Color3.fromRGB(255, 200, 70)
	local cream = Color3.fromRGB(255, 244, 210)
	-- сияние — золотом, не кремом: кремовая лента на траве складывалась
	-- в жёлто-зелёную (первая проба), глубокий тон держит цвет
	ribbon(folder, torso, spec, { name = "Glow", texture = "", height = 1.6, back = 0.22, life = 1.4, emission = 0.3,
		color = cs(0, Color3.fromRGB(255, 225, 140), 0.6, gold, 1, Color3.fromRGB(230, 150, 40)), alpha = { 0, 0.6, 0.5, 0.75, 1, 1 }, width = { 0, 1, 0.5, 1, 1, 0.55 } })
	ribbon(folder, torso, spec, { name = "Body", texture = "", height = 1.1, back = 0.12, life = 1.2, emission = 0.4,
		color = cs(0, spec.color, 0.5, gold, 1, Color3.fromRGB(230, 150, 40)), alpha = { 0, 0.35, 0.5, 0.65, 1, 1 }, width = { 0, 1, 1, 0.35 } })
	ribbon(folder, torso, spec, { name = "Core", texture = T.energy, texLen = 3, height = 0.5, back = 0.04, life = 0.7, emission = 0.45, bright = 1.2,
		color = cs(Color3.new(1, 1, 1), cream), alpha = { 0, 0.1, 1, 1 } })
	ribbon(folder, torso, spec, { name = "Sparkle", texture = T.starRibbon, texLen = 2.5, height = 1.25, back = 0.02, life = 1.1, emission = 0.45, bright = 1.2,
		color = cs(Color3.new(1, 1, 1), spec.color), alpha = { 0, 0.05, 0.6, 0.4, 1, 1 }, width = { 0, 1, 1, 0.4 } })
	-- НИМБ: два аттачмента без поворота на ±ρ по Z над макушкой, дуги
	-- гнутся по X аттачмента (RightVector — так у Beam идут контрольные
	-- точки Безье, промерено на GlintRing), CurveSize ∓4/3·ρ — полуокружность
	-- с отклонением 1.7 %. Кольцо лежит в XZ торса: стоя — горизонтально,
	-- на бегу наклоняется вместе с корпусом, как и должно
	local rho = 1.15
	local ringAtt = {}
	for k = 0, 1 do
		ringAtt[k] = backAt(folder, torso, "FxNimbus" .. k, Vector3.new(0, NIMBUS_Y, (k == 0 and -1 or 1) * rho))
	end
	local bend = rho * 4 / 3
	-- три слоя на кольцо: широкое мягкое сияние, золотое тело, шевроны
	-- поверх (с двадцати студов тонкое кольцо в 0.46 читалось нитью)
	local RING = {
		{ name = "NimbusGlow", tex = T.wideBar, w = 1.1, texLen = 2.4, speed = 0, color = cs(gold, Color3.fromRGB(255, 170, 50)), le = 0.45, alpha = 0.6, z = -0.1 },
		{ name = "Nimbus", tex = T.wideBar, w = 0.55, texLen = 2.4, speed = 0, color = cs(Color3.fromRGB(255, 230, 150), gold), le = 0.45, alpha = 0.05, z = 0 },
		{ name = "NimbusChev", tex = T.chevrons, w = 0.36, texLen = 0.6, speed = 0.9, color = cs(Color3.new(1, 1, 1), cream), le = 0.6, alpha = 0.3, z = 0.12 },
	}
	for k = 0, 1 do
		local sign = k == 0 and -1 or 1
		for _, r in ipairs(RING) do
			local b = Instance.new("Beam")
			b.Name = r.name .. k
			b.Attachment0, b.Attachment1 = ringAtt[k], ringAtt[1 - k]
			b.CurveSize0, b.CurveSize1 = sign * bend, -sign * bend
			b.Segments = 12
			b.Texture = r.tex
			b.TextureMode = Enum.TextureMode.Wrap
			b.TextureLength = r.texLen
			b.TextureSpeed = r.speed
			b.Color = r.color
			b.Width0, b.Width1 = r.w, r.w
			-- золото на неполной эмиссии: белый на полной выбеливался бы
			-- в столб света (правило короны валькирии)
			b.LightEmission = r.le
			b.LightInfluence = 0
			b.Brightness = 1.2
			b.ZOffset = r.z
			b.Transparency = ns(r.alpha)
			b.Parent = ringAtt[0]
		end
	end
	local crown = backAt(folder, torso, "FxCrown", Vector3.new(0, NIMBUS_Y, 0))
	emitter(crown, {
		Name = "Sparkle", Texture = T.crownStars, Color = cs(Color3.new(1, 1, 1), gold),
		Size = { 0, 0, 0.4, 0.8, 1, 0 }, LightEmission = 1, Lifetime = { 0.8, 1.2 }, Rate = 8, Speed = { 1.5, 3 },
		SpreadAngle = Vector2.new(360, 360), Acceleration = Vector3.new(0, 0.8, 0), Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(crown, {
		Name = "Twinkle", Texture = T.twinkle, Color = cs(Color3.new(1, 1, 1), gold),
		Size = { 0, 0, 0.25, 2.0, 0.6, 1.4, 1, 0 }, Squash = { 0, 0, 0.3, -0.5, 0.6, 0.4, 1, 0 }, LightEmission = 1,
		Transparency = { 0, 0.3, 0.3, 0, 1, 1 }, Lifetime = { 0.45, 0.7 }, Rate = 2.2, Speed = { 0.2, 0.8 },
		SpreadAngle = Vector2.new(180, 180), Rotation = { -20, 20 }, ZOffset = 0.3, Enabled = true,
	})
	local back = backAt(folder, torso, "FxBack", Vector3.new(0, 0.2, 1.2))
	-- лучи-«шайн»: у treasureRays непрозрачный ЧЁРНЫЙ фон — только на
	-- полной эмиссии (аддитив чёрного невидим), медленно крутится
	halo(back, { Name = "Shine", Texture = T.treasureRays, Color = cs(cream, gold), LightEmission = 1,
		Size = { 0, 5, 0.5, 9, 1, 8 }, Transparency = { 0, 1, 0.3, 0.45, 0.7, 0.55, 1, 1 }, Lifetime = 1.6, Rate = 1.0, RotSpeed = 18, ZOffset = -2.3 })
	halo(back, { Name = "Glow", Texture = T.shinyCore, Color = cs(cream, spec.color),
		Size = { 0, 3.0, 0.5, 4.6, 1, 3.4 }, Transparency = { 0, 1, 0.3, 0.45, 0.7, 0.55, 1, 1 }, Lifetime = 1.2, Rate = 1.2, ZOffset = -1.5 })
	-- перья: капли-листья (T.leaf — белая капля, вытянутая Squash-ом
	-- в перо), белые с золотом, медленно падают и кружат за спиной; долгая
	-- жизнь, чтобы висели в воздухе. Крыло (T.feather) в студ читалось
	-- не пером, а золотой птичкой — оставлено редким вторым слоем
	emitter(back, {
		Name = "Feathers", Texture = T.leaf, Color = cs(Color3.new(1, 1, 1), gold),
		Size = { 0, 1.0, 1, 0.85 }, Squash = 0.35, Transparency = { 0, 0.5, 0.15, 0, 0.8, 0.1, 1, 1 }, LightEmission = 0.5,
		Lifetime = { 1.8, 2.6 }, Rate = 7, Speed = { 1, 2.5 }, SpreadAngle = Vector2.new(80, 80),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -2.2, 0), Drag = 2,
		RotSpeed = { -120, 120 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Wings", Texture = T.feather, Color = cs(Color3.new(1, 1, 1), gold),
		Size = { 0, 1.3, 1, 1.0 }, Transparency = { 0, 0.6, 0.2, 0.1, 0.8, 0.2, 1, 1 }, LightEmission = 0.5,
		Lifetime = { 1.6, 2.2 }, Rate = 1.5, Speed = { 1, 2 }, SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -1.5, 0), Drag = 2,
		RotSpeed = { -60, 60 }, Rotation = { -30, 30 }, Enabled = true,
	})
	emitter(back, {
		Name = "Stars", Texture = T.star4, Color = cs(cream, spec.color),
		Size = { 0, 1.2, 0.4, 0.9, 1, 0 }, Transparency = { 0, 0, 0.7, 0.05, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.6, 1.0 }, Rate = 14, Speed = { 2, 5 }, SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, -3, 0), Drag = 1,
		RotSpeed = { -180, 180 }, Rotation = { 0, 360 }, Enabled = true,
	})
	emitter(back, {
		Name = "Motes", Texture = T.star, Color = cs(cream, gold),
		Size = { 0, 0, 0.3, 0.4, 1, 0 }, LightEmission = 1, Lifetime = { 1.2, 2.0 }, Rate = 18,
		Speed = { 0.5, 1.5 }, SpreadAngle = Vector2.new(120, 120), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, 1.2, 0), Drag = 1, RotSpeed = { -90, 90 }, Enabled = true,
	})
	emitter(back, {
		Name = "Twinkle", Texture = T.twinkle, Color = cs(Color3.new(1, 1, 1), spec.color),
		Size = { 0, 0, 0.25, 2.8, 0.6, 2.0, 1, 0 }, Squash = { 0, 0, 0.3, -0.5, 0.6, 0.4, 1, 0 }, LightEmission = 1,
		Transparency = { 0, 0.3, 0.3, 0, 1, 1 }, Lifetime = { 0.45, 0.7 }, Rate = 4, Speed = { 0.5, 1.5 },
		SpreadAngle = Vector2.new(90, 90), EmissionDirection = Enum.NormalId.Back, Rotation = { -20, 20 }, Enabled = true,
	})
	local feet = backAt(folder, torso, "FxFeet", Vector3.new(0, -2.3, 0.5))
	emitter(feet, {
		Name = "Glitter", Texture = T.star4, Color = cs(Color3.new(1, 1, 1), gold),
		Size = { 0, 0.6, 1, 0 }, LightEmission = 1, Lifetime = { 0.4, 0.7 }, Rate = 12,
		Speed = { 4, 8 }, SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -14, 0), RotSpeed = { -200, 200 }, Enabled = false,
	}):SetAttribute("Run", true)
	emitter(feet, {
		Name = "Puffs", Texture = T.puffWhite, Color = cs(cream, lighten(spec.color, 0.4)),
		Size = { 0, 1.0, 0.5, 2.2, 1, 3.0 }, Transparency = { 0, 0.5, 0.6, 0.78, 1, 1 }, LightEmission = 0.35,
		Lifetime = { 0.8, 1.2 }, Rate = 6, Speed = { 1, 2 }, SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 0.8, 0), Drag = 2,
		RotSpeed = { -20, 20 }, Rotation = { 0, 360 }, Enabled = false,
	}):SetAttribute("Run", true)
	local ground = backAt(folder, torso, "FxGround", Vector3.new(0, GROUND, 0.3))
	groundMark(ground, { Name = "Rings", Texture = T.ringGlow, Color = cs(Color3.new(1, 1, 1), gold),
		Size = { 0, 1.5, 1, 6.5 }, Transparency = { 0, 0.1, 0.5, 0.3, 1, 1 }, Lifetime = { 0.8, 1.0 }, Rate = 1.8, RotSpeed = 0 })
	-- печать: тонкий магический круг, крутится — второй знак на земле,
	-- которого нет у Void (у того руны)
	groundMark(ground, { Name = "Seals", Texture = T.magicCircle, Color = cs(cream, gold),
		Size = { 0, 0, 0.2, 4.4, 1, 4.8 }, Transparency = { 0, 1, 0.2, 0, 0.6, 0.15, 1, 1 }, Lifetime = { 0.9, 1.2 }, Rate = 1.0, RotSpeed = 35 })
	light(back, gold, 13, 1.5)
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

-- ВТОРОЙ ПРОХОД АУР (18 сентября 2026, вместе с трейлами). У каждого
-- велосипеда, пока на нём сидят, появляется свой крупный знак — то, что
-- видно с аллеи: красное солнце за самураем, водяная аура и молнии
-- у медузы, факелы сифонов у осьминога, ЗОЛОТАЯ КОРОНА из лучей над
-- валькирией, лавовые трещины и вихрь у скорпиона. Эффекты Idle не
-- тронуты сверх меры: они горят всегда, и их ставки остались низкими.
-- Аура на седле, лицом седока — минус Z седла; «за спиной седока» — +Z.
-- Ореол, прибитый к седлу позади силуэта (см. halo у трейлов).
local function seatHalo(a: Attachment, p: { [string]: any }): ParticleEmitter
	return emitter(a, {
		Name = p.Name or "Halo", Texture = p.Texture, Color = p.Color, LightEmission = p.LightEmission or 1,
		Size = p.Size, Transparency = p.Transparency or { 0, 1, 0.2, 0.4, 0.7, 0.5, 1, 1 },
		Lifetime = p.Lifetime or 1.5, Rate = p.Rate or 0.8, Speed = 0, LockedToPart = true, ZOffset = p.ZOffset or -2.5,
		RotSpeed = p.RotSpeed or 0, Rotation = p.Rotation or { 0, 360 }, Enabled = false,
	})
end

-- 0 · GYM TRAINER — капли пота с седока, плотные клубы пара от маховика,
-- комиксные «звёздочки усилия» у головы.
AURAS[0] = function(model, seat, spec)
	local head = att(seat, "AuraHead", Vector3.new(0, 4.6, 0))
	emitter(head, {
		Name = "Sweat", Texture = T.pill, Color = cs(Color3.fromRGB(190, 225, 255), Color3.fromRGB(120, 180, 255)),
		Size = { 0, 0.2, 1, 0.13 }, Squash = { 0, 1.8, 1, 2.6 }, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Transparency = { 0, 0.2, 1, 0.6 }, Lifetime = { 0.5, 0.8 }, Rate = 7, Speed = { 2.5, 4.5 },
		SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -30, 0), Enabled = false,
	})
	emitter(head, {
		Name = "Effort", Texture = T.starCartoon, Color = cs(Color3.new(1, 1, 1), Color3.fromRGB(255, 235, 150)),
		Size = { 0, 0, 0.3, 0.7, 1, 0 }, LightEmission = 0.6, Lifetime = { 0.5, 0.8 }, Rate = 2.5, Speed = { 1, 2 },
		SpreadAngle = Vector2.new(90, 90), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 2, 0),
		RotSpeed = { -120, 120 }, Rotation = { 0, 360 }, Enabled = false,
	})
	local fly = att(seat, "AuraWheel", Vector3.new(0, -1.2, -2.2))
	emitter(fly, {
		Name = "Steam", Texture = T.fbSmokeCel, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 12, 16 },
		Color = Color3.fromRGB(240, 244, 252), Size = { 0, 0.6, 0.5, 1.8, 1, 2.4 }, Transparency = { 0, 0.35, 0.6, 0.6, 1, 1 },
		Lifetime = { 0.7, 1.1 }, Rate = 7, Speed = { 1.5, 3 }, SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, 1.5, 0), RotSpeed = { -40, 40 }, Rotation = { 0, 360 }, Enabled = false,
	})
	speedLines(seat, spec.color, 6)
end

-- 1 · SAMURAI — лепестки сакуры кружат вокруг, красные серпы-свуши по
-- клинку, алый «дух боя» вокруг седока и КРАСНОЕ СОЛНЦЕ за спиной
-- (как на сасимоно), розовые кольца у колёс.
AURAS[1] = function(model, seat, spec)
	local c = att(seat, "AuraCenter", Vector3.new(0, 1.5, 0))
	emitter(c, {
		Name = "Petals", Texture = T.petal, Color = cs(Color3.fromRGB(255, 190, 215), Color3.fromRGB(250, 130, 170)),
		Size = { 0, 0.55, 1, 0.45 }, Transparency = { 0, 0.4, 0.2, 0, 0.8, 0.1, 1, 1 },
		Lifetime = { 1.4, 2.2 }, Rate = 24, Speed = { 2, 4 },
		Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		Acceleration = Vector3.new(0, -1.8, 0), Drag = 1.2, RotSpeed = { -240, 240 }, Rotation = { 0, 360 }, Enabled = false,
	})
	c:SetAttribute("Cyl", true)
	local blade = att(seat, "AuraBlade", Vector3.new(0.8, 0.8, 0.6))
	emitter(blade, {
		Name = "Wind", Texture = T.fbArcSlash, Flipbook = 2, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 10, 14 },
		Color = cs(Color3.fromRGB(255, 150, 150), Color3.fromRGB(220, 30, 40)),
		Size = { 0, 1.4, 1, 2.8 }, Transparency = { 0, 0.3, 0.5, 0.15, 1, 1 }, LightEmission = 0.9,
		Lifetime = { 0.3, 0.45 }, Rate = 5, Speed = { 10, 16 }, SpreadAngle = Vector2.new(15, 15),
		EmissionDirection = Enum.NormalId.Back, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		RotSpeed = { -400, 400 }, Rotation = { 0, 360 }, Enabled = false,
	})
	-- дух боя: cel-языки алого пламени позади силуэта седока
	local spirit = att(seat, "AuraSpirit", Vector3.new(0, 2.2, 0.2))
	emitter(spirit, {
		Name = "Spirit", Texture = T.fbCelFlame, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 16, 22 },
		Color = cs(Color3.fromRGB(235, 40, 40), Color3.fromRGB(160, 10, 30)), Size = { 0, 1.8, 0.5, 2.4, 1, 1.4 },
		Transparency = { 0, 1, 0.15, 0.1, 0.7, 0.25, 1, 1 }, LightEmission = 0.3, ZOffset = -1.5, LockedToPart = true,
		Lifetime = { 0.6, 0.8 }, Rate = 7, Speed = { 1, 2 }, SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top,
		Rotation = { -20, 20 }, Enabled = false,
	})
	-- солнце — красный диск с лучами: диск даёт тело, лучи одни читались дымкой
	seatHalo(spirit, { Name = "SunDisc", Texture = T.glowBall, Color = cs(Color3.fromRGB(255, 70, 60), Color3.fromRGB(210, 20, 30)),
		Size = { 0, 4.5, 0.5, 6, 1, 5 }, Transparency = { 0, 1, 0.3, 0.55, 0.7, 0.6, 1, 1 }, Lifetime = 1.6, Rate = 0.7, ZOffset = -3.2 })
	seatHalo(spirit, { Name = "Sun", Texture = T.rays, Color = cs(Color3.fromRGB(255, 80, 70), Color3.fromRGB(200, 20, 30)),
		Size = { 0, 7, 0.5, 10, 1, 9 }, Transparency = { 0, 1, 0.3, 0.45, 0.7, 0.55, 1, 1 }, Lifetime = 1.6, Rate = 0.7, RotSpeed = 12, ZOffset = -3 })
	local ground = att(seat, "AuraGround", Vector3.new(0, -2.5, 0))
	emitter(ground, {
		Name = "Rings", Texture = T.fbRing, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 6, 8 },
		Color = cs(Color3.fromRGB(255, 200, 220), Color3.fromRGB(250, 110, 150)), Size = { 0, 2.5, 1, 7 }, Transparency = { 0, 0.4, 1, 1 },
		LightEmission = 0.9, Lifetime = { 0.9, 1.1 }, Rate = 0.9, Speed = 0, LockedToPart = true,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Enabled = false,
	})
	speedLines(seat, Color3.fromRGB(255, 90, 90), 10)
	-- в покое: редкие лепестки и красный блик по клинку
	local calm = idle(seat, "IdlePetals", Vector3.new(0, 1.5, 0))
	emitter(calm, {
		Name = "Petals", Texture = T.petal, Color = cs(Color3.fromRGB(255, 190, 215), Color3.fromRGB(250, 130, 170)),
		Size = { 0, 0.5, 1, 0.42 }, Transparency = { 0, 0.5, 0.2, 0.05, 0.8, 0.15, 1, 1 },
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

-- 2 · JELLYFISH — настоящие пузыри (и лопаются), cel-всплески воды вокруг
-- седока, синие cel-молнии по куполу, пульс биолюминесценции, бирюзовая лампа.
AURAS[2] = function(model, seat, spec)
	local c = att(seat, "AuraCenter", Vector3.new(0, 0.6, 0))
	local glow = Color3.fromRGB(110, 230, 255)
	emitter(c, {
		Name = "Bubbles", Texture = T.bubble, Color = cs(Color3.fromRGB(200, 245, 255), glow), Size = { 0, 0.25, 1, 0.7 }, Transparency = { 0, 0.3, 0.8, 0.35, 1, 1 },
		LightEmission = 0.6, Lifetime = { 1.4, 2.2 }, Rate = 14, Speed = { 1.5, 3 },
		Shape = Enum.ParticleEmitterShape.Box, Acceleration = Vector3.new(0, 2.5, 0), Drag = 0.5,
		SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top, RotSpeed = { -30, 30 }, Enabled = false,
	})
	local top = att(seat, "AuraTop", Vector3.new(0, 4.2, 0))
	emitter(top, {
		Name = "Pops", Texture = T.fbBubblePop, Flipbook = 2, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 12, 16 },
		Color = cs(Color3.new(1, 1, 1), glow), Size = { 0, 0.8, 1, 1.1 }, Transparency = { 0, 0.2, 1, 0.5 }, LightEmission = 0.7,
		Lifetime = { 0.3, 0.4 }, Rate = 5, Speed = { 0.5, 1.5 }, Shape = Enum.ParticleEmitterShape.Box,
		SpreadAngle = Vector2.new(120, 120), EmissionDirection = Enum.NormalId.Top, Enabled = false,
	})
	-- водяная аура: cel-всплески позади силуэта седока (Water-Aura-01)
	local body = att(seat, "AuraBody", Vector3.new(0, 2.2, 0.2))
	emitter(body, {
		Name = "Water", Texture = T.fbCelWater, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 14, 18 },
		Color = cs(Color3.fromRGB(120, 200, 255), Color3.fromRGB(40, 130, 255)), Size = { 0, 2.0, 0.5, 2.6, 1, 1.8 },
		Transparency = { 0, 1, 0.15, 0.15, 0.7, 0.3, 1, 1 }, LightEmission = 0.5, ZOffset = -1.5, LockedToPart = true,
		Lifetime = { 0.7, 0.9 }, Rate = 8, Speed = { 0.5, 1.5 }, SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Top,
		Rotation = { -360, 360 }, Enabled = false,
	})
	emitter(c, {
		Name = "Pulse", Texture = T.glowBall, Color = cs(glow, Color3.fromRGB(60, 120, 255)),
		Size = { 0, 3, 0.5, 7, 1, 8 }, Transparency = { 0, 0.6, 0.5, 0.85, 1, 1 }, LightEmission = 1,
		Lifetime = 1.2, Rate = 1.3, Speed = 0, LockedToPart = true, ZOffset = -2, Enabled = false,
	})
	emitter(c, {
		Name = "Motes", Texture = T.star, Color = cs(Color3.new(1, 1, 1), glow),
		Size = { 0, 0.35, 1, 0 }, LightEmission = 1, Lifetime = { 0.8, 1.4 }, Rate = 12, Speed = { 0.5, 1.5 },
		Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1, 0), Enabled = false,
	})
	-- пока едут — БУРЯ сильнее: крупные cel-молнии по куполу
	local dome = att(seat, "AuraDome", Vector3.new(0, 1.6, 0))
	emitter(dome, {
		Name = "Bolts", Texture = T.fbLightning, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 28, 36 },
		Color = cs(Color3.new(1, 1, 1), Color3.fromRGB(40, 140, 255)), Size = { 0, 2.6, 1, 2.2 }, LightEmission = 1,
		Transparency = { 0, 0.1, 0.7, 0.2, 1, 1 }, Lifetime = { 0.3, 0.45 }, Rate = 6, Speed = { 0.5, 1.5 },
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, SpreadAngle = Vector2.new(180, 180),
		ZOffset = 0.5, Rotation = { 0, 360 }, Enabled = false,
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

-- 3 · OCTOPUS — плотные cel-клубы чернил позади, пузыри, лиловые искры
-- и ФАКЕЛЫ СИФОНОВ: пока едут, из двух сифонов бьют cel-струи огнемёта
-- (Squash растёт по жизни — язык вытягивается вдоль скорости).
AURAS[3] = function(model, seat, spec)
	local ink = Color3.fromRGB(70, 30, 110)
	local back = att(seat, "AuraBack", Vector3.new(0, 0.8, 2.4))
	emitter(back, {
		Name = "Ink", Texture = T.fbCelSmoke2, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 10, 14 },
		Color = cs(ink, Color3.fromRGB(20, 8, 36)), Size = { 0, 1.4, 0.5, 3.4, 1, 4.4 }, Transparency = { 0, 0.2, 0.6, 0.5, 1, 1 },
		Lifetime = { 1.0, 1.5 }, Rate = 8, Speed = { 2, 4 }, SpreadAngle = Vector2.new(45, 45),
		EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 0.8, 0), Drag = 1.5,
		RotSpeed = { -40, 40 }, Rotation = { 0, 360 }, Enabled = false,
	})
	local c = att(seat, "AuraCenter", Vector3.new(0, 0.6, 0))
	emitter(c, {
		Name = "Bubbles", Texture = T.bubble, Color = cs(Color3.fromRGB(230, 210, 255), Color3.fromRGB(180, 140, 255)), Size = { 0, 0.2, 1, 0.6 }, Transparency = { 0, 0.3, 1, 1 },
		LightEmission = 0.5, Lifetime = { 1.2, 2.0 }, Rate = 10, Speed = { 1.5, 3 }, Shape = Enum.ParticleEmitterShape.Box,
		Acceleration = Vector3.new(0, 2.5, 0), SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top, RotSpeed = { -30, 30 }, Enabled = false,
	})
	emitter(c, {
		Name = "Sparks", Texture = T.star4, Color = cs(Color3.new(1, 1, 1), Color3.fromRGB(200, 120, 255)),
		Size = { 0, 0.6, 1, 0 }, LightEmission = 1, Lifetime = { 0.6, 1.0 }, Rate = 8, Speed = { 1, 3 },
		Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), RotSpeed = { -180, 180 }, Enabled = false,
	})
	-- факелы сифонов: те же точки, что у Idle-струй, но свой аттачмент —
	-- setAura обходит Idle стороной
	for _, side in ipairs({ -1, 1 }) do
		local jet = att(seat, side < 0 and "AuraJetL" or "AuraJetR", Vector3.new(side * 0.9, 0.2, 2.0))
		emitter(jet, {
			Name = "Burner", Texture = T.fbFlameJet, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 16, 20 },
			Color = cs(0, Color3.fromRGB(200, 250, 255), 0.4, Color3.fromRGB(110, 200, 255), 1, Color3.fromRGB(140, 60, 220)),
			Size = { 0, 0.3, 0.3, 1.4, 1, 0.6 }, Squash = { 0, 0.5, 1, 3 }, Transparency = { 0, 0.1, 0.7, 0.2, 1, 1 }, LightEmission = 0.9,
			Orientation = Enum.ParticleOrientation.VelocityParallel, Lifetime = { 0.4, 0.55 }, Rate = 12, Speed = { 10, 14 },
			SpreadAngle = Vector2.new(6, 6), EmissionDirection = Enum.NormalId.Back, Rotation = -90, ZOffset = 0.3, Drag = 1, Enabled = false,
		})
	end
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
		Name = "Bubbles", Texture = T.bubble, Color = cs(Color3.fromRGB(230, 210, 255), Color3.fromRGB(180, 140, 255)), Size = { 0, 0.2, 1, 0.5 }, Transparency = { 0, 0.4, 1, 1 },
		LightEmission = 0.5, Lifetime = { 1.4, 2.2 }, Rate = 3, Speed = { 1, 2 }, Shape = Enum.ParticleEmitterShape.Box,
		Acceleration = Vector3.new(0, 2, 0), SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top, RotSpeed = { -30, 30 }, Enabled = true,
	})
end

-- 4 · VALKYRIE — золотые перья, лучи света, искры, золотая лампа и ЗОЛОТАЯ
-- КОРОНА: два веера лучей (Beam с бегущей текстурой) от боков велосипеда
-- к точке над головой седока, над ней крутится звезда и сыплются
-- звёздочки, у оснований вееров пульсируют звёзды-шары (RNG-Aura-02).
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
		Size = { 0, 0.9, 0.4, 0.7, 1, 0 }, LightEmission = 1, Lifetime = { 0.6, 1.1 }, Rate = 16, Speed = { 1, 3 },
		Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1.5, 0),
		RotSpeed = { -120, 120 }, Enabled = false,
	})
	-- корона: макушка над головой седока (голова на ~4.6 над седлом)
	local crown = att(seat, "AuraCrown", Vector3.new(0, 6.4, 0))
	emitter(crown, {
		Name = "Star", Texture = T.crownCollide, Color = cs(Color3.new(1, 1, 1), gold), Size = { 0, 1.2, 0.5, 3.2, 1, 0.6 },
		Transparency = { 0, 0.5, 0.3, 0, 1, 1 }, LightEmission = 1, Lifetime = 0.9, Rate = 2.5, Speed = 0, LockedToPart = true,
		RotSpeed = { -500, -500 }, Rotation = { 0, 360 }, ZOffset = 1, Enabled = false,
	})
	emitter(crown, {
		Name = "Stars", Texture = T.crownStars, Color = cs(Color3.new(1, 1, 1), gold), Size = { 0, 0, 0.4, 0.9, 1, 0 },
		LightEmission = 1, Lifetime = 1, Rate = 12, Speed = { 3, 5 }, SpreadAngle = Vector2.new(360, 360), Rotation = { 0, 360 }, ZOffset = 1, Enabled = false,
	})
	for _, side in ipairs({ -1, 1 }) do
		local base = att(seat, side < 0 and "AuraFanL" or "AuraFanR", Vector3.new(side * 3.4, 0.9, 0))
		for i, tex in ipairs({ T.crownRay, T.rayFan2 }) do
			local b = Instance.new("Beam")
			b.Name = "Fan" .. i
			b.Attachment0, b.Attachment1 = base, crown
			b.Texture = tex
			b.TextureMode = Enum.TextureMode.Stretch
			b.TextureSpeed = 3
			b.TextureLength = 1
			b.Width0, b.Width1 = 0.4, i == 1 and 3.6 or 2.2
			-- золото и неполная эмиссия: белый с Brightness 2 выбеливался
			-- в столб света, короны в нём не было
			b.Color = cs(Color3.fromRGB(255, 225, 140), Color3.fromRGB(255, 185, 50))
			b.Transparency = ns(0, 0.35, 1, 0.2)
			b.LightEmission = 0.8
			b.LightInfluence = 0
			b.Brightness = 0.9
			b.Segments = 10
			b.FaceCamera = true
			b.Enabled = false
			b.Parent = base
		end
		emitter(base, {
			Name = "Orb", Texture = T.starPop, Color = cs(Color3.new(1, 1, 1), gold), Size = { 0, 0, 0.3, 2.2, 0.7, 2.2, 1, 0 },
			Transparency = { 0, 1, 0.3, 0, 0.7, 0, 1, 1 }, LightEmission = 1, Lifetime = 1, Rate = 1.5, Speed = 0, LockedToPart = true, ZOffset = 1, Enabled = false,
		})
	end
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

-- 5 · SCORPION — яд с жала, багровый дым, cel-огонь на хвосте, ВИХРЬ
-- из линий вокруг колёс (Tornado-01, ужат под велосипед) и ЛАВОВЫЕ
-- ТРЕЩИНЫ на земле под ним, красная лампа. Жало, глаза и угли — в покое.
AURAS[8] = function(model, seat, spec)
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
		Name = "TailFire", Texture = T.fbCelFire, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 22, 30 },
		Color = cs(Color3.fromRGB(255, 200, 90), red), Size = { 0, 0.6, 0.3, 1.5, 1, 0.3 }, LightEmission = 0.9,
		Transparency = { 0, 0.1, 1, 0.5 }, Lifetime = { 0.4, 0.55 }, Rate = 9, Speed = { 2, 4 }, SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 4, 0), Rotation = { -30, 30 }, Enabled = false,
	})
	local c = att(seat, "AuraCenter", Vector3.new(0, 1.2, 0))
	emitter(c, {
		Name = "Smoke", Texture = T.fbSmokeGray, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 8, 12 },
		Color = cs(Color3.fromRGB(120, 20, 30), Color3.fromRGB(30, 8, 12)), Size = { 0, 1.2, 1, 3.8 }, Transparency = { 0, 0.4, 0.6, 0.65, 1, 1 },
		Lifetime = { 1.0, 1.6 }, Rate = 8, Speed = { 1, 2.5 }, Shape = Enum.ParticleEmitterShape.Box,
		SpreadAngle = Vector2.new(40, 40), EmissionDirection = Enum.NormalId.Back, Acceleration = Vector3.new(0, 1.2, 0), Drag = 1.2,
		RotSpeed = { -40, 40 }, Rotation = { 0, 360 }, Enabled = false,
	})
	-- вихрь из линий: кольца рождаются у земли и всходят, расширяясь
	local ground = att(seat, "AuraGround", Vector3.new(0, -2.5, 0))
	emitter(ground, {
		Name = "Vortex", Texture = T.windRing, Color = cs(Color3.fromRGB(255, 110, 70), Color3.fromRGB(200, 40, 30)),
		Size = { 0, 3, 0.6, 7, 1, 8.5 }, Transparency = { 0, 0.4, 0.3, 0.2, 1, 1 }, LightEmission = 0.8,
		Lifetime = { 0.7, 0.9 }, Rate = 6, Speed = { 3, 5 }, SpreadAngle = Vector2.new(4, 4),
		EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		RotSpeed = { 250, 250 }, Rotation = { 0, 360 }, Enabled = false,
	})
	emitter(ground, {
		Name = "Cracks", Texture = T.lavaCrack, Color = cs(Color3.fromRGB(255, 140, 40), Color3.fromRGB(220, 30, 10)),
		Size = { 0, 5, 0.3, 7.5, 1, 8 }, Transparency = { 0, 0.6, 0.2, 0, 0.6, 0.1, 1, 1 }, LightEmission = 1, -- чёрный фон текстуры: только аддитив
		Lifetime = { 1.0, 1.2 }, Rate = 1.2, Speed = 0.02, LockedToPart = true, ZOffset = 0.05,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Rotation = { 0, 360 }, Enabled = false,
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

-- ЕЩЁ ТРИ (20 сентября 2026; владелец: «добавим ещё три велосипеда,
-- дизайн покрасивее прошлых»). Phoenix, Comet и Seraph собраны из деталей
-- (Bikes.fromParts + BikeDecor.BUILD[6..8]); их аттачменты для покоя —
-- глаза, гребень, клюв, ядро кометы, хвост, нимб — сидят на СЕДЛЕ (decor
-- вешает их на PrimaryPart, Position уже в осях седла), крылья — тоже.
-- Своя точка на седле для езды берётся из Position такого аттачмента:
-- setAura включает только детей седла с Aura, а Idle помечается тут же.
local function decorAt(model: Model, seat: BasePart, name: string): Attachment?
	local a = model:FindFirstChild(name, true)
	if a and a:IsA("Attachment") and a.Parent == seat then return a end
	return nil
end

-- 6 · PHOENIX — пока едут: cel-языки огня из ядра каждого крыла, угли
-- вверх вокруг седока, огненный ореол за спиной, тёплая лампа; в покое:
-- пламя и искры на гребне, искры с клюва, тлеющие глаза, редкие угли по раме.
AURAS[5] = function(model, seat, _spec)
	local fire = Color3.fromRGB(255, 140, 40)
	local red = Color3.fromRGB(230, 50, 30)
	local gold = Color3.fromRGB(255, 225, 120)
	for _, name in ipairs({ "WingL", "WingR" }) do
		local w = decorAt(model, seat, name)
		if w then
			local a = att(seat, "Aura" .. name, w.Position)
			emitter(a, {
				Name = "WingFire", Texture = T.fbCelFlame, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 16, 22 },
				Color = cs(0, gold, 0.4, fire, 1, red), Size = { 0, 1.0, 0.5, 1.9, 1, 0.7 }, Transparency = { 0, 1, 0.15, 0.1, 0.7, 0.3, 1, 1 },
				LightEmission = 0.6, Lifetime = { 0.5, 0.7 }, Rate = 8, Speed = { 1, 2.5 }, SpreadAngle = Vector2.new(70, 25),
				EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 2.5, 0), Rotation = { -20, 20 }, Enabled = false,
			})
		end
	end
	local c = att(seat, "AuraCenter", Vector3.new(0, 1.2, 0))
	emitter(c, {
		Name = "Embers", Texture = T.ember, Color = cs(gold, red), Size = { 0, 0.3, 1, 0 }, LightEmission = 1,
		Lifetime = { 0.9, 1.5 }, Rate = 14, Speed = { 1.5, 3.5 }, Shape = Enum.ParticleEmitterShape.Box, SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 3, 0), Drag = 0.6, Enabled = false,
	})
	-- ореол: огненный шар за спиной, плотный — лучи одни читались бы дымкой
	local spirit = att(seat, "AuraSpirit", Vector3.new(0, 2.4, 0.2))
	seatHalo(spirit, { Name = "FireHalo", Texture = T.fireBall, Color = cs(fire, red), Size = { 0, 4.5, 0.5, 6.5, 1, 5 },
		Transparency = { 0, 1, 0.3, 0.45, 0.7, 0.55, 1, 1 }, Lifetime = 1.4, Rate = 0.8, RotSpeed = 20, ZOffset = -3 })
	light(c, Color3.fromRGB(255, 150, 60), 12, 1.4).Enabled = false
	speedLines(seat, fire, 10)
	-- в покое: гребень горит, клюв искрит, глаза тлеют, угли по раме
	local crest = decorAt(model, seat, "CrestTip")
	if crest then
		crest:SetAttribute("Idle", true)
		emitter(crest, {
			Name = "CrestFlame", Texture = T.fire, Color = cs(gold, red), Size = { 0, 0.7, 1, 0.2 }, Transparency = { 0, 0.15, 1, 1 },
			LightEmission = 1, Lifetime = { 0.3, 0.45 }, Rate = 12, Speed = { 1, 2 }, SpreadAngle = Vector2.new(18, 18),
			EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 4, 0), Enabled = true,
		})
		emitter(crest, {
			Name = "CrestSparks", Texture = T.ember, Color = cs(gold, fire), Size = { 0, 0.2, 1, 0 }, LightEmission = 1,
			Lifetime = { 0.5, 0.9 }, Rate = 6, Speed = { 1.5, 3 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -3, 0), Drag = 1, Enabled = true,
		})
	end
	local beak = decorAt(model, seat, "Beak")
	if beak then
		beak:SetAttribute("Idle", true)
		emitter(beak, {
			Name = "BeakSparks", Texture = T.ember, Color = cs(gold, red), Size = { 0, 0.16, 1, 0 }, LightEmission = 1,
			Lifetime = { 0.4, 0.7 }, Rate = 4, Speed = { 1, 2 }, SpreadAngle = Vector2.new(25, 25), EmissionDirection = Enum.NormalId.Bottom,
			Acceleration = Vector3.new(0, -6, 0), Enabled = true,
		})
	end
	for _, name in ipairs({ "EyeL", "EyeR" }) do
		local eye = decorAt(model, seat, name)
		if eye then
			eye:SetAttribute("Idle", true)
			emitter(eye, {
				Name = "EyeGlow", Texture = T.glowBall, Color = gold, Size = { 0, 0.45, 0.5, 0.7, 1, 0.45 },
				Transparency = { 0, 0.55, 0.5, 0.35, 1, 0.6 }, LightEmission = 1, Lifetime = 0.9, Rate = 1.1, Speed = 0, LockedToPart = true, Enabled = true,
			})
		end
	end
	local coals = idle(seat, "IdleCoals", Vector3.new(0, 0.3, 0.4))
	emitter(coals, {
		Name = "Coals", Texture = T.ember, Color = cs(gold, Color3.fromRGB(140, 30, 20)), Size = { 0, 0.2, 1, 0 },
		LightEmission = 1, Lifetime = { 0.8, 1.3 }, Rate = 3, Speed = { 0.5, 1.5 }, Shape = Enum.ParticleEmitterShape.Box,
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1.2, 0), Enabled = true,
	})
end

-- 7 · COMET — пока едут: ледяная пыль и осколки назад, снежинки-твинклы
-- вокруг седока, белая морозная дымка, бирюзовый ореол за спиной, ледяные
-- кольца у земли, холодная лампа; в покое: ядро пульсирует и искрит,
-- хвост курится инеем, редкие снежинки падают вокруг.
AURAS[6] = function(model, seat, _spec)
	local ice = Color3.fromRGB(150, 225, 255)
	local teal = Color3.fromRGB(90, 230, 240)
	local white = Color3.fromRGB(240, 250, 255)
	local back = att(seat, "AuraBack", Vector3.new(0, 1.0, 2.2))
	emitter(back, {
		Name = "IceDust", Texture = T.iceShards, Color = cs(white, ice), Size = { 0, 0.4, 0.5, 0.9, 1, 0.3 }, Transparency = { 0, 0.3, 0.7, 0.4, 1, 1 },
		LightEmission = 0.7, Lifetime = { 0.7, 1.1 }, Rate = 12, Speed = { 4, 8 }, SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Back, Drag = 1.2, RotSpeed = { -180, 180 }, Rotation = { 0, 360 }, Enabled = false,
	})
	emitter(back, {
		Name = "Mist", Texture = T.fbSmokeCel, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 10, 14 },
		Color = cs(white, ice), Size = { 0, 1.0, 0.5, 2.6, 1, 3.4 }, Transparency = { 0, 0.45, 0.6, 0.7, 1, 1 }, LightEmission = 0.3,
		Lifetime = { 0.9, 1.3 }, Rate = 6, Speed = { 2, 4 }, SpreadAngle = Vector2.new(40, 40), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, 0.6, 0), Drag = 1.4, RotSpeed = { -30, 30 }, Rotation = { 0, 360 }, Enabled = false,
	})
	local c = att(seat, "AuraCenter", Vector3.new(0, 1.6, 0))
	emitter(c, {
		Name = "Twinkles", Texture = T.twinkle, Color = cs(white, ice), Size = { 0, 0.5, 1, 0.7 }, Squash = { 0, 0, 0.5, -0.5, 1, 0.4 },
		Transparency = { 0, 0.3, 0.5, 0, 1, 1 }, LightEmission = 1, Lifetime = { 0.7, 1.1 }, Rate = 10, Speed = { 0.5, 1.5 },
		Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -1.2, 0), Enabled = false,
	})
	seatHalo(c, { Name = "TealHalo", Texture = T.glowBall, Color = cs(teal, Color3.fromRGB(60, 120, 255)), Size = { 0, 4, 0.5, 6.5, 1, 5.5 },
		Transparency = { 0, 1, 0.3, 0.55, 0.7, 0.6, 1, 1 }, Lifetime = 1.5, Rate = 0.8, ZOffset = -3 })
	local ground = att(seat, "AuraGround", Vector3.new(0, -2.5, 0))
	emitter(ground, {
		Name = "IceRings", Texture = T.fbRing, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookFramerate = { 6, 8 },
		Color = cs(white, teal), Size = { 0, 2.5, 1, 7.5 }, Transparency = { 0, 0.4, 1, 1 }, LightEmission = 0.9,
		Lifetime = { 0.9, 1.1 }, Rate = 0.9, Speed = 0, LockedToPart = true, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top, Enabled = false,
	})
	light(c, Color3.fromRGB(150, 220, 255), 12, 1.2).Enabled = false
	speedLines(seat, ice, 10)
	-- в покое
	local core = decorAt(model, seat, "CometCore")
	if core then
		core:SetAttribute("Idle", true)
		emitter(core, {
			Name = "CoreGlow", Texture = T.glowBall, Color = cs(white, teal), Size = { 0, 1.2, 0.5, 2.2, 1, 1.2 },
			Transparency = { 0, 0.6, 0.5, 0.35, 1, 0.65 }, LightEmission = 1, Lifetime = 1.1, Rate = 1.2, Speed = 0, LockedToPart = true, Enabled = true,
		})
		emitter(core, {
			Name = "CoreSparkle", Texture = T.star, Color = cs(white, ice), Size = { 0, 0.35, 1, 0 }, LightEmission = 1,
			Lifetime = { 0.7, 1.2 }, Rate = 6, Speed = { 0.5, 1.5 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.8, 0), Enabled = true,
		})
	end
	local tail = decorAt(model, seat, "CometTail")
	if tail then
		tail:SetAttribute("Idle", true)
		emitter(tail, {
			Name = "TailFrost", Texture = T.softBar, Color = cs(white, teal), Size = { 0, 0.3, 0.4, 0.55, 1, 0.1 }, Squash = { 0, 2, 1, 3.5 },
			Orientation = Enum.ParticleOrientation.VelocityParallel, Transparency = { 0, 0.3, 0.6, 0.5, 1, 1 }, LightEmission = 0.9,
			Lifetime = { 0.5, 0.8 }, Rate = 6, Speed = { 3, 5 }, SpreadAngle = Vector2.new(14, 14), EmissionDirection = Enum.NormalId.Back,
			Acceleration = Vector3.new(0, 1.5, 0), Enabled = true,
		})
	end
	local snow = idle(seat, "IdleSnow", Vector3.new(0, 3.5, 0))
	emitter(snow, {
		Name = "Snow", Texture = T.snowflake2, Color = cs(white, ice), Size = { 0, 0.3, 1, 0.22 }, Transparency = { 0, 0.4, 0.2, 0.1, 1, 1 },
		LightEmission = 0.5, Lifetime = { 1.8, 2.6 }, Rate = 3, Speed = { 0.2, 0.6 }, Shape = Enum.ParticleEmitterShape.Box,
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -1.4, 0), Drag = 1.2, RotSpeed = { -60, 60 }, Rotation = { 0, 360 }, Enabled = true,
	})
end

-- 8 · SERAPH — пока едут: золотая пыль и перья вокруг, веер лучей за
-- спиной, нимб вспыхивает звездой и сыплет звёздочки, круг света на
-- земле, золотая лампа; в покое: нимб мягко светится и искрит, редкое
-- перо слетает, золотая пыль вокруг.
AURAS[7] = function(model, seat, _spec)
	local gold = Color3.fromRGB(255, 215, 110)
	local cream = Color3.fromRGB(255, 248, 225)
	local c = att(seat, "AuraCenter", Vector3.new(0, 2.0, 0))
	emitter(c, {
		Name = "GoldDust", Texture = T.star, Color = cs(cream, gold), Size = { 0, 0.5, 0.4, 0.4, 1, 0 }, LightEmission = 1,
		Lifetime = { 0.8, 1.4 }, Rate = 16, Speed = { 0.8, 2.5 }, Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 1.2, 0), RotSpeed = { -120, 120 }, Enabled = false,
	})
	emitter(c, {
		Name = "Feathers", Texture = T.feather, Color = cs(cream, gold), Size = { 0, 0.8, 1, 0.7 },
		Transparency = { 0, 0.5, 0.15, 0, 0.8, 0.1, 1, 1 }, LightEmission = 0.4, Lifetime = { 1.6, 2.4 }, Rate = 6, Speed = { 1.5, 3 },
		Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -2.0, 0), Drag = 1.8,
		RotSpeed = { -160, 160 }, Rotation = { 0, 360 }, Enabled = false,
	})
	seatHalo(c, { Name = "Rays", Texture = T.rays, Color = cs(cream, gold), Size = { 0, 6, 0.5, 12, 1, 13 },
		Transparency = { 0, 0.75, 0.4, 0.4, 1, 1 }, Lifetime = 1.4, Rate = 1.2, RotSpeed = 20, ZOffset = -2.5 })
	local nimbus = decorAt(model, seat, "HaloTop")
	local hp = nimbus and nimbus.Position or Vector3.new(0, 5.5, 0)
	local crown = att(seat, "AuraHalo", hp)
	emitter(crown, {
		Name = "Star", Texture = T.crownCollide, Color = cs(Color3.new(1, 1, 1), gold), Size = { 0, 1.4, 0.5, 3.6, 1, 0.8 },
		Transparency = { 0, 0.5, 0.3, 0, 1, 1 }, LightEmission = 1, Lifetime = 0.9, Rate = 2.2, Speed = 0, LockedToPart = true,
		RotSpeed = { -400, -400 }, Rotation = { 0, 360 }, ZOffset = 1, Enabled = false,
	})
	emitter(crown, {
		Name = "Stars", Texture = T.crownStars, Color = cs(Color3.new(1, 1, 1), gold), Size = { 0, 0, 0.4, 0.9, 1, 0 },
		LightEmission = 1, Lifetime = 1, Rate = 10, Speed = { 2.5, 4.5 }, SpreadAngle = Vector2.new(360, 360), Rotation = { 0, 360 }, ZOffset = 1, Enabled = false,
	})
	local ground = att(seat, "AuraGround", Vector3.new(0, -2.5, 0))
	emitter(ground, {
		Name = "Light", Texture = T.ringSoft, Color = cs(cream, gold), Size = { 0, 4, 1, 9 }, Transparency = { 0, 0.5, 1, 1 },
		LightEmission = 0.9, Lifetime = { 1.0, 1.2 }, Rate = 0.8, Speed = 0, LockedToPart = true,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Enabled = false,
	})
	light(c, Color3.fromRGB(255, 225, 150), 13, 1.5).Enabled = false
	speedLines(seat, gold, 10)
	-- в покое: нимб светится и искрит, перо слетает, пыль
	if nimbus then
		nimbus:SetAttribute("Idle", true)
		emitter(nimbus, {
			Name = "HaloGlow", Texture = T.glowBall, Color = cs(cream, gold), Size = { 0, 2.2, 0.5, 3.2, 1, 2.2 },
			Transparency = { 0, 0.7, 0.5, 0.5, 1, 0.75 }, LightEmission = 1, Lifetime = 1.4, Rate = 0.9, Speed = 0, LockedToPart = true, ZOffset = -0.5, Enabled = true,
		})
		emitter(nimbus, {
			Name = "HaloSparkle", Texture = T.star4, Color = cs(Color3.new(1, 1, 1), gold), Size = { 0, 0.5, 1, 0 }, LightEmission = 1,
			Lifetime = { 0.6, 1.0 }, Rate = 4, Speed = { 0.5, 1.5 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.8, 0),
			RotSpeed = { -120, 120 }, Enabled = true,
		})
	end
	local dust = idle(seat, "IdleDust", Vector3.new(0, 1.0, 0))
	emitter(dust, {
		Name = "Dust", Texture = T.star, Color = cs(cream, gold), Size = { 0, 0, 0.3, 0.3, 1, 0 }, Transparency = { 0, 0.3, 1, 0.5 },
		LightEmission = 1, Lifetime = { 1.6, 2.6 }, Rate = 10, Speed = { 0.3, 0.9 }, Shape = Enum.ParticleEmitterShape.Box,
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.6, 0), Drag = 0.5, RotSpeed = { -90, 90 }, Enabled = true,
	})
	emitter(dust, {
		Name = "Drift", Texture = T.feather, Color = cs(cream, gold), Size = { 0, 0.7, 1, 0.6 }, Transparency = { 0, 0.5, 0.2, 0.05, 0.8, 0.15, 1, 1 },
		LightEmission = 0.3, Lifetime = { 2.0, 3.0 }, Rate = 0.8, Speed = { 0.5, 1.2 }, SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -1.2, 0), Drag = 2, RotSpeed = { -120, 120 }, Rotation = { 0, 360 }, Enabled = true,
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

-- Включить/выключить всё, что аура повесила на седло (эмиттеры, лучи
-- короны и лампы).
function FX.setAura(seat: BasePart, on: boolean)
	for _, a in ipairs(seat:GetChildren()) do
		if a:IsA("Attachment") and a:GetAttribute("Aura") and not a:GetAttribute("Idle") then
			for _, e in ipairs(a:GetChildren()) do
				if e:IsA("ParticleEmitter") or e:IsA("PointLight") or e:IsA("Beam") then e.Enabled = on end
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
-- у уровней 2–4 и всё живое на последней: уровень должен быть виден
-- в чужих руках и в покое. Ручка стоит стоймя (BAT_UP): бита лежит
-- вдоль +Y ручки.
--
-- ЛЕСТНИЦА (второй проход, сентябрь 2026; владелец: «хорошие эффекты
-- на биту», последняя — «выглядит так себе»). ПО ФАКТИЧЕСКИМ МЕШАМ
-- (bat2 в месте — красная пластиковая, bat3 — стальная с бирюзовой
-- полосой; первая версия вешала «сталь» на второй уровень и «жар»
-- на третий, как у запасных бит из деталей, и на красной бите мерцал
-- холодный блик, а на стальной горел огонь): +2 жар — языки огня,
-- угли, тёплый ореол, лампа; +3 заряженная сталь — крупные
-- четырёхлучевые блики, холодный ореол, синие разряды, лампа;
-- +4 золото — искры, лучи-«шайн», тёплый ореол, лампа; +5 —
-- две ленты звёзд полукругом вокруг барабана с бегущей текстурой
-- («орбиты»), искры и плазменный дым ИЗ ЯДРА (эмиттеры на самой детали
-- Core: объём, а не точка — из аттачмента частицы шли бы из одной
-- точки), пульс, ореол и мерцание навершия, лампа. Каждая ступень
-- со второй на замах даёт ВСПЫШКУ на торце: эмиттеры с атрибутом
-- Swing = сколько частиц, FX.slash их Emit-ит (Emit локальный, но слэш
-- и так рисует каждый клиент сам); у пятой — ещё широкий второй
-- слэш-серп. Текстуры, которых нет в T, — из паков владельца
-- (Particle_effects_L0stCompass, VFX_PACK_Euphoric, PDS Decals),
-- проверены PreloadAsync 18 сентября 2026.
----------------------------------------------------------------
local BT = {
	orbitStars = "rbxassetid://426579110",   -- россыпь звёздочек (лента)
	cartoonStar = "rbxassetid://244221535",  -- толстая четырёхлучевая звезда с обводкой
	celSmoke = "rbxassetid://16669188960",   -- cel-клуб дыма, флипбук 4×4
	twinkle = "rbxassetid://10598374841",    -- крупный четырёхлучевой «твинкл»
	arcSlash = "rbxassetid://11189077263",   -- аниме-серп, флипбук 2×2
	hitStar = "rbxassetid://8096224517",     -- шипастая звезда-вспышка
	shine = "rbxassetid://1053548563",       -- луч «шайна»
}

local BAT = {
	[0] = { slash = Color3.fromRGB(255, 250, 230), alpha = 0.55, width = 0.85, life = 0.16, bright = 1 },
	[1] = { slash = Color3.fromRGB(255, 240, 200), alpha = 0.45, width = 0.9, life = 0.18, bright = 1 },
	[2] = { slash = Color3.fromRGB(255, 90, 60), alpha = 0.15, width = 1.05, life = 0.22, bright = 1.8, tip = "red", texture = T.flames },
	[3] = { slash = Color3.fromRGB(230, 240, 255), alpha = 0.08, width = 1.2, life = 0.26, bright = 2.2, tip = "steel" },
	[4] = { slash = Color3.fromRGB(255, 220, 90), alpha = 0.04, width = 1.3, life = 0.28, bright = 2.4, tip = "gold", texture = T.energy },
	-- +5: серп от бледно-лилового к фиолетовому, а не от белого — с белым
	-- слэш на замахе выбеливался в пятно и цвет биты терялся
	[5] = { slash = Color3.fromRGB(150, 70, 255), from = Color3.fromRGB(215, 175, 255), alpha = 0.0, width = 1.45, life = 0.34, bright = 1.8, tip = "void", texture = T.plasma },
}

-- Лента звёзд полукругом вокруг барабана: аттачменты по обе стороны оси,
-- их оси X — касательные, CurveSize выгибает ленту наружу, и две такие
-- ленты дают «орбиту» вокруг ствола; текстура бежит — звёзды плывут.
local function orbit(handle: BasePart, i: number, y0: number, y1: number, r: number, color: Color3)
	local a0ang, a1ang = i * math.pi, i * math.pi + math.pi
	local p0 = Vector3.new(math.cos(a0ang) * r, y0, math.sin(a0ang) * r)
	local p1 = Vector3.new(math.cos(a1ang) * r, y1, math.sin(a1ang) * r)
	local t0 = Vector3.new(-math.sin(a0ang), 0, math.cos(a0ang))
	local t1 = -Vector3.new(-math.sin(a1ang), 0, math.cos(a1ang))
	local a0 = att(handle, "Orbit" .. i .. "A")
	a0.CFrame = CFrame.fromMatrix(p0, t0, Vector3.yAxis, t0:Cross(Vector3.yAxis))
	local a1 = att(handle, "Orbit" .. i .. "B")
	a1.CFrame = CFrame.fromMatrix(p1, t1, Vector3.yAxis, t1:Cross(Vector3.yAxis))
	local b = Instance.new("Beam")
	b.Name = "Orbit" .. i
	b.Attachment0, b.Attachment1 = a0, a1
	-- звёзды на ленте 1.1 шириной с шагом 0.8: тоньше и реже (0.55 и 1.6)
	-- с пяти студов они читались мошкарой
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = BT.orbitStars, Enum.TextureMode.Wrap, 0.8, 0.35 + i * 0.1
	b.Width0, b.Width1 = 1.1, 1.1
	b.LightEmission, b.LightInfluence = 1, 0
	b.Color = cs(Color3.new(1, 1, 1), color)
	b.Transparency = ns(0.05)
	b.FaceCamera, b.Segments, b.ZOffset = true, 16, 0.2
	b.CurveSize0, b.CurveSize1 = r * 1.6, r * 1.6
	b.Parent = handle
	return b
end

function FX.bat(tool: Tool, handle: BasePart, level: number, minY: number, maxY: number, thick: number)
	local p = BAT[math.clamp(level or 0, 0, 5)]
	local len = maxY - minY
	local a0 = att(handle, "SlashA", Vector3.new(0, minY + len * 0.42, 0))
	local a1 = att(handle, "SlashB", Vector3.new(0, maxY + 0.15, 0))
	local t = ribbonTrail(a0, a1, {
		Name = "Slash", Enabled = false,
		Color = cs(p.from or Color3.new(1, 1, 1), p.slash),
		Transparency = { 0, p.alpha, 0.5, p.alpha + 0.25, 1, 1 },
		WidthScale = { 0, p.width, 1, 0.3 },
		Lifetime = p.life, LightEmission = 1, Brightness = p.bright,
		Texture = p.texture or T.wideBar, TextureMode = Enum.TextureMode.Stretch, TextureLength = 1,
		MinLength = 0.05,
	})
	t.Parent = handle
	if not p.tip then return end
	local tip = att(handle, "BatTip", Vector3.new(0, maxY - 0.2, 0))
	-- вспышка на замах: Rate 0, частицы даёт только Emit из FX.slash
	local function swing(props, n: number)
		local e = emitter(tip, props)
		e:SetAttribute("Swing", n)
		return e
	end
	if p.tip == "steel" then
		local cold = Color3.fromRGB(225, 238, 255)
		emitter(tip, {
			Name = "Glint", Texture = BT.twinkle, Color = Color3.new(1, 1, 1), Size = { 0, 0, 0.4, 1.3, 1, 0 },
			Squash = { 0, 0, 0.35, -0.5, 0.65, 0.5, 1, 0 }, LightEmission = 1, Lifetime = { 0.35, 0.5 }, Rate = 4, Speed = 0,
			LockedToPart = true, RotSpeed = { -40, 40 }, ZOffset = 0.4, Enabled = true,
		})
		emitter(tip, {
			Name = "Sheen", Texture = T.glowBall, Color = cold, Size = { 0, 1.0, 0.5, 1.4, 1, 1.0 },
			Transparency = { 0, 0.72, 0.5, 0.58, 1, 0.72 }, LightEmission = 1, Lifetime = 1, Rate = 1, Speed = 0, LockedToPart = true, Enabled = true,
		})
		emitter(tip, {
			Name = "Arcs", Texture = T.fbBolt, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 20, 28 },
			Color = cs(Color3.new(1, 1, 1), Color3.fromRGB(120, 190, 255)), Size = { 0, 1.2, 1, 1.8 }, Transparency = { 0, 0.25, 0.7, 0.35, 1, 1 },
			LightEmission = 1, Lifetime = { 0.3, 0.5 }, Rate = 3, Speed = 0, Rotation = { 0, 360 }, LockedToPart = true, ZOffset = 0.2, Enabled = true,
		})
		light(tip, cold, 7, 0.8)
		swing({ Name = "SwingStar", Texture = BT.hitStar, Color = cs(Color3.new(1, 1, 1), cold), Size = { 0, 2.6, 1, 0 },
			Transparency = { 0, 0, 0.6, 0.1, 1, 1 }, LightEmission = 1, Lifetime = 0.3, Speed = 0, Rotation = { 0, 360 }, LockedToPart = true }, 1)
		swing({ Name = "SwingArc", Texture = BT.arcSlash, Flipbook = 2, FlipbookFramerate = { 16, 16 }, Color = Color3.new(1, 1, 1),
			Size = { 0, 3.2, 1, 2.4 }, Transparency = { 0, 0, 0.7, 0.2, 1, 1 }, LightEmission = 1, Lifetime = 0.25, Speed = 0,
			Rotation = { 0, 360 }, LockedToPart = true }, 1)
	elseif p.tip == "red" then
		local hot, deep = Color3.fromRGB(255, 200, 120), Color3.fromRGB(255, 60, 30)
		emitter(tip, {
			Name = "Heat", Texture = T.fire, Color = cs(hot, deep),
			Size = { 0, 0.8, 1, 0.15 }, Transparency = { 0, 0.25, 1, 1 }, LightEmission = 1, Lifetime = { 0.3, 0.55 }, Rate = 20,
			Speed = { 0.6, 1.8 }, Shape = Enum.ParticleEmitterShape.Box, Acceleration = Vector3.new(0, 3.5, 0), Enabled = true,
		})
		emitter(tip, {
			Name = "Embers", Texture = T.ember, Color = cs(Color3.fromRGB(255, 180, 90), deep),
			Size = { 0, 0.28, 1, 0 }, LightEmission = 1, Lifetime = { 0.5, 0.9 }, Rate = 12, Speed = { 1.2, 3.5 },
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 2, 0), Enabled = true,
		})
		emitter(tip, {
			Name = "HeatGlow", Texture = T.glowBall, Color = Color3.fromRGB(255, 120, 60), Size = { 0, 0.8, 0.5, 1.2, 1, 0.8 },
			Transparency = { 0, 0.75, 0.5, 0.62, 1, 0.75 }, LightEmission = 1, Lifetime = 1, Rate = 1, Speed = 0, LockedToPart = true, Enabled = true,
		})
		light(tip, Color3.fromRGB(255, 90, 50), 8, 1.1)
		swing({ Name = "SwingStar", Texture = BT.hitStar, Color = cs(Color3.new(1, 1, 1), deep), Size = { 0, 3.0, 1, 0 },
			Transparency = { 0, 0, 0.6, 0.1, 1, 1 }, LightEmission = 1, Lifetime = 0.3, Speed = 0, Rotation = { 0, 360 }, LockedToPart = true }, 1)
		swing({ Name = "SwingEmbers", Texture = T.ember, Color = cs(hot, deep), Size = { 0, 0.35, 1, 0 }, LightEmission = 1,
			Lifetime = { 0.4, 0.7 }, Speed = { 5, 11 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -12, 0), Drag = 2 }, 10)
	elseif p.tip == "gold" then
		local gold = Color3.fromRGB(255, 210, 90)
		emitter(tip, {
			Name = "Sparkle", Texture = T.star4, Color = cs(Color3.new(1, 1, 1), gold),
			Size = { 0, 0.7, 0.4, 0.55, 1, 0 }, LightEmission = 1, Lifetime = { 0.5, 0.9 }, Rate = 14, Speed = { 0.8, 2.2 },
			Shape = Enum.ParticleEmitterShape.Sphere, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -2, 0),
			RotSpeed = { -150, 150 }, Enabled = true,
		})
		emitter(tip, {
			Name = "Shine", Texture = BT.shine, Color = cs(Color3.new(1, 1, 1), gold), Size = { 0, 0.9, 0.5, 2.0, 1, 0.9 },
			Transparency = { 0, 1, 0.5, 0.5, 1, 1 }, LightEmission = 1, Lifetime = 0.9, Rate = 3, Speed = 0,
			Rotation = { 0, 360 }, RotSpeed = { -15, 15 }, LockedToPart = true, ZOffset = 0.3, Enabled = true,
		})
		emitter(tip, {
			Name = "Glow", Texture = T.glowBall, Color = Color3.fromRGB(255, 220, 120), Size = { 0, 1.3, 0.5, 1.9, 1, 1.3 },
			Transparency = { 0, 0.62, 0.5, 0.48, 1, 0.62 }, LightEmission = 1, Lifetime = 1, Rate = 1, Speed = 0, LockedToPart = true, Enabled = true,
		})
		light(tip, Color3.fromRGB(255, 200, 90), 9, 1.2)
		swing({ Name = "SwingStar", Texture = BT.hitStar, Color = cs(Color3.new(1, 1, 1), gold), Size = { 0, 3.2, 1, 0 },
			Transparency = { 0, 0, 0.6, 0.1, 1, 1 }, LightEmission = 1, Lifetime = 0.32, Speed = 0, Rotation = { 0, 360 }, LockedToPart = true }, 1)
		swing({ Name = "SwingStars", Texture = BT.cartoonStar, Color = cs(Color3.new(1, 1, 1), gold), Size = { 0, 0.55, 1, 0 }, LightEmission = 1,
			Lifetime = { 0.4, 0.7 }, Speed = { 5, 12 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -10, 0), Drag = 2,
			RotSpeed = { -200, 200 } }, 10)
	elseif p.tip == "void" then
		local violet, pale = Color3.fromRGB(96, 30, 200), Color3.fromRGB(190, 130, 255)
		-- где барабан, знает GearModels.finalBat; без атрибутов — по габариту
		local y0: number = (handle:GetAttribute("BarrelY0") :: number?) or (minY + len * 0.55)
		local y1: number = (handle:GetAttribute("BarrelY1") :: number?) or (maxY - 0.5)
		local r: number = ((handle:GetAttribute("BarrelR") :: number?) or thick) + 0.12
		orbit(handle, 0, y0 + 0.15, y1 - 0.1, r, pale)
		orbit(handle, 1, y0 + 0.15, y1 - 0.1, r, pale)
		-- искры и плазма из ядра: объём детали Core, LockedToPart у искр —
		-- едут с битой; дым не заперт, на замахе остаётся шлейфом
		local core = tool:FindFirstChild("Core") or tip
		emitter(core, {
			Name = "CoreSparks", Texture = BT.cartoonStar, Color = cs(pale, Color3.new(1, 1, 1)), Size = { 0, 0, 0.2, 0.32, 1, 0 },
			LightEmission = 1, Lifetime = { 1.2, 2 }, Rate = 7, Speed = { 0.5, 1.1 }, SpreadAngle = Vector2.new(180, 180),
			LockedToPart = true, RotSpeed = { -120, 120 }, Rotation = { 0, 360 }, Enabled = true,
		})
		emitter(core, {
			Name = "Plasma", Texture = BT.celSmoke, Flipbook = 4, Color = cs(Color3.fromRGB(120, 60, 200), Color3.fromRGB(40, 24, 70)),
			Size = { 0, 0.5, 1, 1.2 }, Transparency = { 0, 0.35, 1, 1 }, LightEmission = 0.35, Lifetime = { 0.8, 1.1 }, Rate = 6,
			Speed = { 0.3, 0.7 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1.6, 0),
			RotSpeed = { -40, 40 }, Rotation = { 0, 360 }, ZOffset = -0.3, Enabled = true,
		})
		-- навершие: пульс кольцом, ореол, мерцание, лампа
		tip.Position = Vector3.new(0, maxY - 0.25, 0)
		emitter(tip, {
			Name = "Pulse", Texture = T.fbRing, Flipbook = 4, FlipbookFramerate = { 20, 20 }, Color = cs(pale, Color3.new(1, 1, 1)),
			Size = { 0, 0.8, 1, 2.6 }, Transparency = { 0, 0.15, 1, 1 }, LightEmission = 1, Lifetime = 0.8, Rate = 1.3, Speed = 0,
			LockedToPart = true, Enabled = true,
		})
		emitter(tip, {
			Name = "Glow", Texture = T.glowBall, Color = violet, Size = { 0, 1.2, 0.5, 1.7, 1, 1.2 },
			Transparency = { 0, 0.55, 0.5, 0.4, 1, 0.55 }, LightEmission = 1, Lifetime = 1, Rate = 1, Speed = 0, LockedToPart = true, Enabled = true,
		})
		emitter(tip, {
			Name = "Twinkle", Texture = BT.twinkle, Color = cs(Color3.new(1, 1, 1), pale), Size = { 0, 0, 0.4, 1.6, 1, 0 },
			Squash = { 0, 0, 0.35, -0.6, 0.6, 0.6, 1, 0 }, LightEmission = 1, Lifetime = { 0.35, 0.5 }, Rate = 1.6, Speed = 0,
			LockedToPart = true, ZOffset = 0.5, Enabled = true,
		})
		light(tip, violet, 10, 1.2)
		-- замах: шипастая вспышка, серп и веер звёзд с торца, плюс широкий слэш
		swing({ Name = "SwingStar", Texture = BT.hitStar, Color = cs(Color3.new(1, 1, 1), pale), Size = { 0, 3.6, 1, 0 },
			Transparency = { 0, 0, 0.6, 0.1, 1, 1 }, LightEmission = 1, Lifetime = 0.35, Speed = 0, Rotation = { 0, 360 }, LockedToPart = true }, 1)
		swing({ Name = "SwingArc", Texture = BT.arcSlash, Flipbook = 2, FlipbookFramerate = { 16, 16 }, Color = cs(Color3.new(1, 1, 1), pale),
			Size = { 0, 5, 1, 3.6 }, Transparency = { 0, 0, 0.7, 0.2, 1, 1 }, LightEmission = 1, Lifetime = 0.3, Speed = 0,
			Rotation = { 0, 360 }, LockedToPart = true }, 1)
		swing({ Name = "SwingStars", Texture = BT.cartoonStar, Color = cs(Color3.new(1, 1, 1), pale), Size = { 0, 0.6, 1, 0 }, LightEmission = 1,
			Lifetime = { 0.4, 0.8 }, Speed = { 6, 14 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -10, 0), Drag = 2,
			RotSpeed = { -240, 240 } }, 12)
		local w0 = att(handle, "SlashWideA", Vector3.new(0, minY + len * 0.3, 0))
		local w1 = att(handle, "SlashWideB", Vector3.new(0, maxY + 0.9, 0))
		local wide = ribbonTrail(w0, w1, {
			Name = "SlashWide", Enabled = false,
			Color = cs(p.from, p.slash),
			Transparency = { 0, 0.3, 0.6, 0.6, 1, 1 },
			WidthScale = { 0, 1, 1, 0.5 },
			Lifetime = 0.42, LightEmission = 1, Brightness = 1.6,
			Texture = T.crescentWide, TextureMode = Enum.TextureMode.Stretch, TextureLength = 1,
			MinLength = 0.05,
		})
		wide.Parent = handle
	end
end

-- Включить слэш на время замаха и дать вспышку на торце. Зовёт клиент —
-- и для своего замаха, и для чужого по атрибуту Swing.
function FX.slash(tool: Tool, seconds: number)
	local h = tool:FindFirstChild("Handle")
	if not h then return end
	for _, t in ipairs(h:GetChildren()) do
		if t:IsA("Trail") and t.Name:sub(1, 5) == "Slash" then
			t.Enabled = true
			task.delay(seconds, function()
				if t.Parent then
					t.Enabled = false
				end
			end)
		end
	end
	for _, e in ipairs(h:GetDescendants()) do
		if e:IsA("ParticleEmitter") then
			local n = e:GetAttribute("Swing")
			if typeof(n) == "number" then
				e:Emit(n)
			end
		end
	end
end

----------------------------------------------------------------
-- ВСПЫШКИ УДАРОВ. Зовёт клиент по атрибуту HitFx на жертве (сервер пишет
-- «kind|цвет|время»); каждый клиент рисует у себя. Раз рисует КЛИЕНТ,
-- залп делается Emit(n) — ровно n частиц в тот же кадр, без ожидания
-- 1/Rate; Enabled на время (flash) остаётся для струй, которым нужна
-- длительность. Всё гибнет само через Debris. Бюджет вспышки — до шести
-- эмиттеров и не дольше 0.6 с высокой Rate. (Emit() с СЕРВЕРА не
-- реплицируется — там по-прежнему только Enabled, см. метеор в Events.)
--
-- Мультяшный язык (18 сентября 2026, паки владельца — L0stCompass,
-- Euphoric, Blue's kit): шипастая белая звезда-взрыв с кольцом и чёрточками
-- разлёта у биты (с +3 — трещина под ногами), жёлтый пузырь с разрядами
-- и чёрные аниме-спидлайны у тазера, снежинки и кристаллы у луча, столб
-- молнии в 25 студов с энергодиском на земле у грома, часовой круг
-- с ударной волной до самого радиуса у остановки времени, чёрный овал
-- портала с сине-розовой каймой и звёздами у обмена, сходящиеся линии
-- и пыль у крюка, клякса клея с пузырями у ловушки.
----------------------------------------------------------------
local WHITE = Color3.new(1, 1, 1)

local function flash(a: Instance, p, seconds: number)
	local e = emitter(a, p)
	e.Enabled = true
	task.delay(seconds, function()
		if e.Parent then
			e.Enabled = false
		end
	end)
	return e
end

-- Залп: Emit(n) сразу. Эмиттер сносится сам, а вместе с ним гаснут и его
-- частицы, поэтому срок длиннее самой долгой Lifetime в рецептах.
local function pop(parent: Instance, p, n: number): ParticleEmitter
	local e = emitter(parent, p)
	e:Emit(n)
	Debris:AddItem(e, 3)
	return e
end

-- Точка у ног: пол на −3.2…−3.5 от UpperTorso (R15 в 5.5 роста: по ригу
-- в Edit 3.5, в позе с анимацией бёдра ниже), плоское кладётся на −3.2 —
-- чуть выше пола, чтобы не тонуло и не мерцало с ним.
-- На ней лежат кольца, трещины и диски — плоские,
-- VelocityPerpendicular с почти нулевой скоростью вверх: плоскость ложится
-- на землю (приём из паков — Speed 0.001).
local HIT_GROUND = -3.2
local function ground(a: Attachment): Attachment
	local g = att(a.Parent :: Instance, a.Name .. "_ground", a.Position + Vector3.new(0, HIT_GROUND, 0))
	Debris:AddItem(g, 2.5)
	return g
end

-- Плоская частица на земле: дополняет рецепт, если поле не задано.
local FLAT = { Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Speed = 0.01, LockedToPart = true }
local function flat(p)
	for k, v in pairs(FLAT) do
		if p[k] == nil then
			p[k] = v
		end
	end
	return p
end

-- Мгновенная лампа: вспышка света на долю секунды.
local function blink(a: Instance, color: Color3, range: number, bright: number, seconds: number?)
	local l = light(a, color, range, bright)
	Debris:AddItem(l, seconds or 0.2)
	return l
end

-- Чёрные аниме-спидлайны радиально от точки удара (HitEff2): LightEmission 0,
-- чёрный цвет — на светлой карте читаются как штрих, а не как свет.
local function inkLines(a: Instance, n: number, size: number)
	return pop(a, { Name = "Lines", Texture = T.speedLines, Color = Color3.new(0, 0, 0), Size = { 0, 1, 1, size },
		Transparency = { 0, 1, 0.2, 0, 0.7, 0, 1, 1 }, LightEmission = 0, Lifetime = { 0.2, 0.42 }, Speed = 0.1,
		Rotation = { -90, 90 }, Orientation = Enum.ParticleOrientation.VelocityParallel, SpreadAngle = Vector2.new(180, 180),
		ZOffset = 1.5, LockedToPart = true }, n)
end

-- Мягкое расходящееся кольцо, поднимающееся вверх (HitEff2).
local function riseRing(a: Instance, color, size: number, life: number)
	return pop(a, { Name = "Ring", Texture = T.ringSoft, Color = color, Size = { 0, 0, 1, size }, Transparency = { 0, 1, 0.1, 0, 0.6, 0, 1, 1 },
		LightEmission = 1, Lifetime = life, Speed = 1.4, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top, ZOffset = 1, LockedToPart = true }, 1)
end

-- Шипастая звезда-взрыв (HitEffect): растёт за четверть жизни и схлопывается.
local function hitStar(a: Instance, color, peak: number, life: number, bright: number)
	return pop(a, { Name = "Star", Texture = T.hitStar, Color = cs(WHITE, color), Size = { 0, peak * 0.3, 0.25, peak, 1, 0 },
		Transparency = { 0, 0.5, 0.12, 0, 0.7, 0, 1, 1 }, LightEmission = 1, Brightness = bright, Lifetime = life,
		Rotation = { -30, 30 }, RotSpeed = { -30, 30 }, ZOffset = 0.6, LockedToPart = true }, 1)
end

local HITS = {}

-- Уровень биты по цвету: клиент получает только цвет («kind|цвет|время»),
-- а тяжёлому удару +3 и выше положена трещина в земле. Сравнение
-- с допуском: цвет проехал через «%d,%d,%d».
local function batLevel(color: Color3?): number
	local batColor = (FX :: any).batColor
	if not color or not batColor then
		return 0
	end
	for l = 5, 0, -1 do
		local c = batColor(l)
		if math.abs(c.R - color.R) + math.abs(c.G - color.G) + math.abs(c.B - color.B) < 0.02 then
			return l
		end
	end
	return 0
end

-- бита: шипастая звезда-взрыв, тонкое кольцо, чёрточки разлёта, мультяшные
-- звёзды с обводкой под гравитацией; до +2 — веер лучей, с +3 — трещина
-- под ногами. Цвет — уровень биты
HITS.bat = function(a, color)
	color = color or Color3.fromRGB(255, 240, 200)
	local level = batLevel(color)
	hitStar(a, color, 8, 0.4, 1.8)
	pop(a, { Name = "Circle", Texture = T.hitCircle, Color = cs(WHITE, color), Size = { 0, 0, 0.5, 7, 1, 8 },
		Transparency = { 0, 1, 0.2, 0, 0.6, 0, 1, 1 }, LightEmission = 1, Brightness = 1.4, Lifetime = 0.3,
		Rotation = { 0, 360 }, ZOffset = 1, LockedToPart = true }, 1)
	pop(a, { Name = "Traces", Texture = T.hitTraces, Color = cs(WHITE, color), Size = { 0, 0, 1, 5.5 },
		Transparency = { 0, 1, 0.35, 0, 1, 1 }, LightEmission = 1, Brightness = 1.6, Lifetime = 0.22, Speed = 55,
		Rotation = -90, Squash = 0.4, Orientation = Enum.ParticleOrientation.VelocityParallel,
		SpreadAngle = Vector2.new(360, 360), ZOffset = 0.5 }, 14)
	pop(a, { Name = "Stars", Texture = T.starCartoon, Color = cs(WHITE, color), Size = { 0, 1.2, 1, 0 }, LightEmission = 1,
		Lifetime = { 0.4, 0.7 }, Speed = { 9, 18 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -24, 0),
		Drag = 2, RotSpeed = { -300, 300 }, ZOffset = 0.8 }, 12)
	if level >= 3 then
		local g = ground(a)
		pop(g, flat({ Name = "Crack", Texture = T.crackFloor2, Color = cs(WHITE, color), Size = { 0, 5, 1, 8.5 },
			Transparency = { 0, 1, 0.3, 0, 1, 1 }, LightEmission = 1, Brightness = 1.6, Lifetime = 0.35, Rotation = { 0, 360 }, ZOffset = 0.3 }), 1)
		pop(g, flat({ Name = "Crack2", Texture = T.crackFloor, Color = color, Size = { 0, 1, 1, 6 },
			Transparency = { 0, 1, 0.4, 0, 1, 1 }, LightEmission = 1, Brightness = 1.8, Lifetime = 0.45, Rotation = { 0, 360 }, ZOffset = 0.4 }), 1)
	else
		pop(a, { Name = "Beams", Texture = T.hitBeams, Color = cs(WHITE, color), Size = { 0, 0, 0.6, 5, 1, 8 },
			Transparency = { 0, 1, 0.4, 0.2, 0.7, 0.2, 1, 1 }, LightEmission = 1, Brightness = 1.1, Lifetime = 0.16,
			Rotation = { 0, 360 }, ZOffset = 0.9, LockedToPart = true }, 1)
	end
	blink(a, color, 12, 2, 0.15)
end

-- тазер: жёлтый пузырь с разрядами внутри (SHOCK BUBBLE), электрические
-- звёзды по всему телу (эмиттер на самом торсе — коробка, а не точка
-- аттачмента), чёрные спидлайны, кольцо вверх и искры с гравитацией
HITS.taser = function(a)
	local y, y2 = Color3.fromRGB(255, 240, 90), Color3.fromRGB(255, 200, 40)
	pop(a.Parent, { Name = "Hit_taser_body", Texture = T.elecStar, Flipbook = 8, Color = cs(WHITE, y), Size = 2.8,
		Transparency = { 0, 1, 0.2, 0, 1, 1 }, LightEmission = 1, Brightness = 1.8, Lifetime = { 0.25, 0.45 }, Speed = 0,
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Rotation = { 0, 360 },
		ZOffset = 0.6, LockedToPart = true }, 10)
	flash(a, { Name = "Bubble", Texture = T.shockBubble, Color = cs(0, WHITE, 0.5, y2, 1, WHITE), Size = 4.6,
		Transparency = { 0, 1, 0.5, 0.65, 1, 1 }, LightEmission = 1, Lifetime = 0.6, Rate = 6, Speed = 0,
		Rotation = { -180, 180 }, ZOffset = 0.4, LockedToPart = true }, 0.5)
	-- мерцание разрядов — ступенчатая прозрачность, как в паке
	flash(a, { Name = "Bolts", Texture = T.shockBolts, Color = cs(0, y, 0.5, y2, 1, y), Size = 5.2,
		Transparency = { 0, 0.9, 0.1, 0.2, 0.2, 0.9, 0.3, 0.1, 0.45, 0.85, 0.55, 0.2, 0.7, 0.9, 0.8, 0.3, 1, 1 },
		LightEmission = 1, Brightness = 1.4, Lifetime = 0.35, Rate = 12, Speed = 0, Rotation = { -180, 180 },
		ZOffset = 0.5, LockedToPart = true }, 0.55)
	inkLines(a, 12, 9)
	riseRing(a, y, 9, 0.45)
	pop(a, { Name = "Sparks", Texture = T.star, Color = y, Size = { 0, 0.6, 1, 0 }, LightEmission = 1, Lifetime = { 0.3, 0.6 },
		Speed = { 6, 14 }, SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -25, 0) }, 30)
	blink(a, y, 10, 1.5, 0.12)
end

-- луч замедления: ледяная звезда, кольцо инея, снежинки под гравитацией,
-- кристаллы льда на теле (эмиттер на торсе) и холодный cel-пар
HITS.ray = function(a)
	local ice, deep = Color3.fromRGB(150, 225, 255), Color3.fromRGB(80, 160, 255)
	pop(a, { Name = "Star", Texture = T.hitStar, Color = cs(ice, deep), Size = { 0, 2, 0.25, 6.5, 1, 0 },
		Transparency = { 0, 0.5, 0.12, 0.1, 0.7, 0.1, 1, 1 }, LightEmission = 1, Brightness = 1.3, Lifetime = 0.4,
		Rotation = { -30, 30 }, RotSpeed = { -30, 30 }, ZOffset = 0.6, LockedToPart = true }, 1)
	riseRing(a, cs(ice, deep), 8, 0.45)
	pop(a, { Name = "Flakes", Texture = T.snowflake, Color = cs(WHITE, ice), Size = { 0, 1.1, 1, 0.5 }, Transparency = { 0, 0, 0.6, 0.1, 1, 1 },
		LightEmission = 0.8, Lifetime = { 0.7, 1.2 }, Speed = { 3, 9 }, SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -7, 0), Drag = 2, RotSpeed = { -120, 120 }, ZOffset = 0.5 }, 18)
	pop(a.Parent, { Name = "Hit_ray_ice", Texture = T.iceShards, Color = cs(ice, deep), Size = { 0, 0, 0.3, 1.9, 0.8, 1.7, 1, 0 },
		Transparency = { 0, 0.3, 0.8, 0.3, 1, 1 }, LightEmission = 0.5, Lifetime = { 0.6, 0.9 }, Speed = 0.3,
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Rotation = { 0, 360 }, ZOffset = 0.7, LockedToPart = true }, 8)
	pop(a, { Name = "Mist", Texture = T.fbSmokeCel, Flipbook = 4, Color = cs(ice, deep), Size = { 0, 2, 1, 4 },
		Transparency = { 0, 0.5, 1, 1 }, LightEmission = 0.3, Lifetime = { 0.6, 0.9 }, Speed = { 2, 4 },
		SpreadAngle = Vector2.new(180, 180), Rotation = { 0, 360 }, RotSpeed = { -40, 40 }, Drag = 2 }, 6)
	blink(a, ice, 12, 1.6, 0.15)
end

-- крюк: сходящиеся линии рывка (тянут к ловцу), полосы скорости
-- и пыль из-под ног cel-клубами
HITS.grapple = function(a)
	local tan = Color3.fromRGB(255, 220, 160)
	pop(a, { Name = "Warp", Texture = T.warp, Color = cs(WHITE, tan), Size = { 0, 12, 1, 0 }, Transparency = { 0, 1, 0.15, 0.4, 1, 1 },
		LightEmission = 1, Lifetime = 0.4, Speed = 0, RotSpeed = { 20, 20 }, ZOffset = 1, LockedToPart = true }, 1)
	pop(a, { Name = "Lines", Texture = T.pill, Color = tan, Size = { 0, 0.4, 1, 0.2 }, Squash = { 0, 3, 1, 5 },
		Orientation = Enum.ParticleOrientation.VelocityParallel, Transparency = { 0, 0.2, 1, 1 }, LightEmission = 0.8,
		Lifetime = { 0.25, 0.4 }, Speed = { 12, 20 }, SpreadAngle = Vector2.new(180, 180) }, 16)
	pop(ground(a), { Name = "Dust", Texture = T.fbSmokeCel, Flipbook = 4, Color = Color3.fromRGB(210, 190, 160), Size = { 0, 2, 1, 4 },
		Transparency = { 0, 0.2, 1, 1 }, LightEmission = 0.1, LightInfluence = 0.6, Lifetime = { 0.5, 0.8 }, Speed = { 4, 8 },
		SpreadAngle = Vector2.new(80, 80), EmissionDirection = Enum.NormalId.Top, Rotation = { 0, 360 }, RotSpeed = { -60, 60 }, Drag = 3 }, 8)
end

-- обмен местами: ПОРТАЛ (PORTAL B) — чёрный овал стоймя (Squash 0.35 тянет
-- диск в высоту) с сине-розовой каймой, дымные пряди вокруг, звёзды
-- разлётом, сходящиеся линии варпа. Ставится на обоих: и там, откуда
-- ушёл, и там, куда пришёл
HITS.swap = function(a)
	local blue, pink, violet = Color3.fromRGB(20, 90, 255), Color3.fromRGB(255, 40, 255), Color3.fromRGB(173, 42, 255)
	flash(a, { Name = "Core", Texture = T.residue, Color = Color3.new(0, 0, 0), Size = 4.5, Squash = 0.35,
		Transparency = { 0, 1, 0.1, 0, 0.9, 0, 1, 1 }, LightEmission = 0, LightInfluence = 1, Lifetime = { 0.4, 0.6 }, Rate = 20,
		Speed = 0, ZOffset = 0.1, LockedToPart = true }, 0.4)
	flash(a, { Name = "Rim", Texture = T.residue, Color = cs(blue, pink), Size = { 0, 1, 1, 7.5 }, Squash = 0.35,
		Transparency = { 0, 0.4, 0.5, 0, 1, 1 }, LightEmission = 1, Brightness = 1.8, Lifetime = { 0.4, 0.6 }, Rate = 25,
		Speed = 0, LockedToPart = true }, 0.4)
	flash(a, { Name = "Aura", Texture = T.portalSmoke, Flipbook = 8, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 25, 25 },
		Color = cs(violet, blue), Size = 11, Transparency = { 0, 1, 0.5, 0.15, 1, 1 }, LightEmission = 1, Lifetime = { 0.8, 1.2 }, Rate = 20,
		Speed = 0, Rotation = { -360, 360 }, ZOffset = -0.1, LockedToPart = true }, 0.35)
	pop(a, { Name = "Stars", Texture = T.portalStars, Flipbook = 8, Color = Color3.fromRGB(148, 203, 255), Size = 2,
		Transparency = { 0, 1, 0.25, 0, 1, 1 }, LightEmission = 1, Lifetime = { 0.8, 1.4 }, Speed = { 10, 25 },
		SpreadAngle = Vector2.new(180, 180), Rotation = { -360, 360 }, RotSpeed = { -360, 360 }, Drag = 5 }, 24)
	pop(a, { Name = "Warp", Texture = T.warp, Color = Color3.fromRGB(70, 240, 255), Size = { 0, 14, 1, 0 }, Transparency = { 0, 1, 0.15, 0.3, 1, 1 },
		LightEmission = 1, Lifetime = 0.5, Speed = 0, RotSpeed = { 30, 30 }, ZOffset = 1.2, LockedToPart = true }, 1)
	blink(a, violet, 14, 2, 0.3)
end

-- гром: столб молнии с неба в 26 студов (флипбук 8×8, стоймя к камере —
-- FacingCameraWorldUp), энергодиски с дугами на земле, cel-разряды
-- вверх от точки удара, искры-полосы под гравитацией, звезда-вспышка, лампа
HITS.thunder = function(a)
	local sky, deep = Color3.fromRGB(150, 210, 255), Color3.fromRGB(43, 135, 255)
	-- центр столба на 9.5 выше торса: низ на земле, верх на 22
	local top = att(a.Parent, "ThunderTop", a.Position + Vector3.new(0, 9.5, 0))
	Debris:AddItem(top, 2.5)
	pop(top, { Name = "Pillar", Texture = T.boltPillar, Flipbook = 8, Color = cs(WHITE, sky), Size = 26,
		Transparency = { 0, 1, 0.08, 0, 0.6, 0, 1, 1 }, LightEmission = 1, Brightness = 1.8, Lifetime = 0.8, Speed = 0,
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, ZOffset = 1 }, 1)
	local g = ground(a)
	pop(g, flat({ Name = "Disc", Texture = T.stormDisc, Color = deep, Size = { 0, 9, 1, 14 }, Transparency = { 0, 1, 0.2, 0, 0.6, 0, 1, 1 },
		LightEmission = 1, Brightness = 1.5, Lifetime = 0.35, Rotation = { 0, 360 }, ZOffset = 0.5 }), 1)
	pop(g, flat({ Name = "Disc3", Texture = T.stormDisc3, Color = sky, Size = { 0, 10, 1, 16 }, Transparency = { 0, 1, 0.2, 0.3, 0.7, 0.4, 1, 1 },
		LightEmission = 1, Lifetime = 0.4, Rotation = { 0, 360 }, ZOffset = 0.8 }), 1)
	pop(g, { Name = "Arcs", Texture = T.fbLightning, Flipbook = 4, Color = cs(WHITE, deep), Size = { 0, 0, 1, 6.5 },
		Transparency = { 0, 1, 0.5, 0, 1, 1 }, LightEmission = 1, Brightness = 1.8, Lifetime = 0.7, Speed = 15,
		SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top, Rotation = { -360, 360 }, Drag = 2, ZOffset = 2 }, 8)
	pop(g, { Name = "Residue", Texture = T.residue, Color = Color3.fromRGB(105, 170, 255), Size = { 0, 2, 1, 0 }, Transparency = { 0, 1, 0.25, 0, 1, 1 },
		LightEmission = 1, Lifetime = { 0.25, 0.5 }, Speed = { 25, 50 }, Rotation = 90, Squash = { 0, 1, 1, 0 },
		Orientation = Enum.ParticleOrientation.VelocityParallel, SpreadAngle = Vector2.new(90, 90), EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -25, 0), Drag = 2 }, 40)
	hitStar(a, sky, 9, 0.35, 1.8)
	blink(a, sky, 18, 1.6, 0.2)
end

-- остановка времени (на заклинателе): часовой круг по земле, ударная волна
-- до самого радиуса — 65 студов, честно показывает, кого накрыло, —
-- сходящиеся линии варпа, заряженный диск и сфера из орбитальных линий
-- вокруг заклинателя: «искажение»
HITS.timestop = function(a)
	local c, pale = Color3.fromRGB(190, 215, 255), Color3.fromRGB(230, 240, 255)
	local g = ground(a)
	pop(g, flat({ Name = "Clock", Texture = T.magicCircle, Color = c, Size = { 0, 6, 1, 48 }, Transparency = { 0, 0.3, 0.6, 0.4, 1, 1 },
		LightEmission = 1, Lifetime = 1.2, RotSpeed = { 40, 40 }, ZOffset = 0.5 }), 1)
	pop(g, flat({ Name = "Wave", Texture = T.shockwave, Color = pale, Size = { 0, 4, 1, 130 }, Transparency = { 0, 0.2, 0.7, 0.6, 1, 1 },
		LightEmission = 1, Lifetime = 0.9, RotSpeed = { -60, 60 }, ZOffset = 0.8 }), 1)
	pop(a, { Name = "Warp", Texture = T.warp, Color = Color3.fromRGB(70, 240, 255), Size = { 0, 40, 1, 0 }, Transparency = { 0, 1, 0.15, 0.3, 1, 1 },
		LightEmission = 1, Lifetime = 0.8, Speed = 0, Rotation = { 0, 90 }, RotSpeed = { 20, 20 }, ZOffset = 2, LockedToPart = true }, 2)
	pop(a, { Name = "Charged", Texture = T.charged, Color = pale, Size = { 0, 0, 1, 30 }, Transparency = { 0, 0.5, 1, 1 },
		LightEmission = 1, Lifetime = 0.5, Speed = 0, ZOffset = 1.5, LockedToPart = true }, 1)
	pop(a, { Name = "Orbit", Texture = T.orbitLines, Color = c, Size = { 0, 10, 1, 38 }, Transparency = { 0, 1, 0.2, 0.5, 1, 1 },
		LightEmission = 1, Lifetime = 1.0, Speed = 1, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		SpreadAngle = Vector2.new(360, 360), RotSpeed = { 200, 200 }, ZOffset = -1, LockedToPart = true }, 24)
	blink(a, c, 30, 2, 0.4)
end

-- замороженный остановкой времени: маленький часовой круг под ногами,
-- линии варпа сходятся на нём, бледные снежинки. Ставится каждому, кого
-- накрыло, — сам купол рисуется у заклинателя
HITS.frozen = function(a)
	local c = Color3.fromRGB(190, 215, 255)
	pop(ground(a), flat({ Name = "Clock", Texture = T.magicCircle, Color = c, Size = { 0, 2, 1, 9 }, Transparency = { 0, 0.3, 0.7, 0.4, 1, 1 },
		LightEmission = 1, Lifetime = 1.0, RotSpeed = { -60, -60 }, ZOffset = 0.5 }), 1)
	pop(a, { Name = "Warp", Texture = T.warp, Color = c, Size = { 0, 12, 1, 0 }, Transparency = { 0, 1, 0.15, 0.4, 1, 1 },
		LightEmission = 1, Lifetime = 0.5, Speed = 0, ZOffset = 1.2, LockedToPart = true }, 1)
	pop(a, { Name = "Flakes", Texture = T.snowflake2, Color = cs(WHITE, c), Size = { 0, 0.8, 1, 0.3 }, Transparency = { 0, 0.1, 1, 1 },
		LightEmission = 0.8, Lifetime = { 0.6, 1.0 }, Speed = { 1, 3 }, SpreadAngle = Vector2.new(180, 180), RotSpeed = { -90, 90 } }, 10)
end

-- лазеры калитки: красная звезда-взрыв с кольцом, молнии по телу, искры
-- с гравитацией, чёрный плотный дым, лавовая трещина под ногами — так
-- гибнет чужак
HITS.laser = function(a)
	local red, hot = Color3.fromRGB(255, 70, 60), Color3.fromRGB(255, 220, 150)
	hitStar(a, red, 9, 0.4, 2.5)
	pop(a, { Name = "Circle", Texture = T.hitCircle, Color = red, Size = { 0, 0, 0.5, 7, 1, 9 }, Transparency = { 0, 1, 0.2, 0, 0.6, 0, 1, 1 },
		LightEmission = 1, Brightness = 1.8, Lifetime = 0.35, Rotation = { 0, 360 }, ZOffset = 1, LockedToPart = true }, 1)
	flash(a, { Name = "Bolts", Texture = T.fbBolt, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 24, 32 },
		Color = cs(hot, red), Size = { 0, 3.5, 1, 4.5 }, Transparency = { 0, 0.1, 1, 1 }, LightEmission = 1,
		Lifetime = { 0.3, 0.5 }, Rate = 24, Speed = 0, Rotation = { 0, 360 }, LockedToPart = true }, 0.5)
	pop(a, { Name = "Sparks", Texture = T.sparkStreak, Color = cs(hot, red), Size = { 0, 0, 0.15, 1.3, 0.5, 0.5, 1, 0 },
		Transparency = { 0, 0, 0.6, 0.2, 1, 1 }, LightEmission = 1, Brightness = 1.8, Lifetime = { 0.4, 0.8 }, Speed = { 15, 30 },
		Rotation = 90, Orientation = Enum.ParticleOrientation.VelocityParallel, SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -30, 0), Drag = 3 }, 30)
	flash(a, { Name = "Smoke", Texture = T.smokeDark, Color = cs(Color3.fromRGB(40, 30, 30), Color3.fromRGB(10, 8, 10)), Size = { 0, 2, 1, 7 },
		Transparency = { 0, 0.3, 1, 1 }, LightEmission = 0.2, Lifetime = { 1.2, 1.8 }, Rate = 16, Speed = { 2, 5 },
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 3, 0), Drag = 1.5, Rotation = { -360, 360 }, RotSpeed = { -30, 30 } }, 0.4)
	pop(ground(a), flat({ Name = "Crack", Texture = T.lavaCrack, Color = red, Size = { 0, 4, 1, 11 }, Transparency = { 0, 1, 0.2, 0, 0.6, 0, 1, 1 },
		LightEmission = 1, Brightness = 1.8, Lifetime = 0.5, Rotation = { 0, 360 }, ZOffset = 0.5 }), 1)
	blink(a, red, 14, 1.8, 0.25)
end

-- ловушка: зелёная клякса клея под ногами (чернильный импакт Punch-02
-- плашмя), брызги под гравитацией, кольцо, пузыри всплывают, чёрные
-- спидлайны — «вляпался»
HITS.trap = function(a)
	local g1, g2 = Color3.fromRGB(140, 230, 86), Color3.fromRGB(90, 190, 50)
	local g = ground(a)
	pop(g, flat({ Name = "Splat", Texture = T.punchInk, Flipbook = 4, Color = g1, Size = { 0, 3, 0.2, 6.5, 1, 7 },
		Transparency = { 0, 1, 0.1, 0, 0.7, 0.1, 1, 1 }, LightEmission = 0.4, Lifetime = 0.9, Rotation = { 0, 360 }, ZOffset = 0.4 }), 1)
	pop(a, { Name = "Goo", Texture = T.puff, Color = cs(lighten(g1, 0.2), g2), Size = { 0, 0.7, 1, 0.25 }, Transparency = { 0, 0.1, 1, 0.6 },
		Lifetime = { 0.5, 0.8 }, Speed = { 5, 11 }, SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -28, 0) }, 22)
	-- у кольца чёрная подложка в текстуре: только LightEmission 1 (аддитив), иначе тёмный квадрат
	pop(g, flat({ Name = "Ring", Texture = T.ringSoft, Color = g1, Size = { 0, 2, 1, 9 }, Transparency = { 0, 1, 0.1, 0, 0.6, 0, 1, 1 },
		LightEmission = 1, Lifetime = 0.45, ZOffset = 0.6 }), 1)
	flash(g, { Name = "Bubbles", Texture = T.bubble, Color = cs(lighten(g1, 0.4), g1), Size = { 0, 0.3, 1, 0.9 },
		Transparency = { 0, 0.3, 0.8, 0.3, 1, 1 }, LightEmission = 0.4, Lifetime = { 0.6, 1.0 }, Rate = 14, Speed = { 1, 2.5 },
		SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 2, 0) }, 0.6)
	inkLines(a, 8, 7)
end

-- плащ: фиолетовые дымные пряди у тела, «всасывание» к центру, звёзды
-- разлётом — и человек исчез. ТОЛЬКО Emit: CloakUntil уже стоит, и чужой
-- клиент гасит Enabled у всех эмиттеров невидимки каждый кадр (Gear.ghost) —
-- залп же живёт своими частицами
HITS.cloak = function(a)
	local v = Color3.fromRGB(190, 130, 255)
	pop(a, { Name = "Veil", Texture = T.portalSmoke, Flipbook = 8, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = { 25, 25 },
		Color = cs(v, darken(v, 0.5)), Size = { 0, 4, 1, 7 }, Transparency = { 0, 1, 0.3, 0.2, 1, 1 }, LightEmission = 0.6,
		Lifetime = { 0.7, 1.1 }, Speed = 0, Rotation = { -360, 360 }, ZOffset = 0.3, LockedToPart = true }, 7)
	pop(a, { Name = "Suck", Texture = T.portalSuck, Color = cs(lighten(v, 0.4), v), Size = { 0, 7, 1, 2 }, Transparency = { 0, 1, 0.5, 0, 1, 1 },
		LightEmission = 1, Brightness = 1.8, Lifetime = 0.8, Speed = 0, RotSpeed = { 500, 500 }, ZOffset = 1, LockedToPart = true }, 2)
	pop(a, { Name = "Stars", Texture = T.portalStars, Flipbook = 8, Color = cs(WHITE, v), Size = 1.6, Transparency = { 0, 1, 0.25, 0, 1, 1 },
		LightEmission = 1, Lifetime = { 0.6, 1.0 }, Speed = { 4, 10 }, SpreadAngle = Vector2.new(180, 180), Rotation = { -360, 360 },
		RotSpeed = { -300, 300 }, Drag = 4 }, 18)
	blink(a, v, 12, 1.5, 0.25)
end

-- Вспышка на детали. Зовёт клиент; kind — имя из HITS, color — необязательный
-- тон (у биты — цвет уровня). Всё гибнет само через две с половиной секунды.
function FX.burst(part: BasePart, kind: string, color: Color3?)
	local build = HITS[kind]
	if not build then return end
	local a = att(part, "Hit_" .. kind, Vector3.new(0, 0, 0))
	build(a, color)
	Debris:AddItem(a, 2.5)
	return a
end

-- Все виды вспышек — для стенда и самопроверки клиента.
function FX.hitKinds(): { string }
	local out = {}
	for k in pairs(HITS) do
		table.insert(out, k)
	end
	table.sort(out)
	return out
end

----------------------------------------------------------------
-- СТАТУСЫ: звёзды по орбите над головой у оглушённого, снег и морозный пар
-- у замедленного. Клиент ставит по атрибутам StunUntil / SlowUntil
-- и снимает, когда срок вышел (FX.clearStatus).
--
-- Орбита — настоящая: на аттачменте нет объёма, Shape Cylinder на нём
-- вырождается в точку (прежние «звёзды по орбите» стояли кучкой над
-- макушкой и только вертелись сами). Теперь три точки-спутника на
-- радиусе крутятся вокруг головы Heartbeat-ом, а звёзды рождаются в них
-- LockedToPart — и едут по кругу, пока живут.
----------------------------------------------------------------
local RunService = game:GetService("RunService")

local function statusOrbit(a: Attachment, radius: number, y: number, n: number, speed: number): { Attachment }
	local pts = {}
	for i = 1, n do
		local ang = (i - 1) / n * math.pi * 2
		pts[i] = att(a, "Orbit" .. i, Vector3.new(math.cos(ang) * radius, y, math.sin(ang) * radius))
	end
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		-- персонаж, снятый с мира без Destroy (Parent = nil у модели, голова
		-- цела), иначе крутил бы орбиту вечно: смотреть не на Parent
		-- аттачмента, а на то, что он всё ещё в мире
		if not a:IsDescendantOf(workspace) then
			conn:Disconnect()
			return
		end
		a.CFrame = CFrame.new(a.Position) * CFrame.Angles(0, (os.clock() - t0) * speed, 0)
	end)
	a.Destroying:Connect(function()
		conn:Disconnect()
	end)
	return pts
end

function FX.status(head: BasePart, kind: string): Attachment?
	local name = "Status_" .. kind
	if head:FindFirstChild(name) then return nil end
	local a = att(head, name, Vector3.new(0, 1.3, 0))
	if kind == "stun" then
		local gold, gold2 = Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 200, 60)
		-- три мультяшные звезды с обводкой по орбите: по одной-две на точку,
		-- живёт 1.3 с, следующая рождается раньше, чем гаснет, — круг не рвётся
		for _, p in ipairs(statusOrbit(a, 1.4, 0.1, 3, 4.2)) do
			emitter(p, {
				Name = "Star", Texture = T.starCartoon, Color = cs(gold, gold2), Size = { 0, 0, 0.2, 1.3, 0.8, 1.3, 1, 0 },
				LightEmission = 1, Lifetime = 1.3, Rate = 1.05, Speed = 0, LockedToPart = true,
				RotSpeed = { -120, 120 }, Rotation = { 0, 360 }, ZOffset = 0.4, Enabled = true,
			})
		end
		emitter(a, {
			Name = "Dizzy", Texture = T.arcRing, Color = gold, Size = 3.4, Transparency = { 0, 0.5, 1, 0.5 },
			LightEmission = 1, Lifetime = 1, Rate = 1, Speed = 0.05, LockedToPart = true, RotSpeed = { 300, 300 },
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Enabled = true,
		})
		-- редкие электрические звёздочки: стан почти всегда от разряда
		emitter(a, {
			Name = "Zaps", Texture = T.elecStar, Flipbook = 8, Color = cs(WHITE, gold), Size = 1.7, Transparency = { 0, 1, 0.2, 0, 1, 1 },
			LightEmission = 1, Lifetime = 0.3, Rate = 2.5, Speed = { 1, 3 }, SpreadAngle = Vector2.new(180, 180),
			Rotation = { 0, 360 }, ZOffset = 0.6, Enabled = true,
		})
	elseif kind == "slow" then
		local ice = Color3.fromRGB(150, 225, 255)
		-- снежинки сыплются с макушки вдоль тела
		local top = att(a, "Top", Vector3.new(0, 1.2, 0))
		emitter(top, {
			Name = "Flakes", Texture = T.snowflake, Color = cs(WHITE, ice), Size = { 0, 0.9, 1, 0.5 }, Transparency = { 0, 0.1, 0.8, 0.2, 1, 1 },
			LightEmission = 0.8, Lifetime = { 1.0, 1.5 }, Rate = 14, Speed = { 1, 3 }, SpreadAngle = Vector2.new(40, 40),
			EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -2.5, 0), Drag = 1, RotSpeed = { -120, 120 }, Enabled = true,
		})
		-- кристаллы льда нарастают на груди и гаснут
		local chest = att(a, "Chest", Vector3.new(0, -2.4, 0))
		emitter(chest, {
			Name = "Crystals", Texture = T.iceShards, Color = cs(WHITE, ice), Size = { 0, 0, 0.3, 2.0, 0.8, 1.8, 1, 0 },
			Transparency = { 0, 0.15, 0.8, 0.15, 1, 1 }, LightEmission = 0.6, Lifetime = { 0.9, 1.4 }, Rate = 4, Speed = { 0.6, 1.4 },
			SpreadAngle = Vector2.new(180, 180), Drag = 6, Rotation = { 0, 360 }, ZOffset = 0.5, Enabled = true,
		})
		-- морозный пар стелется у ног плоскими cel-клубами
		local feet = att(a, "Feet", Vector3.new(0, -5.8, 0))
		emitter(feet, {
			Name = "Mist", Texture = T.fbSmokeCel, Flipbook = 4, Color = cs(WHITE, ice), Size = { 0, 2, 1, 4.5 },
			Transparency = { 0, 0.4, 1, 1 }, LightEmission = 0.3, Lifetime = { 0.9, 1.3 }, Rate = 6, Speed = { 0.3, 0.8 },
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20), Rotation = { 0, 360 }, RotSpeed = { -30, 30 }, Enabled = true,
		})
	end
	return a
end

function FX.clearStatus(head: BasePart, kind: string)
	local a = head:FindFirstChild("Status_" .. kind)
	if a then
		a:Destroy()
	end
end

----------------------------------------------------------------
-- ЛУЧ МЕЖДУ ДВУМЯ ПЕРСОНАЖАМИ: луч замедления, тазер, трос крюка, обмен.
-- Строит сервер (видеть должны все), живёт доли секунды. Beam, не деталь:
-- лента всегда повёрнута к камере и с текстурой, а цилиндр из неона —
-- палка. У луча, тазера и обмена ДВЕ ленты: широкая цветная и узкая
-- белая сердцевина, изогнутые в разные стороны, — одна полоса читалась
-- проводом.
----------------------------------------------------------------
local LINKS = {
	ray = { tex = T.wideBar, len = 4, speed = 6, w = 2.4, color = Color3.fromRGB(120, 220, 255), life = 0.3, bright = 1.2, alpha = 0.35,
		core = { tex = T.softBar, len = 3, speed = 10, w = 0.8, color = Color3.fromRGB(220, 245, 255), bright = 1, alpha = 0.3 } },
	taser = { tex = T.bolt, len = 5, speed = 12, w = 1.4, color = Color3.fromRGB(255, 240, 90), life = 0.22, bright = 1.4, curve = 3,
		core = { tex = T.lightning, len = 6, speed = -14, w = 0.9, color = Color3.fromRGB(255, 250, 200), bright = 1.2, curve = -3, alpha = 0.25 } },
	grapple = { tex = T.chain, len = 1.6, speed = 0, w = 0.55, color = Color3.fromRGB(210, 200, 180), life = 0.45, bright = 1, emission = 0.2 },
	swap = { tex = T.softBar, len = 3, speed = 10, w = 2.0, color = Color3.fromRGB(110, 170, 255), color2 = Color3.fromRGB(255, 170, 70),
		life = 0.35, bright = 1.2, curve = 4, alpha = 0.2,
		core = { tex = T.streak, len = 4, speed = -10, w = 0.9, color = Color3.fromRGB(240, 240, 255), bright = 1, curve = -4, alpha = 0.3 } },
}

local function ribbonBetween(a0: Attachment, a1: Attachment, name: string, p, life: number): Beam
	local b = Instance.new("Beam")
	b.Name = name
	b.Attachment0, b.Attachment1 = a0, a1
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = p.tex, Enum.TextureMode.Wrap, p.len, p.speed
	b.Width0, b.Width1 = p.w, p.w * 0.8
	b.Color = p.color2 and cs(p.color, p.color2) or cs(lighten(p.color, 0.35), p.color)
	local alpha = p.alpha or 0
	b.Transparency = ns(0, alpha, 0.8, alpha + 0.1, 1, 0.5 + alpha * 0.5)
	b.LightEmission, b.LightInfluence, b.FaceCamera, b.Brightness = p.emission or 1, 0, true, p.bright
	b.Segments = 10
	if p.curve then
		b.CurveSize0, b.CurveSize1 = p.curve, -p.curve
	end
	b.Parent = a0.Parent
	Debris:AddItem(b, life)
	return b
end

function FX.link(from: BasePart, to: BasePart, kind: string)
	local p = LINKS[kind]
	if not p then return end
	local a0 = att(from, "Link0", Vector3.new(0, 0.8, 0))
	local a1 = att(to, "Link1", Vector3.new(0, 0.3, 0))
	-- Контрольные точки Безье у Beam лежат по оси X аттачмента (промерено
	-- на обруче норы). Аттачмент без поворота берёт X торса — а торс
	-- бывает повёрнут вдоль луча, и тогда curve лишь удлиняет ленту, не
	-- гнёт (снято в Edit: taser и swap шли прямой). Оси X обоих ставятся
	-- ВВЕРХ: дуги гнутся по вертикали в обе стороны — «линза», не провод.
	if p.curve or (p.core and p.core.curve) then
		local dir = a1.WorldPosition - a0.WorldPosition
		if dir.Magnitude > 0.01 and math.abs(dir.Unit:Dot(Vector3.yAxis)) < 0.95 then
			local right = Vector3.yAxis
			local look = dir.Unit
			local up = right:Cross(look)   -- right × up = −look: рама правая
			a0.WorldCFrame = CFrame.fromMatrix(a0.WorldPosition, right, up, -look)
			a1.WorldCFrame = CFrame.fromMatrix(a1.WorldPosition, right, up, -look)
		end
	end
	local b = ribbonBetween(a0, a1, "Link_" .. kind, p, p.life)
	if p.core then
		ribbonBetween(a0, a1, "LinkCore_" .. kind, p.core, p.life)
	end
	Debris:AddItem(a0, p.life + 0.1)
	Debris:AddItem(a1, p.life + 0.1)
	return b
end

-- Цвет уровня биты — один на GearModels (ствол), слэш и вспышку удара.
local BAT_COLOR = {
	[0] = Color3.fromRGB(255, 250, 230), [1] = Color3.fromRGB(255, 240, 200), [2] = Color3.fromRGB(255, 90, 60),
	[3] = Color3.fromRGB(230, 240, 255), [4] = Color3.fromRGB(255, 220, 90), [5] = Color3.fromRGB(176, 96, 255),
}
function FX.batColor(level: number?): Color3
	return BAT_COLOR[math.clamp(level or 0, 0, 5)]
end

return FX
