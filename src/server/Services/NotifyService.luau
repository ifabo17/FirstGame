--!strict
local Remotes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Remotes"))

local remote: RemoteEvent
local M = {}

function M.Init()
	remote = Remotes.get("Notify")
end

-- kind: "info" | "success" | "error"
function M.Send(player: Player, kind: string, text: string)
	if player.Parent then
		remote:FireClient(player, kind, text)
	end
end

return M
