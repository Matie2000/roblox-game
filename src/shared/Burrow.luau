--!nonstrict
-- The seed burrow: a crown of angular clay shards leaning inward, dark soil
-- around it and a soft white glow in the throat. Size says how big the seed
-- underneath is; the mutation stays hidden until it is dug out.
--
-- Two densities. The testbed builds at full detail, the live map at "lean":
-- same silhouette, roughly half the parts, because a hundred burrows at full
-- detail do not fit in the part budget.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Common = require(ReplicatedStorage.Shared.Plants.Common)

local part = Common.part
local C, BALL, BLOCK, CYL = Common.C, Common.BALL, Common.BLOCK, Common.CYL
local NEON, SLATE, GRASS = Common.NEON, Common.SLATE, Common.GRASS
local GROUND = Enum.Material.Ground

local Burrow = {}

local CLAY = {
	C(216, 198, 168), C(200, 180, 150), C(228, 212, 186),
	C(186, 166, 138), C(208, 190, 162),
}
local GRASS_A, GRASS_B = C(126, 190, 84), C(96, 158, 68)
local LIGHT = C(255, 255, 252)

-- One shard: a wedge tipped inward plus a cut top face and a chipped corner.
-- A single block reads as a tooth; three at different angles read as broken clay.
local function shard(m, at, centre, w, h, d, lean, roll, colA, colB)
	local base = CFrame.lookAt(at, Vector3.new(centre.X, at.Y, centre.Z)) * CFrame.Angles(-lean, 0, roll)
	part(m, BLOCK, Vector3.new(w, h, d), base * CFrame.new(0, h * 0.5, 0), colA, SLATE)
	part(m, BLOCK, Vector3.new(w * 0.78, h * 0.62, d * 0.72),
		base * CFrame.new(0, h * 0.92, -d * 0.16) * CFrame.Angles(math.rad(-16), math.rad(10), 0), colB, SLATE)
	part(m, BLOCK, Vector3.new(w * 0.44, h * 0.4, d * 0.5),
		base * CFrame.new(w * 0.26, h * 1.16, -d * 0.24) * CFrame.Angles(math.rad(-26), math.rad(-14), 0), colA, SLATE)
end

local function blade(m, x, z, h, w, lean, yaw)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	part(m, BALL, Vector3.new(w, h * 0.66, w * 0.55),
		base * CFrame.Angles(lean * 0.3, 0, 0) * CFrame.new(0, h * 0.32, 0), GRASS_B, GRASS)
	part(m, BALL, Vector3.new(w * 0.72, h * 0.5, w * 0.42),
		base * CFrame.Angles(lean * 0.95, 0, 0) * CFrame.new(0, h * 0.76, 0), GRASS_A, GRASS)
end

-- R is the burrow radius. soil is a pair of colours for the biome.
-- lean = true builds the reduced version used on the live map.
function Burrow.build(R: number, seed: number, soil: { Color3 }?, lean: boolean?): Model
	local m = Instance.new("Model")
	m.Name = "Burrow"
	local r = Random.new(seed)
	local s = R / 12
	local centre = Vector3.zero
	local SOIL = (soil and soil[1]) or C(66, 46, 34)
	local SOIL_D = (soil and soil[2]) or C(46, 32, 24)

	-- Толщина диска и его подъём идут через s, как и всё остальное. Абсолютные
	-- 1.6 и 0.8 верны только для R=12: на мелкой лунке они делали чёрный столбик
	-- выше, чем сама лунка в ширину.
	part(m, CYL, Vector3.new(1.6 * s, R * 2.55, R * 2.55),
		CFrame.new(0, 0.8 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL, GROUND)

	-- torn soil edge
	local NE = math.clamp(math.floor(R * 1.1) + 4, lean and 5 or 8, lean and 12 or 20)
	for k = 0, NE - 1 do
		local a = (k / NE) * math.pi * 2 + r:NextNumber(-0.08, 0.08)
		local d = R * r:NextNumber(1.12, 1.34)
		local sz = r:NextNumber(3.4, 6.4) * s
		part(m, BLOCK, Vector3.new(sz, r:NextNumber(1.2, 2.2) * s, sz * r:NextNumber(0.7, 1.2)),
			CFrame.new(math.cos(a) * d, 1.1 * s, math.sin(a) * d) * CFrame.Angles(0, -a + r:NextNumber(-0.5, 0.5), 0),
			(k % 3 == 0) and SOIL_D or SOIL, GROUND)
	end
	if not lean then
		for _ = 1, 10 do
			local a, d = r:NextNumber(0, 6.3), r:NextNumber(R * 1.25, R * 1.6)
			local sz = r:NextNumber(1.6, 3.4) * s
			part(m, BLOCK, Vector3.new(sz, 1.0 * s, sz * 0.8),
				CFrame.new(math.cos(a) * d, 0.9 * s, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0), SOIL_D, GROUND)
		end
	end

	-- dark throat, so the hole reads as depth and not as a decal
	part(m, CYL, Vector3.new(2.2 * s, R * 1.12, R * 1.12),
		CFrame.new(0, 1.0 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), C(28, 20, 15), GROUND)

	-- the crown. Inner ring is taller and tipped further in; the outer ring
	-- gives the crown thickness so it does not read as a picket fence.
	-- shard count follows the size: fourteen shards on a two stud burrow is
	-- detail nobody will ever see, and it is paid for a hundred times over
	local N = math.clamp(math.floor(R * (lean and 1.3 or 1.9)) + 4, lean and 5 or 8, lean and 14 or 20)
	for k = 0, N - 1 do
		local a = (k / N) * math.pi * 2 + r:NextNumber(-0.05, 0.05)
		local big = (k % 2 == 0)
		-- radius wanders so the throat comes out irregular, not a clean circle
		local rad = R * (big and 0.94 or 1.04) * r:NextNumber(0.95, 1.06)
		local at = Vector3.new(math.cos(a) * rad, 1.6 * s, math.sin(a) * rad)
		local h = (big and r:NextNumber(4.4, 5.6) or r:NextNumber(3.0, 4.0)) * s
		local w = (big and r:NextNumber(5.4, 6.8) or r:NextNumber(3.8, 4.8)) * s
		shard(m, at, centre, w, h, r:NextNumber(3.0, 4.4) * s,
			math.rad(r:NextNumber(26, 40)), math.rad(r:NextNumber(-9, 9)),
			CLAY[r:NextInteger(1, 5)], CLAY[r:NextInteger(1, 5)])
	end
	if not lean then
		local N2 = math.floor(N * 0.7)
		for k = 0, N2 - 1 do
			local a = (k / N2) * math.pi * 2 + 0.22
			local at = Vector3.new(math.cos(a) * R * 1.24, 1.3 * s, math.sin(a) * R * 1.24)
			shard(m, at, centre, r:NextNumber(3.4, 4.6) * s, r:NextNumber(1.8, 2.8) * s, r:NextNumber(2.4, 3.4) * s,
				math.rad(r:NextNumber(14, 26)), math.rad(r:NextNumber(-12, 12)),
				CLAY[r:NextInteger(1, 5)], CLAY[r:NextInteger(1, 5)])
		end
	end

	-- the glow sits inside the throat, narrow enough that the crown still reads
	local dome = part(m, BALL, Vector3.new(R * 0.94, R * 0.41, R * 0.94), CFrame.new(0, 1.0 * s, 0), LIGHT, NEON)
	dome.Transparency = 0.04
	local halo = part(m, BALL, Vector3.new(R * 1.18, R * 0.27, R * 1.18), CFrame.new(0, 1.3 * s, 0), LIGHT, NEON)
	halo.Transparency = 0.74

	-- a few blades pushing up between the shards
	local tufts = math.clamp(math.floor(R * 0.6) + 2, 2, lean and 6 or 8)
	for k = 0, tufts - 1 do
		local a = (k / tufts) * math.pi * 2 + r:NextNumber(-0.25, 0.25)
		local d = R * r:NextNumber(1.02, 1.3)
		for _ = 1, r:NextInteger(2, lean and 2 or 3) do
			blade(m, math.cos(a) * d + r:NextNumber(-1.2, 1.2) * s, math.sin(a) * d + r:NextNumber(-1.2, 1.2) * s,
				r:NextNumber(3.4, 6.0) * s, r:NextNumber(0.7, 1.1) * s, r:NextNumber(0.25, 0.6), a + r:NextNumber(-0.8, 0.8))
		end
	end

	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CastShadow = false
		end
	end
	return m
end

-- Lowest point of the model in world Y. Measuring by Size alone ignores
-- rotation: a flat disc laid on its side reports its diameter as height.
function Burrow.floorY(m: Model): number
	local lo = math.huge
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local cf, sz = p.CFrame, p.Size
			local ex = math.abs(cf.RightVector.Y) * sz.X / 2
				+ math.abs(cf.UpVector.Y) * sz.Y / 2
				+ math.abs(cf.LookVector.Y) * sz.Z / 2
			lo = math.min(lo, cf.Position.Y - ex)
		end
	end
	return lo
end

-- Drops the model so its lowest point rests at groundY.
function Burrow.place(m: Model, x: number, groundY: number, z: number)
	local lift = groundY - Burrow.floorY(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Position = p.Position + Vector3.new(x, lift, z)
		end
	end
end

return Burrow
