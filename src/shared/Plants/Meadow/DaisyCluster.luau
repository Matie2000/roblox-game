--!nonstrict
local Common = require(script.Parent.Parent.Common)
local part, mound, many = Common.part, Common.mound, Common.many
local C = Common.C
local BALL, CYL = Common.BALL, Common.CYL

-- DaisyCluster — слот 7 луга, мультяшный: семь крупных ромашек на толстых
-- стеблях, головки лицом к зрителю и врозь: восемь широких белых лепестков
-- одной рамой и большая жёлтая сердцевина-полусфера; у земли ком листвы
-- и широкие листья, божья коровка на одном лепестке. ~100 деталей.
return function(m)
	local PET, PET_D, CORE, CORE_L = C(255, 252, 250), C(238, 232, 236), C(255, 208, 60), C(255, 234, 120)
	local STEM, LEAF, LEAF_L = C(88, 170, 70), C(80, 190, 66), C(120, 224, 96)

	local RX = 8
	mound(m, RX, C(104, 206, 78), C(90, 186, 68))
	local G = RX * (0.57 - Common.PAD)

	part(m, BALL, Vector3.new(10, 4, 9), CFrame.new(0, G + 1.6, 0), LEAF)
	for i = 1, many(6, 4) do
		local a = i * 1.05 + 0.4
		local f = CFrame.new(math.cos(a) * 2.5, G + 1.4, math.sin(a) * 2.5) * CFrame.Angles(0, -a + math.rad(90), 0) * CFrame.Angles(math.rad(-22), 0, 0)
		part(m, BALL, Vector3.new(2.6, 0.7, 6.0), f * CFrame.new(0, 0, -3.0), (i % 2 == 0) and LEAF or LEAF_L)
		part(m, BALL, Vector3.new(1.2, 0.6, 2.6), f * CFrame.new(0, 0.1, -5.0), LEAF_L)
	end

	local function daisy(base, top, yaw, pitch, s)
		part(m, CYL, Vector3.new((top - base).Magnitude + 0.8, 0.8 * s, 0.8 * s), CFrame.lookAt(base:Lerp(top, 0.5), top) * CFrame.Angles(0, math.rad(90), 0), STEM)
		-- рама головки: +Y — нормаль; pitch наклоняет к dir
		local face = CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(pitch, 0, 0)
		local np = many(8, 8)
		for p = 1, np do
			local pa = (p / np) * math.pi * 2
			part(m, BALL, Vector3.new(2.2 * s, 0.6, 4.0 * s), face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -3.2 * s) * CFrame.Angles(math.rad(-8), 0, 0), (p % 2 == 0) and PET or PET_D)
		end
		part(m, BALL, Vector3.new(3.2 * s, 1.8 * s, 3.2 * s), face * CFrame.new(0, 0.4 * s, 0), CORE)
		part(m, BALL, Vector3.new(1.4 * s, 0.8 * s, 1.4 * s), face * CFrame.new(-0.5 * s, 1.1 * s, -0.5 * s), CORE_L)
		return face
	end
	local heads = {}
	local n = many(7, 5)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.5
		local r = (i == 1) and 0 or 3.4 + (i % 2) * 1.6
		local h = (i == 1) and 15 or 9.5 + (i % 3) * 2.2
		local base = Vector3.new(math.cos(a) * r * 0.4, G + 1, math.sin(a) * r * 0.4)
		local top = Vector3.new(math.cos(a) * r, G + h, math.sin(a) * r)
		local yaw = (i == 1) and math.rad(90) or a -- центральная — лицом к +Z (зритель и камера миниатюры)
		heads[i] = daisy(base, top, yaw, math.rad(58), 1.0 + (i == 1 and 0.35 or (i % 2) * 0.12))
	end
	-- божья коровка на лепестке центральной ромашки
	local f = heads[1] * CFrame.new(0, 0.5, -2.6)
	part(m, BALL, Vector3.new(1.6, 0.9, 1.9), f, C(240, 50, 50))
	part(m, BALL, Vector3.new(0.9, 0.7, 0.8), f * CFrame.new(0, 0.1, 1.1), C(30, 30, 34))
	for _, d in ipairs({ { -0.4, -0.2 }, { 0.45, -0.4 }, { 0.1, 0.35 } }) do
		part(m, BALL, Vector3.new(0.4, 0.3, 0.4), f * CFrame.new(d[1], 0.45, d[2]), C(30, 30, 34))
	end
end
