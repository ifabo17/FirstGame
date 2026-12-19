--!strict
-- Recipe terminal: pick two materials, see what you are building (or "???" until discovered), then Build.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ui = require(script.Parent.Parent.Ui)
local ClientState = require(script.Parent.Parent.ClientState)
local Remotes = require(Shared:WaitForChild("Remotes"))
local MaterialDefinitions = require(Shared:WaitForChild("MaterialDefinitions"))
local CreatureDefinitions = require(Shared:WaitForChild("CreatureDefinitions"))
local RecipeDefinitions = require(Shared:WaitForChild("RecipeDefinitions"))
local CreatureModelFactory = require(Shared:WaitForChild("CreatureModelFactory"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))

local NAVY = Color3.fromHex("#18253D")
local NAVY_LIGHT = Color3.fromHex("#243656")
local YELLOW = Color3.fromHex("#FFD447")
local GREEN = Color3.fromHex("#2E9E57")
local WHITE = Color3.fromHex("#F4F7FC")
local MUTED = Color3.fromRGB(150, 165, 190)

local M = {}

local function addStroke(parent: Instance, color: Color3, thickness: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

local function pad(parent: Instance, px: number)
	local p = Instance.new("UIPadding")
	p.PaddingTop, p.PaddingBottom = UDim.new(0, px), UDim.new(0, px)
	p.PaddingLeft, p.PaddingRight = UDim.new(0, px), UDim.new(0, px)
	p.Parent = parent
end

local function center(l: TextLabel)
	l.TextXAlignment = Enum.TextXAlignment.Center
end

-- Static 3D preview of a creature inside a ViewportFrame.
local function addCreaturePreview(parent: GuiObject, speciesId: string)
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Preview"
	vp.Size = UDim2.fromScale(1, 1)
	vp.BackgroundTransparency = 1
	vp.Parent = parent
	local model = CreatureModelFactory.build(speciesId)
	model.Parent = vp
	local cf, size = model:GetBoundingBox()
	local cam = Instance.new("Camera")
	local dist = math.max(size.X, size.Y, size.Z) * 1.9 + 2
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(dist * 0.55, size.Y * 0.25, -dist), cf.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam
end

function M.Init(gui: ScreenGui)
	local panel = Ui.frame(gui, "RecipePanel", UDim2.fromOffset(500, 0), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), NAVY, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.Visible = false
	panel.ClipsDescendants = true
	addStroke(panel, YELLOW, 2)
	local sc = Instance.new("UISizeConstraint")
	sc.MinSize = Vector2.new(300, 0)
	sc.MaxSize = Vector2.new(560, math.huge)
	sc.Parent = panel
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(NAVY_LIGHT, NAVY)
	grad.Rotation = 90
	grad.Parent = panel
	local fit = Instance.new("UIScale") -- shrinks the panel on small (phone) screens so it always fits
	fit.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = panel
	pad(panel, 14)

	-- Header
	local title = Ui.label(panel, "Title", "RECIPE TERMINAL", UDim2.new(1, 0, 0, 28), UDim2.new(), 24)
	title.LayoutOrder = 1
	title.TextColor3 = YELLOW
	center(title)
	local subtitle = Ui.label(panel, "Subtitle", "Pick two materials to see what you will build", UDim2.new(1, 0, 0, 18), UDim2.new(), 14)
	subtitle.LayoutOrder = 2
	subtitle.TextColor3 = MUTED
	center(subtitle)

	-- Material tiles
	local tiles = Instance.new("Frame")
	tiles.Name = "Materials"
	tiles.BackgroundTransparency = 1
	tiles.Size = UDim2.new(1, 0, 0, 84)
	tiles.LayoutOrder = 3
	tiles.Parent = panel
	local tl = Instance.new("UIListLayout")
	tl.FillDirection = Enum.FillDirection.Horizontal
	tl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tl.Padding = UDim.new(0, 10)
	tl.Parent = tiles

	-- Build card:  [A] + [B] -> [result]
	local card = Ui.frame(panel, "BuildCard", UDim2.new(1, 0, 0, 150), UDim2.new(), Vector2.zero, NAVY_LIGHT, 0.2)
	card.LayoutOrder = 4
	pad(card, 10)
	local cl = Instance.new("UIListLayout")
	cl.FillDirection = Enum.FillDirection.Horizontal
	cl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cl.VerticalAlignment = Enum.VerticalAlignment.Center
	cl.Padding = UDim.new(0, 10)
	cl.Parent = card

	local function slot(name: string, order: number): (Frame, TextLabel)
		local f = Ui.frame(card, name, UDim2.fromOffset(86, 86), UDim2.new(), Vector2.zero, NAVY, 0)
		f.LayoutOrder = order
		addStroke(f, MUTED, 2)
		local l = Ui.label(f, "Text", "?", UDim2.fromScale(1, 1), UDim2.new(), 34)
		center(l)
		l.TextYAlignment = Enum.TextYAlignment.Center
		return f, l
	end
	local slotA, slotAText = slot("SlotA", 1)
	local plus = Ui.label(card, "Plus", "+", UDim2.fromOffset(20, 40), UDim2.new(), 30)
	plus.LayoutOrder = 2
	center(plus)
	local slotB, slotBText = slot("SlotB", 3)
	local arrow = Ui.label(card, "Arrow", "→", UDim2.fromOffset(28, 40), UDim2.new(), 30)
	arrow.LayoutOrder = 4
	arrow.TextColor3 = YELLOW
	center(arrow)
	local result = Ui.frame(card, "Result", UDim2.fromOffset(130, 130), UDim2.new(), Vector2.zero, Color3.fromRGB(12, 18, 32), 0)
	result.LayoutOrder = 5
	addStroke(result, YELLOW, 3)
	local resultScale = Instance.new("UIScale")
	resultScale.Parent = result
	local resultMark = Ui.label(result, "Mark", "?", UDim2.fromScale(1, 0.72), UDim2.new(), 64)
	center(resultMark)
	resultMark.TextColor3 = MUTED
	resultMark.TextYAlignment = Enum.TextYAlignment.Center
	local resultName = Ui.label(result, "Name", "???", UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 0.72), 18)
	center(resultName)
	resultName.TextColor3 = YELLOW
	local previewHolder = Instance.new("Frame")
	previewHolder.Name = "PreviewHolder"
	previewHolder.BackgroundTransparency = 1
	previewHolder.Size = UDim2.fromScale(1, 0.72)
	previewHolder.Parent = result

	local status = Ui.label(panel, "Status", "", UDim2.new(1, 0, 0, 0), UDim2.new(), 15)
	status.AutomaticSize = Enum.AutomaticSize.Y
	status.LayoutOrder = 5
	center(status)

	-- Recipe book
	-- Quantity: build several in a row ([-] N [+] [MAX]); the whole batch is paid up front.
	local qtyRow = Instance.new("Frame")
	qtyRow.Name = "Quantity"
	qtyRow.BackgroundTransparency = 1
	qtyRow.Size = UDim2.new(1, 0, 0, 52)
	qtyRow.LayoutOrder = 6
	qtyRow.Visible = false -- simplified in v31: one build per press (orders build in one tap)
	qtyRow.Parent = panel
	local ql = Instance.new("UIListLayout")
	ql.FillDirection = Enum.FillDirection.Horizontal
	ql.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ql.VerticalAlignment = Enum.VerticalAlignment.Center
	ql.Padding = UDim.new(0, 8)
	ql.Parent = qtyRow
	local minus = Ui.button(qtyRow, "Minus", "-", UDim2.fromOffset(52, 52), UDim2.new(), Vector2.zero, Color3.fromRGB(80, 90, 110))
	minus.LayoutOrder = 1
	minus.TextSize = 30
	local qtyLabel = Ui.label(qtyRow, "Count", "x1", UDim2.fromOffset(90, 52), UDim2.new(), 28)
	qtyLabel.LayoutOrder = 2
	center(qtyLabel)
	qtyLabel.TextColor3 = YELLOW
	local plusBtn = Ui.button(qtyRow, "Plus", "+", UDim2.fromOffset(52, 52), UDim2.new(), Vector2.zero, Color3.fromRGB(80, 90, 110))
	plusBtn.LayoutOrder = 3
	plusBtn.TextSize = 30
	local maxBtn = Ui.button(qtyRow, "Max", "MAX", UDim2.fromOffset(78, 52), UDim2.new(), Vector2.zero, Color3.fromRGB(80, 90, 110))
	maxBtn.LayoutOrder = 4
	maxBtn.TextSize = 20

	local bookTitle = Ui.label(panel, "BookTitle", "RECIPE BOOK (tap one to select it)", UDim2.new(1, 0, 0, 18), UDim2.new(), 14)
	bookTitle.LayoutOrder = 7
	bookTitle.TextColor3 = MUTED
	local book = Instance.new("Frame")
	book.Name = "Book"
	book.BackgroundTransparency = 1
	book.Size = UDim2.new(1, 0, 0, 0)
	book.AutomaticSize = Enum.AutomaticSize.Y
	book.LayoutOrder = 8
	book.Parent = panel
	local bl = Instance.new("UIListLayout")
	bl.Padding = UDim.new(0, 4)
	bl.SortOrder = Enum.SortOrder.LayoutOrder
	bl.Parent = book

	-- Buttons
	local build = Ui.button(panel, "Build", "BUILD", UDim2.new(1, 0, 0, Ui.MIN_BUTTON), UDim2.new(), Vector2.zero, GREEN)
	build.LayoutOrder = 9
	build.TextSize = 24
	local close = Ui.button(panel, "Close", "Close", UDim2.new(1, 0, 0, 40), UDim2.new(), Vector2.zero, Color3.fromRGB(80, 90, 110))
	close.LayoutOrder = 10

	local selected: { string } = {}
	local qty = 1
	local tileButtons: { [string]: TextButton } = {}
	local shownResult = ""

	local function matColor(id: string): Color3
		return MaterialDefinitions.Defs[id :: any].color
	end

	local function setSlot(f: Frame, l: TextLabel, id: string?)
		if id then
			local def = MaterialDefinitions.Defs[id :: any]
			f.BackgroundColor3 = def.color
			l.Text = def.displayName
			l.TextSize = 18
			l.TextColor3 = Color3.fromRGB(20, 25, 35)
		else
			f.BackgroundColor3 = NAVY
			l.Text = "?"
			l.TextSize = 34
			l.TextColor3 = WHITE
		end
	end

	local function setResult(speciesId: string?)
		local key = speciesId or ""
		if key == shownResult then
			return
		end
		shownResult = key
		local old = previewHolder:FindFirstChild("Preview")
		if old then
			old:Destroy()
		end
		if speciesId then
			local def = CreatureDefinitions.get(speciesId)
			resultMark.Visible = false
			resultName.Text = def and def.displayName or speciesId
			addCreaturePreview(previewHolder, speciesId)
			resultScale.Scale = 0.8
			TweenService:Create(resultScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		else
			resultMark.Visible = true
			resultName.Text = "???"
		end
	end

	local refresh: () -> () -- defined below; recipe rows call it

	local function refreshBook(discovered: { [string]: boolean }, unlockedCreatures: { [string]: boolean }, perfect: { [string]: boolean })
		for _, c in book:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		-- Only recipes whose machine you own are listed (until you buy Assembler Mk2 you see just one).
		local found, total, order = 0, 0, 0
		for _, r in RecipeDefinitions.Recipes do
			if unlockedCreatures[r.creatureId] then
				total += 1
				order += 1
				local known = discovered[r.creatureId] == true
				if known then
					found += 1
				end
				local row = Ui.frame(book, "Row" .. order, UDim2.new(1, 0, 0, 30), UDim2.new(), Vector2.zero, NAVY_LIGHT, if known then 0.1 else 0.5)
				row.LayoutOrder = order
				local text: string
				if known then
					local def = CreatureDefinitions.get(r.creatureId)
					text = ("%s  =  %dx %s + %dx %s"):format(def and def.displayName or r.creatureId, r.cost, MaterialDefinitions.Defs[r.a].displayName, r.cost, MaterialDefinitions.Defs[r.b].displayName)
					if perfect[r.creatureId] and EconomyConfig.PerfectFirstBonusMultiplier > 0 then
						text ..= "   [Perfect]"
					end
				else
					text = "???  =  ? + ?"
				end
				local l = Ui.label(row, "Text", "  " .. text, UDim2.fromScale(1, 1), UDim2.new(), 16)
				l.TextColor3 = if known then WHITE else MUTED
				if known then
					-- Tap a discovered recipe to select its two materials (no need to pick them by hand).
					local active = #selected == 2 and RecipeDefinitions.lookup(selected[1], selected[2]) == r
					if active then
						addStroke(row, YELLOW, 2)
					end
					row.Size = UDim2.new(1, 0, 0, 38)
					local hit = Instance.new("TextButton")
					hit.Name = "Select"
					hit.BackgroundTransparency = 1
					hit.Text = ""
					hit.Size = UDim2.fromScale(1, 1)
					hit.ZIndex = 5
					hit.Parent = row
					hit.Activated:Connect(function()
						selected = { r.a, r.b }
						qty = 1
						refresh()
					end)
				end
			end
		end
		bookTitle.Text = ("RECIPE BOOK   %d / %d discovered   (tap one to select it)"):format(found, total)
	end

	refresh = function()
		local s: { [string]: any } = ClientState.get() or {}
		local discovered: { [string]: boolean } = s.discovered or {}
		for id, b in tileButtons do
			local on = table.find(selected, id) ~= nil
			b.BackgroundColor3 = if on then matColor(id) else matColor(id):Lerp(Color3.new(0, 0, 0), 0.55)
			local stroke = b:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = if on then YELLOW else MUTED
				stroke.Thickness = if on then 3 else 1
			end
		end
		setSlot(slotA, slotAText, selected[1])
		setSlot(slotB, slotBText, selected[2])
		local recipe = if #selected == 2 then RecipeDefinitions.lookup(selected[1], selected[2]) else nil
		local statusRecipe: any = nil
		-- Never reveal an undiscovered creature (or whether the pair is valid): only show what was built before.
		if recipe and discovered[recipe.creatureId] then
			setResult(recipe.creatureId)
			statusRecipe = recipe
			status.TextColor3 = Color3.fromHex("#72E56C")
		else
			setResult(nil)
			status.Text = if #selected == 2 then "Unknown result. Build it to find out!" else "Select two materials"
			status.TextColor3 = MUTED
		end
		-- Quantity limits: by what you can afford (when the pair is a real recipe), else 1.
		local mats: { [string]: number } = s.materials or {}
		local maxN = 1
		if recipe and #selected == 2 then
			local have = math.min(mats[selected[1]] or 0, mats[selected[2]] or 0)
			maxN = math.clamp(math.floor(have / recipe.cost), 1, EconomyConfig.MaxBatch)
		end
		qty = math.clamp(qty, 1, maxN)
		qtyLabel.Text = "x" .. qty
		if statusRecipe then
			local def = CreatureDefinitions.get(statusRecipe.creatureId)
			local coins = if def then EconomyConfig.buildReward(def.baseValue) else 0
			local orderValue = if def then math.floor(def.baseValue * EconomyConfig.OrderCoinMultiplier) else 0
			status.Text = ("Costs %dx of each material\nBuild reward: +%d coins each (x%d = +%d coins)\nSold in an order: ~%d coins each"):format(
				statusRecipe.cost, coins, qty, coins * qty, orderValue)
		end
		minus.BackgroundTransparency = if qty > 1 then 0 else 0.6
		plusBtn.BackgroundTransparency = if qty < maxN then 0 else 0.6
		maxBtn.BackgroundTransparency = if qty < maxN then 0 else 0.6
		build.Text = if qty > 1 then ("BUILD x%d"):format(qty) else "BUILD"
		build.Active = #selected == 2
		build.BackgroundTransparency = if #selected == 2 then 0 else 0.6
		refreshBook(discovered, s.unlockedCreatures or {}, s.perfect or {})
	end

	local function rebuildTiles(unlocked: { string }, mats: { [string]: number })
		for _, b in tileButtons do
			b:Destroy()
		end
		table.clear(tileButtons)
		for _, id in unlocked do
			local def = MaterialDefinitions.Defs[id :: any]
			local b = Ui.button(tiles, id, ("%s\nx%d"):format(def.displayName, mats[id] or 0), UDim2.fromOffset(96, 84), UDim2.new(), Vector2.zero, def.color)
			b.TextSize = 17
			b.TextColor3 = WHITE
			addStroke(b, MUTED, 1)
			tileButtons[id] = b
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
				qty = 1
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
		qty = 1
		if s.tutorialStep == 2 then
			selected = { "snack", "scrap" } -- Toastopod pre-selected for the tutorial
		end
		shownResult = "\0" -- force the result card to redraw
		rebuildTiles(s.unlocked or {}, s.materials or {})
		refresh()
		panel.Visible = true
	end

	-- Keep counts and the book fresh while the panel is open (e.g. a discovery lands).
	ClientState.onChanged(function(s)
		if panel.Visible then
			for id, b in tileButtons do
				local def = MaterialDefinitions.Defs[id :: any]
				b.Text = ("%s\nx%d"):format(def.displayName, (s.materials or {})[id] or 0)
			end
			refresh()
		end
	end)

	local function applyFit()
		local cam = workspace.CurrentCamera
		local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
		local content = layout.AbsoluteContentSize.Y + 28
		local s = math.min(vp.Y * 0.92 / math.max(content, 1), vp.X * 0.96 / 500, 1.25)
		fit.Scale = math.max(s, 0.4)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(applyFit)
	do
		local cam = workspace.CurrentCamera
		if cam then
			cam:GetPropertyChangedSignal("ViewportSize"):Connect(applyFit)
		end
	end
	minus.Activated:Connect(function()
		qty = math.max(1, qty - 1)
		refresh()
	end)
	plusBtn.Activated:Connect(function()
		qty += 1 -- clamped to what you can afford in refresh()
		refresh()
	end)
	maxBtn.Activated:Connect(function()
		qty = EconomyConfig.MaxBatch
		refresh()
	end)

	-- Discovery reveal: when a creature is built for the first time, show it big for a few seconds.
	local reveal = Ui.frame(gui, "DiscoveryReveal", UDim2.fromOffset(280, 250), UDim2.fromScale(0.5, 0.4), Vector2.new(0.5, 0.5), NAVY, 0)
	reveal.Visible = false
	reveal.ZIndex = 20
	addStroke(reveal, YELLOW, 3)
	local revealTitle = Ui.label(reveal, "Title", "NEW RECIPE DISCOVERED!", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 8), 20)
	revealTitle.TextColor3 = YELLOW
	center(revealTitle)
	local revealHolder = Instance.new("Frame")
	revealHolder.BackgroundTransparency = 1
	revealHolder.Size = UDim2.new(1, 0, 0, 150)
	revealHolder.Position = UDim2.fromOffset(0, 50)
	revealHolder.Parent = reveal
	local revealName = Ui.label(reveal, "Name", "", UDim2.new(1, 0, 0, 36), UDim2.new(0, 0, 1, -42), 26)
	center(revealName)
	revealTitle.ZIndex = 22
	revealHolder.ZIndex = 21
	revealName.ZIndex = 22
	local revealScale = Instance.new("UIScale")
	revealScale.Parent = reveal
	local revealToken = 0
	local known: { [string]: boolean }? = nil
	local function showReveal(speciesId: string)
		revealToken += 1
		local token = revealToken
		for _, c in revealHolder:GetChildren() do
			c:Destroy()
		end
		local def = CreatureDefinitions.get(speciesId)
		revealName.Text = def and def.displayName or speciesId
		local okPreview, err = pcall(addCreaturePreview, revealHolder, speciesId)
		if not okPreview then
			warn("[BF] reveal preview failed:", err)
		end
		for _, d in revealHolder:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 22
			end
		end
		revealScale.Scale = 0.5
		reveal.Visible = true
		TweenService:Create(revealScale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.delay(3.5, function()
			if token == revealToken then
				reveal.Visible = false
			end
		end)
	end
	ClientState.onChanged(function(s)
		local now: { [string]: boolean } = s.discovered or {}
		if known then
			for id in now do
				if not known[id] then
					showReveal(id)
				end
			end
		end
		known = now
	end)

	build.Activated:Connect(function()
		if #selected == 2 then
			Remotes.get("StartAssembly"):FireServer(selected[1], selected[2], qty)
			panel.Visible = false
		end
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	-- Step-on pad: the menu opens when you step on the pad and closes when you walk off.
	task.spawn(function()
		local plot = workspace:WaitForChild("FactoryPlot")
		local pad = plot:WaitForChild("RecipeTerminal"):WaitForChild("RecipePad") :: BasePart
		local inside = false
		local acc = 0
		RunService.Heartbeat:Connect(function(dt: number)
			acc += dt
			if acc < 0.1 then
				return
			end
			acc = 0
			local char = Players.LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local now = false
			if root and root:IsA("BasePart") then
				local rel = pad.CFrame:PointToObjectSpace(root.Position)
				local half = pad.Size / 2
				now = math.abs(rel.X) <= half.X and math.abs(rel.Z) <= half.Z and math.abs(rel.Y) <= 8
			end
			if now and not inside then
				local s = ClientState.get()
				if s and s.isOwner == true then
					open()
				end
			elseif inside and not now then
				panel.Visible = false
			end
			inside = now
		end)
	end)
end

return M
