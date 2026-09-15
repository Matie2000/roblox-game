--!nonstrict
-- ЖЕСТЫ: копание, оплетение, посадка, сбор, удар — процедурная анимация
-- руками и головой через IKControl, без единой загруженной анимации.
-- Владелец (сентябрь 2026): «анимации реалистичнее и везде, где можно:
-- копание, прорастание в тебе, удар битой, лазеры».
--
-- Своей анимации у проекта нет (грузится только под тем же владельцем
-- из Clip Editor, аниматора нет), а хват ноши и замах биты уже живут
-- на IKControl — тот же приём и здесь. Отличие от Pose/BatPose: IKControl
-- строит КАЖДЫЙ КЛИЕНТ У СЕБЯ на каждом персонаже, по атрибуту.
-- Решатель считается на каждом клиенте всё равно, а сервер тогда не
-- держит ни одного IKControl и не гоняет цели по сети: он ставит атрибут
-- Gesture = «имя|серверное время|данные» и всё. Приоритет у жестов выше,
-- чем у хвата ноши и биты: удар по тому, кто держит биту, на полсекунды
-- отбирает у неё руки и возвращает.
--
-- Что и откуда:
--   dig     атрибут Gesture «dig|t|x,y,z» — сервер (Digging) на удержание
--           подсказки; пока стоит — руки роют лопатой (лопата — три
--           заякоренные детали у этого клиента, как ноша в Held), из норы
--           летит земля
--   rooted  атрибут Rooted — руки рвут лозы, голова мечется
--   plant   «plant|t» — присесть к земле обеими руками
--   grab    «grab|t» — потянуться вперёд и сорвать
--   flinch  атрибут HitFx (бита, тазер, гром, крюк, ловушка, луч) —
--           руки вскидываются, голова назад; тазер и гром ещё трясут

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FX = require(ReplicatedStorage.Shared.FX)

local Gestures = {}

local PRIORITY = 10
local SMOOTH = 0.05

local function now(): number
	return workspace:GetServerTimeNow()
end

----------------------------------------------------------------
-- Кадры. Каждый жест — функция от времени: возвращает цели кистей в осях
-- ТОРСА (персонаж смотрит по −Z) и, если надо, точку взгляда головы.
-- Плавность между ключами — smoothstep, чтобы руки не дёргались.
----------------------------------------------------------------
local function smooth(a: number): number
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

local function lerpV(a: Vector3, b: Vector3, t: number): Vector3
	return a:Lerp(b, smooth(t))
end

-- Ключи: { t, r, l, head? }; между соседними — интерполяция; после
-- последнего — держится последний. Для петли `loop` = период.
local function track(keys, loop: number?)
	return function(t: number)
		if loop then t = t % loop end
		local prev = keys[1]
		for i = 2, #keys do
			local k = keys[i]
			if t < k.t then
				local a = (t - prev.t) / math.max(k.t - prev.t, 1e-3)
				return lerpV(prev.r, k.r, a), lerpV(prev.l, k.l, a), (prev.head and k.head) and lerpV(prev.head, k.head, a) or (k.head or prev.head)
			end
			prev = k
		end
		return prev.r, prev.l, prev.head
	end
end

local V = Vector3.new
local GESTURES = {}

-- Копание: замах лопатой вверх, вонзить вниз-вперёд, поднять и вывернуть
-- влево. Период 0.8 с; кисти на черенке — правая ниже, левая выше.
GESTURES.dig = { loop = 0.8, frames = track({
	{ t = 0.00, r = V(0.55, 0.15, -1.25), l = V(-0.15, 0.85, -0.95), head = V(0.3, -2, -4) },
	{ t = 0.25, r = V(0.65, 0.55, -1.15), l = V(-0.10, 1.25, -0.80), head = V(0.3, -1.5, -4) },
	{ t = 0.42, r = V(0.60, -1.35, -1.75), l = V(-0.10, -0.55, -1.40), head = V(0.3, -3, -4) },
	{ t = 0.60, r = V(0.30, -1.05, -1.60), l = V(-0.35, -0.25, -1.30), head = V(0.3, -3, -4) },
	{ t = 0.80, r = V(-0.30, 0.25, -1.20), l = V(-0.90, 0.95, -0.85), head = V(-0.6, -2, -4) },
}, 0.8), shovel = true, dirt = true }

-- Оплетение: руки рвут лозы на груди и шее, рывками, голова мечется.
GESTURES.rooted = { loop = 1.2, frames = track({
	{ t = 0.00, r = V(0.55, 0.25, -0.95), l = V(-0.55, -0.35, -0.90), head = V(1.5, 0.5, -4) },
	{ t = 0.20, r = V(0.95, 0.10, -1.15), l = V(-0.45, -0.25, -0.80), head = V(1.5, 0.5, -4) },
	{ t = 0.35, r = V(0.50, 0.55, -0.85), l = V(-0.60, -0.10, -1.00), head = V(-1.5, 0.2, -4) },
	{ t = 0.60, r = V(0.45, -0.15, -1.05), l = V(-1.05, 0.30, -0.95), head = V(-1.5, 0.2, -4) },
	{ t = 0.80, r = V(0.75, 0.65, -0.80), l = V(-0.40, 0.75, -0.70), head = V(0.5, 1.5, -4) },
	{ t = 1.00, r = V(0.55, 0.05, -1.10), l = V(-0.70, -0.45, -1.00), head = V(1.0, -0.5, -4) },
	{ t = 1.20, r = V(0.55, 0.25, -0.95), l = V(-0.55, -0.35, -0.90), head = V(1.5, 0.5, -4) },
}, 1.2), jitter = 0.08 }

-- Посадка: обеими руками к земле перед собой, голова вниз.
GESTURES.plant = { life = 0.7, frames = track({
	{ t = 0.00, r = V(0.50, 0.10, -1.20), l = V(-0.50, 0.10, -1.20), head = V(0, -1, -4) },
	{ t = 0.22, r = V(0.45, -2.10, -1.55), l = V(-0.45, -2.10, -1.55), head = V(0, -4, -3) },
	{ t = 0.50, r = V(0.45, -2.15, -1.60), l = V(-0.45, -2.15, -1.60), head = V(0, -4, -3) },
	{ t = 0.70, r = V(0.55, -0.30, -1.10), l = V(-0.55, -0.30, -1.10), head = V(0, -1, -4) },
}) }

-- Сбор: потянуться вперёд, сорвать, поднести к груди.
GESTURES.grab = { life = 0.6, frames = track({
	{ t = 0.00, r = V(0.45, 0.00, -1.20), l = V(-0.45, 0.00, -1.20), head = V(0, 0, -4) },
	{ t = 0.18, r = V(0.40, 0.35, -2.05), l = V(-0.40, 0.35, -2.05), head = V(0, 0.3, -4) },
	{ t = 0.32, r = V(0.35, 0.45, -1.95), l = V(-0.35, 0.45, -1.95), head = V(0, 0.3, -4) },
	{ t = 0.60, r = V(0.50, 0.05, -1.05), l = V(-0.50, 0.05, -1.05), head = V(0, 0, -4) },
}) }

-- Удар: руки вскидываются в стороны, голова назад, потом обвисают.
GESTURES.flinch = { life = 0.5, frames = track({
	{ t = 0.00, r = V(0.60, 0.20, -1.10), l = V(-0.60, 0.20, -1.10), head = V(0, 0, -4) },
	{ t = 0.08, r = V(1.45, 1.30, -0.20), l = V(-1.45, 1.20, -0.20), head = V(0, 3, -3) },
	{ t = 0.28, r = V(1.30, 0.90, -0.40), l = V(-1.30, 0.80, -0.40), head = V(0, 2, -3) },
	{ t = 0.50, r = V(0.95, -0.55, -0.75), l = V(-0.95, -0.55, -0.75), head = V(0, 0, -4) },
}) }

-- Тряска (тазер, гром, ловушка): руки согнуты у груди и дрожат.
GESTURES.shake = { life = 1.4, frames = track({
	{ t = 0.00, r = V(0.70, 0.55, -0.90), l = V(-0.70, 0.55, -0.90), head = V(0, 0.5, -4) },
	{ t = 1.40, r = V(0.70, 0.55, -0.90), l = V(-0.70, 0.55, -0.90), head = V(0, 0.5, -4) },
}), jitter = 0.22 }

local FLINCH_BY = { bat = "flinch", grapple = "flinch", ray = "flinch", taser = "shake", thunder = "shake", trap = "shake" }

----------------------------------------------------------------
-- Рига жеста на персонаже: три IKControl и три аттачмента-цели
----------------------------------------------------------------
type Rig = { character: Model, name: string, t0: number, spec: any, atR: Attachment, atL: Attachment, atH: Attachment?, iks: { IKControl }, shovel: Model?, dirt: Part?, seed: number }

local active: { [Model]: Rig } = {}

local function torsoOf(character: Model): BasePart?
	return character:FindFirstChild("UpperTorso")
end

local function ik(hum: Humanoid, name: string, root: BasePart, eff: BasePart, target: Attachment, kind: Enum.IKControlType): IKControl
	local c = Instance.new("IKControl")
	c.Name = name
	c.Type = kind
	c.ChainRoot = root
	c.EndEffector = eff
	c.Target = target
	c.SmoothTime = SMOOTH
	c.Priority = PRIORITY
	c.Weight = 1
	c.Parent = hum
	return c
end

local function stop(character: Model)
	local rig = active[character]
	if not rig then return end
	active[character] = nil
	for _, c in ipairs(rig.iks) do c:Destroy() end
	rig.atR:Destroy(); rig.atL:Destroy()
	if rig.atH then rig.atH:Destroy() end
	if rig.shovel then rig.shovel:Destroy() end
	if rig.dirt then rig.dirt:Destroy() end
end

-- Лопата у этого клиента: черенок между кистями, штык за правой.
-- Заякорена, в сборку персонажа не входит (правило «сервер не трогает
-- физику», и клиент тоже).
local function shovel(): Model
	local m = Instance.new("Model")
	m.Name = "Shovel"
	local function p(size, color, mat, shape)
		local x = Instance.new("Part")
		x.Size, x.Color = size, color
		x.Material = mat or Enum.Material.SmoothPlastic
		if shape then x.Shape = shape end
		x.Anchored, x.CanCollide, x.CanQuery, x.CanTouch, x.CastShadow = true, false, false, false, false
		x.Parent = m
		return x
	end
	p(V(0.28, 0.28, 3.4), Color3.fromRGB(150, 104, 62), Enum.Material.Wood, Enum.PartType.Cylinder).Name = "Handle"
	p(V(0.14, 1.05, 1.25), Color3.fromRGB(150, 156, 168), Enum.Material.Metal).Name = "Blade"
	p(V(0.5, 0.5, 0.5), Color3.fromRGB(150, 104, 62), Enum.Material.Wood, Enum.PartType.Cylinder).Name = "Grip"
	return m
end

local function placeShovel(m: Model, rHand: BasePart, lHand: BasePart)
	local a, b = lHand.Position, rHand.Position
	local dir = (b - a)
	if dir.Magnitude < 0.2 then return end
	dir = dir.Unit
	local mid = (a + b) / 2 + dir * 0.9
	-- цилиндр лежит вдоль X: ось на направление черенка
	local cf = CFrame.lookAt(mid, mid + dir) * CFrame.Angles(0, math.rad(90), 0)
	m.Handle.CFrame = cf
	m.Grip.CFrame = CFrame.lookAt(a - dir * 0.2, a) * CFrame.Angles(0, math.rad(90), 0)
	-- штык на конце за правой кистью, лопасть лицом вперёд
	local tip = b + dir * 1.9
	m.Blade.CFrame = CFrame.lookAt(tip, tip + dir) * CFrame.Angles(math.rad(90), 0, 0)
end

local function dirtAt(pos: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "DigDirt"
	p.Size = V(1, 1, 1)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Position = pos + V(0, 0.6, 0)
	p.Parent = workspace
	local a = FX.att(p, "Dirt")
	FX.emitter(a, {
		Name = "Clods", Texture = FX.TEX.fbRocks, Flipbook = 4, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = FX.cs(Color3.fromRGB(120, 86, 52), Color3.fromRGB(80, 56, 34)), Size = { 0, 0.5, 1, 0.35 },
		Lifetime = { 0.6, 1.0 }, Rate = 26, Speed = { 7, 12 }, SpreadAngle = Vector2.new(35, 35),
		EmissionDirection = Enum.NormalId.Top, Acceleration = V(0, -32, 0), RotSpeed = { -300, 300 }, Enabled = true,
	})
	FX.emitter(a, {
		Name = "Dust", Texture = FX.TEX.puffWhite, Color = FX.cs(Color3.fromRGB(190, 160, 120), Color3.fromRGB(150, 120, 90)),
		Size = { 0, 1.2, 1, 3.2 }, Transparency = { 0, 0.4, 1, 1 }, Lifetime = { 0.7, 1.1 }, Rate = 10, Speed = { 1.5, 3 },
		SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top, Acceleration = V(0, 1, 0), Drag = 2,
		RotSpeed = { -40, 40 }, Enabled = true,
	})
	return p
end

local function start(character: Model, name: string, t0: number, extra: string?)
	local spec = GESTURES[name]
	if not spec then return end
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	local torso = torsoOf(character)
	local rArm, rHand = character:FindFirstChild("RightUpperArm"), character:FindFirstChild("RightHand")
	local lArm, lHand = character:FindFirstChild("LeftUpperArm"), character:FindFirstChild("LeftHand")
	local head = character:FindFirstChild("Head")
	if not (hum and torso and rArm and rHand and lArm and lHand and head) then return end
	if not hum:FindFirstChildWhichIsA("Animator") then return end
	stop(character)
	local atR = FX.att(torso, "GestR")
	local atL = FX.att(torso, "GestL")
	local atH = FX.att(torso, "GestH")
	local iks = {
		ik(hum, "GestR", rArm, rHand, atR, Enum.IKControlType.Position),
		ik(hum, "GestL", lArm, lHand, atL, Enum.IKControlType.Position),
		ik(hum, "GestH", head, head, atH, Enum.IKControlType.LookAt),
	}
	local rig: Rig = { character = character, name = name, t0 = t0, spec = spec, atR = atR, atL = atL, atH = atH, iks = iks, seed = math.random() * 100 }
	if spec.shovel then
		rig.shovel = shovel()
		rig.shovel.Parent = workspace
	end
	if spec.dirt and extra then
		local x, y, z = extra:match("([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)")
		if x then rig.dirt = dirtAt(V(tonumber(x), tonumber(y), tonumber(z))) end
	end
	active[character] = rig
end

local function step()
	local t = now()
	for character, rig in pairs(active) do
		if not character.Parent or not rig.atR.Parent then
			stop(character)
		else
			local age = t - rig.t0
			local spec = rig.spec
			if spec.life and age > spec.life then
				stop(character)
			else
				local r, l, h = spec.frames(age)
				if spec.jitter then
					local j = spec.jitter
					local s = rig.seed + age * 37
					r += V(math.sin(s * 7.1) * j, math.cos(s * 9.3) * j, math.sin(s * 5.7) * j)
					l += V(math.cos(s * 8.2) * j, math.sin(s * 6.4) * j, math.cos(s * 7.7) * j)
				end
				rig.atR.Position = r
				rig.atL.Position = l
				if rig.atH and h then rig.atH.Position = h end
				if rig.shovel then
					local rh, lh = character:FindFirstChild("RightHand"), character:FindFirstChild("LeftHand")
					if rh and lh then placeShovel(rig.shovel, rh, lh) end
				end
			end
		end
	end
end

----------------------------------------------------------------
-- Подписка
----------------------------------------------------------------
local function onGesture(character: Model)
	local raw = character:GetAttribute("Gesture")
	if typeof(raw) ~= "string" or raw == "" then
		local rig = active[character]
		if rig and not rig.spec.life then stop(character) end
		return
	end
	local name, t, extra = raw:match("^(%a+)|([%d%.]+)|?(.*)$")
	if not name then return end
	local t0 = tonumber(t) or now()
	-- вошёл позже: одноразовый жест старше секунды не играется
	if GESTURES[name] and GESTURES[name].life and now() - t0 > 1 then return end
	start(character, name, t0, extra)
end

local function onRooted(character: Model)
	if character:GetAttribute("Rooted") then
		start(character, "rooted", now(), nil)
	elseif active[character] and active[character].name == "rooted" then
		stop(character)
	end
end

local function onHit(character: Model)
	local raw = character:GetAttribute("HitFx")
	if typeof(raw) ~= "string" then return end
	local kind, _, t = raw:match("^([%w_]+)|([%d,]*)|([%d%.]+)$")
	local g = kind and FLINCH_BY[kind]
	if not g then return end
	if now() - (tonumber(t) or 0) > 1 then return end
	-- оплетённого не перебивать: лозы важнее
	if character:GetAttribute("Rooted") then return end
	start(character, g, now(), nil)
end

local watched: { [Model]: boolean } = {}

local function hook(character: Model)
	if watched[character] then return end
	watched[character] = true
	character:GetAttributeChangedSignal("Gesture"):Connect(function() onGesture(character) end)
	character:GetAttributeChangedSignal("Rooted"):Connect(function() onRooted(character) end)
	character:GetAttributeChangedSignal("HitFx"):Connect(function() onHit(character) end)
	character.Destroying:Connect(function()
		watched[character] = nil
		stop(character)
	end)
	task.defer(function()
		onRooted(character)
		onGesture(character)
	end)
end

local function watch(player: Player)
	if player.Character then hook(player.Character) end
	player.CharacterAdded:Connect(hook)
end

function Gestures.start()
	for _, p in ipairs(Players:GetPlayers()) do watch(p) end
	Players.PlayerAdded:Connect(watch)
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(step)
		if not ok then warn("[Gestures] " .. tostring(err)) end
	end)
end

return Gestures
