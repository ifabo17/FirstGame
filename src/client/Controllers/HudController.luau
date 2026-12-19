--!strict
-- HUD layout (phone-friendly; nothing sits in the top-left, where Roblox puts its own buttons and chat):
--   top-center  : Coins pill with the tutorial tip underneath
--   middle-right: Orders
--   left-middle : Inventory stack (only materials you have unlocked)
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local Remotes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Remotes"))
local CreatureDefinitions = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CreatureDefinitions"))
local MaterialDefinitions = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MaterialDefinitions"))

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

	local coinsPill = Ui.frame(bar, "Coins", UDim2.fromOffset(170, 44), UDim2.new(), Vector2.zero, DARK, 0.15)
	coinsPill.LayoutOrder = 1
	local coins = Ui.label(coinsPill, "Text", "Coins: 0", UDim2.fromScale(1, 1), UDim2.new(), 22)
	coins.TextColor3 = YELLOW
	coins.TextXAlignment = Enum.TextXAlignment.Center


	local obj = Ui.frame(top, "Objective", UDim2.fromOffset(360, 0), UDim2.new(), Vector2.zero, DARK, 0.2)
	obj.AutomaticSize = Enum.AutomaticSize.Y
	obj.LayoutOrder = 2
	sizeLimit(obj, 200, 420)
	pad(obj, 8, 10)
	local objLabel = Ui.label(obj, "Text", "", UDim2.new(1, 0, 0, 0), UDim2.new(), 17)
	objLabel.AutomaticSize = Enum.AutomaticSize.Y
	objLabel.TextXAlignment = Enum.TextXAlignment.Center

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
	local title = Ui.label(orders, "Title", "ORDERS (tap to build)", UDim2.new(1, 0, 0, 20), UDim2.new(), 16)
	title.LayoutOrder = 0
	title.TextColor3 = Color3.fromRGB(180, 200, 255)
	local orderRows: { TextButton } = {}

	-- ===== Inventory (left-middle vertical stack: colour swatch + count/cap per material) =====
	local inv = Ui.frame(gui, "Inventory", UDim2.fromOffset(120, 0), UDim2.new(0, 8, 0.5, 0), Vector2.new(0, 0.5), DARK, 0.2)
	inv.AutomaticSize = Enum.AutomaticSize.Y
	Ui.addScale(inv)
	local il = Instance.new("UIListLayout")
	il.Padding = UDim.new(0, 4)
	il.SortOrder = Enum.SortOrder.LayoutOrder
	il.Parent = inv
	pad(inv, 6, 8)
	local invRows: { Instance } = {}

	ClientState.onChanged(function(s)
		coins.Text = ("Coins: %d"):format(s.coins or 0)

		local m = s.materials or {}
		for _, r in invRows do
			r:Destroy()
		end
		table.clear(invRows)
		local order = 0
		for _, id in s.unlocked or {} do
			local def = MaterialDefinitions.Defs[id :: any]
			order += 1
			local row = Instance.new("Frame")
			row.Name = "Mat_" .. id
			row.BackgroundTransparency = 1
			row.Size = UDim2.new(1, 0, 0, 24)
			row.LayoutOrder = order
			row.Parent = inv
			local sw = Instance.new("Frame")
			sw.Size = UDim2.fromOffset(16, 16)
			sw.Position = UDim2.new(0, 0, 0.5, 0)
			sw.AnchorPoint = Vector2.new(0, 0.5)
			sw.BorderSizePixel = 0
			sw.BackgroundColor3 = def and def.color or Color3.new(1, 1, 1)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 4)
			corner.Parent = sw
			sw.Parent = row
			local t = Ui.label(row, "Text", ("%s  %d/%d"):format(def and def.displayName or id, m[id] or 0, s.storageCap or 0), UDim2.new(1, -22, 1, 0), UDim2.fromOffset(22, 0), 16)
			t.TextWrapped = false
			table.insert(invRows, row)
		end
		if false and (s.queue or 0) > 0 then
			order += 1
			local q = Ui.label(inv, "Queued", ("Queued: %d"):format(s.queue), UDim2.new(1, 0, 0, 20), UDim2.new(), 14)
			q.LayoutOrder = order
			q.TextColor3 = YELLOW
			table.insert(invRows, q)
		end

		objLabel.Text = s.objective or ""
		obj.Visible = (s.objective or "") ~= ""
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
			local row = Instance.new("TextButton")
			row.Name = "Order" .. i
			row.BackgroundColor3 = Color3.fromRGB(40, 58, 92)
			row.BackgroundTransparency = 0.3
			row.AutoButtonColor = true
			row.Size = UDim2.new(1, 0, 0, 0)
			row.Font = Ui.Font
			row.TextSize = 15
			row.TextColor3 = Color3.new(1, 1, 1)
			row.TextWrapped = true
			row.TextXAlignment = Enum.TextXAlignment.Left
			row.Text = ("%s\n+%d coins"):format(table.concat(parts2, "  ·  "), o.coins)
			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0, 6)
			rc.Parent = row
			row.Parent = orders
			local orderId = o.id
			row.Activated:Connect(function()
				Remotes.get("BuildOrder"):FireServer(orderId)
			end)
			row.AutomaticSize = Enum.AutomaticSize.Y
			row.LayoutOrder = i
			table.insert(orderRows, row)
		end
	end)
end

return M
