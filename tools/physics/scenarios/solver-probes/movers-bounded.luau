-- physics: frames=20 context=server tags=movers,solver-probe studio-version=0.747
-- Unit cubes near the origin in zero gravity driven by force- or torque-limited movers: LinearVelocity 4 with MaxForce 20,
-- AngularVelocity 4 with MaxTorque 0.5, AlignPosition to 2 studs away with MaxForce 20, and strong ones for contrast.
-- Nextgen solves a saturated mover row like friction: bound / (1 + bound h / (mu |error|)) in the first AL iteration.
workspace.Gravity = 0
local function cube(y, label, make)
	local b = PH.part({ CanCollide = false, Size = Vector3.one, Position = Vector3.new(0, y, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1) })
	local att = Instance.new("Attachment")
	att.Parent = b
	local m = make(y)
	m.Attachment0 = att
	m.Parent = b
	PH.trace(b, label)
end
cube(0, "lv-weak", function() local f = Instance.new("LinearVelocity") f.RelativeTo, f.VectorVelocity, f.MaxForce = Enum.ActuatorRelativeTo.World, Vector3.new(4, 0, 0), 20 return f end)
cube(3, "lv-strong", function() local f = Instance.new("LinearVelocity") f.RelativeTo, f.VectorVelocity, f.MaxForce = Enum.ActuatorRelativeTo.World, Vector3.new(4, 0, 0), 1e6 return f end)
cube(6, "av-weak", function() local f = Instance.new("AngularVelocity") f.RelativeTo, f.AngularVelocity, f.MaxTorque = Enum.ActuatorRelativeTo.World, Vector3.new(0, 4, 0), 0.5 return f end)
cube(9, "av-strong", function() local f = Instance.new("AngularVelocity") f.RelativeTo, f.AngularVelocity, f.MaxTorque = Enum.ActuatorRelativeTo.World, Vector3.new(0, 4, 0), 1e6 return f end)
local function align(y, label, force, resp)
	cube(y, label, function()
		local target = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(2, y, 0) })
		local a2 = Instance.new("Attachment")
		a2.Parent = target
		local f = Instance.new("AlignPosition")
		f.Attachment1, f.MaxForce, f.Responsiveness = a2, force, resp
		return f
	end)
end
align(12, "ap-weak", 20, 20)
align(15, "ap-r20", 1e6, 20)
align(18, "ap-r5", 1e6, 5)
PH.run(20)
