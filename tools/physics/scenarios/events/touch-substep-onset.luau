-- physics: frames=30 context=server tags=touch,filters
-- Which pose inside a frame a Touched/TouchEnded is seen on: block or ball movers at 30 studs/s (0.125 stud per 240 Hz
-- substep) cross an anchored wall, either as CanCollide=false or held apart by a NoCollisionConstraint. Lane gaps put the
-- first overlap (0.0625 deep) after substep 1, 2, 3 or 4 of the same frame when the motion starts in PH2's step (the traces
-- say where it really falls); "Born" lanes move from creation.
workspace.Gravity = 0
local V = Vector3.new
local lane = 0
local function make(shape, kind, onset, born)
	lane += 1
	local name = string.format("%s%s%d%s", shape, kind, onset, if born then "Born" else "")
	local z = lane * 8
	local wall = PH.part({ Name = name .. "Wall", Anchored = true, Size = V(2, 4, 4), Position = V(0, 40, z),
		CanCollide = kind ~= "Sensor" })
	local gap = 1 + 0.125 * onset + 0.0625
	local mover = PH.part({ Name = name, Size = V(2, 2, 2), Position = V(-2 - gap, 40, z),
		Shape = if shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block, CanCollide = kind ~= "Sensor" })
	mover:SetNetworkOwner(nil)
	if kind == "Held" then
		local c = Instance.new("NoCollisionConstraint")
		c.Part0, c.Part1, c.Parent = wall, mover, wall
	end
	PH.trace(mover, name)
	PH.watch(wall.Touched, name .. "-begin", function(hit) return hit.Name end)
	PH.watch(wall.TouchEnded, name .. "-end", function(hit) return hit.Name end)
	if born then mover.AssemblyLinearVelocity = V(30, 0, 0) else PH.at(2, function() mover.AssemblyLinearVelocity = V(30, 0, 0) end) end
end
for _, shape in { "Block", "Ball" } do
	for _, kind in { "Sensor", "Held" } do
		for onset = 0, 3 do make(shape, kind, onset, false) end
	end
	make(shape, "Sensor", 0, true)
	make(shape, "Sensor", 2, true)
end
PH.run(30)
