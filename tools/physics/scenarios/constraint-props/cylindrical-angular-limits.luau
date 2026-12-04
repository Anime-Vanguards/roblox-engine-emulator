-- physics: frames=150 context=server tags=cylindrical,limits,restitution,motor,constraint-props
-- A horizontal-axis cylindrical constraint's angular motor drives a paddle into its 60-degree angular limit (AngularRestitution 0.5) while the paddle slides freely along the axis.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local shaft = PH.part({ Name = "Shaft", Size = V(1, 1, 1), Position = V(0, 10, 0), Anchored = true, CanCollide = false })
local paddle = PH.part({ Name = "Paddle", Size = V(1, 4, 0.5), Position = V(0, 12, 0), CanCollide = false })
local joint = Instance.new("CylindricalConstraint")
joint.Attachment0 = attach(shaft, CFrame.identity)
joint.Attachment1 = attach(paddle, CFrame.new(0, -2, 0))
joint.AngularActuatorType = Enum.ActuatorType.Motor
joint.AngularVelocity = 4
joint.MotorMaxTorque = 2000
joint.AngularLimitsEnabled = true
joint.LowerAngle = -60
joint.UpperAngle = 60
joint.AngularRestitution = 0.5
joint.Parent = shaft
PH.trace(paddle)
PH.at(60, function() paddle:ApplyImpulse(V(3 * paddle.AssemblyMass, 0, 0)) end)
PH.at(149, function() PH.note("angle", joint.CurrentAngle) end)

PH.run()
