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

-- Sunflower — растение луга. Строит в модель m; см. Kit и Common.
return function(m)
	-- the rarest of the meadow, so it gets the tallest silhouette and the
	-- deepest colour layering, but still no glow: that belongs to later biomes
	local STALKC, STALK_D, STALK_L = C(86, 142, 60), C(62, 112, 46), C(122, 176, 82)
	local LEAF, LEAF_D, LEAF_L = C(74, 146, 62), C(50, 112, 50), C(112, 180, 84)
	local PET, PET_D, PET_L = C(248, 194, 44), C(212, 150, 24), C(252, 226, 122)
	local DISC, DISC_D, DISC_L = C(96, 62, 34), C(66, 40, 22), C(140, 96, 48)
	local RIB, POLLEN = C(44, 100, 44), C(250, 222, 108)
	local MOSS, STONE = C(96, 158, 70), C(146, 144, 136)
	mound(m, 9.5, C(96, 74, 54), C(78, 60, 44), GRASS)
	-- turf at the collar, dropped petals further out, stones at the rim
	ring(m, Vector3.new(0, domeY(9.5, 5.0) - 0.8, 0), 5.0, 12, 2.4, { MOSS, LEAF_D, C(150, 120, 60) }, 1701, GRASS, 1.3, 0.6)
	ring(m, Vector3.new(0, domeY(9.5, 7.8) - 0.5, 0), 7.8, 11, 2.2, { PET_D, LEAF_D, PET }, 1702, GRASS, 0.5, 0.3)
	ring(m, Vector3.new(0, 1.0, 0), 10.8, 8, 2.2, { STONE, MOSS }, 1703, PEBBLE, 0.5, 0.7)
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
		-- THE HEAD FRAME: local +Y is the flower's normal, the petals and
		-- the disc lie in local XZ. The first version laid the disc in XZ
		-- but the seed spiral and the pollen ring in XY — a plane at right
		-- angles to the flower — so the seeds showed as one vertical strip
		-- down the middle and the bract disc, offset sideways instead of
		-- backwards, peeked out as a green half-moon. Pitch first, then yaw
		-- about the world axis: the yaw turns where the head looks, not
		-- just how the petals are phased. The big head faces the viewer
		-- side (+Z) and up, the small one turns off to the side
		local face = CFrame.new(top + Vector3.new(0, 3 * s, 0))
			* CFrame.Angles(0, (hi - 1) * 0.9, 0) * CFrame.Angles(math.rad(64), 0, 0)
		-- from the back forward: the bract disc, the bracts, three ranks of
		-- ray florets, the seed disc, the seeds on its dome, pollen at the rim
		part(m, BALL, Vector3.new(20 * s, 5 * s, 20 * s), face * CFrame.new(0, -1.8 * s, 0), LEAF_D, GRASS)
		local bracts = many(18, 7)
		for k = 0, bracts - 1 do
			local a = (k / bracts) * math.pi * 2
			part(m, BALL, Vector3.new(4.4 * s, 1.2, 9.4 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -0.6 * s, -9.4 * s) * CFrame.Angles(math.rad(-22), 0, 0), LEAF, GRASS)
		end
		for rank = 0, 2 do
			local n = many(15 - rank * 4, 6)
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + rank * 0.2
				local ln = (17 - rank * 4) * s
				local turn = face * CFrame.Angles(0, -a, 0)
				local lay = CFrame.new(0, rank * 0.9, -ln * 0.62) * CFrame.Angles(math.rad(13 + rank * 9), 0, 0)
				part(m, BALL, Vector3.new(6.0 * s, 1.3, ln), turn * lay,
					((k + rank) % 3 == 0) and PET_L or PET, FABRIC)
				part(m, BALL, Vector3.new(4.4 * s, 0.8, ln * 0.8),
					turn * CFrame.new(0, rank * 0.9 - 0.8, -ln * 0.62) * CFrame.Angles(math.rad(13 + rank * 9), 0, 0),
					PET_D, FABRIC)
				-- the crease down a ray floret. A petal without one is a shard
				if rank < 2 then
					vein(m, (turn * lay * CFrame.new(0, 0.75, ln * 0.42)).Position,
						(turn * lay * CFrame.new(0.2 * s, 0.75, -ln * 0.42)).Position, 0.9, PET_D, FABRIC)
				end
			end
		end
		-- the disc: seeds packed in a spiral, which is the detail everybody
		-- knows. Each sits ON the dome of the disc at the surface height for
		-- its radius, poking out by two thirds. Dark seeds, dense spiral,
		-- the light ones rare: pale seeds all over read as a plate of gravel
		local dr, dt = 9.5 * s, 2.4 * s
		part(m, BALL, Vector3.new(dr * 2, dt * 2, dr * 2), face * CFrame.new(0, 1.0 * s, 0), DISC, FABRIC)
		part(m, BALL, Vector3.new(15 * s, 4 * s, 15 * s), face * CFrame.new(0, 1.5 * s, 0), DISC_D, FABRIC)
		local seeds = many(math.floor(110 * s), 24)
		for i = 1, seeds do
			local t = i / seeds
			local rad = 8.8 * s * math.sqrt(t)
			local a = i * 2.39996
			local lift = 1.0 * s + dt * math.sqrt(math.max(0, 1 - (rad / dr) ^ 2)) - 0.25 * s
			local sz = 1.5 * s
			part(m, BALL, Vector3.new(sz, sz * 0.9, sz),
				face * CFrame.new(math.cos(a) * rad, lift, math.sin(a) * rad),
				(i % 9 == 0) and DISC_L or ((i % 2 == 0) and DISC_D or C(78, 50, 28)), FABRIC)
		end
		-- the ring of disc florets in flower at the rim, where the pollen is
		local nf = many(18, 7)
		for k = 1, nf do
			local a = (k / nf) * math.pi * 2 + 0.4
			part(m, BALL, Vector3.new(1.7 * s, 2.2 * s, 1.7 * s),
				face * CFrame.new(math.cos(a) * 9.0 * s, 1.9 * s, math.sin(a) * 9.0 * s), POLLEN, FABRIC)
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
