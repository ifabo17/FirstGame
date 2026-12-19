--!strict
-- Builds the placeholder factory from code (no Studio, no asset IDs). Every part anchored.
-- Machine models expose: Lamp (Part), attribute LampState, and ProximityPrompts used by services.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FactoryLayout = require(Shared:WaitForChild("FactoryLayout"))
local MachineStates = require(Shared:WaitForChild("MachineStates"))
local MaterialDefinitions = require(Shared:WaitForChild("MaterialDefinitions"))
local Types = require(Shared:WaitForChild("Types"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))

local GRAY = Color3.fromRGB(120, 125, 135)
local DARK = Color3.fromRGB(60, 64, 74)
local BLUE = Color3.fromHex("#3274D9")

local function mk(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Floating info sign (rate indicator) above a machine.
local function infoSign(parent: BasePart, name: string, studsUp: number, text: string, color: Color3)
	local bb = Instance.new("BillboardGui")
	bb.Name = name
	bb.Size = UDim2.fromOffset(300, 70)
	bb.StudsOffset = Vector3.new(0, studsUp, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	bb.Parent = parent
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.2
	t.Text = text
	t.Parent = bb
end

local function lamp(model: Model, pos: Vector3)
	local l = mk(model, "Lamp", Vector3.new(1, 1, 1), CFrame.new(pos), BLUE, Enum.Material.Neon, Enum.PartType.Ball)
	l.CanCollide = false
	l:SetAttribute("LampState", "idle")
end

local function buildDispenser(plot: Model)
	local m = Instance.new("Model")
	m.Name = "Dispenser"
	for _, bin in FactoryLayout.DispenserBins do
		local def = MaterialDefinitions.Defs[bin.material :: Types.MaterialId]
		local bs = FactoryLayout.DispenserBaseSize
		mk(m, "Base_" .. bin.material, bs, CFrame.new(bin.pos + Vector3.new(0, bs.Y / 2, 0)), GRAY)
		local binPart = mk(m, "Bin_" .. bin.material, Vector3.new(9, 6, 6), CFrame.new(bin.pos + Vector3.new(0, bs.Y + 3, 0)), def.color, Enum.Material.SmoothPlastic)
		-- Production-rate indicator: current rate and the best rate reachable with all speed upgrades.
		local perSecond = 1 / EconomyConfig.dispenserInterval(0)
		infoSign(binPart, "RateSign", 6, ("%s\n+%.2f / s"):format(string.upper(def.displayName), perSecond), Color3.fromRGB(255, 255, 255))
		-- Step-on pad: glows in the material colour; the server collects while the owner stands on it.
		local pad = mk(m, "CollectPad", FactoryLayout.CollectPadSize, CFrame.new(bin.pos + Vector3.new(0, 0.2, FactoryLayout.CollectPadOffsetZ)), def.color, Enum.Material.Neon)
		pad.CanCollide = false
		pad:SetAttribute("Material", bin.material)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Top
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 30
		sg.Parent = pad
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Text = "STEP HERE\n" .. string.upper(def.displayName)
		lbl.TextColor3 = Color3.fromRGB(20, 25, 35)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextScaled = true
		lbl.Parent = sg
	end
	lamp(m, FactoryLayout.DispenserBins[2].pos + Vector3.new(0, 15, 0))
	m.Parent = plot
end

local function buildTerminal(plot: Model)
	local m = Instance.new("Model")
	m.Name = "RecipeTerminal"
	local pos = FactoryLayout.RecipeTerminalPos
	mk(m, "Body", Vector3.new(4, 5, 3), CFrame.new(pos + Vector3.new(0, 2.5, 0)), GRAY)
	local screen = mk(m, "Screen", Vector3.new(3.2, 2, 0.3), CFrame.new(pos + Vector3.new(0, 4, 1.6)), Color3.fromRGB(40, 220, 200), Enum.Material.Neon)
	screen.Name = "Screen"
	-- Step-on pad in front of the terminal (replaces the E prompt): the client opens the menu while you stand on it.
	local pad = mk(m, "RecipePad", Vector3.new(8, 0.4, 8), CFrame.new(pos + Vector3.new(0, 0.2, 6.5)), Color3.fromRGB(40, 220, 200), Enum.Material.Neon)
	pad.CanCollide = false
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.Parent = pad
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = "STEP HERE\nRECIPES"
	lbl.TextColor3 = Color3.fromRGB(20, 25, 35)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = sg
	lamp(m, pos + Vector3.new(0, 6, 0))
	m.Parent = plot
end

local function buildAssembler(plot: Model)
	local m = Instance.new("Model")
	m.Name = "Assembler"
	m:SetAttribute("State", "idle")
	local pos = FactoryLayout.AssemblerPos
	mk(m, "Base", Vector3.new(10, 1, 10), CFrame.new(pos + Vector3.new(0, 0.5, 0)), DARK)
	local glass = mk(m, "Glass", Vector3.new(8, 8, 8), CFrame.new(pos + Vector3.new(0, 5, 0)), Color3.fromRGB(180, 230, 255), Enum.Material.Glass)
	glass.Transparency = 0.6
	glass.CanCollide = false
	local armA = mk(m, "ArmA", Vector3.new(0.8, 5, 0.8), CFrame.new(pos + Vector3.new(-2, 4, 0)), Color3.fromRGB(240, 130, 40))
	local armB = mk(m, "ArmB", Vector3.new(0.8, 5, 0.8), CFrame.new(pos + Vector3.new(2, 4, 0)), Color3.fromRGB(240, 130, 40))
	armA.CanCollide = false
	armB.CanCollide = false
	armA:SetAttribute("BaseCFrame", armA.CFrame)
	armB:SetAttribute("BaseCFrame", armB.CFrame)
	-- Outlet slot toward the conveyor start.
	mk(m, "Outlet", Vector3.new(2, 1, 3), CFrame.new(FactoryLayout.ConveyorWaypoints[1] + Vector3.new(0, -0.7, 0)), DARK)
	lamp(m, pos + Vector3.new(0, 10, 0))
	m.Parent = plot
end

local function buildConveyor(plot: Model)
	local m = Instance.new("Model")
	m.Name = "Conveyor"
	local pts = FactoryLayout.ConveyorWaypoints
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local mid = (a + b) / 2 + Vector3.new(0, -0.7, 0)
		local len = (b - a).Magnitude
		mk(m, "Belt" .. i, Vector3.new(3, 0.4, len), CFrame.lookAt(mid, mid + (b - a)), Color3.fromRGB(45, 48, 56))
		local dir = (b - a).Unit
		local n = math.max(1, math.floor(len / 6))
		for k = 1, n do
			local p = a + dir * (len * (k - 0.5) / n) + Vector3.new(0, -0.45, 0)
			local base = CFrame.lookAt(p, p + dir)
			for _, sign in { -1, 1 } do
				local arm = mk(m, "Arrow", Vector3.new(0.3, 0.1, 1.2), base * CFrame.Angles(0, math.rad(35) * sign, 0) * CFrame.new(0, 0, 0.5), Color3.fromRGB(255, 200, 60), Enum.Material.Neon)
				arm.CanCollide = false
			end
		end
	end
	m.Parent = plot
end

local function buildScanner(plot: Model)
	local m = Instance.new("Model")
	m.Name = "QcScanner"
	local pos = FactoryLayout.ScannerPos
	mk(m, "PostL", Vector3.new(1, 7, 1), CFrame.new(pos + Vector3.new(-3, 3.5, 0)), GRAY)
	mk(m, "PostR", Vector3.new(1, 7, 1), CFrame.new(pos + Vector3.new(3, 3.5, 0)), GRAY)
	mk(m, "Top", Vector3.new(7, 1, 1.5), CFrame.new(pos + Vector3.new(0, 7.5, 0)), GRAY)
	local beam = mk(m, "Beam", Vector3.new(5, 0.2, 0.2), CFrame.new(pos + Vector3.new(0, 6.5, 0)), Color3.fromRGB(255, 70, 70), Enum.Material.Neon)
	beam.CanCollide = false
	lamp(m, pos + Vector3.new(0, 9, 0))
	m.Parent = plot
end

local function buildShipping(plot: Model)
	local m = Instance.new("Model")
	m.Name = "ShippingTerminal"
	local pos = FactoryLayout.ShippingPos
	mk(m, "Body", Vector3.new(6, 4, 6), CFrame.new(pos + Vector3.new(0, 2, 0)), GRAY)
	mk(m, "Panel", Vector3.new(4, 2, 0.4), CFrame.new(pos + Vector3.new(0, 3, 3.2)), Color3.fromRGB(80, 230, 120), Enum.Material.Neon)
	-- Step-on pad: the server ships the creature waiting at the dock while the owner stands here.
	local pad = mk(m, "ShipPad", Vector3.new(8, 0.4, 8), CFrame.new(pos + Vector3.new(0, 0.2, 8)), Color3.fromRGB(80, 230, 120), Enum.Material.Neon)
	pad.CanCollide = false
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.Parent = pad
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = "STEP HERE\nSHIP"
	lbl.TextColor3 = Color3.fromRGB(20, 25, 35)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = sg
	lamp(m, pos + Vector3.new(0, 5.5, 0))
	m.Parent = plot
end

local M = {}

function M.Build(): Model
	local plot = Instance.new("Model")
	plot.Name = "FactoryPlot"
	local size = FactoryLayout.FloorSize
	mk(plot, "Floor", size, CFrame.new(0, -size.Y / 2, 0), Color3.fromRGB(95, 100, 110))
	local hx, hz = size.X / 2, size.Z / 2
	mk(plot, "WallBack", Vector3.new(size.X, 5, 1), CFrame.new(0, 2.5, -hz), DARK)
	mk(plot, "WallLeft", Vector3.new(1, 5, size.Z), CFrame.new(-hx, 2.5, 0), DARK)
	mk(plot, "WallRight", Vector3.new(1, 5, size.Z), CFrame.new(hx, 2.5, 0), DARK)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "FactorySpawn"
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.CFrame = CFrame.new(FactoryLayout.SpawnPos) * CFrame.Angles(0, math.rad(180), 0)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = BLUE
	spawn.Parent = plot

	buildDispenser(plot)
	buildTerminal(plot)
	buildAssembler(plot)
	buildConveyor(plot)
	buildScanner(plot)
	buildShipping(plot)
	plot.Parent = workspace
	return plot
end

-- Sets a machine's status lamp color; writes only when the state changes.
function M.SetLamp(plot: Model, machineName: string, state: Types.LampState)
	local machine = plot:FindFirstChild(machineName)
	local l = machine and machine:FindFirstChild("Lamp")
	if l and l:IsA("BasePart") and l:GetAttribute("LampState") ~= state then
		l:SetAttribute("LampState", state)
		l.Color = MachineStates.Colors[state]
	end
end

return M
