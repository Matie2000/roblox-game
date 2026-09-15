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

-- CherryTree — растение луга. Строит в модель m; см. Kit и Common.
return function(m)
	local BARK, BARK_D, BARK_L = C(96, 68, 62), C(68, 46, 44), C(126, 96, 88)
	local PINK, PINK_D, PINK_L = C(238, 176, 200), C(214, 140, 176), C(250, 214, 228)
	local LEAF, LEAF_D, LEAF_L = C(96, 152, 82), C(66, 118, 62), C(138, 190, 104)
	local CH, CH_D, CH_L = C(198, 40, 62), C(150, 22, 46), C(232, 92, 104)
	local UNRIPE, UNRIPE_D = C(212, 186, 92), C(168, 146, 62)
	local POLLEN, MOSS, STONE = C(250, 226, 130), C(96, 158, 70), C(146, 144, 136)
	mound(m, 9, C(104, 152, 74), C(84, 130, 62), GRASS)

	-- the drift of spent blossom a cherry always stands in
	ring(m, Vector3.new(0, domeY(9, 4.2) - 0.7, 0), 4.2, 12, 2.2, { PINK_L, PINK, MOSS }, 1201, GRASS, 1.2, 0.4)
	ring(m, Vector3.new(0, domeY(9, 7.4) - 0.5, 0), 7.4, 14, 2.4, { PINK_L, PINK_D, LEAF_D }, 1202, GRASS, 0.5, 0.28)
	ring(m, Vector3.new(0, 1.0, 0), 10.4, 8, 2.2, { STONE, MOSS }, 1203, PEBBLE, 0.5, 0.7)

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
