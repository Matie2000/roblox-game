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

local Profile = {}

local STORE_NAME = "Profiles_v1"
local AUTOSAVE = 60

local store: DataStore? = nil
local storeOk = true
local warned = false

local live: { [number]: any } = {}
local nextEntryId = 1

local function defaults()
	return {
		money = 0,
		bagSize = 50,
		slots = 3,
		speedTier = 0,      -- ступень за Robux, множитель
		speedLevel = 0,     -- уровни, накрученные на велосипеде и в лавке
		speedProgress = 0,  -- дробный остаток до следующего уровня
		bike = 0,           -- какой велосипед куплен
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
	for key, value in pairs(base) do
		if data[key] == nil then data[key] = value end
	end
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
	for _, item in ipairs(data.items) do
		item.kind = item.kind or "seed"
		item.uid = item.uid or nextEntryId
		nextEntryId = math.max(nextEntryId, item.uid + 1)
	end
	for _, entry in ipairs(data.garden) do
		entry.id = entry.id or nextEntryId
		nextEntryId = math.max(nextEntryId, entry.id + 1)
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
	local bag, store = {}, {}
	for _, s in ipairs(data.items) do
		local info = Seeds.info(s.biome, s.slot, s.mutation)
		if info then
			table.insert(s.kind == "plant" and store or bag, {
				uid = s.uid, kind = s.kind, biome = s.biome, slot = s.slot, mutation = s.mutation,
				label = info.label, rarity = info.rarity, sell = info.sell,
			})
		end
	end
	local garden = {}
	local now = os.time()
	for i, e in ipairs(data.garden) do
		local info = Seeds.info(e.biome, e.slot, e.mutation)
		if info then
			local age = now - e.planted
			garden[i] = {
				id = e.id, biome = e.biome, slot = e.slot, mutation = e.mutation,
				label = info.label, rarity = info.rarity,
				grow = info.grow, age = age,
				ready = age >= info.grow,
				income = info.income, sell = info.sell,
			}
		end
	end
	local worth = 0
	for _, s in ipairs(store) do worth += s.sell end
	return {
		money = math.floor(data.money),
		bagSize = data.bagSize,
		bagUsed = #data.items,
		slots = data.slots,
		speedTier = data.speedTier,
		speedLevel = data.speedLevel,
		speedProgress = data.speedProgress or 0,
		bike = data.bike,
		backpack = bag,
		storage = store,
		storageWorth = worth,
		garden = garden,
	}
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

function Profile.load(player: Player)
	local data = defaults()
	local s = openStore()
	if s then
		local ok, res = pcall(function() return s:GetAsync(key(player)) end)
		if ok then
			data = heal(res)
		else
			complain(res)
		end
	end
	live[player.UserId] = data
	return data
end

function Profile.save(player: Player)
	local data = live[player.UserId]
	if not data then return end
	local s = openStore()
	if not s then return end
	local ok, err = pcall(function()
		s:SetAsync(key(player), data)
	end)
	if not ok then complain(err) end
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
	Profile.save(player)
	live[player.UserId] = nil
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
