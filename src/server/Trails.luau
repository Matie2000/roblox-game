--!nonstrict
-- След за спиной. Покупается в лавке на площади и делает ровно одно: умножает
-- то, что капает на велосипеде. Сам по себе он не даёт ни одного стада
-- в секунду — зато его видно за полкарты, и по ленте сразу понятно, кто
-- давно играет.
--
-- Строит сервер, а не клиент: трейл должны видеть все, а не только владелец.
-- Правило «сервер не трогает физику персонажа» этим не нарушается: Attachment
-- и Trail не имеют ни массы, ни коллизий и в физическую сборку не входят.
-- Запрещено другое — приваривать к персонажу ДЕТАЛИ и переписывать их CFrame.
--
-- Аттачменты садятся на торс, а не на HumanoidRootPart: к корневой детали
-- привязан контроллер гуманоида, и всё лишнее на ней ломает ему определение
-- пола. Правило записано кровью, и на аттачменты оно распространяется тоже —
-- дешевле не проверять.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopList = require(ReplicatedStorage.Shared.Shops)
local Profile = require(script.Parent.Profile)

local Trails = {}

local NAME = "SpeedTrail"
-- Разнос аттачментов по вертикали задаёт ширину ленты, смещение назад
-- отодвигает её от спины, чтобы она не резала торс пополам.
local TOP, BOTTOM = 1.5, -1.5
local BACK = 1.1

local function torsoOf(character: Model?): BasePart?
	if not character then return nil end
	return (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
end

function Trails.clear(character: Model?)
	local torso = torsoOf(character)
	if not torso then return end
	for _, n in ipairs({ NAME, "TrailTop", "TrailBottom" }) do
		local old = torso:FindFirstChild(n)
		if old then old:Destroy() end
	end
end

function Trails.give(player: Player)
	local data = Profile.get(player)
	local character = player.Character
	local torso = torsoOf(character)
	if not data or not torso then return end

	Trails.clear(character)
	local spec = ShopList.trail(data.trail)
	if not spec then return end

	-- Персонаж смотрит по +Z своего торса, значит лента должна начинаться
	-- за спиной — по минус Z. Знак проверен живьём: при плюсе лента растёт
	-- из груди и обгоняет бегущего.
	local top = Instance.new("Attachment")
	top.Name = "TrailTop"
	top.Position = Vector3.new(0, TOP, -BACK)
	top.Parent = torso

	local bottom = Instance.new("Attachment")
	bottom.Name = "TrailBottom"
	bottom.Position = Vector3.new(0, BOTTOM, -BACK)
	bottom.Parent = torso

	local trail = Instance.new("Trail")
	trail.Name = NAME
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, spec.color),
		ColorSequenceKeypoint.new(1, spec.color:Lerp(Color3.new(1, 1, 1), 0.55)),
	})
	-- Хвост тает к концу, иначе лента читается плоской лапшой, приклеенной
	-- к спине, а не следом.
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.6, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.25),
	})
	trail.Lifetime = 0.7 + spec.id * 0.12
	trail.LightEmission = 0.6
	trail.LightInfluence = 0
	trail.FaceCamera = true
	-- Пока стоишь на месте, ленты быть не должно: без порога она сминается
	-- в мятый комок у ног.
	trail.MinLength = 0.6
	trail.Parent = torso
end

function Trails.start()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function()
			-- Персонаж собирается по частям: торса может ещё не быть.
			task.wait(0.6)
			Trails.give(player)
		end)
		task.spawn(function()
			Profile.wait(player, 12)
			task.wait(0.6)
			Trails.give(player)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
end

return Trails
