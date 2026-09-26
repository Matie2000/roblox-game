--!nonstrict
local Common = require(script.Parent.Parent.Common)
local part, mound, many = Common.part, Common.mound, Common.many
local C = Common.C
local BALL, CYL, BLOCK = Common.BALL, Common.CYL, Common.BLOCK
local V3 = Vector3.new
local rad = math.rad

-- CherryTree — слот 2 луга, мультяшный, вариант A «В цвету» (21 сентября 2026;
-- владелец выбрал из двух кандидатов на плите у витрины): розовая крона
-- из шести масс (как сакура), развилка ствола на два сука, вишни ПАРАМИ
-- свисают из-под кроны на видимых черешках (черешок в кожу кроны — `skin`,
-- луч до самой дальней массы), лепестки и вишни на земле. ~90 деталей.
return function(m)
	local BARK, BARK_D = C(128, 86, 58), C(96, 62, 40)
	local PK, PK_D, PK_L = C(244, 150, 190), C(230, 120, 168), C(255, 196, 220)
	local CHER, CHER_L, STEM = C(214, 30, 62), C(250, 90, 110), C(96, 140, 60)
	local RX = 9.5
	mound(m, RX, C(104, 206, 78), C(90, 186, 68))
	local G = RX * (0.57 - Common.PAD)
	local H = 24
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(3), 0, rad(-4))
	part(m, CYL, V3(H, 6, 6), base * CFrame.new(0, H / 2, 0) * CFrame.Angles(0, 0, rad(90)), BARK)
	part(m, BALL, V3(8.5, 4, 8.5), base * CFrame.new(0, 1.0, 0), BARK)
	local top = (base * CFrame.new(0, H, 0)).Position
	for _, s in ipairs({ { 1, 0.4 }, { -1, -0.5 } }) do
		local to = top + V3(s[1] * 9, 9, s[2] * 6)
		part(m, CYL, V3((to - top).Magnitude + 1, 3.2, 3.2), CFrame.lookAt(top:Lerp(to, 0.5), to) * CFrame.Angles(0, rad(90), 0), BARK_D)
		part(m, BALL, V3(3.8, 3.8, 3.8), CFrame.new(to), BARK_D)
	end
	local cy = top.Y + 11
	local crown = {
		{ 0, 0, 0, 30, 20, 28, PK },
		{ 9, 4, 6, 22, 15, 20, PK_L },
		{ -10, 3, -4, 22, 15, 20, PK_D },
		{ 2, -3, -11, 20, 13, 18, PK },
		{ -1, 8, 2, 20, 12, 18, PK_L },
		{ 6, -2, 10, 18, 12, 17, PK_D },
	}
	for _, c in ipairs(crown) do
		part(m, BALL, V3(c[4], c[5], c[6]), CFrame.new(c[1], cy + c[2], c[3]) * CFrame.Angles(0, c[1] * 0.1, rad(c[3] * 0.4)), c[7])
	end
	local function skin(dir)
		local best = 0
		for _, c in ipairs(crown) do
			local ck = V3(c[1], c[2], c[3])
			local r = V3(c[4], c[5], c[6]) / 2
			local d, o = dir / r, -ck / r
			local A, B, Cc = d:Dot(d), 2 * o:Dot(d), o:Dot(o) - 1
			local disc = B * B - 4 * A * Cc
			if disc > 0 then best = math.max(best, (-B + math.sqrt(disc)) / (2 * A)) end
		end
		return best
	end
	-- вишни парами из-под кроны: черешок вниз, две ягоды, лист
	local n = many(8, 6)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.5
		local e = -0.55 + (i % 2) * 0.2
		local dir = V3(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
		local root = V3(0, cy, 0) + dir * (skin(dir) - 0.6)
		local fork = root + V3(dir.X * 1.2, -3.2, dir.Z * 1.2)
		part(m, CYL, V3((fork - root).Magnitude + 0.4, 0.5, 0.5), CFrame.lookAt(root:Lerp(fork, 0.5), fork) * CFrame.Angles(0, rad(90), 0), STEM)
		local side = V3(-dir.Z, 0, dir.X).Unit
		for s2 = -1, 1, 2 do
			local at = fork + side * s2 * 1.7 - V3(0, 2.0, 0)
			part(m, CYL, V3((at - fork).Magnitude + 0.3, 0.4, 0.4), CFrame.lookAt(fork:Lerp(at, 0.5), at) * CFrame.Angles(0, rad(90), 0), STEM)
			local d = 3.0
			part(m, BALL, V3(d, d, d), CFrame.new(at), (s2 > 0) and CHER or CHER_L)
			part(m, BALL, V3(1.0, 0.65, 1.0), CFrame.new(at + V3(-0.6, 1.0, -0.6)), C(255, 170, 180))
		end
		part(m, BALL, V3(2.4, 0.5, 1.3), CFrame.new(fork + V3(0.8, 0.6, 0.4)) * CFrame.Angles(0, a, rad(25)), C(104, 210, 96))
	end
	-- лепестки и вишни на земле
	for i = 1, many(8, 5) do
		local a = i * 0.8 + 0.3
		local r = 4 + (i % 3) * 2.2
		part(m, BALL, V3(1.6, 0.4, 1.3), CFrame.new(math.cos(a) * r, G + 0.35, math.sin(a) * r) * CFrame.Angles(0, a, 0), (i % 2 == 0) and PK_L or PK)
	end
	for i = 1, 3 do
		local a = i * 2.2 + 0.9
		part(m, BALL, V3(2.4, 2.4, 2.4), CFrame.new(math.cos(a) * 7.5, G + 1.0, math.sin(a) * 7.5), (i % 2 == 0) and CHER_L or CHER)
	end
end
