--!nonstrict
-- Настройки игрока. Сервер здесь — не судья, а КЛАДОВЩИК: ни одна из этих
-- пяти величин ни на что в игре не влияет, все они меняют только то, что
-- игрок видит и слышит у себя.
--
-- ПОЧЕМУ ТОГДА ВООБЩЕ СЕРВЕР. Клиентского хранилища в Roblox не существует:
-- ни localStorage, ни файла, ни реестра. Единственное место, где что-то
-- переживает перезаход, — DataStore, а к нему ходит только сервер. Третьего
-- пути нет, и поэтому громкость едет через ремоут — не от паранойи, а от
-- отсутствия альтернативы.
--
-- ЗАТО ЗДЕСЬ ЕСТЬ ДЕБАУНС, И ОН ОБЯЗАТЕЛЕН. Игрок тыкает четыре ступени
-- громкости подряд, и без окна это четыре полных слепка профиля, каждый
-- из которых перестраивает на клиенте ВСЕ панели. Клиент применяет
-- настройку у себя мгновенно и сам, а сюда шлёт её не чаще раза в полсекунды;
-- `Profile.push` мы в ответ НЕ зовём — клиент своё значение уже знает.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Profile = require(script.Parent.Profile)

local Options = {}

local GAP = 0.4
local last: { [number]: number } = {}

-- Белый список. Клиент присылает имя из него и больше ничего: всё, чего
-- здесь нет, отбивается молча.
--   number — доля 0..1
--   flag   — строго булево
local KIND = {
	sfx = "number",      -- громкость звуков
	music = "number",    -- громкость фоновой музыки
	detail = "number",   -- 1 полная детализация, 0 облегчённая
	shadows = "flag",
	names = "flag",
	plotTags = "flag",       -- таблички над чужими огородами
	tutorialDone = "flag",   -- обучение на входе показано и закрыто
	lite = "flag",           -- «телефонный» режим графики (выбор устройства при входе)
	sky = "number",          -- небо за картой: 0 день, 0.5 мягкие облака, 1 ночь
}

function Options.set(player: Player, name: any, value: any): boolean
	if type(name) ~= "string" then return false end
	local kind = KIND[name]
	if not kind then return false end

	local uid = player.UserId
	local now = os.clock()
	if now - (last[uid] or 0) < GAP then return false end
	last[uid] = now

	local data = Profile.get(player)
	if not data then return false end
	if type(data.options) ~= "table" then data.options = {} end

	if kind == "number" then
		if type(value) ~= "number" or value ~= value then return false end
		data.options[name] = math.clamp(value, 0, 1)
	else
		data.options[name] = value == true
	end
	-- Слепок НЕ шлём: клиент своё значение уже применил, а полный слепок
	-- перестроил бы ему все панели прямо под пальцем.
	return true
end

function Options.start()
	Net.fn("SetOption").OnServerInvoke = function(player, name, value)
		local ok, res = pcall(Options.set, player, name, value)
		if not ok then
			warn("[Options] " .. tostring(res))
			return false
		end
		return res
	end
	Players.PlayerRemoving:Connect(function(player) last[player.UserId] = nil end)
end

return Options
