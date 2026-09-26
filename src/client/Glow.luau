--!nonstrict
-- ЖИВОЕ СВЕЧЕНИЕ РАСТЕНИЙ (22 сентября 2026; владелец прислал видео чужой
-- игры с питомцами: «посмотри, какие анимки и эффекты свечения у животных —
-- надо такое же для наших растений»).
--
-- Что там на кадрах, покадрово: ледяной дракон идёт, а кристаллы у него
-- на спине ДЫШАТ — то разгораются до белого ореола с бликом, то гаснут
-- почти в цвет тела; у многоголовой гидры так же пульсирует красное ядро
-- в груди и жёлтые глаза; изредка по светящейся части пробегает КОРОТКАЯ
-- ВСПЫШКА ярче обычного. Само тело при этом никогда не стоит на месте.
--
-- Движение у нас уже есть — `Sway.luau` (крен вокруг точки посадки плюс
-- «дыхание» вверх-вниз одним PivotTo). Этот модуль про вторую половину:
-- СВЕТ. Он ничего не строит и не двигает, только пишет свойства:
--   • неоновые детали растения пульсируют цветом — база → к белому
--     и обратно, ВОЛНОЙ по телу (фаза сдвигается от детали к детали,
--     иначе куст мигает целиком, как лампочка);
--   • у трёх ближайших растений на самой крупной неоновой детали живёт
--     `PointLight`, и он дышит в такт — это он даёт ореол, ради которого
--     всё затевалось (в видео светится не материал, а именно ореол);
--   • оттуда же поднимаются редкие искры в цвет свечения;
--   • раз в 5–11 секунд — вспышка: лампа на треть секунды ярче и залп искр.
-- У растения без неона (яблоня, пшеница) свечения НЕТ — как и у зверей
-- в видео, которые не светятся: вместо него редкие тёплые мотыльки
-- у кроны, чтобы и оно не читалось мёртвым.
--
-- ТО ЖЕ ДЫХАНИЕ — ДЕКОРУ КАРТЫ И МАЯКАМ НОР (22 сентября 2026, владелец:
-- «больше вфкс эффектам и анимке»). Второй набор — неоновые куски стен
-- и убранства локаций: лавовые жилы вулкана, друзы пещеры, пластинки
-- грибов, панели космоса, лучи неба. Они пульсируют так же волной,
-- но БЕЗ ламп: их там были бы сотни. Третий — МАЯКИ НОР: лента столба
-- и искры над жерлом дышат шириной и частотой, отчего коридор виден
-- живым ещё до того, как подбежишь.
--
-- Цена. Всё, что делает такт, — запись свойств: 22 детали на растение
-- у шести растений двенадцать раз в секунду это ~1.6 тысячи записей
-- в секунду, против одного `PivotTo` на 600 деталей у Sway (0.5–1.7 мс).
-- Поэтому отдельный модуль со своим, куда более щедрым потолком: обход
-- деталей делается ОДИН раз при входе растения в набор, дальше живёт
-- готовый список. Лампы — только три ближайших (бюджет игры ~30 на всё,
-- и часть уже забрали мутации с редкостями), в lite ламп нет вовсе.
--
-- Сервер про это не знает: свечение видит только свой клиент, как и крен.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local ClientOptions = require(script.Parent.Options)

local Glow = {}

local RANGE = 260            -- пульс растений: видно и с другого конца базы
local MAX_ACTIVE = 12
local MAX_LITE = 4
local LIGHTS = 4             -- скольким ближайшим достаётся лампа
local TICK = 1 / 12
local PICK_EVERY = 1.0
local CAP_PARTS = 32         -- сколько неоновых деталей пульсирует на растении
local MIN_HEIGHT = 5.5       -- ниже — семечко в земле, ему светиться нечем
local WAVE = 0.42            -- сдвиг фазы от детали к детали: волна по телу
local LIFT = 0.42            -- в верхней точке неон уводится к белому
local DIM = 0.30             -- в нижней — гаснет к тёмному: на белом неоне
                             -- один только подъём к белому не читался вовсе
local FLASH_GAP = { 5, 11 }
local FLASH_LEN = 0.34
local DECOR_RANGE = 700      -- декор карты: неон стен дышит за две локации,
-- после расширения коридора стена
                             -- в 90–180 студах от дорожки, и 150 её не доставали
local DECOR_MAX = 26         -- моделей декора разом (в lite — треть)
local DECOR_PARTS = 12       -- неоновых деталей на модель декора
local BEACON_RANGE = 900     -- маяки нор видно с другого конца локации
local BEACON_MAX = 22

local TEX_SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_MOTE = "rbxasset://textures/particles/explosion01_implosion_main.dds"
local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(16, 16, 22)

local entries: { [Model]: any } = {}
local active: { any } = {}
local decorEntries: { [Instance]: any } = {}
local decorActive: { any } = {}
local beacons: { any } = {}
local lastDecor = 0
local lastPick = 0
local running = false
local conn: RBXScriptConnection? = nil

local function lite(): boolean
	return ClientOptions.get("lite") == true
end

local function vol(p: BasePart): number
	return p.Size.X * p.Size.Y * p.Size.Z
end

----------------------------------------------------------------
-- Один обход деталей на растение: неон, макушка, высота
----------------------------------------------------------------
local function build(model: Model): any?
	local neon: { BasePart } = {}
	local top, low = -math.huge, math.huge
	local n = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
			local half = (math.abs(d.CFrame.UpVector.Y) * d.Size.Y
				+ math.abs(d.CFrame.RightVector.Y) * d.Size.X
				+ math.abs(d.CFrame.LookVector.Y) * d.Size.Z) / 2
			top = math.max(top, d.Position.Y + half)
			low = math.min(low, d.Position.Y - half)
			if d.Material == Enum.Material.Neon and d.Transparency < 0.86 then
				table.insert(neon, d)
			end
		end
	end
	if n == 0 then
		return nil
	end
	table.sort(neon, function(a, b)
		return vol(a) > vol(b)
	end)
	while #neon > CAP_PARTS do
		table.remove(neon)
	end
	local base = {}
	for i, p in ipairs(neon) do
		base[i] = p.Color
	end
	local pos = model:GetPivot().Position
	local host = neon[1]
	local e = {
		model = model,
		parts = neon,
		base = base,
		host = host,
		visible = top - low,
		pos = pos,
		crown = Vector3.new(pos.X, top - (top - low) * 0.22, pos.Z),
		phase = ((pos.X * 0.317 + pos.Z * 0.581) % 1) * math.pi * 2,
		w = math.pi * 2 / (1.7 + ((pos.X * 0.113 + pos.Z * 0.709) % 1) * 1.6),
		flashAt = os.clock() + FLASH_GAP[1] + math.random() * (FLASH_GAP[2] - FLASH_GAP[1]),
		flashUntil = 0,
		light = nil,
		spark = nil,
		mote = nil,
		on = false,
		last = 0,
	}
	entries[model] = e
	return e
end

----------------------------------------------------------------
-- Инструменты свечения живут на самом растении и переживают паузы
----------------------------------------------------------------
local function ensureLight(e): PointLight?
	if e.light and e.light.Parent then
		return e.light
	end
	local host = e.host
	if not host or not host.Parent then
		return nil
	end
	local l = Instance.new("PointLight")
	l.Name = "LifeGlowLight"
	l.Shadows = false
	l.Color = e.base[1] or WHITE
	l.Range = 10
	l.Brightness = 0
	l.Parent = host
	e.light = l
	return l
end

local function ensureSparks(e): ParticleEmitter?
	if e.spark and e.spark.Parent then
		return e.spark
	end
	local host = e.host
	if not host or not host.Parent then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = "LifeGlowAt"
	a.Parent = host
	local s = math.clamp(e.visible / 24, 0.6, 2.4)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "LifeGlowSparks"
	pe.Texture = TEX_SPARK
	pe.Color = ColorSequence.new(e.base[1] or WHITE)
	pe.Size = NumberSequence.new(1.3 * s, 0.1)
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Lifetime = NumberRange.new(0.9, 1.6)
	pe.Rate = 5
	pe.Speed = NumberRange.new(1.2, 2.6)
	pe.SpreadAngle = Vector2.new(70, 70)
	pe.Acceleration = Vector3.new(0, 2.5, 0)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Brightness = 2
	pe.Rotation = NumberRange.new(-180, 180)
	pe.RotSpeed = NumberRange.new(-60, 60)
	pe.Parent = a
	e.spark = pe
	return pe
end

-- Растение без неона: тёплые мотыльки у кроны, чтобы не читалось мёртвым
local function ensureMotes(e): ParticleEmitter?
	if e.mote and e.mote.Parent then
		return e.mote
	end
	local model = e.model
	local part = model:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = "LifeGlowAt"
	a.WorldPosition = e.crown
	a.Parent = part
	local s = math.clamp(e.visible / 24, 0.6, 2.2)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "LifeGlowMotes"
	pe.Texture = TEX_MOTE
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 244, 196))
	pe.Size = NumberSequence.new(0.5 * s, 0.1)
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Lifetime = NumberRange.new(2.2, 3.6)
	pe.Rate = 2.5
	pe.Speed = NumberRange.new(0.4, 1.2)
	pe.SpreadAngle = Vector2.new(80, 80)
	pe.Acceleration = Vector3.new(0, 0.8, 0)
	pe.LightEmission = 0.8
	pe.LightInfluence = 0
	pe.Parent = a
	e.mote = pe
	return pe
end

local function release(e)
	if not e.on then
		return
	end
	e.on = false
	for i, p in ipairs(e.parts) do
		if p.Parent then
			p.Color = e.base[i]
		end
	end
	if e.light then
		e.light.Enabled = false
	end
	if e.spark then
		e.spark.Enabled = false
	end
	if e.mote then
		e.mote.Enabled = false
	end
end

local function engage(e, withLight: boolean)
	e.on = true
	if #e.parts > 0 then
		local pe = ensureSparks(e)
		if pe then
			pe.Enabled = true
			pe.Rate = lite() and 2.5 or 5
		end
		local l = withLight and not lite() and ensureLight(e) or nil
		if l then
			l.Enabled = true
		elseif e.light then
			e.light.Enabled = false
		end
	else
		local pe = ensureMotes(e)
		if pe then
			pe.Enabled = not lite()
		end
	end
end

----------------------------------------------------------------
-- Кого зажигать: ближайшие растения в RANGE, не семечки
----------------------------------------------------------------
local function plots(): { Instance }
	local map = workspace:FindFirstChild("Map")
	local folder = map and map:FindFirstChild("Plots")
	if not folder then
		return {}
	end
	local out = {}
	for _, p in ipairs(folder:GetChildren()) do
		local g = p:FindFirstChild("Growing")
		if g then
			table.insert(out, g)
		end
	end
	return out
end

local function pick()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local eye = cam.CFrame.Position
	local near = {}
	for _, g in ipairs(plots()) do
		for _, m in ipairs(g:GetChildren()) do
			if m:IsA("Model") and m.Name:sub(1, 6) == "Grown_" then
				local d = (m:GetPivot().Position - eye).Magnitude
				if d <= RANGE then
					local e = entries[m]
					if e == nil then
						e = build(m)
					end
					if e and e.visible >= MIN_HEIGHT then
						e.dist = d
						table.insert(near, e)
					end
				end
			end
		end
	end
	table.sort(near, function(a, b)
		return a.dist < b.dist
	end)

	local limit = lite() and MAX_LITE or MAX_ACTIVE
	local keep = {}
	for i = 1, math.min(#near, limit) do
		keep[near[i]] = true
	end
	for _, e in ipairs(active) do
		if not keep[e] then
			release(e)
		end
	end
	active = {}
	local lamps = LIGHTS
	for i = 1, math.min(#near, limit) do
		local e = near[i]
		table.insert(active, e)
		-- лампа достаётся только светящемуся растению: раньше её «съедали»
		-- яблоня с пшеницей, стоявшие ближе, и кристалл оставался без ореола
		local want = #e.parts > 0 and lamps > 0
		if want then
			lamps -= 1
		end
		engage(e, want)
	end
	-- растения, которых больше нет в мире, из памяти вон
	for m, e in pairs(entries) do
		if not m.Parent then
			entries[m] = nil
			e.on = false
		end
	end
end

----------------------------------------------------------------
-- ДЕКОР КАРТЫ: неон стен и убранства дышит той же волной, но без ламп
----------------------------------------------------------------
local function decorBuild(m: Instance): any?
	local neon = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Transparency < 0.86 then
			table.insert(neon, d)
		end
	end
	if #neon == 0 then
		return nil
	end
	table.sort(neon, function(a, b)
		return vol(a) > vol(b)
	end)
	while #neon > DECOR_PARTS do
		table.remove(neon)
	end
	local base = {}
	for i, p in ipairs(neon) do
		base[i] = p.Color
	end
	local pos = neon[1].Position
	local e = {
		model = m,
		parts = neon,
		base = base,
		pos = pos,
		phase = ((pos.X * 0.211 + pos.Z * 0.377) % 1) * math.pi * 2,
		w = math.pi * 2 / (1.9 + ((pos.X * 0.131 + pos.Z * 0.613) % 1) * 2.2),
		on = false,
		last = 0,
	}
	decorEntries[m] = e
	return e
end

local function decorRelease(e)
	if not e.on then
		return
	end
	e.on = false
	for i, p in ipairs(e.parts) do
		if p.Parent then
			p.Color = e.base[i]
		end
	end
end

-- Где искать: куски стен (`wallworks`) и убранство локаций (`cartoon`).
-- Обход делается по МОДЕЛЯМ-кускам, а не по всем деталям локации:
-- у неба их пять тысяч, и перебирать их каждую секунду нельзя.
local function decorPick()
	local cam = workspace.CurrentCamera
	local map = workspace:FindFirstChild("Map")
	local scenery = map and map:FindFirstChild("Scenery")
	if not cam or not scenery then
		return
	end
	local eye = cam.CFrame.Position
	local near = {}
	for _, zone in ipairs(Config.zones) do
		-- локации дальше радиуса по Z не обходятся вовсе: иначе каждую
		-- секунду перебирались бы куски всех десяти
		local f = nil
		if eye.Z >= zone.z0 - DECOR_RANGE and eye.Z <= zone.z1 + DECOR_RANGE then
			f = scenery:FindFirstChild(zone.id .. "_" .. zone.theme)
		end
		if f then
			for _, root in ipairs({ f:FindFirstChild("wallworks"), f:FindFirstChild("cartoon") }) do
				if root then
					for _, group in ipairs(root:GetChildren()) do
						if group:IsA("Model") then
							for _, piece in ipairs(group:GetChildren()) do
								if piece:IsA("Model") then
									local d = (piece:GetPivot().Position - eye).Magnitude
									if d <= DECOR_RANGE then
										local e = decorEntries[piece]
										if e == nil then
											e = decorBuild(piece)
											if e == nil then
												decorEntries[piece] = false
											end
										end
										if e then
											e.dist = d
											table.insert(near, e)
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
	table.sort(near, function(a, b)
		return a.dist < b.dist
	end)
	local limit = lite() and math.floor(DECOR_MAX / 3) or DECOR_MAX
	local keep = {}
	for i = 1, math.min(#near, limit) do
		keep[near[i]] = true
	end
	for _, e in ipairs(decorActive) do
		if not keep[e] then
			decorRelease(e)
		end
	end
	decorActive = {}
	for i = 1, math.min(#near, limit) do
		local e = near[i]
		e.on = true
		table.insert(decorActive, e)
	end
	-- модели, которых больше нет (пересборка локации), из памяти вон
	for m in pairs(decorEntries) do
		if typeof(m) == "Instance" and not m.Parent then
			decorEntries[m] = nil
		end
	end
end

----------------------------------------------------------------
-- МАЯКИ НОР: лента столба и искры дышат
----------------------------------------------------------------
local function beaconPick()
	local cam = workspace.CurrentCamera
	local map = workspace:FindFirstChild("Map")
	local spots = map and map:FindFirstChild("DigSpots")
	if not cam or not spots then
		return
	end
	local eye = cam.CFrame.Position
	local near = {}
	for _, zone in ipairs(spots:GetChildren()) do
		for _, burrow in ipairs(zone:GetChildren()) do
			if burrow:IsA("Model") then
				local ok, pivot = pcall(function()
					return burrow:GetPivot().Position
				end)
				if ok then
					local d = (pivot - eye).Magnitude
					if d <= BEACON_RANGE then
						table.insert(near, { m = burrow, d = d })
					end
				end
			end
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	-- у выбывших вернуть ширину как была
	for _, b in ipairs(beacons) do
		for _, r in ipairs(b.beams) do
			if r.beam.Parent then
				r.beam.Width0, r.beam.Width1 = r.w0, r.w1
			end
		end
	end
	beacons = {}
	for i = 1, math.min(#near, BEACON_MAX) do
		local m = near[i].m
		local list = {}
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("Beam") and d.Name ~= "Glint" and d.Name ~= "GlintChev" then
				table.insert(list, { beam = d, w0 = d.Width0, w1 = d.Width1 })
			end
		end
		if #list > 0 then
			local p = near[i].m:GetPivot().Position
			table.insert(beacons, {
				beams = list,
				phase = ((p.X * 0.173 + p.Z * 0.419) % 1) * math.pi * 2,
				w = math.pi * 2 / (1.4 + ((p.Z * 0.317) % 1) * 1.4),
			})
		end
	end
end

local function step()
	local now = os.clock()
	if now - lastPick >= PICK_EVERY then
		lastPick = now
		pick()
	end
	for _, e in ipairs(active) do
		if e.model.Parent and now - e.last >= TICK then
			e.last = now
			local k = 0.5 + 0.5 * math.sin(now * e.w + e.phase)
			-- вспышка: короткий всплеск поверх пульса, как в видео
			local flash = 0
			if now >= e.flashAt then
				if now < e.flashAt + FLASH_LEN then
					flash = math.sin(math.pi * (now - e.flashAt) / FLASH_LEN)
					if e.spark and not e.burst then
						e.burst = true
						e.spark:Emit(6)
					end
				else
					e.burst = false
					e.flashAt = now + FLASH_GAP[1] + math.random() * (FLASH_GAP[2] - FLASH_GAP[1])
				end
			end
			for i, p in ipairs(e.parts) do
				if p.Parent then
					-- волна по телу: у каждой детали своя фаза, иначе куст
					-- мигает целиком, как лампочка
					local kk = math.sin(now * e.w + e.phase + i * WAVE)
					if kk >= 0 then
						p.Color = e.base[i]:Lerp(WHITE, math.min(LIFT * kk + 0.38 * flash, 0.94))
					else
						p.Color = e.base[i]:Lerp(DARK, DIM * -kk * (1 - flash))
					end
				end
			end
			local l = e.light
			if l and l.Parent and l.Enabled then
				local s = math.clamp(e.visible / 24, 0.7, 2.2)
				l.Range = (9 + 7 * k + 6 * flash) * s
				l.Brightness = 0.45 + 1.15 * k + 1.6 * flash
			end
		end
	end

	-- декор карты
	if now - lastDecor >= PICK_EVERY * 1.5 then
		lastDecor = now
		decorPick()
		beaconPick()
	end
	for _, e in ipairs(decorActive) do
		if e.model.Parent and now - e.last >= TICK then
			e.last = now
			for i, p in ipairs(e.parts) do
				if p.Parent then
					local kk = math.sin(now * e.w + e.phase + i * WAVE)
					if kk >= 0 then
						p.Color = e.base[i]:Lerp(WHITE, math.min(LIFT * 0.8 * kk, 0.9))
					else
						p.Color = e.base[i]:Lerp(DARK, DIM * 0.8 * -kk)
					end
				end
			end
		end
	end

	-- маяки нор: столб дышит шириной, как язык пламени
	for _, b in ipairs(beacons) do
		local k = 0.78 + 0.34 * math.sin(now * b.w + b.phase)
		for _, r in ipairs(b.beams) do
			if r.beam.Parent then
				r.beam.Width0 = r.w0 * k
				r.beam.Width1 = r.w1 * (2 - k) * 0.6 + r.w1 * 0.4
			end
		end
	end
end

function Glow.start()
	if running then
		return
	end
	running = true
	conn = RunService.Heartbeat:Connect(function()
		local ok, err = pcall(step)
		if not ok then
			warn("[Glow] " .. tostring(err))
			workspace:SetAttribute("GlowError", tostring(err))
		end
	end)
	-- новый персонаж — новая камера, но набор пересматривается сам раз в секунду
	local plr = Players.LocalPlayer
	if plr then
		plr.CharacterAdded:Connect(function()
			lastPick = 0
		end)
	end
end

function Glow.stop()
	if conn then
		conn:Disconnect()
		conn = nil
	end
	running = false
	for _, e in ipairs(active) do
		release(e)
	end
	active = {}
	for _, e in ipairs(decorActive) do
		decorRelease(e)
	end
	decorActive = {}
end

-- Для проверки: что сейчас светится
function Glow.stat(): string
	local n, withLight = 0, 0
	for _, e in ipairs(active) do
		n += 1
		if e.light and e.light.Enabled then
			withLight += 1
		end
	end
	local cached = 0
	for _ in pairs(entries) do
		cached += 1
	end
	return string.format("растений %d (%d с лампой), декора %d, маяков %d, в памяти %d",
		n, withLight, #decorActive, #beacons, cached)
end

return Glow
