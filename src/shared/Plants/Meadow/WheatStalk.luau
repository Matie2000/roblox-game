--!nonstrict
local Common = require(script.Parent.Parent.Common)
local part, mound, many = Common.part, Common.mound, Common.many
local C = Common.C
local BALL, CYL = Common.BALL, Common.CYL

-- WheatStalk — слот 6 луга, мультяшный: сноп из девяти толстых золотых
-- стеблей с наклоном врозь, на каждом ТОЛСТЫЙ колос — эллипсоид с рядом
-- крупных зёрен-бугорков и тремя остями, у основания широкие листья-
-- сабли; пара упавших колосьев. ~110 деталей.
return function(m)
	local STALK, STALK_D = C(232, 196, 86), C(196, 156, 60)
	local EAR, EAR_L, GRAIN = C(246, 214, 96), C(255, 236, 140), C(255, 226, 120)
	local LEAF, LEAF_L = C(150, 200, 80), C(190, 222, 100)

	local RX = 8
	mound(m, RX, C(104, 206, 78), C(90, 186, 68))
	local G = RX * (0.57 - Common.PAD)

	local function ear(at, up, s)
		local f = CFrame.lookAt(at, at + up) * CFrame.Angles(math.rad(90), 0, 0) -- +Y вдоль up
		part(m, BALL, Vector3.new(2.6 * s, 7.0 * s, 2.2 * s), f * CFrame.new(0, 3.2 * s, 0), EAR)
		for k = 0, many(5, 3) do
			local y = 0.6 * s + k * 1.15 * s
			for q = -1, 1, 2 do
				part(m, BALL, Vector3.new(1.4 * s, 1.2 * s, 1.1 * s), f * CFrame.new(q * 1.0 * s, y, (k % 2) * 0.5 * s - 0.25 * s), (k % 2 == 0) and GRAIN or EAR_L)
			end
		end
		for k = -1, 1 do
			part(m, CYL, Vector3.new(4.0 * s, 0.22, 0.22), f * CFrame.new(k * 0.5 * s, 8.0 * s, 0) * CFrame.Angles(0, 0, math.rad(90 + k * 9)), STALK_D)
		end
	end
	local n = many(9, 7)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.4
		local r = (i % 3 == 0) and 1.2 or 3.0
		local h = 14 + (i % 4) * 2.2
		local base = Vector3.new(math.cos(a) * r, G - 0.5, math.sin(a) * r)
		local lean = Vector3.new(math.cos(a) * 0.22, 1, math.sin(a) * 0.22).Unit
		local top = base + lean * h
		part(m, CYL, Vector3.new(h + 0.6, 0.9, 0.9), CFrame.lookAt(base:Lerp(top, 0.5), top) * CFrame.Angles(0, math.rad(90), 0), (i % 2 == 0) and STALK or STALK_D)
		ear(top, lean, 0.85 + (i % 3) * 0.12)
	end
	-- листья-сабли у основания
	for i = 1, many(6, 4) do
		local a = i * 1.05 + 0.2
		local f = CFrame.new(math.cos(a) * 2.5, G + 1.0, math.sin(a) * 2.5) * CFrame.Angles(0, -a + math.rad(90), 0) * CFrame.Angles(math.rad(-30 - (i % 2) * 15), 0, 0)
		part(m, BALL, Vector3.new(2.0, 0.6, 8.0), f * CFrame.new(0, 0, -4.0), (i % 2 == 0) and LEAF or LEAF_L)
	end
	-- упавшие колосья
	for i = 1, 2 do
		local a = i * 2.6 + 0.5
		local at = Vector3.new(math.cos(a) * 6.5, G + 0.9, math.sin(a) * 6.5)
		ear(at, Vector3.new(-math.sin(a), 0.12, math.cos(a)).Unit, 0.8)
	end
end
