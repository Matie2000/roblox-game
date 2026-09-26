--!nonstrict
local Common = require(script.Parent.Parent.Common)
local part, mound, many = Common.part, Common.mound, Common.many
local C = Common.C
local BALL, CYL = Common.BALL, Common.CYL

-- LuckyClover — слот 4 луга, мультяшный: КРУПНЫЕ клеверы на черешках,
-- у каждого четыре сердечка-доли (две эллипсоидных половинки с выемкой),
-- центральный четырёхлистник выше и золотистее, вокруг трилистники, три
-- розовых помпона-цветка, ком листвы у земли. ~90 деталей.
return function(m)
	local LEAF, LEAF_D, LEAF_L = C(70, 186, 64), C(48, 148, 54), C(112, 222, 92)
	local GOLD, STEM = C(150, 232, 96), C(96, 170, 70)
	local PINK, PINK_L = C(255, 140, 190), C(255, 196, 220)

	local RX = 8
	mound(m, RX, C(104, 206, 78), C(90, 186, 68))
	local G = RX * (0.57 - Common.PAD)

	part(m, BALL, Vector3.new(8, 3.2, 7.5), CFrame.new(0, G + 1.2, 0), LEAF_D)

	-- доля-сердечко: узкая у центра, на дальнем конце две круглые лопасти
	-- с выемкой между ними (у клевера выемка смотрит НАРУЖУ); доли чуть
	-- приподняты — розетка не сливается в блин
	local function heart(f, s, col)
		part(m, BALL, Vector3.new(1.5 * s, 0.7, 2.6 * s), f * CFrame.new(0, 0, -1.4 * s), col)
		for k = -1, 1, 2 do
			part(m, BALL, Vector3.new(2.0 * s, 0.75, 2.0 * s), f * CFrame.new(k * 0.95 * s, 0.05, -2.9 * s), col)
		end
	end
	local function clover(at, yaw, s, lobes, col, tiltDeg)
		local f = CFrame.new(at) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(tiltDeg), 0, 0)
		for k = 1, lobes do
			heart(f * CFrame.Angles(0, (k / lobes) * math.pi * 2, 0) * CFrame.Angles(math.rad(-10), 0, 0), s, (k % 2 == 0) and col or col:Lerp(LEAF_L, 0.35))
		end
		part(m, BALL, Vector3.new(1.1 * s, 0.9, 1.1 * s), f, LEAF_D)
	end
	-- черешок от кома до листа
	local function petiole(at)
		local base = Vector3.new(at.X * 0.25, G + 1.5, at.Z * 0.25)
		part(m, CYL, Vector3.new((at - base).Magnitude + 0.8, 0.6, 0.6), CFrame.lookAt(base:Lerp(at, 0.5), at) * CFrame.Angles(0, math.rad(90), 0), STEM)
	end
	-- центральный четырёхлистник — самый крупный и выше всех
	local top = Vector3.new(0.5, G + 10.5, -0.5)
	petiole(top)
	clover(top, 0.4, 2.6, 4, GOLD, -14)
	-- четыре трилистника вокруг, врозь и с зазором — каждый читается отдельно
	local n = many(4, 4)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.7
		local r = 7.8 + (i % 2) * 0.8
		local at = Vector3.new(math.cos(a) * r, G + 5.0 + (i % 2) * 1.6, math.sin(a) * r)
		petiole(at)
		clover(at, a + math.pi / 2, 1.5 + (i % 2) * 0.2, 3, (i % 2 == 0) and LEAF or LEAF_L, -30)
	end
	-- помпоны-цветки на высоких стеблях
	for i = 1, many(2, 2) do
		local a = i * 2.4 + 0.9
		local at = Vector3.new(math.cos(a) * 4.6, G + 13 + (i % 2) * 1.5, math.sin(a) * 4.6)
		petiole(at)
		part(m, BALL, Vector3.new(2.6, 2.4, 2.6), CFrame.new(at), PINK)
		for k = 1, 5 do
			local b = k * 1.257 + i
			part(m, BALL, Vector3.new(1.0, 0.8, 1.0), CFrame.new(at + Vector3.new(math.cos(b) * 1.2, 0.6 + (k % 2) * 0.5, math.sin(b) * 1.2)), PINK_L)
		end
	end
	-- клоки у подножия
	for i = 1, 4 do
		local a = i * 1.57 + 0.9
		part(m, BALL, Vector3.new(3.0, 1.6, 2.4), CFrame.new(math.cos(a) * 7.2, G + 0.5, math.sin(a) * 7.2) * CFrame.Angles(0, -a, math.rad(10)), (i % 2 == 0) and LEAF_L or LEAF)
	end
end
