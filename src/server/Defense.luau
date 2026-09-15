--!nonstrict
-- Оборона огорода: лазеры на калитке, кнопка в глубине, таймер над проёмом.
--
-- ЛАЗЕРЫ ДЕРЖАТСЯ, А НЕ СТОЯТ ВЕЧНО. Кнопка у задней стены включает их
-- на Config.lock.seconds. Пока срок идёт, кнопка серая и не работает —
-- жать её бессмысленно, поле уже включено. Срок вышел — поле гаснет,
-- калитка открыта, кнопка горит красным, и закрыть дом можно только ногами:
-- вернуться и встать на круг. Это и есть риск: пока ты в коридоре дольше
-- срока, дом открыт, и любой, кто перешёл проём, может унести растение.
--
-- ИСКЛЮЧЕНИЕ ОДНО, И ОНО ЗДЕСЬ, В ТИКЕ. Срок вышел, пока владелец
-- В КОРИДОРЕ — за порогом, где лежат семечки, с ношей или без, — калитка
-- остаётся закрытой, пока он не вернётся на базу. Иначе забег в вулкан,
-- двести секунд в одну сторону, гарантированно оставлял бы дом нараспашку,
-- и глубокие локации стали бы наказанием. Вернулся — поле гаснет, кнопка
-- краснеет, закрывай снова. Дом открыт ровно тогда, когда хозяин НА БАЗЕ
-- и не закрыл: у лавок, на велосипеде, в чужом огороде. Ушёл воровать —
-- твой собственный дом стоит открытым, это и есть цена набега.
--
-- КТО РЕШАЕТ. Всё здесь: состояние на сервере, клиенту уезжают три атрибута
-- на папке огорода — LockOn, LockUntil, LockHeld, — по ним HUD рисует таймер
-- в углу, а билборд над проёмом рисует сервер сам. Ремоутов нет: кнопку
-- нажимают ногами, а расстояние до неё сервер меряет по HumanoidRootPart.
--
-- ЧУЖАКА УБИВАЕТ ПОЛЕ, А НЕ СТЕНА. Физически проём открыт всегда: щит
-- калитки открыт до перекладины. В проёме висит один невидимый триггер
-- Gate/Field во всю ширину; тронул его при включённых лазерах не хозяин —
-- умер и проснулся у своей калитки. Так работает игра, с которой снят
-- приём, и так же честно: лазер виден, прутья горят, никто не скажет,
-- что не предупреждали. Прутья только рисуют, поле только решает.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Plots = require(script.Parent.Plots)
local Profile = require(script.Parent.Profile)

local Defense = {}

local TICK = 0.2
-- Кнопка: серая спит, красная зовёт, янтарная — держится ношей владельца.
local PAD_WAIT = Color3.fromRGB(122, 126, 134)
local PAD_READY = Color3.fromRGB(255, 56, 52)
local PAD_HELD = Color3.fromRGB(255, 176, 60)
-- Прутья: горят при включённом поле и ИСЧЕЗАЮТ при выключенном. Тусклый
-- след читался «лазер вроде есть», и с расстояния было не понять, открыт
-- огород или нет. Открыт — значит проём пустой, заходи.
local BAR_ON, BAR_OFF = 0.05, 1
local MAT_ON = Color3.fromRGB(255, 84, 24)
local MAT_OFF = Color3.fromRGB(96, 72, 60)

-- state[plotIndex] = { owner = userId, on = bool, untilAt = serverTime, held = bool }
local state: { [number]: any } = {}
-- Антидребезг: поле трогают несколько деталей персонажа за кадр.
local lastHit: { [number]: number } = {}
-- entered[userId] = plotIndex — чужак, который ВОШЁЛ ЧЕРЕЗ ПРОЁМ. Коробка
-- огорода одна не годится: персонажем владеет клиент, и читер с noclip
-- проходит сквозь стекло, оказываясь «внутри» по координатам, не переступив
-- ни одного лазера. Метка ставится только касанием поля при выключенных
-- лазерах и снимается, когда персонаж покидает коробку или гибнет.
local entered: { [number]: number } = {}

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

local function now(): number
	return workspace:GetServerTimeNow()
end

local function stateOf(plot: Instance)
	local i = plot:GetAttribute("Index")
	local st = state[i]
	if not st then
		st = { owner = nil, on = false, untilAt = 0, held = false }
		state[i] = st
	end
	return st
end

----------------------------------------------------------------
-- Геометрия
----------------------------------------------------------------
-- Внутри ли точка огорода. Считается по коробке из атрибутов, а не по
-- касанию: щит невидим, а ProximityPrompt достаёт сквозь стекло. Именно
-- на этой проверке держится «украсть можно только изнутри».
function Defense.inside(plot: Instance, at: Vector3): boolean
	local c = plot:GetAttribute("Center")
	if typeof(c) ~= "Vector3" then return false end
	local hw = (plot:GetAttribute("Width") or 150) / 2
	local hd = (plot:GetAttribute("Depth") or 90) / 2
	return math.abs(at.X - c.X) <= hw and math.abs(at.Z - c.Z) <= hd and at.Y < c.Y + 60
end

-- Чужак внутри огорода, И вошёл он через проём. Это и есть условие кражи.
function Defense.entered(plot: Instance, player: Player): boolean
	if entered[player.UserId] ~= plot:GetAttribute("Index") then return false end
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and Defense.inside(plot, hrp.Position)
end

local function hrpOf(player: Player?): BasePart?
	local ch = player and player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

----------------------------------------------------------------
-- Как это выглядит
----------------------------------------------------------------
local function publish(plot: Instance, st)
	plot:SetAttribute("LockOn", st.on)
	plot:SetAttribute("LockUntil", st.on and st.untilAt or 0)
	plot:SetAttribute("LockHeld", st.on and st.held or false)
end

local function paintGate(plot: Instance, on: boolean)
	local gate = plot:FindFirstChild("Gate")
	if not gate then return end
	for _, p in ipairs(gate:GetChildren()) do
		if p.Name == "Bar" then
			p.Transparency = on and BAR_ON or BAR_OFF
		elseif p.Name == "Mat" then
			p.Color = on and MAT_ON or MAT_OFF
		elseif p.Name == "Field" then
			-- Поле трогается ВСЕГДА: при выключенных лазерах оно ставит
			-- чужаку метку «вошёл через проём», при включённых — убивает.
			p.CanTouch = true
		end
	end
end

-- Кнопка красится ЦЕЛИКОМ, все три диска: серая — спит, красная — зови,
-- янтарная — держится. Красной одной сердцевины не хватало: с калитки
-- кнопка читалась серой с красной точкой, а не красной.
local function paintPad(plot: Instance, color: Color3)
	local lock = plot:FindFirstChild("Lock")
	if not lock then return end
	local pad, ring, rim = lock:FindFirstChild("Pad"), lock:FindFirstChild("Ring"), lock:FindFirstChild("Rim")
	if pad and pad.Color ~= color then pad.Color = color end
	local light = color:Lerp(Color3.new(1, 1, 1), 0.45)
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.22)
	if ring and ring.Color ~= light then ring.Color = light end
	if rim and rim.Color ~= dark then rim.Color = dark end
end

-- Белый таймер над проёмом. Виден со всей базы: MaxDistance 700 при базе
-- в 465 глубиной. Живёт на перекладине, рядом с табличкой владельца,
-- но ниже её, чтобы имя и срок не налезали друг на друга.
-- Срок пишется во ВТОРОЙ РЯД таблички владельца (Plots.label), а не своим
-- билбордом: два билборда со сдвигом в семь студов с полусотни студов
-- сходились в точку и налезали друг на друга. Нет таблички — нет хозяина,
-- писать некому.
local function tag(plot: Instance): TextLabel?
	local gui = Plots.tag(plot)
	return gui and gui:FindFirstChild("Lock") :: TextLabel?
end

local function clock(sec: number): string
	sec = math.max(0, math.ceil(sec))
	return ("%d:%02d"):format(sec // 60, sec % 60)
end

local PAD_IDLE = Color3.fromRGB(64, 68, 78)

local function repaint(plot: Instance, st)
	local lbl = tag(plot)
	if not st.owner then
		-- Ничейный: поле выключено, кнопка тёмная — нажимать некому.
		paintPad(plot, PAD_IDLE)
		return
	end
	if st.on then
		paintPad(plot, st.held and PAD_HELD or PAD_WAIT)
		if lbl then
			lbl.Text = st.held and "HELD" or clock(st.untilAt - now())
			lbl.TextColor3 = st.held and PAD_HELD or Color3.new(1, 1, 1)
		end
	else
		paintPad(plot, PAD_READY)
		if lbl then
			lbl.Text = st.owner and "OPEN" or ""
			lbl.TextColor3 = PAD_READY
		end
	end
end

----------------------------------------------------------------
-- Состояние
----------------------------------------------------------------
function Defense.locked(plot: Instance): boolean
	local st = stateOf(plot)
	-- Атрибут Owner уже стоит, а такт ещё не включил поле: в это окно
	-- Garden.restore уже строит грядки с подсказками. Считаем закрытым,
	-- пока состояние не догнало атрибут, — иначе первую секунду «запаса
	-- на вход» можно было бы красть у только что вошедшего.
	if st.owner ~= plot:GetAttribute("Owner") then return plot:GetAttribute("Owner") ~= nil end
	return st.on == true
end

function Defense.remaining(plot: Instance): number
	local st = stateOf(plot)
	if not st.on then return 0 end
	return math.max(0, st.untilAt - now())
end

-- Держит ли калитку сам хозяин: он за порогом коридора (с ношей или без)
-- либо несёт семечко. Одно место на тик и на refresh, чтобы не разъехались.
local function heldBy(owner: Player?): boolean
	local character = owner and owner.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	if hrp.Position.Z > Config.threshold then return true end
	return character:GetAttribute("CarryBiome") ~= nil
		and character:GetAttribute("CarryKind") ~= "plant"
end

local function engage(plot: Instance, st, seconds: number)
	st.on = true
	st.held = false
	st.untilAt = now() + seconds
	paintGate(plot, true)
	publish(plot, st)
	repaint(plot, st)
end

local function disengage(plot: Instance, st)
	st.on = false
	st.held = false
	paintGate(plot, false)
	publish(plot, st)
	repaint(plot, st)
end

-- Нажать кнопку. Только когда поле выключено: пока срок идёт, нажимать
-- нечего, и кнопка об этом говорит цветом, а не тостом.
function Defense.lock(player: Player): (boolean, string)
	local plot = Plots.of(player)
	if not plot then return false, "No garden" end
	local st = stateOf(plot)
	if st.on then return false, "Lasers are already on" end
	-- срок — купленный в UPGRADES (Profile.lockSeconds), не константа
	local data = Profile.get(player)
	local seconds = math.max(Config.lock.seconds, (data and data.lockSeconds) or 0)
	engage(plot, st, seconds)
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("Lasers on — %s"):format(clock(seconds)), "good")
	return true, "Locked"
end

-- Ноша доставлена: если срок уже вышел и калитку держала только она —
-- отпускаем сразу, не дожидаясь такта. Зовёт Carry.stow.
function Defense.refresh(player: Player)
	local plot = Plots.of(player)
	if not plot then return end
	local st = stateOf(plot)
	if st.on and st.held and now() >= st.untilAt and not heldBy(player) then
		disengage(plot, st)
		notify(player, "You're home — your gate is open, lock it", "info")
	end
end

----------------------------------------------------------------
-- Поле
----------------------------------------------------------------
local function arm(plot: Instance)
	local gate = plot:FindFirstChild("Gate")
	local field = gate and gate:FindFirstChild("Field")
	if not field or field:GetAttribute("Armed") then return end
	field:SetAttribute("Armed", true)
	field.Touched:Connect(function(hit: BasePart)
		local st = stateOf(plot)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player or player.UserId == st.owner then return end
		if not st.on then
			entered[player.UserId] = plot:GetAttribute("Index")
			return
		end
		local t = os.clock()
		if t - (lastHit[player.UserId] or 0) < 1.0 then return end
		lastHit[player.UserId] = t
		local hum = character:FindFirstChildWhichIsA("Humanoid")
		if hum and hum.Health > 0 then
			-- вспышка лазера на теле — атрибут, рисует каждый клиент (FX.burst);
			-- ставится ДО смерти: с трупа атрибуты уезжают вместе с ним
			character:SetAttribute("HitFx", ("laser||%.3f"):format(workspace:GetServerTimeNow()))
			hum.Health = 0
			notify(player, "Lasers. That garden is locked.", "bad")
		end
	end)
end

----------------------------------------------------------------
-- Такт
----------------------------------------------------------------
-- Кнопка ищется по расстоянию от персонажа, а не Touched: корневая деталь
-- висит в двух с половиной студах над плоским диском и касается его только
-- в прыжке — та же история, что у кругов перед лавками.
local function tick()
	local t = now()
	-- Метка «вошёл» живёт, пока чужак в коробке того же огорода — С ЗАПАСОМ
	-- в восемь студов: поле стоит ровно на грани коробки, и в момент касания
	-- корневая деталь ещё снаружи. Без запаса метка гасла тактом раньше,
	-- чем персонаж входил, и честный вход через проём отбивался.
	for _, player in ipairs(Players:GetPlayers()) do
		local idx = entered[player.UserId]
		if idx then
			local hrp = hrpOf(player)
			local plot
			for _, p in ipairs(Plots.all()) do
				if p:GetAttribute("Index") == idx then plot = p end
			end
			local c = plot and plot:GetAttribute("Center")
			local near = hrp and typeof(c) == "Vector3"
				and math.abs(hrp.Position.X - c.X) <= (plot:GetAttribute("Width") or 150) / 2 + 8
				and math.abs(hrp.Position.Z - c.Z) <= (plot:GetAttribute("Depth") or 90) / 2 + 8
			if not near then entered[player.UserId] = nil end
		end
	end
	for _, plot in ipairs(Plots.all()) do
		local st = stateOf(plot)
		local ownerId = plot:GetAttribute("Owner")
		arm(plot)

		if ownerId ~= st.owner then
			-- Смена хозяина: новому — запас на вход, ушедшему — поле долой.
			st.owner = ownerId
			if ownerId then
				engage(plot, st, Config.lock.joinGrace)
			else
				disengage(plot, st)
			end
			continue
		end
		if not ownerId then continue end

		local owner = Plots.owner(plot)
		if st.on and t >= st.untilAt then
			-- Срок вышел. Хозяин в коридоре — держим; вернулся на базу — открываем.
			if heldBy(owner) then
				if not st.held then
					st.held = true
					publish(plot, st)
				end
			else
				disengage(plot, st)
				if owner then notify(owner, "Your gate is open — go lock it", "bad") end
			end
		end

		-- Кнопка засчитывается, только если хозяин СТОИТ ДОМА несколько
		-- тактов подряд. Координаты персонажа принадлежат клиенту, и читер
		-- из коридора мог бы на один такт «поставить» себя на круг. Это
		-- не защита от читера вообще — движение Roblox не проверяет, — но
		-- один такт превращается в шестьсот миллисекунд вне коридора.
		if owner then
			local hrp = hrpOf(owner)
			st.home = (hrp and Defense.inside(plot, hrp.Position)) and (st.home or 0) + 1 or 0
		end
		if not st.on and owner and (st.home or 0) >= 3 then
			local hrp = hrpOf(owner)
			local lock = plot:FindFirstChild("Lock")
			local spot = lock and lock:GetAttribute("Spot")
			if hrp and typeof(spot) == "Vector3" then
				local d = Vector3.new(hrp.Position.X - spot.X, 0, hrp.Position.Z - spot.Z).Magnitude
				if d <= Config.lock.padRadius and hrp.Position.Y < spot.Y + 12 then
					Defense.lock(owner)
				end
			end
		end

		repaint(plot, st)
	end
end

-- Служебный вход для отладки: подвинуть часы калитки. В игре не зовётся.
function Defense._setUntil(plot: Instance, untilAt: number)
	local st = stateOf(plot)
	if st.on then
		st.untilAt = untilAt
		publish(plot, st)
		repaint(plot, st)
	end
end

-- Служебный вход для отладки: открыть калитку огорода по номеру, чужую тоже.
function Defense._open(index: number)
	for _, plot in ipairs(Plots.all()) do
		if plot:GetAttribute("Index") == index then disengage(plot, stateOf(plot)) end
	end
end

local function watchOwner(plot: Instance)
	if plot:GetAttribute("DefenseWatched") then return end
	plot:SetAttribute("DefenseWatched", true)
	-- Поле включается В ТОТ ЖЕ МОМЕНТ, когда огород выдан, а не на следующем
	-- такте: Garden.restore строит грядки сразу за Plots.of, и двухсот
	-- миллисекунд хватало, чтобы дёрнуть подсказку у ещё открытого проёма.
	plot:GetAttributeChangedSignal("Owner"):Connect(function()
		local st = stateOf(plot)
		local ownerId = plot:GetAttribute("Owner")
		st.owner = ownerId
		if ownerId then engage(plot, st, Config.lock.joinGrace) else disengage(plot, st) end
	end)
end

function Defense.start()
	for _, plot in ipairs(Plots.all()) do
		watchOwner(plot)
		-- Свежий сервер: ничейные огороды стоят с погашенными прутьями
		-- и тёмной кнопкой, а не с «включёнными» лазерами, которые не убивают.
		local st = stateOf(plot)
		st.owner = plot:GetAttribute("Owner")
		if st.owner then engage(plot, st, Config.lock.joinGrace) else disengage(plot, st) end
	end
	Players.PlayerRemoving:Connect(function(player)
		lastHit[player.UserId] = nil
		entered[player.UserId] = nil
	end)
	-- Смерть снимает метку: воскресший у своей калитки внутри чужого огорода
	-- не стоит, а старая метка пустила бы его красть с порога.
	local function hook(player: Player)
		player.CharacterAdded:Connect(function() entered[player.UserId] = nil end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
	task.spawn(function()
		while true do
			task.wait(TICK)
			local ok, err = pcall(tick)
			if not ok then warn("[Defense] " .. tostring(err)) end
		end
	end)
end

return Defense
