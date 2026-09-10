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
local Profile = require(script.Parent.Profile)

local Codes = {}

-- Ключ — канонический вид, каким его увидит нормализация: строчные буквы,
-- цифры, дефис и подчёркивание. label — как код показать игроку в ответе.
-- expires — отметка времени `os.time()`, ноль или nil означает «навсегда».
local CODES = {
	release = { label = "RELEASE", money = 25000 },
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

local function money(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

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

	-- Отметка ДО выдачи, по тому же правилу, что нора гасится до начисления
	-- семечка: между проверкой и выдачей поток может уступить.
	data.codes[id] = os.time()

	local said = {}
	if spec.money then
		data.money += spec.money
		-- К `earned` НЕ прибавляем, и это не забывчивость. `earned` держит
		-- таблицу TOP EARNED, а код — подарок снаружи игры, одинаковый для
		-- всех и раздаваемый в соцсетях. Пустить его в доску значит
		-- премировать за подписку, а не за игру. У ежедневной награды
		-- решение обратное и по той же причине: её зарабатывают заходами.
		table.insert(said, "$" .. money(spec.money))
	end

	Profile.push(player)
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
