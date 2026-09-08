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

-- A Part whose Shape is Ball ALWAYS renders a round sphere: the engine takes the
-- smallest axis and throws the other two away. Every flattened petal, leaf,
-- shell and canopy written as a ball therefore collapsed into a small bead.
-- An ellipsoid has to be a Block carrying a SpecialMesh of MeshType Sphere,
-- which does scale on all three axes. Uniform balls stay real balls, since
-- those are cheaper and need no mesh.
-- A true triangular wedge. Stacking blocks of falling height to fake a taper
-- builds a staircase; the engine has a real wedge, so use it. The slope runs
-- down along +Z, the tall edge sits at -Z.
function Common.wedge(m, size, cf, color, mat)
	local p = Instance.new("WedgePart")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.Parent = m
	return p
end

function Common.part(m, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	local ellipsoid = shape == Enum.PartType.Ball
		and (math.abs(size.X - size.Y) > 0.01 or math.abs(size.X - size.Z) > 0.01)
	p.Shape = ellipsoid and Enum.PartType.Block or shape
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if ellipsoid then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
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

-- Rings of cubes riding an egg profile. This is how every seed gets its
-- stepped, blocky read. Radius shrinks with height so the cubes hug the core
-- instead of standing off it like a cage.
-- colorAt(t, lit) receives the normalised height (-1..1) and how lit the
-- facing is (-1..1, light comes from -X/-Z).
function Common.husk(m, cy, ry, rx, rz, rows, cube, colorAt, seed, mat)
	local r = Random.new(seed)
	for i = 0, rows - 1 do
		local t = -0.88 + (i / math.max(1, rows - 1)) * 1.76
		local f = math.sqrt(math.max(0.04, 1 - t * t))
		local n = math.max(2, math.floor(3 + f * 3))
		local y = math.max(cy + t * ry, cube * 0.6)
		for k = 0, n - 1 do
			local a = i * 0.7 + (k / n) * math.pi * 2 + r:NextNumber(-0.18, 0.18)
			local d = cube * r:NextNumber(0.82, 1.18)
			local lit = -(math.cos(a) + math.sin(a)) * 0.7071
			Common.part(m, Common.BLOCK, Vector3.new(d, d * 0.94, d),
				CFrame.new(math.cos(a) * f * rx, y, math.sin(a) * f * rz) * CFrame.Angles(0, a * 0.4, 0),
				colorAt(t, lit), mat or Common.FABRIC)
		end
	end
end

-- Emissive light. Kept behind one call so the per-biome budget stays easy to
-- see: only the rarest slot of a biome should ever call this.
function Common.glow(p, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range or 20, brightness or 1.5, false
	l.Parent = p
	return l
end

-- Overlapping ellipsoids plus a chunky edge. The workhorse for any foliage
-- mass: reads as rounded, but the silhouette is broken so it is not a ball.
function Common.canopy(m, cx, cy, cz, rx, ry, tones, blobs, seed, mat)
	local r = Random.new(seed)
	Common.part(m, Common.BALL, Vector3.new(rx * 2, ry * 2, rx * 1.9),
		CFrame.new(cx, cy, cz), tones[1], mat or Common.GRASS)
	for i = 1, blobs do
		local a = (i / blobs) * math.pi * 2 + r:NextNumber(-0.3, 0.3)
		local d = r:NextNumber(0.55, 0.8)
		Common.part(m, Common.BALL, Vector3.new(rx * 1.3 * d, ry * 1.5 * d, rx * 1.3 * d),
			CFrame.new(cx + math.cos(a) * rx * 0.62, cy + r:NextNumber(-ry * 0.4, ry * 0.5), cz + math.sin(a) * rx * 0.62),
			tones[(i % #tones) + 1], mat or Common.GRASS)
	end
	Common.pixels(m, cx, cy, cz, rx * 1.05, ry * 0.95, rx, math.floor(rx * 1.2), rx * 0.28, tones, seed + 1, mat or Common.GRASS)
end

-- A ring of petals around a face CFrame. Petals overlap at the throat so the
-- flower never shows a hole in its middle.
function Common.petals(m, face, n, len, wid, thick, colA, colB, mat)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		Common.part(m, Common.BALL, Vector3.new(wid, thick, len),
			face * CFrame.new(math.cos(a) * len * 0.44, 0, math.sin(a) * len * 0.44)
				* CFrame.Angles(0, -a, math.rad(-14)),
			(k % 2 == 0) and colA or colB, mat or Common.FABRIC)
	end
end

-- Segmented stem from a to b. Segments overlap, so no seam opens up however
-- sharply the stem bends.
function Common.stem(m, from, to, dia, colA, colB, mat, segs)
	segs = segs or 4
	for i = 0, segs - 1 do
		local a = from:Lerp(to, i / segs)
		local b = from:Lerp(to, (i + 1) / segs)
		Common.limb(m, a, b, dia, (i % 2 == 0) and colA or colB, mat or Common.GRASS)
	end
end

-- A drooping frond: segments bend further down as they go out, leaflets
-- fanning off both sides. Used by palms, ferns and anything feathery.
function Common.frond(m, origin, yaw, len, droop, spine, leafA, leafB)
	local segs = 4
	local pos = origin
	local dir = Vector3.new(math.cos(yaw), 0.34, math.sin(yaw)).Unit
	for i = 1, segs do
		local nxt = pos + dir * (len / segs)
		Common.limb(m, pos, nxt, 1.9 - i * 0.22, spine, Common.GRASS)
		local blade = 5.6 - i * 0.85
		for _, side in ipairs({ -1, 1 }) do
			local mid = pos:Lerp(nxt, 0.55)
			local across = Vector3.new(-math.sin(yaw), 0, math.cos(yaw)) * side
			Common.part(m, Common.BALL, Vector3.new(blade * 1.5, 1.0, blade),
				CFrame.new(mid + across * blade * 0.5) * CFrame.Angles(0, -yaw, math.rad(side * -18)),
				(i % 2 == 0) and leafA or leafB, Common.GRASS)
		end
		pos = nxt
		dir = (dir - Vector3.new(0, droop, 0)).Unit
	end
	return pos
end

return Common
