--!strict
-- HUD layout (phone-friendly; nothing sits in the top-left, where Roblox puts its own buttons and chat):
--   top-center  : Coins pill + Level/XP pill, objective tip and Skip button underneath
--   middle-right: Orders
--   bottom-center: Inventory (only materials you have unlocked)
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local CreatureDefinitions = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CreatureDefinitions"))
local MaterialDefinitions = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MaterialDefinitions"))
local Remotes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Remotes"))

local M = {}

local DARK = Color3.fromRGB(24, 37, 61)
local YELLOW = Color3.fromHex("#FFD447")

local function sizeLimit(parent: Instance, minX: number, maxX: number)
	local c = Instance.new("UISizeConstraint")
	c.MinSize = Vector2.new(minX, 0)
	c.MaxSize = Vector2.new(maxX, math.huge)
	c.Parent = parent
end

local function pad(parent: Instance, v: number, h: number)
	local p = Instance.new("UIPadding")
	p.PaddingTop, p.PaddingBottom = UDim.new(0, v), UDim.new(0, v)
	p.PaddingLeft, p.PaddingRight = UDim.new(0, h), UDim.new(0, h)
	p.Parent = parent
end

function M.Init(gui: ScreenGui)
	-- ===== Top-center stack =====
	local top = Instance.new("Frame")
	top.Name = "TopCenter"
	top.BackgroundTransparency = 1
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.5, 0, 0, 8)
	top.Size = UDim2.fromOffset(0, 0)
	top.AutomaticSize = Enum.AutomaticSize.XY
	top.Parent = gui
	Ui.addScale(top)
	local topLayout = Instance.new("UIListLayout")
	topLayout.Padding = UDim.new(0, 6)
	topLayout.SortOrder = Enum.SortOrder.LayoutOrder
	topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	topLayout.Parent = top

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.BackgroundTransparency = 1
	bar.Size = UDim2.fromOffset(0, 0)
	bar.AutomaticSize = Enum.AutomaticSize.XY
	bar.LayoutOrder = 1
	bar.Parent = top
	local barLayout = Instance.new("UIListLayout")
	barLayout.FillDirection = Enum.FillDirection.Horizontal
	barLayout.Padding = UDim.new(0, 8)
	barLayout.SortOrder = Enum.SortOrder.LayoutOrder
	barLayout.Parent = bar

	local coinsPill = Ui.frame(bar, "Coins", UDim2.fromOffset(150, 44), UDim2.new(), Vector2.zero, DARK, 0.15)
	coinsPill.LayoutOrder = 1
	local coins = Ui.label(coinsPill, "Text", "Coins: 0", UDim2.fromScale(1, 1), UDim2.new(), 22)
	coins.TextColor3 = YELLOW
	coins.TextXAlignment = Enum.TextXAlignment.Center

	local levelPill = Ui.frame(bar, "Level", UDim2.fromOffset(210, 44), UDim2.new(), Vector2.zero, DARK, 0.15)
	levelPill.LayoutOrder = 2
	local level = Ui.label(levelPill, "Text", "Level 1", UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 3), 16)
	level.TextXAlignment = Enum.TextXAlignment.Center
	local xpBack = Ui.frame(levelPill, "XpBack", UDim2.new(1, -20, 0, 8), UDim2.new(0, 10, 1, -13), Vector2.zero, Color3.fromRGB(70, 75, 90))
	local xpFill = Ui.frame(xpBack, "Fill", UDim2.fromScale(0, 1), UDim2.new(), Vector2.zero, Color3.fromHex("#72E56C"))

	local obj = Ui.frame(top, "Objective", UDim2.fromOffset(360, 0), UDim2.new(), Vector2.zero, DARK, 0.2)
	obj.AutomaticSize = Enum.AutomaticSize.Y
	obj.LayoutOrder = 2
	sizeLimit(obj, 200, 420)
	pad(obj, 8, 10)
	local objLabel = Ui.label(obj, "Text", "", UDim2.new(1, 0, 0, 0), UDim2.new(), 17)
	objLabel.AutomaticSize = Enum.AutomaticSize.Y
	objLabel.TextXAlignment = Enum.TextXAlignment.Center

	local skip = Ui.button(top, "SkipTutorial", "Skip tutorial", UDim2.fromOffset(150, Ui.MIN_BUTTON), UDim2.new(), Vector2.zero, Color3.fromRGB(90, 95, 110))
	skip.LayoutOrder = 3
	skip.TextSize = 16
	skip.Activated:Connect(function()
		Remotes.get("SkipTutorial"):FireServer()
	end)

	-- ===== Orders (middle-right) =====
	local orders = Ui.frame(gui, "Orders", UDim2.fromScale(0.22, 0), UDim2.new(1, -8, 0.5, 0), Vector2.new(1, 0.5), DARK, 0.2)
	orders.AutomaticSize = Enum.AutomaticSize.Y
	sizeLimit(orders, 170, 300)
	Ui.addScale(orders)
	local ol = Instance.new("UIListLayout")
	ol.Padding = UDim.new(0, 4)
	ol.SortOrder = Enum.SortOrder.LayoutOrder
	ol.Parent = orders
	pad(orders, 6, 8)
	local title = Ui.label(orders, "Title", "ORDERS", UDim2.new(1, 0, 0, 20), UDim2.new(), 16)
	title.LayoutOrder = 0
	title.TextColor3 = Color3.fromRGB(180, 200, 255)
	local orderRows: { TextLabel } = {}

	-- ===== Inventory (bottom-center) =====
	local inv = Ui.frame(gui, "Inventory", UDim2.fromOffset(0, 0), UDim2.new(0.5, 0, 1, -30), Vector2.new(0.5, 1), DARK, 0.2)
	inv.AutomaticSize = Enum.AutomaticSize.XY
	Ui.addScale(inv)
	pad(inv, 6, 12)
	local invLabel = Ui.label(inv, "Text", "", UDim2.fromOffset(0, 0), UDim2.new(), 17)
	invLabel.AutomaticSize = Enum.AutomaticSize.XY
	invLabel.TextWrapped = false
	invLabel.TextXAlignment = Enum.TextXAlignment.Center

	ClientState.onChanged(function(s)
		coins.Text = ("Coins: %d"):format(s.coins or 0)
		level.Text = ("Level %d    XP %d/%d"):format(s.level or 1, s.xp or 0, s.xpForNext or 1)
		xpFill.Size = UDim2.fromScale(math.clamp((s.xp or 0) / math.max(1, s.xpForNext or 1), 0, 1), 1)

		local m = s.materials or {}
		local parts = {}
		for _, id in s.unlocked or {} do
			local def = MaterialDefinitions.Defs[id :: any]
			table.insert(parts, ("%s %d"):format(def and def.displayName or id, m[id] or 0))
		end
		local text = table.concat(parts, "    ") .. ("    (max %d)"):format(s.storageCap or 0)
		if (s.queue or 0) > 0 then
			text ..= ("\nBuilding: %d more queued"):format(s.queue)
		end
		invLabel.Text = text

		objLabel.Text = s.objective or ""
		obj.Visible = (s.objective or "") ~= ""
		skip.Visible = not s.tutorialDone and s.isOwner == true
		for _, r in orderRows do
			r:Destroy()
		end
		table.clear(orderRows)
		for i, o in s.orders or {} do
			local parts2 = {}
			for _, it in o.items do
				local def = CreatureDefinitions.get(it.species)
				table.insert(parts2, ("%s %d/%d"):format(def and def.displayName or it.species, it.filled, it.qty))
			end
			local row = Ui.label(orders, "Order" .. i, ("%s\n+%d coins, +%d XP"):format(table.concat(parts2, "  ·  "), o.coins, o.xp), UDim2.new(1, 0, 0, 0), UDim2.new(), 15)
			row.AutomaticSize = Enum.AutomaticSize.Y
			row.LayoutOrder = i
			table.insert(orderRows, row)
		end
	end)
end

return M
