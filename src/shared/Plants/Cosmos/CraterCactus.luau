--!nonstrict
-- КОСМОС · слот 4 · Crater Cactus · Uncommon. Мультяшный (Toon): сине-серый
-- кактус с руками, по телу кратеры-выемки с ободом и светящиеся колючки,
-- рёбра по телу, на макушке розовый цветок с бутонами, малый кактус,
-- лунная пыль и кратеры у подножия.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL = T.BALL
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local CA, CA_D, CA_L = C(100, 140, 190), C(70, 100, 150), C(140, 180, 220)
local PK, PK_L = C(255, 120, 200), C(255, 180, 230)

local function craters(m, cf, sx, sy, sz, n, seed)
	local rng = Random.new(seed)
	for _ = 1, many(n, 3) do
		local a, e = rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.5, 0.7)
		local dir = T.dir(a, e)
		local at = cf * CFrame.new(dir.X * sx * 0.5, dir.Y * sy * 0.5, dir.Z * sz * 0.5)
		local d = rng:NextNumber(1.8, 3.4)
		local f = CFrame.lookAt(at.Position, (cf * CFrame.new(dir.X * sx, dir.Y * sy, dir.Z * sz)).Position) * CFrame.Angles(rad(-90), 0, 0)
		part(m, BALL, V3(d, 0.8, d), f, CA_D)
		part(m, BALL, V3(d * 1.2, 0.5, d * 1.2), f * CFrame.new(0, -0.2, 0), CA_L)
		for k = 1, 3 do
			local ka = k * 2.1 + d
			part(m, BALL, V3(d * 0.3, 0.4, d * 0.3), f * CFrame.new(math.cos(ka) * d * 0.55, 0.05, math.sin(ka) * d * 0.55), CA_L)
		end
		local sp = part(m, BALL, V3(0.5, 2.2, 0.5), f * CFrame.new(0, 1.0, 0), C(200, 240, 255), NEON)
		sp.Transparency = 0.2
	end
end

-- рёбра по телу кактуса
local function ribs(m, cf, sx, sy, n)
	for k = 1, many(n, 4) do
		local a = k / n * math.pi * 2
		part(m, BALL, V3(sx * 0.14, sy * 0.86, sx * 0.14), cf * CFrame.new(math.cos(a) * sx * 0.47, 0, math.sin(a) * sx * 0.47), CA_L)
	end
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 9.5, K.DUST, K.DUST_D)
	local body = CFrame.new(0, G + 12, 0) * CFrame.Angles(0, 0, rad(-3))
	part(m, BALL, V3(11, 26, 11), body, CA)
	ribs(m, body, 11, 26, 8)
	craters(m, body, 11, 26, 11, 10, 4)
	for _, s in ipairs({ { 1, 0.2, 8 }, { -1, -0.3, 13 }, { 0.3, 1, 17 } }) do
		local a0 = body * CFrame.new(s[1] * 4, s[3] - 12, s[2] * 4)
		local a1 = a0 * CFrame.new(s[1] * 5, 1, s[2] * 3)
		local a2 = a1 * CFrame.new(0, 8, 0)
		T.cyl(m, a0.Position, a1.Position, 6, CA, 1)
		part(m, BALL, V3(6.6, 6.6, 6.6), a1, CA)
		part(m, BALL, V3(6.4, 12, 6.4), a2 * CFrame.new(0, -2, 0), CA)
		ribs(m, a2 * CFrame.new(0, -2, 0), 6.4, 12, 6)
		craters(m, a2 * CFrame.new(0, -2, 0), 6.4, 12, 6.4, 4, 5 + s[3])
		part(m, BALL, V3(3, 3, 3), a2 * CFrame.new(0, 4.4, 0), PK_L)
		part(m, BALL, V3(1.6, 1.8, 1.6), a2 * CFrame.new(0, 5.6, 0), PK)
	end
	local face = CFrame.new(body.Position + V3(0, 13.4, 0))
	T.flower(m, face, 8, 5, 3.4, PK, PK_L, 2.4, C(255, 240, 150), 10, 2)
	for k = 1, 3 do
		local a = k * 2.1
		local bf = CFrame.new(body.Position + V3(math.cos(a) * 4, 12.6, math.sin(a) * 4))
		part(m, BALL, V3(2.2, 3.2, 2.2), bf, PK)
		part(m, BALL, V3(1.2, 1.6, 1.2), bf * CFrame.new(0, 1.8, 0), PK_L)
	end
	-- малый кактус и лежачий кактус-шар
	local b2 = CFrame.new(7.5, G + 4, 4)
	part(m, BALL, V3(5, 8, 5), b2, CA)
	ribs(m, b2, 5, 8, 5)
	craters(m, b2, 5, 8, 5, 3, 9)
	part(m, BALL, V3(2.2, 2.2, 2.2), b2 * CFrame.new(0, 4.4, 0), PK)
	local b3 = CFrame.new(-6.5, G + 2.4, -5)
	part(m, BALL, V3(4.4, 4, 4.4), b3, CA_D)
	ribs(m, b3, 4.4, 4, 5)
	craters(m, b3, 4.4, 4, 4.4, 2, 13)
	K.floor(m, G, 1.1, { motes = 6 })
	T.beetle(m, body * CFrame.new(4.6, -6, 3.2) * CFrame.Angles(rad(-20), rad(60), rad(70)), 1.0, C(60, 200, 220))
end

function M.seed(m)
	K.seedPad(m)
	-- шарик кактуса в кратерах с рёбрами, ростком и цветком
	local cf = CFrame.new(0, 7, 0) * CFrame.Angles(rad(4), rad(20), 0)
	T.kernel(m, cf, 12, 11, 12, CA, CA_L, CA_D)
	ribs(m, cf, 12, 11, 6)
	craters(m, cf, 12, 11, 12, 6, 12)
	T.cyl(m, (cf * CFrame.new(0, 5, 0)).Position, (cf * CFrame.new(0.6, 9.5, 0)).Position, 1.6, CA_L, 0.4)
	part(m, BALL, V3(2.6, 2.6, 2.6), cf * CFrame.new(0.6, 10, 0), PK)
	part(m, BALL, V3(1.2, 1.2, 1.2), cf * CFrame.new(0.2, 11.2, -0.4), PK_L)
	for k = 1, 5 do
		local a = k * 1.26
		part(m, BALL, V3(1.2, 0.5, 2.0), cf * CFrame.new(0.6, 10, 0) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0.6, -1.4) * CFrame.Angles(rad(-30), 0, 0), PK_L)
	end
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 0.8)
end

return M
