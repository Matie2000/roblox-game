--!nonstrict
-- Обучение: семь слайдов на первом входе. Владелец (сентябрь 2026):
-- «в начале видишь картинки, где рассказывают, что делать, семь картинок,
-- можешь свайпнуть, почитать, можешь скипнуть». Слайд — окно в стиле
-- «студы»: цветная шапка с названием шага, слева плитка с КАРТИНКОЙ,
-- справа заголовок и три строки текста, внизу BACK · точки · NEXT,
-- крестик закрывает (это и есть skip). Листается кнопками, стрелками
-- и свайпом по окну; на последнем слайде NEXT становится LET'S GO.
--
-- Картинки — не рисунки, а НАСТОЯЩИЕ модели игры во вьюпортах: нора
-- (Burrow.build), семечко и яблоня (Thumb, те же шаблоны, что в индексе),
-- велосипед и бита (шаблоны из ReplicatedStorage, которые сервер копирует
-- на старте), калитка огорода (клон Map.Plots.Plot1.Gate). Так обучение
-- показывает то, что игрок увидит через минуту, и правка модели доезжает
-- до слайда сама. Где модели нет — крупная иконка из Icons.
--
-- Показ один раз: флаг options.tutorialDone едет в профиль тем же путём,
-- что громкость (ClientOptions.set → SetOption). Из настроек открывается
-- снова кнопкой HOW TO PLAY.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Audio = require(ReplicatedStorage.Shared.Audio)
local Burrow = require(ReplicatedStorage.Shared.Burrow)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local Thumb = require(script.Parent.Thumb)
local State = require(script.Parent.State)
local ClientOptions = require(script.Parent.Parent.Options)
local create = Widgets.create

local Tutorial = {}

local FOV = 40
local SPIN = 0.12   -- оборотов в секунду

----------------------------------------------------------------
-- Слайды
----------------------------------------------------------------
-- picture: "burrow" | "seed" | "plant" | "bike" | "bat" | "gate" | имя иконки
local SLIDES = {
	{
		title = "DIG UP SEEDS", glyph = "shovel", accent = Theme.color.shop, picture = "burrow",
		head = "Find a burrow, hold E",
		text = "Run out through the gate into the zones. Glowing burrows hide seeds — hold E to dig one up. The glow color tells the rarity, the size of the burrow — how big the plant will grow!",
	},
	{
		title = "BRING IT HOME", glyph = "timer", accent = Theme.color.speed, picture = "seed",
		head = "Run back before it sprouts!",
		text = "A seed starts growing in your hands right away — vines climb up your body as time runs out. Cross the base gate to keep it. Too slow? It grows on top of you and you're done for.",
	},
	{
		title = "PLANT & EARN", glyph = "seed", accent = Theme.color.growing, picture = "plant",
		head = "Plant it in your garden",
		text = "Aim at your garden and click (or press F). Every plant pays money each second. Collect ripe plants and sell them at the SELL kiosk. Buy more garden slots to earn more!",
	},
	{
		title = "GET FASTER", glyph = "speed", accent = Theme.tone.bike, picture = "lift",
		head = "Squat to get faster",
		text = "Deeper zones need more speed to bring a seed back in time. Hold your lift anywhere on the base (not in your garden) and stand still — you squat and SPEED POINTS tick up, even while you're away. Better lifts at the LIFT SHOP, and trails from the TRAIL SHOP multiply it.",
	},
	{
		title = "GEAR UP", glyph = "bat", accent = Theme.tone.bat, picture = "bat",
		head = "Whack other players",
		text = "Your bat knocks players away — upgrade it at the GEAR SHOP for more reach. Gadgets too: slow ray, glue trap, taser, grapple, invisibility cloak, thunder staff and time stop. Each gadget costs money AND one plant of a certain kind — grow it, then bring it.",
	},
	{
		title = "STEAL & DEFEND", glyph = "lock", accent = Theme.color.danger, picture = "gate",
		head = "Rob gardens. Lock yours.",
		text = "Walk into an open garden and grab a ripe plant — carry it home to keep it. Stand on the button in your garden to switch on the laser gate: it fries thieves for 90 seconds. Come back and lock it again!",
	},
	{
		title = "MORE TO FIND", glyph = "index", accent = Theme.color.index, picture = "daily",
		head = "Rewards, Index, secrets",
		text = "Claim a reward every day. Fill the INDEX with plants from all 10 zones. Any burrow can hide glowing mutations worth up to x25 — and SECRET plants nobody has seen yet.",
	},
}

----------------------------------------------------------------
-- Картинки
----------------------------------------------------------------
-- Коробка по МИРОВЫМ осям по деталям: коробка модели идёт за пивотом,
-- а мелочь и почти прозрачное в кадр не берутся (тот же приём, что у Thumb).
local function bounds(model: Model): (Vector3, Vector3)
	local mn, mx
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.6 and math.max(d.Size.X, d.Size.Y, d.Size.Z) >= 1.5 then
			local cf, h = d.CFrame, d.Size / 2
			for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
				local c = cf:PointToWorldSpace(Vector3.new(sx * h.X, sy * h.Y, sz * h.Z))
				mn = mn and Vector3.new(math.min(mn.X, c.X), math.min(mn.Y, c.Y), math.min(mn.Z, c.Z)) or c
				mx = mx and Vector3.new(math.max(mx.X, c.X), math.max(mx.Y, c.Y), math.max(mx.Z, c.Z)) or c
			end end end
		end
	end
	if not mn then return Vector3.zero, Vector3.one end
	return (mn + mx) / 2, mx - mn
end

local live: { [ViewportFrame]: any } = {}

-- Своя сцена, а не Thumb.fromModel: у норы камера должна смотреть сверху,
-- иначе кратер с пятнадцати градусов читается плоским блином.
local function scene(parent: Instance, model: Model, elev: number, fit: number?): ViewportFrame
	local vp = create("ViewportFrame", {
		Name = "Scene", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(200, 205, 220), LightColor = Color3.fromRGB(255, 252, 244),
		LightDirection = Vector3.new(-0.5, -1, -0.4), ZIndex = 3, Parent = parent,
	})
	local world = Instance.new("WorldModel")
	world.Parent = vp
	model.Parent = world
	local at, size = bounds(model)
	local big = math.max(size.X, size.Y, size.Z, 1)
	local dist = (big * 0.5) / math.tan(math.rad(FOV / 2)) * (fit or 1.15)
	local cam = Instance.new("Camera")
	cam.FieldOfView = FOV
	cam.Parent = vp
	vp.CurrentCamera = cam
	live[vp] = { cam = cam, at = at, dist = dist, elev = math.rad(elev) }
	return vp
end

local function bigIcon(parent: Instance, name: string)
	local icon = Icons.get(name)
	if not icon then return end
	create("ImageLabel", {
		Name = "Icon", Image = icon.id, ImageColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromScale(0.62, 0.62),
		Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3, Parent = parent,
	})
end

local function cleanClone(src: Instance): Model
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("BillboardGui") or d:IsA("ProximityPrompt")
			or d:IsA("Sound") or d:IsA("Constraint") or d:IsA("Beam") or d:IsA("ParticleEmitter") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	return m
end

local function picture(parent: Instance, kind: string)
	if kind == "burrow" then
		local ok, m = pcall(Burrow.build, 12, 7, nil, true, "default")
		if ok and m then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("Beam") or d:IsA("ParticleEmitter") then d:Destroy() end
			end
			scene(parent, m, 44, 1.05)
			return
		end
		bigIcon(parent, "shovel")
	elseif kind == "seed" or kind == "plant" then
		local vp = Thumb.make(parent, 1, 1, kind, { spin = true, zIndex = 3 })
		if not vp then bigIcon(parent, kind == "seed" and "seed" or "leaf") end
	elseif kind == "lift" then
		local folder = ReplicatedStorage:FindFirstChild("LiftMeshes")
		-- стартовый дубовый гриф: он у новичка в слотах с первой секунды
		local src = folder and (folder:FindFirstChild("tree") or folder:FindFirstChild("pots"))
		if src then
			scene(parent, cleanClone(src), 16)
		else
			bigIcon(parent, "lift")
		end
	elseif kind == "bat" then
		local folder = ReplicatedStorage:FindFirstChild("GearMeshes")
		local src = folder and folder:FindFirstChild("bat0")
		if src then
			local m = cleanClone(src)
			-- бита стоймя: шаблон лежит вдоль своей оси, ставим его как в руке
			m:PivotTo(CFrame.new() * CFrame.Angles(0, 0, math.rad(20)))
			scene(parent, m, 12)
		else
			bigIcon(parent, "bat")
		end
	elseif kind == "gate" then
		local plots = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Plots")
		local plot = plots and plots:FindFirstChild("Plot1")
		local gate = plot and plot:FindFirstChild("Gate")
		if gate then
			local m = cleanClone(gate)
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then
					if d.Name == "Field" then d:Destroy()
					elseif d.Name == "Bar" then d.Transparency = 0.05 end
				end
			end
			scene(parent, m, 14, 1.18)
		else
			bigIcon(parent, "lock")
		end
	else
		bigIcon(parent, kind)
	end
end

----------------------------------------------------------------
-- Окно
----------------------------------------------------------------
local built = false
local overlay: Frame
local panel: Frame
local header: Frame
local well: Frame?
local stepLabel: TextLabel
local tile: Frame
local stage: Frame
local headLabel: TextLabel
local textLabel: TextLabel
local backBtn: TextButton
local nextBtn: TextButton
local dots: { Frame } = {}
local pictures: { [number]: boolean } = {}
local current = 1
local spinConn: RBXScriptConnection?

local function spin()
	local t = os.clock()
	for vp, s in pairs(live) do
		if not vp.Parent then
			live[vp] = nil
		else
			local a = t * SPIN * math.pi * 2
			local eye = s.at + Vector3.new(math.cos(a) * math.cos(s.elev), math.sin(s.elev), math.sin(a) * math.cos(s.elev)) * s.dist
			s.cam.CFrame = CFrame.lookAt(eye, s.at)
		end
	end
end

local function show(index: number)
	current = math.clamp(index, 1, #SLIDES)
	local s = SLIDES[current]
	header.BackgroundColor3 = s.accent
	tile.BackgroundColor3 = s.accent
	if well then well:Destroy() end
	well = Widgets.inset({
		Name = "Well", Glyph = s.glyph, MaxTextSize = 30, IconColor = Theme.color.onColor,
		Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(12, 10), ZIndex = 2, Parent = header,
	})
	local title = header:FindFirstChild("Title") :: TextLabel
	title.Text = s.title
	stepLabel.Text = ("%d / %d"):format(current, #SLIDES)
	headLabel.Text = s.head
	textLabel.Text = s.text
	-- картинка строится один раз и дальше только показывается
	for _, kid in ipairs(stage:GetChildren()) do
		if kid:IsA("GuiObject") then kid.Visible = kid.Name == "Slide" .. current end
	end
	if not pictures[current] then
		pictures[current] = true
		local holder = create("Frame", {
			Name = "Slide" .. current, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3, Parent = stage,
		})
		local ok, err = pcall(picture, holder, s.picture)
		if not ok then
			warn("[Tutorial] картинка " .. tostring(s.picture) .. ": " .. tostring(err))
			bigIcon(holder, s.glyph)
		end
	end
	for i, d in ipairs(dots) do
		d.BackgroundColor3 = (i == current) and s.accent or Theme.color.panelDeep
	end
	backBtn.Visible = current > 1
	local last = current == #SLIDES
	nextBtn.Text = last and "LET'S GO!" or "NEXT"
	nextBtn.BackgroundColor3 = last and Theme.color.shop or s.accent
end

local function finish()
	if not overlay.Visible then return end
	overlay.Visible = false
	if spinConn then spinConn:Disconnect(); spinConn = nil end
	Audio.play("ui_close")
	-- флаг едет в профиль тем же путём, что громкость
	if ClientOptions.get("tutorialDone") ~= true then
		ClientOptions.set("tutorialDone", true)
	end
end

local function step(delta: number)
	local target = current + delta
	if target > #SLIDES then
		finish()
		return
	end
	if target < 1 then return end
	Audio.play("ui_click")
	show(target)
end

local function build(gui: ScreenGui)
	if built then return end
	built = true
	overlay = create("Frame", {
		Name = "Tutorial", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.color.ink,
		BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = false, Active = true,
		ZIndex = 30, Parent = gui,
	})
	panel = Widgets.studs({
		Name = "Panel", Size = UDim2.fromScale(0.74, 0.76), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 31, Parent = overlay,
	})
	Widgets.outline(3).Parent = panel
	create("UISizeConstraint", { MinSize = Vector2.new(470, 300), MaxSize = Vector2.new(900, 540), Parent = panel })
	local pop = create("UIScale", { Scale = 1, Parent = panel })

	header = Widgets.header({
		Name = "Header", Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = Theme.color.shop, ZIndex = 32, Parent = panel,
	})
	Widgets.label({
		Name = "Title", Text = "", Size = UDim2.new(1, -230, 1, -6), Position = UDim2.fromOffset(62, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 36,
		TextColor3 = Theme.color.onColor, ZIndex = 33, Parent = header,
	})
	stepLabel = Widgets.label({
		Name = "Step", Text = "", Size = UDim2.fromOffset(90, 30), Position = UDim2.new(1, -66, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5), TextXAlignment = Enum.TextXAlignment.Right,
		TextScaled = true, MaxTextSize = 22, TextColor3 = Theme.color.onColor, ZIndex = 33, Parent = header,
	})
	local close = Widgets.button({
		Name = "Close", Text = "X", Size = UDim2.fromOffset(48, 42),
		Position = UDim2.new(1, -8, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
		MaxTextSize = 28, Accent = Theme.color.danger, ZIndex = 33, Parent = header,
	})
	close.Activated:Connect(finish)

	local body = create("Frame", {
		Name = "Inner", Size = UDim2.new(1, -24, 1, -140), Position = UDim2.fromOffset(12, 70),
		BackgroundTransparency = 1, ZIndex = 32, Parent = panel,
	})
	tile = Widgets.tile({
		Name = "Picture", Size = UDim2.new(0.45, -8, 1, 0), BackgroundColor3 = Theme.color.shop, ZIndex = 32, Parent = body,
	})
	stage = create("Frame", {
		Name = "Stage", Size = UDim2.new(1, -16, 1, -16), Position = UDim2.fromOffset(8, 8),
		BackgroundTransparency = 1, ZIndex = 33, Parent = tile,
	})
	local textCol = create("Frame", {
		Name = "Text", Size = UDim2.new(0.55, -8, 1, 0), Position = UDim2.new(0.45, 8, 0, 0),
		BackgroundTransparency = 1, ZIndex = 32, Parent = body,
	})
	headLabel = Widgets.label({
		Name = "Head", Text = "", Size = UDim2.new(1, 0, 0, 48), Position = UDim2.fromOffset(0, 2),
		TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, MaxTextSize = 34,
		TextWrapped = true, ZIndex = 33, Parent = textCol,
	})
	textLabel = Widgets.label({
		Name = "Body", Text = "", Size = UDim2.new(1, 0, 1, -62), Position = UDim2.fromOffset(0, 58),
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextScaled = true, MaxTextSize = 25, TextWrapped = true, LineHeight = 1.12,
		TextColor3 = Theme.color.text, ZIndex = 33, Parent = textCol,
	})

	local footer = create("Frame", {
		Name = "Footer", Size = UDim2.new(1, -24, 0, 50), Position = UDim2.new(0, 12, 1, -60),
		BackgroundTransparency = 1, ZIndex = 32, Parent = panel,
	})
	backBtn = Widgets.button({
		Name = "Back", Text = "BACK", Size = UDim2.fromOffset(130, 48), Position = UDim2.fromOffset(0, 0),
		MaxTextSize = 22, Accent = Theme.color.settings, ZIndex = 33, Parent = footer,
	})
	backBtn.Activated:Connect(function() step(-1) end)
	nextBtn = Widgets.button({
		Name = "Next", Text = "NEXT", Size = UDim2.fromOffset(170, 48), Position = UDim2.new(1, 0, 0, 0),
		AnchorPoint = Vector2.new(1, 0), MaxTextSize = 22, Accent = Theme.color.shop, ZIndex = 33, Parent = footer,
	})
	nextBtn.Activated:Connect(function() step(1) end)
	local dotRow = create("Frame", {
		Name = "Dots", Size = UDim2.new(1, -320, 1, 0), Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 33, Parent = footer,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
			HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i = 1, #SLIDES do
		local d = Widgets.card({
			Name = "Dot" .. i, LayoutOrder = i, Size = UDim2.fromOffset(16, 16),
			BackgroundColor3 = Theme.color.panelDeep, Outline = 2, Radius = 5, ZIndex = 34, Parent = dotRow,
		})
		local hit = create("TextButton", {
			Text = "", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 35, Parent = d,
		})
		hit.Activated:Connect(function() if i ~= current then Audio.play("ui_click"); show(i) end end)
		dots[i] = d
	end

	-- Свайп по окну: начало и конец через UserInputService, потому что
	-- нажатие на кнопку внутри окна тоже начинается на окне; сдвиг короче
	-- шестидесяти пикселей — это клик, не свайп. Стрелки — то же.
	local startX: number? = nil
	local startY: number? = nil
	local function inside(pos: Vector3): boolean
		local p, s = panel.AbsolutePosition, panel.AbsoluteSize
		return pos.X >= p.X and pos.X <= p.X + s.X and pos.Y >= p.Y and pos.Y <= p.Y + s.Y
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if not overlay.Visible then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			if inside(input.Position) then startX, startY = input.Position.X, input.Position.Y end
		elseif input.UserInputType == Enum.UserInputType.Keyboard and not processed then
			if input.KeyCode == Enum.KeyCode.Right or input.KeyCode == Enum.KeyCode.D then step(1)
			elseif input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.A then step(-1) end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if not overlay.Visible or not startX then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			local dx, dy = input.Position.X - startX, input.Position.Y - (startY or 0)
			startX, startY = nil, nil
			if math.abs(dx) > 60 and math.abs(dx) > math.abs(dy) * 1.5 then
				step(dx < 0 and 1 or -1)
			end
		end
	end)

	Tutorial.pop = pop
end

function Tutorial.show(index: number?)
	if not built then return end
	show(index or 1)
	overlay.Visible = true
	Audio.play("ui_open")
	if not spinConn then spinConn = RunService.RenderStepped:Connect(function()
		local ok, err = pcall(spin)
		if not ok then warn("[Tutorial] " .. tostring(err)) end
	end) end
	local pop = Tutorial.pop
	if pop then
		pop.Scale = 0.86
		TweenService:Create(pop, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

function Tutorial.hide()
	if built then finish() end
end

function Tutorial.isOpen(): boolean
	return built and overlay.Visible
end

-- Автопоказ: первый слепок профиля без флага tutorialDone — раз за сессию.
function Tutorial.start(gui: ScreenGui)
	build(gui)
	local decided = false
	local function consider(snap)
		if decided then return end
		local opts = snap and snap.options
		if type(opts) ~= "table" then return end   -- профиль ещё не приехал
		decided = true
		if opts.tutorialDone == true then return end
		-- секунда, чтобы мир под окном успел появиться
		task.delay(1.2, function()
			if Players.LocalPlayer.Parent then Tutorial.show(1) end
		end)
	end
	consider(State.get())
	State.changed:Connect(consider)
end

return Tutorial
