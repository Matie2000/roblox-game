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
-- к габаритам модели надо давить: ноша бывает вдвое шире размаха рук —
-- у растения потолок высоты 7 студов, а ширина до полутора высот, то есть
-- до 10.5, тогда как рука R15 от плеча до кисти около 2.7. IKControl
-- при недостижимой цели не «дотягивается», а вытягивает цепь в струну
-- в её сторону: руки разъехались бы крестом. Поэтому хват — две
-- фиксированные точки перед грудью, заведомо в пределах руки, а ноша
-- рисуется там же (Held.OFFSET).

local Players = game:GetService("Players")

local Pose = {}

-- Хват. Считано от центра торса, в его осях. Z отрицательный — вперёд,
-- туда же, куда Held.luau кладёт саму ношу (OFFSET = (0, -1.05, -2.2)).
-- Проверка досягаемости: плечо стоит примерно на (±1.0, +0.6), значит
-- до цели выходит около двух студов при запасе в 2.7.
local GRIP_X, GRIP_Y, GRIP_Z = 0.78, -0.72, -1.55

-- Насколько мягко рука приходит в точку. Ноль читается защёлкиванием,
-- больше четверти секунды — рука тянется за ношей, как на резинке.
local SMOOTH = 0.12

local R15 = { root = "UpperTorso", hands = { "RightHand", "LeftHand" } }
local R6 = { root = "Torso", hands = { "Right Arm", "Left Arm" } }

local function rigOf(character: Model)
	if character:FindFirstChild(R15.root) then return R15 end
	if character:FindFirstChild(R6.root) then return R6 end
	return nil
end

local function torsoOf(character: Model): BasePart?
	return (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
end

function Pose.clear(character: Model?)
	if not character then return end
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	for _, name in ipairs({ "GripR", "GripL" }) do
		local ik = hum and hum:FindFirstChild("Pose" .. name)
		if ik then ik:Destroy() end
	end
	local torso = torsoOf(character)
	for _, name in ipairs({ "GripR", "GripL" }) do
		local at = torso and torso:FindFirstChild("Pose" .. name)
		if at then at:Destroy() end
	end
end

-- Построить хват. Идемпотентно: второй вызов подряд ничего не пересоздаёт,
-- иначе смена предмета в руках моргала бы позой каждый раз.
local function build(character: Model): boolean
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	local torso = torsoOf(character)
	local rig = rigOf(character)
	if not hum or not torso or not rig then return false end
	-- Без Animator IKControl не считается вовсе: он живёт в той же системе,
	-- что и анимации, а не в физике.
	if not hum:FindFirstChildWhichIsA("Animator") then return false end
	if hum:FindFirstChild("PoseGripR") then return true end

	local root = character:FindFirstChild(rig.root)
	if not root then return false end

	for i, hand in ipairs(rig.hands) do
		local limb = character:FindFirstChild(hand)
		if not limb then
			Pose.clear(character)
			return false
		end
		local side = i == 1 and 1 or -1
		local name = i == 1 and "GripR" or "GripL"

		local at = Instance.new("Attachment")
		at.Name = "Pose" .. name
		at.Position = Vector3.new(side * GRIP_X, GRIP_Y, GRIP_Z)
		at.Parent = torso

		local ik = Instance.new("IKControl")
		ik.Name = "Pose" .. name
		ik.Type = Enum.IKControlType.Position
		ik.ChainRoot = root
		ik.EndEffector = limb
		ik.Target = at
		ik.SmoothTime = SMOOTH
		ik.Weight = 1
		ik.Parent = hum
	end
	return true
end

----------------------------------------------------------------
-- Когда руки заняты
----------------------------------------------------------------
-- Ровно то же условие, по которому клиент решает рисовать ношу: семечко
-- в руках или экипированный предмет. Оплетённому поза не нужна — там
-- работают лозы, и руки должны висеть.
local function wants(character: Model): boolean
	if character:GetAttribute("Rooted") then return false end
	if character:GetAttribute("CarryBiome") then return true end
	return character:FindFirstChildOfClass("Tool") ~= nil
end

local function refresh(character: Model)
	if not character.Parent then return end
	if wants(character) then
		build(character)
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
