--!nonstrict
-- Слепок профиля на клиенте. Один на весь интерфейс: панели не спрашивают
-- сервер сами и не хранят свои копии, а подписываются сюда.
--
-- Интерфейс не считает ничего сам. Единственное исключение — остаток времени
-- до созревания: сервер шлёт возраст посадки, а секунды между посылками
-- клиент дотикивает локально, иначе таймеры дёргались бы раз в секунду.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)

local State = {}

local snapshot = {
	money = 0, bagSize = 5, bagUsed = 0, slots = 3, speedTier = 0,
	storeSize = 5, storeUsed = 0, known = {},
	backpack = {}, garden = {},
}
local stampedAt = os.clock()

local signal = Instance.new("BindableEvent")
State.changed = signal.Event

-- Деньги капают каждую секунду и приходят одним числом. Перестраивать по
-- ним все панели незачем, поэтому у них свой сигнал: на него подписан только
-- счётчик в углу.
local moneySignal = Instance.new("BindableEvent")
State.moneyChanged = moneySignal.Event

function State.get()
	return snapshot
end

-- Политика Roblox для этого игрока (Robux.luau): пока сервер не ответил,
-- случайное считается запрещённым — карточка LUCKY SEED серая.
State.policy = { paidRandomRestricted = true }
local policySignal = Instance.new("BindableEvent")
State.policyChanged = policySignal.Event

-- Возраст посадки на момент отрисовки: то, что прислал сервер, плюс время,
-- прошедшее с получения.
function State.age(entry): number
	return (entry.age or 0) + (os.clock() - stampedAt)
end

function State.start()
	Net.event("ProfileChanged").OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then return end
		snapshot = data
		stampedAt = os.clock()
		signal:Fire(snapshot)
		moneySignal:Fire(snapshot.money)
	end)
	Net.event("MoneyChanged").OnClientEvent:Connect(function(money)
		if type(money) ~= "number" then return end
		snapshot.money = money
		moneySignal:Fire(money)
	end)
	task.spawn(function()
		local ok, res = pcall(function() return Net.fn("GetPolicy"):InvokeServer() end)
		if ok and type(res) == "table" then
			State.policy = res
			policySignal:Fire(res)
		else
			warn("[State] GetPolicy: " .. tostring(res))
		end
	end)
end

return State
