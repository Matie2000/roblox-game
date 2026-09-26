--!nonstrict
-- СОБЫТИЯ НА СЕРВЕРЕ — расписание и запуск (17 сентября 2026). Каталог,
-- множители и чтение состояния — в общем EventCatalog; здесь то, что
-- знает только сервер: КОГДА и КАКОЕ.
--
-- Расписание ДЕТЕРМИНИРОВАННОЕ по номеру цикла раскладки
-- (k = floor(серверное время / Config.zoneCycle)) и соли, зашитой здесь:
-- на всех серверах в одну минуту идёт одно и то же событие — прыгать
-- по серверам за штормом незачем, а «шторм сейчас у всех» читается как
-- общее дело. Соль на клиент не уезжает: клиент видит только NextId /
-- NextAt, которые сервер выкладывает сам.
--
-- Правила: GOLDEN HOUR — каждый час ровно в :00 (цикл k % 15 == 0 при
-- цикле 240 с) — «назначенная встреча», ради которой возвращаются;
-- остальные — случайно с шансом Config.events.chance на цикл, никогда два
-- цикла подряд (после любого события следующий цикл пустой). Событие
-- НАЧИНАЕТСЯ, когда после раскладки падают белые блоки (Zones зовёт
-- Events.beginCycle), и КОНЧАЕТСЯ с началом следующей раскладки
-- (Events.endCycle до эвакуации) — ничего не идёт под блоком и ничего
-- не переживает эвакуацию. Правки раскладки (шторм, большие норы,
-- звёзды) сервер берёт до раскладки через Events.upcoming(k).
--
-- Метеоры — единственное событие с собственным потоком: восемь нор
-- падают в первые две минуты через Zones.dropOne (поле, которое Zones
-- заполняет на старте, — Zones требует Events, обратно нельзя).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Shared.Audio)
local Config = require(ReplicatedStorage.Shared.Config)
local EventCatalog = require(ReplicatedStorage.Shared.EventCatalog)
local FX = require(ReplicatedStorage.Shared.FX)
local Net = require(ReplicatedStorage.Shared.Net)

local Events = {}

-- Соль расписания: одна на игру, на все серверы. Сменить — сменится
-- вся последовательность (и владелец сменит её, если игроки выучат).
local SALT = 5210917
local CYCLE = Config.zoneCycle
local PER_HOUR = math.max(1, math.floor(3600 / CYCLE))   -- 15 циклов в час

-- Заполняет Zones.start: (zoneId, sizeIndex, noneShare) → модель норы, позиция
Events.dropOne = nil :: ((number, number, number?) -> (Model?, Vector3?))?
-- Заполняет Zones.start: идёт ли сейчас раскладка (метеоры ждут)
Events.busy = nil :: (() -> boolean)?

local forcedNext: string? = nil    -- отладка: событие на следующий цикл
local meteorThread: thread? = nil
local rng = Random.new()

----------------------------------------------------------------
-- Расписание
----------------------------------------------------------------
local function hash(k: number, n: number): number
	return Random.new(k * 7919 + n * 104729 + SALT):NextNumber()
end

local function golden(k: number): boolean
	return k % PER_HOUR == 0
end

local function raw(k: number): boolean
	return hash(k, 1) < (Config.events and Config.events.chance or 0.4)
end

local function pick(k: number): string?
	local total = 0
	for _, e in ipairs(EventCatalog.list) do total += e.weight or 0 end
	if total <= 0 then return nil end
	local roll = hash(k, 2) * total
	for _, e in ipairs(EventCatalog.list) do
		roll -= e.weight or 0
		if roll <= 0 and (e.weight or 0) > 0 then return e.id end
	end
	return nil
end

-- Событие цикла k по расписанию (без отладочных вмешательств)
function Events.forCycle(k: number): string?
	if golden(k) then return "golden" end
	-- не два подряд: прошлый цикл был золотым или сырой бросок в нём прошёл
	if raw(k) and not (golden(k - 1) or raw(k - 1)) then return pick(k) end
	return nil
end

function Events.cycleOf(t: number?): number
	return math.floor((t or workspace:GetServerTimeNow()) / CYCLE)
end

-- Что будет в цикле k — с учётом отладочного «следующий — вот этот»
function Events.upcoming(k: number): string?
	if forcedNext then return forcedNext end
	return Events.forCycle(k)
end

----------------------------------------------------------------
-- Состояние
----------------------------------------------------------------
local function folder(): Folder
	local f = ReplicatedStorage:FindFirstChild(EventCatalog.FOLDER)
	if not f then
		f = Instance.new("Folder")
		f.Name = EventCatalog.FOLDER
		f.Parent = ReplicatedStorage
	end
	return f
end

local function banner(text: string, seconds: number, tone: string?, sound: any)
	Net.event("Banner"):FireAllClients(text, seconds, tone, sound)
end

local function setNext(k: number)
	local f = folder()
	local nextId = Events.upcoming(k + 1)
	f:SetAttribute("NextId", nextId)
	-- начнётся, когда упадут блоки следующей раскладки
	f:SetAttribute("NextAt", nextId and ((k + 1) * CYCLE + (Config.zoneCloseSeconds or 10)) or nil)
end

----------------------------------------------------------------
-- Метеоры
----------------------------------------------------------------
-- След и удар метеора — строит СЕРВЕР (видеть должны все), поэтому без
-- Emit(): он не реплицируется, а Enabled на время — да. Всё на одной
-- невидимой детали в точке падения: три ленты следа с неба (огонь, белая
-- сердцевина и дымный хвост), через четверть секунды — удар: cel-огонь
-- флипбуком (Explosion-01), чёрный плотный дым, крупинки-искры, вытянутые
-- по скорости, лавовая трещина и ударное кольцо на земле, полосы разлёта,
-- лампа. Шесть эмиттеров, все гаснут за 0.6 с, деталь сносится через 5.
-- Трещина и кольцо — окно 0.12 с: при Rate 12 это одна частица в среднем,
-- и на длинном кадре сервера её могло не быть вовсе; Rate 24 — две-три.
local T = FX.TEX
local function meteorFx(at: Vector3)
	local fx = Instance.new("Part")
	fx.Name = "MeteorFx"
	fx.Anchored, fx.CanCollide, fx.CanQuery, fx.CanTouch = true, false, false, false
	fx.Transparency = 1
	fx.Size = Vector3.new(1, 1, 1)
	fx.CFrame = CFrame.new(at)
	local sky = FX.att(fx, "Sky", Vector3.new(38, 170, -90))
	local hit = FX.att(fx, "Hit", Vector3.new(0, 1.2, 0))
	local hot, fire, white = Color3.fromRGB(255, 140, 60), Color3.fromRGB(255, 124, 91), Color3.fromRGB(255, 245, 220)
	local function ribbon(name: string, tex: string, w0: number, w1: number, color: ColorSequence, alpha: NumberSequence, speed: number, len: number)
		local beam = Instance.new("Beam")
		beam.Name = name
		beam.Attachment0, beam.Attachment1 = sky, hit
		beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = tex, Enum.TextureMode.Wrap, len, speed
		beam.Color = color
		beam.Width0, beam.Width1 = w0, w1
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Brightness = 2
		beam.Transparency = alpha
		beam.Segments = 12
		beam.Parent = fx
		return beam
	end
	-- след: широкий огонь, узкая белая сердцевина, дымный хвост шире огня.
	-- Огонь — в ГЛУБОКОМ оранжевом с неполной эмиссией: с Brightness 2
	-- и цветом к белому лента на дневном небе выбеливалась в белый столб
	-- (снято в Edit), правило «светящаяся лента на небе выбеливается»
	local trailFire = ribbon("Trail", T.flames, 1.6, 5.5, FX.cs(Color3.fromRGB(255, 70, 15), fire), FX.ns(0, 0.9, 0.6, 0.25, 1, 0.05), 6, 14)
	trailFire.LightEmission, trailFire.Brightness = 0.6, 1.3
	ribbon("Core", T.softBar, 0.4, 1.6, ColorSequence.new(white), FX.ns(0, 1, 0.7, 0.4, 1, 0.05), 10, 8)
	local smokeTrail = ribbon("Smoke", T.wisps, 2.5, 9, FX.cs(Color3.fromRGB(60, 40, 40), Color3.fromRGB(30, 22, 22)), FX.ns(0, 1, 0.5, 0.55, 1, 0.3), 2, 20)
	smokeTrail.LightEmission = 0.2
	fx.Parent = workspace
	-- удар — когда след долетел
	task.delay(0.25, function()
		if not fx.Parent then return end
		local function burst(p, seconds: number)
			local e = FX.emitter(hit, p)
			e.Enabled = true
			task.delay(seconds, function()
				if e.Parent then
					e.Enabled = false
				end
			end)
			return e
		end
		burst({ Name = "Fire", Texture = T.fbFireCel, Flipbook = 4, FlipbookFramerate = { 30, 30 }, Color = fire, Size = { 0, 9, 1, 12 },
			Transparency = { 0, 0, 0.7, 0, 1, 1 }, LightEmission = 0.2, LightInfluence = 0, Brightness = 2.5, Lifetime = 0.5, Rate = 30,
			Speed = 20, SpreadAngle = Vector2.new(360, 360), Rotation = { -360, 360 }, RotSpeed = { -30, 30 }, Squash = { 0, 0, 1, -0.12 },
			Drag = 5, ZOffset = 1 }, 0.35)
		burst({ Name = "Smoke", Texture = T.smokeDark, Color = Color3.fromRGB(12, 10, 10), Size = { 0, 10, 0.25, 22, 1, 26 },
			Transparency = { 0, 0.2, 1, 1 }, LightEmission = 0.4, Lifetime = { 2, 3.5 }, Rate = 14, Speed = 5,
			SpreadAngle = Vector2.new(360, 360), Rotation = { -360, 360 }, RotSpeed = { -18, 18 }, Drag = 1 }, 0.45)
		burst({ Name = "Specks", Texture = T.speck, Color = Color3.fromRGB(255, 60, 15), Size = { 0, 0, 0.4, 0.8, 0.7, 0.2, 1, 0 },
			LightEmission = 1, Brightness = 3, Lifetime = { 0.8, 2.2 }, Rate = 250, Speed = 30, SpreadAngle = Vector2.new(360, 360),
			Rotation = { 0, 360 }, RotSpeed = { -700, 700 }, Orientation = Enum.ParticleOrientation.VelocityParallel, Drag = 2 }, 0.35)
		burst({ Name = "Streaks", Texture = T.streakOrange, Color = Color3.fromRGB(255, 158, 93), Size = { 0, 4, 1, 0 },
			LightEmission = 1, Lifetime = { 0.5, 0.9 }, Rate = 90, Speed = { 60, 120 }, SpreadAngle = Vector2.new(70, 70),
			Rotation = -90, Squash = { 0, 1, 1, 0 }, Orientation = Enum.ParticleOrientation.VelocityParallel,
			Acceleration = Vector3.new(0, -50, 0), Drag = 5 }, 0.25)
		burst({ Name = "Crack", Texture = T.lavaCrack, Color = Color3.fromRGB(255, 60, 10), Size = { 0, 10, 1, 16 },
			Transparency = { 0, 1, 0.15, 0, 0.6, 0, 1, 1 }, LightEmission = 1, Brightness = 2, Lifetime = 0.6, Rate = 24, Speed = 0.01,
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Rotation = { 0, 360 },
			ZOffset = 0.4, LockedToPart = true }, 0.12)
		burst({ Name = "Ring", Texture = T.impactRing, Color = Color3.fromRGB(255, 200, 140), Size = { 0, 5, 1, 24 },
			Transparency = { 0, 1, 0.15, 0, 0.7, 0.2, 1, 1 }, LightEmission = 1, Lifetime = 0.4, Rate = 24, Speed = 0.01,
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, ZOffset = 0.6,
			LockedToPart = true }, 0.12)
		local l = FX.light(hit, hot, 44, 3)
		task.delay(0.6, function()
			l:Destroy()
		end)
		task.delay(0.9, function()
			for _, c in ipairs(fx:GetChildren()) do
				if c:IsA("Beam") then
					c:Destroy()
				end
			end
		end)
	end)
	task.delay(5, function()
		fx:Destroy()
	end)
	return fx
end
Events.meteorFx = meteorFx

local function meteorShower(k: number, spec)
	local count, every = spec.count or 8, spec.every or 14
	for i = 1, count do
		task.wait(i == 1 and 4 or every)
		local f = folder()
		if f:GetAttribute("Seq") ~= k or f:GetAttribute("Id") ~= "meteor" then return end
		if Events.busy and Events.busy() then continue end
		if not Events.dropOne then return end
		local zone = Config.zones[rng:NextInteger(1, #Config.zones)]
		-- размер: не меньше средней; крупная и колоссальная реже
		local roll = rng:NextNumber()
		local sizeIndex = roll < 0.60 and 3 or (roll < 0.92 and 4 or 5)
		sizeIndex = math.max(sizeIndex, spec.minSize or 3)
		local ok, model, at = pcall(Events.dropOne, zone.id, sizeIndex, spec.noneShare)
		if not ok then warn("[Events] meteor: " .. tostring(model)); continue end
		if not model or not at then continue end
		meteorFx(at)
		Audio.world("gear_stop", at, { volume = 0.5, rolloff = 260 })
		banner(("A meteor hit the %s!"):format(zone.title or zone.theme), 3, "secret", "zone_shut")
	end
end

----------------------------------------------------------------
-- Запуск и конец
----------------------------------------------------------------
-- Зовёт Zones, когда упали блоки раскладки цикла k (или на старте сервера).
function Events.beginCycle(k: number, id: string?)
	forcedNext = nil
	local f = folder()
	f:SetAttribute("Seq", k)
	local e = EventCatalog.get(id)
	if e then
		f:SetAttribute("Id", e.id)
		f:SetAttribute("Since", workspace:GetServerTimeNow())
		f:SetAttribute("Until", (k + 1) * CYCLE)
		banner(e.start, 6, e.tone, "deliver_big")
		print(("[Events] %s (цикл %d)"):format(e.id, k))
		if e.meteors then
			meteorThread = task.spawn(meteorShower, k, e.meteors)
		end
	else
		f:SetAttribute("Id", nil)
		f:SetAttribute("Since", nil)
		f:SetAttribute("Until", nil)
	end
	setNext(k)
end

-- Зовёт Zones в начале следующей раскладки, до эвакуации.
function Events.endCycle()
	local f = folder()
	local id = f:GetAttribute("Id")
	local e = EventCatalog.get(id)
	if e then
		banner(e.over, 2.5, nil, false)
	end
	f:SetAttribute("Id", nil)
	f:SetAttribute("Since", nil)
	f:SetAttribute("Until", nil)
	if meteorThread then
		pcall(task.cancel, meteorThread)
		meteorThread = nil
	end
end

-- ОТЛАДКА. `force(id)` — событие прямо сейчас до конца цикла (правки
-- раскладки у такого не действуют — они читаются до раскладки);
-- `force(id, "next")` — назначить на следующий цикл, потом `refill`;
-- `force("off")` — снять. Расписание не трогается.
function Events.force(id: string, when: string?): string
	if id == "off" then
		Events.endCycle()
		forcedNext = nil
		return "event off"
	end
	local e = EventCatalog.get(id)
	if not e then return "no such event: " .. tostring(id) end
	if when == "next" then
		forcedNext = id
		local f = folder()
		f:SetAttribute("NextId", id)
		f:SetAttribute("NextAt", (Events.cycleOf() + 1) * CYCLE + (Config.zoneCloseSeconds or 10))
		return "next refill: " .. id
	end
	Events.endCycle()
	Events.beginCycle(Events.cycleOf(), id)
	return "started " .. id
end

-- Расписание на n циклов вперёд, строкой
function Events.schedule(n: number?): string
	local k0 = Events.cycleOf()
	local out = {}
	for k = k0, k0 + (n or 20) do
		local id = Events.forCycle(k)
		if id then
			local at = k * CYCLE
			local left = math.floor(math.max(0, at - workspace:GetServerTimeNow()))
			table.insert(out, ("%s in %dm%02ds"):format(id, left // 60, left % 60))
		end
	end
	return #out > 0 and table.concat(out, ", ") or "nothing scheduled"
end

function Events.start()
	folder()
end

return Events
