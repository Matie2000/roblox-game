--!nonstrict
-- Перенос семечка из коридора домой. Самая рискованная часть цикла.
--
-- Выкопанное ложится в руки, а не в инвентарь: пока ты его несёшь, оно
-- прорастает. Не успел — прорастает прямо в руках, тебя оплетает, пять секунд
-- ты не можешь шевельнуться, и на этом забег кончается. Времени тем меньше,
-- чем глубже биом.
--
-- Порог базы — точка спасения. Пересёк — семечко само уходит в инвентарь.
--
-- ЗДЕСЬ НЕТ НИ ОДНОЙ ДЕТАЛИ. Сервер держит только состояние и выставляет
-- атрибуты на персонаже; всё, что видно в руках, рисует клиент. Так было не
-- всегда: сервер строил модель, приваривал её к торсу и каждые 0.2 секунды
-- переписывал CFrame ростка. Запись CFrame детали, входящей в физическую
-- сборку персонажа, тянет за собой всю сборку, а сервер пишет её от своей,
-- отставшей на пинг, позиции — игрока раз за разом отбрасывало назад,
-- к месту подбора. Правило простое: сервер не трогает физику персонажа.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Shops = require(ReplicatedStorage.Shared.Shops)
local Profile = require(script.Parent.Profile)
local Items = require(script.Parent.Items)

local Carry = {}

local TICK = 0.25
local BASE_SPEED = 16
local TIERS = { 2, 4, 8, 16, 32 }
local PER_LEVEL = Shops.speedPerLevel
local ROOTED_SECONDS = 5

-- userId -> { biome, slot, mutation, size, sproutAt, life }
local carried: { [number]: any } = {}
-- кто умер именно от корней: чтобы после возрождения сказать, что случилось
local rootedDeath: { [number]: boolean } = {}

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

----------------------------------------------------------------
-- Сколько времени есть на дорогу
----------------------------------------------------------------
-- Дорога меряется от ДАЛЬНЕГО края локации, а не от её середины: лунка может
-- лечь где угодно, и считать надо худший случай. Кто копал у входа, получает
-- фору бесплатно. Запас поверх дороги тает с глубиной.
function Carry.sproutSeconds(biome: number): number
	local zone = Config.zoneById(biome)
	local far = zone and zone.z1 or 710
	local run = math.max(0, far - Config.threshold) / BASE_SPEED
	local margin = math.max(Config.carryMarginMin,
		Config.carryMargin - (biome - 1) * Config.carryMarginDrop)
	return run + margin
end

----------------------------------------------------------------
-- Состояние на персонаже
----------------------------------------------------------------
-- Клиент рисует ношу по этим атрибутам. Время конца — по общим серверным
-- часам, чтобы каждый клиент дотикивал сам и без единого сообщения.
local function mark(character: Model?, slot)
	if not character then return end
	character:SetAttribute("CarryBiome", slot and slot.biome or nil)
	character:SetAttribute("CarrySlot", slot and slot.slot or nil)
	character:SetAttribute("CarryMutation", slot and slot.mutation or nil)
	character:SetAttribute("CarrySproutAt", slot and slot.sproutAt or nil)
	character:SetAttribute("CarryLife", slot and slot.life or nil)
	if not slot then
		character:SetAttribute("Rooted", nil)
		character:SetAttribute("RootedUntil", nil)
	end
end

function Carry.holding(player: Player)
	return carried[player.UserId]
end

function Carry.pickUp(player: Player, seed): (boolean, string)
	if carried[player.UserId] then return false, "Your hands are full" end
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	if #data.items >= data.bagSize then return false, "Backpack full" end

	local life = Carry.sproutSeconds(seed.biome)
	local slot = {
		biome = seed.biome, slot = seed.slot, mutation = seed.mutation, size = seed.size,
		life = life, sproutAt = workspace:GetServerTimeNow() + life,
	}
	carried[player.UserId] = slot
	mark(player.Character, slot)
	Carry.refresh(player)
	return true, ("Carry it home — %ds"):format(math.floor(life))
end

function Carry.drop(player: Player)
	if not carried[player.UserId] then return end
	carried[player.UserId] = nil
	mark(player.Character, nil)
	Carry.refresh(player)
end

-- Порог: коридор начинается на Config.threshold, всё что ближе — уже база.
local function crossed(player: Player): boolean
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and hrp.Position.Z < Config.threshold - 4
end

local function stow(player: Player, slot)
	local info = Seeds.info(slot.biome, slot.slot, slot.mutation)
	carried[player.UserId] = nil
	mark(player.Character, nil)
	local ok = Items.add(player, {
		kind = "seed", biome = slot.biome, slot = slot.slot, mutation = slot.mutation,
	})
	Carry.refresh(player)
	notify(player, ok
		and ("%s is safe — check your backpack"):format(info and info.label or "Seed")
		or "Backpack full — the seed was lost", ok and "good" or "bad")
end

----------------------------------------------------------------
-- Проросло в руках
----------------------------------------------------------------
-- Пять секунд игрок стоит корнями в земле и ничего не может, потом умирает
-- и возрождается дома. Морозим скоростью и прыжком, а не PlatformStand:
-- тот роняет персонажа в тряпичную куклу и выглядит поломкой, а не сюжетом.
local function sprouted(player: Player, slot)
	local info = Seeds.info(slot.biome, slot.slot, slot.mutation)
	carried[player.UserId] = nil

	local character = player.Character
	local hum = character and character:FindFirstChildWhichIsA("Humanoid")
	if not character or not hum or hum.Health <= 0 then
		mark(character, nil)
		return
	end

	-- Атрибуты ноши НЕ гасим: по ним клиент подменит семечко взрослым
	-- растением и вырастит его из-под ног. Всё снимет смерть — иначе пять
	-- секунд игрок стоит без единого объяснения, почему не идёт.
	character:SetAttribute("Rooted", true)
	character:SetAttribute("RootedUntil", workspace:GetServerTimeNow() + ROOTED_SECONDS)
	rootedDeath[player.UserId] = true

	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.AutoRotate = false
	hum.Sit = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	notify(player, ("%s took root in your hands"):format(info and info.label or "The seed"), "bad")

	-- Rooted снимает смерть, а не этот таймер: между снятием атрибута и
	-- Health = 0 проходит кадр, и в него успевает Carry.refresh из лавки,
	-- сада или велосипеда — игрок получил бы скорость назад и шагнул.
	task.delay(ROOTED_SECONDS, function()
		if player.Character ~= character then return end
		if hum.Health > 0 then hum.Health = 0 end
	end)
end

----------------------------------------------------------------
-- Скорость
----------------------------------------------------------------
-- Тормозит только то, что в руках: сложенное в инвентарь уже не мешает бежать.
-- Риск должен быть в дороге домой, а не в накоплениях.
function Carry.speed(data, player: Player?): number
	local mult = data.speedTier > 0 and TIERS[math.min(data.speedTier, #TIERS)] or 1
	mult *= 1 + (data.speedLevel or 0) * PER_LEVEL
	local drag = 0
	if player and carried[player.UserId] then
		drag = math.min(0.35, (carried[player.UserId].size or 1) * 0.05)
	end
	return BASE_SPEED * mult * (1 - drag)
end

function Carry.refresh(player: Player)
	local data = Profile.get(player)
	local character = player.Character
	if not data or not character then return end
	if character:GetAttribute("Rooted") then return end
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	if hum then hum.WalkSpeed = Carry.speed(data, player) end
end

----------------------------------------------------------------
local function tick()
	for _, player in ipairs(Players:GetPlayers()) do
		local slot = carried[player.UserId]
		if slot then
			local character = player.Character
			local hum = character and character:FindFirstChildWhichIsA("Humanoid")
			if not character or not hum or hum.Health <= 0 then
				carried[player.UserId] = nil
				mark(character, nil)
			elseif crossed(player) then
				stow(player, slot)
			elseif workspace:GetServerTimeNow() >= slot.sproutAt then
				sprouted(player, slot)
			end
		end
	end
end

function Carry.start()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(character)
			-- Умер с семечком в руках — семечко потеряно. Это и есть цена риска.
			local had = carried[player.UserId] ~= nil
			carried[player.UserId] = nil
			mark(character, nil)
			-- Скорость правим сразу, а не после паузы: иначе игрок успевает
			-- сделать шаг на той, что пришла из настроек места.
			Carry.refresh(player)

			-- Труп не должен держать растение и корни: гасим по смерти, а не
			-- по таймеру, чтобы между снятием и смертью не осталось кадра.
			local hum = character:WaitForChild("Humanoid", 10) :: Humanoid?
			if hum then
				hum.Died:Connect(function()
					carried[player.UserId] = nil
					mark(character, nil)
				end)
			end

			task.wait(0.5)
			Carry.refresh(player)
			if rootedDeath[player.UserId] then
				rootedDeath[player.UserId] = nil
				notify(player, "It rooted you where you stood. You woke up at your gate.", "bad")
			elseif had then
				notify(player, "You dropped the seed", "bad")
			end
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(player)
		carried[player.UserId] = nil
		rootedDeath[player.UserId] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(TICK)
			local ok, err = pcall(tick)
			if not ok then warn("[Carry] " .. tostring(err)) end
		end
	end)
end

return Carry
