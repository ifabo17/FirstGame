--!strict
-- Placeholder creatures built from parts (<= 25 parts, pivot bottom-center, all anchored, no asset IDs).
-- Used by the client conveyor visuals. Final art replaces these in a later milestone.

local function part(
	parent: Instance,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	offset: CFrame,
	color: Color3
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = offset
	p.Parent = parent
	return p
end

local builders: { [string]: (Model, Part) -> () } = {}

-- Local coordinates: origin at bottom-center of the creature. Parts are positioned relative to root.
builders.toastopod = function(model: Model, root: Part)
	local base = root.CFrame
	local tan = Color3.fromRGB(222, 184, 122)
	local body = part(model, "Body", Enum.PartType.Block, Vector3.new(2.4, 2.2, 1.8), base * CFrame.new(0, 1.5, 0), tan)
	local mesh = Instance.new("SpecialMesh") -- rounded look without any asset ID
	mesh.MeshType = Enum.MeshType.Brick
	mesh.Parent = body
	body.Name = "Body"
	for _, x in { -0.5, 0.5 } do
		part(model, "Eye", Enum.PartType.Ball, Vector3.new(0.6, 0.6, 0.6), base * CFrame.new(x, 1.9, -0.85), Color3.new(1, 1, 1))
	end
	for _, x in { -0.8, 0.8 } do
		for _, z in { -0.5, 0.5 } do
			part(model, "Leg", Enum.PartType.Block, Vector3.new(0.4, 0.5, 0.4), base * CFrame.new(x, 0.25, z), Color3.fromRGB(180, 140, 90))
		end
	end
end

builders.gloopcake = function(model: Model, root: Part)
	local base = root.CFrame
	local cyl = part(model, "Body", Enum.PartType.Cylinder, Vector3.new(1.6, 2.4, 2.4), base * CFrame.new(0, 1.0, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 220, 170))
	cyl.Name = "Body"
	part(model, "Frosting", Enum.PartType.Ball, Vector3.new(2.6, 1.4, 2.6), base * CFrame.new(0, 2.0, 0), Color3.fromRGB(255, 150, 190))
	for _, x in { -1.5, 1.5 } do
		part(model, "Arm", Enum.PartType.Block, Vector3.new(0.5, 1.2, 0.5), base * CFrame.new(x, 1.2, 0), Color3.fromRGB(110, 220, 120))
	end
	for _, x in { -0.5, 0.5 } do
		part(model, "Eye", Enum.PartType.Ball, Vector3.new(0.4, 0.4, 0.4), base * CFrame.new(x, 1.3, -1.15), Color3.new(1, 1, 1))
	end
end

local M = {}

-- Returns a model with PrimaryPart = tiny anchored root at bottom-center.
function M.build(speciesId: string): Model
	local model = Instance.new("Model")
	model.Name = speciesId
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Parent = model
	model.PrimaryPart = root
	local b = builders[speciesId]
	if b then
		b(model, root)
	end
	return model
end

return M
