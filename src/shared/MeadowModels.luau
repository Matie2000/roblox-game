--!nonstrict
-- Meadow seeds and plants, built from parts.
--
-- Style split, decided after several passes:
--   Seeds  are pixel-forward: a stepped, blocky silhouette over a smooth core.
--   Plants are smooth-forward: overlapping ellipsoids and tapered cylinders,
--          with cubes only where angularity is natural (petals, ribs, grain).
--
-- Each builder receives an empty Model and fills it. Nothing is parented or
-- positioned here: the caller seats the finished model wherever it belongs.

local Meadow = {}

local C = Color3.fromRGB
local BALL, BLOCK, CYL = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder
local GRASS  = Enum.Material.Grass
local WOOD   = Enum.Material.Wood
local FABRIC = Enum.Material.Fabric
local PEBBLE = Enum.Material.Pebble
local SLATE  = Enum.Material.Slate
local METAL  = Enum.Material.Metal

local function part(m, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color = shape, size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

-- Scatters cubes over the surface of an ellipsoid: breaks a perfect sphere
-- edge into something that reads as chunky without going full voxel.
local function pixels(m, cx, cy, cz, rx, ry, rz, count, size, colors, seed, mat)
	local r = Random.new(seed)
	for _ = 1, count do
		local a, b = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.9, 0.95)
		local s = math.sqrt(1 - b * b)
		local d = size * r:NextNumber(0.7, 1.35)
		part(m, BLOCK, Vector3.new(d, d, d),
			CFrame.new(cx + math.cos(a) * s * rx, cy + b * ry, cz + math.sin(a) * s * rz)
				* CFrame.Angles(0, r:NextNumber(0, 6), 0),
			colors[r:NextInteger(1, #colors)], mat or GRASS)
	end
end

Meadow.seeds = {}
Meadow.plants = {}

-- Slot order on the testbed, and which plant each seed grows into
Meadow.order = {
	{ slot = 1, seed = "AppleSeed", plant = "AppleTree" },
	{ slot = 2, seed = "CherrySeed", plant = "CherryTree" },
	{ slot = 3, seed = "SunflowerSeed", plant = "Sunflower" },
	{ slot = 4, seed = "WheatGrain", plant = "WheatStalk" },
	{ slot = 5, seed = "PumpkinSeed", plant = "PumpkinVine" },
	{ slot = 6, seed = "StrawberrySeed", plant = "StrawberryBush" },
	{ slot = 7, seed = "CloverSeed", plant = "LuckyClover" },
	{ slot = 8, seed = "DaisySeed", plant = "DaisyCluster" },
}

function Meadow.seeds.AppleSeed(m)
	local rng = Random.new(4471)

	local HUSK    = C(124, 50, 34)
	local SHADOW  = C(76, 28, 21)
	local GRAIN   = C(50, 19, 14)
	local LIT     = C(171, 84, 52)
	local GLOW    = C(203, 121, 76)
	local CREAM   = C(240, 226, 194)
	local CREAM_D = C(206, 178, 138)

	-- gentle lean so the seed is not a perfect column
	local function lean(y)
		return 0.05 * y - 0.12
	end

	-- smooth core mass: teardrop volume the pixel cubes cling to
	part(m, BALL, Vector3.new(9.0, 12.6, 6.0), CFrame.new(lean(6.5), 6.5, 0), SHADOW, FABRIC)
	part(m, BALL, Vector3.new(6.2, 8.2, 4.3), CFrame.new(lean(11.6), 11.6, 0.1), SHADOW, FABRIC)
	part(m, BALL, Vector3.new(3.3, 4.6, 2.5), CFrame.new(lean(14.6), 14.6, 0.15), CREAM_D, FABRIC)

	-- stepped husk: rings of chunky cubes riding the teardrop profile
	local layers = {
		{y = 1.15,  rx = 2.80, rz = 2.05, n = 3, s = 2.20},
		{y = 3.10,  rx = 4.20, rz = 2.80, n = 4, s = 2.45},
		{y = 5.30,  rx = 4.75, rz = 3.05, n = 4, s = 2.45},
		{y = 7.50,  rx = 4.55, rz = 2.95, n = 4, s = 2.40},
		{y = 9.60,  rx = 4.40, rz = 2.80, n = 3, s = 2.30},
		{y = 11.50, rx = 3.60, rz = 2.35, n = 3, s = 2.10},
		{y = 13.20, rx = 2.70, rz = 1.80, n = 2, s = 1.90},
		{y = 14.80, rx = 1.85, rz = 1.30, n = 2, s = 1.60},
	}

	for i, L in ipairs(layers) do
		local phase = i * 0.83 + 0.4
		for k = 0, L.n - 1 do
			local a = phase + (k / L.n) * math.pi * 2 + rng:NextNumber(-0.22, 0.22)
			local rr = 1 + rng:NextNumber(-0.05, 0.05)
			local sz = L.s * (1 + rng:NextNumber(-0.12, 0.12))
			local px = math.cos(a) * L.rx * rr + lean(L.y)
			local pz = math.sin(a) * L.rz * rr
			-- clamp on the true half-height (sz*0.46) plus slack for the tilt below,
			-- so no cube of the bottom ring can dip under the ground plane
			local py = math.max(L.y + rng:NextNumber(-0.22, 0.22), sz * 0.46 + 0.28)

			-- light comes from -X / -Z, so that flank carries the highlight tones
			local light = -(math.cos(a) + math.sin(a)) * 0.7071
			local col
			if L.y > 14.0 then
				col = (light > 0.15) and CREAM or CREAM_D
			elseif L.y > 12.4 then
				if light > 0.35 then col = CREAM_D
				elseif light > -0.2 then col = LIT
				else col = HUSK end
			elseif light > 0.62 then
				col = GLOW
			elseif light > 0.12 then
				col = LIT
			elseif light > -0.45 then
				col = HUSK
			else
				col = SHADOW
			end

			part(m, BLOCK, Vector3.new(sz, sz * 0.92, sz),
				CFrame.new(px, py, pz)
					* CFrame.Angles(rng:NextNumber(-0.08, 0.08), a * 0.30, rng:NextNumber(-0.08, 0.08)),
				col, FABRIC)
		end
	end

	-- cream pointed tip, nudged off-axis; the upper cube overlaps the lower by ~37%
	part(m, BLOCK, Vector3.new(1.45, 1.35, 1.25),
		CFrame.new(lean(16.05) + 0.12, 16.05, 0.18) * CFrame.Angles(0.08, 0.52, 0.06), CREAM, FABRIC)
	part(m, BLOCK, Vector3.new(0.95, 1.05, 0.85),
		CFrame.new(lean(16.75) + 0.24, 16.75, 0.26) * CFrame.Angles(0.10, 0.95, -0.05), CREAM, FABRIC)

	-- darker grain lines running lengthwise, kept short enough that both ends
	-- stay inside the narrowing husk instead of standing off it at the top
	local grains = {
		{x = -1.60, y = 6.40, z = 2.45, h = 5.6, tz =  0.10},
		{x =  0.30, y = 6.80, z = 2.55, h = 5.8, tz = -0.04},
		{x =  1.95, y = 6.20, z = 2.40, h = 5.0, tz = -0.15},
	}
	for _, g in ipairs(grains) do
		part(m, BLOCK, Vector3.new(0.55, g.h, 1.00),
			CFrame.new(g.x + lean(g.y), g.y, g.z) * CFrame.Angles(0, 0, g.tz), GRAIN, FABRIC)
	end

	-- hilum: pale scar where the seed was attached
	part(m, BLOCK, Vector3.new(1.25, 1.10, 1.15),
		CFrame.new(-0.40 + lean(2.0), 2.00, 2.05) * CFrame.Angles(0.12, 0.35, 0), CREAM_D, FABRIC)

	-- speckles on a shell registered just inside the core ball, so every one is embedded
	pixels(m, lean(6.6), 6.6, 0, 4.35, 6.00, 2.90, 12, 0.90, {GRAIN, SHADOW, C(150, 66, 42)}, 913, FABRIC)
end

function Meadow.seeds.CherrySeed(m)
	local rng = Random.new(90218)

	local BASE  = C(229, 200, 153)
	local SHADE = C(184, 151, 107)
	local DEEP  = C(147, 114,  74)
	local LIGHT = C(247, 227, 190)
	local SEAM  = C(116,  87,  55)
	local TIP   = C(203, 166, 116)

	local RX, RY, RZ = 4.3, 7.3, 3.7
	local CY = 8.1
	local LITA = 3.927 -- light comes from -X,-Z

	-- smooth core mass: every chunk below bites into it, so nothing can float
	part(m, BALL, Vector3.new(RX * 2 - 0.6, RY * 2 - 0.5, RZ * 2 - 0.6),
		CFrame.new(0, CY, 0), SHADE, FABRIC)

	local layers = {
		{ t = -0.90, n = 3, s = 2.30, off = 0.35, seam = false },
		{ t = -0.65, n = 4, s = 2.55, off = 1.10, seam = false },
		{ t = -0.40, n = 5, s = 2.60, off = 0.20, seam = false },
		{ t = -0.10, n = 5, s = 2.45, off = 0.85, seam = true },
		{ t =  0.18, n = 5, s = 2.50, off = 0.05, seam = false },
		{ t =  0.44, n = 4, s = 2.40, off = 0.70, seam = false },
		{ t =  0.66, n = 4, s = 2.20, off = 1.35, seam = false },
		{ t =  0.86, n = 2, s = 1.85, off = 0.55, seam = false },
	}

	local seamY, seamOff, seamN = CY, 0.85, 5

	for i = 1, #layers do
		local L = layers[i]
		local f = math.sqrt(1 - L.t * L.t)
		local ly = CY + L.t * RY
		if L.seam then
			seamY, seamOff, seamN = ly, L.off, L.n
		end
		for k = 0, L.n - 1 do
			local a = L.off + (k / L.n) * math.pi * 2 + (rng:NextNumber() - 0.5) * 0.22
			local push = L.seam and 0.55 or 0.15
			local px = math.cos(a) * (f * RX - L.s * 0.30 + push)
			local pz = math.sin(a) * (f * RZ - L.s * 0.30 + push)
			-- jitter kept small: bands must still overlap in Y at worst case
			local py = ly + (rng:NextNumber() - 0.5) * 0.28
			local d = math.cos(a - LITA)
			local col, size
			if L.seam then
				-- tall enough to bridge the bands above and below it
				size = Vector3.new(L.s * 0.95, 2.7, L.s * 0.95)
				col = (d > 0.45) and DEEP or SEAM
			else
				local j = (rng:NextNumber() - 0.5) * 0.26
				size = Vector3.new(L.s + j, L.s + j, L.s + j)
				if d > 0.55 then
					col = LIGHT
				elseif d > -0.15 then
					col = BASE
				else
					col = SHADE
				end
				if (i * 3 + k * 5) % 7 == 0 and d < 0.25 then
					col = DEEP -- speckle
				end
				if L.t > 0.55 and col == SHADE then
					col = BASE
				end
			end
			part(m, BLOCK, size,
				CFrame.new(px, py, pz) * CFrame.Angles(0, a * 0.35, 0),
				col, FABRIC)
		end
	end

	-- smooth ridge that closes the seam into a band all the way round:
	-- follows the body's ellipse (8.6 x 7.4) instead of a circle, so it clears
	-- the core on every side, and its flattened Y bridges the two bands it sits between
	part(m, BALL, Vector3.new(RX * 2, 2.7, RZ * 2),
		CFrame.new(0, seamY, 0), SEAM, FABRIC)

	-- extra seam pixels between the ring blocks, off-beat so it is not machined
	for k = 0, 2 do
		local a = seamOff + ((k + 0.5) / seamN) * math.pi * 2 + (rng:NextNumber() - 0.5) * 0.18
		local px = math.cos(a) * (RX - 0.18)
		local pz = math.sin(a) * (RZ - 0.18)
		local d = math.cos(a - LITA)
		part(m, BLOCK, Vector3.new(1.95, 2.1 + k * 0.14, 1.95),
			CFrame.new(px, seamY + (rng:NextNumber() - 0.5) * 0.3, pz) * CFrame.Angles(0, a * 0.4, 0),
			(d > 0.5) and DEEP or SEAM, FABRIC)
	end

	-- blunt tip on top, sunk into the crown blocks and the core
	part(m, BLOCK, Vector3.new(2.15, 2.1, 2.0),
		CFrame.new(-0.25, 15.4, -0.2) * CFrame.Angles(0, math.rad(18), 0), TIP, FABRIC)
	part(m, BLOCK, Vector3.new(1.35, 1.35, 1.3),
		CFrame.new(-0.5, 16.6, -0.45) * CFrame.Angles(0, math.rad(-25), 0), LIGHT, FABRIC)

	-- flat footing so the seed sits on the ground
	part(m, BLOCK, Vector3.new(2.6, 1.5, 2.4),
		CFrame.new(0.15, 0.85, 0.1) * CFrame.Angles(0, math.rad(12), 0), DEEP, FABRIC)
end

function Meadow.seeds.SunflowerSeed(m)
    -- ── palette ───────────────────────────────────────────────
    local INK   = C(37, 35, 42)    -- charcoal shell
    local SHADE = C(21, 20, 26)    -- shadow side (+X)
    local LIT   = C(68, 65, 76)    -- lit side (-X)
    local CREAM = C(241, 233, 206) -- bold stripe
    local DUSK  = C(197, 184, 152) -- stripe in shadow
    local TAN   = C(158, 128, 88)  -- husk tip

    -- ── teardrop profile: {y, halfWidth, halfDepth} ───────────
    -- narrow point at the bottom, widest high up, rounded crown
    local prof = {
        { 0.0, 0.90, 0.80 },
        { 1.4, 1.60, 1.25 },
        { 3.5, 2.50, 1.75 },
        { 5.7, 3.30, 2.15 },
        { 7.9, 4.00, 2.40 },
        { 10.1, 4.55, 2.55 },
        { 12.3, 4.75, 2.60 },
        { 14.4, 4.50, 2.45 },
        { 16.2, 3.70, 2.05 },
        { 17.6, 2.50, 1.50 },
        { 18.6, 1.10, 0.90 },
    }

    local function at(y)
        for i = 1, #prof - 1 do
            local a, b = prof[i], prof[i + 1]
            if y <= b[1] or i == #prof - 1 then
                local t = math.clamp((y - a[1]) / (b[1] - a[1]), 0, 1)
                return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
            end
        end
        return prof[1][2], prof[1][3]
    end

    -- ── smooth core mass so the silhouette is not purely square
    part(m, BALL, Vector3.new(8.4, 16.2, 4.5), CFrame.new(0, 9.9, 0), SHADE, FABRIC)
    -- husk point at the base, grounded
    part(m, BALL, Vector3.new(3.2, 2.9, 2.6), CFrame.new(0.15, 1.45, 0), TAN, PEBBLE)

    -- ── stepped pixel body ────────────────────────────────────
    local rows = {
        { 1.50, 3.00, 2 },
        { 3.75, 2.95, 3 },
        { 6.05, 2.95, 3 },
        { 8.35, 2.95, 4 },
        { 10.65, 2.95, 4 },
        { 12.95, 2.95, 4 },
        { 15.20, 2.95, 4 },
        { 17.30, 2.85, 3 },
    }

    for r = 1, #rows do
        local y, h, n = rows[r][1], rows[r][2], rows[r][3]
        local hw, hd = at(y)
        local w = (2 * hw) / n + 0.34 -- +0.34 keeps neighbours overlapping
        for i = 1, n do
            local u = (n == 1) and 0 or (-1 + 2 * (i - 1) / (n - 1))
            local x = u * (hw - w * 0.5)
            local wob = 1 + 0.05 * math.sin(r * 2.7 + i * 1.9)
            local dy = 0.07 * math.sin(r * 1.3 + i * 2.4)
            -- jitter must never push a block through the ground plane
            local yc = math.max(y + dy, h * 0.5)
            local d = 2 * hd * (1 - 0.10 * math.abs(u)) -- edges read flatter
            local col = INK
            if u < -0.34 then
                col = LIT
            elseif u > 0.40 then
                col = SHADE
            end
            if r == 1 then
                col = (u < 0) and INK or SHADE
            end
            part(m, BLOCK, Vector3.new(w * wob, h, d), CFrame.new(x, yc, 0), col, FABRIC)
        end
    end

    -- rounded crown cube, offset to the lit side
    part(m, BLOCK, Vector3.new(2.4, 1.9, 2.1), CFrame.new(-0.35, 18.60, -0.1), LIT, FABRIC)

    -- ── bold cream stripes, converging toward the tip ─────────
    local function stripe(y, x, w, h, t, col)
        local _, hd = at(y)
        part(m, BLOCK, Vector3.new(w, h, t), CFrame.new(x, y, hd - 0.30), col, FABRIC)
    end

    -- wide stripe, left of centre
    stripe(6.60, -1.55, 2.00, 4.60, 1.10, CREAM)
    stripe(10.80, -2.10, 2.20, 4.40, 1.10, CREAM)
    stripe(14.60, -1.95, 2.00, 4.00, 1.10, DUSK)
    -- narrower stripe, right of centre
    stripe(7.40, 1.35, 1.50, 4.40, 1.05, DUSK)
    stripe(11.40, 1.85, 1.60, 4.20, 1.05, CREAM)
    stripe(15.00, 1.60, 1.50, 3.60, 1.05, CREAM)

    -- faint stripe carried around onto the back face
    do
        local _, hd = at(10.4)
        part(m, BLOCK, Vector3.new(2.2, 7.0, 1.0), CFrame.new(-1.0, 10.4, -(hd - 0.30)), DUSK, FABRIC)
    end

    -- central seam ridge between the stripes (CYL, length along local X → stood upright)
    part(
        m,
        CYL,
        Vector3.new(8.0, 0.90, 0.90),
        CFrame.new(0.15, 11.0, 2.45) * CFrame.Angles(0, 0, math.rad(90)),
        LIT,
        FABRIC
    )

    -- pale attachment scar just above the point, sunk into the shell
    do
        local _, hd = at(2.4)
        part(m, BLOCK, Vector3.new(1.5, 1.5, 0.9), CFrame.new(0.10, 2.40, hd - 0.45), DUSK, FABRIC)
    end
end

function Meadow.seeds.WheatGrain(m)
	-- palette: golden kernel, warm shadow, pale tip
	local base   = C(232, 180, 80)
	local mid    = C(212, 154, 62)
	local shadow = C(172, 120, 46)
	local deep   = C(118, 78, 28)
	local light  = C(248, 218, 138)
	local tip    = C(238, 210, 140)
	local pale   = C(244, 236, 208)

	-- smooth core mass so the silhouette is not purely square
	-- kept tucked behind the slab fronts so the crease and germ stay visible
	part(m, BALL, Vector3.new(7.6, 13.4, 5.8), CFrame.new(0, 7.4, -1.0), shadow)
	part(m, BALL, Vector3.new(6.6, 6.6, 4.6), CFrame.new(0.1, 3.4, -1.05), shadow)

	-- stepped blocky body: plump through the middle, tapering top and bottom
	local slabs = {
		{ y = 0.60,  h = 1.2, w = 0.50, c = shadow, yaw =  2.5, dx =  0.05, dz = -0.05 },
		{ y = 2.00,  h = 2.4, w = 0.80, c = mid,    yaw = -3.0, dx = -0.10, dz =  0.10 },
		{ y = 4.00,  h = 2.8, w = 0.94, c = base,   yaw =  1.5, dx =  0.10, dz =  0.05 },
		{ y = 6.20,  h = 3.0, w = 1.00, c = base,   yaw = -1.5, dx =  0.00, dz = -0.05 },
		{ y = 8.60,  h = 3.0, w = 0.97, c = base,   yaw =  2.0, dx = -0.05, dz =  0.08 },
		{ y = 10.80, h = 2.6, w = 0.87, c = base,   yaw = -2.5, dx =  0.10, dz = -0.06 },
		{ y = 12.60, h = 2.2, w = 0.70, c = light,  yaw =  3.0, dx = -0.10, dz =  0.04 },
		{ y = 14.00, h = 1.8, w = 0.50, c = tip,    yaw = -2.0, dx =  0.05, dz =  0.00 },
	}
	for _, s in ipairs(slabs) do
		part(m, BLOCK, Vector3.new(8.6 * s.w, s.h, 5.2 * s.w),
			CFrame.new(s.dx, s.y, -0.9 + s.dz) * CFrame.Angles(0, math.rad(s.yaw), 0),
			s.c, FABRIC)
	end

	-- the two front cheeks; the gap between them becomes the crease
	local lobes = {
		{ y = 4.00,  w = 0.94, s = 2.7, d = 2.4, xl = -1.90, xr = 1.95 },
		{ y = 6.20,  w = 1.00, s = 2.9, d = 2.6, xl = -2.05, xr = 2.00 },
		{ y = 8.60,  w = 0.97, s = 2.8, d = 2.5, xl = -1.95, xr = 2.05 },
		{ y = 10.80, w = 0.87, s = 2.5, d = 2.4, xl = -1.70, xr = 1.78 },
		{ y = 12.60, w = 0.70, s = 2.0, d = 1.9, xl = -1.35, xr = 1.40 },
	}
	for i, l in ipairs(lobes) do
		local front = -0.9 + 2.6 * l.w
		local z = front - 0.8 + l.d * 0.5
		local lc = (i == 3) and base or light          -- lit side: -X
		local rc = (i % 2 == 0) and shadow or mid
		part(m, BLOCK, Vector3.new(l.s, l.s, l.d),
			CFrame.new(l.xl, l.y, z) * CFrame.Angles(0, math.rad(6 - i), 0), lc, FABRIC)
		part(m, BLOCK, Vector3.new(l.s * 0.96, l.s, l.d * 0.95),
			CFrame.new(l.xr, l.y - 0.1, z - 0.2) * CFrame.Angles(0, math.rad(-4 + i), 0), rc, FABRIC)
	end

	-- deep groove sunk between the cheeks
	local grooves = {
		{ y = 3.60,  h = 3.6, w = 1.35, z = 1.05 },
		{ y = 6.60,  h = 3.4, w = 1.25, z = 1.40 },
		{ y = 9.40,  h = 3.2, w = 1.30, z = 1.25 },
		{ y = 11.80, h = 2.6, w = 1.10, z = 0.75 },
	}
	for i, g in ipairs(grooves) do
		part(m, BLOCK, Vector3.new(g.w, g.h, 1.8),
			CFrame.new(0.05 + (i % 2) * 0.14, g.y, g.z) * CFrame.Angles(0, math.rad(2.5), 0),
			deep, FABRIC)
	end

	-- germ scar at the foot of the crease, standing proud of the core mass
	part(m, BLOCK, Vector3.new(2.2, 1.7, 1.5), CFrame.new(0.15, 1.9, 0.95)
		* CFrame.Angles(0, math.rad(-4), 0), deep, PEBBLE)

	-- lit shoulder cubes, -X and -Z only
	part(m, BLOCK, Vector3.new(1.9, 1.9, 1.9), CFrame.new(-4.10, 6.60, -0.20)
		* CFrame.Angles(0, math.rad(7), 0), light, FABRIC)
	part(m, BLOCK, Vector3.new(1.7, 1.7, 1.7), CFrame.new(-3.90, 9.20, 0.60)
		* CFrame.Angles(0, math.rad(-5), 0), light, FABRIC)
	part(m, BLOCK, Vector3.new(1.7, 1.7, 1.7), CFrame.new(-2.40, 4.20, -3.40)
		* CFrame.Angles(0, math.rad(9), 0), tip, FABRIC)
	part(m, BLOCK, Vector3.new(1.5, 1.5, 1.5), CFrame.new(-1.40, 11.60, -3.00)
		* CFrame.Angles(0, math.rad(-8), 0), light, FABRIC)

	-- shaded cubes on the away side
	part(m, BLOCK, Vector3.new(1.9, 1.9, 1.9), CFrame.new(4.00, 7.20, -0.40)
		* CFrame.Angles(0, math.rad(-6), 0), shadow, FABRIC)
	part(m, BLOCK, Vector3.new(1.7, 1.7, 1.7), CFrame.new(3.90, 9.90, -1.40)
		* CFrame.Angles(0, math.rad(4), 0), mid, FABRIC)
	part(m, BLOCK, Vector3.new(1.6, 1.6, 1.6), CFrame.new(3.00, 4.40, -3.30)
		* CFrame.Angles(0, math.rad(-9), 0), shadow, FABRIC)

	-- speckles, each sunk half-deep into the mass it sits on
	part(m, BLOCK, Vector3.new(1.0, 1.0, 1.0), CFrame.new(-4.20, 5.00, 0.90), pale, FABRIC)
	part(m, BLOCK, Vector3.new(0.9, 0.9, 0.9), CFrame.new(-2.60, 11.55, 3.05), pale, FABRIC)
	part(m, BLOCK, Vector3.new(0.9, 0.9, 0.9), CFrame.new(3.30, 7.20, 3.30), deep, FABRIC)

	-- pale crown the bristle grows out of
	part(m, BLOCK, Vector3.new(2.6, 1.6, 2.0), CFrame.new(0.05, 15.10, -0.70)
		* CFrame.Angles(0, math.rad(6), 0), pale, FABRIC)

	-- tiny bristle: three fine hairs leaning apart, rooted inside the crown
	part(m, CYL, Vector3.new(3.2, 0.80, 0.80), CFrame.new(0.106, 17.00, -0.489)
		* CFrame.Angles(math.rad(4), 0, math.rad(88)), pale, FABRIC)
	part(m, CYL, Vector3.new(2.4, 0.70, 0.70), CFrame.new(1.040, 16.46, -0.309)
		* CFrame.Angles(math.rad(2), 0, math.rad(76)), tip, FABRIC)
	part(m, CYL, Vector3.new(2.0, 0.62, 0.62), CFrame.new(-0.791, 16.33, -0.951)
		* CFrame.Angles(math.rad(-3), 0, math.rad(101)), pale, FABRIC)
end

function Meadow.seeds.PumpkinSeed(m)
	-- Тыквенное семечко: плоский овал, бледная сердцевина и поднятый тёплый ободок.
	local RIM      = C(232, 140,  56)
	local RIM_DARK = C(183,  95,  37)
	local RIM_LIT  = C(250, 181, 103)
	local RUST     = C(150,  69,  31)
	local CREAM    = C(246, 234, 203)
	local CREAM_D  = C(212, 193, 155)
	local CREAM_L  = C(255, 251, 236)

	local RX, RY, CY = 4.9, 7.1, 8.4      -- полуширина, полувысота, центр овала
	local RIM_Z = 4.6                     -- ободок толще лицевой пластины: он и есть валик
	local FACE_Z = 1.25                   -- лицо утоплено: его перёд 1.9, перёд ободка 2.3
	local DET_Z  = 1.85                   -- мелочь поверх лица, но не глубже переда ободка
	local rng = Random.new(70413)

	-- всё семечко чуть откинуто назад, чтобы плоскость смотрела на зрителя.
	-- Подъём 0.45: наклон в 8 градусов превращает половину толщины валика
	-- в 0.34 студа вниз, и без запаса нижний кубик уходит под ноль.
	local ORIGIN = CFrame.new(0, 0.45, 0) * CFrame.Angles(math.rad(-8), 0, 0)
	local function at(x, y, z, roll)
		local cf = ORIGIN * CFrame.new(x, y, z)
		if roll then
			cf = cf * CFrame.Angles(0, 0, roll)
		end
		return cf
	end
	local function jit(a)
		return (rng:NextNumber() - 0.5) * 2 * a
	end
	-- контур: эллипс, сверху поджатый в каплю
	local function halfW(t)
		return RX * math.sqrt(math.max(0, 1 - t * t)) * (1 - 0.17 * math.max(0, t))
	end

	-- гладкая сердцевина: плоский эллиптический диск, его торец виден в стыках ободка
	part(m, CYL, Vector3.new(3.2, RY * 2 - 0.3, RX * 2 - 0.3),
		at(0, CY, 0) * CFrame.Angles(0, math.rad(90), 0), RIM, FABRIC)
	-- гладкая спинка, чтобы сзади силуэт не читался коробкой
	part(m, BALL, Vector3.new(RX * 1.78, RY * 1.78, 3.7), at(-0.15, CY - 0.2, -0.55), CREAM_D, FABRIC)

	-- Ободок: кубы по контуру. Размер считается отдельно по X и по Y от того,
	-- как быстро контур бежит вдоль этой оси. Один общий размер давал щели на
	-- боках, где контур идёт вертикально и шаг по Y самый длинный.
	local N = 20
	local stepA = math.pi * 2 / N
	for i = 0, N - 1 do
		local a = i * stepA + 0.22
		local sa, ca = math.sin(a), math.cos(a)
		local k = 1 - 0.17 * math.max(0, sa)
		local x = RX * ca * k
		local y = CY + RY * sa
		local sx = math.abs(RX * sa) * stepA * 1.15 + 1.7   -- 1.7 — толщина валика поперёк контура
		local sy = math.abs(RY * ca) * stepA * 1.15 + 1.7

		local col = RIM
		if x < -1.3 then
			col = RIM_LIT          -- свет слева
		elseif x > 1.7 then
			col = RIM_DARK
		end
		if i % 7 == 3 and x > -1.3 then
			col = RIM_DARK         -- редкая тёмная крапина, но не по светлой стороне
		end
		if sa < -0.86 then
			col = RUST             -- рубчик там, где семечко держалось
		elseif sa > 0.82 then
			col = RIM_DARK
		end

		part(m, BLOCK, Vector3.new(sx + jit(0.08), sy + jit(0.08), RIM_Z + jit(0.25)),
			at(x, y, 0, jit(0.05)), col, FABRIC)
	end

	-- носик
	part(m, BLOCK, Vector3.new(1.9, 1.8, RIM_Z - 0.9), at(0.28, CY + RY + 1.25, 0, 0.09), RIM_DARK, FABRIC)
	part(m, BLOCK, Vector3.new(1.25, 1.3, RIM_Z - 1.9), at(0.62, CY + RY + 2.3, 0, -0.14), RUST, FABRIC)

	-- лицевая сторона: ступенчатая стопка кремовых плиток, заправленных под ободок
	local rows = { 3.3, 5.4, 7.5, 9.6, 11.7, 13.5 }
	for i, y in ipairs(rows) do
		local t = (y - CY) / RY
		local w = (halfW(t) - 0.6) * 2
		local h = (i == #rows) and 2.4 or 2.6
		local col = CREAM
		if i == 1 or i == #rows then
			col = CREAM_D
		end
		part(m, BLOCK, Vector3.new(w, h, 1.3), at(jit(0.2), y, FACE_Z, jit(0.035)), col, FABRIC)
	end

	-- шов вдоль семечка, слегка не по центру; нижнее звено заходит на верхнее
	part(m, BLOCK, Vector3.new(0.75, 6.2, 0.8), at(-0.45, 10.2, DET_Z, 0.04), CREAM_D, FABRIC)
	part(m, BLOCK, Vector3.new(0.7, 3.0, 0.75), at(-0.2, 6.1, DET_Z, -0.07), CREAM_D, FABRIC)

	-- блики только слева
	part(m, BLOCK, Vector3.new(1.5, 1.5, 0.85), at(-2.5, 11.4, DET_Z, 0.05), CREAM_L, FABRIC)
	part(m, BLOCK, Vector3.new(1.35, 1.35, 0.85), at(-3.0, 9.3, DET_Z, -0.04), CREAM_L, FABRIC)

	-- тень справа
	part(m, BLOCK, Vector3.new(1.4, 1.4, 0.8), at(2.7, 5.6, DET_Z, 0.03), CREAM_D, FABRIC)
	part(m, BLOCK, Vector3.new(1.2, 1.2, 0.8), at(3.0, 8.1, DET_Z, -0.05), CREAM_D, FABRIC)

	-- крапины
	part(m, BLOCK, Vector3.new(0.85, 0.85, 0.8), at(1.4, 12.6, DET_Z), RIM_LIT, FABRIC)
	part(m, BLOCK, Vector3.new(0.8, 0.8, 0.8), at(2.1, 4.6, DET_Z, 0.08), RIM_LIT, FABRIC)
	part(m, BLOCK, Vector3.new(0.75, 0.75, 0.8), at(-1.6, 3.9, DET_Z), CREAM_D, FABRIC)
end

function Meadow.seeds.StrawberrySeed(m)
  local rng = Random.new(90217)

  local SHADOW  = C(120, 66, 12)
  local DEEP    = C(170, 100, 18)
  local BASE    = C(226, 152, 38)
  local WARM    = C(243, 183, 60)
  local HILITE  = C(255, 212, 96)
  local FLASH   = C(255, 240, 152)
  local TIPTONE = C(255, 250, 206)

  -- smooth core mass: keeps the droplet from reading as a pure brick,
  -- and fills every gap between the stepped block shell
  part(m, BALL, Vector3.new(8.8, 10.2, 8.4), CFrame.new(0, 8.7, 0), DEEP, FABRIC)
  part(m, BALL, Vector3.new(6.4, 6.0, 6.2), CFrame.new(0.15, 4.0, -0.2), DEEP, FABRIC)
  part(m, BALL, Vector3.new(5.4, 5.6, 5.2), CFrame.new(-0.2, 13.4, 0.15), BASE, FABRIC)

  -- flat footing so the seed sits on the soil
  part(m, BLOCK, Vector3.new(4.4, 1.6, 4.1),
    CFrame.new(0, 0.8, 0) * CFrame.Angles(0, math.rad(11), 0), SHADOW, FABRIC)

  -- stepped droplet profile: narrow foot, widest just below middle, rounded crown.
  -- the first ring sits at y = 1.85 so that even the tallest jittered block
  -- keeps its underside above y = 0
  local levels = {
    { y = 1.85,  r = 2.45, n = 3, s = 2.0, a = 0.55 },
    { y = 3.10,  r = 3.35, n = 3, s = 2.3, a = 1.35 },
    { y = 4.90,  r = 4.10, n = 4, s = 2.5, a = 0.25 },
    { y = 6.80,  r = 4.65, n = 4, s = 2.6, a = 1.05 },
    { y = 8.70,  r = 4.90, n = 5, s = 2.6, a = 0.15 },
    { y = 10.60, r = 4.75, n = 4, s = 2.5, a = 0.85 },
    { y = 12.40, r = 4.20, n = 4, s = 2.4, a = 0.35 },
    { y = 14.10, r = 3.30, n = 3, s = 2.2, a = 1.15 },
    { y = 15.70, r = 2.30, n = 3, s = 1.8, a = 0.45 },
  }

  for i = 1, #levels do
    local lv = levels[i]
    local up = (lv.y - 1.85) / 13.85
    for k = 0, lv.n - 1 do
      local ang = lv.a + (k / lv.n) * math.pi * 2 + rng:NextNumber(-0.16, 0.16)
      -- light comes from -X,-Z, so that flank carries the yellow
      local lit = -(math.cos(ang) + math.sin(ang)) * 0.7071
      local col
      if lit > 0.42 then
        if up > 0.52 then
          col = FLASH
        elseif up > 0.18 then
          col = HILITE
        else
          col = WARM
        end
      elseif lit > -0.05 then
        col = (up > 0.28) and WARM or BASE
      elseif lit > -0.62 then
        col = (up > 0.22) and BASE or DEEP
      else
        col = (up > 0.45) and DEEP or SHADOW
      end

      local sz = lv.s + rng:NextNumber(-0.14, 0.16)
      local rad = lv.r * 0.78 + rng:NextNumber(-0.12, 0.10)
      local yy = lv.y + rng:NextNumber(-0.10, 0.10)
      part(m, BLOCK,
        Vector3.new(sz, sz * (1.0 + rng:NextNumber(0, 0.18)), sz * (0.94 + rng:NextNumber(0, 0.14))),
        CFrame.new(math.cos(ang) * rad, yy, math.sin(ang) * rad)
          * CFrame.Angles(
              rng:NextNumber(-0.09, 0.09),
              -ang + rng:NextNumber(-0.13, 0.13),
              rng:NextNumber(-0.09, 0.09)),
        col, FABRIC)
    end
  end

  -- pale crown tip, sunk into the top ball so it cannot read as a floating cube
  part(m, BLOCK, Vector3.new(1.7, 1.5, 1.6),
    CFrame.new(-0.35, 16.35, -0.25) * CFrame.Angles(math.rad(6), math.rad(24), math.rad(-8)),
    TIPTONE, FABRIC)

  -- dark seam down the shaded flank. its radius follows the droplet profile
  -- instead of staying constant, so no chunk hangs off the narrow crown
  local seamAng = 0.52
  for s = 0, 5 do
    local t = s / 5
    local sy = 6.4 + t * 6.2
    local prof = math.sqrt(math.max(0.05, 1 - ((sy - 8.7) / 6.0) ^ 2))
    local sr = 4.15 * prof
    local wob = seamAng + math.sin(t * 2.6) * 0.10
    part(m, BLOCK, Vector3.new(1.7, 1.8, 1.65),
      CFrame.new(math.cos(wob) * sr, sy, math.sin(wob) * sr)
        * CFrame.Angles(0, -wob, math.rad(4)),
      SHADOW, FABRIC)
  end

  -- rounded crease core in the widest band, standing just proud of the surface.
  -- a CYL runs along its local X, so the 90 degree roll about Z stands it upright
  part(m, CYL, Vector3.new(2.6, 1.2, 1.2),
    CFrame.new(3.63, 8.85, 2.27) * CFrame.Angles(0, 0, math.rad(90)),
    DEEP, FABRIC)

  -- glossy specular chip, pressed into the lit shoulder of the crown
  part(m, BLOCK, Vector3.new(1.6, 1.4, 1.5),
    CFrame.new(-2.05, 12.70, -2.00) * CFrame.Angles(math.rad(-9), math.rad(41), math.rad(7)),
    FLASH)
end

function Meadow.seeds.CloverSeed(m)
	-- CloverSeed: chunky pixel heart, spring green fading to pale yellow-green,
	-- notched crown, lit from -X.

	local BASE  = C(126, 192, 84)
	local SHADE = C(86, 148, 64)
	local DEEP  = C(58, 110, 50)
	local LIGHT = C(174, 216, 114)
	local PALE  = C(226, 242, 170)
	local pal = { DEEP, SHADE, BASE, LIGHT, PALE }
	local TOP = 16.8

	-- discrete 5-step ramp: height drives the yellow-green fade, -X is the lit side
	local function tone(x, y, z)
		local t = math.clamp(y / TOP, 0, 1)
		local lv = 1.30 + t * 2.40
		lv = lv - x * 0.17
		lv = lv + (z or 0) * 0.09
		lv = lv + math.max(0, y - 13.0) * 0.24
		lv = lv + 0.32 * math.sin(x * 2.3 + y * 1.7)
		local i = math.clamp(math.floor(lv + 0.5), 1, 5)
		return pal[i]
	end

	-- Stepped heart silhouette: point at the bottom, widest at ~2/3, two lobes on top.
	-- Heights are set so each row overlaps the one below by >= 17% of its own length
	-- even when the y-jitter pulls both rows apart. Spans, bottom to top:
	--   0.00-2.10 1.50-4.20 3.50-6.40 5.65-8.65 7.85-10.95 10.10-13.10 12.15-15.05 14.10-16.80
	local rows = {
		{ y = 1.05,  h = 2.10, w = 2.2, d = 3.2, xs = { 0.0 } },
		{ y = 2.85,  h = 2.70, w = 2.8, d = 3.8, xs = { -1.2, 1.2 } },
		{ y = 4.95,  h = 2.90, w = 2.8, d = 4.2, xs = { -2.3, 0.0, 2.3 } },
		{ y = 7.15,  h = 3.00, w = 2.8, d = 4.5, xs = { -3.5, -1.2, 1.2, 3.5 } },
		{ y = 9.40,  h = 3.10, w = 2.9, d = 4.6, xs = { -4.6, -2.4, -0.1, 2.2, 4.4 } },
		{ y = 11.60, h = 3.00, w = 2.8, d = 4.5, xs = { -4.7, -2.5, -0.2, 2.3, 4.6 } },
		{ y = 13.60, h = 2.90, w = 2.7, d = 4.1, xs = { -4.3, -2.1, 2.2, 4.3 } },
		{ y = 15.45, h = 2.70, w = 2.5, d = 3.6, xs = { -3.4, 3.1 } },
	}

	for ri, row in ipairs(rows) do
		for _, x in ipairs(row.xs) do
			local jz = 0.22 * math.sin(x * 1.7 + ri * 2.1)
			local jw = 0.18 * math.sin(x * 3.1 + ri * 1.3)
			local jy = (ri == 1) and 0 or 0.06 * math.sin(x * 0.9 + ri * 2.7)
			local rot = (ri == 1) and 0 or math.rad(3.5 * math.sin(x * 1.3 + ri * 0.9))
			part(m, BLOCK,
				Vector3.new(row.w + jw, row.h, row.d),
				CFrame.new(x, row.y + jy, jz) * CFrame.Angles(0, 0, rot),
				tone(x, row.y, jz), FABRIC)
		end
	end

	-- two smooth lobe masses under the top blocks so the crown is not square
	part(m, BALL, Vector3.new(5.2, 5.2, 4.4),
		CFrame.new(-3.4, 14.0, -0.1), LIGHT, FABRIC)
	part(m, BALL, Vector3.new(5.0, 5.1, 4.2),
		CFrame.new(3.5, 13.8, 0.0), BASE, FABRIC)

	-- the notch: a dark floor between the lobes and two slanted walls forming the V.
	-- The floor also bridges the deliberate x gap in the top rows.
	part(m, BLOCK, Vector3.new(2.7, 1.9, 3.6),
		CFrame.new(0.0, 12.75, -0.2), DEEP, FABRIC)
	part(m, BLOCK, Vector3.new(1.5, 2.3, 3.4),
		CFrame.new(-1.85, 14.15, -0.1) * CFrame.Angles(0, 0, math.rad(-21)), SHADE, FABRIC)
	part(m, BLOCK, Vector3.new(1.4, 2.2, 3.3),
		CFrame.new(1.95, 14.05, -0.1) * CFrame.Angles(0, 0, math.rad(19)), SHADE, FABRIC)

	-- seam running up the front face, sunk into the body so it cannot detach
	part(m, BLOCK, Vector3.new(0.9, 3.4, 0.9),
		CFrame.new(0.15, 5.6, 2.05) * CFrame.Angles(0, 0, math.rad(4)), DEEP, PEBBLE)
	part(m, BLOCK, Vector3.new(0.9, 3.0, 0.9),
		CFrame.new(0.45, 8.6, 2.15) * CFrame.Angles(0, 0, math.rad(-5)), SHADE, PEBBLE)

	-- speckles hugging the body surface: the ellipsoid spans y 6.0..13.2 and lies
	-- wholly inside the solid middle rows, so no speck can drift into the notch
	pixels(m, 0, 9.6, 0.0, 5.2, 3.6, 2.25, 7, 1.15, { LIGHT, PALE, SHADE }, 21, FABRIC)
end

function Meadow.seeds.DaisySeed(m)
	-- DaisySeed: slim ribbed grey achene, blocky stepped body, soft white pappus tuft.
	local base  = C(162, 157, 145)
	local shade = C(103, 100,  92)
	local light = C(211, 208, 196)
	local warm  = C(134, 117,  90)
	local fluff = C(247, 247, 242)

	-- smooth core mass: kept narrower than the rows and stopped inside row 6,
	-- so it rounds the silhouette instead of swallowing the taper.
	part(m, CYL, Vector3.new(7.0, 1.8, 1.8),
		CFrame.new(0, 3.72, 0) * CFrame.Angles(0, 0, math.rad(90)), shade, FABRIC)
	part(m, BALL, Vector3.new(2.55, 2.55, 2.55),
		CFrame.new(0.05, 3.6, -0.05), base, FABRIC)

	-- flat foot: the seed sits on the ground and hides the cylinder's bottom cap
	part(m, BLOCK, Vector3.new(2.05, 0.66, 1.95),
		CFrame.new(0, 0.33, 0.06) * CFrame.Angles(0, math.rad(9), 0), shade, FABRIC)

	-- stepped block body, widest at the third row
	local rows = {
		{y = 0.85, w = 1.70, h = 1.50, d = 1.60, r =   7},
		{y = 2.05, w = 2.20, h = 1.90, d = 2.10, r =  -5},
		{y = 3.45, w = 2.60, h = 2.10, d = 2.50, r =  11},
		{y = 4.85, w = 2.50, h = 2.00, d = 2.40, r =  -8},
		{y = 6.10, w = 2.20, h = 1.90, d = 2.10, r =   6},
		{y = 7.25, w = 1.80, h = 1.70, d = 1.70, r = -12},
		{y = 8.30, w = 1.40, h = 1.40, d = 1.35, r =  15},
	}
	for i, rw in ipairs(rows) do
		local tone = (i % 3 == 1) and base or ((i % 3 == 2) and C(151, 147, 136) or C(171, 166, 152))
		part(m, BLOCK, Vector3.new(rw.w, rw.h, rw.d),
			CFrame.new(0.06 * math.sin(i * 2.3), rw.y, 0.05 * math.cos(i * 1.7))
				* CFrame.Angles(0, math.rad(rw.r), 0), tone, FABRIC)

		-- one chip per row: lit chips on -X/-Z, shadow chips on +X/+Z
		local sgn = (i % 2 == 0) and 1 or -1
		local cs = 1.15 + 0.35 * math.abs(math.sin(i * 1.9))
		part(m, BLOCK, Vector3.new(cs, cs * 0.94, cs * 0.92),
			CFrame.new(sgn * rw.w * 0.40, rw.y + 0.12 * sgn, sgn * rw.d * 0.34)
				* CFrame.Angles(0, math.rad(rw.r + 20 * sgn), 0),
			(sgn < 0) and light or shade, FABRIC)
	end

	-- ribs running up the spindle, unevenly spaced, each riding the core surface
	local ribYaw = { 18, 104, 197, 289 }
	for i, yaw in ipairs(ribYaw) do
		local a = math.rad(yaw)
		local len = 5.4 + 0.5 * math.sin(i * 2.4)
		part(m, BLOCK, Vector3.new(0.42, len, 0.42),
			CFrame.new(math.cos(a) * 1.02, 4.3 + 0.15 * math.cos(i * 1.6), math.sin(a) * 1.02)
				* CFrame.Angles(0, -a, 0),
			(i % 2 == 0) and warm or shade, FABRIC)
	end

	-- seam band just under the shoulder
	part(m, BLOCK, Vector3.new(2.45, 0.34, 2.35),
		CFrame.new(0, 5.85, 0) * CFrame.Angles(0, math.rad(13), math.rad(2)), warm, FABRIC)

	-- speckles on the husk
	pixels(m, 0, 4.2, 0, 1.12, 3.1, 1.08, 9, 0.55, { shade, warm, light }, 8123, FABRIC)

	-- beak: thin stalk carrying the tuft, leaning slightly forward
	part(m, BLOCK, Vector3.new(1.15, 0.9, 1.1),
		CFrame.new(0.04, 9.05, 0.06) * CFrame.Angles(0, math.rad(22), 0), light, FABRIC)
	part(m, CYL, Vector3.new(3.2, 0.8, 0.8),
		CFrame.new(0.06, 10.1, 0.14) * CFrame.Angles(math.rad(4), 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
		warm, FABRIC)

	-- pappus hub
	local hx, hy, hz = 0.08, 11.85, 0.28
	part(m, BALL, Vector3.new(1.9, 1.9, 1.9), CFrame.new(hx, hy, hz), fluff, FABRIC)

	-- feathery filaments radiating up and out
	for i = 1, 8 do
		local yaw  = (i - 1) * (math.pi * 2 / 8) + 0.31 + 0.11 * math.sin(i * 3.1)
		local tilt = math.rad(51 + 13 * math.sin(i * 2.1) + 4 * math.cos(i * 1.3))
		local len  = 4.7 + 0.9 * math.sin(i * 1.7 + 0.6)
		local dx = math.sin(tilt) * math.cos(yaw)
		local dy = math.cos(tilt)
		local dz = -math.sin(tilt) * math.sin(yaw)
		local cf = CFrame.new(hx + dx * len * 0.42, hy + dy * len * 0.42, hz + dz * len * 0.42)
			* CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, -tilt)
		local lit = (dx + dz) < 0
		part(m, BLOCK, Vector3.new(0.72, len, 0.66), cf, lit and fluff or light, FABRIC)

		-- three of them carry a soft blocky tip
		if i == 2 or i == 5 or i == 7 then
			part(m, BLOCK, Vector3.new(1.25, 1.15, 1.15),
				CFrame.new(hx + dx * len * 0.9, hy + dy * len * 0.9, hz + dz * len * 0.9)
					* CFrame.Angles(0, yaw, math.rad(9 * (i % 2 == 0 and 1 or -1))),
				lit and fluff or light, FABRIC)
		end
	end
end

function Meadow.plants.AppleTree(m)
	local rnd = Random.new(4711)

	-- palette -------------------------------------------------------------
	local barkDark  = C(78, 54, 38)
	local barkMid   = C(101, 71, 48)
	local barkWarm  = C(122, 90, 60)
	local g1 = C(34, 86, 46)
	local g2 = C(48, 110, 54)
	local g3 = C(70, 140, 64)
	local g4 = C(104, 174, 88)
	local appleRed  = C(178, 38, 44)
	local appleLit  = C(214, 62, 58)

	local V = Vector3.new

	-- helper: a limb running from a to b, local X aligned with the direction
	local function limb(a, b, d, col)
		local dir = b - a
		local len = dir.Magnitude
		local mid = (a + b) * 0.5
		local cf
		if math.abs(dir.Unit.Y) > 0.995 then
			cf = CFrame.new(mid) * CFrame.Angles(0, 0, math.rad(90))
		else
			cf = CFrame.lookAt(mid, mid + dir) * CFrame.Angles(0, math.rad(90), 0)
		end
		return part(m, CYL, V(len + d * 0.4, d, d), cf, col, WOOD)
	end

	local function knuckle(p, d, col)
		return part(m, BALL, V(d, d, d), CFrame.new(p), col, WOOD)
	end

	-- trunk: tapered vertical stack, leaning a touch and drifting back ------
	-- every joint overlaps its neighbour by 1.6 studs (24-27% of a segment)
	local trunk = {
		{ 0.00,  0.0,  7.0, 11.0,  0.00, barkMid },
		{ 0.40,  5.4, 12.0,  9.2,  0.20, barkWarm },
		{ 0.90, 10.4, 17.0,  7.8,  0.30, barkMid },
		{ 1.20, 15.4, 22.0,  6.8,  0.00, barkWarm },
		{ 0.90, 20.4, 26.6,  5.9, -0.50, barkMid },
		{ 0.30, 25.0, 30.8,  5.0, -0.90, barkDark },
	}
	for _, t in ipairs(trunk) do
		local y0, y1 = t[2], t[3]
		part(m, CYL, V(y1 - y0, t[4], t[4]),
			CFrame.new(t[1], (y0 + y1) * 0.5, t[5]) * CFrame.Angles(0, 0, math.rad(90)),
			t[6], WOOD)
	end

	-- flared root buttresses, each one sitting exactly on the ground -------
	local roots = {
		{ 0.55, 2.7 }, { 1.55, 2.3 }, { 2.70, 3.0 }, { 3.90, 2.2 }, { 5.25, 2.6 },
	}
	for i, r in ipairs(roots) do
		local ang, rad = r[1], r[2]
		local dist = 4.6 + rad * 0.22 + (i % 2) * 0.4
		part(m, BALL, V(rad * 2.4, rad * 2.0, rad * 2.4),
			CFrame.new(math.sin(ang) * dist, rad, math.cos(ang) * dist),
			i % 2 == 0 and barkMid or barkWarm, WOOD)
	end
	-- two roots crawling out along the soil, axes lifted so the cylinder
	-- undersides (and their end padding) stay clear of y = 0
	limb(V(0, 2.4, 0), V(6.8, 2.0, 3.4), 3.4, barkMid)
	limb(V(0, 2.4, 0), V(-4.2, 1.9, -5.9), 3.2, barkDark)

	-- bark plates: thin slabs, long axis up, thin axis along the normal ----
	local plates = {
		{ 0.2, 7.0, 0.1, 0.85, 0.53, 4.1, 2.0, 5.5, 1.0, 6 },
		{ 0.7, 12.5, 0.3, -0.50, 0.87, 3.5, 1.7, 4.5, 0.9, -7 },
		{ 1.2, 17.5, 0.0, 0.20, -0.98, 3.0, 1.5, 4.0, 0.8, 4 },
		{ 0.1, 4.2, 0.0, -0.90, -0.44, 4.8, 2.2, 4.6, 1.1, -5 },
	}
	for _, p in ipairs(plates) do
		local ang = math.atan2(p[4], p[5])
		part(m, BLOCK, V(p[7], p[8], p[9]),
			CFrame.new(p[1] + p[4] * p[6], p[2], p[3] + p[5] * p[6])
				* CFrame.Angles(0, ang, 0) * CFrame.Angles(0, 0, math.rad(p[10])),
			barkDark, WOOD)
	end

	-- two main branches, both ends buried ---------------------------------
	local branches = {
		{
			nodes = { V(0.4, 14.6, 0.2), V(-4.2, 18.6, -1.6), V(-7.8, 22.4, -3.0), V(-10.6, 26.6, -4.0) },
			dias  = { 5.2, 4.0, 3.1, 2.2 },
		},
		{
			nodes = { V(0.9, 18.6, -0.2), V(5.0, 22.2, 2.0), V(8.4, 25.4, 3.6), V(10.7, 28.8, 4.4) },
			dias  = { 4.8, 3.6, 2.7, 2.0 },
		},
	}
	for bi, br in ipairs(branches) do
		for i = 1, #br.nodes - 1 do
			limb(br.nodes[i], br.nodes[i + 1], (br.dias[i] + br.dias[i + 1]) * 0.5,
				i == 1 and barkWarm or barkMid)
		end
		for i = 1, #br.nodes do
			knuckle(br.nodes[i], br.dias[i], i == #br.nodes and barkDark or barkMid)
		end
		-- a thinner offshoot climbing into the leaves
		local from = br.nodes[3]
		local to = bi == 1 and V(-7.0, 27.4, -0.2) or V(4.0, 27.0, 5.2)
		limb(from, to, 1.7, barkDark)
		knuckle(to, 1.7, barkDark)
	end

	-- canopy: overlapping ellipsoid lobes, darker low, brighter on top -----
	local lobes = {
		{ 0.0, 34.5, -0.5, 25.0, 20.0, 22.0, g2 },
		{ -8.2, 31.0, -2.0, 14.5, 13.5, 14.0, g1 },
		{ 8.0, 32.5, 2.5, 15.0, 14.0, 14.5, g3 },
		{ -1.5, 40.5, 1.0, 16.0, 12.0, 14.0, g3 },
		{ 5.0, 38.5, -2.5, 13.0, 11.0, 12.0, g2 },
		{ 1.5, 33.0, 7.5, 15.0, 13.0, 13.0, g3 },
		{ -2.0, 34.0, -8.0, 14.0, 12.5, 12.0, g1 },
		{ -6.0, 27.5, 2.0, 12.0, 10.0, 11.0, g1 },
		{ 6.5, 28.0, -4.0, 12.5, 10.5, 11.0, g2 },
		{ -3.5, 43.4, 2.0, 9.0, 6.2, 8.0, g4 },
		{ 9.5, 36.0, 4.5, 9.0, 7.5, 8.0, g4 },
	}
	for _, l in ipairs(lobes) do
		part(m, BALL, V(l[4], l[5], l[6]), CFrame.new(l[1], l[2], l[3]), l[7], GRASS)
	end

	-- is this point inside the union of every leaf lobe?
	local function insideCanopy(p)
		for _, l in ipairs(lobes) do
			local dx = (p.X - l[1]) / (l[4] * 0.5)
			local dy = (p.Y - l[2]) / (l[5] * 0.5)
			local dz = (p.Z - l[3]) / (l[6] * 0.5)
			if dx * dx + dy * dy + dz * dz < 1.0 then
				return true
			end
		end
		return false
	end

	-- march out from a lobe centre and keep the LAST point still inside the
	-- union: that is the true outer hull, not just one lobe's shell
	local function hullPoint(c, dir, back)
		local last = c
		for i = 1, 60 do
			local q = c + dir * (i * 0.7)
			if insideCanopy(q) then
				last = q
			end
		end
		return last - dir * back
	end

	-- a few chunky leaf clumps to rough up the silhouette edge -------------
	pixels(m, 0, 34.5, -0.5, 12.0, 9.6, 10.6, 9, 2.7, { g3, g2 }, 31, GRASS)
	pixels(m, -1.5, 40.5, 1.0, 7.4, 5.6, 6.5, 6, 2.2, { g4, g3 }, 77, GRASS)

	-- apples on the outer leaf surface, most of them facing the viewer -----
	local apples = {
		{ V(0.0, 34.5, -0.5), V(0.30, -0.55, 0.78), 3.3 },
		{ V(-8.2, 31.0, -2.0), V(-0.55, -0.28, 0.79), 3.0 },
		{ V(8.0, 32.5, 2.5), V(0.48, -0.22, 0.85), 3.2 },
		{ V(-1.5, 40.5, 1.0), V(-0.40, 0.26, 0.88), 2.9 },
		{ V(1.5, 33.0, 7.5), V(-0.28, -0.58, 0.77), 3.4 },
		{ V(-6.0, 27.5, 2.0), V(-0.26, -0.52, 0.81), 3.1 },
		{ V(6.5, 28.0, -4.0), V(0.66, -0.38, 0.65), 3.0 },
	}
	for i, a in ipairs(apples) do
		local c, d, sz = a[1], a[2].Unit, a[3]
		-- pulled 1.0 back inside the leaves: embedded, but still on show
		local p = hullPoint(c, d, 1.0)
		local tone = (i % 3 == 0) and appleLit or appleRed
		part(m, BALL, V(sz, sz * 0.93, sz), CFrame.new(p), tone, FABRIC)
		local lean = math.rad(14 + (i * 7) % 21)
		part(m, BLOCK, V(0.42, 1.4, 0.42),
			CFrame.new(p + V(0, sz * 0.5, 0)) * CFrame.Angles(0, rnd:NextNumber(0, 3), 0)
				* CFrame.Angles(0, 0, lean),
			barkDark, WOOD)
	end

	-- grass skirt hiding the seam where roots meet the soil ----------------
	part(m, BALL, V(7.0, 3.0, 6.0), CFrame.new(5.5, 1.5, 3.0), g2, GRASS)
	part(m, BALL, V(6.5, 2.8, 5.5), CFrame.new(-5.0, 1.4, -3.5), g1, GRASS)
	part(m, BALL, V(5.5, 2.6, 5.0), CFrame.new(0.5, 1.3, 6.0), g3, GRASS)
end

function Meadow.plants.CherryTree(m)
	local barkDeep = C(74, 52, 44)
	local bark = C(103, 72, 59)
	local barkWarm = C(129, 94, 74)
	local pinkDeep = C(212, 116, 160)
	local pinkMid = C(242, 164, 196)
	local pinkLight = C(255, 205, 223)
	local pinkPale = C(255, 233, 241)
	local cherryRed = C(178, 28, 42)
	local cherryLit = C(214, 54, 62)
	local stemWood = C(116, 128, 66)

	-- a tapered limb between two points; local X of a CYL runs along its length
	local function limb(p0, p1, d, color, mat)
		local dir = p1 - p0
		local len = dir.Magnitude
		if len < 0.05 then
			return nil
		end
		local up = Vector3.new(0, 1, 0)
		if math.abs(dir.Unit.Y) > 0.97 then
			up = Vector3.new(0, 0, 1)
		end
		local cf = CFrame.lookAt(p0:Lerp(p1, 0.5), p1, up) * CFrame.Angles(0, math.rad(90), 0)
		return part(m, CYL, Vector3.new(len, d, d), cf, color, mat)
	end

	local function blob(x, y, z, sx, sy, sz, color)
		return part(m, BALL, Vector3.new(sx, sy, sz), CFrame.new(x, y, z), color, GRASS)
	end

	-- ROOT PAD: flared foot, sits exactly on the ground
	part(m, BALL, Vector3.new(9.2, 4.8, 8.8), CFrame.new(0, 2.4, 0.2), bark, WOOD)
	for i = 1, 3 do
		local a = 0.7 + i * 2.1
		local ex, ez = math.cos(a) * 4.7, math.sin(a) * 4.4
		limb(Vector3.new(0, 3.4, 0), Vector3.new(ex, 1.5, ez), 2.9, barkDeep, WOOD)
		part(m, BALL, Vector3.new(3.0, 3.0, 3.0), CFrame.new(ex, 1.5, ez), barkDeep, WOOD)
	end

	-- TRUNK: leans toward +X, tapers as it climbs
	local tn = {
		Vector3.new(0, 1.2, 0),
		Vector3.new(0.4, 5.4, -0.6),
		Vector3.new(1.3, 9.8, -1.2),
		Vector3.new(2.6, 14.1, -1.7),
		Vector3.new(4.0, 18.4, -1.9),
		Vector3.new(5.2, 22.6, -1.6),
	}
	local td = { 7.4, 6.4, 5.6, 4.9, 4.2, 3.5 }
	for i = 1, 5 do
		limb(tn[i], tn[i + 1], (td[i] + td[i + 1]) * 0.5, (i % 2 == 1) and bark or barkWarm, WOOD)
	end
	for i = 2, 6 do
		part(m, BALL, Vector3.new(td[i], td[i], td[i]), CFrame.new(tn[i]), bark, WOOD)
	end

	-- bark plates: the only angular note on the trunk.
	-- sampled off the real polyline, seated half in / half out of the bark,
	-- and rolled along the segment so they follow the lean instead of standing plumb
	local plateAt = { { 2, 0.55 }, { 3, 0.45 }, { 4, 0.30 } }
	for i = 1, 3 do
		local idx, t = plateAt[i][1], plateAt[i][2]
		local p = tn[idx]:Lerp(tn[idx + 1], t)
		local dia = td[idx] + (td[idx + 1] - td[idx]) * t
		local axis = (tn[idx + 1] - tn[idx]).Unit
		local a = 1.1 + i * 2.3
		local n = Vector3.new(math.cos(a), 0, math.sin(a))
		local pos = p + n * (dia * 0.5 - 0.1)
		part(
			m,
			BLOCK,
			Vector3.new(2.2, 3.6 - i * 0.4, 1.0),
			CFrame.lookAt(pos, pos + n, axis) * CFrame.Angles(0, 0, math.rad(5 * i)),
			barkDeep,
			WOOD
		)
	end

	-- BRANCHES: every one starts buried in the trunk, ends buried in a canopy blob
	local brA2 = Vector3.new(-0.8, 21.0, -3.0)
	limb(Vector3.new(2.2, 15.0, -1.7), brA2, 2.5, barkWarm, WOOD)
	limb(brA2, Vector3.new(-3.8, 26.8, -3.6), 2.0, barkWarm, WOOD)
	part(m, BALL, Vector3.new(2.5, 2.5, 2.5), CFrame.new(brA2), bark, WOOD)

	local brB2 = Vector3.new(9.4, 24.2, 1.4)
	limb(Vector3.new(4.4, 18.9, -1.9), brB2, 2.4, bark, WOOD)
	limb(brB2, Vector3.new(12.6, 29.4, 0.6), 1.9, bark, WOOD)
	part(m, BALL, Vector3.new(2.4, 2.4, 2.4), CFrame.new(brB2), barkWarm, WOOD)

	limb(tn[6], Vector3.new(3.4, 28.6, 0.6), 3.0, bark, WOOD)

	local brD2 = Vector3.new(6.6, 24.4, 5.2)
	limb(Vector3.new(3.5, 16.6, -1.8), brD2, 2.1, barkWarm, WOOD)
	part(m, BALL, Vector3.new(2.1, 2.1, 2.1), CFrame.new(brD2), barkWarm, WOOD)

	-- CANOPY: wide flattened ellipsoids, three pink tones, deliberately off-centre
	blob(4, 32, 0, 23, 19, 20.5, pinkMid)
	blob(-4.5, 30.5, 1, 16, 15, 16, pinkDeep)
	blob(12, 31.5, -1, 15.5, 14.5, 15, pinkMid)
	blob(3, 37, -3, 15, 13, 14, pinkLight)
	blob(7, 27.5, 5, 14, 12, 13, pinkDeep)
	blob(-2, 27, -5, 13.5, 12, 13, pinkMid)
	blob(11, 36, 2, 12.5, 11, 12, pinkLight)
	blob(2.5, 40, 0.5, 10, 8.5, 9.5, pinkPale)
	-- shaded underbelly
	blob(0.5, 25.5, 2, 10.5, 9, 10, pinkDeep)
	blob(9, 26, -3.5, 9.5, 8.5, 9, pinkDeep)
	blob(-6.5, 26.5, -2, 9, 8, 9, pinkDeep)
	-- sunlit crowns
	blob(0, 38, 3, 9.5, 8.5, 9, pinkLight)
	blob(8.5, 39, -2, 8.5, 7.5, 8, pinkPale)
	blob(-6, 34.5, -1.5, 9, 8, 8.5, pinkLight)

	-- a few blossom cubes to rough up the silhouette edge
	-- Accent cubes stay small and stay in the pink family: at 3.1 studs in a
	-- near-white tone they read as holes punched in the canopy, not blossom.
	pixels(m, 4, 32, 0, 10.2, 8.2, 9.0, 18, 1.9, { pinkLight, pinkMid, pinkDeep }, 1187, GRASS)

	-- petal clusters tilted off the canopy face
	for i = 1, 4 do
		local u = 0.35 + i * 1.35
		local v = 0.15 + i * 0.22
		local pos = Vector3.new(4, 32, 0)
			+ Vector3.new(
				math.cos(u) * 11.5 * 0.95 * math.cos(v),
				9.5 * 0.95 * math.sin(v),
				math.sin(u) * 10.25 * 0.95 * math.cos(v)
			)
		part(
			m,
			BLOCK,
			Vector3.new(3.0 - i * 0.15, 0.45, 2.3),
			CFrame.new(pos) * CFrame.Angles(math.rad(38 + i * 2.5), u, math.rad(6)),
			pinkPale,
			FABRIC
		)
	end

	-- CHERRIES: paired, on short forked stems that start inside the foliage
	local hangs = {
		{ Vector3.new(7, 27.5, 5), Vector3.new(7, 6, 6.5), 0.6 },
		{ Vector3.new(-2, 27, -5), Vector3.new(6.75, 6, 6.5), 2.9 },
		{ Vector3.new(-4.5, 30.5, 1), Vector3.new(8, 7.5, 8), 3.9 },
		{ Vector3.new(12, 31.5, -1), Vector3.new(7.75, 7.25, 7.5), 5.5 },
		{ Vector3.new(4, 32, 0), Vector3.new(11.5, 9.5, 10.25), 1.9 },
	}
	for i = 1, #hangs do
		local c, r, a = hangs[i][1], hangs[i][2], hangs[i][3]
		local anchor = c + Vector3.new(math.cos(a) * r.X * 0.5, -r.Y * 0.66, math.sin(a) * r.Z * 0.5)
		local fork = anchor + Vector3.new(math.cos(a) * 0.5, -(r.Y * 0.34 + 2.1), math.sin(a) * 0.5)
		local sway = 0.55 + i * 0.37
		local c1 = fork + Vector3.new(math.cos(sway) * 1.5, -1.5, math.sin(sway) * 1.5)
		local c2 = fork + Vector3.new(math.cos(sway + 2.6) * 1.25, -1.85, math.sin(sway + 2.6) * 1.25)
		limb(anchor, fork, 0.42, stemWood, WOOD)
		limb(fork, c1, 0.34, stemWood, WOOD)
		limb(fork, c2, 0.34, stemWood, WOOD)
		part(m, BALL, Vector3.new(0.6, 0.6, 0.6), CFrame.new(fork), stemWood, WOOD)
		part(m, BALL, Vector3.new(2.5, 2.4, 2.5), CFrame.new(c1), cherryRed, FABRIC)
		part(
			m,
			BALL,
			Vector3.new(2.2, 2.15, 2.2),
			CFrame.new(c2),
			(i % 2 == 0) and cherryLit or cherryRed,
			FABRIC
		)
	end
end

function Meadow.plants.Sunflower(m)
	-- palette -------------------------------------------------------------
	local stemDark  = C(70, 102, 42)
	local stemMid   = C(96, 136, 58)
	local stemLite  = C(124, 166, 78)
	local leafDark  = C(76, 116, 46)
	local leafMid   = C(106, 154, 64)
	local leafLite  = C(136, 186, 88)
	local petalMid  = C(250, 188, 46)
	local petalDeep = C(230, 154, 30)
	local petalLite = C(255, 218, 106)
	local discMid   = C(112, 74, 40)
	local discDark  = C(74, 48, 28)
	local seedDark  = C(56, 36, 22)
	local seedLite  = C(150, 104, 50)

	-- a cylinder running from p0 to p1, stretched so ends bury in neighbours
	local function limb(p0, p1, dia, col, mat, stretch)
		local d = p1 - p0
		local len = d.Magnitude
		if len < 0.05 then
			return nil
		end
		local u = d / len
		local pitch = math.asin(math.clamp(u.Z, -1, 1))
		local roll = -math.atan2(u.X, u.Y)
		local cf = CFrame.new(p0:Lerp(p1, 0.5))
			* CFrame.Angles(0, 0, roll)
			* CFrame.Angles(pitch, 0, 0)
			* CFrame.Angles(0, 0, math.rad(90))
		return part(m, CYL, Vector3.new(len * (stretch or 1.25), dia, dia), cf, col, mat or WOOD)
	end

	-- the stalk curve: leans a little sideways, nods forward near the head
	local function stalkAt(t)
		return Vector3.new(
			1.35 * math.sin(t * 2.35) - 0.2 * t,
			33.6 * t,
			3.3 * t ^ 2.3 + 0.25 * math.sin(t * 6.0)
		)
	end

	-- root flare ------------------------------------------------------------
	part(m, CYL, Vector3.new(4.1, 4.6, 4.6), CFrame.new(0, 2.05, 0.05) * CFrame.Angles(0, 0, math.rad(90)), stemMid, WOOD)
	part(m, BALL, Vector3.new(6.2, 2.9, 5.8), CFrame.new(0, 1.45, 0.15), stemDark, GRASS)

	-- stalk: the first joint starts up inside the flare, so the 1.35 stretch
	-- on the bottom segment cannot push its end cap through the floor
	local N = 9
	local prev = stalkAt(0) + Vector3.new(0, 1.25, 0)
	for i = 1, N do
		local t = i / N
		local p = stalkAt(t)
		local dia = 3.5 - 2.0 * t
		local col = stemMid
		if i % 3 == 0 then
			col = stemDark
		elseif i % 4 == 1 then
			col = stemLite
		end
		limb(prev, p, dia, col, WOOD, 1.35)
		prev = p
	end

	local top = stalkAt(1)
	part(m, BALL, Vector3.new(3.4, 3.1, 3.4), CFrame.new(top + Vector3.new(0, 0.7, 0.7)), stemMid, GRASS)

	-- leaves ----------------------------------------------------------------
	local function makeLeaf(t, yaw, len, wid, toneA, toneB)
		local base = stalkAt(t)
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local stemEnd = base + dir * (len * 0.32) + Vector3.new(0, 1.5, 0)
		limb(base - dir * 0.7, stemEnd, 1.0, leafDark, WOOD, 1.12)

		local lobes = {
			{ f = 0.18, dy = -0.15, sx = 0.54, sw = 0.72, tip = -7, col = toneA },
			{ f = 0.52, dy = -1.15, sx = 0.62, sw = 1.00, tip = -16, col = toneB },
			{ f = 0.86, dy = -2.70, sx = 0.52, sw = 0.58, tip = -27, col = toneA },
		}
		local last = stemEnd
		for _, q in ipairs(lobes) do
			local c = stemEnd + dir * (len * q.f) + Vector3.new(0, q.dy, 0)
			part(
				m,
				BALL,
				Vector3.new(len * q.sx, 1.3, wid * q.sw),
				CFrame.new(c) * CFrame.Angles(0, -yaw, 0) * CFrame.Angles(0, 0, math.rad(q.tip)),
				q.col,
				GRASS
			)
			last = c
		end
		-- midrib ridge, both ends buried in the blade
		limb(stemEnd + Vector3.new(0, 0.35, 0), last + dir * (len * 0.09) + Vector3.new(0, 0.05, 0), 0.75, leafDark, WOOD, 1.0)
	end

	makeLeaf(0.235, math.rad(24), 11.6, 8.4, leafMid, leafLite)
	makeLeaf(0.455, math.rad(158), 10.4, 7.6, leafDark, leafMid)
	makeLeaf(0.665, math.rad(283), 8.8, 6.4, leafMid, leafLite)

	-- head frame: local Y is the face normal, tipped 46 deg toward the viewer
	local hp = top + Vector3.new(0, 1.85, 1.8)
	local headCF = CFrame.new(hp) * CFrame.Angles(math.rad(46), math.rad(-4), math.rad(-6))

	-- involucre, petal socket, seed bed, cushion.
	-- each disc is kept narrow enough that the ray petals still read as rays
	-- instead of drowning in a solid orange plate
	part(m, CYL, Vector3.new(2.4, 16.8, 16.8), headCF * CFrame.new(0, -1.35, 0) * CFrame.Angles(0, 0, math.rad(90)), leafMid, GRASS)
	part(m, CYL, Vector3.new(1.9, 14.2, 14.2), headCF * CFrame.new(0, -0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), petalDeep, FABRIC)
	part(m, CYL, Vector3.new(1.7, 12.4, 12.4), headCF * CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, math.rad(90)), discMid, WOOD)
	part(m, BALL, Vector3.new(11.4, 3.4, 11.4), headCF * CFrame.new(0, 1.35, 0), discDark, PEBBLE)

	-- sepals splaying out behind the ring of petals
	for i = 1, 6 do
		local a = (i / 6) * math.pi * 2 + 0.42
		local ln = 5.6 + 1.1 * math.sin(i * 2.1)
		part(
			m,
			BLOCK,
			Vector3.new(ln, 1.3, 2.9),
			headCF * CFrame.Angles(0, -a, 0) * CFrame.new(7.6, -1.5, 0) * CFrame.Angles(0, 0, math.rad(-30 - 6 * (i % 3))),
			(i % 2 == 0) and leafDark or leafMid,
			GRASS
		)
	end

	-- outer ray petals, each with a tapered tip
	for i = 1, 13 do
		local a = (i / 13) * math.pi * 2 + 0.17 * math.sin(i * 1.7)
		local L = 6.4 + 0.75 * math.sin(i * 2.3)
		local w = 3.5 + 0.35 * math.sin(i * 1.1)
		local beta = math.rad(-4 + 8 * math.sin(i * 1.9))
		local col = (i % 4 == 0) and petalLite or petalMid
		local pcf = headCF * CFrame.Angles(0, -a, 0) * CFrame.new(4.2 + L * 0.5, 0.15, 0) * CFrame.Angles(0, 0, beta)
		part(m, BLOCK, Vector3.new(L, 0.85, w), pcf, col, FABRIC)
		part(
			m,
			BLOCK,
			Vector3.new(2.8, 0.7, w * 0.55),
			pcf * CFrame.new(L * 0.5 + 0.6, 0.02, 0),
			(i % 3 == 0) and petalLite or col,
			FABRIC
		)
	end

	-- inner ruff, deeper orange, lifted over the socket
	for i = 1, 7 do
		local a = (i / 7) * math.pi * 2 + 0.55
		local L = 4.4 + 0.5 * math.sin(i * 3.1)
		part(
			m,
			BLOCK,
			Vector3.new(L, 0.7, 2.6),
			headCF
				* CFrame.Angles(0, -a, 0)
				* CFrame.new(3.6 + L * 0.5, 1.05, 0)
				* CFrame.Angles(0, 0, math.rad(16 + 5 * math.sin(i * 2.0))),
			petalDeep,
			FABRIC
		)
	end

	-- seed texture: golden-angle spiral hugging the cushion, radius shrinks with height
	for i = 1, 14 do
		local f = (i - 0.4) / 14
		local r = 4.9 * math.sqrt(f)
		local a = i * 2.39996
		local hh = 1.35 + 1.62 * math.sqrt(math.max(0, 1 - (r / 5.7) ^ 2))
		local s = 1.7 - 0.45 * f
		local col = discDark
		if i % 3 == 0 then
			col = seedLite
		elseif i % 3 == 1 then
			col = seedDark
		end
		part(
			m,
			BLOCK,
			Vector3.new(s, s * 0.75, s),
			headCF * CFrame.new(r * math.cos(a), hh, r * math.sin(a)) * CFrame.Angles(0, a * 0.7, 0),
			col,
			PEBBLE
		)
	end

	-- a few scruffy shoots crowding the root flare
	pixels(m, 0, 1.9, 0.2, 2.7, 0.85, 2.7, 8, 1.4, { stemDark, leafMid, stemMid }, 7734, GRASS)
end

function Meadow.plants.WheatStalk(m)
	local rng = Random.new(90218)

	local STRAW_LOW = C(150, 168, 96)
	local STRAW_MID = C(198, 180, 110)
	local STRAW_TOP = C(224, 200, 128)
	local EARCORE = C(216, 170, 72)
	local GRAIN = { C(242, 202, 94), C(226, 176, 72), C(250, 222, 140) }
	local LEAF_A = C(140, 168, 82)
	local LEAF_B = C(168, 186, 100)
	local AWNCOL = C(238, 220, 162)
	local SOIL = C(92, 80, 58)
	local MOSS = C(116, 120, 76)

	-- orthonormal frame whose local Y points along vy
	local function frameAt(p, vy)
		local ref = Vector3.new(0, 1, 0)
		if math.abs(vy.Y) > 0.9 then
			ref = Vector3.new(0, 0, 1)
		end
		local vx = vy:Cross(ref).Unit
		local vz = vx:Cross(vy).Unit
		return CFrame.fromMatrix(p, vx, vy, vz)
	end

	-- cylinder from p1 to p2 (length runs along local X)
	local function rod(p1, p2, dia, col, mat, ext)
		local d = p2 - p1
		local len = d.Magnitude + (ext or 0)
		local vx = d.Unit
		local ref = Vector3.new(0, 1, 0)
		if math.abs(vx.Y) > 0.9 then
			ref = Vector3.new(0, 0, 1)
		end
		local vz = vx:Cross(ref).Unit
		local vy = vz:Cross(vx).Unit
		return part(m, CYL, Vector3.new(len, dia, dia), CFrame.fromMatrix((p1 + p2) * 0.5, vx, vy, vz), col, mat)
	end

	local function blob(p, vy, size, col, mat)
		return part(m, BALL, size, frameAt(p, vy), col, mat)
	end

	-- root mound so nothing starts in mid-air
	part(m, BALL, Vector3.new(9.6, 2.8, 8.2), CFrame.new(0, 1.4, 0), SOIL, PEBBLE)
	part(m, BALL, Vector3.new(6.2, 2.2, 5.4), CFrame.new(-1.6, 1.1, 1.2) * CFrame.Angles(0, 0.5, 0), MOSS, GRASS)
	part(m, BALL, Vector3.new(4.6, 1.9, 4.2), CFrame.new(2.0, 0.95, -1.4) * CFrame.Angles(0, -0.6, 0), MOSS:Lerp(SOIL, 0.35), GRASS)
	pixels(m, 0, 1.5, 0, 4.3, 0.85, 3.7, 6, 0.72, { GRAIN[1], GRAIN[2], MOSS }, 5183, FABRIC)

	local stalks = {
		{ h = 33.6, bx = 0.4, bz = 0.5, lx = 1.0, lz = 0.8, ph = 0.0, segs = 4, ear = 9.0, gr = 6, awn = 2 },
		{ h = 31.0, bx = -2.3, bz = -1.1, lx = -1.8, lz = -1.0, ph = 1.7, segs = 4, ear = 8.4, gr = 6, awn = 2 },
		{ h = 29.0, bx = 2.5, bz = -1.5, lx = 1.9, lz = -1.2, ph = 3.1, segs = 4, ear = 7.8, gr = 5, awn = 0 },
		{ h = 27.0, bx = -1.4, bz = 2.1, lx = -1.3, lz = 1.8, ph = 4.4, segs = 3, ear = 7.2, gr = 5, awn = 0 },
		{ h = 25.0, bx = 1.8, bz = 2.2, lx = 1.5, lz = 1.7, ph = 5.6, segs = 3, ear = 6.8, gr = 4, awn = 0 },
		{ h = 22.6, bx = -2.9, bz = 0.6, lx = -2.1, lz = 0.4, ph = 2.4, segs = 3, ear = 6.2, gr = 4, awn = 0 },
		{ h = 20.4, bx = 0.6, bz = -2.5, lx = 0.5, lz = -2.0, ph = 0.9, segs = 3, ear = 5.8, gr = 4, awn = 0 },
	}

	-- base sits at y = 1.6, deep inside the mound: even with the segment caps
	-- extended for overlap the lowest stem point stays above y = 0
	local function stemPoint(s, t)
		local b = t * t
		local x = s.bx + s.lx * b + math.sin(t * 3.0 + s.ph) * 0.5 * t
		local z = s.bz + s.lz * b + math.cos(t * 2.4 + s.ph) * 0.45 * t
		return Vector3.new(x, 1.6 + s.h * t, z)
	end

	for i, s in ipairs(stalks) do
		local tint = (rng:NextNumber() - 0.5) * 0.22

		-- tapered stem; caps overrun by dia*1.2 each side so every joint
		-- overlaps well past 15% of a segment even at the thin top
		local prev = stemPoint(s, 0)
		for k = 1, s.segs do
			local p = stemPoint(s, k / s.segs)
			local f = (k - 1) / s.segs
			local col
			if f < 0.5 then
				col = STRAW_LOW:Lerp(STRAW_MID, f * 2)
			else
				col = STRAW_MID:Lerp(STRAW_TOP, (f - 0.5) * 2)
			end
			if tint > 0 then
				col = col:Lerp(C(250, 240, 208), tint)
			else
				col = col:Lerp(C(118, 110, 68), -tint)
			end
			local dia = 1.02 - 0.5 * f
			rod(prev, p, dia, col, WOOD, dia * 2.4)
			prev = p
		end

		local apex = stemPoint(s, 1)
		local axis = (apex - stemPoint(s, 0.88)).Unit
		local sd = axis:Cross(Vector3.new(0, 0, 1))
		if sd.Magnitude < 0.2 then
			sd = axis:Cross(Vector3.new(1, 0, 0))
		end
		sd = sd.Unit
		local fw = sd:Cross(axis).Unit

		-- plump spindle of the ear, buried 0.9 into the stem top
		local ecen = apex + axis * (s.ear * 0.5 - 0.9)
		blob(ecen, axis, Vector3.new(2.15, s.ear, 1.95), EARCORE:Lerp(GRAIN[2], 0.15 + 0.1 * (i % 2)), FABRIC)

		-- grain blocks spiralled onto the spindle surface, radius shrinking toward the tips
		local R = 1.02
		for k = 0, s.gr - 1 do
			local u = (k + 0.5) / s.gr
			local tt = (u - 0.5) * 1.72
			local r = R * math.sqrt(math.max(0.05, 1 - tt * tt)) * 0.92
			local a = k * 2.399 + i * 0.7
			local o = sd * math.cos(a) + fw * math.sin(a)
			local pos = ecen + axis * (tt * s.ear * 0.5) + o * r
			local gy = (axis * 0.9 + o * 0.44).Unit
			local gx = gy:Cross(axis).Unit
			local gz = gx:Cross(gy).Unit
			part(m, BLOCK, Vector3.new(1.35, 2.3, 1.15), CFrame.fromMatrix(pos, gx, gy, gz), GRAIN[(k % 3) + 1], FABRIC)
		end

		-- awns, rooted a full 1.2 inside the ear
		if s.awn > 0 then
			local tip = apex + axis * (s.ear - 1.4)
			for k = 1, s.awn do
				local a = 1.1 + k * 2.0 + i
				local o = sd * math.cos(a) + fw * math.sin(a)
				rod(tip - axis * 1.2, tip + axis * 3.3 + o * 1.4, 0.34, AWNCOL, nil, 0)
			end
		end
	end

	-- slim blades low on the stems: a smooth arc out of the stalk, rising then
	-- drooping, cut into three blobs that each overrun their neighbour by half
	local leafSpec = {
		{ 1, 0.30, 1.0, 0.55 },
		{ 2, 0.22, -0.95, -0.5 },
		{ 4, 0.34, -0.5, 0.95 },
		{ 6, 0.26, -0.9, -0.45 },
	}
	for _, L in ipairs(leafSpec) do
		local s = stalks[L[1]]
		local base = stemPoint(s, L[2])
		local dx, dz = L[3], L[4]
		local n = math.sqrt(dx * dx + dz * dz)
		local dir = Vector3.new(dx / n, 0, dz / n)
		local ctrl = base + dir * 1.5 + Vector3.new(0, 3.4, 0)
		local tip = base + dir * 5.0 + Vector3.new(0, 1.4, 0)
		local prev = base
		for k = 1, 3 do
			local t = k / 3
			local u = 1 - t
			local p = base * (u * u) + ctrl * (2 * u * t) + tip * (t * t)
			local d = p - prev
			local col = LEAF_A:Lerp(LEAF_B, (k - 1) * 0.5)
			blob((prev + p) * 0.5, d.Unit, Vector3.new(0.42 - 0.03 * (k - 1), d.Magnitude * 1.5, 1.78 - 0.45 * (k - 1)), col, GRASS)
			prev = p
		end
	end
end

function Meadow.plants.PumpkinVine(m)
	-- ── palette ───────────────────────────────────────────────────────────────
	local rng = Random.new(90218)

	local ORANGE = C(232, 120, 34)
	local ORANGE_L = C(250, 158, 62)
	local ORANGE_D = C(196, 88, 26)
	local ORANGE_X = C(150, 60, 20)
	local STEM = C(104, 142, 58)
	local STEM_D = C(74, 106, 44)
	local STEM_L = C(138, 178, 84)
	local LEAF = C(92, 148, 54)
	local LEAF_D = C(62, 106, 40)
	local LEAF_L = C(130, 182, 76)
	local VINE = C(88, 126, 50)

	-- ── helpers ───────────────────────────────────────────────────────────────
	-- a cylinder stretched between two points, always overlapping both ends
	local function tube(a, b, d, col, mat)
		local delta = b - a
		local len = delta.Magnitude
		if len < 0.05 then
			return nil
		end
		local up = Vector3.new(0, 1, 0)
		if math.abs(delta.Unit.Y) > 0.96 then
			up = Vector3.new(0, 0, 1)
		end
		local cf = CFrame.lookAt(a + delta * 0.5, b, up) * CFrame.Angles(0, math.rad(90), 0)
		return part(m, CYL, Vector3.new(len + d * 0.6, d, d), cf, col, mat or WOOD)
	end

	local function knot(p, d, col, mat)
		return part(m, BALL, Vector3.new(d, d, d), CFrame.new(p), col, mat or WOOD)
	end

	-- the ground runner: one wandering curve, everything hangs off it
	local function runZ(x)
		return 6.4 * math.sin(x * 0.15 + 0.6) + 2.2 * math.sin(x * 0.41)
	end

	local function runP(x)
		return Vector3.new(x, 1.4, runZ(x))
	end

	-- ── runner vine on the ground ─────────────────────────────────────────────
	local vx = { -20, -16.5, -12.5, -8.5, -4.5, -0.5, 3.5, 7.5, 11.5, 15.5, 19 }
	local function runD(i)
		local t = math.clamp((i - 1) / (#vx - 2), 0, 1)
		return 2.5 - 1.0 * math.abs(t - 0.45)
	end

	for i = 1, #vx - 1 do
		tube(runP(vx[i]), runP(vx[i + 1]), runD(i), (i % 2 == 0) and VINE or STEM_D)
	end
	-- a knot at every vertex: the runner turns as much as 73 degrees and flat
	-- cylinder ends alone leave a wedge on the outside of the corner
	for i = 1, #vx do
		local swell = (i == 3 or i == 7 or i == 10) and 1.15 or 1.02
		knot(runP(vx[i]), runD(i) * swell, VINE)
	end

	-- ── big pumpkin ───────────────────────────────────────────────────────────
	local PX, PY, PZ = -5, 7.05, -1

	part(m, BALL, Vector3.new(19, 14, 19), CFrame.new(PX, PY, PZ), ORANGE, FABRIC)
	-- dark swell where the fruit settles into the soil, fills the rib grooves
	part(m, BALL, Vector3.new(15.6, 4.8, 15.6), CFrame.new(PX + 0.2, 2.5, PZ - 0.2), ORANGE_X, FABRIC)

	local lobeTones = { ORANGE_L, ORANGE, ORANGE_D }
	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2 + 0.22
		local wob = 1 + 0.055 * math.sin(i * 2.3)
		local rad = 5.5 + (rng:NextNumber() - 0.5) * 0.6
		part(
			m,
			BALL,
			Vector3.new(8.6 * wob, 13.6, 8.6 * wob),
			CFrame.new(PX + math.cos(a) * rad, PY + 0.1, PZ + math.sin(a) * rad),
			lobeTones[(i % 3) + 1],
			FABRIC
		)
	end

	-- a point on the fruit's own surface: radius shrinks with height, so ribs
	-- hug the shell instead of standing off it in a ring
	local function pumpPt(a, t, bulge)
		local r = 9.5 * math.sqrt(math.max(0, 1 - t * t)) * bulge
		return Vector3.new(PX + math.cos(a) * r, PY + 7 * t, PZ + math.sin(a) * r)
	end

	-- rib crests riding the valleys between the lobes, converging on the stem
	for i = 1, 4 do
		local a = (i / 4) * math.pi * 2 + 0.55
		local p0 = pumpPt(a, 0.93, 1.05)
		local p1 = pumpPt(a, 0.60, 1.05)
		local seg = p1 - p0
		local cf = CFrame.lookAt(p0:Lerp(p1, 0.5), p1, Vector3.new(0, 1, 0)) * CFrame.Angles(0, math.rad(90), 0)
		part(m, BLOCK, Vector3.new(seg.Magnitude + 1.2, 1.5, 2.2), cf, ORANGE_D, FABRIC)
	end

	pixels(m, PX, PY + 0.6, PZ, 9.3, 6.6, 9.3, 8, 1.8, { ORANGE_L, ORANGE_D, ORANGE }, 33, FABRIC)

	-- thick green stem with a hooked tip
	part(m, BALL, Vector3.new(6.2, 3.6, 6.2), CFrame.new(PX + 0.2, 13.4, PZ + 0.2), STEM_D, WOOD)

	local stem = {
		Vector3.new(-4.8, 12.9, -0.8),
		Vector3.new(-4.5, 16.2, -1.5),
		Vector3.new(-3.6, 19.1, -2.4),
		Vector3.new(-2.2, 21.4, -2.9),
		Vector3.new(-0.6, 22.4, -2.3),
		Vector3.new(0.6, 21.6, -1.3),
	}
	local stemD = { 4.4, 3.6, 2.9, 2.3, 1.8 }
	for i = 1, #stem - 1 do
		tube(stem[i], stem[i + 1], stemD[i], (i % 2 == 0) and STEM or STEM_D)
	end
	knot(stem[#stem], 1.7, STEM_L)

	-- two ridges running up the fat part of the stem
	tube(stem[1] + Vector3.new(1.6, 0.3, 0.5), stem[3] + Vector3.new(1.1, 0, 0.4), 0.9, STEM_L)
	tube(stem[1] + Vector3.new(-1.5, 0.3, -0.6), stem[3] + Vector3.new(-1.0, 0, -0.5), 0.9, STEM)

	-- ── second, smaller pumpkin ───────────────────────────────────────────────
	local QX, QY, QZ = 12, 4.45, 3.5

	part(m, BALL, Vector3.new(11, 8.6, 11), CFrame.new(QX, QY, QZ), ORANGE, FABRIC)
	for i = 1, 7 do
		local a = (i / 7) * math.pi * 2 + 1.1
		local rad = 3.3 + (rng:NextNumber() - 0.5) * 0.4
		part(
			m,
			BALL,
			Vector3.new(5.0, 8.3, 5.0),
			CFrame.new(QX + math.cos(a) * rad, QY + 0.1, QZ + math.sin(a) * rad),
			lobeTones[((i + 1) % 3) + 1],
			FABRIC
		)
	end

	part(m, BALL, Vector3.new(4.4, 2.6, 4.4), CFrame.new(QX + 0.2, 8.2, QZ - 0.2), STEM_D, WOOD)
	tube(Vector3.new(QX + 0.2, 7.9, QZ - 0.2), Vector3.new(QX + 1.0, 10.8, QZ - 1.1), 2.6, STEM)
	tube(Vector3.new(QX + 1.0, 10.8, QZ - 1.1), Vector3.new(QX + 2.1, 11.9, QZ - 1.9), 1.9, STEM_D)
	knot(Vector3.new(QX + 2.1, 11.9, QZ - 1.9), 1.6, STEM_L)

	-- ── curling tendrils, corkscrewing up off the runner ──────────────────────
	local function tendril(bx, r0, phase, dir, h, turns, n, d0)
		local bz = runZ(bx)
		local cx = bx - math.cos(phase) * r0
		local cz = bz - math.sin(phase) * r0
		local prev = Vector3.new(bx, 1.4, bz)
		for i = 1, n do
			local t = i / n
			local a = phase + dir * t * turns * math.pi * 2
			local r = r0 * (1 - 0.62 * t)
			local p = Vector3.new(cx + math.cos(a) * r, 1.4 + h * (t ^ 0.85), cz + math.sin(a) * r)
			tube(prev, p, d0 * (1 - 0.45 * t), (i % 2 == 0) and STEM or STEM_L)
			prev = p
		end
		knot(prev, d0 * 0.62, STEM_L)
	end

	tendril(7.5, 2.2, -math.pi * 0.5, 1, 8.4, 1.2, 6, 1.8)
	tendril(-16.5, 3.1, -math.pi * 0.5, 1, 6.6, 1.15, 5, 1.6)

	-- ── broad leaves, each lifted on its own petiole off the runner ───────────
	local function leaf(node, cx, cy, cz, dx, dz, len, wid, tiltDeg, rollDeg, tone, toneB)
		local yaw = math.atan2(dx, dz)
		local lf = CFrame.new(cx, cy, cz)
			* CFrame.Angles(0, yaw, 0)
			* CFrame.Angles(math.rad(-tiltDeg), 0, 0)
			* CFrame.Angles(0, 0, math.rad(rollDeg))

		part(m, BALL, Vector3.new(wid, 2.0, len), lf, tone, GRASS)
		part(m, BALL, Vector3.new(wid * 0.60, 1.6, len * 0.58), lf * CFrame.new(0, 0.15, len * 0.40), LEAF_L, GRASS)
		part(
			m,
			BALL,
			Vector3.new(wid * 0.70, 1.7, len * 0.66),
			lf * CFrame.new(wid * 0.34, -0.1, -len * 0.13),
			toneB,
			GRASS
		)
		part(
			m,
			BALL,
			Vector3.new(wid * 0.66, 1.7, len * 0.62),
			lf * CFrame.new(-wid * 0.32, -0.12, -len * 0.18),
			LEAF_D,
			GRASS
		)
		part(
			m,
			CYL,
			Vector3.new(len * 0.98, 0.9, 0.9),
			lf * CFrame.new(0, 0.8, 0) * CFrame.Angles(0, math.rad(90), 0),
			LEAF_D,
			WOOD
		)

		-- attach point sits INSIDE the blade ellipsoid, not on its far edge
		local basePos = (lf * CFrame.new(0, -0.5, -len * 0.40)).Position
		local mid = node:Lerp(basePos, 0.55) - Vector3.new(dx * 1.4, 0.9, dz * 1.4)
		tube(node, mid, 1.8, STEM_D)
		tube(mid, basePos, 1.5, STEM)
	end

	leaf(runP(-12.5), -14.0, 9.2, -11.0, -0.42, -0.90, 12.0, 11.0, 42, 6, LEAF, LEAF_L)
	leaf(runP(3.5), 4.0, 8.2, 12.2, 0.15, 0.99, 12.0, 10.5, 39, -7, LEAF_L, LEAF)
	leaf(runP(15.5), 16.6, 6.8, -4.4, 0.55, -0.83, 10.0, 8.0, 45, 4, LEAF, LEAF_D)
end

function Meadow.plants.StrawberryBush(m)
	local gDark = C(28, 82, 40)
	local gMid = C(46, 116, 52)
	local gLite = C(84, 152, 62)
	local gPale = C(126, 184, 88)
	local barkC = C(96, 72, 46)
	local stemC = C(70, 122, 54)
	local petalC = C(252, 250, 244)
	local heartC = C(248, 204, 84)

	-- woody crown, widest where it meets the soil
	part(m, CYL, Vector3.new(4.4, 8.2, 8.2), CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)), C(82, 60, 40), WOOD)
	part(m, CYL, Vector3.new(3.8, 6.2, 6.2), CFrame.new(0.4, 4.7, -0.3) * CFrame.Angles(0, 0, math.rad(90)), barkC, WOOD)
	part(m, CYL, Vector3.new(3.4, 4.6, 4.6), CFrame.new(-0.3, 6.8, 0.5) * CFrame.Angles(0, 0, math.rad(90)), C(106, 82, 54), WOOD)

	-- the mound: one big mass plus overlapping lobes, none of them centred alike
	part(m, BALL, Vector3.new(24.0, 13.5, 20.0), CFrame.new(0, 9.6, 0), gMid, GRASS)
	part(m, BALL, Vector3.new(14.0, 11.5, 13.6), CFrame.new(-8.2, 7.6, 1.6), gDark, GRASS)
	part(m, BALL, Vector3.new(14.2, 11.2, 13.2), CFrame.new(8.5, 8.2, -1.9), gLite, GRASS)
	part(m, BALL, Vector3.new(15.4, 10.6, 12.4), CFrame.new(0.9, 6.9, 7.4), gMid, GRASS)
	part(m, BALL, Vector3.new(14.6, 10.4, 11.8), CFrame.new(-1.6, 7.5, -7.1), gDark, GRASS)
	part(m, BALL, Vector3.new(13.6, 9.6, 11.6), CFrame.new(2.1, 13.4, 0.6), gLite, GRASS)

	-- layered leaf plates riding on the mound's surface, drooping outward.
	-- the ring radius has to clear the side lobes (they bulge to 15.6), or the
	-- leaves on the lobe axes end up buried inside them; the inner half of each
	-- plate still sits deep in the mound, so nothing floats.
	for i = 1, 7 do
		local a = i * 0.897 + 0.4
		local t = -0.30 + 0.22 * math.sin(i * 1.9)
		local f = math.sqrt(1 - t * t)
		local r = 11.6 * f
		local y = 9.6 + t * 6.75
		local w = 9.4 + (i % 2) * 1.5
		local tilt = math.rad(-20 - (i % 3) * 8)
		local col = (i % 3 == 0) and gPale or ((i % 3 == 1) and gLite or gDark)
		part(m, BALL, Vector3.new(w, 2.3, w * 0.80),
			CFrame.new(math.cos(a) * r, y, -math.sin(a) * r)
				* CFrame.Angles(0, a, 0) * CFrame.Angles(0, 0, tilt),
			col, GRASS)
	end

	-- a few chunky leaf tips to break the perfect dome
	pixels(m, 0, 9.6, 0, 11.6, 6.4, 9.8, 10, 2.2, { gDark, gPale, gLite }, 7, GRASS)

	-- four berries dangling below the leaf skirt
	local berries = {
		{ a = 0.55, r = 11.8, y = 4.6, s = 1.00, c = C(198, 32, 46), d = C(160, 20, 36), sd = C(248, 232, 176) },
		{ a = 2.02, r = 12.5, y = 4.9, s = 1.10, c = C(176, 24, 40), d = C(142, 16, 32), sd = C(244, 226, 168) },
		{ a = 3.62, r = 11.3, y = 5.4, s = 0.88, c = C(232, 98, 84), d = C(206, 74, 66), sd = C(228, 234, 182) },
		{ a = 5.12, r = 12.2, y = 4.8, s = 1.04, c = C(208, 40, 44), d = C(168, 26, 38), sd = C(250, 236, 182) },
	}
	for i, b in ipairs(berries) do
		local ca, sa = math.cos(b.a), -math.sin(b.a)
		local bx, bz = ca * b.r, sa * b.r
		local s = b.s

		-- stem: one end buried in the canopy, the other inside the fruit
		local p0 = Vector3.new(ca * 3.6, b.y + 7.2, sa * 3.6)
		local p1 = Vector3.new(bx, b.y + 2.6 * s, bz)
		local mid = (p0 + p1) * 0.5
		part(m, CYL, Vector3.new((p1 - p0).Magnitude + 1.6, 1.05, 1.05),
			CFrame.lookAt(mid, p1) * CFrame.Angles(0, math.rad(90), 0), stemC, WOOD)

		-- body and its tapering tip
		part(m, BALL, Vector3.new(5.6 * s, 5.4 * s, 5.6 * s), CFrame.new(bx, b.y, bz), b.c, FABRIC)
		part(m, BALL, Vector3.new(3.4 * s, 3.8 * s, 3.4 * s), CFrame.new(bx + ca * 0.2, b.y - 2.4 * s, bz + sa * 0.2), b.d, FABRIC)

		-- green cap with three sepal points
		part(m, BALL, Vector3.new(5.2 * s, 1.7 * s, 5.2 * s), CFrame.new(bx, b.y + 2.4 * s, bz), gLite, GRASS)
		for k = 0, 2 do
			local pa = b.a + k * 2.094 + 0.4 + i * 0.2
			part(m, BLOCK, Vector3.new(3.4 * s, 0.55 * s, 1.7 * s),
				CFrame.new(bx + math.cos(pa) * 1.7 * s, b.y + 2.25 * s, bz - math.sin(pa) * 1.7 * s)
					* CFrame.Angles(0, pa, 0) * CFrame.Angles(0, 0, math.rad(-18)),
				(k == 1) and gMid or gPale, GRASS)
		end

		-- pale seeds sitting half proud of the skin (fruit radius is 2.8*s / 2.7*s)
		pixels(m, bx, b.y, bz, 2.68 * s, 2.58 * s, 2.68 * s, 6, 0.66 * s, { b.sd, C(255, 246, 214) }, 30 + i * 11, FABRIC)
	end

	-- two white flowers on arcing stems above the leaves
	local flowers = {
		{ a = 1.22, r = 9.6, y = 17.6, tilt = 40, yaw = 0.35 },
		{ a = 4.38, r = 10.4, y = 15.4, tilt = 45, yaw = -0.55 },
	}
	for fi, f in ipairs(flowers) do
		local ca, sa = math.cos(f.a), -math.sin(f.a)
		local p0 = Vector3.new(ca * 2.6, 9.4, sa * 2.6)
		local p1 = Vector3.new(ca * 6.2, (9.4 + f.y) * 0.5 + 1.2, sa * 6.2)
		local p2 = Vector3.new(ca * f.r, f.y, sa * f.r)
		for _, seg in ipairs({ { p0, p1 }, { p1, p2 } }) do
			local q0, q1 = seg[1], seg[2]
			local mid = (q0 + q1) * 0.5
			part(m, CYL, Vector3.new((q1 - q0).Magnitude + 1.2, 0.85, 0.85),
				CFrame.lookAt(mid, q1) * CFrame.Angles(0, math.rad(90), 0), stemC, WOOD)
		end
		local head = CFrame.new(p2) * CFrame.Angles(math.rad(f.tilt), f.yaw, 0)
		part(m, BALL, Vector3.new(2.0, 1.7, 2.0), head, heartC, FABRIC)
		for k = 0, 4 do
			local pa = k * (math.pi * 2 / 5) + 0.3 + fi * 0.45
			part(m, BLOCK, Vector3.new(3.0, 0.6, 2.0),
				head * CFrame.Angles(0, pa, 0) * CFrame.new(1.55, 0, 0), petalC, FABRIC)
		end
	end
end

function Meadow.plants.LuckyClover(m)
	-- Four heart leaves on short arching stems, lying almost flat, plus one
	-- white flower head. Deliberately simple: the earlier version buried the
	-- leaves behind a thick stem cluster and read as bare sticks.
	local STEM      = C(96, 164, 68)
	local STEM_D    = C(74, 136, 54)
	local LEAF      = C(104, 186, 74)
	local LEAF_D    = C(74, 146, 56)
	local LEAF_L    = C(150, 220, 112)
	local CHEVRON   = C(186, 234, 140)
	local PETAL     = C(250, 252, 252)
	local PETAL_W   = C(226, 234, 240)
	local PETAL_P   = C(244, 208, 216)

	-- root crown, so nothing starts in mid-air
	part(m, BALL, Vector3.new(6.4, 3.0, 6.0), CFrame.new(0, 1.4, 0), STEM_D, GRASS)
	part(m, BALL, Vector3.new(4.2, 2.2, 4.4), CFrame.new(1.1, 1.1, -0.9), STEM, GRASS)

	local leaves = {
		{ yaw =  38, reach = 8.2, lift = 11.6, tilt = 12, s = 1.08 },
		{ yaw = 126, reach = 7.6, lift = 10.4, tilt = 15, s = 1.00 },
		{ yaw = 214, reach = 8.6, lift = 12.4, tilt = 10, s = 1.14 },
		{ yaw = 302, reach = 7.9, lift = 10.9, tilt = 14, s = 1.04 },
	}

	for i, L in ipairs(leaves) do
		local ry = math.rad(L.yaw)
		local dir = Vector3.new(math.sin(ry), 0, math.cos(ry))

		-- stem in three overlapping segments, arcing out and up
		local pts = {
			Vector3.new(0, 1.6, 0),
			dir * (L.reach * 0.30) + Vector3.new(0, L.lift * 0.55, 0),
			dir * (L.reach * 0.72) + Vector3.new(0, L.lift * 0.92, 0),
			dir * L.reach + Vector3.new(0, L.lift, 0),
		}
		for k = 1, 3 do
			local a, b = pts[k], pts[k + 1]
			local mid = a:Lerp(b, 0.5)
			local len = (b - a).Magnitude + 1.4          -- overlap the neighbours
			part(m, CYL, Vector3.new(len, 1.7, 1.7),
				CFrame.lookAt(mid, b) * CFrame.Angles(0, math.rad(90), 0),
				(k == 2) and STEM_D or STEM, GRASS)
		end

		-- leaf sits at the stem tip, laid nearly flat
		local tip = pts[4]
		local lf = CFrame.new(tip) * CFrame.Angles(0, ry, 0) * CFrame.Angles(math.rad(-L.tilt), 0, 0)
		local s = L.s

		-- two overlapping lobes make the heart, notch pointing outward
		for _, side in ipairs({ -1, 1 }) do
			part(m, BALL, Vector3.new(9.2 * s, 3.0 * s, 9.0 * s),
				lf * CFrame.new(side * 3.0 * s, 0, 4.8 * s), LEAF, GRASS)
		end
		-- neck swallows the stem end so the leaf never floats
		part(m, BALL, Vector3.new(4.4 * s, 2.4 * s, 5.0 * s), lf * CFrame.new(0, -0.1 * s, 1.6 * s), LEAF_D, GRASS)
		-- shadow underside, a touch wider than the lobes
		part(m, BALL, Vector3.new(14.0 * s, 1.8 * s, 9.6 * s), lf * CFrame.new(0, -1.1 * s, 4.4 * s), LEAF_D, GRASS)
		-- pale chevron across the middle, the marking real clover carries
		part(m, BALL, Vector3.new(11.0 * s, 1.6 * s, 2.8 * s), lf * CFrame.new(0, 1.4 * s, 3.6 * s), CHEVRON, GRASS)
		part(m, BALL, Vector3.new(5.0 * s, 1.4 * s, 3.0 * s), lf * CFrame.new(0, 0.9 * s, 5.8 * s), LEAF_L, GRASS)

		-- a couple of cubes on the rim: the only pixel accent a plant gets
		pixels(m, tip.X + dir.X * 4.2, tip.Y + 0.9, tip.Z + dir.Z * 4.2,
			5.2 * s, 0.7 * s, 5.0 * s, 3, 1.1, { LEAF_L }, 4700 + i, GRASS)
	end

	-- central stem carrying the flower, taller than every leaf
	local FH = 24
	for k = 0, 4 do
		part(m, CYL, Vector3.new(5.4, 1.9, 1.9),
			CFrame.new(0, 2.2 + k * 4.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
			(k % 2 == 0) and STEM or STEM_D, GRASS)
	end

	-- flower head: a knot of small florets rather than one smooth ball
	part(m, BALL, Vector3.new(6.6, 6.0, 6.4), CFrame.new(0, FH, 0), PETAL_W, FABRIC)
	local r = Random.new(4711)
	for k = 1, 14 do
		local a, b = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.7, 0.9)
		local f = math.sqrt(1 - b * b)
		local d = r:NextNumber(2.0, 3.0)
		part(m, BALL, Vector3.new(d, d * 0.9, d),
			CFrame.new(math.cos(a) * f * 2.9, FH + b * 2.7, math.sin(a) * f * 2.8),
			(k % 5 == 0) and PETAL_P or PETAL, FABRIC)
	end
	-- green collar where the head meets the stem
	part(m, BALL, Vector3.new(4.0, 2.2, 4.0), CFrame.new(0, FH - 3.4, 0), STEM_D, GRASS)
end

function Meadow.plants.DaisyCluster(m)
	local mossDeep, mossMid, mossLite = C(58, 100, 46), C(84, 132, 58), C(112, 162, 76)
	local stemMid, stemAlt, stemDark = C(96, 146, 64), C(84, 134, 58), C(70, 116, 50)
	local leafA, leafB = C(88, 140, 60), C(106, 158, 72)
	local petalA, petalB, blush = C(249, 249, 244), C(231, 236, 232), C(250, 236, 234)
	local coreMid, coreLite = C(243, 194, 54), C(255, 227, 108)

	-- turf clump the whole cluster grows out of
	local TRX, TRY, TRZ, TCY = 13.5, 3.7, 10.5, 3.75
	part(m, BALL, Vector3.new(TRX * 2, TRY * 2, TRZ * 2), CFrame.new(0, TCY, 0), mossMid, GRASS)
	part(m, BALL, Vector3.new(16, 5.8, 13.5), CFrame.new(-7.5, 2.95, 3.5), mossLite, GRASS)
	part(m, BALL, Vector3.new(14, 5.2, 12), CFrame.new(8.5, 2.65, -3.5), mossDeep, GRASS)
	pixels(m, 0, 4.4, 0, 12.9, 2.6, 9.9, 10, 1.8, { mossLite, mossDeep, C(126, 176, 88) }, 8123, GRASS)

	-- height of the moss shell above a point, so nothing gets planted inside it
	local function turfY(x, z)
		local q = (x / TRX) ^ 2 + (z / TRZ) ^ 2
		return TCY + TRY * math.sqrt(math.max(0.04, 1 - q))
	end

	local UPZ = Vector3.new(0, 0, 1)
	local function seg(a, b, d, col)
		local len = (b - a).Magnitude
		part(
			m,
			CYL,
			Vector3.new(len + d * 1.4, d, d),
			CFrame.lookAt((a + b) * 0.5, b, UPZ) * CFrame.Angles(0, math.rad(90), 0),
			col,
			GRASS
		)
	end

	local function daisy(bx, bz, top, leanX, leanZ, s, tilt, yawDeg, petalN, phase, seed, leaves)
		local rr = Random.new(seed)
		local y0 = 2.0

		-- gently S-curved stem, sampled anywhere along its length
		local function stemPt(t)
			local e = t ^ 1.55
			return Vector3.new(
				bx + leanX * e + (math.sin(t * 4.2 + phase) - math.sin(phase)) * 0.6,
				y0 + (top - y0) * t,
				bz + leanZ * e + (math.cos(t * 3.4 + phase) - math.cos(phase)) * 0.5
			)
		end
		local function stemAtY(y)
			return stemPt(math.clamp((y - y0) / (top - y0), 0, 1))
		end

		local pts = {}
		for i = 0, 4 do
			pts[i] = stemPt(i / 4)
		end
		for i = 1, 4 do
			local t = (i - 0.5) / 4
			seg(pts[i - 1], pts[i], 2.05 - 1.0 * t, (i % 2 == 0) and stemMid or stemAlt)
		end
		for i = 1, 3 do
			local d = 2.05 - 1.0 * (i / 4) + 0.15
			part(m, BALL, Vector3.new(d, d, d), CFrame.new(pts[i]), stemMid, GRASS)
		end

		-- collar where the stem breaks the moss, half sunk into the turf
		local soil = turfY(bx, bz)
		local cp = stemAtY(soil)
		part(m, BALL, Vector3.new(4.0, 2.6, 4.0), CFrame.new(cp.X, soil - 0.4, cp.Z), stemDark, GRASS)

		-- leaves clear of the moss, inner tip buried in the stem
		for k = 1, leaves do
			local ly = soil + 0.9 + (k - 1) * 3.1
			local lp = stemAtY(ly)
			local ang = phase * 1.7 + k * 2.35
			part(
				m,
				BALL,
				Vector3.new(7.0, 1.5, 3.4),
				CFrame.new(lp.X, ly, lp.Z)
					* CFrame.Angles(0, ang, 0)
					* CFrame.Angles(0, 0, math.rad(16))
					* CFrame.new(3.3, 0, 0),
				(k % 2 == 0) and leafB or leafA,
				GRASS
			)
		end

		-- head, tipped toward the viewer
		local hcf = CFrame.new(pts[4]) * CFrame.Angles(0, math.rad(yawDeg), 0) * CFrame.Angles(math.rad(tilt), 0, 0)
		part(m, BALL, Vector3.new(3.6, 2.4, 3.6) * s, hcf * CFrame.new(0, -0.8 * s, 0), stemDark, GRASS)

		local pr = 3.85 * s
		for j = 1, petalN do
			local a = (j / petalN) * math.pi * 2 + phase * 0.6 + (rr:NextNumber() - 0.5) * 0.18
			local droop = (rr:NextNumber() - 0.5) * 0.24
			local plen = (5.2 + rr:NextNumber() * 1.1) * s
			local col = petalA
			if j % 3 == 0 then
				col = petalB
			elseif j % 4 == 0 then
				col = blush
			end
			part(
				m,
				BLOCK,
				Vector3.new(2.45 * s, 0.85 * s, plen),
				hcf
					* CFrame.new(math.cos(a) * pr, 0.15 * s, math.sin(a) * pr)
					* CFrame.Angles(0, math.pi * 0.5 - a, 0)
					* CFrame.Angles(droop, 0, 0),
				col,
				FABRIC
			)
		end
		part(m, BALL, Vector3.new(4.9, 3.3, 4.9) * s, hcf * CFrame.new(0, 0.5 * s, 0), coreMid, FABRIC)
		part(m, BALL, Vector3.new(3.3, 2.4, 3.3) * s, hcf * CFrame.new(0.2 * s, 1.05 * s, -0.15 * s), coreLite, FABRIC)
	end

	daisy(-6.4, -2.0, 29.0, -2.2, 1.6, 1.00, 41, -12, 9, 0.4, 1571, 2)
	daisy(3.0, 3.5, 24.5, 3.0, -1.2, 0.92, 45, 16, 8, 2.1, 907, 2)
	daisy(8.2, -5.5, 17.0, 1.6, 2.4, 0.86, 38, -26, 8, 3.7, 4363, 1)
	daisy(-3.0, 5.2, 13.0, -3.4, 0.8, 0.78, 47, 7, 7, 5.2, 2295, 1)

	-- two blades of grass rooted inside the turf, tips poking clear
	seg(Vector3.new(-11.5, 4.4, 2.0), Vector3.new(-14.2, 10.4, 3.4), 1.1, mossLite)
	seg(Vector3.new(9.0, 4.6, 5.5), Vector3.new(11.8, 9.9, 7.2), 1.0, mossMid)

	-- a couple of shed petals resting on the moss
	part(
		m,
		BLOCK,
		Vector3.new(2.2, 0.6, 4.2),
		CFrame.new(-4.5, 5.9, 7.4) * CFrame.Angles(math.rad(-7), math.rad(34), math.rad(4)),
		petalB,
		FABRIC
	)
	part(
		m,
		BLOCK,
		Vector3.new(2.1, 0.6, 3.9),
		CFrame.new(6.4, 6.0, 6.0) * CFrame.Angles(math.rad(5), math.rad(-52), math.rad(-3)),
		petalA,
		FABRIC
	)
end

-- Builds one model by name. kind is "seeds" or "plants".
function Meadow.build(kind, name)
	local fn = Meadow[kind] and Meadow[kind][name]
	if not fn then
		return nil, string.format("no builder for %s.%s", tostring(kind), tostring(name))
	end
	local model = Instance.new("Model")
	model.Name = (kind == "seeds" and "Seed_" or "Plant_") .. name
	local ok, err = pcall(fn, model)
	if not ok then
		model:Destroy()
		return nil, err
	end
	return model
end

-- Drops a model onto a pad by its bounding box. Using PivotTo here would move
-- the PrimaryPart instead of the centre and leave the model hanging in the air.
function Meadow.seat(model, pad)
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

return Meadow
