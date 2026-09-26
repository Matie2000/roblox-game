-- МОСТ ЧЕРЕЗ ОКЕАН — заново, под новые границы, с деталями (Edit, MCP
-- execute_luau или командная строка Studio; `require` не нужен).
-- 16 сентября 2026, ночь; владелец: «пофикси мостик на территории с водой
-- и добавь больше деталей на него». Старый мост (396 деталей, растянутые
-- плиты 15…22 студов, разной длины после трёх растяжек) сносится целиком,
-- новый кладётся прямой линией от последнего камня тропы перед океаном
-- к первому за ним, с заездами по 36 студов на суше с обеих сторон.
--
-- Из чего: настил — твёрдые плиты по 12 студов (по ним ходят) и поверх
-- доски поперёк с зазором в два тона (декор), три продольных балки снизу;
-- сваи по обе стороны каждые 12 студов от дна до перил, с колпаком,
-- под настилом крест-накрест раскосы, у воды пенное кольцо и водоросли
-- на каждой второй; перила — поручень, балясины через 4 студа, канат
-- с провисом между сваями; фонари на кронштейнах на каждой четвёртой
-- свае (четыре из них с лампой — бюджет света); у заездов бочки, ящики
-- и бухты каната. ~2 300 деталей; твёрдые только плиты настила и сваи.
-- Границы океана и осевая дорожки берутся ЖИВЫМИ: числа в шапке пережили
-- три переезда карты и в последний раз оставили мост обрезанным на входе
-- (владелец: «мостик обрезан, пофикси» и «мостик в конце чуть съехал»).
-- Z0/Z1 — из Config.zones, X у берегов — из атрибута `PathLine` соседних
-- локаций (камней тропы после мультяшной переделки нет).
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Z0, Z1 = 2370.1, 3072.6
do
	for _, z in ipairs(Config.zones) do
		if z.theme == "ocean" then
			Z0, Z1 = z.z0, z.z1
		end
	end
end
local XA, XB
do
	local function lineOf(theme)
		for _, z in ipairs(Config.zones) do
			if z.theme == theme then
				local f = workspace.Map.Scenery:FindFirstChild(z.id .. "_" .. theme)
				local saved = f and f:GetAttribute("PathLine")
				if saved and #saved > 0 then
					local pts = {}
					for x, zz in string.gmatch(saved, "([-%d%.]+),([-%d%.]+)") do
						table.insert(pts, { x = tonumber(x), z = tonumber(zz) })
					end
					return pts
				end
			end
		end
		return nil
	end
	local before = lineOf("jungle")
	if before and #before > 0 then
		XA = before[#before].x
	end
	local after = lineOf("sakura")
	if after and #after > 0 then
		XB = after[1].x
	end
	-- запасной путь: камни тропы, если они ещё где-то есть
	if not XA or not XB then
		local b, a
		for _, part in ipairs(workspace.Map.Path:GetChildren()) do
			if part:IsA("BasePart") then
				local z = part.Position.Z
				if z < Z0 and z > Z0 - 80 and (not b or z > b.Position.Z) then b = part end
				if z > Z1 and z < Z1 + 80 and (not a or z < a.Position.Z) then a = part end
			end
		end
		XA = XA or (b and b.Position.X) or 4.15
		XB = XB or (a and a.Position.X) or -24.06
	end
end
local RAMP = 36                        -- заезд на суше, студов
local DECK_Y, LAND_Y = 7.0, 0.3        -- высота настила и земли у заезда
local W = 14                           -- ширина настила
local SEG, POST, BAL = 12, 12, 4       -- шаг плит, свай, балясин

local map = workspace.Map
local sea = map.Scenery.Sea
local old = sea:FindFirstChild("Bridge")
if old then old:Destroy() end
local root = Instance.new("Folder")
root.Name = "Bridge"

local S = Vector3.new(XA, 0, Z0 - RAMP)
local E = Vector3.new(XB, 0, Z1 + RAMP)
local D = (E - S)
local LEN = D.Magnitude
local d = D.Unit
local r = Vector3.new(d.Z, 0, -d.X)   -- вправо от хода
local function smooth(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function height(s)
	if s < RAMP then return LAND_Y + (DECK_Y - LAND_Y) * smooth(s / RAMP) end
	if s > LEN - RAMP then return LAND_Y + (DECK_Y - LAND_Y) * smooth((LEN - s) / RAMP) end
	return DECK_Y
end
local function at(s, ox, oy)
	return S + d * s + r * (ox or 0) + Vector3.new(0, height(s) + (oy or 0), 0)
end

local n = 0
local WOOD = Enum.Material.Wood
local PLANK = Enum.Material.WoodPlanks
local C_DARK = Color3.fromRGB(96, 66, 42)
local C_MID = Color3.fromRGB(134, 96, 60)
local C_LIGHT = Color3.fromRGB(160, 118, 74)
local C_LIGHT2 = Color3.fromRGB(150, 108, 66)
local C_ROPE = Color3.fromRGB(196, 172, 122)
local C_IRON = Color3.fromRGB(70, 72, 78)
local rng = Random.new(1707)

local function part(size, cf, color, material, collide, parent, shape)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or WOOD
	p.Anchored = true
	p.CanCollide = collide == true
	p.CanQuery = collide == true
	p.CanTouch = false
	p.CastShadow = collide == true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent or root
	n += 1
	return p
end
-- Рама вдоль отрезка. lookAt на вертикали вырождается (взгляд параллелен
-- «верху»), поэтому верх подбирается сам: для стоячих свай и балясин — +Z.
local function frameZ(a, b)
	local dir = (b - a).Unit
	local up = math.abs(dir.Y) > 0.99 and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)
	local x = up:Cross(dir).Unit
	local y = dir:Cross(x)
	return CFrame.fromMatrix((a + b) / 2, x, y, dir)
end
local function frameX(a, b)
	local dir = (b - a).Unit
	local up = math.abs(dir.Y) > 0.99 and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)
	local z = dir:Cross(up).Unit
	local y = z:Cross(dir)
	return CFrame.fromMatrix((a + b) / 2, dir, y, z)
end
-- отрезок между двумя точками: Z детали вдоль отрезка
local function beam(a, b, w, h, color, material, collide, parent)
	return part(Vector3.new(w, h, (b - a).Magnitude), frameZ(a, b), color, material, collide, parent)
end
-- цилиндр вдоль отрезка (локальная X вдоль)
local function rod(a, b, dia, color, material, parent)
	return part(Vector3.new((b - a).Magnitude, dia, dia), frameX(a, b), color, material or WOOD, false, parent, Enum.PartType.Cylinder)
end

----------------------------------------------------------------
-- Настил
----------------------------------------------------------------
local deck = Instance.new("Model"); deck.Name = "Deck"; deck.Parent = root
local s = 0
while s < LEN - 0.01 do
	local s2 = math.min(LEN, s + SEG)
	-- плита чуть ниже верха досок (0.05): по ней ходят, в зазорах между
	-- досками она читается чёрным подполом, и z-fighting-а с досками нет
	beam(at(s, 0, -0.15), at(s2, 0, -0.15), W, 0.8, C_DARK, WOOD, true, deck)
	-- балки снизу
	for _, ox in ipairs({ -W / 2 + 0.7, 0, W / 2 - 0.7 }) do
		beam(at(s, ox, -1.35), at(s2, ox, -1.35), 1.0, 1.1, C_DARK, WOOD, false, deck)
	end
	s = s2
end
-- доски поперёк с зазором
local ps = 0.6
local tone = 0
while ps < LEN - 1.2 do
	local c = (tone % 3 == 0) and C_LIGHT or ((tone % 3 == 1) and C_LIGHT2 or C_MID)
	local a, b = at(ps, -W / 2 + 0.3, 0.12), at(ps, W / 2 - 0.3, 0.12)
	local mid = (a + b) / 2
	local pitch = (at(ps + 1, 0, 0) - at(ps - 1, 0, 0)).Unit
	local across = (b - a).Unit
	-- X поперёк, Y — верх доски (наклон заезда учтён), Z вдоль моста
	local cf = CFrame.fromMatrix(mid, across, pitch:Cross(across), across:Cross(pitch:Cross(across)))
	part(Vector3.new(W - 0.6, 0.35, 2.4), cf, c, PLANK, false, deck)
	ps += 2.95
	tone += 1
end

----------------------------------------------------------------
-- Сваи, раскосы, перила
----------------------------------------------------------------
local piles = Instance.new("Model"); piles.Name = "Piles"; piles.Parent = root
local rails = Instance.new("Model"); rails.Name = "Rails"; rails.Parent = root
local lamps = Instance.new("Model"); lamps.Name = "Lanterns"; lamps.Parent = root
local RAIL_H = 3.6
local postCount = 0
local lightsLeft = 4
local postS = {}
s = 0
while s <= LEN + 0.01 do
	postS[#postS + 1] = s
	s += POST
end
if postS[#postS] < LEN - 1 then postS[#postS + 1] = LEN end
for i, ps in ipairs(postS) do
	local inWater = ps > RAMP and ps < LEN - RAMP
	for side = -1, 1, 2 do
		local ox = side * (W / 2 + 0.3)
		local top = at(ps, ox, RAIL_H + 0.5)
		local bottom = Vector3.new(top.X, -1.5, top.Z)
		-- свая — ПРОХОДИМАЯ (владелец, 20 сентября 2026: «столбики, чтобы
		-- игрок не врезался в них, а проходил насквозь»): на скорости 200+
		-- свая у кромки настила ловила бегуна; твёрдым остаётся только настил
		beam(bottom, top, 1.4, 1.4, C_DARK, WOOD, false, piles)
		-- колпак
		part(Vector3.new(1.9, 0.5, 1.9), CFrame.new(top + Vector3.new(0, 0.25, 0)), C_MID, WOOD, false, piles)
		part(Vector3.new(1.1, 0.5, 1.1), CFrame.new(top + Vector3.new(0, 0.7, 0)), C_DARK, WOOD, false, piles)
		-- пена и водоросли у воды
		if inWater then
			local wl = Vector3.new(top.X, 3.55, top.Z)
			part(Vector3.new(0.2, 2.8, 2.8), CFrame.new(wl) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(236, 244, 248), Enum.Material.SmoothPlastic, false, piles, Enum.PartType.Cylinder)
			if i % 2 == 0 then
				for k = 1, 3 do
					local ang = rng:NextNumber(0, math.pi * 2)
					local off = Vector3.new(math.cos(ang), 0, math.sin(ang)) * 0.9
					local p = part(Vector3.new(0.5, rng:NextNumber(1.6, 2.6), 0.9), CFrame.new(wl + off + Vector3.new(0, -0.6, 0)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), ang, rng:NextNumber(-0.2, 0.2)),
						Color3.fromRGB(46, 120, 70), Enum.Material.Grass, false, piles)
					p.Transparency = 0.1
				end
			end
		end
		postCount += 1
	end
	-- раскосы крест-накрест под настилом между парой свай
	if inWater then
		local l = at(ps, -W / 2 - 0.3, -1.2)
		local rr = at(ps, W / 2 + 0.3, -1.2)
		beam(Vector3.new(l.X, 0.2, l.Z), Vector3.new(rr.X, rr.Y - 0.6, rr.Z), 0.6, 0.6, C_DARK, WOOD, false, piles)
		beam(Vector3.new(rr.X, 0.2, rr.Z), Vector3.new(l.X, l.Y - 0.6, l.Z), 0.6, 0.6, C_DARK, WOOD, false, piles)
		beam(Vector3.new(l.X, 1.8, l.Z), Vector3.new(rr.X, 1.8, rr.Z), 0.6, 0.6, C_DARK, WOOD, false, piles)
	end
	-- перила до следующей сваи
	local nxt = postS[i + 1]
	if nxt then
		for side = -1, 1, 2 do
			local ox = side * (W / 2 + 0.3)
			beam(at(ps, ox, RAIL_H), at(nxt, ox, RAIL_H), 0.8, 0.6, C_MID, WOOD, false, rails)
			-- канат с провисом: два звена
			local a, b = at(ps, ox, 2.0), at(nxt, ox, 2.0)
			local m = (a + b) / 2 - Vector3.new(0, 0.55, 0)
			rod(a, m, 0.32, C_ROPE, Enum.Material.Fabric, rails)
			rod(m, b, 0.32, C_ROPE, Enum.Material.Fabric, rails)
			-- балясины
			local bs = ps + BAL
			while bs < nxt - 1 do
				beam(at(bs, ox, 0.1), at(bs, ox, RAIL_H - 0.3), 0.5, 0.5, C_LIGHT2, WOOD, false, rails)
				bs += BAL
			end
		end
	end
	-- фонарь на каждой четвёртой свае, стороны чередуются
	if i % 4 == 2 then
		local side = (i % 8 == 2) and 1 or -1
		local ox = side * (W / 2 + 0.3)
		local top = at(ps, ox, RAIL_H + 0.5)
		local out = r * side
		-- кронштейн наружу и вверх
		local arm = beam(top + Vector3.new(0, 0.9, 0), top + Vector3.new(0, 0.9, 0) + out * 1.8, 0.4, 0.4, C_IRON, Enum.Material.Metal, false, lamps)
		beam(top + Vector3.new(0, -0.6, 0), top + Vector3.new(0, 0.9, 0) + out * 1.6, 0.3, 0.3, C_IRON, Enum.Material.Metal, false, lamps)
		local hang = top + Vector3.new(0, 0.9, 0) + out * 1.7
		rod(hang, hang - Vector3.new(0, 1.0, 0), 0.18, C_IRON, Enum.Material.Metal, lamps)
		local body = hang - Vector3.new(0, 1.8, 0)
		part(Vector3.new(1.3, 0.35, 1.3), CFrame.new(body + Vector3.new(0, 0.75, 0)), C_IRON, Enum.Material.Metal, false, lamps)
		local glass = part(Vector3.new(0.9, 1.1, 0.9), CFrame.new(body), Color3.fromRGB(255, 196, 96), Enum.Material.Neon, false, lamps)
		part(Vector3.new(1.3, 0.3, 1.3), CFrame.new(body - Vector3.new(0, 0.7, 0)), C_IRON, Enum.Material.Metal, false, lamps)
		for k = 0, 3 do
			local ang = k * math.pi / 2 + math.pi / 4
			part(Vector3.new(0.14, 1.1, 0.14), CFrame.new(body + Vector3.new(math.cos(ang) * 0.6, 0, math.sin(ang) * 0.6)), C_IRON, Enum.Material.Metal, false, lamps)
		end
		if lightsLeft > 0 and i % 8 == 2 and (i - 2) % 16 == 0 then
			local L = Instance.new("PointLight")
			L.Color = Color3.fromRGB(255, 200, 120)
			L.Range = 18
			L.Brightness = 0.8
			L.Parent = glass
			lightsLeft -= 1
		end
	end
end

----------------------------------------------------------------
-- Мелочь у заездов
----------------------------------------------------------------
local props = Instance.new("Model"); props.Name = "Props"; props.Parent = root
local function barrel(pos, yaw)
	local cf = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	part(Vector3.new(2.6, 2.2, 2.2), cf * CFrame.Angles(0, 0, math.rad(90)), C_LIGHT2, WOOD, false, props, Enum.PartType.Cylinder)
	for _, dy in ipairs({ -0.8, 0.8 }) do
		part(Vector3.new(0.25, 2.3, 2.3), cf * CFrame.new(0, dy, 0) * CFrame.Angles(0, 0, math.rad(90)), C_IRON, Enum.Material.Metal, false, props, Enum.PartType.Cylinder)
	end
end
local function crate(pos, yaw, size)
	local cf = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	part(Vector3.new(size, size, size), cf, C_LIGHT, WOOD, false, props)
	for _, ang in ipairs({ 0, math.pi / 2 }) do
		part(Vector3.new(size + 0.1, 0.35, size + 0.1), cf * CFrame.Angles(0, ang, 0), C_DARK, WOOD, false, props)
	end
	part(Vector3.new(size * 1.3, 0.3, 0.3), cf * CFrame.new(0, 0, size / 2 + 0.05) * CFrame.Angles(0, 0, math.rad(45)), C_DARK, WOOD, false, props)
end
local function coil(pos)
	part(Vector3.new(0.5, 2.2, 2.2), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), C_ROPE, Enum.Material.Fabric, false, props, Enum.PartType.Cylinder)
	part(Vector3.new(0.7, 1.0, 1.0), CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), C_DARK, WOOD, false, props, Enum.PartType.Cylinder)
end
for _, e in ipairs({ { s = 6, side = 1 }, { s = LEN - 6, side = -1 } }) do
	local base = at(e.s, e.side * (W / 2 - 2.2), 0.9)
	barrel(base + Vector3.new(0, 0.3, 0), 0.4)
	barrel(base + r * (e.side * -2.6) + Vector3.new(0, 0.3, 0), 1.1)
	crate(at(e.s + 4.5, e.side * (W / 2 - 2.0), 1.05), 0.3, 1.9)
	crate(at(e.s + 4.5, e.side * (W / 2 - 2.0), 2.7), 0.8, 1.3)
	coil(at(e.s + 8, e.side * (W / 2 - 1.6), 0.35))
end

root.Parent = sea
return ("мост: %d деталей, длина %.0f, свай %d, фонарей с лампой %d, x %.2f → %.2f"):format(n, LEN, postCount, 4 - lightsLeft, XA, XB)
