--!nonstrict
-- СОБЫТИЯ НА СЕРВЕРЕ — каталог и чтение состояния (17 сентября 2026;
-- владелец: «давай четвёртое добавим — события; сделай максимально
-- хорошо, как в других играх»). Собрано по трём независимым дизайнам
-- и трём судьям (исследование Grow a Garden, Steal a Brainrot, Pet Sim 99):
-- главный крючок удержания в таких играх — ПОГОДА, которая на несколько
-- минут меняет правила и зовёт что-то сделать прямо сейчас.
--
-- Это ОБЩИЙ модуль: его читают и сервер, и клиент. Состояние лежит
-- атрибутами на папке ReplicatedStorage.EventState (кладёт сервер,
-- src/server/Events.luau): Id — какое событие идёт, Since / Until —
-- серверные часы начала и конца, Seq — номер цикла раскладки, NextId /
-- NextAt — какое следующее и когда. Клиент рисует чип и погоду по
-- изменениям атрибутов — сервер ничего не шлёт по кадрам; вошедший
-- посреди события видит ровно то же, что все.
--
-- Множители читаются через EventCatalog.mult(kind) из ОДНИХ узких мест:
-- money — Shops.boostMult (сад, слепок, чип, Tab, дейлик через Garden.income),
-- grow — Garden.growMult (max с блоком ×10, не произведение), train —
-- Shops.trainGain (велосипед, «+N / s»). Раскладка нор берёт свои правки
-- через EventCatalog.scatterMods(id): доля мутаций, веса размеров и редкости,
-- шанс легендарного события, число нор. Всё — целые множители: табличка
-- над грядкой и чипы HUD пишут их через %d («number has no integer
-- representation» на 1.5 ронял бы такт сада).
--
-- Что НЕ делается намеренно (судьи): семечки и монеты с неба на базе
-- (ценность без дороги — главного риска игры), ускорение бега (сдвигает
-- `need` локаций на цикл), колоссальные 2 % и тень ×8 (джекпоты, которые
-- владелец резал), больше нор ×1.6 (залп репликации).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventCatalog = {}

EventCatalog.FOLDER = "EventState"

-- id → событие. name — как зовётся игроку; action — одна строка «что
-- делать» на чипе; start / over — тексты объявлений; tone — цвет
-- объявления в HUD (TONE в Hud); weight — вес в случайном броске (0 —
-- только по расписанию / отладкой); mult — множители; mods — правки
-- раскладки; sky — пресет погоды на клиенте (Weather.luau).
EventCatalog.list = {
	{
		id = "golden", name = "GOLDEN HOUR", glyph = "money", color = Color3.fromRGB(255, 200, 70),
		action = "COLLECT & PLANT — money x2!",
		start = "GOLDEN HOUR! Every garden earns x2 money",
		over = "Golden Hour is over",
		tone = "legendary", weight = 0, fixed = true,   -- каждый час ровно в :00
		mult = { money = 2 }, sky = "golden",
	},
	{
		id = "rain", name = "RAIN SHOWER", glyph = "seed", color = Color3.fromRGB(110, 190, 255),
		action = "PLANT NOW — everything grows x3!",
		start = "RAIN SHOWER! Plants grow x3 — plant something now",
		over = "The rain has stopped",
		tone = "good", weight = 26,
		mult = { grow = 3 }, sky = "rain",
	},
	{
		id = "storm", name = "MUTATION STORM", glyph = "speedup", color = Color3.fromRGB(200, 120, 255),
		action = "DIG NOW — most seeds are mutated!",
		start = "MUTATION STORM! Fresh burrows are full of mutated seeds — dig!",
		over = "The storm has passed",
		tone = "secret", weight = 22,
		-- доля мутаций 45 % → 80 % (none 0.55 → 0.20); тень не растёт
		mods = { noneShare = 0.20 }, sky = "storm",
	},
	{
		id = "bigdig", name = "BIG DIG", glyph = "shovel", color = Color3.fromRGB(255, 150, 60),
		action = "DIG — giant burrows this round!",
		start = "BIG DIG! Large burrows are 3x more common — dig the big ones",
		over = "Big Dig is over",
		tone = "good", weight = 20,
		-- крупная 4 % → 12 %, колоссальная 0.5 → 1.5 %, остальное с крошечной;
		-- нор на локацию ×1.2 (не ×1.6: залп репликации — см. Zones)
		mods = { sizeWeights = { 51000, 25000, 10000, 12000, 1500 }, countMult = 1.2 }, sky = "dust",
	},
	{
		id = "stars", name = "LUCKY STARS", glyph = "index", color = Color3.fromRGB(120, 160, 255),
		action = "DIG — rare seeds tonight!",
		start = "LUCKY STARS! Rare seeds fall tonight — Epic x2, Legendary x3, and a legendary burrow is guaranteed",
		over = "The stars have faded",
		tone = "legendary", weight = 12,
		-- веса редкости: Epic ×2, Legendary ×3 (секрет — своей долей, как всегда);
		-- легендарное событие раскладки гарантировано
		mods = { rarity = { Epic = 2, Legendary = 3 }, legendaryChance = 1 }, sky = "night",
	},
	{
		id = "turbo", name = "POWER HOUR", glyph = "lift", color = Color3.fromRGB(80, 220, 200),
		action = "SQUAT WITH YOUR LIFT — x3 speed points!",
		start = "POWER HOUR! Lifts give x3 speed points — grab yours and squat",
		over = "Power Hour is over",
		tone = "good", weight = 14,
		mult = { train = 3 }, sky = "turbo",
	},
	{
		id = "meteor", name = "METEOR SHOWER", glyph = "trail", color = Color3.fromRGB(255, 110, 80),
		action = "RUN — meteors drop bonus burrows!",
		start = "METEOR SHOWER! Meteors are falling — each one leaves a big burrow",
		over = "The meteor shower is over",
		tone = "secret", weight = 6,
		-- восемь метеоров за первые две минуты, каждый — нора не меньше средней,
		-- мутация как в шторм; объявляется локация каждого
		meteors = { count = 8, every = 14, minSize = 3, noneShare = 0.25 }, sky = "meteor",
	},
}

EventCatalog.byId = {}
for _, e in ipairs(EventCatalog.list) do EventCatalog.byId[e.id] = e end

function EventCatalog.get(id: string?)
	return id and EventCatalog.byId[id] or nil
end

----------------------------------------------------------------
-- Состояние (атрибуты папки, кладёт сервер)
----------------------------------------------------------------
local folder: Instance? = nil
local function state(): Instance?
	if folder and folder.Parent then return folder end
	folder = ReplicatedStorage:FindFirstChild(EventCatalog.FOLDER)
	return folder
end
EventCatalog.state = state

-- Идущее событие: запись каталога и его срок, либо nil.
function EventCatalog.active()
	local f = state()
	if not f then return nil end
	local id = f:GetAttribute("Id")
	local untilT = f:GetAttribute("Until")
	if type(id) ~= "string" or type(untilT) ~= "number" then return nil end
	if workspace:GetServerTimeNow() >= untilT then return nil end
	return EventCatalog.byId[id], untilT
end

-- Множитель события по роду: "money" | "grow" | "train". Без события — 1.
function EventCatalog.mult(kind: string): number
	local e = EventCatalog.active()
	local m = e and e.mult and e.mult[kind]
	return type(m) == "number" and m or 1
end

-- Правки раскладки нор для события id (или nil).
function EventCatalog.scatterMods(id: string?)
	local e = EventCatalog.byId[id or ""]
	return e and e.mods or nil
end

return EventCatalog
