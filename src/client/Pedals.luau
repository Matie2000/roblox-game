--!nonstrict
-- Крутящиеся педали на велосипедах. Живёт на клиенте намеренно.
--
-- Серверная анимация означала бы запись CFrame каждый кадр на каждый
-- велосипед и репликацию этого всем: шесть велосипедов по кадру — это
-- триста шестьдесят посылок в секунду ради вращающейся железки. Клиент
-- крутит у себя, и каждый видит одно и то же, потому что состояние
-- одинаковое: сидит кто-то на сиденье или нет.
--
-- Крутится модель `Drive` целиком, одним `PivotTo` вокруг оси каретки.
-- Ось лежит вдоль локальной X велосипеда, поэтому поворот идёт по X.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Audio = require(ReplicatedStorage.Shared.Audio)
local FX = require(ReplicatedStorage.Shared.FX)

local Pedals = {}

-- Оборотов в секунду. Больше двух читается миганием, меньше половины —
-- будто велосипед сломан. Владелец (сентябрь 2026): «ноги на велике
-- чуть быстрее» — 1.15 → 1.55.
local RPS = 1.55

-- model -> { axle, home, angle }
local live: { [Model]: any } = {}

local function yard(): Instance?
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Bikes")
end

local function track(bike: Model)
	if live[bike] then return end
	local drive = bike:FindFirstChild("Drive")
	local axle = drive and drive.PrimaryPart
	if not drive or not axle then return end
	-- Исходное положение оси запоминаем один раз: от него отсчитываются
	-- все повороты. Считать его каждый кадр от текущего значит копить
	-- ошибку округления, и за минуту привод уезжает из рамы.
	live[bike] = { drive = drive, home = axle.CFrame, angle = 0 }
end

-- ЧУЖОЙ ВЕЛОСИПЕД НЕ ВИДЕН И НЕ САДИТСЯ (владелец, 15 сентября 2026:
-- «как в других играх: видишь только свой велик; чужой появляется, только
-- когда на нём кто-то сидит, а сесть на чужой нельзя вообще»). У каждого
-- клиента свой вид: чужой пустой велосипед — все детали
-- LocalTransparencyModifier 1, табличка выключена, сиденье Disabled
-- и без коллизии (правки локальные, серверу не уезжают); кто-то сел —
-- велосипед проявляется. Сервер поверх этого по-прежнему ссаживает
-- чужака с сиденья (Bikes.give), но до сиденья теперь и не дойти.
local function reveal(bike: Model, slot, on: boolean)
	if slot.shown == on then return end
	slot.shown = on
	for _, d in ipairs(bike:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = on and 0 or 1
		elseif d:IsA("BillboardGui") then
			d.Enabled = on
		end
	end
	-- эффекты покоя (жало, буря, золотая пыль) — вместе с деталями
	FX.setIdle(bike, on)
	local seat = bike.PrimaryPart
	if seat and seat:IsA("Seat") then
		seat.Disabled = not slot.mine
		seat.CanCollide = slot.mine
	end
end

local function step(dt: number)
	local f = yard()
	if not f then return end
	for _, bike in ipairs(f:GetChildren()) do
		if bike:IsA("Model") then track(bike :: Model) end
	end
	local me = Players.LocalPlayer
	for bike, slot in pairs(live) do
		if not bike.Parent then
			if slot.sound then slot.sound:Destroy() end
			live[bike] = nil
		else
			local seat = bike.PrimaryPart
			local busy = seat and seat:IsA("Seat") and seat.Occupant ~= nil
			if slot.mine == nil then slot.mine = (bike.Name == "Bike_" .. tostring(me.UserId)) end
			reveal(bike, slot, slot.mine or busy)
			if busy then
				slot.angle = (slot.angle + dt * RPS * math.pi * 2) % (math.pi * 2)
				slot.drive:PivotTo(slot.home * CFrame.Angles(slot.angle, 0, 0))
				-- Петля висит на самом велосипеде: соседи слышат, что рядом
				-- кто-то крутит. Заводится и глушится в ТЕХ ЖЕ двух ветках,
				-- где вертится привод, — забытая петля крутится вечно.
				if not slot.sound then
					slot.sound = Audio.loop("pedal", seat)
					-- аура велосипеда (FX.bikeAura) горит, пока кто-то сидит
					FX.setAura(seat, true)
				end
			elseif slot.angle ~= 0 or slot.sound then
				-- Слез — привод возвращается в исходное положение, а не
				-- застывает педалью в небо.
				slot.angle = 0
				slot.drive:PivotTo(slot.home)
				if slot.sound then slot.sound:Stop(); slot.sound:Destroy(); slot.sound = nil end
				if seat then FX.setAura(seat, false) end
			end
		end
	end
end

function Pedals.start()
	RunService.RenderStepped:Connect(function(dt)
		local ok, err = pcall(step, dt)
		if not ok then warn("[Pedals] " .. tostring(err)) end
	end)
end

return Pedals
