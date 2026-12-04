-- physics: frames=150 context=server tags=hinge,motor,torque,constraint-props
-- Two horizontal arms try to rise on hinge motors at 2 rad/s: one motor's MaxTorque is half the arm's gravity torque, the other's is double.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local axis = CFrame.Angles(0, math.pi / 2, 0)
for i, factor in { 0.5, 2 } do
	local z = -6 + 12 * (i - 1)
	local pin = PH.part({ Name = "Pin" .. i, Size = V(1, 1, 1), Position = V(0, 20, z), Anchored = true, CanCollide = false })
	local arm = PH.part({ Name = if factor < 1 then "Weak" else "Strong", Size = V(6, 0.5, 0.5), Position = V(3, 20, z), CanCollide = false })
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = attach(pin, axis)
	hinge.Attachment1 = attach(arm, CFrame.new(-3, 0, 0) * axis)
	hinge.ActuatorType = Enum.ActuatorType.Motor
	hinge.AngularVelocity = 2
	hinge.MotorMaxTorque = factor * arm.AssemblyMass * workspace.Gravity * 3
	hinge.Parent = pin
	PH.trace(arm)
end

PH.run()
