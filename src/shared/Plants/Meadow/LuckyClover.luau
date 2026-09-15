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

-- LuckyClover — растение луга. Строит в модель m; см. Kit и Common.
return function(m)
	-- The one model on the map that had to be rebuilt three times, and the
	-- reason was the same every time: a clover leaflet drawn as one lump reads
	-- as a green clot. It is TWO round lobes meeting at a throat, the notch
	-- between them faces AWAY from the stem, and that notch is the silhouette.
	local STEMC, STEM_D = C(88, 158, 62), C(66, 128, 50)
	local LEAF, LEAF_D, LEAF_L = C(104, 190, 76), C(74, 150, 58), C(148, 218, 110)
	local BAND, RIB = C(198, 240, 156), C(60, 122, 48)
	local PET, PET_D, CORE = C(250, 250, 248), C(226, 232, 236), C(246, 216, 128)
	local BROWN, MOSS, STONE = C(196, 172, 108), C(88, 152, 64), C(146, 144, 136)
	mound(m, 7, C(92, 148, 66), C(74, 124, 56), GRASS)
	ring(m, Vector3.new(0, domeY(7, 3.8) - 0.8, 0), 3.8, 12, 2.2, { MOSS, LEAF_D, LEAF }, 1401, GRASS, 1.4, 0.6)
	ring(m, Vector3.new(0, 1.0, 0), 8.0, 9, 1.9, { STONE, MOSS }, 1402, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 18, 0), 14, 8, 10, 0.7, { CORE, PET, LEAF_L }, 1403)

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

	-- Six heads on a smaller footprint. Four big ones on 8.4-stud reaches
	-- tilted up to 38 degrees stood the leaflets on edge and left the two
	-- halves of a lobe crossing each other: the head read as broken. The
	-- tilt now stays under 24 degrees, the leaflets are shorter than the
	-- petiole is tall, and each head faces its own way.
	-- Leaf heads lower and wider than the flowers: the flower heads used to
	-- sit inside the leaf dome at the same heights and came out with
	-- leaflets through them. Leaves 9 to 17 up, flowers 22 and over.
	local heads = {
		{ yaw = 0.4, reach = 6.4, lift = 15, tilt = 18, s = 1.0 },
		{ yaw = 1.5, reach = 8.0, lift = 11, tilt = 24, s = 0.86 },
		{ yaw = 2.6, reach = 5.6, lift = 17, tilt = 14, s = 0.94 },
		{ yaw = 3.7, reach = 8.2, lift = 9, tilt = 22, s = 0.80 },
		{ yaw = 4.8, reach = 6.8, lift = 13, tilt = 20, s = 0.9 },
		{ yaw = 5.8, reach = 7.6, lift = 10, tilt = 24, s = 0.78 },
	}
	for hi = 1, many(#heads, 4) do
		local h = heads[hi]
		local dir = Vector3.new(math.cos(h.yaw), 0, math.sin(h.yaw))
		local hub = dir * h.reach + Vector3.new(0, h.lift, 0)
		tube(m, { Vector3.new(0, 2.4, 0), dir * (h.reach * 0.35) + Vector3.new(0, h.lift * 0.55, 0), hub },
			2.0, 1.4, STEMC, STEM_D, GRASS)
		part(m, BALL, Vector3.new(2.4, 1.7, 2.4), CFrame.new(hub), STEM_D, GRASS)
		-- the stipules at the foot of the petiole, where it clasps the stolon
		part(m, BALL, Vector3.new(2.0, 2.8, 1.3),
			CFrame.new(dir * 1.6 + Vector3.new(0, 4.0, 0)) * CFrame.Angles(0, -h.yaw, math.rad(14)), STEM_D, GRASS)
		-- four leaflets, each a pair of lobes with a notch between them
		for l = 0, 3 do
			local la = h.yaw + (l / 4) * math.pi * 2 + 0.4
			local face = CFrame.new(hub) * CFrame.Angles(0, -la, 0) * CFrame.Angles(math.rad(-h.tilt), 0, 0)
			local reach = 6.6 * h.s
			tube(m, { hub, (face * CFrame.new(0, 0, -reach * 0.42)).Position }, 1.1, 0.9, STEM_D, LEAF_D, GRASS)
			leaflet(face * CFrame.new(0, 0, -reach * 0.42), 6.2 * h.s, (l % 2 == 0) and LEAF or LEAF_L, LEAF_D)
		end
	end

	-- a young head that has not unfolded: the leaflets are still pinched
	-- together and pointing up, which is what a clover shoot looks like
	do
		local dir = Vector3.new(math.cos(3.2), 0, math.sin(3.2))
		local hub = dir * 3.2 + Vector3.new(0, 20, 0)
		tube(m, { Vector3.new(0, 2.4, 0), dir * 2.0 + Vector3.new(0, 13, 0), hub }, 1.8, 1.2, STEMC, STEM_D, GRASS)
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
	-- four flower heads on the tallest stems, clear above the leaves: a ball
	-- of tiny florets on a pink-tinged core, the lowest ring browned off
	local yaws = { 1.1, 4.3, 2.9, 5.6 }
	for fi = 1, many(4, 3) do
		local fy = yaws[fi]
		local dir = Vector3.new(math.cos(fy), 0, math.sin(fy))
		local top = dir * (5.0 + (fi % 2) * 2.0) + Vector3.new(0, 29 - fi * 2.2, 0)
		tube(m, { Vector3.new(0, 2.4, 0), dir * 2.2 + Vector3.new(0, top.Y * 0.6, 0), top }, 1.7, 1.2, STEMC, STEM_D, GRASS)
		local r = Random.new(1410 + fi)
		local florets = many(28, 10)
		for _ = 1, florets do
			local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.6, 1.1)
			local ce = math.cos(e)
			local at = top + Vector3.new(math.cos(a) * ce * 2.6, math.sin(e) * 3.0, math.sin(a) * ce * 2.6)
			part(m, BALL, Vector3.new(1.3, 2.6, 1.3), CFrame.lookAt(at, at + (at - top)),
				(r:NextNumber() > 0.35) and PET or ((r:NextNumber() > 0.5) and PET_D or C(240, 214, 226)), FABRIC)
		end
		part(m, BALL, Vector3.new(3.2, 3.0, 3.2), CFrame.new(top), CORE, FABRIC)
		-- the spent ring hanging under the head, plus the green collar it sits in
		ring(m, top - Vector3.new(0, 2.6, 0), 2.6, 8, 1.6, { BROWN, PET_D }, 1420 + fi, FABRIC, 0.6, 1.4)
		ring(m, top - Vector3.new(0, 3.5, 0), 2.1, 7, 1.5, { LEAF_D, STEM_D }, 1430 + fi, GRASS, 0.5, 0.7)
		-- a bee on the biggest head
		if fi == 1 then
			local bee = top + Vector3.new(2.0, 3.2, 1.4)
			part(m, BALL, Vector3.new(1.4, 1.2, 2.0), CFrame.new(bee) * CFrame.Angles(0, 0.6, 0), C(240, 200, 70), FABRIC)
			part(m, BALL, Vector3.new(1.5, 1.0, 0.5), CFrame.new(bee) * CFrame.Angles(0, 0.6, 0) * CFrame.new(0, 0.1, 0.1), C(40, 34, 30), FABRIC)
			part(m, BALL, Vector3.new(1.0, 0.9, 1.0), CFrame.new(bee + Vector3.new(0.6, 0.2, 1.0)), C(40, 34, 30), FABRIC)
			for sd = -1, 1, 2 do
				local wing = part(m, BALL, Vector3.new(1.4, 0.15, 0.8), CFrame.new(bee + Vector3.new(sd * 0.9, 0.7, 0)) * CFrame.Angles(0, 0.6, sd * 0.3), C(226, 236, 248), GLASS)
				wing.Transparency = 0.4
			end
		end
	end
	-- dew on two leaflets, and a snail come for the shade
	for k = 1, many(4, 2) do
		local h = heads[(k % #heads) + 1]
		local at = Vector3.new(math.cos(h.yaw) * (h.reach + 3.0), h.lift + 0.9, math.sin(h.yaw) * (h.reach + 3.0))
		local drop = part(m, BALL, Vector3.new(1.0, 0.8, 1.0), CFrame.new(at), C(214, 236, 240), GLASS)
		drop.Transparency = 0.3
	end
	local sn = Vector3.new(4.6, domeY(7, 5.0) + 0.6, 4.4)
	part(m, BALL, Vector3.new(2.4, 2.2, 2.0), CFrame.new(sn) * CFrame.Angles(0, 0.7, math.rad(18)), C(176, 136, 88), FABRIC)
	part(m, BALL, Vector3.new(1.1, 0.7, 2.8), CFrame.new(sn + Vector3.new(0.6, -0.9, 1.1)) * CFrame.Angles(0, 0.5, 0), C(150, 150, 110), FABRIC)
end
