--!nonstrict
-- Отладочный вход для Studio. Живёт как BindableFunction в ServerStorage,
-- потому что консоль требует модуль своим экземпляром: у того экземпляра свой
-- live, и живой профиль оттуда не достать никак. _G тоже не годится — у
-- команды из консоли он свой.
--
-- В боевой сборке не поднимается: RunService:IsStudio() ложно на настоящем
-- сервере, и BindableFunction просто не появляется.
--
-- Как звать:
--   local d = game.ServerStorage.Debug
--   d:Invoke("money", 50000)          деньги первому игроку
--   d:Invoke("seed", 8, 8, 5)         биом, слот, сколько штук в рюкзак
--   d:Invoke("speed", 12)             уровень скорости
--   d:Invoke("bike", 3)               выдать велосипед
--   d:Invoke("grow")                  досрочно дорастить всё посаженное
--   d:Invoke("state")                 сводка

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Profile = require(script.Parent.Profile)
local Items = require(script.Parent.Items)
local Carry = require(script.Parent.Carry)
local Bikes = require(script.Parent.Bikes)

local Debug = {}

local function who(name: string?): Player?
	if name then
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Name:lower():find(name:lower(), 1, true) then return p end
		end
		return nil
	end
	return Players:GetPlayers()[1]
end

local COMMANDS = {}

function COMMANDS.money(player, amount)
	local data = Profile.get(player)
	data.money = tonumber(amount) or 0
	Profile.push(player)
	return ("деньги: %d"):format(data.money)
end

function COMMANDS.seed(player, biome, slot, count)
	local data = Profile.get(player)
	local rng = Random.new(os.clock() * 1e6)
	for _ = 1, tonumber(count) or 1 do
		Items.add(player, {
			kind = "seed",
			biome = tonumber(biome) or 1,
			slot = tonumber(slot) or 1,
			mutation = Seeds.rollMutation(rng),
			size = 1,
		})
	end
	Carry.refresh(player)
	return ("в инвентаре: %d/%d"):format(#data.items, data.bagSize)
end

function COMMANDS.plant(player, biome, slot, count)
	local data = Profile.get(player)
	local rng = Random.new(os.clock() * 1e6)
	for _ = 1, tonumber(count) or 1 do
		Items.add(player, {
			kind = "plant",
			biome = tonumber(biome) or 1,
			slot = tonumber(slot) or 1,
			mutation = Seeds.rollMutation(rng),
		})
	end
	return ("в инвентаре: %d/%d"):format(#data.items, data.bagSize)
end

-- Взять семечко в руки, минуя нору: без этого проверять перенос можно только
-- бегом до коридора, а семечко успевает прорасти между двумя командами.
function COMMANDS.carry(player, biome, slot)
	local Carry = require(script.Parent.Carry)
	local ok, msg = Carry.pickUp(player, {
		biome = tonumber(biome) or 1,
		slot = tonumber(slot) or 1,
		mutation = "none",
		size = 1,
	})
	return ("%s — %s"):format(tostring(ok), tostring(msg))
end

function COMMANDS.bag(player, size)
	local data = Profile.get(player)
	data.bagSize = tonumber(size) or 50
	Profile.push(player)
	return ("рюкзак: %d мест"):format(data.bagSize)
end

function COMMANDS.speed(player, level)
	local data = Profile.get(player)
	data.speedLevel = tonumber(level) or 0
	Profile.push(player)
	Carry.refresh(player)
	return ("уровень скорости %d, ходьба %.1f"):format(data.speedLevel, Carry.speed(data))
end

function COMMANDS.bike(player, id)
	local data = Profile.get(player)
	data.bike = tonumber(id) or 1
	Profile.push(player)
	Bikes.give(player)
	return ("велосипед %d выдан"):format(data.bike)
end

function COMMANDS.grow(player)
	local data = Profile.get(player)
	local n = 0
	for _, e in ipairs(data.garden) do
		e.planted = os.time() - 100000
		n += 1
	end
	Profile.push(player)
	return ("дорощено: %d"):format(n)
end

function COMMANDS.sell(player)
	require(script.Parent.Shops).sellAll(player)
	return COMMANDS.state(player)
end

function COMMANDS.buyspeed(player)
	require(script.Parent.Shops).buySpeed(player)
	return COMMANDS.state(player)
end

function COMMANDS.buybike(player)
	require(script.Parent.Shops).buyBike(player)
	return COMMANDS.state(player)
end

function COMMANDS.buybag(player)
	require(script.Parent.Shops).buyBag(player)
	return COMMANDS.state(player)
end

function COMMANDS.state(player)
	local data = Profile.get(player)
	local seeds, plants = 0, 0
	for _, it in ipairs(data.items) do
		if it.kind == "plant" then plants += 1 else seeds += 1 end
	end
	local held = require(script.Parent.Carry).holding(player)
	return ("деньги %d | инвентарь %d/%d (семечек %d, растений %d) | в руках %s | сад %d/%d | скорость Lv%d x%s | велосипед %d"):format(
		math.floor(data.money), #data.items, data.bagSize, seeds, plants,
		held and ("биом %d слот %d"):format(held.biome, held.slot) or "пусто",
		#data.garden, data.slots, data.speedLevel, tostring(data.speedTier), data.bike)
end

function Debug.start()
	if not RunService:IsStudio() then return end
	local old = ServerStorage:FindFirstChild("Debug")
	if old then old:Destroy() end
	local fn = Instance.new("BindableFunction")
	fn.Name = "Debug"
	fn.Parent = ServerStorage
	fn.OnInvoke = function(command, a, b, c)
		local player = who(typeof(a) == "string" and a or nil)
		if not player then return "игрока нет" end
		local handler = COMMANDS[command]
		if not handler then
			local names = {}
			for k in pairs(COMMANDS) do table.insert(names, k) end
			table.sort(names)
			return "команды: " .. table.concat(names, ", ")
		end
		if not Profile.get(player) then return "профиль ещё грузится" end
		local ok, res = pcall(handler, player, a, b, c)
		return ok and res or ("упало: " .. tostring(res))
	end
	print("[Debug] ServerStorage.Debug поднят")
end

return Debug
