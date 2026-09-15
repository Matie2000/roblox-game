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
local FX = require(ReplicatedStorage.Shared.FX)
local Profile = require(script.Parent.Profile)

local Trails = {}

-- Сам трейл собирает FX.trail: лента между аттачментами за спиной плюс
-- частицы по лестнице трейлов (пыль → искры → иней → огонь → бездна).
-- Здесь только «кому и когда». Аттачменты садятся на торс — на корне
-- они ломают гуманоиду определение пола (записано кровью).
local function torsoOf(character: Model?): BasePart?
	if not character then return nil end
	return (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
end

function Trails.clear(character: Model?)
	local torso = torsoOf(character)
	if not torso then return end
	FX.clearTrail(torso)
end

function Trails.give(player: Player)
	local data = Profile.get(player)
	local character = player.Character
	local torso = torsoOf(character)
	if not data or not torso then return end

	Trails.clear(character)
	local spec = ShopList.trail(data.trail)
	if not spec then return end
	FX.trail(torso, spec)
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
