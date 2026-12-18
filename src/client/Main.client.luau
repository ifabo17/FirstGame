--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Ui = require(script.Parent.Ui)
local ClientState = require(script.Parent.ClientState)
local Controllers = script.Parent:WaitForChild("Controllers")

local gui = Instance.new("ScreenGui")
gui.Name = "MainHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

Ui.watchViewport()
require(Controllers.NotificationController).Init(gui)
require(Controllers.HudController).Init(gui)
require(Controllers.RecipeController).Init(gui)
require(Controllers.QcController).Init(gui)
require(Controllers.ConveyorController).Init()
require(Controllers.MachineFxController).Init()

Remotes.get("StateUpdate").OnClientEvent:Connect(function(snap: any)
	if type(snap) == "table" then
		ClientState.set(snap)
	end
end)
Remotes.get("RequestState"):FireServer()
