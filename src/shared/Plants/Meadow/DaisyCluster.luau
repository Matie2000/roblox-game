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

-- DaisyCluster — растение луга. Строит в модель m; см. Kit и Common.
return function(m)
	local STEMC, STEM_D = C(92, 158, 66), C(68, 126, 52)
	local LEAF, LEAF_D, LEAF_L = C(84, 162, 70), C(58, 124, 56), C(124, 194, 92)
	local PET, PET_D, PET_W = C(252, 252, 250), C(228, 234, 238), C(244, 246, 250)
	local BLUSH = C(244, 200, 210)
	local CORE, CORE_D, CORE_L = C(248, 206, 76), C(214, 164, 44), C(252, 232, 132)
	local RIB, MOSS, STONE = C(52, 112, 52), C(96, 158, 70), C(146, 144, 136)
	mound(m, 7.5, C(96, 148, 68), C(78, 126, 58), GRASS)
	ring(m, Vector3.new(0, domeY(7.5, 4.2) - 0.8, 0), 4.2, 12, 2.2, { MOSS, LEAF_D }, 1601, GRASS, 1.3, 0.6)
	ring(m, Vector3.new(0, 1.0, 0), 8.6, 9, 2.0, { STONE, MOSS, PET_D }, 1602, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 24, 0), 18, 10, 12, 0.7, { CORE_L, PET, LEAF_L }, 1603)

	-- a basal rosette, so the stems rise out of leaves and not out of soil
	local rosette = many(11, 5)
	for k = 0, rosette - 1 do
		local yaw = (k / rosette) * math.pi * 2 + 0.3
		local pts = arc(Vector3.new(0, 3.0, 0), yaw, 11, 3.0, 3.6, 3, 0)
		blade(m, pts, 5.0, 20, (k % 2 == 0) and LEAF or LEAF_D, LEAF_D, nil, GRASS)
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

	-- Heads spread over a wider ring than before: eight heads twenty studs
	-- across inside a twelve-stud circle stacked three deep and the clump
	-- read as one white lump. Reach 9-15 and staggered heights keep every
	-- head its own flower.
	local heads = {
		{ 0.3, 12, 30, 1.1 }, { 1.4, 14, 24, 0.95 }, { 2.5, 9, 34, 1.05 },
		{ 3.6, 15, 21, 0.85 }, { 4.7, 12, 27, 1.0 }, { 5.6, 15, 17, 0.75 },
		{ 1.95, 6, 22, 0.9 }, { 4.15, 5, 31, 0.8 },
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
		-- ONE frame for the whole head, normal on local +Y, tilted outward
		-- along the stem's own direction and up toward the light. The old
		-- head put the rays in local XZ and the disc florets in local XY —
		-- two perpendicular planes — the same bug the sunflower once had:
		-- the yellow centre stood edge-on to its own petals.
		-- Yaw first, then pitch: with pitch inside the yaw the normal never
		-- moves and every head faces the same way whatever its stem does.
		local face = CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - yaw, 0)
			* CFrame.Angles(math.rad(34 + (hi % 3) * 8), 0, 0)
		for rank = 0, 2 do
			local n = many(13 - rank * 3, 6)
			for k = 0, n - 1 do
				local a = (k / n) * math.pi * 2 + rank * 0.24
				local ln = (9.4 - rank * 2.2) * s
				local turn = face * CFrame.Angles(0, -a, 0)
				-- positive pitch lifts the tip (local -Z) toward the normal:
				-- the inner ranks cup up, the outer rank lies nearly flat
				part(m, BALL, Vector3.new(3.0 * s, 0.9, ln),
					turn * CFrame.new(0, rank * 0.7, -ln * 0.62) * CFrame.Angles(math.rad(4 + rank * 9), 0, 0),
					((k + rank) % 3 == 0) and PET_W or PET, FABRIC)
				if rank == 0 then
					part(m, BALL, Vector3.new(2.2 * s, 0.6, ln * 0.8),
						turn * CFrame.new(0, -0.6, -ln * 0.62) * CFrame.Angles(math.rad(4), 0, 0), PET_D, FABRIC)
					-- the pink flush on the back of the outer rays, which is
					-- the one thing that keeps a white flower from reading as paper
					if k % 3 == 0 then
						part(m, BALL, Vector3.new(1.6 * s, 0.7, ln * 0.46),
							turn * CFrame.new(0, -0.9, -ln * 0.86) * CFrame.Angles(math.rad(4), 0, 0), BLUSH, FABRIC)
					end
				end
			end
		end
		part(m, BALL, Vector3.new(7.4 * s, 3.4 * s, 7.4 * s), face * CFrame.new(0, 0.6, 0), CORE, FABRIC)
		local r = Random.new(1610 + hi)
		for _ = 1, many(12, 5) do
			local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 2.8 * s)
			part(m, BALL, Vector3.new(1.6, 1.6, 1.6), face * CFrame.new(math.cos(a) * d, 1.9 * s, math.sin(a) * d), CORE_D, FABRIC)
		end
		-- the rim of disc florets that have actually opened: a daisy centre
		-- opens from the outside in, and the ring of them is what shows it
		local nd = many(9, 5)
		for k = 1, nd do
			local a = (k / nd) * math.pi * 2 + 0.3
			part(m, BALL, Vector3.new(1.3 * s, 1.3 * s, 1.3 * s),
				face * CFrame.new(math.cos(a) * 3.2 * s, 1.5 * s, math.sin(a) * 3.2 * s), CORE_L, FABRIC)
		end
		-- the green cup under the head, and the bracts fanning off it; both
		-- sit BEHIND the disc, down the normal, not beside it
		part(m, BALL, Vector3.new(6.4 * s, 2.6 * s, 6.4 * s), face * CFrame.new(0, -1.6, 0), LEAF_D, GRASS)
		local nbr = many(7, 4)
		for k = 0, nbr - 1 do
			local a = (k / nbr) * math.pi * 2 + hi * 0.3
			part(m, BALL, Vector3.new(2.0 * s, 0.8, 3.6 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -1.9, -3.4 * s) * CFrame.Angles(math.rad(-18), 0, 0), LEAF_D, GRASS)
		end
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
