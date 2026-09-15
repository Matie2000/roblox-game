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
local DEFAULTS = { sfx = 1, music = 0.7, shadows = true, detail = 1, names = true, plotTags = true, tutorialDone = false }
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

local function apply(name: string)
	if name == "plotTags" then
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
	end
	-- detail никуда не «применяется»: его каждый кадр спрашивают сами
	-- рисовальщики, и лишнего прохода по миру тут не нужно.
end

function Options.applyAll()
	for name in pairs(DEFAULTS) do apply(name) end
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
	apply(name)
	task.spawn(function()
		pcall(function() Net.fn("SetOption"):InvokeServer(name, value) end)
	end)
end

-- Слепок с сервера: при входе и после каждой покупки. Молча выравниваем
-- своё состояние по нему, но НЕ шлём ничего обратно — иначе слепок,
-- пришедший в момент правки, отправил бы старое значение назад.
function Options.adopt(snapshot)
	local from = snapshot and snapshot.options
	if type(from) ~= "table" then return end
	local changed = false
	for name, def in pairs(DEFAULTS) do
		local v = from[name]
		if v ~= nil and v ~= live[name] then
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
	local function watch(player: Player)
		if player == Players.LocalPlayer then return end
		player.CharacterAdded:Connect(function()
			task.wait(0.4)
			names(live.names)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do watch(player) end
	Players.PlayerAdded:Connect(watch)
	-- Табличка, которая появится позже (сосед вошёл), тоже подчиняется
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 30)
		local plots = map and map:WaitForChild("Plots", 30)
		if plots then
			plots.DescendantAdded:Connect(function(d)
				if d:IsA("BillboardGui") and d.Name == "PlotTag" then d.Enabled = live.plotTags end
			end)
		end
	end)
end

return Options
