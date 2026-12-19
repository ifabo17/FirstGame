--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

print("[BF] client starting")

-- Diagnostics banner: shows build tag and any boot error (server or client) in red, so failures are visible.
local diag = Instance.new("ScreenGui")
diag.Name = "BFDiagnostics"
diag.ResetOnSpawn = false
diag.DisplayOrder = 100
diag.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local banner = Instance.new("TextLabel")
banner.Size = UDim2.new(1, 0, 0, 22)
banner.Position = UDim2.new(0, 0, 1, -22)
banner.BackgroundColor3 = Color3.fromRGB(30, 34, 44)
banner.BackgroundTransparency = 0.3
banner.TextColor3 = Color3.new(1, 1, 1)
banner.TextSize = 14
banner.Font = Enum.Font.GothamBold
banner.TextXAlignment = Enum.TextXAlignment.Left
banner.TextWrapped = true
banner.Text = " Brainrot Factory M1 (diag build): client starting..."
banner.Parent = diag
local clientErrors: { string } = {}
local function refreshBanner()
	local serverErr = ReplicatedStorage:GetAttribute("BootError")
	local all = table.clone(clientErrors)
	if type(serverErr) == "string" and serverErr ~= "" then
		table.insert(all, "SERVER " .. serverErr)
	end
	if #all > 0 then
		banner.BackgroundColor3 = Color3.fromRGB(170, 40, 40)
		banner.BackgroundTransparency = 0
		banner.Size = UDim2.new(1, 0, 0, 60)
		banner.Position = UDim2.new(0, 0, 1, -60)
		banner.Text = " ERROR: " .. table.concat(all, " | ")
	end
end
ReplicatedStorage:GetAttributeChangedSignal("BootError"):Connect(refreshBanner)
local function step(name: string, fn: () -> ())
	local ok, err = (xpcall :: any)(fn, function(e: any)
		return tostring(e) .. "\n" .. debug.traceback()
	end)
	if not ok then
		warn(("[BF] client step '%s' FAILED: %s"):format(name, tostring(err)))
		table.insert(clientErrors, ("%s: %s"):format(name, (tostring(err):split("\n"))[1]))
		refreshBanner()
	end
end

local Remotes: any, Ui: any, ClientState: any, Controllers: any
local gui = Instance.new("ScreenGui")
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Name = "MainHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

step("require", function()
	Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
	Ui = require(script.Parent.Ui)
	ClientState = require(script.Parent.ClientState)
	Controllers = script.Parent:WaitForChild("Controllers")
end)
if not Remotes or not Ui or not ClientState or not Controllers then
	return
end

step("Ui.watchViewport", function() Ui.watchViewport() end)
step("Notification", function() require(script.Parent.Controllers.NotificationController).Init(gui) end)
step("Hud", function() require(script.Parent.Controllers.HudController).Init(gui) end)
step("Recipe", function() require(script.Parent.Controllers.RecipeController).Init(gui) end)
step("Qc", function() require(script.Parent.Controllers.QcController).Init(gui) end)
step("Conveyor", function() require(script.Parent.Controllers.ConveyorController).Init() end)
step("MachineFx", function() require(script.Parent.Controllers.MachineFxController).Init() end)

Remotes.get("StateUpdate").OnClientEvent:Connect(function(snap: any)
	if type(snap) == "table" then
		ClientState.set(snap)
	end
end)
Remotes.get("RequestState"):FireServer()
if #clientErrors == 0 then
	banner.Text = " Brainrot Factory M1 (diag build): client OK, waiting for server state..."
end
ClientState.onChanged(function()
	if #clientErrors == 0 then
		banner.Text = " Brainrot Factory M1 (diag build): connected"
	end
end)
print("[BF] client booted; errors:", #clientErrors)
