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
--   d:Invoke("seed", 5, 8, 1, 5, "none")  … плюс размер норы 1..5 и мутация
--   d:Invoke("speed", 12)             уровень скорости
--   d:Invoke("lift", 3)               выдать снаряд этой ступени
--   d:Invoke("grow")                  досрочно дорастить всё посаженное
--   d:Invoke("age", 0.49)            выставить возраст долей от срока
--   d:Invoke("home", 1)               встать в середину открытого яруса
--   d:Invoke("sow", 3, 24)            посадить N штук из панели с шагом
--   d:Invoke("equip")                первое семечко в нижние слоты
--   d:Invoke("equipplant")           первое растение туда же
--   d:Invoke("stow")                 из рук обратно в панель
--   d:Invoke("oldsave", 4)            откатить сад в старый формат и войти заново
--   d:Invoke("state")                 сводка
--   d:Invoke("swaptest")              посох обмена с манекеном, без второго игрока

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Profile = require(script.Parent.Profile)
local Items = require(script.Parent.Items)
local Carry = require(script.Parent.Carry)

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

-- Пятый аргумент — размер норы 1..5 (крошечная … колоссальная), шестой —
-- мутация по id («golden», «shadow»…); без них размер 1 и мутация случайная.
function COMMANDS.seed(player, biome, slot, count, size, mutation)
	local data = Profile.get(player)
	local rng = Random.new(os.clock() * 1e6)
	for _ = 1, tonumber(count) or 1 do
		Items.add(player, {
			kind = "seed",
			biome = tonumber(biome) or 1,
			slot = tonumber(slot) or 1,
			mutation = (type(mutation) == "string" and mutation) or Seeds.rollMutation(rng),
			size = math.clamp(tonumber(size) or 1, 1, 5),
		})
	end
	Carry.refresh(player)
	return ("в инвентаре: %d/%d"):format(#data.items, data.bagSize)
end

function COMMANDS.plant(player, biome, slot, count, size, mutation)
	local data = Profile.get(player)
	local rng = Random.new(os.clock() * 1e6)
	for _ = 1, tonumber(count) or 1 do
		Items.add(player, {
			kind = "plant",
			biome = tonumber(biome) or 1,
			slot = tonumber(slot) or 1,
			mutation = (type(mutation) == "string" and mutation) or Seeds.rollMutation(rng),
			size = math.clamp(tonumber(size) or 1, 1, 5),
		})
	end
	return ("в инвентаре: %d/%d"):format(#data.items, data.bagSize)
end

-- Взять семечко в руки, минуя нору: без этого проверять перенос можно только
-- бегом до коридора, а семечко успевает прорасти между двумя командами.
-- `carry биом слот размер [падений]` — четвёртый аргумент: сколько раз
-- семечко уже роняли (срок делится на Config.carryDrop^падений, как
-- у поднятого с земли); без него — полный срок.
function COMMANDS.carry(player, biome, slot, size, drops)
	local Carry = require(script.Parent.Carry)
	local ok, msg = Carry.pickUp(player, {
		biome = tonumber(biome) or 1,
		slot = tonumber(slot) or 1,
		mutation = "none",
		size = tonumber(size) or 1,
		drops = tonumber(drops) or 0,
	})
	return ("%s — %s"):format(tostring(ok), tostring(msg))
end

-- Рюкзак и склад — разные кучи с разными потолками, поэтому и вход сюда
-- принимает, какую именно правим: `bag seed 90` или `bag plant 20`.
-- Без имени правятся обе, как было раньше.
-- Проросло прямо сейчас: иначе каждая проверка оплетения стоит тридцати
-- секунд ожидания на лугу и ста на вулкане.
function COMMANDS.sprout(player, seconds)
	local Carry = require(script.Parent.Carry)
	local ok = Carry.hurry(player, tonumber(seconds) or 1)
	return ok and "часы ноши подвинуты" or "в руках пусто"
end

function COMMANDS.bag(player, kind, size)
	local data = Profile.get(player)
	local n = tonumber(size) or tonumber(kind) or 50
	local which = (kind == "seed" or kind == "plant") and kind or nil
	if which ~= "plant" then data.bagSize = n end
	if which ~= "seed" then data.storeSize = n end
	Profile.push(player)
	return ("рюкзак %d, склад %d"):format(data.bagSize, data.storeSize)
end

function COMMANDS.buystore(player)
	require(script.Parent.Shops).buyStore(player)
	return COMMANDS.state(player)
end

-- Заработанное за всё время: по нему сортируется доска у входа в коридор.
function COMMANDS.earned(player, amount)
	local data = Profile.get(player)
	data.earned = tonumber(amount) or data.earned or 0
	Profile.push(player)
	return ("заработано за всё время: %d"):format(data.earned)
end

function COMMANDS.speed(player, level)
	local data = Profile.get(player)
	data.speedPoints = tonumber(level) or 0
	Profile.push(player)
	Carry.refresh(player)
	return ("очков скорости %d, ходьба %.1f"):format(data.speedPoints, Carry.speed(data, player))
end

function COMMANDS.lift(player, id)
	local data = Profile.get(player)
	data.lift = math.clamp(tonumber(id) or 1, 0, 9)
	Profile.push(player)
	require(script.Parent.Gear).give(player)
	return ("снаряд %d выдан"):format(data.lift)
end

-- Оборона. lock — закрыть (как кнопкой), open — открыть сразу,
-- lockleft(сек) — подвинуть часы, disown(сек) — на N секунд перестать быть
-- хозяином своего огорода: так проверяется, что поле лазеров убивает
-- чужака. Второго игрока в Studio нет, а поле должно быть проверено.
-- Краденое растение в руки, минуя чужую грядку: второго игрока в Studio
-- нет, а дорога ноши до своего склада должна быть проверена.
function COMMANDS.carryplant(player, biome, slot)
	local Carry = require(script.Parent.Carry)
	local Profile = require(script.Parent.Profile)
	-- «Хозяин» — сам игрок, а запись настоящая: так проверяется и возврат
	-- на грядку (Garden.returnStolen) — оно вернётся в СВОЙ сад.
	local entry = {
		id = Profile.nextId(), biome = tonumber(biome) or 1, slot = tonumber(slot) or 1,
		mutation = "none", size = 2, tier = 1, dx = 0, dz = 0, y = 3.8,
		planted = os.time() - 100000, paidUntil = os.time(),
	}
	local ok, msg = Carry.pickUp(player, {
		kind = "plant", biome = entry.biome, slot = entry.slot,
		mutation = "none", size = 2, from = player.UserId, entry = entry,
	})
	return (ok and "в руках: " or "отказ: ") .. tostring(msg)
end

-- Отнять ношу, как это делает перераскладка: краденое обязано вернуться.
function COMMANDS.loseit(player)
	require(script.Parent.Carry).lose(player, "debug")
	return "ноша отнята"
end

function COMMANDS.lock(player)
	local Defense = require(script.Parent.Defense)
	local ok, msg = Defense.lock(player)
	return (ok and "закрыто: " or "отказ: ") .. tostring(msg)
end

function COMMANDS.lockleft(player, seconds)
	local Plots = require(script.Parent.Plots)
	local plot = Plots.of(player)
	if not plot then return "нет огорода" end
	local untilAt = workspace:GetServerTimeNow() + (tonumber(seconds) or 3)
	-- Состояние живёт внутри Defense; двигаем через его же атрибут-часы
	-- нельзя — он их только публикует. Поэтому маленький служебный вход.
	require(script.Parent.Defense)._setUntil(plot, untilAt)
	return ("часы калитки: %s с"):format(tostring(seconds or 3))
end

-- Стою ли я «внутри чужого огорода, войдя через проём» — то, что проверяет
-- кража. Через живой модуль: у консольного require своя пустая таблица.
function COMMANDS.entered(player, index)
	local Defense = require(script.Parent.Defense)
	local Plots = require(script.Parent.Plots)
	for _, plot in ipairs(Plots.all()) do
		if plot:GetAttribute("Index") == (tonumber(index) or 1) then
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			return ("inside=%s entered=%s"):format(
				tostring(hrp and Defense.inside(plot, hrp.Position)), tostring(Defense.entered(plot, player)))
		end
	end
	return "нет такого огорода"
end

function COMMANDS.open(player, index)
	require(script.Parent.Defense)._open(tonumber(index) or 1)
	return ("огород %s открыт"):format(tostring(index or 1))
end

function COMMANDS.disown(player, seconds)
	local Plots = require(script.Parent.Plots)
	local plot = Plots.of(player)
	if not plot then return "нет огорода" end
	local me = player.UserId
	plot:SetAttribute("Owner", -1)
	task.delay(tonumber(seconds) or 12, function()
		if plot:GetAttribute("Owner") == -1 then plot:SetAttribute("Owner", me) end
	end)
	return ("огород %s на %s с чужой: иди в лазеры"):format(plot.Name, tostring(seconds or 12))
end

-- Встать в середину открытого яруса: сажать можно только стоя в нём,
-- а бегать туда мышкой при каждой проверке долго.
function COMMANDS.home(player, tierNo)
	local Plots = require(script.Parent.Plots)
	local plot = Plots.of(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not plot or not hrp then return "нет огорода или персонажа" end
	for _, tier in ipairs(Plots.tiers(plot)) do
		if tier:GetAttribute("Tier") == (tonumber(tierNo) or 1) then
			local b = Plots.bounds(tier)
			hrp.CFrame = CFrame.new((b.minX + b.maxX) / 2, b.soilTop + 4, (b.minZ + b.maxZ) / 2)
			return ("ярус %s, открыт: %s"):format(tostring(tier:GetAttribute("Tier")), tostring(tier:GetAttribute("Unlocked")))
		end
	end
	return "ярус не найден"
end

-- Посадить то, что лежит в панели: зовёт Garden.plant по номеру записи,
-- ровно как кнопка PLANT на карточке. Экипировать для этого больше не нужно.
-- Посадить КОНКРЕТНУЮ породу: sow берёт первое семечко в куче, и проверить
-- им открытие нового вида нельзя — почти всегда попадается уже открытый.
-- Перераскладка зон прямо сейчас; `refill 1` — с гарантированной
-- легендарной норой, чтобы посмотреть объявление.
function COMMANDS.refill(player, force)
	local Zones = require(script.Parent.Zones)
	local Config = require(ReplicatedStorage.Shared.Config)
	local was = Config.legendary and Config.legendary.chance
	if force and Config.legendary then Config.legendary.chance = 1 end
	local ok, n = pcall(Zones.refill)
	if Config.legendary then Config.legendary.chance = was end
	return ok and ("разложено нор: %d"):format(n) or ("упало: " .. tostring(n))
end

-- Снять с грядки всё: дорастить и собрать на склад каждую запись.
function COMMANDS.cleargarden(player)
	local Garden = require(script.Parent.Garden)
	local data = Profile.get(player)
	if not data then return "нет профиля" end
	COMMANDS.grow(player)
	task.wait(0.3)
	local ids = {}
	for _, e in ipairs(data.garden) do table.insert(ids, e.id) end
	local out = {}
	for _, id in ipairs(ids) do
		local ok, msg = Garden.harvest(player, id)
		table.insert(out, (ok and "+" or "-") .. tostring(msg))
	end
	return ("снято %d: %s"):format(#ids, table.concat(out, " "))
end

-- Четвёртый аргумент — размер норы: сажается семечко именно этого размера.
-- Пятый — вид записи: "seed" (по умолчанию) или "plant" — пересадить
-- растение со склада взрослым.
function COMMANDS.sowone(player, biome, slot, size, kind)
	local Garden = require(script.Parent.Garden)
	local data = Profile.get(player)
	if not data then return "нет профиля" end
	local b, sl, sz = tonumber(biome) or 1, tonumber(slot) or 1, tonumber(size)
	local want = kind == "plant" and "plant" or "seed"
	local uid
	for _, it in ipairs(data.items) do
		if it.kind == want and it.biome == b and it.slot == sl and (not sz or (it.size or 1) == sz) then uid = it.uid break end
	end
	if not uid then return ("%s биом %d слот %d в куче нет"):format(want == "plant" and "растения" or "семечка", b, sl) end
	local ok, msg = Garden.plant(player, uid)
	return ("%s %s"):format(ok and "+" or "-", tostring(msg))
end

-- Сменить мутацию у первой записи кучи, подходящей по виду, биому, слоту
-- и размеру: `setmut <имя игрока> plant 5 8 5 shadow`. Только запись
-- в куче — грядку не трогает; посадить после `sowone`. Первым строковым
-- аргументом мост берёт имя игрока, поэтому оно здесь обязательно —
-- иначе «plant» ищется как игрок.
function COMMANDS.setmut(player, _, kind, biome, slot, size, mutation)
	local data = Profile.get(player)
	if not data then return "нет профиля" end
	local want = kind == "plant" and "plant" or "seed"
	local b, sl, sz = tonumber(biome) or 1, tonumber(slot) or 1, tonumber(size)
	for _, it in ipairs(data.items) do
		if it.kind == want and it.biome == b and it.slot == sl and (not sz or (it.size or 1) == sz) then
			local was = it.mutation
			it.mutation = type(mutation) == "string" and mutation or "none"
			Profile.push(player)
			return ("%s %d/%d размер %s: %s → %s"):format(want, b, sl, tostring(it.size or 1), tostring(was), it.mutation)
		end
	end
	return "такой записи в куче нет"
end

function COMMANDS.known(player)
	local data = Profile.get(player)
	if not data then return "нет профиля" end
	local Seeds = require(game:GetService("ReplicatedStorage").Shared.Seeds)
	local out = {}
	for key in pairs(data.known or {}) do
		local b, sl = key:match("^(%d+):(%d+)$")
		local info = b and Seeds.info(tonumber(b), tonumber(sl))
		table.insert(out, info and info.label or key)
	end
	table.sort(out)
	return ("открыто %d: %s"):format(#out, table.concat(out, ", "))
end

function COMMANDS.sow(player, count, step)
	local Garden = require(script.Parent.Garden)
	local data = Profile.get(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or not data then return "нет персонажа или профиля" end
	local out = {}
	for _ = 1, tonumber(count) or 1 do
		local uid
		for _, it in ipairs(data.items) do
			if it.kind == "seed" then uid = it.uid break end
		end
		local ok, msg = Garden.plant(player, uid)
		table.insert(out, (ok and "+ " or "- ") .. tostring(msg))
		-- следующая посадка на шаг в сторону: между растениями нужен зазор
		hrp.CFrame = hrp.CFrame * CFrame.new(tonumber(step) or 24, 0, 0)
		task.wait(0.4)
	end
	return table.concat(out, "\n")
end

-- Экипировать первый лежащий предмет нужного вида. Вид числом, а не строкой:
-- строку в первом аргументе мост считает именем игрока.
local function equipFirst(player, kind)
	local Items = require(script.Parent.Items)
	local data = Profile.get(player)
	for _, it in ipairs(data.items) do
		if it.stored and it.kind == kind then
			local ok, msg = Items.equip(player, it.uid)
			return ("%s %s"):format(ok and "+" or "-", tostring(msg))
		end
	end
	return "нечего экипировать: " .. kind
end

function COMMANDS.equip(player) return equipFirst(player, "seed") end
function COMMANDS.equipplant(player) return equipFirst(player, "plant") end

function COMMANDS.stow(player)
	local Items = require(script.Parent.Items)
	local ok, msg = Items.stow(player)
	return ("%s %s"):format(ok and "+" or "-", tostring(msg))
end

-- Проверка перезахода: запись сада откатывается в старый формат — мировые
-- координаты ЧУЖОГО огорода, ни dx/dz, ни отметки оплаты, — и сад
-- восстанавливается заново. Так выглядит профиль, приехавший из DataStore
-- со вчерашней версии и попавший в другой огород.
function COMMANDS.oldsave(player, fromPlot)
	local Garden = require(script.Parent.Garden)
	local Plots = require(script.Parent.Plots)
	local data = Profile.get(player)
	local mine = Plots.of(player)
	local other
	for _, pl in ipairs(Plots.all()) do
		if pl:GetAttribute("Index") == (tonumber(fromPlot) or 4) then other = pl end
	end
	if not mine or not other then return "огород не найден" end
	local oc = Plots.center(other)
	local n = 0
	for _, e in ipairs(data.garden) do
		e.x, e.z = oc.X + (e.dx or 0), oc.Z + (e.dz or 0)
		e.dx, e.dz, e.paidUntil = nil, nil, nil
		n += 1
	end
	Garden.clearOf(player)
	Garden.restore(player)
	local out = { ("откачено записей: %d, огород %s -> %s"):format(n, other.Name, mine.Name) }
	for _, e in ipairs(data.garden) do
		local c = Plots.center(mine)
		local x, z = c.X + e.dx, c.Z + e.dz
		table.insert(out, ("  биом %d слот %d  dx %.0f dz %.0f  ярус: %s")
			:format(e.biome, e.slot, e.dx, e.dz, tostring(Plots.tierAt(mine, x, z) ~= nil)))
	end
	return table.concat(out, "\n")
end

-- Выставить возраст всем посадкам: доля от срока роста. 0.49 — за миг
-- до превращения семечка в росток, 1 — созревание.
function COMMANDS.age(player, frac)
	local Seeds = require(game:GetService("ReplicatedStorage").Shared.Seeds)
	local data = Profile.get(player)
	local f = tonumber(frac) or 0
	local out = {}
	for _, e in ipairs(data.garden) do
		local info = Seeds.info(e.biome, e.slot, e.mutation, e.size)
		if info then
			e.planted = os.time() - math.floor(info.grow * f)
			e.paidUntil = f >= 1 and os.time() or nil
			table.insert(out, ("%s: %.0f%% из %dс"):format(info.label, f * 100, info.grow))
		end
	end
	Profile.push(player)
	return table.concat(out, ", ")
end

-- Выдать товар за Robux без оплаты: d:Invoke("robux", "имя", "speed3").
-- Строка первым аргументом — имя игрока, товар идёт вторым (как у gear).
function COMMANDS.robux(player, _, id)
	local Robux = require(script.Parent.Robux)
	local ok = Robux.grant(player, tostring(id))
	return ok and ("выдано: " .. tostring(id)) or ("нет такого товара: " .. tostring(id))
end

-- unboost <id> — снять буст (money2x / grow2x). «Навсегда» иначе не
-- проверить, не оставив его владельцу в живом профиле: Studio пишет
-- в тот же стор, что и живые серверы.
function COMMANDS.unboost(player, _, id)
	local data = Profile.get(player)
	if data.boosts then data.boosts[tostring(id)] = nil end
	Profile.push(player)
	return "снято: " .. tostring(id)
end

-- unseed биом слот размер — снять из кучи ОДНО семечко этого вида
-- и размера (последнее добавленное). Для уборки за пробами на живом
-- профиле: `carry` на базе сразу кладёт семечко в рюкзак.
function COMMANDS.unseed(player, biome, slot, size)
	local Items = require(script.Parent.Items)
	local data = Profile.get(player)
	local b, sl, sz = tonumber(biome) or 1, tonumber(slot) or 1, tonumber(size)
	for i = #data.items, 1, -1 do
		local it = data.items[i]
		if it.kind == "seed" and it.biome == b and it.slot == sl and (not sz or (it.size or 1) == sz) then
			Items.take(player, it.uid)
			Profile.push(player)
			return ("снято семечко %d/%d размер %s"):format(b, sl, tostring(it.size or 1))
		end
	end
	return "такого семечка в куче нет"
end

-- Снять ОДНУ грядку на склад по биому/слоту/размеру (`harvestone 1 1 1`)
-- и снять ОДНО растение из кучи (`unplant 1 1 1`) — пара к `sowone`
-- и `unseed`, чтобы после пробы роста профиль владельца остался таким,
-- каким был (16 сентября 2026: проверка роста ×3 на перераскладке).
function COMMANDS.harvestone(player, biome, slot, size)
	local Garden = require(script.Parent.Garden)
	local data = Profile.get(player)
	if not data then return "нет профиля" end
	local b, sl, sz = tonumber(biome) or 1, tonumber(slot) or 1, tonumber(size)
	for _, e in ipairs(data.garden) do
		if e.biome == b and e.slot == sl and (not sz or (e.size or 1) == sz) then
			e.planted = os.time() - 100000
			e.paidUntil = os.time()
			task.wait(0.3)
			local ok, msg = Garden.harvest(player, e.id)
			return ("%s %s"):format(ok and "+" or "-", tostring(msg))
		end
	end
	return "такой грядки нет"
end

function COMMANDS.unplant(player, biome, slot, size)
	local Items = require(script.Parent.Items)
	local data = Profile.get(player)
	local b, sl, sz = tonumber(biome) or 1, tonumber(slot) or 1, tonumber(size)
	for i = #data.items, 1, -1 do
		local it = data.items[i]
		if it.kind == "plant" and it.biome == b and it.slot == sl and (not sz or (it.size or 1) == sz) then
			Items.take(player, it.uid)
			Profile.push(player)
			return ("снято растение %d/%d размер %s"):format(b, sl, tostring(it.size or 1))
		end
	end
	return "такого растения в куче нет"
end

function COMMANDS.grow(player)
	local data = Profile.get(player)
	local n = 0
	for _, e in ipairs(data.garden) do
		e.planted = os.time() - 100000
		-- отметку оплаты двигаем следом: без неё первый же такт выплатит
		-- сто тысяч секунд дохода за одно нажатие
		e.paidUntil = os.time()
		n += 1
	end
	Profile.push(player)
	return ("дорощено: %d"):format(n)
end

function COMMANDS.sell(player)
	require(script.Parent.Shops).sellAll(player)
	return COMMANDS.state(player)
end

-- EQUIP BEST тем же путём, что кнопка: лучшее со склада на грядку.
function COMMANDS.equipbest(player)
	local ok, msg = require(script.Parent.Garden).equipBest(player)
	return ("%s %s | %s"):format(tostring(ok), tostring(msg), COMMANDS.state(player))
end

-- НАГРАДЫ ЗА ИНДЕКС: `knowall биом` — открыть все обычные породы локации
-- (как будто выращены), `claimindex биом` — забрать награду тем же путём,
-- что кнопка CLAIM, `unclaim биом` — забыть выдачу (место в саду и деньги
-- не отнимает: это проба, а не бухгалтерия).
function COMMANDS.knowall(player, biome)
	local data = Profile.get(player)
	if not data then return "no profile" end
	biome = tonumber(biome) or 1
	data.known = data.known or {}
	local n = 0
	for slot = 1, 8 do
		if Seeds.info(biome, slot) then
			data.known[("%d:%d"):format(biome, slot)] = true
			n += 1
		end
	end
	-- секреты тоже (владелец: «открой весь индекс»); на награду за индекс
	-- они не влияют — там считаются только слоты 1–8
	local sec = 0
	for slot = 9, 10 do
		if Seeds.info(biome, slot) then
			data.known[("%d:%d"):format(biome, slot)] = true
			sec += 1
		end
	end
	Profile.push(player)
	return ("known %d species + %d secrets of biome %d"):format(n, sec, biome)
end

function COMMANDS.claimindex(player, biome)
	local ok, msg = require(script.Parent.Garden).claimIndex(player, tonumber(biome) or 1)
	return ("%s %s | slots %s bonus %s"):format(tostring(ok), tostring(msg),
		tostring(Profile.get(player).slots), tostring(Profile.get(player).bonusSlots))
end

-- СОБЫТИЯ: `event <игрок> storm` — шторм прямо сейчас до конца цикла
-- (правки раскладки у такого не действуют); `event <игрок> storm next`
-- — назначить на следующую раскладку, потом `refill`; `event <игрок> off`;
-- `events` — расписание на 20 циклов вперёд. Строка первым аргументом —
-- имя игрока (мост), поэтому id вещи идёт вторым.
function COMMANDS.event(player, _, id, when)
	return require(script.Parent.Events).force(tostring(id), when and tostring(when) or nil)
end

function COMMANDS.events(player, n)
	return require(script.Parent.Events).schedule(tonumber(n) or 20)
end

function COMMANDS.unclaim(player, biome)
	local data = Profile.get(player)
	if not data then return "no profile" end
	data.indexClaimed = data.indexClaimed or {}
	data.indexClaimed[tostring(tonumber(biome) or 1)] = nil
	Profile.push(player)
	return "forgot claim of biome " .. tostring(biome)
end

-- Продать ОДНО семечко из кучи тем же путём, что кнопка SELL в окне рынка
-- (Shops.sellPicked по номеру записи): `sellseed биом слот [размер]`.
-- Семечки продаются только так — sellAll выше берёт одни растения.
function COMMANDS.sellseed(player, biome, slot, size)
	local data = Profile.get(player)
	local b, sl, sz = tonumber(biome) or 1, tonumber(slot) or 1, tonumber(size)
	for i = #data.items, 1, -1 do
		local it = data.items[i]
		if it.kind == "seed" and it.stored ~= false and it.biome == b and it.slot == sl
			and (not sz or (it.size or 1) == sz) then
			local ok, msg = require(script.Parent.Shops).sellPicked(player, { it.uid })
			return ("%s %s | %s"):format(tostring(ok), tostring(msg), COMMANDS.state(player))
		end
	end
	return "такого семечка в куче нет"
end

function COMMANDS.buyspeed(player)
	require(script.Parent.Shops).buyTrail(player)
	return COMMANDS.state(player)
end

function COMMANDS.buylift(player)
	require(script.Parent.Shops).buyLift(player)
	return COMMANDS.state(player)
end

function COMMANDS.buybag(player)
	require(script.Parent.Shops).buyBag(player)
	return COMMANDS.state(player)
end

-- Гир: выдать вещь по имени, поставить уровень биты, оглушить себя на
-- N секунд — проверить, что скорость и прыжок гаснут.
--
-- Строка первым аргументом — это ИМЯ ИГРОКА (см. OnInvoke), поэтому имя
-- вещи идёт вторым: d:Invoke("gear", "имя", "ray"). Без вещи — выдать всё,
-- "none" — забрать всё.
function COMMANDS.gear(player, _, id)
	local Gear = require(script.Parent.Gear)
	local ShopList = require(ReplicatedStorage.Shared.Shops)
	local data = Profile.get(player)
	data.gear = data.gear or {}
	if id == "all" or id == nil then
		for _, g in ipairs(ShopList.gear) do data.gear[g.id] = true end
	elseif id == "none" then
		data.gear = {}
	elseif ShopList.gearSpec(id) then
		data.gear[id] = true
	else
		return "нет такой вещи: " .. tostring(id)
	end
	Profile.push(player)
	Gear.give(player)
	local names = {}
	for k in pairs(data.gear) do table.insert(names, k) end
	table.sort(names)
	return "гир: " .. table.concat(names, ", ")
end

-- Снять ОДНУ вещь гира (`ungear <имя> swap`): `gear <имя> none` сносит всё,
-- а после пробы новой вещи на живом профиле владельца нужна точечная.
-- Купить вещь гира тем же путём, что кнопка BUY (деньги + растение):
-- `buygear <игрок> ray` — имя вещи вторым, строка первым — имя игрока
function COMMANDS.buygear(player, _, id)
	require(script.Parent.Gear).buy(player, tostring(id))
	local data = Profile.get(player)
	local plants = 0
	for _, it in ipairs(data.items) do
		if it.kind == "plant" then plants += 1 end
	end
	return ("gear %s: %s | money %s | plants %d"):format(tostring(id), tostring(data.gear and data.gear[tostring(id)]),
		Seeds.cash(data.money), plants)
end

function COMMANDS.ungear(player, _, id)
	local Gear = require(script.Parent.Gear)
	local data = Profile.get(player)
	if not (data and data.gear and data.gear[id]) then return "такой вещи у игрока нет: " .. tostring(id) end
	data.gear[id] = nil
	if data.gearStowed then data.gearStowed[id] = nil end
	local tool = Gear.tool(player, id)
	if tool then tool:Destroy() end
	Profile.push(player)
	local names = {}
	for k in pairs(data.gear) do table.insert(names, k) end
	table.sort(names)
	return "гир: " .. table.concat(names, ", ")
end

-- ПРОВЕРКА ПОСОХА ОБМЕНА БЕЗ ВТОРОГО ИГРОКА: `swaptest` — в двадцати студах
-- перед игроком встаёт манекен (Model с Humanoid и HumanoidRootPart), и
-- через него гоняется ТОТ ЖЕ Gear.swapWith, что и у боевого USE.swap:
-- стан, луч, вспышки, снятие столкновения, PivotTo обоих, повтор через
-- четверть секунды. Ответ — где стоял каждый, куда должен был встать и где
-- сервер видит игрока через 0.6 с (к этому времени клиент-владелец
-- либо принял CFrame, либо отбросил — расстояние до цели это покажет).
-- Манекен исчезает сам через четыре секунды. Второго игрока это не
-- заменяет: у манекена нет своего клиента, и гонки репликации с ним нет.
function COMMANDS.swaptest(player)
	local Gear = require(script.Parent.Gear)
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return "персонажа нет" end
	local old = workspace:FindFirstChild("SwapDummy")
	if old then
		old:Destroy()
	end
	local look = hrp.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
	local at = hrp.Position + flat * 20
	local dummy = Instance.new("Model")
	dummy.Name = "SwapDummy"
	local function block(name, size, cf, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Anchored = true
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = dummy
		return p
	end
	local face = CFrame.lookAt(at, Vector3.new(hrp.Position.X, at.Y, hrp.Position.Z))
	local root = block("HumanoidRootPart", Vector3.new(2, 2, 1), face, Color3.fromRGB(255, 170, 70))
	root.Transparency = 0.5
	block("UpperTorso", Vector3.new(2, 1.6, 1), face * CFrame.new(0, 0.2, 0), Color3.fromRGB(255, 170, 70))
	block("Head", Vector3.new(1.2, 1.2, 1.2), face * CFrame.new(0, 1.6, 0), Color3.fromRGB(255, 220, 160))
	local hum = Instance.new("Humanoid")
	hum.Parent = dummy
	dummy.PrimaryPart = root
	dummy.Parent = workspace
	task.delay(4, function()
		if dummy.Parent then
			dummy:Destroy()
		end
	end)

	local mine, its = hrp.Position, root.Position
	local ok, why = Gear.swapWith(player, dummy, nil, 0.5)
	if not ok then return ("отказ: %s"):format(why ~= "" and why or "нет цели/корня") end
	local serverNow = hrp.Position
	task.wait(0.6)
	local after = hrp.Position
	local slip = Vector3.new(after.X - its.X, 0, after.Z - its.Z).Magnitude
	local dummySlip = Vector3.new(root.Position.X - mine.X, 0, root.Position.Z - mine.Z).Magnitude
	return ("я был %s, манекен %s\nсразу после: сервер видит меня в %s\nчерез 0.6 с: я в %s — до цели по горизонтали %.2f (%s), манекен от моей старой точки %.2f"):format(
		tostring(mine), tostring(its), tostring(serverNow), tostring(after), slip,
		slip < 3 and "клиент принял телепорт" or "КЛИЕНТ НЕ ПРИНЯЛ — см. Gear.swapWith", dummySlip)
end

function COMMANDS.bat(player, level)
	local Gear = require(script.Parent.Gear)
	local ShopList = require(ReplicatedStorage.Shared.Shops)
	local data = Profile.get(player)
	data.batLevel = math.clamp(tonumber(level) or 0, 0, #ShopList.bat.costs)
	Profile.push(player)
	Gear.give(player)
	local st = ShopList.batStats(data.batLevel)
	return ("бита +%d: досягаемость %d, откидывание %d"):format(data.batLevel, st.range, st.knock)
end

-- Эффекты: trail <id> — выдать трейл, hitfx <вид> — вспышка удара на себе
-- (bat/taser/ray/grapple/thunder/timestop/laser/trap/cloak), gesture <имя>
-- — жест на себе (dig/plant/grab/flinch/shake; dig держится 3 с).
function COMMANDS.trail(player, id)
	local data = Profile.get(player)
	data.trail = tonumber(id) or 1
	Profile.push(player)
	require(script.Parent.Trails).give(player)
	return ("трейл %d выдан"):format(data.trail)
end

function COMMANDS.hitfx(player, _, kind)
	local FX = require(ReplicatedStorage.Shared.FX)
	require(script.Parent.Gear).hitFx(player, tostring(kind or "bat"), kind == "bat" and FX.batColor(3) or nil)
	return "вспышка " .. tostring(kind)
end

function COMMANDS.gesture(player, _, name)
	local ch = player.Character
	if not ch then return "нет персонажа" end
	name = tostring(name or "dig")
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	local at = hrp and (hrp.Position + hrp.CFrame.LookVector * 4 - Vector3.new(0, 2.5, 0)) or Vector3.zero
	ch:SetAttribute("Gesture", ("%s|%.3f|%.1f,%.1f,%.1f"):format(name, workspace:GetServerTimeNow(), at.X, at.Y, at.Z))
	if name == "dig" then task.delay(3, function() if ch.Parent then ch:SetAttribute("Gesture", nil) end end) end
	return "жест " .. name
end

function COMMANDS.stun(player, seconds)
	require(script.Parent.Gear).stun(player, tonumber(seconds) or 2)
	return "оглушён"
end

-- Настройки профиля как есть: громкость, тени, флаг обучения.
function COMMANDS.options(player)
	local data = Profile.get(player)
	local out = {}
	for k, v in pairs(data.options or {}) do table.insert(out, k .. "=" .. tostring(v)) end
	table.sort(out)
	return table.concat(out, " ")
end

-- Сбросить флаг обучения: при следующем входе слайды покажутся снова
-- (профиль сохраняется тут же, чтобы пережить остановку Play).
function COMMANDS.tutorial(player)
	local data = Profile.get(player)
	if type(data.options) ~= "table" then data.options = {} end
	data.options.tutorialDone = false
	Profile.save(player)
	return "tutorialDone = false, профиль сохранён"
end

-- Забыть введённые коды: чтобы владелец мог проверить их ещё раз.
function COMMANDS.clearcodes(player)
	local data = Profile.get(player)
	local n = 0
	for _ in pairs(data.codes or {}) do n += 1 end
	data.codes = {}
	return ("забыто кодов: %d"):format(n)
end

-- Обнулить профиль: свой — `wipe`; чужой по имени — `wipe имя`; все
-- записи стора — `wipeall` (см. Profile.wipe / wipeAll).
function COMMANDS.wipe(player)
	Profile.wipe(player)
	return "профиль " .. player.Name .. " обнулён и сохранён, игрок выкинут — пусть зайдёт заново"
end
-- wipeuser <UserId> — офлайн-профиль по номеру (Nur-1 = 736390555)
function COMMANDS.wipeuser(player, id)
	local uid = tonumber(id)
	if not uid then return "нужен UserId числом" end
	local ok, msg = Profile.wipeUser(uid)
	return (ok and "снесён " or "не вышло: ") .. tostring(msg)
end
function COMMANDS.wipeall(player)
	local n, names = Profile.wipeAll()
	for _, p in ipairs(Players:GetPlayers()) do p:Kick("Profiles reset — rejoin to start fresh.") end
	return ("снесено ключей: %d — %s"):format(n, table.concat(names, ", "))
end

-- Сверить товары за Robux с Creator Hub: имя и цена по каждому ID.
function COMMANDS.products(player)
	local Shops = require(ReplicatedStorage.Shared.Shops)
	local MPS = game:GetService("MarketplaceService")
	local out = {}
	local ids = {}
	for id in pairs(Shops.robux.products) do table.insert(ids, id) end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local pid = Shops.robux.products[id]
		local item = Shops.robuxItem(id)
		if pid == 0 then
			table.insert(out, id .. ": нет ID")
		else
			local ok, info = pcall(function() return MPS:GetProductInfo(pid, Enum.InfoType.Product) end)
			if ok and info then
				local price = info.PriceInRobux
				local flag = (item and price ~= item.price) and (" ЦЕНА НЕ СОВПАДАЕТ (в игре %d)"):format(item.price) or ""
				table.insert(out, ("%s: %d = %s, %s R$%s"):format(id, pid, tostring(info.Name), tostring(price), flag))
			else
				table.insert(out, ("%s: %d — не читается: %s"):format(id, pid, tostring(info)))
			end
		end
	end
	return table.concat(out, "\n")
end

-- Телепорт к киоскам той же дорогой, что кнопка SHOPS в HUD.
function COMMANDS.tpg(player)
	local ok, why = require(script.Parent.Shops).teleport(player, "garden")
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return ("%s %s → %s"):format(tostring(ok), why, hrp and tostring(hrp.Position) or "?")
end
function COMMANDS.tp(player)
	local ok, why = require(script.Parent.Shops).teleport(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return ("%s %s → %s"):format(tostring(ok), why, hrp and tostring(hrp.Position) or "?")
end

function COMMANDS.state(player)
	local data = Profile.get(player)
	local seeds, plants = 0, 0
	for _, it in ipairs(data.items) do
		if it.kind == "plant" then plants += 1 else seeds += 1 end
	end
	local held = Carry.holding(player)
	local Garden = require(script.Parent.Garden)
	return ("деньги %d (за всё %d, +%.1f/с) | семечек %d/%d, растений %d/%d | в руках %s | сад %d/%d огород #%s | очков %d x%s ходьба %.1f | снаряд %d трейл %d"):format(
		math.floor(data.money), math.floor(data.earned or 0), Garden.income(data),
		seeds, data.bagSize, plants, data.storeSize,
		held and ("%s биом %d слот %d размер %d"):format(held.kind or "seed", held.biome, held.slot, held.size or 1) or "пусто",
		#data.garden, data.slots, tostring(data.plotIndex), math.floor(data.speedPoints or 0),
		tostring(data.speedTier), Carry.speed(data, player), data.lift or 0, data.trail or 0)
		.. ("\n открыто видов: %d из 63"):format((function()
			local n = 0
			for _ in pairs(data.known or {}) do n += 1 end
			return n
		end)())
end

function Debug.start()
	if not RunService:IsStudio() then return end
	local old = ServerStorage:FindFirstChild("Debug")
	if old then old:Destroy() end
	local fn = Instance.new("BindableFunction")
	fn.Name = "Debug"
	fn.Parent = ServerStorage
	-- Аргументы едут все, сколько дали: мост на три параметра молча
	-- отбрасывал четвёртый и пятый, и `seed 5 8 1 5 "none"` клал семечко
	-- размера 1 без единого предупреждения.
	fn.OnInvoke = function(command, ...)
		local a = ...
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
		local ok, res = pcall(handler, player, ...)
		return ok and res or ("упало: " .. tostring(res))
	end
	print("[Debug] ServerStorage.Debug поднят")

	-- ВТОРОЙ МОСТ — через атрибуты Workspace (сентябрь 2026). Командный
	-- поток ассистента Studio живёт в песочнице: BindableFunction в
	-- ServerStorage ему не вызвать («cannot invoke … Capabilities»), а
	-- атрибуты на Workspace писать можно. Команда — строка в атрибуте
	-- `DebugCmd` («seed 8 8 1», слова через пробел, числа становятся
	-- числами), ответ — в `DebugOut`; команда после исполнения стирается.
	task.spawn(function()
		while true do
			local cmd = workspace:GetAttribute("DebugCmd")
			if type(cmd) == "string" and cmd ~= "" then
				workspace:SetAttribute("DebugCmd", "")
				local args = {}
				for word in cmd:gmatch("%S+") do table.insert(args, tonumber(word) or word) end
				local res = fn:Invoke(table.unpack(args))
				workspace:SetAttribute("DebugOut", tostring(res))
			end
			task.wait(0.3)
		end
	end)
end

return Debug
