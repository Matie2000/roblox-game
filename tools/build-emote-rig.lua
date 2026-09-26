--!nocheck
-- ЭМОУТЫ: риг для публикации анимаций владельцем — `workspace.EmoteRig`.
--
-- Зачем. Пак «32+ Emote Animation Pack (R15+R6)» — это KeyframeSequence,
-- а не ID (копия — `tools/EmotePack.rbxm`; в `src/` ему не место: под Rojo
-- он ехал бы в ReplicatedStorage, 165 508 инстансов каждому игроку при
-- входе). Чужие анимации по ID
-- в нашей игре не играют (с июля 2025 — только опубликованные под
-- владельцем места), а KeyframeSequence можно ОПУБЛИКОВАТЬ ПОД ВЛАДЕЛЬЦЕМ
-- через Animation Editor — руками, по одной. Animation Editor видит
-- сохранённые последовательности в модели `AnimSaves` внутри рига:
-- этот строитель ставит риг R15 и кладёт туда клоны отобранных
-- эмоутов (по `Anims.order` и полю `source` каталога) с читаемыми
-- именами `emote_<ключ>`, выставив `Loop` и `Priority = Action`
-- по каталогу — так опубликованный ассет совпадает с тем, что играет
-- `Emotes.luau`.
--
-- Что нажать владельцу (Studio, режим Edit, под аккаунтом владельца места):
--   1. Вкладка Avatar → Animation Editor. В Explorer выбрать
--      `workspace.EmoteRig` (F — навести камеру; риг стоит за задней
--      стеной базы, в игру не попадает). Редактор спросит имя новой
--      анимации — не создавать, а нажать «…» (меню слева вверху окна
--      редактора) → Load → в списке появятся `emote_bow`, `emote_boogie`…
--      (это и есть `AnimSaves`) → выбрать одну.
--   2. Проверить Play в редакторе: риг должен танцевать. Loop и Priority
--      (Action) уже выставлены в самой последовательности.
--   3. «…» → Publish to Roblox → в окне Asset Configuration: Title
--      (например «Emote — Dramatic Bow»), Creator — сам владелец
--      (тот же, что у места), → Submit. В окне успеха показан Asset ID
--      (тот же ID потом виден в Creator Hub → Creations → Development
--      Items → Animations).
--   4. Вписать ID в `src/shared/Anims/init.luau`: `bow = { id = <ID>, … }`.
--   5. Повторить для остальных `emote_*` из AnimSaves (десять штук).
-- После публикации всех риг можно снести — код на него не смотрит.
--
-- Запуск (Edit): либо целиком в консоль / execute_luau, либо копией одним
-- файлом в `src/shared/EmoteRigTool.luau` через Rojo и из execute_luau
-- `local f = loadstring(tool.Source); setfenv(f, setmetatable({ script =
-- tool }, { __index = getfenv() })); f()` — файл после удалить. Пак перед
-- запуском вставить в Workspace руками (Explorer → правой кнопкой по
-- Workspace → Insert from File… → `tools/EmotePack.rbxm`): строитель ищет
-- папку «32+ Emotes (R15/R6)» или `EmotePack` в Workspace, в
-- `Shared.Anims` и в `workspace.AN_Preview`; после сборки пак из
-- Workspace удалить — он весит 165 тысяч инстансов. Каталог
-- эмоутов читается из `Shared.Anims` через loadstring (консоль требует
-- модуль своим экземпляром, а песочница execute_luau не умеет require).
-- Идемпотентно: старый риг сносится и строится заново.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CHS = game:GetService("ChangeHistoryService")

-- за задней стеной базы (Z < 36 после ужатия), там, где стоял стенд:
-- в игру не попадает, из базы не видно, камере Studio доступно
local RIG_CF = CFrame.new(0, 3, -40)

local function load(ms)
	local f = loadstring(ms.Source)
	local env = { script = ms }
	function env.require(m)
		return load(m)
	end
	setfenv(f, setmetatable(env, { __index = getfenv() }))
	return f()
end

local shared = RS:WaitForChild("Shared", 5)
local animsModule = shared and shared:FindFirstChild("Anims")
assert(animsModule, "Shared.Anims не найден — Rojo не подключён")
local Anims = load(animsModule)

local pack
for _, root in ipairs({ workspace, animsModule, workspace:FindFirstChild("AN_Preview") }) do
	if root then
		pack = root:FindFirstChild("32+ Emotes (R15/R6)") or root:FindFirstChild("EmotePack")
		if pack then break end
	end
end
assert(pack, "пак не найден: вставить tools/EmotePack.rbxm в Workspace (Insert from File…)")

-- R15-последовательность эмоута по имени папки пака: у большинства
-- одна («… R15 Idle_KeyframeSequence»), у Dap Up / Shadow Step / Toilet Sit
-- две — берётся Idle, если есть, иначе первая
local function sequenceOf(source)
	local folder = pack:FindFirstChild(source)
	if not folder then return nil end
	local r15 = folder:FindFirstChild("R15")
	if not r15 then return nil end
	local first
	for _, k in ipairs(r15:GetChildren()) do
		if k:IsA("KeyframeSequence") then
			if k.Name:find("Idle", 1, true) then return k end
			first = first or k
		end
	end
	return first
end

CHS:SetWaypoint("EmoteRig: before")

local old = workspace:FindFirstChild("EmoteRig")
if old then
	old:Destroy()
end

local rig = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
rig.Name = "EmoteRig"
for _, d in ipairs(rig:GetDescendants()) do
	-- штатный Animate/Health в риге не нужны: Animation Editor двигает
	-- суставы сам, а скрипт в Workspace вдобавок сработал бы в игре
	if d:IsA("LuaSourceContainer") then
		d:Destroy()
	end
end
-- Место на Avatar Joint Upgrade: риг из CreateHumanoidModelFromDescription
-- приходит с пятнадцатью AnimationConstraint и ни одним Motor6D. Animation
-- Editor исторически ищет Motor6D — переводим суставы в них (Part0/Part1
-- и C0/C1 — от аттачментов), чтобы риг открывался наверняка
local converted = 0
for _, d in ipairs(rig:GetDescendants()) do
	if d.ClassName == "AnimationConstraint" then
		local a0, a1 = d.Attachment0, d.Attachment1
		if a0 and a1 then
			local m = Instance.new("Motor6D")
			m.Name = d.Name
			m.Part0 = a0.Parent
			m.Part1 = a1.Parent
			m.C0 = a0.CFrame
			m.C1 = a1.CFrame
			m.Parent = a1.Parent
			converted += 1
		end
		d:Destroy()
	end
end
-- цвета тела: чёрный риг по умолчанию в редакторе — силуэт без суставов,
-- кожа/рубашка/штаны читаются в любой позе
for _, d in ipairs(rig:GetDescendants()) do
	if d:IsA("BasePart") then
		local n = d.Name
		if n == "Head" or n:find("Hand") or n:find("Arm") then
			d.Color = Color3.fromRGB(255, 204, 153)
		elseif n:find("Torso") then
			d.Color = Color3.fromRGB(60, 120, 220)
		else
			d.Color = Color3.fromRGB(40, 50, 90)
		end
	end
end
rig:PivotTo(RIG_CF)
rig.Parent = workspace
local hrp = rig:FindFirstChild("HumanoidRootPart")
-- якорь на корне: в Play риг не должен упасть в пустоту за стеной (пола
-- у бывшего стенда больше нет); остальные детали держат суставы
if hrp then
	hrp.Anchored = true
end

-- Animation Editor держит сохранения в МОДЕЛИ `AnimSaves` внутри рига
local saves = Instance.new("Model")
saves.Name = "AnimSaves"
saves.Parent = rig

local placed, missing = {}, {}
for _, key in ipairs(Anims.order) do
	local e = Anims.emotes[key]
	local kfs = e and sequenceOf(e.source)
	if kfs then
		local c = kfs:Clone()
		c.Name = "emote_" .. key
		c.Loop = e.loop
		c.Priority = Enum.AnimationPriority.Action
		c.Parent = saves
		table.insert(placed, c.Name)
	else
		table.insert(missing, key)
	end
end

CHS:SetWaypoint("EmoteRig: after")

return ("EmoteRig: %d в AnimSaves (%s), суставов Motor6D %d%s"):format(#placed, table.concat(placed, ", "), converted,
	#missing > 0 and ("; НЕ НАЙДЕНО: " .. table.concat(missing, ", ")) or "")
