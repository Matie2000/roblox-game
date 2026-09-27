--!strict
-- Анимации интерфейса (27 сентября 2026; владелец по кадру PS99: «навожусь
-- на иконку — она чуть увеличивается и вылазит вверх, снизу надпись, что
-- это; нажал — висит поднятая; каждая кнопочка при наведении чуть
-- меняется; лучи на карточках пусть медленно проворачиваются»).
--
--   Juice.hover(gui, opts)  наведение: подъём, масштаб, подпись, покачивание
--                           иконки; отдаёт ручку с :setActive(on)
--   Juice.spin(img, speed)  медленное вращение (лучи плиток)
--   Juice.idle(img, amp)    лёгкое покачивание иконки в покое
--   Juice.pop(gui)          открытие окна пружинкой
--
-- Масштаб — через свой UIScale «JuiceScale»: у кнопки в UIListLayout он
-- переложил бы соседей (раскладка берёт AbsoluteSize), поэтому hover
-- вешают только на то, что стоит вне раскладки (закладки книги стоят
-- в своих «слотах» ровно поэтому).

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)

local Juice = {}

local INK = Color3.fromRGB(34, 36, 48)

local function tween(obj: Instance, time: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
Juice.tween = tween

function Juice.scaleOf(gui: GuiObject): UIScale
	local s = gui:FindFirstChild("JuiceScale")
	if not s then
		s = Instance.new("UIScale")
		s.Name = "JuiceScale"
		s.Parent = gui
	end
	return s :: UIScale
end

-- стоит ли объект в раскладке: тогда масштаб двигал бы соседей
function Juice.inLayout(gui: GuiObject): boolean
	local p = gui.Parent
	return p ~= nil and p:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil
end

----------------------------------------------------------------
-- Подпись: белая пилюля с чёрной обводкой, тёмный текст — как таблички
-- «Exclusive Shop» у PS99. Живёт на общем слое поверх всего HUD
-- и ставится по абсолютным координатам цели: закладки лежат ниже страниц
-- по ZIndex, и подпись внутри них ушла бы под панель.
----------------------------------------------------------------
local layer: Frame? = nil
local tip: Frame? = nil
local tipText: TextLabel? = nil
local tipScale: UIScale? = nil
local tipOwner: GuiObject? = nil
local tipSide = "below"

-- наведение есть только у мыши: на телефоне подпись по тапу повисла бы
local function hasHover(): boolean
	return UserInputService.MouseEnabled
end

function Juice.attach(gui: ScreenGui)
	local f = Instance.new("Frame")
	f.Name = "JuiceLayer"
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundTransparency = 1
	f.Active = false
	f.ZIndex = 60
	f.Parent = gui
	layer = f

	local t = Instance.new("Frame")
	t.Name = "Tip"
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromOffset(0, 32)
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	t.BorderSizePixel = 0
	t.Visible = false
	t.ZIndex = 60
	t.Parent = f
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = t
	local s = Instance.new("UIStroke"); s.Color = INK; s.Thickness = 3; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = t
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 14); pad.PaddingRight = UDim.new(0, 14); pad.Parent = t
	local sc = Instance.new("UIScale"); sc.Parent = t
	local l = Instance.new("TextLabel")
	l.Name = "Text"
	l.AutomaticSize = Enum.AutomaticSize.X
	l.Size = UDim2.fromScale(0, 1)
	l.BackgroundTransparency = 1
	l.Font = Theme.font
	l.TextSize = 20
	l.TextColor3 = INK
	l.ZIndex = 61
	l.Parent = t
	tip, tipText, tipScale = t, l, sc
end

local function placeTip()
	local owner, t, lay = tipOwner, tip, layer
	if not (owner and t and lay) then return end
	if not owner.Parent or not owner.Visible then
		t.Visible = false
		tipOwner = nil
		return
	end
	local o = lay.AbsolutePosition
	local p, s = owner.AbsolutePosition - o, owner.AbsoluteSize
	if tipSide == "right" then
		t.AnchorPoint = Vector2.new(0, 0.5)
		t.Position = UDim2.fromOffset(p.X + s.X + 10, p.Y + s.Y / 2)
	elseif tipSide == "left" then
		t.AnchorPoint = Vector2.new(1, 0.5)
		t.Position = UDim2.fromOffset(p.X - 10, p.Y + s.Y / 2)
	elseif tipSide == "above" then
		t.AnchorPoint = Vector2.new(0.5, 1)
		t.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y - 8)
	else
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y + s.Y + 8)
	end
end

local function showTip(owner: GuiObject, text: string, side: string, k: number)
	local t, l, sc = tip, tipText, tipScale
	if not (t and l and sc) or text == "" then return end
	tipOwner, tipSide = owner, side
	l.Text = text
	t.Rotation = (side == "below" or side == "above") and -3 or 0
	placeTip()
	t.Visible = true
	sc.Scale = 0.55 * k
	tween(sc, 0.22, { Scale = k }, Enum.EasingStyle.Back)
end

local function hideTip(owner: GuiObject)
	if tipOwner ~= owner then return end
	tipOwner = nil
	if tip then tip.Visible = false end
end

----------------------------------------------------------------
-- Наведение
----------------------------------------------------------------
type HoverOpts = {
	tip: (string | () -> string)?,
	side: string?,       -- below / above / left / right
	lift: number?,       -- подъём при наведении, пиксели
	scale: number?,      -- масштаб при наведении
	activeLift: number?,
	activeScale: number?,
}

local handles = setmetatable({} :: { [GuiObject]: any }, { __mode = "k" })

function Juice.hover(gui: GuiObject, opts: HoverOpts?)
	local o: HoverOpts = opts or {}
	local existing = handles[gui]
	if existing then return existing end
	gui:SetAttribute("Juiced", true)
	local sc = Juice.scaleOf(gui)
	local base = gui.Position
	local state = { hover = false, active = false, down = false }
	-- иконка кнопки покачивается при наведении
	local icon = gui:FindFirstChild("Glyph") or gui:FindFirstChild("Icon")

	local function apply(quick: boolean?)
		local lift = (state.active and (o.activeLift or 0) or 0) + (state.hover and (o.lift or 0) or 0)
		local k = (state.active and (o.activeScale or 1) or 1) * (state.hover and (o.scale or 1.06) or 1) * (state.down and 0.93 or 1)
		local style = (state.hover or state.active) and Enum.EasingStyle.Back or Enum.EasingStyle.Quad
		local time = quick and 0.07 or 0.2
		tween(sc, time, { Scale = k }, style)
		tween(gui, time, { Position = base + UDim2.fromOffset(0, -lift) }, style)
	end

	local function tipText(): string
		local t = o.tip
		if type(t) == "function" then return t() end
		return t or ""
	end
	-- у закладки масштаб HUD снят с самой кнопки: подпись берёт тот же
	local function kOf(): number
		local h = gui.Size.Y.Offset
		if gui.Size.Y.Scale ~= 0 or h <= 0 then return 1 end
		return gui.AbsoluteSize.Y / (h * sc.Scale)
	end

	gui.MouseEnter:Connect(function()
		if not hasHover() then return end
		state.hover = true
		apply()
		if icon and icon:IsA("GuiObject") then
			local ic = icon :: GuiObject
			ic:SetAttribute("Busy", true)
			ic.Rotation = -14
			tween(ic, 0.55, { Rotation = 0 }, Enum.EasingStyle.Elastic)
			task.delay(0.6, function() ic:SetAttribute("Busy", nil) end)
		end
		if o.tip then showTip(gui, tipText(), o.side or "below", kOf()) end
	end)
	gui.MouseLeave:Connect(function()
		state.hover, state.down = false, false
		apply()
		hideTip(gui)
	end)
	if gui:IsA("GuiButton") then
		gui.MouseButton1Down:Connect(function() state.down = true; apply(true) end)
		gui.MouseButton1Up:Connect(function() state.down = false; apply(true) end)
		gui.Activated:Connect(function() hideTip(gui) end)
	end
	gui:GetPropertyChangedSignal("Visible"):Connect(function()
		if not gui.Visible then
			state.hover, state.down = false, false
			sc.Scale = (state.active and (o.activeScale or 1) or 1)
			gui.Position = base + UDim2.fromOffset(0, -(state.active and (o.activeLift or 0) or 0))
			hideTip(gui)
		end
	end)

	local handle = {
		setActive = function(_, on: boolean)
			if state.active == on then return end
			state.active = on
			apply()
		end,
		rebase = function(_, pos: UDim2)
			base = pos
			apply(true)
		end,
	}
	handles[gui] = handle
	return handle
end

----------------------------------------------------------------
-- Кадровые анимации: вращение лучей и покачивание иконок. Одна петля
-- на 30 Гц, по слабым ключам: снесённое уходит само.
----------------------------------------------------------------
local spins = setmetatable({} :: { [GuiObject]: number }, { __mode = "k" })
local idles = setmetatable({} :: { [GuiObject]: { number } }, { __mode = "k" })

function Juice.spin(gui: GuiObject, speed: number?)
	spins[gui] = speed or 10
end

function Juice.idle(gui: GuiObject, amp: number?)
	idles[gui] = { amp or 5, math.random() * 6.28 }
end

-- лучи в CanvasGroup: каждый поворот перерисовывает группу, поэтому
-- 20 Гц (глазу хватает при 9°/с), а в телефонном режиме (lite) — стоят
local Options: any = nil
pcall(function() Options = require(script.Parent.Parent.Options) end)
local function lite(): boolean
	local ok, v = pcall(function() return Options and Options.get("lite") end)
	return ok and v == true
end

local acc = 0
RunService.RenderStepped:Connect(function(dt)
	acc += dt
	if acc < 1 / 20 then return end
	acc = 0
	local now = os.clock()
	if not lite() then
		for g, speed in spins do
			if g.Parent then g.Rotation = (now * speed) % 360 end
		end
	end
	for g, a in idles do
		-- наведение крутит ту же иконку твином: пока он идёт, покой ждёт
		if g.Parent and not g:GetAttribute("Busy") then
			g.Rotation = math.sin(now * 1.7 + a[2]) * a[1]
		end
	end
	if tipOwner then placeTip() end
end)

-- Открытие окна: пружинка из 0.86
function Juice.pop(gui: GuiObject)
	local sc = Juice.scaleOf(gui)
	sc.Scale = 0.86
	tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end

return Juice
