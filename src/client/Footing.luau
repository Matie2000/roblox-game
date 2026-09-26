--!strict
-- Устойчивость на скорости: персонаж не падает, врезавшись во что-то.
--
-- У гуманоида Roblox есть два состояния, в которые его роняет сам движок:
-- FallingDown (споткнулся о препятствие, лежит ~3 секунды) и Ragdoll
-- (тряпичная кукла после сильного толчка). На базовых шестнадцати они
-- почти не срабатывают, а на 70–200 студах в секунду любая стойка
-- огорода, ступенька крыльца или чужое плечо валит бегуна на землю
-- (владелец, 16 сентября 2026: «когда на скорости врезаюсь — падаю,
-- можно пофиксить?»). Оба состояния выключаются у СВОЕГО персонажа:
-- гуманоида симулирует клиент-владелец, и SetStateEnabled действует
-- только там, где он симулируется. Ничего в игре на эти состояния
-- не опирается: толчок гира — прыжок и скорость, смерть от лазеров —
-- Health = 0, оплетение — WalkSpeed 0.
--
-- Заодно выключено Climbing: в пробе на скорости 73 удар о стойку огорода
-- давал не падение, а «лазанье» — стойка с цоколем и двумя обручами читается
-- движку лестницей, как и ряды твёрдых кирпичей на стенах коридора (щель
-- 0.6–0.7). Лестниц в игре нет ни одной: крыльцо — ступени, мост — заезды,
-- седло — прыжок; а карабкаться по кладке через стену коридора никто
-- не должен.
local Players = game:GetService("Players")

local Footing = {}

local player = Players.LocalPlayer

local function steady(character: Model)
	local hum = character:WaitForChild("Humanoid", 10)
	if not hum or not hum:IsA("Humanoid") then return end
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	-- на всякий случай: если движок всё же уронил (состояние сменилось
	-- до нашего вызова), поднимаем сразу
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.FallingDown or new == Enum.HumanoidStateType.Ragdoll then
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

function Footing.start()
	if player.Character then task.spawn(steady, player.Character) end
	player.CharacterAdded:Connect(function(character)
		task.spawn(steady, character)
	end)
end

return Footing
