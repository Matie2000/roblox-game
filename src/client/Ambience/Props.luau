--!nonstrict
-- ЖИВЫЕ ПРЕДМЕТЫ ВОКРУГ ИГРОКА (22 сентября 2026; владелец: «эффекты
-- почти не видно — надо заметнее и тематичнее; может, в пустыне катышки
-- будут прокатываться»).
--
-- Частицы вокруг камеры — это пыль на стекле: их видно краем глаза,
-- но они не читаются как ЖИЗНЬ. Жизнь — это предмет, который летит,
-- катится или прыгает мимо тебя: перекати-поле в пустыне, светляки
-- в джунглях, вихрь лепестков в сакуре, рыбка над водой, лавовая
-- бомба поперёк коридора. Такой предмет — три-восемь деталей, он
-- виден с полусотни студов и сам себя объясняет.
--
-- Всё живёт У СЕБЯ НА КЛИЕНТЕ, в папке `workspace.AmbienceProps`:
-- сервер про это не знает и ничего не реплицирует. Детали
-- `CanCollide/CanQuery/CanTouch = false` — ни луч нор, ни персонаж
-- их не видят, в раскладку и в проверки земли они не попадают.
--
-- Цена: не больше LIMIT предметов разом (в lite — вдвое меньше),
-- каждый обновляется одним `PivotTo` в кадр (деталей мало, это копейки),
-- ламп не больше двух на весь набор. Ушёл дальше FAR — предмет гибнет
-- и родится новый впереди по ходу.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local ClientOptions = require(script.Parent.Parent.Options)

local Props = {}

local V3 = Vector3.new
local C = Color3.fromRGB
local NEON = Enum.Material.Neon

local LIMIT = 7
local LIMIT_LITE = 3
local NEAR, FAR = 44, 150
local SPAWN_EVERY = 1.4

local folder: Folder? = nil
local live: { any } = {}
local nextSpawn = 0
local currentTheme: string? = nil

local function bin(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "AmbienceProps"
	f.Parent = workspace
	folder = f
	return f
end

local function part(parent, name, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape == "ball" then
		p.Shape = Enum.PartType.Ball
	elseif shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local function blob(parent, name, size, cf, color, mat)
	local p = part(parent, name, size, cf, color, mat)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function emitter(parent, tex, color, size, rate, speed, life, opts)
	local a = Instance.new("Attachment")
	a.Parent = parent
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = tex
	pe.Color = ColorSequence.new(color)
	pe.Size = NumberSequence.new(size, size * 0.3)
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1),
	})
	pe.Rate = rate
	pe.Speed = NumberRange.new(speed)
	pe.Lifetime = NumberRange.new(life * 0.7, life)
	pe.SpreadAngle = Vector2.new(60, 60)
	pe.LightEmission = (opts and opts.glow) or 0.8
	pe.LightInfluence = 0
	pe.Acceleration = (opts and opts.accel) or V3(0, 1, 0)
	pe.Parent = a
	return pe
end

local TEX = {
	star = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	ember = "rbxasset://textures/particles/explosion01_core_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	puff = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	leaf = "rbxassetid://6602421253",
	streak = "rbxassetid://2316283203",
	twinkle = "rbxassetid://10598374841",
}

----------------------------------------------------------------
-- Виды предметов: build отдаёт модель, update двигает её
----------------------------------------------------------------
local KINDS = {}

-- ПЕРЕКАТИ-ПОЛЕ: ком сухих веток, катится по ветру и подпрыгивает
KINDS.tumbleweed = {
	air = false,
	build = function(rng)
		local m = Instance.new("Model")
		local d = rng:NextNumber(8, 12)
		local col = C(196, 164, 104)
		blob(m, "Ball", V3(d, d * 0.9, d), CFrame.new(), C(176, 146, 92))
		for i = 1, 7 do
			local a = i * 0.9 + rng:NextNumber(0, 0.5)
			local t = rng:NextNumber(-1, 1)
			part(m, "Twig", V3(0.3, 0.3, d * rng:NextNumber(0.7, 1.05)),
				CFrame.Angles(t, a, a * 0.6), col)
		end
		m.PrimaryPart = m:FindFirstChild("Ball")
		return m, { d = d, spin = rng:NextNumber(4, 7), drift = rng:NextNumber(-6, 6) }
	end,
	update = function(p, t, dt)
		local s = p.state
		p.pos += V3(p.dir.X * p.speed * dt, 0, p.dir.Z * p.speed * dt)
		local hop = math.abs(math.sin(t * s.spin * 0.5)) * s.d * 0.22
		local y = p.ground + s.d / 2 + hop
		p.model:PivotTo(CFrame.new(p.pos.X, y, p.pos.Z)
			* CFrame.Angles(t * s.spin, s.drift * 0.1, 0))
	end,
}

-- ПЫЛЬНЫЙ ВИХРЬ: столб крутящихся клубов, идёт поперёк дороги
KINDS.dustDevil = {
	air = false,
	build = function(rng)
		local m = Instance.new("Model")
		local parts = {}
		for i = 1, 6 do
			local k = (i - 1) / 5
			local d = 8 + k * 14
			local b = blob(m, "Puff", V3(d, d * 0.7, d), CFrame.new(0, 4 + k * 22, 0), C(230, 206, 158))
			b.Transparency = 0.45 + k * 0.25
			table.insert(parts, { b, k, rng:NextNumber(0, 6) })
		end
		m.PrimaryPart = parts[1][1]
		emitter(parts[1][1], TEX.smoke, C(232, 210, 164), 5, 9, 4, 1.6, { glow = 0.1 })
		return m, { parts = parts }
	end,
	update = function(p, t, dt)
		p.pos += V3(p.dir.X * p.speed * dt, 0, p.dir.Z * p.speed * dt)
		for _, e in ipairs(p.state.parts) do
			local b, k, ph = e[1], e[2], e[3]
			local r = 2 + k * 6
			local a = t * (3 - k) + ph
			b.CFrame = CFrame.new(p.pos.X + math.cos(a) * r, p.ground + 4 + k * 22, p.pos.Z + math.sin(a) * r)
				* CFrame.Angles(0, a, 0)
		end
	end,
}

-- БАБОЧКА: два крыла, машет и летит по синусоиде
KINDS.butterfly = {
	air = true,
	build = function(rng)
		local m = Instance.new("Model")
		local col = ({ C(255, 150, 200), C(255, 214, 90), C(150, 200, 255), C(255, 120, 90) })[rng:NextInteger(1, 4)]
		local body = part(m, "Body", V3(0.55, 0.55, 2.6), CFrame.new(), C(60, 50, 44))
		for s = -1, 1, 2 do
			part(m, "Wing", V3(3.0, 0.2, 2.2), CFrame.new(s * 1.7, 0, 0), col)
		end
		m.PrimaryPart = body
		return m, { flap = rng:NextNumber(14, 20), rise = rng:NextNumber(0.6, 1.6) }
	end,
	update = function(p, t, dt)
		local s = p.state
		p.pos += V3(p.dir.X * p.speed * dt, math.sin(t * s.rise) * 2 * dt, p.dir.Z * p.speed * dt)
		local base = CFrame.new(p.pos) * CFrame.Angles(0, math.atan2(p.dir.X, p.dir.Z), 0)
		p.model:PivotTo(base)
		local flap = math.sin(t * s.flap) * 1.1
		local i = 0
		for _, d in ipairs(p.model:GetChildren()) do
			if d.Name == "Wing" then
				i += 1
				local side = (i == 1) and 1 or -1
				d.CFrame = base * CFrame.new(side * 1.7, 0, 0) * CFrame.Angles(0, 0, -side * flap)
			end
		end
	end,
}

-- СВЕТЛЯКИ: рой неоновых точек вокруг общей точки, один фонарик
KINDS.fireflies = {
	air = true,
	build = function(rng)
		local m = Instance.new("Model")
		local core = part(m, "Core", V3(0.2, 0.2, 0.2), CFrame.new(), C(220, 255, 140), NEON)
		core.Transparency = 1
		local dots = {}
		for _ = 1, 7 do
			local b = blob(m, "Fly", V3(1.1, 1.1, 1.1), CFrame.new(), C(214, 255, 130), NEON)
			table.insert(dots, { b, rng:NextNumber(0, 6.3), rng:NextNumber(5, 11), rng:NextNumber(1, 3) })
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = C(190, 255, 120), 26, 2.2
		l.Parent = core
		m.PrimaryPart = core
		return m, { dots = dots }
	end,
	update = function(p, t, dt)
		p.pos += V3(p.dir.X * p.speed * dt, math.sin(t * 0.7) * 1.2 * dt, p.dir.Z * p.speed * dt)
		p.model.PrimaryPart.CFrame = CFrame.new(p.pos)
		for _, e in ipairs(p.state.dots) do
			local b, ph, r, w = e[1], e[2], e[3], e[4]
			b.CFrame = CFrame.new(p.pos + V3(math.cos(t * w + ph) * r, math.sin(t * w * 0.8 + ph) * r * 0.5,
				math.sin(t * w * 1.1 + ph) * r))
			b.Transparency = 0.1 + 0.5 * (0.5 + 0.5 * math.sin(t * 3 + ph))
		end
	end,
}

-- ВИХРЬ ЛЕПЕСТКОВ: лепестки крутятся вокруг общей оси и медленно летят
KINDS.petalSpiral = {
	air = true,
	build = function(rng)
		local m = Instance.new("Model")
		local core = part(m, "Core", V3(0.2, 0.2, 0.2), CFrame.new(), C(255, 200, 220))
		core.Transparency = 1
		local petals = {}
		for i = 1, 18 do
			local b = blob(m, "Petal", V3(2.8, 0.2, 1.9), CFrame.new(),
				(i % 3 == 0) and C(255, 236, 246) or C(255, 178, 212))
			table.insert(petals, { b, rng:NextNumber(0, 6.3), rng:NextNumber(5, 14), rng:NextNumber(0, 14) })
		end
		m.PrimaryPart = core
		return m, { petals = petals }
	end,
	update = function(p, t, dt)
		p.pos += V3(p.dir.X * p.speed * dt, 0, p.dir.Z * p.speed * dt)
		p.model.PrimaryPart.CFrame = CFrame.new(p.pos)
		for _, e in ipairs(p.state.petals) do
			local b, ph, r, h = e[1], e[2], e[3], e[4]
			local a = t * 1.6 + ph
			local y = ((t * 3.4 + h) % 18)
			b.CFrame = CFrame.new(p.pos + V3(math.cos(a) * r, y - 2, math.sin(a) * r))
				* CFrame.Angles(a * 1.4, a, a * 0.7)
		end
	end,
}

-- РЫБКА: выпрыгивает из воды дугой и уходит обратно
KINDS.fish = {
	air = false,
	build = function(rng)
		local m = Instance.new("Model")
		local col = ({ C(255, 168, 80), C(120, 200, 255), C(255, 120, 140) })[rng:NextInteger(1, 3)]
		local body = blob(m, "Body", V3(2.4, 2.8, 6.4), CFrame.new(), col)
		blob(m, "Tail", V3(0.5, 3.2, 2.8), CFrame.new(0, 0, -4), col)
		blob(m, "Fin", V3(3.6, 0.35, 1.8), CFrame.new(0, 0.4, 0.4), col)
		m.PrimaryPart = body
		emitter(body, TEX.puff, C(220, 244, 255), 1.2, 0, 3, 0.6, { glow = 0.4 })
		return m, { t0 = 0, span = rng:NextNumber(1.6, 2.6), h = rng:NextNumber(7, 13) }
	end,
	update = function(p, t, dt)
		local s = p.state
		if s.t0 == 0 then
			s.t0 = t
		end
		local k = (t - s.t0) / s.span
		if k > 1 then
			p.dead = true
			return
		end
		p.pos += V3(p.dir.X * p.speed * dt, 0, p.dir.Z * p.speed * dt)
		local y = p.ground + 3 + math.sin(k * math.pi) * s.h
		local pitch = math.cos(k * math.pi) * 0.9
		p.model:PivotTo(CFrame.new(V3(p.pos.X, y, p.pos.Z))
			* CFrame.Angles(0, math.atan2(p.dir.X, p.dir.Z), 0) * CFrame.Angles(pitch, 0, 0))
	end,
}

-- СПОРОВЫЙ ФОНАРИК: светящийся шар-медуза, всплывает и покачивается
KINDS.sporeLamp = {
	air = true,
	build = function(rng)
		local m = Instance.new("Model")
		local d = rng:NextNumber(5, 8)
		local cap = blob(m, "Cap", V3(d, d * 0.8, d), CFrame.new(), C(206, 160, 255), NEON)
		cap.Transparency = 0.2
		for i = 1, 4 do
			local a = i * 1.57
			part(m, "Thread", V3(0.16, d * 1.3, 0.16), CFrame.new(math.cos(a) * d * 0.3, -d * 0.7, math.sin(a) * d * 0.3), C(230, 200, 255))
		end
		m.PrimaryPart = cap
		emitter(cap, TEX.star, C(214, 168, 255), 1.0, 5, 1.5, 1.6)
		return m, { bob = rng:NextNumber(0.6, 1.4), d = d }
	end,
	update = function(p, t, dt)
		p.pos += V3(p.dir.X * p.speed * dt, 0.6 * dt, p.dir.Z * p.speed * dt)
		p.model:PivotTo(CFrame.new(p.pos + V3(0, math.sin(t * p.state.bob) * 1.2, 0))
			* CFrame.Angles(0, t * 0.4, math.sin(t * 0.9) * 0.12))
	end,
}

-- ПАРЯЩИЙ ОСКОЛОК: кристалл медленно крутится в воздухе
KINDS.shard = {
	air = true,
	build = function(rng)
		local m = Instance.new("Model")
		local h = rng:NextNumber(6, 11)
		local core = part(m, "Shard", V3(h * 0.4, h, h * 0.4), CFrame.new(), C(168, 226, 255))
		core.Transparency = 0.12
		for k = 0, 2 do
			part(m, "Face", V3(h * 0.5, h * 0.8, h * 0.28), CFrame.Angles(0, k * 1.05, 0), C(200, 240, 255))
		end
		local glow = part(m, "Glow", V3(h * 0.22, h * 0.7, h * 0.22), CFrame.new(), C(190, 246, 255), NEON)
		glow.Transparency = 0.3
		m.PrimaryPart = core
		emitter(core, TEX.twinkle, C(200, 240, 255), 1.4, 3, 1, 1.2)
		return m, { spin = rng:NextNumber(0.4, 1.0), bob = rng:NextNumber(0.5, 1.1) }
	end,
	update = function(p, t, dt)
		p.pos += V3(p.dir.X * p.speed * dt, 0, p.dir.Z * p.speed * dt)
		p.model:PivotTo(CFrame.new(p.pos + V3(0, math.sin(t * p.state.bob) * 1.6, 0))
			* CFrame.Angles(0.2, t * p.state.spin, 0.3))
	end,
}

-- ГЛЫБА ИЗ КОМЬЕВ (26 сентября 2026; владелец: «метеориты и лавовые шары
-- выглядят неестественно — просто круглые, без декора»). Одна сфера
-- читалась мячом; теперь тело — ядро и 5–7 комьев по коже в разные
-- стороны (силуэт рваный с любого ракурса), кратеры — тёмные диски,
-- положенные НА кожу по нормали.
local function lumpy(m, d, col, dark, rng)
	local core = blob(m, "Rock", V3(d, d * 0.82, d * 0.9), CFrame.new(), col)
	for _ = 1, rng:NextInteger(5, 7) do
		local dir = V3(rng:NextNumber(-1, 1), rng:NextNumber(-0.8, 0.8), rng:NextNumber(-1, 1)).Unit
		local s = d * rng:NextNumber(0.38, 0.58)
		blob(m, "Lump", V3(s, s * rng:NextNumber(0.7, 0.95), s * rng:NextNumber(0.8, 1)),
			CFrame.lookAt(dir * d * 0.36, dir * d) , (rng:NextNumber() < 0.5) and col or dark)
	end
	return core
end

local function craters(m, d, dark, rim, n, rng)
	for _ = 1, n do
		local dir = V3(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
		local s = d * rng:NextNumber(0.18, 0.3)
		local cf = CFrame.lookAt(dir * d * 0.43, dir * d) * CFrame.Angles(0, math.rad(90), 0)
		part(m, "CraterRim", V3(0.3, s * 1.25, s * 1.25), cf, rim, nil, "cyl")
		part(m, "Crater", V3(0.35, s, s), cf * CFrame.new(0.06, 0, 0), dark, nil, "cyl")
	end
end

local function trail(m, root, c0, c1, width, life)
	local a0 = Instance.new("Attachment")
	a0.Position = V3(0, width / 2, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = V3(0, -width / 2, 0)
	a1.Parent = root
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(c0, c1)
	tr.Transparency = NumberSequence.new(0.2, 1)
	tr.Lifetime = life
	tr.LightEmission = 0.7
	tr.FaceCamera = true
	tr.Parent = root
end

-- ЛАВОВАЯ БОМБА: раскалённое ядро в корке тёмных плит — свет только
-- в швах, за ней огненный хвост и дым; летит дугой поперёк коридора
KINDS.lavaBomb = {
	air = false,
	build = function(rng)
		local m = Instance.new("Model")
		local d = rng:NextNumber(5, 8)
		local core = blob(m, "Core", V3(d * 0.92, d * 0.86, d * 0.92), CFrame.new(), C(255, 110, 24), NEON)
		for _ = 1, 9 do
			local dir = V3(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
			local s = d * rng:NextNumber(0.42, 0.6)
			blob(m, "Crust", V3(s, s * 0.8, s * 0.34), CFrame.lookAt(dir * d * 0.42, dir * d),
				(rng:NextNumber() < 0.5) and C(52, 38, 38) or C(74, 54, 50))
		end
		for _ = 1, 3 do
			local dir = V3(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
			blob(m, "Drip", V3(d * 0.16, d * 0.28, d * 0.16), CFrame.new(dir * d * 0.5), C(255, 170, 60), NEON)
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = C(255, 130, 40), 18, 1.6
		l.Parent = core
		trail(m, core, C(255, 190, 80), C(200, 50, 20), d * 0.8, 0.45)
		emitter(core, TEX.fire, C(255, 150, 50), 3.2, 22, 3, 0.7, { glow = 1, accel = V3(0, 6, 0) })
		emitter(core, TEX.smoke, C(80, 68, 64), 4, 6, 2, 1.6, { glow = 0 })
		emitter(core, TEX.ember, C(255, 170, 70), 0.8, 14, 5, 1.0, { glow = 1, accel = V3(0, -12, 0) })
		m.PrimaryPart = core
		return m, { t0 = 0, span = rng:NextNumber(2.2, 3.4), h = rng:NextNumber(22, 40), spin = rng:NextNumber(1, 3) }
	end,
	update = function(p, t, dt)
		local s = p.state
		if s.t0 == 0 then
			s.t0 = t
		end
		local k = (t - s.t0) / s.span
		if k > 1 then
			p.dead = true
			return
		end
		p.pos += V3(p.dir.X * p.speed * dt, 0, p.dir.Z * p.speed * dt)
		local y = p.ground + 2 + math.sin(k * math.pi) * s.h
		p.model:PivotTo(CFrame.new(V3(p.pos.X, y, p.pos.Z)) * CFrame.Angles(t * s.spin, t * s.spin * 0.6, 0))
	end,
}

-- АСТЕРОИД: рваная глыба из комьев, кратеры с ободком, светящиеся жилы
-- в трещинах, пыльный хвост; плывёт и медленно кувыркается
KINDS.asteroid = {
	air = true,
	build = function(rng)
		local m = Instance.new("Model")
		local d = rng:NextNumber(9, 15)
		local col, dark = C(104, 98, 124), C(70, 66, 90)
		local rock = lumpy(m, d, col, dark, rng)
		craters(m, d, C(52, 50, 70), C(126, 120, 146), 4, rng)
		for _ = 1, 2 do
			local dir = V3(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
			part(m, "Vein", V3(d * 0.5, 0.35, 0.35), CFrame.lookAt(dir * d * 0.44, dir * d) * CFrame.Angles(0, 0, rng:NextNumber(0, 3)),
				C(180, 140, 255), NEON)
		end
		trail(m, rock, C(200, 190, 230), C(120, 100, 180), d * 0.5, 0.9)
		emitter(rock, TEX.puff, C(150, 140, 180), 1.6, 5, 1, 1.6, { glow = 0.2, accel = V3(0, 0, 0) })
		m.PrimaryPart = rock
		return m, { spin = rng:NextNumber(0.2, 0.6) }
	end,
	update = function(p, t, dt)
		p.pos += V3(p.dir.X * p.speed * dt, math.sin(t * 0.3) * 0.6 * dt, p.dir.Z * p.speed * dt)
		p.model:PivotTo(CFrame.new(p.pos) * CFrame.Angles(t * p.state.spin * 0.7, t * p.state.spin, 0.3))
	end,
}

-- ПТИЦА: три детали, машет крыльями и летит мимо
KINDS.bird = {
	air = true,
	build = function(rng)
		local m = Instance.new("Model")
		local col = ({ C(255, 255, 255), C(255, 236, 180), C(200, 230, 255) })[rng:NextInteger(1, 3)]
		local body = blob(m, "Body", V3(1.8, 1.8, 4.6), CFrame.new(), col)
		for s = -1, 1, 2 do
			part(m, "Wing", V3(6.2, 0.3, 2.2), CFrame.new(s * 3.4, 0.4, 0), col)
		end
		blob(m, "Beak", V3(0.7, 0.7, 1.6), CFrame.new(0, 0, 2.7), C(255, 176, 60))
		m.PrimaryPart = body
		return m, { flap = rng:NextNumber(6, 10) }
	end,
	update = function(p, t, dt)
		p.pos += V3(p.dir.X * p.speed * dt, math.sin(t * 0.5) * 1.6 * dt, p.dir.Z * p.speed * dt)
		local base = CFrame.new(p.pos) * CFrame.Angles(0, math.atan2(p.dir.X, p.dir.Z), 0)
		p.model:PivotTo(base)
		local flap = math.sin(t * p.state.flap) * 0.7
		local i = 0
		for _, d in ipairs(p.model:GetChildren()) do
			if d.Name == "Wing" then
				i += 1
				local side = (i == 1) and 1 or -1
				d.CFrame = base * CFrame.new(side * 3.4, 0.4, 0) * CFrame.Angles(0, 0, -side * flap)
			end
		end
	end,
}

-- ОБЛАЧКО: пухлый комок плывёт мимо на высоте
KINDS.puffCloud = {
	air = true,
	build = function(rng)
		local m = Instance.new("Model")
		local d = rng:NextNumber(16, 30)
		local core = blob(m, "Puff", V3(d, d * 0.6, d * 0.8), CFrame.new(), C(255, 255, 255))
		for i = 1, 3 do
			local a = i * 2.1
			blob(m, "Puff", V3(d * 0.7, d * 0.5, d * 0.6),
				CFrame.new(math.cos(a) * d * 0.4, rng:NextNumber(-1, 1), math.sin(a) * d * 0.3), C(250, 250, 255))
		end
		m.PrimaryPart = core
		return m, { bob = rng:NextNumber(0.3, 0.7) }
	end,
	update = function(p, t, dt)
		p.pos += V3(p.dir.X * p.speed * dt, 0, p.dir.Z * p.speed * dt)
		p.model:PivotTo(CFrame.new(p.pos + V3(0, math.sin(t * p.state.bob) * 1.4, 0)))
	end,
}

-- Наборы по темам: {вид, вес, высота над землёй, скорость}
local THEMES = {
	base = { { "butterfly", 3, 6, 7 }, { "puffCloud", 1, 60, 6 } },
	meadow = { { "butterfly", 3, 6, 7 }, { "fireflies", 1, 8, 4 }, { "puffCloud", 1, 60, 6 } },
	tropics = { { "tumbleweed", 4, 0, 16 }, { "dustDevil", 2, 0, 9 }, { "bird", 1, 30, 18 } },
	jungle = { { "fireflies", 4, 9, 4 }, { "butterfly", 2, 7, 7 }, { "bird", 2, 26, 16 } },
	ocean = { { "fish", 4, 0, 14 }, { "bird", 3, 22, 18 } },
	sakura = { { "petalSpiral", 4, 3, 6 }, { "butterfly", 2, 7, 7 }, { "bird", 1, 26, 15 } },
	mushroom = { { "sporeLamp", 4, 10, 3 }, { "fireflies", 2, 9, 4 } },
	crystal = { { "shard", 4, 12, 3 }, { "fireflies", 1, 10, 4 } },
	volcano = { { "lavaBomb", 4, 0, 18 }, { "shard", 1, 14, 3 } },
	cosmos = { { "asteroid", 4, 16, 6 }, { "shard", 2, 14, 4 } },
	sky = { { "puffCloud", 3, 26, 7 }, { "bird", 3, 20, 16 }, { "butterfly", 1, 8, 7 } },
}

local function themeAt(z: number): string?
	if z < Config.threshold then
		return "base"
	end
	for _, zone in ipairs(Config.zones) do
		if z >= zone.z0 and z < zone.z1 then
			return zone.theme
		end
	end
	return nil
end

local rng = Random.new()

local function pickKind(theme: string)
	local set = THEMES[theme]
	if not set then
		return nil
	end
	local total = 0
	for _, e in ipairs(set) do
		total += e[2]
	end
	local r = rng:NextNumber(0, total)
	for _, e in ipairs(set) do
		r -= e[2]
		if r <= 0 then
			return e
		end
	end
	return set[1]
end

local function spawn(theme: string, at: Vector3)
	local entry = pickKind(theme)
	if not entry then
		return
	end
	local kind = KINDS[entry[1]]
	if not kind then
		return
	end
	-- родиться сбоку-впереди и пройти мимо игрока
	local a = rng:NextNumber(0, math.pi * 2)
	local r = rng:NextNumber(NEAR, NEAR + 46)
	local pos = at + V3(math.cos(a) * r, 0, math.sin(a) * r)
	local dir = (at - pos).Unit
	-- не лететь ровно в лицо: увести вбок
	local side = CFrame.Angles(0, rng:NextNumber(0.5, 1.1) * (rng:NextInteger(0, 1) == 0 and 1 or -1), 0)
	dir = side:VectorToWorldSpace(dir)
	local ok, model, state = pcall(kind.build, rng)
	if not ok or not model then
		return
	end
	local ground = kind.air and (at.Y + entry[3] - 2) or 0
	local p = {
		model = model, state = state or {}, pos = V3(pos.X, ground + (kind.air and entry[3] or 0), pos.Z),
		dir = V3(dir.X, 0, dir.Z).Unit, speed = entry[4] * rng:NextNumber(0.8, 1.25),
		ground = ground, kind = kind, born = os.clock(),
	}
	model.Name = entry[1]
	model.Parent = bin()
	table.insert(live, p)
end

local function clearAll()
	for _, p in ipairs(live) do
		if p.model then
			p.model:Destroy()
		end
	end
	live = {}
end

local function step(dt: number)
	local plr = Players.LocalPlayer
	local ch = plr and plr.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	local at = root and root.Position or (cam and cam.CFrame.Position)
	if not at then
		return
	end
	local theme = themeAt(at.Z)
	if theme ~= currentTheme then
		currentTheme = theme
		clearAll()
	end
	local lite = ClientOptions.get("lite") == true
	local limit = lite and LIMIT_LITE or LIMIT
	local t = os.clock()

	for i = #live, 1, -1 do
		local p = live[i]
		if not p.model.Parent then
			table.remove(live, i)
		else
			local ok = pcall(p.kind.update, p, t, dt)
			local far = (V3(p.pos.X, at.Y, p.pos.Z) - at).Magnitude > FAR
			if not ok or p.dead or far or t - p.born > 60 then
				p.model:Destroy()
				table.remove(live, i)
			end
		end
	end

	if theme and #live < limit and t >= nextSpawn then
		-- в космосе пролёты РЕЖЕ (владелец: «на локе с космосом не так часто
		-- летали»): астероид крупный и тяжёлый, поток из них читался мусором
		local pace = (currentTheme == "cosmos" and 3.2) or (currentTheme == "volcano" and 1.6) or 1
		nextSpawn = t + SPAWN_EVERY * pace * (lite and 2 or 1)
		spawn(theme, at)
	end
end

function Props.start()
	RunService.RenderStepped:Connect(function(dt)
		local ok, err = pcall(step, dt)
		if not ok then
			workspace:SetAttribute("PropsError", tostring(err))
		end
	end)
end

-- Проверка глазами в Edit: набор темы вокруг точки
function Props.preview(theme: string, at: Vector3)
	clearAll()
	currentTheme = theme
	for _ = 1, 6 do
		spawn(theme, at)
	end
	return #live .. " предметов"
end

-- для проверки глазами в Edit: виды наружу
Props._kinds = KINDS

function Props.clear()
	clearAll()
	local f = workspace:FindFirstChild("AmbienceProps")
	if f then
		f:Destroy()
	end
	folder = nil
	return "снято"
end

return Props
