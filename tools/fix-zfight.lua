--!nonstrict
-- МЕРЦАНИЕ ПО ВСЕЙ КАРТЕ (26 сентября 2026; владелец: «если двигать камеру
-- влево-вправо, некоторые фигуры застряли друг в друге — подлагивает
-- и мерцает»). Мерцает не пересечение, а ДВЕ ГРАНИ В ОДНОЙ ПЛОСКОСТИ,
-- смотрящие в одну сторону и перекрывающиеся по площади: буфер глубины
-- не знает, какая ближе, и кадр от кадра выбирает то одну, то другую.
-- `deconflict` в туле стен ловит это только внутри одной модели и только
-- у одинаково повёрнутых деталей; здесь проход по всей карте:
--   * у каждой коробки (Part Block без меша, WedgePart — кроме ската)
--     шесть граней — центр, нормаль, две оси в плоскости, полуразмеры;
--   * пары граней ищутся по сетке 24 студа: нормали совпадают (> 0.999),
--     плоскости ближе FLUSH, прямоугольники перекрываются (SAT по четырём
--     осям) больше чем на 0.15 по каждой;
--   * МЕНЬШАЯ деталь выдвигается по нормали на 0.06…0.14 (разный шаг —
--     иначе она встаёт вровень с третьей), тела стен и земли не двигаются.
-- Запуск: копия одним файлом в src/shared/ZFightTool.luau, из песочницы
-- загрузчик по Source; T.scan(root) — только отчёт, T.fix(root) — развод.
-- Прогонять ПОСЛЕ пересборки любым тулом карты (тулы строят заново).

local V3 = Vector3.new
local FLUSH = 0.04
local CELL = 24

local T = {}

local function boxy(p)
	if p:IsA("WedgePart") then
		return true
	end
	if p.ClassName ~= "Part" or p.Shape ~= Enum.PartType.Block then
		return false
	end
	return p:FindFirstChildOfClass("SpecialMesh") == nil
end

local function faces(p)
	local cf, s = p.CFrame, p.Size
	local R, U, L = cf.RightVector, cf.UpVector, cf.LookVector
	local out = {}
	local axes = {
		{ R, s.X / 2, U, s.Y / 2, L, s.Z / 2 },
		{ U, s.Y / 2, R, s.X / 2, L, s.Z / 2 },
		{ L, s.Z / 2, R, s.X / 2, U, s.Y / 2 },
	}
	local wedge = p:IsA("WedgePart")
	for i, a in ipairs(axes) do
		for _, sg in ipairs({ 1, -1 }) do
			-- у клина нет грани +Y (скат) и грани −Z (остриё)
			local skip = wedge and ((i == 2 and sg == 1) or (i == 3 and sg == -1))
			if not skip then
				local n = a[1] * sg
				table.insert(out, { c = cf.Position + n * a[2], n = n, u = a[3], hu = a[4], v = a[5], hv = a[6], part = p })
			end
		end
	end
	return out
end

local function proj(f, ax)
	local c = f.c:Dot(ax)
	local r = math.abs(f.u:Dot(ax)) * f.hu + math.abs(f.v:Dot(ax)) * f.hv
	return c - r, c + r
end

local function overlap(a, b)
	for _, ax in ipairs({ a.u, a.v, b.u, b.v }) do
		local a0, a1 = proj(a, ax)
		local b0, b1 = proj(b, ax)
		if math.min(a1, b1) - math.max(a0, b0) < 0.15 then
			return false
		end
	end
	return true
end

local function fixed(p)
	-- тела стен, земля, изнанка и вода не двигаются: двигается накладка
	local m = workspace:FindFirstChild("Map")
	if not m then
		return false
	end
	for _, n in ipairs({ "Walls", "Ground", "Underside", "Bounds" }) do
		local f = m:FindFirstChild(n)
		if f and p:IsDescendantOf(f) then
			return true
		end
	end
	return false
end

local function run(root, doFix)
	local grid = {}
	local all = {}
	local ids, nid = {}, 0
	for _, p in ipairs(root:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.98 and boxy(p) then
			nid += 1
			ids[p] = nid
			for _, f in ipairs(faces(p)) do
				table.insert(all, f)
				local k = math.floor(f.c.X / CELL) .. ":" .. math.floor(f.c.Y / CELL) .. ":" .. math.floor(f.c.Z / CELL)
				local b = grid[k]
				if not b then
					b = {}
					grid[k] = b
				end
				table.insert(b, f)
			end
		end
	end
	local pairsFound, moved, seen = 0, 0, {}
	local report = {}
	for _, a in ipairs(all) do
		local cx, cy, cz = math.floor(a.c.X / CELL), math.floor(a.c.Y / CELL), math.floor(a.c.Z / CELL)
		for dx = -1, 1 do
			for dy = -1, 1 do
				for dz = -1, 1 do
					local b = grid[(cx + dx) .. ":" .. (cy + dy) .. ":" .. (cz + dz)]
					if b then
						for _, f in ipairs(b) do
							if f.part ~= a.part and a.n:Dot(f.n) > 0.999 and math.abs((f.c - a.c):Dot(a.n)) < FLUSH and overlap(a, f) then
								local A, B = a.part, f.part
								local ia, ib = ids[A], ids[B]
								local key = ia < ib and (ia * 1e6 + ib) or (ib * 1e6 + ia)
								if not seen[key] then
									seen[key] = true
									pairsFound += 1
									if #report < 25 then
										table.insert(report, string.format("%s | %s @ %.0f,%.0f,%.0f", A:GetFullName():sub(-60), B:GetFullName():sub(-60), a.c.X, a.c.Y, a.c.Z))
									end
									if doFix then
										local va = A.Size.X * A.Size.Y * A.Size.Z
										local vb = B.Size.X * B.Size.Y * B.Size.Z
										local mover, dir = B, f.n
										if fixed(B) or (va < vb and not fixed(A)) then
											mover, dir = A, a.n
										end
										if not fixed(mover) then
											local push = 0.06 + (pairsFound % 5) * 0.02
											mover.CFrame = mover.CFrame + dir * push
											moved += 1
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
	return pairsFound, moved, report
end

function T.scan(root)
	local n, _, rep = run(root or workspace.Map, false)
	return n .. " пар\n" .. table.concat(rep, "\n")
end

function T.fix(root, rounds)
	local total = 0
	local left
	for _ = 1, rounds or 3 do
		local n, m = run(root or workspace.Map, true)
		total += m
		left = n
		if n == 0 then
			break
		end
	end
	local n = run(root or workspace.Map, false)
	return string.format("сдвинуто %d, осталось пар %d (до последнего круга %d)", total, n, left or 0)
end

return T
