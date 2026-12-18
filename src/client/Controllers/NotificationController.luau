--!strict
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Ui = require(script.Parent.Parent.Ui)
local Remotes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Remotes"))

local COLORS = {
	info = Color3.fromRGB(50, 90, 160),
	success = Color3.fromRGB(40, 140, 80),
	error = Color3.fromRGB(170, 60, 60),
}

local holder: Frame

local M = {}

function M.Show(kind: string, text: string)
	local t = Ui.frame(holder, "Toast", UDim2.new(1, 0, 0, 40), UDim2.new(), Vector2.zero, COLORS[kind] or COLORS.info, 0.1)
	local l = Ui.label(t, "Text", text, UDim2.fromScale(1, 1), UDim2.new(), 18)
	l.TextXAlignment = Enum.TextXAlignment.Center
	task.delay(2.5, function()
		if t.Parent then
			local info = TweenInfo.new(0.5)
			TweenService:Create(t, info, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(l, info, { TextTransparency = 1 }):Play()
		end
	end)
	Debris:AddItem(t, 3.2)
end

function M.Init(gui: ScreenGui)
	holder = Ui.frame(gui, "Toasts", UDim2.fromScale(0.4, 0.3), UDim2.fromScale(0.5, 0.15), Vector2.new(0.5, 0), Color3.new(), 1)
	local c = holder:FindFirstChildOfClass("UICorner")
	if c then
		c:Destroy()
	end
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = holder
	local sz = Instance.new("UISizeConstraint")
	sz.MinSize = Vector2.new(260, 0)
	sz.MaxSize = Vector2.new(520, math.huge)
	sz.Parent = holder
	Ui.addScale(holder)
	Remotes.get("Notify").OnClientEvent:Connect(function(kind: any, text: any)
		if type(kind) == "string" and type(text) == "string" then
			M.Show(kind, text)
		end
	end)
end

return M
