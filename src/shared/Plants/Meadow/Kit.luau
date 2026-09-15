--!nonstrict
-- Общие кирпичики набора луга: высота купола насыпи, лист с жилками,
-- цветок яблони/вишни/клубники, ягода-конус. Вынесены из Meadow, когда
-- растения разъехались по своим файлам (сентябрь 2026).
local Common = require(script.Parent.Parent.Common)
local part = Common.part
local vein, many = Common.vein, Common.many
local C = Common.C
local BALL = Common.BALL
local GRASS, FABRIC = Common.GRASS, Common.FABRIC

local Kit = {}

-- Height of Common.mound's dome at a given radius. Ground clutter dropped at
-- one flat height either floats off the slope or sinks inside it.
function Kit.domeY(rx, r)
	local t = math.clamp(r / rx, 0, 1)
	return rx * 0.22 + rx * 0.35 * math.sqrt(1 - t * t)
end

-- One leaf: the lamina, a darker underside so the blade has thickness, a
-- midrib and a few side veins. `face` looks along its own -Z, and that is
-- where the tip goes.
--
-- Every vein is given a sideways component on purpose. CFrame.lookAt along the
-- world up vector has no valid right vector and comes back NaN, and a NaN
-- CFrame throws the moment it is assigned to a part.
function Kit.leafy(m, face, len, wid, top, under, ribCol, ribs)
	part(m, BALL, Vector3.new(wid, 1.0, len), face, top, GRASS)
	part(m, BALL, Vector3.new(wid * 0.72, 0.7, len * 0.84),
		face * CFrame.new(0, -0.5, 0), under, GRASS)
	vein(m, (face * CFrame.new(0, 0.55, len * 0.42)).Position,
		(face * CFrame.new(wid * 0.06, 0.55, -len * 0.44)).Position, 0.8, ribCol)
	local n = many(ribs or 3, 1)
	for i = 1, n do
		local t = (i - 0.3) / n
		local s = (i % 2 == 0) and 1 or -1
		vein(m, (face * CFrame.new(0, 0.6, len * (0.36 - t * 0.66))).Position,
			(face * CFrame.new(s * wid * 0.40, 0.6, len * (0.20 - t * 0.66))).Position, 0.5, ribCol)
	end
end

-- Apple, cherry and strawberry are the same flower, so they share one builder:
-- five petals, a throat, stamens, and optionally the bud beside it that dates
-- the branch. Without the stamens the head reads as a paper disc.
function Kit.blossom(m, at, yaw, s, colA, colB, budCol, coreCol, budAt)
	local face = CFrame.new(at) * CFrame.Angles(math.rad(-64), yaw, 0)
	-- five is not a count to economise on: fewer and it stops being a blossom
	local n = many(5, 5)
	for p = 1, n do
		local pa = (p / n) * math.pi * 2
		part(m, BALL, Vector3.new(3.4 * s, 0.8, 3.8 * s),
			face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -2.2 * s) * CFrame.Angles(math.rad(-14), 0, 0),
			(p % 2 == 0) and colA or colB, FABRIC)
	end
	part(m, BALL, Vector3.new(2.0 * s, 1.2 * s, 2.0 * s), face * CFrame.new(0, 0, -0.3 * s), coreCol, FABRIC)
	local st = many(4, 2)
	for p = 1, st do
		local pa = p * 1.9
		part(m, BALL, Vector3.new(0.7 * s, 0.7 * s, 0.7 * s),
			face * CFrame.new(math.cos(pa) * 1.5 * s, math.sin(pa) * 1.5 * s, -1.4 * s), coreCol, FABRIC)
	end
	if budAt then
		part(m, BALL, Vector3.new(2.2 * s, 2.8 * s, 2.2 * s), CFrame.new(budAt), budCol, FABRIC)
		part(m, BALL, Vector3.new(1.7 * s, 1.3 * s, 1.7 * s),
			CFrame.new(budAt - Vector3.new(0, 1.4 * s, 0)), C(96, 150, 72), GRASS)
	end
end

-- A strawberry: a cone of ellipsoids with achenes pressed into the skin and a
-- collar of sepals over the shoulder. Unripe berries reuse it with pale tones.
function Kit.berryCone(m, top, body, shade, sheen, seedCol, sepal, scale)
	-- the cone: shoulder at depth 0, tip at depth 4.4·scale, radius falling
	-- with depth. One function for both the body and the achenes, so the
	-- seeds sit ON the skin: before, their rows were spaced by a number the
	-- body did not know, and the lower rows floated under the berry
	local function radAt(depth)
		local t = math.clamp(depth / (4.4 * scale), 0, 1)
		return 3.2 * scale * (1 - t * 0.78)
	end
	for i = 0, 4 do
		local depth = 0.6 + i * 1.0 * scale
		local w = radAt(depth) * 2
		part(m, BALL, Vector3.new(w, 3.0 * scale, w),
			CFrame.new(top + Vector3.new(0, -depth - 0.6, 0)),
			(i % 2 == 0) and body or shade, FABRIC)
	end
	part(m, BALL, Vector3.new(1.8 * scale, 2.4 * scale, 1.8 * scale), CFrame.new(top + Vector3.new(0, -5.6 * scale - 0.4, 0)), shade, FABRIC)
	part(m, BALL, Vector3.new(3.6 * scale, 2.6 * scale, 3.6 * scale),
		CFrame.new(top + Vector3.new(0.8, -2.0, 0.7)), sheen, FABRIC)
	local n = many(16, 8)
	for si = 0, n - 1 do
		local depth = (0.8 + (si % 4) * 1.1) * scale
		local sa = si * 1.9 + (si % 4) * 0.4
		local sr = radAt(depth) * 0.96
		local sy = -depth - 0.6
		part(m, BALL, Vector3.new(0.8, 0.55, 0.8),
			CFrame.new(top + Vector3.new(math.cos(sa) * sr, sy, math.sin(sa) * sr)), seedCol, FABRIC)
	end
	local ns = many(6, 4)
	for si = 0, ns - 1 do
		local sa = (si / ns) * math.pi * 2
		part(m, BALL, Vector3.new(4.4 * scale, 0.8, 3.4 * scale),
			CFrame.new(top + Vector3.new(math.cos(sa) * 2.4, -0.4, math.sin(sa) * 2.4))
				* CFrame.Angles(0, -sa, math.rad(22)), sepal, GRASS)
	end
end


return Kit
