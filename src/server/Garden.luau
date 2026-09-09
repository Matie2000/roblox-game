--!nonstrict
-- Сад: посадка, рост, доход и сбор.
--
-- Сажать можно в любой точке открытого яруса — фиксированных лунок нет.
-- Сервер проверяет три вещи: точка внутри твоего яруса, ярус открыт, и рядом
-- не стоит другое растение. Клиент присылает только «хочу посадить»: свои
-- координаты он не передаёт, их берут с персонажа, иначе посадить можно было
-- бы куда угодно с подделанного клиента.
--
-- Пока растёт — в земле лежит модель семечка, созрело — на её месте вырастает
-- растение. Над каждым висит табличка с остатком времени или ценой.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Plants = require(ReplicatedStorage.Shared.Plants)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Profile = require(script.Parent.Profile)
local Plots = require(script.Parent.Plots)
local Items = require(script.Parent.Items)
local Carry = require(script.Parent.Carry)

local Garden = {}

local MIN_GAP = 20          -- между растениями, чтобы кроны не влезали друг в друга
local SEED_SCALE = 0.42     -- насколько ужимается семечко, пока лежит в грядке
local PLANT_SCALE = 0.44    -- взрослое растение: в полный рост яблоня 58 студов
-- Потолок по высоте. Одной доли мало: яблоня в полный рост 58 студов, а
-- сердце огня 177, и на той же доле оно вымахивает выше стены коридора.
-- Грядка не должна упираться в небо, поэтому крупные виды ужимаются сильнее.
local PLANT_MAX_H = 24
local SEED_MAX_H = 9
local PLANT_DETAIL = 0.5    -- вдвое меньше долек в кроне, силуэт тот же
local SEED_FROM = 0.35      -- с какой доли начинает подрастать семечко
local RIPE_FROM = 0.30      -- и только что созревшее растение
local RIPE_GROW = 5         -- за сколько секунд растение разворачивается
local TICK = 1

-- entryId -> { model, ready, player }
local grown: { [number]: any } = {}

local function notify(player: Player, text: string, tone: string?)
	Net.event("Notify"):FireClient(player, text, tone or "info")
end

local function entryOf(biome: number, slot: number)
	local set = Plants.biomes[biome]
	for _, e in ipairs(set and set.order or {}) do
		if e.slot == slot then return e end
	end
	return nil
end

local function growFolder(plot: Instance): Folder
	local f = plot:FindFirstChild("Growing")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Growing"
		f.Parent = plot
	end
	return f
end

----------------------------------------------------------------
-- Табличка над растением
----------------------------------------------------------------
local function tag(model: Model, height: number): TextLabel?
	local anchor = model:FindFirstChildWhichIsA("BasePart", true)
	if not anchor then return nil end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = UDim2.fromOffset(190, 44)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 200
	gui.Parent = anchor
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextScaled = true
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.Text = ""
	lbl.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(8, 12, 18)
	stroke.Parent = lbl
	return lbl
end

local function modelHeight(model: Model): number
	local _, size = model:GetBoundingBox()
	return size.Y
end

----------------------------------------------------------------
-- Построить то, что стоит в земле сейчас
----------------------------------------------------------------
local function place(player: Player, entry, ripe: boolean)
	local plot = Plots.of(player)
	if not plot then return end
	local spec = entryOf(entry.biome, entry.slot)
	if not spec then return end

	local old = grown[entry.id]
	if old then
		if old.model then old.model:Destroy() end
		if old.anchor then old.anchor:Destroy() end
	end

	-- Плотность крон срезается вдвое только для грядки: на стенде модели
	-- остаются в полном виде. Рычаг возвращается сразу, даже если постройка
	-- упала, иначе он испортит следующую модель.
	local prevDetail = Plants.Common.detail
	Plants.Common.detail = ripe and PLANT_DETAIL or 1
	local okBuild, model = pcall(Plants.build, entry.biome, ripe and "plants" or "seeds", ripe and spec.plant or spec.seed)
	Plants.Common.detail = prevDetail
	if not okBuild or not model then return end
	model.Name = ("Grown_%d"):format(entry.id)
	model:SetAttribute("EntryId", entry.id)
	model:SetAttribute("Owner", player.UserId)
	model.Parent = growFolder(plot)

	-- Стартовый масштаб: только что посаженное семечко почти невидимо и
	-- подрастает по ходу, только что созревшее растение выскакивает из земли
	-- маленьким и разворачивается за несколько секунд.
	local _, natural = model:GetBoundingBox()
	local cap = (ripe and PLANT_MAX_H or SEED_MAX_H) / math.max(1, natural.Y)
	local base = math.min(ripe and PLANT_SCALE or SEED_SCALE, cap)

	local soilY = entry.y or 4
	-- Ставим по габаритной коробке: PivotTo двигает опорную деталь, и модель
	-- повисает в воздухе, если опорная не в самом низу.
	local function settle(scale: number)
		model:ScaleTo(scale)
		model:PivotTo(CFrame.new(entry.x, soilY + natural.Y * scale / 2, entry.z))
	end
	settle(base * (ripe and RIPE_FROM or SEED_FROM))

	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
		end
	end

	local label = tag(model, modelHeight(model) * 0.58 + 2.5)
	local info = Seeds.info(entry.biome, entry.slot, entry.mutation)

	-- Якорь подсказки живёт СНАРУЖИ модели. Внутри его таскает ScaleTo: на
	-- сердце огня с масштабом 0.14 он улетал на двадцать студов под землю,
	-- и урожай нельзя было собрать — до подсказки не дотягивались.
	local anchor
	if ripe then
		anchor = Instance.new("Part")
		anchor.Name = ("Prompt_%d"):format(entry.id)
		anchor.Size = Vector3.new(1, 1, 1)
		anchor.CFrame = CFrame.new(entry.x, soilY + 3, entry.z)
		anchor.Anchored, anchor.CanCollide, anchor.CanQuery = true, false, false
		anchor.Transparency = 1
		anchor.Parent = growFolder(plot)
		local prompt
		prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Harvest"
		prompt.ObjectText = ("%s  $%d"):format(info and info.label or "Plant", info and info.sell or 0)
		prompt.HoldDuration = 0.5
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = anchor
		prompt.Triggered:Connect(function(who)
			if who ~= player then return end
			Garden.harvest(player, entry.id)
		end)
	end

	grown[entry.id] = {
		model = model, anchor = anchor, ready = ripe, label = label, player = player,
		base = base, natural = natural.Y, soilY = soilY, settle = settle,
		entry = entry, ripeAt = ripe and os.clock() or nil, scale = -1,
	}
end

----------------------------------------------------------------
-- Посадка
----------------------------------------------------------------
-- Сажается то, что сейчас в руках. Не «первое из рюкзака»: у игрока может
-- лежать полсотни семечек, и выбирать за него — значит закопать не то.
-- Растение в руках сажается уже взрослым: так работает пересадка.
function Garden.plant(player: Player): (boolean, string)
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	-- Оплетённый не сажает. Стоять у грядки он физически не может, но ремоут
	-- зовёт клиент, а клиенту верить нельзя.
	local char = player.Character
	if char and char:GetAttribute("Rooted") then return false, "You cannot move a finger" end
	local item = Items.equipped(player)
	if not item then return false, "Hold a seed or a plant first" end
	if #data.garden >= data.slots then return false, "No free slot" end

	local plot = Plots.of(player)
	if not plot then return false, "You have no garden" end
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return false, "Loading" end

	local x, z = hrp.Position.X, hrp.Position.Z
	local tier = Plots.tierAt(plot, x, z)
	if not tier then return false, "Stand on an open tier" end

	for _, e in ipairs(data.garden) do
		if (Vector2.new(e.x - x, e.z - z)).Magnitude < MIN_GAP then
			return false, "Too close to another plant"
		end
	end

	local taken = Items.take(player, item.uid)
	if not taken then return false, "Nothing in your hands" end
	local ripe = taken.kind == "plant"
	local info = Seeds.info(taken.biome, taken.slot, taken.mutation)
	local entry = {
		id = Profile.nextId(),
		biome = taken.biome, slot = taken.slot, mutation = taken.mutation,
		tier = tier:GetAttribute("Tier"),
		x = x, z = z, y = Plots.bounds(tier).soilTop,
		-- пересаженное взрослое считается посаженным давно, иначе оно
		-- начнёт расти заново и на минуту исчезнет из сада
		planted = ripe and (os.time() - (info and info.grow or 0) - 5) or os.time(),
	}
	table.insert(data.garden, entry)
	place(player, entry, ripe)
	Profile.push(player)
	Carry.refresh(player)

	return true, ("%s %s"):format(ripe and "Replanted" or "Planted", info and info.label or "seed")
end

----------------------------------------------------------------
-- Сбор
----------------------------------------------------------------
function Garden.harvest(player: Player, entryId: number): (boolean, string)
	local data = Profile.get(player)
	if not data then return false, "Loading" end
	local char = player.Character
	if char and char:GetAttribute("Rooted") then return false, "You cannot move a finger" end
	for i, e in ipairs(data.garden) do
		if e.id == entryId then
			local info = Seeds.info(e.biome, e.slot, e.mutation)
			if not info then return false, "Unknown plant" end
			if os.time() - e.planted < info.grow then return false, "Not ready yet" end
			-- Собранное становится предметом в инвентаре: его можно достать
			-- в руки, показать, продать в лавке или пересадить в другое место.
			-- Сразу в деньги оно не превращается — дорога до лавки часть цикла.
			if #data.items >= data.bagSize then return false, "Backpack full" end
			table.remove(data.garden, i)
			data.harvested += 1
			local slot = grown[entryId]
			if slot then
				if slot.model then slot.model:Destroy() end
				if slot.anchor then slot.anchor:Destroy() end
			end
			grown[entryId] = nil
			Items.add(player, { kind = "plant", biome = e.biome, slot = e.slot, mutation = e.mutation })
			Profile.push(player)
			notify(player, ("Picked up %s — sell it or replant it"):format(info.label), "good")
			return true, "Harvested"
		end
	end
	return false, "Nothing there"
end

----------------------------------------------------------------
-- Восстановление после входа и такт роста
----------------------------------------------------------------
function Garden.restore(player: Player)
	local data = Profile.wait(player, 12)
	if not data then return end
	local now = os.time()
	for _, e in ipairs(data.garden) do
		local info = Seeds.info(e.biome, e.slot, e.mutation)
		place(player, e, info and (now - e.planted >= info.grow) or false)
	end
	Profile.push(player)
end

function Garden.clearOf(player: Player)
	for id, slot in pairs(grown) do
		if slot.player == player then
			if slot.model then slot.model:Destroy() end
			if slot.anchor then slot.anchor:Destroy() end
			grown[id] = nil
		end
	end
end

local function tick(dt: number)
	local now = os.time()
	for _, player in ipairs(Players:GetPlayers()) do
		local data = Profile.get(player)
		if data then
			local earned = 0
			for _, e in ipairs(data.garden) do
				local info = Seeds.info(e.biome, e.slot, e.mutation)
				if info then
					local age = now - e.planted
					local slot = grown[e.id]
					local ripe = age >= info.grow
					if ripe then
						earned += info.income * dt
					end
					if slot then
						-- модель меняется ровно один раз, в момент созревания
						if ripe and not slot.ready then
							place(player, e, true)
							slot = grown[e.id]
						end
						-- Рост виден: семечко подрастает всю дорогу, созревшее
						-- растение разворачивается за пять секунд. Масштаб
						-- ставится только когда сдвинулся заметно — ScaleTo
						-- перебирает все детали модели, и звать его каждый такт
						-- на десяток растений дорого.
						if slot and slot.model and slot.settle then
							local want
							if ripe then
								local t = math.clamp((os.clock() - (slot.ripeAt or 0)) / RIPE_GROW, 0, 1)
								want = slot.base * (RIPE_FROM + (1 - RIPE_FROM) * t)
							else
								local t = math.clamp(age / info.grow, 0, 1)
								want = slot.base * (SEED_FROM + (1 - SEED_FROM) * t)
							end
							if math.abs(want - (slot.scale or -1)) > slot.base * 0.03 then
								slot.scale = want
								-- settle заново сажает модель на почву: расти надо
								-- вверх, а не раздуваться от центра в обе стороны
								pcall(slot.settle, want)
							end
						end
						if slot and slot.label then
							slot.label.Text = ripe
								and ("READY  $%d"):format(info.sell)
								or ("%s  %s"):format(info.label, Garden.clock(info.grow - age))
							slot.label.TextColor3 = ripe and Color3.fromRGB(140, 240, 130) or Color3.new(1, 1, 1)
						end
					end
				end
			end
			if earned > 0 then
				data.money += earned
				Profile.push(player)
			end
		end
	end
end

function Garden.clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 60 then return ("%dm %02ds"):format(s // 60, s % 60) end
	return ("%ds"):format(s)
end

function Garden.start()
	Net.fn("PlantSeed").OnServerInvoke = function(player)
		local ok, msg = Garden.plant(player)
		notify(player, msg, ok and "good" or "bad")
		return ok, msg
	end
	Net.fn("CollectPlant").OnServerInvoke = function(player, entryId)
		if type(entryId) ~= "number" then return false, "bad request" end
		return Garden.harvest(player, entryId)
	end

	local function hook(player: Player)
		task.spawn(Garden.restore, player)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(player) Garden.clearOf(player) end)

	task.spawn(function()
		while true do
			local dt = task.wait(TICK)
			local ok, err = pcall(tick, dt)
			if not ok then warn("[Garden] " .. tostring(err)) end
		end
	end)
end

return Garden
