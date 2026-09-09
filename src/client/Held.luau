--!nonstrict
-- Всё, что игрок держит в руках, рисуется здесь, на клиенте.
--
-- Почему не на сервере. Сервер строил модель, приваривал её к торсу и каждые
-- 0.2 секунды переписывал CFrame ростка. Запись CFrame детали, входящей
-- в физическую сборку персонажа, тянет за собой всю сборку — а сервер пишет
-- её от своей, отставшей на пинг, позиции. Игрока раз за разом отбрасывало
-- назад, к месту, где он подобрал семечко. Лечится это не подкруткой, а тем,
-- что косметика вообще не попадает в физику: детали заякорены, живут только
-- на этом клиенте и каждый кадр ставятся по торсу.
--
-- Что рисуем:
--   * ношу в руках — по атрибутам персонажа, которые ставит сервер
--   * экипированный предмет — по Tool, лежащему в персонаже
-- Оба случая видны и на своём персонаже, и на чужих.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Plants = require(ReplicatedStorage.Shared.Plants)

local Held = {}

local CARRY_SIZE = 3.0
local ITEM_SIZE = { seed = 2.8, plant = 4.6 }
local DETAIL = 0.35
local MAX_PARTS = 14
-- Перед грудью на высоте ладоней. Выше — закрывает плечо и обзор, ниже —
-- бьёт по коленям.
local OFFSET = CFrame.new(0, -1.05, -2.2)

-- character -> { model, key, shoot, base, gui, label }
local shown: { [Model]: any } = {}

local function torsoOf(character: Model): BasePart?
	return (character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")) :: BasePart?
end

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
	trim(model, MAX_PARTS)

	model.Parent = workspace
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
end

----------------------------------------------------------------
-- Что персонаж должен показывать прямо сейчас
----------------------------------------------------------------
-- Ноша в руках важнее экипированного предмета: пока несёшь семечко из
-- коридора, руки заняты, и достать что-то другое нельзя.
local function wanted(character: Model)
	local biome = character:GetAttribute("CarryBiome")
	local slot = character:GetAttribute("CarrySlot")
	if biome and slot then
		return { kind = "seed", biome = biome, slot = slot, size = CARRY_SIZE, carry = true }
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("Kind") then
		local k = tool:GetAttribute("Kind")
		return {
			kind = k, biome = tool:GetAttribute("Biome"), slot = tool:GetAttribute("Slot"),
			size = ITEM_SIZE[k] or 3.2, carry = false,
		}
	end
	return nil
end

local function keyOf(w): string
	if not w then return "" end
	return ("%s:%d:%d:%s"):format(w.kind, w.biome, w.slot, tostring(w.carry))
end

local function ensure(character: Model)
	local w = wanted(character)
	local slot = shown[character]
	local key = keyOf(w)
	if slot and slot.key == key then return end
	clear(character)
	if not w then return end

	local model = build(w.kind, w.biome, w.slot, w.size)
	if not model then return end
	model.Name = "HeldVisual"
	shown[character] = { model = model, key = key, carry = w.carry }

	if w.carry then
		-- Росток и часы. Растут на месте: CFrame ставится тем же кадровым
		-- циклом, что и вся модель, поэтому дёргать нечего.
		local base = model:FindFirstChildWhichIsA("BasePart", true)
		local shoot = Instance.new("Part")
		shoot.Name = "Shoot"
		shoot.Size = Vector3.new(0.22, 0.4, 0.22)
		shoot.Color = Color3.fromRGB(126, 208, 96)
		shoot.Material = Enum.Material.Grass
		shoot.Anchored, shoot.CanCollide, shoot.CanQuery, shoot.CastShadow = true, false, false, false
		shoot.Parent = model
		shown[character].shoot = shoot
		shown[character].base = base

		local gui = Instance.new("BillboardGui")
		gui.Name = "CarryClock"
		gui.Size = UDim2.fromOffset(170, 40)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0)
		gui.AlwaysOnTop = true
		gui.MaxDistance = 140
		gui.Adornee = torsoOf(character)
		gui.Parent = character
		local lbl = Instance.new("TextLabel")
		lbl.Size, lbl.BackgroundTransparency, lbl.TextScaled = UDim2.fromScale(1, 1), 1, true
		lbl.Font, lbl.TextColor3 = Enum.Font.FredokaOne, Color3.new(1, 1, 1)
		lbl.Parent = gui
		local st = Instance.new("UIStroke")
		st.Thickness, st.Color = 3, Color3.fromRGB(8, 12, 18)
		st.Parent = lbl
		shown[character].gui, shown[character].label = gui, lbl
	end
end

----------------------------------------------------------------
-- Кадровый цикл
----------------------------------------------------------------
local function step()
	local now = workspace:GetServerTimeNow()
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character and character.Parent then
			ensure(character)
			local slot = shown[character]
			local torso = slot and torsoOf(character)
			if slot and torso then
				slot.model:PivotTo(torso.CFrame * OFFSET)
				if slot.carry then
					local ends = character:GetAttribute("CarrySproutAt")
					local life = character:GetAttribute("CarryLife") or 1
					local left = ends and (ends - now) or 0
					local t = math.clamp(1 - left / math.max(1, life), 0, 1)
					if slot.shoot and slot.base then
						local h = 0.4 + t * 3.2
						slot.shoot.Size = Vector3.new(0.22 + t * 0.16, h, 0.22 + t * 0.16)
						slot.shoot.CFrame = slot.base.CFrame * CFrame.new(0, 1.5 + h / 2, 0)
					end
					if slot.label then
						local s = math.max(0, math.floor(left))
						slot.label.Text = s >= 60 and ("%dm %02ds"):format(s // 60, s % 60) or ("%ds"):format(s)
						slot.label.TextColor3 = left < life * 0.25
							and Color3.fromRGB(238, 110, 110) or Color3.new(1, 1, 1)
					end
				end
			end
		end
	end
	-- прибираем за теми, кого уже нет
	for character in pairs(shown) do
		if not character.Parent then clear(character) end
	end
end

function Held.start()
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(step)
		if not ok then warn("[Held] " .. tostring(err)) end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if player.Character then clear(player.Character) end
	end)
end

return Held
