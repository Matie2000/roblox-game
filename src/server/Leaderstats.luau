--!nonstrict
-- СПИСОК ИГРОКОВ (Tab / кнопка меню Roblox): у каждого — доход сада
-- в секунду и очки скорости. Владелец (сентябрь 2026): «на Tab видишь
-- игроков на сервере — добавить, чтобы показывало, сколько у них доход
-- и сколько скорость на данный момент».
--
-- Штатный список рисует папку `leaderstats` в игроке: любые Value-объекты
-- в ней становятся столбцами, заголовок — имя объекта. Строки, а не
-- числа: столбец узкий, и «150.5B» читается, а «150552345678» — нет.
-- Обновление раз в три секунды всем разом: это косметика, а не источник
-- правды (тот — Profile), и гонять её каждый такт незачем.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Profile = require(script.Parent.Profile)
local Garden = require(script.Parent.Garden)

local Leaderstats = {}

local EVERY = 3

local function ensure(player: Player)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		local income = Instance.new("StringValue")
		income.Name = "Money/s"
		income.Value = "0"
		income.Parent = folder
		local speed = Instance.new("StringValue")
		speed.Name = "Speed"
		speed.Value = "0"
		speed.Parent = folder
		folder.Parent = player
	end
	return folder
end

local function refresh(player: Player)
	local data = Profile.get(player)
	if not data then return end
	local folder = ensure(player)
	local income = folder:FindFirstChild("Money/s")
	local speed = folder:FindFirstChild("Speed")
	if income then income.Value = Seeds.rate(Garden.income(data)) end
	if speed then speed.Value = Seeds.count(data.speedPoints or 0) end
end

function Leaderstats.start()
	Players.PlayerAdded:Connect(ensure)
	for _, player in ipairs(Players:GetPlayers()) do ensure(player) end
	task.spawn(function()
		while true do
			task.wait(EVERY)
			for _, player in ipairs(Players:GetPlayers()) do
				local ok, err = pcall(refresh, player)
				if not ok then warn("[Leaderstats] " .. tostring(err)) end
			end
		end
	end)
end

return Leaderstats
