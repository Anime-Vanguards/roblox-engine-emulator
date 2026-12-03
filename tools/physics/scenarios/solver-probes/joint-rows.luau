-- physics: frames=12 context=server tags=constraints,hinge,prismatic,rod,ballsocket,solver-probe studio-version=0.747
-- Unit cubes near the origin joined at their centres to anchors, in zero gravity, given a velocity write at frame 3 that
-- excites one row family each: ball-socket and hinge point rows (linear), hinge alignment rows (angular), prismatic
-- perpendicular and angular rows, a rod, a hinge motor at 3 rad/s and hinge limits at +-5 degrees. Nextgen's joint rows all
-- use rho h^2 = 250 mu (PenaltyScaling times the row's effective mass).
workspace.Gravity = 0
local writes = {}
local function joint(x, label, make, lin, ang)
	local anchor = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 1, 0) })
	local cube = PH.part({ CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 0, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1) })
	local a0 = Instance.new("Attachment")
	a0.Position, a0.Axis, a0.SecondaryAxis = Vector3.new(0, -1, 0), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)
	a0.Parent = anchor
	local a1 = Instance.new("Attachment")
	a1.Axis, a1.SecondaryAxis = Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)
	a1.Parent = cube
	local c = make(a0, a1)
	c.Attachment0, c.Attachment1 = a0, a1
	c.Parent = cube
	PH.trace(cube, label)
	writes[#writes + 1] = function()
		if lin then cube.AssemblyLinearVelocity = lin end
		if ang then cube.AssemblyAngularVelocity = ang end
	end
end
joint(-15, "ballsocket-lin", function() return Instance.new("BallSocketConstraint") end, Vector3.new(0, 0, 5))
joint(-12, "hinge-lin", function() return Instance.new("HingeConstraint") end, Vector3.new(0, 0, 5))
joint(-9, "hinge-ang", function() return Instance.new("HingeConstraint") end, nil, Vector3.new(5, 0, 0))
joint(-6, "hinge-motor", function() local c = Instance.new("HingeConstraint") c.ActuatorType, c.AngularVelocity, c.MotorMaxTorque, c.MotorMaxAcceleration = Enum.ActuatorType.Motor, 3, 1e6, math.huge return c end)
joint(-3, "hinge-limit", function() local c = Instance.new("HingeConstraint") c.LimitsEnabled, c.LowerAngle, c.UpperAngle = true, -5, 5 return c end, nil, Vector3.new(0, 0, 5))
joint(0, "hinge-limit-r0.5", function() local c = Instance.new("HingeConstraint") c.LimitsEnabled, c.LowerAngle, c.UpperAngle, c.Restitution = true, -5, 5, 0.5 return c end, nil, Vector3.new(0, 0, 5))
joint(3, "prismatic-perp", function(a0, a1) a0.Axis, a1.Axis = Vector3.new(0, -1, 0), Vector3.new(0, -1, 0) return Instance.new("PrismaticConstraint") end, Vector3.new(5, 0, 0))
joint(6, "prismatic-ang", function(a0, a1) a0.Axis, a1.Axis = Vector3.new(0, -1, 0), Vector3.new(0, -1, 0) return Instance.new("PrismaticConstraint") end, nil, Vector3.new(0, 5, 0))
joint(9, "rod", function(a0) a0.Position = Vector3.new(0, 0, 0) local c = Instance.new("RodConstraint") c.Length = 1 return c end, Vector3.new(0, -5, 0))
PH.at(3, function() for _, write in writes do write() end end)
PH.run(12)
