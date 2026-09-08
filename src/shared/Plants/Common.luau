--!nonstrict
-- Shared building blocks for every biome's plant and seed models.
--
-- Two rules run through all of them:
--   Seeds  are pixel-forward — a stepped, blocky silhouette over a smooth core.
--   Plants are smooth-forward — overlapping ellipsoids and tapered cylinders,
--          with cubes only where angularity is natural.
--
-- Each biome module fills a table of builder functions. A builder receives an
-- empty Model and fills it; nothing is parented or positioned here.

local Common = {}

Common.C = Color3.fromRGB
Common.BALL = Enum.PartType.Ball
Common.BLOCK = Enum.PartType.Block
Common.CYL = Enum.PartType.Cylinder

Common.GRASS  = Enum.Material.Grass
Common.WOOD   = Enum.Material.Wood
Common.FABRIC = Enum.Material.Fabric
Common.PEBBLE = Enum.Material.Pebble
Common.SLATE  = Enum.Material.Slate
Common.METAL  = Enum.Material.Metal
Common.GLASS  = Enum.Material.Glass
Common.NEON   = Enum.Material.Neon
Common.SAND   = Enum.Material.Sand

function Common.part(m, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color = shape, size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

-- Scatters cubes over the surface of an ellipsoid. Breaks a perfect sphere
-- edge into something chunky without going full voxel. Keep counts low on
-- plants: this is an accent, not the body.
function Common.pixels(m, cx, cy, cz, rx, ry, rz, count, size, colors, seed, mat)
	local r = Random.new(seed)
	for _ = 1, count do
		local a, b = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.9, 0.95)
		local s = math.sqrt(1 - b * b)
		local d = size * r:NextNumber(0.7, 1.35)
		Common.part(m, Common.BLOCK, Vector3.new(d, d, d),
			CFrame.new(cx + math.cos(a) * s * rx, cy + b * ry, cz + math.sin(a) * s * rz)
				* CFrame.Angles(0, r:NextNumber(0, 6), 0),
			colors[r:NextInteger(1, #colors)], mat or Common.GRASS)
	end
end

-- A tapered stack of cylinders. Segments overlap so no seam opens up.
function Common.trunk(m, x, z, height, r0, r1, lean, colA, colB, mat)
	local segs = 5
	for i = 0, segs - 1 do
		local t = i / segs
		local rr = r0 + (r1 - r0) * t
		Common.part(m, Common.CYL, Vector3.new(height / segs + 0.9, rr * 2, rr * 2),
			CFrame.new(x + lean * t * t * height * 0.3, height * (t + 0.5 / segs), z)
				* CFrame.Angles(0, 0, math.rad(90)),
			(i % 2 == 0) and colA or colB, mat or Common.WOOD)
	end
end

-- A cylinder running from a to b, extended slightly so both ends bury
-- themselves in whatever they connect.
function Common.limb(m, a, b, dia, color, mat)
	local mid = a:Lerp(b, 0.5)
	local len = (b - a).Magnitude + dia * 0.8
	Common.part(m, Common.CYL, Vector3.new(len, dia, dia),
		CFrame.lookAt(mid, b) * CFrame.Angles(0, math.rad(90), 0), color, mat or Common.WOOD)
end

-- Drops a model onto a pad by its bounding box. PivotTo would move the
-- PrimaryPart instead of the centre and leave the model hanging in the air.
function Common.seat(model, pad)
	local cf, size = model:GetBoundingBox()
	local target = Vector3.new(pad.Position.X, pad.Position.Y + pad.Size.X / 2 + size.Y / 2, pad.Position.Z)
	local delta = target - cf.Position
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Position = p.Position + delta
		end
	end
	return size
end

return Common
