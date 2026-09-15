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

-- StrawberryBush — растение луга. Строит в модель m; см. Kit и Common.
return function(m)
	local LEAF, LEAF_D, LEAF_L = C(64, 138, 62), C(42, 104, 50), C(104, 176, 84)
	local STEMC = C(96, 152, 72)
	local BERRY, BERRY_D, BERRY_L = C(214, 44, 52), C(166, 22, 38), C(244, 104, 96)
	local UNRIPE, UNRIPE_D, UNRIPE_L = C(228, 226, 178), C(160, 186, 100), C(242, 244, 208)
	local SEEDC, PET, PET_D, CORE = C(248, 226, 150), C(250, 250, 246), C(228, 232, 236), C(248, 214, 96)
	local RIB, MOSS, STONE = C(46, 96, 46), C(96, 158, 70), C(146, 144, 136)
	mound(m, 7.5, C(96, 72, 54), C(78, 58, 44), GRASS)
	ring(m, Vector3.new(0, domeY(7.5, 4.2) - 0.8, 0), 4.2, 10, 2.2, { MOSS, LEAF_D }, 1301, GRASS, 1.2, 0.6)
	ring(m, Vector3.new(0, 1.0, 0), 8.6, 8, 2.0, { STONE, C(120, 118, 112), MOSS }, 1302, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 13, 0), 14, 6, 10, 0.7, { PET, CORE, LEAF_L }, 1303)

	-- A low rosette of trifoliate leaves: a petiole from the crown to a hub,
	-- and three leaflets off the hub, each ONE oval lamina with a midrib,
	-- side veins and a toothed rim. The channelled `blade` used before
	-- split every leaflet into two rows of laminae, and eighteen of those
	-- on one bush read as a heap of green pads.
	local r = Random.new(1310)
	local hubs = many(7, 5)
	for k = 0, hubs - 1 do
		local yaw = (k / hubs) * math.pi * 2 + 0.2
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local reach = 4.4 + (k % 2) * 1.8
		local lift = 6.6 + (k % 3) * 1.8
		local hub = dir * reach + Vector3.new(0, lift, 0)
		tube(m, { Vector3.new(0, 3, 0), dir * (reach * 0.5) + Vector3.new(0, lift * 0.75, 0), hub }, 1.5, 1.0, STEMC, LEAF_D, GRASS)
		part(m, BALL, Vector3.new(1.8, 1.4, 1.8), CFrame.new(hub), STEMC, GRASS)
		for l = -1, 1 do
			local ly = yaw + l * 0.78
			local ldir = Vector3.new(math.cos(ly), 0, math.sin(ly))
			local ll = 5.6 - math.abs(l) * 0.6
			-- the leaflet lies out from the hub, tilted down at the tip a
			-- little and cupped up at the sides
			local at = hub + ldir * (ll * 0.5 + 0.6) + Vector3.new(0, -0.3, 0)
			local face = CFrame.lookAt(at, at + ldir * 4 + Vector3.new(0, -0.9, 0))
			leafy(m, face, ll, 4.4, (k % 2 == 0) and LEAF or LEAF_L, LEAF_D, RIB, 3)
			-- the rounded teeth a strawberry leaflet is edged with
			local nt = many(3, 2)
			for j = 1, nt do
				local tt = (j - 0.5) / nt
				local w = 2.2 * math.sin(tt * math.pi) + 0.3
				for sg = -1, 1, 2 do
					part(m, BALL, Vector3.new(1.1, 0.7, 1.3), face * CFrame.new(sg * w, 0.1, ll * 0.5 - tt * ll), LEAF_D, GRASS)
				end
			end
		end
	end

	-- runners crawling out over the soil, each ending in a daughter plant.
	-- That is how a strawberry actually spreads, and it gives the clump an age
	local runs = many(4, 2)
	for k = 0, runs - 1 do
		local a = (k / runs) * math.pi * 2 + 0.8
		local endAt = Vector3.new(math.cos(a) * 11, 1.6, math.sin(a) * 11)
		tube(m, { Vector3.new(0, 3.4, 0), Vector3.new(math.cos(a) * 5.5, domeY(7.5, 5.5) + 0.8, math.sin(a) * 5.5), endAt },
			1.3, 0.9, STEMC, LEAF_D, GRASS)
		part(m, BALL, Vector3.new(2.6, 1.8, 2.6), CFrame.new(endAt), STEMC, GRASS)
		for l = 1, many(3, 2) do
			local la = a + (l - 2) * 1.1
			local at = endAt + Vector3.new(math.cos(la) * 2.6, 1.2, math.sin(la) * 2.6)
			leafy(m, CFrame.lookAt(at, at + Vector3.new(math.cos(la) * 4, -0.5, math.sin(la) * 4)),
				4.8, 3.8, LEAF_L, LEAF_D, RIB, 1)
		end
	end

	-- the berries hang past the skirt of the leaves on their own stalks,
	-- arching out of the crown and down, the fruit just clear of the soil
	local berries = many(9, 5)
	for k = 0, berries - 1 do
		local a = (k / berries) * math.pi * 2 + 0.4
		local d = r:NextNumber(9.5, 12)
		local top = Vector3.new(math.cos(a) * d, r:NextNumber(5.4, 7.4), math.sin(a) * d)
		tube(m, { Vector3.new(math.cos(a) * 1.6, 3.4, math.sin(a) * 1.6),
			Vector3.new(math.cos(a) * d * 0.55, 8.6, math.sin(a) * d * 0.55), top + Vector3.new(0, 2.2, 0) },
			1.3, 0.9, STEMC, LEAF_D, GRASS)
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
