--!nonstrict
-- Звук копания: петля, пока держишь подсказку на норе.
--
-- Пять секунд удержания у колоссальной лунки — самый долгий непрерывный
-- жест в игре, и он шёл в полной тишине.
--
-- Петля висит на детали норы, а не плоским звуком у себя: соседи должны
-- слышать, что рядом кто-то копает. Заводит и глушит её КЛИЕНТ копающего —
-- на сервере это была бы петля на каждой из 62 нор карты.
--
-- ProximityPromptService отдаёт начало и конец удержания сам, считать
-- ничего не надо. Гасить обязательно в обеих ветках: и на отпускании,
-- и на срабатывании — иначе после успешного выкапывания петля остаётся
-- крутиться на детали, которой через полсекунды уже не будет.

local ProximityPromptService = game:GetService("ProximityPromptService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Shared.Audio)

local Dig = {}

local loop: Sound? = nil

local function stop()
	if loop then
		loop:Stop()
		loop:Destroy()
		loop = nil
	end
end

function Dig.start()
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
		-- Только норы: у сбора урожая и у лавок своего удержания нет,
		-- но подсказки в игре появятся ещё, и глушить их звуком лопаты
		-- было бы враньём.
		if prompt.Name ~= "Dig" then return end
		stop()
		local host = prompt.Parent
		loop = Audio.loop("dig_loop", host and host:IsA("BasePart") and host or nil)
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(stop)
	ProximityPromptService.PromptTriggered:Connect(stop)

	-- Над ЧУЖОЙ грядкой подсказка сбора читается «Steal». Текст подсказки
	-- реплицируется всем одинаковый, а правка свойства на клиенте остаётся
	-- у клиента — ровно то, что нужно: хозяин видит Harvest, вор — Steal.
	-- Своя ли грядка — по атрибуту Owner на папке огорода, в которой лежит
	-- маркер растения.
	ProximityPromptService.PromptShown:Connect(function(prompt)
		-- Чужой велосипед: подсказка «Ride» не для меня — прячется у себя
		-- (правка Enabled на клиенте остаётся клиенту). Сервер и так
		-- отвечает чужому тостом, но и видеть её ему незачем.
		if prompt.Name == "Ride" then
			prompt.Enabled = prompt:GetAttribute("Owner") == Players.LocalPlayer.UserId
			return
		end
		if prompt.Name ~= "Harvest" then return end
		local plot = prompt:FindFirstAncestor("Plots") and prompt.Parent
		while plot and plot.Parent and plot.Parent.Name ~= "Plots" do plot = plot.Parent end
		local owner = plot and plot:GetAttribute("Owner")
		local mine = owner == Players.LocalPlayer.UserId
		prompt.ActionText = mine and "Harvest" or "Steal"
	end)
end

return Dig
