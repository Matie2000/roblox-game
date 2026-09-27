--!nonstrict
-- Профиль игрока: деньги, рюкзак, сад, купленные ступени скорости.
--
-- Единственный источник правды на сервере. Клиенту уходит слепок через
-- ProfileChanged, и ничего кроме этого слепка интерфейс не знает.
--
-- Сохранение в DataStore обёрнуто в pcall и умеет работать без него: в Studio
-- доступ к API выключен по умолчанию, и падать из-за этого игра не должна.
-- Когда доступа нет, профиль живёт до конца сессии, и об этом пишется в лог
-- ровно один раз, а не на каждое сохранение.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EventCatalog = require(ReplicatedStorage.Shared.EventCatalog)

local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Shops = require(ReplicatedStorage.Shared.Shops)

local Profile = {}

local STORE_NAME = "Profiles_v1"
local AUTOSAVE = 60
-- Столько слотов показывает нижняя панель Roblox. Дублируется здесь, потому
-- что Items требует Profile, и обратной ссылки быть не может.
local HOTBAR = 10

local store: DataStore? = nil
local storeOk = true
local warned = false

local live: { [number]: any } = {}
local nextEntryId = 1
-- Профили, которые нельзя записывать: чтение упало, и в памяти лежат
-- умолчания. Записать их — значит стереть настоящий профиль игрока.
local readonly: { [number]: boolean } = {}

-- Спросить снаружи, живой ли профиль. Флаг был файл-локальным, и любой,
-- кто хотел проверить, физически не мог: Profile.get отдаёт совершенно
-- настоящую на вид таблицу умолчаний, а Kick не прерывает выполнение
-- и не убирает игрока мгновенно. В это окно выдача награды ушла бы
-- в пустоту — вместе с отметкой дня.
function Profile.readonly(player: Player): boolean
	return readonly[player.UserId] == true
end

-- Спрашивать «открыта ли порода» больше некому и незачем: имя семечка
-- закрыто ВСЕГДА, а имя растения открыто всегда. Словарь data.known жив
-- и нужен, но ровно одному читателю — индексу, и тот берёт его из слепка
-- напрямую. Функция Profile.knows удалена, чтобы её случайно не позвали
-- откуда-нибудь ещё и не открыли имя раньше срока.
local READ_TRIES = 4

local function defaults()
	return {
		money = 0,
		-- Заработано ЗА ВСЁ ВРЕМЯ. Кошелёк для таблицы лидеров не годится:
		-- он падает при каждой покупке, и доска наказывала бы ровно за то,
		-- ради чего в игру и заходят — за то, что деньги потрачены.
		earned = 0,
		plotIndex = 0,      -- какой огород был у игрока в прошлый раз
		bagSize = 50,      -- потолок кучи СЕМЕЧЕК
		storeSize = 50,    -- потолок кучи РАСТЕНИЙ, отдельный
		lockSeconds = 90,  -- сколько держатся лазеры калитки, качается в UPGRADES
		slots = 3,
		speedTier = 0,      -- ступень за Robux, множитель
		speedPoints = 0,    -- очки скорости: за доставку и за велосипед
		pointsScale = 1000, -- в каком масштабе записаны очки; старые записи — в единицах
		bike = 0,           -- какой велосипед был куплен (история: велосипедов больше нет)
		lift = 0,           -- лучший купленный снаряд (Shops.lifts), 0 — дубовый гриф
		trail = 0,          -- какой трейл куплен: множитель к тренировке
		-- Гир. Бита у всех с рождения и только прокачивается (batLevel);
		-- остальное — словарь «куплено», по id из Shops.gear.
		batLevel = 0,
		gear = {},
		-- Гир, убранный из слотов в быстрый рюкзак: {[id] = true}. Куплен
		-- по-прежнему (gear), Tool не выдаётся, слот не занят.
		gearStowed = {},
		-- Одна куча предметов вместо двух списков: и семечко, и собранное
		-- растение это Tool в инвентаре, различаются только полем kind.
		items = {},
		garden = {},
		dug = 0,
		harvested = 0,
		sold = 0,
		-- Ежедневные награды. dailyDay — номер СУТОК UTC последнего забора
		-- (os.time() // 86400), а не отметка времени: целое сравнивается
		-- между серверами без двусмысленности, и точка сброса стоит на месте
		-- всю жизнь профиля.
		dailyDay = 0,
		dailyStreak = 0,
		dailyBest = 0,
		-- Самый глубокий биом, из которого игрок ДОНЁС семечко. Не выкопал:
		-- иначе добежал бы до вулкана, погиб от прорастания — и всю жизнь
		-- получал вулканические подарки, ни разу ничего не донеся. Правило
		-- «очки только в Carry.stow» уже записано кровью, deepest живёт по нему.
		deepest = 1,
		-- Настройки. Клиентского хранилища в Roblox нет вообще, третьего
		-- пути не существует: либо профиль, либо настройки не переживают
		-- перезаход.
		options = { sfx = 1, music = 0.7, shadows = true, detail = 1, names = true, plotTags = true, tutorialDone = false, lite = false, sky = 0 },
		-- Введённые коды. Словарь, а не массив: поиск без перебора, дубль
		-- невозможен по построению. Значение — когда ввели.
		codes = {},
		chests = {},      -- сундуки за группу и Premium: id → когда забрал
		-- ОТКРЫТЫЕ ВИДЫ, ключ «биом:слот». Семечко в рюкзаке — загадка:
		-- пока игрок не вырастил породу до зрелости, он не знает, что нёс.
		-- Отсюда и «???» на карточке, и тёмный силуэт в индексе.
		known = {},
		-- САМОЕ РЕДКОЕ, что вырастил: { biome, slot, mutation, size, chance }
		-- по Seeds.oddsExact. Пишется в момент созревания (тогда же порода
		-- открывается) и стоит на табличке огорода — «чтобы другие видели,
		-- какое рождение может быть». Семечки в рюкзаке не считаются:
		-- их имя закрыто, и табличка выдала бы его.
		rarest = nil,
		-- Бусты за Robux: id → unix-время конца (Robux.luau, Shops.boostActive).
		boosts = {},
		-- НАГРАДЫ ЗА ИНДЕКС: какие локации забраны («1» … «8», строкой —
		-- DataStore словарь с числовыми ключами хранит криво) и сколько
		-- мест в саду добавлено поверх купленных (Garden.slotsOf).
		indexClaimed = {},
		bonusSlots = 0,
	}
end

-- Старые записи не должны валить сервер новыми полями: чего нет, то берётся
-- из умолчаний, лишнее игнорируется.
local function heal(data)
	local base = defaults()
	if type(data) ~= "table" then return base end
	-- Что было в записи ДО того, как умолчания её дополнили. Миграцию можно
	-- делать только по этому: после цикла ниже отличить «поля не было»
	-- от «поле равно умолчанию» уже нечем.
	local hadStore = data.storeSize ~= nil
	local hadEarned = data.earned ~= nil
	local hadDeepest = data.deepest ~= nil
	local hadKnown = data.known ~= nil
	local hadScale = data.pointsScale ~= nil
	local hadLift = data.lift ~= nil
	for key, value in pairs(base) do
		if data[key] == nil then data[key] = value end
	end
	-- Очки стали в тысячу раз крупнее (Shops.speedScale тоже): старую запись
	-- умножаем один раз и помечаем масштабом, чтобы не умножить дважды.
	if not hadScale then
		data.speedPoints = (tonumber(data.speedPoints) or 0) * 1000
		data.pointsScale = 1000
	end
	-- Велосипеды заменены снарядами (26 сентября 2026): купленный велосипед
	-- становится снарядом ТОЙ ЖЕ ступени — цены первых девяти те же.
	if not hadLift then
		data.lift = math.clamp(math.floor(tonumber(data.bike) or 0), 0, 9)
	end
	-- Рюкзак и склад разошлись в два поля. До этого bagSize был потолком
	-- для ОБЕИХ куч, поэтому купленные места честнее отдать и складу тоже,
	-- а не отнять их молча.
	if not hadStore then data.storeSize = math.max(base.storeSize, data.bagSize or 0) end
	data.lockSeconds = math.clamp(math.floor(tonumber(data.lockSeconds) or Shops.lockStart), Shops.lockStart, Shops.lockMax)
	-- Заработанного за всё время в старых записях нет. Ближайшая правда —
	-- то, что лежит в кошельке сейчас.
	if not hadEarned then data.earned = math.max(0, math.floor(data.money or 0)) end
	-- Со старой раскладки: уровни стали очками. Курс — прежняя цена уровня
	-- в шестьдесят очков, чтобы накопленное не пропало, но и не превратилось
	-- в потолок новой шкалы.
	if data.speedLevel or data.speedProgress then
		data.speedPoints = (data.speedPoints or 0)
			+ (data.speedLevel or 0) * 60 + (data.speedProgress or 0)
		data.speedLevel, data.speedProgress = nil, nil
	end
	data.speedPoints = math.max(0, tonumber(data.speedPoints) or 0)
	if type(data.items) ~= "table" then data.items = {} end
	if type(data.garden) ~= "table" then data.garden = {} end
	if type(data.codes) ~= "table" then data.codes = {} end
	if type(data.chests) ~= "table" then data.chests = {} end
	if type(data.known) ~= "table" then data.known = {} end
	if type(data.boosts) ~= "table" then data.boosts = {} end
	if type(data.indexClaimed) ~= "table" then data.indexClaimed = {} end
	if type(data.bonusSlots) ~= "number" then data.bonusSlots = 0 end
	if type(data.options) ~= "table" then data.options = {} end
	for key, value in pairs(base.options) do
		if data.options[key] == nil then data.options[key] = value end
	end

	-- Профиль приезжает из DataStore, который писали другие серверы, поэтому
	-- числа дейлика чистятся так же, как speedPoints выше.
	data.dailyDay = math.max(0, math.floor(tonumber(data.dailyDay) or 0))
	-- Зажим ИЗ БУДУЩЕГО, и это не паранойя: две машины Roblox расходятся
	-- на секунды, а профиль с dailyDay на день вперёд запер бы игрока
	-- без наград навсегда и молча.
	data.dailyDay = math.min(data.dailyDay, os.time() // 86400)
	data.dailyStreak = math.clamp(math.floor(tonumber(data.dailyStreak) or 0), 0, 3650)
	data.dailyBest = math.max(math.floor(tonumber(data.dailyBest) or 0), data.dailyStreak)
	-- Перенос со старой раскладки: два списка слились в один. Записи, лежащие
	-- в DataStore со вчерашней версии, не должны валить вход.
	for _, old in ipairs(data.backpack or {}) do
		old.kind = "seed"
		table.insert(data.items, old)
	end
	for _, old in ipairs(data.storage or {}) do
		old.kind = "plant"
		table.insert(data.items, old)
	end
	data.backpack, data.storage = nil, nil

	-- Вид мог исчезнуть из реестра между версиями. Мёртвая запись роняет
	-- и сад, и инвентарь, поэтому снимается на входе, а не всплывает потом.
	for i = #data.garden, 1, -1 do
		local e = data.garden[i]
		if not Seeds.info(e.biome, e.slot, e.mutation, e.size) then
			warn(("[Profile] сад: биом %s слот %s пропал из реестра, запись снята")
				:format(tostring(e.biome), tostring(e.slot)))
			table.remove(data.garden, i)
		end
	end
	for i = #data.items, 1, -1 do
		local it = data.items[i]
		if not Seeds.info(it.biome, it.slot, it.mutation, it.size) then table.remove(data.items, i) end
	end

	-- Глубина у старого профиля не записана, а поставить ей единицу — враньё:
	-- он уже ходил в вулкан. Выводим по тому, что у него на руках, и делаем
	-- это ПОСЛЕ чистки реестра — иначе биом снятой записи протащит её вверх.
	-- Открытыми считаем то, что он УЖЕ ВИДЕЛ выросшим: посадки в саду
	-- и собранные растения на складе. Семечки в рюкзаке не в счёт — они
	-- и есть загадка. Как и с deepest, делаем это ПОСЛЕ чистки реестра.
	if not hadKnown then
		for _, e in ipairs(data.garden) do
			data.known[("%s:%s"):format(tostring(e.biome), tostring(e.slot))] = true
		end
		for _, it in ipairs(data.items) do
			if it.kind == "plant" then
				data.known[("%s:%s"):format(tostring(it.biome), tostring(it.slot))] = true
			end
		end
	end
	if not hadDeepest then
		local d = 1
		for _, it in ipairs(data.items) do d = math.max(d, tonumber(it.biome) or 1) end
		for _, e in ipairs(data.garden) do d = math.max(d, tonumber(e.biome) or 1) end
		data.deepest = d
	end
	data.deepest = math.clamp(math.floor(tonumber(data.deepest) or 1), 1, Seeds.biomeCount)

	-- Идентификаторы живут одну сессию сервера и выдаются заново. В DataStore
	-- они бессмысленны: два профиля с разных серверов приносят одинаковые
	-- номера, а таблица построенных грядок — одна на весь сервер. Совпадение
	-- номеров означало, что вошедший вторым сносит растения первого.
	for _, item in ipairs(data.items) do
		item.kind = item.kind or "seed"
		-- Сохранённые до этой версии приедут без поля: считаем, что всё лежит
		-- в панели. Иначе профиль на полсотни предметов разом занял бы хотбар.
		item.stored = item.stored ~= false
		-- Профили со вчерашней версии приедут без размера: считаем мелким.
		item.size = tonumber(item.size) or 1
		item.uid = nextEntryId
		nextEntryId += 1
	end
	for _, entry in ipairs(data.garden) do
		entry.id = nextEntryId
		nextEntryId += 1
	end
	return data
end

local function complain(err)
	if warned then return end
	warned = true
	warn(("[Profile] DataStore недоступен (%s). Профили живут до конца сессии. "):format(tostring(err))
		.. "Включи Game Settings -> Security -> Enable Studio Access to API Services.")
end

local function openStore()
	if store or not storeOk then return store end
	local ok, res = pcall(function() return DataStoreService:GetDataStore(STORE_NAME) end)
	if ok then
		store = res
	else
		storeOk = false
		complain(res)
	end
	return store
end

----------------------------------------------------------------
-- Слепок для клиента
----------------------------------------------------------------
-- Клиенту не нужны координаты грядок и внутренние идентификаторы: он рисует
-- счётчики и списки. Чем уже слепок, тем меньше шансов, что интерфейс
-- начнёт считать себя источником правды.
function Profile.snapshot(data)
	-- Клиенту куча приходит уже разложенной на две: семечки отдельно,
	-- собранные растения отдельно. Панели рисуют их по-разному, и делить
	-- на стороне интерфейса значит повторять эту развилку в двух местах.
	-- Клиенту уходит вся куча с флагом stored: панель сама решает, что рисовать,
	-- и не приходится спрашивать сервер дважды. Считаем заодно, сколько занято
	-- в нижних слотах — по этому числу панель гасит кнопку EQUIP.
	local bag, store = {}, {}
	-- Бита и купленный гир сидят в тех же слотах, что семечки.
	local stowed = data.gearStowed or {}
	local hotbarUsed = stowed.bat and 0 or 1
	for id in pairs(data.gear or {}) do
		if not stowed[id] then hotbarUsed += 1 end
	end
	for _, s in ipairs(data.items) do
		local info = Seeds.info(s.biome, s.slot, s.mutation, s.size)
		if info then
			if not s.stored then hotbarUsed += 1 end
			table.insert(s.kind == "plant" and store or bag, {
				uid = s.uid, kind = s.kind, biome = s.biome, slot = s.slot, mutation = s.mutation,
				stored = s.stored ~= false, size = s.size or 1,
				label = info.label, rarity = info.rarity, sell = info.sell,
				-- выкопанное семечко: сколько секунд роста осталось (Garden.uproot)
				left = (s.kind ~= "plant" and tonumber(s.aged)) and math.max(0, info.grow - s.aged) or nil,
				-- Доход нужен карточке на рынке: там рядом с ценой стоит
				-- строка «$X/s», и без него она показывала честный ноль.
				income = info.income,
			})
		end
	end
	local garden = {}
	local income = 0
	local now = os.time()
	-- Доход в слепке — с множителем 2x MONEY: интерфейс показывает то,
	-- что капает на самом деле, а рядом с числом рисует «x2» (moneyMult).
	-- Рост ×2 идёт через planted (Garden.tick), таймеры и так бегут вдвое
	-- быстрее; growMult нужен только подписи «×2» у каждого семечка.
	local moneyMult = Shops.boostMult(data, "money2x")
	local growMult = (Shops.boostActive(data, "grow2x") and 2 or 1) * EventCatalog.mult("grow")
	for i, e in ipairs(data.garden) do
		local info = Seeds.info(e.biome, e.slot, e.mutation, e.size)
		if info then
			local age = now - e.planted
			table.insert(garden, {
				id = e.id, biome = e.biome, slot = e.slot, mutation = e.mutation,
				label = info.label, rarity = info.rarity,
				grow = info.grow, age = age,
				ready = age >= info.grow,
				income = info.income * moneyMult, sell = info.sell,
			})
			if age >= info.grow then income += info.income * moneyMult end
		end
	end
	-- Стоимость склада считается только по лежащему: то, что игрок взял в руки,
	-- он взял, чтобы пересадить, и лавка его не продаёт.
	local worth = 0
	for _, s in ipairs(store) do
		if s.stored then worth += s.sell end
	end
	return {
		money = math.floor(data.money),
		bagSize = data.bagSize,
		storeSize = data.storeSize,
		lockSeconds = data.lockSeconds,
		-- Две кучи считаются раздельно: bagSize — потолок для КАЖДОЙ, а не общий.
		bagUsed = #bag,
		storeUsed = #store,
		hotbarUsed = hotbarUsed,
		hotbarMax = HOTBAR,
		-- мест в саду: купленные плюс награды за индекс; купленные отдельно —
		-- по ним витрина UPGRADES считает цену и «Now N of 8»
		slots = data.slots + (data.bonusSlots or 0),
		slotsBought = data.slots,
		bonusSlots = data.bonusSlots or 0,
		indexClaimed = data.indexClaimed or {},
		speedTier = data.speedTier,
		speedPoints = math.floor(data.speedPoints or 0),
		walkSpeed = Shops.walkSpeed(data.speedPoints, Shops.tierMult(data.speedTier)),
		lift = data.lift or 0,
		trail = data.trail,
		batLevel = data.batLevel or 0,
		gear = data.gear or {},
		gearStowed = data.gearStowed or {},
		backpack = bag,
		storage = store,
		storageWorth = worth,
		garden = garden,
		income = income,
		moneyMult = moneyMult,
		growMult = growMult,
		options = data.options,
		-- Открытые виды: по ним карточки семечек решают, писать название
		-- или «???», а индекс — рисовать вид или тёмный силуэт.
		known = data.known,
		rarest = data.rarest,
		boosts = data.boosts,
		-- Панель наград рисуется целиком отсюда: ни одного нового ремоута
		-- ради семи карточек. codes в слепок НЕ кладутся намеренно — по ним
		-- ничего не рисуется, а состав введённого клиенту знать незачем.
		daily = {
			day = ((math.max(1, data.dailyStreak) - 1) % 7) + 1,
			streak = data.dailyStreak,
			best = data.dailyBest,
			claimable = data.dailyDay < (os.time() // 86400),
			-- Полночь UTC следующих суток. Обратный отсчёт клиент дотикивает
			-- сам, сообщений на это не нужно.
			nextAt = (data.dailyDay + 1) * 86400,
			deepest = data.deepest,
		},
	}
end

-- Деньги капают каждую секунду, а полный слепок весит десятки записей.
-- Гонять его раз в секунду — это и трафик, и перестройка всех панелей
-- на клиенте. Для счётчика хватает одного числа.
function Profile.pushMoney(player: Player)
	local data = live[player.UserId]
	if not data then return end
	Net.event("MoneyChanged"):FireClient(player, math.floor(data.money))
end

function Profile.push(player: Player)
	local data = live[player.UserId]
	if not data then return end
	Net.event("ProfileChanged"):FireClient(player, Profile.snapshot(data))
end

----------------------------------------------------------------
-- Жизненный цикл
----------------------------------------------------------------
local function key(player: Player): string
	return "u_" .. player.UserId
end

-- Одна неудача чтения не должна стоить игроку всего нажитого. Раньше
-- профиль молча подменялся умолчаниями, а через минуту автосохранение
-- записывало эту пустоту поверх настоящей. Теперь читаем с повторами,
-- а если так и не прочли — профиль помечается только для чтения и игрока
-- вежливо выкидывают: пусть зайдёт снова, чем потеряет сад.
function Profile.load(player: Player)
	local s = openStore()
	local data
	if s then
		for attempt = 1, READ_TRIES do
			local ok, res = pcall(function() return s:GetAsync(key(player)) end)
			if ok then
				data = heal(res)
				break
			end
			-- без флага warned: каждая потеря обязана оставить след
			warn(("[Profile] GetAsync %s: попытка %d из %d — %s")
				:format(player.Name, attempt, READ_TRIES, tostring(res)))
			if attempt < READ_TRIES then task.wait(2 ^ attempt) end
		end
		if not data then
			readonly[player.UserId] = true
			live[player.UserId] = heal(nil)
			player:Kick("Профиль не загрузился. Зайди снова через минуту — деньги и сад на месте.")
			return live[player.UserId]
		end
	else
		-- сторы нет вовсе: это Studio без доступа к API, играть можно
		data = heal(nil)
	end
	Profile.applyGrants(player, data)
	live[player.UserId] = data
	return data
end

-- ПОДАРКИ ПО СПИСКУ (16 сентября 2026; владелец по скринам двух игроков:
-- «сделай ему x2 к скорости получаемой — и ему»). Прямая запись в DataStore
-- живому игроку бесполезна: его сервер перезапишет профиль автосейвом.
-- Поэтому подарок лежит в коде и выдаётся ОДИН РАЗ при загрузке профиля
-- (отметка в data.granted), как только игрок зайдёт на сервер с этой
-- версией. speedTier — та же ступень x2, что покупается за Robux;
-- если ступень уже выше, ничего не трогаем.
-- 11011001011t следом получил x16 («этому игроку выдай пас на 16x скорости»)
-- — ступень 4 в Shops.tiers; ключ новый, чтобы выдалось поверх x2.
Profile.GRANTS = {
	[8465076147] = { key = "x2_2026_09_16", speedTier = 1 },    -- 11011001011k_alt13
	[4108208186] = { key = "x16_2026_09_16", speedTier = 4 },   -- 11011001011t
}

function Profile.applyGrants(player: Player, data)
	local grant = Profile.GRANTS[player.UserId]
	if not grant then return end
	if type(data.granted) ~= "table" then data.granted = {} end
	if data.granted[grant.key] then return end
	if grant.speedTier and (data.speedTier or 0) < grant.speedTier then
		data.speedTier = grant.speedTier
	end
	data.granted[grant.key] = os.time()
	print(("[Profile] подарок %s выдан %s"):format(grant.key, player.Name))
end

function Profile.save(player: Player)
	if readonly[player.UserId] then return end
	local data = live[player.UserId]
	if not data then return end
	local s = openStore()
	if not s then return end
	local ok, err = pcall(function()
		s:SetAsync(key(player), data)
	end)
	if not ok then warn(("[Profile] SetAsync %s упал: %s"):format(player.Name, tostring(err))) end
end

function Profile.get(player: Player)
	return live[player.UserId]
end

-- Ждёт загрузки: обработчики ремоутов приходят раньше, чем DataStore отвечает.
function Profile.wait(player: Player, timeout: number?)
	local deadline = os.clock() + (timeout or 10)
	while os.clock() < deadline do
		local data = live[player.UserId]
		if data then return data end
		task.wait(0.1)
	end
	return nil
end

function Profile.release(player: Player)
	local uid = player.UserId
	local data = live[uid]
	local ro = readonly[uid]
	live[uid], readonly[uid] = nil, nil
	if not data or ro then return end
	local s = openStore()
	if not s then return end
	local ok, err = pcall(function() s:SetAsync("u_" .. uid, data) end)
	if not ok then warn(("[Profile] SetAsync %d упал: %s"):format(uid, tostring(err))) end
end

-- ОБНУЛЕНИЕ ПЕРЕД ВЫПУСКОМ (сентябрь 2026). Studio с доступом к API пишет
-- в тот же стор, что и живые серверы, поэтому тестовые профили владельца
-- и второго разработчика (триллионы денег, бита +5) уехали бы в релиз.
-- `wipe` — живому игроку: свежие умолчания, сразу в стор и кик, чтобы
-- всё пересобралось при входе (сад, огород, велосипед — по профилю).
-- `wipeAll` — снести ВСЕ ключи стора (ListKeysAsync + RemoveAsync): до
-- выпуска там только тестовые записи. Оба только из Debug в Studio.
function Profile.wipe(player: Player)
	local uid = player.UserId
	readonly[uid] = nil
	live[uid] = heal(nil)
	Profile.save(player)
	-- живая запись остаётся свежей до выхода: обработчики PlayerRemoving
	-- зовут Profile.get, а release сохранит те же умолчания ещё раз
	player:Kick("Profile reset — rejoin to start fresh.")
end

-- Обнулить ОФЛАЙН-профиль по UserId: ключ снимается из стора; если игрок
-- на сервере — его живая запись сбрасывается и он выкидывается, как в wipe.
function Profile.wipeUser(userId: number): (boolean, string)
	local s = openStore()
	if not s then return false, "no store" end
	local ok, err = pcall(function() s:RemoveAsync("u_" .. tostring(userId)) end)
	if not ok then return false, tostring(err) end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		readonly[userId] = nil
		live[userId] = heal(nil)
		p:Kick("Profile reset — rejoin to start fresh.")
	end
	return true, "removed u_" .. tostring(userId)
end

function Profile.wipeAll(): (number, { string })
	local s = openStore()
	if not s then return 0, { "no store" } end
	local removed, names = 0, {}
	local pages = s:ListKeysAsync()
	while true do
		for _, k in ipairs(pages:GetCurrentPage()) do
			local ok, err = pcall(function() s:RemoveAsync(k.KeyName) end)
			if ok then removed += 1; table.insert(names, k.KeyName)
			else table.insert(names, k.KeyName .. " (упал: " .. tostring(err) .. ")") end
		end
		if pages.IsFinished then break end
		pages:AdvanceToNextPageAsync()
	end
	for uid in pairs(live) do live[uid] = nil end
	return removed, names
end

function Profile.nextId(): number
	local id = nextEntryId
	nextEntryId += 1
	return id
end

function Profile.start()
	Net.init()
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(function()
			Profile.load(player)
			Profile.push(player)
		end)
	end
	Players.PlayerAdded:Connect(function(player)
		Profile.load(player)
		Profile.push(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		Profile.release(player)
	end)

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for _, player in ipairs(Players:GetPlayers()) do
				Profile.save(player)
			end
		end
	end)

	-- Последний шанс записать: без этого закрытие сервера съедает всё,
	-- что накопилось после прошлого автосохранения.
	game:BindToClose(function()
		if RunService:IsStudio() then return end
		for _, player in ipairs(Players:GetPlayers()) do
			Profile.save(player)
		end
		task.wait(2)
	end)
end

return Profile
