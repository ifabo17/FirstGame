--!strict
-- Recipe picker opened by the terminal prompt: choose two materials, then Build.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local Remotes = require(Shared:WaitForChild("Remotes"))
local MaterialDefinitions = require(Shared:WaitForChild("MaterialDefinitions"))

local M = {}

function M.Init(gui: ScreenGui)
	local panel = Ui.frame(gui, "RecipePanel", UDim2.fromScale(0.5, 0), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), Color3.fromRGB(30, 34, 44), 0.05)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.Visible = false
	local sc = Instance.new("UISizeConstraint")
	sc.MinSize = Vector2.new(280, 0)
	sc.MaxSize = Vector2.new(460, math.huge)
	sc.Parent = panel
	Ui.addScale(panel)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = panel

	local title = Ui.label(panel, "Title", "Recipe Terminal: pick two materials", UDim2.new(1, 0, 0, 26), UDim2.new(), 20)
	title.LayoutOrder = 1
	local row = Instance.new("Frame")
	row.Name = "Buttons"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, Ui.MIN_BUTTON)
	row.LayoutOrder = 2
	row.Parent = panel
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.Padding = UDim.new(0, 8)
	rl.Parent = row
	local sel = Ui.label(panel, "Selection", "", UDim2.new(1, 0, 0, 24), UDim2.new(), 18)
	sel.LayoutOrder = 3
	local build = Ui.button(panel, "Build", "Build", UDim2.new(1, 0, 0, Ui.MIN_BUTTON), UDim2.new(), Vector2.zero, Color3.fromHex("#2E9E57"))
	build.LayoutOrder = 4
	local close = Ui.button(panel, "Close", "Close", UDim2.new(1, 0, 0, Ui.MIN_BUTTON), UDim2.new(), Vector2.zero, Color3.fromRGB(90, 95, 110))
	close.LayoutOrder = 5

	local selected: { string } = {}
	local buttons: { [string]: TextButton } = {}

	local function refresh()
		for id, b in buttons do
			local on = table.find(selected, id) ~= nil
			b.BackgroundColor3 = if on then Color3.fromHex("#2E9E57") else MaterialDefinitions.Defs[id :: any].color:Lerp(Color3.new(0, 0, 0), 0.45)
		end
		local names = {}
		for _, id in selected do
			table.insert(names, MaterialDefinitions.Defs[id :: any].displayName)
		end
		sel.Text = if #names == 2 then names[1] .. " + " .. names[2] else if #names == 1 then names[1] .. " + ?" else "Select two materials"
		build.Active = #selected == 2
		build.BackgroundTransparency = if #selected == 2 then 0 else 0.6
	end

	local function rebuildButtons(unlocked: { string }, mats: { [string]: number })
		for _, b in buttons do
			b:Destroy()
		end
		table.clear(buttons)
		for _, id in unlocked do
			local def = MaterialDefinitions.Defs[id :: any]
			local b = Ui.button(row, id, ("%s\nx%d"):format(def.displayName, mats[id] or 0), UDim2.new(0, 96, 1, 0), UDim2.new(), Vector2.zero, def.color)
			b.TextSize = 16
			buttons[id] = b
			b.Activated:Connect(function()
				local i = table.find(selected, id)
				if i then
					table.remove(selected, i)
				else
					if #selected >= 2 then
						table.remove(selected, 1)
					end
					table.insert(selected, id)
				end
				refresh()
			end)
		end
	end

	local function open()
		local s = ClientState.get()
		if not s then
			return
		end
		selected = {}
		if s.tutorialStep == 2 then
			selected = { "snack", "scrap" } -- Toastopod pre-selected for the tutorial
		end
		rebuildButtons(s.unlocked or {}, s.materials or {})
		refresh()
		panel.Visible = true
	end

	build.Activated:Connect(function()
		if #selected == 2 then
			Remotes.get("StartAssembly"):FireServer(selected[1], selected[2])
			panel.Visible = false
		end
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	task.spawn(function()
		local plot = workspace:WaitForChild("FactoryPlot")
		local prompt = plot:WaitForChild("RecipeTerminal"):WaitForChild("Screen"):WaitForChild("RecipePrompt") :: ProximityPrompt
		prompt.Triggered:Connect(open)
		prompt.PromptHidden:Connect(function()
			panel.Visible = false
		end)
	end)
end

return M
