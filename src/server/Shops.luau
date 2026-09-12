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
local Profile = require(script.Parent.Profile)
local Items = require(script.Parent.Items)
local Carry = require(script.Parent.Carry)
local Bikes = require(script.Parent.Bikes)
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
local function sign(board: BasePart, title: string, sub: string, accent: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 26
	gui.Parent = board

	local t = Instance.new("TextLabel")
	t.Size, t.Position = UDim2.fromScale(1, 0.56), UDim2.fromScale(0, 0.06)
	t.BackgroundTransparency, t.TextScaled = 1, true
	t.Font, t.TextColor3, t.Text = Enum.Font.FredokaOne, Color3.new(1, 1, 1), title
	t.Parent = gui
	local st = Instance.new("UIStroke"); st.Thickness = 4; st.Color = INK; st.Parent = t

	local s = Instance.new("TextLabel")
	s.Size, s.Position = UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0.62)
	s.BackgroundTransparency, s.TextScaled = 1, true
	s.Font, s.TextColor3, s.Text = Enum.Font.FredokaOne, accent, sub
	s.Parent = gui
	local st2 = Instance.new("UIStroke"); st2.Thickness = 3; st2.Color = INK; st2.Parent = s
	return s
end

-- Прилавок стоит спиной к коридору и лицом к огородам: игрок выходит из своей
-- калитки и видит вывески, а не их изнанку.
-- Продавец за прилавком. Блочный человечек без Humanoid: он не должен ни
-- ходить, ни падать, ни попадать под урон — это часть декорации, которая
-- показывает, что лавка живая.
local function keeper(parent: Model, base: CFrame, accent: Color3)
	local SKIN = Color3.fromRGB(238, 200, 158)
	local CLOTH = Color3.fromRGB(58, 62, 78)
	local function bit(size, cf, color, mat)
		local p = part(parent, size, cf, color, mat)
		p.CanCollide = false
		return p
	end
	bit(Vector3.new(2.6, 3.0, 1.6), base * CFrame.new(0, 1.5, 0), CLOTH, Enum.Material.Fabric)
	bit(Vector3.new(2.8, 0.9, 1.8), base * CFrame.new(0, 3.2, 0), accent)
	bit(Vector3.new(1.9, 1.9, 1.9), base * CFrame.new(0, 4.6, 0), SKIN)
	bit(Vector3.new(2.1, 0.7, 2.1), base * CFrame.new(0, 5.6, 0), accent)          -- кепка
	bit(Vector3.new(2.1, 0.28, 1.0), base * CFrame.new(0, 5.3, -1.1), accent)      -- козырёк
	for side = -1, 1, 2 do
		bit(Vector3.new(0.42, 0.42, 0.42), base * CFrame.new(side * 0.45, 4.75, -0.98), Color3.fromRGB(24, 26, 34))
		bit(Vector3.new(0.8, 2.4, 0.8), base * CFrame.new(side * 1.75, 1.9, -0.2)
			* CFrame.Angles(math.rad(-24), 0, 0), SKIN)
	end
end

local function buildStand(parent: Folder, spec)
	local y = ShopList.slotY
	local model = Instance.new("Model")
	model.Name = spec.id
	model.Parent = parent

	local face = CFrame.new(spec.x, y, spec.z) * CFrame.Angles(0, math.pi, 0)

	part(model, Vector3.new(26, 1.6, 10), face * CFrame.new(0, 5.0, 0), WOOD, Enum.Material.Wood)          -- столешница
	part(model, Vector3.new(24, 4.4, 8), face * CFrame.new(0, 2.2, 0), WOOD_D, Enum.Material.WoodPlanks)   -- тумба
	part(model, Vector3.new(26, 1.2, 9), face * CFrame.new(0, 5.9, 0), spec.accent)                        -- цветная кромка
	for side = -1, 1, 2 do
		part(model, Vector3.new(1.4, 12, 1.4), face * CFrame.new(side * 11.6, 6, -3.6), WOOD_D, Enum.Material.Wood)
	end
	part(model, Vector3.new(28, 1.4, 11), face * CFrame.new(0, 12.4, -1.6), spec.accent)                   -- козырёк
	part(model, Vector3.new(28, 0.6, 11), face * CFrame.new(0, 11.6, -1.6), INK)                           -- тень под козырьком
	local board = part(model, Vector3.new(24, 7.4, 0.8), face * CFrame.new(0, 16.6, -1.2), INK)
	part(model, Vector3.new(26, 9, 0.4), face * CFrame.new(0, 16.6, -1.7), spec.accent)                    -- рамка вывески

	local subLabel = sign(board, spec.title, spec.sub, spec.accent)
	keeper(model, face * CFrame.new(0, 0, -3.2), spec.accent)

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
	local ringZ = spec.z + ZONE_OUT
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
				local info = Seeds.info(s.biome, s.slot, s.mutation)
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
			local info = Seeds.info(s.biome, s.slot, s.mutation)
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

function Shops.buyBike(player: Player)
	local data = Profile.get(player)
	if not data then return end
	local next = ShopList.nextBike(data.bike)
	if not next then
		notify(player, "You own the best bike", "bad")
		return
	end
	if data.money < next.cost then
		notify(player, ("Need $%s for the %s"):format(Seeds.cash(next.cost), next.name), "bad")
		return
	end
	data.money -= next.cost
	data.bike = next.id
	Profile.push(player)
	Bikes.give(player)
	Net.event("Sound"):FireClient(player, "buy")
	notify(player, ("Bought the %s"):format(next.name), "good")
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
	upgrades = { slots = Shops.buySlot, store = Shops.buyStore, bag = Shops.buyBag },
	trails = Shops.buyTrail,
	bikes = Shops.buyBike,
	-- Гир: мастерская биты — одна покупка «следующий уровень», полка
	-- вещей — по обработчику на каждую вещь из прайс-листа, тот же белый
	-- список, что у UPGRADES.
	bat = Gear.buyBat,
	gear = (function()
		local t = {}
		for _, g in ipairs(ShopList.gear) do
			t[g.id] = function(player) Gear.buy(player, g.id) end
		end
		return t
	end)(),
}
local ACTION = {
	market = "Browse", upgrades = "Browse", trails = "Browse", bikes = "Browse",
	bat = "Browse", gear = "Browse",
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
	local folder = Instance.new("Folder")
	folder.Name = "Shops"
	folder.Parent = map

	for _, spec in ipairs(ShopList.stands) do
		spec.action = ACTION[spec.id]
		spec.z = ShopList.slotZ
		buildStand(folder, spec)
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
