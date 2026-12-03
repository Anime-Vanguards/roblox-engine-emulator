-- physics: frames=40 context=server tags=constraints,rope,solver-probe studio-version=0.747
-- Zero gravity. Unit cubes hang on centre-attached ropes from anchors and get 5 studs/s away from the anchor at frame 3:
-- two ropes start 0.1 slack (cube densities 1 and 10) and one starts taut. Nextgen leaves a rope row out of the velocity
-- stage until the rope is taut at the start of a step, then stops the pull exactly (penalty PenaltyScalingRope times the
-- row's effective mass); the next step creeps back by a factor 20/21 per iteration from 5/21 studs/s, because the
-- slack row keeps its stiffness in the Newton matrix.
workspace.Gravity = 0
local writes = {}
local function rope(x, length, density, label)
	local anchor = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 1, 0) })
	local cube = PH.part({ CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 0, 0), CustomPhysicalProperties = PhysicalProperties.new(density, 0.3, 0, 1, 1) })
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -0.5, 0)
	a0.Parent = anchor
	local a1 = Instance.new("Attachment")
	a1.Parent = cube
	local c = Instance.new("RopeConstraint")
	c.Length, c.Attachment0, c.Attachment1 = length, a0, a1
	c.Parent = cube
	PH.trace(cube, label)
	writes[#writes + 1] = function() cube.AssemblyLinearVelocity = Vector3.new(0, -5, 0) end
end
rope(0, 0.6, 1, "slack-d1")
rope(4, 0.6, 10, "slack-d10")
rope(8, 0.5, 1, "taut-d1")
PH.at(3, function() for _, write in writes do write() end end)
PH.run(40)
