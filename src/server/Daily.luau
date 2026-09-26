--!nonstrict
-- Ежедневные награды. Семь дней по кругу, серия за подряд идущие заходы.
--
-- ЧАСЫ — ПОЛНОЧЬ UTC, и это выбор, а не привычка. `os.time()` всегда UTC
-- («Returns how many seconds have passed since the Unix epoch, under current
-- UTC time»), а `os.date("*t")` без восклицательного знака отдаёт зону
-- МАШИНЫ, в которой Roblox нигде не обещает конкретного пояса. Часового
-- пояса игрока на сервере не существует как данных вообще: клиент может
-- прислать смещение, но верить ему нельзя, а значит и спрашивать незачем.
--
-- Второй вариант — скользящие 24 часа от последнего забора — отвергнут
-- намеренно. Он равнодушен к поясам, но ОКНО УПОЛЗАЕТ: забрал в 20:00 —
-- следующий в 20:00, забрал в 20:30 — следующий в 20:30, и за неделю точка
-- уезжает на несколько часов вперёд. Чтобы вернуть её на место, надо
-- сознательно пропустить день, то есть механика наказывает за пунктуальность.
-- Это хуже, чем краевая несправедливость поясов: бьёт по всем и каждую
-- неделю. Пояса лечатся не часами, а прощением одного дня в серии, см. ниже.
--
-- `workspace:GetServerTimeNow()` здесь НЕ годится, и это прямая цитата из
-- документации: «is not suitable for things like timed rewards, as it is not
-- secure compared to tracking such timers on the server». Таймер зон в HUD
-- им пользуется законно — там косметика, одинаковая у всех.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EventCatalog = require(ReplicatedStorage.Shared.EventCatalog)

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Shops = require(ReplicatedStorage.Shared.Shops)
local Profile = require(script.Parent.Profile)
local Items = require(script.Parent.Items)
local Carry = require(script.Parent.Carry)
local Garden = require(script.Parent.Garden)

local Daily = {}

local DAY = 86400
local COOLDOWN = 0.5
local rng = Random.new()

-- uid -> когда в последний раз дёргал ремоут
local last: { [number]: number } = {}

local function today(): number
	return os.time() // DAY
end


local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

local function left(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 3600 then return ("%dh %dm"):format(s // 3600, (s % 3600) // 60) end
	if s >= 60 then return ("%dm"):format(s // 60) end
	return ("%ds"):format(s)
end

----------------------------------------------------------------
-- Какой день недели показывать
----------------------------------------------------------------
-- Круг, а не упор в семёрку навсегда: форма недели с пиком на седьмом дне
-- и есть причина возвращаться, и на восьмой день она обязана начаться
-- заново, а не выродиться в вечный день 7.
function Daily.dayOf(streak: number): number
	return ((math.max(1, streak or 1) - 1) % 7) + 1
end

-- Какая серия выйдет, если забрать прямо сейчас. Одна функция на решение
-- и на предсказание: два места, считающие одно, разъезжаются.
function Daily.nextStreak(data): number
	local gap = (data.dailyDay or 0) > 0 and (today() - data.dailyDay) or math.huge
	if gap == 1 then return (data.dailyStreak or 0) + 1 end
	if gap == 2 then return math.max(1, data.dailyStreak or 0) end
	return 1
end

-- Что даёт день. Считается ОТ ИГРОКА: деньги от дохода его сада, очки
-- и семечко — от глубины, которую он уже прошёл ногами.
function Daily.reward(data, day: number)
	local money = Config.daily.money[day]
	local points = Config.daily.points[day]
	local seed = Config.daily.seed[day]
	local out = { day = day }
	if money then
		-- без множителя события: неделя наград < часа беготни держится и в GOLDEN HOUR
		out.money = math.floor(math.max(money.pol, Garden.income(data) / EventCatalog.mult("money") * money.sec))
	end
	if points then
		-- Множитель к очкам за ОДНУ МЕЛКУЮ доставку из своего глубочайшего
		-- биома. Мелкую, а не среднюю: 78.9% всех нор именно такие, и от неё
		-- же считается «сколько это в беготне».
		out.points = math.floor(points * Shops.deliverPoints(data.deepest or 1, 1))
	end
	if seed then
		out.seedBand = seed
	end
	return out
end

----------------------------------------------------------------
-- Забор
----------------------------------------------------------------
function Daily.claim(player: Player): (boolean, string)
	local data = Profile.get(player)
	if not data then return false, "Still loading — try again in a second" end
	if Profile.readonly(player) then
		return false, "Your save did not load — rejoin before claiming"
	end

	local now = os.clock()
	if now - (last[player.UserId] or 0) < COOLDOWN then return false, "Too fast" end
	last[player.UserId] = now

	local d = today()
	if data.dailyDay >= d then
		return false, ("Already claimed — back in %s"):format(left((d + 1) * DAY - os.time()))
	end

	-- Серия. Разрыв дня считается ДО того, как отметим сегодняшний.
	--   0 — уже забрал (отсечено выше)
	--   1 — день в день, серия растёт
	--   2 — один пропуск ПРОЩАЕМ: серия стоит, но и не растёт
	--   3+ — разрыв
	-- Прощение не щедрость, а заплатка на часовые пояса: игрок из UTC−8,
	-- играющий каждый день в одно и то же местное время, регулярно даёт
	-- разрыв в два — один из его заходов съедает переворот UTC. И оно
	-- не бесплатное: на прощённом дне награда та же, что вчера.
	local streak = Daily.nextStreak(data)
	local day = Daily.dayOf(streak)
	local prize = Daily.reward(data, day)

	-- Место под семечко проверяется ДО отметки дня. Иначе Items.add вернёт
	-- false, день уже съеден, и игрок потерял седьмой день недели из-за
	-- полного рюкзака. Отказ обязан называть числа.
	if prize.seedBand and not Items.room(player, "seed") then
		return false, ("Backpack full — %d/%d seeds — make room first"):format(
			Items.countKind(player, "seed"), Items.cap(data, "seed"))
	end

	-- Отметка ДО выдачи, ровно по правилу «нора гасится до начисления
	-- семечка»: Items.add трогает инстансы и может уступить поток, а ремоут
	-- в этот момент зовут второй раз.
	data.dailyDay = d
	data.dailyStreak = streak
	data.dailyBest = math.max(data.dailyBest or 0, streak)

	local said = {}
	if prize.money then
		data.money += prize.money
		-- Парой, как во всех трёх остальных местах: без earned доска
		-- TOP EARNED разойдётся с кошельком, и понять почему будет нечем.
		data.earned = (data.earned or 0) + prize.money
		table.insert(said, "$" .. Seeds.cash(prize.money))
	end
	if prize.points then
		data.speedPoints = (data.speedPoints or 0) + prize.points
		table.insert(said, Seeds.count(prize.points) .. " SPEED")
	end
	if prize.seedBand then
		local seed = Seeds.roll(data.deepest or 1, prize.seedBand, rng, true)
		seed.kind, seed.stored = "seed", true
		local ok = Items.add(player, seed)
		local info = Seeds.info(seed.biome, seed.slot, seed.mutation, seed.size)
		if ok and info then
			table.insert(said, info.label)
		end
	end

	Profile.push(player)
	-- Без refresh скорость останется прежней до ближайшего чужого триггера:
	-- игрок увидит выросшее число и тот же бег.
	if prize.points then Carry.refresh(player) end
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("Day %d  ·  %s"):format(day, table.concat(said, "  ·  ")), "good")
	return true, ("Day %d claimed"):format(day)
end

----------------------------------------------------------------
function Daily.start()
	Net.fn("ClaimDaily").OnServerInvoke = function(player)
		-- Аргументов нет вообще: день, серию, биом и суммы сервер берёт
		-- у себя, подделывать нечего. Присланное игнорируем.
		local ok, res, msg = pcall(Daily.claim, player)
		if not ok then
			warn("[Daily] " .. tostring(res))
			return false, "Something went wrong"
		end
		return res, msg
	end

	-- Тост при входе — единственное, что достаёт до игрока, который никогда
	-- не открывает левую колонку: она задвинута по умолчанию.
	local function hook(player: Player)
		task.spawn(function()
			local data = Profile.wait(player, 20)
			if not data or not player.Parent then return end
			task.wait(2.5)
			if not player.Parent then return end
			if data.dailyDay < today() then
				notify(player, ("Daily reward ready — day %d"):format(
					Daily.dayOf(Daily.nextStreak(data))), "good")
			end
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(player) last[player.UserId] = nil end)
end

return Daily
