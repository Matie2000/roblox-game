-- РАСТЯЖКА ЛОКАЦИЙ ПО Z — кусочно-линейный ремап (Edit, MCP execute_luau
-- или командная строка Studio; `require` не нужен, всё в одном файле).
--
-- OLD — границы локаций, которые тянутся, по возрастанию (границы берутся
-- из Config.zones / геометрии стен, не круглые), F — множитель длины
-- каждого промежутка OLD[i]..OLD[i+1]. Всё после OLD[#OLD] едет на общий
-- сдвиг. DRY = true — только счёт, без правок.
--
-- Правила переезда (см. NOTES.md «Удлинение локаций 3…8»):
-- что тянется вдоль Z (земля, стены, изнанка, море, мост, кладка) —
-- по деталям, за оба конца; круглое (Ball, Cylinder, SpecialMesh Sphere)
-- никогда не тянется; убранство — кластерами по касанию коробок (сетка 6,
-- зазор 0.35), кластер короче 100 студов едет целиком по центроиду;
-- камни тропы и задник — только переезд. Layout.ZoneEnd переписывается.
-- Config.zones и счёт нор на локацию править руками после.
--
-- История: 15 сентября 2026 — локации 3…8 (OLD = 1213.2, 1596, 2031.6,
-- 2518.8, 3073.2, 3703.2, 4408.8; F = 1.06, 1.12, 1.18, 1.24, 1.30, 1.36);
-- тем же вечером — джунгли ×1.5 (OLD = 1213.2, 1619; F = 1.5).
local DRY = true   -- ставить false для применения
local OLD = { 1213.2, 1619 }
local F = { 1.5 }
local Z0 = OLD[1]
local N = #OLD - 1
local NEW = { Z0 }
for i = 1, N do NEW[i + 1] = NEW[i] + (OLD[i + 1] - OLD[i]) * F[i] end
local END, NEWEND = OLD[N + 1], NEW[N + 1]
local DELTA = NEWEND - END
local function remap(z)
	if z <= Z0 then return z end
	if z >= END then return z + DELTA end
	for i = 1, N do
		if z < OLD[i + 1] then return NEW[i] + (z - OLD[i]) * F[i] end
	end
	return z + DELTA
end
local function zInfo(p)
	local cf, sz = p.CFrame, p.Size
	local rx, ux, lx = math.abs(cf.RightVector.Z), math.abs(cf.UpVector.Z), math.abs(cf.LookVector.Z)
	local half = rx * sz.X / 2 + ux * sz.Y / 2 + lx * sz.Z / 2
	local axis = (rx >= ux and rx >= lx) and "X" or (ux >= lx and "Y" or "Z")
	local along = math.max(rx, ux, lx)
	return half, axis, along
end
local stats = { moved = 0, stretched = 0, models = 0, clustersRigid = 0, clustersLong = 0, skipped = 0 }
local function movePart(p, dz)
	if dz == 0 then return end
	if not DRY then p.CFrame = p.CFrame + Vector3.new(0, 0, dz) end
	stats.moved += 1
end
-- Короче восьми студов вдоль Z деталь не тянется, а едет: у декора это
-- листья, комья, шары, и растянутый лист читался бы ошибкой. Исключение —
-- КЛАДКА: кирпич 7 студов при ×1.5 переехал бы с зазором в полкирпича,
-- и стена стала бы пунктиром; для `_masonry` порог 2 — кирпич становится
-- длиннее, швы остаются швами (так делалось и при растяжке коридора).
local STRETCH_MIN = 8
local MASONRY_MIN = 2
local function isRound(p)
	if p:IsA("Part") and (p.Shape == Enum.PartType.Ball or p.Shape == Enum.PartType.Cylinder) then return true end
	local m = p:FindFirstChildWhichIsA("SpecialMesh")
	return m ~= nil and m.MeshType == Enum.MeshType.Sphere
end
local function partRule(p, minLen)
	local half, axis, along = zInfo(p)
	local z = p.Position.Z
	if half * 2 >= (minLen or STRETCH_MIN) and along > 0.9 and not isRound(p) then
		local a, b = remap(z - half), remap(z + half)
		local newHalf = (b - a) / 2
		local k = newHalf / half
		if not DRY then
			local sz = p.Size
			if axis == "X" then sz = Vector3.new(sz.X * k, sz.Y, sz.Z)
			elseif axis == "Y" then sz = Vector3.new(sz.X, sz.Y * k, sz.Z)
			else sz = Vector3.new(sz.X, sz.Y, sz.Z * k) end
			p.Size = sz
			p.CFrame = p.CFrame + Vector3.new(0, 0, (a + b) / 2 - z)
		end
		stats.stretched += 1
	else
		movePart(p, remap(z) - z)
	end
end
local function moveRigid(parts)
	local cz, n = 0, 0
	for _, p in ipairs(parts) do cz += p.Position.Z; n += 1 end
	cz /= n
	local dz = remap(cz) - cz
	for _, p in ipairs(parts) do movePart(p, dz) end
end
local function clusters(parts)
	local cell = 6
	local grid, boxes = {}, {}
	for i, p in ipairs(parts) do
		local cf, sz = p.CFrame, p.Size
		local hx = math.abs(cf.RightVector.X) * sz.X / 2 + math.abs(cf.UpVector.X) * sz.Y / 2 + math.abs(cf.LookVector.X) * sz.Z / 2
		local hy = math.abs(cf.RightVector.Y) * sz.X / 2 + math.abs(cf.UpVector.Y) * sz.Y / 2 + math.abs(cf.LookVector.Y) * sz.Z / 2
		local hz = math.abs(cf.RightVector.Z) * sz.X / 2 + math.abs(cf.UpVector.Z) * sz.Y / 2 + math.abs(cf.LookVector.Z) * sz.Z / 2
		local c = cf.Position
		boxes[i] = { c.X - hx, c.X + hx, c.Y - hy, c.Y + hy, c.Z - hz, c.Z + hz }
		for gx = math.floor((c.X - hx) / cell), math.floor((c.X + hx) / cell) do
			for gy = math.floor((c.Y - hy) / cell), math.floor((c.Y + hy) / cell) do
				for gz = math.floor((c.Z - hz) / cell), math.floor((c.Z + hz) / cell) do
					local key = gx .. ":" .. gy .. ":" .. gz
					local b = grid[key]; if not b then b = {}; grid[key] = b end
					b[#b + 1] = i
				end
			end
		end
	end
	local parent = {}
	for i = 1, #parts do parent[i] = i end
	local function find(i) while parent[i] ~= i do parent[i] = parent[parent[i]]; i = parent[i] end return i end
	local PAD = 0.35
	for _, bucket in pairs(grid) do
		for a = 1, #bucket do
			local i = bucket[a]; local bi = boxes[i]
			for b = a + 1, #bucket do
				local j = bucket[b]
				if find(i) ~= find(j) then
					local bj = boxes[j]
					if bi[1] <= bj[2] + PAD and bj[1] <= bi[2] + PAD and bi[3] <= bj[4] + PAD and bj[3] <= bi[4] + PAD and bi[5] <= bj[6] + PAD and bj[5] <= bi[6] + PAD then
						parent[find(i)] = find(j)
					end
				end
			end
		end
	end
	local groups = {}
	for i = 1, #parts do
		local r = find(i)
		local g = groups[r]; if not g then g = { parts = {}, zmin = math.huge, zmax = -math.huge }; groups[r] = g end
		g.parts[#g.parts + 1] = parts[i]
		g.zmin = math.min(g.zmin, boxes[i][5]); g.zmax = math.max(g.zmax, boxes[i][6])
	end
	return groups
end
local function partsOf(inst)
	local out = {}
	if inst:IsA("BasePart") then out[1] = inst end
	for _, d in ipairs(inst:GetDescendants()) do if d:IsA("BasePart") then out[#out + 1] = d end end
	return out
end
local function inRange(parts)
	for _, p in ipairs(parts) do if p.Position.Z > Z0 - 1 then return true end end
	return false
end
local LONG_CLUSTER = 100
local function clusterRule(inst)
	local parts = partsOf(inst)
	if #parts == 0 or not inRange(parts) then stats.skipped += 1; return end
	stats.models += 1
	for _, g in pairs(clusters(parts)) do
		if g.zmax - g.zmin >= LONG_CLUSTER then
			stats.clustersLong += 1
			for _, p in ipairs(g.parts) do partRule(p) end
		else
			stats.clustersRigid += 1
			moveRigid(g.parts)
		end
	end
end
local function perPart(inst, minLen)
	local parts = partsOf(inst)
	if not inRange(parts) then stats.skipped += 1; return end
	for _, p in ipairs(parts) do partRule(p, minLen) end
end
local function rigidModel(inst)
	local parts = partsOf(inst)
	if #parts == 0 or not inRange(parts) then stats.skipped += 1; return end
	moveRigid(parts)
end
local CHS = game:GetService("ChangeHistoryService")
if not DRY then pcall(function() CHS:SetWaypoint("before zone stretch") end) end
local map = workspace.Map
for _, name in ipairs({ "Ground", "Walls", "Underside" }) do
	local f = map:FindFirstChild(name)
	if f then for _, ch in ipairs(f:GetChildren()) do perPart(ch) end end
end
local path = map:FindFirstChild("Path")
if path then
	for _, ch in ipairs(path:GetChildren()) do
		if ch:IsA("BasePart") then partRule(ch) else clusterRule(ch) end
	end
end
local scenery = map:FindFirstChild("Scenery")
if scenery then
	for _, zone in ipairs(scenery:GetChildren()) do
		if zone.Name == "Sea" then
			for _, ch in ipairs(zone:GetChildren()) do perPart(ch) end
		elseif zone.Name ~= "0_base" and zone.Name ~= "1_meadow" and zone.Name ~= "2_tropics" then
			for _, m in ipairs(zone:GetChildren()) do
				if m.Name:match("_masonry$") then perPart(m, MASONRY_MIN) else clusterRule(m) end
			end
		end
	end
end
local backdrop = map:FindFirstChild("Backdrop")
if backdrop then
	for _, group in ipairs(backdrop:GetChildren()) do
		if group:IsA("BasePart") then partRule(group)
		else for _, ch in ipairs(group:GetChildren()) do
			if ch:IsA("BasePart") then movePart(ch, remap(ch.Position.Z) - ch.Position.Z) else rigidModel(ch) end
		end end
	end
end
local layout = map:FindFirstChild("Layout")
-- ZoneEnd — конец КАРТЫ, не последней растянутой локации: он тоже едет
-- ремапом (при джунглях ×1.5 сюда по ошибке легло 1821.9 — поправлено рукой).
if layout and not DRY then
	local was = tonumber(layout:GetAttribute("ZoneEnd"))
	if was then layout:SetAttribute("ZoneEnd", remap(was)) end
end
if not DRY then pcall(function() CHS:SetWaypoint("after zone stretch") end) end
local bounds = {}
for i = 1, N + 1 do bounds[i] = string.format("%.1f", NEW[i]) end
return string.format("DRY=%s bounds %s delta %.1f | moved %d stretched %d models %d rigid %d long %d skipped %d",
	tostring(DRY), table.concat(bounds, " "), DELTA, stats.moved, stats.stretched, stats.models, stats.clustersRigid, stats.clustersLong, stats.skipped)