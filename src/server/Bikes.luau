--!nonstrict
-- Велосипед. Не транспорт, а тренажёр: он стоит на твоём огороде, и пока ты
-- на нём сидишь, капают уровни скорости. Чем дороже велосипед, тем быстрее.
--
-- Уровень целый, а капает дробно, поэтому прогресс копится отдельным полем
-- и обращается в уровень при переходе через единицу. Иначе дешёвый велосипед
-- не давал бы вообще ничего: округление съедало бы весь прирост.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local ShopList = require(ReplicatedStorage.Shared.Shops)
local Profile = require(script.Parent.Profile)
local Plots = require(script.Parent.Plots)
local Carry = require(script.Parent.Carry)

local Bikes = {}

local TICK = 1
local INK = Color3.fromRGB(24, 26, 34)
local RUBBER = Color3.fromRGB(34, 34, 40)
local CHROME = Color3.fromRGB(196, 202, 214)

local seats: { [number]: Seat } = {}

local function part(parent, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Велосипед смотрит по +Z своего CFrame. Колёса — цилиндры, а цилиндр лежит
-- вдоль локальной X, поэтому для дисков, стоящих в плоскости YZ, поворот
-- не нужен вовсе.
local function build(spec, base: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "Bike"

	for _, z in ipairs({ -3.0, 3.0 }) do
		part(m, Vector3.new(0.5, 4.4, 4.4), base * CFrame.new(0, 2.2, z), RUBBER, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		part(m, Vector3.new(0.62, 1.6, 1.6), base * CFrame.new(0, 2.2, z), CHROME, Enum.Material.Metal, Enum.PartType.Cylinder)
		for k = 0, 3 do
			local a = (k / 4) * math.pi
			part(m, Vector3.new(0.3, 0.28, 4.0), base * CFrame.new(0, 2.2, z) * CFrame.Angles(a, 0, 0), CHROME, Enum.Material.Metal)
		end
	end

	-- рама: нижняя труба, подседельная и рулевая
	part(m, Vector3.new(0.55, 0.55, 6.2), base * CFrame.new(0, 2.3, 0), spec.color, Enum.Material.Metal)
	part(m, Vector3.new(0.5, 3.0, 0.5), base * CFrame.new(0, 3.6, -1.6) * CFrame.Angles(math.rad(-16), 0, 0), spec.color, Enum.Material.Metal)
	part(m, Vector3.new(0.5, 3.4, 0.5), base * CFrame.new(0, 3.8, 2.4) * CFrame.Angles(math.rad(14), 0, 0), spec.color, Enum.Material.Metal)
	part(m, Vector3.new(3.4, 0.4, 0.4), base * CFrame.new(0, 5.4, 2.7), CHROME, Enum.Material.Metal)
	for side = -1, 1, 2 do
		part(m, Vector3.new(0.7, 0.7, 0.7), base * CFrame.new(side * 1.7, 5.4, 2.7), INK)
	end
	-- педали
	part(m, Vector3.new(0.4, 1.9, 1.9), base * CFrame.new(0, 2.3, 0.2), INK, Enum.Material.Metal, Enum.PartType.Cylinder)
	for side = -1, 1, 2 do
		part(m, Vector3.new(1.5, 0.35, 0.8), base * CFrame.new(side * 0.9, 2.3, side * 0.85), INK)
	end

	local seat = Instance.new("Seat")
	seat.Name = "Saddle"
	seat.Size = Vector3.new(1.6, 0.5, 2.6)
	seat.CFrame = base * CFrame.new(0, 5.0, -2.2)
	seat.Color = INK
	seat.Material = Enum.Material.SmoothPlastic
	seat.Anchored, seat.CanCollide = true, true
	seat.TopSurface, seat.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	seat.Parent = m
	m.PrimaryPart = seat

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 52)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0)
	gui.MaxDistance = 140
	gui.Parent = seat
	local lbl = Instance.new("TextLabel")
	lbl.Size, lbl.BackgroundTransparency, lbl.TextScaled = UDim2.fromScale(1, 1), 1, true
	lbl.Font, lbl.TextColor3 = Enum.Font.FredokaOne, Color3.new(1, 1, 1)
	lbl.Text = ("%s  ·  sit to train"):format(spec.name)
	lbl.Parent = gui
	local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = INK; st.Parent = lbl

	return m
end

-- Где ставить: сбоку от калитки, чтобы не перегораживать вход в огород.
local function stand(plot: Instance): CFrame
	local door = Plots.doorway(plot)
	return door * CFrame.new(-14, -2, 6) * CFrame.Angles(0, math.rad(90), 0)
end

function Bikes.give(player: Player)
	local data = Profile.get(player)
	local plot = Plots.of(player)
	if not data or not plot then return end

	local old = plot:FindFirstChild("Bike")
	if old then
		seats[player.UserId] = nil
		old:Destroy()
	end
	local spec = ShopList.bike(data.bike)
	if not spec then return end

	local m = build(spec, stand(plot))
	m:SetAttribute("Owner", player.UserId)
	m.Parent = plot
	seats[player.UserId] = m.PrimaryPart :: Seat
end

function Bikes.clear(player: Player)
	seats[player.UserId] = nil
	local plot = Plots.of(player)
	local old = plot and plot:FindFirstChild("Bike")
	if old then old:Destroy() end
end

local function tick(dt: number)
	for _, player in ipairs(Players:GetPlayers()) do
		local seat = seats[player.UserId]
		local data = Profile.get(player)
		if seat and data and seat.Occupant then
			local hum = seat.Occupant
			local rider = hum.Parent and Players:GetPlayerFromCharacter(hum.Parent)
			-- на чужом велосипеде уровни не капают: тренажёр именной
			if rider == player then
				local spec = ShopList.bike(data.bike)
				if spec and data.speedLevel < ShopList.speedMaxLevel then
					data.speedProgress = (data.speedProgress or 0) + spec.rate * dt / 60
					if data.speedProgress >= 1 then
						local gained = math.floor(data.speedProgress)
						data.speedProgress -= gained
						data.speedLevel = math.min(ShopList.speedMaxLevel, data.speedLevel + gained)
						Carry.refresh(player)
						Net.event("Notify"):FireClient(player, ("Speed level %d"):format(data.speedLevel), "good")
					end
					Profile.push(player)
				end
			end
		end
	end
end

function Bikes.start()
	local function hook(player: Player)
		task.spawn(function()
			Profile.wait(player, 12)
			task.wait(0.5)
			Bikes.give(player)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(player) seats[player.UserId] = nil end)

	task.spawn(function()
		while true do
			local dt = task.wait(TICK)
			local ok, err = pcall(tick, dt)
			if not ok then warn("[Bikes] " .. tostring(err)) end
		end
	end)
end

return Bikes
