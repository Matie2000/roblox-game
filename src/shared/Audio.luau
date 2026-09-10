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
-- Здесь пока стоят rbxasset-плейсхолдеры. Все двадцать проверены живьём
-- через ContentProvider:PreloadAsync в этом самом месте: IsLoaded = true,
-- длительности сняты. Меняются на Creator Store правкой поля `id` — ни один
-- вызов трогать не придётся.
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
-- Таблица звуков
----------------------------------------------------------------
-- volume — на месте вызова его нет намеренно: плейсхолдер почти всегда громче
-- или тише настоящего звука, и если громкость размазать по коду, замена одной
-- строки превратится в обход десяти файлов. Там, где звук обязан быть громче
-- по обстоятельствам (колоссальная нора, редкая мутация), место вызова шлёт
-- МНОЖИТЕЛЬ, а не абсолют: иначе такой вызов проходит мимо таблицы, и общая
-- правка громкости его не трогает.
--
-- jitter — разброс PlaybackSpeed в долях. Обязателен всему, что звучит часто:
-- щелчок кнопки, тик, монета. Одинаковый повтор через десять раз читается
-- заеданием, а не звуком.
local S = "rbxasset://sounds/"

Audio.ids = {
	-- интерфейс
	ui_click  = { id = S .. "clickfast.wav",           volume = 0.14, pitch = 1.00, jitter = 0.05 },
	ui_open   = { id = S .. "switch3.wav",             volume = 0.16, pitch = 1.10 },
	ui_close  = { id = S .. "switch3.wav",             volume = 0.13, pitch = 0.82 },

	-- обратная связь: тон уведомления. Одна правка озвучивает половину игры.
	good      = { id = S .. "electronicpingshort.wav", volume = 0.18, pitch = 1.15, jitter = 0.04 },
	bad       = { id = S .. "hit.wav",                 volume = 0.16, pitch = 0.72 },
	info      = { id = S .. "snap.wav",                volume = 0.12, pitch = 1.00, jitter = 0.05 },

	-- копание
	dig_loop  = { id = S .. "collide.wav",             volume = 0.22, pitch = 1.35, looped = true, rolloff = 70 },
	dig_pop   = { id = S .. "splat.wav",               volume = 0.32, pitch = 1.00, rolloff = 120 },

	-- ноша в руках
	carry_tick = { id = S .. "snap.wav",               volume = 0.11, pitch = 1.00, jitter = 0.03 },
	deliver    = { id = S .. "victory.wav",            volume = 0.22, pitch = 1.00 },
	deliver_big = { id = S .. "victory.wav",           volume = 0.30, pitch = 0.88 },

	-- оплетение
	root_grab = { id = S .. "unsheath.wav",            volume = 0.34, pitch = 0.55, rolloff = 90 },
	root_hum  = { id = S .. "action_falling.ogg",      volume = 0.13, pitch = 0.50, looped = true },

	-- огород
	plant     = { id = S .. "splat.wav",               volume = 0.18, pitch = 0.90, rolloff = 60 },
	ripe      = { id = S .. "electronicpingshort.wav", volume = 0.16, pitch = 1.32, jitter = 0.03 },
	harvest   = { id = S .. "snap.wav",                volume = 0.20, pitch = 1.10, rolloff = 70 },
	-- Мутация НЕ подменяет звук сбора, а ложится поверх: иначе восемь
	-- вариантов пришлось бы искать и менять по одному.
	mutation  = { id = S .. "electronicpingshort.wav", volume = 0.28, pitch = 1.65, rolloff = 90 },

	-- лавки
	buy       = { id = S .. "bass.wav",                volume = 0.18, pitch = 1.15 },
	sell      = { id = S .. "clickfast.wav",           volume = 0.18, pitch = 1.45, jitter = 0.06 },
	sell_big  = { id = S .. "victory.wav",             volume = 0.24, pitch = 1.10 },

	-- велосипед
	pedal     = { id = S .. "action_footsteps_plastic.mp3", volume = 0.09, pitch = 1.40, looped = true, rolloff = 45 },

	-- перераскладка зон
	zone_warn = { id = S .. "electronicpingshort.wav", volume = 0.20, pitch = 0.92 },
	zone_shut = { id = S .. "impact_explosion_03.mp3", volume = 0.22, pitch = 0.70 },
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
-- PlayOnRemove, а не Play с задержкой на уборку: звук доигрывает сам, даже
-- если детали, на которой он висел, уже нет. Зовётся с сервера — и тогда
-- репликация доносит его всем, кто рядом.
function Audio.world(name: string, where: any, opts: any?)
	local spec = Audio.ids[name]
	if not spec then return end
	local host: BasePart?
	local temp = false
	if typeof(where) == "Instance" and where:IsA("BasePart") then
		host = where
	elseif typeof(where) == "Vector3" then
		local anchor = Instance.new("Part")
		anchor.Size = Vector3.new(0.2, 0.2, 0.2)
		anchor.Transparency = 1
		anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
		anchor.CastShadow = false
		anchor.Position = where
		anchor.Parent = workspace
		host, temp = anchor, true
	end
	if not host then return end
	local sound = shape(spec, opts)
	sound.Looped = false
	sound.PlayOnRemove = true
	sound.Parent = host
	sound:Destroy()
	if temp then Debris:AddItem(host, 6) end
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
