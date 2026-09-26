--!nonstrict
-- КОСМОС · слот 2 · Comet Grass · Common. Мультяшный (Toon): пучок травы,
-- лезвия загнуты в одну сторону как хвосты комет: светящаяся голова
-- с бликом и бледнеющий хвост из шаров и искр; у земли — кратеры, пыль,
-- звёздная крошка, мелкая трава-щётка.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL = T.BALL
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local GR, GR_L, HEAD = C(80, 150, 200), C(120, 200, 240), C(200, 250, 255)

local function blade(m, base, a, len, s, lean)
	local d = V3(math.cos(a), 0, math.sin(a))
	local pts = { base, base + V3(0, len * 0.45, 0) + d * len * 0.1, base + V3(0, len * 0.75, 0) + d * len * 0.35 * lean, base + V3(0, len * 0.85, 0) + d * len * 0.7 * lean }
	for i = 1, 3 do
		local p, q = pts[i], pts[i + 1]
		local sf = CFrame.lookAt(p:Lerp(q, 0.5), q) * CFrame.Angles(rad(90), 0, 0)
		part(m, BALL, V3((2.6 - i * 0.5) * s, (q - p).Magnitude + 1.5, 0.8), sf, (i == 3) and GR_L or GR)
		part(m, BALL, V3(0.4 * s, (q - p).Magnitude + 1.0, 0.5), sf * CFrame.new(0, 0, 0.3), (i == 3) and GR or GR_L)
	end
	local head = part(m, BALL, V3(2.6 * s, 2.6 * s, 2.6 * s), CFrame.new(pts[4]), HEAD, NEON)
	head.Transparency = 0.1
	part(m, BALL, V3(0.9 * s, 0.6 * s, 0.9 * s), CFrame.new(pts[4] + V3(-0.6 * s, 0.9 * s, -0.5 * s)), T.WHITE)
	-- крестовой блик на голове и кольцо пыли вокруг неё
	for k = 0, 1 do
		local fl = part(m, BALL, V3(k == 0 and 6.2 * s or 0.7 * s, k == 0 and 0.7 * s or 6.2 * s, 0.7 * s), CFrame.new(pts[4]), T.WHITE, NEON)
		fl.Transparency = 0.45
	end
	for k = 1, many(5, 3) do
		local da = k * 1.26 + s
		local dsp = part(m, BALL, V3(0.7 * s, 0.7 * s, 0.7 * s), CFrame.new(pts[4] + V3(math.cos(da) * 2.6 * s, math.sin(da) * 1.6 * s, math.sin(da) * 2.2 * s)), GR_L, NEON)
		dsp.Transparency = 0.3
	end
	-- хвост кометы: бледнеющие шары и искры за головой
	for k = 1, 4 do
		local t = part(m, BALL, V3((2.2 - k * 0.35) * s, (2.2 - k * 0.35) * s, (2.2 - k * 0.35) * s), CFrame.new(pts[4] - d * k * 2.2 * s * lean + V3(0, -k * 0.8, 0)), HEAD, NEON)
		t.Transparency = 0.25 + k * 0.14
		if k % 2 == 0 then
			local sp = part(m, BALL, V3(0.5 * s, 0.5 * s, 0.5 * s), CFrame.new(pts[4] - d * (k * 2.2 + 1) * s * lean + V3(0.8 * s, -k * 0.6 + 0.9, 0)), T.WHITE, NEON)
			sp.Transparency = 0.2
		end
	end
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 9.5, K.DUST, K.DUST_D)
	part(m, BALL, V3(10, 4, 10), CFrame.new(0, G + 1.4, 0), C(60, 110, 150))
	part(m, BALL, V3(6, 2.6, 6), CFrame.new(0, G + 2.6, 0), GR)
	local n = many(18, 8)
	for i = 1, n do
		local a = i / n * math.pi * 2
		local r = (i % 3) * 2.2
		local base = V3(math.cos(a) * r, G + 1.5, math.sin(a) * r)
		blade(m, base, rad(35) + (i % 4) * 0.25, 18 + (i % 3) * 6, 0.9 + (i % 2) * 0.3, 1.0)
	end
	for i = 1, many(8, 4) do
		local a = i * 0.785 + 0.3
		blade(m, V3(math.cos(a) * 7, G + 0.8, math.sin(a) * 7), rad(35) + i * 0.3, 8 + (i % 2) * 3, 0.5, 1.2)
	end
	-- щётка мелкой травы у корней
	for i = 1, many(14, 6) do
		local a = i * 0.45
		local r = 3 + (i % 3) * 1.4
		part(m, BALL, V3(0.6, 3 + (i % 2), 0.5), CFrame.new(math.cos(a) * r, G + 2.2, math.sin(a) * r) * CFrame.Angles(0, -a, rad(20)), (i % 2 == 0) and GR or GR_L)
	end
	-- метеорный дождь над куртиной: косые полосы света с головой и искрами
	for i = 1, many(5, 3) do
		local a = i * 1.26 + 0.4
		local from = V3(math.cos(a) * 13, G + 30 + (i % 3) * 6, math.sin(a) * 13)
		local to = from + V3(-math.cos(a) * 9, -9 - (i % 2) * 3, -math.sin(a) * 9)
		local tr = T.cyl(m, from, to, 0.9, HEAD, 0.4, NEON)
		tr.Transparency = 0.45
		local hd = part(m, BALL, V3(1.8, 1.8, 1.8), CFrame.new(to), T.WHITE, NEON)
		hd.Transparency = 0.15
		for k = 1, many(3, 1) do
			local sp = part(m, BALL, V3(0.6, 0.6, 0.6), CFrame.new(from:Lerp(to, 0.3 + k * 0.2) + V3(0.8, 0.6, 0)), GR_L, NEON)
			sp.Transparency = 0.35
		end
	end
	-- звёздная крошка в воздухе
	T.motes(m, V3(0, G + 20, 0), 12, 12, HEAD, 7, 0.55, 0.3)
	K.floor(m, G, 1.7, { sproutCol = GR })
	T.butterfly(m, V3(-9, G + 20, 6), rad(50), HEAD, GR_L)
end

function M.seed(m)
	K.seedPad(m)
	-- комета-семя: голова-камень в кратерах со светящейся кромкой и хвост
	-- из пыли и искр
	local cf = CFrame.new(-2, 7, 0) * CFrame.Angles(0, 0, rad(-30))
	T.kernel(m, cf, 9, 8, 8, K.ROCK, K.ROCK_L, K.ROCK_D)
	T.speckle(m, cf, 9, 8, 8, 8, 1.2, { K.ROCK_D, K.ROCK_L }, 4, { -0.4, 0.8 })
	local rim = part(m, BALL, V3(9.6, 8.6, 8.6), cf * CFrame.new(-0.8, 0.3, 0), HEAD, NEON)
	rim.Transparency = 0.6
	for k = 1, 6 do
		local t = part(m, BALL, V3(6 - k * 0.8, 5 - k * 0.65, 5 - k * 0.65), cf * CFrame.new(3.4 + k * 3.0, -k * 0.5, 0), (k % 2 == 0) and GR_L or HEAD, NEON)
		t.Transparency = 0.2 + k * 0.1
	end
	for i = 1, many(8, 4) do
		part(m, BALL, V3(0.8, 0.8, 0.8), cf * CFrame.new(6 + i * 2.2, (i % 2) * 2.6 - 1.3, (i % 3) * 1.6 - 1.6), HEAD, NEON)
	end
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 0.4)
end

return M
