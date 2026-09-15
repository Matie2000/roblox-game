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

-- WheatStalk — растение луга. Строит в модель m; см. Kit и Common.
return function(m)
	local STALKC, STALK_D, STALK_L = C(206, 184, 96), C(170, 146, 66), C(232, 214, 138)
	local GRAIN, GRAIN_D, GRAIN_L = C(226, 186, 78), C(186, 146, 48), C(246, 220, 130)
	-- Blades in ripe-straw tones, not spring green: the green ones sat on
	-- golden culms like a different plant. The ripe field is one colour
	-- family, blades a shade duller than the stems
	local BLADE, BLADE_D, RIB = C(196, 178, 94), C(158, 140, 70), C(140, 122, 54)
	local CHAFF, STONE = C(238, 220, 160), C(146, 144, 136)
	mound(m, 9, C(112, 96, 62), C(92, 78, 52), GRASS)
	-- straw litter at the foot, stones at the rim, chaff in the air
	ring(m, Vector3.new(0, domeY(9, 5.0) - 0.7, 0), 5.0, 12, 2.2, { STALK_D, BLADE_D, GRAIN_D }, 1501, GRASS, 1.0, 0.4)
	ring(m, Vector3.new(0, 1.0, 0), 10.2, 8, 2.0, { STONE, C(120, 118, 112) }, 1502, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 30, 0), 14, 14, 12, 0.7, { CHAFF, GRAIN_L, STALK_L }, 1503)

	-- Seven culms on a ring, not scattered at random: two ears seven studs
	-- wide inside a nine-stud circle cannot help crossing, and the random
	-- draw put three of them through one another. Each culm rises from the
	-- dome height at its own radius, so the foot sits IN the soil instead
	-- of on a flat plane three studs up, and leans outward, away from its
	-- neighbours
	local r = Random.new(1510)
	local stalks = many(7, 4)
	for k = 1, stalks do
		local a = (k / stalks) * math.pi * 2 + r:NextNumber(-0.2, 0.2)
		local d = (k == stalks) and 0 or r:NextNumber(4.2, 6.0)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(30, 42)
		local lean = (d > 0) and r:NextNumber(0.10, 0.22) or 0.04
		local y0 = domeY(9, d) - 0.6
		local spine = {}
		for i = 0, 5 do
			local t = i / 5
			spine[i + 1] = Vector3.new(x + math.cos(a) * lean * t * t * 14, y0 + t * h, z + math.sin(a) * lean * t * t * 14)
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
		-- the sheath where the culm leaves the ground: a pale collar of dry
		-- leaf base, so the stem does not just pierce the soil
		part(m, BALL, Vector3.new(3.6, 3.0, 3.6), CFrame.new(spine[1] + Vector3.new(0, 0.8, 0)), BLADE_D, GRASS)
	end
end
