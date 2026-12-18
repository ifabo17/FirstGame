--!strict
-- QC mini-game UI. The needle is drawn from the server's start time; the client only sends "tap".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ui = require(script.Parent.Parent.Ui)
local Notifications = require(script.Parent.NotificationController)
local Remotes = require(Shared:WaitForChild("Remotes"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local FactoryLayout = require(Shared:WaitForChild("FactoryLayout"))

local M = {}

function M.Init(gui: ScreenGui)
	local qc = EconomyConfig.Qc
	local panel = Ui.frame(gui, "QcPanel", UDim2.fromScale(0.5, 0), UDim2.fromScale(0.5, 0.78), Vector2.new(0.5, 1), Color3.fromRGB(30, 34, 44), 0.1)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.Visible = false
	local sc = Instance.new("UISizeConstraint")
	sc.MinSize = Vector2.new(280, 0)
	sc.MaxSize = Vector2.new(480, math.huge)
	sc.Parent = panel
	Ui.addScale(panel)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = panel

	local title = Ui.label(panel, "Title", "Quality check: tap in the green!", UDim2.new(1, 0, 0, 24), UDim2.new(), 18)
	title.LayoutOrder = 1
	local bar = Ui.frame(panel, "Bar", UDim2.new(1, 0, 0, 30), UDim2.new(), Vector2.zero, Color3.fromRGB(150, 70, 70))
	bar.LayoutOrder = 2
	local yellow = Ui.frame(bar, "Yellow", UDim2.fromScale(qc.YellowHalfWidth * 2, 1), UDim2.fromScale(qc.GreenCenter, 0), Vector2.new(0.5, 0), Color3.fromHex("#FFD447"))
	local green = Ui.frame(yellow, "Green", UDim2.fromScale(qc.GreenHalfWidth / qc.YellowHalfWidth, 1), UDim2.fromScale(0.5, 0), Vector2.new(0.5, 0), Color3.fromHex("#72E56C"))
	local needle = Ui.frame(bar, "Needle", UDim2.new(0, 6, 1, 8), UDim2.fromScale(0, 0.5), Vector2.new(0.5, 0.5), Color3.new(1, 1, 1))
	needle.ZIndex = 5
	local tap = Ui.button(panel, "Tap", "TAP", UDim2.new(1, 0, 0, 64), UDim2.new(), Vector2.zero, Color3.fromHex("#2E9E57"))
	tap.LayoutOrder = 3
	tap.TextSize = 28
	green.ZIndex = 2

	local currentId: string? = nil
	local startedAt = 0
	local conn: RBXScriptConnection? = nil

	local function hide()
		panel.Visible = false
		currentId = nil
		if conn then
			conn:Disconnect()
			conn = nil
		end
	end

	Remotes.get("QcStart").OnClientEvent:Connect(function(id: any, serverStart: any, _timeout: any)
		if type(id) ~= "string" or type(serverStart) ~= "number" then
			return
		end
		currentId = id
		startedAt = serverStart
		panel.Visible = true
		tap.Active = true
		if conn then
			conn:Disconnect()
		end
		conn = RunService.RenderStepped:Connect(function()
			local elapsed = workspace:GetServerTimeNow() - startedAt
			needle.Position = UDim2.fromScale(FactoryLayout.needlePosition(elapsed), 0.5)
		end)
	end)

	tap.Activated:Connect(function()
		local id = currentId
		if id and tap.Active then
			tap.Active = false
			Remotes.get("QcTap"):FireServer(id, workspace:GetServerTimeNow())
		end
	end)

	Remotes.get("QcResult").OnClientEvent:Connect(function(_id: any, quality: any, mult: any)
		hide()
		if type(quality) == "string" and type(mult) == "number" then
			Notifications.Show(if quality == "Standard" then "info" else "success", ("%s quality (x%.2f)"):format(quality, mult))
		end
	end)
end

return M
