--!nonstrict
-- Звук. Единственное место в проекте, где рождается Sound.
--
-- Правило то же, что у Net: ни один файл снаружи не зовёт Instance.new("Sound").
-- Иначе громкость расползается по десяти файлам, и замена плейсхолдера на
-- настоящий звук превращается в обход всего проекта вместо правки одной строки.
--
-- ОТКУДА БЕРЁТСЯ ЗВУК. Ровно из трёх мест, и «song ID» из чужих списков кодов
-- в это число не входит:
--   1. Creator Store — 100 000+ бесплатных SFX и треков от Roblox и партнёров.
--      Публичны, разрешений не требуют, берутся по asset ID без загрузки.
--   2. Свои загрузки. Место 125315137002891 и аккаунт загрузки — один
--      владелец, поэтому играют сразу. До 7 минут, меньше 20 МБ.
--   3. `rbxasset://` — то, что лежит в самом клиенте Roblox.
-- После 22 марта 2022 всё чужое аудио длиннее шести секунд ПРИВАТНО: чужой ID
-- из интернета не заиграет и даже не выругается — просто тишина.
--
-- Здесь стоят настоящие звуки с Creator Store (партнёрские библиотеки —
-- Pro Sound Effects, APM, официальный UI-пак Roblox). Все тридцать
-- проверены живьём через ContentProvider:PreloadAsync в этом самом месте:
-- IsLoaded = true, длительности сняты и записаны рядом с каждой строкой.
-- Меняются правкой поля `id` — ни один вызов трогать не придётся.
--
-- РЕПЛИКАЦИЯ. Два способа и никаких других:
--   * `Audio.play` — плоский звук, только своему клиенту. Уведомления,
--     кнопки, тиканье в руках: это личное, соседу слышать нечего.
--   * `Audio.world` — трёхмерный, на детали или в точке. Зовётся с сервера
--     и через PlayOnRemove доезжает до всех: выкапывание, оплетение, урожай.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Audio = {}

----------------------------------------------------------------
-- Шина громкости
----------------------------------------------------------------
-- Группу строит СЕРВЕР, а крутит её КЛИЕНТ. Иначе никак: половина звуков
-- рождается на сервере (выкапывание, посадка, сбор, оплетение), и назначить
-- им клиентскую группу сервер физически не может — этого инстанса у него
-- нет. Реплицированная группа видна обоим, а правка её Volume на клиенте
-- остаётся локальной и до соседей не уезжает. Ровно то, что нужно личному
-- регулятору.
local GROUP = "Sfx"
local group: SoundGroup? = nil

function Audio.init(): SoundGroup?
	if group and group.Parent then return group end
	if RunService:IsServer() then
		local made = SoundService:FindFirstChild(GROUP)
		if not made then
			made = Instance.new("SoundGroup")
			made.Name = GROUP
			made.Volume = 1
			made.Parent = SoundService
		end
		group = made :: SoundGroup
	else
		group = SoundService:WaitForChild(GROUP, 20) :: SoundGroup?
	end
	return group
end

-- Личная громкость. Живёт только у этого клиента: сервер группу создал
-- и больше её не трогает, поэтому локальная правка ничего никому не ломает.
function Audio.setVolume(v: number)
	local g = Audio.init()
	if g then g.Volume = math.clamp(v, 0, 1) end
end

----------------------------------------------------------------
-- Музыка
----------------------------------------------------------------
-- Фоновый трек — один на игру, петлёй, только у себя (это личное, как
-- и громкость). Своя группа «Music», чтобы регулятор MUSIC в настройках
-- не трогал звуки, и наоборот. Группу строит клиент: серверу музыка
-- не нужна, и ни один серверный звук в неё не попадает. Трек — «Relaxed
-- Scene» (APM Music, Themes International, 97 с, «gentle, melodic theme
-- with relaxed movement»), выбран владельцем в Creator Store.
local MUSIC_GROUP = "Music"
local musicGroup: SoundGroup? = nil
local musicSound: Sound? = nil

Audio.music = { id = "rbxassetid://1848354536", volume = 0.28 }   -- Relaxed Scene, 97 с

function Audio.musicInit(): SoundGroup?
	if RunService:IsServer() then return nil end
	if musicGroup and musicGroup.Parent then return musicGroup end
	local made = SoundService:FindFirstChild(MUSIC_GROUP)
	if not made then
		made = Instance.new("SoundGroup")
		made.Name = MUSIC_GROUP
		made.Volume = 1
		made.Parent = SoundService
	end
	musicGroup = made :: SoundGroup
	return musicGroup
end

function Audio.setMusicVolume(v: number)
	local g = Audio.musicInit()
	if g then g.Volume = math.clamp(v, 0, 1) end
end

-- Завести фон. Зовётся после предзагрузки: Sound с незагруженным SoundId
-- при первом Play молчит, и петля не завелась бы вовсе.
function Audio.startMusic(): Sound?
	if RunService:IsServer() then return nil end
	if musicSound and musicSound.Parent then return musicSound end
	local sound = Instance.new("Sound")
	sound.Name = "MusicTrack"   -- не "Music": так зовётся группа рядом
	sound.SoundId = Audio.music.id
	sound.Volume = Audio.music.volume
	sound.Looped = true
	sound.SoundGroup = Audio.musicInit()
	sound.Parent = SoundService
	sound:Play()
	musicSound = sound
	return sound
end

----------------------------------------------------------------
-- Таблица звуков
----------------------------------------------------------------
-- volume — на месте вызова его нет намеренно: библиотечные записи разной
-- громкости, и если громкость размазать по коду, замена одной
-- строки превратится в обход десяти файлов. Там, где звук обязан быть громче
-- по обстоятельствам (колоссальная нора, редкая мутация), место вызова шлёт
-- МНОЖИТЕЛЬ, а не абсолют: иначе такой вызов проходит мимо таблицы, и общая
-- правка громкости его не трогает.
--
-- jitter — разброс PlaybackSpeed в долях. Обязателен всему, что звучит часто:
-- щелчок кнопки, тик, монета. Одинаковый повтор через десять раз читается
-- заеданием, а не звуком.
-- НАСТОЯЩИЕ ЗВУКИ С CREATOR STORE. Все — партнёрские библиотеки Roblox
-- (Pro Sound Effects, APM Music, официальный UI-пак Roblox): публичные,
-- бесплатные, разрешений не требуют. Подобраны по описаниям и длительности
-- поиском по Store, проверены живьём: каждый IsLoaded = true, длительности
-- сняты и записаны рядом. Прежние rbxasset-плейсхолдеры сняты целиком.
--
-- Правило то же: у каждой строки один хозяин, звук меняется правкой id.
-- `loopRegion` — для петель, у которых запись не бесшовная: велосипедная
-- цепь записана с остановкой в конце, поэтому крутятся первые три секунды.
local R = "rbxassetid://"

Audio.ids = {
	-- интерфейс
	ui_click  = { id = R .. "9119717523", volume = 0.16, pitch = 1.00, jitter = 0.05 },  -- Switch Click Toggle 2, 0.23 с
	ui_open   = { id = R .. "9126047550", volume = 0.18, pitch = 1.00 },                -- Synth Air Whoosh 11, 0.33 с
	ui_close  = { id = R .. "9126047581", volume = 0.15, pitch = 0.92 },                -- Synth Air Whoosh 13, 0.27 с

	-- обратная связь: тон уведомления. Одна правка озвучивает половину игры.
	good      = { id = R .. "9126071452", volume = 0.18, pitch = 1.05, jitter = 0.04 },  -- Sparkle Bell Tone Burst 4, 0.87 с
	bad       = { id = R .. "9125933460", volume = 0.16, pitch = 0.85 },                -- Sharp Beeps Descending 8, 0.36 с
	info      = { id = R .. "9119717529", volume = 0.12, pitch = 1.30, jitter = 0.05 },  -- Switch Click Toggle 1, 0.5 с

	-- копание
	dig_loop  = { id = R .. "9114083394", volume = 0.26, pitch = 1.10, looped = true, rolloff = 70 },  -- Dirt Dig Shovel 2, 3.24 с
	dig_pop   = { id = R .. "9117848029", volume = 0.34, pitch = 1.00, rolloff = 120 },                -- Pops Mouth Popping 4, 0.76 с

	-- ноша в руках
	carry_tick = { id = R .. "15675032796", volume = 0.14, pitch = 1.00, jitter = 0.03 },  -- Roblox UI Small Click, 0.13 с
	deliver    = { id = R .. "9045807588", volume = 0.22, pitch = 1.00 },                   -- APM «Some Happy for Ya» sting a, 2.0 с
	deliver_big = { id = R .. "1842335078", volume = 0.28, pitch = 1.00 },                  -- APM «Cartoon Fanfare» c, 3.15 с

	-- оплетение
	root_grab = { id = R .. "9125407239", volume = 0.36, pitch = 0.85, rolloff = 90 },                 -- Wood Creaking Ripping 7, 1.12 с
	root_hum  = { id = R .. "9125984762", volume = 0.14, pitch = 0.80, looped = true },                -- Sonar Tonal Throbs 31, 2.54 с

	-- огород
	plant     = { id = R .. "9118598469", volume = 0.22, pitch = 1.00, rolloff = 60 },   -- Rock Hit Dirt Impact 15, 0.43 с
	ripe      = { id = R .. "9126076118", volume = 0.16, pitch = 1.10, jitter = 0.03 },  -- Sparkle Tone Ding 15, 0.74 с
	harvest   = { id = R .. "9117014265", volume = 0.22, pitch = 1.00, rolloff = 70 },   -- Cheek Pluck 10, 0.42 с
	-- Мутация НЕ подменяет звук сбора, а ложится поверх: иначе восемь
	-- вариантов пришлось бы искать и менять по одному.
	mutation  = { id = R .. "9116394545", volume = 0.30, pitch = 1.00, rolloff = 90 },   -- Magic Glows Chiming Hits 1, 1.43 с

	-- лавки
	buy       = { id = R .. "9113848780", volume = 0.22, pitch = 1.00 },                -- Coins Drop Wood Table 1, 0.89 с
	sell      = { id = R .. "9116173869", volume = 0.20, pitch = 1.20, jitter = 0.06 },  -- Keys Grab Set Down 12, 0.46 с
	sell_big  = { id = R .. "9113849651", volume = 0.26, pitch = 1.00 },                -- Coin Throws 3, 1.38 с

	-- велосипед
	pedal     = { id = R .. "9113438285", volume = 0.10, pitch = 1.10, looped = true, rolloff = 45,
	              loopRegion = NumberRange.new(0, 3.0) },                              -- Bike Chain 2, 5.25 с, в конце остановка

	-- перераскладка зон
	zone_warn = { id = R .. "9125948219", volume = 0.20, pitch = 1.00 },                -- Single Tone Raspy Blips 16, 0.45 с
	zone_shut = { id = R .. "9125869797", volume = 0.24, pitch = 0.85 },                -- Rock Drops Smashes 7, 1.08 с

	-- гир: всё трёхмерное, через Audio.world с сервера
	gear_swing   = { id = R .. "9126283272", volume = 0.24, pitch = 1.10, rolloff = 60 },                 -- Wood Swish Ruler Whoosh 13, 0.58 с
	gear_hit     = { id = R .. "9120888980", volume = 0.36, pitch = 0.95, rolloff = 90, jitter = 0.06 },  -- Wood Hits Board On Post 7, 0.5 с
	gear_zap     = { id = R .. "9114246605", volume = 0.30, pitch = 1.00, rolloff = 90 },                 -- Electricity Static 7, 0.95 с
	gear_trap    = { id = R .. "9114615986", volume = 0.28, pitch = 0.90, rolloff = 60 },                 -- Glass Splat 8, 0.39 с
	gear_cloak   = { id = R .. "9125647872", volume = 0.22, pitch = 1.00, rolloff = 60 },                 -- Magic Zoom Up Whoosh 5, 0.96 с
	gear_thunder = { id = R .. "9126069218", volume = 0.34, pitch = 1.00, rolloff = 160 },                -- Synth Lightning Crack Rolling Tail, 2.05 с
	gear_stop    = { id = R .. "9126009582", volume = 0.32, pitch = 0.80, rolloff = 140 },                -- Subwoofer Impact Booming 3, 1.54 с
}

----------------------------------------------------------------
-- Бюджет
----------------------------------------------------------------
-- Одновременно звучащих Sound держим не больше двух дюжин. Опасное место
-- у нас конкретное: 62 норы на карте и до 48 растений в садах. Петля на
-- каждой норе — это 62 живых Sound; озвученный вылет денег над каждым
-- созревшим растением — до 48 звуков в секунду, ровно та метель, от которой
-- Harvest.luau уже защищён тремя фильтрами и пулом на дюжину.
--
-- Поэтому: петли только на велосипедах (максимум 6) и на копающем (1),
-- вылетающие деньги НЕ озвучиваются вовсе — звучит только переход
-- в созревание, один раз на растение.
local BUSY_CAP = 24
local busy = 0

local function shape(spec, opts)
	local sound = Instance.new("Sound")
	sound.SoundId = spec.id
	-- opts.volume — МНОЖИТЕЛЬ к табличной громкости, не замена ей.
	sound.Volume = (spec.volume or 0.5) * (opts and opts.volume or 1)
	local pitch = (opts and opts.pitch or spec.pitch or 1)
	local jitter = spec.jitter or 0
	if jitter > 0 then
		pitch *= 1 + (math.random() * 2 - 1) * jitter
	end
	sound.PlaybackSpeed = pitch
	sound.Looped = spec.looped or false
	if spec.loopRegion then
		sound.PlaybackRegionsEnabled = true
		sound.LoopRegion = spec.loopRegion
	end
	sound.SoundGroup = Audio.init()
	if spec.rolloff then
		sound.RollOffMaxDistance = (opts and opts.rolloff) or spec.rolloff
		sound.RollOffMinDistance = 8
	end
	return sound
end

----------------------------------------------------------------
-- Плоский звук: только своему клиенту
----------------------------------------------------------------
function Audio.play(name: string, opts: any?): Sound?
	local spec = Audio.ids[name]
	if not spec or RunService:IsServer() then return nil end
	if busy >= BUSY_CAP then return nil end
	local sound = shape(spec, opts)
	sound.Parent = SoundService
	busy += 1
	sound.Ended:Connect(function() busy -= 1 end)
	sound:Play()
	Debris:AddItem(sound, math.max(1, sound.TimeLength + 0.5))
	return sound
end

----------------------------------------------------------------
-- Трёхмерный звук: слышат все вокруг
----------------------------------------------------------------
-- ВСЕГДА на своём временном якоре, и никогда на чужой детали.
--
-- Раньше здесь стоял PlayOnRemove на переданной детали. Он подкупает тем,
-- что звук переживает уничтожение носителя, но платить за это приходится
-- дважды. Первое: деталь могли снести на строку выше — так молча замолчал
-- сбор урожая, потому что якорь грядки уничтожался до звука, а ссылка
-- на него оставалась живой и проверку типа проходила. Второе: у звука,
-- уничтоженного сразу после создания, поведение шины громкости — вопрос
-- без ответа в документации, а личный регулятор игрока обязан работать
-- на всех тридцати звуках, а не на семнадцати.
--
-- Свой якорь снимает оба: точка берётся один раз, деталь живёт ровно
-- столько, сколько нужно звуку, и группа назначается обычным способом.
local ANCHOR_LIFE = 8

function Audio.world(name: string, where: any, opts: any?)
	local spec = Audio.ids[name]
	if not spec then return end
	local at: Vector3?
	if typeof(where) == "Instance" and where:IsA("BasePart") then
		at = where.Position
	elseif typeof(where) == "Vector3" then
		at = where
	end
	if not at then return end

	local anchor = Instance.new("Part")
	anchor.Name = "SoundAt"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.CastShadow = false
	anchor.Position = at
	anchor.Parent = workspace

	local sound = shape(spec, opts)
	sound.Looped = false
	sound.Parent = anchor
	sound:Play()
	Debris:AddItem(anchor, ANCHOR_LIFE)
end

----------------------------------------------------------------
-- Петля: её заводит и глушит вызывающий
----------------------------------------------------------------
-- Возвращает живой Sound. Обязанность вызывающего — позвать Stop и Destroy
-- в ТОЙ ЖЕ ветке, где петля заводилась: забытая петля крутится вечно.
function Audio.loop(name: string, host: Instance?): Sound?
	local spec = Audio.ids[name]
	if not spec then return nil end
	local sound = shape(spec, nil)
	sound.Looped = true
	sound.Parent = host or SoundService
	sound:Play()
	return sound
end

----------------------------------------------------------------
-- Предзагрузка
----------------------------------------------------------------
-- Без неё первое выкапывание пройдёт молча: Sound с незагруженным SoundId
-- при первом Play не звучит, ассет только начинает качаться. Самый дорогой
-- момент игры, первая колоссальная нора, рискует оказаться беззвучным
-- именно потому, что он первый.
--
-- Заодно это единственная проверка на нерабочий ID: приватный или снятый
-- модерацией ассет выдаст здесь ошибку в консоли, а не тишину в бою.
function Audio.preload()
	local list, seen = {}, {}
	for _, spec in pairs({ Audio.music }) do
		seen[spec.id] = true
		local probe = Instance.new("Sound")
		probe.SoundId = spec.id
		probe.Parent = SoundService
		table.insert(list, probe)
	end
	for _, spec in pairs(Audio.ids) do
		if not seen[spec.id] then
			seen[spec.id] = true
			local probe = Instance.new("Sound")
			probe.SoundId = spec.id
			probe.Parent = SoundService
			table.insert(list, probe)
		end
	end
	local ok, err = pcall(function() ContentProvider:PreloadAsync(list) end)
	if not ok then warn("[Audio] предзагрузка не прошла: " .. tostring(err)) end
	for _, probe in ipairs(list) do
		if not probe.IsLoaded then warn("[Audio] не загрузился: " .. probe.SoundId) end
		probe:Destroy()
	end
end

return Audio
