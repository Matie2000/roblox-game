--!nonstrict
-- СНАРЯД НА ПЛЕЧАХ И ПРИСЕД (26 сентября 2026; вместо велосипедов).
--
-- Сервер (Lifts.luau) ставит на персонаже два атрибута:
--   LiftHeld — какой снаряд в руках (id из Shops.lifts): рисуем его на плечах;
--   Lifting  — персонаж приседает (стоит на базе вне своего огорода).
-- Всё здесь КЛИЕНТСКОЕ и одинаково для своего и чужих персонажей, кроме
-- одного: бёдра опускает только владелец — HipHeight своего гуманоида,
-- физикой персонажа владеет его клиент, и опускание доезжает до всех само.
--
-- Модель снаряда — клон шаблона `ReplicatedStorage.LiftMeshes.<key>`
-- (выпекает tools/build-gym-styles.lua T.bake): ось грифа по X, центр
-- в нуле, всё заякорено и прозрачно для физики. Она НЕ приваривается
-- к персонажу (правило проекта: в сборку персонажа — не больше дюжины
-- деталей, а снаряд — сотни): один PivotTo в кадр по верхней части
-- торса, как ноша в Held.
--
-- Присед процедурный, без загруженных анимаций: четыре IKControl
-- (приоритет выше жестов):
--   * ступни держатся на месте, где стояли в начале приседа, — бёдра
--     опускаются, и колени сгибаются сами (полюс впереди колен);
--   * кисти держат гриф на ±2.2 от центра — там у снарядов насечка.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ShopList = require(ReplicatedStorage.Shared.Shops)
local ClientOptions = require(script.Parent.Options)

local Lifting = {}

local player = Players.LocalPlayer
local RANGE = 220            -- дальше снаряды чужих не рисуем
local RANGE_LITE = 70
local PERIOD = 1.9           -- секунд на один присед
local DEPTH = 1.35           -- на сколько студов опускаются бёдра
local SHOULDER = CFrame.new(0, 0.95, 0.6)   -- гриф за шеей, на трапециях
local GRIP = 2.2
local PRIORITY = 20

type State = {
	model: Model?,
	key: string?,
	armIk: { IKControl }?,
	legIk: { IKControl }?,
	anchors: { BasePart }?,
	grips: { Attachment }?,
	t0: number?,
	baseHip: number?,
}

local states: { [Model]: State } = {}

local function meshes(): Folder?
	return ReplicatedStorage:FindFirstChild("LiftMeshes")
end

local function keyOf(id: number?): string?
	local spec = ShopList.lift(id)
	return spec and spec.key or nil
end

local function lite(): boolean
	local ok, v = pcall(function() return ClientOptions.get("lite") end)
	return ok and v == true
end

local function holder(): Folder
	local f = workspace:FindFirstChild("LiftVisuals")
	if not f then
		f = Instance.new("Folder")
		f.Name = "LiftVisuals"
		f.Parent = workspace
	end
	return f
end

local function destroyList(list)
	if not list then return end
	for _, x in ipairs(list) do
		if x and x.Parent then x:Destroy() end
	end
end

local function dropModel(st: State)
	if st.model then st.model:Destroy() end
	st.model, st.key, st.grips = nil, nil, nil
	destroyList(st.armIk)
	st.armIk = nil
end

local function dropLegs(character: Model, st: State)
	destroyList(st.legIk)
	destroyList(st.anchors)
	st.legIk, st.anchors, st.t0 = nil, nil, nil
	-- свои бёдра — на место
	if character == player.Character and st.baseHip then
		local hum = character:FindFirstChildWhichIsA("Humanoid")
		if hum then hum.HipHeight = st.baseHip end
	end
	st.baseHip = nil
end

local function ik(hum: Humanoid, name: string, root: Instance, eff: Instance, target: Instance, pole: Instance?): IKControl
	local c = Instance.new("IKControl")
	c.Name = name
	c.Type = Enum.IKControlType.Position
	c.ChainRoot = root
	c.EndEffector = eff
	c.Target = target
	if pole then c.Pole = pole end
	c.Priority = PRIORITY
	c.Weight = 1
	c.SmoothTime = 0.05
	c.Parent = hum
	return c
end

-- модель снаряда и хват кистями
local function ensureModel(character: Model, st: State, key: string)
	if st.model and st.key == key then return end
	dropModel(st)
	local dir = meshes()
	local tpl = dir and dir:FindFirstChild(key)
	if not tpl then return end
	local m = tpl:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			d.CastShadow = false
		end
	end
	m.Name = character.Name .. "_Lift"
	m.Parent = holder()
	st.model, st.key = m, key
	local bar = m.PrimaryPart
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	if not (bar and hum) then return end
	local grips = {}
	st.armIk = {}
	for _, side in ipairs({ { "Left", 1 }, { "Right", -1 } }) do
		local up = character:FindFirstChild(side[1] .. "UpperArm")
		local hand = character:FindFirstChild(side[1] .. "Hand")
		if up and hand then
			-- левая рука персонажа — к его −X; гриф лежит вдоль X торса
			local a = Instance.new("Attachment")
			a.Name = "Grip" .. side[1]
			a.Position = Vector3.new(-side[2] * GRIP, 0, 0)
			a.Parent = bar
			table.insert(grips, a)
			table.insert(st.armIk, ik(hum, "LiftArm" .. side[1], up, hand, a))
		end
	end
	st.grips = grips
end

-- ступни на месте, бёдра вниз: цели ног — невидимые якоря у земли
local function ensureLegs(character: Model, st: State)
	if st.legIk then return end
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not (hum and root) then return end
	st.legIk, st.anchors = {}, {}
	for _, side in ipairs({ "Left", "Right" }) do
		local up = character:FindFirstChild(side .. "UpperLeg")
		local foot = character:FindFirstChild(side .. "Foot")
		if up and foot then
			local anchor = Instance.new("Part")
			anchor.Name = "LiftFoot" .. side
			anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
			anchor.Transparency = 1
			anchor.Size = Vector3.new(0.2, 0.2, 0.2)
			anchor.CFrame = CFrame.new(foot.Position)
			anchor.Parent = holder()
			-- полюс: далеко впереди колена — колени сгибаются вперёд
			local pole = Instance.new("Part")
			pole.Name = "LiftPole" .. side
			pole.Anchored, pole.CanCollide, pole.CanQuery, pole.CanTouch = true, false, false, false
			pole.Transparency = 1
			pole.Size = Vector3.new(0.2, 0.2, 0.2)
			pole.CFrame = CFrame.new((root.CFrame * CFrame.new(side == "Left" and -0.6 or 0.6, -1.5, -6)).Position)
			pole.Parent = holder()
			table.insert(st.anchors, anchor)
			table.insert(st.anchors, pole)
			table.insert(st.legIk, ik(hum, "LiftLeg" .. side, up, foot, anchor, pole))
		end
	end
	st.t0 = os.clock()
	if character == player.Character then
		st.baseHip = hum.HipHeight
	end
end

local function step()
	local cam = workspace.CurrentCamera
	local eye = cam and cam.CFrame.Position or Vector3.zero
	local range = lite() and RANGE_LITE or RANGE
	local seen = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local character = pl.Character
		if character then
			seen[character] = true
			local st = states[character]
			local root = character:FindFirstChild("HumanoidRootPart")
			local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
			local held = character:GetAttribute("LiftHeld")
			local key = keyOf(held)
			local near = root and ((root.Position - eye).Magnitude <= range or pl == player)
			if key and near and torso then
				if not st then
					st = {}
					states[character] = st
				end
				ensureModel(character, st, key)
				local lifting = character:GetAttribute("Lifting") ~= nil
				if lifting then
					ensureLegs(character, st)
					if character == player.Character and st.baseHip and st.t0 then
						local hum = character:FindFirstChildWhichIsA("Humanoid")
						local ph = ((os.clock() - st.t0) % PERIOD) / PERIOD
						local k = (1 - math.cos(ph * math.pi * 2)) / 2
						if hum then hum.HipHeight = st.baseHip - DEPTH * k end
					end
				elseif st.legIk then
					dropLegs(character, st)
				end
				if st.model and st.model.PrimaryPart then
					st.model:PivotTo(torso.CFrame * SHOULDER)
				end
			elseif st then
				dropLegs(character, st)
				dropModel(st)
				states[character] = nil
			end
		end
	end
	-- ушедшие и пересозданные персонажи
	for character, st in pairs(states) do
		if not seen[character] or not character.Parent then
			dropLegs(character, st)
			dropModel(st)
			states[character] = nil
		end
	end
end

function Lifting.start()
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(step)
		if not ok then warn("[Lifting] " .. tostring(err)) end
	end)
end

return Lifting
