--!nonstrict
-- Сцена обложки RUN HOME, версия 2 — «герой крупно» (21 сентября 2026).
--
-- Владелец по первой обложке: «надписи норм, сам дизайн не нравится или формат».
-- Первый кадр был снят камерой для ИКОНКИ, поставленной так, чтобы видно было
-- длину локации: герой в пол-кадра справа, половина картинки — пустой пол
-- с норой посередине. У топовых обложек Roblox герой занимает 60–80 % высоты,
-- камера низко и близко, фон — задник, а не пейзаж. Здесь ровно это.
--
-- Запуск: целиком в execute_luau (Edit) на настоящем месте. Сносит старые
-- IconStage/AdStage, строит workspace.IconStage и ставит камеру Fixed —
-- дальше владелец делает Cmd+Shift+4 по вьюпорту. Камера подкручивается
-- отдельным вызовом CAM (внизу файла), снос — CLEAR.
--
-- Что внутри: самурай (аватар владельца, меч и геймпад спрятаны) бежит к базе
-- с семечком сакуры над головой, лозы по ногам, торсу и руке; нуб с битой
-- за левым плечом; три норы с маяками в глубине коридора; свет по методу
-- с devforum (тени выкл, ambient 193) — исходные значения в атрибутах сцены.

local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local out = {}

-- прежняя сцена сначала ВОЗВРАЩАЕТ свет: иначе повторный запуск запоминал
-- уже съёмочные значения как исходные, и CLEAR возвращал не тот свет
-- (26 сентября 2026: исходные Ambient 134,136,148 / Outdoor 168,172,184 /
-- тени вкл пришлось доставать из слепка backup/)
for _, n in ipairs({ "IconStage", "AdStage" }) do
	local o = workspace:FindFirstChild(n)
	if o then
		if o:GetAttribute("L_Ambient") then
			Lighting.GlobalShadows = o:GetAttribute("L_Shadows")
			Lighting.Ambient = o:GetAttribute("L_Ambient")
			Lighting.OutdoorAmbient = o:GetAttribute("L_Outdoor")
		end
		o:Destroy()
	end
end
local stage = Instance.new("Folder"); stage.Name = "IconStage"; stage.Parent = workspace

-- свет: запомнить и выставить съёмочный
stage:SetAttribute("L_Shadows", Lighting.GlobalShadows)
stage:SetAttribute("L_Ambient", Lighting.Ambient)
stage:SetAttribute("L_Outdoor", Lighting.OutdoorAmbient)
Lighting.GlobalShadows = false
Lighting.Ambient = Color3.fromRGB(193, 193, 193)
Lighting.OutdoorAmbient = Color3.fromRGB(193, 193, 193)

-- загрузчик модулей по Source (require в песочнице MCP недоступен)
local cache = {}
local function load(ms)
	if cache[ms] then return cache[ms] end
	local f, err = loadstring(ms.Source); assert(f, tostring(err))
	local env = { script = ms }
	function env.require(m) return load(m) end
	setfenv(f, setmetatable(env, { __index = getfenv() }))
	local r = f(); cache[ms] = r; return r
end
local Config = load(RS.Shared.Config)
local Plants = load(RS.Shared.Plants)
local Burrow = load(RS.Shared.Burrow)

-- точка: середина сакуры (границы из Config — карта ужималась), X с тропы
local zone
for _, z in ipairs(Config.zones) do if z.theme == "sakura" then zone = z end end
local midZ = (zone.z0 + zone.z1) / 2
local px, best = 0, math.huge
for _, s in ipairs(workspace.Map.Path:GetChildren()) do
	if s:IsA("BasePart") and math.abs(s.Position.Z - midZ) < best then best = math.abs(s.Position.Z - midZ); px = s.Position.X end
end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = { stage, workspace.Map.Scenery, workspace.Map.Path }
local function groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -200, 0), params)
	return hit and hit.Position.Y or 0
end
local P = Vector3.new(px, groundAt(px, midZ), midZ)
stage:SetAttribute("P", P)
table.insert(out, ("sakura %s..%s, P=%s"):format(zone.z0, zone.z1, tostring(P)))

local function mk(parent, size, cf, color, shape, material)
	local p = Instance.new("Part")
	p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic; p.Anchored = true; p.CanCollide = false; p.CanQuery = false
	p.CastShadow = false; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end

-- риг: AnimationConstraint → Motor6D, база C0 из RigAttachment в атрибутах
local function makeRig(desc, name)
	local rig = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	rig.Name = name
	-- гуманоид пересобирает суставы уже ПОСЛЕ парентинга (26 сентября 2026:
	-- поза, выставленная сразу, стиралась — герой стоял столбом); сначала
	-- в мир и дать пересобраться, потом переводить и позировать
	rig.Parent = stage
	task.wait(0.6)
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then d:Destroy() end
	end
	for _, d in ipairs(rig:GetDescendants()) do
		if d.ClassName == "AnimationConstraint" then
			local a0, a1 = d.Attachment0, d.Attachment1
			if a0 and a1 then
				local m = Instance.new("Motor6D")
				m.Name = d.Name; m.Part0 = a0.Parent; m.Part1 = a1.Parent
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
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.NameDisplayDistance = 0; hum.HealthDisplayDistance = 0
	end
	rig.Parent = stage
	return rig
end
local function joint(rig, name)
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("Motor6D") and d.Name == name then return d end
	end
end
local function setrot(rig, name, x, y, z)
	local j = joint(rig, name)
	local base = rig:GetAttribute("C0_" .. name)
	if j and base then j.C0 = base * CFrame.Angles(x or 0, y or 0, z or 0) end
end
local function put(rig, pos, yaw)
	rig.HumanoidRootPart.Anchored = false
	rig:PivotTo(CFrame.new(pos.X, 4.3, pos.Z) * CFrame.Angles(0, yaw, 0))
	local cf, size = rig:GetBoundingBox()
	rig:PivotTo(rig:GetPivot() + Vector3.new(0, groundAt(pos.X, pos.Z) - (cf.Position.Y - size.Y / 2), 0))
	rig.HumanoidRootPart.Anchored = true
end

-- ГЕРОЙ: аватар владельца, меч и геймпад спрятаны; бежит к базе (−Z), голова к камере (+X)
local hero = makeRig(Players:GetHumanoidDescriptionFromUserId(2545292664), "Hero")
for _, a in ipairs(hero:GetChildren()) do
	if a:IsA("Accessory") and (a.Name == "DemonGodSword" or a.Name == "8BitController") then
		for _, p in ipairs(a:GetDescendants()) do if p:IsA("BasePart") then p.Transparency = 1 end end
	end
end
setrot(hero, "Waist", -0.25, -0.1, 0)
setrot(hero, "RightShoulder", 2.8, 0, 0.6)
setrot(hero, "RightElbow", 0.15, 0, 0)
setrot(hero, "LeftShoulder", -0.8, 0, -0.15)
setrot(hero, "LeftElbow", 1.1, 0, 0)
setrot(hero, "RightHip", 0.9, 0, 0)
setrot(hero, "RightKnee", -0.35, 0, 0)
setrot(hero, "LeftHip", -0.75, 0, 0)
setrot(hero, "LeftKnee", -1.2, 0, 0)
setrot(hero, "Neck", -0.15, -0.4, 0)
put(hero, P, 0)

-- НУБ: за левым плечом героя (мировой +X — экранное лево), смотрит на героя, бита над головой
local chaser = makeRig(Instance.new("HumanoidDescription"), "Chaser")
for _, p in ipairs(chaser:GetDescendants()) do
	if p:IsA("BasePart") then
		local n = p.Name
		if n:find("Torso") then p.Color = Color3.fromRGB(196, 40, 28)
		elseif n:find("Leg") or n:find("Foot") then p.Color = Color3.fromRGB(13, 105, 172)
		elseif n ~= "HumanoidRootPart" then p.Color = Color3.fromRGB(245, 205, 48) end
	end
end
setrot(chaser, "Waist", -0.2, 0.1, 0)
setrot(chaser, "RightShoulder", 0.25, 0, 2.95)
setrot(chaser, "RightElbow", 0.0, 0, -0.35)
setrot(chaser, "LeftShoulder", 1.1, 0, 0.2)
setrot(chaser, "LeftElbow", 0.5, 0, 0)
setrot(chaser, "RightHip", -0.6, 0, 0)
setrot(chaser, "RightKnee", -1.0, 0, 0)
setrot(chaser, "LeftHip", 0.8, 0, 0)
setrot(chaser, "LeftKnee", -0.2, 0, 0)
setrot(chaser, "Neck", 0.05, 0.1, 0)
local CP = P + Vector3.new(7.5, 0, 8.5)
local toHero = P - CP
put(chaser, CP, math.atan2(-toHero.X, -toHero.Z))
task.wait()

-- злое лицо нуба поверх головы
local face = Instance.new("Model"); face.Name = "ChaserFace"; face.Parent = stage
do
	local H = chaser.Head.CFrame
	local WHITE, BLACK, BROW = Color3.fromRGB(248, 248, 248), Color3.fromRGB(20, 20, 20), Color3.fromRGB(35, 25, 15)
	for _, sx in ipairs({ -1, 1 }) do
		mk(face, Vector3.new(0.34, 0.34, 0.34), H * CFrame.new(sx * 0.27, 0.06, -0.52), WHITE, Enum.PartType.Ball)
		mk(face, Vector3.new(0.16, 0.16, 0.16), H * CFrame.new(sx * 0.27 - sx * 0.04, 0.04, -0.67), BLACK, Enum.PartType.Ball)
		mk(face, Vector3.new(0.36, 0.08, 0.07), H * CFrame.new(sx * 0.27, 0.3, -0.58) * CFrame.Angles(0, 0, sx * 0.55), BROW)
	end
	mk(face, Vector3.new(0.42, 0.09, 0.06), H * CFrame.new(0.02, -0.28, -0.6), BLACK)
end

-- бита продолжает линию поднятой руки
do
	local bat = SS.GearMeshes.bat0:Clone(); bat.Name = "Bat"; bat.Parent = stage
	for _, d in ipairs(bat:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false end end
	if bat:IsA("BasePart") then bat.Anchored = true; bat.CanCollide = false end
	local hand, lower = chaser.RightHand, chaser.RightLowerArm
	local dir = (hand.Position - lower.Position).Unit
	bat:PivotTo(CFrame.lookAt(hand.Position + dir * 2.2, hand.Position + dir * 10) * CFrame.Angles(-math.pi / 2, 0, 0))
end

-- СЕМЕЧКО сакуры («тюльпан») в поднятой руке, подставка спрятана
do
	local seed, err = Plants.build(5, "seeds", "SakuraSeed")
	assert(seed, tostring(err))
	seed.Name = "HeroSeed"; seed.Parent = stage
	local _, s = seed:GetBoundingBox()
	seed:ScaleTo(seed:GetScale() * 4.6 / math.max(s.X, s.Y, s.Z))
	local cf, s2 = seed:GetBoundingBox()
	local bottom = cf.Position.Y - s2.Y / 2
	for _, p in ipairs(seed:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true; p.CanCollide = false
			if p.Position.Y < bottom + 0.8 and math.max(p.Size.X, p.Size.Z) > 2 then p.Transparency = 1 end
		end
	end
	seed:PivotTo(CFrame.new(hero.RightHand.Position + Vector3.new(0.1, 0.1 + s2.Y / 2 - 0.7, -0.2)) * CFrame.Angles(0, math.rad(-40), 0))
	table.insert(out, ("seed %d parts, size %s"):format(#seed:GetDescendants(), tostring(s2)))
end

-- ЛОЗЫ по ногам, торсу и поднятой руке (v3 — тоньше, реже, темнее)
do
	local vines = Instance.new("Model"); vines.Name = "HeroVines"; vines.Parent = stage
	local STEMS = { Color3.fromRGB(30, 92, 34), Color3.fromRGB(40, 112, 40), Color3.fromRGB(26, 80, 30) }
	local LEAVES = { Color3.fromRGB(62, 160, 52), Color3.fromRGB(78, 178, 60), Color3.fromRGB(52, 140, 46) }
	local rng = Random.new(11)
	local count = 0
	local function leaf(at, dir, size)
		local l = mk(vines, Vector3.new(size, 0.06, size * 0.5), CFrame.lookAt(at + dir * size * 0.45, at + dir * 5) * CFrame.Angles(rng:NextNumber(-0.5, 0.2), 0, rng:NextNumber(-0.7, 0.7)), LEAVES[rng:NextInteger(1, 3)])
		mk(vines, Vector3.new(size * 0.85, 0.075, 0.05), l.CFrame * CFrame.new(0, 0.015, 0), Color3.fromRGB(120, 200, 100))
		count += 2
	end
	local function strand(pts, thick, leafEvery, axisFn)
		local col = STEMS[rng:NextInteger(1, 3)]
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local t = thick * (1 - 0.3 * (i / #pts))
			mk(vines, Vector3.new((b - a).Magnitude + 0.05, t, t), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), col, Enum.PartType.Cylinder)
			mk(vines, Vector3.new(t, t, t), CFrame.new(a), col, Enum.PartType.Ball)
			count += 2
			if i % leafEvery == 0 and axisFn then
				leaf(a, ((a - axisFn(i)).Unit + Vector3.new(0, 0.35, 0)).Unit, rng:NextNumber(0.45, 0.7))
			end
		end
	end
	local function wrap(part, turns, margin, phase, thick, leafEvery)
		local len = part.Size.Y
		local radius = math.max(part.Size.X, part.Size.Z) / 2 + margin
		local n = math.max(8, math.floor(turns * 12))
		local pts, axis = {}, {}
		for i = 0, n do
			local t = i / n
			local ang = phase + t * turns * 2 * math.pi
			pts[#pts + 1] = part.CFrame:PointToWorldSpace(Vector3.new(math.cos(ang) * radius, -len / 2 + t * len, math.sin(ang) * radius))
			axis[#axis + 1] = part.CFrame:PointToWorldSpace(Vector3.new(0, -len / 2 + t * len, 0))
		end
		strand(pts, thick, leafEvery, function(i) return axis[i] end)
	end
	for _, ln in ipairs({ "LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg" }) do
		wrap(hero[ln], 1.5, 0.3, rng:NextNumber(0, 6), 0.2, 4)
	end
	wrap(hero.LowerTorso, 1.1, 0.5, 0.3, 0.22, 3)
	wrap(hero.UpperTorso, 1.3, 0.62, 2.4, 0.2, 3)
	wrap(hero.RightUpperArm, 1.2, 0.3, 1.0, 0.17, 4)
	wrap(hero.RightLowerArm, 0.9, 0.26, 2.2, 0.14, 4)
	local function sprout(at, dir)
		local top = at + dir * 0.8
		mk(vines, Vector3.new(0.8, 0.12, 0.12), CFrame.lookAt((at + top) / 2, top) * CFrame.Angles(0, math.pi / 2, 0), STEMS[1], Enum.PartType.Cylinder)
		leaf(top, (dir + Vector3.new(0.6, 0, 0)).Unit, 0.55)
		leaf(top, (dir + Vector3.new(-0.6, 0, 0.2)).Unit, 0.5)
		count += 1
	end
	sprout(hero.LeftUpperArm.CFrame:PointToWorldSpace(Vector3.new(-0.2, hero.LeftUpperArm.Size.Y / 2 + 0.5, 0)), Vector3.new(-0.3, 1, 0).Unit)
	sprout(hero.UpperTorso.CFrame:PointToWorldSpace(Vector3.new(0.5, hero.UpperTorso.Size.Y / 2 + 0.6, 0.4)), Vector3.new(0.4, 1, 0.2).Unit)
	table.insert(out, "vines parts=" .. count)
end

-- НОРЫ с маяками в глубине коридора: золотая, белая, синяя (цвет = редкость)
do
	local burrows = Instance.new("Folder"); burrows.Name = "Burrows"; burrows.Parent = stage
	local specs = {
		{ 12, 24, 6.0, Color3.fromRGB(240, 194, 30) },
		{ -13, 42, 4.4, Color3.fromRGB(255, 255, 255) },
		{ -20, 64, 8.7, Color3.fromRGB(90, 140, 255) },
		{ 24, 78, 12, Color3.fromRGB(190, 90, 255) },
		{ -32, 96, 16, Color3.fromRGB(240, 194, 30) },
	}
	for i, sp in ipairs(specs) do
		local x, z = P.X + sp[1], P.Z + sp[2]
		local m = Burrow.build(sp[3], 100 + i, nil, true, "sakura_tsukubai")
		m.Parent = burrows
		Burrow.move(m, 0, 0, x, groundAt(x, z), z, i * 1.1)
		pcall(Burrow.glow, m, sp[4]); pcall(Burrow.tint, m, sp[4], false)
		if i == 3 or i == 5 then pcall(Burrow.mark, m) end -- радуга мутации
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false end end
	end
end

-- КАМЕРА: низко и близко, спереди-справа, герой на правой трети, коридор уходит в точку
local cam = workspace.CurrentCamera
local pos = P + Vector3.new(4.5, 3.2, -13.5)
local look = P + Vector3.new(-1.5, 7.0, 8)
local roll = math.rad(-5)
cam.CameraType = Enum.CameraType.Fixed
cam.FieldOfView = 62
cam.CFrame = CFrame.lookAt(pos, look) * CFrame.Angles(0, 0, roll)
cam.Focus = CFrame.new(look)
stage:SetAttribute("CamPos", pos); stage:SetAttribute("CamLook", look); stage:SetAttribute("CamRoll", roll)
table.insert(out, ("stage %d instances, cam %s → %s"):format(#stage:GetDescendants(), tostring(pos), tostring(look)))
return table.concat(out, "\n")

--[[ CAM — подкрутить кадр (dx,dy,dz — камера от P; lx,ly,lz — куда смотрит; крен в градусах; FOV):
local stage = workspace.IconStage; local P = stage:GetAttribute("P"); local cam = workspace.CurrentCamera
local pos, look, roll = P + Vector3.new(3.0, 3.0, -9.0), P + Vector3.new(-1.2, 4.8, 8), math.rad(-5)
cam.CameraType = Enum.CameraType.Fixed; cam.FieldOfView = 70
cam.CFrame = CFrame.lookAt(pos, look) * CFrame.Angles(0, 0, roll); cam.Focus = CFrame.new(look)
stage:SetAttribute("CamPos", pos); stage:SetAttribute("CamLook", look); stage:SetAttribute("CamRoll", roll)

CLEAR — снести сцену и вернуть свет:
local L = game:GetService("Lighting"); local s = workspace:FindFirstChild("IconStage")
if s then
	L.GlobalShadows = s:GetAttribute("L_Shadows"); L.Ambient = s:GetAttribute("L_Ambient"); L.OutdoorAmbient = s:GetAttribute("L_Outdoor")
	s:Destroy()
end
workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed; workspace.CurrentCamera.FieldOfView = 70
]]
