--!nonstrict
-- Руки на ноше. Единственная анимация в игре, которая не стоит ни одной
-- загрузки и ни одного художника.
--
-- ЗАЧЕМ ЭТО ПОЯВИЛОСЬ. В Held.luau лежала поза «несу двумя руками»: она
-- искала плечевой сустав и доворачивала его C0. Работала она на старом риге
-- и умерла молча, когда Roblox перевёл место на Avatar Joint Upgrade —
-- в персонаже теперь ноль Motor6D и пятнадцать AnimationConstraint, а поиск
-- отсеивал всё, что не Motor6D. Ни ошибки, ни варнинга: список пуст, поза
-- не применяется, ноша просто висит перед грудью сама по себе.
-- Проверено живьём в этом самом месте, а не вычитано.
--
-- ПОЧЕМУ IKControl, А НЕ ПРАВКА СУСТАВА. На новом риге запись C0 не молчит,
-- а БРОСАЕТ ошибку, и Transform каждый кадр переписывает аниматор. Roblox
-- в том же анонсе прямо советует замену: «If you're manipulating joints
-- strictly to make an arm, head, or weapon reach toward a specific goal
-- point, look into using IKControl instead». Это ровно наш случай: ноша
-- стоит на фиксированном месте перед грудью, руки должны до неё дотянуться.
-- IKControl работает на ОБОИХ ригах, поэтому откат Avatar Joint Upgrade
-- ничего здесь не сломает.
--
-- ПОЧЕМУ СЕРВЕР. Правило «сервер не трогает физику персонажа» запрещает
-- приваривать к нему ДЕТАЛИ и переписывать их CFrame. IKControl не деталь
-- и не физическая связь: он живёт в системе анимации и правит позу через
-- Animator — ровно как Trail и Attachment, которые сервер уже вешает.
-- А главное, иначе позу видел бы только сам владелец: инстанс, созданный
-- на клиенте, до соседей не доезжает.
--
-- ЦЕЛИ СТОЯТ У КОРПУСА, А НЕ ПО КРАЯМ НОШИ. Соблазн привязать кисти
-- к габаритам модели надо давить: растение в руках теперь ровно того же
-- размера, что и на грядке, то есть до 24 студов в высоту и шире размаха
-- рук в разы, тогда как рука R15 от плеча до кисти около 2.7. IKControl
-- при недостижимой цели не «дотягивается», а вытягивает цепь в струну
-- в её сторону: руки разъехались бы крестом. Поэтому хват — две
-- фиксированные точки перед грудью, заведомо в пределах руки, а сама ноша
-- ставится НИЗОМ у этих рук и растёт вверх (Held.carryFrame).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BatPose = require(ReplicatedStorage.Shared.BatPose)

local Pose = {}

-- ОДНА ПОДНЯТАЯ РУКА, а не две перед грудью. Так носят в тех играх,
-- на которые смотрим: предмет лежит НА ЛАДОНИ над плечом, вторая рука
-- свободно машет при беге, корпус прямой. Читается легко и не мешает
-- ни камере, ни бегу.
--
-- Прежняя поза «двумя руками перед грудью с откинутой спиной» отменена
-- целиком: она читалась натугой, а ноша должна выглядеть лёгкой.
--
-- Досягаемость: плечо стоит примерно на (±1.0, +0.6), рука R15 от плеча
-- до кисти около 2.7 студа. До цели ниже выходит около двух — рука почти
-- выпрямлена вверх, как на референсе, и запас остаётся.
local HAND_X, HAND_Y, HAND_Z = 0.92, 2.50, -0.35

-- Разница между коридором и базой осталась ровно в ОДНОМ числе — насколько
-- резко рука приходит в точку. В коридоре по игроку лезут лозы, и дёрганый
-- приход это поддерживает; на базе рука ложится мягко.
local SMOOTH = { carry = 0.10, hold = 0.20, heavy = 0.24 }

-- Несёт ПРАВАЯ рука, левая остаётся свободной и машет при беге.
--
-- КОРЕНЬ ЦЕПИ — ПЛЕЧО, А НЕ ТОРС, и это единственное, что удерживает корпус
-- прямым. С корнем на торсе решатель доворачивает и его: замер по осям
-- корня — голова уезжает с +0.56 вперёд на −1.54 назад, то есть хват сам
-- по себе откидывал спину на два студа. С корнем на плече голова стоит
-- на +0.60, ровно как с выключенным хватом, а кисть всё равно поднимается
-- на +2.83 — выше макушки. Рука вверх, корпус на месте.
local R15 = { root = "RightUpperArm", hand = "RightHand" }
-- У R6 отдельной кости плеча нет, там рука — одна деталь, поэтому корнем
-- остаётся торс: цепь из одного звена иначе не построить.
local R6 = { root = "Torso", hand = "Right Arm" }

local function rigOf(character: Model)
	if character:FindFirstChild("UpperTorso") then return R15 end
	if character:FindFirstChild("Torso") then return R6 end
	return nil
end

local function torsoOf(character: Model): BasePart?
	return (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
end

-- Хват биты: две руки на рукояти, бита вертикально, см. BatPose.
local function clearBat(character: Model)
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	for _, name in ipairs({ "BatGrip", "BatGripL" }) do
		local ik = hum and hum:FindFirstChild(name)
		if ik then ik:Destroy() end
	end
	local torso = torsoOf(character)
	local at = torso and torso:FindFirstChild("BatGrip")
	if at then at:Destroy() end
end

local function buildBat(character: Model, tool: Tool): boolean
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	local torso = torsoOf(character)
	local handle = tool:FindFirstChild("Handle")
	local rHand, rArm = character:FindFirstChild("RightHand"), character:FindFirstChild("RightUpperArm")
	local lHand, lArm = character:FindFirstChild("LeftHand"), character:FindFirstChild("LeftUpperArm")
	local gripAtt = rHand and rHand:FindFirstChild("RightGripAttachment")
	if not (hum and torso and handle and rHand and rArm and lHand and lArm and gripAtt) then return false end
	if not hum:FindFirstChildWhichIsA("Animator") then return false end
	if hum:FindFirstChild("BatGrip") then return true end

	local at = Instance.new("Attachment")
	at.Name = "BatGrip"
	at.CFrame = BatPose.handTarget(BatPose.handleFrame(BatPose.REST), tool.Grip, gripAtt)
	at.Parent = torso

	local ik = Instance.new("IKControl")
	ik.Name = "BatGrip"
	ik.Type = Enum.IKControlType.Transform
	ik.ChainRoot = rArm
	ik.EndEffector = rHand
	ik.Target = at
	-- Сглаживание почти нулевое: замах быстрый, и при 0.05 кисть отставала
	-- от цели на три четверти студа посреди удара.
	ik.SmoothTime = 0.03
	ik.Weight = 1
	ik.Parent = hum

	-- Левая кисть едет за ручкой: цель на самой ручке, ниже правой.
	local atL = handle:FindFirstChild("BatGripL")
	if not atL then
		atL = Instance.new("Attachment")
		atL.Name = "BatGripL"
		atL.CFrame = BatPose.LEFT_OFFSET
		atL.Parent = handle
	end
	local ikL = Instance.new("IKControl")
	ikL.Name = "BatGripL"
	ikL.Type = Enum.IKControlType.Position
	ikL.ChainRoot = lArm
	ikL.EndEffector = lHand
	ikL.Target = atL
	ikL.SmoothTime = 0.03
	ikL.Weight = 1
	ikL.Parent = hum
	return true
end

function Pose.clear(character: Model?)
	if not character then return end
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	local ik = hum and hum:FindFirstChild("PoseGrip")
	if ik then ik:Destroy() end
	local torso = torsoOf(character)
	local at = torso and torso:FindFirstChild("PoseGrip")
	if at then at:Destroy() end
	character:SetAttribute("PoseGrip", nil)
	clearBat(character)
end

-- Построить хват. Идемпотентно: второй вызов подряд ничего не пересоздаёт,
-- иначе смена предмета в руках моргала бы позой каждый раз.
local function build(character: Model, grip: string): boolean
	local smooth = SMOOTH[grip] or SMOOTH.hold
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	local torso = torsoOf(character)
	local rig = rigOf(character)
	if not hum or not torso or not rig then return false end
	-- Без Animator IKControl не считается вовсе: он живёт в той же системе,
	-- что и анимации, а не в физике.
	if not hum:FindFirstChildWhichIsA("Animator") then return false end

	local ik = hum:FindFirstChild("PoseGrip")
	if ik then
		-- Хват уже стоит: меняем только резкость, инстансы не пересоздаём —
		-- иначе смена предмета в руках моргала бы позой.
		(ik :: any).SmoothTime = smooth
		character:SetAttribute("PoseGrip", grip)
		return true
	end

	local root = character:FindFirstChild(rig.root)
	local hand = character:FindFirstChild(rig.hand)
	if not root or not hand then return false end

	local at = Instance.new("Attachment")
	at.Name = "PoseGrip"
	at.Position = Vector3.new(HAND_X, HAND_Y, HAND_Z)
	at.Parent = torso

	local made = Instance.new("IKControl")
	made.Name = "PoseGrip"
	made.Type = Enum.IKControlType.Position
	made.ChainRoot = root
	made.EndEffector = hand
	made.Target = at
	made.SmoothTime = smooth
	made.Weight = 1
	made.Parent = hum

	character:SetAttribute("PoseGrip", grip)
	return true
end

----------------------------------------------------------------
-- Когда руки заняты
----------------------------------------------------------------
-- Ровно то же условие, по которому клиент решает рисовать ношу: семечко
-- в руках или экипированный предмет. Оплетённому поза не нужна — там
-- работают лозы, и руки должны висеть.
local function wants(character: Model): string?
	if character:GetAttribute("Rooted") then return nil end
	-- Коридор: выкопанное семечко в руках, по игроку лезут лозы.
	if character:GetAttribute("CarryBiome") then return "carry" end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool then return nil end
	-- Бита — свой хват: две руки, вертикально, замах через BatPose (только
	-- R15: у R6 нет ни кистей, ни плеч как отдельных костей). Остальной гир
	-- держится штатной позой движка: настоящий Handle в кисти.
	if tool:GetAttribute("Gear") == "bat" then
		return character:FindFirstChild("UpperTorso") and "bat" or nil
	end
	if tool:GetAttribute("Gear") then return nil end
	return tool:GetAttribute("Kind") == "plant" and "heavy" or "hold"
end

local function refresh(character: Model)
	if not character.Parent then return end
	local grip = wants(character)
	if grip == "bat" then
		local tool = character:FindFirstChildOfClass("Tool")
		local hum = character:FindFirstChildWhichIsA("Humanoid")
		local old = hum and hum:FindFirstChild("PoseGrip")
		if old then Pose.clear(character) end
		if tool then buildBat(character, tool) end
	elseif grip then
		clearBat(character)
		build(character, grip)
	else
		Pose.clear(character)
	end
end

function Pose.start()
	local function watch(character: Model)
		-- Персонаж собирается по частям: кисти и Animator приходят не сразу.
		task.delay(0.6, function()
			if character.Parent then refresh(character) end
		end)
		character:GetAttributeChangedSignal("CarryBiome"):Connect(function()
			refresh(character)
		end)
		character:GetAttributeChangedSignal("Rooted"):Connect(function()
			refresh(character)
		end)
		-- Экипировка и снятие предмета — это появление и исчезновение Tool
		-- прямо в персонаже, других путей у Items нет.
		character.ChildAdded:Connect(function(c)
			if c:IsA("Tool") then refresh(character) end
		end)
		character.ChildRemoved:Connect(function(c)
			if c:IsA("Tool") then refresh(character) end
		end)
	end

	local function hook(player: Player)
		if player.Character then watch(player.Character) end
		player.CharacterAdded:Connect(watch)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
end

return Pose
