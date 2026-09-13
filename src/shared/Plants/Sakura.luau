--!nonstrict
-- Biome 5: sakura. The elegant biome — swept trunks, layered blossom, petals
-- on the ground, and the first use of gold trim. Restraint is the point: this
-- one should look expensive rather than loud.

local Common = require(script.Parent.Common)
local part, trunk, limb = Common.part, Common.trunk, Common.limb
local glow, petals, stem = Common.glow, Common.petals, Common.stem
local C = Common.C
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local tuft = Common.tuft
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC, GLASS, NEON, SLATE, METAL = Common.GRASS, Common.WOOD, Common.FABRIC, Common.GLASS, Common.NEON, Common.SLATE, Common.METAL

local Sakura = { seeds = {}, plants = {} }
Sakura.name = "Sakura"

Sakura.order = {
	{ slot = 1, seed = "PlumSeed",     plant = "PlumBlossom" },
	{ slot = 2, seed = "SakuraSeed",   plant = "SakuraTree" },
	{ slot = 3, seed = "MapleSeed",    plant = "MapleTree" },
	{ slot = 4, seed = "WisteriaSeed", plant = "Wisteria" },
	{ slot = 5, seed = "PeonySeed",    plant = "Peony" },
	{ slot = 6, seed = "LotusSeed",    plant = "Lotus" },
	{ slot = 7, seed = "BonsaiSeed",   plant = "BonsaiPine" },
	{ slot = 8, seed = "GoldenSeed",   plant = "GoldenSakura" },
}

local BARK, BARK_D = C(94, 72, 68), C(66, 48, 46)
local PINK, PINK_D, PINK_L = C(244, 172, 200), C(216, 130, 168), C(252, 218, 232)
local GOLD, GOLD_D = C(226, 186, 96), C(178, 138, 56)

----------------------------------------------------------------
-- Plants. Smooth language throughout. This biome's step up is petal work:
-- every flower here is built from individually placed petals rather than from
-- a blossom-coloured blob, and three of the eight drop petals on the ground.
----------------------------------------------------------------

-- Height of the mound's skin at a given distance from the trunk. Common.mound
-- is an ellipsoid, so litter dropped at one flat height either floats above
-- the rim or sinks into the middle of it.
local function soilY(rx, d)
	local t = math.clamp(d / rx, 0, 1)
	return rx * 0.22 + rx * 0.35 * math.sqrt(1 - t * t) - 0.5
end

-- A vein has to be the leaf's own colour taken down, not bark. A brown rib on
-- a yellow maple leaf does not read as a vein at all: it reads as a black bar
-- laid across the leaf.
local function darker(c, k)
	return C(math.floor(c.R * 255 * k), math.floor(c.G * 255 * k), math.floor(c.B * 255 * k))
end

-- Petals on the way down. Common.speck makes round motes, which is right for
-- pollen and wrong for a petal: a petal is flat, and without that the tree
-- looks like it is shedding bubbles.
local function petalfall(m, at, rx, ry, n, tones, seed)
	local r = Random.new(seed)
	for i = 1, many(n, 3) do
		local a = r:NextNumber(0, math.pi * 2)
		local d = rx * math.sqrt(r:NextNumber(0.15, 1))
		local p = at + Vector3.new(math.cos(a) * d, r:NextNumber(-ry, ry), math.sin(a) * d)
		part(m, BALL, Vector3.new(2.4, 0.5, 3.2),
			CFrame.new(p) * CFrame.Angles(r:NextNumber(-1.2, 1.2), r:NextNumber(0, 6), r:NextNumber(-1.2, 1.2)),
			tones[(i % #tones) + 1], FABRIC)
	end
end

-- Fallen petals, so a blossom tree stands in its own drift.
local function drift2(m, radius, tones, count, seed, moundR, flatY)
	local r = Random.new(seed)
	for i = 1, many(count, 7) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(radius * 0.2, radius)
		local y = moundR and soilY(moundR, d) + 0.6 or (flatY or 3.4)
		local at = Vector3.new(math.cos(a) * d, y, math.sin(a) * d)
		local cf = CFrame.new(at) * CFrame.Angles(0, r:NextNumber(0, 3), math.rad(r:NextNumber(-8, 8)))
		part(m, BALL, Vector3.new(3.0, 0.5, 4.0), cf, tones[(i % #tones) + 1], FABRIC)
		-- every third petal is curled: a drift of flat chips reads as confetti
		if i % 3 == 0 then
			part(m, BALL, Vector3.new(2.2, 0.9, 1.6), cf * CFrame.new(0, 0.3, 1.5) * CFrame.Angles(math.rad(34), 0, 0),
				tones[((i + 1) % #tones) + 1], FABRIC)
		end
	end
end

-- A five petal blossom sitting flat on the wood, the way plum and cherry bloom.
-- Five is the identity of the flower, so the outer rank never thins; the ranks
-- layered over it — inner petals, sepals, veins, stamens — are decoration and
-- go through many.
local function blossom(m, at, face, s, colA, colB, colCore, stamens, sepal)
	if sepal then
		for k = 0, many(5, 3) - 1 do
			local a = (k / 5) * math.pi * 2 + 0.62
			part(m, BALL, Vector3.new(2.6 * s, 0.9, 5.0 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -0.7 * s, -3.0 * s) * CFrame.Angles(math.rad(16), 0, 0),
				sepal, GRASS)
		end
	end
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		local pf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -3.4 * s) * CFrame.Angles(math.rad(-14), 0, 0)
		part(m, BALL, Vector3.new(5.4 * s, 1.0, 6.4 * s), pf, (k % 2 == 0) and colA or colB, FABRIC)
		-- the notch at the tip that makes a petal read as a petal
		part(m, BALL, Vector3.new(1.8 * s, 1.2, 2.2 * s),
			face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0.4, -6.4 * s) * CFrame.Angles(math.rad(-14), 0, 0), colB, FABRIC)
	end
	-- veins struck on the petal's own frame, not on the ring: the petals tilt,
	-- and a vein laid at a flat height leaves the surface at the tip
	local vn = many(5, 2)
	for k = 0, vn - 1 do
		local a = (k / 5) * math.pi * 2
		local pf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -3.4 * s) * CFrame.Angles(math.rad(-14), 0, 0)
		vein(m, (pf * CFrame.new(0, 0.6, 2.4 * s)).Position, (pf * CFrame.new(0, 0.6, -2.9 * s)).Position, 0.55 * s, colB, FABRIC)
	end
	-- an inner rank, smaller and cupped harder, riding above the outer one
	for k = 0, many(5, 3) - 1 do
		local a = (k / 5) * math.pi * 2 + 0.62
		part(m, BALL, Vector3.new(3.8 * s, 0.9, 4.6 * s),
			face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0.55 * s, -2.4 * s) * CFrame.Angles(math.rad(-34), 0, 0),
			colA, FABRIC)
	end
	part(m, BALL, Vector3.new(2.6 * s, 2.0 * s, 2.6 * s), face * CFrame.new(0, 0, -0.4), colCore, FABRIC)
	if stamens then
		for k = 0, many(6, 3) - 1 do
			local a = (k / 6) * math.pi * 2
			local sf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -1.6 * s) * CFrame.Angles(math.rad(-38), 0, 0)
			part(m, BALL, Vector3.new(0.8, 0.8, 3.4 * s), sf, colCore, FABRIC)
			-- the anther: the yellow head is most of what a stamen is worth
			part(m, BALL, Vector3.new(1.3, 1.3, 1.3), sf * CFrame.new(0, 0, -1.7 * s), C(252, 234, 168), FABRIC)
		end
	end
end

-- A bud. `open` runs 0..1 from a tight spiral of scales to a flower about to
-- break: standing next to an open blossom it is what says the tree is still
-- coming into bloom rather than frozen at full flower.
local function bud(m, at, s, colA, colB, sepal, open)
	local n = many(5, 3)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		local rr = (1.1 + open * 1.7) * s
		part(m, BALL, Vector3.new(1.8 * s, 4.6 * s, 2.6 * s),
			CFrame.new(at + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr))
				* CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-(9 + open * 44))),
			(k % 2 == 0) and colA or colB, FABRIC)
	end
	part(m, BALL, Vector3.new(2.6 * s, 3.4 * s, 2.6 * s), CFrame.new(at + Vector3.new(0, 0.5 * s, 0)), colB, FABRIC)
	for k = 0, many(3, 2) - 1 do
		local a = (k / 3) * math.pi * 2 + 0.5
		part(m, BALL, Vector3.new(1.4 * s, 3.0 * s, 2.2 * s),
			CFrame.new(at + Vector3.new(math.cos(a) * 1.5 * s, -1.5 * s, math.sin(a) * 1.5 * s))
				* CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-30)), sepal, GRASS)
	end
	if open > 0.4 then
		part(m, BALL, Vector3.new(1.8 * s, 1.6 * s, 1.8 * s), CFrame.new(at + Vector3.new(0, 2.4 * s, 0)), colA, FABRIC)
	end
end

-- A pinnate spray: a rachis with paired leaflets. Wisteria leaves are compound,
-- and a single flat blob per leaf was the reason the pergola read as plastic.
local function spray(m, at, yaw, len, colA, colB, colVein)
	local pts, dir, side = arc(at, yaw, len, len * 0.18, len * 0.42, 3, 0)
	tube(m, pts, 1.2, 0.6, colB, colA, GRASS)
	local n = many(3, 2)
	for i = 1, n do
		local p = pts[i + 1]
		local ll = len * (0.40 - i * 0.045)
		for sgn = -1, 1, 2 do
			local out = side * sgn
			local mid = p + out * (ll * 0.5) - Vector3.new(0, 0.4, 0)
			part(m, BALL, Vector3.new(ll * 0.6, 0.9, ll), CFrame.lookAt(mid, p + out * (ll * 1.4)),
				(i % 2 == 0) and colA or colB, GRASS)
			vein(m, p, p + out * (ll * 0.85) - Vector3.new(0, 0.5, 0), 0.42, colVein, GRASS)
		end
	end
	part(m, BALL, Vector3.new(len * 0.2, 0.9, len * 0.3), CFrame.lookAt(pts[#pts], pts[#pts] + dir * 4), colA, GRASS)
end

----------------------------------------------------------------
-- Семечки. Гладкие, тем же языком, что растения. У сакуры семечко —
-- чаще зачаток: бутон на веточке, крылатка, стручок, шишка; косточка
-- там, где косточка узнаваема (слива). Помощники `bud` и `blossom` —
-- те же, что строят цветы на деревьях, поэтому семечки лежат ПОСЛЕ них.
----------------------------------------------------------------

local kernel, seam, freckle, tuft = Common.kernel, Common.seam, Common.freckle, Common.tuft

function Sakura.seeds.PlumSeed(m)
	-- a plum stone standing on its edge: the flattened oval, the deep suture
	-- riding round its rim, the face pitted all over, a curl of flesh still
	-- on the shoulder and juice beading under it
	local A, B, GROOVE, SHEEN = C(196, 156, 124), C(148, 110, 82), C(112, 78, 58), C(226, 196, 166)
	local cf = CFrame.new(0, 8.6, 0) * CFrame.Angles(0, math.rad(22), math.rad(-8))
	kernel(m, cf, 5.6, 8.0, 3.8, A, B, SHEEN, FABRIC)
	-- the suture runs over the RIM, on the narrow edge, both sides
	for _, az in ipairs({ 0, math.pi }) do
		seam(m, cf, 5.6, 8.0, 3.8, az, -0.9, 0.9, 9, 1.2, GROOVE, FABRIC)
		seam(m, cf, 5.6, 8.0, 3.8, az + 0.26, -0.6, 0.6, 5, 0.6, B, FABRIC)
	end
	freckle(m, cf, 5.6, 8.0, 3.8, 22, 1.2, { GROOVE, B }, 5101, FABRIC)
	part(m, BALL, Vector3.new(2.0, 2.6, 1.6), cf * CFrame.new(0, 8.4, 0), B, FABRIC)
	part(m, BALL, Vector3.new(4.4, 2.6, 3.0), cf * CFrame.new(-2.6, 4.4, 1.8) * CFrame.Angles(0, 0.4, 0.5), C(238, 196, 96), FABRIC)
	part(m, BALL, Vector3.new(2.6, 1.6, 2.0), cf * CFrame.new(-3.6, 3.0, 2.6), C(218, 92, 96), FABRIC)
	local drop = part(m, BALL, Vector3.new(1.4, 2.0, 1.4), cf * CFrame.new(-4.2, 0.4, 2.6), C(226, 120, 120), GLASS)
	drop.Transparency = 0.3
	-- what it fell on: a leaf, and one petal of the blossom that made it
	local lf = CFrame.new(1.6, 0.5, -1.2) * CFrame.Angles(0, 0.9, 0)
	part(m, BALL, Vector3.new(4.4, 0.7, 8.4), lf, C(96, 142, 74), GRASS)
	vein(m, (lf * CFrame.new(0, 0.4, 3.6)).Position, (lf * CFrame.new(0, 0.4, -3.6)).Position, 0.45, C(66, 108, 56), GRASS)
	part(m, BALL, Vector3.new(2.4, 0.5, 3.0), CFrame.new(-5.4, 0.4, 3.2) * CFrame.Angles(0, 0.5, 0), PINK_L, FABRIC)
end

function Sakura.seeds.SakuraSeed(m)
	-- not a stone: a blossom bud on its twig, sepals folded round a fat pink
	-- teardrop, a second tighter bud beside it and one leaf breaking
	local BARK_T, BARK_TD = C(88, 66, 62), C(64, 46, 44)
	local PET, PET_D, SEPAL = C(246, 172, 200), C(222, 128, 168), C(132, 92, 88)
	local twig = { Vector3.new(-6.4, 1.6, 2.4), Vector3.new(-2.4, 3.8, 0.8), Vector3.new(0.4, 7.2, 0), Vector3.new(1.4, 10.0, -0.2) }
	tube(m, twig, 2.6, 1.6, BARK_T, BARK_TD, WOOD)
	-- lenticels across the bark, the cherry's own mark
	for k = 1, many(4, 2) do
		local at = twig[1]:Lerp(twig[3], k / 5)
		vein(m, at + Vector3.new(-1.0, 1.0, 0.4), at + Vector3.new(1.0, 1.1, -0.4), 0.5, C(150, 122, 112), WOOD)
	end
	bud(m, Vector3.new(1.4, 12.6, -0.2), 1.75, PET, PET_D, SEPAL, 0.3)
	-- the tighter second bud, off a side spur
	tube(m, { twig[2], twig[2] + Vector3.new(1.8, 3.0, 2.4) }, 1.4, 1.0, BARK_TD, BARK_T, WOOD)
	bud(m, twig[2] + Vector3.new(2.0, 5.2, 2.6), 1.0, PET_D, C(198, 104, 148), SEPAL, 0)
	-- a leaf just unfolding, still creased
	local lf = CFrame.new(-3.4, 5.4, -2.0) * CFrame.Angles(math.rad(-30), 2.4, 0)
	part(m, BALL, Vector3.new(2.8, 0.8, 6.0), lf, C(112, 160, 84), GRASS)
	part(m, BALL, Vector3.new(2.0, 0.6, 4.8), lf * CFrame.new(0, -0.45, 0), C(84, 130, 68), GRASS)
	vein(m, (lf * CFrame.new(0, 0.5, 2.6)).Position, (lf * CFrame.new(0, 0.5, -2.6)).Position, 0.4, C(66, 108, 56), GRASS)
	-- one petal already dropped
	part(m, BALL, Vector3.new(2.6, 0.5, 3.2), CFrame.new(3.6, 0.4, 2.8) * CFrame.Angles(0, 0.8, 0), PET, FABRIC)
end

function Sakura.seeds.MapleSeed(m)
	-- a pair of samaras still joined at the stem, standing on their seeds
	-- with the wings up in a V: one heavy seed each and a long papery wing
	-- with the veins running out through it
	local SEED, SEED_D, WING, WING_D, RIB = C(178, 96, 62), C(132, 62, 38), C(232, 180, 130), C(214, 152, 104), C(190, 128, 84)
	local function samara(side)
		local root = Vector3.new(side * 1.6, 3.4, 0)
		local scf = CFrame.new(root) * CFrame.Angles(0, 0, math.rad(side * -18))
		kernel(m, scf, 2.6, 3.2, 2.0, SEED, SEED_D, C(206, 132, 96), FABRIC)
		-- the wing: a spine curving up and out, laminae along it, widest at
		-- two thirds and rounded at the tip
		local pts = {}
		for i = 0, 5 do
			local t = i / 5
			pts[i + 1] = root + Vector3.new(side * (2.0 + t * 7.4 + math.sin(t * 2) * 0.6), 2.4 + t * 11.4, math.sin(t * 3) * 0.4)
		end
		tube(m, pts, 1.3, 0.6, SEED_D, RIB, FABRIC)
		for i = 1, 5 do
			local t = i / 5
			local w = 4.6 * math.sin(t * math.pi * 0.85 + 0.25)
			local at = pts[i]:Lerp(pts[i + 1], 0.5)
			-- the paper stands in the V's own plane, facing the viewer: lookAt
			-- puts local X across the viewer's line, so the width goes on Y
			local cf = CFrame.lookAt(at, pts[i + 1]) * CFrame.Angles(0, 0, math.rad(side * 6))
			part(m, BALL, Vector3.new(0.55, w, (pts[i + 1] - pts[i]).Magnitude * 2.0), cf * CFrame.new(0, side * -w * 0.22, 0),
				(i % 2 == 0) and WING or WING_D, FABRIC)
		end
		-- veins fanning across the paper from the spine
		for i = 1, many(4, 2) do
			local t = 0.2 + i * 0.16
			local at = pts[1 + math.floor(t * 5)]
			vein(m, at + Vector3.new(0, 0.35, 0), at + Vector3.new(side * -3.0, 0.7 + i * 0.4, 0.2), 0.4, RIB, FABRIC)
		end
		part(m, BALL, Vector3.new(2.6, 2.2, 0.55), CFrame.new(pts[6]) * CFrame.Angles(0, 0, math.rad(side * -30)), WING, FABRIC)
	end
	samara(-1)
	samara(1)
	-- the stem they hang from, and its knot
	tube(m, { Vector3.new(0, 4.8, 0), Vector3.new(0.4, 1.4, 0.6), Vector3.new(2.4, 0.6, 2.0) }, 1.0, 0.7, SEED_D, C(96, 66, 46), WOOD)
	part(m, BALL, Vector3.new(2.4, 1.8, 2.0), CFrame.new(0, 4.6, 0), SEED_D, FABRIC)
	-- an autumn leaf it fell with
	local lf = CFrame.new(-4.4, 0.45, 3.4) * CFrame.Angles(0, 0.7, 0)
	for l = -1, 1 do
		part(m, BALL, Vector3.new(2.0, 0.5, 4.4 - math.abs(l) * 1.0), lf * CFrame.Angles(0, l * 0.62, 0) * CFrame.new(0, 0, -2.0), C(226, 118, 44), FABRIC)
	end
end

function Sakura.seeds.WisteriaSeed(m)
	-- a wisteria pod: long, velvety, a little curved, the beans showing as
	-- bumps along it; split at the tip with one bean already out
	local POD, POD_D, POD_L, BEAN, BEAN_L = C(158, 152, 118), C(116, 110, 82), C(186, 180, 146), C(96, 82, 134), C(132, 118, 168)
	local cf = CFrame.new(0.4, 9.6, 0) * CFrame.Angles(math.rad(-6), math.rad(14), math.rad(-16))
	kernel(m, cf, 2.8, 8.6, 2.2, POD, POD_D, POD_L, FABRIC)
	-- the beans inside, pushing the skin out
	for i = -2, 2 do
		part(m, BALL, Vector3.new(4.0, 3.6, 3.2), cf * CFrame.new(0, i * 3.2, 0.3), POD, FABRIC)
	end
	-- the seam down the front, and the velvet
	seam(m, cf, 2.8, 8.6, 2.2, math.pi * 0.5, -0.9, 0.9, 8, 0.7, POD_D, FABRIC)
	freckle(m, cf, 2.9, 8.8, 2.3, 16, 0.6, { POD_L, C(204, 198, 168) }, 5401, FABRIC)
	-- the split tip, curling back, and the bean that fell out of it
	part(m, BALL, Vector3.new(2.2, 3.4, 1.0), cf * CFrame.new(-1.2, 8.8, 0.8) * CFrame.Angles(math.rad(-30), 0, math.rad(34)), POD_D, FABRIC)
	part(m, BALL, Vector3.new(2.2, 3.4, 1.0), cf * CFrame.new(1.2, 8.8, 0.8) * CFrame.Angles(math.rad(-30), 0, math.rad(-34)), POD, FABRIC)
	kernel(m, CFrame.new(3.6, 1.4, 3.2) * CFrame.Angles(0, 0.7, math.rad(90)), 1.6, 1.3, 1.5, BEAN, C(66, 54, 96), BEAN_L, FABRIC)
	-- the stalk it hung by, still on
	tube(m, { cf:PointToWorldSpace(Vector3.new(0, -8.6, 0)), cf:PointToWorldSpace(Vector3.new(0.6, -10.4, -0.4)), Vector3.new(-2.4, 0.6, -2.0) }, 1.2, 0.8, C(92, 76, 58), C(66, 52, 40), WOOD)
	-- a leaflet and a pea flower dropped beside it
	part(m, BALL, Vector3.new(3.0, 0.6, 6.4), CFrame.new(-4.4, 0.4, 1.6) * CFrame.Angles(0, 0.5, 0), C(96, 156, 78), GRASS)
	part(m, BALL, Vector3.new(2.6, 2.0, 1.8), CFrame.new(4.0, 1.2, -3.4) * CFrame.Angles(0, 0.4, math.rad(-20)), C(158, 128, 220), FABRIC)
	part(m, BALL, Vector3.new(1.6, 1.8, 2.2), CFrame.new(4.6, 0.8, -2.6) * CFrame.Angles(0, 0.4, math.rad(20)), C(128, 96, 196), FABRIC)
end

function Sakura.seeds.PeonySeed(m)
	-- the follicle: three pod lobes split open in a star, red-brown outside,
	-- pale inside, and the glossy blue-black seeds still sitting in them
	local POD, POD_D, POD_IN = C(150, 74, 62), C(108, 50, 44), C(214, 168, 148)
	local SEED, SEED_D, SHEEN = C(46, 40, 68), C(28, 24, 42), C(118, 106, 160)
	local hub = Vector3.new(0, 4.4, 0)
	part(m, BALL, Vector3.new(5.4, 3.4, 5.4), CFrame.new(hub), POD_D, FABRIC)
	tube(m, { hub + Vector3.new(0, -1, 0), Vector3.new(1.4, 0.6, 2.4), Vector3.new(4.4, 0.4, 4.0) }, 1.6, 1.0, C(96, 70, 52), C(70, 50, 38), WOOD)
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2 + 0.5
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		-- the lobe leans out and up like an open hand; the inner face is a
		-- second, paler shell set just inside the first
		local lobe = CFrame.lookAt(hub + d * 3.6 + Vector3.new(0, 3.4, 0), hub + d * 9 + Vector3.new(0, 9.4, 0))
		part(m, BALL, Vector3.new(5.0, 3.2, 9.4), lobe, POD, FABRIC)
		part(m, BALL, Vector3.new(4.0, 2.0, 8.0), lobe * CFrame.new(0, 1.0, 0), POD_IN, FABRIC)
		-- the seam runs the LENGTH of the lobe over its top: seam walks a
		-- meridian over the frame's Y pole, so the frame is turned to put
		-- the lobe's long axis on Y
		seam(m, lobe * CFrame.Angles(math.rad(90), 0, 0), 2.5, 4.7, 1.6, -math.pi * 0.5, -0.8, 0.8, 5, 0.5, POD_D, FABRIC)
		-- two seeds in the trough, one of them still red and unripe
		for j = -1, 1, 2 do
			local sat = lobe * CFrame.new(j * 0.8, 1.9, j * 1.6)
			kernel(m, sat * CFrame.Angles(0, 0, 0), 1.5, 1.4, 1.4, (j > 0 or k ~= 1) and SEED or C(190, 60, 60), (j > 0 or k ~= 1) and SEED_D or C(140, 36, 40), SHEEN, FABRIC)
		end
	end
	-- and one that fell, rolled to the front
	kernel(m, CFrame.new(3.8, 1.5, 4.6) * CFrame.Angles(0, 0.6, 0), 1.7, 1.5, 1.6, SEED, SEED_D, SHEEN, FABRIC)
	-- a peony petal dropped with it
	part(m, BALL, Vector3.new(4.4, 0.6, 5.4), CFrame.new(-4.6, 0.4, -2.0) * CFrame.Angles(0, 0.9, math.rad(6)), C(238, 128, 168), FABRIC)
end

function Sakura.seeds.LotusSeed(m)
	-- the seed head: a cone widening to a flat top pitted with wells, a seed
	-- in every well and one already shaken loose
	local POD, POD_D, POD_L, SEED, SEED_L = C(126, 152, 92), C(92, 118, 64), C(150, 176, 108), C(84, 66, 48), C(118, 96, 70)
	tube(m, { Vector3.new(0, 2.6, 0), Vector3.new(0, 6.4, 0), Vector3.new(0, 10.2, 0) }, 5.4, 12.4, POD_D, POD, GRASS)
	part(m, CYL, Vector3.new(2.2, 13.8, 13.8), CFrame.new(0, 11.2, 0) * CFrame.Angles(0, 0, math.rad(90)), POD, GRASS)
	part(m, BALL, Vector3.new(14.6, 2.6, 14.6), CFrame.new(0, 10.8, 0), POD_D, GRASS)
	-- the wells and the seeds in them: the rim of every well raised
	for k = 0, 6 do
		local a = (k / 7) * math.pi * 2
		local d = (k == 6) and 0 or 4.4
		local at = Vector3.new(math.cos(a) * d, 12.3, math.sin(a) * d)
		part(m, BALL, Vector3.new(4.0, 1.4, 4.0), CFrame.new(at), POD_L, GRASS)
		part(m, BALL, Vector3.new(3.0, 1.4, 3.0), CFrame.new(at + Vector3.new(0, 0.3, 0)), POD_D, GRASS)
		if k ~= 3 then
			kernel(m, CFrame.new(at + Vector3.new(0, 1.6, 0)), 1.4, 1.6, 1.4, SEED, C(60, 46, 34), SEED_L, FABRIC)
		end
	end
	-- the stem stub below, prickly the way a lotus stem is
	tube(m, { Vector3.new(0, 0.6, 0), Vector3.new(0.4, 3.0, 0.2) }, 2.6, 3.0, POD_D, POD, GRASS)
	for k = 1, many(5, 3) do
		local a = k * 1.3
		part(m, BALL, Vector3.new(0.6, 0.6, 0.6), CFrame.new(math.cos(a) * 1.5, 1.2 + k * 0.4, math.sin(a) * 1.5), POD_D, GRASS)
	end
	-- the dried rim, going brown at the edge, and the seed that fell
	ring(m, Vector3.new(0, 11.4, 0), 6.6, 8, 1.6, { C(150, 132, 80), POD_L }, 5601, GRASS, 0.4, 0.5)
	kernel(m, CFrame.new(5.6, 1.6, 4.2) * CFrame.Angles(0, 0.5, math.rad(70)), 1.5, 1.7, 1.5, SEED, C(60, 46, 34), SEED_L, FABRIC)
	-- a scrap of petal still stuck to the side
	part(m, BALL, Vector3.new(2.4, 0.5, 3.4), CFrame.new(-6.0, 8.8, 2.4) * CFrame.Angles(math.rad(20), 0.5, math.rad(30)), PINK_L, FABRIC)
end

function Sakura.seeds.BonsaiSeed(m)
	-- a pine cone: scales in a spiral all the way up, lit on their upper
	-- faces, resin caught between them, and one winged seed slipping out
	local A, B, SCALE, SCALE_L = C(112, 86, 58), C(78, 58, 38), C(150, 128, 92), C(178, 154, 112)
	local core = CFrame.new(0, 9.4, 0) * CFrame.Angles(0, 0, math.rad(-6))
	part(m, BALL, Vector3.new(8.4, 16.4, 8.4), core, B, WOOD)
	local r = Random.new(5701)
	for row = 0, 7 do
		local t = -0.86 + row * 0.245
		local f = math.sqrt(math.max(0.06, 1 - t * t))
		local n = many(7, 5)
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + row * 0.58
			local lp = Vector3.new(math.cos(a) * f * 4.6, t * 8.2, math.sin(a) * f * 4.6)
			local nrm = Vector3.new(lp.X / 21, lp.Y / 67, lp.Z / 21).Unit
			local out = (nrm + Vector3.new(0, -0.55, 0)).Unit
			local at = core:PointToWorldSpace(lp)
			local lit = -(math.cos(a) + math.sin(a)) * 0.7071
			part(m, BALL, Vector3.new(3.2, 1.5, 3.6), CFrame.lookAt(at + core:VectorToWorldSpace(out) * 1.4, at + core:VectorToWorldSpace(out) * 6),
				(lit > 0.35) and SCALE or ((row % 2 == 0) and A or B), WOOD)
			-- the pale umbo at the tip of every scale
			part(m, BALL, Vector3.new(1.4, 0.9, 1.4), CFrame.new(at + core:VectorToWorldSpace(out) * 3.0), SCALE_L, WOOD)
		end
	end
	part(m, BALL, Vector3.new(1.6, 2.6, 1.6), core * CFrame.new(0, 8.6, 0), B, WOOD)
	tube(m, { core:PointToWorldSpace(Vector3.new(0, -8.0, 0)), Vector3.new(2.0, 0.8, 1.6) }, 1.4, 1.0, B, A, WOOD)
	-- resin beads caught between the scales
	for k = 1, many(4, 2) do
		local a = r:NextNumber(0, math.pi * 2)
		local bead = part(m, BALL, Vector3.new(1.2, 1.4, 1.2), core * CFrame.new(math.cos(a) * 4.6, r:NextNumber(-4, 5), math.sin(a) * 4.6), C(232, 196, 110), GLASS)
		bead.Transparency = 0.25
	end
	-- the winged seed slipping out, and a pair of needles on the ground
	local wg = CFrame.new(4.6, 4.0, 3.0) * CFrame.Angles(math.rad(-20), 0.6, math.rad(-50))
	part(m, BALL, Vector3.new(2.0, 0.5, 5.4), wg, C(196, 170, 122), FABRIC)
	part(m, BALL, Vector3.new(1.4, 1.2, 1.6), wg * CFrame.new(0, 0.3, 2.6), C(96, 74, 50), FABRIC)
	for sd = -1, 1, 2 do
		part(m, BALL, Vector3.new(0.6, 0.5, 7.4), CFrame.new(-4.4 + sd * 0.5, 0.35, 2.4) * CFrame.Angles(0, 0.6 + sd * 0.12, 0), C(58, 106, 62), GRASS)
	end
end

function Sakura.seeds.GoldenSeed(m)
	-- rarest of the biome: a gilded blossom bud with a flame inside, a paper
	-- prayer tag tied to its twig, gold dust in the air. The only sakura
	-- seed allowed to glow.
	local GBARK, GBARK_D, GOLD_L = C(78, 58, 52), C(52, 36, 34), C(250, 224, 158)
	local twig = { Vector3.new(-6.0, 1.6, 2.0), Vector3.new(-2.4, 4.0, 0.8), Vector3.new(0.4, 7.6, 0), Vector3.new(1.2, 10.4, -0.2) }
	tube(m, twig, 2.6, 1.6, GBARK, GBARK_D, WOOD)
	for i = 2, 3 do
		part(m, BALL, Vector3.new(3.4, 1.2, 3.4), CFrame.new(twig[i]), GOLD, METAL)
	end
	bud(m, Vector3.new(1.2, 13.0, -0.2), 1.75, GOLD_L, GOLD, GOLD_D, 0.45)
	local flame = part(m, BALL, Vector3.new(2.8, 4.0, 2.8), CFrame.new(1.2, 17.4, -0.2), C(255, 226, 150), NEON)
	flame.Transparency = 0.25
	-- the tag: paper on a gold cord, hung from the fork
	tube(m, { twig[2], twig[2] + Vector3.new(1.6, -2.4, 2.0) }, 0.6, 0.5, GOLD_D, GOLD, METAL)
	local tag = twig[2] + Vector3.new(1.8, -4.6, 2.2)
	part(m, BLOCK, Vector3.new(2.6, 3.6, 0.4), CFrame.new(tag) * CFrame.Angles(0, 0.7, math.rad(8)), C(250, 240, 220), FABRIC)
	part(m, BLOCK, Vector3.new(2.8, 0.8, 0.5), CFrame.new(tag + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0.7, 0), GOLD, METAL)
	part(m, BLOCK, Vector3.new(1.4, 1.4, 0.5), CFrame.new(tag + Vector3.new(0, -0.4, 0)) * CFrame.Angles(0, 0.7, 0), C(196, 48, 44), FABRIC)
	-- a gold leaf, and dust in the air
	local lf = CFrame.new(-3.4, 5.6, -2.0) * CFrame.Angles(math.rad(-30), 2.4, 0)
	part(m, BALL, Vector3.new(2.8, 0.8, 6.0), lf, GOLD, METAL)
	vein(m, (lf * CFrame.new(0, 0.5, 2.6)).Position, (lf * CFrame.new(0, 0.5, -2.6)).Position, 0.4, GOLD_D, METAL)
	speck(m, Vector3.new(0, 11, 0), 7, 6, 10, 0.7, { C(255, 232, 170), C(255, 214, 120) }, 5870, NEON)
	part(m, BALL, Vector3.new(2.6, 0.5, 3.2), CFrame.new(3.6, 0.4, 2.8) * CFrame.Angles(0, 0.8, 0), GOLD_L, METAL)
end

function Sakura.plants.PlumBlossom(m)
	-- plum blooms on bare wood, so the branches have to carry the flowers
	-- directly. The earlier version scattered a few dots and read as a dead tree.
	local BARK, BARK_D, BARK_L = C(62, 48, 46), C(40, 30, 30), C(92, 74, 70)
	local PET, PET_D, PET_L, CORE = C(248, 208, 224), C(226, 168, 198), C(255, 242, 248), C(222, 92, 122)
	local SEPAL, MOSS = C(126, 84, 78), C(96, 142, 74)
	mound(m, 10, C(96, 88, 76), C(78, 70, 60), SLATE)
	-- the litter a blossoming tree stands in: moss at the collar, grit further out
	ring(m, Vector3.new(0, soilY(10, 5.2), 0), 5.2, 11, 3.0, { MOSS, C(76, 118, 62), C(112, 104, 88) }, 5101, GRASS, 0.7, 0.42)
	ring(m, Vector3.new(0, soilY(10, 8.6), 0), 8.6, 13, 2.4, { C(122, 114, 98), C(92, 84, 72) }, 5102, SLATE, 0.5, 0.55)
	-- a clump of small brown mushrooms in the moss, and lichen up the collar
	for k = 1, many(3, 2) do
		local a = 2.2 + k * 0.5
		local at = Vector3.new(math.cos(a) * 7.0, soilY(10, 7.0) + 0.2, math.sin(a) * 7.0)
		tube(m, { at, at + Vector3.new(0.3, 2.0 + k * 0.5, 0.2) }, 1.0, 0.8, C(214, 198, 168), C(190, 172, 140), FABRIC)
		part(m, BALL, Vector3.new(2.6 + k * 0.4, 1.4, 2.6 + k * 0.4), CFrame.new(at + Vector3.new(0.3, 2.4 + k * 0.5, 0.2)), C(150, 108, 66), FABRIC)
	end
	local spine = {}
	for i = 0, 6 do
		local t = i / 6
		spine[i + 1] = Vector3.new(math.sin(t * 1.7) * 7, 3 + t * 18, math.sin(t * 0.9) * 3)
	end
	tube(m, spine, 11, 6.4, BARK, BARK_D, WOOD)
	-- plum bark is deeply fissured, and the fissures are the whole difference
	-- between a trunk and a length of pipe
	local br = Random.new(5103)
	for k = 1, many(12, 4) do
		local i = 1 + (k % 5)
		local d = (11 + (6.4 - 11) * ((i - 1) / 5)) * 0.46
		local a = br:NextNumber(0, math.pi * 2)
		local off = Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		vein(m, spine[i] + off, spine[i + 1] + off * 0.9, br:NextNumber(0.9, 1.7), (k % 3 == 0) and BARK_L or BARK_D, WOOD)
	end
	-- a burl at the collar, where an old plum always thickens
	for k = 0, many(4, 2) - 1 do
		local a = (k / 4) * math.pi * 2 + 0.3
		part(m, BALL, Vector3.new(5.4, 4.4, 5.4), CFrame.new(math.cos(a) * 4.4, 4.4, math.sin(a) * 4.4), BARK_L, WOOD)
	end
	-- lichen on the north side of the trunk, pale green discs
	for k = 1, many(6, 3) do
		local a = 2.6 + (k % 3) * 0.5
		local y = 6 + k * 2.6
		local i = math.clamp(1 + math.floor((y - 3) / 3), 1, 6)
		local d = (11 + (6.4 - 11) * ((i - 1) / 5)) * 0.5
		local at = spine[i]:Lerp(spine[i + 1], ((y - 3) / 3) % 1)
		part(m, BALL, Vector3.new(2.2, 0.5, 2.0), CFrame.new(at + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)) * CFrame.Angles(0, -a, math.rad(90)),
			(k % 2 == 0) and C(150, 170, 130) or C(178, 190, 150), FABRIC)
	end
	-- Flower sites are collected along the WHOLE branch — its middle and
	-- its end — and along the upper trunk too, then thinned. Sites at the
	-- ends only piled every blossom on the crown and left the wood bare.
	local tips = {}
	local function twig(from, dir, len, dia, depth, seed)
		if depth > 2 then tips[#tips + 1] = from return end
		local to = from + dir * len
		tube(m, { from, to }, dia, dia * 0.7, (depth % 2 == 0) and BARK or BARK_L, BARK_D, WOOD)
		tips[#tips + 1] = to
		tips[#tips + 1] = from:Lerp(to, 0.5)
		if depth == 0 then tips[#tips + 1] = from:Lerp(to, 0.22) end
		local r = Random.new(seed)
		for _, turn in ipairs({ -0.62, 0.5 }) do
			local nd = Vector3.new(dir.X * math.cos(turn) - dir.Z * math.sin(turn),
				dir.Y * r:NextNumber(0.6, 1.0) + 0.25,
				dir.X * math.sin(turn) + dir.Z * math.cos(turn)).Unit
			twig(to, nd, len * r:NextNumber(0.62, 0.76), dia * 0.72, depth + 1, seed + depth * 5 + 1)
		end
	end
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.4
		twig(spine[7], Vector3.new(math.cos(a) * 0.7, 1, math.sin(a) * 0.7).Unit, 17, 4.4, 0, 5110 + k * 13)
	end
	-- two low branches off the trunk itself, the way an old plum keeps them
	for k = 0, 1 do
		local a = k * 2.9 + 1.2
		twig(spine[4], Vector3.new(math.cos(a), 0.55, math.sin(a)).Unit, 12, 3.4, 1, 5170 + k * 7)
	end
	-- spurs on the trunk: plum flowers straight off old wood
	for i = 3, 6 do
		local a = i * 2.3
		local d = (11 + (6.4 - 11) * ((i - 1) / 6)) * 0.5
		tips[#tips + 1] = spine[i] + Vector3.new(math.cos(a) * (d + 1.0), 0.6, math.sin(a) * (d + 1.0))
	end
	-- Flowers crowd the twigs, and every fifth site is still a bud. The sites
	-- are thinned by striding through the list rather than by cutting its tail:
	-- on a light build the tree has to lose flowers all over, not go bald on
	-- one side.
	local r = Random.new(5120)
	local keep = many(math.floor(#tips * 0.5), 14)
	for j = 0, keep - 1 do
		local tip = tips[math.floor(j * #tips / keep) + 1]
		local at = tip + Vector3.new(r:NextNumber(-1.6, 1.6), r:NextNumber(-1.2, 1.6), r:NextNumber(-1.6, 1.6))
		local kind = j % 5
		if kind <= 1 then
			local face = CFrame.new(at) * CFrame.Angles(r:NextNumber(-1, 1), r:NextNumber(0, 6), 0)
			blossom(m, at, face, r:NextNumber(0.85, 1.25), PET, PET_D, CORE, true, SEPAL)
		elseif kind <= 3 then
			bud(m, at, r:NextNumber(0.8, 1.1), PET, PET_D, SEPAL, 0.62)
		else
			bud(m, at, r:NextNumber(0.7, 1.0), PET_D, CORE, SEPAL, 0)
		end
	end
	-- pollen, kept up among the flowers and kept small: motes of a stud and a
	-- half hanging in clear air below the tree read as dropped marbles
	speck(m, Vector3.new(0, 31, 0), 14, 7, 16, 0.6, { C(252, 238, 202), PET_L }, 5140, FABRIC)
	-- the first green plums setting where the earliest flowers were
	for k = 1, many(4, 2) do
		local tip = tips[math.floor(k * #tips / 5) + 1]
		local at = tip + Vector3.new(math.cos(k * 1.9) * 1.4, -1.8, math.sin(k * 1.9) * 1.4)
		tube(m, { tip, at + Vector3.new(0, 1.0, 0) }, 0.7, 0.6, BARK_D, BARK_D, WOOD)
		part(m, BALL, Vector3.new(2.2, 2.4, 2.2), CFrame.new(at), C(132, 172, 96), FABRIC)
		part(m, BALL, Vector3.new(0.9, 0.7, 0.9), CFrame.new(at + Vector3.new(0.5, 0.8, 0.4)), C(190, 214, 150), FABRIC)
	end
	drift2(m, 11.5, { PET, PET_D, PET_L }, 24, 5130, 10)
end

function Sakura.plants.SakuraTree(m)
	local BARK, BARK_D, BARK_L = C(88, 66, 62), C(62, 44, 42), C(120, 96, 90)
	local PET, PET_D, PET_L = C(248, 196, 218), C(230, 160, 192), C(254, 226, 238)
	local CORE, SEPAL = C(226, 122, 154), C(142, 96, 92)
	mound(m, 10, C(104, 148, 82), C(84, 124, 68), GRASS)
	ring(m, Vector3.new(0, soilY(10, 5.4), 0), 5.4, 12, 3.2, { C(118, 166, 88), C(88, 132, 70) }, 5201, GRASS, 0.9, 0.5)
	ring(m, Vector3.new(0, soilY(10, 8.8), 0), 8.8, 12, 2.4, { C(126, 118, 100), C(96, 90, 76) }, 5202, SLATE, 0.4, 0.6)
	local spine = {}
	for i = 0, 7 do
		local t = i / 7
		spine[i + 1] = Vector3.new(math.sin(t * 1.5) * 9, 3 + t * 26, math.sin(t * 0.7) * 4)
	end
	tube(m, spine, 13, 7.4, BARK, BARK_D, WOOD)
	for i = 2, 8 do
		local d = 13 + (7.4 - 13) * ((i - 1) / 7)
		part(m, BALL, Vector3.new(d + 1.0, 1.0, d + 1.0), CFrame.new(spine[i]), BARK_L, WOOD)
	end
	-- cherry bark is banded across, not furrowed down it: the lenticels are the
	-- one marking that names the species from thirty studs away
	local br = Random.new(5203)
	for k = 1, many(14, 5) do
		local i = 1 + (k % 6)
		local d = (13 + (7.4 - 13) * ((i - 1) / 7)) * 0.5
		local a = br:NextNumber(0, math.pi * 2)
		local at = spine[i]:Lerp(spine[i + 1], br:NextNumber(0, 1))
		local off = Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local along = Vector3.new(-math.sin(a), 0, math.cos(a)) * br:NextNumber(2.4, 4.4)
		vein(m, at + off - along, at + off + along, br:NextNumber(0.8, 1.4), (k % 3 == 0) and BARK_L or BARK_D, WOOD)
	end
	-- roots spreading off the collar, so the trunk lands on the ground instead
	-- of being pushed into it
	for k = 0, many(6, 3) - 1 do
		local a = (k / 6) * math.pi * 2 + 0.5
		tube(m, { Vector3.new(0, 5, 0), Vector3.new(math.cos(a) * 8.2, soilY(10, 8.2), math.sin(a) * 7.0) }, 4.4, 1.8, BARK, BARK_D, WOOD)
	end
	local fork = spine[8]
	local ends = {}
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.3
		local mid = fork + Vector3.new(math.cos(a) * 12, 9, math.sin(a) * 12)
		local tip = mid + Vector3.new(math.cos(a) * 13, 4, math.sin(a) * 13)
		tube(m, { fork, mid, tip }, 6.4, 2.6, BARK_D, BARK_L, WOOD)
		ends[#ends + 1] = tip
	end
	-- blossom in flat shelves rather than balls: that is the sakura silhouette
	for i, tip in ipairs(ends) do
		foliage(m, tip + Vector3.new(0, 3, 0), 16, 5.4, { PET, PET_L, PET_D }, 5, 12, 5.4, 5.0, 5210 + i * 7, FABRIC)
	end
	foliage(m, Vector3.new(0, 48, 0), 21, 6.4, { PET, PET_D, PET_L }, 6, 20, 5.4, 5.0, 5230, FABRIC)
	-- twigs carrying their own little clusters out past the shelves, which is
	-- what breaks the outline of a sakura into lace instead of cloud
	for i, tip in ipairs(ends) do
		local a = ((i - 1) / 6) * math.pi * 2 + 0.3
		for j = 1, many(3, 1) do
			local ta = a + (j - 2) * 0.55
			local tt = tip + Vector3.new(math.cos(ta) * 7, 4 - j * 1.4, math.sin(ta) * 7)
			tube(m, { tip, tt }, 2.2, 1.1, BARK_D, BARK_L, WOOD)
			ring(m, tt, 3.6, 5, 3.6, { PET, PET_L, PET_D }, 5260 + i * 5 + j, FABRIC, 1.4, 0.7)
		end
	end
	-- Individual flowers OUTSIDE the canopy, not on the radius the blossom
	-- shelves already occupy: at 20 studs against a crown of 21 they are eaten
	-- whole, the same way apples once vanished into an apple tree.
	local r = Random.new(5240)
	for _ = 1, many(16, 5) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 0.9)
		local ce, rad = math.cos(e), r:NextNumber(23, 28)
		local at = Vector3.new(math.cos(a) * ce * rad, 42 + math.sin(e) * 12, math.sin(a) * ce * rad)
		blossom(m, at, CFrame.lookAt(at, at + Vector3.new(math.cos(a) * 4, math.sin(e) * 2 - 1, math.sin(a) * 4)),
			r:NextNumber(0.9, 1.4), PET_L, PET, CORE, true, SEPAL)
	end
	-- buds among them: a cherry never opens all at once
	for _ = 1, many(9, 3) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.4, 0.8)
		local ce, rad = math.cos(e), r:NextNumber(22, 27)
		bud(m, Vector3.new(math.cos(a) * ce * rad, 42 + math.sin(e) * 12, math.sin(a) * ce * rad),
			r:NextNumber(0.7, 1.0), PET_L, PET_D, SEPAL, r:NextNumber(0, 0.7))
	end
	-- petals still on the way down, under the skirt of the crown
	petalfall(m, Vector3.new(0, 28, 0), 22, 12, 18, { PET, PET_L, PET_D }, 5270)
	drift2(m, 12, { PET, PET_L, PET_D }, 26, 5250, 10)
end

function Sakura.plants.MapleTree(m)
	local BARK, BARK_D, BARK_L = C(94, 68, 54), C(66, 46, 38), C(126, 96, 74)
	local RED, RED_D, ORANGE, GOLD = C(198, 62, 44), C(158, 34, 30), C(226, 118, 44), C(238, 178, 62)
	local GREEN = C(126, 168, 76)
	mound(m, 10, C(104, 132, 76), C(82, 108, 62), GRASS)
	ring(m, Vector3.new(0, soilY(10, 5.4), 0), 5.4, 11, 3.0, { C(118, 150, 84), C(86, 116, 66) }, 5301, GRASS, 0.8, 0.5)
	-- last year's leaves, gone brown, banked against the roots
	ring(m, Vector3.new(0, soilY(10, 8.6), 0), 8.6, 14, 3.0, { C(154, 88, 48), C(120, 66, 40), ORANGE }, 5302, FABRIC, 0.4, 0.32)
	local spine = {}
	for i = 0, 7 do
		local t = i / 7
		spine[i + 1] = Vector3.new(math.sin(t * 1.1) * 4, 3 + t * 24, math.sin(t * 0.6) * 3)
	end
	tube(m, spine, 12, 7.0, BARK, BARK_D, WOOD)
	-- maple bark splits into long vertical plates
	local br = Random.new(5303)
	for k = 1, many(16, 5) do
		local i = 1 + (k % 6)
		local d = (12 + (7.0 - 12) * ((i - 1) / 7)) * 0.47
		local a = br:NextNumber(0, math.pi * 2)
		local off = Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		vein(m, spine[i] + off, spine[i + 1] + off * 0.94, br:NextNumber(1.0, 1.9), (k % 3 == 0) and BARK_L or BARK_D, WOOD)
	end
	for k = 0, many(5, 3) - 1 do
		local a = (k / 5) * math.pi * 2 + 0.2
		tube(m, { Vector3.new(0, 5, 0), Vector3.new(math.cos(a) * 8.0, soilY(10, 8.0), math.sin(a) * 6.6) }, 4.0, 1.6, BARK, BARK_D, WOOD)
	end
	local ends = {}
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.4
		local mid = spine[8] + Vector3.new(math.cos(a) * 10, 9, math.sin(a) * 10)
		local tip = mid + Vector3.new(math.cos(a) * 11, 7, math.sin(a) * 11)
		tube(m, { spine[8], mid, tip }, 6.0, 2.4, BARK_D, BARK, WOOD)
		ends[#ends + 1] = tip
	end
	for i, tip in ipairs(ends) do
		foliage(m, tip + Vector3.new(0, 3, 0), 13, 9, { RED, ORANGE, RED_D }, 4, 6, 7.4, 6.4, 5310 + i, FABRIC)
	end
	foliage(m, Vector3.new(0, 46, 0), 19, 13, { RED, RED_D, ORANGE }, 6, 8, 7.4, 6.4, 5320, FABRIC)
	-- a second, lower tier with sky between it and the first: one solid mass
	-- reads as a ball of colour whatever it is made of
	local fr = Random.new(5325)
	for i = 1, many(6, 3) do
		local a = (i / 6) * math.pi * 2 + 0.9
		local rad = fr:NextNumber(13, 17)
		foliage(m, Vector3.new(math.cos(a) * rad, fr:NextNumber(30, 38), math.sin(a) * rad), 9, 7,
			{ ORANGE, RED, GOLD }, 3, 5, 6.4, 5.4, 5326 + i, FABRIC)
	end

	-- and the thing that makes a maple a maple: five lobed leaves, placed one
	-- by one over the skin of the canopy. The lobes fan around the leaf's own
	-- up axis — rolling them about the long axis, as this once did, builds a
	-- five bladed propeller instead of a leaf.
	local r = Random.new(5330)
	for _ = 1, many(34, 12) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 1.0)
		local ce, rad = math.cos(e), r:NextNumber(21, 26)
		local at = Vector3.new(math.cos(a) * ce * rad, 44 + math.sin(e) * 13, math.sin(a) * ce * rad)
		local face = CFrame.lookAt(at, at + Vector3.new(math.cos(a) * 4, math.sin(e) * 2 - 1.2, math.sin(a) * 4))
		local tone = ({ RED, ORANGE, GOLD, RED_D, GREEN })[r:NextInteger(1, 5)]
		local rib = darker(tone, 0.66)
		for l = -2, 2 do
			local ll = 7.4 - math.abs(l) * 1.6
			local lf = face * CFrame.Angles(0, l * 0.62, 0)
			part(m, BALL, Vector3.new(3.4 - math.abs(l) * 0.5, 0.9, ll), lf * CFrame.new(0, 0, -ll * 0.5), tone, FABRIC)
			-- the drawn-out point every maple lobe ends in
			part(m, BALL, Vector3.new(1.2, 0.8, 2.4), lf * CFrame.new(0, 0.1, -ll * 1.02), tone, FABRIC)
		end
		local vn = many(5, 2)
		for vi = 0, vn - 1 do
			local l = -2 + vi * 4 / (vn - 1)
			local ll = 7.4 - math.abs(l) * 1.6
			vein(m, (face * CFrame.new(0, 0.55, 0)).Position,
				(face * CFrame.Angles(0, l * 0.62, 0) * CFrame.new(0, 0.55, -ll * 0.86)).Position, 0.45, rib, FABRIC)
		end
		part(m, BALL, Vector3.new(1.2, 1.0, 3.4), face * CFrame.new(0, 0, 1.4), BARK_D, WOOD)
	end
	-- winged seeds, hung off the branch ends rather than floating near them
	for k = 1, many(8, 3) do
		local tip = ends[(k - 1) % #ends + 1]
		local a = math.atan2(tip.Z, tip.X) + (k > #ends and 0.4 or -0.4)
		local hang = tip + Vector3.new(math.cos(a) * 3, -3, math.sin(a) * 3)
		local at = hang + Vector3.new(0, -5.4, 0)
		tube(m, { hang, at + Vector3.new(0, 1.4, 0) }, 1.0, 0.8, C(146, 92, 52), BARK_D, WOOD)
		for s = -1, 1, 2 do
			part(m, BALL, Vector3.new(2.6, 0.8, 8.4),
				CFrame.new(at) * CFrame.Angles(0, -a, 0) * CFrame.new(s * 3.4, 0, 0) * CFrame.Angles(0, 0, math.rad(s * 26)), GOLD, FABRIC)
			vein(m, at, (CFrame.new(at) * CFrame.Angles(0, -a, 0) * CFrame.new(s * 6.4, 0.4, 0)).Position, 0.5, C(180, 118, 54), FABRIC)
		end
		part(m, BALL, Vector3.new(2.4, 2.4, 2.4), CFrame.new(at), C(146, 92, 52), FABRIC)
	end
	-- leaves still coming down
	petalfall(m, Vector3.new(0, 28, 0), 21, 11, 12, { RED, ORANGE, GOLD }, 5345)
	drift2(m, 12, { RED, ORANGE, GOLD }, 24, 5340, 10)
end

function Sakura.plants.Wisteria(m)
	local POST, POST_D = C(150, 118, 82), C(112, 86, 58)
	local VINE, VINE_D = C(92, 76, 58), C(66, 52, 40)
	local LEAF2, LEAF2_D, LEAF2_V = C(96, 156, 78), C(66, 122, 62), C(52, 100, 52)
	local V1, V2, V3 = C(158, 128, 220), C(128, 96, 196), C(196, 172, 240)
	local STONE = C(140, 136, 126)
	-- No mound: the pergola stands on its stone footings, and a green lens
	-- under four posts read as a lawn the posts were pushed into. Grass
	-- tufts and gravel at the feet instead.
	for k = 1, many(10, 5) do
		local a = k * 0.66
		local d = 9 + (k % 3) * 3.4
		tuft(m, Vector3.new(math.cos(a) * d, 0.4, math.sin(a) * d), Vector3.new(0, 1, 0), 6, 3.4, 0.5, 0.8, { C(104, 148, 82), C(84, 124, 68), C(130, 170, 96) }, 5440 + k, GRASS)
	end
	ring(m, Vector3.new(0, 0.5, 0), 14, 12, 2.4, { C(126, 118, 100), C(96, 90, 76) }, 5441, SLATE, 0.3, 0.55)
	-- a pergola: wisteria is always trained on something
	for _, sx in ipairs({ -17, 17 }) do
		for _, sz in ipairs({ -11, 11 }) do
			tube(m, { Vector3.new(sx, 2.2, sz), Vector3.new(sx, 40, sz) }, 6.4, 5.4, POST, POST_D, WOOD)
			-- a stone footing, so the post is stood on something and not planted
			part(m, BALL, Vector3.new(11, 4.4, 11), CFrame.new(sx, 2.0, sz), STONE, SLATE)
			part(m, BALL, Vector3.new(8.4, 3.0, 8.4), CFrame.new(sx, 3.8, sz), C(158, 154, 144), SLATE)
			ring(m, Vector3.new(sx, 1.4, sz), 6.4, 7, 2.6, { C(96, 142, 74), C(72, 116, 62) }, 5401 + sx + sz, GRASS, 0.5, 0.5)
			-- the bracket under the beam, which is what carries the load
			for s = -1, 1, 2 do
				part(m, BLOCK, Vector3.new(2.4, 5.4, 2.4),
					CFrame.new(sx + s * 2.6, 37.4, sz) * CFrame.Angles(0, 0, math.rad(s * 22)), POST_D, WOOD)
			end
		end
	end
	-- wood grain: the posts are the largest flat faces in the model
	local gr = Random.new(5402)
	for k = 1, many(14, 5) do
		local sx = (k % 2 == 0) and 17 or -17
		local sz = (k % 4 < 2) and 11 or -11
		local a = gr:NextNumber(0, math.pi * 2)
		local y = gr:NextNumber(6, 36)
		local off = Vector3.new(math.cos(a) * 3.1, 0, math.sin(a) * 3.1)
		vein(m, Vector3.new(sx, y, sz) + off, Vector3.new(sx, y + gr:NextNumber(4, 11), sz) + off, gr:NextNumber(0.7, 1.3), POST_D, WOOD)
	end
	for _, sz in ipairs({ -11, 11 }) do
		tube(m, { Vector3.new(-20, 41, sz), Vector3.new(20, 41, sz) }, 4.4, 4.4, POST_D, POST, WOOD)
	end
	for b = -2, 2 do
		tube(m, { Vector3.new(b * 9, 44, -14), Vector3.new(b * 9, 44, 14) }, 3.4, 3.4, POST, POST_D, WOOD)
		-- rafter tails, cut on a slant the way garden joinery is
		for _, sz in ipairs({ -14.4, 14.4 }) do
			part(m, BALL, Vector3.new(3.0, 2.6, 3.4), CFrame.new(b * 9, 43.6, sz), POST_D, WOOD)
		end
		-- the peg through beam and rafter
		for _, sz in ipairs({ -11, 11 }) do
			part(m, CYL, Vector3.new(6.4, 1.6, 1.6), CFrame.new(b * 9, 42.6, sz), C(88, 66, 46), WOOD)
		end
	end
	-- the twisted stems climbing the posts
	for _, sx in ipairs({ -17, 17 }) do
		for _, sz in ipairs({ -11, 11 }) do
			-- the stem winds ON the post: at radius 5.4 round a 3.2 post it
			-- spiralled through the air a stud and a half clear of the wood
			local pts = {}
			for i = 0, 11 do
				local t = i / 11
				local a = t * 7
				pts[i + 1] = Vector3.new(sx + math.cos(a) * 3.9, 3 + t * 40, sz + math.sin(a) * 3.9)
			end
			tube(m, pts, 3.0, 2.0, VINE, VINE_D, WOOD)
			-- and grips the beam where it arrives, in a knot of wood
			part(m, BALL, Vector3.new(4.4, 3.4, 4.4), CFrame.new(sx, 42.4, sz), VINE_D, WOOD)
			-- leaf sprays off the climbing stem: the posts were bare rope
			-- from the ground to the roof, and a wisteria leafs all the way up
			for i = 1, many(3, 2) do
				local t = 0.28 + i * 0.2
				local at = pts[1 + math.floor(t * 11)]
				spray(m, at, math.atan2(sz, sx) + (i - 2) * 0.9, 9 + (i % 2) * 2, LEAF2, LEAF2_D, LEAF2_V)
			end
		end
	end
	-- runners along the rafters. Every raceme below hangs off one of these:
	-- before, they started four studs under a beam that was nowhere near them.
	for b = -2, 2 do
		local x = b * 9
		local pts = {}
		for i = 0, 4 do
			local t = i / 4
			pts[i + 1] = Vector3.new(x + math.sin(t * 6) * 1.8, 45.4 + math.cos(t * 5) * 0.8, -14 + t * 28)
		end
		tube(m, pts, 2.2, 1.6, VINE, VINE_D, WOOD)
	end
	local r = Random.new(5410)
	-- tendrils, curling off the runners with nothing to hold
	for k = 1, many(7, 3) do
		local x = ((k % 5) - 2) * 9
		local z = r:NextNumber(-13, 13)
		local pts = {}
		for i = 0, 5 do
			local t = i / 5
			pts[i + 1] = Vector3.new(x + math.cos(t * 9) * (1.6 + t * 1.6), 45.4 - t * 6.4, z + math.sin(t * 9) * (1.6 + t * 1.6))
		end
		tube(m, pts, 1.2, 0.5, VINE, VINE_D, WOOD)
	end
	-- pinnate leaf sprays over the roof, plus loose leaflets filling between
	for k = 1, many(9, 5) do
		local at = Vector3.new(r:NextNumber(-19, 19), r:NextNumber(43, 46), r:NextNumber(-13, 13))
		spray(m, at, r:NextNumber(0, math.pi * 2), r:NextNumber(11, 15), LEAF2, LEAF2_D, LEAF2_V)
	end
	for k = 1, many(16, 8) do
		local at = Vector3.new(r:NextNumber(-20, 20), r:NextNumber(41, 46), r:NextNumber(-14, 14))
		local a = r:NextNumber(0, math.pi * 2)
		local cf = CFrame.lookAt(at, at + Vector3.new(math.cos(a) * 4, -1.4, math.sin(a) * 4))
		part(m, BALL, Vector3.new(4.4, 1.0, 9.4), cf, (k % 2 == 0) and LEAF2 or LEAF2_D, GRASS)
		vein(m, (cf * CFrame.new(0, 0.6, 4.2)).Position, (cf * CFrame.new(0, 0.6, -4.2)).Position, 0.5, LEAF2_V, GRASS)
	end
	-- the racemes: long tapering strings of pea flowers, the whole point of the
	-- plant. Each pea is a banner, a pair of wings and a green calyx behind.
	for b = -2, 2 do
		local x = b * 9
		for j = 1, many(3, 2) do
			local z = -9 + (j - 1) * 9 + r:NextNumber(-2.4, 2.4)
			local drop = r:NextNumber(20, 38)
			local top = Vector3.new(x, 44, z)
			tube(m, { top, top + Vector3.new(0, -5, 0) }, 1.8, 1.2, VINE_D, VINE, WOOD)
			local rows = math.floor(drop / 7)
			for i = 0, rows do
				local t = i / rows
				local w = 5.4 * (1 - t * 0.72)
				local y = 39 - t * drop
				for f = 0, many(3, 2) - 1 do
					local fa = (f / 3) * math.pi * 2 + i * 0.8
					local at = Vector3.new(x + math.cos(fa) * w, y, z + math.sin(fa) * w)
					local tone = (i < 2) and V3 or ((i % 2 == 0) and V1 or V2)
					-- banner up, wings hanging under it, calyx behind
					part(m, BALL, Vector3.new(3.6, 3.0, 2.4), CFrame.new(at) * CFrame.Angles(0, -fa, math.rad(-14)), tone, FABRIC)
					part(m, BALL, Vector3.new(2.2, 2.6, 3.4),
						CFrame.new(at + Vector3.new(math.cos(fa) * 1.2, -1.8, math.sin(fa) * 1.2)) * CFrame.Angles(0, -fa, math.rad(26)), V2, FABRIC)
					part(m, BALL, Vector3.new(1.6, 1.6, 1.6),
						CFrame.new(at - Vector3.new(math.cos(fa) * 1.2, 0.4, math.sin(fa) * 1.2)), LEAF2_D, GRASS)
				end
				tube(m, { Vector3.new(x, y + 2, z), Vector3.new(x, y - 2, z) }, 1.2, 1.0, VINE_D, VINE_D, WOOD)
			end
			-- the tip is always buds: a raceme opens from the top down
			for i = 1, many(3, 2) do
				local y = 37 - drop - i * 1.6
				part(m, BALL, Vector3.new(2.4 - i * 0.3, 3.0 - i * 0.4, 2.4 - i * 0.3),
					CFrame.new(x + math.cos(i * 2.1) * 1.2, y, z + math.sin(i * 2.1) * 1.2), V3, FABRIC)
			end
		end
	end
	-- seed pods: velvety green beans hanging among the racemes, which is
	-- what a wisteria carries once the first flowers are over
	for k = 1, many(5, 2) do
		local x = ((k % 5) - 2) * 9 + 3.4
		local z = r:NextNumber(-11, 11)
		local top = Vector3.new(x, 44.4, z)
		local len = r:NextNumber(9, 14)
		tube(m, { top, top + Vector3.new(0.6, -3.0, 0.3) }, 1.0, 0.8, VINE_D, VINE_D, WOOD)
		part(m, BALL, Vector3.new(2.2, len, 1.6), CFrame.new(top + Vector3.new(0.8, -3.0 - len * 0.5, 0.4)) * CFrame.Angles(0, k, math.rad(6)),
			(k % 2 == 0) and C(150, 168, 96) or C(126, 146, 80), FABRIC)
		for b = 1, many(4, 2) do
			part(m, BALL, Vector3.new(2.6, 1.6, 2.0), CFrame.new(top + Vector3.new(0.8, -3.0 - len * (b / 5), 0.4)) * CFrame.Angles(0, k, 0),
				C(160, 178, 104), FABRIC)
		end
	end
	-- bees working the flowers
	speck(m, Vector3.new(0, 32, 0), 19, 8, 12, 1.1, { C(240, 208, 80), C(60, 52, 46) }, 5430, FABRIC)
	drift2(m, 14, { V1, V2, V3 }, 26, 5420, nil, 0.5)
end

function Sakura.plants.Peony(m)
	local STEMC, STEM_D = C(88, 130, 66), C(62, 100, 52)
	local LEAF2, LEAF2_D, LEAF2_B = C(74, 138, 66), C(50, 106, 54), C(112, 160, 88)
	local PET, PET_D, PET_L, HEART = C(238, 128, 168), C(214, 88, 140), C(250, 196, 216), C(250, 232, 160)
	mound(m, 10, C(96, 82, 62), C(76, 66, 50), GRASS)
	ring(m, Vector3.new(0, soilY(10, 5.4), 0), 5.4, 12, 2.8, { C(104, 148, 76), C(78, 118, 62) }, 5501, GRASS, 0.6, 0.5)
	ring(m, Vector3.new(0, soilY(10, 8.6), 0), 8.6, 10, 2.2, { C(126, 116, 96), C(96, 88, 72) }, 5502, SLATE, 0.4, 0.6)
	-- compound leaves first: a peony bush is mostly leaf
	for k = 0, many(9, 5) - 1 do
		local yaw = (k / 9) * math.pi * 2 + 0.2
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local hub = dir * 9 + Vector3.new(0, 12 + (k % 3) * 5, 0)
		tube(m, { Vector3.new(0, 3, 0), dir * 4 + Vector3.new(0, hub.Y * 0.6, 0), hub }, 2.6, 1.6, STEMC, STEM_D, GRASS)
		for l = -1, 1 do
			local ly = yaw + l * 0.66
			local pts = arc(hub, ly, 13, 3.4, 6.4, 3, 0)
			tube(m, pts, 1.2, 0.7, STEM_D, STEMC, GRASS)
			blade(m, pts, 7.4, 18, (l == 0) and LEAF2 or LEAF2_D, LEAF2_D, LEAF2_B, GRASS)
			-- lateral veins running out to the edge of each leaflet
			local side = Vector3.new(-math.sin(ly), 0, math.cos(ly))
			for vi = 1, many(3, 1) do
				local p = pts[vi + 1]
				for s = -1, 1, 2 do
					vein(m, p + Vector3.new(0, 0.6, 0), p + side * (s * 3.6) + Vector3.new(0, 0.2, 0), 0.42, LEAF2_D, GRASS)
				end
			end
		end
	end
	-- three blooms, each a deep bowl of ruffled petals in four ranks
	local blooms = { { 0, 0, 34, 1.15 }, { -13, 9, 26, 0.9 }, { 11, -11, 22, 0.75 } }
	for bi, b in ipairs(blooms) do
		local bx, bz, h, s = b[1], b[2], b[3], b[4]
		tube(m, { Vector3.new(bx * 0.2, 3, bz * 0.2), Vector3.new(bx * 0.7, h * 0.6, bz * 0.7), Vector3.new(bx, h, bz) },
			3.4 * s, 2.2 * s, STEMC, STEM_D, GRASS)
		-- Each bowl faces OUT along its own stem and up, yaw outside the
		-- pitch. The old frame pitched every flower toward -Z: from the
		-- viewer's side all three showed their calyx.
		local byaw = (bx == 0 and bz == 0) and math.pi / 2 or math.atan2(bz, bx)
		local face = CFrame.new(bx, h, bz) * CFrame.Angles(0, math.pi / 2 - byaw, 0) * CFrame.Angles(math.rad(44 + bi * 6), 0, 0)
		-- the calyx sits BEHIND the bowl, a green cup below the guard petals,
		-- not fanned out through them: five sepals turned down, and the
		-- receptacle they meet in
		for k = 0, 4 do
			local a = (k / 5) * math.pi * 2
			part(m, BALL, Vector3.new(4.4 * s, 1.2, 6.0 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -2.6 * s, -3.4 * s) * CFrame.Angles(math.rad(-30), 0, 0), LEAF2_D, GRASS)
		end
		part(m, BALL, Vector3.new(5.0 * s, 3.0 * s, 5.0 * s), face * CFrame.new(0, -2.4 * s, 0), LEAF2_D, GRASS)
		-- guard petals: the outermost rank always hangs, and without it the
		-- flower sits on its calyx like a lid
		for k = 0, many(9, 4) - 1 do
			local a = (k / 9) * math.pi * 2 + 0.2
			part(m, BALL, Vector3.new(9.4 * s, 1.4, 17 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -1.2 * s, -8.4 * s) * CFrame.Angles(math.rad(18), 0, 0),
				(k % 2 == 0) and PET_D or PET, FABRIC)
		end
		for rank = 0, 3 do
			local n = many(12 - rank * 2, 5)
			local ln = (15 - rank * 3.0) * s
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + rank * 0.42
				local tilt = math.rad(-8 - rank * 15)
				local pf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, rank * 1.2 * s, -ln * 0.52) * CFrame.Angles(tilt, 0, 0)
				part(m, BALL, Vector3.new((8.4 - rank * 1.4) * s, 1.5, ln), pf,
					(rank == 0) and PET_L or ((k % 2 == 0) and PET or PET_D), FABRIC)
				-- the ruffle: a smaller lobe riding on the petal edge
				part(m, BALL, Vector3.new((5.4 - rank) * s, 1.0, ln * 0.5),
					pf * CFrame.new(0, 0.8, -ln * 0.34), PET_L, FABRIC)
				if rank == 0 then
					vein(m, (pf * CFrame.new(0, 0.9, ln * 0.34)).Position, (pf * CFrame.new(0, 0.9, -ln * 0.4)).Position, 0.5 * s, PET_D, FABRIC)
				end
			end
		end
		part(m, BALL, Vector3.new(5.4 * s, 3.4 * s, 5.4 * s), face * CFrame.new(0, 5.4 * s, 0), HEART, FABRIC)
		for k = 0, many(10, 4) - 1 do
			local a = (k / 10) * math.pi * 2
			local sf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 4.4 * s, -2.2 * s) * CFrame.Angles(math.rad(-46), 0, 0)
			part(m, BALL, Vector3.new(1.0, 1.0, 4.4 * s), sf, HEART, FABRIC)
			part(m, BALL, Vector3.new(1.6, 1.6, 1.6), sf * CFrame.new(0, 0, -2.2 * s), C(252, 226, 130), FABRIC)
		end
	end
	-- one bud tight, one splitting: a peony bush is never all at one stage
	for _, b in ipairs({ { -9, -12, 24, 1.5, 0 }, { 14, 6, 20, 1.4, 0.7 } }) do
		local bx, bz, h, s, open = b[1], b[2], b[3], b[4], b[5]
		tube(m, { Vector3.new(bx * 0.2, 3, bz * 0.2), Vector3.new(bx * 0.7, h * 0.6, bz * 0.7), Vector3.new(bx, h, bz) },
			3.0, 2.0, STEMC, STEM_D, GRASS)
		bud(m, Vector3.new(bx, h + 3.4, bz), s, (open > 0) and PET or PET_D, PET_D, LEAF2_D, open)
		-- ants, which is what a peony bud always has on it
		speck(m, Vector3.new(bx, h + 4.4, bz), 3.4, 2.6, 4, 0.7, { C(46, 38, 36) }, 5520 + h, FABRIC)
	end
	speck(m, Vector3.new(0, 26, 0), 15, 9, 10, 0.9, { C(252, 240, 200), PET_L }, 5530, FABRIC)
	-- a ladybird on a leaf, and a snail on the soil: a peony bed is a busy place
	local lb = Vector3.new(-8.4, 14.6, 4.0)
	part(m, BALL, Vector3.new(1.9, 1.2, 2.3), CFrame.new(lb), C(214, 46, 40), FABRIC)
	part(m, BALL, Vector3.new(1.0, 0.9, 1.0), CFrame.new(lb + Vector3.new(0, 0.2, 1.2)), C(30, 28, 30), FABRIC)
	for _, o in ipairs({ { 0.5, 0.4 }, { -0.5, 0.4 }, { 0.4, -0.4 }, { -0.4, -0.4 } }) do
		part(m, BALL, Vector3.new(0.5, 0.3, 0.5), CFrame.new(lb + Vector3.new(o[1], 0.6, o[2])), C(30, 28, 30), FABRIC)
	end
	local sn = Vector3.new(7.6, soilY(10, 8.2) + 1.0, 4.4)
	part(m, BALL, Vector3.new(2.6, 2.4, 2.2), CFrame.new(sn) * CFrame.Angles(0, 0.6, math.rad(18)), C(176, 136, 88), FABRIC)
	part(m, BALL, Vector3.new(1.2, 0.8, 3.0), CFrame.new(sn + Vector3.new(0.6, -1.0, 1.2)) * CFrame.Angles(0, 0.4, 0), C(150, 150, 110), FABRIC)
	drift2(m, 11.5, { PET, PET_L, PET_D }, 20, 5510, 10)
end

function Sakura.plants.Lotus(m)
	local WATER, WATER_D = C(120, 176, 186), C(84, 140, 156)
	local PAD, PAD_D, PAD_L = C(72, 138, 82), C(48, 106, 62), C(120, 178, 108)
	local PET, PET_D, PET_L = C(250, 196, 214), C(232, 152, 184), C(254, 234, 240)
	local POD, SEEDC = C(146, 176, 96), C(90, 122, 62)
	local SOIL2, STONE = C(96, 90, 74), C(132, 128, 118)
	-- A basin, not a mound. Common.mound peaks at a third of its own radius,
	-- which pushed an island of soil up through the middle of the pool and
	-- buried every pad within twelve studs of the centre.
	part(m, BALL, Vector3.new(38, 6.0, 35), CFrame.new(0, 0.9, 0), SOIL2, SLATE)
	part(m, BALL, Vector3.new(28, 4.6, 26), CFrame.new(0, 1.2, 0), C(78, 72, 58), SLATE)
	ring(m, Vector3.new(0, 3.4, 0), 19.5, 22, 7.4, { SOIL2, C(78, 72, 58), STONE }, 5601, SLATE, 1.6, 0.62)
	ring(m, Vector3.new(0, 3.6, 0), 21.8, 16, 4.4, { STONE, C(150, 146, 136) }, 5602, SLATE, 1.0, 0.7)
	local water = part(m, CYL, Vector3.new(2.6, 40, 40), CFrame.new(0, 5.4, 0) * CFrame.Angles(0, 0, math.rad(90)), WATER, GLASS)
	water.Transparency, water.Reflectance = 0.42, 0.32
	part(m, CYL, Vector3.new(1.4, 43, 43), CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, math.rad(90)), WATER_D, SLATE)

	-- lily pads: a disc with a notch cut to the centre
	local r = Random.new(5610)
	for k = 0, many(11, 5) - 1 do
		local a = (k / 11) * math.pi * 2 + 0.3
		local d = r:NextNumber(8, 18)
		local at = Vector3.new(math.cos(a) * d, 6.8, math.sin(a) * d)
		local rad = r:NextNumber(7, 11)
		part(m, BALL, Vector3.new(rad * 2, 1.2, rad * 2), CFrame.new(at), (k % 2 == 0) and PAD or PAD_L, FABRIC)
		part(m, BALL, Vector3.new(rad * 1.5, 0.9, rad * 1.5), CFrame.new(at + Vector3.new(0, -0.6, 0)), PAD_D, FABRIC)
		-- the notch, and the radiating veins
		part(m, BALL, Vector3.new(rad * 0.6, 1.8, rad * 0.9),
			CFrame.new(at + Vector3.new(math.cos(a) * rad * 0.75, 0, math.sin(a) * rad * 0.75)) * CFrame.Angles(0, -a, 0), WATER, GLASS)
		for v = 0, many(7, 4) - 1 do
			local va = (v / 7) * math.pi * 2
			part(m, BALL, Vector3.new(0.9, 1.3, rad * 1.5),
				CFrame.new(at) * CFrame.Angles(0, -va, 0) * CFrame.new(0, 0.3, -rad * 0.5), PAD_D, FABRIC)
		end
		-- the rim of a pad turns up, and it is never a clean circle
		ring(m, at + Vector3.new(0, 0.3, 0), rad * 0.94, 9, 2.8, { PAD_L, PAD }, 5611 + k, FABRIC, 0.5, 0.42)
		-- water beading on the wax, which is the one thing everybody knows
		-- about a lily pad
		speck(m, at + Vector3.new(0, 1.1, 0), rad * 0.62, 0.2, 4, 1.2, { C(198, 230, 238) }, 5620 + k, GLASS)
	end
	-- three flowers: deep cups of pointed petals in three ranks
	local blooms = { { 0, 0, 24, 1.2 }, { -12, 8, 17, 0.9 }, { 10, -10, 14, 0.78 } }
	for bi, b in ipairs(blooms) do
		local bx, bz, h, s = b[1], b[2], b[3], b[4]
		tube(m, { Vector3.new(bx, 5, bz), Vector3.new(bx, h, bz) }, 2.6 * s, 2.0 * s, PAD_D, PAD, GRASS)
		-- a lotus stem is covered in fine prickles, and a ripple where it
		-- breaks the surface
		for pk = 1, many(5, 2) do
			local t = pk / 6
			local pa = pk * 2.3
			part(m, BALL, Vector3.new(0.7, 0.7, 0.7),
				CFrame.new(bx + math.cos(pa) * 1.4 * s, 7 + t * (h - 8), bz + math.sin(pa) * 1.4 * s), PAD_D, GRASS)
		end
		local rip = part(m, CYL, Vector3.new(0.4, 9 * s, 9 * s), CFrame.new(bx, 6.7, bz) * CFrame.Angles(0, 0, math.rad(90)), PAD_L, GLASS)
		rip.Transparency = 0.62
		-- The cup opens UPWARD, leaning a little toward whoever looks: yaw
		-- outside the pitch, normal on local +Y. Pitched -84 it lay on its
		-- side facing away, a fan of petals with the pod out of sight.
		local byaw = (bx == 0 and bz == 0) and math.pi / 2 or math.atan2(bz, bx)
		local face = CFrame.new(bx, h, bz) * CFrame.Angles(0, math.pi / 2 - byaw, 0) * CFrame.Angles(math.rad(22 + bi * 5), 0, 0)
		for rank = 0, 3 do
			local n = many(11 - rank * 2, 5)
			-- three quarters of the second-pass petal: seventeen studs of
			-- petal on a stem this size was a parasol, not a lotus
			local ln = (12.5 - rank * 2.2) * s
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + rank * 0.4
				-- positive pitch lifts the tip toward the normal: the outer rank
				-- lies nearly flat, each rank inside it cups harder
				local pf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, rank * 1.2 * s, -ln * 0.5)
					* CFrame.Angles(math.rad(6 + rank * 15), 0, 0)
				part(m, BALL, Vector3.new(5.0 * s - rank * 0.7, 1.3, ln), pf,
					(rank == 2) and PET_L or ((k % 2 == 0) and PET or PET_D), FABRIC)
				-- the darker rib down a lotus petal, and the flush at its tip
				if rank <= 1 then
					vein(m, (pf * CFrame.new(0, 0.75, ln * 0.36)).Position, (pf * CFrame.new(0, 0.75, -ln * 0.42)).Position, 0.45, PET_D, FABRIC)
					part(m, BALL, Vector3.new(1.8 * s, 0.9, 2.6 * s), pf * CFrame.new(0, 0.3, -ln * 0.44), PET_D, FABRIC)
				end
			end
		end
		-- A clean heart: a yellow boss with a crown of stamens round it, no
		-- green pod. The owner read the pod as a shower head in the flower.
		part(m, BALL, Vector3.new(4.4 * s, 3.0 * s, 4.4 * s), face * CFrame.new(0, 1.6 * s, 0), C(250, 214, 110), FABRIC)
		part(m, BALL, Vector3.new(2.6 * s, 2.0 * s, 2.6 * s), face * CFrame.new(0, 2.8 * s, 0), C(252, 236, 160), FABRIC)
		for k = 0, many(16, 8) - 1 do
			local a = (k / 16) * math.pi * 2 + 0.3
			local sf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 1.4 * s, -2.6 * s) * CFrame.Angles(math.rad(48), 0, 0)
			part(m, BALL, Vector3.new(0.7, 0.7, 3.6 * s), sf, C(250, 226, 140), FABRIC)
			part(m, BALL, Vector3.new(1.1, 1.1, 1.1), sf * CFrame.new(0, 0, -1.9 * s), C(255, 240, 176), FABRIC)
		end
		for k = 0, many(8, 4) - 1 do
			local a = (k / 8) * math.pi * 2 + 0.7
			local sf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 2.4 * s, -1.4 * s) * CFrame.Angles(math.rad(64), 0, 0)
			part(m, BALL, Vector3.new(0.6, 0.6, 2.6 * s), sf, C(250, 226, 140), FABRIC)
			part(m, BALL, Vector3.new(0.9, 0.9, 0.9), sf * CFrame.new(0, 0, -1.4 * s), C(255, 240, 176), FABRIC)
		end
	end
	-- pads held up on their own stems, clear of the water
	for k = 1, many(3, 1) do
		local a = k * 2.1 + 0.6
		local d = 11 + k
		local at = Vector3.new(math.cos(a) * d, 14 + k * 1.6, math.sin(a) * d)
		tube(m, { Vector3.new(at.X, 5, at.Z), at }, 2.0, 1.4, PAD_D, PAD, GRASS)
		part(m, BALL, Vector3.new(13, 1.4, 13), CFrame.new(at) * CFrame.Angles(math.rad(-8), 0, math.rad(6)), PAD, FABRIC)
		part(m, BALL, Vector3.new(9, 1.0, 9), CFrame.new(at + Vector3.new(0, -0.7, 0)), PAD_D, FABRIC)
		for v = 0, many(7, 4) - 1 do
			local va = (v / 7) * math.pi * 2
			part(m, BALL, Vector3.new(0.9, 1.2, 9.4), CFrame.new(at) * CFrame.Angles(0, -va, 0) * CFrame.new(0, 0.5, -3.2), PAD_D, FABRIC)
		end
	end
	-- Reeds and cattails at the edge of the pool, so the water has a bank.
	-- Thin stems leaning off the vertical with two or three narrow leaves
	-- each — the second pass ran the broad `blade` up them, and the bank
	-- was a hedge of fat green paddles.
	local REED, REED_D, REED_L = C(96, 148, 74), C(66, 112, 58), C(150, 190, 108)
	for k = 0, many(14, 7) - 1 do
		local a = (k / 14) * math.pi * 2 + 0.2 + r:NextNumber(-0.12, 0.12)
		local d = r:NextNumber(16.5, 19.5)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(14, 26)
		local lean = Vector3.new(math.cos(a + r:NextNumber(-0.8, 0.8)), 0, math.sin(a + r:NextNumber(-0.8, 0.8))) * r:NextNumber(0.06, 0.16)
		local base = Vector3.new(x, 4.6, z)
		local top = base + Vector3.new(0, h, 0) + lean * h
		tube(m, { base, base:Lerp(top, 0.5), top }, 1.3, 0.5, REED_D, REED, GRASS)
		-- two or three leaves, narrow, standing off the stem and arching over
		for l = 1, many(3, 2) do
			local la = a + l * 2.1 + k
			local from = base:Lerp(top, 0.25 + l * 0.18)
			local ldir = Vector3.new(math.cos(la), 1.0 + l * 0.25, math.sin(la)).Unit
			local ll = 8 + l * 2
			part(m, BALL, Vector3.new(1.4, 0.55, ll), CFrame.lookAt(from + ldir * (ll * 0.5), from + ldir * ll),
				(l % 2 == 0) and REED or REED_L, GRASS)
			part(m, BALL, Vector3.new(0.9, 0.5, ll * 0.5), CFrame.lookAt(from + ldir * (ll * 0.95), from + ldir * (ll * 1.3)) * CFrame.Angles(math.rad(-14), 0, 0),
				REED_D, GRASS)
		end
		-- every third stem is a cattail: the brown sausage and the spike above it
		if k % 3 == 0 then
			part(m, CYL, Vector3.new(6.0, 2.2, 2.2), CFrame.new(top + Vector3.new(0, -2.0, 0)) * CFrame.Angles(0, 0, math.rad(90)), C(112, 78, 52), FABRIC)
			part(m, BALL, Vector3.new(2.4, 2.4, 2.4), CFrame.new(top + Vector3.new(0, 1.0, 0)), C(112, 78, 52), FABRIC)
			part(m, BALL, Vector3.new(2.4, 2.4, 2.4), CFrame.new(top + Vector3.new(0, -5.0, 0)), C(96, 66, 44), FABRIC)
			part(m, BALL, Vector3.new(0.8, 3.4, 0.8), CFrame.new(top + Vector3.new(0, 3.6, 0)), C(190, 176, 130), FABRIC)
		end
	end
	-- a bank of low grass tufts between the reeds
	for k = 1, many(8, 4) do
		local a = k * 0.8 + 0.4
		local d = r:NextNumber(17, 20)
		tuft(m, Vector3.new(math.cos(a) * d, 4.6, math.sin(a) * d), Vector3.new(0, 1, 0), 5, 4.4, 0.6, 0.7, { REED, REED_L, REED_D }, 5660 + k, GRASS)
	end
	-- koi under the surface: two fish, orange and white, the one thing every
	-- lotus pond in every garden has in it
	for k, koi in ipairs({ { -6, -13, 0.6, C(236, 120, 40) }, { 9, 12, 3.6, C(240, 236, 226) } }) do
		local kcf = CFrame.new(koi[1], 5.0, koi[2]) * CFrame.Angles(0, koi[3], 0)
		part(m, BALL, Vector3.new(7.4, 2.2, 2.8), kcf, koi[4], FABRIC)
		part(m, BALL, Vector3.new(3.0, 1.4, 2.2), kcf * CFrame.new(-4.4, 0, 0) * CFrame.Angles(0, 0.4, 0), koi[4], FABRIC)
		part(m, BALL, Vector3.new(2.8, 1.6, 1.6), kcf * CFrame.new(1.2, 0.4, 0.6), (k == 1) and C(240, 236, 226) or C(236, 120, 40), FABRIC)
		part(m, BALL, Vector3.new(1.4, 0.4, 2.4), kcf * CFrame.new(0.6, 1.1, 0), koi[4], FABRIC)
	end
	-- a frog on the biggest pad, and a dragonfly over the water
	local frog = Vector3.new(math.cos(0.3) * 11, 7.8, math.sin(0.3) * 11)
	part(m, BALL, Vector3.new(3.4, 2.2, 3.8), CFrame.new(frog), C(96, 158, 72), FABRIC)
	part(m, BALL, Vector3.new(2.6, 1.6, 2.2), CFrame.new(frog + Vector3.new(0, 1.0, 1.4)), C(112, 172, 84), FABRIC)
	for sd = -1, 1, 2 do
		part(m, BALL, Vector3.new(0.9, 0.9, 0.9), CFrame.new(frog + Vector3.new(sd * 0.9, 1.9, 1.8)), C(250, 232, 120), FABRIC)
		part(m, BALL, Vector3.new(0.5, 0.5, 0.5), CFrame.new(frog + Vector3.new(sd * 0.9, 1.9, 2.2)), C(30, 30, 30), FABRIC)
		part(m, BALL, Vector3.new(1.4, 0.9, 2.6), CFrame.new(frog + Vector3.new(sd * 2.0, 0.2, -0.6)) * CFrame.Angles(0, sd * 0.5, 0), C(80, 138, 62), FABRIC)
	end
	local dfly = Vector3.new(4, 16, 9)
	part(m, BALL, Vector3.new(0.7, 0.7, 5.4), CFrame.new(dfly) * CFrame.Angles(0, 0.8, 0), C(60, 120, 200), FABRIC)
	part(m, BALL, Vector3.new(1.1, 1.0, 1.1), CFrame.new(dfly) * CFrame.new(0, 0, -2.4) * CFrame.Angles(0, 0.8, 0), C(50, 100, 180), FABRIC)
	for sd = -1, 1, 2 do
		for w = 0, 1 do
			local wing = part(m, BALL, Vector3.new(4.4, 0.15, 1.3), CFrame.new(dfly) * CFrame.Angles(0, 0.8, 0) * CFrame.new(sd * 2.4, 0.3, -1.0 + w * 1.4) * CFrame.Angles(0, sd * 0.2, 0), C(226, 236, 248), GLASS)
			wing.Transparency = 0.4
		end
	end

	-- two buds, one tight and one splitting, on their own stems
	for _, b in ipairs({ { 14, 9, 21, 0 }, { -8, -14, 17, 0.6 } }) do
		local bx, bz, h, open = b[1], b[2], b[3], b[4]
		tube(m, { Vector3.new(bx, 5, bz), Vector3.new(bx, h, bz) }, 2.2, 1.6, PAD_D, PAD, GRASS)
		for k = 0, many(6, 4) - 1 do
			local a = (k / 6) * math.pi * 2
			local rr = 2.2 + open * 2.0
			part(m, BALL, Vector3.new(3.4, 11, 3.4),
				CFrame.new(bx + math.cos(a) * rr, h + 4, bz + math.sin(a) * rr)
					* CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(-(6 + open * 30))),
				(k % 2 == 0) and PET or PET_D, FABRIC)
		end
		part(m, BALL, Vector3.new(3.0, 6.4, 3.0), CFrame.new(bx, h + 2.4, bz), PET_D, FABRIC)
	end
	-- petals already on the water, and midges over it
	ring(m, Vector3.new(0, 6.9, 0), 14.0, 10, 3.0, { PET, PET_L, PET_D }, 5640, FABRIC, 0.2, 0.22)
	speck(m, Vector3.new(0, 12, 0), 17, 6, 12, 0.8, { C(60, 56, 50), C(220, 226, 214) }, 5650, FABRIC)
end

function Sakura.plants.BonsaiPine(m)
	-- A black pine bonsai the way the pictures have it: a shallow unglazed
	-- oval tray, a thick trunk that tapers hard and leans through one S,
	-- roots flaring over the soil, and the foliage in CLOUDS — flat-bottomed,
	-- domed on top, each on its own branch with sky between them, the
	-- lowest the widest and the apex the smallest. The last version had the
	-- parts but the pads were discs with needles scattered on them.
	local POT, POT_D, POT_L, SOIL2 = C(112, 78, 60), C(78, 54, 42), C(138, 100, 78), C(66, 56, 46)
	local BARK, BARK_D, BARK_L, DEAD = C(104, 82, 66), C(70, 54, 42), C(134, 108, 84), C(214, 206, 188)
	local NEEDLE, NEEDLE_D, NEEDLE_L = C(46, 104, 60), C(30, 74, 46), C(84, 142, 78)
	local MOSS, STONE = C(96, 148, 76), C(126, 122, 114)
	-- the tray: two courses, a lip rolled out over the top, four cloud feet
	local RIM = 7.4
	part(m, BALL, Vector3.new(44, 4.4, 30), CFrame.new(0, 3.0, 0), POT, SLATE)
	part(m, BALL, Vector3.new(45, 3.4, 31), CFrame.new(0, 5.4, 0), POT_D, SLATE)
	part(m, BALL, Vector3.new(47, 2.2, 33), CFrame.new(0, RIM - 0.4, 0), POT_L, SLATE)
	part(m, BALL, Vector3.new(41, 2.0, 27), CFrame.new(0, RIM + 0.2, 0), SOIL2, SLATE)
	for _, fx in ipairs({ -16, 16 }) do
		for _, fz in ipairs({ -10, 10 }) do
			part(m, BALL, Vector3.new(6.4, 3.4, 5.4), CFrame.new(fx, 1.5, fz), POT_D, SLATE)
		end
	end
	-- the surface: moss in cushions, grit, one accent stone, a tuft
	local r = Random.new(5710)
	for _ = 1, many(16, 6) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 15)
		part(m, BALL, Vector3.new(r:NextNumber(4, 8), 1.8, r:NextNumber(3.4, 6.4)),
			CFrame.new(math.cos(a) * d, RIM + 1.0, math.sin(a) * d * 0.62), (r:NextNumber() > 0.7) and C(120, 170, 90) or MOSS, GRASS)
	end
	ring(m, Vector3.new(0, RIM + 1.2, 0), 15.0, 14, 2.0, { STONE, C(150, 146, 136), SOIL2 }, 5711, SLATE, 0.3, 0.6)
	part(m, BALL, Vector3.new(7.4, 5.2, 6.0), CFrame.new(13, RIM + 2.8, -5) * CFrame.Angles(0, 0.6, math.rad(9)), STONE, SLATE)
	part(m, BALL, Vector3.new(5.0, 2.6, 4.0), CFrame.new(15.0, RIM + 3.6, -3.6) * CFrame.Angles(0, 0.9, math.rad(-12)), C(150, 146, 136), SLATE)
	tuft(m, Vector3.new(-14, RIM + 1.0, 6), Vector3.new(0.2, 1, 0.1), 8, 5.4, 0.7, 0.5, { MOSS, C(120, 170, 90) }, 5713, GRASS)

	-- THE TRUNK: thick at the base, tapering to a finger at the apex, one
	-- confident S leaning left then right. Points of the spine, then the
	-- taper as a tube, then bark plates over it.
	local Y = RIM + 0.6
	local spine = {
		Vector3.new(0, Y, 0), Vector3.new(-3.4, Y + 7, 1.4), Vector3.new(-7.4, Y + 15, 1.0),
		Vector3.new(-6.4, Y + 23, -2.0), Vector3.new(-1.4, Y + 30, -3.0), Vector3.new(3.4, Y + 36, -1.2), Vector3.new(5.4, Y + 41, 0.4),
	}
	tube(m, spine, 12.4, 3.2, BARK, BARK_D, WOOD)
	local function trunkAt(t)
		local f = t * 6
		local i = math.clamp(math.floor(f), 0, 5)
		return spine[i + 1]:Lerp(spine[i + 2], f - i), (12.4 + (3.2 - 12.4) * t) * 0.5
	end
	-- bark in plates, the fissures between them dark: the age of the tree
	local br = Random.new(5712)
	for k = 1, many(18, 7) do
		local t = br:NextNumber(0.04, 0.9)
		local a = br:NextNumber(0, math.pi * 2)
		local c, w = trunkAt(t)
		local c2, w2 = trunkAt(math.min(0.95, t + 0.1))
		part(m, BALL, Vector3.new(br:NextNumber(2.6, 4.4), br:NextNumber(3.0, 5.0), br:NextNumber(1.6, 2.4)),
			CFrame.new(c + Vector3.new(math.cos(a) * w * 0.9, 0, math.sin(a) * w * 0.9)) * CFrame.Angles(0, -a, br:NextNumber(-0.2, 0.2)),
			(k % 3 == 0) and BARK_L or BARK, WOOD)
		vein(m, c + Vector3.new(math.cos(a + 0.4) * w, 0, math.sin(a + 0.4) * w), c2 + Vector3.new(math.cos(a + 0.5) * w2, 0, math.sin(a + 0.5) * w2), 0.9, BARK_D, WOOD)
	end
	-- nebari: roots flaring out of the base over the soil in every direction
	for k = 0, many(8, 5) - 1 do
		local a = (k / 8) * math.pi * 2 + 0.2
		local d = Vector3.new(math.cos(a), 0, math.sin(a) * 0.7)
		tube(m, { Vector3.new(0, Y + 2.4, 0), d * 5.4 + Vector3.new(0, Y + 0.6, 0), d * (9 + (k % 2) * 3) + Vector3.new(0, Y - 0.2, 0) },
			4.6, 1.4, (k % 2 == 0) and BARK or BARK_D, BARK_D, WOOD)
	end
	-- shari: a strip of bleached deadwood up the front of the trunk, and a
	-- jin, a dead branch peeled white, off the second bend
	for i = 1, 3 do
		local c, w = trunkAt(0.15 + i * 0.12)
		part(m, BALL, Vector3.new(2.4, 6.0, 1.4), CFrame.new(c + Vector3.new(0.6, 0, w * 0.96)) * CFrame.Angles(0, 0, math.rad(-8)), DEAD, WOOD)
	end
	tube(m, { spine[3], spine[3] + Vector3.new(-6, 2.4, 4), spine[3] + Vector3.new(-11, 3.4, 7) }, 2.6, 0.8, DEAD, C(190, 182, 164), WOOD)

	-- THE CLOUDS. A pad is a lens: a dark flat underside, two lighter domes
	-- over it, and a fringe of needle tufts standing up and out round the
	-- rim so the edge is ragged the way a pine's is.
	local function cloud(cx, cy, cz, rx, rz, seed)
		local cr = Random.new(seed)
		part(m, BALL, Vector3.new(rx * 2, 2.2, rz * 2), CFrame.new(cx, cy, cz), NEEDLE_D, GRASS)
		part(m, BALL, Vector3.new(rx * 1.8, 3.4, rz * 1.8), CFrame.new(cx + cr:NextNumber(-0.6, 0.6), cy + 1.4, cz), NEEDLE, GRASS)
		part(m, BALL, Vector3.new(rx * 1.2, 3.0, rz * 1.2), CFrame.new(cx + rx * 0.2, cy + 2.8, cz - rz * 0.15), NEEDLE_L, GRASS)
		part(m, BALL, Vector3.new(rx * 0.9, 2.6, rz * 0.9), CFrame.new(cx - rx * 0.3, cy + 2.6, cz + rz * 0.2), NEEDLE, GRASS)
		local n = many(math.floor(rx * 1.4), 6)
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + cr:NextNumber(-0.2, 0.2)
			local at = Vector3.new(cx + math.cos(a) * rx * 0.86, cy + 1.2 + cr:NextNumber(0, 1.2), cz + math.sin(a) * rz * 0.86)
			local dir = Vector3.new(math.cos(a), 0.9 + cr:NextNumber(0, 0.6), math.sin(a))
			tuft(m, at, dir, 5, 3.4 + cr:NextNumber(0, 1.2), 0.45, 0.55, { NEEDLE, NEEDLE_L, NEEDLE_D }, seed + k, GRASS)
		end
		for k = 1, many(6, 3) do
			local a = cr:NextNumber(0, math.pi * 2)
			local at = Vector3.new(cx + math.cos(a) * rx * cr:NextNumber(0.1, 0.6), cy + 3.6, cz + math.sin(a) * rz * cr:NextNumber(0.1, 0.6))
			tuft(m, at, Vector3.new(cr:NextNumber(-0.3, 0.3), 1, cr:NextNumber(-0.3, 0.3)), 4, 3.0, 0.4, 0.5, { NEEDLE_L, NEEDLE }, seed + 40 + k, GRASS)
		end
		-- candles: the pale new shoots standing up out of the cloud
		for k = 1, many(3, 2) do
			local a = cr:NextNumber(0, math.pi * 2)
			part(m, BALL, Vector3.new(1.4, 3.6, 1.4), CFrame.new(cx + math.cos(a) * rx * 0.4, cy + 4.6, cz + math.sin(a) * rz * 0.4), C(178, 200, 130), GRASS)
		end
	end
	-- branches alternate left, right, back, and shorten toward the apex
	local pads = {
		{ t = 0.22, dx = -15, dy = 1.5, dz = 4, rx = 9.4, rz = 7.4 },
		{ t = 0.38, dx = 12, dy = 2.5, dz = -3, rx = 8.0, rz = 6.4 },
		{ t = 0.50, dx = -4, dy = 3.0, dz = -10, rx = 6.4, rz = 5.4 },
		{ t = 0.62, dx = -11, dy = 4.0, dz = 1, rx = 6.6, rz = 5.2 },
		{ t = 0.76, dx = 9, dy = 3.4, dz = 5, rx = 5.6, rz = 4.6 },
		{ t = 0.88, dx = -5, dy = 3.4, dz = -4, rx = 4.6, rz = 3.8 },
	}
	for i, pd in ipairs(pads) do
		local from, w = trunkAt(pd.t)
		local to = from + Vector3.new(pd.dx, pd.dy, pd.dz)
		local mid = from:Lerp(to, 0.5) + Vector3.new(0, -1.2, 0)
		tube(m, { from, mid, to }, w * 0.9, 1.6, BARK, BARK_D, WOOD)
		cloud(to.X, to.Y + 0.8, to.Z, pd.rx, pd.rz, 5720 + i * 17)
		-- a cone under every other cloud
		if i % 2 == 0 then
			local at = to + Vector3.new(pd.rx * 0.3, -2.6, -pd.rz * 0.3)
			tube(m, { at + Vector3.new(0, 2.4, 0), at }, 0.8, 0.7, BARK_D, BARK, WOOD)
			part(m, BALL, Vector3.new(2.6, 4.0, 2.6), CFrame.new(at), C(112, 86, 58), WOOD)
			ring(m, at, 1.4, 6, 1.6, { C(140, 112, 76), C(96, 72, 48) }, 5740 + i, WOOD, 1.0, 0.7)
		end
	end
	-- the apex: the smallest cloud, right on top of the trunk
	local top = spine[7]
	cloud(top.X, top.Y + 1.0, top.Z, 4.4, 3.6, 5790)
	-- shed needles on the soil, the way they gather round a pot
	ring(m, Vector3.new(0, RIM + 1.4, 0), 12.0, 12, 2.2, { C(150, 118, 72), C(120, 92, 58) }, 5750, FABRIC, 0.2, 0.28)
end

function Sakura.plants.GoldenSakura(m)
	-- rarest of the biome: the same tree, but every part of it turned up
	local BARK, BARK_D = C(78, 58, 52), C(52, 36, 34)
	local GOLD, GOLD_D, GOLD_L = C(232, 188, 96), C(176, 132, 52), C(250, 224, 158)
	local PET, PET_D, PET_L = C(250, 210, 224), C(232, 172, 200), C(255, 240, 246)
	local FLAME = C(255, 216, 140)
	mound(m, 11, C(104, 148, 82), C(84, 124, 68), GRASS)
	ring(m, Vector3.new(0, soilY(11, 5.8), 0), 5.8, 12, 3.2, { C(118, 166, 88), C(88, 132, 70), GOLD_L }, 5801, GRASS, 0.9, 0.5)
	ring(m, Vector3.new(0, soilY(11, 9.4), 0), 9.4, 12, 2.4, { GOLD_D, C(126, 118, 100) }, 5802, METAL, 0.4, 0.6)
	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 1.6) * 10, 3 + t * 30, math.sin(t * 0.8) * 5)
	end
	tube(m, spine, 14, 7.4, BARK, BARK_D, WOOD)
	-- gold bands wrapped round the trunk, thinning as they climb
	for i = 2, 9 do
		local d = 14 + (7.4 - 14) * ((i - 1) / 8)
		part(m, BALL, Vector3.new(d + 2.2, 2.4, d + 2.2), CFrame.new(spine[i]), (i % 2 == 0) and GOLD or GOLD_D, METAL)
	end
	-- gold run into the fissures between the bands, the way a repair is filled
	local br = Random.new(5803)
	for k = 1, many(16, 5) do
		local i = 1 + (k % 7)
		local d = (14 + (7.4 - 14) * ((i - 1) / 8)) * 0.5
		local a = br:NextNumber(0, math.pi * 2)
		local off = Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		vein(m, spine[i] + off, spine[i + 1] + off * 0.92, br:NextNumber(0.8, 1.6), (k % 2 == 0) and GOLD_D or BARK_D, METAL)
	end
	for k = 0, many(6, 3) - 1 do
		local a = (k / 6) * math.pi * 2 + 0.4
		tube(m, { Vector3.new(0, 5, 0), Vector3.new(math.cos(a) * 9.0, soilY(11, 9.0), math.sin(a) * 7.6) }, 4.6, 1.8, BARK, GOLD_D, WOOD)
	end
	-- the shimenawa: a straw rope round the trunk with paper zigzags hanging
	-- off it, the mark of a sacred tree. Twelve strands, radius following
	-- the taper at that height
	local ropeY = 13.5
	local ri = 1 + math.floor((ropeY - 3) / 30 * 8)
	local rc = spine[ri]:Lerp(spine[ri + 1], ((ropeY - 3) / 30 * 8) % 1)
	local rrad = (14 + (7.4 - 14) * ((ropeY - 3) / 30)) * 0.5 + 1.2
	for k = 0, 13 do
		local a = (k / 14) * math.pi * 2
		part(m, BALL, Vector3.new(3.0, 2.6, 3.2), CFrame.new(rc + Vector3.new(math.cos(a) * rrad, math.sin(a * 3) * 0.3, math.sin(a) * rrad)) * CFrame.Angles(0, -a, math.rad(30)),
			(k % 2 == 0) and C(214, 186, 120) or C(186, 156, 96), FABRIC)
	end
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.4
		local at = rc + Vector3.new(math.cos(a) * (rrad + 0.8), -2.6, math.sin(a) * (rrad + 0.8))
		part(m, BLOCK, Vector3.new(2.2, 4.4, 0.4), CFrame.new(at) * CFrame.Angles(0, -a, math.rad(8)), C(250, 246, 236), FABRIC)
		part(m, BLOCK, Vector3.new(1.8, 2.6, 0.4), CFrame.new(at + Vector3.new(math.cos(a) * 0.3, -3.2, math.sin(a) * 0.3)) * CFrame.Angles(0, -a, math.rad(-10)), C(250, 246, 236), FABRIC)
	end
	local fork = spine[9]
	local ends, mids = {}, {}
	for k = 0, 6 do
		local a = (k / 7) * math.pi * 2 + 0.25
		local mid = fork + Vector3.new(math.cos(a) * 13, 10, math.sin(a) * 13)
		local tip = mid + Vector3.new(math.cos(a) * 14, 5, math.sin(a) * 14)
		tube(m, { fork, mid, tip }, 6.4, 2.6, BARK_D, GOLD_D, WOOD)
		ends[#ends + 1] = tip
		mids[#mids + 1] = mid
	end
	for i, tip in ipairs(ends) do
		foliage(m, tip + Vector3.new(0, 3, 0), 16, 5.4, { PET, PET_L, GOLD_L }, 5, 12, 5.4, 5.0, 5810 + i * 7, FABRIC)
	end
	foliage(m, Vector3.new(0, 54, 0), 23, 7, { PET, PET_L, GOLD_L }, 7, 22, 5.4, 5.0, 5830, FABRIC)
	for i, tip in ipairs(ends) do
		local a = ((i - 1) / 7) * math.pi * 2 + 0.25
		for j = 1, many(3, 1) do
			local ta = a + (j - 2) * 0.5
			local tt = tip + Vector3.new(math.cos(ta) * 7, 4 - j * 1.4, math.sin(ta) * 7)
			tube(m, { tip, tt }, 2.2, 1.1, BARK_D, GOLD_D, WOOD)
			ring(m, tt, 3.6, 5, 3.8, { PET, PET_L, GOLD_L }, 5860 + i * 5 + j, FABRIC, 1.4, 0.7)
		end
	end
	local r = Random.new(5840)
	for _ = 1, many(18, 6) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 0.9)
		local ce, rad = math.cos(e), r:NextNumber(25, 31)
		local at = Vector3.new(math.cos(a) * ce * rad, 48 + math.sin(e) * 13, math.sin(a) * ce * rad)
		local face = CFrame.lookAt(at, at + Vector3.new(math.cos(a) * 4, math.sin(e) * 2 - 1, math.sin(a) * 4))
		blossom(m, at, face, r:NextNumber(1.0, 1.5), (r:NextNumber() > 0.7) and GOLD_L or PET_L, PET_D, GOLD, true, GOLD_D)
	end
	for _ = 1, many(9, 3) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.4, 0.8)
		local ce, rad = math.cos(e), r:NextNumber(24, 29)
		bud(m, Vector3.new(math.cos(a) * ce * rad, 48 + math.sin(e) * 13, math.sin(a) * ce * rad),
			r:NextNumber(0.8, 1.1), GOLD_L, PET_D, GOLD_D, r:NextNumber(0, 0.7))
	end

	-- a paper lantern hung from a bough, the only light in the biome
	-- Two thirds of the second-pass lantern: at seventeen across it was the
	-- size of the crown's boughs and hung like a second trunk. Smaller, and
	-- carrying what a real chochin carries — the crest, the straps, a
	-- plaque, a knotted tassel — it reads as a lantern from further away.
	local bough = mids[1]
	local hang = bough + Vector3.new(0, -11, 0)
	tube(m, { bough, hang + Vector3.new(0, 5.4, 0) }, 1.1, 0.9, GOLD_D, GOLD_D, METAL)
	part(m, BALL, Vector3.new(2.2, 1.6, 2.2), CFrame.new(bough + Vector3.new(0, -0.6, 0)), GOLD, METAL)
	part(m, CYL, Vector3.new(2.0, 8.0, 8.0), CFrame.new(hang + Vector3.new(0, 5.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD_D, METAL)
	part(m, CYL, Vector3.new(1.2, 5.6, 5.6), CFrame.new(hang + Vector3.new(0, 6.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD, METAL)
	part(m, BALL, Vector3.new(2.6, 1.8, 2.6), CFrame.new(hang + Vector3.new(0, 7.4, 0)), GOLD, METAL)
	local LW = 11
	for i = 0, 5 do
		local t = i / 5
		local w = LW * math.sin((t * 0.82 + 0.16) * math.pi)
		local shell = part(m, BALL, Vector3.new(w, 2.4, w), CFrame.new(hang + Vector3.new(0, 3.2 - t * 9.0, 0)), C(250, 232, 208), FABRIC)
		shell.Transparency = 0.28
	end
	-- the ribs of the frame, seen through the paper, and the straps that
	-- cross them top to bottom
	for k = 0, many(8, 4) - 1 do
		local a = (k / 8) * math.pi * 2
		for i = 0, 2 do
			local w = LW * math.sin(((i * 0.4 + 0.2) * 0.82 + 0.16) * math.pi) * 0.52
			part(m, BALL, Vector3.new(0.8, 3.8, 0.8),
				CFrame.new(hang + Vector3.new(math.cos(a) * w, 1.8 - i * 3.0, math.sin(a) * w)) * CFrame.Angles(0, -a, math.rad(math.cos(a) * 4)),
				GOLD_D, METAL)
		end
	end
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2 + 0.5
		local hoop = part(m, CYL, Vector3.new(0.5, LW * 0.96, LW * 0.96), CFrame.new(hang + Vector3.new(0, 1.6 - k * 3.0, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD_D, METAL)
		hoop.Transparency = 0.15
	end
	-- the plaque: a red disc with the tree's mon on the side facing out
	part(m, CYL, Vector3.new(0.5, 4.6, 4.6), CFrame.new(hang + Vector3.new(0, -1.2, LW * 0.5)) * CFrame.Angles(0, math.rad(90), 0), C(196, 48, 44), FABRIC)
	part(m, CYL, Vector3.new(0.5, 2.2, 2.2), CFrame.new(hang + Vector3.new(0, -1.2, LW * 0.5 + 0.25)) * CFrame.Angles(0, math.rad(90), 0), GOLD, METAL)
	local flame = part(m, BALL, Vector3.new(5.4, 7.4, 5.4), CFrame.new(hang + Vector3.new(0, -1.4, 0)), FLAME, NEON)
	flame.Transparency = 0.3
	glow(flame, FLAME, 26, 1.6)
	part(m, CYL, Vector3.new(1.6, 6.6, 6.6), CFrame.new(hang + Vector3.new(0, -6.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD_D, METAL)
	-- the tassel: a knot, a skirt of cords, a bead at the end of each
	part(m, BALL, Vector3.new(2.6, 2.2, 2.6), CFrame.new(hang + Vector3.new(0, -7.8, 0)), C(196, 48, 44), FABRIC)
	for k = 0, many(8, 4) - 1 do
		local a = (k / 8) * math.pi * 2
		local cx, cz = math.cos(a) * 1.4, math.sin(a) * 1.4
		part(m, BALL, Vector3.new(0.8, 5.4, 0.8), CFrame.new(hang + Vector3.new(cx, -11.2, cz)) * CFrame.Angles(math.rad(math.sin(a) * 6), 0, math.rad(-math.cos(a) * 6)), GOLD, METAL)
		part(m, BALL, Vector3.new(1.0, 1.0, 1.0), CFrame.new(hang + Vector3.new(cx * 1.3, -14.0, cz * 1.3)), C(196, 48, 44), FABRIC)
	end
	-- prayer tags tied to the boughs, the way a shrine tree carries them
	for k = 1, many(4, 2) do
		local from = mids[(k % #mids) + 1]
		local at = from + Vector3.new(0, -7.4, 0)
		tube(m, { from, at + Vector3.new(0, 2.6, 0) }, 0.9, 0.7, GOLD_D, GOLD, METAL)
		part(m, BLOCK, Vector3.new(4.4, 5.4, 0.6), CFrame.new(at) * CFrame.Angles(0, k * 1.3, math.rad(6)), C(250, 240, 220), WOOD)
		part(m, BLOCK, Vector3.new(4.6, 1.2, 0.8), CFrame.new(at + Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, k * 1.3, 0), GOLD, METAL)
	end
	-- gold in the air. Slot 8 is the only place in this biome allowed to glow,
	-- and this is the whole reason it is the rare one.
	speck(m, Vector3.new(0, 40, 0), 26, 15, 16, 1.0, { C(255, 232, 170), C(255, 214, 120) }, 5870, NEON)
	petalfall(m, Vector3.new(0, 34, 0), 24, 13, 14, { PET, PET_L, GOLD_L }, 5872)
	drift2(m, 12.5, { PET, PET_L, GOLD_L }, 28, 5850, 11)
end

return Sakura
