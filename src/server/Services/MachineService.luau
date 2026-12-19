--!strict
-- Purchasable machines. Server-authoritative. Assembler Mk2 is bought by standing on the locked Slime
-- pad (the same spot where Slime is collected after the purchase), so there is no extra machine.
-- M1: Mk2 unlocks recipe 2 + Slime. Running two assemblers in parallel comes later.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local PlayerDataService = require(script.Parent.PlayerDataService)
local StateService = require(script.Parent.StateService)
local NotifyService = require(script.Parent.NotifyService)
local EconomyService = require(script.Parent.EconomyService)
local PlotService = require(script.Parent.PlotService)
local InventoryService = require(script.Parent.InventoryService)

local M = {}

local MACHINE = "assembler2"
local DWELL_SECONDS = 1.2 -- stand on the pad this long to buy (prevents accidental purchases)
local FAIL_TOAST_COOLDOWN = 4
local BUY_COLOR = Color3.fromHex("#FFD447")

local slimePad: BasePart? = nil
local dwellStart: number? = nil
local lastFailToast = 0

local function owns(player: Player?): boolean
	if not player then
		return false
	end
	local d = PlayerDataService.Data(player)
	local m: any = if d then d.machines else nil
	return type(m) == "table" and m[MACHINE] == true
end

local function padLabel(): TextLabel?
	local gui = slimePad and slimePad:FindFirstChildOfClass("SurfaceGui")
	return gui and gui:FindFirstChildOfClass("TextLabel")
end

-- Slime station look: locked (buy pad) until the owner has the machine, then a normal collect pad.
local function applyVisuals(owner: Player?)
	local plot = PlotService.GetPlot()
	local owned = owns(owner)
	local cost = EconomyConfig.Machines[MACHINE].cost
	local disp = plot:FindFirstChild("Dispenser")
	local pad = slimePad
	if not disp or not pad then
		return
	end
	local bin = disp:FindFirstChild("Bin_slime") :: Part?
	if bin then
		bin.Transparency = if owned then 0 else 0.6
		-- No rate sign on a machine that has not been purchased yet.
		local sign = bin:FindFirstChild("RateSign") :: BillboardGui?
		if sign then
			sign.Enabled = owned
		end
	end
	pad.Color = if owned then Color3.fromRGB(110, 230, 100) else BUY_COLOR
	local label = padLabel()
	if label then
		label.Text = if owned then "STEP HERE\nSLIME" else ("BUY ASSEMBLER Mk2\n%d coins\n(stand here)"):format(cost)
	end
end

local function buy(player: Player)
	local d = PlayerDataService.Data(player)
	if not d or not PlotService.IsOwner(player) or owns(player) then
		return
	end
	local cfg = EconomyConfig.Machines[MACHINE]
	if not EconomyService.TrySpendCoins(player, cfg.cost) then
		if os.clock() - lastFailToast > FAIL_TOAST_COOLDOWN then
			lastFailToast = os.clock()
			NotifyService.Send(player, "error", ("Not enough coins. %s costs %d."):format(cfg.name, cfg.cost))
		end
		return
	end
	if type(d.machines) ~= "table" then
		d.machines = {}
	end
	d.machines[MACHINE] = true
	InventoryService.AddMaterial(player, "slime", EconomyConfig.Mk2SlimeBonus)
	PlayerDataService.MarkDirty(player)
	StateService.MarkDirty(player)
	applyVisuals(player)
	NotifyService.Send(player, "success", cfg.name .. " online! New recipe unlocked: Gloopcake. +" .. EconomyConfig.Mk2SlimeBonus .. " free Slime!")
end

local function standingOnPad(player: Player): boolean
	local pad = slimePad
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not pad or not root or not root:IsA("BasePart") then
		return false
	end
	local rel = pad.CFrame:PointToObjectSpace(root.Position)
	local half = pad.Size / 2
	return math.abs(rel.X) <= half.X and math.abs(rel.Z) <= half.Z and math.abs(rel.Y) <= 8
end

-- Runs inside the central production tick (no loop of its own).
function M.Tick(now: number)
	local owner = PlotService.GetOwner()
	if not owner or not slimePad or owns(owner) then
		dwellStart = nil
		return
	end
	local label = padLabel()
	local cost = EconomyConfig.Machines[MACHINE].cost
	if standingOnPad(owner) then
		local started = dwellStart or now
		dwellStart = started
		local left = DWELL_SECONDS - (now - started)
		if left <= 0 then
			dwellStart = nil
			buy(owner)
		elseif label then
			label.Text = ("BUYING...\n%d coins"):format(cost)
		end
	elseif dwellStart then
		dwellStart = nil
		if label then
			label.Text = ("BUY ASSEMBLER Mk2\n%d coins\n(stand here)"):format(cost)
		end
	end
end

function M.Init()
	PlotService.OnAssigned(function(player)
		applyVisuals(player)
	end)
	PlotService.OnReleased(function(_)
		dwellStart = nil
		applyVisuals(nil)
	end)
end

function M.Start()
	local disp = PlotService.GetPlot():FindFirstChild("Dispenser")
	if disp then
		for _, d in disp:GetChildren() do
			if d:IsA("BasePart") and d.Name == "CollectPad" and d:GetAttribute("Material") == "slime" then
				slimePad = d
			end
		end
	end
	applyVisuals(nil)
end

return M
