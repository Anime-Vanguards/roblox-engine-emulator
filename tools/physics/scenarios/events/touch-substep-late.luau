-- physics: frames=30 context=server tags=touch,filters
-- Follow-up to touch-substep-start: blocks set moving from rest at PH2 or PH3 were seen on a world-phase-dependent pose inside
-- the frame. events/touch-teleport (a block teleported at PH4, set moving at PH6 through a sensor) instead fires begin and end
-- in the same frame in every world phase. Here: "Rest" lanes start from rest at PH5 or PH8; "Tele" lanes are the same but get
-- a small Position write two frames before they start. Slow lanes (30 studs/s) put the first overlap one to four substeps into
-- the frame; "Fast" lanes cross a 2-stud sensor at 600 studs/s (poses 2.5, 0, -2.5, -5 inside the frame, like touch-teleport).
workspace.Gravity = 0
local V = Vector3.new
local lane = 0
local function make(name, x, size, wallSize)
	lane += 1
	local z = lane * 8
	local wall = PH.part({ Name = name .. "Wall", Anchored = true, CanCollide = false, Size = wallSize, Position = V(0, 40, z) })
	local mover = PH.part({ Name = name, Size = size, Position = V(x, 40, z), CanCollide = false })
	mover:SetNetworkOwner(nil)
	PH.trace(mover, name)
	PH.watch(wall.Touched, name .. "-begin", function(hit) return hit.Name end)
	PH.watch(wall.TouchEnded, name .. "-end", function(hit) return hit.Name end)
	return mover
end
local function start(mover, at, velocity, teleport)
	if teleport then PH.at(at - 2, function() mover.Position += V(0, 0.001, 0) end) end
	PH.at(at, function() mover.AssemblyLinearVelocity = velocity end)
end
for _, at in { 5, 8 } do
	for onset = 0, 3 do
		for _, tele in { false, true } do
			local name = string.format("%s%d-%d", if tele then "Tele" else "Rest", at, onset)
			start(make(name, -3.0625 - 0.125 * onset, V(2, 2, 2), V(2, 4, 4)), at, V(30, 0, 0), tele)
		end
	end
end
for _, at in { 5, 6, 8 } do
	for _, tele in { false, true } do
		local name = string.format("Fast%s%d", if tele then "Tele" else "Rest", at)
		start(make(name, 5, V(1, 1, 1), V(2, 2, 2)), at, V(-600, 0, 0), tele)
	end
end
PH.run(30)
