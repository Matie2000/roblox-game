--!strict
-- Движение декораций НАД локациями: стайка рыб кружит, чайки и фонари
-- покачиваются, медузы всплывают и опускаются, кольца кристаллов и глыб
-- вращаются. Сами декорации строит tools/build-overhead.lua и кладёт
-- в Map.Scenery.<n>_<тема>/overhead; что должно двигаться — отдельной
-- моделью с атрибутами Spin (рад/с вокруг СВОЕЙ вертикали: +Y детали
-- Axis, она же PrimaryPart — наклонённое кольцо крутится вокруг своей
-- нормали) и/или Bob (амплитуда в студах, период BOB_PERIOD).
--
-- Крутит КЛИЕНТ, у себя: сервер про это не знает и ничего не тикает —
-- двигать с сервера значило бы реплицировать по полсотни CFrame на модель
-- двадцать раз в секунду каждому. Цена — один PivotTo на модель в такт
-- (по замеру Sway: ~1.5–2.5 мкс на деталь, модели здесь по 15–60 деталей),
-- такт 20 Гц, и только для моделей в RANGE студах от камеры: гнёзд
-- по 2–4 на локацию, в радиус попадает одно-два, то есть 3–6 моделей —
-- заметно меньше миллисекунды в секунду. В lite (телефон) — только Spin
-- у одной ближайшей: качание не читается издали, а вращение кольца —
-- единственное, ради чего сюда смотрят.
--
-- База модели — её пивот при первом взятии в работу (PrimaryPart стоит
-- в месте, и никто, кроме нас, модель не двигает); дальше цель считается
-- ОТ БАЗЫ, а не от текущего положения, поэтому ни дрейфа, ни накопления
-- ошибки нет. Фаза Bob — от позиции: соседние медузы не качаются хором.
-- Вышедшая из радиуса модель остаётся, где была: издали это не видно,
-- а возвращать её в базу — лишний PivotTo.

local RunService = game:GetService("RunService")

local Overhead = {}

local RANGE = 300          -- дальше не двигаем
local TICK = 1 / 20        -- такт, с
local BOB_PERIOD = 6       -- период качания, с (тот же в строителе)
local RESCAN = 5           -- как часто подхватывать новые/снесённые модели, с
local WARN_EVERY = 10      -- не чаще одного предупреждения об ошибке такта, с

type Entry = { model: Model, base: CFrame, spin: number, bob: number, phase: number, clock: number, seen: number }

local entries: { Entry } = {}
local known: { [Model]: boolean } = {}
local lastTick = 0
local lastScan = -math.huge
local getLite: () -> boolean = function()
	return false
end

local function frac(x: number): number
	return x - math.floor(x)
end

local function adopt(model: Model)
	if known[model] then return end
	local spin = tonumber(model:GetAttribute("Spin")) or 0
	local bob = tonumber(model:GetAttribute("Bob")) or 0
	if spin == 0 and bob == 0 then return end
	local base = model:GetPivot()
	known[model] = true
	table.insert(entries, {
		model = model,
		base = base,
		clock = 0,
		seen = 0,
		spin = spin,
		bob = bob,
		phase = frac(base.Position.X * 0.3719 + base.Position.Z * 0.5323) * math.pi * 2,
	})
end

-- Модели-движки — дети `overhead` в каждой папке локации; глубже не ищем:
-- проход по всему Scenery (60 000 деталей) стоил бы дороже самого движения.
local function scan(scenery: Instance)
	for _, zone in ipairs(scenery:GetChildren()) do
		local overhead = zone:FindFirstChild("overhead")
		if overhead then
			for _, m in ipairs(overhead:GetChildren()) do
				if m:IsA("Model") then
					adopt(m)
				end
			end
		end
	end
	for i = #entries, 1, -1 do
		local e = entries[i]
		if not e.model.Parent then
			known[e.model] = nil
			table.remove(entries, i)
		end
	end
end

-- СВОИ ЧАСЫ У МОДЕЛИ (26 сентября 2026; владелец: «анимация зацикленная,
-- без телепорта обратно»): вне радиуса модель замирает, а при возвращении
-- считалась от мировых часов и прыгала на другой угол. Теперь время модели
-- идёт, только пока она в работе, шаг не длиннее четверти секунды.
local function advance(e: Entry, now: number): number
	e.clock += math.min(now - e.seen, 0.25)
	e.seen = now
	return e.clock
end

local function place(e: Entry, t: number, withBob: boolean)
	local rot = if e.spin ~= 0 then CFrame.Angles(0, e.spin * t + e.phase, 0) else CFrame.identity
	local y = if withBob and e.bob ~= 0 then e.bob * math.sin(t * (math.pi * 2 / BOB_PERIOD) + e.phase) else 0
	e.model:PivotTo(CFrame.new(0, y, 0) * e.base * rot)
end

local function frame(scenery: Instance)
	local now = os.clock()
	if now - lastTick < TICK then return end
	lastTick = now
	if now - lastScan >= RESCAN then
		lastScan = now
		scan(scenery)
	end
	local camera = workspace.CurrentCamera
	if not camera then return end
	local eye = camera.CFrame.Position
	if getLite() then
		-- телефон: одна ближайшая, и только вращение
		local best: Entry? = nil
		local bd = RANGE
		for _, e in ipairs(entries) do
			if e.spin ~= 0 then
				local d = (e.base.Position - eye).Magnitude
				if d <= bd then
					best, bd = e, d
				end
			end
		end
		if best then
			place(best, advance(best, now), false)
		end
		return
	end
	for _, e in ipairs(entries) do
		if (e.base.Position - eye).Magnitude <= RANGE then
			place(e, advance(e, now), true)
		end
	end
end

function Overhead.start()
	local Options = require(script.Parent.Options)
	getLite = function()
		return Options.get("lite") == true
	end
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 30)
		local scenery = map and map:WaitForChild("Scenery", 30)
		if not scenery then
			warn("[Overhead] Map.Scenery not found — overhead decor stays still")
			return
		end
		-- ошибка такта не глотается, но и не сыплется двадцать раз в секунду:
		-- одна строка в WARN_EVERY секунд, остальные считаются
		local lastWarn, suppressed = -math.huge, 0
		RunService.Heartbeat:Connect(function()
			-- `:: any`: строгому Luau pcall функции без возврата отдаёт одно
			-- значение, а второе здесь — текст ошибки
			local ok, err = pcall(frame :: any, scenery)
			if not ok then
				local now = os.clock()
				if now - lastWarn >= WARN_EVERY then
					warn(("[Overhead] %s (+%d suppressed)"):format(tostring(err), suppressed))
					lastWarn, suppressed = now, 0
				else
					suppressed += 1
				end
			end
		end)
	end)
end

return Overhead
