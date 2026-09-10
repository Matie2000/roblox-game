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

local Pose = {}

-- ДВА ХВАТА, И ОНИ РАЗНЫЕ НАМЕРЕННО.
--
-- carry — коридор, в руках выкопанное семечко, по тебе лезут лозы. Руки
--   прижаты к груди, приходят в точку резко: это должно читаться как «оно
--   тебя мнёт», а не как спокойная ноша. Ровно этого там и хотят.
-- hold — база, в руках предмет из рюкзака. Руки шире и ниже, приходят
--   мягко: ты не отбиваешься, ты тащишь. Спину при этом откидывает назад
--   src/client/Lean.luau — вместе это и есть «напряжённо держу двумя руками».
-- heavy — то же, но под растение: оно бывает выше самого игрока, и руки
--   разводятся ещё шире.
--
-- Проверка досягаемости: плечо стоит примерно на (±1.0, +0.6), рука R15
-- от плеча до кисти около 2.7 студа. Самая дальняя цель ниже даёт около
-- двух с половиной — в пределах, но без запаса на разъезд.
-- lean — насколько отклонить корпус НАЗАД, в студах позади корня. Ноль
-- означает «не трогать»: в коридоре корпус принадлежит лозам.
local GRIPS = {
	carry = { x = 0.78, y = -0.72, z = -1.55, smooth = 0.10, lean = 0 },
	hold  = { x = 0.92, y = -0.95, z = -1.70, smooth = 0.20, lean = 1.2 },
	heavy = { x = 1.05, y = -1.05, z = -1.80, smooth = 0.24, lean = 2.2 },
}

----------------------------------------------------------------
-- Спина под ношей
----------------------------------------------------------------
-- Держишь дерево перед собой — спина уходит назад, иначе оно бы тебя
-- перевесило. Делается ТЕМ ЖЕ IKControl, что и руки, и это не лень,
-- а единственный способ, который здесь работает.
--
-- Прямая правка сустава (`Transform` на `RunService.PreSimulation`, как
-- советует Roblox для процедурных поз) на пустых руках работает — замерено,
-- +25° уводят голову с Z = −1.13 на +0.05. Но стоит взять Tool, и штатная
-- анимация инструмента перебивает её начисто: та же проба даёт +0.6°
-- вместо +24°. А ещё запись в Transform не реплицируется, и позу видел бы
-- только сам владелец.
--
-- IKControl выигрывает у анимации и реплицируется, потому что его строит
-- сервер. Замер по осям КОРНЯ (он в наклоне не участвует, и только по нему
-- видно разницу между «выпрямился» и «отклонился»):
--   без правки        голова вперёд +1.03   (сгорблен над инструментом)
--   цель назад 1.2    голова назад  −1.02
--   цель назад 2.4    голова назад  −2.13
-- Мерить в осях нижнего торса бесполезно: он поворачивается вместе с позой,
-- и любой наклон читается нулём. На этом я потерял два захода.
local LEAN_UP = 2.3
local LEAN_WEIGHT = 0.9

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
	for _, name in ipairs({ "GripR", "GripL", "Lean" }) do
		local ik = hum and hum:FindFirstChild("Pose" .. name)
		if ik then ik:Destroy() end
	end
	local torso = torsoOf(character)
	for _, name in ipairs({ "GripR", "GripL" }) do
		local at = torso and torso:FindFirstChild("Pose" .. name)
		if at then at:Destroy() end
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	local back = hrp and hrp:FindFirstChild("PoseLean")
	if back then back:Destroy() end
	character:SetAttribute("PoseGrip", nil)
end

-- Построить хват. Идемпотентно: второй вызов подряд ничего не пересоздаёт,
-- иначе смена предмета в руках моргала бы позой каждый раз.
local function build(character: Model, grip: string): boolean
	local spec = GRIPS[grip] or GRIPS.hold
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	local torso = torsoOf(character)
	local rig = rigOf(character)
	if not hum or not torso or not rig then return false end
	-- Без Animator IKControl не считается вовсе: он живёт в той же системе,
	-- что и анимации, а не в физике.
	if not hum:FindFirstChildWhichIsA("Animator") then return false end

	-- Хват уже стоит и тот же самый — не пересобираем: иначе смена предмета
	-- в руках моргала бы позой на каждом кадре ensure.
	if hum:FindFirstChild("PoseGripR") and character:GetAttribute("PoseGrip") == grip then
		return true
	end
	-- Хват тот же инстанс, но другой пресет: двигаем цели, а не строим заново.
	if hum:FindFirstChild("PoseGripR") then
		for i, name in ipairs({ "GripR", "GripL" }) do
			local at = torso:FindFirstChild("Pose" .. name)
			local ik = hum:FindFirstChild("Pose" .. name)
			if at then at.Position = Vector3.new((i == 1 and 1 or -1) * spec.x, spec.y, spec.z) end
			if ik then (ik :: any).SmoothTime = spec.smooth end
		end
		local hrp = character:FindFirstChild("HumanoidRootPart")
		local back = hrp and hrp:FindFirstChild("PoseLean")
		local backIk = hum:FindFirstChild("PoseLean")
		if spec.lean > 0 and back and backIk then
			back.Position = Vector3.new(0, LEAN_UP, spec.lean)
			;(backIk :: any).Enabled = true
		elseif backIk then
			(backIk :: any).Enabled = false
		end
		character:SetAttribute("PoseGrip", grip)
		return true
	end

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
		at.Position = Vector3.new(side * spec.x, spec.y, spec.z)
		at.Parent = torso

		local ik = Instance.new("IKControl")
		ik.Name = "Pose" .. name
		ik.Type = Enum.IKControlType.Position
		ik.ChainRoot = root
		ik.EndEffector = limb
		ik.Target = at
		ik.SmoothTime = spec.smooth
		ik.Weight = 1
		ik.Parent = hum
	end

	-- Цель наклона висит на КОРНЕ, а не на торсе: торс сам поворачивается
	-- вместе с позой, и цель на нём убегала бы от решателя.
	local hrp = character:FindFirstChild("HumanoidRootPart")
	local lowerTorso = character:FindFirstChild("LowerTorso") or character:FindFirstChild("Torso")
	local head = character:FindFirstChild("Head")
	if hrp and lowerTorso and head then
		local back = Instance.new("Attachment")
		back.Name = "PoseLean"
		back.Position = Vector3.new(0, LEAN_UP, math.max(0.01, spec.lean))
		back.Parent = hrp

		local lean = Instance.new("IKControl")
		lean.Name = "PoseLean"
		lean.Type = Enum.IKControlType.Position
		lean.ChainRoot = lowerTorso
		lean.EndEffector = head
		lean.Target = back
		lean.SmoothTime = 0.18
		lean.Weight = LEAN_WEIGHT
		lean.Enabled = spec.lean > 0
		lean.Parent = hum
	end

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
	return tool:GetAttribute("Kind") == "plant" and "heavy" or "hold"
end

local function refresh(character: Model)
	if not character.Parent then return end
	local grip = wants(character)
	if grip then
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
