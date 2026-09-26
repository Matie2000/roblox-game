--!nonstrict
-- Гир: бита и всё, что против других игроков. Одна вещь — один ответ
-- на одну ситуацию: догнать вора (луч, крюк), остановить (тазер, гром,
-- время), выбить краденое (бита), защитить огород без себя (ловушки),
-- войти незамеченным (плащ).
--
-- Вещи живут обычными Tool-ами с Handle: движок сам приваривает ручку
-- к кисти и сам играет позу «в руке». Это единственное место проекта, где
-- к персонажу приваривается деталь, и оно законное — так устроен каждый
-- меч в Roblox. Цена — по детали на модель в физической сборке, поэтому
-- в модели гира не больше дюжины деталей, все Massless.
--
-- Клиент присылает ОДНО слово — имя вещи. Цель, дальность, конус, место
-- ловушки, откат, деньги — всё считает сервер. Прицела нет намеренно:
-- бьётся ближайший в конусе перед собой, ребёнку целиться не надо.
--
-- Два правила, из-за которых гир не ломает основную игру:
--   * пока несёшь ЧТО УГОДНО — семечко из коридора или краденое, — достать
--     из инвентаря нельзя ничего: Tool, попавший в руки, тут же снимается;
--   * СЕМЕЧКО из рук не выпадает никогда. Несущего можно толкать, вязать
--     и глушить — мешать донести, — но добыча остаётся у него. Выбивается
--     только КРАДЕНОЕ, и только битой; остальной гир вора лишь тормозит.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Audio = require(ReplicatedStorage.Shared.Audio)
local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local ShopList = require(ReplicatedStorage.Shared.Shops)
local FX = require(ReplicatedStorage.Shared.FX)
local GearModels = require(ReplicatedStorage.Shared.GearModels)
local Profile = require(script.Parent.Profile)
local Carry = require(script.Parent.Carry)
local Plots = require(script.Parent.Plots)
local Defense = require(script.Parent.Defense)
local Items = require(script.Parent.Items)

local Gear = {}

local TICK = 0.1
local TRAP_GAP = 6          -- ближе друг к другу ловушки не кладутся
local TRAP_LIFT = 0.15      -- над полом, иначе мерцает

-- userId -> { gearId -> readyAt } по серверным часам
local cool: { [number]: { [string]: number } } = {}
-- ловушки, лежащие в мире: { part, owner = userId, plot, at, radius, armedAt }
local traps: { any } = {}
-- сколько ловушек у игрока В КАРМАНЕ на этом сервере
local charges: { [number]: number } = {}
-- когда игрока последний раз вязала ловушка: вторая подряд не берёт
local trapped: { [number]: number } = {}
-- Ловушка взводится не сразу и не берёт одного дважды подряд. Без этого
-- хозяин ставил бы её под ноги стоящему рядом чужаку, та срабатывала бы
-- на первом же тике, возвращалась в карман — и так по кругу, стан без
-- конца за нулевой откат.
local TRAP_ARM = 1.0
local TRAP_IMMUNE = 6.0

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

local function now(): number
	return workspace:GetServerTimeNow()
end

local function hrpOf(player: Player): BasePart?
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function fxFolder(): Folder
	local map = workspace:FindFirstChild("Map")
	local f = map and map:FindFirstChild("FX")
	if not f and map then
		f = Instance.new("Folder")
		f.Name = "FX"
		f.Parent = map
	end
	return f
end

----------------------------------------------------------------
-- Кто может пострадать
----------------------------------------------------------------
-- Живой, не оплетённый, не на велосипеде. Ноша в руках цели не мешает:
-- несущего семечко толкают и глушат как всех, просто семечко из рук
-- не выпадает. Сидящий неуязвим: бесплатная бита с откатом в секунду
-- сбрасывала бы спящих с тренажёров на аллее всю ночь напролёт.
local function vulnerable(victim: Player, attacker: Player?): boolean
	if victim == attacker then return false end
	local ch = victim.Character
	local hum = ch and ch:FindFirstChildWhichIsA("Humanoid")
	if not ch or not hum or hum.Health <= 0 then return false end
	if ch:GetAttribute("Rooted") then return false end
	if hum.SeatPart ~= nil or hum.Sit then return false end
	-- КРЕПОСТИ БОЛЬШЕ НЕТ (16 сентября 2026, ночь; владелец: «чтобы на игрока
	-- на огороде, когда он стоит за лазерами, тоже работали гиры и оружия»).
	-- Прежде хозяин за включёнными лазерами был неуязвим снаружи, а сам
	-- доставал только вошедших к нему; цена снятия известна: крюк из-за
	-- калитки тащит прохожего в поле лазеров, гром сквозь стекло достаёт
	-- хозяина у кнопки. Владелец это выбрал. Ловушки, как и раньше, берут
	-- только тех, кто внутри коробки огорода (placeTrap / такт ловушек).
	return true
end

-- Ближайший подходящий в конусе перед собой. cone — половина угла в градусах.
-- Направление конуса — взгляд камеры стрелка, если клиент прислал (Gear.use
-- кладёт его в aimDir на время вызова), иначе взгляд персонажа. Дальность
-- всегда от корня персонажа: где стоит камера — не важно.
local aimDir: { [number]: Vector3 } = {}
local function target(attacker: Player, range: number, cone: number, extra: ((Player) -> boolean)?): Player?
	local me = hrpOf(attacker)
	if not me then return nil end
	local look = aimDir[attacker.UserId] or me.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
	local best, bestD = nil, math.huge
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= attacker and vulnerable(other, attacker) and (not extra or extra(other)) then
			local hrp = hrpOf(other)
			if hrp then
				local d = hrp.Position - me.Position
				local dist = d.Magnitude
				if dist <= range and dist < bestD then
					local dir = Vector3.new(d.X, 0, d.Z)
					local ang = dir.Magnitude > 0.5 and math.deg(math.acos(math.clamp(dir.Unit:Dot(flat), -1, 1))) or 0
					if ang <= cone then best, bestD = other, dist end
				end
			end
		end
	end
	return best
end

----------------------------------------------------------------
-- Эффекты
----------------------------------------------------------------
-- Всё через атрибуты на персонаже и Carry.refresh: скорость по-прежнему
-- считается в одном месте, а клиент по тем же атрибутам рисует картинку.
local function refreshLater(player: Player, seconds: number)
	task.delay(seconds + 0.05, function()
		if player.Parent then Carry.refresh(player) end
	end)
end

function Gear.stun(victim: Player, seconds: number)
	local ch = victim.Character
	if not ch then return end
	local until_ = math.max(ch:GetAttribute("StunUntil") or 0, now() + seconds)
	ch:SetAttribute("StunUntil", until_)
	Carry.refresh(victim)
	refreshLater(victim, until_ - now())
end

function Gear.slow(victim: Player, mult: number, seconds: number)
	local ch = victim.Character
	if not ch then return end
	ch:SetAttribute("SlowUntil", now() + seconds)
	ch:SetAttribute("SlowMult", mult)
	Carry.refresh(victim)
	refreshLater(victim, seconds)
end

-- Толчок. Персонажем владеет клиент, поэтому скорость ему ставит ОН — по
-- нашему сообщению. Подделанный клиент может толчок проигнорировать,
-- поэтому сверху всегда лежит короткий серверный стан: удар стоит хоть
-- чего-то в любом случае.
--
-- Число подобрано под дальность: при вертикальной 35 полёт длится 0.357 с,
-- значит горизонтальная = дальность / 0.357.
--
-- `dir` — направление толчка; без него — от `from`, как у грома.
local function knock(victim: Player, from: Vector3, studs: number, dir: Vector3?, stun: number?)
	local hrp = hrpOf(victim)
	if not hrp then return end
	local flat = dir
	if not flat then
		local d = hrp.Position - from
		flat = Vector3.new(d.X, 0, d.Z)
	end
	flat = flat.Magnitude > 0.5 and flat.Unit or Vector3.new(0, 0, 1)
	Net.event("Knock"):FireClient(victim, flat * (studs / 0.357) + Vector3.new(0, 35, 0))
	Gear.stun(victim, stun or ShopList.bat.stun)
end

-- БИТА БЬЁТ ВБОК, а не от себя (владелец, сентябрь 2026: «если бежишь
-- за ним с семечком и бьёшь, он отлетает вперёд — ты его сам подкидываешь
-- дальше; пусть отлетает влево или вправо»). Сторона — та, в которую
-- цель уже смещена от взгляда бьющего; стоит ровно перед носом — монетка.
local function knockAside(by: Player, victim: Player, studs: number)
	local me, hrp = hrpOf(by), hrpOf(victim)
	if not me or not hrp then return end
	local right = me.CFrame.RightVector
	right = Vector3.new(right.X, 0, right.Z)
	right = right.Magnitude > 0.1 and right.Unit or Vector3.new(1, 0, 0)
	local off = hrp.Position - me.Position
	local side = Vector3.new(off.X, 0, off.Z):Dot(right)
	if math.abs(side) < 1 then side = (math.random() < 0.5) and -1 or 1 end
	knock(victim, me.Position, studs, right * (side > 0 and 1 or -1))
end

-- ПРИТЯНУТЬ ВПЛОТНУЮ (владелец: «крюк тянет максимально близко, чтобы
-- ударить битой»). Тот же толчок, только к себе: заказ на 35 % больше
-- дистанции — трение при приземлении съедает около трети (замер: заказ
-- 25 — пролёт 18), а лишнее гасит столкновение с самим ловцом. Стан
-- после крюка дольше удара: притянутый должен успеть получить битой.
local PULL_STUN = 0.9
local function pull(victim: Player, to: Vector3)
	local hrp = hrpOf(victim)
	if not hrp then return end
	local d = to - hrp.Position
	local flat = Vector3.new(d.X, 0, d.Z)
	local dist = flat.Magnitude * 1.35 + 1.5
	flat = flat.Magnitude > 0.5 and flat.Unit or Vector3.new(0, 0, 1)
	Net.event("Knock"):FireClient(victim, flat * math.min(dist / 0.357, 200) + Vector3.new(0, 35, 0))
	Gear.stun(victim, PULL_STUN)
end

-- Краденое выпадает из рук и уезжает хозяину. Семечко — никогда: удар
-- по несущему семечко только толкает.
local function dropStolen(victim: Player, by: Player)
	local slot = Carry.holding(victim)
	if not slot or slot.kind ~= "plant" then return end
	local mine = slot.from == by.UserId
	local back = Carry.drop(victim)
	notify(victim, ("%s knocked the plant out of your hands"):format(by.DisplayName), "bad")
	-- Хозяину о возврате уже сказал Garden.returnStolen; второй тост
	-- про «чужого хозяина» читался бы ошибкой.
	if not mine then
		notify(by, back and "The plant went back to its owner" or "The plant was knocked loose", "good")
	end
end

----------------------------------------------------------------
-- Картинка эффектов: ленты и вспышки, ни одной детали (FX.luau).
-- Прежние неоновые цилиндры, столб молнии и диск остановки времени
-- сняты вместе с этим.
----------------------------------------------------------------
-- Луч от стрелка к цели: лента с текстурой между торсами (FX.link),
-- сервер строит, видят все, гибнет сама.
local function beam(attacker: Player, victim: Player, kind: string)
	local a = attacker.Character and attacker.Character:FindFirstChild("UpperTorso")
	local b = victim.Character and victim.Character:FindFirstChild("UpperTorso")
	if a and b then FX.link(a, b, kind) end
end

-- Вспышка на персонаже — атрибут HitFx «вид|цвет|время»: каждый клиент
-- рисует её у себя по FX.burst (Emit() с сервера не реплицируется,
-- а атрибут доезжает до всех один раз и не тратит ни одной детали).
local function hitFxOn(ch: Model, kind: string, color: Color3?)
	local c = color and ("%d,%d,%d"):format(color.R * 255, color.G * 255, color.B * 255) or ""
	ch:SetAttribute("HitFx", ("%s|%s|%.3f"):format(kind, c, now()))
end

local function hitFx(victim: Player, kind: string, color: Color3?)
	local ch = victim.Character
	if not ch then return end
	hitFxOn(ch, kind, color)
end
Gear.hitFx = hitFx

----------------------------------------------------------------
-- Ловушки
----------------------------------------------------------------
local function trapCharges(player: Player): number
	local c = charges[player.UserId]
	if c == nil then
		local spec = ShopList.gearSpec("trap")
		c = spec and spec.charges or 3
		charges[player.UserId] = c
	end
	return c
end

local function trapTool(player: Player): Tool?
	local bag = player:FindFirstChildOfClass("Backpack")
	local ch = player.Character
	for _, holder in ipairs({ bag, ch }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("Gear") == "trap" then return t end
			end
		end
	end
	return nil
end

local function paintTrapTool(player: Player)
	local t = trapTool(player)
	if t then t:SetAttribute("Charges", trapCharges(player)) end
end

local function removeTrap(i: number)
	local t = traps[i]
	if not t then return end
	if t.part then t.part:Destroy() end
	table.remove(traps, i)
end

-- Все ловушки игрока обратно в карман: вышел с сервера или переложил.
local function recallTraps(player: Player)
	for i = #traps, 1, -1 do
		if traps[i].owner == player.UserId then removeTrap(i) end
	end
	charges[player.UserId] = nil
	paintTrapTool(player)
end

local function placeTrap(player: Player): (boolean, string)
	local spec = ShopList.gearSpec("trap")
	if trapCharges(player) <= 0 then return false, "No traps left — wait for one to spring" end
	local plot = Plots.of(player)
	local hrp = hrpOf(player)
	if not plot or not hrp then return false, "You need a garden first" end
	-- Только в СВОЁМ огороде: ловушка защищает дом, а не аллею.
	if not Defense.inside(plot, hrp.Position) then return false, "Traps go inside your own garden" end
	for _, t in ipairs(traps) do
		if t.owner == player.UserId and (t.at - hrp.Position).Magnitude < TRAP_GAP then
			return false, "Too close to another trap — step over"
		end
	end
	-- На пол лучом: земля грядки и дорожка на разной высоте.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, fxFolder() }
	local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -12, 0), params)
	local y = hit and hit.Position.Y or (hrp.Position.Y - 3)
	local at = Vector3.new(hrp.Position.X, y + TRAP_LIFT, hrp.Position.Z)

	local model = GearModels.trapWorld(spec.color)
	model:PivotTo(CFrame.new(at))
	model:SetAttribute("Owner", player.UserId)
	model.Parent = fxFolder()
	table.insert(traps, { part = model, owner = player.UserId, plot = plot, at = at, radius = spec.radius, armedAt = now() + TRAP_ARM })
	charges[player.UserId] = trapCharges(player) - 1
	paintTrapTool(player)
	Audio.world("gear_trap", at)
	return true, ("Trap set  ·  %d left"):format(charges[player.UserId])
end

local function tickTraps()
	for i = #traps, 1, -1 do
		local t = traps[i]
		if not t.part.Parent then
			table.remove(traps, i)
		else
			local owner = Players:GetPlayerByUserId(t.owner)
			if not owner then
				removeTrap(i)
			elseif now() >= t.armedAt then
				for _, other in ipairs(Players:GetPlayers()) do
					if other ~= owner and vulnerable(other, nil) and (trapped[other.UserId] or 0) + TRAP_IMMUNE <= now() then
						local hrp = hrpOf(other)
						-- Радиус обрезан коробкой огорода: ловушка у стекла
						-- не должна брать прохожего с аллеи.
						if hrp and Defense.inside(t.plot, hrp.Position) then
							local d = hrp.Position - t.at
							if math.abs(d.Y) < 6 and Vector3.new(d.X, 0, d.Z).Magnitude <= t.radius then
								trapped[other.UserId] = now()
								local spec = ShopList.gearSpec("trap")
								Gear.stun(other, spec.seconds)
								Audio.world("gear_zap", t.at)
								hitFx(other, "trap")
								removeTrap(i)
								charges[owner.UserId] = math.min(spec.charges, trapCharges(owner) + 1)
								paintTrapTool(owner)
								notify(other, ("Stuck in %s's glue trap"):format(owner.DisplayName), "bad")
								notify(owner, ("%s stepped in your trap — it's back in your pocket"):format(other.DisplayName), "good")
								break
							end
						end
					end
				end
			end
		end
	end
end

----------------------------------------------------------------
-- Использование
----------------------------------------------------------------
local function ready(player: Player, id: string): number
	local c = cool[player.UserId]
	return c and c[id] or 0
end

local function setCool(player: Player, id: string, seconds: number)
	cool[player.UserId] = cool[player.UserId] or {}
	local at = now() + seconds
	cool[player.UserId][id] = at
	local tool = Gear.tool(player, id)
	if tool then tool:SetAttribute("ReadyAt", at) end
end

local USE = {}

function USE.bat(player: Player, data)
	local stats = ShopList.batStats(data.batLevel)
	local me = hrpOf(player)
	if not me then return false, "" end
	-- Замах: атрибут с серверным временем, каждый клиент крутит бейсбольный
	-- замах у себя по кадрам BatPose (штатный toolslash снят вместе
	-- с горизонтальным хватом).
	local character = player.Character
	if character then character:SetAttribute("Swing", now()) end
	Audio.world("gear_swing", me.Position)
	local victim = target(player, stats.range, 85)
	if not victim then return true, "" end
	local vh = hrpOf(victim)
	Audio.world("gear_hit", vh and vh.Position or me.Position)
	hitFx(victim, "bat", FX.batColor(data.batLevel))
	dropStolen(victim, player)
	knockAside(player, victim, stats.knock)
	return true, ""
end

function USE.ray(player: Player, data, spec)
	local me = hrpOf(player)
	local victim = target(player, spec.range, spec.cone)
	if not victim or not me then return false, "" end
	local vh = hrpOf(victim)
	beam(player, victim, "ray")
	Audio.world("gear_zap", vh.Position)
	hitFx(victim, "ray")
	Gear.slow(victim, spec.slow, spec.seconds)
	notify(victim, ("%s slowed you down"):format(player.DisplayName), "bad")
	return true, ("Slowed %s"):format(victim.DisplayName)
end

function USE.trap(player: Player)
	return placeTrap(player)
end

function USE.taser(player: Player, data, spec)
	local me = hrpOf(player)
	local victim = target(player, spec.range, spec.cone)
	if not victim or not me then return false, "" end
	local vh = hrpOf(victim)
	beam(player, victim, "taser")
	Audio.world("gear_zap", vh.Position)
	hitFx(victim, "taser")
	Gear.stun(victim, spec.seconds)
	notify(victim, ("%s tased you"):format(player.DisplayName), "bad")
	return true, ("Zapped %s"):format(victim.DisplayName)
end

function USE.grapple(player: Player, data, spec)
	local me = hrpOf(player)
	local victim = target(player, spec.range, spec.cone)
	if not victim or not me then return false, "" end
	local vh = hrpOf(victim)
	beam(player, victim, "grapple")
	Audio.world("gear_hit", vh.Position)
	hitFx(victim, "grapple")
	pull(victim, me.Position)
	notify(victim, ("%s hooked you"):format(player.DisplayName), "bad")
	return true, ("Hooked %s"):format(victim.DisplayName)
end

----------------------------------------------------------------
-- Поменяться местами
----------------------------------------------------------------
-- Оба переезжают серверным PivotTo: персонажем владеет клиент, но
-- CFrame, записанный сервером, он принимает — так ходят Plots.sendHome
-- и кнопки SHOPS/GARDEN (Shops.teleport) на бегущем персонаже.
--
-- Что тут ломалось и чем закрыто (17 сентября 2026, владелец: «почини
-- предмет, который свапает местами»):
--   * СЕДОК. Gear.use не смотрит, сидит ли стрелок, а PivotTo тянет всё,
--     что приварено к персонажу, — с велосипеда посох увозил бы тренажёр
--     через полкарты (та же яма, что была у кнопки телепорта). Теперь
--     с седла посох отвечает отказом.
--   * СТОЛКНОВЕНИЕ В ТОЧКЕ НАЗНАЧЕНИЯ. У каждого клиента чужой персонаж
--     рисуется по физике его хозяина с задержкой в пинг: на экране
--     стрелка жертва ещё стоит там, куда стрелок только что приехал,
--     и капсулы гуманоидов расталкивают его — на девфоруме это
--     известная причина «PivotTo двух персонажей сработал криво»,
--     лекарство то же: снять столкновение между ними. На время обмена
--     детали обоих уходят в группу SWAP_GROUP, которая сама с собой
--     не сталкивается; с миром и остальными — как прежде. Назад через
--     SWAP_GHOST секунд.
--   * ИНЕРЦИЯ. Телепорт CFrame скорость сборки не гасит: на 300 студах
--     в секунду персонаж прибывает с полным ходом и до того, как
--     гуманоид с WalkSpeed 0 его затормозит, уезжает от точки обмена.
--     Настоящий тормоз — стан: оба получают WalkSpeed 0 ДО PivotTo,
--     и гуманоид на земле гасит ход за кадр-два. Обнуление скорости
--     с сервера — только для манекена и на всякий случай: персонажем
--     владеет клиент, и серверная скорость до него не доезжает
--     (правило проекта, см. «Толчок ставит КЛИЕНТ жертвы»).
--   * МОЛЧАЛИВЫЙ ПРОМАХ. Промах гира молчит намеренно (табличка не должна
--     закрывать экран), но у посоха есть отказ, который читается
--     поломкой: цель стоит в конусе, а не берётся, потому что несёт
--     семечко или краденое. Такой отказ называется вслух.
--   * ВЫРОЖДЕННЫЙ lookAt: двое на одной вертикали дают NaN во всей
--     раме. Ближе полустуда по горизонтали — поворот свой прежний.
--   * ПОВТОР. Через SWAP_RECHECK сервер сверяет ПО ГОРИЗОНТАЛИ, стоит ли
--     тело ТАМ, ГДЕ СТОЯЛО: ближе SWAP_SLIP к исходной точке и дальше
--     SWAP_SLIP от цели (клиент отбросил CFrame — редкий, но описанный
--     на девфоруме случай) — PivotTo кладётся ещё раз, один. Сверять
--     «далеко ли от цели» нельзя: принявший телепорт прибывает с полным
--     ходом (серверное обнуление скорости до владельца не доезжает), и на
--     300 студах в секунду за четверть секунды по инерции уезжает от точки
--     на 10–15 студов — такой повтор дёргал бы его назад. Сдвиг с исходной
--     точки телепорт и выдаёт: стан (WalkSpeed 0) шагнуть не даёт.
--     Вертикаль не сверяется — прибывший в воздух честно падает.
--
-- Движение — Gear.swapWith: одно на боевой USE.swap и на Debug `swaptest`
-- с манекеном, чтобы путь PivotTo проверялся и без второго игрока.
local SWAP_GROUP = "SwapGhost"
local SWAP_GHOST = 0.6
local SWAP_RECHECK = 0.25
local SWAP_SLIP = 8
local swapGroupReady = false

local function registerSwapGroup()
	local PhysicsService = game:GetService("PhysicsService")
	local ok = pcall(function()
		if not PhysicsService:IsCollisionGroupRegistered(SWAP_GROUP) then
			PhysicsService:RegisterCollisionGroup(SWAP_GROUP)
		end
		PhysicsService:CollisionGroupSetCollidable(SWAP_GROUP, SWAP_GROUP, false)
	end)
	swapGroupReady = ok
	if not ok then
		warn("[Gear] collision group for swap not registered — swapping bodies will collide")
	end
end

-- Детали обоих в группу без самостолкновения; назад — через срок,
-- и только те, что трогали (в этом проекте у персонажа группа Default
-- у всех, но чужую трогать всё равно нельзя).
local function ghostPair(a: Model, b: Model)
	if not swapGroupReady then return end
	local touched = {}
	for _, m in ipairs({ a, b }) do
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") and d.CollisionGroup == "Default" then
				d.CollisionGroup = SWAP_GROUP
				table.insert(touched, d)
			end
		end
	end
	task.delay(SWAP_GHOST, function()
		for _, d in ipairs(touched) do
			if d.Parent and d.CollisionGroup == SWAP_GROUP then
				d.CollisionGroup = "Default"
			end
		end
	end)
end

-- Рама «встать в at лицом к toward», горизонтально; двое на одной
-- вертикали — поворот берётся из keep.
local function standing(at: Vector3, toward: Vector3, keep: CFrame): CFrame
	local d = Vector3.new(toward.X - at.X, 0, toward.Z - at.Z)
	if d.Magnitude < 0.5 then return keep.Rotation + at end
	return CFrame.lookAt(at, at + d)
end

-- Само перемещение: a встаёт туда, где стоял b, лицом к своему прежнему
-- месту, b — наоборот. Возвращает, куда должен был встать каждый.
local function swapPlaces(a: Model, b: Model): (CFrame?, CFrame?)
	local ra = a:FindFirstChild("HumanoidRootPart")
	local rb = b:FindFirstChild("HumanoidRootPart")
	if not (ra and rb and ra:IsA("BasePart") and rb:IsA("BasePart")) then return nil, nil end
	local ca, cb = ra.CFrame, rb.CFrame
	local toA = standing(cb.Position, ca.Position, ca)
	local toB = standing(ca.Position, cb.Position, cb)
	ghostPair(a, b)
	-- до клиента-владельца это не доедет (см. шапку раздела) — тормозит стан
	ra.AssemblyLinearVelocity, rb.AssemblyLinearVelocity = Vector3.zero, Vector3.zero
	a:PivotTo(toA)
	b:PivotTo(toB)
	local function flat(v: Vector3): number
		return Vector3.new(v.X, 0, v.Z).Magnitude
	end
	task.delay(SWAP_RECHECK, function()
		for _, q in ipairs({ { a, ra, ca.Position, toA }, { b, rb, cb.Position, toB } }) do
			local model, root, from, to = q[1], q[2], q[3], q[4]
			if root.Parent == model and model.Parent then
				-- так и стоит на исходной точке и не у цели — клиент CFrame не принял;
				-- уехавший от исходной точки телепорт принял, даже если по инерции
				-- проскользил дальше SWAP_SLIP от цели — его не трогать
				local stayed = flat(root.Position - from) < SWAP_SLIP
				local arrived = flat(root.Position - to.Position) < SWAP_SLIP
				if stayed and not arrived then
					root.AssemblyLinearVelocity = Vector3.zero
					model:PivotTo(to)
				end
			end
		end
	end)
	return toA, toB
end

-- Стрелок в седле: PivotTo увёз бы велосипед вместе с ним.
local function seated(player: Player): boolean
	local ch = player.Character
	local hum = ch and ch:FindFirstChildWhichIsA("Humanoid")
	return hum ~= nil and (hum.SeatPart ~= nil or hum.Sit)
end

-- Обмен стрелка с чужим телом: стан, эффекты и перемещение. `other` —
-- игрок-жертва (стан и тост ему), у манекена его нет.
function Gear.swapWith(player: Player, body: Model, other: Player?, seconds: number?): (boolean, string)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildWhichIsA("Humanoid")
	if not (ch and hum and hrpOf(player)) then return false, "" end
	if seated(player) then return false, "Not from the saddle" end
	local vh = body:FindFirstChild("HumanoidRootPart")
	if not vh or not vh:IsA("BasePart") then return false, "" end
	local hold = seconds or 0.5
	local at = ch:FindFirstChild("UpperTorso")
	local bt = body:FindFirstChild("UpperTorso")
	if at and bt and at:IsA("BasePart") and bt:IsA("BasePart") then
		FX.link(at, bt, "swap")
	end
	Audio.world("gear_zap", vh.Position)
	-- вспышка на обоих: порталы висят на торсах и переезжают с ними,
	-- то есть загораются ровно в двух точках обмена
	hitFxOn(body, "swap")
	hitFxOn(ch, "swap")
	if other then
		Gear.stun(other, hold)
	end
	Gear.stun(player, hold)
	local toA = swapPlaces(ch, body)
	if not toA then return false, "" end
	return true, ""
end

function USE.swap(player: Player, _, spec)
	-- отказ с седла — ДО поиска цели: без цели промах молчит, и седок
	-- не понял бы, почему посох не работает
	if seated(player) then return false, "Not from the saddle" end
	local victim = target(player, spec.range, spec.cone, function(other)
		return Carry.holding(other) == nil
	end)
	if not victim then
		-- в конусе есть кто-то, но с ношей: сказать, кто и почему, иначе
		-- «нажал — ничего» читается сломанным посохом
		local carrier = target(player, spec.range, spec.cone)
		if carrier then
			return false, ("%s is carrying something — no swap"):format(carrier.DisplayName)
		end
		return false, ""
	end
	if not victim.Character then return false, "" end
	local ok, why = Gear.swapWith(player, victim.Character, victim, spec.seconds)
	if not ok then return false, why end
	notify(victim, ("%s swapped places with you"):format(player.DisplayName), "bad")
	return true, ("Swapped with %s"):format(victim.DisplayName)
end

function USE.cloak(player: Player, data, spec)
	local ch = player.Character
	if not ch then return false, "" end
	ch:SetAttribute("CloakUntil", now() + spec.seconds)
	hitFx(player, "cloak")
	local me = hrpOf(player)
	if me then Audio.world("gear_cloak", me.Position) end
	return true, ("Invisible for %d s"):format(spec.seconds)
end

function USE.thunder(player: Player, data, spec)
	local me = hrpOf(player)
	local victim = target(player, spec.range, spec.cone)
	if not victim or not me then return false, "" end
	local vh = hrpOf(victim)
	Audio.world("gear_thunder", vh.Position)
	hitFx(victim, "thunder")
	Gear.stun(victim, spec.seconds)
	knock(victim, me.Position, spec.knock)
	notify(victim, ("%s called thunder on you"):format(player.DisplayName), "bad")
	return true, ("Struck %s"):format(victim.DisplayName)
end

function USE.timestop(player: Player, data, spec)
	local me = hrpOf(player)
	if not me then return false, "" end
	hitFx(player, "timestop")
	Audio.world("gear_stop", me.Position)
	local n = 0
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and vulnerable(other, player) then
			local hrp = hrpOf(other)
			if hrp and (hrp.Position - me.Position).Magnitude <= spec.range then
				Gear.stun(other, spec.seconds)
				-- у каждого накрытого свой часовой круг под ногами (FX.HITS.frozen);
				-- купол и ударная волна — на заклинателе
				hitFx(other, "frozen")
				Net.event("Frozen"):FireClient(other, spec.seconds)
				notify(other, ("%s stopped time"):format(player.DisplayName), "bad")
				n += 1
			end
		end
	end
	return true, n > 0 and ("Time stopped for %d"):format(n) or "Time stopped — nobody around"
end

function Gear.use(player: Player, id: string, look: Vector3?): (boolean, string)
	local data = Profile.get(player)
	if type(id) ~= "string" or not data then return false, "bad request" end
	-- взгляд камеры с клиента: только направление, только конус; подделка
	-- даёт лишь «прицелиться не поворачиваясь» — дальность она не трогает
	if typeof(look) == "Vector3" and look.Magnitude > 0.5 and look.Magnitude < 2 and look == look then
		aimDir[player.UserId] = look.Unit
	else
		aimDir[player.UserId] = nil
	end
	local ch = player.Character
	local hum = ch and ch:FindFirstChildWhichIsA("Humanoid")
	if not ch or not hum or hum.Health <= 0 then return false, "" end
	if Carry.incapacitated(ch) then return false, "You cannot move a finger" end
	-- Руки заняты — ничего. Правило общее для семечка и краденого.
	if Carry.holding(player) then return false, "Your hands are full" end

	-- снаряд не «применяется»: приседание считает Lifts по такту
	if id == "lift" then return false, "" end
	local spec = id ~= "bat" and ShopList.gearSpec(id) or nil
	if id ~= "bat" and not (spec and data.gear and data.gear[id]) then return false, "You do not own that" end
	local handler = USE[id]
	if not handler then return false, "bad request" end

	local cd = id == "bat" and ShopList.bat.cooldown or spec.cooldown
	-- Промах и откат МОЛЧАТ (владелец: «табличка прокает слишком часто,
	-- когда не попадаешь, и закрывает весь экран»). Тост остаётся только
	-- за попадание — своё и по тебе. Откат и так виден тенью на слоте.
	local left = ready(player, id) - now()
	if left > 0 then return false, "" end

	local ok, msg = handler(player, data, spec)
	-- Промах по пустоте ничего не стоит: откат идёт только за применение.
	-- Бита — исключение, замах есть замах.
	if ok or id == "bat" then
		if cd > 0 then setCool(player, id, cd) end
	end
	if msg and msg ~= "" then notify(player, msg, ok and "good" or "bad") end
	return ok, msg
end

----------------------------------------------------------------
-- Выдача
----------------------------------------------------------------
function Gear.tool(player: Player, id: string): Tool?
	local bag = player:FindFirstChildOfClass("Backpack")
	local ch = player.Character
	for _, holder in ipairs({ bag, ch }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("Gear") == id then return t end
			end
		end
	end
	return nil
end

local function makeTool(player: Player, id: string, data): Tool
	-- Снаряд (Lifts): Tool без деталей — в руках ничего не приваривается,
	-- модель на плечах рисует клиент (Lifting.luau) по атрибутам персонажа
	if id == "lift" then
		local spec = ShopList.lift(data.lift or 0) or ShopList.lifts[1]
		local tool = Instance.new("Tool")
		tool.Name = spec.name
		tool.RequiresHandle = false
		tool.CanBeDropped = false
		tool.ManualActivationOnly = true
		tool.ToolTip = "Hold it on the base to squat — you can't walk while holding it"
		tool:SetAttribute("Gear", "lift")
		tool:SetAttribute("Lift", spec.id)
		tool:SetAttribute("LiftKey", spec.key)
		return tool
	end
	local spec = ShopList.gearSpec(id)
	local tool = Instance.new("Tool")
	tool.Name = id == "bat" and "Bat" or spec.name
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.ManualActivationOnly = false
	tool:SetAttribute("Gear", id)
	tool:SetAttribute("ReadyAt", ready(player, id))
	if id == "bat" then
		tool:SetAttribute("Level", data.batLevel or 0)
		GearModels.bat(tool, data.batLevel or 0)
	else
		GearModels[id](tool)
	end
	if id == "trap" then tool:SetAttribute("Charges", trapCharges(player)) end
	return tool
end

-- Полка вещей пересобирается по профилю, как Items.sync: чего нет —
-- добавляется, чего больше нет — снимается. Бита всегда первая.
function Gear.give(player: Player)
	local data = Profile.get(player)
	local bag = player:FindFirstChildOfClass("Backpack")
	if not data or not bag then return end
	-- Убранное в быстрый рюкзак (gearStowed) Tool-ом не выдаётся: слот
	-- свободен, вещь лежит в сетке рюкзака и вернётся переносом обратно.
	local stowed = data.gearStowed or {}
	local want = { bat = not stowed.bat, lift = not stowed.lift }
	for _, g in ipairs(ShopList.gear) do
		if data.gear and data.gear[g.id] and not stowed[g.id] then want[g.id] = true end
	end
	local have = {}
	for _, holder in ipairs({ bag, player.Character }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				local id = t:IsA("Tool") and t:GetAttribute("Gear")
				if id then
					-- Бита пересобирается на новом уровне: у неё меняется модель.
					if not want[id] or (id == "bat" and t:GetAttribute("Level") ~= (data.batLevel or 0))
						or (id == "lift" and t:GetAttribute("Lift") ~= (data.lift or 0)) then
						t:Destroy()
					else
						have[id] = t
					end
				end
			end
		end
	end
	if want.bat and not have.bat then makeTool(player, "bat", data).Parent = bag end
	if want.lift and not have.lift then makeTool(player, "lift", data).Parent = bag end
	for _, g in ipairs(ShopList.gear) do
		if want[g.id] and not have[g.id] then
			makeTool(player, g.id, data).Parent = bag
		end
	end
	paintTrapTool(player)
end

-- Убрать вещь из слотов в быстрый рюкзак и вернуть обратно. Владелец:
-- «чтобы верхние слоты можно было перетягивать — гиры, биты, лазеры —
-- точно так же, как и растения». Бита тоже убирается: правило «бита
-- всегда при себе» держалось только тем, что у неё не было куда уйти.
function Gear.stow(player: Player, id: string, on: boolean): (boolean, string)
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	local owned = id == "bat" or id == "lift" or (data.gear and data.gear[id])
	if not owned then return false, "You don't own that" end
	data.gearStowed = data.gearStowed or {}
	if on then
		if data.gearStowed[id] then return false, "Already put away" end
		data.gearStowed[id] = true
	else
		if not data.gearStowed[id] then return false, "Already in your slots" end
		if Items.equippedCount(player) >= Items.hotbar then
			return false, ("Slots are full — %d/%d"):format(Items.hotbar, Items.hotbar)
		end
		data.gearStowed[id] = nil
	end
	-- Из руки снимаем сами: Gear.give уничтожит Tool, но гуманоид ещё кадр
	-- считает, что держит вещь.
	local character = player.Character
	local hum = character and character:FindFirstChildWhichIsA("Humanoid")
	if on and hum then hum:UnequipTools() end
	Gear.give(player)
	Profile.push(player)
	local spec = ShopList.gearSpec(id)
	local liftSpec = id == "lift" and ShopList.lift(data.lift or 0) or nil
	local name = spec and spec.name or liftSpec and liftSpec.name or (id == "bat" and "Bat" or id)
	return true, on and (name .. " is in your backpack") or (name .. " is in your slots")
end

----------------------------------------------------------------
-- Покупки: зовёт Shops по имени прилавка
----------------------------------------------------------------
function Gear.buyBat(player: Player)
	local data = Profile.get(player)
	if not data then return end
	local cost = ShopList.batCost(data.batLevel)
	if not cost then
		notify(player, "Your bat is maxed out", "bad")
		return
	end
	if data.money < cost then
		notify(player, ("Need $%s for bat level %d"):format(Seeds.cash(cost), (data.batLevel or 0) + 1), "bad")
		return
	end
	data.money -= cost
	data.batLevel = (data.batLevel or 0) + 1
	Profile.push(player)
	Gear.give(player)
	Net.event("Sound"):FireClient(player, "buy")
	local st = ShopList.batStats(data.batLevel)
	notify(player, ("Bat level %d  ·  reach %d, knock %d"):format(data.batLevel, st.range, st.knock), "good")
end

-- Растение в уплату (17 сентября 2026; владелец: «на гиры требовало ещё
-- определённое растение, оно убирается из инвентаря, как и деньги»):
-- порода из spec.plant, мутация и размер любые. Берётся самый дешёвый
-- экземпляр — сначала со склада, из слотов только если на складе нет.
local function plantFor(player: Player, spec)
	local need = spec.plant
	if not need then return nil, nil end
	local data = Profile.get(player)
	local best, bestKey
	for _, item in ipairs(data and data.items or {}) do
		if item.kind == "plant" and item.biome == need[1] and item.slot == need[2] then
			local key = Seeds.sellValue(item.biome, item.slot, item.mutation, item.size)
				+ (item.stored == false and 1e15 or 0)
			if not best or key < bestKey then
				best, bestKey = item, key
			end
		end
	end
	local info = Seeds.info(need[1], need[2])
	return best, info and info.label or "plant"
end

function Gear.buy(player: Player, id: string)
	local data = Profile.get(player)
	local spec = ShopList.gearSpec(id)
	if not data or not spec then return end
	data.gear = data.gear or {}
	if data.gear[id] then
		notify(player, ("You already own the %s"):format(spec.name), "bad")
		return
	end
	local plant, plantName = plantFor(player, spec)
	if data.money < spec.cost then
		notify(player, ("Need $%s for the %s"):format(Seeds.cash(spec.cost), spec.name), "bad")
		return
	end
	if spec.plant and not plant then
		notify(player, ("The %s also costs a %s — grow one and bring it here"):format(spec.name, plantName), "bad")
		return
	end
	-- сначала растение: Items.take сам синхронизирует Tool-ы и шлёт слепок
	if plant then
		local took = Items.take(player, plant.uid)
		if not took then
			notify(player, ("That %s is gone"):format(plantName), "bad")
			return
		end
	end
	data.money -= spec.cost
	data.gear[id] = true
	Profile.push(player)
	Gear.give(player)
	Net.event("Sound"):FireClient(player, "buy")
	if plant then
		notify(player, ("Bought the %s for $%s and a %s"):format(spec.name, Seeds.cash(spec.cost), plantName), "good")
	else
		notify(player, ("Bought the %s"):format(spec.name), "good")
	end
end

----------------------------------------------------------------
function Gear.start()
	registerSwapGroup()
	-- Шаблоны гира клиенту тоже нужны — для миниатюр убранного в рюкзак:
	-- Tool-а у такой вещи нет, а рисовать её надо той же моделью.
	local store = ServerStorage:FindFirstChild("GearMeshes")
	if store and not ReplicatedStorage:FindFirstChild("GearMeshes") then
		local copy = store:Clone()
		copy.Parent = ReplicatedStorage
	end
	Net.fn("StowGear").OnServerInvoke = function(player, id, on)
		if type(id) ~= "string" or type(on) ~= "boolean" then return false, "bad request" end
		local ok, msg = Gear.stow(player, id, on)
		notify(player, msg, ok and "good" or "bad")
		return ok, msg
	end
	Net.fn("GearUse").OnServerInvoke = function(player, id, look)
		local ok, res, msg = pcall(Gear.use, player, id, look)
		if not ok then
			warn("[Gear] " .. tostring(res))
			return false, "Something went wrong"
		end
		return res, msg
	end

	local function hook(player: Player)
		player.CharacterAdded:Connect(function(character)
			-- Руки заняты — Tool снимается в тот же кадр, как попал в руки.
			-- Хотбар экипирует на клиенте, запретить это нельзя, зато можно
			-- отменить: сервер владеет и рюкзаком, и гуманоидом.
			character.ChildAdded:Connect(function(child)
				if not child:IsA("Tool") then return end
				if Carry.holding(player) then
					local hum = character:FindFirstChildWhichIsA("Humanoid")
					if hum then hum:UnequipTools() end
					notify(player, "Your hands are full — carry it home first", "bad")
				end
			end)
			task.wait(0.6)
			Gear.give(player)
		end)
		task.spawn(function()
			-- Профиль читается с отступами до четырнадцати секунд на неудачах;
			-- ждём дольше, чем он может идти, иначе игрок остаётся без биты.
			Profile.wait(player, 60)
			Gear.give(player)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(player)
		recallTraps(player)
		-- Откаты живут только в памяти сервера: перезаход их сбрасывает.
		-- Принято сознательно — цена обхода это полный перезаход с респавном.
		cool[player.UserId] = nil
		charges[player.UserId] = nil
		trapped[player.UserId] = nil
		aimDir[player.UserId] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(TICK)
			local ok, err = pcall(tickTraps)
			if not ok then warn("[Gear] " .. tostring(err)) end
		end
	end)
end

return Gear
