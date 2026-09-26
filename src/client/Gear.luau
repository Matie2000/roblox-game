--!nonstrict
-- Клиентская сторона гира. Четыре обязанности, все мелкие:
--   * нажатие на вещь → одно слово серверу (GearUse). Прицела нет: сервер
--     сам берёт ближайшего в конусе перед персонажем;
--   * откат на самой иконке слота: имя Tool-а дописывается секундами.
--     Штатный хотбар рисует только Tool.Name, и это единственное место,
--     куда можно вписать цифру без своего интерфейса поверх него;
--   * толчок от удара и крюка: персонажем владеет клиент, поэтому
--     скорость ему ставим здесь, по сообщению сервера;
--   * невидимость: атрибут CloakUntil на персонаже, а прячет его КАЖДЫЙ
--     клиент у себя через LocalTransparencyModifier. Сам плащеносец видит
--     себя полупрозрачным — иначе последние секунды забега шли бы вслепую.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.Net)
local ShopList = require(ReplicatedStorage.Shared.Shops)
local BatPose = require(ReplicatedStorage.Shared.BatPose)
local FX = require(ReplicatedStorage.Shared.FX)

local Gear = {}

local player = Players.LocalPlayer
local SELF_GHOST = 0.6      -- насколько прозрачен сам себе невидимка

local function now(): number
	return workspace:GetServerTimeNow()
end

----------------------------------------------------------------
-- Нажатие
----------------------------------------------------------------
local busy = false
local wired: { [Tool]: boolean } = {}

local function wire(tool: Tool)
	if wired[tool] then return end
	local id = tool:GetAttribute("Gear")
	if not id then return end
	wired[tool] = true
	tool.Activated:Connect(function()
		if busy then return end
		busy = true
		-- Бита: замах у себя сразу, не дожидаясь сервера, — так удар
		-- отзывается в ту же долю секунды; атрибут Swing, который придёт
		-- следом, для своего персонажа пропускается (см. swingOf).
		if id == "bat" and player.Character then
			local ready = (tool:GetAttribute("ReadyAt") or 0) <= now()
			if ready then Gear.swing(player.Character, true) end
		end
		task.spawn(function()
			-- Куда смотрит КАМЕРА (16 сентября 2026, ночь; владелец: «ренж
			-- каждого оружия не от камеры, а от игрока, и чтобы отдалённая
			-- камера не играла роли»): дальность сервер и так меряет от
			-- персонажа, а вот конус раньше брал взгляд ПЕРСОНАЖА — тот
			-- смотрит, куда бежит, не куда камера. Теперь конус — по камере;
			-- расстояние камеры до персонажа не значит ничего.
			local cam = workspace.CurrentCamera
			local look = cam and cam.CFrame.LookVector or nil
			pcall(function() Net.fn("GearUse"):InvokeServer(id, look) end)
			task.wait(0.15)
			busy = false
		end)
	end)
	tool.Destroying:Connect(function() wired[tool] = nil end)
end

-- Подпись слота: имя, откат секундами, у ловушек — сколько осталось.
local function label(tool: Tool)
	local id = tool:GetAttribute("Gear")
	if not id then return end
	local spec = ShopList.gearSpec(id)
	local name = id == "bat" and ("Bat +%d"):format(tool:GetAttribute("Level") or 0) or (spec and spec.name or id)
	if id == "bat" and (tool:GetAttribute("Level") or 0) == 0 then name = "Bat" end
	local left = (tool:GetAttribute("ReadyAt") or 0) - now()
	if id == "trap" then
		name = ("%s x%d"):format(name, tool:GetAttribute("Charges") or 0)
	elseif left > 0 then
		name = ("%s  %ds"):format(name, math.ceil(left))
	end
	if tool.Name ~= name then tool.Name = name end
end

local function sweep()
	local bag = player:FindFirstChildOfClass("Backpack")
	local ch = player.Character
	for _, holder in ipairs({ bag, ch }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("Gear") then
					wire(t)
					label(t)
				end
			end
		end
	end
end

----------------------------------------------------------------
-- Замах битой
----------------------------------------------------------------
-- Каждый клиент крутит замах у себя: аттачмент BatGrip на торсе (цель
-- правой кисти, поставил сервер) едет по кадрам BatPose, а левая кисть
-- держится за ручку сама — её цель на ручке. CFrame аттачмента с клиента
-- не реплицируется, поэтому сервер всё время видит покой, а замах
-- рисует тот, кто смотрит. Свой персонаж: замах стартует по нажатию,
-- а пришедший следом атрибут Swing пропускается, если с нажатия прошло
-- меньше половины секунды.
local swinging: { [Model]: number } = {}   -- персонаж → когда начали

function Gear.swing(character: Model, mine: boolean?)
	local torso = character:FindFirstChild("UpperTorso")
	local at = torso and torso:FindFirstChild("BatGrip")
	local tool = character:FindFirstChildOfClass("Tool")
	local hand = character:FindFirstChild("RightHand")
	local gripAtt = hand and hand:FindFirstChild("RightGripAttachment")
	if not (at and tool and gripAtt and tool:GetAttribute("Gear") == "bat") then return end
	local t0 = os.clock()
	if mine == nil and swinging[character] and t0 - swinging[character] < 0.5 then return end
	swinging[character] = t0
	local grip = tool.Grip
	-- слэш по стволу горит, пока бита летит (кадры 0.18…0.48 в BatPose)
	task.delay(0.1, function() FX.slash(tool, 0.45) end)
	task.spawn(function()
		while true do
			local t = os.clock() - t0
			if swinging[character] ~= t0 or not at.Parent then return end
			if t >= BatPose.DURATION then break end
			at.CFrame = BatPose.handTarget(BatPose.at(t), grip, gripAtt)
			RunService.RenderStepped:Wait()
		end
		if at.Parent then
			at.CFrame = BatPose.handTarget(BatPose.handleFrame(BatPose.REST), grip, gripAtt)
		end
		if swinging[character] == t0 then swinging[character] = nil end
	end)
end

local watched: { [Model]: boolean } = {}

local function watchSwings(other: Player)
	local function hook(character: Model)
		if watched[character] then return end
		watched[character] = true
		character:GetAttributeChangedSignal("Swing"):Connect(function()
			if character:GetAttribute("Swing") then Gear.swing(character, nil) end
		end)
		character.Destroying:Connect(function()
			watched[character] = nil
			swinging[character] = nil
		end)
	end
	if other.Character then hook(other.Character) end
	other.CharacterAdded:Connect(hook)
end

----------------------------------------------------------------
-- Толчок
----------------------------------------------------------------
local function knock(vel: Vector3)
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildWhichIsA("Humanoid")
	if not hrp or not hum or typeof(vel) ~= "Vector3" then return end
	-- Сначала оторвать от пола: стоя, гуманоид гасит горизонтальную
	-- скорость трением за кадр, и толчок читался бы дрожью на месте.
	hum:ChangeState(Enum.HumanoidStateType.Jumping)
	hrp.AssemblyLinearVelocity = vel
end

----------------------------------------------------------------
-- Заморозка: мир обесцвечивается на срок стана
----------------------------------------------------------------
local frozenFx: ColorCorrectionEffect? = nil

local function frozen(seconds: number)
	if not frozenFx then
		frozenFx = Instance.new("ColorCorrectionEffect")
		frozenFx.Name = "TimeStop"
		frozenFx.Saturation = 0
		frozenFx.Parent = Lighting
	end
	local fx = frozenFx :: ColorCorrectionEffect
	fx.Saturation = -0.9
	fx.TintColor = Color3.fromRGB(200, 215, 255)
	TweenService:Create(fx, TweenInfo.new(math.max(0.2, (tonumber(seconds) or 2) - 0.2), Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Saturation = 0, TintColor = Color3.new(1, 1, 1) }):Play()
end

----------------------------------------------------------------
-- Невидимость
----------------------------------------------------------------
-- Что именно спрятано у ЭТОГО клиента, по персонажам: возвращается ровно
-- то, что трогали, — в том числе вещь, которая за время плаща успела
-- уехать из руки обратно в рюкзак и в GetDescendants персонажа уже
-- не попадает.
local hidden: { [Model]: { [Instance]: boolean } } = {}

local function ghost(inst: Instance, alpha: number)
	if inst:IsA("BasePart") then
		-- Корень и так невидим; трогать его модификатор незачем.
		if inst.Name ~= "HumanoidRootPart" then inst.LocalTransparencyModifier = alpha end
	elseif inst:IsA("Decal") then
		inst.LocalTransparencyModifier = alpha
	elseif inst:IsA("Trail") or inst:IsA("ParticleEmitter") then
		inst.Enabled = alpha < 0.99
	end
end

local function setGhost(character: Model, alpha: number)
	local set = hidden[character]
	if not set then
		set = {}
		hidden[character] = set
	end
	for _, d in ipairs(character:GetDescendants()) do
		ghost(d, alpha)
		set[d] = true
	end
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	if hum then
		-- Имя над головой выдаёт невидимку с любого расстояния.
		hum.NameDisplayDistance = alpha >= 0.99 and 0 or 100
	end
end

local function unghost(character: Model)
	local set = hidden[character]
	if not set then return end
	for inst in pairs(set) do
		ghost(inst, 0)
	end
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	if hum then hum.NameDisplayDistance = 100 end
	hidden[character] = nil
end

local function cloakStep()
	local t = now()
	for _, other in ipairs(Players:GetPlayers()) do
		local ch = other.Character
		if ch and ch.Parent then
			local cloaked = (ch:GetAttribute("CloakUntil") or 0) > t
			if cloaked then
				-- Каждый кадр, а не один раз: пока плащ работает, у персонажа
				-- появляются новые детали — гир в руке, ноша, — и им тоже
				-- положено исчезнуть.
				setGhost(ch, other == player and SELF_GHOST or 1)
			elseif hidden[ch] then
				unghost(ch)
			end
		end
	end
	for ch in pairs(hidden) do
		if not ch.Parent then hidden[ch] = nil end
	end
end

function Gear.cloaked(character: Model?): boolean
	return character ~= nil and (character:GetAttribute("CloakUntil") or 0) > now()
end

----------------------------------------------------------------
function Gear.start()
	Net.event("Knock").OnClientEvent:Connect(knock)
	Net.event("Frozen").OnClientEvent:Connect(frozen)
	for _, other in ipairs(Players:GetPlayers()) do watchSwings(other) end
	Players.PlayerAdded:Connect(watchSwings)

	task.spawn(function()
		while true do
			pcall(sweep)
			task.wait(0.25)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(cloakStep)
		if not ok then warn("[Gear] " .. tostring(err)) end
	end)
end

return Gear
