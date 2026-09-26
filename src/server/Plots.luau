--!nonstrict
-- Раздача огородов. Шесть штук в Workspace.Map.Plots, по одному на игрока.
--
-- Владение живёт в атрибуте Owner на самом огороде, а не в таблице модуля:
-- так его видно в Explorer при отладке, и оно переживает перезагрузку скрипта.
-- Табличка с именем над воротами ставится здесь же.

local Players = game:GetService("Players")

local Profile = require(script.Parent.Profile)

local Plots = {}

local map = workspace:WaitForChild("Map", 30)

local function root(): Folder?
	return map:FindFirstChild("Plots")
end

function Plots.all(): { Instance }
	local f = root()
	if not f then return {} end
	local out = {}
	for _, plot in ipairs(f:GetChildren()) do
		if plot:GetAttribute("Index") then table.insert(out, plot) end
	end
	table.sort(out, function(a, b) return a:GetAttribute("Index") < b:GetAttribute("Index") end)
	return out
end

function Plots.of(player: Player): Instance?
	for _, plot in ipairs(Plots.all()) do
		if plot:GetAttribute("Owner") == player.UserId then return plot end
	end
	return nil
end

function Plots.owner(plot: Instance): Player?
	local id = plot:GetAttribute("Owner")
	if not id then return nil end
	for _, player in ipairs(Players:GetPlayers()) do
		if player.UserId == id then return player end
	end
	return nil
end

----------------------------------------------------------------
-- Ярусы
----------------------------------------------------------------
-- Границы посадки берутся из атрибутов яруса, а не считаются по геометрии:
-- ярусы расставлены руками в Studio, и код не должен угадывать, где они.
function Plots.tiers(plot: Instance): { Instance }
	local f = plot:FindFirstChild("Tiers")
	if not f then return {} end
	local out = {}
	for _, tier in ipairs(f:GetChildren()) do
		if tier:GetAttribute("Tier") then table.insert(out, tier) end
	end
	table.sort(out, function(a, b) return a:GetAttribute("Tier") < b:GetAttribute("Tier") end)
	return out
end

function Plots.bounds(tier: Instance)
	return {
		minX = tier:GetAttribute("MinX"), maxX = tier:GetAttribute("MaxX"),
		minZ = tier:GetAttribute("MinZ"), maxZ = tier:GetAttribute("MaxZ"),
		soilTop = tier.Parent.Parent:GetAttribute("SoilTop") or 3.8,
	}
end

-- В каком ярусе стоит точка. nil, если ни в одном или ярус ещё заколочен.
function Plots.tierAt(plot: Instance, x: number, z: number): Instance?
	for _, tier in ipairs(Plots.tiers(plot)) do
		if tier:GetAttribute("Unlocked") then
			local b = Plots.bounds(tier)
			if b.minX and b.maxX and b.minZ and b.maxZ then
				if x >= b.minX and x <= b.maxX and z >= b.minZ and z <= b.maxZ then
					return tier
				end
			else
				warn(("[Plots] у яруса %s не хватает границ"):format(tier:GetFullName()))
			end
		end
	end
	return nil
end

function Plots.center(plot: Instance): Vector3
	local c = plot:GetAttribute("Center")
	if typeof(c) == "Vector3" then return c end
	return Vector3.new(0, 0, 0)
end

-- Куда ставить игрока, когда его возвращают домой. Чуть перед первым ярусом,
-- лицом вглубь огорода.
function Plots.doorway(plot: Instance): CFrame
	local c = Plots.center(plot)
	local side = plot:GetAttribute("Side") or 1
	local depth = plot:GetAttribute("Depth") or 90
	local at = Vector3.new(c.X + side * (plot:GetAttribute("Width") or 150) * 0.42, (plot:GetAttribute("SoilTop") or 3.8) + 4, c.Z)
	return CFrame.lookAt(at, Vector3.new(c.X, at.Y, c.Z))
end

----------------------------------------------------------------
-- Раздача
----------------------------------------------------------------
-- ТАБЛИЧКА ВИСИТ НАД СЕРЕДИНОЙ ОГОРОДА, а не над калиткой (владелец,
-- сентябрь 2026: «текст над базой, а не на входе; далеко — не показывать,
-- примерно с расстояния одного огорода; и настройка выключить»). Якорь —
-- своя невидимая деталь над стеклом по центру грядки (`PlotTagAnchor`),
-- дальность MaxDistance — была ширина огорода с четвертью (150), потом
-- владелец попросил вдвое дальше (300, 15 сентября 2026). Ряд Lock (Defense)
-- едет вместе с ней: срок читается с соседнего огорода, не со всей базы.
-- Клиент гасит все PlotTag у себя, если выключено в настройках (plotTags).
local TAG_DISTANCE = 300
-- 42 → 84 (16 сентября 2026, ночь; владелец: «подними надпись над базой
-- игроков в 2 раза от того, что сейчас») → 100 («и ещё чуть-чуть подними»)
local TAG_RAISE = 100   -- высота якоря над грядкой, студов
function Plots.tag(plot: Instance): BillboardGui?
	local anchor = plot:FindFirstChild("PlotTagAnchor")
	return anchor and anchor:FindFirstChild("PlotTag") :: BillboardGui?
end

local function label(plot: Instance, text: string?)
	local anchor = plot:FindFirstChild("PlotTagAnchor")
	if not anchor then
		anchor = Instance.new("Part")
		anchor.Name = "PlotTagAnchor"
		anchor.Size = Vector3.new(1, 1, 1)
		anchor.Transparency = 1
		anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
		anchor.Parent = plot
	end
	-- Высота ставится КАЖДЫЙ раз, а не только при создании: якорь мог остаться
	-- в месте от прошлого запуска, и новая высота иначе не доехала бы.
	-- +42 над грядкой (было +24 — табличка сидела прямо на колпаках стоек;
	-- владелец, 15 сентября 2026: «надпись, чей это огород, подними выше»).
	local c = Plots.center(plot)
	local top = (tonumber(plot:GetAttribute("SoilTop")) or 3) + TAG_RAISE
	anchor.CFrame = CFrame.new(c.X, top, c.Z)
	local old = anchor:FindFirstChild("PlotTag")
	if old then old:Destroy() end
	if not text then return end
	-- ОДНА табличка на два ряда: имя сверху, срок лазеров снизу. Два отдельных
	-- билборда со сдвигом в семь студов с полусотни студов сходились в одну
	-- точку и налезали друг на друга — билборд в пикселях не мельчает
	-- с расстоянием. Ряд Lock заполняет Defense; ему же нужна дальность:
	-- срок должен читаться со всей базы, имя — нет, но табличка одна.
	-- Чуть крупнее прежних 260×92 (владелец: «табличку чуть-чуть побольше,
	-- и там самое редкое растение, которое получал, с шансом»): третий
	-- ряд Rare — порода с мутацией и «1 in 364,000» под ней (Plots.setRare,
	-- пишет Garden при созревании и при входе).
	local gui = Instance.new("BillboardGui")
	gui.Name = "PlotTag"
	gui.Size = UDim2.fromOffset(310, 160)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = TAG_DISTANCE
	gui.Parent = anchor
	local function row(name: string, y: number, h: number, textSize: number, txt: string)
		local lbl = Instance.new("TextLabel")
		lbl.Name = name
		lbl.Size = UDim2.new(1, 0, 0, h)
		lbl.Position = UDim2.fromOffset(0, y)
		lbl.BackgroundTransparency = 1
		lbl.TextScaled = true
		lbl.Font = Enum.Font.FredokaOne
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.Text = txt
		lbl.Parent = gui
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = textSize
		cap.Parent = lbl
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Color = Color3.fromRGB(8, 12, 18)
		stroke.Parent = lbl
		return lbl
	end
	-- Ряд имени зовётся Owner, а не Name: `gui.Name` — это свойство инстанса,
	-- и ребёнок с таким именем через точку недостижим.
	row("Owner", 0, 50, 36, text)
	local rare = row("Rare", 52, 30, 24, "")
	rare.RichText = true
	local odds = row("Odds", 82, 30, 26, "")
	odds.TextColor3 = Color3.fromRGB(255, 214, 96)
	row("Lock", 116, 40, 30, "")
end

-- Строка рекорда на табличке: порода с мутацией и шанс. Пустой текст
-- гасит ряд. Зовут Garden (созревание, вход) — у Plots профиля нет.
function Plots.setRare(plot: Instance, species: string?, odds: string?)
	local gui = Plots.tag(plot)
	if not gui then return end
	local rare, oddsRow = gui:FindFirstChild("Rare"), gui:FindFirstChild("Odds")
	if rare then rare.Text = species or "" end
	if oddsRow then oddsRow.Text = odds or "" end
end

-- Игрок должен получить ТОТ ЖЕ огород, что и в прошлый раз. Координаты
-- посадок абсолютные, и переезд в соседний огород разбрасывал растения
-- за две с половиной сотни студов, на чужую грядку.
local function take(plot: Instance, player: Player): Instance
	plot:SetAttribute("Owner", player.UserId)
	label(plot, player.DisplayName .. "'s Garden")
	return plot
end

function Plots.assign(player: Player, want: number?): Instance?
	local mine = Plots.of(player)
	if mine then return mine end
	if want and want > 0 then
		for _, plot in ipairs(Plots.all()) do
			if plot:GetAttribute("Index") == want and not plot:GetAttribute("Owner") then
				return take(plot, player)
			end
		end
	end
	-- ПОРЯДОК РАЗДАЧИ — ОТ ПЛОЩАДИ ВГЛУБЬ, ЧЕРЕДУЯ СТОРОНЫ (владелец,
	-- 15 сентября 2026: «первый — в домик ближе к магазинам слева, второй —
	-- ближе справа, потом чуть дальше слева, справа, и так до конца»).
	-- Площадь у передней стены (большой Z), поэтому ближний ряд — с самым
	-- большим Center.Z; в ряду сначала левый (X < 0), потом правый.
	local order = Plots.all()
	table.sort(order, function(a, b)
		local ca, cb = a:GetAttribute("Center") or Vector3.zero, b:GetAttribute("Center") or Vector3.zero
		if math.abs(ca.Z - cb.Z) > 1 then return ca.Z > cb.Z end
		return ca.X < cb.X
	end)
	for _, plot in ipairs(order) do
		if not plot:GetAttribute("Owner") then return take(plot, player) end
	end
	warn(("[Plots] свободных огородов нет, %s остался без своего"):format(player.Name))
	return nil
end

function Plots.free(player: Player)
	local plot = Plots.of(player)
	if not plot then return end
	plot:SetAttribute("Owner", nil)
	label(plot, nil)
end

-- Возрождение у своей калитки, а не на общем спавне: после смерти в коридоре
-- игрок должен оказаться дома, откуда начинается следующая вылазка.
function Plots.sendHome(player: Player)
	local plot = Plots.of(player)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not plot or not hrp then return false end
	hrp.CFrame = Plots.doorway(plot)
	return true
end

function Plots.start()
	for _, plot in ipairs(Plots.all()) do
		plot:SetAttribute("Owner", nil)
		label(plot, nil)
	end
	local function hook(player: Player)
		-- Ждём профиль: без него неизвестно, какой огород был у игрока,
		-- и он получит первый свободный вместо своего.
		task.spawn(function()
			local data = Profile.wait(player, 12)
			local plot = Plots.assign(player, data and data.plotIndex)
			if plot and data then data.plotIndex = plot:GetAttribute("Index") end
		end)
		player.CharacterAdded:Connect(function()
			task.wait(0.35)
			Plots.sendHome(player)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(player) Plots.free(player) end)
end

return Plots
