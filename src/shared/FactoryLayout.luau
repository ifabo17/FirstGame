--!strict
-- Fixed machine positions (plot-local == world, single plot in M1). GAME_DESIGN §11. Floor 90 x 90.
-- Floor top is y = 0; plot center at the origin. Back wall (dispensers) at -Z, front door at +Z.
local EconomyConfig = require(script.Parent.EconomyConfig)

local M = {}

M.FloorSize = Vector3.new(90, 1, 90) -- initial size; expansion upgrades proposed (DECISIONS D-08)
M.PlotOrigin = Vector3.new(0, 0, 0)

M.DispenserBins = {
	{ material = "snack", pos = Vector3.new(-20, 0, -39) },
	{ material = "scrap", pos = Vector3.new(0, 0, -39) },
	{ material = "slime", pos = Vector3.new(20, 0, -39) },
}
M.DispenserBaseSize = Vector3.new(12, 10, 9) -- big stations (was 6x6x6)
M.CollectPadSize = Vector3.new(12, 0.4, 12) -- square step-on collect pad in front of each station
M.CollectPadOffsetZ = 11 -- pad centre distance in front of the bin (toward the factory)
M.RecipeTerminalPos = Vector3.new(-34, 0, -6) -- step-on pad sits 6.5 studs south of it
M.AssemblerPos = Vector3.new(-14, 0, -6)
M.ScannerPos = Vector3.new(36, 0, 10)
M.ShippingPos = Vector3.new(20, 0, 26) -- terminal faces south; step-on ship pad 8 studs south of it
M.SpawnPos = Vector3.new(-30, 0.5, 26)

-- Conveyor waypoints (belt surface height 1.2). Segment 1 = points 1..3 (ends at scanner),
-- segment 2 = points 3..5 (ends at shipping dock).
M.ConveyorWaypoints = {
	Vector3.new(-8.5, 1.2, -6),
	Vector3.new(36, 1.2, -6),
	Vector3.new(36, 1.2, 10),
	Vector3.new(36, 1.2, 26),
	Vector3.new(28, 1.2, 26),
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

return M
