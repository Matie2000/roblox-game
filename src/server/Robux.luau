--!nonstrict
-- ТОВАРЫ ЗА ROBUX: выдача. Прайс-лист и ID товаров — в Shops.robux
-- (общий модуль: клиент рисует витрину из него же). Владелец (сентябрь
-- 2026): бусты 2x денег / 2x тренировки / 2x роста, «вырастить всё»,
-- счастливое семечко, место в саду, пять пачек очков скорости и пять
-- пачек денег.
--
-- КАК ЭТО РАБОТАЕТ. Клиент зовёт MarketplaceService:PromptProductPurchase
-- с ProductId из Shops.robux.products; Roblox проводит оплату и зовёт
-- ProcessReceipt здесь. Выдача идёт по receipt.ProductId → товар → grant.
-- Пока профиль не загружен, отвечаем NotProcessedYet: Roblox повторит
-- квитанцию позже, и покупка не пропадёт. PurchaseId запоминается на
-- сессию, чтобы повтор той же квитанции не выдал товар дважды.
--
-- ID ТОВАРОВ ПОКА НУЛИ: заводятся владельцем в Creator Dashboard
-- (Monetization → Developer Products), вписываются в Shops.robux.products.
-- До этого витрина отвечает «Not on sale yet». В Studio выдачу можно
-- проверить командой Debug `robux <id>` — та же grant, без оплаты.
--
-- БУСТЫ — отметки времени в профиле, data.boosts[id] = когда кончится
-- (unix). Читают их Garden (доход ×2, рост ×2), Bikes и Carry (очки ×2)
-- через Shops.boostMult — общий модуль, тот же на клиенте для таймера
-- в витрине.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Shops = require(ReplicatedStorage.Shared.Shops)
local Profile = require(script.Parent.Profile)
local Items = require(script.Parent.Items)
local Carry = require(script.Parent.Carry)

local Robux = {}

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "good")
end

-- ПЛАТНЫЕ СЛУЧАЙНЫЕ ПРЕДМЕТЫ (вопросник Creator Hub, 15 сентября 2026).
-- LUCKY SEED — единственный товар, содержимое которого случайно (порода,
-- размер норы, мутация), то есть по правилам Roblox это «paid random item».
-- Игрокам, у которых PolicyService отдаёт ArePaidRandomItemsRestricted
-- (возраст или страна), такое продавать нельзя. Политика спрашивается
-- при входе (три попытки с паузой; не ответила — считаем ЗАПРЕЩЕНО:
-- потерять одну витрину дешевле, чем нарушить); клиент забирает ответ
-- ремоутом GetPolicy (ждёт, пока он есть) — по нему гасит карточку и не
-- открывает окно оплаты. Не атрибут на Player: тот виден ВСЕМ клиентам,
-- а флаг коррелирует с возрастом и страной игрока. Квитанция на lucky
-- у запрещённого всё же может прийти (подделанный клиент): тогда выдаётся
-- ДЕТЕРМИНИРОВАННОЕ семечко — легендарка (слот 8) самой глубокой локации,
-- колоссальная, без мутации. Robux не пропадают, случайного предмета нет.
-- Пока политика не ответила, квитанция на случайное ждёт (NotProcessedYet):
-- иначе честный покупатель, чью квитанцию Roblox повторил на входе,
-- получил бы не тот бросок, за который платил.
local restricted: { [Player]: boolean } = {}

local function askPolicy(player: Player)
	local value = true
	for attempt = 1, 3 do
		local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		if ok and type(info) == "table" then
			value = info.ArePaidRandomItemsRestricted == true
			break
		end
		warn(("[Robux] PolicyService (%d/3): %s"):format(attempt, tostring(info)))
		if attempt < 3 then task.wait(attempt * 2) end
	end
	if not player.Parent then return end
	restricted[player] = value
end

-- Можно ли этому игроку продавать случайное. Пока политика не ответила — нельзя.
function Robux.randomRestricted(player: Player): boolean
	local v = restricted[player]
	if v == nil then return true end
	return v
end

local GRANT = {}

local function boost(player: Player, data, item)
	data.boosts = data.boosts or {}
	-- Навсегда: одна отметка Shops.FOREVER, повторная покупка ничего не ломает
	-- (витрина гасит кнопку в OWNED, но квитанция может прийти и дважды).
	if item.forever then
		data.boosts[item.id] = Shops.FOREVER
		notify(player, ("%s — forever"):format(item.name))
		return
	end
	local now = os.time()
	local was = data.boosts[item.id]
	if was == Shops.FOREVER then return end
	local from = math.max(now, was or 0)
	data.boosts[item.id] = from + item.minutes * 60
	notify(player, ("%s for %d minutes"):format(item.name, item.minutes))
end
GRANT.money2x, GRANT.grow2x = boost, boost

function GRANT.growall(player: Player, data)
	local now = os.time()
	local n = 0
	for _, e in ipairs(data.garden or {}) do
		local info = Seeds.info(e.biome, e.slot, e.mutation, e.size)
		if info and now - e.planted < info.grow then
			e.planted = now - info.grow
			-- отметка оплаты — на сейчас: иначе первый такт выплатит доход
			-- за всё «пропущенное» время роста
			e.paidUntil = now
			n += 1
		end
	end
	notify(player, n > 0 and ("%d plants grown"):format(n) or "Nothing was growing")
end

-- ЛЕГЕНДАРКА ГАРАНТИРОВАНА, размер норы — крупная или колоссальная
-- поровну (владелец, сентябрь 2026: «100 % легендарное семечко, но
-- большое или колоссальное — шанс 50 на 50»). Слот — как у события
-- раскладки (Seeds.rollTop: секрет по secretShare, иначе слот 8),
-- потому что крупная нора сама по себе отдаёт только Epic.
function GRANT.lucky(player: Player, data)
	local biome = math.clamp(data.deepest or 1, 1, 8)
	local seed
	if Robux.randomRestricted(player) then
		-- политика: ни одного броска — легендарка, колоссальная, без мутации
		seed = { biome = biome, slot = 8, mutation = "none", size = 5 }
	else
		local rng = Random.new()
		seed = { biome = biome, slot = Seeds.rollTop(biome, rng), mutation = Seeds.rollMutation(rng), size = rng:NextInteger(4, 5) }
	end
	local ok = Items.add(player, { kind = "seed", biome = seed.biome, slot = seed.slot, mutation = seed.mutation, size = seed.size, stored = true })
	if not ok then
		-- рюкзак полон: деньгами за неполученное — честнее, чем ничем;
		-- по размеру норы, как продал бы SELL (без него платило за крошечную)
		data.money = (data.money or 0) + Seeds.sellValue(seed.biome, seed.slot, seed.mutation, seed.size)
		notify(player, "Backpack full — the seed was sold for you", "bad")
		return
	end
	notify(player, seed.slot >= 9 and "A SECRET seed is in your backpack!" or "A Legendary seed is in your backpack")
end

function GRANT.slot(player: Player, data)
	if (data.slots or 3) >= Shops.robux.slotCap then
		notify(player, ("Garden is maxed — %d spots"):format(Shops.robux.slotCap), "bad")
		return
	end
	data.slots = (data.slots or 3) + 1
	notify(player, ("Garden: %d spots"):format(data.slots))
end

local function points(player: Player, data, item)
	data.speedPoints = (data.speedPoints or 0) + item.points
	Carry.refresh(player)
	notify(player, ("+%s SPEED"):format(Seeds.count(item.points)))
end
local function cash(player: Player, data, item)
	-- купленные деньги в `earned` не идут — доска считает заработанное
	data.money = (data.money or 0) + item.cash
	notify(player, ("+$%s"):format(Seeds.cash(item.cash)))
end
for _, it in ipairs(Shops.robux.speed) do GRANT[it.id] = points end
for _, it in ipairs(Shops.robux.money) do GRANT[it.id] = cash end
-- Ступень скорости: строго следующая. Квитанция на уже купленную или
-- перескакивающую ступень — ничего не выдаёт (UI продаёт только следующую;
-- такое приходит лишь с подделанного промпта или повторной квитанции).
local function tier(player: Player, data, item)
	local have = data.speedTier or 0
	if item.tier ~= have + 1 then
		notify(player, item.tier <= have and "You already have this speed step" or "Buy the previous speed step first", "bad")
		return
	end
	data.speedTier = item.tier
	Carry.refresh(player)
	notify(player, ("Speed x%d — permanent"):format(item.mult))
end
for _, it in ipairs(Shops.robux.tiers) do GRANT[it.id] = tier end

-- Выдать товар по id. Возвращает true, если выдан.
function Robux.grant(player: Player, id: string): boolean
	local item = Shops.robuxItem(id)
	local data = Profile.get(player)
	local fn = item and GRANT[item.id]
	if not (item and data and fn) then return false end
	fn(player, data, item)
	Profile.push(player)
	Net.event("Sound"):FireClient(player, "buy")
	return true
end

local handled: { [string]: boolean } = {}

function Robux.start()
	Players.PlayerAdded:Connect(function(p) task.spawn(askPolicy, p) end)
	for _, p in ipairs(Players:GetPlayers()) do task.spawn(askPolicy, p) end
	Players.PlayerRemoving:Connect(function(p) restricted[p] = nil end)
	-- Клиент ждёт ответа политики здесь (до десяти секунд — три попытки
	-- askPolicy укладываются в семь), а не читает его с Player.
	Net.fn("GetPolicy").OnServerInvoke = function(player: Player)
		for _ = 1, 100 do
			if restricted[player] ~= nil or not player.Parent then break end
			task.wait(0.1)
		end
		return { paidRandomRestricted = Robux.randomRestricted(player) }
	end
	MarketplaceService.ProcessReceipt = function(receipt)
		if handled[receipt.PurchaseId] then return Enum.ProductPurchaseDecision.PurchaseGranted end
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		if not player or not Profile.get(player) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local item = Shops.robuxByProduct(receipt.ProductId)
		if not item then
			warn(("[Robux] неизвестный ProductId %s"):format(tostring(receipt.ProductId)))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		-- случайный товар до ответа политики не выдаётся — Roblox повторит
		if item.random and restricted[player] == nil then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local ok, err = pcall(Robux.grant, player, item.id)
		if not ok then
			warn("[Robux] " .. tostring(err))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		handled[receipt.PurchaseId] = true
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return Robux
