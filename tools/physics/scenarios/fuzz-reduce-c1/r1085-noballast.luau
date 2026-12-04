-- physics: frames=18 context=client tags=fuzz,reduction,hingeconstraint studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", CanCollide = false, Material = Enum.Material.Concrete, CustomPhysicalProperties = PhysicalProperties.new(5, 0, 1, 0, 1) })
body.Size = Vector3.new(40, 16, 100)
body.CFrame = CFrame.new(0, 16, 0) * CFrame.Angles(math.rad(-45), math.rad(5), 0)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 16, 1) * CFrame.Angles(0, math.rad(-15), math.rad(5))
do
	local c = Instance.new("HingeConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, 0, 0)
	first.Orientation = Vector3.new(90, 90, 5)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.ActuatorType = Enum.ActuatorType.Servo
	c.LimitsEnabled = false
	c.LowerAngle = -30
	c.UpperAngle = 80
	c.AngularVelocity = 8
	c.MotorMaxTorque = 256
	c.AngularSpeed = 32
	c.TargetAngle = 30
	c.ServoMaxTorque = 2000
	c.Parent = body
end
PH.run()
