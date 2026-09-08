--!strict
-- Every remote in one place. The server builds them, the client waits for
-- them. Nothing anywhere else calls Instance.new on a RemoteEvent, so the
-- full network surface of the game is this list.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EVENTS = {
	"ProfileChanged",   -- server -> client: money, speed tier, slots
	"GardenChanged",    -- server -> client: what is growing and what is mature
	"CarryChanged",     -- server -> client: the seed in your hands, or nil
	"DigProgress",      -- server -> client: 0..1 while digging
	"Notify",           -- server -> client: one line of feedback
}

local FUNCTIONS = {
	"BeginDig",         -- client -> server: I want to dig this spot
	"CancelDig",
	"PlantSeed",        -- client -> server: put what I carry into this tier
	"CollectPlant",     -- client -> server: take a mature plant to storage
}

local Net = {}
local folder: Folder

local function build(): Folder
	local f = Instance.new("Folder")
	f.Name = "Net"
	for _, name in ipairs(EVENTS) do
		local e = Instance.new("RemoteEvent")
		e.Name = name
		e.Parent = f
	end
	for _, name in ipairs(FUNCTIONS) do
		local e = Instance.new("RemoteFunction")
		e.Name = name
		e.Parent = f
	end
	f.Parent = ReplicatedStorage
	return f
end

function Net.init(): Folder
	if not folder then
		folder = (ReplicatedStorage:FindFirstChild("Net") :: Folder?) or build()
	end
	return folder
end

function Net.event(name: string): RemoteEvent
	local f = RunService:IsServer() and Net.init() or ReplicatedStorage:WaitForChild("Net", 30)
	return f:WaitForChild(name, 20) :: RemoteEvent
end

function Net.fn(name: string): RemoteFunction
	local f = RunService:IsServer() and Net.init() or ReplicatedStorage:WaitForChild("Net", 30)
	return f:WaitForChild(name, 20) :: RemoteFunction
end

return Net
