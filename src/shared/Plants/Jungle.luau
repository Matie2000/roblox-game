--!nonstrict
-- Biome 3: jungle. Density is the theme — everything is layered, tangled or
-- hanging. Two carnivorous plants and one giant bloom carry the rarity end.
--
-- Second-order detail is what earns the step up from the tropics here: veins
-- and midribs on every lamina, spore cases under the fern, node sheaths on the
-- bamboo, mottling and nectar on the traps, and litter, moss and insects at
-- every foot. Every repeat count of an ornament goes through Common.many, so
-- the garden build actually sheds the weight the showcase carries.

local Common = require(script.Parent.Common)
local part, pixels, trunk, limb = Common.part, Common.pixels, Common.trunk, Common.limb
local husk, frond, glow, canopy, petals, stem = Common.husk, Common.frond, Common.glow, Common.canopy, Common.petals, Common.stem
local wedge = Common.wedge
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC, GLASS, NEON, SLATE = Common.GRASS, Common.WOOD, Common.FABRIC, Common.GLASS, Common.NEON, Common.SLATE

local Jungle = { seeds = {}, plants = {} }
Jungle.name = "Jungle"

Jungle.order = {
	{ slot = 1, seed = "FernSpore",     plant = "GiantFern" },
	{ slot = 2, seed = "BambooNode",    plant = "BambooCluster" },
	{ slot = 3, seed = "VineSeed",      plant = "LianaVine" },
	{ slot = 4, seed = "OrchidSeed",    plant = "Orchid" },
	{ slot = 5, seed = "KapokSeed",     plant = "KapokTree" },
	{ slot = 6, seed = "PitcherSeed",   plant = "PitcherPlant" },
	{ slot = 7, seed = "FlytrapSeed",   plant = "VenusFlytrap" },
	{ slot = 8, seed = "RafflesiaSeed", plant = "Rafflesia" },
}

local LEAF, LEAF_D, LEAF_L = C(52, 124, 58), C(34, 94, 46), C(92, 168, 78)
local BARK, BARK_D = C(96, 74, 56), C(68, 50, 38)

-- Where the soil actually is. Common.mound builds a lens, not a flat pad: its
-- crown stands rx*0.57 above zero and falls to rx*0.22 at the rim. Litter laid
-- at y=3 or 4 therefore ends up INSIDE the soil ellipsoid and is never seen —
-- moss, pebbles and fallen leaves have to take their height from the surface
-- they are supposed to be lying on. Matches mound's primary ellipsoid.
local function soilTop(rx: number, r: number): number
	return rx * 0.22 + rx * 0.35 * math.sqrt(math.max(0, 1 - (math.min(r, rx) / rx) ^ 2))
end

----------------------------------------------------------------
-- Seeds
----------------------------------------------------------------

function Jungle.seeds.FernSpore(m)
	local A, B, L = C(94, 78, 46), C(64, 52, 30), C(140, 158, 96)
	part(m, BALL, Vector3.new(10, 11, 10), CFrame.new(0, 6, 0), B, FABRIC)
	husk(m, 6, 5.2, 4.6, 4.6, 6, 2.3, function(_, lit) return (lit > 0.35) and A or B end, 3101)
	-- a fern spore case is a cluster of tiny capsules
	pixels(m, 0, 7, 0, 4.6, 4.6, 4.6, 16, 1.3, { L, A }, 3102, FABRIC)
	part(m, BALL, Vector3.new(3.4, 3.0, 3.4), CFrame.new(0, 11.4, 0), L, GRASS)
end

function Jungle.seeds.BambooNode(m)
	local S, S_D, RING = C(146, 190, 96), C(112, 156, 72), C(214, 222, 168)
	part(m, CYL, Vector3.new(15, 8.4, 8.4), CFrame.new(0, 7.6, 0) * CFrame.Angles(0, 0, math.rad(90)), S_D, GRASS)
	for i = 0, 2 do
		part(m, CYL, Vector3.new(1.6, 9.2, 9.2), CFrame.new(0, 2.4 + i * 5.0, 0) * CFrame.Angles(0, 0, math.rad(90)), RING, GRASS)
	end
	husk(m, 7.6, 6.4, 4.1, 4.1, 6, 2.2, function(t, lit)
		if math.abs(t) > 0.7 then return RING end
		return (lit > 0.3) and S or S_D
	end, 3201, GRASS)
end

function Jungle.seeds.VineSeed(m)
	local A, B, HOOK = C(84, 118, 58), C(56, 86, 40), C(158, 122, 72)
	part(m, BALL, Vector3.new(11, 12, 8), CFrame.new(0, 6.4, 0), B, FABRIC)
	husk(m, 6.4, 5.6, 5.0, 3.6, 7, 2.4, function(_, lit) return (lit > 0.3) and A or B end, 3301)
	-- a curling tendril, the thing a vine seed is really for
	local prev = Vector3.new(0, 12, 0)
	for i = 1, many(5, 3) do
		local a = i * 1.1
		local nxt = Vector3.new(math.cos(a) * i * 0.9, 12 + i * 1.5, math.sin(a) * i * 0.9)
		limb(m, prev, nxt, 1.1, HOOK, WOOD)
		prev = nxt
	end
end

function Jungle.seeds.OrchidSeed(m)
	local A, B, DUST = C(206, 176, 214), C(158, 122, 172), C(240, 226, 244)
	-- orchid seeds are dust-fine: a husk that has half burst open
	part(m, BALL, Vector3.new(8, 15, 8), CFrame.new(0, 8, 0), B, FABRIC)
	husk(m, 8, 6.8, 3.6, 3.6, 7, 2.1, function(t, lit)
		if t > 0.5 then return DUST end
		return (lit > 0.35) and A or B
	end, 3401)
	local nv = many(4, 3)
	for k = 0, nv - 1 do
		local a = (k / nv) * math.pi * 2 + 0.5
		part(m, BALL, Vector3.new(2.4, 6.5, 1.4),
			CFrame.new(math.cos(a) * 3.4, 13.5, math.sin(a) * 3.4) * CFrame.Angles(math.rad(26), -a, 0), A, FABRIC)
	end
	pixels(m, 0, 15.5, 0, 3.0, 2.0, 3.0, 12, 0.8, { DUST }, 3402, FABRIC)
end

function Jungle.seeds.KapokSeed(m)
	local A, B, FLOSS = C(72, 62, 52), C(46, 40, 34), C(238, 232, 216)
	part(m, BALL, Vector3.new(9, 10, 9), CFrame.new(0, 5.6, 0), B, FABRIC)
	husk(m, 5.6, 4.6, 4.0, 4.0, 6, 2.2, function(_, lit) return (lit > 0.35) and A or B end, 3501)
	-- the silky floss kapok seeds travel on
	pixels(m, 0, 12, 0, 5.4, 4.4, 5.4, 22, 2.0, { FLOSS, C(214, 208, 192) }, 3502, FABRIC)
	part(m, BALL, Vector3.new(9, 7, 9), CFrame.new(0, 12.5, 0), FLOSS, FABRIC).Transparency = 0.25
end

function Jungle.seeds.PitcherSeed(m)
	local A, B, LIP = C(148, 88, 78), C(104, 56, 52), C(206, 142, 120)
	-- shaped like the trap it becomes: narrow foot, flared mouth
	part(m, BALL, Vector3.new(7, 9, 7), CFrame.new(0, 5, 0), B, FABRIC)
	part(m, BALL, Vector3.new(10, 8, 10), CFrame.new(0, 11.5, 0), B, FABRIC)
	husk(m, 5, 4.0, 3.0, 3.0, 5, 2.0, function(_, lit) return (lit > 0.3) and A or B end, 3601)
	husk(m, 11.5, 3.6, 4.4, 4.4, 5, 2.2, function(_, lit) return (lit > 0.3) and A or B end, 3602)
	part(m, CYL, Vector3.new(1.6, 10.5, 10.5), CFrame.new(0, 15.2, 0) * CFrame.Angles(0, 0, math.rad(90)), LIP, FABRIC)
	-- a few dark speckles, the mottling the grown trap will carry
	local nd = many(5, 3)
	for k = 0, nd - 1 do
		local a = (k / nd) * math.pi * 2 + 0.4
		part(m, BLOCK, Vector3.new(1.6, 1.6, 1.6),
			CFrame.new(math.cos(a) * 4.6, 11.8, math.sin(a) * 4.6) * CFrame.Angles(0, -a, 0), C(96, 34, 40), FABRIC)
	end
end

function Jungle.seeds.FlytrapSeed(m)
	local A, B, TOOTH = C(58, 106, 52), C(38, 76, 40), C(216, 62, 58)
	part(m, BALL, Vector3.new(11, 11, 8), CFrame.new(0, 6, 0), B, FABRIC)
	husk(m, 6, 5.0, 5.0, 3.6, 6, 2.4, function(t, lit)
		if t > 0.55 then return TOOTH end
		return (lit > 0.3) and A or B
	end, 3701)
	-- interlocking teeth along the seam, the flytrap's signature
	local nt = many(7, 5)
	local half = (nt - 1) * 0.5
	for i = 0, nt - 1 do
		local k = i - half
		part(m, BLOCK, Vector3.new(1.0, 2.6, 1.0),
			CFrame.new(k * 1.5, 11.6, 0) * CFrame.Angles(0, 0, math.rad(k * 9)), TOOTH, FABRIC)
	end
end

function Jungle.seeds.RafflesiaSeed(m)
	-- rarest of the jungle: the only seed here that carries any light
	local A, B, SPOT = C(168, 58, 46), C(118, 32, 28), C(244, 228, 206)
	part(m, BALL, Vector3.new(13, 11, 13), CFrame.new(0, 6, 0), B, FABRIC)
	husk(m, 6, 5.0, 5.8, 5.8, 6, 2.7, function(_, lit) return (lit > 0.3) and A or B end, 3801)
	local ns = many(6, 4)
	for k = 0, ns - 1 do
		local a = (k / ns) * math.pi * 2
		part(m, BLOCK, Vector3.new(2.2, 2.0, 2.2), CFrame.new(math.cos(a) * 4.2, 11.4, math.sin(a) * 4.2), SPOT, FABRIC)
		part(m, BLOCK, Vector3.new(1.2, 1.2, 1.2),
			CFrame.new(math.cos(a + 0.4) * 5.4, 9.4, math.sin(a + 0.4) * 5.4) * CFrame.Angles(0, -a, 0), SPOT, FABRIC)
	end
	local core = part(m, BALL, Vector3.new(5.4, 4.0, 5.4), CFrame.new(0, 11.4, 0), C(255, 156, 120), NEON)
	core.Transparency = 0.5
end

----------------------------------------------------------------
-- Plants. Smooth language throughout: no stepped cubes anywhere. The jungle
-- earns its step up from the tropics through layering — everything here sits
-- under something else, and two of the eight eat meat.
----------------------------------------------------------------

function Jungle.plants.GiantFern(m)
	local SOIL, MOSS = C(74, 62, 44), C(72, 118, 60)
	local SORI, SCALE, SCALE_D = C(198, 134, 62), C(132, 96, 56), C(96, 68, 40)
	-- A midrib has to be PALER than the lamina. Painted in the leaf's own shade
	-- it reads as a slot cut through the pinna, not as a rib standing on it.
	local RIB = C(126, 190, 98)
	mound(m, 16, SOIL, C(58, 48, 34), WOOD)
	-- leaf litter, so the crown grows out of a forest floor
	local lit = Random.new(3401)
	for _ = 1, many(20, 6) do
		local a, d = lit:NextNumber(0, math.pi * 2), lit:NextNumber(6, 16)
		local at = Vector3.new(math.cos(a) * d, soilTop(16, d) - 0.3, math.sin(a) * d)
		part(m, BALL, Vector3.new(4.4, 0.8, 8.4), CFrame.lookAt(at, at + Vector3.new(math.cos(a + 1), 0, math.sin(a + 1))),
			(lit:NextNumber() > 0.5) and C(96, 78, 52) or MOSS, GRASS)
	end
	ring(m, Vector3.new(0, soilTop(16, 13.5) - 0.8, 0), 13.5, 17, 3.6, { MOSS, C(56, 98, 50), C(104, 90, 60) }, 3403, GRASS, 1.2, 0.5)
	part(m, BALL, Vector3.new(15, 8, 15), CFrame.new(0, 4.4, 0), C(84, 70, 50), WOOD)
	-- the crown of a tree fern is wrapped in papery scales, and they are what
	-- keeps the base from reading as a plain brown ball
	local nsc = many(13, 5)
	for k = 1, nsc do
		local a = (k / nsc) * math.pi * 2 + 0.4
		wedge(m, Vector3.new(4.4, 6.4, 3.0),
			CFrame.new(math.cos(a) * 7.0, 6.2, math.sin(a) * 7.0)
				* CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(-24), 0, 0),
			(k % 2 == 0) and SCALE or SCALE_D, FABRIC)
	end

	-- One frond, spine to spore cases. Kept as a local so the short inner rank
	-- is the same plant and not a second set of numbers drifting from the first.
	local function frondAt(base, yaw, len, rise, droop, n, bend, span, withSori)
		local pts = arc(base, yaw, len, rise, droop, n, bend)
		tube(m, pts, 2.8 * span, 0.8 * span, LEAF_D, LEAF, GRASS)
		for i = 2, n + 1 do
			local t = (i - 1) / n
			local pl = (13 * math.sin(t * math.pi * 0.95) + 2.5) * span
			local at = pts[i]
			for s = -1, 1, 2 do
				-- the sweep wanders per rank, so the two sides never mirror exactly
				local sweep = yaw + s * (1.24 + ((i + s) % 3) * 0.07)
				local d = Vector3.new(math.cos(sweep), -0.18 - t * 0.34, math.sin(sweep)).Unit
				local mid = at + d * (pl * 0.5)
				local cf = CFrame.lookAt(mid, at + d * pl)
				part(m, BALL, Vector3.new(4.0 * span, 1.0, pl), cf, (i % 2 == 0) and LEAF or LEAF_L, GRASS)
				part(m, BALL, Vector3.new(2.6 * span, 0.7, pl * 0.8), cf * CFrame.new(0, -0.7, 0), LEAF_D, GRASS)
				-- the toothed rim of a fern pinna
				part(m, BALL, Vector3.new(1.8 * span, 0.8, pl * 0.55), cf * CFrame.new(s * 1.9 * span, 0.2, 0), LEAF_L, GRASS)
				vein(m, (cf * CFrame.new(0, 0.5, -pl * 0.44)).Position,
					(cf * CFrame.new(0, 0.5, pl * 0.42)).Position, 0.6 * span, RIB, GRASS)
				if withSori then
					-- spore cases sit under the pinna, in two files either side of the rib
					local nso = many(2, 1)
					for q = 1, nso do
						part(m, BALL, Vector3.new(1.3, 0.8, 1.3),
							cf * CFrame.new(s * 1.3 * span, -0.95, (q / (nso + 1) * 2 - 1) * pl * 0.3), SORI, FABRIC)
					end
				end
			end
		end
		return pts
	end

	for k = 0, 6 do
		frondAt(Vector3.new(0, 6, 0), (k / 7) * math.pi * 2 + 0.25, 27, 28, 22, 8, (k % 2 == 0) and 0.4 or -0.4, 1, true)
	end
	-- a shorter inner rank: a fern crown is never one flat wheel of fronds
	local nin = many(3, 1)
	for k = 0, nin - 1 do
		frondAt(Vector3.new(0, 7.4, 0), (k / nin) * math.pi * 2 + 1.3, 16, 20, 11, 5, (k % 2 == 0) and -0.35 or 0.35, 0.72, false)
	end

	-- fiddleheads still uncurling, the detail that says fern and nothing else
	local croziers = { { 1.0, 1 }, { 4.0, -1 }, { 2.4, 1 }, { 5.6, -1 }, { 0.1, 1 } }
	for ci = 1, many(#croziers, 3) do
		local s = croziers[ci]
		local a = s[1]
		local base = Vector3.new(math.cos(a) * 5, 5, math.sin(a) * 5)
		local pts = {}
		for i = 0, 5 do
			local t = i / 5
			pts[i + 1] = base + Vector3.new(math.cos(a) * t * 6, t * (18 + ci), math.sin(a) * t * 6)
		end
		tube(m, pts, 2.4, 1.2, LEAF_D, LEAF, GRASS)
		local head = pts[6]
		local nc = many(7, 4)
		for c = 0, nc - 1 do
			local ca = c * (6.3 / nc)
			local cr = 4.4 - c * (4.4 / nc) * 0.8
			part(m, BALL, Vector3.new(3.0, 3.0, 3.0),
				CFrame.new(head + Vector3.new(math.cos(ca) * cr * s[2], math.sin(ca) * cr, 0)), LEAF_L, GRASS)
		end
		-- brown fuzz along the crook: a crozier is furred, not bare
		local nfz = many(6, 2)
		for f = 1, nfz do
			local t = f / (nfz + 1)
			local at = pts[1]:Lerp(head, t)
			part(m, BALL, Vector3.new(1.4, 1.4, 2.6),
				CFrame.new(at + Vector3.new(math.cos(a + f) * 1.6, 0, math.sin(a + f) * 1.6))
					* CFrame.Angles(0, -a - f, math.rad(30)), SCALE, FABRIC)
		end
	end
	-- spores drifting out of the crown
	speck(m, Vector3.new(0, 22, 0), 25, 13, 18, 0.9, { SORI, C(216, 198, 128), C(150, 190, 124) }, 3405, FABRIC)
end

function Jungle.plants.BambooCluster(m)
	local CULM, CULM_D, CULM_L = C(150, 190, 96), C(112, 156, 72), C(196, 218, 140)
	local NODE = C(214, 226, 176)
	local SHEATH, SHEATH_D = C(190, 172, 110), C(142, 124, 76)
	local LITTER, DRY = C(160, 150, 94), C(180, 170, 106)
	mound(m, 16, C(84, 72, 52), C(66, 56, 40), WOOD)
	-- bamboo sheds litter constantly: dry leaves and old sheaths ring the clump
	ring(m, Vector3.new(0, soilTop(16, 13) - 0.7, 0), 13, 18, 4.4, { LITTER, C(126, 132, 78), C(96, 82, 56) }, 3211, GRASS, 0.8, 0.3)

	local r = Random.new(3210)
	for k = 1, 7 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 9)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(38, 62)
		local lean = r:NextNumber(-0.16, 0.16)
		local segs = math.floor(h / 8)
		local pts = {}
		for i = 0, segs do
			local t = i / segs
			pts[i + 1] = Vector3.new(x + lean * t * t * 12, 3 + t * h, z + lean * t * t * 5)
		end
		tube(m, pts, 5.4 - (k % 3) * 0.7, 3.0, CULM, CULM_D, GRASS)
		-- the node collars: a bamboo culm is nothing without them
		for i = 2, segs + 1 do
			local dd = 5.4 - (k % 3) * 0.7
			dd = dd + (3.0 - dd) * ((i - 1) / segs)
			part(m, BALL, Vector3.new(dd + 1.4, 1.6, dd + 1.4), CFrame.new(pts[i]), NODE, GRASS)
			part(m, BALL, Vector3.new(dd + 0.6, 3.4, dd + 0.6), CFrame.new(pts[i] + Vector3.new(0, 2.2, 0)), CULM_L, GRASS)
			-- the scar ring under the collar, one stroke that reads as a joint
			vein(m, pts[i] + Vector3.new(dd * 0.52, -1.1, -dd * 0.3),
				pts[i] + Vector3.new(-dd * 0.52, -1.1, dd * 0.3), 0.8, CULM_D, GRASS)
		end
		-- papery culm sheaths still clinging low down, drying and half peeled
		local nsh = many(3, 1)
		for i = 2, math.min(segs, 1 + nsh) do
			local sa = a + i * 2.1
			wedge(m, Vector3.new(6.4, 9.4, 3.4),
				CFrame.new(pts[i] + Vector3.new(math.cos(sa) * 3.2, 3.6, math.sin(sa) * 3.2))
					* CFrame.Angles(0, -sa, 0) * CFrame.Angles(math.rad(-16), 0, 0),
				(i % 2 == 0) and SHEATH or SHEATH_D, FABRIC)
		end
		-- side branches with lance leaves, only on the upper third
		local nbr = many(5, 2)
		for i = math.max(2, segs + 2 - nbr), segs + 1 do
			local ba = a + i * 1.7
			local from = pts[i]
			local to = from + Vector3.new(math.cos(ba) * 9, 5, math.sin(ba) * 9)
			tube(m, { from, to }, 1.6, 0.9, CULM_D, CULM, GRASS)
			local nl = many(6, 3)
			for l = 0, nl - 1 do
				local la = ba + (l - (nl - 1) * 0.5) * 0.34
				local at = to + Vector3.new(math.cos(la) * 5, r:NextNumber(-2, 3), math.sin(la) * 5)
				local cf = CFrame.lookAt(at, at + Vector3.new(math.cos(la) * 6, -3, math.sin(la) * 6))
				part(m, BALL, Vector3.new(3.4, 0.9, 15), cf, (l % 2 == 0) and LEAF or LEAF_L, GRASS)
				part(m, BALL, Vector3.new(2.2, 0.6, 12), cf * CFrame.new(0, -0.6, 0), LEAF_D, GRASS)
				-- bamboo leaves are parallel-veined, and that is the whole read
				vein(m, (cf * CFrame.new(0, 0.55, -6.4)).Position, (cf * CFrame.new(0, 0.55, 6.4)).Position, 0.5, CULM_L, GRASS)
				vein(m, (cf * CFrame.new(1.0, 0.5, -4.4)).Position, (cf * CFrame.new(0.8, 0.5, 5.4)).Position, 0.34, LEAF_D, GRASS)
			end
		end
	end

	-- one culm has come down and lies drying across the clump
	local fell = { Vector3.new(-15, 5.4, 9), Vector3.new(-2, 6.6, 3), Vector3.new(13, 5.0, -4) }
	tube(m, fell, 4.6, 3.2, DRY, C(140, 128, 74), WOOD)
	local nfn = many(4, 2)
	for i = 1, nfn do
		local at = fell[1]:Lerp(fell[3], i / (nfn + 1))
		part(m, BALL, Vector3.new(5.6, 1.5, 5.6), CFrame.new(at), C(210, 200, 148), WOOD)
	end
	-- and the stumps of two that were cut, hollow inside
	for _, sx in ipairs({ -11, 9 }) do
		part(m, CYL, Vector3.new(6.4, 6.4, 6.4), CFrame.new(sx, 6, -12) * CFrame.Angles(0, 0, math.rad(90)), CULM_D, GRASS)
		part(m, CYL, Vector3.new(1.2, 4.4, 4.4), CFrame.new(sx, 9.1, -12) * CFrame.Angles(0, 0, math.rad(90)), C(74, 62, 44), GRASS)
	end

	-- young shoots pushing out of the litter, still wrapped in their sheaths
	local nsp = many(5, 3)
	for k = 0, nsp - 1 do
		local a = (k / nsp) * math.pi * 2 + 0.7
		local at = Vector3.new(math.cos(a) * 12, 3, math.sin(a) * 12)
		for i = 0, 4 do
			local t = i / 5
			part(m, BALL, Vector3.new(6.4 - t * 4, 5.4, 6.4 - t * 4),
				CFrame.new(at + Vector3.new(0, 2 + t * 11, 0)), (i % 2 == 0) and CULM_D or C(96, 122, 66), GRASS)
		end
		local nss = many(4, 2)
		for i = 1, nss do
			local sa = a + i * 1.9
			wedge(m, Vector3.new(4.4, 6.0, 2.6),
				CFrame.new(at + Vector3.new(math.cos(sa) * 2.6, 3.4 + i * 2.4, math.sin(sa) * 2.6))
					* CFrame.Angles(0, -sa, 0) * CFrame.Angles(math.rad(-20), 0, 0), SHEATH_D, FABRIC)
		end
	end
	-- stubby aerial rootlets at the foot of the clump
	ring(m, Vector3.new(0, soilTop(16, 8.4) - 1.2, 0), 8.4, 11, 2.4, { C(126, 108, 70), C(96, 82, 54) }, 3213, WOOD, 1.6, 1.0)
	-- midges over the leaf litter
	speck(m, Vector3.new(0, 14, 0), 20, 10, 14, 0.7, { C(52, 48, 40), C(84, 78, 58) }, 3214, FABRIC)
end

function Jungle.plants.LianaVine(m)
	local BARK, BARK_D = C(88, 72, 56), C(62, 50, 40)
	local VINE, VINE_D = C(72, 132, 62), C(48, 100, 50)
	local HEART, HEART_D, HEART_L = C(58, 138, 66), C(38, 104, 54), C(104, 176, 84)
	local HEART_RIB = C(132, 194, 104)
	local FLOWER, FLOWER_D, FLOWER_L = C(224, 132, 178), C(186, 88, 142), C(246, 190, 214)
	local ROOTLET = C(150, 128, 92)
	mound(m, 17, C(78, 66, 48), C(60, 50, 38), WOOD)
	ring(m, Vector3.new(0, soilTop(17, 14) - 0.8, 0), 14, 16, 4.0, { C(92, 78, 52), C(66, 108, 54), C(120, 100, 66) }, 3315, GRASS, 1.0, 0.4)

	-- the host tree, mostly bare: the liana is the subject
	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 0.7) * 3, 3 + t * 46, 0)
	end
	tube(m, spine, 10, 6.0, BARK, BARK_D, WOOD)
	-- furrows in the bark, laid on a slow spiral so no stroke runs dead vertical
	local nfr = many(12, 4)
	for i = 1, nfr do
		local t = (i - 1) / nfr
		local ang = t * 7.4
		local at = spine[1]:Lerp(spine[9], t)
		local rr = 4.6 - t * 1.6
		vein(m, at + Vector3.new(math.cos(ang) * rr, 0, math.sin(ang) * rr),
			at + Vector3.new(math.cos(ang + 0.5) * rr, 5.4, math.sin(ang + 0.5) * rr), 1.1, BARK_D, WOOD)
	end
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.5
		tube(m, { spine[9], spine[9] + Vector3.new(math.cos(a) * 12, 8, math.sin(a) * 12) }, 4.0, 2.0, BARK_D, BARK, WOOD)
	end
	foliage(m, Vector3.new(0, 58, 0), 17, 10, { HEART_D, HEART, C(30, 84, 46) }, 5, 20, 9.4, 4.4, 3310)

	-- the liana itself: three strands spiralling up and hanging back down in
	-- loops. Two read as a decoration, three read as a tangle.
	for s = 0, 2 do
		local phase = s * (math.pi * 2 / 3)
		local pts = {}
		for i = 0, 16 do
			local t = i / 16
			local a = phase + t * 5.4
			pts[i + 1] = Vector3.new(math.cos(a) * (8.4 - t * 1.4), 4 + t * 48, math.sin(a) * (8.4 - t * 1.4))
		end
		tube(m, pts, 3.4, 2.4, VINE, VINE_D, GRASS)
		-- heart leaves clasping the trunk all the way up
		local nhl = many(7, 4)
		for q = 1, nhl do
			local i = 3 + math.floor((q - 1) * (14 / nhl))
			local at = pts[i]
			local out = Vector3.new(at.X, 0, at.Z).Unit
			local cf = CFrame.lookAt(at + out * 5, at + out * 12 + Vector3.new(0, -2, 0))
			part(m, BALL, Vector3.new(11, 1.2, 12), cf, (i % 4 == 0) and HEART_L or HEART, GRASS)
			part(m, BALL, Vector3.new(8.4, 0.8, 9.4), cf * CFrame.new(0, -0.8, 0), HEART_D, GRASS)
			-- the notch that makes it a heart and not a disc
			part(m, BALL, Vector3.new(4.4, 1.6, 4.4), cf * CFrame.new(0, 0.3, 5.4), VINE_D, GRASS)
			tube(m, { at, at + out * 5 }, 1.2, 1.0, VINE_D, VINE, GRASS)
			-- midrib and two laterals: a heart leaf without veins is a green plate
			vein(m, (cf * CFrame.new(0, 0.55, 4.8)).Position, (cf * CFrame.new(0, 0.55, -5.4)).Position, 0.8, HEART_RIB, GRASS)
			local nlv = many(2, 1)
			for v = 1, nlv do
				local sd = (v % 2 == 0) and 1 or -1
				vein(m, (cf * CFrame.new(0, 0.55, 3.4)).Position,
					(cf * CFrame.new(sd * 4.4, 0.55, -3.4)).Position, 0.55, HEART_RIB, GRASS)
			end
		end
		-- a loop of vine swinging free off the crown
		local top = pts[17]
		local loop = { top }
		for i = 1, 7 do
			local t = i / 7
			loop[i + 1] = top + Vector3.new(math.cos(phase + 1.2) * (14 * math.sin(t * 3.14)), -34 * t, math.sin(phase + 1.2) * (14 * math.sin(t * 3.14)))
		end
		tube(m, loop, 2.4, 1.4, VINE_D, VINE, GRASS)
		local nll = many(6, 3)
		for q = 1, nll do
			local at = loop[3 + math.floor((q - 1) * (5 / nll))]
			part(m, BALL, Vector3.new(5.4, 1.0, 6.4),
				CFrame.lookAt(at, at + Vector3.new(1, -1, 0)), HEART_D, GRASS)
		end
		-- grasping tendrils off the strand: this is how a liana actually holds on
		local ntd = many(4, 2)
		for i = 1, ntd do
			local at = pts[2 + i * 3]
			local ta = phase + i * 1.7
			local coil = {}
			for q = 0, 4 do
				local t = q / 4
				coil[q + 1] = at + Vector3.new(math.cos(ta + t * 4.2) * (1.4 + t * 3.4), t * 4.4 - 1.4, math.sin(ta + t * 4.2) * (1.4 + t * 3.4))
			end
			tube(m, coil, 1.2, 0.5, VINE_D, VINE, GRASS)
		end
		-- an aerial root dropping free from the loop, thinning as it falls
		local anchor = loop[3]
		tube(m, { anchor, anchor + Vector3.new(1.4, -12, -0.8), anchor + Vector3.new(2.2, -22, 0.6) }, 1.4, 0.6, ROOTLET, C(120, 102, 74), WOOD)
	end

	-- flowers at three ages on one vine: tight bud, half open, fully out
	local nfl = many(7, 3)
	for k = 0, nfl - 1 do
		local a = k * 1.3
		local at = Vector3.new(math.cos(a) * 11, 15 + k * 5.4, math.sin(a) * 11)
		local outw = Vector3.new(math.cos(a), 0, math.sin(a))
		local face = CFrame.lookAt(at, at + outw)
		tube(m, { at - outw * 3.4, at }, 1.3, 0.9, VINE_D, VINE, GRASS)
		local stage = k % 3
		if stage == 0 then
			part(m, BALL, Vector3.new(3.6, 5.0, 3.6), CFrame.new(at), FLOWER_D, FABRIC)
			part(m, BALL, Vector3.new(2.6, 2.6, 2.6), CFrame.new(at + Vector3.new(0, 2.4, 0)), FLOWER, FABRIC)
			ring(m, at + Vector3.new(0, -1.8, 0), 2.0, 7, 1.8, { VINE_D, VINE }, 3320 + k, GRASS, 0.4, 0.9)
		else
			-- an outer whorl and, once open, a shorter inner one at a steeper tilt
			local rows = (stage == 1) and 1 or 2
			for row = 1, rows do
				local np = many(6, 4)
				for pi = 0, np - 1 do
					local pa = (pi / np) * math.pi * 2 + row * 0.52
					local ln = (row == 1) and 5.4 or 3.4
					local pcf = face * CFrame.Angles(0, 0, pa) * CFrame.new(0, 2.2 + row * 0.2, 0)
						* CFrame.Angles(math.rad(row == 1 and -8 or -26), 0, 0)
					part(m, BALL, Vector3.new(4.0 - row * 0.8, 0.9, ln), pcf,
						(row == 1) and ((pi % 2 == 0) and FLOWER or FLOWER_L) or FLOWER_D, FABRIC)
					if row == 1 then
						vein(m, (pcf * CFrame.new(0, 0.5, -ln * 0.42)).Position,
							(pcf * CFrame.new(0, 0.5, ln * 0.42)).Position, 0.4, FLOWER_D, FABRIC)
					end
				end
			end
			part(m, BALL, Vector3.new(2.6, 2.6, 2.6), CFrame.new(at), C(248, 226, 150), FABRIC)
			-- the anthers standing out of the throat
			ring(m, at + Vector3.new(0, 1.0, 0), 1.3, 7, 1.0, { C(252, 240, 176), C(226, 190, 96) }, 3330 + k, FABRIC, 0.8, 1.0)
		end
	end
	-- pollen drifting around the flowering side of the trunk
	speck(m, Vector3.new(6, 30, 4), 16, 15, 16, 0.7, { C(252, 234, 160), C(236, 200, 210) }, 3335, FABRIC)
	-- fallen petals under it, so the bloom has a history
	ring(m, Vector3.new(2, soilTop(17, 11) - 0.5, 2), 11, 9, 2.8, { FLOWER, FLOWER_L, FLOWER_D }, 3336, FABRIC, 0.3, 0.28)
end

function Jungle.plants.Orchid(m)
	local LOG, LOG_D, MOSS, MOSS_L = C(96, 76, 58), C(68, 52, 40), C(76, 128, 62), C(118, 172, 82)
	local LEAF2, LEAF2_D = C(56, 122, 66), C(38, 92, 54)
	local PET, PET_D, LIP, LIP_D = C(226, 168, 220), C(196, 128, 196), C(146, 62, 158), C(108, 40, 118)
	local THROAT, ROOT, ROOT_TIP = C(248, 226, 140), C(196, 200, 176), C(150, 186, 140)
	local SHELF, SHELF_D = C(216, 196, 158), C(160, 134, 96)
	mound(m, 16, C(74, 62, 46), C(58, 48, 36), WOOD)

	-- a fallen log, the way an epiphyte actually presents itself
	local log = { Vector3.new(-17, 8, -3), Vector3.new(-4, 9.4, 1), Vector3.new(10, 8.4, -2), Vector3.new(20, 6.4, 2) }
	tube(m, log, 15, 11, LOG, LOG_D, WOOD)
	part(m, BALL, Vector3.new(15, 15, 4), CFrame.lookAt(Vector3.new(-19, 8, -3.4), Vector3.new(-24, 8, -4)), C(58, 44, 34), WOOD)
	-- growth rings on the cut end: a stack of discs, each smaller and a hair
	-- further out. Coplanar discs would fight for the same pixels.
	local nrg = many(3, 2)
	for i = 1, nrg do
		part(m, CYL, Vector3.new(0.6, 12 - i * 3, 12 - i * 3), CFrame.new(-21.0 - i * 0.12, 8, -3.5),
			(i % 2 == 0) and C(84, 66, 50) or C(48, 36, 28), WOOD)
	end
	-- split bark down the flank
	local nbk = many(10, 4)
	for i = 1, nbk do
		local t = (i - 1) / nbk
		local at = log[1]:Lerp(log[4], t + 0.03)
		local ang = 1.2 + t * 3.4
		vein(m, at + Vector3.new(-3.4, math.sin(ang) * 6.0, math.cos(ang) * 6.0),
			at + Vector3.new(4.4, math.sin(ang + 0.4) * 6.0, math.cos(ang + 0.4) * 6.0), 1.2, LOG_D, WOOD)
	end
	local r = Random.new(3410)
	for _ = 1, many(26, 8) do
		local t = r:NextNumber(0, 1)
		local at = log[1]:Lerp(log[4], t) + Vector3.new(0, 6.4, 0) + Vector3.new(r:NextNumber(-2, 2), r:NextNumber(-1, 1), r:NextNumber(-4, 4))
		part(m, BALL, Vector3.new(r:NextNumber(4, 8), 2.4, r:NextNumber(4, 8)), CFrame.new(at),
			(r:NextNumber() > 0.7) and MOSS_L or MOSS, GRASS)
	end
	-- bracket fungus stepping up the shaded flank
	for _, br in ipairs({ { -12, 0.9 }, { 2, 1.15 }, { 14, 0.75 } }) do
		local bx, bs = br[1], br[2]
		local at = Vector3.new(bx, 11.4, -6.4)
		part(m, BALL, Vector3.new(11 * bs, 2.2 * bs, 8 * bs), CFrame.new(at) * CFrame.Angles(math.rad(-12), 0, 0), SHELF, FABRIC)
		part(m, BALL, Vector3.new(8.4 * bs, 1.4 * bs, 6.4 * bs), CFrame.new(at + Vector3.new(0, -1.4 * bs, -0.8)) * CFrame.Angles(math.rad(-12), 0, 0), SHELF_D, FABRIC)
		local ngl = many(5, 3)
		for g = 1, ngl do
			vein(m, at + Vector3.new(-4.4 * bs + g * (8.8 * bs / (ngl + 1)), -2.0 * bs, -0.4),
				at + Vector3.new(-4.4 * bs + g * (8.8 * bs / (ngl + 1)) + 0.4, -2.0 * bs, -4.4 * bs), 0.7, C(122, 100, 72), FABRIC)
		end
	end
	-- roots gripping the bark, green at the growing tip
	local nrt = many(10, 4)
	for k = 0, nrt - 1 do
		local t = 0.16 + k * (0.7 / nrt)
		local at = log[1]:Lerp(log[4], t) + Vector3.new(0, 2, 0)
		local to = at + Vector3.new(r:NextNumber(-6, 6), -6, r:NextNumber(4, 9))
		tube(m, { at, to }, 1.6, 1.0, ROOT, C(168, 172, 150), FABRIC)
		part(m, BALL, Vector3.new(1.8, 1.8, 2.6), CFrame.lookAt(to, to + Vector3.new(0, -2, 1)), ROOT_TIP, FABRIC)
	end

	-- four plants along the log: strap leaves, then a raceme of flowers
	for pi, t in ipairs({ 0.16, 0.42, 0.66, 0.88 }) do
		local base = log[1]:Lerp(log[4], t) + Vector3.new(0, 7.4, 0)
		part(m, BALL, Vector3.new(7.4, 6.4, 7.4), CFrame.new(base), LEAF2_D, GRASS)
		local nlf = many(5, 3)
		for l = 0, nlf - 1 do
			local la = pi * 1.7 + l * (6.3 / nlf)
			local pts = arc(base, la, 16, 7, 12, 4, (l % 2 == 0) and 0.4 or -0.4)
			tube(m, pts, 1.6, 0.8, LEAF2_D, LEAF2, GRASS)
			blade(m, pts, 7.4, 20, LEAF2, LEAF2_D, nil, GRASS)
			-- the pale midrib every strap leaf carries
			vein(m, pts[2] + Vector3.new(0, 0.8, 0), pts[5] + Vector3.new(0, 0.6, 0), 0.7, C(96, 156, 92), GRASS)
		end
		-- the raceme: an arching spike carrying flowers, buds still shut at the tip
		local spike = arc(base + Vector3.new(0, 2, 0), pi * 2.1, 26, 16, 10, 6, 0.5)
		tube(m, spike, 1.8, 1.0, LEAF2_D, LEAF2, GRASS)
		local nfw = many(5, 3)
		for fi = 2, 1 + nfw do
			local at = spike[fi]
			local face = CFrame.new(at) * CFrame.Angles(0, pi * 2.1 + fi, math.rad(-24))
			-- three sepals behind, two petals in front, one lip below
			for k = 0, 2 do
				local a = (k / 3) * math.pi * 2 + math.pi / 2
				local sep = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -4.0) * CFrame.Angles(math.rad(-8), 0, 0)
				part(m, BALL, Vector3.new(3.4, 0.9, 8.4), sep, PET_D, FABRIC)
				vein(m, (sep * CFrame.new(0, 0.5, -3.4)).Position, (sep * CFrame.new(0, 0.5, 3.4)).Position, 0.4, PET, FABRIC)
			end
			for s = -1, 1, 2 do
				local pet = face * CFrame.new(s * 3.4, 0.6, -3.0) * CFrame.Angles(math.rad(-10), 0, 0)
				part(m, BALL, Vector3.new(7.4, 1.0, 7.4), pet, PET, FABRIC)
				-- three veins fanning out of the base of each petal
				local nvn = many(3, 1)
				for v = 1, nvn do
					local off = (v - (nvn + 1) * 0.5) * 2.0
					vein(m, (pet * CFrame.new(-s * 2.6, 0.55, 0)).Position,
						(pet * CFrame.new(s * 3.0, 0.55, off)).Position, 0.4, PET_D, FABRIC)
				end
			end
			local lipCf = face * CFrame.new(0, -3.4, -3.4) * CFrame.Angles(math.rad(24), 0, 0)
			part(m, BALL, Vector3.new(6.4, 1.4, 7.4), lipCf, LIP, FABRIC)
			part(m, BALL, Vector3.new(4.0, 1.2, 4.4), face * CFrame.new(0, -4.4, -5.4) * CFrame.Angles(math.rad(34), 0, 0), LIP_D, FABRIC)
			-- the streaked throat markings that guide the pollinator in
			local nst = many(4, 2)
			for v = 1, nst do
				local off = (v - (nst + 1) * 0.5) * 1.5
				vein(m, (lipCf * CFrame.new(off * 0.4, 0.8, -3.0)).Position,
					(lipCf * CFrame.new(off, 0.8, 2.6)).Position, 0.45, LIP_D, FABRIC)
			end
			part(m, BALL, Vector3.new(2.6, 2.6, 3.4), face * CFrame.new(0, -0.8, -1.4), THROAT, FABRIC)
			-- the column, with two pollinia capped on its face
			part(m, BALL, Vector3.new(2.0, 2.0, 4.4), face * CFrame.new(0, -1.0, -3.0) * CFrame.Angles(math.rad(14), 0, 0), C(238, 214, 232), FABRIC)
			for s = -1, 1, 2 do
				part(m, BALL, Vector3.new(1.1, 1.1, 1.1), face * CFrame.new(s * 0.7, -1.4, -5.0), C(250, 214, 96), FABRIC)
			end
			tube(m, { at, face:PointToWorldSpace(Vector3.new(0, 0, -1.4)) }, 1.0, 0.8, LEAF2_D, LEAF2, GRASS)
		end
		-- unopened buds crowding the tip: the raceme opens from the bottom up
		local nbd = many(3, 2)
		for bi = 1, nbd do
			local at = spike[math.min(#spike, 2 + nfw + bi - 1)]
			part(m, BALL, Vector3.new(3.0, 3.0, 5.4), CFrame.new(at) * CFrame.Angles(math.rad(-30), pi * 2.1 + bi, 0),
				(bi == 1) and PET or PET_D, FABRIC)
			part(m, BALL, Vector3.new(2.0, 2.0, 2.6), CFrame.new(at + Vector3.new(0, -1.6, 0)), LEAF2, GRASS)
		end
	end
	-- fallen petals on the soil under the log, and gnats over the moss
	ring(m, Vector3.new(0, soilTop(16, 12) - 0.5, 1), 12, 12, 2.6, { PET, PET_D, C(210, 190, 150) }, 3418, FABRIC, 0.3, 0.3)
	speck(m, Vector3.new(0, 16, 0), 20, 9, 14, 0.65, { C(60, 52, 46), C(220, 210, 180) }, 3419, FABRIC)
end

function Jungle.plants.KapokTree(m)
	-- buttress roots are what make a kapok read as jungle at a glance, and a
	-- buttress is a triangle: tall where it meets the trunk, tapering to nothing
	-- where it meets the ground.
	local W, W_D, W_L = C(158, 150, 132), C(122, 114, 98), C(186, 178, 160)
	local BROM, BROM_D = C(96, 150, 96), C(58, 112, 78)
	local BLOOM, BLOOM_D = C(244, 232, 198), C(206, 186, 138)
	local POD, POD_D, FLOSS = C(126, 116, 88), C(96, 88, 66), C(240, 238, 228)
	mound(m, 19, C(74, 62, 46), C(58, 48, 36), WOOD)
	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 0.6) * 2, 3 + t * 40, 0)
	end
	tube(m, spine, 15, 8.4, W, W_D, WOOD)
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local REACH, TALL = 19, 22
		wedge(m, Vector3.new(4.4, TALL, REACH),
			CFrame.new(dir * (REACH * 0.5 + 3.4) + Vector3.new(0, TALL * 0.5, 0)) * CFrame.Angles(0, -a - math.pi / 2, 0),
			(k % 2 == 0) and W or W_D, WOOD)
		-- the swelling where fin meets trunk. Its foot is pinned level with the
		-- underside of the mound: hanging any lower, it becomes the lowest part
		-- of the model and seats the whole tree with the soil off the ground.
		local FOOT, CREST = -2.4, 26.4
		part(m, BALL, Vector3.new(9.4, CREST - FOOT, 9.4),
			CFrame.new(dir * 3.4 + Vector3.new(0, (CREST + FOOT) * 0.5, 0)), W, WOOD)
		-- a smooth fillet where fin meets soil, so no hard edge shows
		part(m, BALL, Vector3.new(7.4, 4.4, REACH), CFrame.new(dir * (REACH * 0.5 + 3.4) + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, -a, 0), W_D, WOOD)
		-- the ridge along the crest of the fin. The slope was measured against
		-- the wedge, not guessed: y=20 where it meets the trunk, y=1.6 at the tip.
		vein(m, dir * 4.6 + Vector3.new(0, TALL * 0.93, 0), dir * (REACH + 2.0) + Vector3.new(0, 1.9, 0), 1.6, W_L, WOOD)
		-- a surface root snaking over the soil BETWEEN two fins, which is where
		-- a root actually runs. Carried on past the fin tip it hangs in the air.
		local rd = Vector3.new(math.cos(a + math.pi / 6), 0, math.sin(a + math.pi / 6))
		tube(m, { rd * 5.4 + Vector3.new(0, 8.6, 0), rd * 11 + Vector3.new(0, 8.2, 0), rd * 16 + Vector3.new(0, 6.6, 0) },
			4.4, 1.8, W_D, W, WOOD)
	end
	-- Anything sitting on the bark has to follow the taper. The trunk is 15
	-- across at the foot and 8.4 at the fork, so a fixed radius leaves thorns
	-- standing off it in mid-air by the time they are halfway up.
	local function barkR(y)
		local t = math.clamp((y - 3) / 40, 0, 1)
		return (15 + (8.4 - 15) * t) * 0.5
	end
	-- the conical thorns a young kapok carries on its bark
	local r = Random.new(3510)
	for _ = 1, many(30, 10) do
		local a, y = r:NextNumber(0, math.pi * 2), r:NextNumber(8, 34)
		local d = barkR(y) * 0.86
		local at = Vector3.new(math.cos(a) * d, y, math.sin(a) * d)
		part(m, BALL, Vector3.new(2.2, 2.2, 4.4), CFrame.lookAt(at, at + Vector3.new(math.cos(a), 0.3, math.sin(a))), W_D, WOOD)
	end
	-- shallow furrows between the thorns, spiralling with the grain
	local nbf = many(14, 5)
	for i = 1, nbf do
		local t = (i - 1) / nbf
		local ang = t * 9.4
		local y0 = 6 + t * 30
		local rr = barkR(y0 + 3) * 0.96
		vein(m, Vector3.new(math.cos(ang) * rr, y0, math.sin(ang) * rr),
			Vector3.new(math.cos(ang + 0.34) * rr, y0 + 6, math.sin(ang + 0.34) * rr), 1.3, W_D, WOOD)
	end

	local fork = spine[9]
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.4
		local mid = fork + Vector3.new(math.cos(a) * 13, 7, math.sin(a) * 13)
		local tip = mid + Vector3.new(math.cos(a) * 12, 4, math.sin(a) * 12)
		tube(m, { fork, mid, tip }, 6.4, 2.6, W_D, W_L, WOOD)
		foliage(m, tip + Vector3.new(0, 3, 0), 13, 7, { LEAF, LEAF_D, LEAF_L }, 4, 16, 9.4, 4.6, 3520 + k)
		-- a sub-branch off the elbow, with its own smaller mass: one bare limb
		-- carrying one ball of leaves reads as a lollipop
		local sub = mid + Vector3.new(math.cos(a + 0.9) * 10, 8, math.sin(a + 0.9) * 10)
		tube(m, { mid, sub }, 3.4, 1.6, W_D, W_L, WOOD)
		foliage(m, sub + Vector3.new(0, 2.4, 0), 8, 5, { LEAF_D, LEAF, LEAF_L }, 3, 10, 7.4, 3.6, 3540 + k)
		-- a bromeliad wedged in the fork, the way epiphytes ride a kapok
		if k % 2 == 0 then
			local at = mid + Vector3.new(0, 3.4, 0)
			part(m, BALL, Vector3.new(5.4, 3.4, 5.4), CFrame.new(at), BROM_D, GRASS)
			local nbl = many(8, 4)
			for b = 1, nbl do
				local ba = (b / nbl) * math.pi * 2
				part(m, BALL, Vector3.new(2.2, 1.0, 9.4),
					CFrame.new(at + Vector3.new(math.cos(ba) * 3.4, 2.2, math.sin(ba) * 3.4))
						* CFrame.Angles(0, -ba + math.pi / 2, math.rad(28)), (b % 2 == 0) and BROM or BROM_D, GRASS)
			end
			part(m, BALL, Vector3.new(2.2, 2.2, 2.2), CFrame.new(at + Vector3.new(0, 3.4, 0)), C(216, 82, 66), FABRIC)
		end
		-- cream kapok flowers on the outer twigs
		if k % 2 == 1 then
			local at = tip + Vector3.new(math.cos(a) * 4.4, 1.4, math.sin(a) * 4.4)
			local npt = many(6, 4)
			for p = 0, npt - 1 do
				local pa = (p / npt) * math.pi * 2
				part(m, BALL, Vector3.new(3.0, 0.9, 5.4),
					CFrame.new(at + Vector3.new(math.cos(pa) * 2.4, 0, math.sin(pa) * 2.4)) * CFrame.Angles(0, -pa, math.rad(-18)),
					(p % 2 == 0) and BLOOM or BLOOM_D, FABRIC)
			end
			part(m, BALL, Vector3.new(2.2, 2.2, 2.2), CFrame.new(at + Vector3.new(0, 0.8, 0)), C(226, 176, 88), FABRIC)
		end
	end
	foliage(m, Vector3.new(0, 54, 0), 24, 9, { LEAF, LEAF_D, LEAF_L }, 7, 34, 10, 5.0, 3530)
	-- lianas hanging out of the crown: nothing in this biome stands alone
	local nhg = many(5, 2)
	for k = 1, nhg do
		local a = (k / nhg) * math.pi * 2 + 1.1
		local from = Vector3.new(math.cos(a) * 20, 49, math.sin(a) * 20)
		local pts = {}
		for i = 0, 4 do
			local t = i / 4
			pts[i + 1] = from + Vector3.new(math.sin(t * 3.4) * 3, -t * 30, math.cos(t * 2.6) * 3 - 3)
		end
		tube(m, pts, 1.8, 0.9, C(70, 120, 60), C(48, 92, 48), GRASS)
		local nlf = many(3, 1)
		for i = 1, nlf do
			local at = pts[1 + i]
			part(m, BALL, Vector3.new(5.4, 1.0, 6.4), CFrame.lookAt(at, at + Vector3.new(1, -1.4, 0.4)), LEAF_D, GRASS)
		end
	end
	-- seed pods dangling under the crown, full of the kapok floss
	local npd = many(6, 3)
	for k = 0, npd - 1 do
		local a = (k / npd) * math.pi * 2 + 0.9
		local from = Vector3.new(math.cos(a) * 18, 48, math.sin(a) * 18)
		local at = from + Vector3.new(0, -11, 0)
		tube(m, { from, at + Vector3.new(0, 4, 0) }, 1.4, 1.1, W_D, W_D, WOOD)
		part(m, BALL, Vector3.new(6.4, 12, 6.4), CFrame.new(at), POD, FABRIC)
		part(m, BALL, Vector3.new(4.4, 8.4, 4.4), CFrame.new(at + Vector3.new(0, -1.4, 0)), POD_D, FABRIC)
		-- the seam a ripe pod splits along
		vein(m, at + Vector3.new(3.2, 5.0, 0.6), at + Vector3.new(3.0, -5.0, -0.6), 0.8, POD_D, FABRIC)
		if k % 2 == 0 then
			part(m, BALL, Vector3.new(7.4, 6.4, 7.4), CFrame.new(at + Vector3.new(0, -7, 0)), FLOSS, FABRIC)
			speck(m, at + Vector3.new(0, -10, 0), 6, 5, 6, 1.2, { FLOSS, C(220, 216, 204) }, 3550 + k, FABRIC)
		end
	end
	-- floss and fallen pods drifted against the buttresses
	ring(m, Vector3.new(0, soilTop(19, 14.5) - 0.8, 0), 14.5, 14, 3.4, { FLOSS, POD_D, C(104, 88, 62) }, 3560, FABRIC, 0.8, 0.42)
	ring(m, Vector3.new(0, soilTop(19, 18) - 0.6, 0), 18, 10, 4.4, { C(92, 78, 52), LEAF_D, C(120, 100, 66) }, 3561, GRASS, 0.4, 0.3)
end

function Jungle.plants.PitcherPlant(m)
	-- the silhouette is a jug: fat belly, pinched waist, narrow neck, a flared
	-- mouth ring and a lid held over it. A straight barrel reads as a drum.
	local JUG, JUG_D, LIP, VEIN = C(150, 86, 74), C(104, 54, 50), C(212, 148, 122), C(190, 66, 58)
	local SPOT, NECTAR, YOUNG = C(120, 34, 40), C(226, 238, 224), C(112, 158, 82)
	mound(m, 17, C(72, 60, 46), C(56, 46, 36), WOOD)
	part(m, BALL, Vector3.new(28, 9, 28), CFrame.new(0, 5, 0), LEAF_D, GRASS)
	-- the flat rosette the traps actually hang off, leaves veined and splayed
	local nro = many(7, 4)
	for k = 1, nro do
		local a = (k / nro) * math.pi * 2 + 0.4
		-- the tips stay inside the mound: a leaf reaching past it cantilevers
		-- out over nothing once the plant is seated on a plot
		local at = Vector3.new(math.cos(a) * 10, 6.4, math.sin(a) * 10)
		local cf = CFrame.lookAt(at, at + Vector3.new(math.cos(a), -0.22, math.sin(a)))
		part(m, BALL, Vector3.new(8.4, 1.2, 15), cf, (k % 2 == 0) and LEAF or LEAF_L, GRASS)
		part(m, BALL, Vector3.new(6.0, 0.8, 11.4), cf * CFrame.new(0, -0.8, 0), LEAF_D, GRASS)
		vein(m, (cf * CFrame.new(0, 0.75, -6.4)).Position, (cf * CFrame.new(0, 0.75, 6.4)).Position, 0.7, LEAF_L, GRASS)
	end

	local jugs = { { -10, 7, 22, 0.6, 1.05 }, { 11, -5, 27, 2.4, 1.2 }, { 4, 12, 18, 4.2, 0.86 }, { -6, -11, 15, 5.4, 0.74 }, { 13, 9, 12, 1.5, 0.62 } }
	for i, j in ipairs(jugs) do
		local x, z, h, a, s = j[1], j[2], j[3], j[4], j[5]
		local outward = Vector3.new(math.cos(a), 0, math.sin(a))
		local leafEnd = outward * 13
		local pts = arc(Vector3.new(0, 5.4, 0), a, 13, 2.4, 1.4, 3, 0)
		blade(m, pts, 8.4, 12, LEAF, LEAF_D, nil, GRASS)
		local prev = Vector3.new(leafEnd.X, 6, leafEnd.Z)
		local tendril = { prev }
		for st = 1, 4 do
			local tt = st / 4
			tendril[st + 1] = Vector3.new(x * tt + leafEnd.X * (1 - tt), 6 + (h + 8) * math.sin(tt * 1.5), z * tt + leafEnd.Z * (1 - tt))
		end
		tube(m, tendril, 1.8, 1.2, LEAF_D, LEAF, GRASS)

		local top = h
		-- belly, waist, shoulder, neck: stacked ellipsoids of falling width
		part(m, BALL, Vector3.new(12 * s, 12 * s, 12 * s), CFrame.new(x, top - 13 * s, z), JUG_D, FABRIC)
		part(m, BALL, Vector3.new(10 * s, 8 * s, 10 * s), CFrame.new(x, top - 7 * s, z), JUG, FABRIC)
		part(m, BALL, Vector3.new(8.8 * s, 6 * s, 8.8 * s), CFrame.new(x, top - 2.6 * s, z), JUG, FABRIC)
		part(m, CYL, Vector3.new(3.4 * s, 8.0 * s, 8.0 * s), CFrame.new(x, top, z) * CFrame.Angles(0, 0, math.rad(90)), JUG, FABRIC)
		-- the mottling every nepenthes carries
		local rr = Random.new(3610 + i)
		for _ = 1, many(17, 6) do
			local sa, sy = rr:NextNumber(0, math.pi * 2), rr:NextNumber(-15 * s, 0)
			local d = 5.6 * s
			part(m, BALL, Vector3.new(2.6 * s, 2.0 * s, 2.6 * s),
				CFrame.new(x + math.cos(sa) * d, top + sy, z + math.sin(sa) * d), SPOT, FABRIC)
		end
		-- two ribbed wings down the front, each cross-barred like the real thing
		for _, side in ipairs({ -1, 1 }) do
			local wa = a + side * 0.34
			part(m, BALL, Vector3.new(1.8 * s, 16 * s, 3.6 * s),
				CFrame.new(x + math.cos(wa) * 5.4 * s, top - 7 * s, z + math.sin(wa) * 5.4 * s), VEIN, FABRIC)
			local nwr = many(6, 3)
			for w = 1, nwr do
				local wy = top - (1.4 + w * (13 / nwr)) * s
				local from = Vector3.new(x + math.cos(wa) * 6.4 * s, wy, z + math.sin(wa) * 6.4 * s)
				vein(m, from, from + Vector3.new(math.cos(wa) * 2.4 * s, -1.4 * s, math.sin(wa) * 2.4 * s), 1.0 * s, LIP, FABRIC)
			end
		end
		-- the peristome: a ribbed collar, then a dark throat sunk into it
		part(m, CYL, Vector3.new(2.2 * s, 12 * s, 12 * s), CFrame.new(x, top + 2.4 * s, z) * CFrame.Angles(0, 0, math.rad(90)), LIP, FABRIC)
		local nrb = many(20, 8)
		for k = 0, nrb - 1 do
			local ra = (k / nrb) * math.pi * 2
			part(m, BALL, Vector3.new(1.4 * s, 1.8 * s, 3.4 * s),
				CFrame.new(x + math.cos(ra) * 5.2 * s, top + 3.0 * s, z + math.sin(ra) * 5.2 * s) * CFrame.Angles(0, -ra, 0),
				(k % 2 == 0) and VEIN or LIP, FABRIC)
		end
		part(m, CYL, Vector3.new(1.6 * s, 7.4 * s, 7.4 * s), CFrame.new(x, top + 3.2 * s, z) * CFrame.Angles(0, 0, math.rad(90)), C(52, 22, 24), FABRIC)
		-- nectar beading on the collar: this is the bait, and it should glint
		local nnc = many(8, 3)
		for k = 1, nnc do
			local na = (k / nnc) * math.pi * 2 + 0.3
			local drop = part(m, BALL, Vector3.new(1.3 * s, 1.3 * s, 1.3 * s),
				CFrame.new(x + math.cos(na) * 5.6 * s, top + 4.0 * s, z + math.sin(na) * 5.6 * s), NECTAR, GLASS)
			drop.Transparency = 0.35
		end
		-- the lid, hinged at the back and held out over the mouth
		local back = Vector3.new(x - math.cos(a) * 5.6 * s, top + 3.6 * s, z - math.sin(a) * 5.6 * s)
		tube(m, { back, back + Vector3.new(0, 3.4 * s, 0) }, 1.6 * s, 1.2 * s, JUG_D, JUG_D, FABRIC)
		local lidCf = CFrame.new(x - math.cos(a) * 1.4 * s, top + 7.0 * s, z - math.sin(a) * 1.4 * s) * CFrame.Angles(0, -a, math.rad(-26))
		part(m, BALL, Vector3.new(13 * s, 2.0 * s, 11 * s), lidCf, JUG, FABRIC)
		part(m, BALL, Vector3.new(9.4 * s, 1.2 * s, 8.0 * s), lidCf * CFrame.new(0, -0.8 * s, 0), VEIN, FABRIC)
		-- veins fan from the hinge, but the lid is an ellipsoid: carried out to
		-- its full half-width they leave the surface and hang past the rim
		local nlv = many(7, 3)
		for k = 1, nlv do
			local u = (k - (nlv + 1) * 0.5) / nlv * 2
			vein(m, (lidCf * CFrame.new(u * 1.2 * s, 0.85 * s, 4.0 * s)).Position,
				(lidCf * CFrame.new(u * 4.4 * s, 0.85 * s, -3.6 * s)).Position, 0.7 * s, JUG_D, FABRIC)
		end
	end
	-- two juvenile pitchers, still green and still shut: the same plant, younger
	for _, y in ipairs({ { 15, 4, 1.1 }, { -13, -6, 2.9 } }) do
		local yx, yz, ya = y[1], y[2], y[3]
		tube(m, { Vector3.new(yx * 0.4, 6, yz * 0.4), Vector3.new(yx * 0.8, 8.4, yz * 0.8), Vector3.new(yx, 9, yz) }, 1.4, 1.0, LEAF_D, LEAF, GRASS)
		part(m, BALL, Vector3.new(5.4, 6.4, 5.4), CFrame.new(yx, 11, yz), YOUNG, FABRIC)
		part(m, BALL, Vector3.new(4.0, 3.4, 4.0), CFrame.new(yx, 14.4, yz), YOUNG, FABRIC)
		part(m, CYL, Vector3.new(1.0, 4.4, 4.4), CFrame.new(yx, 16.0, yz) * CFrame.Angles(0, 0, math.rad(90)), C(150, 186, 96), FABRIC)
		part(m, BALL, Vector3.new(5.4, 1.4, 4.4), CFrame.new(yx - math.cos(ya) * 0.6, 17.0, yz - math.sin(ya) * 0.6) * CFrame.Angles(0, -ya, math.rad(-8)), YOUNG, FABRIC)
		local nsp = many(6, 2)
		for k = 1, nsp do
			local sa = (k / nsp) * math.pi * 2
			part(m, BALL, Vector3.new(1.8, 1.4, 1.8), CFrame.new(yx + math.cos(sa) * 2.4, 11 - k * 0.6, yz + math.sin(sa) * 2.4), C(84, 118, 60), FABRIC)
		end
	end
	-- litter round the rosette, and the flies the traps are advertising to
	ring(m, Vector3.new(0, soilTop(17, 14.5) - 0.7, 0), 14.5, 14, 3.4, { C(92, 78, 52), C(66, 104, 52), C(126, 106, 70) }, 3620, GRASS, 0.6, 0.36)
	speck(m, Vector3.new(0, 20, 0), 19, 11, 16, 0.75, { C(38, 36, 40), C(70, 66, 58) }, 3621, FABRIC)
end

function Jungle.plants.VenusFlytrap(m)
	local TRAP, TRAP_D, TRAP_IN = C(72, 138, 60), C(48, 106, 48), C(196, 46, 52)
	local IN_D, TOOTH, STEMC = C(148, 22, 36), C(226, 206, 92), C(96, 158, 70)
	local GLAND, FLY = C(226, 66, 74), C(36, 34, 38)
	mound(m, 17, C(72, 66, 50), C(56, 50, 38), WOOD)
	part(m, BALL, Vector3.new(26, 9, 26), CFrame.new(0, 5, 0), C(96, 118, 70), GRASS)
	ring(m, Vector3.new(0, soilTop(17, 14.5) - 0.8, 0), 14.5, 15, 3.6, { C(96, 128, 66), C(74, 96, 54), C(120, 100, 66) }, 3720, GRASS, 0.8, 0.42)

	local traps = { { 0, 0, 22, 0.0, 1.35 }, { -12, 8, 17, 2.2, 1.05 }, { 10, -10, 18, 4.0, 1.1 }, { 7, 12, 13, 5.3, 0.85 }, { -13, -5, 11, 3.2, 0.7 } }
	for i, tr in ipairs(traps) do
		local x, z, h, a, s = tr[1], tr[2], tr[3], tr[4], tr[5]
		-- the winged petiole a flytrap actually grows the trap on
		local pts = arc(Vector3.new(x * 0.3, 5, z * 0.3), a, 12, h * 0.55, 2, 3, 0)
		tube(m, pts, 3.0, 2.0, STEMC, TRAP_D, GRASS)
		blade(m, pts, 7.4, 26, TRAP, TRAP_D, nil, GRASS)
		vein(m, pts[2] + Vector3.new(0, 1.2, 0), pts[4] + Vector3.new(0, 1.0, 0), 0.8, C(140, 190, 90), GRASS)
		-- the last trap in the row is shut on something, so the plant reads as alive
		local shut = (i == #traps)
		local hinge = CFrame.new(x, h, z) * CFrame.Angles(math.rad(-24), a, 0)
		for _, side in ipairs({ -1, 1 }) do
			local lobe = hinge * CFrame.Angles(0, 0, math.rad(side * (shut and 8 or 36)))
			-- the lobe: a smooth shell, red inside, with a ribbed outer face
			part(m, BALL, Vector3.new(10 * s, 2.6 * s, 13 * s), lobe * CFrame.new(side * 4.8 * s, 0, 1.6 * s), TRAP, GRASS)
			part(m, BALL, Vector3.new(7.4 * s, 1.6 * s, 10 * s), lobe * CFrame.new(side * 4.6 * s, side * 1.2 * s, 1.6 * s), TRAP_IN, FABRIC)
			part(m, BALL, Vector3.new(4.4 * s, 1.2 * s, 6.4 * s), lobe * CFrame.new(side * 4.4 * s, side * 1.6 * s, 1.6 * s), IN_D, FABRIC)
			local nrb = many(7, 3)
			for v = 1, nrb do
				local u = v - (nrb + 1) * 0.5
				part(m, BALL, Vector3.new(1.2 * s, 1.4 * s, 11 * s),
					lobe * CFrame.new(side * (2.6 + math.abs(u) * 1.6) * s, -side * 0.9 * s, 1.6 * s), TRAP_D, GRASS)
			end
			-- the digestive glands stippling the inner face, dense and irregular
			local ng = many(9, 3)
			local gr = Random.new(3730 + i * 7 + (side + 1))
			for _ = 1, ng do
				local u, v = gr:NextNumber(-2.6, 2.6), gr:NextNumber(-4.4, 4.4)
				local d = gr:NextNumber(0.7, 1.3) * s
				part(m, BALL, Vector3.new(d, d * 0.6, d),
					lobe * CFrame.new(side * (4.4 + u * 0.6) * s, side * 1.9 * s, (1.6 + v) * s), GLAND, FABRIC)
			end
			-- veins running out to the rim from the midline
			local nv = many(4, 2)
			for v = 1, nv do
				local u = (v - (nv + 1) * 0.5) / nv * 8.4
				vein(m, (lobe * CFrame.new(side * 1.6 * s, side * 1.3 * s, 1.6 * s)).Position,
					(lobe * CFrame.new(side * 8.4 * s, side * 1.3 * s, (1.6 + u) * s)).Position, 0.6 * s, IN_D, FABRIC)
			end
			-- the cilia: long tapered spines that interlock over the gap
			local nc = many(11, 5)
			for k = 1, nc do
				local t = (k - (nc + 1) * 0.5) / ((nc - 1) * 0.5)
				local at = lobe * CFrame.new(side * 9.4 * s, side * 1.4 * s, (1.6 + t * 5.4) * s)
				local outv = (lobe * CFrame.new(side * 15 * s, side * 4.4 * s, (1.6 + t * 6.4) * s)).Position
				part(m, BALL, Vector3.new(1.4 * s, 1.4 * s, 7.4 * s), CFrame.lookAt(at.Position, outv), TOOTH, FABRIC)
			end
			-- the trigger hairs, three to a lobe
			local nth = many(3, 1)
			for k = 1, nth do
				part(m, BALL, Vector3.new(0.8 * s, 2.6 * s, 0.8 * s),
					lobe * CFrame.new(side * 4.4 * s, side * 2.6 * s, (1.6 + (k - (nth + 1) * 0.5) * 3.0) * s), IN_D, FABRIC)
			end
		end
		if shut then
			-- a leg still sticking out of the seam, which is the whole story
			local leg = hinge * CFrame.new(0, 2.4 * s, 7.4 * s)
			part(m, BALL, Vector3.new(0.7, 0.7, 4.4), leg * CFrame.Angles(math.rad(-40), 0.4, 0), FLY, FABRIC)
			part(m, BALL, Vector3.new(0.6, 0.6, 3.4), leg * CFrame.new(0.8, -0.4, 0.6) * CFrame.Angles(math.rad(-24), -0.6, 0), FLY, FABRIC)
		end
	end
	-- the flower stalk, held far above the traps so it does not catch its own pollinators
	local top = Vector3.new(3, 44, -2)
	tube(m, { Vector3.new(2, 6, -1), Vector3.new(2.6, 24, -1.4), top }, 2.6, 1.6, STEMC, TRAP_D, GRASS)
	local nfw = many(6, 3)
	for k = 0, nfw - 1 do
		local a = (k / nfw) * math.pi * 2
		local at = top + Vector3.new(math.cos(a) * 5.4, 1.4, math.sin(a) * 5.4)
		tube(m, { top, at }, 1.2, 0.8, STEMC, TRAP_D, GRASS)
		local npt = many(5, 4)
		for pi = 0, npt - 1 do
			local pa = (pi / npt) * math.pi * 2
			local pcf = CFrame.new(at + Vector3.new(math.cos(pa) * 2.4, 0, math.sin(pa) * 2.4)) * CFrame.Angles(0, -pa, math.rad(-14))
			part(m, BALL, Vector3.new(4.4, 0.9, 5.4), pcf, C(248, 248, 244), FABRIC)
			-- the green midline every white petal here carries
			vein(m, (pcf * CFrame.new(0, 0.5, -2.2)).Position, (pcf * CFrame.new(0, 0.5, 2.2)).Position, 0.4, C(184, 214, 176), FABRIC)
		end
		part(m, BALL, Vector3.new(2.6, 2.0, 2.6), CFrame.new(at), C(226, 226, 200), FABRIC)
		ring(m, at + Vector3.new(0, -1.2, 0), 2.2, 7, 1.3, { C(120, 170, 90), C(88, 140, 72) }, 3740 + k, GRASS, 0.3, 0.8)
	end
	-- buds still shut at the crown of the stalk
	local nbd = many(4, 2)
	for k = 1, nbd do
		local a = (k / nbd) * math.pi * 2 + 0.6
		local at = top + Vector3.new(math.cos(a) * 2.4, 4.4, math.sin(a) * 2.4)
		part(m, BALL, Vector3.new(2.4, 3.6, 2.4), CFrame.new(at), C(214, 224, 196), FABRIC)
		part(m, BALL, Vector3.new(1.8, 1.6, 1.8), CFrame.new(at + Vector3.new(0, -1.8, 0)), STEMC, GRASS)
	end
	-- flies working the rosette, which is exactly what the red is advertising for
	speck(m, Vector3.new(0, 22, 0), 18, 12, 15, 0.75, { FLY, C(74, 70, 60) }, 3745, FABRIC)
end

function Jungle.plants.Rafflesia(m)
	-- rarest of the jungle: a metre-wide bloom with no stem and no leaves,
	-- the only jungle plant that glows. Every ornament here has to carry the
	-- carrion story — warts, blotches, torn host bark, and flies.
	local PETAL, PETAL_D, PETAL_L = C(178, 54, 42), C(126, 28, 24), C(212, 88, 66)
	local WART, PIT, RIM = C(246, 226, 202), C(78, 16, 16), C(148, 36, 30)
	local BLOTCH, BRACT, BRACT_D = C(96, 20, 20), C(92, 32, 28), C(56, 18, 16)
	local ROOT, ROOT_D, FLY = C(96, 76, 58), C(70, 54, 42), C(30, 28, 32)
	mound(m, 19, C(78, 62, 46), C(60, 48, 36), WOOD)

	-- the host root it parasitises, split open where the bud broke out
	local host = { Vector3.new(-16, 4.4, 6), Vector3.new(-6, 5.4, 3), Vector3.new(11, 4.4, 6), Vector3.new(17, 4.0, 8) }
	tube(m, host, 7.4, 5.4, ROOT, ROOT_D, WOOD)
	local nhf = many(11, 4)
	for i = 1, nhf do
		local t = (i - 1) / nhf
		local ang = 0.8 + t * 6.4
		local at = host[1]:Lerp(host[4], t)
		vein(m, at + Vector3.new(-2.6, math.sin(ang) * 3.2, math.cos(ang) * 3.2),
			at + Vector3.new(3.4, math.sin(ang + 0.5) * 3.2, math.cos(ang + 0.5) * 3.2), 1.0, ROOT_D, WOOD)
	end
	-- two side roots riding the surface of the mound: laid any lower they are
	-- inside the soil lens, carried any further out they are in open air
	tube(m, { Vector3.new(-6, 9.6, 3), Vector3.new(-9, 8.6, -6), Vector3.new(-13, 6.6, -12) }, 4.4, 1.8, ROOT_D, ROOT, WOOD)
	tube(m, { Vector3.new(11, 8.4, 6), Vector3.new(13, 7.2, 10), Vector3.new(14.5, 5.8, 12) }, 4.0, 1.6, ROOT_D, ROOT, WOOD)
	-- the torn bark round the eruption point
	ring(m, Vector3.new(0, soilTop(19, 12) - 1.0, 0), 12, 11, 4.0, { ROOT_D, C(84, 62, 44), BRACT_D }, 3810, WOOD, 1.2, 0.5)

	-- three ages side by side. A single open bloom is a prop; a bud, a bloom
	-- and last season's collapse is a plant with a life.
	local function bud(at, s, open)
		part(m, BALL, Vector3.new(13 * s, 11 * s, 13 * s), CFrame.new(at + Vector3.new(0, 4.4 * s, 0)), PETAL_D, FABRIC)
		part(m, BALL, Vector3.new(9.4 * s, 7.4 * s, 9.4 * s), CFrame.new(at + Vector3.new(0, 9.4 * s, 0)), C(104, 24, 22), FABRIC)
		local nb = many(7, 4)
		for k = 1, nb do
			local a = (k / nb) * math.pi * 2 + s
			-- the bract's LENGTH has to run outward. Yawed by -a it runs along the
			-- tangent instead, and seven of them make a brim, not a bud.
			local tilt = open and math.rad(16) or math.rad(-54)
			local ln = (open and 13 or 10) * s
			local bcf = CFrame.new(at + Vector3.new(math.cos(a) * 5.4 * s, 8.4 * s, math.sin(a) * 5.4 * s))
				* CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(tilt, 0, 0)
			part(m, BALL, Vector3.new(9.4 * s, 3.0 * s, ln), bcf, (k % 2 == 0) and BRACT or BRACT_D, FABRIC)
			vein(m, (bcf * CFrame.new(0, 1.4 * s, ln * 0.36)).Position,
				(bcf * CFrame.new(0, 1.4 * s, -ln * 0.36)).Position, 0.9 * s, BRACT_D, FABRIC)
		end
		if open then
			part(m, BALL, Vector3.new(7.4 * s, 3.4 * s, 7.4 * s), CFrame.new(at + Vector3.new(0, 11 * s, 0)), RIM, FABRIC)
			ring(m, at + Vector3.new(0, 12.4 * s, 0), 3.0 * s, 8, 1.8 * s, { WART, PETAL_L }, 3812, FABRIC, 0.6, 0.9)
		end
	end
	-- Each satellite needs soil of its own. Out past the rim of the mound the
	-- ground stops, and a bud standing there hangs seven studs over the plot.
	local function hummock(x, z, w, h)
		part(m, BALL, Vector3.new(w, h, w * 0.9), CFrame.new(x, -2.4 + h * 0.5, z), C(78, 62, 46), WOOD)
		part(m, BALL, Vector3.new(w * 0.66, h * 0.8, w * 0.6),
			CFrame.new(x + w * 0.1, -2.4 + h * 0.56, z - w * 0.08), C(60, 48, 36), WOOD)
	end
	hummock(23, -16, 21, 10.0)
	bud(Vector3.new(23, 5.4, -16), 1.0, false)
	hummock(-22, -13, 17, 8.6)
	bud(Vector3.new(-22, 4.6, -13), 0.62, true)
	-- and last season's bloom, collapsed and blackening on its own hummock
	hummock(-19, 19, 20, 9.2)
	part(m, BALL, Vector3.new(19, 2.6, 19), CFrame.new(-19, 6.6, 19) * CFrame.Angles(0, 0.6, 0), BRACT_D, FABRIC)
	local nsp = many(6, 3)
	for k = 1, nsp do
		local a = (k / nsp) * math.pi * 2
		part(m, BALL, Vector3.new(11, 1.6, 8.4),
			CFrame.new(-19 + math.cos(a) * 6.4, 7.0, 19 + math.sin(a) * 6.4) * CFrame.Angles(0, -a, math.rad(8)), C(64, 24, 22), FABRIC)
	end

	local face = CFrame.new(0, 11, 0) * CFrame.Angles(math.rad(-10), 0, 0)
	-- a leathery collar of bracts under the bloom, where it meets the root
	ring(m, Vector3.new(0, 8.4, 0), 15, 10, 6.4, { BRACT, BRACT_D, PETAL_D }, 3815, FABRIC, 1.0, 0.4)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		local lobe = face * CFrame.Angles(0, -a, 0)
		-- one thick fleshy petal, thinning toward its rim. Everything laid on it
		-- works in the PETAL's own frame: the lobe is pitched over, so a wart or
		-- a rib placed in the lobe frame stands clear of the surface at the rim.
		local skin = lobe * CFrame.new(0, 0, -13) * CFrame.Angles(math.rad(-13), 0, 0)
		part(m, BALL, Vector3.new(22, 5.4, 26), skin, PETAL, FABRIC)
		part(m, BALL, Vector3.new(17, 3.4, 19), lobe * CFrame.new(0, 1.2, -16) * CFrame.Angles(math.rad(-13), 0, 0), PETAL_L, FABRIC)
		part(m, BALL, Vector3.new(19, 2.6, 15), lobe * CFrame.new(0, -1.4, -21) * CFrame.Angles(math.rad(-19), 0, 0), PETAL_D, FABRIC)
		-- The ribs running the length of the lobe. The petal is an ellipsoid, so
		-- a rib laid at one constant height is buried at the crown and floating
		-- at the rim; each one follows the dome, in two spans so the chord of a
		-- straight bar never sinks out of sight in the middle.
		local function domeY(u, z)
			return 2.7 * math.sqrt(math.max(0.05, 1 - (u / 11) ^ 2 - (z / 13.4) ^ 2))
		end
		local nrv = many(5, 2)
		for v = 1, nrv do
			local u = (v - (nrv + 1) * 0.5) * 3.6
			for _, span in ipairs({ { 9.4, 0.35, 0.6, 0.68 }, { 0.6, 0.68, -9.4, 1.0 } }) do
				local z0, k0, z1, k1 = span[1], span[2], span[3], span[4]
				vein(m, (skin * CFrame.new(u * k0, domeY(u * k0, z0) - 0.1, z0)).Position,
					(skin * CFrame.new(u * k1, domeY(u * k1, z1) - 0.1, z1)).Position, 0.9, PETAL_D, FABRIC)
			end
		end
		local nbl = many(4, 2)
		for v = 1, nbl do
			local u = (v - (nbl + 1) * 0.5) * 5.4
			part(m, BALL, Vector3.new(5.4, 1.4, 7.4), skin * CFrame.new(u, 2.3, -4 + math.abs(u) * 0.4), BLOTCH, FABRIC)
		end
		-- the pale warts that cover a rafflesia lobe, scattered then ringed
		local r = Random.new(3820 + k)
		for _ = 1, many(18, 6) do
			local u, v = r:NextNumber(-8, 8), r:NextNumber(-11, 6)
			part(m, BALL, Vector3.new(r:NextNumber(2.6, 4.4), 1.6, r:NextNumber(2.6, 4.4)),
				skin * CFrame.new(u, 2.3, v), WART, FABRIC)
		end
		local nrw = many(9, 4)
		for v = 1, nrw do
			local u = (v - (nrw + 1) * 0.5) / nrw * 17
			local d = r:NextNumber(1.6, 2.8)
			part(m, BALL, Vector3.new(d, 1.1, d), skin * CFrame.new(u, 2.1, -9 + math.abs(u) * 0.22), WART, FABRIC)
		end
	end
	-- the diaphragm, then the deep central pit
	part(m, BALL, Vector3.new(24, 7.4, 24), face * CFrame.new(0, 1.4, 0), RIM, FABRIC)
	part(m, BALL, Vector3.new(17, 5.4, 17), face * CFrame.new(0, 3.4, 0), PETAL_D, FABRIC)
	local nrd = many(16, 6)
	for k = 0, nrd - 1 do
		local a = (k / nrd) * math.pi * 2
		part(m, BALL, Vector3.new(3.4, 3.4, 4.4), face * CFrame.new(math.cos(a) * 8.4, 4.4, math.sin(a) * 8.4), WART, FABRIC)
	end
	local nrd2 = many(11, 4)
	for k = 0, nrd2 - 1 do
		local a = (k / nrd2) * math.pi * 2 + 0.28
		part(m, BALL, Vector3.new(2.0, 2.0, 2.6), face * CFrame.new(math.cos(a) * 11.4, 3.6, math.sin(a) * 11.4), C(232, 200, 170), FABRIC)
	end
	part(m, CYL, Vector3.new(9, 15, 15), face * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.rad(90)), PIT, FABRIC)
	local core = part(m, BALL, Vector3.new(11, 6.4, 11), face * CFrame.new(0, 1.6, 0), C(255, 132, 96), NEON)
	core.Transparency = 0.42
	glow(core, C(255, 140, 100), 26, 1.5)
	-- the ramenta: two ranks of processes standing in the well, tall then short
	local nrm = many(13, 6)
	for k = 0, nrm - 1 do
		local a = (k / nrm) * math.pi * 2
		part(m, BALL, Vector3.new(2.4, 6.4, 2.4),
			face * CFrame.new(math.cos(a) * 5.0, 4.4, math.sin(a) * 5.0) * CFrame.Angles(math.cos(a) * 0.2, -a, math.sin(a) * 0.2), PETAL_D, FABRIC)
	end
	local nrm2 = many(10, 4)
	for k = 0, nrm2 - 1 do
		local a = (k / nrm2) * math.pi * 2 + 0.3
		part(m, BALL, Vector3.new(1.8, 3.4, 1.8),
			face * CFrame.new(math.cos(a) * 2.6, 3.6, math.sin(a) * 2.6) * CFrame.Angles(math.cos(a) * 0.3, -a, math.sin(a) * 0.3), C(148, 40, 34), FABRIC)
	end
	-- flies: the whole flower is an advertisement aimed at them, and without
	-- them a carrion bloom is just a big red plate
	speck(m, Vector3.new(0, 18, 0), 22, 10, 22, 0.62, { FLY, C(52, 46, 44), C(70, 60, 54) }, 3830, FABRIC)
	-- litter and shed bracts drifted round the whole thing
	ring(m, Vector3.new(0, soilTop(19, 17) - 0.7, 0), 17, 16, 4.4, { C(92, 76, 50), BRACT_D, C(120, 98, 62) }, 3831, GRASS, 0.6, 0.32)
end

return Jungle
