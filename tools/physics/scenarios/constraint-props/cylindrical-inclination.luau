-- physics: frames=120 context=server tags=cylindrical,inclination,motor,constraint-props
-- A cylindrical constraint with InclinationAngle 30 spins a wheel through its angular motor; the rotation axis is tilted from the sliding axis.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local hub = PH.part({ Name = "Hub", Size = V(1, 1, 1), Position = V(0, 10, 0), Anchored = true, CanCollide = false })
local wheel = PH.part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = V(0.5, 4, 4), Position = V(0, 10, 0), CanCollide = false })
local joint = Instance.new("CylindricalConstraint")
joint.Attachment0 = attach(hub, CFrame.identity)
joint.Attachment1 = attach(wheel, CFrame.identity)
joint.InclinationAngle = 30
joint.AngularActuatorType = Enum.ActuatorType.Motor
joint.AngularVelocity = 3
joint.MotorMaxTorque = 100000
joint.LimitsEnabled = true
joint.LowerLimit = -1
joint.UpperLimit = 1
joint.Parent = hub
PH.trace(wheel)
PH.at(119, function() PH.note("axis", tostring(joint.WorldRotationAxis)) end)

PH.run()
