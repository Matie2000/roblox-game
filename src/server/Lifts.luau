--!nonstrict
-- СНАРЯДЫ ВМЕСТО ВЕЛОСИПЕДОВ (26 сентября 2026; владелец: «вместо
-- велосипедов — снаряды: игрок приседает с ними и получает за счёт этого
-- скорость; приседать можно на территории с огородами, но не на своём
-- огороде и не на территории с семечками; снаряды покупаются там, где
-- раньше продавались велосипеды»).
--
-- Снаряд — вещь в слотах (Tool с Gear = "lift", выдаёт Gear.give вместе
-- с битой; деталей в нём нет, модель рисует клиент). Сервер раз в такт
-- смотрит на каждого игрока:
--   * снаряд в руках (Tool — ребёнок персонажа),
--   * персонаж на БАЗЕ (Z до порога коридора) и НЕ в своём огороде
--     (коробка огорода — та же, что у кражи, Defense.inside),
--   * стоит на земле и не идёт (MoveDirection ~ 0), не сидит, не оглушён
--     и ничего не несёт.
-- Тогда он «приседает»: атрибут `Lifting` на персонаже (клиенты рисуют
-- присед и снаряд на плечах, `src/client/Lifting.luau`), `TrainGain` —
-- очков в секунду (тот же атрибут, что был у велосипеда: его читают
-- счётчик HUD и «+N / s» над головой, Held), и очки капают по
-- `Shops.trainGain` — ставка снаряда × трейл, глубже океана ÷1.6,
-- событие POWER HOUR ×3.
-- Снаряд в руках, но место не то — раз в несколько секунд тост с тем,
-- куда встать. Пока снаряд в руках, ходить нельзя (Carry.speed → 0,
-- прыжок тоже 0): взял — стоишь и приседаешь, снял — идёшь дальше. `LiftHeld` на персонаже — какой снаряд в руках (клиенты
-- рисуют его на плечах и на ходу).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local ShopList = require(ReplicatedStorage.Shared.Shops)
local Profile = require(script.Parent.Profile)
local Plots = require(script.Parent.Plots)
local Defense = require(script.Parent.Defense)
local Carry = require(script.Parent.Carry)

local Lifts = {}

local TICK = 0.5
local PUSH_EVERY = 4        -- слепок профиля, пока приседаешь (клиент дотикивает между ними)
local HINT_EVERY = 6        -- тост «здесь нельзя» не чаще
local STILL = 0.15          -- MoveDirection короче — стоит

local lifting: { [number]: boolean } = {}
local pushedAt: { [number]: number } = {}
local hintAt: { [number]: number } = {}

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

local function mark(character: Model, id: number?, gain: number?, level: number?)
	character:SetAttribute("Lifting", id)
	character:SetAttribute("TrainGain", gain)
	character:SetAttribute("TrainLevel", level)
end

-- Снаряд в руках: Tool с Gear = "lift" — ребёнок персонажа
function Lifts.held(character: Model?): Tool?
	if not character then return nil end
	for _, t in ipairs(character:GetChildren()) do
		if t:IsA("Tool") and t:GetAttribute("Gear") == "lift" then return t end
	end
	return nil
end

-- Где можно приседать: на базе, но не в своём огороде. Возвращает
-- причину отказа — её же показывает тост.
function Lifts.placeOk(player: Player, at: Vector3): (boolean, string?)
	if at.Z >= Config.threshold then
		return false, "No squats in the seed zones — put the lift away to walk, then squat on the base"
	end
	local own = Plots.of(player)
	if own and Defense.inside(own, at) then
		return false, "No squats in your garden — put the lift away, step outside, then take it out"
	end
	return true, nil
end

local function tick(dt: number)
	for _, player in ipairs(Players:GetPlayers()) do
		local data = Profile.get(player)
		local ch = player.Character
		local hum = ch and ch:FindFirstChildWhichIsA("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local tool = Lifts.held(ch)
		if ch then
			ch:SetAttribute("LiftHeld", tool and (data and data.lift or 0) or nil)
		end
		local ok = false
		if data and ch and hum and root and tool and hum.Health > 0 then
			local placeOk, why = Lifts.placeOk(player, root.Position)
			local v = root.AssemblyLinearVelocity
			local still = hum.MoveDirection.Magnitude < STILL
				and Vector2.new(v.X, v.Z).Magnitude < 3
				and hum.FloorMaterial ~= Enum.Material.Air
				and not hum.Sit
				and not Carry.incapacitated(ch)
				and not Carry.holding(player)
			ok = placeOk and still
			if not placeOk and why then
				local t = os.clock()
				if t - (hintAt[player.UserId] or 0) >= HINT_EVERY then
					hintAt[player.UserId] = t
					notify(player, why, "bad")
				end
			end
		end

		if not ok then
			if lifting[player.UserId] then
				lifting[player.UserId] = nil
				if ch then mark(ch, nil, nil, nil) end
				-- встал — слепок и скорость сразу, иначе счётчик откатится
				-- к последнему присланному числу (то же правило, что у велосипеда)
				Carry.refresh(player)
				Profile.push(player)
				pushedAt[player.UserId] = nil
			end
		else
			local gain = ShopList.trainGain(data)
			local was = ShopList.walkSpeed(data.speedPoints, ShopList.tierMult(data.speedTier))
			if not lifting[player.UserId] then
				lifting[player.UserId] = true
				mark(ch, data.lift or 0, gain, math.floor(data.speedPoints or 0))
			end
			if gain > 0 then
				data.speedPoints = (data.speedPoints or 0) + gain * dt
				local now = ShopList.walkSpeed(data.speedPoints, ShopList.tierMult(data.speedTier))
				if now - was > 0.05 then
					Carry.refresh(player)
				end
				local t = os.clock()
				if t - (pushedAt[player.UserId] or 0) >= PUSH_EVERY then
					pushedAt[player.UserId] = t
					mark(ch, data.lift or 0, gain, math.floor(data.speedPoints))
					Profile.push(player)
				end
			end
		end
	end
end

function Lifts.start()
	-- Шаблоны снарядов нужны клиенту: снаряд на плечах, картинки в лавке,
	-- миниатюра в слоте. Копия в ReplicatedStorage, как у гира.
	local store = ServerStorage:FindFirstChild("LiftMeshes")
	if store and not ReplicatedStorage:FindFirstChild("LiftMeshes") then
		store:Clone().Parent = ReplicatedStorage
	elseif not store then
		warn("[Lifts] нет ServerStorage.LiftMeshes — снаряды без моделей (выпечь tools/build-gym-styles.lua T.bake())")
	end
	-- взял снаряд — встал как вкопанный, снял — снова ходишь: скорость
	-- считает Carry.speed (0, пока снаряд в руках), здесь только повод
	-- пересчитать её в тот же кадр, а не на следующем такте
	local function watch(player: Player, character: Model)
		local function changed(child: Instance)
			if child:IsA("Tool") and child:GetAttribute("Gear") == "lift" then
				task.defer(Carry.refresh, player)
			end
		end
		character.ChildAdded:Connect(changed)
		character.ChildRemoved:Connect(changed)
	end
	local function hook(player: Player)
		if player.Character then watch(player, player.Character) end
		player.CharacterAdded:Connect(function(c) watch(player, c) end)
	end
	for _, p in ipairs(Players:GetPlayers()) do hook(p) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(player)
		lifting[player.UserId] = nil
		pushedAt[player.UserId] = nil
		hintAt[player.UserId] = nil
	end)
	task.spawn(function()
		while true do
			local dt = task.wait(TICK)
			local ok, err = pcall(tick, dt)
			if not ok then warn("[Lifts] " .. tostring(err)) end
		end
	end)
end

return Lifts
