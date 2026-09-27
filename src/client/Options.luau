--!nonstrict
-- Настройки, применённые к своему клиенту.
--
-- Сервер их только хранит: клиентского хранилища в Roblox не существует,
-- и ничего, что переживает перезаход, кроме DataStore, нет. Действуют они
-- ровно здесь, у себя, и до соседей не доезжают.
--
-- MUSIC — громкость фонового трека (Audio.startMusic, своя группа «Music»),
-- ступени те же, что у звуков. Строка «Low graphics»
-- переименована в LOW DETAIL, потому что настоящее качество рендера нам
-- не принадлежит — `Lighting.Technology` и `SavedQualityLevel` закрыты
-- от игровых скриптов, доступ у них RobloxScriptSecurity. Зато нам
-- принадлежит собственная косметика, и вот её мы и режем.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Shared.Audio)
local Net = require(ReplicatedStorage.Shared.Net)

local Options = {}

-- tutorialDone — «обучение показано»: не настройка, а флаг, но едет тем же
-- путём, потому что путь в профиль у клиента ровно один.
-- lite — «телефонный» режим графики (17 сентября 2026; владелец: «перед
-- заходом спрашивать, на каком устройстве играет; если на телефоне —
-- выключать большинство настроек, делать всё проще; на компьютере всё
-- включено, и игрок сам выключает в настройках»). Что режет lite — ниже,
-- в apply: пост-эффекты света, частицы чужих грядок, светляки, чужие
-- ленты трейлов. Выбор устройства при входе — UI/DevicePrompt, он ставит
-- lite вместе с detail и shadows пресетом (Options.preset).
local DEFAULTS = { sfx = 1, music = 0.7, shadows = true, detail = 1, names = true, plotTags = true, tutorialDone = false, lite = false, sky = 0 }

-- НЕБО ЗА КАРТОЙ (27 сентября 2026; владелец: «в настройках — сменить
-- бэкграунд с дня на ночь, и тучи тоже»): только скайбокс, у себя на
-- клиенте (правка Lighting с клиента не реплицируется); свет мира тот же.
-- 0 — день с пухлыми облаками (как в месте), 0.5 — мягкие перистые
-- облака (Creator Store «cartoon skybox background clouds»), 1 — ночь
-- (Creator Store «Cartoon Night Skybox»).
local SKY_SETS = {
	soft = { Bk = "rbxassetid://6295671271", Dn = "rbxassetid://6295671382", Ft = "rbxassetid://6295671136",
		Lf = "rbxassetid://6295670996", Rt = "rbxassetid://6295671509", Up = "rbxassetid://6295671667" },
	night = { Bk = "rbxassetid://846340701", Dn = "rbxassetid://846347863", Ft = "rbxassetid://846340701",
		Lf = "rbxassetid://846346308", Rt = "rbxassetid://846346308", Up = "rbxassetid://846347761" },
}
local skyDay: { [string]: string }? = nil
local function setSky(v: any)
	local sky = game:GetService("Lighting"):FindFirstChildOfClass("Sky")
	if not sky then return end
	if not skyDay then
		skyDay = { Bk = sky.SkyboxBk, Dn = sky.SkyboxDn, Ft = sky.SkyboxFt, Lf = sky.SkyboxLf, Rt = sky.SkyboxRt, Up = sky.SkyboxUp }
	end
	local n = tonumber(v) or 0
	local set = (n >= 0.75 and SKY_SETS.night) or (n >= 0.25 and SKY_SETS.soft) or skyDay
	if not set then return end
	sky.SkyboxBk, sky.SkyboxDn, sky.SkyboxFt = set.Bk, set.Dn, set.Ft
	sky.SkyboxLf, sky.SkyboxRt, sky.SkyboxUp = set.Lf, set.Rt, set.Up
end
local live = table.clone(DEFAULTS)

-- Кто читает detail: Vines, Held и Harvest спрашивают через Options.detail().
-- Держать флаг тут, а не в каждом модуле, чтобы одна правка гасила всё сразу.
function Options.detail(): number
	return live.detail or 1
end

function Options.get(name: string)
	local v = live[name]
	if v == nil then return DEFAULTS[name] end
	return v
end

----------------------------------------------------------------
-- Применение
----------------------------------------------------------------
local shadowsWere: boolean? = nil

local function names(on: boolean)
	-- Ставим на ЧУЖИХ гуманоидов, а не на своего: своё имя игрок и так
	-- не видит, а чужие — ровно то, что просят спрятать. Переприменять
	-- надо на каждом респавне, иначе настройка живёт до первой смерти.
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= Players.LocalPlayer then
			local hum = player.Character and player.Character:FindFirstChildWhichIsA("Humanoid")
			if hum then
				hum.DisplayDistanceType = on
					and Enum.HumanoidDisplayDistanceType.Viewer
					or Enum.HumanoidDisplayDistanceType.None
			end
		end
	end
end

-- Таблички над огородами: гасятся у себя (Enabled на BillboardGui),
-- сервер про это не знает. Новые таблички ловит DescendantAdded в Plots.
local function plotTags(on: boolean)
	local map = workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	if not plots then return end
	for _, d in ipairs(plots:GetDescendants()) do
		if d:IsA("BillboardGui") and d.Name == "PlotTag" then d.Enabled = on end
	end
end

-- LITE: пост-эффекты света гасятся у себя (правка Lighting с клиента
-- не реплицируется), исходные значения помнятся, чтобы вернуть.
local postWere: { [Instance]: boolean } = {}
local function postEffects(on: boolean)
	for _, e in ipairs(Lighting:GetChildren()) do
		if e:IsA("BloomEffect") or e:IsA("DepthOfFieldEffect") or e:IsA("SunRaysEffect") or e:IsA("BlurEffect") then
			if postWere[e] == nil then postWere[e] = e.Enabled end
			e.Enabled = on and postWere[e] or false
		end
	end
end

-- Частицы ЧУЖИХ грядок (мутации, редкость) и чужие ленты трейлов —
-- локально выключены в lite; свои остаются: игрок должен видеть, что
-- вырастил. Что уже трогали — помнится, чтобы вернуть при FULL.
local fxWere: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function foreignPlot(inst: Instance): boolean
	local plot = inst
	while plot and plot.Parent and plot.Parent.Name ~= "Plots" do plot = plot.Parent end
	if not plot then return false end
	local owner = plot:GetAttribute("Owner")
	return owner ~= Players.LocalPlayer.UserId
end
local function fxOne(inst: Instance, lite: boolean)
	if not (inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("PointLight")) then return end
	local fx = inst :: any
	if lite then
		if fxWere[inst] == nil then fxWere[inst] = fx.Enabled end
		fx.Enabled = false
	elseif fxWere[inst] ~= nil then
		fx.Enabled = fxWere[inst]
		fxWere[inst] = nil
	end
end
-- Частицы, лучи и лампа чужого ТРЕЙЛА: сидят на аттачментах торса
-- с атрибутом TrailFx (FX.trail — ореол, звёзды, руны, лампа). Эмиттеры
-- «из-под ног» (Run) сюда не берутся: их включает и гасит Fx.luau
-- тактом бега, и в lite у чужих он их сам держит выключенными.
local function trailFx(inst: Instance): boolean
	if not (inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("PointLight")) then return false end
	if inst:GetAttribute("Run") then return false end
	local a = inst.Parent
	return a ~= nil and a:IsA("Attachment") and a:GetAttribute("TrailFx") == true
end
local function foreignFx(lite: boolean)
	local map = workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	for _, plot in ipairs(plots and plots:GetChildren() or {}) do
		if plot:GetAttribute("Owner") ~= Players.LocalPlayer.UserId then
			local growing = plot:FindFirstChild("Growing")
			for _, d in ipairs(growing and growing:GetDescendants() or {}) do fxOne(d, lite) end
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= Players.LocalPlayer and player.Character then
			for _, d in ipairs(player.Character:GetDescendants()) do
				if d:IsA("Trail") or trailFx(d) then fxOne(d, lite) end
			end
		end
	end
	-- светляки огородов: их двигает Bugs каждый кадр; в lite прячутся
	local bugsOff = lite
	for _, plot in ipairs(plots and plots:GetChildren() or {}) do
		local bugs = plot:FindFirstChild("Bugs")
		for _, p in ipairs(bugs and bugs:GetChildren() or {}) do
			if p:IsA("BasePart") then p.LocalTransparencyModifier = bugsOff and 1 or 0 end
		end
	end
end

local function apply(name: string)
	if name == "lite" then
		postEffects(not live.lite)
		foreignFx(live.lite == true)
	elseif name == "plotTags" then
		plotTags(live.plotTags)
	elseif name == "sfx" then
		Audio.setVolume(live.sfx)
	elseif name == "music" then
		Audio.setMusicVolume(live.music)
	elseif name == "shadows" then
		if shadowsWere == nil then shadowsWere = Lighting.GlobalShadows end
		-- Правка Lighting из клиентского скрипта не реплицируется: она
		-- остаётся личной, ровно как и задумано.
		Lighting.GlobalShadows = live.shadows and shadowsWere or false
	elseif name == "names" then
		names(live.names)
	elseif name == "sky" then
		setSky(live.sky)
	end
	-- detail никуда не «применяется»: его каждый кадр спрашивают сами
	-- рисовальщики, и лишнего прохода по миру тут не нужно.
end

function Options.applyAll()
	for name in pairs(DEFAULTS) do apply(name) end
end

-- Ключи, чья правка ещё едет на сервер. SetOption слепка не шлёт, а любой
-- другой слепок в это окно (такт сада, велосипед) несёт для них СТАРОЕ
-- значение — adopt его пропускает, иначе пресет PHONE откатывался бы,
-- пока досылаются detail и shadows. TTL — страховка на потерянный вызов.
local inflight: { [string]: number } = {}
local INFLIGHT_TTL = 4
local function send(name: string, value: any)
	pcall(function() Net.fn("SetOption"):InvokeServer(name, value) end)
	inflight[name] = nil
end

-- ПРЕСЕТ УСТРОЙСТВА: «pc» — всё включено, «phone» — облегчённо. Ставит
-- сразу три настройки и шлёт их на сервер по одной с зазором: серверный
-- дебаунс SetOption 0.4 с отбил бы вторую и третью.
function Options.preset(device: string)
	local phone = device == "phone"
	local want = { lite = phone, detail = phone and 0 or 1, shadows = not phone }
	for name, value in pairs(want) do
		live[name] = value
		inflight[name] = os.clock() + INFLIGHT_TTL   -- все три помечены до первой отправки
		apply(name)
	end
	task.spawn(function()
		for name, value in pairs(want) do
			send(name, value)
			task.wait(0.5)
		end
	end)
end

----------------------------------------------------------------
-- Правка
----------------------------------------------------------------
-- Применяем СРАЗУ и у себя, а на сервер шлём следом. Ждать ответа нельзя:
-- игрок жмёт ступень громкости и должен услышать разницу в тот же миг,
-- а не через круг по сети.
function Options.set(name: string, value: any)
	if DEFAULTS[name] == nil then return end
	live[name] = value
	inflight[name] = os.clock() + INFLIGHT_TTL
	apply(name)
	task.spawn(send, name, value)
end

-- Слепок с сервера: при входе и после каждой покупки. Молча выравниваем
-- своё состояние по нему, но НЕ шлём ничего обратно — иначе слепок,
-- пришедший в момент правки, отправил бы старое значение назад.
function Options.adopt(snapshot)
	local from = snapshot and snapshot.options
	if type(from) ~= "table" then return end
	local changed = false
	local now = os.clock()
	for name, def in pairs(DEFAULTS) do
		local v = from[name]
		local t = inflight[name]
		if t and t > now then
			-- своя правка ещё в пути: слепок её не знает, не откатываем
		elseif v ~= nil and v ~= live[name] then
			live[name] = v
			changed = true
		elseif v == nil and live[name] == nil then
			live[name] = def
		end
	end
	if changed then Options.applyAll() end
end

function Options.start()
	Options.applyAll()
	-- Имена надо переставлять на каждом входе и каждом респавне чужого:
	-- гуманоид у нового персонажа свой, и настройка на старом умерла с ним.
	-- чужой трейл, выданный сервером (новый персонаж или покупка трейла
	-- в живого), — в lite гаснет сразу
	local function hookCharacter(character: Model)
		character.DescendantAdded:Connect(function(d)
			if live.lite and (d:IsA("Trail") or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("PointLight")) then
				-- атрибуты Run/TrailFx приезжают с самим инстансом; сверка — на отложенном шаге
				task.defer(function()
					if live.lite and (d:IsA("Trail") or trailFx(d)) then fxOne(d, true) end
				end)
			end
		end)
	end
	local function watch(player: Player)
		if player == Players.LocalPlayer then return end
		if player.Character then hookCharacter(player.Character) end
		player.CharacterAdded:Connect(function(character)
			hookCharacter(character)
			task.wait(0.4)
			names(live.names)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do watch(player) end
	Players.PlayerAdded:Connect(watch)
	-- Табличка, которая появится позже (сосед вошёл), тоже подчиняется;
	-- и частицы чужой грядки, посаженной позже, — в lite гаснут сразу
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 30)
		local plots = map and map:WaitForChild("Plots", 30)
		if plots then
			plots.DescendantAdded:Connect(function(d)
				if d:IsA("BillboardGui") and d.Name == "PlotTag" then d.Enabled = live.plotTags end
				if live.lite and (d:IsA("ParticleEmitter") or d:IsA("Beam")) and foreignPlot(d) then
					task.defer(fxOne, d, true)
				end
			end)
		end
	end)

end

return Options
