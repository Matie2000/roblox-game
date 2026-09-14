--!nocheck
-- СЛЕПОК GUI: PlayerGui.Hud в Play (клиент) → JSON → StarterGui в Edit,
-- где screen_capture его видит (в игре он отдаёт пурпурный кадр).
-- Единственный способ ПОСМОТРЕТЬ живой HUD глазами: собрать его в Edit
-- нельзя (LocalPlayer нет, ремоуты не подняты), а снимок в Play пуст.
--
-- Порядок: скопировать ОДНИМ файлом в src/shared/GuiSnapTool.luau;
-- в Play на клиенте — `local T = require(RS.Shared.GuiSnapTool)`,
-- открыть нужную вкладку (`hud.OpenBook:Invoke("MENU", 2)`), затем
-- `_G.snaps.x = T.encode(hud, true)` (true — только видимое, иначе
-- сотни килобайт скрытых панелей); длинную строку отдавать кусками
-- по 70 000 символов, ДОБИВАЯ пробелами до 70 000, — короткий ответ
-- MCP вклеивает в контекст, длинный кладёт в файл; куски склеить
-- (см. scratchpad assemble.py: файл бывает и plain text, и JSON
-- [{type,text}]), положить в src/shared/GuiSnapData.luau как
-- `return { x = [==[…]==] }`; остановить Play; в Edit —
-- `require(clone(GuiSnapTool)).build(require(clone(GuiSnapData)).x,
-- "SnapPreview")`, screen_capture, потом StarterGui.SnapPreview:Destroy()
-- и оба файла удалить. Вьюпорты моделей не сериализуются: на их месте
-- зелёный кружок. Хотбар и панели считают позиции от вьюпорта Play
-- (1191×721 в окне Studio), в Edit они чуть съезжают — это не баг.
local M = {}
local HttpService = game:GetService("HttpService")

local function hex(c) return c:ToHex() end
local function udim2(u) return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset } end
local function v2(v) return { v.X, v.Y } end
local function seq(cs)
	local out = {}
	for _, k in ipairs(cs.Keypoints) do
		if typeof(k.Value) == "Color3" then out[#out + 1] = { k.Time, hex(k.Value) } else out[#out + 1] = { k.Time, k.Value } end
	end
	return out
end

local function encode(inst)
	local c = inst.ClassName
	local node = { c = c, n = inst.Name }
	local p = {}
	node.p = p
	if inst:IsA("GuiObject") then
		p.Size = udim2(inst.Size); p.Position = udim2(inst.Position); p.AnchorPoint = v2(inst.AnchorPoint)
		p.BackgroundColor3 = hex(inst.BackgroundColor3); p.BackgroundTransparency = inst.BackgroundTransparency
		p.ZIndex = inst.ZIndex; p.Visible = inst.Visible; p.ClipsDescendants = inst.ClipsDescendants
		p.LayoutOrder = inst.LayoutOrder; p.Rotation = inst.Rotation; p.AutomaticSize = inst.AutomaticSize.Name
		if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
			p.Text = inst.Text; p.TextColor3 = hex(inst.TextColor3); p.TextSize = inst.TextSize; p.TextScaled = inst.TextScaled
			p.Font = inst.Font.Name; p.TextXAlignment = inst.TextXAlignment.Name; p.TextYAlignment = inst.TextYAlignment.Name
			p.TextWrapped = inst.TextWrapped; p.RichText = inst.RichText; p.TextTransparency = inst.TextTransparency
			if inst:IsA("TextBox") then p.PlaceholderText = inst.PlaceholderText; p.PlaceholderColor3 = hex(inst.PlaceholderColor3) end
		elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
			p.Image = inst.Image; p.ImageColor3 = hex(inst.ImageColor3); p.ImageTransparency = inst.ImageTransparency
			p.ScaleType = inst.ScaleType.Name; p.TileSize = udim2(inst.TileSize)
		elseif inst:IsA("ScrollingFrame") then
			p.CanvasSize = udim2(inst.CanvasSize); p.ScrollBarThickness = inst.ScrollBarThickness
			p.AutomaticCanvasSize = inst.AutomaticCanvasSize.Name; p.ScrollBarImageColor3 = hex(inst.ScrollBarImageColor3)
		elseif inst:IsA("ViewportFrame") then
			node.c = "Frame"; node.vp = true
		end
	elseif c == "UICorner" then p.r = { inst.CornerRadius.Scale, inst.CornerRadius.Offset }
	elseif c == "UIStroke" then p.Color = hex(inst.Color); p.Thickness = inst.Thickness; p.Transparency = inst.Transparency; p.Mode = inst.ApplyStrokeMode.Name
	elseif c == "UIGradient" then p.Color = seq(inst.Color); p.Transparency = seq(inst.Transparency); p.Rotation = inst.Rotation; p.Offset = v2(inst.Offset)
	elseif c == "UIListLayout" then p.FillDirection = inst.FillDirection.Name; p.Padding = { inst.Padding.Scale, inst.Padding.Offset }; p.HorizontalAlignment = inst.HorizontalAlignment.Name; p.VerticalAlignment = inst.VerticalAlignment.Name; p.SortOrder = inst.SortOrder.Name
	elseif c == "UIGridLayout" then p.CellSize = udim2(inst.CellSize); p.CellPadding = udim2(inst.CellPadding); p.SortOrder = inst.SortOrder.Name; p.FillDirection = inst.FillDirection.Name; p.HorizontalAlignment = inst.HorizontalAlignment.Name; p.VerticalAlignment = inst.VerticalAlignment.Name; p.StartCorner = inst.StartCorner.Name
	elseif c == "UIPadding" then p.pad = { inst.PaddingTop.Scale, inst.PaddingTop.Offset, inst.PaddingBottom.Scale, inst.PaddingBottom.Offset, inst.PaddingLeft.Scale, inst.PaddingLeft.Offset, inst.PaddingRight.Scale, inst.PaddingRight.Offset }
	elseif c == "UIScale" then p.Scale = inst.Scale
	elseif c == "UISizeConstraint" then p.MinSize = v2(inst.MinSize); p.MaxSize = v2(inst.MaxSize)
	elseif c == "UITextSizeConstraint" then p.MinTextSize = inst.MinTextSize; p.MaxTextSize = inst.MaxTextSize
	elseif c == "UIAspectRatioConstraint" then p.AspectRatio = inst.AspectRatio; p.AspectType = inst.AspectType.Name; p.DominantAxis = inst.DominantAxis.Name
	elseif c == "ScreenGui" then p.IgnoreGuiInset = inst.IgnoreGuiInset; p.ZIndexBehavior = inst.ZIndexBehavior.Name; p.DisplayOrder = inst.DisplayOrder
	else
		return nil
	end
	if not node.vp then
		local kids = {}
		for _, ch in ipairs(inst:GetChildren()) do
			local e = encode(ch)
			if e then kids[#kids + 1] = e end
		end
		if #kids > 0 then node.k = kids end
	end
	return node
end

local function strip(node)
	if node.p and node.p.Visible == false then return nil end
	if node.k then
		local kids = {}
		for _, ch in ipairs(node.k) do
			local s = strip(ch)
			if s then kids[#kids + 1] = s end
		end
		node.k = #kids > 0 and kids or nil
	end
	return node
end

function M.encode(root, visibleOnly)
	local tree = encode(root)
	if visibleOnly then tree = strip(tree) end
	return HttpService:JSONEncode(tree)
end

M.build = function(json, name)
	local HttpService = game:GetService("HttpService")
	local tree = HttpService:JSONDecode(json)
	local function hex(h) return Color3.fromHex(h) end
	local function udim2(t) return UDim2.new(t[1], t[2], t[3], t[4]) end
	local function seqC(t)
		local kps = {}
		for _, k in ipairs(t) do kps[#kps + 1] = ColorSequenceKeypoint.new(k[1], hex(k[2])) end
		return ColorSequence.new(kps)
	end
	local function seqN(t)
		local kps = {}
		for _, k in ipairs(t) do kps[#kps + 1] = NumberSequenceKeypoint.new(k[1], k[2]) end
		return NumberSequence.new(kps)
	end
	local function build(node, parent)
		local inst = Instance.new(node.c)
		inst.Name = node.n or node.c
		local p = node.p or {}
		if inst:IsA("GuiObject") then
			inst.Size = udim2(p.Size); inst.Position = udim2(p.Position); inst.AnchorPoint = Vector2.new(p.AnchorPoint[1], p.AnchorPoint[2])
			inst.BackgroundColor3 = hex(p.BackgroundColor3); inst.BackgroundTransparency = p.BackgroundTransparency
			inst.BorderSizePixel = 0; inst.ZIndex = p.ZIndex; inst.Visible = p.Visible; inst.ClipsDescendants = p.ClipsDescendants
			inst.LayoutOrder = p.LayoutOrder; inst.Rotation = p.Rotation; inst.AutomaticSize = Enum.AutomaticSize[p.AutomaticSize]
			if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
				inst.Text = p.Text; inst.TextColor3 = hex(p.TextColor3); inst.TextSize = p.TextSize; inst.TextScaled = p.TextScaled
				inst.Font = Enum.Font[p.Font]; inst.TextXAlignment = Enum.TextXAlignment[p.TextXAlignment]; inst.TextYAlignment = Enum.TextYAlignment[p.TextYAlignment]
				inst.TextWrapped = p.TextWrapped; inst.RichText = p.RichText; inst.TextTransparency = p.TextTransparency
				if inst:IsA("TextBox") then inst.PlaceholderText = p.PlaceholderText; inst.PlaceholderColor3 = hex(p.PlaceholderColor3) end
			elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
				inst.Image = p.Image; inst.ImageColor3 = hex(p.ImageColor3); inst.ImageTransparency = p.ImageTransparency
				inst.ScaleType = Enum.ScaleType[p.ScaleType]; inst.TileSize = udim2(p.TileSize)
			elseif inst:IsA("ScrollingFrame") then
				inst.CanvasSize = udim2(p.CanvasSize); inst.ScrollBarThickness = p.ScrollBarThickness
				inst.AutomaticCanvasSize = Enum.AutomaticSize[p.AutomaticCanvasSize]; inst.ScrollBarImageColor3 = hex(p.ScrollBarImageColor3)
			end
			if node.vp then
				-- место модели: серый кружок вместо вьюпорта
				local m = Instance.new("Frame"); m.Size = UDim2.fromScale(0.5, 0.5); m.Position = UDim2.fromScale(0.5, 0.5); m.AnchorPoint = Vector2.new(0.5, 0.5)
				m.BackgroundColor3 = Color3.fromRGB(120, 200, 120); m.BackgroundTransparency = 0.35; m.BorderSizePixel = 0; m.Parent = inst
				local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = m
			end
		elseif node.c == "UICorner" then inst.CornerRadius = UDim.new(p.r[1], p.r[2])
		elseif node.c == "UIStroke" then inst.Color = hex(p.Color); inst.Thickness = p.Thickness; inst.Transparency = p.Transparency; inst.ApplyStrokeMode = Enum.ApplyStrokeMode[p.Mode]
		elseif node.c == "UIGradient" then inst.Color = seqC(p.Color); inst.Transparency = seqN(p.Transparency); inst.Rotation = p.Rotation; inst.Offset = Vector2.new(p.Offset[1], p.Offset[2])
		elseif node.c == "UIListLayout" then inst.FillDirection = Enum.FillDirection[p.FillDirection]; inst.Padding = UDim.new(p.Padding[1], p.Padding[2]); inst.HorizontalAlignment = Enum.HorizontalAlignment[p.HorizontalAlignment]; inst.VerticalAlignment = Enum.VerticalAlignment[p.VerticalAlignment]; inst.SortOrder = Enum.SortOrder[p.SortOrder]
		elseif node.c == "UIGridLayout" then inst.CellSize = udim2(p.CellSize); inst.CellPadding = udim2(p.CellPadding); inst.SortOrder = Enum.SortOrder[p.SortOrder]; inst.FillDirection = Enum.FillDirection[p.FillDirection]; inst.HorizontalAlignment = Enum.HorizontalAlignment[p.HorizontalAlignment]; inst.VerticalAlignment = Enum.VerticalAlignment[p.VerticalAlignment]; inst.StartCorner = Enum.StartCorner[p.StartCorner]
		elseif node.c == "UIPadding" then local t = p.pad; inst.PaddingTop = UDim.new(t[1], t[2]); inst.PaddingBottom = UDim.new(t[3], t[4]); inst.PaddingLeft = UDim.new(t[5], t[6]); inst.PaddingRight = UDim.new(t[7], t[8])
		elseif node.c == "UIScale" then inst.Scale = p.Scale
		elseif node.c == "UISizeConstraint" then inst.MinSize = Vector2.new(p.MinSize[1], p.MinSize[2]); inst.MaxSize = Vector2.new(p.MaxSize[1], p.MaxSize[2])
		elseif node.c == "UITextSizeConstraint" then inst.MinTextSize = p.MinTextSize; inst.MaxTextSize = p.MaxTextSize
		elseif node.c == "UIAspectRatioConstraint" then inst.AspectRatio = p.AspectRatio; inst.AspectType = Enum.AspectType[p.AspectType]; inst.DominantAxis = Enum.DominantAxis[p.DominantAxis]
		elseif node.c == "ScreenGui" then inst.IgnoreGuiInset = p.IgnoreGuiInset; inst.ZIndexBehavior = Enum.ZIndexBehavior[p.ZIndexBehavior]; inst.DisplayOrder = p.DisplayOrder
		end
		for _, ch in ipairs(node.k or {}) do build(ch, inst) end
		inst.Parent = parent
		return inst
	end
	local old = game.StarterGui:FindFirstChild(name); if old then old:Destroy() end
	local gui = build(tree, game.StarterGui)
	gui.Name = name
	return gui
end

return M
