--!nonstrict
-- Сцена обложки STEAL (26 сентября 2026) — кадр для перерисовки.
--
-- Огород Plot2 (калитка на x −60, смотрит в аллею +X): герой (аватар
-- владельца) выбегает из чужой калитки к камере, над головой в двух руках
-- украденное легендарное Diamond Heart со свечением; за ним из калитки
-- сквозь красные лазеры вылетает хозяин-нуб с битой и злым лицом; в огороде
-- за стеклом растут подсолнух и яблоня. Камера низко в аллее.
--
-- Запуск: копия одним файлом в src/shared/ThumbStealTool.luau, из песочницы
-- loadstring(Source)(). Строит workspace.ThumbStage3, ставит камеру Fixed.
-- Свет места не трогает. CLEAR — внизу файла.
-- marker: scene-steal-v1

local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local out = {}

local old = workspace:FindFirstChild("ThumbStage3")
if old then old:Destroy() end
local stage = Instance.new("Folder"); stage.Name = "ThumbStage3"; stage.Parent = workspace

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
local Rarity = load(RS.Shared.Plants.Rarity)

local plot = workspace.Map.Plots.Plot2
local C = plot:GetAttribute("Center")
local SOIL = plot:GetAttribute("SoilTop") or 3
local GATE_X = C.X + plot:GetAttribute("Width") / 2 -- грань калитки (−60)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = { stage }
local function groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -200, 0), params)
	return hit and hit.Position.Y or 0
end

local function mk(parent, size, cf, color, shape, material)
	local p = Instance.new("Part")
	p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic; p.Anchored = true; p.CanCollide = false; p.CanQuery = false
	p.CastShadow = false; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end

-- растение на грядке: высота по видимой части, низ на SoilTop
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

local function makeRig(desc, name)
	local rig = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	rig.Name = name; rig.Parent = stage
	task.wait(0.6) -- гуманоид пересобирает суставы после парентинга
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
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("BasePart") then d.CastShadow = false end
		if d:IsA("Motor6D") then
			local att = d.Part0 and d.Part0:FindFirstChild(d.Name .. "RigAttachment")
			rig:SetAttribute("C0_" .. d.Name, att and att.CFrame or d.C0)
		end
	end
	local hum = rig:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	return rig
end
local function setrot(rig, name, x, y, z)
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("Motor6D") and d.Name == name then
			local base = rig:GetAttribute("C0_" .. name)
			if base then d.C0 = base * CFrame.Angles(x or 0, y or 0, z or 0) end
		end
	end
end
local function put(rig, pos, yaw)
	rig.HumanoidRootPart.Anchored = true
	rig:PivotTo(CFrame.new(pos.X, 10, pos.Z) * CFrame.Angles(0, yaw, 0))
	task.wait()
	local cf, size = rig:GetBoundingBox()
	rig:PivotTo(rig:GetPivot() + Vector3.new(0, groundAt(pos.X, pos.Z) - (cf.Position.Y - size.Y / 2), 0))
end

-- огород: подсолнух и яблоня за стеклом
grow(1, "Sunflower", 30, Vector3.new(C.X + 30, 0, C.Z + 16), math.rad(80))
grow(1, "AppleTree", 26, Vector3.new(C.X + 20, 0, C.Z - 20), math.rad(120))

-- ГЕРОЙ: выбегает из калитки к камере (+X), обе руки над головой с добычей
local HP = Vector3.new(GATE_X + 12, 0, C.Z - 4)
local hero = makeRig(Players:GetHumanoidDescriptionFromUserId(2545292664), "Hero")
for _, a in ipairs(hero:GetChildren()) do
	if a:IsA("Accessory") and (a.Name == "DemonGodSword" or a.Name == "8BitController") then
		for _, p in ipairs(a:GetDescendants()) do if p:IsA("BasePart") then p.Transparency = 1 end end
	end
end
setrot(hero, "Waist", -0.18, 0.12, 0)
setrot(hero, "RightShoulder", 2.75, 0, 0.35)
setrot(hero, "LeftShoulder", 2.75, 0, -0.35)
setrot(hero, "RightElbow", 0.35, 0, 0)
setrot(hero, "LeftElbow", 0.35, 0, 0)
setrot(hero, "RightHip", 0.9, 0, 0)
setrot(hero, "RightKnee", -0.35, 0, 0)
setrot(hero, "LeftHip", -0.75, 0, 0)
setrot(hero, "LeftKnee", -1.2, 0, 0)
setrot(hero, "Neck", -0.1, 0.35, 0)
put(hero, HP, -math.pi / 2 + math.rad(-18))

-- ДОБЫЧА: Diamond Heart с легендарным свечением над руками
do
	Plants.Common.detail = 1
	local loot = Plants.build(7, "plants", "DiamondHeart")
	Plants.Common.detail = 0.4
	assert(loot, "no DiamondHeart")
	loot.Name = "Loot"; loot.Parent = stage
	local _, s = loot:GetBoundingBox()
	loot:ScaleTo(loot:GetScale() * 9 / s.Y)
	for _, d in ipairs(loot:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false end end
	local mid = (hero.RightHand.Position + hero.LeftHand.Position) / 2
	local cf, s2 = loot:GetBoundingBox()
	loot:PivotTo(loot:GetPivot() + (mid + Vector3.new(0, s2.Y / 2 - 0.6, 0) - cf.Position))
	local pv = loot:GetPivot()
	loot:PivotTo(CFrame.new(pv.Position) * CFrame.Angles(0, math.rad(-70), 0) * (pv - pv.Position))
	pcall(Rarity.apply, loot, "Legendary", { lights = true, rate = 1 })
end

-- ХОЗЯИН-НУБ: вылетает из калитки за героем, бита над головой
local OP = Vector3.new(GATE_X - 1, 0, C.Z + 9)
local owner = makeRig(Instance.new("HumanoidDescription"), "Owner")
for _, p in ipairs(owner:GetDescendants()) do
	if p:IsA("BasePart") then
		local n = p.Name
		if n:find("Torso") then p.Color = Color3.fromRGB(196, 40, 28)
		elseif n:find("Leg") or n:find("Foot") then p.Color = Color3.fromRGB(13, 105, 172)
		elseif n ~= "HumanoidRootPart" then p.Color = Color3.fromRGB(245, 205, 48) end
	end
end
setrot(owner, "Waist", -0.2, 0.1, 0)
setrot(owner, "RightShoulder", 0.25, 0, 2.95)
setrot(owner, "RightElbow", 0.0, 0, -0.35)
setrot(owner, "LeftShoulder", 1.3, 0, 0.3)
setrot(owner, "LeftElbow", 0.3, 0, 0)
setrot(owner, "RightHip", -0.6, 0, 0)
setrot(owner, "RightKnee", -1.0, 0, 0)
setrot(owner, "LeftHip", 0.8, 0, 0)
setrot(owner, "LeftKnee", -0.2, 0, 0)
local toHero = HP - OP
put(owner, OP, math.atan2(-toHero.X, -toHero.Z))
do -- злое лицо и бита
	local face = Instance.new("Model"); face.Name = "OwnerFace"; face.Parent = stage
	local H = owner.Head.CFrame
	for _, sx in ipairs({ -1, 1 }) do
		mk(face, Vector3.new(0.34, 0.34, 0.34), H * CFrame.new(sx * 0.27, 0.06, -0.52), Color3.fromRGB(248, 248, 248), Enum.PartType.Ball)
		mk(face, Vector3.new(0.16, 0.16, 0.16), H * CFrame.new(sx * 0.23, 0.04, -0.67), Color3.fromRGB(20, 20, 20), Enum.PartType.Ball)
		mk(face, Vector3.new(0.36, 0.08, 0.07), H * CFrame.new(sx * 0.27, 0.3, -0.58) * CFrame.Angles(0, 0, sx * 0.55), Color3.fromRGB(35, 25, 15))
	end
	mk(face, Vector3.new(0.42, 0.09, 0.06), H * CFrame.new(0.02, -0.28, -0.6), Color3.fromRGB(20, 20, 20))
	local bat = SS.GearMeshes.bat0:Clone(); bat.Name = "Bat"; bat.Parent = stage
	for _, d in ipairs(bat:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false end end
	if bat:IsA("BasePart") then bat.Anchored = true; bat.CanCollide = false end
	local hand, lower = owner.RightHand, owner.RightLowerArm
	local dir = (hand.Position - lower.Position).Unit
	bat:PivotTo(CFrame.lookAt(hand.Position + dir * 2.2, hand.Position + dir * 10) * CFrame.Angles(-math.pi / 2, 0, 0))
end

-- ЛАЗЕРЫ: красные неоновые копии прутьев калитки (сами прутья места не трогаются)
do
	local n = 0
	for _, b in ipairs(plot.Gate:GetChildren()) do
		if b.Name == "Bar" and b:IsA("BasePart") then
			local l = mk(stage, b.Size * Vector3.new(1.6, 1, 1.6), b.CFrame, Color3.fromRGB(255, 40, 40), b.Shape, Enum.Material.Neon)
			l.Transparency = 0.1; n += 1
		end
	end
	table.insert(out, "lasers " .. n)
end

-- КАМЕРА: низко в аллее, герой справа крупно, калитка с нубом слева за ним
local cam = workspace.CurrentCamera
local pos = Vector3.new(GATE_X + 27, SOIL + 3.0, C.Z - 15)
local look = Vector3.new(GATE_X + 5, SOIL + 8.0, C.Z + 3)
cam.CameraType = Enum.CameraType.Fixed
cam.FieldOfView = 58
cam.CFrame = CFrame.lookAt(pos, look) * CFrame.Angles(0, 0, math.rad(-4))
cam.Focus = CFrame.new(look)
stage:SetAttribute("CamPos", pos); stage:SetAttribute("CamLook", look)
table.insert(out, ("stage %d inst, cam %s -> %s"):format(#stage:GetDescendants(), tostring(pos), tostring(look)))
return table.concat(out, "\n")

--[[ CLEAR:
local s = workspace:FindFirstChild("ThumbStage3"); if s then s:Destroy() end
workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed; workspace.CurrentCamera.FieldOfView = 70
]]
