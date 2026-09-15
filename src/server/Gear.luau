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
local Debris = game:GetService("Debris")

local Audio = require(ReplicatedStorage.Shared.Audio)
local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local ShopList = require(ReplicatedStorage.Shared.Shops)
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
-- Внутри ли игрок СВОЕГО ЗАКРЫТОГО огорода. Закрытый огород — крепость:
-- снаружи в него не бьют, изнутри наружу не бьют. Иначе гром сквозь стекло
-- держал бы хозяина вдали от кнопки, пока срок замка не выйдет для
-- сообщника, а крюк из-за калитки тащил бы прохожих с аллеи прямо в поле
-- лазеров — на смерть, которой они не выбирали.
local function fortress(player: Player): Instance?
	local plot = Plots.of(player)
	local hrp = hrpOf(player)
	if plot and hrp and Defense.locked(plot) and Defense.inside(plot, hrp.Position) then
		return plot
	end
	return nil
end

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
	-- В своей крепости — неуязвим. Нападающий в СВОЕЙ крепости достаёт
	-- только тех, кто внутри неё же (вор, вошедший до замка).
	if fortress(victim) then return false end
	if attacker then
		local fort = fortress(attacker)
		local hrp = hrpOf(victim)
		if fort and not (hrp and Defense.inside(fort, hrp.Position)) then return false end
	end
	return true
end

-- Ближайший подходящий в конусе перед собой. cone — половина угла в градусах.
local function target(attacker: Player, range: number, cone: number): Player?
	local me = hrpOf(attacker)
	if not me then return nil end
	local look = me.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
	local best, bestD = nil, math.huge
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= attacker and vulnerable(other, attacker) then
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
-- Картинка эффектов
----------------------------------------------------------------
-- Строит сервер: увидеть должны все. Живёт доли секунды, деталей единицы.
local function fxPart(size: Vector3, cf: CFrame, color: Color3, life: number, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = Enum.Material.Neon
	if shape then p.Shape = shape end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = fxFolder()
	Debris:AddItem(p, life)
	return p
end

local function beam(from: Vector3, to: Vector3, color: Color3, thick: number, life: number)
	local d = to - from
	local len = d.Magnitude
	if len < 0.5 then return end
	-- Цилиндр лежит вдоль локальной X: смотрим на цель и кладём ось на неё.
	local cf = CFrame.lookAt(from, to) * CFrame.new(0, 0, -len / 2) * CFrame.Angles(0, math.rad(90), 0)
	fxPart(Vector3.new(len, thick, thick), cf, color, life, Enum.PartType.Cylinder)
end

local function bolt(at: Vector3, color: Color3)
	fxPart(Vector3.new(1.4, 70, 1.4), CFrame.new(at + Vector3.new(0, 35, 0)), color, 0.45)
	fxPart(Vector3.new(0.5, 74, 0.5), CFrame.new(at + Vector3.new(0, 37, 0)), Color3.new(1, 1, 1), 0.3)
	local disc = fxPart(Vector3.new(0.3, 9, 9), CFrame.new(at - Vector3.new(0, 2.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, 0.6, Enum.PartType.Cylinder)
	disc.Transparency = 0.3
end

local function ring(at: Vector3, radius: number, color: Color3)
	local disc = fxPart(Vector3.new(0.25, radius * 2, radius * 2), CFrame.new(at - Vector3.new(0, 2.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, 0.7, Enum.PartType.Cylinder)
	disc.Transparency = 0.45
end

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
								ring(t.at + Vector3.new(0, 2.6, 0), 4, spec.color)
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
	dropStolen(victim, player)
	knockAside(player, victim, stats.knock)
	return true, ""
end

function USE.ray(player: Player, data, spec)
	local me = hrpOf(player)
	local victim = target(player, spec.range, spec.cone)
	if not victim or not me then return false, "" end
	local vh = hrpOf(victim)
	beam(me.Position + Vector3.new(0, 1, 0), vh.Position, spec.color, 0.5, 0.25)
	Audio.world("gear_zap", vh.Position)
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
	beam(me.Position + Vector3.new(0, 1, 0), vh.Position, spec.color, 0.35, 0.2)
	local spark = fxPart(Vector3.new(2.2, 2.2, 2.2), CFrame.new(vh.Position), spec.color, 0.4, Enum.PartType.Ball)
	spark.Transparency = 0.3
	Audio.world("gear_zap", vh.Position)
	Gear.stun(victim, spec.seconds)
	notify(victim, ("%s tased you"):format(player.DisplayName), "bad")
	return true, ("Zapped %s"):format(victim.DisplayName)
end

function USE.grapple(player: Player, data, spec)
	local me = hrpOf(player)
	local victim = target(player, spec.range, spec.cone)
	if not victim or not me then return false, "" end
	local vh = hrpOf(victim)
	beam(me.Position + Vector3.new(0, 1, 0), vh.Position, spec.color, 0.3, 0.45)
	Audio.world("gear_hit", vh.Position)
	pull(victim, me.Position)
	notify(victim, ("%s hooked you"):format(player.DisplayName), "bad")
	return true, ("Hooked %s"):format(victim.DisplayName)
end

function USE.cloak(player: Player, data, spec)
	local ch = player.Character
	if not ch then return false, "" end
	ch:SetAttribute("CloakUntil", now() + spec.seconds)
	local me = hrpOf(player)
	if me then Audio.world("gear_cloak", me.Position) end
	return true, ("Invisible for %d s"):format(spec.seconds)
end

function USE.thunder(player: Player, data, spec)
	local me = hrpOf(player)
	local victim = target(player, spec.range, spec.cone)
	if not victim or not me then return false, "" end
	local vh = hrpOf(victim)
	bolt(vh.Position, spec.color)
	Audio.world("gear_thunder", vh.Position)
	Gear.stun(victim, spec.seconds)
	knock(victim, me.Position, spec.knock)
	notify(victim, ("%s called thunder on you"):format(player.DisplayName), "bad")
	return true, ("Struck %s"):format(victim.DisplayName)
end

function USE.timestop(player: Player, data, spec)
	local me = hrpOf(player)
	if not me then return false, "" end
	ring(me.Position, spec.range, spec.color)
	Audio.world("gear_stop", me.Position)
	local n = 0
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and vulnerable(other, player) then
			local hrp = hrpOf(other)
			if hrp and (hrp.Position - me.Position).Magnitude <= spec.range then
				Gear.stun(other, spec.seconds)
				Net.event("Frozen"):FireClient(other, spec.seconds)
				notify(other, ("%s stopped time"):format(player.DisplayName), "bad")
				n += 1
			end
		end
	end
	return true, n > 0 and ("Time stopped for %d"):format(n) or "Time stopped — nobody around"
end

function Gear.use(player: Player, id: string): (boolean, string)
	local data = Profile.get(player)
	if type(id) ~= "string" or not data then return false, "bad request" end
	local ch = player.Character
	local hum = ch and ch:FindFirstChildWhichIsA("Humanoid")
	if not ch or not hum or hum.Health <= 0 then return false, "" end
	if Carry.incapacitated(ch) then return false, "You cannot move a finger" end
	-- Руки заняты — ничего. Правило общее для семечка и краденого.
	if Carry.holding(player) then return false, "Your hands are full" end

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
	local want = { bat = not stowed.bat }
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
					if not want[id] or (id == "bat" and t:GetAttribute("Level") ~= (data.batLevel or 0)) then
						t:Destroy()
					else
						have[id] = t
					end
				end
			end
		end
	end
	if want.bat and not have.bat then makeTool(player, "bat", data).Parent = bag end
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
	local owned = id == "bat" or (data.gear and data.gear[id])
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
	local name = spec and spec.name or (id == "bat" and "Bat" or id)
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

function Gear.buy(player: Player, id: string)
	local data = Profile.get(player)
	local spec = ShopList.gearSpec(id)
	if not data or not spec then return end
	data.gear = data.gear or {}
	if data.gear[id] then
		notify(player, ("You already own the %s"):format(spec.name), "bad")
		return
	end
	if data.money < spec.cost then
		notify(player, ("Need $%s for the %s"):format(Seeds.cash(spec.cost), spec.name), "bad")
		return
	end
	data.money -= spec.cost
	data.gear[id] = true
	Profile.push(player)
	Gear.give(player)
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("Bought the %s"):format(spec.name), "good")
end

----------------------------------------------------------------
function Gear.start()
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
	Net.fn("GearUse").OnServerInvoke = function(player, id)
		local ok, res, msg = pcall(Gear.use, player, id)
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
