--!nonstrict
-- Сцена обложки GROW GIANT PLANTS (26 сентября 2026).
--
-- Огород Plot4: колоссальная золотая сакура с легендарным свечением
-- и золотой мутацией, рядом обычная яблоня для масштаба, в грядке
-- мелочь; герой (аватар владельца) у калитки радуется, задрав руки,
-- и смотрит на дерево. Камера низко внутри огорода, дерево уходит
-- за верх кадра — «великан».
--
-- Запуск: копия одним файлом в src/shared/ThumbGrowTool.luau, из песочницы
-- loadstring(Source)(). Строит workspace.ThumbStage2, ставит камеру Fixed.
-- Свет общий со сценой RUN HOME (scene-run-home.lua) не трогается.

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local out = {}

local old = workspace:FindFirstChild("ThumbStage2")
if old then old:Destroy() end
local stage = Instance.new("Folder"); stage.Name = "ThumbStage2"; stage.Parent = workspace

local cache = {}
local function load(ms)
	if cache[ms] then return cache[ms] end
	local f, err = loadstring(ms.Source); assert(f, tostring(err))
	local env = { script = ms }
	function env.require(m) return load(m) end
	setfenv(f, setmetatable(env, { __index = getfenv() }))
	local r = f(); cache[ms] = r; return r
end
local Plants = load(RS.Shared.Plants)
local Mutate = load(RS.Shared.Plants.Mutate)
local Rarity = load(RS.Shared.Plants.Rarity)

local plot = workspace.Map.Plots.Plot4
local C = plot:GetAttribute("Center")
local SOIL = plot:GetAttribute("SoilTop") or 3

-- растение: строитель при detail = 1, высота по видимой части (как Garden)
local function grow(biome, name, height, at, yaw)
	Plants.Common.detail = 1
	local m = Plants.build(biome, "plants", name)
	Plants.Common.detail = 0.4
	assert(m, "no plant " .. name)
	m.Parent = stage
	local _, size = m:GetBoundingBox()
	local sink = m:GetAttribute("Sink") or 0
	local scale = height / math.max(1, size.Y - sink)
	m:ScaleTo(m:GetScale() * scale)
	local pv = m:GetPivot()
	m:PivotTo(CFrame.new(pv.Position) * CFrame.Angles(0, yaw or 0, 0) * (pv - pv.Position))
	local cf, s2 = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(at.X - cf.Position.X, (SOIL - sink * scale) - (cf.Position.Y - s2.Y / 2), at.Z - cf.Position.Z))
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false end
	end
	return m
end

-- раскладка от камеры: угол огорода, взгляд по диагонали (d), вправо (r)
local CAM = Vector3.new(C.X - 53, SOIL + 2.6, C.Z - 25)
local d = Vector3.new(0.84, 0, 0.55).Unit
local r = Vector3.new(-d.Z, 0, d.X)
local function at(fwd, right) return CAM + d * fwd + r * right end
local TREE = at(88, -8)
local giant = grow(5, "GoldenSakura", 82, TREE, math.rad(200))
pcall(Rarity.apply, giant, "Legendary", { lights = true, rate = 3.4 })
pcall(Mutate.apply, giant, "golden", { lights = true, rate = 3.4 })
grow(1, "AppleTree", 24, at(50, 27), math.rad(150))
table.insert(out, ("plot %s soil %.1f"):format(tostring(C), SOIL))

-- герой: как в scene-run-home — дать гуманоиду пересобрать суставы,
-- потом AnimationConstraint → Motor6D и поза
local rig = Players:CreateHumanoidModelFromDescription(Players:GetHumanoidDescriptionFromUserId(2545292664), Enum.HumanoidRigType.R15)
rig.Name = "Hero"; rig.Parent = stage
task.wait(0.6)
for _, d in ipairs(rig:GetDescendants()) do if d:IsA("LuaSourceContainer") then d:Destroy() end end
for _, d in ipairs(rig:GetDescendants()) do
	if d.ClassName == "AnimationConstraint" then
		local a0, a1 = d.Attachment0, d.Attachment1
		if a0 and a1 then
			local m = Instance.new("Motor6D"); m.Name = d.Name; m.Part0 = a0.Parent; m.Part1 = a1.Parent
			m.C0 = a0.CFrame; m.C1 = a1.CFrame; m.Parent = a1.Parent
		end
		d:Destroy()
	end
end
for _, a in ipairs(rig:GetChildren()) do
	if a:IsA("Accessory") and (a.Name == "DemonGodSword" or a.Name == "8BitController") then
		for _, p in ipairs(a:GetDescendants()) do if p:IsA("BasePart") then p.Transparency = 1 end end
	end
end
local hum = rig:FindFirstChildOfClass("Humanoid")
hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
local function setrot(name, x, y, z)
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("Motor6D") and d.Name == name then
			local att = d.Part0 and d.Part0:FindFirstChild(name .. "RigAttachment")
			d.C0 = (att and att.CFrame or d.C0) * CFrame.Angles(x or 0, y or 0, z or 0)
		end
	end
end
setrot("RightShoulder", 2.7, 0, 0.55)
setrot("LeftShoulder", 2.7, 0, -0.55)
setrot("RightElbow", 0.35, 0, 0)
setrot("LeftElbow", 0.35, 0, 0)
setrot("Neck", 0.35, 0.25, 0)
setrot("Waist", 0.12, 0.1, 0)
setrot("RightHip", 0.15, 0, 0.12)
setrot("LeftHip", -0.1, 0, -0.12)
setrot("LeftKnee", -0.2, 0, 0)
local HP = at(17, 5)
local look = ((CAM - HP) * Vector3.new(1, 0, 1)).Unit * 0.7 + ((TREE - HP) * Vector3.new(1, 0, 1)).Unit * 0.3
rig.HumanoidRootPart.Anchored = true
rig:PivotTo(CFrame.new(HP.X, 10, HP.Z) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0))
task.wait()
local cf, size = rig:GetBoundingBox()
rig:PivotTo(rig:GetPivot() + Vector3.new(0, SOIL - (cf.Position.Y - size.Y / 2), 0))
for _, d in ipairs(rig:GetDescendants()) do if d:IsA("BasePart") then d.CastShadow = false end end
stage:SetAttribute("HP", HP)

-- камера: низко у калитки, герой в правой трети, дерево слева уходит вверх
local cam = workspace.CurrentCamera
local pos = CAM
local tgt = at(60, 2) + Vector3.new(0, 24, 0)
cam.CameraType = Enum.CameraType.Fixed
cam.FieldOfView = 70
cam.CFrame = CFrame.lookAt(pos, tgt) * CFrame.Angles(0, 0, math.rad(3))
cam.Focus = CFrame.new(tgt)
stage:SetAttribute("CamPos", pos); stage:SetAttribute("CamLook", tgt)
table.insert(out, ("stage %d inst"):format(#stage:GetDescendants()))
return table.concat(out, "\n")
