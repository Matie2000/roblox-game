--!nonstrict
-- Biome 1: meadow. Deliberately the plainest set — every later biome has to
-- read as a step up from this one.

local Common = require(script.Parent.Common)
local part, pixels, limb = Common.part, Common.pixels, Common.limb
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC = Common.GRASS, Common.WOOD, Common.FABRIC
local PEBBLE, SLATE, METAL = Common.PEBBLE, Common.SLATE, Common.METAL

local Meadow = { seeds = {}, plants = {} }

Meadow.name = "Meadow"

-- Slots run from common on the left to rarest on the right.
Meadow.order = {
	{ slot = 1, seed = "AppleSeed",      plant = "AppleTree" },
	{ slot = 2, seed = "CherrySeed",     plant = "CherryTree" },
	{ slot = 3, seed = "StrawberrySeed", plant = "StrawberryBush" },
	{ slot = 4, seed = "CloverSeed",     plant = "LuckyClover" },
	-- slot 5 deliberately empty: room for one more common meadow plant
	{ slot = 6, seed = "WheatGrain",     plant = "WheatStalk" },
	{ slot = 7, seed = "DaisySeed",      plant = "DaisyCluster" },
	{ slot = 8, seed = "SunflowerSeed",  plant = "Sunflower" },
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
	for k = 0, many(3, 2) - 1 do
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
	local fil = many(8, 5)
	for i = 1, fil do
		local yaw  = (i - 1) * (math.pi * 2 / fil) + 0.31 + 0.11 * math.sin(i * 3.1)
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

----------------------------------------------------------------
-- Plants. Smooth language: ellipsoids and tapered tubes only, no stepped
-- cubes. The meadow still has to read as the plainest set on the map, so it
-- earns its detail from leaf count and colour depth rather than from silhouette.
--
-- Second order detail rides on three shared bricks: `vein` for ribs, furrows
-- and seams, `ring` for what collects at the foot of a plant, `speck` for what
-- drifts around it. `ring`, `speck`, `foliage`, `petals` and `pixels` run their
-- own counts through `Common.many` already, so those calls keep a plain
-- literal; every loop written out here has to pass its own count through
-- `many` instead, or the garden build saves nothing.
----------------------------------------------------------------

-- Height of Common.mound's dome at a given radius. Ground clutter dropped at
-- one flat height either floats off the slope or sinks inside it.
local function domeY(rx, r)
	local t = math.clamp(r / rx, 0, 1)
	return rx * 0.22 + rx * 0.35 * math.sqrt(1 - t * t)
end

-- One leaf: the lamina, a darker underside so the blade has thickness, a
-- midrib and a few side veins. `face` looks along its own -Z, and that is
-- where the tip goes.
--
-- Every vein is given a sideways component on purpose. CFrame.lookAt along the
-- world up vector has no valid right vector and comes back NaN, and a NaN
-- CFrame throws the moment it is assigned to a part.
local function leafy(m, face, len, wid, top, under, ribCol, ribs)
	part(m, BALL, Vector3.new(wid, 1.0, len), face, top, GRASS)
	part(m, BALL, Vector3.new(wid * 0.72, 0.7, len * 0.84),
		face * CFrame.new(0, -0.5, 0), under, GRASS)
	vein(m, (face * CFrame.new(0, 0.55, len * 0.42)).Position,
		(face * CFrame.new(wid * 0.06, 0.55, -len * 0.44)).Position, 0.8, ribCol)
	local n = many(ribs or 3, 1)
	for i = 1, n do
		local t = (i - 0.3) / n
		local s = (i % 2 == 0) and 1 or -1
		vein(m, (face * CFrame.new(0, 0.6, len * (0.36 - t * 0.66))).Position,
			(face * CFrame.new(s * wid * 0.40, 0.6, len * (0.20 - t * 0.66))).Position, 0.5, ribCol)
	end
end

-- Apple, cherry and strawberry are the same flower, so they share one builder:
-- five petals, a throat, stamens, and optionally the bud beside it that dates
-- the branch. Without the stamens the head reads as a paper disc.
local function blossom(m, at, yaw, s, colA, colB, budCol, coreCol, budAt)
	local face = CFrame.new(at) * CFrame.Angles(math.rad(-64), yaw, 0)
	-- five is not a count to economise on: fewer and it stops being a blossom
	local n = many(5, 5)
	for p = 1, n do
		local pa = (p / n) * math.pi * 2
		part(m, BALL, Vector3.new(3.4 * s, 0.8, 3.8 * s),
			face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -2.2 * s) * CFrame.Angles(math.rad(-14), 0, 0),
			(p % 2 == 0) and colA or colB, FABRIC)
	end
	part(m, BALL, Vector3.new(2.0 * s, 1.2 * s, 2.0 * s), face * CFrame.new(0, 0, -0.3 * s), coreCol, FABRIC)
	local st = many(4, 2)
	for p = 1, st do
		local pa = p * 1.9
		part(m, BALL, Vector3.new(0.7 * s, 0.7 * s, 0.7 * s),
			face * CFrame.new(math.cos(pa) * 1.5 * s, math.sin(pa) * 1.5 * s, -1.4 * s), coreCol, FABRIC)
	end
	if budAt then
		part(m, BALL, Vector3.new(2.2 * s, 2.8 * s, 2.2 * s), CFrame.new(budAt), budCol, FABRIC)
		part(m, BALL, Vector3.new(1.7 * s, 1.3 * s, 1.7 * s),
			CFrame.new(budAt - Vector3.new(0, 1.4 * s, 0)), C(96, 150, 72), GRASS)
	end
end

-- A strawberry: a cone of ellipsoids with achenes pressed into the skin and a
-- collar of sepals over the shoulder. Unripe berries reuse it with pale tones.
local function berryCone(m, top, body, shade, sheen, seedCol, sepal, scale)
	for i = 0, 4 do
		local t = i / 4
		local w = 6.4 * scale * (1 - t * 0.72)
		part(m, BALL, Vector3.new(w, 3.0 * scale, w),
			CFrame.new(top + Vector3.new(0, -1.4 - t * 3.0 * scale, 0)),
			(i % 2 == 0) and body or shade, FABRIC)
	end
	part(m, BALL, Vector3.new(4.4 * scale, 3.0 * scale, 4.4 * scale),
		CFrame.new(top + Vector3.new(1.0, -2.2, 0.8)), sheen, FABRIC)
	local n = many(14, 6)
	for si = 0, n - 1 do
		local sa, sy = si * 1.9, -1.6 - (si % 4) * 1.9 * scale
		local sr = 3.0 * scale * (1 - (si % 4) * 0.17)
		part(m, BALL, Vector3.new(0.9, 0.6, 0.9),
			CFrame.new(top + Vector3.new(math.cos(sa) * sr, sy, math.sin(sa) * sr)), seedCol, FABRIC)
	end
	local ns = many(6, 4)
	for si = 0, ns - 1 do
		local sa = (si / ns) * math.pi * 2
		part(m, BALL, Vector3.new(4.4 * scale, 0.8, 3.4 * scale),
			CFrame.new(top + Vector3.new(math.cos(sa) * 2.4, -0.4, math.sin(sa) * 2.4))
				* CFrame.Angles(0, -sa, math.rad(22)), sepal, GRASS)
	end
end

function Meadow.plants.AppleTree(m)
	local BARK, BARK_D, BARK_L = C(112, 82, 58), C(82, 58, 40), C(142, 108, 78)
	local FURROW = C(64, 44, 30)
	local LEAF, LEAF_D, LEAF_L = C(70, 142, 66), C(46, 108, 52), C(112, 176, 84)
	local RED, RED_D, RED_L = C(206, 54, 52), C(158, 30, 36), C(238, 108, 88)
	local UNRIPE, UNRIPE_D = C(152, 182, 78), C(112, 148, 58)
	local MOSS, LICHEN, STONE = C(96, 158, 70), C(164, 190, 152), C(146, 144, 136)
	local PET, PET_D, POLLEN = C(250, 240, 242), C(232, 198, 212), C(248, 216, 116)
	mound(m, 15, C(104, 152, 74), C(84, 130, 62), GRASS)

	-- the ground under an orchard tree: turf at the collar, windfall leaves
	-- further out, stones half buried at the rim where the grass gives up
	ring(m, Vector3.new(0, domeY(15, 6.6) - 0.9, 0), 6.6, 11, 2.8, { MOSS, LEAF_D }, 1101, GRASS, 1.5, 0.65)
	ring(m, Vector3.new(0, domeY(15, 12.4) - 0.6, 0), 12.4, 13, 2.9, { LEAF, LEAF_D, C(172, 134, 64) }, 1102, GRASS, 0.5, 0.28)
	ring(m, Vector3.new(0, 1.2, 0), 17.2, 7, 2.6, { STONE, C(118, 116, 110) }, 1103, PEBBLE, 0.5, 0.7)

	local spine = {}
	for i = 0, 7 do
		local t = i / 7
		spine[i + 1] = Vector3.new(math.sin(t * 1.0) * 3.4, 3 + t * 22, math.sin(t * 0.6) * 2)
	end
	tube(m, spine, 11, 6.4, BARK, BARK_D, WOOD)

	-- a point on the bark at height fraction t and angle a. 0.48 of the
	-- diameter instead of 0.5, so every furrow bites into the trunk
	local function bark(t, a)
		local d = (11 + (6.4 - 11) * t) * 0.48
		return Vector3.new(math.sin(t * 1.0) * 3.4 + math.cos(a) * d, 3 + t * 22,
			math.sin(t * 0.6) * 2 + math.sin(a) * d)
	end
	-- furrows running up the bark, each spiralling a little: a vein whose
	-- direction is the world up vector comes back NaN from CFrame.lookAt
	local br = Random.new(1104)
	local furrows = many(9, 3)
	for k = 1, furrows do
		local a0 = (k / furrows) * math.pi * 2 + br:NextNumber(-0.22, 0.22)
		local t0 = br:NextNumber(0.02, 0.22)
		local span = br:NextNumber(0.45, 0.72)
		local segs = many(4, 2)
		for s = 0, segs - 1 do
			local ta = t0 + (s / segs) * span
			local tb = t0 + ((s + 1) / segs) * span
			vein(m, bark(ta, a0 + ta * 1.2), bark(tb, a0 + tb * 1.2), 1.6,
				(s % 2 == 0) and FURROW or BARK_D, WOOD)
		end
	end
	-- a burl, and the lichen that always takes the shaded flank
	part(m, BALL, Vector3.new(5.6, 4.4, 4.8), CFrame.new(3.8, 12.5, 2.2), BARK_L, WOOD)
	part(m, BALL, Vector3.new(3.0, 2.2, 2.4), CFrame.new(4.4, 12.9, 2.8), BARK_D, WOOD)
	for k = 1, many(8, 3) do
		local t, a = br:NextNumber(0.08, 0.72), br:NextNumber(1.2, 3.6)
		local s = br:NextNumber(1.8, 3.6)
		part(m, BALL, Vector3.new(s, s * 0.5, s * 0.8),
			CFrame.new(bark(t, a)) * CFrame.Angles(0, -a, 0),
			(k % 2 == 0) and LICHEN or MOSS, GRASS)
	end

	-- a root flare, so the trunk grows out of the ground rather than sitting on it
	local flares = many(7, 4)
	for k = 0, flares - 1 do
		local a = (k / flares) * math.pi * 2 + br:NextNumber(-0.15, 0.15)
		local w = br:NextNumber(0.85, 1.2)
		part(m, BALL, Vector3.new(5.4 * w, 4.4 * w, 9.4 * w),
			CFrame.lookAt(Vector3.new(math.cos(a) * 4.4, 3.0, math.sin(a) * 4.4),
				Vector3.new(math.cos(a) * 12, 0.6, math.sin(a) * 12)), BARK_D, WOOD)
	end

	local fork = spine[8]
	local tips = {}
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.35
		local mid = fork + Vector3.new(math.cos(a) * 7, 7, math.sin(a) * 7)
		local tip = mid + Vector3.new(math.cos(a) * 8, 6, math.sin(a) * 8)
		tube(m, { fork, mid, tip }, 5.4, 2.4, BARK_D, BARK_L, WOOD)
		tips[#tips + 1] = tip
		-- twigs off the limb, each ending in a small spray of leaves. Without
		-- them the canopy meets the branch as a hard edge
		local twigs = many(3, 1)
		for j = 1, twigs do
			local ja = a + (j - (twigs + 1) * 0.5) * 0.5
			local from = mid:Lerp(tip, 0.2 + 0.7 * (j / (twigs + 1)))
			-- the twig droops outward past the canopy skin: a spray buried
			-- inside the leaf mass is swallowed the same way fruit is
			local to = from + Vector3.new(math.cos(ja) * 7.5, -1.0, math.sin(ja) * 7.5)
			tube(m, { from, to }, 1.7, 0.9, BARK_D, BARK_L, WOOD)
			for l = 1, many(2, 1) do
				local la = ja + (l * 2 - 3) * 0.8
				local at = to + Vector3.new(math.cos(la) * 3.4, 0.4, math.sin(la) * 3.4)
				leafy(m, CFrame.lookAt(at, at + Vector3.new(math.cos(la) * 5, -1.6, math.sin(la) * 5)),
					7.6, 4.2, (l % 2 == 0) and LEAF or LEAF_L, LEAF_D, LEAF_D, 2)
			end
		end
	end

	foliage(m, Vector3.new(0, 42, 0), 20, 14, { LEAF, LEAF_D, LEAF_L }, 7, 34, 8.4, 5.4, 1110)
	for i, tip in ipairs(tips) do
		foliage(m, tip + Vector3.new(0, 3, 0), 11, 8, { LEAF, LEAF_L, LEAF_D }, 3, 14, 7.4, 4.6, 1120 + i)
	end
	-- smaller masses wedged between the big ones: a canopy stays one lump
	-- until it has more than one edge and a gap between them
	for i = 1, many(4, 1) do
		local a = i * 1.9
		foliage(m, Vector3.new(math.cos(a) * 13, 33 + (i % 2) * 7, math.sin(a) * 13),
			7.4, 6.0, { LEAF_D, LEAF, LEAF_L }, 2, 7, 6.4, 4.0, 1140 + i)
	end

	-- fruit has to hang outside the canopy: at the radius the leaves occupy it
	-- is simply swallowed, and the tree reads as a plain green ball
	local r = Random.new(1130)
	local apples = many(8, 4)
	for k = 0, apples - 1 do
		local a = (k / apples) * math.pi * 2 + 0.4
		local d = r:NextNumber(19, 23)
		local hangFrom = Vector3.new(math.cos(a) * d, 38 + r:NextNumber(-5, 3), math.sin(a) * d)
		local at = hangFrom + Vector3.new(0, -9, 0)
		fruit(m, at, 4.0, 3.8, 4.0, RED, RED_D, RED_L, LEAF_D, hangFrom)
		-- the dry calyx an apple keeps at its bottom, and the blush band
		part(m, BALL, Vector3.new(1.6, 1.2, 1.6), CFrame.new(at + Vector3.new(0, -3.7, 0)), C(120, 88, 58), FABRIC)
		part(m, BALL, Vector3.new(3.4, 3.0, 1.6), CFrame.new(at + Vector3.new(-1.6, 0.4, 2.6)), RED_L, FABRIC)
		part(m, BALL, Vector3.new(4.4, 1.0, 6.4),
			CFrame.lookAt(at + Vector3.new(0, 4.0, 0), at + Vector3.new(math.cos(a) * 5, 5.4, math.sin(a) * 5)), LEAF_D, GRASS)
	end
	-- the same tree carries fruit at every age: hard green ovaries where the
	-- blossom has just dropped, and flowers that have not set at all
	for k = 1, many(5, 2) do
		local a = k * 1.27 + 0.2
		local d = r:NextNumber(16, 21)
		local hangFrom = Vector3.new(math.cos(a) * d, 34 + r:NextNumber(-3, 6), math.sin(a) * d)
		fruit(m, hangFrom + Vector3.new(0, -5.4, 0), 2.2, 2.2, 2.2, UNRIPE, UNRIPE_D, nil, LEAF_D, hangFrom)
	end
	for k = 1, many(3, 1) do
		local a = k * 2.1 + 1.1
		local d = r:NextNumber(17, 22)
		local at = Vector3.new(math.cos(a) * d, 36 + r:NextNumber(-4, 4), math.sin(a) * d)
		tube(m, { at + Vector3.new(0, 4.4, 0), at }, 1.2, 0.9, LEAF_D, LEAF_D, GRASS)
		blossom(m, at, a, 1.0, PET, PET_D, PET_D, POLLEN, at + Vector3.new(2.6, 1.4, 1.2))
	end

	-- windfalls in the grass, each with a leaf blown down beside it
	for k = 1, many(3, 1) do
		local a = k * 2.3
		local d = r:NextNumber(9, 15)
		local at = Vector3.new(math.cos(a) * d, domeY(15, d) + 2.6, math.sin(a) * d)
		fruit(m, at, 3.4, 3.2, 3.4, (k % 2 == 0) and RED or RED_D, C(132, 24, 30), RED_L, nil, nil)
		part(m, BALL, Vector3.new(3.4, 0.8, 5.0),
			CFrame.new(at + Vector3.new(2.4, -1.9, 1.6)) * CFrame.Angles(0, a, 0), LEAF_D, GRASS)
	end
	-- gnats over the crown
	speck(m, Vector3.new(0, 40, 0), 24, 10, 16, 0.8, { POLLEN, PET, LEAF_L }, 1160)
end

function Meadow.plants.CherryTree(m)
	local BARK, BARK_D, BARK_L = C(96, 68, 62), C(68, 46, 44), C(126, 96, 88)
	local PINK, PINK_D, PINK_L = C(238, 176, 200), C(214, 140, 176), C(250, 214, 228)
	local LEAF, LEAF_D, LEAF_L = C(96, 152, 82), C(66, 118, 62), C(138, 190, 104)
	local CH, CH_D, CH_L = C(198, 40, 62), C(150, 22, 46), C(232, 92, 104)
	local UNRIPE, UNRIPE_D = C(212, 186, 92), C(168, 146, 62)
	local POLLEN, MOSS, STONE = C(250, 226, 130), C(96, 158, 70), C(146, 144, 136)
	mound(m, 15, C(104, 152, 74), C(84, 130, 62), GRASS)

	-- the drift of spent blossom a cherry always stands in
	ring(m, Vector3.new(0, domeY(15, 7.0) - 0.7, 0), 7.0, 12, 2.4, { PINK_L, PINK, MOSS }, 1201, GRASS, 1.2, 0.4)
	ring(m, Vector3.new(0, domeY(15, 12.6) - 0.5, 0), 12.6, 14, 2.6, { PINK_L, PINK_D, LEAF_D }, 1202, GRASS, 0.5, 0.28)
	ring(m, Vector3.new(0, 1.2, 0), 17.4, 8, 2.4, { STONE, MOSS }, 1203, PEBBLE, 0.5, 0.7)

	local spine = {}
	for i = 0, 6 do
		local t = i / 6
		spine[i + 1] = Vector3.new(math.sin(t * 1.4) * 5, 3 + t * 19, math.sin(t * 0.5) * 2)
	end
	tube(m, spine, 9.4, 5.4, BARK, BARK_D, WOOD)
	-- the horizontal lenticel bands a cherry trunk always shows. A loop over
	-- spine nodes has no count to hand `many`, so the lever moves the step
	local band = (many(6, 3) < 6) and 2 or 1
	for i = 2, 7, band do
		local d = 9.4 + (5.4 - 9.4) * ((i - 1) / 6)
		part(m, BALL, Vector3.new(d + 0.9, 0.9, d + 0.9), CFrame.new(spine[i]), BARK_L, WOOD)
	end
	-- and the dashes that break those bands up when you stand under the tree
	local br = Random.new(1204)
	local dashes = many(14, 5)
	for k = 1, dashes do
		local i = 2 + (k % 6)
		local d = (9.4 + (5.4 - 9.4) * ((i - 1) / 6)) * 0.48
		local a = br:NextNumber(0, math.pi * 2)
		local c = spine[i] + Vector3.new(0, br:NextNumber(-1.6, 1.6), 0)
		vein(m, c + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d),
			c + Vector3.new(math.cos(a + 0.55) * d, 0.35, math.sin(a + 0.55) * d), 1.1, BARK_D, WOOD)
	end

	local fork = spine[7]
	local tips = {}
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.3
		local mid = fork + Vector3.new(math.cos(a) * 8, 8, math.sin(a) * 8)
		local tip = mid + Vector3.new(math.cos(a) * 9, 5, math.sin(a) * 9)
		tube(m, { fork, mid, tip }, 4.6, 2.0, BARK_D, BARK_L, WOOD)
		tips[#tips + 1] = tip
		-- flowering spurs: cherry blossom comes off short twigs on the wood,
		-- not off the tips, and that is what keeps the tree from reading as candy floss
		local spurs = many(2, 1)
		for j = 1, spurs do
			local ja = a + (j - (spurs + 1) * 0.5) * 1.1
			local from = mid:Lerp(tip, 0.25 + 0.6 * (j / (spurs + 1)))
			-- pushed out past the blossom mass: a flower inside it is
			-- swallowed exactly the way fruit inside a canopy is
			local to = from + Vector3.new(math.cos(ja) * 8.0, -0.5, math.sin(ja) * 8.0)
			tube(m, { from, to }, 1.5, 0.8, BARK_D, BARK_L, WOOD)
			blossom(m, to, ja, 1.0, PINK_L, PINK, PINK_D, POLLEN, to + Vector3.new(2.4, 1.6, 1.4))
		end
	end

	for i, tip in ipairs(tips) do
		foliage(m, tip + Vector3.new(0, 3.4, 0), 12, 8, { PINK, PINK_L, PINK_D }, 4, 16, 6.4, 5.4, 1210 + i, FABRIC)
	end
	foliage(m, Vector3.new(0, 40, 0), 17, 11, { PINK, PINK_D, PINK_L }, 6, 26, 6.0, 5.0, 1230, FABRIC)

	-- single flowers over the skin of the mass: a pink cloud reads as cotton
	-- wool until something in it has petals you can count
	local fr = Random.new(1250)
	for _ = 1, many(8, 3) do
		local a, e = fr:NextNumber(0, math.pi * 2), fr:NextNumber(-0.35, 0.8)
		local ce = math.cos(e)
		local at = Vector3.new(math.cos(a) * ce * 18, 40 + math.sin(e) * 12, math.sin(a) * ce * 18)
		blossom(m, at, a, 0.9, PINK_L, PINK, PINK_D, POLLEN, nil)
	end

	-- green leaves showing through the blossom, ribbed so they are not chips
	local r = Random.new(1240)
	for _ = 1, many(14, 5) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.3, 0.9)
		local ce, rad = math.cos(e), r:NextNumber(13, 19)
		local on = Vector3.new(math.cos(a) * ce * rad, 38 + math.sin(e) * 11, math.sin(a) * ce * rad)
		leafy(m, CFrame.lookAt(on, on + Vector3.new(math.cos(a) * 5, -2, math.sin(a) * 5)),
			8.4, 3.6, (r:NextNumber() > 0.5) and LEAF or LEAF_L, LEAF_D, LEAF_D, 1)
	end

	-- cherries in pairs, the way they hang off one spur, with a green one
	-- ripening beside every ripe pair
	local bunches = many(8, 4)
	for k = 0, bunches - 1 do
		local a = (k / bunches) * math.pi * 2 + 0.5
		local d = r:NextNumber(16, 21)
		local hangFrom = Vector3.new(math.cos(a) * d, 34, math.sin(a) * d)
		for s = -1, 1, 2 do
			local at = hangFrom + Vector3.new(s * 2.6, -10 - (s + 1) * 2, 0)
			tube(m, { hangFrom, at + Vector3.new(0, 2.2, 0) }, 1.1, 0.9, LEAF_D, LEAF_D, GRASS)
			part(m, BALL, Vector3.new(5.0, 5.0, 5.0), CFrame.new(at), CH, FABRIC)
			part(m, BALL, Vector3.new(3.6, 3.2, 3.6), CFrame.new(at + Vector3.new(0, -0.8, 0)), CH_D, FABRIC)
			part(m, BALL, Vector3.new(2.2, 1.8, 2.2), CFrame.new(at + Vector3.new(1.2, 1.4, 1.0)), CH_L, FABRIC)
		end
		local green = hangFrom + Vector3.new(0, -6.4, 2.8)
		tube(m, { hangFrom, green + Vector3.new(0, 1.8, 0) }, 1.0, 0.8, LEAF_D, LEAF_D, GRASS)
		part(m, BALL, Vector3.new(3.4, 3.4, 3.4), CFrame.new(green), UNRIPE, FABRIC)
		part(m, BALL, Vector3.new(2.4, 2.2, 2.4), CFrame.new(green + Vector3.new(0, -0.6, 0)), UNRIPE_D, FABRIC)
		leafy(m, CFrame.lookAt(hangFrom, hangFrom + Vector3.new(math.cos(a) * 5, -1.4, math.sin(a) * 5)),
			7.4, 3.2, LEAF, LEAF_D, LEAF_D, 1)
	end
	-- petals coming off the tree
	speck(m, Vector3.new(0, 34, 0), 22, 14, 18, 0.9, { PINK_L, PINK, POLLEN }, 1260)
end

function Meadow.plants.StrawberryBush(m)
	local LEAF, LEAF_D, LEAF_L = C(64, 138, 62), C(42, 104, 50), C(104, 176, 84)
	local STEMC = C(96, 152, 72)
	local BERRY, BERRY_D, BERRY_L = C(214, 44, 52), C(166, 22, 38), C(244, 104, 96)
	local UNRIPE, UNRIPE_D, UNRIPE_L = C(228, 226, 178), C(160, 186, 100), C(242, 244, 208)
	local SEEDC, PET, PET_D, CORE = C(248, 226, 150), C(250, 250, 246), C(228, 232, 236), C(248, 214, 96)
	local RIB, MOSS, STONE = C(46, 96, 46), C(96, 158, 70), C(146, 144, 136)
	mound(m, 15, C(96, 72, 54), C(78, 58, 44), GRASS)
	ring(m, Vector3.new(0, domeY(15, 8.0) - 0.8, 0), 8.0, 12, 2.4, { MOSS, LEAF_D }, 1301, GRASS, 1.2, 0.6)
	ring(m, Vector3.new(0, 1.2, 0), 17.0, 9, 2.2, { STONE, C(120, 118, 112), MOSS }, 1302, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 13, 0), 18, 7, 12, 0.7, { PET, CORE, LEAF_L }, 1303)

	-- a low rosette of trifoliate leaves, each leaflet its own toothed blade
	local r = Random.new(1310)
	local hubs = many(9, 5)
	for k = 0, hubs - 1 do
		local yaw = (k / hubs) * math.pi * 2 + 0.2
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local hub = dir * r:NextNumber(7, 11) + Vector3.new(0, r:NextNumber(8, 14), 0)
		tube(m, { Vector3.new(0, 3, 0), hub * 0.6 + Vector3.new(0, 2, 0), hub }, 1.8, 1.2, STEMC, LEAF_D, GRASS)
		for l = -1, 1 do
			local ly = yaw + l * 0.62
			local pts = arc(hub, ly, 9.4, 1.6, 3.4, 3, 0)
			blade(m, pts, 8.4, 18, (k % 2 == 0) and LEAF or LEAF_L, LEAF_D, nil, GRASS)
			-- the serrated rim, made from overlapping lobes rather than teeth
			local teeth = many(3, 2)
			for s = -1, 1, 2 do
				for j = 1, teeth do
					part(m, BALL, Vector3.new(3.4, 0.9, 3.4),
						CFrame.new(pts[j + 1] + Vector3.new(-math.sin(ly) * s * 4.0, 0.3, math.cos(ly) * s * 4.0)),
						LEAF_D, GRASS)
				end
			end
			-- the sunken midrib and side ribs a strawberry leaf is quilted with
			vein(m, pts[1] + Vector3.new(0, 0.6, 0), pts[4] + Vector3.new(0, 0.6, 0), 1.0, RIB)
			for j = 1, many(3, 1) do
				local base = pts[math.min(j + 1, 4)]
				local sg = (j % 2 == 0) and 1 or -1
				vein(m, base + Vector3.new(0, 0.7, 0),
					base + Vector3.new(-math.sin(ly) * sg * 3.6, 0.8, math.cos(ly) * sg * 3.6), 0.6, RIB)
			end
		end
	end

	-- runners crawling out over the soil, each ending in a daughter plant.
	-- That is how a strawberry actually spreads, and it gives the clump an age
	local runs = many(5, 2)
	for k = 0, runs - 1 do
		local a = (k / runs) * math.pi * 2 + 0.8
		local endAt = Vector3.new(math.cos(a) * 16, 2.8, math.sin(a) * 16)
		tube(m, { Vector3.new(0, 3.4, 0), Vector3.new(math.cos(a) * 8, 5.4, math.sin(a) * 8), endAt },
			1.4, 1.0, STEMC, LEAF_D, GRASS)
		part(m, BALL, Vector3.new(2.6, 1.8, 2.6), CFrame.new(endAt), STEMC, GRASS)
		for l = 1, many(3, 2) do
			local la = a + (l - 2) * 1.1
			local at = endAt + Vector3.new(math.cos(la) * 3.0, 1.6, math.sin(la) * 3.0)
			leafy(m, CFrame.lookAt(at, at + Vector3.new(math.cos(la) * 4, -0.8, math.sin(la) * 4)),
				5.4, 4.4, LEAF_L, LEAF_D, RIB, 1)
		end
	end

	-- the berries hang past the skirt of the leaves; inside the rosette they
	-- disappear and the plant reads as a plain green cushion
	local berries = many(10, 5)
	for k = 0, berries - 1 do
		local a = (k / berries) * math.pi * 2 + 0.4
		local d = r:NextNumber(15, 20)
		local top = Vector3.new(math.cos(a) * d, r:NextNumber(7, 11), math.sin(a) * d)
		tube(m, { Vector3.new(math.cos(a) * 2, 3.4, math.sin(a) * 2),
			Vector3.new(math.cos(a) * d * 0.6, 12, math.sin(a) * d * 0.6), top + Vector3.new(0, 2.4, 0) },
			1.6, 1.0, STEMC, LEAF_D, GRASS)
		if k % 4 == 2 then
			-- a flower where a berry has not set yet, and the bud behind it
			blossom(m, top, a, 1.15, PET, PET_D, PET_D, CORE, top + Vector3.new(math.cos(a) * 3.0, 1.2, math.sin(a) * 3.0))
		elseif k % 4 == 3 then
			-- one still ripening: white shoulders, green tip, seeds already dark
			berryCone(m, top, UNRIPE, UNRIPE_D, UNRIPE_L, LEAF_D, LEAF_D, 0.86)
		else
			berryCone(m, top, BERRY, BERRY_D, BERRY_L, SEEDC, LEAF_D, 1.0)
		end
	end
end

function Meadow.plants.LuckyClover(m)
	-- The one model on the map that had to be rebuilt three times, and the
	-- reason was the same every time: a clover leaflet drawn as one lump reads
	-- as a green clot. It is TWO round lobes meeting at a throat, the notch
	-- between them faces AWAY from the stem, and that notch is the silhouette.
	local STEMC, STEM_D = C(88, 158, 62), C(66, 128, 50)
	local LEAF, LEAF_D, LEAF_L = C(104, 190, 76), C(74, 150, 58), C(148, 218, 110)
	local BAND, RIB = C(198, 240, 156), C(60, 122, 48)
	local PET, PET_D, CORE = C(250, 250, 248), C(226, 232, 236), C(246, 216, 128)
	local BROWN, MOSS, STONE = C(196, 172, 108), C(88, 152, 64), C(146, 144, 136)
	mound(m, 14, C(92, 148, 66), C(74, 124, 56), GRASS)
	ring(m, Vector3.new(0, domeY(14, 7.4) - 0.8, 0), 7.4, 13, 2.4, { MOSS, LEAF_D, LEAF }, 1401, GRASS, 1.4, 0.6)
	ring(m, Vector3.new(0, 1.1, 0), 15.6, 9, 2.0, { STONE, MOSS }, 1402, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 18, 0), 16, 9, 12, 0.7, { CORE, PET, LEAF_L }, 1403)

	-- One leaflet. The lobes are splayed 31 degrees off the petiole axis: any
	-- less and their outer ends touch, the notch closes and the heart is a blob
	-- again. `face` looks along its own -Z, which is the way the leaflet points.
	local function leaflet(face, len, tone, under)
		part(m, BALL, Vector3.new(len * 0.52, 1.3, len * 0.46), face * CFrame.new(0, 0, -len * 0.12), under, GRASS)
		for s = -1, 1, 2 do
			local lobe = face * CFrame.Angles(0, -s * math.rad(31), 0) * CFrame.new(0, 0, -len * 0.56)
			part(m, BALL, Vector3.new(len * 0.74, 1.3, len * 1.02), lobe, tone, GRASS)
			part(m, BALL, Vector3.new(len * 0.60, 0.9, len * 0.82), lobe * CFrame.new(0, -0.7, 0), under, GRASS)
			-- the outer shoulder is rounder than an ellipse gets on its own
			part(m, BALL, Vector3.new(len * 0.58, 1.2, len * 0.54),
				lobe * CFrame.new(s * len * 0.10, 0.05, -len * 0.30), tone, GRASS)
			vein(m, (face * CFrame.new(0, 0.78, -len * 0.10)).Position,
				(lobe * CFrame.new(0, 0.78, -len * 0.34)).Position, 0.7, RIB)
			-- the pale chevron, laid as an arc across the lobe. A straight bar
			-- across both lobes bridges the notch and undoes the whole shape
			local nb = many(3, 2)
			for j = 1, nb do
				local t = (j - 0.5) / nb
				part(m, BALL, Vector3.new(len * 0.30, 0.9, len * 0.20),
					lobe * CFrame.new(s * len * (0.26 - t * 0.34), 0.66, len * (0.18 - t * 0.30))
						* CFrame.Angles(0, s * 0.6, 0), BAND, GRASS)
			end
		end
	end

	local heads = {
		{ yaw = 0.4, reach = 7.4, lift = 20, tilt = 26, s = 1.15 },
		{ yaw = 1.9, reach = 9.4, lift = 15, tilt = 32, s = 0.95 },
		{ yaw = 3.5, reach = 6.4, lift = 24, tilt = 20, s = 1.05 },
		{ yaw = 5.0, reach = 10.0, lift = 12, tilt = 38, s = 0.85 },
	}
	for hi = 1, many(#heads, 3) do
		local h = heads[hi]
		local dir = Vector3.new(math.cos(h.yaw), 0, math.sin(h.yaw))
		local hub = dir * h.reach + Vector3.new(0, h.lift, 0)
		tube(m, { Vector3.new(0, 2.4, 0), dir * (h.reach * 0.4) + Vector3.new(0, h.lift * 0.6, 0), hub },
			2.2, 1.5, STEMC, STEM_D, GRASS)
		part(m, BALL, Vector3.new(2.6, 1.8, 2.6), CFrame.new(hub), STEM_D, GRASS)
		-- the stipules at the foot of the petiole, where it clasps the stolon
		part(m, BALL, Vector3.new(2.2, 3.0, 1.4),
			CFrame.new(dir * 1.6 + Vector3.new(0, 4.0, 0)) * CFrame.Angles(0, -h.yaw, math.rad(14)), STEM_D, GRASS)
		-- four leaflets, each a pair of lobes with a notch between them
		for l = 0, 3 do
			local la = h.yaw + (l / 4) * math.pi * 2 + 0.4
			local face = CFrame.new(hub) * CFrame.Angles(0, -la, 0) * CFrame.Angles(math.rad(-h.tilt), 0, 0)
			local reach = 8.4 * h.s
			tube(m, { hub, (face * CFrame.new(0, 0, -reach * 0.42)).Position }, 1.2, 1.0, STEM_D, LEAF_D, GRASS)
			leaflet(face * CFrame.new(0, 0, -reach * 0.42), 7.8 * h.s, (l % 2 == 0) and LEAF or LEAF_L, LEAF_D)
		end
	end

	-- a young head that has not unfolded: the leaflets are still pinched
	-- together and pointing up, which is what a clover shoot looks like
	do
		local dir = Vector3.new(math.cos(2.6), 0, math.sin(2.6))
		local hub = dir * 4.6 + Vector3.new(0, 26, 0)
		tube(m, { Vector3.new(0, 2.4, 0), dir * 2.0 + Vector3.new(0, 16, 0), hub }, 1.8, 1.2, STEMC, STEM_D, GRASS)
		local nl = many(4, 3)
		for l = 1, nl do
			local la = 2.6 + (l / nl) * math.pi * 2
			part(m, BALL, Vector3.new(2.6, 5.4, 1.8),
				CFrame.new(hub + Vector3.new(math.cos(la) * 1.3, 2.4, math.sin(la) * 1.3))
					* CFrame.Angles(0, -la, math.rad(12)), (l % 2 == 0) and LEAF_L or LEAF, GRASS)
		end
		part(m, BALL, Vector3.new(2.2, 1.6, 2.2), CFrame.new(hub), STEM_D, GRASS)
	end

	-- three flower heads: a ball of tiny florets, not a daisy. The lowest ring
	-- of florets browns off and turns down first, and that is what dates a head
	local yaws = { 1.1, 4.3, 2.9 }
	for fi = 1, many(3, 2) do
		local fy = yaws[fi]
		local dir = Vector3.new(math.cos(fy), 0, math.sin(fy))
		local top = dir * 5.4 + Vector3.new(0, 26 - fi * 5, 0)
		tube(m, { Vector3.new(0, 2.4, 0), dir * 2.6 + Vector3.new(0, top.Y * 0.6, 0), top }, 1.8, 1.2, STEMC, STEM_D, GRASS)
		local r = Random.new(1410 + fi)
		local florets = many(30, 12)
		for _ = 1, florets do
			local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.7, 1.1)
			local ce = math.cos(e)
			local at = top + Vector3.new(math.cos(a) * ce * 4.0, math.sin(e) * 4.4, math.sin(a) * ce * 4.0)
			part(m, BALL, Vector3.new(2.0, 3.4, 2.0), CFrame.lookAt(at, at + (at - top)),
				(r:NextNumber() > 0.35) and PET or PET_D, FABRIC)
		end
		part(m, BALL, Vector3.new(4.4, 4.0, 4.4), CFrame.new(top), CORE, FABRIC)
		-- the spent ring hanging under the head, plus the green collar it sits in
		ring(m, top - Vector3.new(0, 3.4, 0), 3.6, 8, 2.2, { BROWN, PET_D }, 1420 + fi, FABRIC, 0.8, 1.4)
		ring(m, top - Vector3.new(0, 4.6, 0), 2.8, 7, 2.0, { LEAF_D, STEM_D }, 1430 + fi, GRASS, 0.6, 0.7)
	end
end

function Meadow.plants.WheatStalk(m)
	local STALKC, STALK_D, STALK_L = C(206, 184, 96), C(170, 146, 66), C(232, 214, 138)
	local GRAIN, GRAIN_D, GRAIN_L = C(226, 186, 78), C(186, 146, 48), C(246, 220, 130)
	local BLADE, BLADE_D, RIB = C(160, 176, 82), C(126, 146, 62), C(140, 122, 54)
	local CHAFF, STONE = C(238, 220, 160), C(146, 144, 136)
	mound(m, 15, C(112, 96, 62), C(92, 78, 52), GRASS)
	-- straw litter at the foot, stones at the rim, chaff in the air
	ring(m, Vector3.new(0, domeY(15, 8.4) - 0.7, 0), 8.4, 14, 2.4, { STALK_D, BLADE_D, GRAIN_D }, 1501, GRASS, 1.0, 0.4)
	ring(m, Vector3.new(0, 1.1, 0), 16.8, 8, 2.2, { STONE, C(120, 118, 112) }, 1502, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 30, 0), 16, 14, 14, 0.7, { CHAFF, GRAIN_L, STALK_L }, 1503)

	local r = Random.new(1510)
	local stalks = many(7, 4)
	for _ = 1, stalks do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 9)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(30, 44)
		local lean = r:NextNumber(-0.22, 0.22)
		local spine = {}
		for i = 0, 5 do
			local t = i / 5
			spine[i + 1] = Vector3.new(x + lean * t * t * 14, 3 + t * h, z + lean * t * t * 6)
		end
		tube(m, spine, 2.0, 1.3, STALKC, STALK_D, GRASS)
		-- the swollen node a culm carries at every joint
		for i = 2, 4 do
			part(m, BALL, Vector3.new(3.0, 1.4, 3.0), CFrame.new(spine[i]), STALK_D, GRASS)
		end
		-- the leaf blades that sheath a wheat culm
		local blades = many(3, 2)
		for s = 0, blades - 1 do
			local at = spine[2 + (s % 3)]
			local by = a + s * 2.4
			local pts = arc(at, by, 15, 6, 12, 4, 0)
			blade(m, pts, 3.4, 14, (s % 2 == 0) and BLADE or BLADE_D, STALK_D, nil, GRASS)
			-- parallel veins: that is the whole difference between a grass
			-- blade and a leaf, and it costs one part a stroke
			for j = 1, many(3, 1) do
				local off = (j - 2) * 0.9
				vein(m, pts[1] + Vector3.new(off, 0.5, 0), pts[5] + Vector3.new(off * 0.4, 0.5, 0), 0.45, RIB)
			end
		end
		-- the ear: grain in four ranks, each with its own awn
		local top = spine[6]
		local rows = many(6, 3)
		local ranks = many(4, 3)
		for i = 0, rows - 1 do
			local t = i / rows
			local y = top.Y + t * 13
			local w = 3.4 * (1 - t * 0.42)
			for s = 0, ranks - 1 do
				local sa = (s / ranks) * math.pi * 2 + i * 0.5
				local at = Vector3.new(top.X + lean * 2 + math.cos(sa) * w, y, top.Z + math.sin(sa) * w)
				part(m, BALL, Vector3.new(3.0, 4.0, 3.0), CFrame.new(at) * CFrame.Angles(0, -sa, math.rad(16)),
					((i + s) % 3 == 0) and GRAIN_L or GRAIN, FABRIC)
				part(m, BALL, Vector3.new(2.0, 2.6, 2.0), CFrame.new(at + Vector3.new(0, -0.8, 0)), GRAIN_D, FABRIC)
				-- the glume: the husk half that wraps each grain and catches the light
				if (i + s) % 2 == 0 then
					part(m, BALL, Vector3.new(2.2, 3.0, 1.4),
						CFrame.new(at + Vector3.new(math.cos(sa) * 1.2, 0.3, math.sin(sa) * 1.2))
							* CFrame.Angles(0, -sa, math.rad(10)), STALK_L, FABRIC)
				end
				-- every grain carries an awn. The rank facing out gets the long
				-- tapered pair, the rest a single fine bristle: one part each,
				-- and it is the awns that make an ear read as wheat at all
				if s == 0 then
					tube(m, { at, at + Vector3.new(math.cos(sa) * 2.4, 10 + t * 5, math.sin(sa) * 2.4) },
						0.8, 0.4, STALK_L, STALK_L, GRASS)
				else
					limb(m, at, at + Vector3.new(math.cos(sa) * 2.0, 7.5 + t * 4, math.sin(sa) * 2.0), 0.55,
						(s % 2 == 0) and STALK_L or GRAIN_L, GRASS)
				end
			end
		end
		part(m, BALL, Vector3.new(2.6, 3.4, 2.6), CFrame.new(top + Vector3.new(lean * 2, 13.4, 0)), GRAIN_L, FABRIC)
	end
end

function Meadow.plants.DaisyCluster(m)
	local STEMC, STEM_D = C(92, 158, 66), C(68, 126, 52)
	local LEAF, LEAF_D, LEAF_L = C(84, 162, 70), C(58, 124, 56), C(124, 194, 92)
	local PET, PET_D, PET_W = C(252, 252, 250), C(228, 234, 238), C(244, 246, 250)
	local BLUSH = C(244, 200, 210)
	local CORE, CORE_D, CORE_L = C(248, 206, 76), C(214, 164, 44), C(252, 232, 132)
	local RIB, MOSS, STONE = C(52, 112, 52), C(96, 158, 70), C(146, 144, 136)
	mound(m, 15, C(96, 148, 68), C(78, 126, 58), GRASS)
	ring(m, Vector3.new(0, domeY(15, 8.2) - 0.8, 0), 8.2, 13, 2.4, { MOSS, LEAF_D }, 1601, GRASS, 1.3, 0.6)
	ring(m, Vector3.new(0, 1.1, 0), 16.6, 9, 2.2, { STONE, MOSS, PET_D }, 1602, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 24, 0), 20, 10, 14, 0.7, { CORE_L, PET, LEAF_L }, 1603)

	-- a basal rosette, so the stems rise out of leaves and not out of soil
	local rosette = many(11, 5)
	for k = 0, rosette - 1 do
		local yaw = (k / rosette) * math.pi * 2 + 0.3
		local pts = arc(Vector3.new(0, 3.0, 0), yaw, 13, 3.4, 3.0, 3, 0)
		blade(m, pts, 5.4, 20, (k % 2 == 0) and LEAF or LEAF_D, LEAF_D, nil, GRASS)
		vein(m, pts[1] + Vector3.new(0, 0.6, 0), pts[4] + Vector3.new(0, 0.6, 0), 0.7, RIB)
		-- the rounded teeth a daisy leaf is scalloped with
		for j = 1, many(2, 1) do
			for s = -1, 1, 2 do
				local at = pts[j + 1]
				part(m, BALL, Vector3.new(2.6, 0.9, 2.6),
					CFrame.new(at + Vector3.new(-math.sin(yaw) * s * 2.4, 0.2, math.cos(yaw) * s * 2.4)), LEAF_D, GRASS)
			end
		end
	end

	local heads = {
		{ 0.3, 6, 30, 1.15 }, { 1.5, 9, 24, 0.95 }, { 2.7, 5, 34, 1.05 },
		{ 3.9, 10, 20, 0.85 }, { 5.1, 7, 27, 1.0 }, { 6.0, 12, 16, 0.75 },
		{ 2.1, 12, 22, 0.9 }, { 4.6, 4, 31, 0.8 },
	}
	for hi = 1, many(#heads, 4) do
		local h = heads[hi]
		local yaw, reach, lift, s = h[1], h[2], h[3], h[4]
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local top = dir * reach + Vector3.new(0, lift, 0)
		tube(m, { Vector3.new(0, 3, 0), dir * (reach * 0.4) + Vector3.new(0, lift * 0.55, 0), top }, 1.8, 1.3, STEMC, STEM_D, GRASS)
		-- a couple of small leaves clasping the stem
		for l = 0, many(3, 2) - 1 do
			local at = Vector3.new(dir.X * reach * 0.4, lift * (0.3 + l * 0.2), dir.Z * reach * 0.4)
			part(m, BALL, Vector3.new(2.6, 0.9, 7.4),
				CFrame.lookAt(at, at + Vector3.new(math.cos(yaw + l * 2.2) * 4, 1.4, math.sin(yaw + l * 2.2) * 4)), LEAF_D, GRASS)
		end
		-- the head tips toward the light, and the ray florets are spoon shaped.
		-- Three ranks, not one: a single rank reads as a paper wheel
		local face = CFrame.new(top) * CFrame.Angles(math.rad(-58), yaw, 0)
		for rank = 0, 2 do
			local n = many(13 - rank * 3, 6)
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + rank * 0.24
				local ln = (9.4 - rank * 2.2) * s
				local turn = face * CFrame.Angles(0, -a, 0)
				part(m, BALL, Vector3.new(3.0 * s, 0.9, ln),
					turn * CFrame.new(0, rank * 0.7, -ln * 0.62) * CFrame.Angles(math.rad(-10 - rank * 8), 0, 0),
					((k + rank) % 3 == 0) and PET_W or PET, FABRIC)
				if rank == 0 then
					part(m, BALL, Vector3.new(2.2 * s, 0.6, ln * 0.8),
						turn * CFrame.new(0, -0.6, -ln * 0.62) * CFrame.Angles(math.rad(-10), 0, 0), PET_D, FABRIC)
					-- the pink flush on the back of the outer rays, which is
					-- the one thing that keeps a white flower from reading as paper
					if k % 3 == 0 then
						part(m, BALL, Vector3.new(1.6 * s, 0.7, ln * 0.46),
							turn * CFrame.new(0, -0.9, -ln * 0.86) * CFrame.Angles(math.rad(-10), 0, 0), BLUSH, FABRIC)
					end
				end
			end
		end
		part(m, BALL, Vector3.new(7.4 * s, 3.4 * s, 7.4 * s), face * CFrame.new(0, 0, 0.6), CORE, FABRIC)
		local r = Random.new(1610 + hi)
		for _ = 1, many(12, 5) do
			local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 2.8 * s)
			part(m, BALL, Vector3.new(1.6, 1.6, 1.6), face * CFrame.new(math.cos(a) * d, math.sin(a) * d, -0.9), CORE_D, FABRIC)
		end
		-- the rim of disc florets that have actually opened: a daisy centre
		-- opens from the outside in, and the ring of them is what shows it
		local nd = many(9, 5)
		for k = 1, nd do
			local a = (k / nd) * math.pi * 2 + 0.3
			part(m, BALL, Vector3.new(1.3 * s, 1.3 * s, 1.3 * s),
				face * CFrame.new(math.cos(a) * 3.2 * s, math.sin(a) * 3.2 * s, -1.4), CORE_L, FABRIC)
		end
		-- the green cup under the head, and the bracts fanning off it
		part(m, BALL, Vector3.new(6.4 * s, 2.6 * s, 6.4 * s), face * CFrame.new(0, 0, 2.2), LEAF_D, GRASS)
		ring(m, (face * CFrame.new(0, 0, 2.6)).Position, 5.0 * s, 7, 2.2 * s, { LEAF_D, LEAF }, 1620 + hi, GRASS, 0.6, 0.6)
	end

	-- buds at three ages: a clump of daisies never opens all at once
	local buds = many(3, 1)
	for b = 1, buds do
		local yaw = 0.9 + b * 2.0
		local reach, lift = 5 + b * 2, 14 + b * 3
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local top = dir * reach + Vector3.new(0, lift, 0)
		tube(m, { Vector3.new(0, 3, 0), dir * (reach * 0.4) + Vector3.new(0, lift * 0.55, 0), top }, 1.6, 1.1, STEMC, STEM_D, GRASS)
		part(m, BALL, Vector3.new(4.6, 4.2, 4.6), CFrame.new(top), LEAF_D, GRASS)
		ring(m, top + Vector3.new(0, 0.6, 0), 2.2, 7, 1.8, { LEAF_D, LEAF }, 1640 + b, GRASS, 0.8, 0.9)
		if b == buds then
			-- one of them is half open, the outer rays already out of the cup
			local nk = many(7, 4)
			for k = 1, nk do
				local a = (k / nk) * math.pi * 2
				part(m, BALL, Vector3.new(2.2, 0.8, 5.4),
					CFrame.new(top + Vector3.new(math.cos(a) * 1.6, 3.0, math.sin(a) * 1.6))
						* CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(58), 0, 0), PET, FABRIC)
			end
			part(m, BALL, Vector3.new(3.4, 2.0, 3.4), CFrame.new(top + Vector3.new(0, 3.4, 0)), CORE, FABRIC)
		end
	end
end

function Meadow.plants.Sunflower(m)
	-- the rarest of the meadow, so it gets the tallest silhouette and the
	-- deepest colour layering, but still no glow: that belongs to later biomes
	local STALKC, STALK_D, STALK_L = C(86, 142, 60), C(62, 112, 46), C(122, 176, 82)
	local LEAF, LEAF_D, LEAF_L = C(74, 146, 62), C(50, 112, 50), C(112, 180, 84)
	local PET, PET_D, PET_L = C(248, 194, 44), C(212, 150, 24), C(252, 226, 122)
	local DISC, DISC_D, DISC_L = C(96, 62, 34), C(66, 40, 22), C(140, 96, 48)
	local RIB, POLLEN = C(44, 100, 44), C(250, 222, 108)
	local MOSS, STONE = C(96, 158, 70), C(146, 144, 136)
	mound(m, 16, C(96, 74, 54), C(78, 60, 44), GRASS)
	-- turf at the collar, dropped petals further out, stones at the rim
	ring(m, Vector3.new(0, domeY(16, 8.6) - 0.8, 0), 8.6, 13, 2.6, { MOSS, LEAF_D, C(150, 120, 60) }, 1701, GRASS, 1.3, 0.6)
	ring(m, Vector3.new(0, domeY(16, 13.4) - 0.5, 0), 13.4, 11, 2.4, { PET_D, LEAF_D, PET }, 1702, GRASS, 0.5, 0.3)
	ring(m, Vector3.new(0, 1.2, 0), 18.2, 8, 2.4, { STONE, MOSS }, 1703, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 46, 0), 22, 16, 16, 0.8, { POLLEN, PET_L, LEAF_L }, 1704)

	local heads = { { 0, 0, 58, 1.0 }, { -12, 9, 38, 0.66 } }
	for hi, hd in ipairs(heads) do
		local ox, oz, h, s = hd[1], hd[2], hd[3], hd[4]
		local spine = {}
		for i = 0, 6 do
			local t = i / 6
			spine[i + 1] = Vector3.new(ox + math.sin(t * 0.9) * 3 * s, 3 + t * h, oz + math.sin(t * 0.5) * 2 * s)
		end
		tube(m, spine, 5.4 * s, 3.0 * s, STALKC, STALK_D, GRASS)
		-- the fine hairs that make a sunflower stalk look coarse up close
		local hair = (many(6, 3) < 6) and 2 or 1
		for i = 2, 7, hair do
			local d = (5.4 + (3.0 - 5.4) * ((i - 1) / 6)) * s
			part(m, BALL, Vector3.new(d + 0.7, 1.6, d + 0.7), CFrame.new(spine[i]), STALK_L, GRASS)
		end

		local leaves = many(6, 3)
		for l = 0, leaves - 1 do
			local ly = l * 1.35 + hi
			local at = spine[2 + (l % 4)]
			local pts = arc(at, ly, 19 * s, 5 * s, 13 * s, 4, (l % 2 == 0) and 0.4 or -0.4)
			tube(m, pts, 1.8 * s, 0.9, STALK_D, STALKC, GRASS)
			blade(m, pts, 15 * s, 20, (l % 2 == 0) and LEAF or LEAF_L, LEAF_D, LEAF_D, GRASS)
			-- a sunflower leaf is coarse: heavy side veins off the midrib and
			-- a rim of blunt teeth. Without them it is a green paddle
			for j = 1, many(3, 1) do
				local base = pts[math.min(j + 1, 5)]
				local sg = (j % 2 == 0) and 1 or -1
				vein(m, base + Vector3.new(0, 0.8, 0),
					base + Vector3.new(-math.sin(ly) * sg * 6.4 * s, 1.0, math.cos(ly) * sg * 6.4 * s), 0.8, RIB)
			end
			for j = 1, many(2, 1) do
				for sg = -1, 1, 2 do
					local at2 = pts[j + 2]
					part(m, BALL, Vector3.new(4.0 * s, 0.9, 4.0 * s),
						CFrame.new(at2 + Vector3.new(-math.sin(ly) * sg * 7.0 * s, 0.1, math.cos(ly) * sg * 7.0 * s)),
						LEAF_D, GRASS)
				end
			end
		end

		local top = spine[7]
		local face = CFrame.new(top + Vector3.new(0, 3 * s, 0)) * CFrame.Angles(math.rad(-64), hi * 1.3, 0)
		-- the head from behind: green bracts, then three ranks of ray florets
		part(m, BALL, Vector3.new(20 * s, 6 * s, 20 * s), face * CFrame.new(0, 0, 3.4 * s), LEAF_D, GRASS)
		local bracts = many(18, 7)
		for k = 0, bracts - 1 do
			local a = (k / bracts) * math.pi * 2
			part(m, BALL, Vector3.new(4.4 * s, 1.2, 9.4 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -9.4 * s) * CFrame.Angles(math.rad(22), 0, 0), LEAF, GRASS)
		end
		for rank = 0, 2 do
			local n = many(15 - rank * 4, 6)
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + rank * 0.2
				local ln = (17 - rank * 4) * s
				local turn = face * CFrame.Angles(0, -a, 0)
				local lay = CFrame.new(0, rank * 0.9, -ln * 0.62) * CFrame.Angles(math.rad(-13 - rank * 9), 0, 0)
				part(m, BALL, Vector3.new(6.0 * s, 1.3, ln), turn * lay,
					((k + rank) % 3 == 0) and PET_L or PET, FABRIC)
				part(m, BALL, Vector3.new(4.4 * s, 0.8, ln * 0.8),
					turn * CFrame.new(0, rank * 0.9 - 0.8, -ln * 0.62) * CFrame.Angles(math.rad(-13 - rank * 9), 0, 0),
					PET_D, FABRIC)
				-- the crease down a ray floret. A petal without one is a shard
				if rank < 2 then
					vein(m, (turn * lay * CFrame.new(0, 0.75, ln * 0.42)).Position,
						(turn * lay * CFrame.new(0.2 * s, 0.75, -ln * 0.42)).Position, 0.9, PET_D, FABRIC)
				end
			end
		end
		-- the disc: seeds packed in a spiral, which is the detail everybody knows
		part(m, BALL, Vector3.new(19 * s, 5 * s, 19 * s), face * CFrame.new(0, 0, -1.4 * s), DISC, FABRIC)
		part(m, BALL, Vector3.new(15 * s, 4 * s, 15 * s), face * CFrame.new(0, 0, -2.2 * s), DISC_D, FABRIC)
		local seeds = many(math.floor(70 * s), 16)
		for i = 1, seeds do
			local t = i / seeds
			local rad = 9.0 * s * math.sqrt(t)
			local a = i * 2.39996
			part(m, BALL, Vector3.new(1.7 * s, 1.7 * s, 1.4 * s),
				face * CFrame.new(math.cos(a) * rad, math.sin(a) * rad, -2.8 * s),
				(i % 4 == 0) and DISC_L or ((i % 3 == 0) and DISC or DISC_D), FABRIC)
		end
		-- the ring of disc florets in flower at the rim, where the pollen is
		local nf = many(16, 7)
		for k = 1, nf do
			local a = (k / nf) * math.pi * 2 + 0.4
			part(m, BALL, Vector3.new(1.8 * s, 1.8 * s, 2.6 * s),
				face * CFrame.new(math.cos(a) * 10.4 * s, math.sin(a) * 10.4 * s, -3.0 * s), POLLEN, FABRIC)
		end
	end

	-- a bud that has not opened, so the plant carries more than one age
	local budTop = Vector3.new(11, 30, -7)
	tube(m, { Vector3.new(9, 3, -5), Vector3.new(10, 16, -6), budTop }, 3.4, 2.2, STALKC, STALK_D, GRASS)
	part(m, BALL, Vector3.new(9, 8, 9), CFrame.new(budTop), LEAF, GRASS)
	local nb = many(10, 5)
	for k = 1, nb do
		local a = (k / nb) * math.pi * 2
		part(m, BALL, Vector3.new(3.4, 1.2, 7.4),
			CFrame.new(budTop + Vector3.new(math.cos(a) * 3.4, 2.0, math.sin(a) * 3.4))
				* CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(52), 0, 0),
			(k % 2 == 0) and LEAF_D or LEAF, GRASS)
	end
	part(m, BALL, Vector3.new(4.4, 3.0, 4.4), CFrame.new(budTop + Vector3.new(0, 3.6, 0)), PET_D, FABRIC)
end

return Meadow
