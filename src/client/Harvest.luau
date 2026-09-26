--!nonstrict
-- Деньги, вылетающие над созревшим растением раз в секунду.
--
-- Рисует КЛИЕНТ. Серверный вариант при шести игроках с полными садами — это
-- почти две сотни созданий и уничтожений BillboardGui в секунду, и каждое
-- реплицируется всем; твин по StudsOffsetWorldSpace на сервере вдобавок едет
-- рывками, по частоте репликации, а не по кадрам.
--
-- Сервер публикует на маркере растения ровно два атрибута — Owner и Income, —
-- и больше про всплывашки не знает.
--
-- Экран не должен превращаться в метель: на карте до сорока восьми растений,
-- и если каждое раз в секунду выбрасывает число, читать нельзя ничего.
-- Поэтому три фильтра — свои, близкие, впереди — и общий пул на дюжину
-- табличек. Фаза у каждого растения своя, чтобы числа не вылетали залпом.
--
-- Вместе с числом вылетает ЗВОН-БЛЕСК (18 сентября 2026): две золотые
-- четырёхлучевые звёздочки над макушкой, сжимающиеся Squash-ом. Эмиттер
-- один на маркер, живёт у этого клиента, Emit(2) — дешевле билборда,
-- на LOW DETAIL не рисуется.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Seeds = require(ReplicatedStorage.Shared.Seeds)
local FX = require(ReplicatedStorage.Shared.FX)
local Options = require(script.Parent.Options)

local Harvest = {}

local RANGE = 110          -- дальше числа сливаются в кашу
local AHEAD = -0.15        -- косинус: показываем то, что хотя бы сбоку
local EVERY = 1            -- раз в секунду, как на референсе
local POOL = 12            -- больше дюжины разом на экране не читается
local RISE, LIFE = 4.2, 0.85
local MONEY = Color3.fromRGB(96, 232, 116)
local INK = Color3.fromRGB(8, 12, 18)

local bin = Instance.new("Folder")
bin.Name = "HarvestPops"

local free: { BillboardGui } = {}
local busy = 0

local function make(): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Pop"
	gui.Size = UDim2.fromOffset(150, 34)
	-- AlwaysOnTop НЕ ставим: с ним билборд в этом месте не рисуется вовсе.
	gui.AlwaysOnTop = false
	gui.MaxDistance = RANGE + 20
	gui.Enabled = false
	gui.Parent = bin
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Text"
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextScaled = true
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextColor3 = MONEY
	lbl.Parent = gui
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize, cap.MinTextSize = 22, 9
	cap.Parent = lbl
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = INK
	stroke.Parent = lbl
	return gui
end

local function pop(adornee: BasePart, text: string)
	if busy >= POOL then return end
	local gui = table.remove(free) or make()
	busy += 1
	local lbl = gui:FindFirstChild("Text") :: TextLabel
	local stroke = lbl:FindFirstChildWhichIsA("UIStroke")
	lbl.Text = text
	lbl.TextTransparency = 0
	if stroke then stroke.Transparency = 0 end
	gui.Adornee = adornee
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
	gui.Enabled = true

	local info = TweenInfo.new(LIFE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffsetWorldSpace = Vector3.new(0, 2.2 + RISE, 0) }):Play()
	TweenService:Create(lbl, info, { TextTransparency = 1 }):Play()
	if stroke then TweenService:Create(stroke, info, { Transparency = 1 }):Play() end
	task.delay(LIFE + 0.05, function()
		gui.Enabled = false
		gui.Adornee = nil
		busy -= 1
		table.insert(free, gui)
	end)
end

-- marker -> когда над ним в последний раз вылетало число
local last: { [BasePart]: number } = {}

-- marker -> эмиттер блеска (свой у этого клиента, на аттачменте маркера)
local sparks: { [BasePart]: ParticleEmitter } = {}
local GOLD = Color3.fromRGB(255, 220, 90)

local function sparkle(marker: BasePart)
	local e = sparks[marker]
	if not e or not e.Parent then
		local a = marker:FindFirstChild("PopSpark") or FX.att(marker, "PopSpark", Vector3.new(0, 2.0, 0))
		e = FX.emitter(a, {
			Name = "Spark", Texture = FX.TEX.twinkle, Color = FX.cs(Color3.new(1, 1, 1), GOLD), Size = { 0, 0.5, 0.3, 1.3, 1, 0 },
			Transparency = { 0, 0.3, 0.6, 0, 1, 1 }, LightEmission = 1, Brightness = 1.5, Lifetime = { 0.45, 0.7 },
			Speed = { 1.5, 3 }, SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, 3, 0), Squash = { 0, -0.6, 0.5, 0.5, 1, -0.6 }, RotSpeed = { -90, 90 }, ZOffset = 0.5,
		})
		sparks[marker] = e
	end
	e:Emit(2)
end

local function plots(): { Instance }
	local map = workspace:FindFirstChild("Map")
	local f = map and map:FindFirstChild("Plots")
	return f and f:GetChildren() or {}
end

local function step()
	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera
	if not camera then return end
	local eye = camera.CFrame
	local now = os.clock()
	-- LOW DETAIL: дальность вылетающих денег вдвое короче. Совсем гасить
	-- их нельзя — это единственное, что показывает работу сада.
	local range = Options.detail() < 0.5 and RANGE * 0.5 or RANGE

	for _, plot in ipairs(plots()) do
		local growing = plot:FindFirstChild("Growing")
		for _, marker in ipairs(growing and growing:GetChildren() or {}) do
			if marker:IsA("BasePart") then
				local income = marker:GetAttribute("Income")
				-- Чужие сады не наши деньги: показывать их значит врать.
				local owner = marker:GetAttribute("Owner")
				if income and income > 0 and owner == player.UserId then
					local to = marker.Position - eye.Position
					local dist = to.Magnitude
					-- Не за спиной и не за горизонтом.
					if dist < range and eye.LookVector:Dot(to.Unit) > AHEAD then
						-- Своя фаза у каждого растения: без неё весь сад
						-- выстреливает в один кадр и читается вспышкой.
						local phase = (marker.Position.X * 7.3 + marker.Position.Z * 3.1) % EVERY
						local was = last[marker]
						if not was or now - was >= EVERY then
							last[marker] = now + phase * 0.001
							pop(marker, ("+$%s"):format(Seeds.rate(income)))
							if Options.detail() >= 0.5 then
								sparkle(marker)
							end
						end
					end
				end
			end
		end
	end

	for marker in pairs(last) do
		if not marker.Parent then last[marker] = nil end
	end
	for marker in pairs(sparks) do
		if not marker.Parent then
			sparks[marker] = nil
		end
	end
end

function Harvest.start()
	bin.Parent = workspace
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(step)
		if not ok then warn("[Harvest] " .. tostring(err)) end
	end)
end

return Harvest
