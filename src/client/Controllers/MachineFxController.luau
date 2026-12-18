--!strict
-- Client-only machine visuals driven by the Assembler "State" attribute. Skipped beyond 120 studs.
local TweenService = game:GetService("TweenService")

local MAX_DISTANCE = 120

local M = {}

function M.Init()
	task.spawn(function()
		local plot = workspace:WaitForChild("FactoryPlot")
		local assembler = plot:WaitForChild("Assembler") :: Model
		local arms = { assembler:WaitForChild("ArmA") :: BasePart, assembler:WaitForChild("ArmB") :: BasePart }
		local tweens: { Tween } = {}

		local function stop()
			for _, t in tweens do
				t:Cancel()
			end
			table.clear(tweens)
			for _, arm in arms do
				local base = arm:GetAttribute("BaseCFrame")
				if typeof(base) == "CFrame" then
					arm.CFrame = base
				end
			end
		end

		local function apply()
			stop()
			if assembler:GetAttribute("State") ~= "processing" then
				return
			end
			local cam = workspace.CurrentCamera
			if cam and (cam.CFrame.Position - assembler:GetPivot().Position).Magnitude > MAX_DISTANCE then
				return
			end
			for i, arm in arms do
				local base = arm:GetAttribute("BaseCFrame")
				if typeof(base) == "CFrame" then
					local sign = if i == 1 then 1 else -1
					local goal = base * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(25) * sign)
					local t = TweenService:Create(arm, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { CFrame = goal })
					table.insert(tweens, t)
					t:Play()
				end
			end
		end

		assembler:GetAttributeChangedSignal("State"):Connect(apply)
		apply()
	end)
end

return M
