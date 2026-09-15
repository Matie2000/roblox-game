--!nonstrict
-- ПОСАДКА ПО ПРИЦЕЛУ: растение (или семечко) из хотбара ставится туда,
-- куда навёл игрок, а не под ноги. Владелец: «держишь растение в руках —
-- можешь поставить его на огород, куда хочешь: мышкой наводишься на
-- территорию огорода, оно показывается полупрозрачным, чтобы заранее
-- увидеть, как будет стоять; кликнул — поставилось. С телефона первый тап
-- показывает полупрозрачное, второй — ставит».
--
-- КАК УСТРОЕНО. Пока в руках Tool с Uid (семечко или растение), каждый
-- кадр луч из камеры сквозь курсор ищет ЗЕМЛЮ СВОЕГО огорода — грядки
-- ярусов (`Plot.Tiers.*.Bed/Soil`) огорода с Owner = я. Попал — над этой
-- точкой встаёт ПРИЗРАК: та же модель, что вырастет на грядке
-- (`Plants.build` с плотностью грядки, высота по лестнице размеров
-- у растения и высота шва у семечка), полупрозрачная, и диск под ней:
-- зелёный — можно, красный — ближе двадцати студов к чужой посадке
-- (маркеры `Growing/Marker_*`, тот же MIN_GAP, что у сервера; сейчас
-- он ноль — сажать можно куда угодно, даже внутрь другого) или сад полон. Клик (Tool.Activated) шлёт `PlantSeed(uid, точка)`;
-- сервер сверяет точку тем же `Plots.tierAt`, что и ноги.
--
-- ТАЧ. Наведения нет, поэтому первый тап ставит призрак в точку тапа,
-- второй тап рядом с призраком (ближе восьми студов) — сажает; тап
-- в другое место переставляет призрак. F по-прежнему сажает под ноги.
--
-- Призрак — картинка: заякорен, без коллизий и запросов, живёт только
-- у себя. Модель строится один раз на Tool и меняется вместе с ним.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Plants = require(ReplicatedStorage.Shared.Plants)
local State = require(script.Parent.UI.State)

local Placer = {}

local player = Players.LocalPlayer
local MIN_GAP = 0             -- как Garden.MIN_GAP: сажать можно вплотную и внутрь
local DISC = 12               -- диск под призраком, чисто подсказка места
local PLANT_DETAIL = 0.5      -- как Garden.PLANT_DETAIL
local SPROUT_H = 4.4          -- как Garden.SPROUT_H: высота семечка в земле (×0.8)
local SEED_SCALE = 0.42
local GHOST_ALPHA = 0.55
local TOUCH_SNAP = 8          -- второй тап ближе — сажаем

local OK_COLOR = Color3.fromRGB(96, 232, 116)
local BAD_COLOR = Color3.fromRGB(238, 68, 68)

local bin = Instance.new("Folder")
bin.Name = "Placer"

local ghost = nil        -- { model, tool, uid, half, disc, at }
local touchAt = nil      -- точка призрака на таче (ставится тапом)

local function myPlot(): Instance?
	local map = workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	if not plots then return nil end
	for _, p in ipairs(plots:GetChildren()) do
		if p:GetAttribute("Owner") == player.UserId then return p end
	end
	return nil
end

-- Земля своих ярусов: то, во что бьёт луч.
local function soilParts(plot: Instance): { Instance }
	local out = {}
	local tiers = plot:FindFirstChild("Tiers")
	for _, t in ipairs(tiers and tiers:GetChildren() or {}) do
		for _, d in ipairs(t:GetChildren()) do
			if d:IsA("BasePart") then table.insert(out, d) end
		end
	end
	return out
end

-- Точка на грядке под лучом из камеры через экранную точку.
local function aim(screen: Vector2): (Vector3?, Instance?)
	local plot = myPlot()
	if not plot then return nil end
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	local ray = cam:ViewportPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = soilParts(plot)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	if not hit then return nil end
	local soil = plot:GetAttribute("SoilTop") or 3.8
	return Vector3.new(hit.Position.X, soil, hit.Position.Z), plot
end

local function tooClose(plot: Instance, at: Vector3): boolean
	if MIN_GAP <= 0 then return false end
	local growing = plot:FindFirstChild("Growing")
	for _, ch in ipairs(growing and growing:GetChildren() or {}) do
		if ch:IsA("BasePart") and ch.Name:sub(1, 7) == "Marker_" then
			if (Vector2.new(ch.Position.X - at.X, ch.Position.Z - at.Z)).Magnitude < MIN_GAP then return true end
		end
	end
	return false
end

local function gardenFull(): boolean
	local snap = State.get()
	return #(snap.garden or {}) >= (snap.slots or 3)
end

----------------------------------------------------------------
-- Призрак
----------------------------------------------------------------
local function speciesEntry(biome: number, slot: number)
	local set = Plants.biomes[biome]
	for _, e in ipairs(set and set.order or {}) do
		if e.slot == slot then return e end
	end
	return nil
end

local function buildGhost(tool: Tool)
	local biome, slot = tool:GetAttribute("Biome"), tool:GetAttribute("Slot")
	local kind = tool:GetAttribute("Kind") or "seed"
	local size = tool:GetAttribute("Size") or 1
	local spec = biome and slot and speciesEntry(biome, slot)
	if not spec then return nil end
	local asPlant = kind == "plant"
	local prev = Plants.Common.detail
	Plants.Common.detail = asPlant and PLANT_DETAIL or 1
	local ok, model = pcall(Plants.build, biome, asPlant and "plants" or "seeds", asPlant and spec.plant or spec.seed)
	Plants.Common.detail = prev
	if not ok or typeof(model) ~= "Instance" then return nil end
	local _, natural = model:GetBoundingBox()
	-- Та же высота, что задаст грядка: растение по лестнице размеров,
	-- семечко — высота шва; насыпь тонет на Sink, как в Garden.settle.
	local sink = model:GetAttribute("Sink") or 0
	local visible = math.max(1, natural.Y - sink)
	local scale
	if asPlant then
		local grow = Config.plantGrow[math.clamp(size, 1, #Config.plantGrow)] or 1
		scale = Config.plantHeight * grow / visible
	else
		scale = math.min(SEED_SCALE, SPROUT_H / visible)
	end
	model:ScaleTo(scale)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
			d.Transparency = math.max(d.Transparency, GHOST_ALPHA)
		elseif d:IsA("PointLight") or d:IsA("ParticleEmitter") then
			d:Destroy()
		end
	end
	local disc = Instance.new("Part")
	disc.Name = "Disc"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.2, DISC, DISC)
	disc.Material = Enum.Material.Neon
	disc.Color = OK_COLOR
	disc.Transparency = 0.6
	disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch = true, false, false, false
	disc.Parent = bin
	model.Name = "Ghost"
	model.Parent = bin
	return { model = model, tool = tool, uid = tool:GetAttribute("Uid"), half = natural.Y * scale / 2 - sink * scale, disc = disc, at = nil }
end

local function dropGhost()
	if ghost then
		ghost.model:Destroy()
		ghost.disc:Destroy()
		ghost = nil
	end
	touchAt = nil
end

local function showGhost(at: Vector3?, plot: Instance?)
	if not ghost then return end
	if not at then
		ghost.at = nil
		ghost.model.Parent = nil
		ghost.disc.Parent = nil
		return
	end
	local bad = tooClose(plot, at) or gardenFull()
	ghost.at = at
	ghost.bad = bad
	ghost.model.Parent = bin
	ghost.disc.Parent = bin
	ghost.model:PivotTo(CFrame.new(at.X, at.Y + ghost.half, at.Z))
	ghost.disc.CFrame = CFrame.new(at.X, at.Y + 0.15, at.Z) * CFrame.Angles(0, 0, math.rad(90))
	ghost.disc.Color = bad and BAD_COLOR or OK_COLOR
end

----------------------------------------------------------------
-- Кто в руках
----------------------------------------------------------------
local busy = false
local function plantAt(at: Vector3)
	if busy or not ghost then return end
	busy = true
	local uid = ghost.uid
	task.spawn(function()
		pcall(function() Net.fn("PlantSeed"):InvokeServer(uid, at) end)
		task.wait(0.3)
		busy = false
	end)
end

-- Отказ без сервера — тостом сверху (владелец: «когда лимит на огороде,
-- пусть сверху пишет, что лимит на посадку»). Раньше клик по красному
-- диску молча ничего не делал.
local function refuse()
	local snap = State.get()
	local full = #(snap.garden or {}) >= (snap.slots or 3)
	local text = full and ("Garden full — %d/%d. Harvest something first"):format(#(snap.garden or {}), snap.slots or 3)
		or "Too close to another plant"
	local gui = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local hud = gui and gui:FindFirstChild("Hud")
	local bus = hud and hud:FindFirstChild("LocalNotify")
	if bus then bus:Fire(text, "bad") end
end

local function onActivated(tool: Tool)
	if not ghost or ghost.tool ~= tool then return end
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		-- Тач: первый тап ставит призрак, второй рядом — сажает.
		local p = UserInputService:GetMouseLocation()
		local at, plot = aim(p)
		if not at then return end
		if touchAt and (touchAt - at).Magnitude < TOUCH_SNAP then
			if ghost.bad then refuse() else plantAt(touchAt) end
			return
		end
		touchAt = at
		showGhost(at, plot)
		return
	end
	if ghost.at and ghost.bad then refuse() elseif ghost.at then plantAt(ghost.at) end
end

local wired: { [Tool]: boolean } = {}
local function watch(tool: Tool)
	if wired[tool] then return end
	wired[tool] = true
	tool.Activated:Connect(function() onActivated(tool) end)
	tool.Destroying:Connect(function() wired[tool] = nil end)
end

local function step()
	local ch = player.Character
	local tool = ch and ch:FindFirstChildOfClass("Tool")
	if not tool or not tool:GetAttribute("Uid") then
		if ghost then dropGhost() end
		return
	end
	if ghost and ghost.tool ~= tool then dropGhost() end
	if not ghost then
		ghost = buildGhost(tool)
		if not ghost then return end
		watch(tool)
	end
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		-- на таче призрак двигается только тапом
		if touchAt then showGhost(touchAt, myPlot()) else showGhost(nil) end
		return
	end
	local at, plot = aim(UserInputService:GetMouseLocation())
	showGhost(at, plot)
end

function Placer.start()
	bin.Parent = workspace
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(step)
		if not ok then warn("[Placer] " .. tostring(err)) end
	end)
end

return Placer
