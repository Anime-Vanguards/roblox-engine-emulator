-- physics: frames=42 context=server tags=fuzz,reduction,composite,cylindricalconstraint,torque,contact,chaotic studio-version=0.747
workspace.Gravity = 96
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Wood, CustomPhysicalProperties = PhysicalProperties.new(1, 0.125, 0.25, 0, 50) })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(-10))
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 0, 0, 100) })
body.Size = Vector3.new(3, 1.5, 1)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(0, math.rad(5), math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 2, 0) * CFrame.Angles(math.rad(5), 0, math.rad(5))
local d1 = PH.part({ Name = "d1", ClassName = "CornerWedgePart", Material = Enum.Material.Metal })
d1.Size = Vector3.new(1.5, 0.5, 1.5)
d1.CFrame = CFrame.new(-1, 4, 2) * CFrame.Angles(math.rad(-45), math.rad(90), math.rad(-15))
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2", Material = Enum.Material.Wood })
d2.Size = Vector3.new(3, 1, 5)
d2.CFrame = CFrame.new(2, 6, 0) * CFrame.Angles(math.rad(-45), math.rad(-15), math.rad(90))
d2:SetNetworkOwner(nil)
local d3 = PH.part({ Name = "d3", Shape = Enum.PartType.Ball, Material = Enum.Material.Concrete, CustomPhysicalProperties = PhysicalProperties.new(5, 1.2, 0.8, 1, 50) })
d3.Size = Vector3.new(3, 3, 3)
d3.CFrame = CFrame.new(-1, 8, 1) * CFrame.Angles(math.rad(5), math.rad(-15), 0)
d3:SetNetworkOwner(nil)
local d4 = PH.part({ Name = "d4", ClassName = "CornerWedgePart", Material = Enum.Material.SmoothPlastic })
d4.Size = Vector3.new(0.5, 1, 0.5)
d4.CFrame = CFrame.new(-2, 10, 2) * CFrame.Angles(math.rad(-45), 0, math.rad(-45))
d4:SetNetworkOwner(nil)
PH.trace(d4, "d4")
do
	local c = Instance.new("CylindricalConstraint")
	local first = Instance.new("Attachment", body)
	first.Orientation = Vector3.new(5, -45, 0)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.ActuatorType = Enum.ActuatorType.Servo
	c.LimitsEnabled = false
	c.LowerLimit = -1
	c.UpperLimit = 0.25
	c.Velocity = 0.5
	c.MotorMaxForce = 16
	c.TargetPosition = -3
	c.ServoMaxForce = 4
	c.Speed = 32
	c.AngularActuatorType = Enum.ActuatorType.None
	c.AngularLimitsEnabled = false
	c.LowerAngle = -80
	c.UpperAngle = 15
	c.MotorMaxTorque = 2000
	c.AngularVelocity = -12
	c.ServoMaxTorque = 16
	c.AngularSpeed = 1
	c.TargetAngle = 80
	c.InclinationAngle = 5
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(0, -8, 0.5)
body.AssemblyAngularVelocity = Vector3.new(0.5, 0, 0.5)
PH.run()
