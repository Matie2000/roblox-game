--!nonstrict
-- Сцены рекламы, второй заход (27 сентября 2026; владелец: «мутации на
-- первой локации так себе — сделай на презентабельной; от маленького
-- к большому — прикольно, но деревья поинтереснее и игрока посередине»).
--
--   mut  — локация сакуры: дугой шесть розовых сакур (medium), на каждой
--          своя мутация, от Golden слева до Shadow справа; герой в центре
--          перед дугой радуется
--   size — небо: Tree of Life (с нарядом dressTree) пяти размеров в один
--          ряд от крошечного слева к колоссальному справа, герой крупно
--          в центре перед рядом
--
-- Запуск: копия одним файлом в src/shared/AdsTool.luau, из песочницы
-- loadstring(Source)()(which). Строит workspace.AdStage2, камеру Fixed.

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local cache = {}
local function load(ms)
	if cache[ms] then return cache[ms] end
	local f, err = loadstring(ms.Source); assert(f, tostring(err))
	local env = { script = ms }
	function env.require(m) return load(m) end
	setfenv(f, setmetatable(env, { __index = getfenv() }))
	local r = f(); cache[ms] = r; return r
end

return function(which)
	local out = {}
	local Plants = load(RS.Shared.Plants)
	local Mutate = load(RS.Shared.Plants.Mutate)
	local Config = load(RS.Shared.Config)

	local old = workspace:FindFirstChild("AdStage2")
	if old then old:Destroy() end
	local stage = Instance.new("Folder"); stage.Name = "AdStage2"; stage.Parent = workspace

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Map.Ground }
	local function groundY(x, z)
		local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
		return hit and hit.Position.Y or 0
	end

	-- растение в игровой высоте (по видимой части, как Garden), лицом к yaw
	local function grow(biome, slot, name, size, x, z, yaw)
		Plants.Common.detail = 1
		local m = Plants.build(biome, "plants", name)
		Plants.Common.detail = 0.4
		assert(m, "no plant " .. name)
		m.Parent = stage
		local H = Config.plantHeight * Config.growFor(size, biome, slot)
		local _, sz = m:GetBoundingBox()
		local sink = m:GetAttribute("Sink") or 0
		local s = H / math.max(1, sz.Y - sink)
		m:ScaleTo(s)
		local pv = m:GetPivot()
		m:PivotTo(CFrame.new(pv.Position) * CFrame.Angles(0, yaw or 0, 0) * (pv - pv.Position))
		local gy = groundY(x, z)
		local cf, s2 = m:GetBoundingBox()
		m:PivotTo(m:GetPivot() + Vector3.new(x - cf.X, gy - sink * s - (cf.Y - s2.Y / 2), z - cf.Z))
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false end
		end
		return m, H, Config.plantGrow[size]
	end

	-- герой: аватар владельца, руки вверх
	local function hero(x, z, faceTo)
		local rig = Players:CreateHumanoidModelFromDescription(Players:GetHumanoidDescriptionFromUserId(2545292664), Enum.HumanoidRigType.R15)
		rig.Name = "Hero"; rig.Parent = stage
		task.wait(0.6)
		for _, d in ipairs(rig:GetDescendants()) do if d:IsA("LuaSourceContainer") then d:Destroy() end end
		for _, d in ipairs(rig:GetDescendants()) do
			if d.ClassName == "AnimationConstraint" then
				local a0, a1 = d.Attachment0, d.Attachment1
				if a0 and a1 then
					local mo = Instance.new("Motor6D"); mo.Name = d.Name; mo.Part0 = a0.Parent; mo.Part1 = a1.Parent
					mo.C0 = a0.CFrame; mo.C1 = a1.CFrame; mo.Parent = a1.Parent
				end
				d:Destroy()
			end
		end
		for _, a in ipairs(rig:GetChildren()) do
			if a:IsA("Accessory") and (a.Name == "DemonGodSword" or a.Name == "8BitController") then
				for _, p in ipairs(a:GetDescendants()) do if p:IsA("BasePart") then p.Transparency = 1 end end
			end
		end
		rig:FindFirstChildOfClass("Humanoid").DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		local function setrot(name, rx, ry, rz)
			for _, d in ipairs(rig:GetDescendants()) do
				if d:IsA("Motor6D") and d.Name == name then
					local att = d.Part0 and d.Part0:FindFirstChild(name .. "RigAttachment")
					d.C0 = (att and att.CFrame or d.C0) * CFrame.Angles(rx or 0, ry or 0, rz or 0)
				end
			end
		end
		setrot("RightShoulder", 2.7, 0, 0.55)
		setrot("LeftShoulder", 2.7, 0, -0.55)
		setrot("RightElbow", 0.35, 0, 0)
		setrot("LeftElbow", 0.35, 0, 0)
		setrot("Neck", 0.3, 0, 0)
		setrot("RightHip", 0.15, 0, 0.12)
		setrot("LeftHip", -0.1, 0, -0.12)
		rig.HumanoidRootPart.Anchored = true
		local dir = ((faceTo - Vector3.new(x, 0, z)) * Vector3.new(1, 0, 1)).Unit
		rig:PivotTo(CFrame.new(x, groundY(x, z) + 10, z) * CFrame.Angles(0, math.atan2(-dir.X, -dir.Z), 0))
		task.wait()
		local cf, size = rig:GetBoundingBox()
		rig:PivotTo(rig:GetPivot() + Vector3.new(0, groundY(x, z) - (cf.Position.Y - size.Y / 2), 0))
		for _, d in ipairs(rig:GetDescendants()) do if d:IsA("BasePart") then d.CastShadow = false end end
		return rig
	end

	local cam = workspace.CurrentCamera
	local function shoot(pos, tgt)
		cam.CameraType = Enum.CameraType.Fixed
		cam.FieldOfView = 70
		cam.CFrame = CFrame.lookAt(pos, tgt)
		cam.Focus = CFrame.new(tgt)
		stage:SetAttribute("CamPos", pos); stage:SetAttribute("CamLook", tgt)
	end

	if which == "mut" then
		local zone = Config.zones[5]
		local zc = zone.z0 + (zone.z1 - zone.z0) * 0.55
		local muts = { "golden", "molten", "diamond", "plasma", "radioactive", "shadow" }
		-- дуга: центр перед камерой, деревья от левого края к правому
		local centre = Vector3.new(0, 0, zc)
		local R = 78
		for i, id in ipairs(muts) do
			local a = math.rad(-58 + (i - 1) * (116 / 5))
			local x, z = centre.X - math.sin(a) * R, centre.Z + math.cos(a) * R * 0.55
			local m, _, rate = grow(5, 2, "SakuraTree", 3, x, z, math.rad(180) + a)
			pcall(Mutate.apply, m, id, { lights = true, rate = rate, pool = true })
		end
		local camPos = Vector3.new(0, groundY(0, zc - 70) + 9, zc - 70)
		hero(0, zc - 34, camPos)
		shoot(camPos, Vector3.new(0, groundY(0, zc) + 22, zc + 10))
		table.insert(out, ("mut zone z %.0f"):format(zc))
	elseif which == "size" then
		-- небесные острова: светлая трава; Tree of Life (легендарка неба)
		-- от крошечного до колоссального (104) по диагонали слева направо
		local zone = Config.zones[10]
		local zc = zone.z0 + (zone.z1 - zone.z0) * 0.4
		-- ОДИН РЯД на одной глубине: иначе перспектива съедает разницу
		-- (крупное стоит дальше и кажется таким же)
		local row = zc + 40
		-- камера смотрит по +Z, поэтому +X мира — ЛЕВЫЙ край кадра:
		-- крошечное на +X (слева), колоссальное на −X (справа)
		local xs = { 112, 88, 56, 2, -80 }
		for size, x in ipairs(xs) do
			grow(10, 8, "TreeOfLife", size, x, row, math.rad(180))
		end
		local camPos = Vector3.new(-4, groundY(-4, row - 130) + 7, row - 130)
		-- герой в 30 студах перед камерой по центру: крупно, внизу кадра
		hero(-4, row - 100, camPos)
		shoot(camPos, Vector3.new(-4, groundY(-4, row) + 42, row))
		table.insert(out, ("size zone z %.0f"):format(zc))
	end
	table.insert(out, ("stage %d inst"):format(#stage:GetDescendants()))
	return table.concat(out, "\n")
end
