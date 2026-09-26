--!nonstrict
-- Всё, что игрок держит в руках, рисуется здесь, на клиенте.
--
-- Почему не на сервере. Сервер строил модель, приваривал её к торсу и каждые
-- 0.2 секунды переписывал CFrame ростка. Запись CFrame детали, входящей
-- в жёсткую сборку персонажа, не двигает деталь — движок двигает всю сборку,
-- чтобы деталь оказалась там, куда её просят. А сервер считал это «куда»
-- от своей, отставшей на пинг, копии персонажа. Пять раз в секунду игрока
-- авторитетно возвращало туда, где сервер его видел, — то есть к месту, где
-- он подобрал семечко. Лечится это не подкруткой: косметика не должна
-- попадать в физику вообще.
--
-- Поэтому здесь: детали заякорены, лежат в workspace, живут только на этом
-- клиенте и каждый кадр ставятся по торсу. Ни сборки, ни коллизий, ни
-- репликации. Позу рук тоже гнёт клиент — запись Motor6D.C0 наружу не уходит,
-- и каждый сам сгибает руки каждому, кого видит с ношей.
--
-- Что рисуем:
--   * ношу в руках — по атрибутам персонажа, которые ставит сервер
--   * экипированный предмет — по Tool, лежащему в персонаже
--   * проросшее растение, когда игрока оплело
-- Всё это видно и на своём персонаже, и на чужих.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Plants = require(ReplicatedStorage.Shared.Plants)
local Mutate = require(ReplicatedStorage.Shared.Plants.Mutate)
local Rarity = require(ReplicatedStorage.Shared.Plants.Rarity)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Options = require(script.Parent.Options)
local GearClient = require(script.Parent.Gear)

local Held = {}

-- Габарит ноши берётся из общей таблицы по размеру норы: 2.4 у мелкой,
-- 7.0 у колоссальной. Одной константой на всё семечко из огромной лунки
-- выглядело так же, как из крошечной, и бежать за ней было незачем.
-- Габарит семечка в руках задаёт размер норы, растения — формула ниже.
-- Число для растения здесь только запасное: настоящую высоту считает
-- plantHeight уже в build, когда известен natural модели.
local ITEM_SIZE = { seed = 2.8, plant = 6.5 }

-- Растение в руках РОВНО того же размера, что и на грядке. Раньше здесь
-- стояла четверть от грядочной высоты, чтобы крона не съедала камеру.
-- Отменено сознательно: большое дерево обязано быть большим и в руках,
-- даже если оно выше самого игрока — иначе непонятно, что ты тащишь.
--
-- Камера при этом не оказывается внутри кроны, потому что ношу теперь
-- не центрируют перед грудью: она ставится ПОВЕРХ рук и выносится вперёд
-- ровно на свою полуширину, см. carryFrame ниже. Дерево вырастает над
-- игроком, а не насаживается на него.
-- Та же лестница, что у сада: 24 / 30 / 36 / 58 / 72 по размеру норы.
-- Прежняя формула `min(0.44 × natural, 24)` была садовой ДО лестницы
-- размеров и молча отстала: колоссальная сакура на грядке 72, а в руках 24.
local function plantHeight(index: number?, biome: number?, slot: number?): number
	return Config.plantHeight * Config.growFor(index, biome, slot)
end
-- Собранное растение размера не наследует: оно уже выросло, и его величина
-- решается видом, а не тем, из какой ямы вынули семечко.
local function carrySize(index: number?): number
	local s = Config.spotSizes[math.clamp(tonumber(index) or 1, 1, #Config.spotSizes)]
	return s and s.carry or 2.4
end
-- Плотность ТА ЖЕ, что на грядке, и никакого среза деталей: растение
-- в руках обязано быть тем самым растением, что стояло на огороде
-- (владелец: «в руках теряет большинство деталей и не выглядит так же,
-- как на огороде; флексишь перед другими — оно должно быть идентично»).
-- Прежде было 0.35 и срез до шестидесяти самых крупных: сакура в руках
-- выходила тремя шарами на палке. Ноша Held в физическую сборку персонажа
-- НЕ входит — детали заякорены, лежат в workspace и живут только на своём
-- клиенте, — поэтому цена её только рендерная: один PivotTo на модель
-- в кадр, у колоссального дерева это семь сотен деталей, и это терпимо
-- (ноша одна на игрока, а не сад из сорока восьми растений).
local DETAIL_PLANT = Config.plantDetail or 0.5     -- как Garden.PLANT_DETAIL
local DETAIL_SEED = 1        -- как семечко в земле
-- Ноша лежит НА ПОДНЯТОЙ ЛАДОНИ над плечом, а не перед грудью. Так носят
-- в тех играх, на которые смотрим: предмет над головой, вторая рука
-- свободна, корпус прямой.
--
-- Точка берётся С САМОЙ КИСТИ, а не считается вторым набором чисел от
-- торса. Иначе хват в src/server/Pose.luau и ноша здесь — два места,
-- считающих одно, и они разъедутся при первой же правке досягаемости.
-- Куда решатель довёл руку, там ноша и лежит.
local HAND_FALLBACK = Vector3.new(0.92, 2.30, -0.35)

-- Низ ноши садится на ладонь, и дальше она растёт ВВЕРХ. Ноль центрировал
-- бы её на кисти, и дерево в двадцать студов насаживалось бы на игрока.
local LIFT = 1.0

-- Куда ставить ношу.
--
-- Считается по ГАБАРИТНОЙ КОРОБКЕ, а не по пивоту. Правило записано
-- в проекте кровью и здесь стоило тринадцати студов: PivotTo двигает
-- модель за её пивот, а у растений он стоит где придётся и бывает
-- повёрнут.
local function carryFrame(character: Model, torso: BasePart, slot): CFrame
	local half = slot.half or 0
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local at = hand and (hand :: BasePart).Position or (torso.CFrame * HAND_FALLBACK)
	-- Берём от торса только ПОВОРОТ ПО ГОРИЗОНТУ. Наклон и дыхание в кадр
	-- ноши пускать нельзя: она стоит на ладони рычагом в дюжину студов,
	-- и десяток градусов корпуса уносят макушку дерева на метры вперёд.
	local look = torso.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
	local base = CFrame.lookAt(at, at + flat)
	local want = base * CFrame.new(0, half * LIFT, 0)
	-- slot.fix — постоянное смещение от пивота до центра коробки, снятое
	-- один раз при постройке. Обратным умножением получаем, куда ставить
	-- ПИВОТ, чтобы в нужной точке оказался центр.
	return slot.fix and (want * slot.fix:Inverse()) or want
end

local RED = Color3.fromRGB(238, 110, 110)
local WHITE = Color3.new(1, 1, 1)

-- character -> { model, key, mode, shoot, base, gui, label, half, bornAt }
local shown: { [Model]: any } = {}

local bin = Instance.new("Folder")
bin.Name = "HeldVisuals"

----------------------------------------------------------------
-- Поза «несу двумя руками»
----------------------------------------------------------------
-- Позы рук здесь БОЛЬШЕ НЕТ. Она искала плечевой сустав через
-- IsA("Motor6D") и доворачивала его C0 — и умерла молча, когда место
-- переехало на Avatar Joint Upgrade: в персонаже теперь ноль Motor6D
-- и пятнадцать AnimationConstraint, список выходил пустым, поза не
-- применялась. Ни ошибки, ни варнинга.
--
-- Теперь руки на ноше держит IKControl из src/server/Pose.luau. Он
-- серверный намеренно: инстанс, созданный на клиенте, до соседей не
-- доезжает, и позу видел бы только сам владелец.
----------------------------------------------------------------
-- Постройка
----------------------------------------------------------------
local function speciesEntry(biome: number, slot: number)
	local set = Plants.biomes[biome]
	for _, e in ipairs(set and set.order or {}) do
		if e.slot == slot then return e end
	end
	return nil
end

local function build(kind: string, biome: number, slot: number, size: number, mutation: string?, index: number?): Model?
	local spec = speciesEntry(biome, slot)
	if not spec then return nil end
	local prev = Plants.Common.detail
	Plants.Common.detail = (kind == "plant") and DETAIL_PLANT or DETAIL_SEED
	local ok, model = pcall(Plants.build, biome,
		kind == "plant" and "plants" or "seeds",
		kind == "plant" and spec.plant or spec.seed)
	Plants.Common.detail = prev
	if not ok or not model then return nil end
	-- Мутация на ноше — ТА ЖЕ, что на грядке: искры, контур, лампа, у тени
	-- столб света над головой бегуна (владелец: «на семечке тоже будет
	-- отображаться, точно так же, как на деревьях, — несёшь и понимаешь,
	-- с мутацией она или нет»). Без лужи у подножия: ноша висит над
	-- головой, лужа под ней в воздухе читалась бы ошибкой. Частицы прибиты
	-- к модели (`locked`): ноша едет над головой каждый кадр, и мировые
	-- частицы тянулись бы за бегуном хвостом.
	Mutate.apply(model, mutation, { lights = true, rate = 0.8, locked = true, pool = false })
	if kind == "plant" then Rarity.apply(model, Seeds.rarity[slot], { lights = true, rate = 0.8, locked = true, pool = false }) end

	-- Подгонка по ВЫСОТЕ, а не по широчайшей оси. Раньше делили на
	-- max(X, Y, Z): у яблони самая широкая сторона — крона, поэтому дерево
	-- в руках выходило 4.6 в ширину и 4.4 в высоту, приплюснутым комком,
	-- а сердце огня наоборот сливером. На грядке же потолок стоит по высоте.
	-- Отсюда и ощущение «в руках не как на огороде»: дело было не в числе,
	-- а в том, какую сторону им меряли.
	--
	-- Итерациями, а не одним делением: `Model:ScaleTo` считает масштаб
	-- ОТ ОРИГИНАЛА, а не от нынешнего состояния, и строители растений
	-- кое-где уже применили его сами.
	local target = size
	if kind == "plant" then target = plantHeight(index, biome, slot) end
	for _ = 1, 4 do
		local _, box = model:GetBoundingBox()
		if box.Y < 0.01 then break end
		local k = target / box.Y
		-- Крона не должна расползаться шире полутора высот: у яблони ширина
		-- больше высоты, и без потолка она закрыла бы игроку весь экран.
		local wide = math.max(box.X, box.Z)
		if wide > 0.01 then k = math.min(k, (target * 1.5) / wide) end
		if math.abs(k - 1) < 0.01 then break end
		model:ScaleTo(model:GetScale() * k)
	end

	-- Заякорено и без коллизий: это картинка, а не тело. В сборку персонажа
	-- она не входит, поэтому и не может ничего утянуть.
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
		end
	end
	return model
end

local function clear(character: Model)
	local slot = shown[character]
	if not slot then return end
	if slot.model then slot.model:Destroy() end
	if slot.gui then slot.gui:Destroy() end
	shown[character] = nil
end

----------------------------------------------------------------
-- Что персонаж должен показывать прямо сейчас
----------------------------------------------------------------
-- Порядок важен: оплело — важнее всего, потом ноша, потом инвентарь. Пока
-- несёшь семечко из коридора, руки заняты, и достать что-то другое нельзя.
local function wanted(character: Model)
	local biome = character:GetAttribute("CarryBiome")
	local slot = character:GetAttribute("CarrySlot")
	if biome and slot and character:GetAttribute("Rooted") then
		-- Ни вида, ни размера: дерево на месте гибели строит СЕРВЕР
		-- (Carry.wreck), и оно должно пережить смерть персонажа. Клиенту
		-- здесь остаются только часы обратного отсчёта; лозы вьёт Vines.
		-- Пока клиент строил своё, деревьев вырастало два.
		return { mode = "root" }
	end
	if biome and slot then
		local index = character:GetAttribute("CarrySize")
		-- Краденое растение несут так же, но рисуется оно взрослым: размер
		-- берёт та же подгонка по высоте, что и у растения в руках из склада.
		local kind = character:GetAttribute("CarryKind") == "plant" and "plant" or "seed"
		return {
			mode = "carry", kind = kind, biome = biome, slot = slot,
			size = kind == "plant" and (ITEM_SIZE.plant or 3.0) or carrySize(index), index = index,
			mutation = character:GetAttribute("CarryMutation"),
		}
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("Kind") then
		local k = tool:GetAttribute("Kind")
		local index = tool:GetAttribute("Size")
		-- Семечко в руках сохраняет размер норы и после того, как легло
		-- в рюкзак: достал — оно всё то же. У растения размер свой.
		local size = ITEM_SIZE[k] or 3.0
		if k == "seed" then size = carrySize(index) end
		return {
			mode = "item", kind = k,
			biome = tool:GetAttribute("Biome"), slot = tool:GetAttribute("Slot"),
			size = size, index = index,
			mutation = tool:GetAttribute("Mutation"),
		}
	end
	return nil
end

local function keyOf(w): string
	if not w then return "" end
	-- Размер обязан быть в ключе. Полосы редкости перекрываются: слот 2
	-- падает и из мелкой норы, и из средней. Без размера ключ у них один,
	-- ensure выходит по совпадению, и второе семечко остаётся в масштабе
	-- первого — молча, без единого предупреждения.
	-- Всё через tostring: у режима root нет ни вида, ни биома, а format
	-- с nil падает — и вместе с ним весь кадровый шаг Held у ВСЕХ персонажей,
	-- пока кто-то стоит оплетённым.
	-- И мутация в ключе: та же порода с другой мутацией — другая картинка.
	return ("%s:%s:%s:%s:%s:%s"):format(tostring(w.mode), tostring(w.kind),
		tostring(w.biome), tostring(w.slot), tostring(w.index), tostring(w.mutation))
end

local function ensure(character: Model)
	local w = wanted(character)
	local key = keyOf(w)
	local slot = shown[character]
	if slot and slot.key == key then return end
	clear(character)
	if not w then return end

	local model = w.kind and build(w.kind, w.biome, w.slot, w.size, w.mutation, w.index) or nil
	-- Запоминаем ключ даже при неудаче. Иначе вид, которого нет в реестре,
	-- заставлял бы строить модель каждый кадр — гарантированный фриз.
	if not model and w.mode ~= "root" then
		shown[character] = { key = key, mode = w.mode }
		return
	end
	local half, wide, fix = 0, 0, nil
	if model then
		model.Name = "HeldVisual"
		model.Parent = bin
		local boxCF, box = model:GetBoundingBox()
		half = box.Y / 2
		wide = math.max(box.X, box.Z) / 2
		-- Разрыв между пивотом и центром коробки постоянен в осях модели,
		-- поэтому снимаем его один раз, а не каждый кадр.
		fix = model:GetPivot():ToObjectSpace(boxCF)
	end

	slot = {
		model = model, key = key, mode = w.mode, half = half, wide = wide,
		fix = fix, kind = w.kind, bornAt = os.clock(), size = w.size,
	}
	shown[character] = slot

	-- У краденого растения ни часов, ни ростка: оно не прорастает. Первая
	-- версия рисовала над вором красное «0s» и росток на макушке дерева.
	local timed = w.mode == "root" or (w.mode == "carry" and w.kind ~= "plant")
	if timed then
		local gui = Instance.new("BillboardGui")
		gui.Name = "CarryClock"
		gui.Size = UDim2.fromOffset(190, 40)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0)
		-- AlwaysOnTop НЕ ставим: с ним билборд в этом месте не рисуется вовсе.
		-- Часы над головой из-за этого молча пропали, и забег с семечком шёл
		-- вслепую. Проверено пробой 2x2 в живой сессии.
		gui.AlwaysOnTop = false
		gui.MaxDistance = 160
		gui.Adornee = character:FindFirstChild("HumanoidRootPart")
		gui.Parent = character
		local lbl = Instance.new("TextLabel")
		lbl.Size, lbl.BackgroundTransparency, lbl.TextScaled = UDim2.fromScale(1, 1), 1, true
		lbl.Font, lbl.TextColor3 = Enum.Font.FredokaOne, WHITE
		lbl.Parent = gui
		local st = Instance.new("UIStroke")
		st.Thickness, st.Color = 3, Color3.fromRGB(8, 12, 18)
		st.Parent = lbl
		slot.gui, slot.label = gui, lbl
	end

	if w.mode == "carry" and w.kind ~= "plant" then
		-- Росток из семечка: он же часы, которые видно без интерфейса.
		local base = model:FindFirstChildWhichIsA("BasePart", true)
		local shoot = Instance.new("Part")
		shoot.Name = "Shoot"
		shoot.Size = Vector3.new(0.22, 0.4, 0.22)
		shoot.Color = Color3.fromRGB(126, 208, 96)
		shoot.Material = Enum.Material.Grass
		shoot.Anchored, shoot.CanCollide, shoot.CanQuery, shoot.CastShadow = true, false, false, false
		shoot.Parent = model
		slot.shoot, slot.base = shoot, base
	end
end

----------------------------------------------------------------
-- Кадровый цикл
----------------------------------------------------------------
local function drawCarry(character: Model, slot, torso: BasePart, now: number)
	local cf = carryFrame(character, torso, slot)
	slot.model:PivotTo(cf)
	local ends = character:GetAttribute("CarrySproutAt")
	local life = character:GetAttribute("CarryLife") or 1
	local left = ends and (ends - now) or 0
	local t = math.clamp(1 - left / math.max(1, life), 0, 1)
	if slot.shoot then
		-- Росток растёт из макушки семечка и В ЕГО масштабе. Числа заданы
		-- для семечка в три студа и умножаются на долю фактического: иначе
		-- на мелком семечке росток в полтора студа торчит выше самой добычи
		-- и съедает всю разницу между крошечной норой и колоссальной.
		--
		-- Макушка ищется по самим деталям, в МИРОВЫХ осях. Считать её через
		-- пивот нельзя: строители растений оставляют пивот где придётся и
		-- вдобавок повёрнутым, так что «плюс Y от пивота» — не вертикаль,
		-- и росток уезжал под семечко.
		local k = (slot.size or 3.0) / 3.0
		local h = (0.3 + t * 1.3) * k
		local w = (0.18 + t * 0.12) * k
		local top, sx, sz, n = -math.huge, 0, 0, 0
		for _, c in ipairs(slot.model:GetDescendants()) do
			if c:IsA("BasePart") and c ~= slot.shoot then
				top = math.max(top, c.Position.Y + c.Size.Y / 2)
				sx += c.Position.X
				sz += c.Position.Z
				n += 1
			end
		end
		slot.shoot.Size = Vector3.new(w, h, w)
		if n > 0 then
			slot.shoot.CFrame = CFrame.new(sx / n, top + h / 2 - 0.18 * k, sz / n)
		end
	end
	if slot.label then
		local s = math.max(0, math.floor(left))
		slot.label.Text = s >= 60 and ("%dm %02ds"):format(s // 60, s % 60) or ("%ds"):format(s)
		slot.label.TextColor3 = left < life * 0.25 and RED or WHITE
	end
end

-- Проросло: пять секунд корней. Само дерево из-под ног строит сервер
-- (Carry.wreck) — оно обязано пережить смерть персонажа и стоять десять
-- секунд после неё, а клиентская косметика умирает вместе с атрибутами.
-- Здесь остаётся только отсчёт над головой.
local function drawRoot(character: Model, slot, now: number)
	if slot.label then
		local until_ = character:GetAttribute("RootedUntil")
		local left = until_ and math.max(0, until_ - now) or 0
		slot.label.Text = ("ROOTED  %ds"):format(math.ceil(left))
		slot.label.TextColor3 = RED
	end
end

----------------------------------------------------------------
-- Тренировка на велосипеде
----------------------------------------------------------------
-- Отдельная таблица, а не поле в shown: shown пересобирается по ключу ноши
-- и уничтожается при каждой смене предмета в руках, так что подвешенный
-- к нему счётчик мигал бы от любого экипирования.
--
-- Сервер ставит на персонаже два атрибута: TrainGain (очков в секунду)
-- и TrainLevel. Первый — пока сидишь, второй меняется в момент, когда
-- уровень набежал; по его смене вылетает всплывающее число.
local trainers: { [Model]: any } = {}
local GOLD = Color3.fromRGB(250, 196, 72)

-- Разряды: «+456656» читается кашей, «+456,656» — числом.

-- Две строки: сверху крупно НАБЕЖАВШЕЕ за эту посадку — тикает каждый
-- кадр (владелец: «чтобы над тобой каждую миллисекунду тикало, и игрок
-- понимал, что получает»), под ним мельче — сколько в секунду.
local function trainGui(character: Model, torso: BasePart)
	local gui = Instance.new("BillboardGui")
	gui.Name = "TrainMeter"
	gui.Size = UDim2.fromOffset(220, 56)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0)
	-- AlwaysOnTop НЕ ставим: с ним билборд в этом месте не рисуется вовсе.
	gui.AlwaysOnTop = false
	gui.MaxDistance = 120
	gui.Adornee = torso
	gui.Parent = character
	local lbl = Instance.new("TextLabel")
	lbl.Size, lbl.BackgroundTransparency, lbl.TextScaled = UDim2.new(1, 0, 0, 34), 1, true
	lbl.Font, lbl.TextColor3 = Enum.Font.FredokaOne, Color3.fromRGB(140, 240, 130)
	lbl.Text = ""
	lbl.Parent = gui
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize, cap.MinTextSize = 28, 9
	cap.Parent = lbl
	local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = Color3.fromRGB(8, 12, 18); st.Parent = lbl
	local rate = Instance.new("TextLabel")
	rate.Name = "Rate"
	rate.Size, rate.Position = UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 34)
	rate.BackgroundTransparency, rate.TextScaled = 1, true
	rate.Font, rate.TextColor3 = Enum.Font.FredokaOne, GOLD
	rate.Text = ""
	rate.Parent = gui
	local cap2 = Instance.new("UITextSizeConstraint")
	cap2.MaxTextSize, cap2.MinTextSize = 16, 8
	cap2.Parent = rate
	local st2 = Instance.new("UIStroke"); st2.Thickness = 2.4; st2.Color = Color3.fromRGB(8, 12, 18); st2.Parent = rate
	return gui, lbl, rate
end

-- Всплывающее «+1 SPEED»: поднимается и тает. Живёт своей жизнью и убирает
-- себя сам, поэтому в trainers не попадает.
local function popup(character: Model, torso: BasePart, text: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "TrainPop"
	gui.Size = UDim2.fromOffset(170, 30)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 7.2, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 120
	gui.Adornee = torso
	gui.Parent = character
	local lbl = Instance.new("TextLabel")
	lbl.Size, lbl.BackgroundTransparency, lbl.TextScaled = UDim2.fromScale(1, 1), 1, true
	lbl.Font, lbl.TextColor3 = Enum.Font.FredokaOne, Color3.fromRGB(140, 240, 130)
	lbl.Text = text
	lbl.Parent = gui
	local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = Color3.fromRGB(8, 12, 18); st.Parent = lbl
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffsetWorldSpace = Vector3.new(0, 10.0, 0) }):Play()
	TweenService:Create(lbl, info, { TextTransparency = 1 }):Play()
	TweenService:Create(st, info, { Transparency = 1 }):Play()
	task.delay(1.0, function() gui:Destroy() end)
end

local function drawTrain(character: Model, torso: BasePart)
	local gain = character:GetAttribute("TrainGain")
	local level = character:GetAttribute("TrainLevel")
	local slot = trainers[character]

	if not gain then
		if slot then
			if slot.gui then slot.gui:Destroy() end
			trainers[character] = nil
		end
		return
	end

	if not slot then
		local gui, lbl, rate = trainGui(character, torso)
		slot = { gui = gui, label = lbl, rate = rate, level = level, since = os.clock(), pulse = os.clock() }
		trainers[character] = slot
	end
	-- Набежавшее тикает каждый кадр: клиент знает прибавку в секунду
	-- из атрибута и время посадки, гонять ради этого сообщения с сервера
	-- незачем. Раз в десять секунд вылетает зелёное число с прибавкой
	-- за десять — редко, чтобы не мельтешило под тикающим счётчиком.
	local acc = gain * (os.clock() - slot.since)
	slot.label.Text = ("+%s"):format(Seeds.count(acc))
	slot.rate.Text = ("%s / s"):format(Seeds.count(gain))
	local POP_EVERY = 10
	if os.clock() - (slot.pulse or 0) >= POP_EVERY then
		slot.pulse = os.clock()
		popup(character, torso, ("+%s"):format(Seeds.count(gain * POP_EVERY)))
	end
	slot.level = level
end

-- Что персонаж держит прямо сейчас. Наклон корпуса (src/client/Lean.luau)
-- считается от габарита ноши, и второй раз его вычислять незачем.
----------------------------------------------------------------
-- Метка вора
----------------------------------------------------------------
-- Красная плашка STEALING над головой, пока несёшь чужое растение. Видна
-- ВСЕМ и издали: хозяин узнаёт вора с калитки, а соседи понимают, почему
-- тот еле бежит. Живёт своей таблицей, как счётчик тренировки, и по той же
-- причине: shown пересобирается по ключу ноши, а низкая детализация
-- сносит чужую ношу целиком — метка же не косметика, а игровой сигнал,
-- и прятаться вместе с моделью ей нельзя.
--
-- Высота — НАД МАКУШКОЙ РАСТЕНИЯ, пока оно невысокое, и не выше двенадцати
-- студов над корнем. Билборд здесь не может быть AlwaysOnTop (см. правило
-- проекта), то есть его загораживает всё, что стоит между ним и камерой;
-- на высоте головы он оказывался ВНУТРИ кроны куста на поднятой руке
-- и был виден не с каждой стороны. Над макушкой куста его не закрывает
-- ничего; у дерева в двадцать студов потолок оставляет его в стволе —
-- дерево такого размера само читается за полкарты. Наблюдателю с низкой
-- детализацией, у которого чужая ноша не строится, достаётся высота
-- над головой.
local thieves: { [Model]: BillboardGui } = {}
local STEAL_RED = Color3.fromRGB(226, 52, 52)
local STEAL_MIN_Y, STEAL_MAX_Y = 4.4, 12
local HAND_Y = 2.3      -- ладонь над корнем, откуда растёт ноша

local function stealTag(character: Model): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "StealTag"
	gui.Size = UDim2.fromOffset(176, 40)
	gui.StudsOffsetWorldSpace = Vector3.new(0, STEAL_MIN_Y, 0)
	-- AlwaysOnTop НЕ ставим: с ним билборд в этом месте не рисуется вовсе.
	gui.AlwaysOnTop = false
	gui.MaxDistance = 260
	gui.Adornee = character:FindFirstChild("HumanoidRootPart")
	gui.Parent = character
	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = STEAL_RED
	plate.BorderSizePixel = 0
	plate.Parent = gui
	local ps = Instance.new("UIStroke"); ps.Thickness = 3; ps.Color = Color3.fromRGB(8, 12, 18); ps.Parent = plate
	local lbl = Instance.new("TextLabel")
	lbl.Size, lbl.BackgroundTransparency, lbl.TextScaled = UDim2.fromScale(1, 1), 1, true
	lbl.Font, lbl.TextColor3 = Enum.Font.FredokaOne, WHITE
	lbl.Text = "STEALING"
	lbl.Parent = plate
	local cap = Instance.new("UITextSizeConstraint"); cap.MaxTextSize, cap.MinTextSize = 24, 9; cap.Parent = lbl
	local ts = Instance.new("UIStroke"); ts.Thickness = 2; ts.Color = Color3.fromRGB(8, 12, 18); ts.Parent = lbl
	return gui
end

local function drawSteal(character: Model)
	local stealing = character:GetAttribute("CarryKind") == "plant"
	local gui = thieves[character]
	-- Невидимка прячет и метку: плащ куплен ради того, чтобы войти
	-- и выйти незамеченным, а красная плашка над пустотой выдавала бы всё.
	if gui then gui.Enabled = not GearClient.cloaked(character) end
	if stealing and not gui then
		gui = stealTag(character)
		thieves[character] = gui
	elseif not stealing and gui then
		gui:Destroy()
		thieves[character] = nil
		return
	end
	if not gui then return end
	if not gui.Adornee then
		gui.Adornee = character:FindFirstChild("HumanoidRootPart")
	end
	-- Над макушкой ноши, если она у этого наблюдателя построена.
	local slot = shown[character]
	local half = slot and slot.model and slot.half or 0
	local y = math.clamp(HAND_Y + half * 2 + 1.2, STEAL_MIN_Y, STEAL_MAX_Y)
	if math.abs(gui.StudsOffsetWorldSpace.Y - y) > 0.05 then
		gui.StudsOffsetWorldSpace = Vector3.new(0, y, 0)
	end
end

function Held.load(character: Model)
	local slot = shown[character]
	if not slot or not slot.model then return nil end
	return slot
end

local function step()
	local now = workspace:GetServerTimeNow()
	-- LOW DETAIL: чужую ношу не строим. Растение в руках теперь в грядочной
	-- плотности — до семи сотен деталей у колоссального, и на шестерых
	-- с добычей это тысячи деталей, которые едут каждый кадр.
	local lean = Options.detail() < 0.5
	local me = Players.LocalPlayer
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		-- Метка вора — до среза детализации: она игровой сигнал, не косметика.
		if character and character.Parent then drawSteal(character) end
		if lean and player ~= me and character then
			clear(character)
			character = nil
		end
		if character and character.Parent then
			ensure(character)
			local slot = shown[character]
			local body = character:FindFirstChild("UpperTorso")
				or character:FindFirstChild("Torso")
				or character:FindFirstChild("HumanoidRootPart")
			if body then drawTrain(character, body :: BasePart) end
			-- Ноша невидимки у остальных не рисуется: дерево, плывущее
			-- по воздуху само по себе, выдаёт вора лучше любой плашки.
			-- Своя ноша остаётся — её игрок и так видит сквозь себя.
			if slot and slot.model then
				local hide = player ~= me and GearClient.cloaked(character)
				if hide and slot.model.Parent then
					slot.model.Parent = nil
				elseif not hide and not slot.model.Parent then
					slot.model.Parent = bin
				end
			end
			local torso = body
			if slot and torso then
				if slot.mode == "root" then
					drawRoot(character, slot, now)
				elseif slot.model and slot.mode == "carry" then
					drawCarry(character, slot, torso, now)
				elseif slot.model then
					slot.model:PivotTo(carryFrame(character, torso, slot))
				end
			end
		end
	end
	for character in pairs(shown) do
		if not character.Parent then
			local s = shown[character]
			if s.model then s.model:Destroy() end
			if s.gui then s.gui:Destroy() end
			shown[character] = nil
		end
	end
	for character, s in pairs(trainers) do
		if not character.Parent then
			if s.gui then s.gui:Destroy() end
			trainers[character] = nil
		end
	end
	for character, gui in pairs(thieves) do
		if not character.Parent then
			gui:Destroy()
			thieves[character] = nil
		end
	end
end

function Held.start()
	bin.Parent = workspace
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(step)
		if not ok then warn("[Held] " .. tostring(err)) end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if player.Character then clear(player.Character) end
	end)
end

return Held
