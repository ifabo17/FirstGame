--!strict
-- Remote names (single source). Server creates them at boot; client waits for them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Names = {
	-- client -> server
	ClientToServer = { "StartAssembly", "QcTap", "SkipTutorial", "RequestState" },
	-- server -> client
	ServerToClient = { "StateUpdate", "Notify", "ConveyorMove", "ConveyorRemove", "QcStart", "QcResult" },
}

local M = {}
M.Names = Names

local function folder(): Folder
	return ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

-- Server only.
function M.create()
	assert(RunService:IsServer(), "Remotes.create is server only")
	local f = Instance.new("Folder")
	f.Name = "Remotes"
	for _, list in { Names.ClientToServer, Names.ServerToClient } do
		for _, name in list do
			local r = Instance.new("RemoteEvent")
			r.Name = name
			r.Parent = f
		end
	end
	f.Parent = ReplicatedStorage
end

function M.get(name: string): RemoteEvent
	return folder():WaitForChild(name) :: RemoteEvent
end

return M
