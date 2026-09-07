--!strict
-- Жуки ползают по террариумам. Чисто визуально, сервер про них не знает.

local RunService = game:GetService("RunService")

local Bugs = {}

type Bug = {
	part: BasePart,
	origin: Vector3,
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number,
	target: Vector3,
	speed: number,
	pause: number,
}

local WANDER = 16        -- насколько далеко жук отходит от места рождения
local MARGIN = 8         -- насколько близко к стеклу его пускать
local ARRIVE = 0.8
local PAUSE_MIN, PAUSE_MAX = 0.4, 2.6
local TURN_RATE = 6

-- Цель всегда внутри террариума: сквозь стекло жуки не ходят
local function pickTarget(bug: Bug, rng: Random): Vector3
	local angle = rng:NextNumber(0, math.pi * 2)
	local dist = rng:NextNumber(3, WANDER)
	return Vector3.new(
		math.clamp(bug.origin.X + math.cos(angle) * dist, bug.minX, bug.maxX),
		bug.origin.Y,
		math.clamp(bug.origin.Z + math.sin(angle) * dist, bug.minZ, bug.maxZ)
	)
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
		local center = plot:GetAttribute("Center") :: Vector3?
		local width = plot:GetAttribute("Width") :: number?
		local depth = plot:GetAttribute("Depth") :: number?
		if folder and center and width and depth then
			local halfX, halfZ = width / 2 - MARGIN, depth / 2 - MARGIN
			for _, p in ipairs(folder:GetChildren()) do
				if p:IsA("BasePart") then
					local bug: Bug = {
						part = p,
						origin = p.Position,
						minX = center.X - halfX,
						maxX = center.X + halfX,
						minZ = center.Z - halfZ,
						maxZ = center.Z + halfZ,
						target = p.Position,
						speed = p:GetAttribute("Speed") or 2,
						pause = rng:NextNumber(0, PAUSE_MAX),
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

			if flat.Magnitude < ARRIVE then
				bug.target = pickTarget(bug, rng)
				bug.pause = rng:NextNumber(PAUSE_MIN, PAUSE_MAX)
				continue
			end

			local dir = flat.Unit
			local nextPos = pos + dir * bug.speed * dt

			-- лёгкое покачивание, чтобы движение не выглядело механическим
			local wobble = math.sin(os.clock() * 9 + bug.origin.X) * 0.1
			local wanted = CFrame.lookAt(nextPos, nextPos + dir) * CFrame.Angles(0, wobble, 0)
			part.CFrame = part.CFrame:Lerp(wanted, math.min(1, TURN_RATE * dt))
		end
	end)
end

return Bugs
