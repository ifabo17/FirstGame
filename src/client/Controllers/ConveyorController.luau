--!strict
-- Client-side conveyor visuals. Models are anchored and tweened along server-defined waypoints;
-- the server decides arrival times (it sends start time + duration per segment).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local FactoryLayout = require(Shared:WaitForChild("FactoryLayout"))
local CreatureModelFactory = require(Shared:WaitForChild("CreatureModelFactory"))

type Entry = { model: Model, driver: NumberValue?, tween: Tween?, conn: RBXScriptConnection? }

local entries: { [string]: Entry } = {}
local folder: Folder

local M = {}

local function stopMotion(e: Entry)
	if e.tween then
		e.tween:Cancel()
	end
	if e.conn then
		e.conn:Disconnect()
	end
	if e.driver then
		e.driver:Destroy()
	end
	e.tween, e.conn, e.driver = nil, nil, nil
end

local function remove(id: string)
	local e = entries[id]
	if e then
		stopMotion(e)
		e.model:Destroy()
		entries[id] = nil
	end
end

local function place(model: Model, pts: { Vector3 }, alpha: number)
	local pos = FactoryLayout.positionAt(pts, alpha) + Vector3.new(0, -0.5, 0)
	local ahead = FactoryLayout.positionAt(pts, math.min(1, alpha + 0.03)) + Vector3.new(0, -0.5, 0)
	local dir = Vector3.new(ahead.X - pos.X, 0, ahead.Z - pos.Z)
	if dir.Magnitude > 0.01 then
		model:PivotTo(CFrame.lookAt(pos, pos + dir))
	else
		model:PivotTo(CFrame.new(pos))
	end
end

function M.Init()
	folder = Instance.new("Folder")
	folder.Name = "ClientCreatures"
	folder.Parent = workspace

	Remotes.get("ConveyorMove").OnClientEvent:Connect(function(id: any, species: any, segment: any, startedAt: any, duration: any)
		if type(id) ~= "string" or type(species) ~= "string" or type(segment) ~= "number"
			or type(startedAt) ~= "number" or type(duration) ~= "number" or duration <= 0 then
			return
		end
		local pts = FactoryLayout.segmentPoints(segment)
		if #pts < 2 then
			return
		end
		local e: Entry? = entries[id]
		if not e then
			local model = CreatureModelFactory.build(species)
			model.Parent = folder
			local fresh: Entry = { model = model }
			entries[id] = fresh
			e = fresh
		end
		local entry: Entry = e :: Entry
		stopMotion(entry)
		local alpha0 = math.clamp((workspace:GetServerTimeNow() - startedAt) / duration, 0, 1)
		place(entry.model, pts, alpha0)
		if alpha0 >= 1 then
			return
		end
		local driver = Instance.new("NumberValue")
		driver.Value = alpha0
		local model = entry.model
		entry.driver = driver
		entry.conn = driver.Changed:Connect(function(v: number)
			place(model, pts, v)
		end)
		local tween = TweenService:Create(driver, TweenInfo.new(duration * (1 - alpha0), Enum.EasingStyle.Linear), { Value = 1 })
		entry.tween = tween
		tween:Play()
	end)

	Remotes.get("ConveyorRemove").OnClientEvent:Connect(function(id: any)
		if type(id) == "string" then
			remove(id)
		end
	end)
end

return M
