--!nonstrict
-- Перенос семечка из коридора домой. Самая рискованная часть цикла.
--
-- Выкопанное ложится в руки, а не в инвентарь: пока ты его несёшь, оно
-- прорастает. Не успел — прорастает прямо в руках, тебя оплетает, пять секунд
-- ты не можешь шевельнуться, и на этом забег кончается. Времени тем меньше,
-- чем глубже биом.
--
-- Порог базы — точка спасения. Пересёк — семечко само уходит в инвентарь.
--
-- ЗДЕСЬ НЕТ НИ ОДНОЙ ДЕТАЛИ. Сервер держит только состояние и выставляет
-- атрибуты на персонаже; всё, что видно в руках, рисует клиент. Так было не
-- всегда: сервер строил модель, приваривал её к торсу и каждые 0.2 секунды
-- переписывал CFrame ростка. Запись CFrame детали, входящей в физическую
-- сборку персонажа, тянет за собой всю сборку, а сервер пишет её от своей,
-- отставшей на пинг, позиции — игрока раз за разом отбрасывало назад,
-- к месту подбора. Правило простое: сервер не трогает физику персонажа.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Shared.Audio)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Plants = require(ReplicatedStorage.Shared.Plants)
local Mutate = require(ReplicatedStorage.Shared.Plants.Mutate)
local Rarity = require(ReplicatedStorage.Shared.Plants.Rarity)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Shops = require(ReplicatedStorage.Shared.Shops)
local Profile = require(script.Parent.Profile)
local Badges = require(script.Parent.Badges)
local Items = require(script.Parent.Items)
local Plots = require(script.Parent.Plots)
local Defense = require(script.Parent.Defense)

local Carry = {}

local TICK = 0.25
local BASE_SPEED = Shops.speedBase
local ROOTED_SECONDS = 5
-- Сколько стоит дерево, проросшее из погибшего. Дольше, чем сама смерть:
-- игрок должен УВИДЕТЬ, во что превратился, уже с респауна, и остальные
-- тоже — это единственная витрина цены проигрыша.
-- Второй проход (сентябрь 2026; владелец: «анимацию прорастания —
-- намного больше деталей, приятнее, позаметнее; и растёт слишком быстро,
-- чуть помедленнее»). Дерево разворачивается 4.2 секунды из пяти, что игрок
-- стоит оплетённым, — резким рывком в начале и плавно к концу, с лёгким
-- перехлёстом на исходе; плотность деталей грядочная (0.75, потолок 420
-- вместо 150 при 0.4); вокруг подножия из земли лезут корни и комья,
-- расползается пятно взрытой почвы, из-под ног бьёт пыль и искры цвета
-- мутации, с макушки сыплются листья, на время роста крона подсвечена.
-- Цена: до 420 деталей на павшего, ScaleTo десять раз в секунду четыре
-- секунды — событие редкое, и это единственная витрина цены проигрыша.
local WRECK_SECONDS = 12
local WRECK_RISE = 4.2      -- за сколько секунд разворачивается
local WRECK_MAX_H = 19   -- ×0.8 с картой
local WRECK_DETAIL = 0.75
local WRECK_MAX_PARTS = 420
local WRECK_ROOTS = 7
local WRECK_STEP = 0.1
-- Семечко, выпавшее у проросшего. Лежит рядом с деревом, пока его кто-нибудь
-- не поднимет или не пройдёт срок: забег продолжает ДРУГОЙ, а не сама
-- добыча пропадает. Ноша подгоняется по высоте, как в руках (Config.spotSizes),
-- деталей столько же, сколько у ноши в руке.
local LOOSE_SECONDS = 120
local LOOSE_MAX_PARTS = 14
local LOOSE_LABEL = { "Tiny", "Small", "Medium", "Large", "Colossal" }

-- userId -> { biome, slot, mutation, size, sproutAt, life }
local carried: { [number]: any } = {}
-- кто умер именно от корней: чтобы после возрождения сказать, что случилось
local rootedDeath: { [number]: boolean } = {}

-- Разряды в числе очков: «+456656 SPEED» читается кашей.

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

-- Как называть ношу игроку. В руках всегда семечко, поэтому породу
-- вслух не произносим — правило и его причина живут в Seeds.callIt.
-- Обёртка нужна ради артикля: три тоста переноса начинают им предложение.
local function callIt(slot): string
	if slot and slot.kind == "plant" then return "The plant" end
	return "The " .. Seeds.callIt("seed"):lower()
end


----------------------------------------------------------------
-- Сколько времени есть на дорогу
----------------------------------------------------------------
-- Дорога меряется от ДАЛЬНЕГО края локации, а не от её середины: лунка может
-- лечь где угодно, и считать надо худший случай. Кто копал у входа, получает
-- фору бесплатно. Запас поверх дороги тает с глубиной.
-- Срок считается по ОПОРНОЙ скорости локации, а не по той, с какой игрок
-- бежит. Раньше в обеих формулах стояла одна и та же база, поэтому запас
-- всюду равнялся плоскому margin: 91% на лугу против 3% на вулкане. Скорость
-- при этом не была воротами вообще — любая купленная уходила в излишек.
--
-- Теперь запас одинаков на опорной скорости своей локации: пришёл медленнее —
-- не донёс, быстрее — можешь рискнуть биомом глубже. Это и есть лестница.
function Carry.sproutSeconds(biome: number, size: number?): number
	local zone = Config.zoneById(biome)
	local far = zone and zone.z1 or (Config.threshold - 8)
	-- НУЖНАЯ скорость локации (Config.zones[].need), не опорная: с ней
	-- семечко с дальнего края доносится впритык, медленнее — нет
	local need = (zone and (zone.need or zone.ref)) or BASE_SPEED
	local run = math.max(0, far - Config.threshold) / (need * (1 - Carry.drag(size)))
	-- у локации может быть свой множитель запаса (вулкан 0.871 — 28 с)
	return run * Config.carrySlack * ((zone and zone.slack) or 1) + Config.carryFlat
end

----------------------------------------------------------------
-- Состояние на персонаже
----------------------------------------------------------------
-- Клиент рисует ношу по этим атрибутам. Время конца — по общим серверным
-- часам, чтобы каждый клиент дотикивал сам и без единого сообщения.
local function mark(character: Model?, slot)
	if not character then return end
	character:SetAttribute("CarryBiome", slot and slot.biome or nil)
	character:SetAttribute("CarrySlot", slot and slot.slot or nil)
	-- «seed» из коридора или «plant», украденное с чужой грядки. Клиент
	-- по этому рисует семечко или взрослое растение и решает, вить ли лозы.
	character:SetAttribute("CarryKind", slot and slot.kind or nil)
	character:SetAttribute("CarryMutation", slot and slot.mutation or nil)
	character:SetAttribute("CarrySproutAt", slot and slot.sproutAt or nil)
	character:SetAttribute("CarryLife", slot and slot.life or nil)
	-- Размер норы. Без него клиент рисует любую добычу одинаковой,
	-- и бежать за колоссальной лункой через полкарты нет смысла.
	character:SetAttribute("CarrySize", slot and slot.size or nil)
	if not slot then
		character:SetAttribute("Rooted", nil)
		character:SetAttribute("RootedUntil", nil)
	end
end

-- Вернуть краденое хозяину, если вор не донёс. Ставит Garden при старте:
-- прямой require замкнул бы круг, Garden сам зовёт Carry.
Carry.returnPlant = nil :: ((fromUserId: number, entry: any) -> boolean)?

local function giveBack(slot): boolean
	if slot.kind ~= "plant" or not slot.from or not slot.entry then return false end
	if not Carry.returnPlant then return false end
	local ok, res = pcall(Carry.returnPlant, slot.from, slot.entry)
	if not ok then
		warn("[Carry] возврат растения: " .. tostring(res))
		return false
	end
	return res == true
end

function Carry.holding(player: Player)
	return carried[player.UserId]
end

function Carry.pickUp(player: Player, seed): (boolean, string)
	if carried[player.UserId] then return false, "Your hands are full" end
	-- Руки заняты с этой секунды: то, что было в руке — бита, семечко из
	-- слотов, — снимается. Дальше за этим следит Gear по ChildAdded, но
	-- уже надетое ChildAdded не дёрнет.
	local hum = player.Character and player.Character:FindFirstChildWhichIsA("Humanoid")
	if hum then hum:UnequipTools() end
	local data = Profile.get(player)
	if not data then return false, "Loading" end

	-- УКРАДЕННОЕ РАСТЕНИЕ — та же ноша, но без часов. Прорастать ему
	-- некуда, оно уже выросло; бежит с ним вор почти на базовой скорости
	-- (Shops.stealSpeed), и порог у него другой — не вход в коридор,
	-- а СВОЙ огород. Место меряется по складу: туда оно и ляжет.
	if seed.kind == "plant" then
		if not Items.room(player, "plant") then
			return false, ("Storage full — %d/%d plants"):format(
				Items.countKind(player, "plant"), Items.cap(data, "plant"))
		end
		local slot = {
			kind = "plant", biome = seed.biome, slot = seed.slot, mutation = seed.mutation,
			size = seed.size or 1, from = seed.from, entry = seed.entry,
		}
		carried[player.UserId] = slot
		mark(player.Character, slot)
		Carry.refresh(player)
		return true, "Run it to your garden"
	end

	-- Место меряется по СЕМЕЧКАМ: собранные растения лежат на складе и не
	-- должны мешать копать.
	if not Items.room(player, "seed") then
		return false, ("Backpack full — %d/%d seeds"):format(
			Items.countKind(player, "seed"), Items.cap(data, "seed"))
	end

	-- ПОДНЯТОЕ С ЗЕМЛИ ЖИВЁТ КОРОЧЕ В 1.5 РАЗА ЗА КАЖДОЕ ПАДЕНИЕ — и только
	-- (19 сентября 2026; владелец: «таймер, когда кто-то теряет семечко,
	-- уменьшается не в 1.5 раза, а во много — пофикси»). Один день (17 сентября)
	-- поднявший бежал с ОСТАТКОМ часов уронившего: это закрывало эстафету
	-- «уронил — подобрал», но на деле после смерти на полпути следующему
	-- доставались считанные секунды, и семечко пропадало для всех. Владелец
	-- выбрал прежнее правило: срок заново, делённый на carryDrop^падений
	-- (67 % → 44 % → 30 %). Цена — эстафета: за три хода семечко уезжает
	-- до трёх дорог вместо одной (ряд 1/1.5 + 1/1.5² + … сходится к двум
	-- лишним) — принято сознательно. `left` в записи не читается; в подсказке
	-- на земле пишется срок, который получит поднявший.
	local drops = seed.drops or 0
	local full = Carry.sproutSeconds(seed.biome, seed.size)
	local life = math.max(1, full / ((Config.carryDrop or 1.5) ^ drops))
	local slot = {
		kind = "seed", biome = seed.biome, slot = seed.slot, mutation = seed.mutation, size = seed.size,
		life = life, sproutAt = workspace:GetServerTimeNow() + life, drops = drops,
	}
	carried[player.UserId] = slot
	mark(player.Character, slot)
	Carry.refresh(player)
	return true, ("Carry it home — %ds"):format(math.floor(life))
end

-- Подвинуть часы ноши. Нужно только отладке: ждать по тридцать секунд
-- на каждую проверку прорастания — это полчаса на десяток заходов.
-- Клиент пересчитает долю сам, атрибуты для него и есть часы.
function Carry.hurry(player: Player, seconds: number?): boolean
	local slot = carried[player.UserId]
	if not slot then return false end
	slot.sproutAt = workspace:GetServerTimeNow() + (seconds or 1)
	mark(player.Character, slot)
	return true
end

-- Снять ношу с рук. Краденое растение при этом ВОЗВРАЩАЕТСЯ хозяину —
-- из любого места, откуда его снимают: перераскладка зон, отладка, что
-- угодно. Первая версия возвращала только по смерти и выходу, и вор мог
-- стереть чужое растение навсегда, просто дождавшись перераскладки
-- с ношей в коридоре — таймер до неё нарисован в HUD.
function Carry.drop(player: Player): boolean
	local slot = carried[player.UserId]
	if not slot then return false end
	carried[player.UserId] = nil
	mark(player.Character, nil)
	Carry.refresh(player)
	return giveBack(slot)
end

-- Потерять ношу с объяснением. Молча исчезнувшее семечко читается поломкой,
-- а не правилом: за ним бежали через полкарты.
function Carry.lose(player: Player, why: string)
	local slot = carried[player.UserId]
	if not slot then return end
	local name = callIt(slot)
	local back = Carry.drop(player)
	if slot.kind == "plant" then
		notify(player, back and "The plant went back to its owner" or "The plant was lost", "bad")
	else
		notify(player, ("%s — %s"):format(name, why), "bad")
	end
end

-- Порог. У семечка это вход в коридор: Config.threshold, всё что ближе —
-- уже база. У краденого растения — собственный огород: донести надо
-- не «домой вообще», а за свою калитку, и там оно ложится на склад.
local function crossed(player: Player, slot): boolean
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	if slot and slot.kind == "plant" then
		local mine = Plots.of(player)
		return mine ~= nil and Defense.inside(mine, hrp.Position)
	end
	return hrp.Position.Z < Config.threshold - 4
end


local function stow(player: Player, slot)
	local info = Seeds.info(slot.biome, slot.slot, slot.mutation, slot.size)
	carried[player.UserId] = nil
	mark(player.Character, nil)

	-- Краденое: на склад, без очков скорости — за дорогу по базе не платят,
	-- платят за коридор. Породу называем: это взрослое растение, а не семечко.
	if slot.kind == "plant" then
		local ok = Items.add(player, {
			kind = "plant", biome = slot.biome, slot = slot.slot, mutation = slot.mutation,
			size = slot.size, stored = true,
		})
		Carry.refresh(player)
		if ok then
			Net.event("Sound"):FireClient(player, "deliver", 0.9)
			notify(player, ("%s is yours — it's in your storage"):format(info and info.label or "The plant"), "good")
		else
			local back = giveBack(slot)
			notify(player, back and "Storage full — the plant went back to its owner"
				or "Storage full — the plant was lost", "bad")
		end
		return
	end

	-- Ложится в панель BACKPACK, а не в нижние слоты: хотбар наполняется
	-- только явным EQUIP. Текст уведомления это и так говорил.
	-- Размер переживает дорогу домой: без него семечко из колоссальной норы
	-- лежало бы в рюкзаке неотличимо от мелкого.
	local ok = Items.add(player, {
		kind = "seed", biome = slot.biome, slot = slot.slot, mutation = slot.mutation,
		size = slot.size, stored = true,
	})
	-- ОЧКОВ СКОРОСТИ ЗА ДОСТАВКУ БОЛЬШЕ НЕТ (владелец, сентябрь 2026:
	-- «не нравится, что получаешь скорость, когда доносишь семечку —
	-- убери»). Скорость теперь только с велосипеда (ставки ×1.5), трейлов
	-- и ступеней за Robux; доставка платит семечком и глубиной для дейлика.
	local data = Profile.get(player)
	if ok and data then
		-- Глубина, из которой игрок УЖЕ доносил. По ней ежедневная награда
		-- решает, из какого биома дарить семечко: подарок никогда не должен
		-- перепрыгивать локацию. Пишется здесь, а не при выкапывании.
		data.deepest = math.max(data.deepest or 1, slot.biome)
		-- Бейджи за доставку: секрет, колоссальное, тень, вулкан (Badges).
		Badges.onDelivered(player, slot)
		-- Колоссальное звучит иначе, чем мелкое: та же лестница, что была
		-- у очков, только по размеру норы.
		local big = (slot.size or 1) >= 4
		Net.event("Sound"):FireClient(player, big and "deliver_big" or "deliver", big and 1.0 or 1.12)
	end
	Carry.refresh(player)
	-- Доставил — калитка, которую держала ноша, отпускается сразу.
	Defense.refresh(player)
	notify(player, ok
		and ("%s is safe — check your backpack"):format(callIt(slot))
		or "Backpack full — the seed was lost", ok and "good" or "bad")
end

----------------------------------------------------------------
-- Проросло в руках
----------------------------------------------------------------
-- Пять секунд игрок стоит корнями в земле и ничего не может, потом умирает
-- и возрождается дома. Морозим скоростью и прыжком, а не PlatformStand:
-- тот роняет персонажа в тряпичную куклу и выглядит поломкой, а не сюжетом.
-- Дерево на месте гибели. Строит СЕРВЕР, а не клиент: персонаж исчезает
-- через пять секунд, а вместе с ним исчезли бы и все атрибуты, по которым
-- клиент его рисует. К тому же это должны видеть все, а не только погибший.
--
-- Правило «сервер не трогает физику персонажа» здесь не нарушается: модель
-- ставится в мир и к персонажу не крепится ничем.
local SOIL_A, SOIL_B = Color3.fromRGB(58, 40, 26), Color3.fromRGB(84, 60, 40)
local ROOT_A, ROOT_B = Color3.fromRGB(96, 64, 36), Color3.fromRGB(70, 46, 26)
local LEAF_A, LEAF_B = Color3.fromRGB(118, 196, 78), Color3.fromRGB(64, 150, 52)

-- Корни, комья и пятно почвы вокруг подножия: своя модель, растёт
-- быстрее дерева (за 0.9 с) — сначала земля вздыбливается, потом лезет ствол.
local function wreckSoil(at: Vector3, seed: number): Model
	local Common = Plants.Common
	local m = Instance.new("Model")
	m.Name = "WreckSoil"
	local r = Random.new(seed)
	-- пятно взрытой земли
	local disc = Common.part(m, Enum.PartType.Cylinder, Vector3.new(0.24, 13, 13),
		CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL_A, Enum.Material.Ground)
	disc.Name = "Disc"
	-- корни: из центра наружу, горбом вверх и в землю
	for i = 1, WRECK_ROOTS do
		local a = (i / WRECK_ROOTS) * math.pi * 2 + r:NextNumber(-0.25, 0.25)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local len = r:NextNumber(4.4, 6.4)
		local pts = {
			dir * 0.5 + Vector3.new(0, 0.1, 0),
			dir * (len * 0.35) + Vector3.new(0, r:NextNumber(0.9, 1.5), 0),
			dir * (len * 0.7) + Vector3.new(0, r:NextNumber(0.5, 0.9), 0),
			dir * len + Vector3.new(0, -0.4, 0),
		}
		Common.tube(m, pts, r:NextNumber(1.2, 1.6), 0.35, ROOT_A, ROOT_B, Enum.Material.Wood)
	end
	-- комья вынутой земли
	for i = 1, 14 do
		local a = r:NextNumber(0, math.pi * 2)
		local d = r:NextNumber(2.2, 6.2)
		local sz = r:NextNumber(0.7, 1.5)
		Common.part(m, Enum.PartType.Ball, Vector3.new(sz * 1.3, sz * 0.8, sz),
			CFrame.new(math.cos(a) * d, sz * 0.25, math.sin(a) * d) * CFrame.Angles(0, a, r:NextNumber(-0.4, 0.4)),
			(i % 2 == 0) and SOIL_A or SOIL_B, Enum.Material.Ground)
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.CanQuery, d.CanTouch = false, false end
	end
	m.WorldPivot = CFrame.new(0, 0, 0)
	m:PivotTo(CFrame.new(at))
	return m
end

local function emitter(parent: BasePart, name: string, texture: string, colors: ColorSequence, size: NumberSequence, life: NumberRange, speed: NumberRange, spread: Vector2)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = texture
	e.Color = colors
	e.Size = size
	e.Lifetime = life
	e.Speed = speed
	e.SpreadAngle = spread
	e.Rate = 0
	e.Parent = parent
	return e
end

local function wreck(slot, at: Vector3)
	local set = Plants.biomes[slot.biome]
	local spec
	for _, e in ipairs(set and set.order or {}) do
		if e.slot == slot.slot then spec = e end
	end
	if not spec then return end

	local prev = Plants.Common.detail
	Plants.Common.detail = WRECK_DETAIL
	local ok, model = pcall(Plants.build, slot.biome, "plants", spec.plant)
	Plants.Common.detail = prev
	if not ok or typeof(model) ~= "Instance" then return end

	model.Name = "Wreck"
	-- Мутация видна и на дереве гибели: оно того же вида и той же мутации,
	-- что несли, — иначе все вокруг видели бы обычную яблоню там, где
	-- пропала тень.
	Mutate.apply(model, slot.mutation, { lights = true, rate = 0.7 })
	Rarity.apply(model, Seeds.rarity[slot.slot], { lights = true, rate = 0.7 })

	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			d.CastShadow = false
			table.insert(parts, d)
		end
	end
	if #parts > WRECK_MAX_PARTS then
		table.sort(parts, function(a, b)
			return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
		end)
		for i = WRECK_MAX_PARTS + 1, #parts do parts[i]:Destroy() end
	end

	-- Масштаб считается от ОРИГИНАЛА, а не от нынешнего вида: строители
	-- растений кое-где применили ScaleTo сами, и «поделить цель на нынешний
	-- габарит» промахивается тем сильнее, чем мельче цель.
	local g0 = math.max(0.001, model:GetScale())
	local _, box0 = model:GetBoundingBox()
	local full = math.min(0.44, WRECK_MAX_H / math.max(1, box0.Y / g0))
	-- Насыпь тонет в землю, как на грядке: отметка Sink (низ коробки →
	-- макушка купола) кладётся вровень с землёй, наружу торчат корни и комья.
	local sink = (model:GetAttribute("Sink") or 0) / g0
	model.Parent = workspace

	-- Земля вокруг подножия и эффекты
	local soil = wreckSoil(at, (slot.slot or 1) * 131 + (slot.biome or 1))
	soil.Parent = workspace
	local mut = (slot.mutation and slot.mutation ~= "none") and Seeds.mutation(slot.mutation) or nil
	local accent = mut and mut.color or LEAF_A
	local base = Instance.new("Part")
	base.Name = "WreckFX"
	base.Size = Vector3.new(1, 1, 1)
	base.Transparency = 1
	base.Anchored, base.CanCollide, base.CanQuery, base.CanTouch = true, false, false, false
	base.CFrame = CFrame.new(at + Vector3.new(0, 0.6, 0))
	base.Parent = soil
	local dust = emitter(base, "Dust", "rbxasset://textures/particles/smoke_main.dds",
		ColorSequence.new(Color3.fromRGB(150, 112, 74), Color3.fromRGB(70, 50, 32)),
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.4), NumberSequenceKeypoint.new(1, 6.5) }),
		NumberRange.new(0.9, 1.5), NumberRange.new(7, 12), Vector2.new(85, 85))
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	dust.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	dust.Acceleration = Vector3.new(0, -6, 0)
	local sparks = emitter(base, "Sparks", "rbxasset://textures/particles/sparkles_main.dds",
		ColorSequence.new(accent, Color3.new(1, 1, 1)),
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 0) }),
		NumberRange.new(1.0, 1.7), NumberRange.new(9, 16), Vector2.new(60, 60))
	sparks.LightEmission = 0.85
	sparks.Acceleration = Vector3.new(0, -10, 0)
	local crown = base:Clone()
	crown.Name = "WreckCrown"
	for _, c in ipairs(crown:GetChildren()) do c:Destroy() end
	crown.Parent = soil
	local leaves = emitter(crown, "Leaves", "rbxasset://textures/particles/explosion01_implosion_main.dds",
		ColorSequence.new(LEAF_A, LEAF_B),
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.6, 1.3), NumberSequenceKeypoint.new(1, 0.4) }),
		NumberRange.new(1.8, 2.8), NumberRange.new(2, 5), Vector2.new(120, 120))
	leaves.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	leaves.Acceleration = Vector3.new(0, -2.5, 0)
	leaves.Drag = 1.2
	leaves.Rotation = NumberRange.new(0, 360)
	leaves.RotSpeed = NumberRange.new(-90, 90)
	local glow = Instance.new("PointLight")
	glow.Color = accent
	glow.Brightness = 1.6
	glow.Range = 16
	glow.Parent = crown

	-- Пыль и искры бьют в момент, когда земля вздыбилась
	dust:Emit(34)
	sparks:Emit(22)
	sparks.Rate = 14
	leaves.Rate = 16
	Audio.world("plant", base)

	-- Растёт из земли, а не появляется целиком: игрок стоит оплетённым
	-- и смотрит, как оно из него лезет. Кривая — резкий рывок ростка
	-- в начале (ease-out) и перехлёст на 5 % под самый конец. После
	-- КАЖДОГО ScaleTo модель садится на землю заново — иначе она то висит
	-- в воздухе, то уходит под неё.
	local born = os.clock()
	task.spawn(function()
		while model.Parent do
			local age = os.clock() - born
			local t = math.clamp(age / WRECK_RISE, 0, 1)
			local ease = 1 - (1 - t) ^ 2.4
			local bump = 1 + 0.05 * math.sin(math.pi * math.clamp((t - 0.75) / 0.25, 0, 1))
			local scale = full * (0.08 + 0.92 * ease) * bump
			model:ScaleTo(scale)
			local pivot, box = model:GetBoundingBox()
			local bottom = pivot.Position.Y - box.Y / 2
			model:PivotTo(model:GetPivot() + Vector3.new(
				at.X - pivot.Position.X, at.Y - sink * scale - bottom, at.Z - pivot.Position.Z))
			crown.CFrame = CFrame.new(at.X, pivot.Position.Y + box.Y * 0.35, at.Z)
			-- земля вздыбливается за девять десятых секунды
			local ts = math.clamp(age / 0.9, 0, 1)
			soil:ScaleTo(0.15 + 0.85 * (1 - (1 - ts) ^ 2))
			soil:PivotTo(CFrame.new(at))
			glow.Brightness = 1.6 * (1 - t * 0.7)
			if t >= 1 then break end
			task.wait(WRECK_STEP)
		end
		-- выросло: искры и подсветка гаснут, листья сыплются реже
		sparks.Rate = 0
		leaves.Rate = 5
		for i = 1, 10 do
			glow.Brightness = 0.5 * (1 - i / 10)
			task.wait(0.12)
		end
		glow.Enabled = false
	end)
	task.delay(WRECK_SECONDS, function() model:Destroy(); soil:Destroy() end)
end

----------------------------------------------------------------
-- Выпавшее семечко
----------------------------------------------------------------
local function looseRoot(): Folder?
	local map = workspace:FindFirstChild("Map")
	if not map then return nil end
	local f = map:FindFirstChild("LooseSeeds")
	if not f then
		f = Instance.new("Folder")
		f.Name = "LooseSeeds"
		f.Parent = map
	end
	return f
end

-- Все выпавшие семечки разом: зовёт перераскладка зон, коридор накрыт
-- белым блоком и старое там гибнет вместе с норами.
function Carry.clearLoose()
	local f = looseRoot()
	if f then f:ClearAllChildren() end
end

-- КУДА КЛАСТЬ УПАВШЕЕ (16 сентября 2026; владелец: «семечко при прорастании
-- не всегда выпадает — бахается и пропадает»). Раньше точка бралась одним
-- лучом в пяти студах от ног в случайную сторону: у стены она попадала
-- внутрь стены (луч из толщи стены её не видит и уходит на пол под ней),
-- у декора — внутрь камня или на крышу грибного домика, куда не дотянуться.
-- Теперь перебираются восемь направлений на трёх радиусах, и точка годится,
-- только если луч упёрся не в декор (мост — пол, вода не считается) и над
-- ней нет ни стены, ни декора. Не нашлось — ложится ровно под ноги: там
-- игрок стоял, значит место проходимое. Дерево гибели и сами упавшие
-- семечки у луча не на пути: у них CanQuery снят.
local function landing(near: Vector3): Vector3
	local map = workspace:FindFirstChild("Map")
	local scenery = map and map:FindFirstChild("Scenery")
	local sea = scenery and scenery:FindFirstChild("Sea")
	local bridge = sea and sea:FindFirstChild("Bridge")
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	local root = looseRoot()
	if root then table.insert(ignore, root) end
	if sea then table.insert(ignore, sea) end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(ignore, pl.Character) end
	end
	ray.FilterDescendantsInstances = ignore
	local solid = {}
	local walls = map and map:FindFirstChild("Walls")
	if walls then table.insert(solid, walls) end
	if scenery then
		for _, zone in ipairs(scenery:GetChildren()) do
			if zone ~= sea then table.insert(solid, zone) end
		end
	end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = solid
	for _, dist in ipairs({ 7, 4, 0 }) do
		local n = dist > 0 and 8 or 1
		local a0 = math.random() * math.pi * 2
		for k = 0, n - 1 do
			local a = a0 + k / n * math.pi * 2
			local p = near + Vector3.new(math.cos(a), 0, math.sin(a)) * dist
			local hit = workspace:Raycast(p + Vector3.new(0, 8, 0), Vector3.new(0, -40, 0), ray)
			if hit then
				local onDecor = scenery ~= nil and hit.Instance:IsDescendantOf(scenery)
					and not (bridge ~= nil and hit.Instance:IsDescendantOf(bridge))
				if not onDecor then
					local at = hit.Position
					local blocked = #solid > 0 and #workspace:GetPartBoundsInBox(
						CFrame.new(at + Vector3.new(0, 1.6, 0)), Vector3.new(2.6, 3, 2.6), overlap) > 0
					if not blocked then return at end
				end
			end
		end
	end
	return near
end

-- Срок поднявшего считается от числа падений (Config.carryDrop^падений),
-- одинаково для сброса, смерти, выхода и прорастания в руках; `left`
-- на модели — этот срок в секундах, для подсказки и Debug.
local function dropLoose(slot, near: Vector3)
	local root = looseRoot()
	local set = Plants.biomes[slot.biome]
	local spec
	for _, e in ipairs(set and set.order or {}) do
		if e.slot == slot.slot then spec = e end
	end
	if not root or not spec then return end

	local prev = Plants.Common.detail
	Plants.Common.detail = 0.5
	local ok, model = pcall(Plants.build, slot.biome, "seeds", spec.seed)
	Plants.Common.detail = prev
	if not ok or typeof(model) ~= "Instance" then return end
	model.Name = "Loose"
	-- Мутация видна и на упавшем семечке — как в руках и на грядке:
	-- тот, кто подбирает, видит, за чем бежит. У тени над ним столб.
	Mutate.apply(model, slot.mutation, { lights = true, rate = 0.6 })

	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
			table.insert(parts, d)
		end
	end
	table.sort(parts, function(a, b) return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z end)
	for i = LOOSE_MAX_PARTS + 1, #parts do parts[i]:Destroy() end

	-- По высоте, итерациями: ScaleTo считает от оригинала.
	local target = (Config.spotSizes[math.clamp(slot.size or 1, 1, #Config.spotSizes)] or {}).carry or 2.4
	for _ = 1, 4 do
		local _, box = model:GetBoundingBox()
		if box.Y < 0.01 then break end
		local k = target / box.Y
		if math.abs(k - 1) < 0.01 then break end
		model:ScaleTo(model:GetScale() * k)
	end

	-- В стороне от дерева, на проходимую землю (landing): под самим стволом
	-- его не видно, в стене и в декоре — не достать.
	local at = landing(near)
	local drops = (slot.drops or 0) + 1
	-- срок поднявшего: полный, делённый на 1.5 за каждое падение
	local left = Carry.sproutSeconds(slot.biome, slot.size) / ((Config.carryDrop or 1.5) ^ drops)
	-- меньше секунды подбирать нечего: семечко проросло бы в руках тут же
	if left < 1 then model:Destroy() return end

	local pivot, box = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() + Vector3.new(at.X - pivot.Position.X, at.Y - (pivot.Position.Y - box.Y / 2), at.Z - pivot.Position.Z))
	model:SetAttribute("Biome", slot.biome)
	model:SetAttribute("Slot", slot.slot)
	model:SetAttribute("Mutation", slot.mutation)
	model:SetAttribute("Size", slot.size or 1)
	model:SetAttribute("Drops", drops)
	model:SetAttribute("Left", left)
	model.Parent = root

	-- Светящийся круг под ним: семечко в два студа на траве иначе не найти.
	local ring = Instance.new("Part")
	ring.Name = "Ring"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.14, target * 2.2, target * 2.2)
	ring.CFrame = CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = Color3.new(1, 1, 1)
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.55
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Parent = model

	local anchor = Instance.new("Part")
	anchor.Name = "Prompt"
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(at + Vector3.new(0, 1.5, 0))
	anchor.Transparency = 1
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery = true, false, false
	anchor.Parent = model
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickUp"
	prompt.ActionText = "Pick up"
	-- Сколько секунд осталось у поднявшего — прямо на подсказке
	prompt.ObjectText = ("%s Seed · %ds left"):format(LOOSE_LABEL[slot.size or 1] or "Dropped",
		math.floor(left + 0.5))
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function(player)
		if not model.Parent then return end
		if Carry.incapacitated(player.Character) then
			notify(player, "You cannot move a finger", "bad")
			return
		end
		if carried[player.UserId] then
			notify(player, "Your hands are full — take that one home first", "bad")
			return
		end
		if not Items.room(player, "seed") then
			notify(player, "Backpack full — plant one or buy room at UPGRADES", "bad")
			return
		end
		-- Гаснет до выдачи: двое дожимают одновременно, семечко одно.
		prompt.Enabled = false
		local ok, msg = Carry.pickUp(player, {
			biome = slot.biome, slot = slot.slot, mutation = slot.mutation, size = slot.size or 1,
			drops = drops, left = left,
		})
		if ok then
			Audio.world("dig_pop", at, { pitch = 1.2, volume = 0.8, rolloff = 60 })
			model:Destroy()
			notify(player, "Picked up a dropped seed — " .. msg, "good")
		else
			prompt.Enabled = true
			notify(player, msg, "bad")
		end
	end)
	task.delay(LOOSE_SECONDS, function() if model.Parent then model:Destroy() end end)
end

local function sprouted(player: Player, slot)
	local info = Seeds.info(slot.biome, slot.slot, slot.mutation, slot.size)
	carried[player.UserId] = nil

	local character = player.Character
	local hum = character and character:FindFirstChildWhichIsA("Humanoid")
	if not character or not hum or hum.Health <= 0 then
		mark(character, nil)
		return
	end

	-- Атрибуты ноши НЕ гасим: по ним клиент подменит семечко взрослым
	-- растением и вырастит его из-под ног. Всё снимет смерть — иначе пять
	-- секунд игрок стоит без единого объяснения, почему не идёт.
	character:SetAttribute("Rooted", true)
	character:SetAttribute("RootedUntil", workspace:GetServerTimeNow() + ROOTED_SECONDS)
	rootedDeath[player.UserId] = true

	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.AutoRotate = false
	hum.Sit = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	notify(player, ("%s took root in your hands"):format(callIt(slot)), "bad")
	-- Треск корней слышат все вокруг: чужая гибель предупреждает остальных,
	-- что здесь уже кто-то не донёс.
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if torso then Audio.world("root_grab", torso :: BasePart) end

	-- Из-под ног лезет ровно то растение, чьё семечко нёс, а само семечко
	-- падает рядом: забег не пропал, его может продолжить любой другой.
	local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp then
		local foot = hrp.Position - Vector3.new(0, (hum.HipHeight or 2) + hrp.Size.Y / 2, 0)
		task.spawn(wreck, slot, foot)
		-- проросшее падает по общему правилу: поднявший получит срок ÷1.5
		-- за каждое падение (см. dropLoose)
		task.spawn(dropLoose, slot, foot)
	end

	-- Rooted снимает смерть, а не этот таймер: между снятием атрибута и
	-- Health = 0 проходит кадр, и в него успевает Carry.refresh из лавки,
	-- сада или велосипеда — игрок получил бы скорость назад и шагнул.
	task.delay(ROOTED_SECONDS, function()
		if player.Character ~= character then return end
		if hum.Health > 0 then hum.Health = 0 end
	end)
end

-- НОША СНЯТА НЕ КОРНЯМИ — сброс персонажа, любая смерть, выход с сервера
-- (16 сентября 2026; владелец: «если игрок ресетается, семечко тоже
-- должно выпадать и лежать на земле, чтобы другой поднял — иначе оно
-- просто пропадает»). Семечко ложится на землю там, где игрок стоял
-- (последняя точка из такта, если персонажа уже нет), с тем же счётчиком
-- падений — поднявший получит половину срока. Краденое растение, как
-- и прежде, уезжает хозяину. До этого любая смерть кроме корней
-- теряла семечко насовсем, и это читалось багом.
local function shed(player: Player, slot)
	if slot.kind == "plant" then return giveBack(slot) end
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = character and character:FindFirstChildWhichIsA("Humanoid")
	local foot = slot.lastPos
	if hrp then
		foot = hrp.Position - Vector3.new(0, ((hum and hum.HipHeight) or 2) + hrp.Size.Y / 2, 0)
	end
	if not foot then return false end
	task.spawn(dropLoose, slot, foot)
	return true
end

----------------------------------------------------------------
-- Скорость
----------------------------------------------------------------
-- Тормозит только то, что в руках: сложенное в инвентарь уже не мешает бежать.
-- Риск должен быть в дороге домой, а не в накоплениях.
-- Насколько тормозит ноша. Одно место на модуль: то же число нужно и расчёту
-- времени до прорастания, а два места, считающих одно, разъедутся.
-- Семечко тормозит МЯГКО (владелец, сентябрь 2026: «тяжёлые семечки
-- замедляют, но не сильно — в разы меньше, чем краденое дерево»): 2 % за
-- ступень размера, колоссальное −10 % (было 5 % и −25 %). Краденое
-- растение считается отдельно, Shops.stealSpeed, и там вес честный.
function Carry.drag(size: number?): number
	return math.min(0.10, (size or 1) * 0.02)
end

-- Оглушён ли персонаж чужим гиром прямо сейчас. Срок лежит атрибутом
-- по серверным часам: его читает и скорость здесь, и клиент для картинки.
function Carry.stunned(character: Model?): boolean
	return character ~= nil and (character:GetAttribute("StunUntil") or 0) > workspace:GetServerTimeNow()
end

-- Не может ни шагнуть, ни нажать: оплетён ИЛИ оглушён. Одна проверка на
-- копание, посадку, сбор, кражу и гир — иначе «ничего не двигается»
-- запрещало бы только ходьбу, а тазер и ловушка не мешали бы дёргать
-- подсказку кражи с четырнадцати студов.
-- …И ТРУП (владелец, сентябрь 2026: «проросло, лежишь на полу — и можешь
-- подбирать семечко; в последнюю секунду перед возрождением подбираешь,
-- и оно пропадает»). Смерть снимает Rooted, а тело лежит до респауна ещё
-- три секунды и всё это время могло держать подсказку: семечко уходило
-- в руки трупу и исчезало вместе с ним. Мёртвый — тоже недееспособен.
function Carry.incapacitated(character: Model?): boolean
	if not character then return false end
	if character:GetAttribute("Rooted") == true or Carry.stunned(character) then return true end
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	return hum == nil or hum.Health <= 0
end

-- Снаряд в руках (Tool с Gear = "lift" внутри персонажа)
function Carry.liftHeld(character: Model?): boolean
	if not character then return false end
	for _, t in ipairs(character:GetChildren()) do
		if t:IsA("Tool") and t:GetAttribute("Gear") == "lift" then return true end
	end
	return false
end

function Carry.speed(data, player: Player?): number
	-- Кривая живёт в общем модуле: то же число рисует счётчик в углу экрана,
	-- а два места, считающих одно, разъезжаются.
	local own = Shops.walkSpeed(data.speedPoints, Shops.tierMult(data.speedTier))
	local slot = player and carried[player.UserId]
	local v = own
	if slot then
		-- С КРАДЕНЫМ — почти на базе. Прокачка даёт вору пятнадцать процентов
		-- своей надбавки, а размер растения отнимает по студу за ступень:
		-- формула и причина в Shops.stealSpeed. Тормоз семечка сюда не входит —
		-- вес добычи уже учтён, и складывать два тормоза значило бы наказывать
		-- за одно дважды.
		if slot.kind == "plant" then
			v = Shops.stealSpeed(own, slot.size)
		else
			v = own * (1 - Carry.drag(slot.size))
		end
	end
	-- Чужой гир поверх всего: стан — ноль, луч — доля. Атрибуты ставит Gear,
	-- а считается здесь, чтобы скорость по-прежнему выходила из ОДНОГО места.
	local character = player and player.Character
	if character then
		local now = workspace:GetServerTimeNow()
		if (character:GetAttribute("StunUntil") or 0) > now then return 0 end
		-- СНАРЯД В РУКАХ — СТОИШЬ НА МЕСТЕ (26 сентября 2026; владелец: «чтобы
		-- я не мог ходить, пока держу гирю; снял — могу двигаться»). Tool
		-- с Gear = "lift" — ребёнок персонажа, пока он в руках; Lifts зовёт
		-- refresh на взятии и снятии.
		if Carry.liftHeld(character) then return 0 end
		if (character:GetAttribute("SlowUntil") or 0) > now then
			v *= 1 - math.clamp(character:GetAttribute("SlowMult") or 0, 0, 0.9)
		end
	end
	return v
end

function Carry.refresh(player: Player)
	local data = Profile.get(player)
	local character = player.Character
	if not data or not character then return end
	if character:GetAttribute("Rooted") then return end
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	if not hum then return end
	hum.WalkSpeed = Carry.speed(data, player)
	-- Оглушённый и не прыгает: иначе стан обходится прыжками на месте,
	-- а прыжок с толчка уносит дальше, чем задумано.
	hum.JumpPower = (Carry.stunned(character) or Carry.liftHeld(character)) and 0 or 50
end

----------------------------------------------------------------
local function tick()
	for _, player in ipairs(Players:GetPlayers()) do
		local slot = carried[player.UserId]
		if slot then
			local character = player.Character
			local hum = character and character:FindFirstChildWhichIsA("Humanoid")
			local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp and hum then
				-- последняя точка ног: если персонаж пропадёт без события смерти,
				-- семечку есть куда упасть
				slot.lastPos = hrp.Position - Vector3.new(0, (hum.HipHeight or 2) + hrp.Size.Y / 2, 0)
			end
			if not character or not hum or hum.Health <= 0 then
				carried[player.UserId] = nil
				mark(character, nil)
				shed(player, slot)
			elseif crossed(player, slot) then
				stow(player, slot)
			elseif slot.kind ~= "plant" and workspace:GetServerTimeNow() >= slot.sproutAt then
				sprouted(player, slot)
			end
		end
	end
end

function Carry.start()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(character)
			-- Умер с семечком в руках — семечко потеряно. Это и есть цена риска.
			-- Умер с краденым — оно возвращается хозяину: вор рисковал, хозяин нет.
			local prev = carried[player.UserId]
			local had = prev ~= nil
			carried[player.UserId] = nil
			mark(character, nil)
			local backOnSpawn = prev ~= nil and shed(player, prev)
			-- Скорость правим сразу, а не после паузы: иначе игрок успевает
			-- сделать шаг на той, что пришла из настроек места.
			Carry.refresh(player)

			-- Труп не должен держать растение и корни: гасим по смерти, а не
			-- по таймеру, чтобы между снятием и смертью не осталось кадра.
			local hum = character:WaitForChild("Humanoid", 10) :: Humanoid?
			if hum then
				hum.Died:Connect(function()
					local prev = carried[player.UserId]
					carried[player.UserId] = nil
					mark(character, nil)
					-- семечко падает там, где умер (сброс, лазеры, что угодно),
					-- краденое уезжает хозяину
					if prev then
						local dropped = shed(player, prev)
						if prev.kind ~= "plant" then
							notify(player, dropped and "You died — the seed fell where you stood" or "You died — the seed was lost", "bad")
						end
					end
				end)
			end

			task.wait(0.5)
			Carry.refresh(player)
			-- И ещё раз, когда ПРОФИЛЬ ДОЕХАЛ. Полсекунды хватает не всегда:
			-- одна неудача DataStore откладывает чтение на две секунды, и
			-- игрок с сорока миллиардами очков бегал бы на базовых 22, пока
			-- что-нибудь — велосипед, посадка, доставка — не дёрнет refresh
			-- само. Профиль это единственное, чего скорость ждёт.
			task.spawn(function()
				Profile.wait(player, 12)
				Carry.refresh(player)
			end)
			if rootedDeath[player.UserId] then
				rootedDeath[player.UserId] = nil
				notify(player, "It rooted you where you stood. You woke up at your gate.", "bad")
			elseif had then
				-- Сюда попадает только ноша, которую не снял Died (персонаж
				-- исчез без события): семечко уже упало через shed.
				notify(player, prev and prev.kind == "plant"
					and (backOnSpawn and "You dropped the plant — it went back to its owner"
						or "You dropped the plant — it was lost")
					or (backOnSpawn and "The seed fell where you stood" or "The seed was lost"), "bad")
			end
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(player)
		local prev = carried[player.UserId]
		carried[player.UserId] = nil
		rootedDeath[player.UserId] = nil
		-- вышел с семечком — оно остаётся лежать там, где он стоял
		if prev then shed(player, prev) end
	end)

	task.spawn(function()
		while true do
			task.wait(TICK)
			local ok, err = pcall(tick)
			if not ok then warn("[Carry] " .. tostring(err)) end
		end
	end)
end

return Carry
