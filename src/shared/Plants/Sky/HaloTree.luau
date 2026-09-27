--!nonstrict
-- НЕБО · слот 5 · Halo Tree · Rare. Мультяшный (Toon): дерево с кремовым
-- стволом в кольцах, крона — облачные клубы с перьями-листьями, над
-- макушкой парит золотой нимб с лучами и бусами, из-под кроны падают
-- перья, у подножия облачка, мятная трава и перья.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL, CYL = T.BALL, T.CYL
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local BK, BK_D = C(230, 214, 180), C(196, 176, 140)
local CL, CL_D, CL_L = K.CLOUD, K.CLOUD_D, C(255, 255, 255)
local GD, GD_L = K.GOLD, C(255, 236, 150)

-- перо мультяшное: пластина с стержнем и бородками по кромке
local function feather(m, f, len, col)
	part(m, BALL, V3(len * 0.32, 0.5, len), f * CFrame.new(0, 0, -len * 0.5), col)
	part(m, BALL, V3(0.3, 0.6, len * 0.9), f * CFrame.new(0, 0.2, -len * 0.5), GD)
	for k = 1, many(4, 2) do
		for s = -1, 1, 2 do
			part(m, BALL, V3(len * 0.12, 0.4, len * 0.16), f * CFrame.new(s * len * 0.16, 0.05, -len * (0.2 + k * 0.16)) * CFrame.Angles(0, s * rad(30), 0), CL_L)
		end
	end
	part(m, BALL, V3(len * 0.12, 0.5, len * 0.12), f * CFrame.new(0, 0.1, -len * 0.98), K.AZURE)
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 10, K.MINT, K.MINT_D)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(2), 0, rad(-3))
	local top = T.trunk(m, base, 24, 6.2, BK, BK_D, 5)
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.4
		T.cyl(m, base.Position + V3(0, 1, 0), base.Position + V3(math.cos(a) * 5, -0.3, math.sin(a) * 5), 2.0, BK_D, 0.4)
	end
	for k = 1, 3 do
		part(m, CYL, V3(0.6, 7.2, 7.2), base * CFrame.new(0, 4 + k * 5.5, 0) * CFrame.Angles(0, 0, rad(90)), GD)
	end
	for i, s in ipairs({ { 1, 0.4 }, { -1, -0.5 }, { 0.2, -1 }, { -0.5, 0.9 }, { 0.8, -0.8 } }) do
		local to = top + V3(s[1] * 9, 8, s[2] * 7)
		T.limb(m, top - V3(0, 2, 0), to, 2.8, BK_D)
		T.limb(m, to, to + V3(s[1] * 3, 4, s[2] * 3), 1.6, BK_D)
		-- перо на суку
		feather(m, CFrame.new((top - V3(0, 2, 0)):Lerp(to, 0.6)) * CFrame.Angles(0, i + 1, rad(-40)), 5, CL)
	end
	local cy = top.Y + 11
	local skin = T.crown(m, V3(0, cy, 0), {
		{ 0, 0, 0, 32, 20, 30, CL },
		{ 10, 4, 6, 22, 14, 20, CL_L },
		{ -11, 3, -4, 22, 14, 20, CL },
		{ 2, -4, -12, 20, 12, 18, CL_D },
		{ -1, 8, 2, 20, 12, 18, CL_L },
		{ 7, -3, 11, 18, 12, 17, CL_D },
	}, 0, 0)
	part(m, BALL, V3(30, 5, 28), CFrame.new(0, cy - 9, 0), CL_D)
	K.dressTree(m, { G = G, base = base, H = 24, d = 6.2, cc = V3(0, cy, 0), skin = skin,
		bark = { col = BK, colD = BK_D, colL = BK:Lerp(T.WHITE, 0.45) }, kind = "cloud", cloud = { CL, CL_L },
		hi = CL_L, lo = CL_D, bloom = { GD_L, T.WHITE }, metal = GD, ribbon = GD, roof = GD, seed = 1.7 })
	-- малые нимбы кружат вокруг кроны
	for k = 1, 3 do
		local hcf = CFrame.new(V3(0, cy, 0) + T.dir(k * 2.1 + 0.4, 0.1 + (k % 2) * 0.2) * 25) * CFrame.Angles(rad(15 * k), 0, rad(-12))
		T.hoop(m, hcf, 2.6, 10, 0.8, GD_L)
		local c2 = part(m, BALL, V3(1.2, 1.2, 1.2), hcf, C(255, 250, 220), NEON)
		c2.Transparency = 0.2
	end
	-- перья-листья по коже, золотые бусины между ними
	local r = Random.new(55)
	for i = 1, many(44, 22) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.3, 1.2)
		local dir = T.dir(a, e)
		local at = V3(0, cy, 0) + dir * (skin(dir) - 0.4)
		local lf = CFrame.lookAt(at, at + dir) * CFrame.Angles(rad(-90), 0, 0) * CFrame.Angles(0, r:NextNumber(0, math.pi), 0) * CFrame.Angles(rad(-12), 0, 0)
		feather(m, lf, 4.4 + r:NextNumber(0, 2), (i % 2 == 0) and CL_L or CL)
		if i % 3 == 0 then
			part(m, BALL, V3(1.2, 1.2, 1.2), CFrame.new(at + dir * 0.6), GD_L)
		end
	end
	-- нимб над макушкой: два обруча, лучи, бусы, лампа
	local hc = CFrame.new(0, cy + 16, 0) * CFrame.Angles(rad(8), 0, rad(-4))
	local ring = part(m, CYL, V3(1.4, 20, 20), hc * CFrame.Angles(0, 0, rad(90)), GD, NEON)
	ring.Transparency = 0.1
	local inner = part(m, CYL, V3(0.8, 15, 15), hc * CFrame.Angles(0, 0, rad(90)), CL_L)
	inner.Transparency = 0.6
	T.hoop(m, hc * CFrame.new(0, 0.8, 0), 10, 16, 1.4, GD_L)
	for k = 1, many(12, 6) do
		local a = k / 12 * math.pi * 2
		local ray = part(m, BALL, V3(0.6, 0.5, 5), hc * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -12.6), GD_L, NEON)
		ray.Transparency = 0.3
	end
	local core = part(m, BALL, V3(2.6, 2.6, 2.6), hc, C(255, 250, 220), NEON)
	core.Transparency = 0.2
	T.glow(core, C(255, 230, 160), 22, 0.9)
	-- падающие перья и золотые искры
	for i = 1, many(8, 4) do
		local a = i * 0.8
		feather(m, CFrame.new(math.cos(a) * (10 + (i % 3) * 3), G + 5 + (i % 4) * 5, math.sin(a) * (10 + (i % 3) * 3)) * CFrame.Angles(rad(30), a, rad(20)), 4, CL_L)
	end
	T.motes(m, V3(0, cy + 4, 0), 10, 14, GD_L, 56, 0.6, 0.3)
	K.floor(m, G, 0.9)
	T.butterfly(m, V3(-13, G + 28, 6), rad(50), GD_L, CL)
end

function M.seed(m)
	K.seedPad(m)
	-- зерно кремовое с золотым обручем-нимбом над макушкой, перья вокруг,
	-- искры
	local cf = CFrame.new(0, 6.6, 0) * CFrame.Angles(rad(4), rad(20), rad(-6))
	T.kernel(m, cf, 9, 11, 8.6, BK, C(250, 240, 220), BK_D)
	T.speckle(m, cf, 9, 11, 8.6, 8, 1.0, { BK_D }, 6, { -0.5, 0.5 })
	part(m, BALL, V3(1.6, 1.8, 1.6), cf * CFrame.new(0, 5.6, 0), BK_D)
	local hc = CFrame.new(0, 15, 0) * CFrame.Angles(rad(10), 0, rad(-6))
	local ring = part(m, CYL, V3(1.0, 9, 9), hc * CFrame.Angles(0, 0, rad(90)), GD, NEON)
	ring.Transparency = 0.1
	T.hoop(m, hc * CFrame.new(0, 0.6, 0), 4.5, 10, 0.9, GD_L)
	for k = 1, 6 do
		local a = k * 1.05
		local ray = part(m, BALL, V3(0.4, 0.4, 2.6), hc * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -5.8), GD_L, NEON)
		ray.Transparency = 0.3
	end
	for i = 1, many(5, 3) do
		local a = i * 1.26 + 0.4
		feather(m, CFrame.new(math.cos(a) * 5.4, 1.2 + (i % 2) * 2, math.sin(a) * 5.4) * CFrame.Angles(rad(70), a, 0), 4, CL)
	end
	T.motes(m, V3(0, 10, 0), 5, 6, GD_L, 7, 0.5)
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 0.9)
end

return M
