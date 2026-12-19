--!strict
-- Purchasable machines. Server-authoritative: the Buy prompt is handled here, coins are spent here,
-- and the factory visuals (locked vs owned) are updated here. M1: Assembler Mk2 unlocks recipe 2 + Slime.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local RateLimiter = require(script.Parent.RateLimiter)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StateService = require(script.Parent.StateService)
local NotifyService = require(script.Parent.NotifyService)
local EconomyService = require(script.Parent.EconomyService)
local PlotService = require(script.Parent.PlotService)

local M = {}

local MACHINE = "assembler2"
local OWNED_COLOR = Color3.fromRGB(180, 230, 255)
local LOCKED_GLASS = Color3.fromRGB(110, 115, 125)
local LOCKED_PAD = Color3.fromRGB(95, 100, 110)

local function owns(player: Player?): boolean
	if not player then
		return false
	end
	local d = PlayerDataService.Data(player)
	local m: any = if d then d.machines else nil
	return type(m) == "table" and m[MACHINE] == true
end

-- Updates the (single, shared in M1) plot's visuals for the given owner (nil = nobody owns it).
local function applyVisuals(owner: Player?)
	local plot = PlotService.GetPlot()
	local owned = owns(owner)
	local cfg = EconomyConfig.Machines[MACHINE]

	local a2 = plot:FindFirstChild("Assembler2")
	if a2 then
		local glass = a2:FindFirstChild("Glass") :: Part?
		if glass then
			glass.Color = if owned then OWNED_COLOR else LOCKED_GLASS
			glass.Transparency = if owned then 0.6 else 0.35
		end
		for _, n in { "ArmA", "ArmB" } do
			local arm = a2:FindFirstChild(n) :: Part?
			if arm then
				arm.Color = if owned then Color3.fromRGB(240, 130, 40) else Color3.fromRGB(90, 90, 95)
			end
		end
		local lampPart = a2:FindFirstChild("Lamp") :: Part?
		if lampPart then
			lampPart:SetAttribute("LampState", if owned then "ready" else "blocked")
		end
		local base = a2:FindFirstChild("Base")
		local prompt = base and base:FindFirstChild("BuyPrompt") :: ProximityPrompt?
		if prompt then
			prompt.Enabled = not owned
			prompt.ActionText = ("Buy for %d coins"):format(cfg.cost)
		end
		local sign = base and base:FindFirstChild("Sign") :: BillboardGui?
		local text = sign and sign:FindFirstChild("Text") :: TextLabel?
		if text then
			text.Text = if owned then cfg.name .. " (owned)" else ("%s\nLOCKED: %d coins"):format(cfg.name, cfg.cost)
		end
	end

	-- The Slime station is locked until the machine is bought.
	local disp = plot:FindFirstChild("Dispenser")
	if disp then
		local bin = disp:FindFirstChild("Bin_slime") :: Part?
		local pad: BasePart? = nil
		for _, d in disp:GetChildren() do
			if d:IsA("BasePart") and d.Name == "CollectPad" and d:GetAttribute("Material") == "slime" then
				pad = d
			end
		end
		local slimeColor = Color3.fromRGB(110, 230, 100)
		if bin then
			bin.Transparency = if owned then 0 else 0.6
		end
		if pad then
			pad.Color = if owned then slimeColor else LOCKED_PAD
			pad.Material = if owned then Enum.Material.Neon else Enum.Material.SmoothPlastic
			local gui = pad:FindFirstChildOfClass("SurfaceGui")
			local label = gui and gui:FindFirstChildOfClass("TextLabel")
			if label then
				label.Text = if owned then "STEP HERE\nSLIME" else "LOCKED\nBuy Assembler Mk2"
			end
		end
	end
end

local function buy(player: Player)
	local rl = EconomyConfig.RateLimits.Prompt
	if not RateLimiter.allow(player, "Prompt", rl.rate, rl.burst) then
		return
	end
	if not PlotService.IsOwner(player) then
		return NotifyService.Send(player, "info", "This is not your factory.")
	end
	local d = PlayerDataService.Data(player)
	if not d then
		return
	end
	if owns(player) then
		return NotifyService.Send(player, "info", "You already own this machine.")
	end
	local cfg = EconomyConfig.Machines[MACHINE]
	if not EconomyService.TrySpendCoins(player, cfg.cost) then
		return NotifyService.Send(player, "error", ("Not enough coins. %s costs %d."):format(cfg.name, cfg.cost))
	end
	if d.machines == nil then
		d.machines = {}
	end
	d.machines[MACHINE] = true
	PlayerDataService.MarkDirty(player)
	StateService.MarkDirty(player)
	applyVisuals(player)
	NotifyService.Send(player, "success", cfg.name .. " online! New recipe unlocked: Gloopcake (needs Slime).")
end

function M.Init()
	PlotService.OnAssigned(function(player)
		applyVisuals(player)
	end)
	PlotService.OnReleased(function(_)
		applyVisuals(nil)
	end)
end

function M.Start()
	local a2 = PlotService.GetPlot():FindFirstChild("Assembler2")
	local base = a2 and a2:FindFirstChild("Base")
	local prompt = base and base:FindFirstChild("BuyPrompt") :: ProximityPrompt?
	if prompt then
		prompt.Triggered:Connect(buy)
	end
	applyVisuals(nil)
end

return M
