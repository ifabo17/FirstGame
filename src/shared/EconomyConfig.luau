--!strict
-- All tunable economy numbers (GAME_DESIGN §8). This module is the truth for the build.
local M = {}

-- M1 OVERRIDE: slime is normally unlocked at level 2 and Gloopcake at level 2 (GAME_DESIGN §3/§5).
-- So that M1 can exercise two recipes at level 1, slime + Gloopcake are treated as unlocked from level 1.
-- Set to false in M3 when real level gating returns.
M.M1_UNLOCK_ALL_PROTOTYPE = true

M.StartingCoins = 50
M.StartingMaterials = { scrap = 4, snack = 4, slime = 0, foam = 0, spark = 0 }

-- Storage capacity per material, indexed by (upgrades.storage + 1).
M.StorageCapByLevel = { 10, 15, 20, 30, 40 }
M.CreatureStorageCap = 20
-- Rebirth (system comes later): each rebirth raises the max carried per material and the dispenser stock cap.
M.RebirthCapBonus = 10

M.DispenserIntervalSeconds = 3 -- 1 unit / 3 s per unlocked material
M.DispenserCapacity = 10 -- base; + RebirthCapBonus per rebirth
M.DispenserPrefill = 4 -- "pre-filled" so the first collect is satisfying (GAME_DESIGN §9)

M.AssemblySeconds = 5
M.MaxCreaturesInFlight = 4 -- belt + scanner + shipping dock; assembler blocks beyond this

-- Conveyor
M.ConveyorSpeed = 24 -- studs per second (path ~80 studs => ~3.3 s end to end; raised from 15 on CEO request)

-- Levels: L2 at 60 XP, then x1.6 per level.
M.XpForLevel2 = 60
M.XpGrowth = 1.6
M.MaxLevel = 10
M.XpPerShipBase = 10 -- Standard, tier 1. ASSUMPTION: scaled by tier and by quality multiplier.

M.QualityMultiplier = { Standard = 1.0, Fine = 1.25, Perfect = 1.5 } :: { [string]: number }

-- Quality control (GAME_DESIGN §6). Bar positions are 0..1.
M.Qc = {
	TimeoutSeconds = 4,
	SweepSeconds = 1.4, -- one direction end to end
	GreenCenter = 0.5,
	GreenHalfWidth = 0.15, -- green zone = 30% of bar (>= 25%)
	YellowHalfWidth = 0.30, -- yellow = band outside green up to this half width
	LatencyAllowance = 0.08, -- seconds subtracted from tap time on the server
}

-- Orders (GAME_DESIGN §7)
M.OrderSlots = 3
M.OrderReplaceSeconds = 10
M.FirstOrder = { species = "toastopod", qty = 1, coins = 30, xp = 20 }
M.OrderMaxQty = 3
M.OrderCoinMultiplier = 1.2 -- reward = qty * baseValue * this
M.OrderXpPerCreature = 20

M.FirstUpgradeCost = 100

-- Purchasable machines (CEO 2026-12-19): the start has ONE recipe (Toastopod). Buying Assembler Mk2
-- unlocks the next recipe and its extra material. In M1 the Mk2 unlocks recipes only; running two
-- assemblers in parallel is a later step.
M.Machines = {
	assembler2 = { name = "Assembler Mk2", cost = 100 },
} :: { [string]: { name: string, cost: number } }
M.MaterialMachine = { slime = "assembler2" } :: { [string]: string } -- material id -> machine required
M.CreatureMachine = { gloopcake = "assembler2" } :: { [string]: string } -- creature id -> machine required

-- Autosave
M.AutosaveSeconds = 120

-- Rate limits (token bucket): rate per second, burst
M.RateLimits = {
	StartAssembly = { rate = 2, burst = 4 },
	QcTap = { rate = 5, burst = 5 },
	SkipTutorial = { rate = 1, burst = 2 },
	RequestState = { rate = 1, burst = 3 },
	Prompt = { rate = 3, burst = 5 },
}

function M.xpForNextLevel(level: number): number
	-- XP total required to reach level+1.
	local need = M.XpForLevel2
	for _ = 2, level do
		need = math.floor(need * M.XpGrowth)
	end
	return need
end

function M.storageCap(storageUpgradeLevel: number, rebirths: number?): number
	local idx = math.clamp(storageUpgradeLevel + 1, 1, #M.StorageCapByLevel)
	return M.StorageCapByLevel[idx] + math.max(0, rebirths or 0) * M.RebirthCapBonus
end

return M
