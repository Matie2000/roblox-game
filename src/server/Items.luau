--!nonstrict
-- Предметы в инвентаре. Каждое семечко и каждое собранное растение живёт
-- в профиле строкой, а в руках игрока — обычным роблоксовским Tool: его
-- видно в нижней панели, можно достать и убрать, как меч в любой другой игре.
--
-- Держать нужно двумя руками, а готовой анимации у нас нет и загрузить её
-- отсюда нельзя. Поэтому поза складывается через Motor6D: плечи довернуты
-- вперёд, предмет приварен к торсу между ладонями. Выглядит как надо и не
-- требует ни одного загруженного ассета.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Plants = require(ReplicatedStorage.Shared.Plants)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Profile = require(script.Parent.Profile)

local Items = {}

local HELD_SIZE = { seed = 3.2, plant = 5.4 }   -- габарит предмета в руках
local HELD_DETAIL = 0.35                         -- крону в руках режем сильно
-- Потолок деталей в руках. Это не про красоту, а про физику: каждая деталь,
-- приваренная к персонажу, входит в его сборку и считается каждый кадр.
-- На сорока семи деталях персонаж проходил шестнадцать студов вместо
-- шестидесяти двух — то есть буквально вяз на месте. Двенадцать движок
-- не замечает, а силуэт предмета от них не страдает.
local HELD_PARTS = 12

----------------------------------------------------------------
-- Поза «несу двумя руками»
----------------------------------------------------------------
-- Предмет висит перед грудью на высоте ладоней и приварен к торсу: он едет
-- вместе с игроком и читается как ноша, которую несут обеими руками.
--
-- Довернуть сами плечи получается не на всяком персонаже. На старом риге
-- плечо это Motor6D, и его C0 можно крутить; на новом Роблокс перевёл R15
-- на AnimationConstraint, у которого Transform каждый кадр переписывает
-- аниматор — перебить его снаружи нельзя. Настоящая поза рук требует
-- загруженной анимации, а загрузить ассет отсюда невозможно: это делается
-- в редакторе анимаций владельцем места.
--
-- Поэтому: где плечи крутятся — крутим, где нет — предмет всё равно едет
-- перед грудью, и ноша видна. Валиться на новом риге не должно.
local ARMS_R15 = { { "RightUpperArm", "RightShoulder" }, { "LeftUpperArm", "LeftShoulder" } }
local ARMS_R6 = { { "Torso", "Right Shoulder" }, { "Torso", "Left Shoulder" } }

local function joints(character: Model)
	local out = {}
	for _, set in ipairs({ ARMS_R15, ARMS_R6 }) do
		for _, pair in ipairs(set) do
			local limb = character:FindFirstChild(pair[1])
			local motor = limb and limb:FindFirstChild(pair[2])
			if motor and motor:IsA("Motor6D") then table.insert(out, motor) end
		end
		if #out > 0 then break end
	end
	return out
end

-- Исходные позы плеч держим в CFrameValue на самом персонаже: в атрибут
-- CFrame не положишь, а записать уже повёрнутый C0 нельзя — при следующем
-- взятии руки уедут ещё дальше и персонаж сложится пополам.
function Items.pose(character: Model, holding: boolean)
	local motors = joints(character)
	if #motors == 0 then return end
	local rest = character:FindFirstChild("__ArmRest")
	if not rest then
		rest = Instance.new("Folder")
		rest.Name = "__ArmRest"
		rest.Parent = character
		for i, motor in ipairs(motors) do
			local v = Instance.new("CFrameValue")
			v.Name = "J" .. i
			v.Value = motor.C0
			v.Parent = rest
		end
	end
	for i, motor in ipairs(motors) do
		local saved = rest:FindFirstChild("J" .. i)
		if saved then
			motor.C0 = holding
				and (saved.Value * CFrame.Angles(math.rad(-72), 0, math.rad(i == 1 and -12 or 12)))
				or saved.Value
		end
	end
end

----------------------------------------------------------------
-- Модель предмета в руках
----------------------------------------------------------------
local function speciesEntry(biome: number, slot: number)
	local set = Plants.biomes[biome]
	for _, e in ipairs(set and set.order or {}) do
		if e.slot == slot then return e end
	end
	return nil
end

-- Оставляет только самые крупные детали. Силуэт держится на них, а мелочь
-- в трёх студах всё равно не читается — зато каждая стоит кадра физики.
local function trim(model: Model, maxParts: number)
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	if #parts <= maxParts then return end
	table.sort(parts, function(a, b)
		return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
	end)
	for i = maxParts + 1, #parts do
		parts[i]:Destroy()
	end
end

function Items.buildModel(item, scaleTo: number?): Model?
	local spec = speciesEntry(item.biome, item.slot)
	if not spec then return nil end
	local prev = Plants.Common.detail
	Plants.Common.detail = HELD_DETAIL
	local ok, model = pcall(Plants.build, item.biome,
		item.kind == "plant" and "plants" or "seeds",
		item.kind == "plant" and spec.plant or spec.seed)
	Plants.Common.detail = prev
	if not ok or not model then return nil end
	trim(model, HELD_PARTS)

	local target = scaleTo or HELD_SIZE[item.kind] or 3.2
	local _, size = model:GetBoundingBox()
	local widest = math.max(size.X, size.Y, size.Z)
	if widest > 0.01 then
		model.Parent = workspace
		model:ScaleTo(target / widest)
		model.Parent = nil
	end
	return model
end

-- Приваривает модель к торсу перед грудью: между ладонями, а не в одной руке.
--
-- Крепим именно к торсу, а не к HumanoidRootPart. К корневой детали привязан
-- контроллер гуманоида, и всё, что к ней приварено, ломает ему определение
-- пола: персонаж уходит в Freefall и вязнет на месте при живой WalkSpeed.
-- Штатные инструменты и аксессуары по той же причине цепляются к конечностям.
function Items.attach(character: Model, model: Model)
	local root = (character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")) :: BasePart?
	if not root then return end
	local anchorPart = model:FindFirstChildWhichIsA("BasePart", true)
	if not anchorPart then return end
	-- Перед грудью на высоте ладоней. Ниже — предмет бьёт по коленям, выше —
	-- закрывает игроку обзор и своё же лицо.
	model.PrimaryPart = anchorPart
	model:PivotTo(root.CFrame * CFrame.new(0, -0.35, -2.1))
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = p
			weld.Part1 = root
			weld.Parent = p
		end
	end
	model.Parent = character
end

----------------------------------------------------------------
-- Инструменты в инвентаре
----------------------------------------------------------------
local function toolName(item): string
	local info = Seeds.info(item.biome, item.slot, item.mutation)
	local label = info and info.label or "Seed"
	local mut = (item.mutation and item.mutation ~= "none") and (" [" .. Seeds.mutation(item.mutation).label .. "]") or ""
	return (item.kind == "plant" and "🌿 " or "🌱 ") .. label .. mut
end

local function makeTool(player: Player, item): Tool
	local tool = Instance.new("Tool")
	tool.Name = toolName(item)
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool:SetAttribute("Uid", item.uid)
	tool:SetAttribute("Kind", item.kind)
	tool:SetAttribute("Biome", item.biome)
	tool:SetAttribute("Slot", item.slot)
	tool:SetAttribute("Mutation", item.mutation)

	tool.Equipped:Connect(function()
		local character = player.Character
		if not character then return end
		local old = character:FindFirstChild("HeldItem")
		if old then old:Destroy() end
		local model = Items.buildModel(item)
		if model then
			model.Name = "HeldItem"
			Items.attach(character, model)
		end
		Items.pose(character, true)
	end)
	tool.Unequipped:Connect(function()
		local character = player.Character
		if not character then return end
		local old = character:FindFirstChild("HeldItem")
		if old then old:Destroy() end
		Items.pose(character, false)
	end)
	return tool
end

-- Инвентарь пересобирается целиком по списку из профиля. Точечная правка
-- разъезжается: игрок мог выбросить, умереть, перезайти, и Tool-ы перестают
-- соответствовать данным. Пересборка дешевле, чем ловить все эти случаи.
function Items.sync(player: Player)
	local data = Profile.get(player)
	if not data then return end
	local bag = player:FindFirstChildOfClass("Backpack")
	if not bag then return end

	local have = {}
	for _, tool in ipairs(bag:GetChildren()) do
		if tool:IsA("Tool") and tool:GetAttribute("Uid") then
			have[tool:GetAttribute("Uid")] = tool
		end
	end
	local character = player.Character
	local equipped = character and character:FindFirstChildOfClass("Tool")
	if equipped and equipped:GetAttribute("Uid") then
		have[equipped:GetAttribute("Uid")] = equipped
	end

	local want = {}
	for _, item in ipairs(data.items) do
		want[item.uid] = true
		if not have[item.uid] then
			makeTool(player, item).Parent = bag
		end
	end
	for uid, tool in pairs(have) do
		if not want[uid] then tool:Destroy() end
	end
end

----------------------------------------------------------------
-- Операции над списком
----------------------------------------------------------------
function Items.add(player: Player, item): boolean
	local data = Profile.get(player)
	if not data then return false end
	if #data.items >= data.bagSize then return false end
	item.uid = Profile.nextId()
	table.insert(data.items, item)
	Items.sync(player)
	Profile.push(player)
	return true
end

function Items.take(player: Player, uid: number)
	local data = Profile.get(player)
	if not data then return nil end
	for i, item in ipairs(data.items) do
		if item.uid == uid then
			table.remove(data.items, i)
			Items.sync(player)
			Profile.push(player)
			return item
		end
	end
	return nil
end

function Items.equipped(player: Player)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool then return nil end
	local uid = tool:GetAttribute("Uid")
	local data = Profile.get(player)
	if not uid or not data then return nil end
	for _, item in ipairs(data.items) do
		if item.uid == uid then return item end
	end
	return nil
end

function Items.count(player: Player, kind: string?): number
	local data = Profile.get(player)
	if not data then return 0 end
	if not kind then return #data.items end
	local n = 0
	for _, item in ipairs(data.items) do
		if item.kind == kind then n += 1 end
	end
	return n
end

function Items.start()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(character)
			task.wait(0.6)
			Items.pose(character, false)
			Items.sync(player)
		end)
		task.spawn(function()
			Profile.wait(player, 12)
			Items.sync(player)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
end

return Items
