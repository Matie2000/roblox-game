--!nonstrict
local Common = require(script.Parent.Parent.Common)
local part, mound, many = Common.part, Common.mound, Common.many
local C = Common.C
local BALL, CYL = Common.BALL, Common.CYL

-- Sunflower — слот 8 луга (легендарка), мультяшный: толстый стебель
-- с наклоном к зрителю (+Z), ОГРОМНАЯ корзинка — тёмная полусфера с кольцом
-- семечек и светлым ободом, два ряда крупных жёлтых лепестков одной
-- рамой, четыре больших сердцевидных листа, два маленьких подсолнуха
-- рядом; единственная лампа луга — в корзинке. ~90 деталей.
return function(m)
	local PET, PET_D, PET_L = C(255, 200, 40), C(240, 170, 30), C(255, 226, 90)
	local DISC, DISC_L, RING = C(96, 62, 36), C(140, 92, 50), C(255, 190, 70)
	local STALK, STALK_D, LEAF, LEAF_L = C(96, 176, 70), C(70, 140, 58), C(84, 190, 66), C(120, 222, 92)

	local RX = 9
	mound(m, RX, C(104, 206, 78), C(90, 186, 68))
	local G = RX * (0.57 - Common.PAD)

	local function flower(at, h, s, lean, lamp)
		-- стебель: один цилиндр с наклоном к зрителю (тюбик из колец читался
		-- стопкой шин), у макушки шар-«шея» под корзинкой
		local up = Vector3.new(lean.X * 0.12, 1, 0.16).Unit
		local top = at + up * h
		local stemTop = top - up * 4.0 * s
		part(m, CYL, Vector3.new((stemTop - at).Magnitude + 1, 4.0 * s, 4.0 * s), CFrame.lookAt(at:Lerp(stemTop, 0.5), stemTop) * CFrame.Angles(0, math.rad(90), 0), STALK)
		part(m, BALL, Vector3.new(4.6 * s, 4.0 * s, 4.6 * s), CFrame.new(stemTop + up * 0.6 * s), STALK_D)
		local spine = {}
		for i = 0, 6 do spine[i + 1] = at:Lerp(top, i / 6) end
		-- голова наклонена к зрителю: зритель стенда и камера миниатюры стоят
		-- на +Z (нормаль = +Y рамы, положительный pitch кладёт её к +Z)
		local face = CFrame.new(top + Vector3.new(0, -0.6 * s, 2.6 * s)) * CFrame.Angles(math.rad(58), 0, 0)
		local rd = 12.0 * s
		for row = 0, 1 do
			local np = many(12, 9)
			for p = 1, np do
				local pa = (p / np) * math.pi * 2 + row * 0.26
				part(m, BALL, Vector3.new(4.2 * s, 0.8, 8.4 * s),
					face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, -0.35 * row, -(rd * 0.5 + 3.4 * s)) * CFrame.Angles(math.rad(-6 - row * 8), 0, 0),
					(row == 0) and ((p % 2 == 0) and PET or PET_D) or PET_L)
			end
		end
		local disc = part(m, BALL, Vector3.new(rd, 2.6 * s, rd), face * CFrame.new(0, 0.5 * s, 0), DISC)
		part(m, BALL, Vector3.new(rd * 1.08, 1.0 * s, rd * 1.08), face * CFrame.new(0, -0.2 * s, 0), RING)
		part(m, BALL, Vector3.new(rd * 0.55, 1.6 * s, rd * 0.55), face * CFrame.new(0, 1.3 * s, 0), DISC_L)
		local ns = many(10, 6)
		for k = 1, ns do
			local a = (k / ns) * math.pi * 2
			part(m, BALL, Vector3.new(1.1 * s, 0.7 * s, 1.1 * s), face * CFrame.new(math.cos(a) * rd * 0.36, 1.6 * s, math.sin(a) * rd * 0.36), C(220, 190, 120))
		end
		if lamp then Common.glow(disc, C(255, 212, 128), 14, 0.5) end
		-- сердцевидные листья по стеблю
		for k = 1, 4 do
			local t = 0.22 + k * 0.16
			local p = spine[math.floor(t * 6) + 1]
			local a = k * 2.2 + 0.4
			local lf = CFrame.new(p) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(-20), 0, 0)
			part(m, BALL, Vector3.new(6.0 * s, 0.8, 7.0 * s), lf * CFrame.new(0, 0, -5.2 * s), (k % 2 == 0) and LEAF or LEAF_L)
			part(m, BALL, Vector3.new(2.4 * s, 0.7, 3.0 * s), lf * CFrame.new(0, 0.1, -9.0 * s), LEAF_L)
			part(m, CYL, Vector3.new(3.0 * s, 0.7 * s, 0.7 * s), lf * CFrame.new(0, 0, -1.6 * s) * CFrame.Angles(0, math.rad(90), 0), STALK_D)
		end
	end
	flower(Vector3.new(0, G - 1, 0), 40, 1.0, Vector3.new(0.5, 0, 0), true)
	flower(Vector3.new(7.5, G - 1, 4), 16, 0.45, Vector3.new(-0.4, 0, 0), false)
	flower(Vector3.new(-7, G - 1, 2), 12, 0.38, Vector3.new(0.3, 0, 0), false)
	for i = 1, 4 do
		local a = i * 1.57 + 0.3
		part(m, BALL, Vector3.new(3.2, 1.8, 2.6), CFrame.new(math.cos(a) * 7.5, G + 0.5, math.sin(a) * 7.5) * CFrame.Angles(0, -a, math.rad(10)), (i % 2 == 0) and LEAF_L or LEAF)
	end
end
