--!nonstrict
-- Zone refill. Every cycle each zone shuts behind a white wall, the old
-- burrows are cleared and a fresh scatter is laid down, then the wall lifts.
--
-- The cycle is driven by workspace:GetServerTimeNow(), the same clock the HUD
-- countdown reads, so the wall drops exactly when the timer hits zero.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Burrow = require(ReplicatedStorage.Shared.Burrow)

local Zones = {}

local map = workspace:WaitForChild("Map", 30)
local rng = Random.new(os.clock() * 1e6)

-- Folders are resolved on every use rather than cached at startup. Studio's
-- console requires a module as its own instance, so anything stashed in an
-- upvalue by start() is invisible to a call made from the command bar, and
-- the module would only work in the one context that booted it.
local function folder(name: string): Folder
	local f = map:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = map
	end
	return f
end

local function spotsRoot(): Folder return folder("DigSpots") end
local function barrierRoot(): Folder return folder("ZoneBarriers") end

----------------------------------------------------------------
-- Corridor geometry, read from the map rather than hardcoded
----------------------------------------------------------------
local wallSegments: { { z0: number, z1: number, face: number } } = {}

local function readWalls()
	table.clear(wallSegments)
	local walls = map:FindFirstChild("Walls")
	if not walls then return end
	for _, p in ipairs(walls:GetDescendants()) do
		if p:IsA("BasePart") and p.Size.Y > 40 and p.Position.X > 0 then
			table.insert(wallSegments, {
				z0 = p.Position.Z - p.Size.Z / 2,
				z1 = p.Position.Z + p.Size.Z / 2,
				face = p.Position.X - p.Size.X / 2,
			})
		end
	end
end

-- Inner face of the corridor at this Z. The corridor widens in steps toward
-- the far end, so one constant would bury decor at the near end and float it
-- at the far end.
local function halfWidth(z: number): number
	local best, bestDist = 78, math.huge
	for _, s in ipairs(wallSegments) do
		if z >= s.z0 and z <= s.z1 then return s.face end
		local d = math.min(math.abs(z - s.z0), math.abs(z - s.z1))
		if d < bestDist then bestDist, best = d, s.face end
	end
	return best
end

-- Ground height under a point, found by casting down through everything but
-- the burrows themselves.
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

local function groundY(x: number, z: number): number?
	groundParams.FilterDescendantsInstances = { spotsRoot(), barrierRoot() }
	local hit = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -140, 0), groundParams)
	return hit and hit.Position.Y or nil
end

----------------------------------------------------------------
-- Scatter
----------------------------------------------------------------
local function scatter(zone)
	local root = spotsRoot()
	local old = root:FindFirstChild(zone.id .. "_" .. zone.theme)
	if old then old:Destroy() end
	local bin = Instance.new("Folder")
	bin.Name = zone.id .. "_" .. zone.theme
	bin:SetAttribute("Zone", zone.id)
	bin:SetAttribute("Theme", zone.theme)
	bin.Parent = root

	local want = rng:NextInteger(zone.spots[1], zone.spots[2])
	local sc = Config.scatter
	local soil = Config.themeSoil[zone.theme]
	local placed: { { x: number, z: number, r: number } } = {}

	for i = 1, want do
		local R = Config.rollSize(rng)
		local x, z
		for _ = 1, sc.tries do
			local tz = rng:NextNumber(zone.z0 + sc.edgeMargin, zone.z1 - sc.edgeMargin)
			local limit = halfWidth(tz) - sc.wallMargin - R
			if limit > 8 then
				local tx = rng:NextNumber(-limit, limit)
				local okHere = true
				for _, o in ipairs(placed) do
					local need = sc.minGap + R + o.r
					if (Vector2.new(tx - o.x, tz - o.z)).Magnitude < need then okHere = false break end
				end
				if okHere then x, z = tx, tz break end
			end
		end
		if x then
			local gy = groundY(x, z)
			if gy then
				local m = Burrow.build(R, rng:NextInteger(1, 1e6), soil, true)
				Burrow.place(m, x, gy + 0.1, z)
				m.Name = "Spot" .. i
				m:SetAttribute("Zone", zone.id)
				m:SetAttribute("Theme", zone.theme)
				m:SetAttribute("Radius", R)
				m:SetAttribute("Index", i)
				m.Parent = bin
				table.insert(placed, { x = x, z = z, r = R })
			end
		end
	end
	return #placed
end

----------------------------------------------------------------
-- The wall that shuts a zone while it refills
----------------------------------------------------------------
local function wallSlab(name: string, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = true
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = Color3.fromRGB(248, 250, 255)
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = 0.25
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = barrierRoot()
	return p
end

local function closeZone(zone)
	local w0, w1 = halfWidth(zone.z0) + 6, halfWidth(zone.z1) + 6
	local bin = Instance.new("Folder")
	bin.Name = "Barrier" .. zone.id
	bin.Parent = barrierRoot()
	local a = wallSlab("Near", CFrame.new(0, 24, zone.z0), Vector3.new(w0 * 2, 48, 3))
	local b = wallSlab("Far", CFrame.new(0, 24, zone.z1), Vector3.new(w1 * 2, 48, 3))
	a.Parent, b.Parent = bin, bin

	-- push anyone caught inside back to the near edge, otherwise they would
	-- watch the reshuffle from the front row
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp and hrp.Position.Z > zone.z0 and hrp.Position.Z < zone.z1 then
			hrp.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y, zone.z0 - 10)
		end
	end
	return bin
end

----------------------------------------------------------------
-- Cycle
----------------------------------------------------------------
local function refillAll()
	if #wallSegments == 0 then readWalls() end
	local barriers = {}
	for _, zone in ipairs(Config.zones) do
		table.insert(barriers, closeZone(zone))
	end
	task.wait(0.35)
	local total = 0
	for _, zone in ipairs(Config.zones) do
		total += scatter(zone)
	end
	task.wait(math.max(0, Config.zoneCloseSeconds - 0.35))
	for _, f in ipairs(barriers) do
		f:Destroy()
	end
	return total
end

-- Exposed so a refill can be forced without waiting out the cycle: used for
-- testing now, and it is the hook an admin command would call later.
function Zones.refill(): number
	return refillAll()
end

function Zones.start()
	-- the burrows saved in the place are replaced by the live scatter
	spotsRoot():ClearAllChildren()
	barrierRoot():ClearAllChildren()
	readWalls()

	local first = 0
	for _, zone in ipairs(Config.zones) do
		first += scatter(zone)
	end
	print(("[Zones] первая раскладка: %d лунок"):format(first))

	task.spawn(function()
		while true do
			-- wake up exactly when the shared countdown reaches zero
			local now = workspace:GetServerTimeNow()
			local wait = Config.zoneCycle - (now % Config.zoneCycle)
			task.wait(wait)
			local n = refillAll()
			print(("[Zones] перераскладка: %d лунок"):format(n))
		end
	end)
end

return Zones
