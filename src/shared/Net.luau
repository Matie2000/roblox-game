--!strict
-- Every remote in one place. The server builds them, the client waits for
-- them. Nothing anywhere else calls Instance.new on a RemoteEvent, so the
-- full network surface of the game is this list.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EVENTS = {
	"ProfileChanged",   -- server -> client: money, speed tier, slots
	"MoneyChanged",     -- server -> client: только деньги, раз в секунду
	"GardenChanged",    -- server -> client: what is growing and what is mature
	"CarryChanged",     -- server -> client: the seed in your hands, or nil
	"DigProgress",      -- server -> client: 0..1 while digging
	"Notify",           -- server -> client: one line of feedback
	"Sound",            -- server -> client: имя плоского звука из Audio.ids
	"Knock",            -- server -> client: толчок своему персонажу, Vector3 скорости
	"Frozen",           -- server -> client: тебя заморозили на N секунд (для картинки)
	"Banner",           -- server -> ALL clients: объявление сверху экрана (text, seconds, tone)
}

local FUNCTIONS = {
	"BeginDig",         -- client -> server: I want to dig this spot
	"CancelDig",
	"PlantSeed",        -- client -> server: посадить: без аргумента то, что в руках,
	                    -- с uid — предмет прямо из панели
	"CollectPlant",     -- client -> server: take a mature plant to storage
	"EquipBest",        -- client -> server: лучшее со склада — на грядку, без аргументов
	"ClaimIndex",       -- client -> server: забрать награду за индекс локации (номер локации)
	"EquipItem",        -- client -> server: из панели в нижние слоты
	"StowItem",         -- client -> server: из слотов обратно в панель
	"ShopBuy",          -- client -> server: купить у прилавка, возле которого стою
	"SellItems",        -- client -> server: продать выбранное, списком номеров
	"ClaimDaily",       -- client -> server: забрать ежедневную награду, без аргументов
	"RedeemCode",       -- client -> server: строка кода, ответ (ok, причина)
	"SetOption",        -- client -> server: одна настройка, имя из белого списка
	"GearUse",          -- client -> server: применить вещь по имени; цель и место сервер берёт сам
	"StowGear",         -- client -> server: (id, on) — убрать вещь гира в рюкзак / вернуть в слоты
	"Teleport",         -- client -> server: к площади с киосками; отказ с ношей в руках
	"GetPolicy",        -- client -> server: политика Roblox для ЭТОГО игрока
	                    -- ({ paidRandomRestricted }); ждёт ответа PolicyService.
	                    -- Не атрибут на Player: тот виден всем клиентам, а флаг
	                    -- коррелирует с возрастом и страной
}

local Net = {}
local folder: Folder

local function build(): Folder
	local f = Instance.new("Folder")
	f.Name = "Net"
	for _, name in ipairs(EVENTS) do
		local e = Instance.new("RemoteEvent")
		e.Name = name
		e.Parent = f
	end
	for _, name in ipairs(FUNCTIONS) do
		local e = Instance.new("RemoteFunction")
		e.Name = name
		e.Parent = f
	end
	f.Parent = ReplicatedStorage
	return f
end

function Net.init(): Folder
	if not folder then
		folder = (ReplicatedStorage:FindFirstChild("Net") :: Folder?) or build()
	end
	return folder
end

function Net.event(name: string): RemoteEvent
	local f = RunService:IsServer() and Net.init() or ReplicatedStorage:WaitForChild("Net", 30)
	return f:WaitForChild(name, 20) :: RemoteEvent
end

function Net.fn(name: string): RemoteFunction
	local f = RunService:IsServer() and Net.init() or ReplicatedStorage:WaitForChild("Net", 30)
	return f:WaitForChild(name, 20) :: RemoteFunction
end

return Net
