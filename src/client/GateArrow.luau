--!strict
-- СТРЕЛКА НАД КНОПКОЙ ЗАМКА (27 сентября 2026; владелец: «некоторые игроки
-- не понимают, что надо закрывать ворота — над кнопкой, когда ворота
-- открыты, пусть прыгает и крутится красная стрелочка размером с кнопку»).
--
-- Только у себя на клиенте и только над СВОИМ огородом: огород ищется по
-- атрибуту Owner, открыт ли он — по LockOn (ставит Defense). Стрелка —
-- заякоренные детали без коллизии и запросов, в workspace клиента; белая
-- обводка Highlight видна и сквозь стекло огорода, чтобы кнопку находили
-- с аллеи. Прыжок и вращение — один PivotTo в кадр.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local GateArrow = {}

local player = Players.LocalPlayer
local RED = Color3.fromRGB(236, 44, 52)
local RED_DARK = Color3.fromRGB(170, 20, 30)
local SIZE = 2 -- множитель: стрелка ~18 в ширину и ~22 в высоту (владелец: «в два раза больше»)

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, class: string?): BasePart
	local p = Instance.new((class or "Part") :: any) :: BasePart
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Стрелка остриём вниз: древко и наконечник из двух клиньев (высокая грань
-- клина на +Z, скат к −Z — два клина спиной к спине дают треугольник).
-- Рама модели: начало — кончик острия.
local function build(): Model
	local m = Instance.new("Model")
	m.Name = "GateArrow"
	local s = SIZE
	local headH, headW, depth = 4.6 * s, 9 * s, 2.2 * s
	local shaftH, shaftW = 6.4 * s, 3.6 * s
	-- наконечник: два клина, каждый — половина треугольника
	for _, side in ipairs({ -1, 1 }) do
		local w = part(m, "Head", Vector3.new(depth, headH, headW / 2), CFrame.new(0, headH / 2, side * headW / 4)
			* CFrame.Angles(0, side > 0 and 0 or math.pi, 0) * CFrame.Angles(math.pi, 0, 0), RED, "WedgePart")
		w.Color = RED
	end
	local shaft = part(m, "Shaft", Vector3.new(depth * 0.92, shaftH, shaftW), CFrame.new(0, headH + shaftH / 2 - 0.2, 0), RED)
	-- тёмная полоса по древку, чтобы стрелка не была плоским пятном
	part(m, "Stripe", Vector3.new(depth + 0.1, shaftH * 0.8, shaftW * 0.3), shaft.CFrame, RED_DARK)
	local hl = Instance.new("Highlight")
	hl.FillTransparency = 1
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = m
	-- пивот — кончик острия (без PrimaryPart: с ним пивот уезжал на середину
	-- древка, и наконечник проваливался под кнопку)
	local _ = shaft
	m.WorldPivot = CFrame.new()
	return m
end

local function myPlot(): Instance?
	local map = workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	for _, p in ipairs(plots and plots:GetChildren() or {}) do
		if p:GetAttribute("Owner") == player.UserId then
			return p
		end
	end
	return nil
end

-- для превью в Edit: та же модель, что в игре
GateArrow._build = build

function GateArrow.start()
	local arrow: Model? = nil
	local pulseModel: Model? = nil
	local anchor: Vector3? = nil
	local nextLook = 0
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now >= nextLook then
			nextLook = now + 0.5
			anchor = nil
			local plot = myPlot()
			local lock = plot and plot:FindFirstChild("Lock")
			local pad = lock and lock:FindFirstChild("Pad")
			if plot and pad and pad:IsA("BasePart") and plot:GetAttribute("LockOn") ~= true then
				-- кнопка — лежачий цилиндр: толщина — самая малая сторона
				local th = math.min(pad.Size.X, pad.Size.Y, pad.Size.Z)
				anchor = pad.Position + Vector3.new(0, th / 2, 0)
			end
		end
		if not anchor then
			if arrow then
				arrow:Destroy()
				arrow = nil
			end
			if pulseModel then
				pulseModel:Destroy()
				pulseModel = nil
			end
			return
		end
		if not arrow then
			arrow = build()
			arrow.Parent = workspace
			-- расходящийся круг под кнопкой — отдельной деталью вне модели,
			-- иначе белая обводка Highlight легла бы и на него
			local holder = Instance.new("Model")
			holder.Name = "GateArrowPulse"
			holder.Parent = workspace
			local pulse = part(holder, "GateArrowPulse", Vector3.new(0.12, 8, 8), CFrame.new(), RED)
			pulse.Shape = Enum.PartType.Cylinder
			pulse.Material = Enum.Material.Neon
			pulseModel = holder
		end
		-- прыжок: быстрый подскок и мягкое падение (abs синуса), вращение
		-- вокруг вертикали
		local t = os.clock()
		local hop = math.abs(math.sin(t * 3.2)) * 3.2 * SIZE
		local cf = CFrame.new(anchor + Vector3.new(0, 3 * SIZE + hop, 0)) * CFrame.Angles(0, t * 2.2, 0)
		;(arrow :: Model):PivotTo(cf)
		-- круг на полу: красное кольцо расходится от кнопки и тает, раз
		-- в 1.1 с — зовёт встать именно сюда
		local ring = pulseModel and pulseModel:FindFirstChild("GateArrowPulse") :: BasePart?
		if ring then
			local k = (t % 1.1) / 1.1
			local d = 8 + 18 * k
			ring.Size = Vector3.new(0.12, d, d)
			ring.CFrame = CFrame.new((anchor :: Vector3) + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
			ring.Transparency = 0.25 + 0.75 * k
		end
	end)
end

return GateArrow
