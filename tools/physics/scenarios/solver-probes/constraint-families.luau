-- physics: frames=30 context=server tags=constraints,prismatic,rod,rope,spring,solver-probe studio-version=0.747
-- Unit cubes under anchors with a prismatic constraint limited to 0..3 studs, a rod and a rope of length 2, and a damped
-- spring (stiffness 200, damping 5, free length 1). Nextgen stops the prismatic 0.05 past its limit (the contact
-- allowance) and treats the spring as an implicit force rather than a constraint row.
workspace.Gravity = 196.2
local function hang(x, label, make)
	local top = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 1, 0) })
	local cube = PH.part({ CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, -2, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1) })
	local a0 = Instance.new("Attachment")
	a0.Position, a0.Axis, a0.SecondaryAxis = Vector3.new(0, -0.5, 0), Vector3.new(0, -1, 0), Vector3.new(1, 0, 0)
	a0.Parent = top
	local a1 = Instance.new("Attachment")
	a1.Position, a1.Axis, a1.SecondaryAxis = Vector3.new(0, 0.5, 0), Vector3.new(0, -1, 0), Vector3.new(1, 0, 0)
	a1.Parent = cube
	local c = make()
	c.Attachment0, c.Attachment1 = a0, a1
	c.Parent = cube
	PH.trace(cube, label)
end
hang(-9, "prismatic", function() local c = Instance.new("PrismaticConstraint") c.LimitsEnabled, c.LowerLimit, c.UpperLimit = true, 0, 3 return c end)
hang(-3, "rod", function() local c = Instance.new("RodConstraint") c.Length = 2 return c end)
hang(3, "rope", function() local c = Instance.new("RopeConstraint") c.Length = 2 return c end)
hang(9, "spring-damped", function() local c = Instance.new("SpringConstraint") c.FreeLength, c.Stiffness, c.Damping = 1, 200, 5 return c end)
PH.run(30)
