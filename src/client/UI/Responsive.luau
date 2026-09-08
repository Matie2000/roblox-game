--!strict
-- One scale factor for the whole HUD, recomputed when the viewport changes.
-- Each cluster keeps its own UIScale so it grows around its own anchor.

local Responsive = {}

local BASE = Vector2.new(1280, 720)
local MIN_SCALE, MAX_SCALE = 0.55, 1.35

local scales: { UIScale } = {}

local function factorFor(viewport: Vector2): number
	local byWidth = viewport.X / BASE.X
	local byHeight = viewport.Y / BASE.Y
	-- Phones are narrow but not short: take the smaller axis so nothing overflows.
	local raw = math.min(byWidth, byHeight)
	-- Portrait phones get an extra nudge up: pure min() makes buttons unreadably small.
	if viewport.X < viewport.Y then
		raw = math.max(raw, byWidth * 0.9)
	end
	return math.clamp(raw, MIN_SCALE, MAX_SCALE)
end

function Responsive.attach(parent: GuiObject): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = parent
	table.insert(scales, scale)
	return scale
end

function Responsive.start(gui: ScreenGui)
	local camera = workspace.CurrentCamera
	local function apply()
		local viewport = camera and camera.ViewportSize or BASE
		local f = factorFor(viewport)
		for _, s in ipairs(scales) do
			if s.Parent then
				s.Scale = f
			end
		end
	end
	apply()
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(apply)
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		camera = workspace.CurrentCamera
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(apply)
		end
		apply()
	end)
end

return Responsive
