--!nonstrict
-- Лавки на площади. Шесть прилавков между последним огородом и входом в коридор,
-- так что игрок проходит мимо них и туда, и обратно.
--
-- Геометрия строится кодом, а не руками в Studio: прилавки должны стоять на
-- фактической высоте площади, а она может поехать при правке уровня. Луч вниз
-- надёжнее записанной константы.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local ShopList = require(ReplicatedStorage.Shared.Shops)
local ShopStand = require(ReplicatedStorage.Shared.ShopStand)
local Profile = require(script.Parent.Profile)
local Items = require(script.Parent.Items)
local Carry = require(script.Parent.Carry)
local Trails = require(script.Parent.Trails)
local Gear = require(script.Parent.Gear)

local Shops = {}

local map = workspace:WaitForChild("Map", 30)

local INK = Color3.fromRGB(18, 22, 30)
-- Круг лежит ПЕРЕД прилавком, на подходе со стороны огородов. Радиус
-- подобран так, чтобы в него нельзя было не заметить как войти, и чтобы
-- он не наползал на соседний постамент: между ними 55 студов.
local ZONE_R = 9
local ZONE_OUT = 13
local WOOD = Color3.fromRGB(112, 78, 50)
local WOOD_D = Color3.fromRGB(88, 60, 38)

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end


local function part(parent, size, cf, color, material)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CastShadow = true, true, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

local function groundY(x: number, z: number): number
	local ignore = {}
	local shops = map:FindFirstChild("Shops")
	if shops then table.insert(ignore, shops) end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(ignore, pl.Character) end
	end
	groundParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -200, 0), groundParams)
	return hit and hit.Position.Y or 0
end

----------------------------------------------------------------
-- Прилавок
----------------------------------------------------------------
-- Геометрия киоска живёт в `ReplicatedStorage.Shared.ShopStand`: тот же
-- строитель ставит ряд на стенд, и на площади стоит ровно то, что
-- смотрели. Здесь остаётся только то, что нужно игре: якорь подсказки
-- и круг подхода с атрибутами.
--
-- Рама киоска: +Z — к покупателю, то есть к кругу (он лежит на z + 13,
-- со стороны входа в коридор). Постаментов в месте больше нет — киоск
-- стоит на плитке площади, высота берётся лучом.
local function buildStand(parent: Folder, spec)
	local model = Instance.new("Model")
	model.Name = spec.id
	model.Parent = parent

	local y = groundY(spec.x, spec.z)
	-- Shops.faceBase — ряд стоит у передней стены и смотрит в базу: рама
	-- повёрнута на 180°, покупатель и круг с стороны огородов (−Z)
	local dir = ShopList.faceBase and -1 or 1
	local face = CFrame.new(spec.x, y, spec.z) * (ShopList.faceBase and CFrame.Angles(0, math.pi, 0) or CFrame.new())
	local subLabel = ShopStand.build(model, spec, face)

	local anchor = Instance.new("Part")
	anchor.Name = "Prompt"
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = face * CFrame.new(0, 6.4, 5)
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery = true, false, false
	anchor.Transparency = 1
	anchor.Parent = model

	-- Светящийся круг на земле вместо подсказки с клавишей. Игрок входит
	-- в него — открывается меню, выходит — закрывается. Ни «press E»,
	-- ни удержания: витрину не надо активировать, к ней надо подойти.
	--
	-- Три неоновых диска стопкой: один читается плоской заливкой, три дают
	-- кольцо с ободом. Цилиндр лежит вдоль локальной X, поэтому стоймя его
	-- кладёт поворот на 90 вокруг Z. Зазор от пола нужен обязательно —
	-- деталь заподлицо мерцает z-fighting-ом.
	local ring = Instance.new("Model")
	ring.Name = "Zone"
	-- Высота круга берётся ЛУЧОМ, а не от постамента: круг лежит на тринадцать
	-- студов дальше, уже на плитке площади, и у неё свой уровень. От постамента
	-- он утопал в пол и был не виден вовсе.
	local ringZ = spec.z + dir * ZONE_OUT
	local ringY = groundY(spec.x, ringZ) + 0.12
	local ringCF = CFrame.new(spec.x, ringY, ringZ) * CFrame.Angles(0, 0, math.rad(90))
	for i, layer in ipairs({
		{ d = ZONE_R * 2,        t = 0.22, c = spec.accent,          a = 0.35 },
		{ d = ZONE_R * 2 - 1.6,  t = 0.26, c = Color3.new(1, 1, 1),  a = 0.62 },
		{ d = ZONE_R * 2 - 5.0,  t = 0.30, c = spec.accent,          a = 0.5  },
	}) do
		local disc = part(ring, Vector3.new(layer.t, layer.d, layer.d),
			ringCF * CFrame.new(i * 0.05, 0, 0), layer.c, Enum.Material.Neon)
		disc.Shape = Enum.PartType.Cylinder
		disc.Transparency = layer.a
		disc.CanCollide = false
		disc.CanQuery = false
	end
	-- Метка, по которой клиент находит круг и опознаёт прилавок.
	ring:SetAttribute("Shop", spec.id)
	ring:SetAttribute("Radius", ZONE_R)
	ring:SetAttribute("Spot", Vector3.new(spec.x, ringY, ringZ))
	ring.Parent = model

	return model, nil, subLabel
end

----------------------------------------------------------------
-- Сделки
----------------------------------------------------------------
-- Продаются только собранные растения. Семечки лавка не берёт: их несут
-- сажать, и случайно спустить весь запас одной кнопкой было бы обидно.
function Shops.sellAll(player: Player)
	local data = Profile.get(player)
	if not data then return end
	-- Продаётся только то, что лежит на складе. Растение, взятое в слоты,
	-- взято ради пересадки, и лавка не должна выдёргивать его из рук.
	local total, count, held = 0, 0, 0
	for i = #data.items, 1, -1 do
		local s = data.items[i]
		if s.kind == "plant" then
			if s.stored == false then
				held += 1
			else
				local info = Seeds.info(s.biome, s.slot, s.mutation, s.size)
				total += info and info.sell or 0
				count += 1
				table.remove(data.items, i)
			end
		end
	end
	if count == 0 then
		notify(player, held > 0
			and "Put the plant back in storage to sell it"
			or "Nothing to sell — grow something first", "bad")
		return
	end
	data.money += total
	data.earned = (data.earned or 0) + total
	data.sold += count
	Items.sync(player)
	Profile.push(player)
	Net.event("Sound"):FireClient(player, total >= 100000 and "sell_big" or "sell")
	notify(player, ("Sold %d for $%s"):format(count, Seeds.cash(total)), "good")
end

-- Продать ВЫБРАННОЕ. Клиент присылает список номеров и больше ничего:
-- ни цену, ни вид, ни количество. Всё это сервер берёт из своей кучи,
-- иначе подделанный клиент продавал бы яблоню по цене сердца огня.
function Shops.sellPicked(player: Player, uids: { number }): (boolean, string)
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	local want = {}
	for _, uid in ipairs(uids) do
		if type(uid) == "number" then want[uid] = true end
	end
	local total, count = 0, 0
	for i = #data.items, 1, -1 do
		local s = data.items[i]
		-- Взятое в слоты не продаётся: игрок взял его в руки не для этого.
		if want[s.uid] and s.stored ~= false then
			local info = Seeds.info(s.biome, s.slot, s.mutation, s.size)
			total += info and info.sell or 0
			count += 1
			table.remove(data.items, i)
		end
	end
	if count == 0 then return false, "Nothing selected" end
	data.money += total
	data.earned = (data.earned or 0) + total
	data.sold += count
	Items.sync(player)
	Profile.push(player)
	Net.event("Sound"):FireClient(player, total >= 100000 and "sell_big" or "sell")
	notify(player, ("Sold %d for $%s"):format(count, Seeds.cash(total)), "good")
	return true, ("Sold %d"):format(count)
end

function Shops.buyBag(player: Player)
	local data = Profile.get(player)
	if not data then return end
	if data.bagSize >= ShopList.bagMax then
		notify(player, "Backpack is maxed", "bad")
		return
	end
	local cost = ShopList.bagCost(data.bagSize)
	if data.money < cost then
		notify(player, ("Need $%s for +%d slots"):format(Seeds.cash(cost), ShopList.bagStep), "bad")
		return
	end
	data.money -= cost
	data.bagSize = math.min(ShopList.bagMax, data.bagSize + ShopList.bagStep)
	Profile.push(player)
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("Backpack: %d slots  (-$%s)"):format(data.bagSize, Seeds.cash(cost)), "good")
end

-- Склад. Отдельная куча и отдельный потолок: полный рюкзак запрещает копать,
-- полный склад — собирать выросшее, и это два разных тупика.
function Shops.buyStore(player: Player)
	local data = Profile.get(player)
	if not data then return end
	local size = data.storeSize or ShopList.storeStart
	if size >= ShopList.storeMax then
		notify(player, "Storage is maxed", "bad")
		return
	end
	local cost = ShopList.storeCost(size)
	if data.money < cost then
		notify(player, ("Need $%s for +%d storage slots"):format(Seeds.cash(cost), ShopList.storeStep), "bad")
		return
	end
	data.money -= cost
	data.storeSize = math.min(ShopList.storeMax, size + ShopList.storeStep)
	Profile.push(player)
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("Storage: %d slots  (-$%s)"):format(data.storeSize, Seeds.cash(cost)), "good")
end

-- Таймер калитки: +15 с к сроку лазеров за ступень, до 180 (Shops.lockCost).
function Shops.buyLock(player: Player)
	local data = Profile.get(player)
	if not data then return end
	local have = data.lockSeconds or ShopList.lockStart
	if have >= ShopList.lockMax then
		notify(player, "Gate timer is maxed", "bad")
		return
	end
	local cost = ShopList.lockCost(have)
	if data.money < cost then
		notify(player, ("Need $%s for +%d s on the gate"):format(Seeds.cash(cost), ShopList.lockStep), "bad")
		return
	end
	data.money -= cost
	data.lockSeconds = math.min(ShopList.lockMax, have + ShopList.lockStep)
	Profile.push(player)
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("Gate lasers: %d s  (-$%s)"):format(data.lockSeconds, Seeds.cash(cost)), "good")
end

-- Скорость напрямую больше не продаётся. Продаётся трейл — множитель к тому,
-- что капает на велосипеде. Он же и единственная покупка, которую видно
-- на самом игроке.
function Shops.buyTrail(player: Player)
	local data = Profile.get(player)
	if not data then return end
	local next = ShopList.nextTrail(data.trail)
	if not next then
		notify(player, "You own the best trail", "bad")
		return
	end
	if data.money < next.cost then
		notify(player, ("Need $%s for the %s"):format(Seeds.cash(next.cost), next.name), "bad")
		return
	end
	data.money -= next.cost
	data.trail = next.id
	Profile.push(player)
	Trails.give(player)
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("Bought the %s  ·  x%.1f training"):format(next.name, next.mult), "good")
end

-- Место в саду. Самая дорогая покупка в игре и единственная, которая
-- поднимает потолок дохода: всё остальное лишь ускоряет дорогу к нему.
function Shops.buySlot(player: Player)
	local data = Profile.get(player)
	if not data then return end
	if data.slots >= ShopList.slotMax then
		notify(player, ("Garden is maxed — %d spots"):format(ShopList.slotMax), "bad")
		return
	end
	local cost = ShopList.slotCost(data.slots)
	if data.money < cost then
		notify(player, ("Need $%s for the next spot"):format(Seeds.cash(cost)), "bad")
		return
	end
	data.money -= cost
	data.slots += 1
	Profile.push(player)
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("Garden: %d spots  (-$%s)"):format(data.slots, Seeds.cash(cost)), "good")
end

function Shops.buyLift(player: Player)
	local data = Profile.get(player)
	if not data then return end
	local next = ShopList.nextLift(data.lift or 0)
	if not next then
		notify(player, "You own the best lift", "bad")
		return
	end
	if data.money < next.cost then
		notify(player, ("Need $%s for the %s"):format(Seeds.cash(next.cost), next.name), "bad")
		return
	end
	data.money -= next.cost
	data.lift = next.id
	Profile.push(player)
	-- снаряд в слотах пересобирается под новую ступень (Gear.give сравнивает
	-- атрибут Lift с профилем)
	Gear.give(player)
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("Bought the %s — hold it on the base and squat"):format(next.name), "good")
end

-- Промпт больше не покупает: он только открывает меню. Покупку делает
-- ремоут ShopBuy, и он же заново проверяет, что игрок и правда стоит
-- у прилавка — вместе с prompt.Triggered ушла штатная проверка близости.
-- Значение — либо обработчик, либо ТАБЛИЦА обработчиков: у объединённого
-- прилавка три товара, и одного имени прилавка для покупки уже мало.
-- Что именно куплено, клиент присылает вторым аргументом строкой из этого
-- же белого списка; ни цены, ни количества он не присылает никогда.
local HANDLERS = {
	market = Shops.sellAll,
	upgrades = { slots = Shops.buySlot, store = Shops.buyStore, bag = Shops.buyBag, lock = Shops.buyLock },
	trails = Shops.buyTrail,
	lifts = Shops.buyLift,
	-- Гир: одна полка на всё — бита как «следующий уровень» (what = "up")
	-- и по обработчику на каждую вещь из прайс-листа, тот же белый список,
	-- что у UPGRADES. Отдельной мастерской биты больше нет.
	gear = (function()
		local t = { up = Gear.buyBat }
		for _, g in ipairs(ShopList.gear) do
			t[g.id] = function(player) Gear.buy(player, g.id) end
		end
		return t
	end)(),
	-- PREMIUM продаёт за Robux: покупки идут через MarketplaceService
	-- (Robux.luau), ремоуту ShopBuy тут делать нечего.
}
local ACTION = {
	market = "Browse", upgrades = "Browse", trails = "Browse", lifts = "Browse",
	gear = "Browse", premium = "Browse",
}
-- Проверка близости на сервере. Круг лежит в ZONE_OUT студах от прилавка
-- и сам радиусом ZONE_R, значит дальняя его кромка — на 22 студах; берём
-- с запасом, иначе покупка с края круга отбивается «слишком далеко».
local REACH = 34

-- Одна проверка близости на оба ремоута. Раньше их было две, и во второй
-- координата прилавка стояла числом.
local function nearStand(player: Player, id: string): boolean
	local at = ShopList.standAt(id)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not at or not hrp then return false end
	return (hrp.Position - at).Magnitude <= REACH
end

function Shops.start()
	local old = map:FindFirstChild("Shops")
	if old then old:Destroy() end
	-- превью киосков, построенное в Edit, чтобы владелец их видел без Play:
	-- сервер ставит свои, копия из места сносится
	local preview = workspace:FindFirstChild("KioskPreview")
	if preview then preview:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "Shops"
	folder.Parent = map

	for _, spec in ipairs(ShopList.stands) do
		spec.action = ACTION[spec.id]
		spec.z = ShopList.slotZ
		buildStand(folder, spec)
	end

	-- ТЕЛЕПОРТ К ПЛОЩАДИ (владелец, сентябрь 2026: «кнопка слева от таймера,
	-- чтобы не бежать с конца базы к киоскам; нельзя, пока несёшь семечко
	-- или краденое»). Точка — между киосками и досками, лицом к коридору:
	-- нажал — и сразу бежишь за семечком. Отказы: ноша в руках (та самая
	-- дорога, которую телепорт обесценил бы), оплетён/оглушён/мёртв,
	-- профиль не загружен; откат пять секунд от спама.
	local lastTp: { [number]: number } = {}
	local function refuse(player: Player, why: string)
		Net.event("Notify"):FireClient(player, why, "bad")
		return false, why
	end
	-- `where`: "shops" (по умолчанию) — площадь; "garden" — свой огород,
	-- в проём калитки лицом внутрь (кнопка GARDEN левее SHOPS, те же правила).
	function Shops.teleport(player: Player, where: string?): (boolean, string)
		local character = player.Character
		local hum = character and character:FindFirstChildWhichIsA("Humanoid")
		if not Profile.get(player) or not character or not hum then return refuse(player, "Loading") end
		if Carry.holding(player) then return refuse(player, "Not while carrying — bring it home first") end
		if Carry.incapacitated(character) then return refuse(player, "You cannot move a finger") end
		local now = os.clock()
		if now - (lastTp[player.UserId] or 0) < 5 then return refuse(player, "Give it a second") end
		lastTp[player.UserId] = now
		-- С велосипеда — СНАЧАЛА встать (владелец: «с велика телепортирует
		-- вместе с велосипедом»): PivotTo персонажа тянет за собой всё, что
		-- к нему приварено, а SeatWeld живёт на сиденье ещё кадр после
		-- Sit = false. Сварку рвём сами и ждём, пока гуманоид отпустит.
		local seatPart = hum.SeatPart
		if seatPart or hum.Sit then
			local weld = seatPart and seatPart:FindFirstChild("SeatWeld")
			if weld then weld:Destroy() end
			hum.Sit = false
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
			task.wait(0.2)
		end
		if where == "garden" then
			local Plots = require(script.Parent.Plots)
			local plot = Plots.of(player)
			if not plot then return refuse(player, "You have no garden yet") end
			local door = Plots.doorway(plot)
			character:PivotTo(door + Vector3.new(0, hum.HipHeight - 2.3, 0))
			Net.event("Sound"):FireClient(player, "ui_open")
			return true, ""
		end
		-- перед рядом киосков, лицом к ним (ряд у стены смотрит в базу)
		local x, z = 0, ShopList.faceBase and (ShopList.slotZ - 44) or (ShopList.slotZ + 24)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character, map:FindFirstChild("Scenery") or map, map:FindFirstChild("Shops") or map }
		local hit = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), params)
		local y = (hit and hit.Position.Y or ShopList.slotY) + hum.HipHeight + 1.2
		character:PivotTo(CFrame.new(Vector3.new(x, y, z), Vector3.new(x, y, z + 10)))
		Net.event("Sound"):FireClient(player, "ui_open")
		return true, ""
	end
	Net.fn("Teleport").OnServerInvoke = function(player, where)
		return Shops.teleport(player, where == "garden" and "garden" or "shops")
	end

	-- Единственный вход в сделки. Клиент присылает только имя прилавка;
	-- деньги, товар и близость сервер проверяет сам.
	Net.fn("ShopBuy").OnServerInvoke = function(player, id, what)
		if type(id) ~= "string" then return false, "bad request" end
		local handler = HANDLERS[id]
		if type(handler) == "table" then
			if type(what) ~= "string" then return false, "bad request" end
			handler = handler[what]
		end
		if type(handler) ~= "function" then return false, "no such shop" end
		if not nearStand(player, id) then return false, "Too far from the counter" end
		local ok, err = pcall(handler, player)
		if not ok then
			warn("[Shops] " .. tostring(err))
			return false, "Something went wrong"
		end
		return true
	end
	Net.fn("SellItems").OnServerInvoke = function(player, uids)
		if type(uids) ~= "table" then return false, "bad request" end
		-- Потолок на длину списка: без него подделанный клиент присылает
		-- миллион номеров и сервер уходит в перебор на каждый.
		if #uids > 300 then return false, "bad request" end
		-- Координата рынка берётся из прайс-листа, а не забита числом:
		-- прежние −180 пережили бы перекройку площади молча, и продажа
		-- отбивалась бы «слишком далеко» с носа у самого прилавка.
		if not nearStand(player, "market") then return false, "Too far from the market" end
		return Shops.sellPicked(player, uids)
	end
	print(("[Shops] прилавков на площади: %d"):format(#ShopList.stands))
end

return Shops
