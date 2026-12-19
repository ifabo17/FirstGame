--!strict
-- Quality scan feedback. The scan is automatic (no clicking); the client only shows the result toast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Notifications = require(script.Parent.NotificationController)
local Remotes = require(Shared:WaitForChild("Remotes"))

local M = {}

function M.Init(_gui: ScreenGui)
	Remotes.get("QcResult").OnClientEvent:Connect(function(_id: any, quality: any, mult: any)
		if type(quality) == "string" and type(mult) == "number" then
			Notifications.Show(if quality == "Standard" then "info" else "success", ("%s quality (x%.2f)"):format(quality, mult))
		end
	end)
end

return M
