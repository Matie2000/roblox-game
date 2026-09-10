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
		slots = 3,
		speedTier = 0,      -- ступень за Robux, множитель
		speedPoints = 0,    -- очки скорости: за доставку и за велосипед
		bike = 0,           -- какой велосипед куплен
		trail = 0,          -- какой трейл куплен: множитель к тренировке
		-- Одна куча предметов вместо двух списков: и семечко, и собранное
		-- растение это Tool в инвентаре, различаются только полем kind.
		items = {},
		garden = {},
		dug = 0,
		harvested = 0,
		sold = 0,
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
	for key, value in pairs(base) do
		if data[key] == nil then data[key] = value end
	end
	-- Рюкзак и склад разошлись в два поля. До этого bagSize был потолком
	-- для ОБЕИХ куч, поэтому купленные места честнее отдать и складу тоже,
	-- а не отнять их молча.
	if not hadStore then data.storeSize = math.max(base.storeSize, data.bagSize or 0) end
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
		if not Seeds.info(e.biome, e.slot, e.mutation) then
			warn(("[Profile] сад: биом %s слот %s пропал из реестра, запись снята")
				:format(tostring(e.biome), tostring(e.slot)))
			table.remove(data.garden, i)
		end
	end
	for i = #data.items, 1, -1 do
		local it = data.items[i]
		if not Seeds.info(it.biome, it.slot, it.mutation) then table.remove(data.items, i) end
	end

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
	local hotbarUsed = 0
	for _, s in ipairs(data.items) do
		local info = Seeds.info(s.biome, s.slot, s.mutation)
		if info then
			if not s.stored then hotbarUsed += 1 end
			table.insert(s.kind == "plant" and store or bag, {
				uid = s.uid, kind = s.kind, biome = s.biome, slot = s.slot, mutation = s.mutation,
				stored = s.stored ~= false, size = s.size or 1,
				label = info.label, rarity = info.rarity, sell = info.sell,
				-- Доход нужен карточке на рынке: там рядом с ценой стоит
				-- строка «$X/s», и без него она показывала честный ноль.
				income = info.income,
			})
		end
	end
	local garden = {}
	local income = 0
	local now = os.time()
	for i, e in ipairs(data.garden) do
		local info = Seeds.info(e.biome, e.slot, e.mutation)
		if info then
			local age = now - e.planted
			table.insert(garden, {
				id = e.id, biome = e.biome, slot = e.slot, mutation = e.mutation,
				label = info.label, rarity = info.rarity,
				grow = info.grow, age = age,
				ready = age >= info.grow,
				income = info.income, sell = info.sell,
			})
			if age >= info.grow then income += info.income end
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
		-- Две кучи считаются раздельно: bagSize — потолок для КАЖДОЙ, а не общий.
		bagUsed = #bag,
		storeUsed = #store,
		hotbarUsed = hotbarUsed,
		hotbarMax = HOTBAR,
		slots = data.slots,
		speedTier = data.speedTier,
		speedPoints = math.floor(data.speedPoints or 0),
		walkSpeed = Shops.walkSpeed(data.speedPoints, Shops.tierMult(data.speedTier)),
		bike = data.bike,
		trail = data.trail,
		backpack = bag,
		storage = store,
		storageWorth = worth,
		garden = garden,
		income = income,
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
	live[player.UserId] = data
	return data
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
