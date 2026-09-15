--!nonstrict
-- Предметы в инвентаре. Каждое семечко и каждое собранное растение живёт
-- в профиле строкой, а в руках игрока — обычным роблоксовским Tool: его
-- видно в нижней панели, можно достать и убрать, как меч в любой другой игре.
--
-- Здесь только данные и Tool-ы. Геометрию в руках рисует клиент
-- (src/client/Held.luau): всё, что сервер вешает на персонажа, попадает
-- в его физическую сборку и ломает движение.
--
-- buildModel остался: им пользуется Digging, чтобы показать, как семечко
-- вылезает из норы. Та модель стоит в мире отдельно и персонажа не касается.
--
-- ГДЕ ЛЕЖИТ ПРЕДМЕТ. У каждой записи есть поле stored:
--   stored = true  — лежит в панели (семечки в BACKPACK, растения в STORAGE),
--                    Tool для него НЕ создаётся, в нижних слотах его нет;
--   stored = false — экипировано, живёт обычным Tool в player.Backpack и
--                    видно в нижней панели.
-- Одна и та же вещь не показывается в двух местах сразу: панель и хотбар
-- делят кучу пополам, а не дублируют её. Всё новое ложится в панель, в слоты
-- попадает только по явному EQUIP.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Plants = require(ReplicatedStorage.Shared.Plants)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Profile = require(script.Parent.Profile)

local Items = {}

local HELD_SIZE = { seed = 3.2, plant = 5.4 }   -- габарит предмета в руках
local HELD_DETAIL = 0.35                         -- крону в руках режем сильно
-- Потолок деталей в руках. Это не про красоту, а про физику: каждая деталь,
-- приваренная к персонажу, входит в его сборку и считается каждый кадр.
-- На сорока семи деталях персонаж проходил шестнадцать студов вместо
-- шестидесяти двух — то есть буквально вяз на месте. Двенадцать движок
-- не замечает, а силуэт предмета от них не страдает.
local HELD_PARTS = 12
-- Нижняя панель Roblox показывает ровно десять слотов; всё, что дальше,
-- достаётся только через полный список и с точки зрения игрока пропадает.
-- Поэтому экипировать больше десяти нельзя.
local HOTBAR = 10
Items.hotbar = HOTBAR

----------------------------------------------------------------
-- Модель предмета в руках
----------------------------------------------------------------
local function speciesEntry(biome: number, slot: number)
	local set = Plants.biomes[biome]
	for _, e in ipairs(set and set.order or {}) do
		if e.slot == slot then return e end
	end
	return nil
end

-- Оставляет только самые крупные детали. Силуэт держится на них, а мелочь
-- в трёх студах всё равно не читается — зато каждая стоит кадра физики.
local function trim(model: Model, maxParts: number)
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	if #parts <= maxParts then return end
	table.sort(parts, function(a, b)
		return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
	end)
	for i = maxParts + 1, #parts do
		parts[i]:Destroy()
	end
end

function Items.buildModel(item, scaleTo: number?): Model?
	local spec = speciesEntry(item.biome, item.slot)
	if not spec then return nil end
	local prev = Plants.Common.detail
	Plants.Common.detail = HELD_DETAIL
	local ok, model = pcall(Plants.build, item.biome,
		item.kind == "plant" and "plants" or "seeds",
		item.kind == "plant" and spec.plant or spec.seed)
	Plants.Common.detail = prev
	if not ok or not model then return nil end
	trim(model, HELD_PARTS)

	local target = scaleTo or HELD_SIZE[item.kind] or 3.2
	local _, size = model:GetBoundingBox()
	local widest = math.max(size.X, size.Y, size.Z)
	if widest > 0.01 then
		model:ScaleTo(target / widest)
	end
	return model
end

----------------------------------------------------------------
-- Инструменты в инвентаре
----------------------------------------------------------------
local function toolName(item): string
	local info = Seeds.info(item.biome, item.slot, item.mutation, item.size)
	local label = Seeds.callIt(item.kind, info)
	local mut = (item.mutation and item.mutation ~= "none") and (" [" .. Seeds.mutation(item.mutation).label .. "]") or ""
	return (item.kind == "plant" and "🌿 " or "🌱 ") .. label .. mut
end

local function makeTool(player: Player, item): Tool
	local tool = Instance.new("Tool")
	tool.Name = toolName(item)
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool:SetAttribute("Uid", item.uid)
	tool:SetAttribute("Kind", item.kind)
	tool:SetAttribute("Biome", item.biome)
	tool:SetAttribute("Slot", item.slot)
	tool:SetAttribute("Mutation", item.mutation)
	tool:SetAttribute("Size", item.size or 1)

	-- Модель в руках рисует клиент по этим атрибутам. Сервер не строит
	-- геометрию на персонаже вообще: всё, что попадает в его физическую
	-- сборку, ломает движение.
	return tool
end

-- Инвентарь пересобирается целиком по списку из профиля. Точечная правка
-- разъезжается: игрок мог выбросить, умереть, перезайти, и Tool-ы перестают
-- соответствовать данным. Пересборка дешевле, чем ловить все эти случаи.
function Items.sync(player: Player)
	local data = Profile.get(player)
	if not data then return end
	local bag = player:FindFirstChildOfClass("Backpack")
	if not bag then return end

	local have = {}
	for _, tool in ipairs(bag:GetChildren()) do
		if tool:IsA("Tool") and tool:GetAttribute("Uid") then
			have[tool:GetAttribute("Uid")] = tool
		end
	end
	local character = player.Character
	local equipped = character and character:FindFirstChildOfClass("Tool")
	if equipped and equipped:GetAttribute("Uid") then
		have[equipped:GetAttribute("Uid")] = equipped
	end

	-- Слотов десять, и часть из них занимает гир. Старый профиль мог
	-- экипировать все десять до появления биты: лишнее убирается в панель
	-- с конца, иначе одиннадцатый Tool лежит вне видимого хотбара.
	local room = HOTBAR - Items.gearCount(data)
	for _, item in ipairs(data.items) do
		if not item.stored then
			if room > 0 then room -= 1 else item.stored = true end
		end
	end

	-- Tool заводится только для экипированного. Всё, что лежит в панели,
	-- в want не попадает, и цикл ниже сам снимет с игрока Tool предмета,
	-- который только что убрали в панель, — в том числе прямо из руки.
	local want = {}
	for _, item in ipairs(data.items) do
		if not item.stored then
			want[item.uid] = true
			if not have[item.uid] then
				makeTool(player, item).Parent = bag
			end
		end
	end
	for uid, tool in pairs(have) do
		if not want[uid] then tool:Destroy() end
	end
end

----------------------------------------------------------------
-- Операции над списком
----------------------------------------------------------------
-- Две кучи считаются раздельно. Семечки лежат в BACKPACK, растения в STORAGE,
-- и одна не должна съедать место у другой: набрал полсотни растений — и копать
-- станет некуда, хотя рюкзак вроде бы про семечки.
function Items.countKind(player: Player, kind: string): number
	local data = Profile.get(player)
	if not data then return 0 end
	local n = 0
	for _, item in ipairs(data.items) do
		if item.kind == kind then n += 1 end
	end
	return n
end

-- Потолок кучи. ЕДИНСТВЕННАЯ точка правды: раньше обе кучи мерились одним
-- полем bagSize, и любое место, забывшее про это, врало молча. Теперь
-- добавить третью кучу стоит одну строку, а не обход шести файлов.
function Items.cap(data, kind: string): number
	if not data then return 0 end
	return kind == "plant" and (data.storeSize or data.bagSize or 0) or (data.bagSize or 0)
end

function Items.room(player: Player, kind: string): boolean
	local data = Profile.get(player)
	if not data then return false end
	return Items.countKind(player, kind) < Items.cap(data, kind)
end

-- Гир занимает те же десять слотов: бита всегда, купленное — по штуке.
-- Не считать его значило бы экипировать одиннадцатый предмет в никуда.
function Items.gearCount(data): number
	local stowed = data.gearStowed or {}
	local n = stowed.bat and 0 or 1
	for id in pairs(data.gear or {}) do
		if not stowed[id] then n += 1 end
	end
	return n
end

function Items.equippedCount(player: Player): number
	local data = Profile.get(player)
	if not data then return 0 end
	local n = Items.gearCount(data)
	for _, item in ipairs(data.items) do
		if not item.stored then n += 1 end
	end
	return n
end

function Items.find(player: Player, uid: number)
	local data = Profile.get(player)
	if not data then return nil end
	for _, item in ipairs(data.items) do
		if item.uid == uid then return item end
	end
	return nil
end

-- По умолчанию всё новое ложится В ПАНЕЛЬ. Иначе каждое выкопанное семечко
-- и каждый снятый урожай молча занимали бы слот в хотбаре, а слотов десять.
function Items.add(player: Player, item): boolean
	local data = Profile.get(player)
	if not data then return false end
	item.stored = item.stored ~= false
	if item.stored and not Items.room(player, item.kind or "seed") then return false end
	if not item.stored and Items.equippedCount(player) >= HOTBAR then item.stored = true end
	item.uid = Profile.nextId()
	table.insert(data.items, item)
	Items.sync(player)
	Profile.push(player)
	return true
end

----------------------------------------------------------------
-- Панель <-> нижние слоты
----------------------------------------------------------------
-- Обе стороны делают одно и то же: правят поле stored и зовут sync.
-- Tool-ами напрямую здесь никто не заведует — sync единственный их владелец.
function Items.equip(player: Player, uid: number): (boolean, string)
	local item = Items.find(player, uid)
	if not item then return false, "That item is gone" end
	if not item.stored then return false, "Already in your slots" end
	if Items.equippedCount(player) >= HOTBAR then
		return false, ("Slots are full — %d/%d"):format(HOTBAR, HOTBAR)
	end
	item.stored = false
	Items.sync(player)
	Profile.push(player)
	local info = Seeds.info(item.biome, item.slot, item.mutation, item.size)
	return true, ("%s is in your slots"):format(Seeds.callIt(item.kind, info))
end

-- Без uid убирается то, что сейчас в руках: так работает кнопка STOW в HUD.
function Items.stow(player: Player, uid: number?): (boolean, string)
	local item
	if uid then
		item = Items.find(player, uid)
	else
		local held = Items.equipped(player)
		item = held
	end
	if not item then return false, "Take it in your hands first, then press G" end
	if item.stored then return false, "Already put away" end
	-- Из руки Tool снимаем сами: sync его уничтожит, но гуманоид ещё кадр
	-- считает, что держит предмет, и клиент успевает нарисовать пустую ношу.
	local character = player.Character
	local hum = character and character:FindFirstChildWhichIsA("Humanoid")
	if hum then hum:UnequipTools() end
	item.stored = true
	Items.sync(player)
	Profile.push(player)
	local info = Seeds.info(item.biome, item.slot, item.mutation, item.size)
	local where = item.kind == "plant" and "storage" or "backpack"
	return true, ("%s is back in your %s"):format(Seeds.callIt(item.kind, info), where)
end

function Items.take(player: Player, uid: number)
	local data = Profile.get(player)
	if not data then return nil end
	for i, item in ipairs(data.items) do
		if item.uid == uid then
			table.remove(data.items, i)
			Items.sync(player)
			Profile.push(player)
			return item
		end
	end
	return nil
end

function Items.equipped(player: Player)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool then return nil end
	local uid = tool:GetAttribute("Uid")
	local data = Profile.get(player)
	if not uid or not data then return nil end
	for _, item in ipairs(data.items) do
		if item.uid == uid then return item end
	end
	return nil
end

function Items.count(player: Player, kind: string?): number
	local data = Profile.get(player)
	if not data then return 0 end
	if not kind then return #data.items end
	local n = 0
	for _, item in ipairs(data.items) do
		if item.kind == kind then n += 1 end
	end
	return n
end

-- Убрать из слотов ВСЁ разом. Без этого игрок с полным хотбаром вынужден
-- экипировать по одному и десять раз жать G — механика есть, а пользоваться
-- ей невозможно.
function Items.stowAll(player: Player, kind: string?): (boolean, string)
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	local character = player.Character
	local hum = character and character:FindFirstChildWhichIsA("Humanoid")
	if hum then hum:UnequipTools() end
	local n = 0
	for _, item in ipairs(data.items) do
		if not item.stored and (kind == nil or item.kind == kind) then
			item.stored = true
			n += 1
		end
	end
	if n == 0 then return false, "Your slots are already empty" end
	Items.sync(player)
	Profile.push(player)
	return true, ("Put %d back"):format(n)
end

function Items.start()
	-- Панели впервые получают провод к серверу: до сих пор они только рисовали.
	-- Клиент присылает ровно один номер, всё остальное сервер берёт из своей
	-- кучи — подделанный клиент не может ни подменить вид, ни размножить предмет.
	Net.fn("EquipItem").OnServerInvoke = function(player, uid)
		if type(uid) ~= "number" then return false, "bad request" end
		local ok, msg = Items.equip(player, uid)
		Net.event("Notify"):FireClient(player, msg, ok and "good" or "bad")
		return ok, msg
	end
	-- uid: номер — убрать один; nil — убрать то, что в руках; "all" или
	-- "seed"/"plant" — убрать всё, целиком или только одного вида.
	Net.fn("StowItem").OnServerInvoke = function(player, uid)
		local ok, msg
		if type(uid) == "string" then
			ok, msg = Items.stowAll(player, uid ~= "all" and uid or nil)
		elseif uid == nil or type(uid) == "number" then
			ok, msg = Items.stow(player, uid)
		else
			return false, "bad request"
		end
		Net.event("Notify"):FireClient(player, msg, ok and "good" or "bad")
		return ok, msg
	end

	local function hook(player: Player)
		player.CharacterAdded:Connect(function()
			task.wait(0.6)
			Items.sync(player)
		end)
		task.spawn(function()
			Profile.wait(player, 12)
			Items.sync(player)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
end

return Items
