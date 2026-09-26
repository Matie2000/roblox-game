--!nonstrict
-- Эффекты, которые рисует КАЖДЫЙ клиент у себя по атрибутам персонажей:
--   HitFx     — вспышка удара («вид|цвет|время», ставит сервер на жертву):
--               bat, taser, ray, grapple, swap, thunder, timestop, frozen,
--               laser, trap, cloak — все рецепты в FX.HITS, все гибнут сами
--               (Debris), новых видов клиент не знает и рисовать не пытается
--   StunUntil — звёзды по орбите над головой, пока стан идёт
--   SlowUntil — снег, кристаллы льда и морозный пар у ног, пока замедлен
--   TrailFx   — пыль, туман и огонь «из-под ног» трейла включаются только
--               на бегу: стоя у прилавка пылить незачем
-- Всё это — Attachment + ParticleEmitter, ни одной детали, живёт только
-- на этом клиенте (FX.luau). Сервер шлёт атрибут один раз и не тратит
-- ни репликации частиц, ни Emit(), который с сервера не доезжает.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FX = require(ReplicatedStorage.Shared.FX)
local Options = require(script.Parent.Options)

local Fx = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function torsoOf(character: Model): BasePart?
	local t = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	return t :: any
end

----------------------------------------------------------------
-- Вспышки по атрибуту
----------------------------------------------------------------
local function onHit(character: Model)
	local raw = character:GetAttribute("HitFx")
	if typeof(raw) ~= "string" then return end
	local kind, c, t = raw:match("^([%w_]+)|([%d,]*)|([%d%.]+)$")
	if not kind then return end
	-- вошёл на сервер позже удара — атрибут старый, рисовать нечего
	if now() - (tonumber(t) or 0) > 3 then return end
	local color
	if c and c ~= "" then
		local r, g, b = c:match("(%d+),(%d+),(%d+)")
		if r then color = Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b)) end
	end
	local torso = torsoOf(character)
	if not torso then
		return
	end
	-- Вспышка своя у каждого клиента, поэтому и падение — своё: чужой
	-- рецепт с битой текстурой не должен ронять весь обработчик атрибута.
	local ok, err = pcall(FX.burst, torso, kind, color)
	if not ok then
		warn("[Fx] burst " .. tostring(kind) .. ": " .. tostring(err))
	end
end

----------------------------------------------------------------
-- Статусы: ставятся по атрибуту, снимаются тактом по сроку
----------------------------------------------------------------
local STATUS = { { "StunUntil", "stun" }, { "SlowUntil", "slow" } }

local function tickStatus(character: Model)
	local head = character:FindFirstChild("Head")
	if not head then return end
	local t = now()
	for _, s in ipairs(STATUS) do
		local until_ = tonumber(character:GetAttribute(s[1])) or 0
		if until_ > t then FX.status(head, s[2]) else FX.clearStatus(head, s[2]) end
	end
end

----------------------------------------------------------------
-- Пыль из-под ног — только на бегу
----------------------------------------------------------------
local RUN_SPEED = 6
local runState: { [Model]: boolean } = {}

-- НОГИ БЫСТРЕЕ (владелец: «во время бега, чтобы ноги быстрее двигались»).
-- Штатный Animate ставит скорость дорожки бега speed/16 один раз на
-- событии Running; здесь она переписывается десять раз в секунду с
-- множителем — и у себя, и у чужих (дорожки реплицируются, AdjustSpeed
-- локальный). Потолок, чтобы на 99 ноги не мельтешили.
local RUN_ANIM_MULT = 1.3
local RUN_ANIM_MAX = 4.2
local function paceLegs(character: Model, hum: Humanoid, speed: number)
	local animator = hum:FindFirstChildWhichIsA("Animator")
	if not animator then return end
	for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
		local n = tr.Name
		if n == "RunAnim" or n == "WalkAnim" then
			tr:AdjustSpeed(math.min(RUN_ANIM_MAX, speed / 16 * RUN_ANIM_MULT))
		end
	end
end

local function tickRun(character: Model)
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local vel = root and root.AssemblyLinearVelocity or Vector3.zero
	local flat = Vector3.new(vel.X, 0, vel.Z).Magnitude
	if hum and root and hum.Health > 0 and not hum.Sit and flat > 1 then paceLegs(character, hum, flat) end
	local torso = torsoOf(character)
	local folder = torso and torso:FindFirstChild("TrailFx")
	if not folder then runState[character] = nil; return end
	local moving = hum ~= nil and root ~= nil and hum.Health > 0 and not hum.Sit
		and flat > RUN_SPEED and hum.FloorMaterial ~= Enum.Material.Air
	-- LITE (Options «lite»): у ЧУЖИХ пыль из-под ног не включается вовсе —
	-- остальной трейл чужого там гасит Options, а Run-эмиттеры ведёт этот
	-- такт, и без проверки он включал бы их обратно на каждом старте бега
	local want = moving and not (Options.get("lite") == true and character ~= Players.LocalPlayer.Character)
	if runState[character] == want then return end
	runState[character] = want
	for _, a in ipairs(torso:GetChildren()) do
		if a:IsA("Attachment") and a:GetAttribute("TrailFx") then
			for _, e in ipairs(a:GetChildren()) do
				if e:IsA("ParticleEmitter") and e:GetAttribute("Run") then e.Enabled = want end
			end
		end
	end
end

----------------------------------------------------------------
-- Подписка на персонажей
----------------------------------------------------------------
local watched: { [Model]: boolean } = {}

local function hook(character: Model)
	if watched[character] then return end
	watched[character] = true
	character:GetAttributeChangedSignal("HitFx"):Connect(function() onHit(character) end)
	character.Destroying:Connect(function()
		watched[character] = nil
		runState[character] = nil
	end)
end

local function watch(player: Player)
	if player.Character then hook(player.Character) end
	player.CharacterAdded:Connect(hook)
end

function Fx.start()
	for _, p in ipairs(Players:GetPlayers()) do watch(p) end
	Players.PlayerAdded:Connect(watch)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then return end
		acc = 0
		for character in pairs(watched) do
			if character.Parent then
				local ok, err = pcall(function()
					tickStatus(character)
					tickRun(character)
				end)
				if not ok then warn("[Fx] " .. tostring(err)) end
			end
		end
	end)
end

return Fx
