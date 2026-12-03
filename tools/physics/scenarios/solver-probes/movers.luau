-- physics: frames=30 context=server tags=movers,solver-probe studio-version=0.747
-- 2-stud cubes in zero gravity driven along X or about Y: VectorForce 80, Torque 20 (external forces, no rows),
-- LinearVelocity 10 with MaxForce 1e6 and 160, AlignPosition to a point 10 studs away (Responsiveness 20), and
-- AngularVelocity 5. Nextgen solves the velocity movers as force-bounded rows.
workspace.Gravity = 0
local function cube(y, label, make)
	local b = PH.part({ CanCollide = false, Size = Vector3.new(2, 2, 2), Position = Vector3.new(0, y, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1) })
	local att = Instance.new("Attachment")
	att.Parent = b
	local m = make(att, y)
	m.Attachment0 = att
	m.Parent = b
	PH.trace(b, label)
end
cube(10, "vector-force", function() local f = Instance.new("VectorForce") f.RelativeTo, f.Force = Enum.ActuatorRelativeTo.World, Vector3.new(80, 0, 0) return f end)
cube(20, "torque", function() local f = Instance.new("Torque") f.RelativeTo, f.Torque = Enum.ActuatorRelativeTo.World, Vector3.new(0, 20, 0) return f end)
cube(30, "linear-velocity", function() local f = Instance.new("LinearVelocity") f.RelativeTo, f.VectorVelocity, f.MaxForce = Enum.ActuatorRelativeTo.World, Vector3.new(10, 0, 0), 1e6 return f end)
cube(40, "linear-velocity-weak", function() local f = Instance.new("LinearVelocity") f.RelativeTo, f.VectorVelocity, f.MaxForce = Enum.ActuatorRelativeTo.World, Vector3.new(10, 0, 0), 160 return f end)
cube(50, "align-position", function(_, y)
	local target = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(10, y, 0) })
	local a2 = Instance.new("Attachment")
	a2.Parent = target
	local f = Instance.new("AlignPosition")
	f.Attachment1, f.MaxForce, f.Responsiveness = a2, 1e6, 20
	return f
end)
cube(60, "angular-velocity", function() local f = Instance.new("AngularVelocity") f.RelativeTo, f.AngularVelocity, f.MaxTorque = Enum.ActuatorRelativeTo.World, Vector3.new(0, 5, 0), 1e6 return f end)
PH.run(30)
