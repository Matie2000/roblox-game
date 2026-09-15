--!nocheck
-- СЦЕНА ПОД ИКОНКУ ИГРЫ И ЭМБЛЕМУ ГРУППЫ (сентябрь 2026). Владелец: «как
-- на референсе — персонаж несёт нашу солнечную систему; бежит с одной базы
-- на другую, ноги бегут, в руках держит, а за ним игрок с дубинкой».
-- Кадр СНИМАЕТСЯ РУКАМИ: View → Screenshot в Studio (файл в ~/Pictures/Roblox),
-- screen_capture MCP отдаёт картинку только в контекст, файла не делает.
--
-- Что строит (Workspace.IconScene): аватар владельца по UserId в позе бега
-- (корпус вперёд, ноги в шаге, обе руки над головой), над руками —
-- Маленькое солнце (клон Testbed.8_VOLCANO.Secrets.Secret_SolarBloom без
-- насыпи, 9 студов), позади справа — серый чужак с деревянной битой
-- (ServerStorage.GearMeshes.bat0) в замахе; камера впереди, чуть ниже глаз,
-- FOV 60, фон — аллея базы, огороды и крепостная стена.
--
-- Поза без анимаций и без Motor6D: у рига Avatar Joint Upgrade
-- (AnimationConstraint), поэтому каждая часть ставится ПРЯМО В CFrame по
-- аттачментам сустава: child = parentAtt.WorldCFrame * поворот * childAtt⁻¹,
-- плечо → локоть → кисть, бедро → колено → стопа. Аксессуары переставляются
-- по своему аттачменту, который ищется на любой детали (наплечники сидят
-- на руках, не на торсе).
--
-- Консоль Assistant с сентября 2026 в песочнице: require любого модуля
-- запрещён, поэтому здесь нет ни Plants.build, ни GearModels — только
-- клоны готовых моделей из места. Запускать вставкой в консоль целиком
-- (require клона тоже запрещён). Убрать: workspace.IconScene:Destroy().
return function()
	local SS = game.ServerStorage
	local old = workspace:FindFirstChild("IconScene"); if old then old:Destroy() end
	local parked = SS:FindFirstChild("IconScene"); if parked then parked:Destroy() end
	local scene = Instance.new("Folder"); scene.Name = "IconScene"; scene.Parent = workspace

	local function strip(m)
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("LuaSourceContainer") then d:Destroy()
			elseif d:IsA("BasePart") then d.Anchored = true end
		end
	end
	local function att(part, name) return part:FindFirstChild(name) end
	local function joint(rig, parentName, childName, attName, rot)
		local parent, child = rig[parentName], rig[childName]
		local aP, aC = att(parent, attName), att(child, attName)
		child.CFrame = aP.WorldCFrame * rot * aC.CFrame:Inverse()
	end
	local function reattach(rig)
		for _, acc in ipairs(rig:GetChildren()) do
			if acc:IsA("Accessory") then
				local h = acc:FindFirstChild("Handle")
				local a = h and h:FindFirstChildOfClass("Attachment")
				if h and a then
					for _, p in ipairs(rig:GetChildren()) do
						if p:IsA("BasePart") then
							local t = p:FindFirstChild(a.Name)
							if t then h.CFrame = t.WorldCFrame * a.CFrame:Inverse() break end
						end
					end
				end
			end
		end
	end
	local function runPose(rig, cf, lean, armR, armL, elbowR, elbowL, stride)
		rig:PivotTo(cf)
		joint(rig, "HumanoidRootPart", "LowerTorso", "RootRigAttachment", CFrame.Angles(math.rad(-lean), 0, 0))
		joint(rig, "LowerTorso", "UpperTorso", "WaistRigAttachment", CFrame.Angles(math.rad(-4), 0, 0))
		joint(rig, "UpperTorso", "Head", "NeckRigAttachment", CFrame.Angles(math.rad(lean * 0.6), 0, 0))
		joint(rig, "LowerTorso", "RightUpperLeg", "RightHipRigAttachment", CFrame.Angles(math.rad(-stride), 0, 0))
		joint(rig, "RightUpperLeg", "RightLowerLeg", "RightKneeRigAttachment", CFrame.Angles(math.rad(stride * 1.1), 0, 0))
		joint(rig, "RightLowerLeg", "RightFoot", "RightAnkleRigAttachment", CFrame.Angles(math.rad(-10), 0, 0))
		joint(rig, "LowerTorso", "LeftUpperLeg", "LeftHipRigAttachment", CFrame.Angles(math.rad(stride * 0.8), 0, 0))
		joint(rig, "LeftUpperLeg", "LeftLowerLeg", "LeftKneeRigAttachment", CFrame.Angles(math.rad(stride * 0.5), 0, 0))
		joint(rig, "LeftLowerLeg", "LeftFoot", "LeftAnkleRigAttachment", CFrame.Angles(math.rad(15), 0, 0))
		joint(rig, "UpperTorso", "RightUpperArm", "RightShoulderRigAttachment", armR)
		joint(rig, "RightUpperArm", "RightLowerArm", "RightElbowRigAttachment", elbowR)
		joint(rig, "RightLowerArm", "RightHand", "RightWristRigAttachment", CFrame.new())
		joint(rig, "UpperTorso", "LeftUpperArm", "LeftShoulderRigAttachment", armL)
		joint(rig, "LeftUpperArm", "LeftLowerArm", "LeftElbowRigAttachment", elbowL)
		joint(rig, "LeftLowerArm", "LeftHand", "LeftWristRigAttachment", CFrame.new())
		reattach(rig)
	end

	-- герой: бежит к +Z, на камеру
	local hero = game.Players:CreateHumanoidModelFromUserId(2545292664)
	strip(hero); hero.Name = "Hero"; hero.Parent = scene
	runPose(hero, CFrame.new(-6, 4.2, 430) * CFrame.Angles(0, math.rad(200), 0), 12,
		CFrame.Angles(math.rad(-165), 0, math.rad(-14)), CFrame.Angles(math.rad(-165), 0, math.rad(14)),
		CFrame.Angles(math.rad(-14), 0, math.rad(12)), CFrame.Angles(math.rad(-14), 0, math.rad(-12)), 42)

	-- солнце без насыпи (нижние 22 % высоты), 9 студов, над руками
	local sun = workspace.Testbed["8_VOLCANO"].Secrets.Secret_SolarBloom:Clone()
	sun.Name = "Sun"; sun.Parent = scene
	local cf, size = sun:GetBoundingBox()
	local bottom = cf.Position.Y - size.Y / 2
	for _, d in ipairs(sun:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y < bottom + size.Y * 0.22 then d:Destroy() end
	end
	local cf1, size1 = sun:GetBoundingBox()
	sun:ScaleTo(sun:GetScale() * 9 / size1.Y)
	local cf2, size2 = sun:GetBoundingBox()
	local hands = (hero.RightHand.Position + hero.LeftHand.Position) / 2
	sun.WorldPivot = cf2
	sun:PivotTo(CFrame.new(hands + Vector3.new(0, size2.Y / 2 + 0.4, 0)))

	-- чужак с битой: позади справа
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = Color3.fromRGB(245, 205, 48); desc.TorsoColor = Color3.fromRGB(40, 40, 48)
	desc.LeftArmColor = Color3.fromRGB(245, 205, 48); desc.RightArmColor = Color3.fromRGB(245, 205, 48)
	desc.LeftLegColor = Color3.fromRGB(60, 60, 72); desc.RightLegColor = Color3.fromRGB(60, 60, 72)
	local chaser = game.Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	strip(chaser); chaser.Name = "Chaser"; chaser.Parent = scene
	runPose(chaser, CFrame.new(2.5, 4.2, 419) * CFrame.Angles(0, math.rad(212), 0), 16,
		CFrame.Angles(math.rad(-150), 0, math.rad(-35)), CFrame.Angles(math.rad(40), 0, math.rad(10)),
		CFrame.Angles(math.rad(-70), 0, 0), CFrame.Angles(math.rad(-30), 0, 0), 46)
	local batSrc = SS.GearMeshes:FindFirstChild("bat0")
	if batSrc then
		local bat = batSrc:Clone(); bat.Name = "Bat"
		for _, d in ipairs(bat:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false end end
		bat.Parent = scene
		local bcf, bsize = bat:GetBoundingBox()
		bat:ScaleTo(bat:GetScale() * 7.0 / math.max(bsize.X, bsize.Y, bsize.Z))
		local bcf2, bsize2 = bat:GetBoundingBox()
		local long = (bsize2.X >= bsize2.Y and bsize2.X >= bsize2.Z) and "X" or ((bsize2.Y >= bsize2.Z) and "Y" or "Z")
		local rot = long == "X" and CFrame.Angles(0, 0, math.rad(90)) or (long == "Z" and CFrame.Angles(math.rad(90), 0, 0) or CFrame.new())
		bat.WorldPivot = bcf2
		bat:PivotTo(chaser.RightHand.CFrame * CFrame.Angles(math.rad(25), 0, 0) * CFrame.new(0, 2.4, 0) * rot)
	end

	-- камера под кадр; после снимка вернуть Fixed
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 60
	cam.CFrame = CFrame.lookAt(Vector3.new(8, 5.5, 452), Vector3.new(-8, 8.5, 428))
	return "IconScene built; View → Screenshot"
end
