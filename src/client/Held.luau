--!nonstrict
-- Всё, что игрок держит в руках, рисуется здесь, на клиенте.
--
-- Почему не на сервере. Сервер строил модель, приваривал её к торсу и каждые
-- 0.2 секунды переписывал CFrame ростка. Запись CFrame детали, входящей
-- в жёсткую сборку персонажа, не двигает деталь — движок двигает всю сборку,
-- чтобы деталь оказалась там, куда её просят. А сервер считал это «куда»
-- от своей, отставшей на пинг, копии персонажа. Пять раз в секунду игрока
-- авторитетно возвращало туда, где сервер его видел, — то есть к месту, где
-- он подобрал семечко. Лечится это не подкруткой: косметика не должна
-- попадать в физику вообще.
--
-- Поэтому здесь: детали заякорены, лежат в workspace, живут только на этом
-- клиенте и каждый кадр ставятся по торсу. Ни сборки, ни коллизий, ни
-- репликации. Позу рук тоже гнёт клиент — запись Motor6D.C0 наружу не уходит,
-- и каждый сам сгибает руки каждому, кого видит с ношей.
--
-- Что рисуем:
--   * ношу в руках — по атрибутам персонажа, которые ставит сервер
--   * экипированный предмет — по Tool, лежащему в персонаже
--   * проросшее растение, когда игрока оплело
-- Всё это видно и на своём персонаже, и на чужих.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Plants = require(ReplicatedStorage.Shared.Plants)

local Held = {}

local CARRY_SIZE = 3.0
local ITEM_SIZE = { seed = 2.8, plant = 4.6 }
local ROOT_SIZE = 9.0        -- проросшее из-под ног: оно уже взрослое
local ROOT_RISE = 0.9        -- за сколько секунд вылезает
local DETAIL = 0.35
local MAX_PARTS = 14
-- Перед грудью на высоте ладоней. Выше — закрывает плечо и обзор, ниже —
-- бьёт по коленям.
local OFFSET = CFrame.new(0, -1.05, -2.2)

local RED = Color3.fromRGB(238, 110, 110)
local WHITE = Color3.new(1, 1, 1)

-- character -> { model, key, mode, shoot, base, gui, label, half, bornAt }
local shown: { [Model]: any } = {}
-- character -> { { motor, c0 }, ... }
local arms: { [Model]: any } = {}

local bin = Instance.new("Folder")
bin.Name = "HeldVisuals"

----------------------------------------------------------------
-- Поза «несу двумя руками»
----------------------------------------------------------------
-- На новом риге Roblox плечо это AnimationConstraint, чей Transform каждый
-- кадр переписывает аниматор, и снаружи его не перебить. Там это тихо ничего
-- не делает — ноша всё равно едет перед грудью и читается.
local ARMS_R15 = { { "RightUpperArm", "RightShoulder" }, { "LeftUpperArm", "LeftShoulder" } }
local ARMS_R6 = { { "Torso", "Right Shoulder" }, { "Torso", "Left Shoulder" } }

local function motorsOf(character: Model)
	if arms[character] then return arms[character] end
	local out = {}
	for _, set in ipairs({ ARMS_R15, ARMS_R6 }) do
		for _, pair in ipairs(set) do
			local limb = character:FindFirstChild(pair[1])
			local motor = limb and limb:FindFirstChild(pair[2])
			if motor and motor:IsA("Motor6D") then
				table.insert(out, { motor = motor, c0 = motor.C0 })
			end
		end
		if #out > 0 then break end
	end
	-- конечности могли ещё не прийти: пустой список не кешируем
	if #out == 0 then return out end
	arms[character] = out
	return out
end

local function pose(character: Model, holding: boolean)
	for i, j in ipairs(motorsOf(character)) do
		j.motor.C0 = holding
			and (j.c0 * CFrame.Angles(math.rad(-72), 0, math.rad(i == 1 and -12 or 12)))
			or j.c0
	end
end

----------------------------------------------------------------
-- Постройка
----------------------------------------------------------------
local function speciesEntry(biome: number, slot: number)
	local set = Plants.biomes[biome]
	for _, e in ipairs(set and set.order or {}) do
		if e.slot == slot then return e end
	end
	return nil
end

-- Оставляем самые крупные детали: силуэт держится на них, а мелочь в трёх
-- студах не читается и стоит кадра на каждой.
local function trim(model: Model, maxParts: number)
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	if #parts <= maxParts then return end
	table.sort(parts, function(a, b)
		return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
	end)
	for i = maxParts + 1, #parts do parts[i]:Destroy() end
end

local function build(kind: string, biome: number, slot: number, size: number): Model?
	local spec = speciesEntry(biome, slot)
	if not spec then return nil end
	local prev = Plants.Common.detail
	Plants.Common.detail = DETAIL
	local ok, model = pcall(Plants.build, biome,
		kind == "plant" and "plants" or "seeds",
		kind == "plant" and spec.plant or spec.seed)
	Plants.Common.detail = prev
	if not ok or not model then return nil end
	trim(model, kind == "plant" and MAX_PARTS * 2 or MAX_PARTS)

	local _, box = model:GetBoundingBox()
	local widest = math.max(box.X, box.Y, box.Z)
	if widest > 0.01 then model:ScaleTo(size / widest) end

	-- Заякорено и без коллизий: это картинка, а не тело. В сборку персонажа
	-- она не входит, поэтому и не может ничего утянуть.
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
		end
	end
	return model
end

local function clear(character: Model)
	local slot = shown[character]
	if not slot then return end
	if slot.model then slot.model:Destroy() end
	if slot.gui then slot.gui:Destroy() end
	shown[character] = nil
	pose(character, false)
end

----------------------------------------------------------------
-- Что персонаж должен показывать прямо сейчас
----------------------------------------------------------------
-- Порядок важен: оплело — важнее всего, потом ноша, потом инвентарь. Пока
-- несёшь семечко из коридора, руки заняты, и достать что-то другое нельзя.
local function wanted(character: Model)
	local biome = character:GetAttribute("CarryBiome")
	local slot = character:GetAttribute("CarrySlot")
	if biome and slot and character:GetAttribute("Rooted") then
		return { mode = "root", kind = "plant", biome = biome, slot = slot, size = ROOT_SIZE }
	end
	if biome and slot then
		return { mode = "carry", kind = "seed", biome = biome, slot = slot, size = CARRY_SIZE }
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("Kind") then
		local k = tool:GetAttribute("Kind")
		return {
			mode = "item", kind = k,
			biome = tool:GetAttribute("Biome"), slot = tool:GetAttribute("Slot"),
			size = ITEM_SIZE[k] or 3.0,
		}
	end
	return nil
end

local function keyOf(w): string
	if not w then return "" end
	return ("%s:%s:%s:%s"):format(w.mode, w.kind, tostring(w.biome), tostring(w.slot))
end

local function ensure(character: Model)
	local w = wanted(character)
	local key = keyOf(w)
	local slot = shown[character]
	if slot and slot.key == key then return end
	clear(character)
	if not w then return end

	local model = build(w.kind, w.biome, w.slot, w.size)
	-- Запоминаем ключ даже при неудаче. Иначе вид, которого нет в реестре,
	-- заставлял бы строить модель каждый кадр — гарантированный фриз.
	if not model then
		shown[character] = { key = key, mode = w.mode }
		return
	end
	model.Name = "HeldVisual"
	model.Parent = bin
	local _, box = model:GetBoundingBox()

	slot = { model = model, key = key, mode = w.mode, half = box.Y / 2, bornAt = os.clock() }
	shown[character] = slot
	pose(character, w.mode ~= "root")

	if w.mode == "carry" or w.mode == "root" then
		local gui = Instance.new("BillboardGui")
		gui.Name = "CarryClock"
		gui.Size = UDim2.fromOffset(190, 40)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0)
		gui.AlwaysOnTop = true
		gui.MaxDistance = 160
		gui.Adornee = character:FindFirstChild("HumanoidRootPart")
		gui.Parent = character
		local lbl = Instance.new("TextLabel")
		lbl.Size, lbl.BackgroundTransparency, lbl.TextScaled = UDim2.fromScale(1, 1), 1, true
		lbl.Font, lbl.TextColor3 = Enum.Font.FredokaOne, WHITE
		lbl.Parent = gui
		local st = Instance.new("UIStroke")
		st.Thickness, st.Color = 3, Color3.fromRGB(8, 12, 18)
		st.Parent = lbl
		slot.gui, slot.label = gui, lbl
	end

	if w.mode == "carry" then
		-- Росток из семечка: он же часы, которые видно без интерфейса.
		local base = model:FindFirstChildWhichIsA("BasePart", true)
		local shoot = Instance.new("Part")
		shoot.Name = "Shoot"
		shoot.Size = Vector3.new(0.22, 0.4, 0.22)
		shoot.Color = Color3.fromRGB(126, 208, 96)
		shoot.Material = Enum.Material.Grass
		shoot.Anchored, shoot.CanCollide, shoot.CanQuery, shoot.CastShadow = true, false, false, false
		shoot.Parent = model
		slot.shoot, slot.base = shoot, base
	end
end

----------------------------------------------------------------
-- Кадровый цикл
----------------------------------------------------------------
local function drawCarry(character: Model, slot, torso: BasePart, now: number)
	local cf = torso.CFrame * OFFSET
	slot.model:PivotTo(cf)
	local ends = character:GetAttribute("CarrySproutAt")
	local life = character:GetAttribute("CarryLife") or 1
	local left = ends and (ends - now) or 0
	local t = math.clamp(1 - left / math.max(1, life), 0, 1)
	if slot.shoot then
		-- Росток растёт от макушки семечка и в его масштабе. Раньше он
		-- ставился от случайной детали модели с абсолютным отступом и вымахал
		-- вдвое выше самого семечка.
		local h = 0.3 + t * 1.3
		slot.shoot.Size = Vector3.new(0.18 + t * 0.12, h, 0.18 + t * 0.12)
		slot.shoot.CFrame = cf * CFrame.new(0, slot.half + h / 2 - 0.15, 0)
	end
	if slot.label then
		local s = math.max(0, math.floor(left))
		slot.label.Text = s >= 60 and ("%dm %02ds"):format(s // 60, s % 60) or ("%ds"):format(s)
		slot.label.TextColor3 = left < life * 0.25 and RED or WHITE
	end
end

-- Проросло: растение лезет из-под ног и разворачивается за девять десятых
-- секунды. Заякорено и без коллизий — сквозь него можно пробежать.
local function drawRoot(character: Model, slot, torso: BasePart, now: number)
	local hum = character:FindFirstChildWhichIsA("Humanoid")
	local feetY = torso.Position.Y - (hum and hum.HipHeight or 2) - torso.Size.Y / 2
	local t = math.clamp((os.clock() - slot.bornAt) / ROOT_RISE, 0, 1)
	local y = feetY + slot.half - slot.half * 2 * (1 - t)
	slot.model:PivotTo(CFrame.new(torso.Position.X, y, torso.Position.Z)
		* CFrame.Angles(0, t * 5.0, 0))
	if slot.label then
		local until_ = character:GetAttribute("RootedUntil")
		local left = until_ and math.max(0, until_ - now) or 0
		slot.label.Text = ("ROOTED  %ds"):format(math.ceil(left))
		slot.label.TextColor3 = RED
	end
end

local function step()
	local now = workspace:GetServerTimeNow()
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character and character.Parent then
			ensure(character)
			local slot = shown[character]
			local torso = slot and slot.model
				and (character:FindFirstChild("UpperTorso")
					or character:FindFirstChild("Torso")
					or character:FindFirstChild("HumanoidRootPart"))
			if slot and slot.model and torso then
				if slot.mode == "root" then
					drawRoot(character, slot, torso, now)
				elseif slot.mode == "carry" then
					drawCarry(character, slot, torso, now)
				else
					slot.model:PivotTo(torso.CFrame * OFFSET)
				end
			end
		end
	end
	for character in pairs(shown) do
		if not character.Parent then
			local s = shown[character]
			if s.model then s.model:Destroy() end
			if s.gui then s.gui:Destroy() end
			shown[character] = nil
			arms[character] = nil
		end
	end
end

function Held.start()
	bin.Parent = workspace
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(step)
		if not ok then warn("[Held] " .. tostring(err)) end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if player.Character then clear(player.Character) end
	end)
end

return Held
