--!nonstrict
-- Коды. Игрок вводит строку, сервер сверяет её со своей таблицей.
--
-- ТАБЛИЦА ЛЕЖИТ ЗДЕСЬ, И ЭТО НЕ ВКУСОВЩИНА. `src/server` уезжает
-- в `ServerScriptService.Server` и клиенту не реплицируется, а `Config`,
-- `Seeds` и `Shops` живут в `ReplicatedStorage.Shared` и читаются любым
-- эксплойтером целиком. Код, положенный в общие, перестаёт быть секретом
-- за секунду — до всякого анонса.
--
-- НОВЫЙ КОД ДОЕЗЖАЕТ ТОЛЬКО ДО НОВЫХ СЕРВЕРОВ. Уже поднятые доигрывают
-- со старой таблицей, пока не опустеют. Поэтому сроки годности ставятся
-- сутками, а не минутами: иначе следующий, кто добавит код, полчаса будет
-- искать, почему тот «не работает».

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Shops = require(ReplicatedStorage.Shared.Shops)
local Config = require(ReplicatedStorage.Shared.Config)
local Profile = require(script.Parent.Profile)
local Items = require(script.Parent.Items)
local Carry = require(script.Parent.Carry)

local rng = Random.new()

local Codes = {}

-- Ключ — канонический вид, каким его увидит нормализация: строчные буквы,
-- цифры, дефис и подчёркивание. label — как код показать игроку в ответе.
-- expires — отметка времени `os.time()`, ноль или nil означает «навсегда».
-- Четыре кода на выпуск (сентябрь 2026, владелец: «два на старт —
-- небольшой буст, два — чтобы влияли и на late game»). Имена — рабочие,
-- меняются здесь; ключ — строчными, label — как показывать.
--   money  — деньги (в earned не идут, см. ниже)
--   points — очки скорости
--   seed   — семечко: size 1…5 (размер норы), biome — номер или "deepest"
--            (самая глубокая локация, из которой игрок ДОНОСИЛ): так подарок
--            растёт вместе с игроком и не перепрыгивает локацию
--   boost  — { id = "money2x", minutes = N }: тот же буст, что за Robux
--   secret — true: секретное семечко случайной локации (Seeds.rollAnySecret),
--            размер норы — обычным броском (Config.rollSpot: чаще крошечная),
--            мутация — обычным
local CODES = {
	-- старт: половина первого велосипеда и одно редкое семечко луга
	-- 15 сентября 2026: было 8 000 без очков; очки 150k → 40k 16 сентября
	-- (пересчёт под кривую 3.7e5/0.30: те же 22 → 33 студа в секунду)
	welcome   = { label = "WELCOME",   money = 15000, points = 40000 },
	firstseed = { label = "FIRSTSEED", seed = { size = 3, biome = 1 } },
	-- дальше: растут вместе с игроком — доход сада ×2 на двадцать минут
	-- и крупное семечко из самой глубокой пройденной локации
	fortress  = { label = "FORTRESS",  boost = { id = "money2x", minutes = 20 } },
	deepdig   = { label = "DEEPDIG",   seed = { size = 4, biome = "deepest" } },
	-- MILLIONS ($10 000 000, 16 сентября 2026) заведён и в тот же день снят
	-- владельцем («удали код на миллионы»).
	-- 16 сентября 2026, владелец: «код на рандомную секретку из рандомной
	-- локи», вечером переименован SECRET → SECRET2495 («поменяй код
	-- на сикрет на сикрет2495»). Один раз на профиль; порода — «???»,
	-- как у любого семечка, секрет узнаётся только на грядке.
	secret2495 = { label = "SECRET2495", secret = true },
	-- REDDIT (17 сентября 2026; первый пост на Reddit): деньги, очки
	-- и редкое семечко луга — как WELCOME + FIRSTSEED одним кодом,
	-- чтобы в посте было что дать за заход
	reddit    = { label = "REDDIT",    money = 25000, points = 40000, seed = { size = 3, biome = 1 } },
	-- 16 сентября 2026, ночь; владелец: «сделай код на 55б» — $55 000 000 000,
	-- один раз на профиль, в earned не идёт. Имя рабочее, меняется здесь.
	["55b"]    = { label = "55B",        money = 55000000000 },
}

-- Полсекунды мало: у кода, в отличие от лавки, нет второй опоры вроде
-- проверки близости. Секунда на попытку плюс замок на серию неудач.
local GAP = 1.0
local FAIL_LIMIT = 6
local LOCK = 60
local MAX_BYTES = 64

local last: { [number]: number } = {}
local fails: { [number]: number } = {}
local lock: { [number]: number } = {}


local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

----------------------------------------------------------------
-- Нормализация
----------------------------------------------------------------
-- Порядок важен: длина режется ПЕРВОЙ, по байтам. Иначе игрок присылает
-- мегабайт, и мы гоняем по нему четыре gsub, прежде чем отказать.
--
-- Возвращает канонический вид или nil, если это заведомо мусор.
local function canon(raw: string): string?
	if #raw > MAX_BYTES then return nil end
	-- gsub отдаёт ДВА значения; без скобок второе уехало бы в следующий
	-- аргумент и всё поехало бы молча.
	local id = raw:lower()
	id = (id:gsub("%s+", ""))
	-- Неразрывный пробел приезжает вставкой из мессенджера и на глаз
	-- неотличим от обычного.
	id = (id:gsub("\194\160", ""))
	if id == "" or not id:match("^[%w_%-]+$") then return nil end
	return id
end

----------------------------------------------------------------
function Codes.redeem(player: Player, raw: any): (boolean, string)
	if type(raw) ~= "string" then return false, "bad request" end

	local uid = player.UserId
	local now = os.clock()
	if lock[uid] and now < lock[uid] then
		-- Отказ обязан называть число: «слишком много попыток» без срока
		-- читается баном, а не паузой.
		return false, ("Too many tries — wait %ds"):format(math.ceil(lock[uid] - now))
	end
	if now - (last[uid] or 0) < GAP then return false, "Slow down" end
	last[uid] = now

	local data = Profile.get(player)
	if not data then return false, "Still loading — try again in a second" end
	if Profile.readonly(player) then
		return false, "Your save did not load — rejoin before redeeming"
	end

	local id = canon(raw)
	local spec = id and CODES[id]
	if not spec then
		-- Мусору и неизвестному коду отвечаем ОДИНАКОВО: разный ответ
		-- подсказал бы эксплойтеру алфавит.
		fails[uid] = (fails[uid] or 0) + 1
		if fails[uid] >= FAIL_LIMIT then
			lock[uid] = now + LOCK
			fails[uid] = 0
		end
		return false, "No such code"
	end
	fails[uid] = nil

	-- Срок проверяется ДО повтора: тот, кто уже вводил, должен услышать
	-- «уже использован», а не «истёк». Так честнее и понятнее.
	if spec.expires and spec.expires > 0 and os.time() > spec.expires then
		return false, ("%s has expired"):format(spec.label)
	end
	if data.codes[id] then
		return false, ("You already used %s"):format(spec.label)
	end
	-- Место под семечко проверяется ДО отметки, как у дейлика: иначе код
	-- съеден, а семечко не влезло. Отказ называет числа.
	if (spec.seed or spec.secret) and not Items.room(player, "seed") then
		return false, ("Backpack full — %d/%d seeds — make room first"):format(
			Items.countKind(player, "seed"), Items.cap(data, "seed"))
	end

	-- Отметка ДО выдачи, по тому же правилу, что нора гасится до начисления
	-- семечка: между проверкой и выдачей поток может уступить.
	data.codes[id] = os.time()

	local said = {}
	if spec.points then
		data.speedPoints = (data.speedPoints or 0) + spec.points
		table.insert(said, Seeds.count(spec.points) .. " SPEED")
	end
	if spec.seed then
		local biome = spec.seed.biome == "deepest" and (data.deepest or 1) or (spec.seed.biome or 1)
		local seed = Seeds.roll(biome, spec.seed.size or 1, rng, true)
		seed.kind, seed.stored = "seed", true
		if Items.add(player, seed) then
			table.insert(said, "a seed from the " .. (Config.zones[biome] and Config.zones[biome].title or "corridor"))
		end
	end
	if spec.secret then
		local biome, slot = Seeds.rollAnySecret(rng)
		local _, sizeIndex = Config.rollSpot(rng)
		local seed = { biome = biome, slot = slot, mutation = Seeds.rollMutation(rng), size = sizeIndex,
			kind = "seed", stored = true }
		if Items.add(player, seed) then
			table.insert(said, "a SECRET seed from the " .. (Config.zones[biome] and Config.zones[biome].title or "corridor"))
		end
	end
	if spec.boost then
		data.boosts = data.boosts or {}
		local was = data.boosts[spec.boost.id]
		if was ~= Shops.FOREVER then
			local from = math.max(os.time(), type(was) == "number" and was or 0)
			data.boosts[spec.boost.id] = from + (spec.boost.minutes or 0) * 60
		end
		local item = Shops.robuxItem(spec.boost.id)
		table.insert(said, ("%s %d min"):format(item and item.name or spec.boost.id, spec.boost.minutes or 0))
	end
	if spec.money then
		data.money += spec.money
		-- К `earned` НЕ прибавляем, и это не забывчивость. `earned` держит
		-- таблицу TOP EARNED, а код — подарок снаружи игры, одинаковый для
		-- всех и раздаваемый в соцсетях. Пустить его в доску значит
		-- премировать за подписку, а не за игру. У ежедневной награды
		-- решение обратное и по той же причине: её зарабатывают заходами.
		table.insert(said, "$" .. Seeds.cash(spec.money))
	end

	Profile.push(player)
	if spec.points then Carry.refresh(player) end
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("%s  ·  %s"):format(spec.label, table.concat(said, "  ·  ")), "good")
	return true, ("%s redeemed"):format(spec.label)
end

function Codes.start()
	Net.fn("RedeemCode").OnServerInvoke = function(player, raw)
		local ok, res, msg = pcall(Codes.redeem, player, raw)
		if not ok then
			warn("[Codes] " .. tostring(res))
			return false, "Something went wrong"
		end
		return res, msg
	end
	Players.PlayerRemoving:Connect(function(player)
		last[player.UserId] = nil
		fails[player.UserId] = nil
		lock[player.UserId] = nil
	end)
	print(("[Codes] кодов в таблице: %d"):format((function()
		local n = 0
		for _ in pairs(CODES) do n += 1 end
		return n
	end)()))
end

return Codes
