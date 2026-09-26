--!nonstrict
-- Сад: посадка, рост, доход и сбор.
--
-- Сажать можно в любой точке открытого яруса — фиксированных лунок нет.
-- Сервер проверяет три вещи: точка внутри твоего яруса, ярус открыт, и рядом
-- не стоит другое растение. Клиент присылает только «хочу посадить»: свои
-- координаты он не передаёт, их берут с персонажа, иначе посадить можно было
-- бы куда угодно с подделанного клиента.
--
-- Пока растёт — в земле лежит модель семечка, созрело — на её месте вырастает
-- растение. Над каждым висит табличка с остатком времени или ценой.
--
-- Координаты грядки хранятся ОТНОСИТЕЛЬНО центра огорода. Огород игроку
-- выдаётся тот же, что и в прошлый раз, но если он занят — соседний, а
-- мировые координаты закинули бы весь сад на чужую грядку за двести студов.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Shared.Audio)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Plants = require(ReplicatedStorage.Shared.Plants)
local Mutate = require(ReplicatedStorage.Shared.Plants.Mutate)
local Rarity = require(ReplicatedStorage.Shared.Plants.Rarity)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local ShopList = require(ReplicatedStorage.Shared.Shops)
local EventCatalog = require(ReplicatedStorage.Shared.EventCatalog)
local Profile = require(script.Parent.Profile)
local Plots = require(script.Parent.Plots)
local Items = require(script.Parent.Items)
local Carry = require(script.Parent.Carry)
local Defense = require(script.Parent.Defense)

local Garden = {}

-- Одноразовый жест на персонаже: атрибут Gesture «имя|время», каждый
-- клиент играет его руками (Gestures.luau) и сам гасит по сроку; сервер
-- снимает атрибут через секунду, чтобы следующий такой же жест снова
-- читался переменой.
local function gesture(player: Player, name: string)
	local ch = player.Character
	if not ch then return end
	local tag = ("%s|%.3f"):format(name, workspace:GetServerTimeNow())
	ch:SetAttribute("Gesture", tag)
	task.delay(1, function()
		if ch.Parent and ch:GetAttribute("Gesture") == tag then ch:SetAttribute("Gesture", nil) end
	end)
end

-- Запретного круга между посадками БОЛЬШЕ НЕТ (владелец: «убери
-- ограничения на дальность, чтобы одно растение садить в другое — игрок
-- прячет редкое в нищем»). Ноль отключает проверку при посадке и при
-- возврате краденого; сетка свободных мест для старых записей идёт своим
-- шагом GRID_STEP.
local MIN_GAP = 0
local GRID_STEP = 22
local SEED_SCALE = 0.42     -- насколько ужимается семечко, пока лежит в грядке
-- Взрослое растение растёт В ВЫСОТУ, а не долей от полного роста. Раньше
-- доля 0.44 с потолком 24: яблоня в 57 студов упиралась в потолок, а
-- клубника в 20 выходила на девять — и тридцать видов из шестидесяти трёх
-- стояли ниже лестницы размеров. Владелец: «такие размеры для всех
-- деревьев, проследить». Теперь у каждого вида высота одна и та же, а
-- характер вида живёт в пропорциях: клубника — широкий куст в 24 студа,
-- подсолнух — тонкий стебель в те же 24.
local PLANT_H = Config.plantHeight
-- Размер норы виден и на грядке: индекс — размер норы 1..5, множитель
-- на PLANT_H. Лестница по просьбе владельца: крошечное — базовые 24 (первая
-- версия давала 16, «слишком маленькое»), дальше в полтора и в два раза
-- круче: 24 / 30 / 36 / 58 / 72 студа у любого вида. Колоссальное дерево
-- накрывает кроной полгрядки, и это задумано: «самое большое, чтобы прям
-- было большое». Лестница лежит в Config: ноша в руках берёт ту же.
local SIZE_GROW = Config.plantGrow
local PLANT_DETAIL = Config.plantDetail or 0.5   -- меньше долек в кроне, силуэт тот же
local SEED_FROM = 0.35      -- с какой доли начинает подрастать семечко
local RIPE_FROM = 0.30      -- с какой доли разворачивается пересаженное взрослое
local RIPE_GROW = 5         -- за сколько секунд оно разворачивается
-- Ждать конца срока, чтобы увидеть растение, скучно: полсрока в грядке лежит
-- камешек и ничего не происходит. На половине из семечка вылупляется росток
-- и дальше растёт уже деревом.
local SPROUT_AT = 0.5
-- Высота шва. Семечко упирается в неё потолком, росток с неё начинается —
-- и переход идёт без скачка у всех шестидесяти четырёх видов, ничего не
-- запоминая. Одной долей это не сшить: доля 0.30 совпадает с 0.42 только
-- у яблони, у клевера росток вылупился бы вдвое ниже семечка.
local SPROUT_H = 4.4   -- было 5.5: ×0.8 с картой
local TICK = 1
-- Сколько часов оффлайна оплачивается при входе. Без потолка вернувшийся
-- через неделю получает недельный доход разом, и вся экономика кончается.
local OFFLINE_CAP = 4 * 3600

-- "userId:entryId" -> { model, ready, player }
-- Ключ составной: номера записей выдаёт один счётчик на сервер, но профили
-- приходят с разных серверов и приносят свои. Ключ по одному номеру означал,
-- что вошедший вторым сносит растения первого.
local grown: { [string]: any } = {}

local function slotKey(player: Player, entryId: number): string
	return ("%d:%d"):format(player.UserId, entryId)
end

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

-- СВЕТ НА ГРЯДКЕ — ТОЛЬКО ВОКРУГ САМОГО РАСТЕНИЯ (владелец, сентябрь 2026:
-- «последние в лаве слишком сильно светятся, соседних растений не видно —
-- погасить или светить только в небольшой области цветка»). Лампы
-- строителей рассчитаны на стенд (Маленькое солнце 48/2.2, фонарь 44/2.4,
-- бездна 44/2.8, мутации до 24×3), и на грядке в тридцать студов такая
-- лампа красит соседей. Здесь, в единственном месте, где модель ложится
-- на грядку, дальность режется до LIGHT_RANGE, яркость до LIGHT_BRIGHT:
-- свечение материалом (неон) остаётся, лампа освещает только своё
-- подножие. В руках и на стенде лампы прежние.
local LIGHT_RANGE, LIGHT_BRIGHT = 12, 0.7
local function dimLights(model: Instance)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
			d.Range = math.min(d.Range, LIGHT_RANGE)
			d.Brightness = math.min(d.Brightness, LIGHT_BRIGHT)
		end
	end
end

local function entryOf(biome: number, slot: number)
	local set = Plants.biomes[biome]
	for _, e in ipairs(set and set.order or {}) do
		if e.slot == slot then return e end
	end
	return nil
end

-- 1 семечко, 2 росток, 3 зрелое. Модель пересобирается ровно на границе
-- 1→2; на 2→3 меняются только подсказка сбора и цвет подписи.
local function stageOf(age: number, grow: number): number
	if age >= grow then return 3 end
	if age >= grow * SPROUT_AT then return 2 end
	return 1
end

local function growFolder(plot: Instance): Folder
	local f = plot:FindFirstChild("Growing")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Growing"
		f.Parent = plot
	end
	return f
end

----------------------------------------------------------------
-- Координаты
----------------------------------------------------------------
local function world(plot: Instance, e): (number, number)
	local c = Plots.center(plot)
	return c.X + (e.dx or 0), c.Z + (e.dz or 0)
end

-- Свободная точка в открытом ярусе: сетка с шагом MIN_GAP, занятые пропущены.
-- Нужна тем записям, что пришли из старого формата и не попадают ни в один
-- ярус нынешнего огорода.
local function freeSpot(plot: Instance, data, skipId: number?): (number?, number?)
	local c = Plots.center(plot)
	local step = GRID_STEP
	for _, tier in ipairs(Plots.tiers(plot)) do
		if tier:GetAttribute("Unlocked") then
			local b = Plots.bounds(tier)
			if b.minX and b.maxX and b.minZ and b.maxZ then
				local x = b.minX + step * 0.6
				while x <= b.maxX - step * 0.6 do
					local z = b.minZ + step * 0.6
					while z <= b.maxZ - step * 0.6 do
						local free = true
						for _, e in ipairs(data.garden) do
							if e.id ~= skipId and e.dx then
								local ex, ez = world(plot, e)
								if Vector2.new(ex - x, ez - z).Magnitude < GRID_STEP * 0.5 then
									free = false
									break
								end
							end
						end
						if free then return x - c.X, z - c.Z end
						z += step
					end
					x += step
				end
			end
		end
	end
	return nil, nil
end

-- Перевод записи в относительные координаты и проверка, что она вообще
-- попадает в свой огород. Вызывается один раз при восстановлении.
local function localize(plot: Instance, data, e): boolean
	local c = Plots.center(plot)
	if not e.dx or not e.dz then
		e.dx = (e.x or c.X) - c.X
		e.dz = (e.z or c.Z) - c.Z
	end
	e.x, e.z = nil, nil
	local x, z = world(plot, e)
	if Plots.tierAt(plot, x, z) then return true end
	local dx, dz = freeSpot(plot, data, e.id)
	if not dx then return false end
	e.dx, e.dz = dx, dz
	return true
end

----------------------------------------------------------------
-- Табличка над растением
----------------------------------------------------------------
-- Висит на СВОЕЙ детали, снаружи модели. Внутри её каждый такт таскал ScaleTo:
-- растение растёт втрое, и подпись росла вместе с ним, а высота подвеса вдобавок
-- считалась по модели, ужатой до трети роста, — то есть все написанные числа
-- на экране означали не то, что написано.
--
-- Потолок шрифта обязателен. TextScaled берёт ту сторону коробки, которая
-- кончается первой: короткая строка «$2.4/s» без потолка станет КРУПНЕЕ длинной
-- «READY $18552960», и просьба «помельче» даст ровно обратное.
local TAG_SIZE = UDim2.fromOffset(150, 26)
local TAG_MAX_TEXT = 17
-- Билборд в пикселях не мельчает с расстоянием, поэтому дальше своего огорода
-- подписи только засоряют экран: от калитки до дальнего края 138 студов.
local TAG_DISTANCE = 140
-- Theme.color.money. Палитра лежит в клиентских файлах, с сервера её не достать,
-- поэтому число продублировано руками.
local READY_COLOR = Color3.fromRGB(96, 232, 116)
local GROW_COLOR = Color3.new(1, 1, 1)

-- Три строки, как на референсе: редкость мелко сверху, имя крупно, доход
-- зелёным снизу. Каждой свой потолок шрифта — без него короткая строка
-- становится крупнее длинной, и подпись пляшет от такта к такту.
local function tag(anchor: BasePart): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = TAG_SIZE
	-- AlwaysOnTop НЕ ставим. С ним билборд в этом месте не рисуется вообще:
	-- проба 2x2 в живой сессии показала, что видны ровно те, у кого флаг снят,
	-- независимо от освещения и дальности. Заодно так подпись честно прячется
	-- за стеной и не светит сквозь стекло соседнего огорода.
	gui.AlwaysOnTop = false
	gui.MaxDistance = TAG_DISTANCE
	gui.Parent = anchor
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextScaled = true
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextColor3 = GROW_COLOR
	lbl.Text = ""
	lbl.Parent = gui
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize, cap.MinTextSize = TAG_MAX_TEXT, 9
	cap.Parent = lbl
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(8, 12, 18)
	stroke.Parent = lbl
	return lbl
end

-- Что написано над растением. Выросло — только доход в секунду: слово READY
-- и цена продажи оттуда убраны, цена живёт в подсказке сбора и на складе.
-- БУСТЫ ВИДНЫ НА САМОЙ ГРЯДКЕ (15 сентября 2026; владелец: «купил 2x
-- денег — пусть пишет 2x денег, купил 2x роста — пусть стоит у каждого
-- семечка»). Созревшее пишет доход УЖЕ с множителем денег — то число, что
-- капает на самом деле; растущее — таймер и «×2», пока рост удвоен.
local function tagText(info, ripe: boolean, left: number, data): (string, Color3)
	if ripe then
		local mult = ShopList.boostMult(data, "money2x")
		return ("$%s /s"):format(Seeds.rate(info.income * mult)), READY_COLOR
	end
	-- Пока растёт — ОДИН ТАЙМЕР, без имени. В земле лежит семечко, а его
	-- породу вслух не называют нигде; писать «Seed» над проросшей сакурой
	-- было бы враньём глазам. Число само по себе читается однозначно.
	local mult = Garden.growMult(data)
	local fast = mult > 1 and ("  ×%d"):format(mult) or ""
	return Garden.clock(left) .. fast, GROW_COLOR
end

-- Подсказка сбора. Вынесена из place, потому что на границе 100% модель
-- не пересобирается вовсе: там только вешается эта подсказка и меняется
-- цвет подписи. Лишняя пересборка стоила бы четырёх сотен деталей на ровном
-- месте и мигала бы у игрока на глазах.
local function harvestPrompt(player: Player, entry, anchor: BasePart, info)
	-- на созревании подсказка «выкопать» уступает место сбору
	local old = anchor:FindFirstChild("Uproot")
	if old then old:Destroy() end
	if anchor:FindFirstChildWhichIsA("ProximityPrompt") then return end
	local prompt = Instance.new("ProximityPrompt")
	-- Имя нужно клиенту: над чужой грядкой он подменяет «Harvest» на «Steal»
	-- у себя локально — текст подсказки общий и по игрокам не разводится.
	prompt.Name = "Harvest"
	prompt.ActionText = "Harvest"
	prompt.ObjectText = ("%s  $%d"):format(info and info.label or "Plant", info and info.sell or 0)
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function(who)
		if who == player then
			Garden.harvest(player, entry.id)
			return
		end
		-- Чужой у грядки. Подсказка достаёт сквозь стекло на четырнадцать
		-- студов, поэтому «внутри ли он» решает сервер, а не сама подсказка.
		local ok, msg = Garden.steal(who, player, entry.id)
		if not ok and msg ~= "" then notify(who, msg, "bad") end
	end)
end

-- ВЫКОПАТЬ РАСТУЩЕЕ (16 сентября 2026, ночь; владелец: «чтобы семечки тоже
-- можно было снимать, как растения с плота, но только владелец, и время
-- сохранялось, сколько осталось»). Подсказка на маркере растущей грядки;
-- клиент прячет её у чужих (Dig.luau, PromptShown), сервер всё равно
-- проверяет, что зовёт хозяин. Семечко уходит в рюкзак с полем `aged` —
-- сколько секунд уже росло; посадка (Garden.plant) ставит planted = now − aged,
-- и срок продолжается с того же места. Созрело — прежний сбор.
local function uprootPrompt(player: Player, entry, anchor: BasePart, info)
	if anchor:FindFirstChild("Uproot") then return end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Uproot"
	prompt.ActionText = "Dig up"
	prompt.ObjectText = "Growing seed"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function(who)
		if who ~= player then return end
		local ok, msg = Garden.uproot(player, entry.id)
		if not ok and msg ~= "" then notify(player, msg, "bad") end
	end)
end

-- Доля от базового масштаба на текущий момент. Одна функция на все три
-- стадии: разнесённая по веткам такта, она разъезжалась со стартовым
-- масштабом в place, и растение прыгало в первый же тик после подмены.
local function fraction(slot, info, age: number): number
	if slot.stage <= 1 then
		local span = math.max(1, info.grow * SPROUT_AT)
		return SEED_FROM + (1 - SEED_FROM) * math.clamp(age / span, 0, 1)
	end
	if slot.bornRipe then
		local t = math.clamp((os.clock() - (slot.ripeAt or 0)) / RIPE_GROW, 0, 1)
		return RIPE_FROM + (1 - RIPE_FROM) * t
	end
	if slot.stage >= 3 then return 1 end
	local from = slot.sproutFrom or RIPE_FROM
	local span = math.max(1, info.grow * (1 - SPROUT_AT))
	local t = math.clamp((age - info.grow * SPROUT_AT) / span, 0, 1)
	return from + (1 - from) * t
end

----------------------------------------------------------------
-- Построить то, что стоит в земле сейчас
----------------------------------------------------------------
-- Возвращает, удалось ли. Старое сносится только после того, как новое
-- построено: упавшая постройка не должна оставлять пустую ямку вместо
-- растения, за которое игрок бежал через полкарты.
-- РАСТЕНИЯ ПРОХОДИМЫ НАСКВОЗЬ. Был заход со столбом столкновения по стволу
-- (владелец: «сделаем … физическими»), но следом: «деревья прозрачными,
-- чтобы сквозь них можно было ходить на огороде» — столб снят, все
-- детали модели CanCollide = false, как и было.
local function place(player: Player, entry, stage: number): boolean
	local plot = Plots.of(player)
	if not plot then return false end
	local spec = entryOf(entry.biome, entry.slot)
	if not spec then return false end
	-- Со второй стадии в земле стоит уже растение, просто маленькое.
	local asPlant = stage >= 2

	-- Плотность крон срезается вдвое только для грядки: на стенде модели
	-- остаются в полном виде. Рычаг возвращается сразу, даже если постройка
	-- упала, иначе он испортит следующую модель.
	local prevDetail = Plants.Common.detail
	Plants.Common.detail = asPlant and PLANT_DETAIL or 1
	local okBuild, model = pcall(Plants.build, entry.biome, asPlant and "plants" or "seeds", asPlant and spec.plant or spec.seed)
	Plants.Common.detail = prevDetail
	if not okBuild or typeof(model) ~= "Instance" then
		warn(("[Garden] не собралось %s биом %d слот %d: %s")
			:format(asPlant and "растение" or "семечко", entry.biome, entry.slot, tostring(model)))
		return false
	end
	-- Мутация видна вокруг дерева, а не на нём: искры, туман и лужа света
	-- в цвет мутации, у редких — контур, лампа и столб; раскрас растения
	-- не трогается. Семечку в земле — всё то же (владелец: «на семечках
	-- точно так же, как на деревьях»), только реже: оно в пять студов.
	-- Частота идёт с размером норы: колоссальное дерево втрое выше,
	-- и той же горстке искр в нём было бы пусто.
	local grow = Config.growFor(entry.size or 1, entry.biome, entry.slot)
	-- Семечку в земле — только еле заметное мерцание (16 сентября 2026,
	-- ночь; владелец: «чуть-чуть мерцало, еле заметно, что с мутацией»),
	-- полный набор — с ростка.
	Mutate.apply(model, entry.mutation, { lights = asPlant, rate = asPlant and grow or 0.5, subtle = not asPlant })
	-- Редкость — свой слой поверх (Rarity.luau): золото у легендарки, аврора
	-- у секрета; только на растении — семечко загадка.
	if asPlant then Rarity.apply(model, Seeds.rarity[entry.slot], { lights = true, rate = grow }) end
	dimLights(model)

	local key = slotKey(player, entry.id)
	local old = grown[key]
	if old then
		if old.model then old.model:Destroy() end
		if old.anchor then old.anchor:Destroy() end
		grown[key] = nil
	end

	model.Name = ("Grown_%d"):format(entry.id)
	model:SetAttribute("EntryId", entry.id)
	model:SetAttribute("Owner", player.UserId)

	-- Стартовый масштаб: только что посаженное семечко почти невидимо и
	-- подрастает по ходу, только что созревшее растение выскакивает из земли
	-- маленьким и разворачивается за несколько секунд.
	local _, natural = model:GetBoundingBox()
	-- Насыпь тонет в грядку на Sink (Plants.build, см. Common.mound):
	-- высота считается по ВИДИМОЙ части, иначе растение с широкой насыпью
	-- выходило бы ниже лестницы на её утопленную часть.
	local sink = model:GetAttribute("Sink") or 0
	local visible = math.max(1, natural.Y - sink)
	-- Семечко упирается в высоту шва долей, растение — ровно в высоту
	-- лестницы по размеру норы, из которой оно пришло.
	local base
	if asPlant then
		base = PLANT_H * grow / visible
	else
		base = math.min(SEED_SCALE, SPROUT_H / visible)
	end
	-- Доля, на которой росток имеет ту же высоту, что и семечко в конце
	-- первой половины. С неё он и начинает — тогда подмена не читается скачком.
	local sproutFrom = math.clamp(SPROUT_H / math.max(1, base * visible), 0.05, 0.9)

	local x, z = world(plot, entry)
	local soilY = plot:GetAttribute("SoilTop") or entry.y or 3.8
	local info = Seeds.info(entry.biome, entry.slot, entry.mutation, entry.size)

	-- Служебная деталь СНАРУЖИ модели. На ней и подсказка сбора, и табличка:
	-- внутри модели их таскает ScaleTo — на сердце огня с масштабом 0.14
	-- подсказка улетала на двадцать студов под землю, и урожай было не собрать.
	-- Деталь стоит низко, у земли, чтобы MaxActivationDistance доставал;
	-- табличка поднимается над макушкой отдельным сдвигом.
	local anchor = Instance.new("Part")
	anchor.Name = ("Marker_%d"):format(entry.id)
	-- По этим атрибутам клиент рисует всплывающие деньги. Сервер их только
	-- публикует: рисовать самому значит создавать и уничтожать по сто
	-- девяносто два инстанса в секунду при шести игроках, и каждый
	-- реплицируется всем.
	anchor:SetAttribute("Owner", player.UserId)
	anchor:SetAttribute("Income", 0)
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(x, soilY + 3, z)
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery = true, false, false
	anchor.Transparency = 1
	local label = tag(anchor)
	local gui = label.Parent :: BillboardGui

	-- Ставим по габаритной коробке: PivotTo двигает опорную деталь, и модель
	-- повисает в воздухе, если опорная не в самом низу.
	local function settle(scale: number)
		model:ScaleTo(scale)
		-- центр коробки на полвысоты над почвой, минус утопленная насыпь
		model:PivotTo(CFrame.new(x, soilY + natural.Y * scale / 2 - sink * scale, z))
		-- Табличка всегда над макушкой: макушка на soilY + visible*scale,
		-- деталь стоит на soilY + 3, отсюда вычитание.
		gui.StudsOffsetWorldSpace = Vector3.new(0, math.max(1.5, visible * scale - 3 + 2.2), 0)
	end
	-- Пересаженное взрослое разворачивается на глазах, всё остальное
	-- продолжает с той доли, на которой его застали.
	local bornRipe = stage >= 3
	local startFrac = SEED_FROM
	if bornRipe then
		startFrac = RIPE_FROM
	elseif asPlant then
		startFrac = sproutFrom
	end
	settle(base * startFrac)

	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
		end
	end

	-- В мир модель попадает уже посаженной и в нужном масштабе: иначе игрок
	-- на долю секунды видит её в полный рост посреди грядки.
	model.Parent = growFolder(plot)
	anchor.Parent = growFolder(plot)

	-- Первую секунду такт ещё не пришёл, а подпись уже висит: без стартовой
	-- строки над свежей грядкой секунду болтается пустое место.
	if info then
		local left = info.grow - (os.time() - entry.planted)
		label.Text, label.TextColor3 = tagText(info, stage >= 3, left, Profile.get(player))
	end

	if stage >= 3 then
		harvestPrompt(player, entry, anchor, info)
		anchor:SetAttribute("Income", info and info.income or 0)
	else
		uprootPrompt(player, entry, anchor, info)
	end

	grown[key] = {
		model = model, anchor = anchor, stage = stage, label = label, player = player,
		base = base, natural = natural.Y, soilY = soilY, settle = settle,
		sproutFrom = sproutFrom, bornRipe = bornRipe,
		entry = entry, ripeAt = bornRipe and os.clock() or nil, scale = -1,
	}
	return true
end

----------------------------------------------------------------
-- Посадка
----------------------------------------------------------------
-- Сажается то, что назвали номером, а без номера — то, что сейчас в руках.
-- Номер нужен кнопке PLANT прямо на карточке панели: до этого посадить можно
-- было только надетое, а надеть из панели было нечем.
--
-- Клиент присылает РОВНО номер. Вид, редкость и мутацию сервер берёт из своей
-- кучи, а координаты — с персонажа: иначе с подделанного клиента сажался бы
-- вулканический слот 8 в любую точку карты.
--
-- Растение сажается уже взрослым: так работает пересадка.
-- `at` — точка, выбранная игроком мышью или пальцем (Placer на клиенте):
-- сажаем туда, а не под ноги. Границу держит тот же `Plots.tierAt`, что
-- и для ног: точка обязана лежать в ярусе СВОЕГО огорода, иначе отказ.
-- Подделать можно только место внутри собственной грядки — то есть ровно
-- то, что и так разрешено.
function Garden.plant(player: Player, uid: number?, at: Vector3?): (boolean, string)
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	-- Оплетённый не сажает. Стоять у грядки он физически не может, но ремоут
	-- зовёт клиент, а клиенту верить нельзя.
	local char = player.Character
	if Carry.incapacitated(char) then return false, "You cannot move a finger" end
	local item = uid and Items.find(player, uid) or Items.equipped(player)
	if not item then
		return false, uid and "That item is gone" or "Hold a seed, or press PLANT in your backpack"
	end
	if #data.garden >= Garden.slotsOf(data) then
		return false, ("Garden full — %d/%d. Harvest something first"):format(#data.garden, Garden.slotsOf(data))
	end

	local plot = Plots.of(player)
	if not plot then return false, "You have no garden" end
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return false, "Loading" end

	local x, z = hrp.Position.X, hrp.Position.Z
	if typeof(at) == "Vector3" then x, z = at.X, at.Z end
	local tier = Plots.tierAt(plot, x, z)
	if not tier then return false, at and "Only inside your own garden" or "Go stand on your own plot first" end

	-- Запретный круг ничем не нарисован, поэтому в отказе говорим, на сколько
	-- отойти: иначе игрок делает шаг и получает тот же отказ.
	if MIN_GAP > 0 then
		for _, e in ipairs(data.garden) do
			local ex, ez = world(plot, e)
			local gap = (Vector2.new(ex - x, ez - z)).Magnitude
			if gap < MIN_GAP then
				return false, ("Too close — step %d studs away"):format(math.ceil(MIN_GAP - gap) + 1)
			end
		end
	end

	local taken = Items.take(player, item.uid)
	if not taken then return false, "Nothing in your hands" end
	local ripe = taken.kind == "plant"
	local info = Seeds.info(taken.biome, taken.slot, taken.mutation, taken.size)
	local center = Plots.center(plot)
	local now = os.time()
	local entry = {
		id = Profile.nextId(),
		biome = taken.biome, slot = taken.slot, mutation = taken.mutation,
		tier = tier:GetAttribute("Tier"),
		dx = x - center.X, dz = z - center.Z,
		-- Размер норы едет дальше вместе с записью: иначе собранное растение
		-- теряет его, и «вес» в меню продажи оказывается выдумкой.
		size = taken.size or 1,
		y = Plots.bounds(tier).soilTop,
		-- пересаженное взрослое считается посаженным давно, иначе оно
		-- начнёт расти заново и на минуту исчезнет из сада; выкопанное
		-- семечко (aged) продолжает с того места, где его сняли
		planted = ripe and (now - (info and info.grow or 0) - 5) or (now - math.min(tonumber(taken.aged) or 0, (info and info.grow or 0))),
		paidUntil = ripe and now or nil,
	}
	table.insert(data.garden, entry)
	-- Постройка может упасть: тогда запись и предмет возвращаются на место,
	-- иначе семечко исчезает и из рюкзака, и из земли.
	-- Свежая посадка начинается семечком, пересаженное взрослое — сразу
	-- третьей стадией.
	if not place(player, entry, ripe and 3 or 1) then
		table.remove(data.garden, #data.garden)
		Items.add(player, taken)
		Profile.push(player)
		return false, "It would not take root here"
	end
	Profile.push(player)
	Carry.refresh(player)
	-- Тихо и близко: RollOff у звука посадки короткий, чтобы он не долетал
	-- до соседнего огорода через стекло.
	Audio.world("plant", Vector3.new(entry.x, entry.y, entry.z))
	gesture(player, "plant")

	-- Пересадка взрослого растения называет его по имени: игрок держал
	-- его в руках и уже знает, что это. Посадка семечка — нет.
	return true, ripe
		and ("Replanted %s"):format(info and info.label or "plant")
		or "Planted a seed"
end

----------------------------------------------------------------
-- Кража
----------------------------------------------------------------
-- Украсть можно ТОЛЬКО ИЗНУТРИ и только при выключенных лазерах. Стоять
-- за стеклом и жать E не выйдет: ProximityPrompt считает от камеры
-- и достаёт сквозь стекло, но точку персонажа сверяет сервер по коробке
-- огорода. Только созревшее — как и сбор: растущее семечко ничего
-- не стоит и на складе выглядело бы обманом.
--
-- СНАЧАЛА РУКИ ВОРА, ПОТОМ ГРЯДКА. Если ноша не берётся (руки заняты,
-- склад полон), грядка не тронута — иначе растение исчезло бы и у хозяина,
-- и у вора. То же правило, по которому нора гасится до начисления семечка,
-- только в обратную сторону.
function Garden.steal(thief: Player, owner: Player, entryId: number): (boolean, string)
	if thief == owner then return false, "" end
	local tchar = thief.Character
	local thum = tchar and tchar:FindFirstChildWhichIsA("Humanoid")
	-- Труп красть не может: он лежит пять секунд до респавна, и с него
	-- можно было бы дёргать подсказку в цикле — грядка мигала бы у хозяина.
	if not tchar or not thum or thum.Health <= 0 then return false, "" end
	if Carry.incapacitated(tchar) then return false, "You cannot move a finger" end
	if Carry.holding(thief) then return false, "Your hands are full" end
	-- Без своего огорода донести некуда: растение осталось бы в заложниках.
	if not Plots.of(thief) then return false, "You need a garden of your own first" end
	local plot = Plots.of(owner)
	if not plot then return false, "" end
	-- Сначала замок, потом вход: отказ «войди через калитку» при включённых
	-- лазерах звал бы чужака в поле. И с числом: без него замок читается
	-- поломкой.
	if Defense.locked(plot) then
		local left = math.ceil(Defense.remaining(plot))
		return false, left > 0 and ("Locked — %d:%02d left"):format(left // 60, left % 60) or "Locked"
	end
	-- Не «внутри по координатам», а «вошёл через проём и внутри»: клиент
	-- владеет персонажем, и координаты подделываются, а касание поля — нет.
	if not Defense.entered(plot, thief) then
		return false, "Walk in through the gate first"
	end
	local data = Profile.get(owner)
	if not data then return false, "" end
	for i, e in ipairs(data.garden) do
		if e.id == entryId then
			local info = Seeds.info(e.biome, e.slot, e.mutation, e.size)
			if not info then return false, "Unknown plant" end
			if os.time() - e.planted < info.grow then return false, "Not ready yet" end
			local ok, msg = Carry.pickUp(thief, {
				kind = "plant", biome = e.biome, slot = e.slot, mutation = e.mutation,
				size = e.size or 1, from = owner.UserId, entry = table.clone(e),
			})
			if not ok then return false, msg end
			table.remove(data.garden, i)
			local key = slotKey(owner, entryId)
			local slot = grown[key]
			local at = slot and slot.anchor and slot.anchor.Position
			if slot then
				if slot.model then slot.model:Destroy() end
				if slot.anchor then slot.anchor:Destroy() end
			end
			grown[key] = nil
			Profile.push(owner)
			if at then Audio.world("harvest", at) end
			notify(owner, ("%s stole your %s!"):format(thief.DisplayName, info.label), "bad")
			notify(thief, ("Grabbed %s — run it to your garden"):format(info.label), "good")
			return true, "Stolen"
		end
	end
	return false, "That plant is gone"
end

-- Вор не донёс: умер, вышел, склад полон. Растение возвращается на СВОЮ
-- грядку — на прежнее место, а если оно занято, на свободное по сетке.
-- Хозяина нет на сервере — растение пропало: хранить чужое в памяти
-- нечем, а класть в профиль офлайн-игрока значит писать в DataStore
-- за него. Зовёт Carry через Carry.returnPlant.
function Garden.returnStolen(fromUserId: number, entry): boolean
	local owner = Players:GetPlayerByUserId(fromUserId)
	if not owner then return false end
	local data = Profile.get(owner)
	local plot = Plots.of(owner)
	if not data or not plot then return false end
	local info = Seeds.info(entry.biome, entry.slot, entry.mutation, entry.size)
	local label = info and info.label or "plant"
	for _, e in ipairs(data.garden) do
		if e.id == entry.id then return false end
	end
	-- Хозяин мог занять освободившееся место — естественная реакция на кражу.
	-- Тогда растение едет НА СКЛАД, а не в никуда; и только если и склад
	-- полон, оно пропадает, и хозяину об этом говорят.
	if #data.garden >= Garden.slotsOf(data) then
		local ok = Items.add(owner, {
			kind = "plant", biome = entry.biome, slot = entry.slot, mutation = entry.mutation,
			size = entry.size or 1, stored = true,
		})
		Profile.push(owner)
		notify(owner, ok and ("Your %s came back — garden full, it's in storage"):format(label)
			or ("Your %s came back but garden and storage are full — it was lost"):format(label),
			ok and "good" or "bad")
		return ok
	end
	-- Прежнее место могло оказаться занятым: localize сверяет только ярус,
	-- а не соседей. Слишком близко к чужой посадке — на свободное по сетке.
	if localize(plot, data, entry) then
		local x, z = world(plot, entry)
		for _, e in ipairs(data.garden) do
			local ex, ez = world(plot, e)
			if MIN_GAP > 0 and Vector2.new(ex - x, ez - z).Magnitude < MIN_GAP then
				local dx, dz = freeSpot(plot, data, entry.id)
				if not dx then return false end
				entry.dx, entry.dz = dx, dz
				break
			end
		end
	else
		return false
	end
	table.insert(data.garden, entry)
	if not place(owner, entry, 3) then
		table.remove(data.garden, #data.garden)
		return false
	end
	Profile.push(owner)
	notify(owner, ("Your %s came back"):format(label), "good")
	return true
end

----------------------------------------------------------------
-- Сбор
----------------------------------------------------------------
function Garden.harvest(player: Player, entryId: number, quiet: boolean?): (boolean, string)
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	local char = player.Character
	if Carry.incapacitated(char) then return false, "You cannot move a finger" end
	for i, e in ipairs(data.garden) do
		if e.id == entryId then
			local info = Seeds.info(e.biome, e.slot, e.mutation, e.size)
			if not info then return false, "Unknown plant" end
			if os.time() - e.planted < info.grow then return false, "Not ready yet" end
			-- Собранное становится предметом в инвентаре: его можно достать
			-- в руки, показать, продать в лавке или пересадить в другое место.
			-- Сразу в деньги оно не превращается — дорога до лавки часть цикла.
			if not Items.room(player, "plant") then
				return false, ("Storage full — %d/%d — sell something at the market"):format(
					Items.countKind(player, "plant"), Items.cap(data, "plant"))
			end
			table.remove(data.garden, i)
			data.harvested += 1
			local key = slotKey(player, entryId)
			local slot = grown[key]
			-- Точку снимаем ДО того, как снесём якорь: звук сбора ставился
			-- на slot.anchor, а его уничтожали четырнадцатью строками выше.
			-- Ссылка в таблице переживает Destroy, проверка `IsA("BasePart")`
			-- проходит — и звук молча не звучал ни у кого, потому что деталь
			-- уже вне DataModel.
			local at = slot and slot.anchor and slot.anchor.Position
			if slot then
				if slot.model then slot.model:Destroy() end
				if slot.anchor then slot.anchor:Destroy() end
			end
			grown[key] = nil
			-- На склад, а не в нижние слоты: в хотбар попадает только то,
			-- что игрок сам поставил туда кнопкой EQUIP.
			Items.add(player, {
				kind = "plant", biome = e.biome, slot = e.slot, mutation = e.mutation,
				size = e.size or 1, stored = true,
			})
			Profile.push(player)
			-- Базовый звук сбора один на все виды, редкость НАДСТРАИВАЕТСЯ
			-- поверх: иначе восемь мутаций пришлось бы искать и менять
			-- по одному звуку.
			if at then
				Audio.world("harvest", at)
				if e.mutation and e.mutation ~= "none" then
					Audio.world("mutation", at,
						{ volume = 0.5 + Seeds.mutation(e.mutation).mult * 0.02 })
				end
			end
			if not quiet then
				notify(player, ("Picked up %s — sell it or replant it"):format(info.label), "good")
				gesture(player, "grab")
			end
			return true, "Harvested"
		end
	end
	return false, "Nothing there"
end

----------------------------------------------------------------
-- Лучшее — на грядку
----------------------------------------------------------------
-- Случайная точка своего огорода: ярус по площади, поле от кромки
-- в SPOT_MARGIN, из двух дюжин бросков берётся самая далёкая от уже
-- посаженного (запретного круга нет, но сажать в одну точку незачем).
local SPOT_MARGIN = 6
local function randomSpot(plot: Instance, data): (number?, number?)
	local tiers, total = {}, 0
	for _, tier in ipairs(Plots.tiers(plot)) do
		if tier:GetAttribute("Unlocked") then
			local b = Plots.bounds(tier)
			if b.minX and b.maxX and b.minZ and b.maxZ then
				local w, d = (b.maxX - b.minX) - 2 * SPOT_MARGIN, (b.maxZ - b.minZ) - 2 * SPOT_MARGIN
				if w > 0 and d > 0 then
					table.insert(tiers, { b = b, area = w * d })
					total += w * d
				end
			end
		end
	end
	if total <= 0 then return nil, nil end
	local rng = Random.new()
	local bestX, bestZ, bestGap
	for _ = 1, 24 do
		local pick = rng:NextNumber() * total
		local b = tiers[#tiers].b
		for _, t in ipairs(tiers) do
			pick -= t.area
			if pick <= 0 then b = t.b break end
		end
		local x = rng:NextNumber(b.minX + SPOT_MARGIN, b.maxX - SPOT_MARGIN)
		local z = rng:NextNumber(b.minZ + SPOT_MARGIN, b.maxZ - SPOT_MARGIN)
		local gap = math.huge
		for _, e in ipairs(data.garden) do
			if e.dx then
				local ex, ez = world(plot, e)
				gap = math.min(gap, (Vector2.new(ex - x, ez - z)).Magnitude)
			end
		end
		if not bestGap or gap > bestGap then bestX, bestZ, bestGap = x, z, gap end
		if gap >= GRID_STEP then break end
	end
	return bestX, bestZ
end

-- EQUIP BEST (17 сентября 2026; владелец: «кнопка Equip Best, чтобы
-- на огород автоматически размещались самые дорогие, самые приносящие
-- деньги растения, и ставились рандомно на огороде»). Кандидаты — растения,
-- лежащие на складе (взятое в слоты не трогаем: игрок взял его в руки сам),
-- и СОЗРЕВШИЕ грядки; растущие семечки остаются, как есть — их пришлось бы
-- выкапывать в рюкзак. Из кандидатов берётся верх по доходу в секунду
-- (с размером норы и мутацией) на столько мест, сколько в саду не занято
-- растущим. Сначала лучшее сажается в свободные места, потом меняется
-- по одному: худшее созревшее снимается на склад (Garden.harvest, без
-- тостов), лучшее со склада сажается Garden.plant в случайную точку —
-- те же проверки и та же запись, что у посадки рукой. Склад полон и сад
-- полон — обмен невозможен, и ответ это называет.
function Garden.equipBest(player: Player): (boolean, string)
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	if Carry.incapacitated(player.Character) then return false, "You cannot move a finger" end
	local plot = Plots.of(player)
	if not plot then return false, "You have no garden" end
	local now = os.time()
	local function incomeOf(rec): number
		local info = Seeds.info(rec.biome, rec.slot, rec.mutation, rec.size)
		return info and info.income or 0
	end
	local ripe, growing = {}, 0
	for _, e in ipairs(data.garden) do
		local info = Seeds.info(e.biome, e.slot, e.mutation, e.size)
		if info and now - e.planted >= info.grow then table.insert(ripe, e) else growing += 1 end
	end
	local stored = {}
	for _, it in ipairs(data.items) do
		if it.kind == "plant" and it.stored ~= false then table.insert(stored, it) end
	end
	if #stored == 0 then return false, "No plants in storage to place" end
	local room = Garden.slotsOf(data) - growing
	if room <= 0 then return false, "Every garden slot is busy growing" end
	-- верх по доходу; при равном доходе стоящее на грядке остаётся
	local pool = {}
	for _, e in ipairs(ripe) do table.insert(pool, { income = incomeOf(e), entry = e, id = e.id }) end
	for _, it in ipairs(stored) do table.insert(pool, { income = incomeOf(it), item = it, id = it.uid or 0 }) end
	table.sort(pool, function(a, b)
		if a.income ~= b.income then return a.income > b.income end
		local ea, eb = a.entry and 1 or 0, b.entry and 1 or 0
		if ea ~= eb then return ea > eb end
		return a.id > b.id
	end)
	local keep, toPlant = {}, {}
	for i = 1, math.min(room, #pool) do
		local c = pool[i]
		if c.entry then keep[c.entry.id] = true else table.insert(toPlant, c.item) end
	end
	if #toPlant == 0 then return false, "Your best plants are already in the garden" end
	local toHarvest = {}
	for _, e in ipairs(ripe) do
		if not keep[e.id] then table.insert(toHarvest, { income = incomeOf(e), id = e.id }) end
	end
	table.sort(toHarvest, function(a, b) return a.income < b.income end)

	local planted, swapped, why = 0, 0, nil
	for _, item in ipairs(toPlant) do
		if #data.garden >= Garden.slotsOf(data) then
			local worst = table.remove(toHarvest, 1)
			if not worst then break end
			local ok, msg = Garden.harvest(player, worst.id, true)
			if not ok then why = msg break end
			swapped += 1
		end
		local x, z = randomSpot(plot, data)
		if not x then why = "No open soil in your garden" break end
		local ok, msg = Garden.plant(player, item.uid, Vector3.new(x, 0, z))
		if not ok then why = msg break end
		planted += 1
	end
	if planted == 0 then return false, why or "Nothing to place" end
	local text = swapped > 0
		and ("Best plants placed: %d planted, %d swapped out to storage"):format(planted, swapped)
		or ("Best plants placed: %d planted"):format(planted)
	if why then text = text .. " · " .. why end
	return true, text
end

-- Снять растущее семечко обратно в рюкзак, с накопленным сроком.
function Garden.uproot(player: Player, entryId: number): (boolean, string)
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	if Carry.incapacitated(player.Character) then return false, "You cannot move a finger" end
	for i, e in ipairs(data.garden) do
		if e.id == entryId then
			local info = Seeds.info(e.biome, e.slot, e.mutation, e.size)
			if not info then return false, "Unknown plant" end
			local now = os.time()
			if now - e.planted >= info.grow then return Garden.harvest(player, entryId) end
			if not Items.room(player, "seed") then
				return false, ("Backpack full — %d/%d seeds"):format(Items.countKind(player, "seed"), Items.cap(data, "seed"))
			end
			local aged = math.clamp(now - e.planted, 0, info.grow)
			-- сначала рюкзак, потом грядка: не взялось — грядка не тронута
			local added = Items.add(player, {
				kind = "seed", biome = e.biome, slot = e.slot, mutation = e.mutation,
				size = e.size or 1, stored = true, aged = aged,
			})
			if not added then return false, "Backpack full" end
			table.remove(data.garden, i)
			local key = slotKey(player, entryId)
			local slot = grown[key]
			local at = slot and slot.anchor and slot.anchor.Position
			if slot then
				if slot.model then slot.model:Destroy() end
				if slot.anchor then slot.anchor:Destroy() end
			end
			grown[key] = nil
			Profile.push(player)
			if at then Audio.world("harvest", at) end
			notify(player, ("Seed dug up — %s of growing left"):format(Garden.clock(info.grow - aged)), "good")
			gesture(player, "grab")
			return true, "Dug up"
		end
	end
	return false, "Nothing there"
end

----------------------------------------------------------------
-- Восстановление после входа и такт роста
----------------------------------------------------------------
-- Табличка редкости: САМОЕ РЕДКОЕ ИЗ ТОГО, ЧТО ЕСТЬ СЕЙЧАС — созревшее
-- на грядке и растения на складе (16 сентября 2026; владелец: «ломается
-- показатель самого редкого растения, которое у тебя есть в инвентаре или
-- на огороде»). Раньше это был РЕКОРД: писался при созревании и только рос,
-- и продав или потеряв растение, игрок видел на табличке то, чего у него
-- уже нет, а после правки шансов — устаревшее «1 in …». Теперь `data.rarest`
-- пересчитывается каждый такт из живых записей (Garden.refreshRare)
-- по точному шансу экземпляра (размер норы и мутация); на табличку
-- пишется только когда сменилось. Растущее не считается: порода
-- открывается на созревании.
local function rareText(r): (string, string)
	local info = Seeds.info(r.biome, r.slot, r.mutation, r.size)
	if not info then return "", "" end
	local m = Seeds.mutation(r.mutation)
	local species = info.label
	if m and m.id ~= "none" then
		local c = m.color
		species = ("%s · <font color=\"#%02x%02x%02x\">%s</font>"):format(info.label,
			math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255), m.label)
	end
	return species, Seeds.oddsText(r.chance)
end

local function rareKey(r): string
	if not r then return "" end
	return ("%d:%d:%s:%d"):format(r.biome, r.slot, tostring(r.mutation), r.size or 1)
end

-- Пересчёт из живого: созревшие грядки плюс растения в куче. Возвращает
-- true, если самое редкое сменилось (тогда табличка переписана).
function Garden.refreshRare(player: Player, data): boolean
	local now = os.time()
	local best, bestChance = nil, math.huge
	local function consider(e)
		if not (e and e.biome and e.slot) then return end
		local chance = Seeds.oddsExact(e.biome, e.slot, e.mutation, e.size or 1)
		if chance > 0 and chance < bestChance then
			best, bestChance = e, chance
		end
	end
	for _, e in ipairs(data.garden or {}) do
		local info = Seeds.info(e.biome, e.slot, e.mutation, e.size)
		if info and now - e.planted >= info.grow then consider(e) end
	end
	for _, it in ipairs(data.items or {}) do
		if it.kind == "plant" then consider(it) end
	end
	local was = rareKey(data.rarest)
	if best then
		data.rarest = { biome = best.biome, slot = best.slot, mutation = best.mutation, size = best.size or 1, chance = bestChance }
	else
		data.rarest = nil
	end
	local changed = rareKey(data.rarest) ~= was
	if changed then Garden.showRare(player, data) end
	return changed
end

-- Совместимость: прежний вход «запись созрела» — теперь просто пересчёт.
function Garden.recordRare(player: Player, data, _e): boolean
	return Garden.refreshRare(player, data)
end

function Garden.showRare(player: Player, data)
	local plot = Plots.of(player)
	if not plot then return end
	if data.rarest then
		local species, odds = rareText(data.rarest)
		Plots.setRare(plot, species, odds)
	else
		Plots.setRare(plot, "", "")
	end
end

function Garden.restore(player: Player)
	local data = Profile.wait(player, 12)
	if not data then return end
	-- Огород выдаётся не мгновенно: Plots ждёт тот же профиль, чтобы вернуть
	-- игроку его прошлую грядку. Сажать до этого некуда.
	local plot
	local deadline = os.clock() + 12
	repeat
		plot = Plots.of(player)
		if plot then break end
		task.wait(0.2)
	until os.clock() > deadline
	if not plot then
		warn(("[Garden] %s остался без огорода, сад не восстановлен"):format(player.Name))
		return
	end

	local now = os.time()
	for i = #data.garden, 1, -1 do
		local e = data.garden[i]
		local info = Seeds.info(e.biome, e.slot, e.mutation, e.size)
		if not info or not localize(plot, data, e) then
			table.remove(data.garden, i)
		else
			local ripe = now - e.planted >= info.grow
			if ripe then
				-- Доход за оффлайн начисляется первым же тактом, но не больше
				-- чем за OFFLINE_CAP: недельный отпуск не должен закрывать игру.
				local from = math.max(e.paidUntil or (e.planted + info.grow), e.planted + info.grow)
				e.paidUntil = math.max(from, now - OFFLINE_CAP)
			else
				e.paidUntil = nil
			end
			-- После перезахода растение продолжает с той стадии, до которой
			-- доросло без игрока.
			place(player, e, stageOf(now - e.planted, info.grow))
		end
	end
	-- Самое редкое — из того, что есть: грядки и склад.
	Garden.refreshRare(player, data)
	Garden.showRare(player, data)
	Profile.push(player)
end

function Garden.clearOf(player: Player)
	for id, slot in pairs(grown) do
		if slot.player == player then
			if slot.model then slot.model:Destroy() end
			if slot.anchor then slot.anchor:Destroy() end
			grown[id] = nil
		end
	end
end

-- Один игрок за такт. Своя песочница на каждого: упавшая модель у одного
-- не должна съедать доход у всех остальных.
-- Такт прошлого раза на игрока: по нему буст роста знает, на сколько
-- секунд состарить грядку сверх календаря.
local lastTick: { [number]: number } = {}

----------------------------------------------------------------
-- Места в саду и награды за индекс
----------------------------------------------------------------
-- Мест в саду: купленные (data.slots — их считают лестницы UPGRADES
-- и Robux) плюс добавленные наградами за индекс (data.bonusSlots).
function Garden.slotsOf(data): number
	return (data.slots or ShopList.slotStart) + (data.bonusSlots or 0)
end

-- НАГРАДА ЗА ИНДЕКС ЛОКАЦИИ (17 сентября 2026; владелец: «за индекс,
-- чтобы открывалось больше мест на локации, и с каждой локацией награды
-- лучше и лучше»). Все обычные породы локации открыты (Seeds.indexProgress)
-- — во вкладке INDEX кнопка CLAIM: +1 место в саду, деньги и очки
-- (Seeds.indexReward), один раз на локацию. Восьмая забранная локация
-- сверху даёт СЕКРЕТНОЕ семечко случайной локации — ему нужно место
-- в рюкзаке, и проверяется оно ДО отметки: полный рюкзак не съедает
-- главный приз молча. Деньги идут в earned: это заработано игрой.
local indexRng = Random.new()
function Garden.claimIndex(player: Player, biome: number): (boolean, string)
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	local zone = Config.zoneById(biome)
	if not zone then return false, "No such zone" end
	data.indexClaimed = data.indexClaimed or {}
	local key = tostring(biome)
	if data.indexClaimed[key] then return false, ("%s reward already claimed"):format(zone.title) end
	local found, total = Seeds.indexProgress(data.known, biome)
	if found < total then
		return false, ("%s index: %d of %d found — grow the rest first"):format(zone.title, found, total)
	end
	local claimedAll = true
	for b = 1, Seeds.biomeCount do
		if b ~= biome and not data.indexClaimed[tostring(b)] then claimedAll = false break end
	end
	if claimedAll and not Items.room(player, "seed") then
		return false, "The full-index prize is a seed — make room in your backpack first"
	end
	local reward = Seeds.indexReward(biome)
	data.indexClaimed[key] = os.time()
	data.bonusSlots = (data.bonusSlots or 0) + reward.slots
	data.money += reward.money
	data.earned = (data.earned or 0) + reward.money
	data.speedPoints = (data.speedPoints or 0) + reward.points
	local said = ("%s index complete: +%d garden spot, $%s, %s speed"):format(
		zone.title, reward.slots, Seeds.cash(reward.money), Seeds.count(reward.points))
	if claimedAll then
		local sb, ss = Seeds.rollAnySecret(indexRng)
		local _, sizeIndex = Config.rollSpot(indexRng)
		local seed = { biome = sb, slot = ss, mutation = Seeds.rollMutation(indexRng), size = sizeIndex,
			kind = "seed", stored = true }
		if Items.add(player, seed) then
			said ..= " — and a SECRET seed for the whole index!"
		end
	end
	Carry.refresh(player)
	Profile.push(player)
	Net.event("Sound"):FireClient(player, "buy")
	return true, said
end

-- Общий множитель роста: 2x GROWTH за Robux и ×3, пока коридор накрыт
-- на перераскладке (16 сентября 2026; владелец: «во время ресета локи
-- рост семечек ×3»). Перераскладку узнаём по атрибуту ResetUntil на папке
-- Map.ZoneBarriers — его ставит и снимает Zones.refillAll; так Garden
-- не тянет Zones и наоборот.
-- RAIN SHOWER (событие, EventCatalog: grow 3) — не произведение с блоком
-- ×10, а max: под блоком и так ×10, дождь его не превращает в ×30.
function Garden.growMult(data): number
	local mult = ShopList.boostActive(data, "grow2x") and 2 or 1
	local map = workspace:FindFirstChild("Map")
	local bin = map and map:FindFirstChild("ZoneBarriers")
	local untilT = bin and bin:GetAttribute("ResetUntil")
	local block = 1
	if typeof(untilT) == "number" and workspace:GetServerTimeNow() < untilT then
		block = Config.resetGrowMult or 1
	end
	return mult * math.max(block, EventCatalog.mult("grow"))
end

local function tickPlayer(player: Player, now: number)
	local data = Profile.get(player)
	if not data then return end
	local earned = 0
	local structural = false
	-- Бусты за Robux (Shops.boostMult): доход ×2, рост ×2 — растущее
	-- стареет на лишний dt каждый такт, календарь остаётся честным.
	local moneyMult = ShopList.boostMult(data, "money2x")
	-- GOLDEN HOUR множит только то, что накапало ПОСЛЕ его начала: доход
	-- по отметке времени тянет до четырёх часов оффлайна, и вход ровно
	-- в :00 удваивал бы всю ночь. baseMult — без события, evSince — его старт.
	local baseMult = ShopList.boostActive(data, "money2x") and 2 or 1
	local evSince = nil
	if moneyMult > baseMult then
		local f = EventCatalog.state()
		local since = f and f:GetAttribute("Since")
		evSince = type(since) == "number" and since or now
	end
	local growMult = Garden.growMult(data)
	local dt = math.max(0, now - (lastTick[player.UserId] or now))
	lastTick[player.UserId] = now
	for _, e in ipairs(data.garden) do
		local info = Seeds.info(e.biome, e.slot, e.mutation, e.size)
		if info then
			-- растущее стареет на лишние (mult − 1)·dt каждый такт,
			-- календарь остаётся честным
			if growMult > 1 and dt > 0 and now - e.planted < info.grow then
				e.planted -= dt * (growMult - 1)
			end
			local age = now - e.planted
			local key = slotKey(player, e.id)
			local slot = grown[key]
			local stage = stageOf(age, info.grow)
			local ripe = stage >= 3
			if ripe then
				-- Доход считается по отметке времени, а не по dt такта: такт
				-- может опоздать, а деньги обязаны сойтись по часам.
				local from = e.paidUntil or (e.planted + info.grow)
				if now > from then
					local span = now - from
					local boosted = evSince and math.max(0, now - math.max(from, evSince)) or 0
					earned += info.income * ((span - boosted) * baseMult + boosted * moneyMult)
					e.paidUntil = now
				end
			end
			if slot then
				-- Модель пересобирается РОВНО ОДИН раз, на половине срока:
				-- из семечка вылупляется росток. На созревании она уже стоит
				-- нужная, поэтому там только подсказка и цвет подписи.
				if slot.stage < 2 and stage >= 2 then
					if place(player, e, 2) then structural = true end
					slot = grown[key]
				end
				if slot and slot.stage < 3 and stage >= 3 then
					slot.stage = 3
					if slot.anchor then
						harvestPrompt(player, e, slot.anchor, info)
						-- С этой секунды над растением начинают вылетать деньги.
						slot.anchor:SetAttribute("Income", info.income)
					end
					-- Созревание — единственное событие сада, о котором игрок
					-- сейчас не узнаёт вообще ничем. Звук плоский и только
					-- владельцу: это уведомление, а не событие мира, и слышно
					-- его должно быть с любого конца карты.
					Net.event("Sound"):FireClient(player, "ripe")
					-- И вот теперь он ЗНАЕТ, что нёс: вид открыт. До этого
					-- момента семечко в рюкзаке было «???».
					local key = ("%d:%d"):format(e.biome, e.slot)
					if data.known and not data.known[key] then
						data.known[key] = true
						structural = true
						-- и сколько до награды за локацию: индекс — цель, а не список
						local found, total = Seeds.indexProgress(data.known, e.biome)
						local zone = Config.zoneById(e.biome)
						if found >= total and total > 0 then
							notify(player, ("New species: %s — %s index complete! Claim the reward in INDEX"):format(
								info.label, zone and zone.title or "zone"), "good")
						else
							notify(player, ("New species: %s  ·  %s index %d/%d"):format(
								info.label, zone and zone.title or "zone", found, total), "good")
						end
					end
					structural = true
				end
				-- Рост виден всё время: семечко подрастает первую половину,
				-- росток вторую. Масштаб ставится только когда сдвинулся
				-- заметно — ScaleTo перебирает все детали модели, и звать
				-- его каждый такт на десяток растений дорого.
				if slot and slot.model and slot.settle then
					local want = slot.base * fraction(slot, info, age)
					if math.abs(want - (slot.scale or -1)) > slot.base * 0.03 then
						slot.scale = want
						-- settle заново сажает модель на почву: расти надо
						-- вверх, а не раздуваться от центра в обе стороны
						pcall(slot.settle, want)
					end
				end
				if slot and slot.label then
					slot.label.Text, slot.label.TextColor3 = tagText(info, ripe, info.grow - age, data)
				end
			end
		end
	end
	-- Табличка редкости — из живого каждый такт (грядки и склад меняются
	-- и без сада: продажа, кража, отладка); пишется только если сменилось.
	if Garden.refreshRare(player, data) then structural = true end
	if earned > 0 then
		data.money += earned
		-- Заработанное за всё время — то, по чему сортируется доска. Кошелёк
		-- падает при каждой покупке, и по нему доска наказывала бы за игру.
		data.earned = (data.earned or 0) + earned
		-- Полный слепок весит десятки записей и перестраивает все панели.
		-- Раз в секунду шлём одно число, а слепок — только когда изменился
		-- сам набор посадок.
		if structural then Profile.push(player) else Profile.pushMoney(player) end
	elseif structural then
		Profile.push(player)
	end
end

-- Сколько сад приносит в секунду. Нужна интерфейсу: без неё игрок не видит,
-- ради чего вообще сажал. С множителем 2x MONEY — это то, что капает
-- на самом деле (тот же ShopList.boostMult, что в такте начисления);
-- Tab и дейлик считают от него же.
function Garden.income(data): number
	local now = os.time()
	local sum = 0
	for _, e in ipairs(data.garden or {}) do
		local info = Seeds.info(e.biome, e.slot, e.mutation, e.size)
		if info and now - e.planted >= info.grow then sum += info.income end
	end
	return sum * ShopList.boostMult(data, "money2x")
end

function Garden.clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 60 then return ("%dm %02ds"):format(s // 60, s % 60) end
	return ("%ds"):format(s)
end

function Garden.start()
	-- Обратный путь для краденого. Через поле, а не require: Carry не может
	-- требовать Garden, Garden уже требует Carry.
	Carry.returnPlant = Garden.returnStolen
	-- Кулдаун на игрока: и клавиша, и кнопка на карточке зовут один ремоут,
	-- а двойное нажатие в один кадр посадило бы два растения в одну точку.
	local lastPlant: { [number]: number } = {}
	Net.fn("PlantSeed").OnServerInvoke = function(player, uid, at)
		if uid ~= nil and type(uid) ~= "number" then return false, "bad request" end
		if at ~= nil and typeof(at) ~= "Vector3" then return false, "bad request" end
		local now = os.clock()
		if now - (lastPlant[player.UserId] or 0) < 0.35 then return false, "Too fast" end
		lastPlant[player.UserId] = now
		local ok, msg = Garden.plant(player, uid, at)
		notify(player, msg, ok and "good" or "bad")
		return ok, msg
	end
	Net.fn("CollectPlant").OnServerInvoke = function(player, entryId)
		if type(entryId) ~= "number" then return false, "bad request" end
		return Garden.harvest(player, entryId)
	end
	-- EQUIP BEST: одна раскладка за раз на игрока, ответ — тостом
	local lastBest: { [number]: number } = {}
	Net.fn("EquipBest").OnServerInvoke = function(player)
		local now = os.clock()
		if now - (lastBest[player.UserId] or 0) < 1.5 then return false, "Too fast" end
		lastBest[player.UserId] = now
		local ok, msg = Garden.equipBest(player)
		notify(player, msg, ok and "good" or "bad")
		return ok, msg
	end

	Net.fn("ClaimIndex").OnServerInvoke = function(player, biome)
		if type(biome) ~= "number" then return false, "bad request" end
		local ok, msg = Garden.claimIndex(player, biome)
		notify(player, msg, ok and "good" or "bad")
		return ok, msg
	end

	local function hook(player: Player)
		task.spawn(Garden.restore, player)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(player) Garden.clearOf(player) end)

	task.spawn(function()
		while true do
			task.wait(TICK)
			local now = os.time()
			for _, player in ipairs(Players:GetPlayers()) do
				local ok, err = pcall(tickPlayer, player, now)
				if not ok then warn(("[Garden] такт %s: %s"):format(player.Name, tostring(err))) end
			end
		end
	end)
end

return Garden
