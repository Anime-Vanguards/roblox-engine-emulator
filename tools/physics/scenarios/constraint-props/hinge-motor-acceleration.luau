-- physics: frames=150 context=server tags=hinge,motor,acceleration,constraint-props
-- Two wheels on hinge motors spin up toward 6 rad/s, one with MotorMaxAcceleration 2 rad/s^2 and one unlimited.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

for i, accel in { 2, math.huge } do
	local x = -6 + 12 * (i - 1)
	local axle = PH.part({ Name = "Axle" .. i, Size = V(1, 1, 1), Position = V(x, 10, 0), Anchored = true, CanCollide = false })
	local wheel = PH.part({ Name = if i == 1 then "Limited" else "Unlimited", Shape = Enum.PartType.Cylinder, Size = V(1, 4, 4), Position = V(x + 1, 10, 0), CanCollide = false })
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = attach(axle, CFrame.identity)
	hinge.Attachment1 = attach(wheel, CFrame.new(-1, 0, 0))
	hinge.ActuatorType = Enum.ActuatorType.Motor
	hinge.MotorMaxTorque = 100000
	hinge.MotorMaxAcceleration = accel
	hinge.AngularVelocity = 0
	hinge.Parent = axle
	PH.trace(wheel)
	PH.at(20, function() hinge.AngularVelocity = 6 end)
end

PH.run()
