--!strict
-- Fixed machine positions (plot-local == world, single plot in M1). GAME_DESIGN §11. Floor 72 x 60.
-- Floor top is y = 0; plot center at the origin. Back wall (dispensers) at -Z, front door at +Z.
local EconomyConfig = require(script.Parent.EconomyConfig)

local M = {}

M.FloorSize = Vector3.new(72, 1, 60) -- initial size; expansion upgrades proposed (DECISIONS D-08)
M.PlotOrigin = Vector3.new(0, 0, 0)

M.DispenserBins = {
	{ material = "snack", pos = Vector3.new(-16, 0, -25.5) },
	{ material = "scrap", pos = Vector3.new(0, 0, -25.5) },
	{ material = "slime", pos = Vector3.new(16, 0, -25.5) },
}
M.DispenserBaseSize = Vector3.new(12, 10, 9) -- big stations (was 6x6x6)
M.CollectPadSize = Vector3.new(12, 0.4, 8) -- step-on collect pad in front of each station
M.CollectPadOffsetZ = 9.5 -- pad centre distance in front of the bin (toward the factory)
M.RecipeTerminalPos = Vector3.new(-24, 0, -6)
M.AssemblerPos = Vector3.new(-10, 0, -6)
M.ScannerPos = Vector3.new(30, 0, 10)
M.ShippingPos = Vector3.new(10, 0, 24)
M.Assembler2Pos = Vector3.new(-10, 0, 10) -- purchasable second machine
M.SpawnPos = Vector3.new(-18, 0.5, 22)

-- Conveyor waypoints (belt surface height 1.2). Segment 1 = points 1..3 (ends at scanner),
-- segment 2 = points 3..5 (ends at shipping dock).
M.ConveyorWaypoints = {
	Vector3.new(-4.5, 1.2, -6),
	Vector3.new(30, 1.2, -6),
	Vector3.new(30, 1.2, 10),
	Vector3.new(30, 1.2, 24),
	Vector3.new(14, 1.2, 24),
}
M.SegmentRanges = { { 1, 3 }, { 3, 5 } }

function M.segmentPoints(segment: number): { Vector3 }
	local r = M.SegmentRanges[segment]
	local pts = {}
	for i = r[1], r[2] do
		table.insert(pts, M.ConveyorWaypoints[i])
	end
	return pts
end

function M.pathLength(pts: { Vector3 }): number
	local len = 0
	for i = 2, #pts do
		len += (pts[i] - pts[i - 1]).Magnitude
	end
	return len
end

function M.segmentDuration(segment: number): number
	return M.pathLength(M.segmentPoints(segment)) / EconomyConfig.ConveyorSpeed
end

-- Position along a polyline for alpha in [0,1] (by distance).
function M.positionAt(pts: { Vector3 }, alpha: number): Vector3
	local total = M.pathLength(pts)
	local target = math.clamp(alpha, 0, 1) * total
	local acc = 0
	for i = 2, #pts do
		local seg = (pts[i] - pts[i - 1]).Magnitude
		if acc + seg >= target and seg > 0 then
			return pts[i - 1]:Lerp(pts[i], (target - acc) / seg)
		end
		acc += seg
	end
	return pts[#pts]
end

-- QC needle position 0..1 (triangle wave) given seconds since scan start.
function M.needlePosition(elapsed: number): number
	local sweep = EconomyConfig.Qc.SweepSeconds
	local x = (math.max(elapsed, 0) / sweep) % 2
	if x <= 1 then
		return x
	end
	return 2 - x
end

return M
