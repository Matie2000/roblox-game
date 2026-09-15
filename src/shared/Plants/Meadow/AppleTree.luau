--!nonstrict
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, limb = Common.part, Common.limb
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC = Common.GRASS, Common.WOOD, Common.FABRIC
local PEBBLE, SLATE, METAL = Common.PEBBLE, Common.SLATE, Common.METAL
local GLASS, NEON, SAND = Common.GLASS, Common.NEON, Common.SAND
local domeY, leafy, blossom, berryCone = Kit.domeY, Kit.leafy, Kit.blossom, Kit.berryCone

-- AppleTree — растение луга. Строит в модель m; см. Kit и Common.
return function(m)
	local BARK, BARK_D, BARK_L = C(112, 82, 58), C(82, 58, 40), C(142, 108, 78)
	local FURROW = C(64, 44, 30)
	local LEAF, LEAF_D, LEAF_L = C(70, 142, 66), C(46, 108, 52), C(112, 176, 84)
	local RED, RED_D, RED_L = C(206, 54, 52), C(158, 30, 36), C(238, 108, 88)
	local UNRIPE, UNRIPE_D = C(152, 182, 78), C(112, 148, 58)
	local MOSS, LICHEN, STONE = C(96, 158, 70), C(164, 190, 152), C(146, 144, 136)
	local PET, PET_D, POLLEN = C(250, 240, 242), C(232, 198, 212), C(248, 216, 116)
	-- Насыпь ужата с 15 до 9: под деревом в 60 студов она читалась
	-- курганом, а на грядке съедала половину участка. Всё, что лежит
	-- на земле, пересчитано на новый радиус.
	mound(m, 9, C(104, 152, 74), C(84, 130, 62), GRASS)

	-- the ground under an orchard tree: turf at the collar, windfall leaves
	-- further out, stones half buried at the rim where the grass gives up
	ring(m, Vector3.new(0, domeY(9, 4.0) - 0.9, 0), 4.0, 11, 2.4, { MOSS, LEAF_D }, 1101, GRASS, 1.5, 0.65)
	ring(m, Vector3.new(0, domeY(9, 7.2) - 0.6, 0), 7.2, 13, 2.6, { LEAF, LEAF_D, C(172, 134, 64) }, 1102, GRASS, 0.5, 0.28)
	ring(m, Vector3.new(0, 1.0, 0), 10.4, 7, 2.4, { STONE, C(118, 116, 110) }, 1103, PEBBLE, 0.5, 0.7)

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
		part(m, BALL, Vector3.new(4.6 * w, 4.0 * w, 8.0 * w),
			CFrame.lookAt(Vector3.new(math.cos(a) * 3.8, 3.4, math.sin(a) * 3.8),
				Vector3.new(math.cos(a) * 9.5, 1.2, math.sin(a) * 9.5)), BARK_D, WOOD)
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
		local d = r:NextNumber(5.5, 8.5)
		local at = Vector3.new(math.cos(a) * d, domeY(9, d) + 2.6, math.sin(a) * d)
		fruit(m, at, 3.4, 3.2, 3.4, (k % 2 == 0) and RED or RED_D, C(132, 24, 30), RED_L, nil, nil)
		part(m, BALL, Vector3.new(3.4, 0.8, 5.0),
			CFrame.new(at + Vector3.new(2.4, -1.9, 1.6)) * CFrame.Angles(0, a, 0), LEAF_D, GRASS)
	end
	-- gnats over the crown
	speck(m, Vector3.new(0, 40, 0), 24, 10, 16, 0.8, { POLLEN, PET, LEAF_L }, 1160)
end
