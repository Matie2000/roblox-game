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
	backpack = {}, garden = {},
}
local stampedAt = os.clock()

local signal = Instance.new("BindableEvent")
State.changed = signal.Event

function State.get()
	return snapshot
end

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
	end)
end

return State
