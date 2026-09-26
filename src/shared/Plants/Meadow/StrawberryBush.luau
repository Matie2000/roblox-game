--!nonstrict
local Common = require(script.Parent.Parent.Common)
local part, mound, many = Common.part, Common.mound, Common.many
local C = Common.C
local BALL, CYL = Common.BALL, Common.CYL

-- StrawberryBush — слот 3 луга, мультяшный: низкая розетка из крупных
-- тройчатых листьев (три эллипсоида-дольки на черешке), под ними ком
-- листвы, шесть больших ягод-капель с зелёной звездой чашелистиков
-- и жёлтыми семянками, два белых цветка, усик. ~80 деталей.
return function(m)
	local LEAF, LEAF_D, LEAF_L = C(76, 190, 62), C(52, 150, 52), C(116, 222, 92)
	local RED, RED_L, SEED = C(240, 56, 60), C(255, 110, 100), C(255, 224, 120)
	local SEP, STEM, PET, POLL = C(60, 170, 70), C(90, 160, 66), C(255, 246, 244), C(255, 214, 90)

	local RX = 8.5
	mound(m, RX, C(104, 206, 78), C(90, 186, 68))
	local G = RX * (0.57 - Common.PAD)

	-- ком листвы в центре
	part(m, BALL, Vector3.new(13, 7, 12), CFrame.new(0, G + 3.0, 0), LEAF_D)
	part(m, BALL, Vector3.new(9, 6, 9), CFrame.new(1.5, G + 6.0, -1), LEAF)

	-- тройчатые листья веером на черешках
	local function trifoliate(cf, s, top)
		for k = -1, 1 do
			local f = cf * CFrame.Angles(0, k * math.rad(38), 0) * CFrame.new(0, 0, -2.6 * s)
			part(m, BALL, Vector3.new(3.4 * s, 0.9, 4.2 * s), f, top)
			part(m, BALL, Vector3.new(1.0 * s, 0.7, 2.0 * s), f * CFrame.new(0, 0.15, -1.5 * s), LEAF_L)
		end
	end
	local nl = many(8, 6)
	for i = 1, nl do
		local a = i / nl * math.pi * 2 + 0.3
		local r = 4.5 + (i % 2) * 1.6
		local y = G + 9.0 + (i % 2) * 2.6
		local base = Vector3.new(math.cos(a) * 1.5, G + 4.5, math.sin(a) * 1.5)
		local at = Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
		part(m, CYL, Vector3.new((at - base).Magnitude + 1, 0.7, 0.7), CFrame.lookAt(base:Lerp(at, 0.5), at) * CFrame.Angles(0, math.rad(90), 0), STEM)
		trifoliate(CFrame.new(at) * CFrame.Angles(0, -a + math.rad(90), 0) * CFrame.Angles(math.rad(-16 - (i % 2) * 10), 0, 0), 1.3 + (i % 3) * 0.15, (i % 2 == 0) and LEAF or LEAF_L)
	end

	-- ягоды: капля из двух эллипсоидов, звезда чашелистиков, семянки
	local function berry(at, s, col)
		part(m, BALL, Vector3.new(4.0 * s, 4.6 * s, 4.0 * s), CFrame.new(at + Vector3.new(0, 2.0 * s, 0)), col)
		part(m, BALL, Vector3.new(2.6 * s, 2.8 * s, 2.6 * s), CFrame.new(at + Vector3.new(0, 0.9 * s, 0)), col)
		part(m, BALL, Vector3.new(1.3 * s, 1.0 * s, 1.3 * s), CFrame.new(at + Vector3.new(-0.9 * s, 3.2 * s, -0.9 * s)), RED_L)
		for k = 1, 5 do
			local a = k * 1.257
			part(m, BALL, Vector3.new(2.0 * s, 0.5, 1.1 * s),
				CFrame.new(at + Vector3.new(math.cos(a) * 1.3 * s, 4.1 * s, math.sin(a) * 1.3 * s)) * CFrame.Angles(0, -a, math.rad(-20)), SEP)
		end
		for k = 1, many(7, 4) do
			local a = k * 1.9
			local e = -0.5 + (k % 3) * 0.45
			local rr = 2.0 * s * math.cos(e)
			part(m, BALL, Vector3.new(0.5, 0.36, 0.5), CFrame.new(at + Vector3.new(math.cos(a) * rr, 2.0 * s + math.sin(e) * 2.2 * s, math.sin(a) * rr)), SEED)
		end
	end
	local nb = many(6, 5)
	for i = 1, nb do
		local a = i / nb * math.pi * 2 + 0.9
		local r = 6.8 + (i % 2) * 1.8
		berry(Vector3.new(math.cos(a) * r, G + 0.1, math.sin(a) * r), 0.95 + (i % 3) * 0.15, (i % 3 == 0) and RED_L or RED)
	end
	-- цветки
	for i = 1, 2 do
		local a = i * 3.0 + 0.6
		local at = Vector3.new(math.cos(a) * 4.0, G + 13.5, math.sin(a) * 4.0)
		part(m, CYL, Vector3.new(9, 0.6, 0.6), CFrame.new(at * 0.5 + Vector3.new(0, G * 0.5 + 2.2, 0)) * CFrame.Angles(0, -a, math.rad(80)), STEM)
		local face = CFrame.new(at) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(-70), 0, 0)
		for p = 1, 5 do
			part(m, BALL, Vector3.new(1.9, 0.6, 2.2), face * CFrame.Angles(0, -p * 1.257, 0) * CFrame.new(0, 0, -1.3), PET)
		end
		part(m, BALL, Vector3.new(1.4, 0.9, 1.4), face * CFrame.new(0, 0.2, 0), POLL)
	end
	-- усик с розеткой
	local pts = { Vector3.new(4, G + 2, 3), Vector3.new(7.5, G + 3.2, 5.5), Vector3.new(10.5, G + 1.2, 7) }
	for i = 1, 2 do
		local a, b = pts[i], pts[i + 1]
		part(m, CYL, Vector3.new((b - a).Magnitude + 0.6, 0.5, 0.5), CFrame.lookAt(a:Lerp(b, 0.5), b) * CFrame.Angles(0, math.rad(90), 0), STEM)
	end
	part(m, BALL, Vector3.new(3.0, 1.2, 3.0), CFrame.new(pts[3] + Vector3.new(0, -0.4, 0)), LEAF_L)
end
