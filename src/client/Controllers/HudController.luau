--!strict
-- Coins, level/XP, objective text (skippable), order list, material counts.
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local CreatureDefinitions = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CreatureDefinitions"))
local Remotes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Remotes"))

local M = {}

local function sizeLimit(parent: Instance, minX: number, maxX: number)
	local c = Instance.new("UISizeConstraint")
	c.MinSize = Vector2.new(minX, 0)
	c.MaxSize = Vector2.new(maxX, math.huge)
	c.Parent = parent
end

function M.Init(gui: ScreenGui)
	local DARK = Color3.fromRGB(30, 34, 44)

	-- Stats (top-left)
	local stats = Ui.frame(gui, "Stats", UDim2.fromScale(0.22, 0), UDim2.fromScale(0.015, 0.02), Vector2.zero, DARK, 0.2)
	stats.AutomaticSize = Enum.AutomaticSize.Y
	sizeLimit(stats, 170, 300)
	Ui.addScale(stats)
	local statsLayout = Instance.new("UIListLayout")
	statsLayout.Padding = UDim.new(0, 4)
	statsLayout.Parent = stats
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = stats
	local coins = Ui.label(stats, "Coins", "Coins: 0", UDim2.new(1, 0, 0, 24), UDim2.new(), 22)
	coins.TextColor3 = Color3.fromRGB(255, 212, 71)
	local level = Ui.label(stats, "Level", "Level 1", UDim2.new(1, 0, 0, 20), UDim2.new(), 18)
	local xpBack = Ui.frame(stats, "XpBack", UDim2.new(1, 0, 0, 12), UDim2.new(), Vector2.zero, Color3.fromRGB(70, 75, 90))
	local xpFill = Ui.frame(xpBack, "Fill", UDim2.fromScale(0, 1), UDim2.new(), Vector2.zero, Color3.fromHex("#72E56C"))
	local mats = Ui.label(stats, "Materials", "", UDim2.new(1, 0, 0, 40), UDim2.new(), 15)

	-- Objective + skip (top-center)
	local obj = Ui.frame(gui, "Objective", UDim2.fromScale(0.4, 0), UDim2.fromScale(0.5, 0.02), Vector2.new(0.5, 0), DARK, 0.2)
	obj.AutomaticSize = Enum.AutomaticSize.Y
	sizeLimit(obj, 240, 520)
	Ui.addScale(obj)
	local objPad = Instance.new("UIPadding")
	objPad.PaddingTop, objPad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	objPad.PaddingLeft, objPad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	objPad.Parent = obj
	local objLabel = Ui.label(obj, "Text", "", UDim2.new(1, 0, 0, 0), UDim2.new(), 18)
	objLabel.AutomaticSize = Enum.AutomaticSize.Y
	local skip = Ui.button(gui, "SkipTutorial", "Skip tutorial", UDim2.fromOffset(150, Ui.MIN_BUTTON), UDim2.fromScale(0.5, 0.14), Vector2.new(0.5, 0), Color3.fromRGB(90, 95, 110))
	skip.TextSize = 16
	Ui.addScale(skip)
	skip.Activated:Connect(function()
		Remotes.get("SkipTutorial"):FireServer()
	end)

	-- Orders (top-right)
	local orders = Ui.frame(gui, "Orders", UDim2.fromScale(0.24, 0), UDim2.fromScale(0.985, 0.02), Vector2.new(1, 0), DARK, 0.2)
	orders.AutomaticSize = Enum.AutomaticSize.Y
	sizeLimit(orders, 200, 320)
	Ui.addScale(orders)
	local ol = Instance.new("UIListLayout")
	ol.Padding = UDim.new(0, 4)
	ol.SortOrder = Enum.SortOrder.LayoutOrder
	ol.Parent = orders
	local op = Instance.new("UIPadding")
	op.PaddingTop, op.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	op.PaddingLeft, op.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	op.Parent = orders
	local title = Ui.label(orders, "Title", "ORDERS", UDim2.new(1, 0, 0, 20), UDim2.new(), 16)
	title.LayoutOrder = 0
	title.TextColor3 = Color3.fromRGB(180, 200, 255)
	local orderRows: { TextLabel } = {}

	ClientState.onChanged(function(s)
		coins.Text = ("Coins: %d"):format(s.coins or 0)
		level.Text = ("Level %d   XP %d/%d"):format(s.level or 1, s.xp or 0, s.xpForNext or 1)
		xpFill.Size = UDim2.fromScale(math.clamp((s.xp or 0) / math.max(1, s.xpForNext or 1), 0, 1), 1)
		local m = s.materials or {}
		local d = s.dispenser or {}
		mats.Text = ("Snack %d  Scrap %d  Slime %d  (max %d)\nDispenser: %d / %d / %d"):format(
			m.snack or 0, m.scrap or 0, m.slime or 0, s.storageCap or 0, d.snack or 0, d.scrap or 0, d.slime or 0)
		objLabel.Text = s.objective or ""
		obj.Visible = (s.objective or "") ~= ""
		skip.Visible = not s.tutorialDone and s.isOwner == true
		for _, r in orderRows do
			r:Destroy()
		end
		table.clear(orderRows)
		for i, o in s.orders or {} do
			local parts = {}
			for _, it in o.items do
				local def = CreatureDefinitions.get(it.species)
				table.insert(parts, ("%s %d/%d"):format(def and def.displayName or it.species, it.filled, it.qty))
			end
			local row = Ui.label(orders, "Order" .. i, ("%s\n+%d coins, +%d XP"):format(table.concat(parts, "  ·  "), o.coins, o.xp), UDim2.new(1, 0, 0, 0), UDim2.new(), 15)
			row.AutomaticSize = Enum.AutomaticSize.Y
			row.LayoutOrder = i
			table.insert(orderRows, row)
		end
	end)
end

return M
