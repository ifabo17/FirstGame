--!strict
-- Tiny UI helpers. Layout is scale-based with pixel size constraints; one UIScale per top-level element,
-- never below 1 so buttons stay >= 44 px.
local M = {}

M.MIN_BUTTON = 48 -- px, above the 44 px minimum
M.Font = Enum.Font.GothamBold

local scales: { UIScale } = {}

local function computeScale(): number
	local cam = workspace.CurrentCamera
	local y = if cam then cam.ViewportSize.Y else 720
	return math.clamp(y / 720, 1, 1.5)
end

function M.addScale(gui: GuiObject)
	local s = Instance.new("UIScale")
	s.Scale = computeScale()
	s.Parent = gui
	table.insert(scales, s)
end

function M.watchViewport()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		local v = computeScale()
		for _, s in scales do
			s.Scale = v
		end
	end)
end

function M.frame(parent: Instance, name: string, size: UDim2, pos: UDim2, anchor: Vector2, color: Color3, transparency: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.AnchorPoint = anchor
	f.BackgroundColor3 = color
	f.BackgroundTransparency = transparency or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = f
	return f
end

function M.label(parent: Instance, name: string, text: string, size: UDim2, pos: UDim2, textSize: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.Text = text
	l.Font = M.Font
	l.TextSize = textSize
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

function M.button(parent: Instance, name: string, text: string, size: UDim2, pos: UDim2, anchor: Vector2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.Position = pos
	b.AnchorPoint = anchor
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.Text = text
	b.Font = M.Font
	b.TextSize = 20
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = true
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	return b
end

return M
