--!nonstrict
local Common = require(script.Parent.Parent.Common)
local part, mound, many = Common.part, Common.mound, Common.many
local C = Common.C
local BALL, CYL, BLOCK = Common.BALL, Common.CYL, Common.BLOCK
local V3 = Vector3.new
local rad = math.rad

-- AppleTree — слот 1 луга, мультяшный, вариант B «Ярусы» (21 сентября 2026;
-- владелец выбрал из двух кандидатов на плите у витрины): три плоских яруса
-- кроны один над другим, яблоки сидят ПО КРОМКАМ ярусов (видны и сверху,
-- и сбоку), сук от ствола к каждому ярусу выше, ящик с яблоками у комля.
-- Всё SmoothPlastic, ~60 деталей; судить в 22 студа (грядка).
return function(m)
	local BARK, BARK_D = C(146, 98, 62), C(112, 74, 46)
	local LEAF, LEAF_D, LEAF_L = C(84, 196, 60), C(56, 160, 52), C(124, 226, 96)
	local RED, RED_L, STEM = C(236, 62, 58), C(255, 120, 100), C(96, 66, 40)
	local WOOD, WOOD_D = C(196, 150, 100), C(150, 108, 70)
	local RX = 10
	mound(m, RX, C(104, 206, 78), C(90, 186, 68))
	local G = RX * (0.57 - Common.PAD)
	local H = 34
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(-2), 0, rad(4))
	part(m, CYL, V3(H, 8, 8), base * CFrame.new(0, H / 2, 0) * CFrame.Angles(0, 0, rad(90)), BARK)
	part(m, BALL, V3(11, 4.5, 11), base * CFrame.new(0, 1.0, 0), BARK)
	for i = 1, 3 do
		local a = i * 2.1 + 0.3
		part(m, BALL, V3(6, 3.2, 4), CFrame.new(math.cos(a) * 5, G + 0.7, math.sin(a) * 5) * CFrame.Angles(0, -a, rad(-16)), BARK_D)
	end
	local layers = {
		{ y = 16, w = 36, h = 13, col = LEAF_D, apples = 5, s = 5.6 },
		{ y = 26, w = 28, h = 12, col = LEAF, apples = 4, s = 5.2 },
		{ y = 35, w = 18, h = 10, col = LEAF_L, apples = 2, s = 4.8 },
	}
	for k, L in ipairs(layers) do
		local c = (base * CFrame.new((k % 2 == 0) and 2 or -1.5, L.y, (k % 2 == 0) and -1.5 or 1)).Position
		part(m, BALL, V3(L.w, L.h, L.w * 0.94), CFrame.new(c) * CFrame.Angles(0, k * 0.7, rad((k % 2 == 0) and 3 or -3)), L.col)
		part(m, BALL, V3(L.w * 0.6, L.h * 0.55, L.w * 0.55), CFrame.new(c + V3(L.w * 0.12, L.h * 0.28, -L.w * 0.08)), (k == 3) and LEAF_L or L.col:Lerp(LEAF_L, 0.4))
		if k < 3 then
			-- сук от ствола к ярусу выше
			local from = (base * CFrame.new(0, L.y + 2, 0)).Position
			local to = (base * CFrame.new((k % 2 == 0) and -8 or 8, L.y + 8, (k % 2 == 0) and 5 or -5)).Position
			part(m, CYL, V3((to - from).Magnitude, 2.4, 2.4), CFrame.lookAt(from:Lerp(to, 0.5), to) * CFrame.Angles(0, rad(90), 0), BARK_D)
		end
		local n = many(L.apples, math.max(2, L.apples - 1))
		for i = 1, n do
			local a = i / n * math.pi * 2 + k * 0.9
			local r = L.w * 0.42
			local at = c + V3(math.cos(a) * r, L.h * 0.28, math.sin(a) * r * 0.94)
			part(m, BALL, V3(L.s, L.s, L.s), CFrame.new(at), (i % 3 == 0) and RED_L or RED)
			part(m, BALL, V3(L.s * 0.4, L.s * 0.26, L.s * 0.4), CFrame.new(at + V3(-L.s * 0.2, L.s * 0.34, -L.s * 0.2)), RED_L)
			part(m, CYL, V3(1.4, 0.45, 0.45), CFrame.new(at + V3(0, L.s * 0.55 + 0.5, 0)) * CFrame.Angles(0, 0, rad(80)), STEM)
		end
	end
	-- ящик с яблоками
	local bc = V3(9.5, G, 4)
	part(m, BLOCK, V3(7, 4, 5.5), CFrame.new(bc + V3(0, 2, 0)) * CFrame.Angles(0, rad(-20), 0), WOOD)
	part(m, BLOCK, V3(7.4, 0.6, 5.9), CFrame.new(bc + V3(0, 0.6, 0)) * CFrame.Angles(0, rad(-20), 0), WOOD_D)
	part(m, BLOCK, V3(7.4, 0.6, 5.9), CFrame.new(bc + V3(0, 3.7, 0)) * CFrame.Angles(0, rad(-20), 0), WOOD_D)
	for i, o in ipairs({ { -1.6, 0.4 }, { 1.4, -0.6 }, { 0, 1.2 } }) do
		part(m, BALL, V3(3.4, 3.4, 3.4), CFrame.new(bc + V3(o[1], 4.6, o[2])), (i == 2) and RED_L or RED)
	end
	for i = 1, 3 do
		local a = i * 2.1 + 0.6
		part(m, BALL, V3(3.2, 2.0, 2.6), CFrame.new(math.cos(a) * 8.5, G + 0.6, math.sin(a) * 8.5) * CFrame.Angles(0, -a, rad(10)), (i % 2 == 0) and LEAF_L or LEAF)
	end
end
