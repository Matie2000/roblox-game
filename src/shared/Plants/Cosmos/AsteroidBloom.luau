--!nonstrict
-- КОСМОС · слот 5 · Asteroid Bloom · Rare. Мультяшный (Toon): астероид
-- парит над пылью на светящихся корнях-нитях, на нём сад: цветок лицом
-- к зрителю с бутонами, мох, кристаллы, лужица; по астероиду кратеры
-- и жилы; вокруг обломки на орбите с искрами.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL, BLOCK = T.BALL, T.BLOCK
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local RK, RK_D, RK_L = C(110, 100, 130), C(80, 72, 100), C(140, 130, 160)
local GL, PK, PK_L = K.GL, C(255, 140, 90), C(255, 200, 120)
local MS, MS_L = C(90, 190, 140), C(120, 220, 160)

local M = {}

function M.plant(m)
	local G = T.mound(m, 9.5, K.DUST, K.DUST_D)
	local c = V3(0, G + 14, 0)
	local cf = CFrame.new(c) * CFrame.Angles(rad(10), 0.4, rad(-6))
	part(m, BALL, V3(18, 14, 16), cf, RK)
	part(m, BALL, V3(10, 8, 9), cf * CFrame.new(6, -3, 4), RK_D)
	part(m, BALL, V3(8, 7, 8), cf * CFrame.new(-7, 2, -4), RK_L)
	part(m, BALL, V3(6, 5, 6), cf * CFrame.new(2, -6, -5), RK_D)
	-- кратеры и жилы света по камню
	local rng = Random.new(6)
	for _ = 1, many(10, 5) do
		local a, e = rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.7, 0.5)
		local dir = T.dir(a, e)
		local at = cf * CFrame.new(dir.X * 9, dir.Y * 7, dir.Z * 8)
		local d = rng:NextNumber(2, 4)
		local f = CFrame.lookAt(at.Position, (cf * CFrame.new(dir.X * 18, dir.Y * 14, dir.Z * 16)).Position) * CFrame.Angles(rad(-90), 0, 0)
		part(m, BALL, V3(d, 0.8, d), f, RK_D)
		part(m, BALL, V3(d * 1.25, 0.5, d * 1.25), f * CFrame.new(0, -0.2, 0), RK_L)
		for k = 1, 3 do
			part(m, BALL, V3(d * 0.28, 0.4, d * 0.28), f * CFrame.new(math.cos(k * 2.1 + d) * d * 0.55, 0.05, math.sin(k * 2.1 + d) * d * 0.55), RK_L)
		end
	end
	for _ = 1, many(6, 3) do
		local a, e = rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.6, 0.4)
		local dir = T.dir(a, e)
		local at = cf * CFrame.new(dir.X * 9, dir.Y * 7, dir.Z * 8)
		local v = part(m, BALL, V3(0.4, 3.4, 0.5), CFrame.lookAt(at.Position, (cf * CFrame.new(dir.X * 18, dir.Y * 14, dir.Z * 16)).Position) * CFrame.Angles(0, 0, rng:NextNumber(0, 3)) * CFrame.Angles(rad(90), 0, 0), GL, NEON)
		v.Transparency = 0.2
	end
	-- корни-нити вниз в пыль, светятся, с узелками
	for i = 1, many(7, 4) do
		local a = i * 0.9 + 0.2
		local p0 = c + V3(math.cos(a) * 5, -6, math.sin(a) * 5)
		local p1 = V3(math.cos(a) * 7, G + 0.6, math.sin(a) * 7)
		local r = T.cyl(m, p0, p1, 0.6, GL, 0.3, NEON)
		r.Transparency = 0.3
		for k = 1, 2 do
			local kn = part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(p0:Lerp(p1, k / 3)), T.WHITE, NEON)
			kn.Transparency = 0.2
		end
		part(m, BALL, V3(2.2, 1.0, 2.2), CFrame.new(p1), GL, NEON).Transparency = 0.4
	end
	-- сад сверху: мох, цветок лицом к зрителю, бутоны, кристаллы, лужица
	local top = c + V3(0, 7, 0)
	part(m, BALL, V3(12, 3, 10), CFrame.new(top - V3(0, 0.6, 0)), MS)
	part(m, BALL, V3(6, 2, 5), CFrame.new(top + V3(4, 0.2, 3)), MS_L)
	T.moss(m, top + V3(-4, 0.2, 2), 3.6, MS, MS_L, 7)
	local st = top + V3(0, 6, 1)
	T.cyl(m, top, st, 1.2, C(80, 160, 110), 0.4)
	part(m, BALL, V3(2.6, 0.6, 4.4), CFrame.new(top:Lerp(st, 0.5) + V3(1.6, 0, 0)) * CFrame.Angles(0, 0.4, rad(-25)), MS_L)
	local face = T.face(st, rad(90), rad(50))
	T.flower(m, face, 8, 5.5, 3.6, PK, PK_L, 2.6, C(255, 240, 160), 10, 2)
	for k = 1, 2 do
		local a = k * 2.5
		local bp = top + V3(math.cos(a) * 3, 4, math.sin(a) * 3)
		T.cyl(m, top + V3(math.cos(a) * 1.5, 0, math.sin(a) * 1.5), bp, 0.8, C(80, 160, 110), 0.3)
		part(m, BALL, V3(2.0, 2.8, 2.0), CFrame.new(bp), PK)
		part(m, BALL, V3(1.0, 1.4, 1.0), CFrame.new(bp + V3(0, 1.6, 0)), PK_L)
	end
	for i = 1, 4 do
		local a = i * 1.57 + 0.4
		local kf = CFrame.new(top + V3(math.cos(a) * 4.4, 0.5, math.sin(a) * 4.4)) * CFrame.Angles(0, -a, rad(15))
		local k = part(m, BLOCK, V3(1.4, 4 + i * 0.6, 1.4), kf * CFrame.new(0, 2 + i * 0.3, 0) * CFrame.Angles(0, rad(45), 0), GL)
		k.Transparency = 0.2
		local kc = part(m, BALL, V3(0.6, 2, 0.6), kf * CFrame.new(0, 2 + i * 0.3, 0), T.WHITE, NEON)
		kc.Transparency = 0.2
	end
	local pool = part(m, BALL, V3(4, 0.5, 3.4), CFrame.new(top + V3(3.4, 0.3, -2.6)), C(120, 200, 240))
	pool.Transparency = 0.3
	-- обломки на орбите с искрами
	for i = 1, many(10, 5) do
		local a = i * 0.63
		local at = c + V3(math.cos(a) * 14, math.sin(a * 2) * 3, math.sin(a) * 13)
		part(m, BALL, V3(2 + (i % 2), 1.6, 1.8), CFrame.new(at) * CFrame.Angles(a, i, 0), (i % 2 == 0) and RK_L or RK_D)
		local sp = part(m, BALL, V3(0.6, 0.6, 0.6), CFrame.new(at + V3(0.8, 1.2, 0.4)), T.WHITE, NEON)
		sp.Transparency = 0.2
	end
	K.floor(m, G, 1.3, { motes = 10 })
	part(m, BALL, V3(7, 1.0, 7), CFrame.new(0, G + 0.3, 0), K.DUST_D)
end

function M.seed(m)
	K.seedPad(m)
	-- малый астероид парит над пятачком на трёх нитях, с кратерами, мхом
	-- и ростком
	local c = V3(0, 9, 0)
	local cf = CFrame.new(c) * CFrame.Angles(rad(12), 0.5, 0)
	part(m, BALL, V3(11, 9, 10), cf, RK)
	part(m, BALL, V3(6, 5, 5.5), cf * CFrame.new(4, -2, 3), RK_D)
	part(m, BALL, V3(4, 3.6, 4), cf * CFrame.new(-4, 1, -3), RK_L)
	for i = 1, many(6, 3) do
		local a = i * 1.05
		local dir = T.dir(a, 0.2 * (i % 3) - 0.2)
		local at = cf * CFrame.new(dir.X * 5.4, dir.Y * 4.4, dir.Z * 5)
		local f = CFrame.lookAt(at.Position, (cf * CFrame.new(dir.X * 11, dir.Y * 9, dir.Z * 10)).Position) * CFrame.Angles(rad(-90), 0, 0)
		part(m, BALL, V3(2.2, 0.6, 2.2), f, RK_D)
		part(m, BALL, V3(2.6, 0.4, 2.6), f * CFrame.new(0, -0.15, 0), RK_L)
	end
	for i = 1, 3 do
		local a = i * 2.1
		local r = T.cyl(m, c + V3(math.cos(a) * 3, -3.6, math.sin(a) * 3), V3(math.cos(a) * 4, 0.8, math.sin(a) * 4), 0.5, GL, 0.2, NEON)
		r.Transparency = 0.3
	end
	part(m, BALL, V3(4, 1.4, 3.6), CFrame.new(c + V3(0, 4.4, 0)), MS)
	T.cyl(m, c + V3(0, 4.6, 0), c + V3(0.4, 8, 0), 0.8, C(80, 160, 110), 0.3)
	part(m, BALL, V3(2.4, 2.4, 2.4), CFrame.new(c + V3(0.4, 8.8, 0)), PK)
	part(m, BALL, V3(1.2, 1.2, 1.2), CFrame.new(c + V3(0, 10, -0.4)), PK_L)
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 0.5)
end

return M
