--!strict
-- Жуки ползают по террариумам. Чисто визуально, сервер про них не знает.

local RunService = game:GetService("RunService")

local Bugs = {}

type Bug = {
	part: BasePart,
	origin: Vector3,
	target: Vector3,
	speed: number,
	pause: number,
	radius: number,
}

local WANDER_RADIUS = 44      -- насколько далеко жук отходит от места рождения
local ARRIVE_DIST   = 1.5
local PAUSE_MIN     = 0.4
local PAUSE_MAX     = 2.6
local TURN_RATE     = 6

local function pickTarget(bug: Bug, rng: Random): Vector3
	local angle = rng:NextNumber(0, math.pi * 2)
	local dist = rng:NextNumber(6, bug.radius)
	return bug.origin + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
end

function Bugs.start(map: Instance)
	local plots = map:FindFirstChild("Plots")
	if not plots then
		return
	end

	local rng = Random.new()
	local bugs: { Bug } = {}

	for _, plot in ipairs(plots:GetChildren()) do
		local folder = plot:FindFirstChild("Bugs")
		if folder then
			for _, p in ipairs(folder:GetChildren()) do
				if p:IsA("BasePart") then
					local bug: Bug = {
						part = p,
						origin = p.Position,
						target = p.Position,
						speed = p:GetAttribute("Speed") or 2,
						pause = rng:NextNumber(0, PAUSE_MAX),
						radius = WANDER_RADIUS,
					}
					bug.target = pickTarget(bug, rng)
					table.insert(bugs, bug)
				end
			end
		end
	end

	if #bugs == 0 then
		return
	end

	RunService.Heartbeat:Connect(function(dt: number)
		for _, bug in ipairs(bugs) do
			local part = bug.part
			if not part.Parent then
				continue
			end

			if bug.pause > 0 then
				bug.pause -= dt
				continue
			end

			local pos = part.Position
			local flat = Vector3.new(bug.target.X - pos.X, 0, bug.target.Z - pos.Z)

			if flat.Magnitude < ARRIVE_DIST then
				bug.target = pickTarget(bug, rng)
				bug.pause = rng:NextNumber(PAUSE_MIN, PAUSE_MAX)
				continue
			end

			local dir = flat.Unit
			local step = dir * bug.speed * dt
			local nextPos = pos + step

			-- плавный доворот в сторону движения
			local wanted = CFrame.lookAt(nextPos, nextPos + dir)
			part.CFrame = part.CFrame:Lerp(wanted, math.min(1, TURN_RATE * dt))
			part.CFrame = CFrame.lookAt(nextPos, nextPos + dir) * CFrame.Angles(0, 0, 0)

			-- лёгкое покачивание, чтобы движение не выглядело механическим
			local wobble = math.sin(os.clock() * 9 + bug.origin.X) * 0.12
			part.CFrame = part.CFrame * CFrame.Angles(0, wobble * dt * 8, 0)
		end
	end)
end

return Bugs
