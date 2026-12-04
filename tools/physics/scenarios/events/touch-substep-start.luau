-- physics: frames=30 context=server tags=touch,filters
-- Follow-up to touch-substep-onset: there, blocks set moving at PH2 were seen on a world-phase-dependent pose inside the
-- frame, while blocks moving from creation were seen only on frame-start poses. Here CanCollide=false blocks at 30 studs/s
-- cross an anchored wall after being set moving at PH1, PH2 or PH3 ("Start"), moving from creation ("Born"), or moving from
-- creation, stopped at PH2 and set moving again at PH3 ("Restart"). Lane gaps put the first overlap (0.0625 deep) one, two,
-- three or four substeps into a frame for the scripted starts; the traces give the rest.
workspace.Gravity = 0
local V = Vector3.new
local lane = 0
local function make(name, onset)
	lane += 1
	local z = lane * 8
	local wall = PH.part({ Name = name .. "Wall", Anchored = true, CanCollide = false, Size = V(2, 4, 4), Position = V(0, 40, z) })
	local mover = PH.part({ Name = name, Size = V(2, 2, 2), Position = V(-3.0625 - 0.125 * onset, 40, z), CanCollide = false })
	mover:SetNetworkOwner(nil)
	PH.trace(mover, name)
	PH.watch(wall.Touched, name .. "-begin", function(hit) return hit.Name end)
	PH.watch(wall.TouchEnded, name .. "-end", function(hit) return hit.Name end)
	return mover
end
local move = V(30, 0, 0)
for onset = 0, 3 do
	for start = 1, 3 do
		local mover = make(string.format("Start%d-%d", start, onset), onset)
		PH.at(start, function() mover.AssemblyLinearVelocity = move end)
	end
	make(string.format("Born-%d", onset), onset).AssemblyLinearVelocity = move
	local restart = make(string.format("Restart-%d", onset), onset)
	restart.AssemblyLinearVelocity = move
	PH.at(2, function() restart.AssemblyLinearVelocity = Vector3.zero end)
	PH.at(3, function() restart.AssemblyLinearVelocity = move end)
end
PH.run(30)
