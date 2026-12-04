-- physics: frames=54 context=server tags=fuzz,reduction,composite,mutation,prismaticconstraint,contact,edit-teleport-offset,edit-release,edit-group studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Metal })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", ClassName = "WedgePart", Material = Enum.Material.Glass })
body.Size = Vector3.new(3, 2, 3)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(-15), math.rad(-15), math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Wood })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 4, 0)
local d1 = PH.part({ Name = "d1", ClassName = "TrussPart", Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(5, 0, 1, 100, 100) })
d1.Size = Vector3.new(2, 2, 2)
d1.CFrame = CFrame.new(0, 7, 1) * CFrame.Angles(math.rad(30), math.rad(30), math.rad(90))
d1:SetNetworkOwner(nil)
PH.trace(d1, "d1")
do
	local c = Instance.new("PrismaticConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, 0, 0)
	first.Orientation = Vector3.new(-45, 0, 30)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.ActuatorType = Enum.ActuatorType.Motor
	c.LimitsEnabled = false
	c.LowerLimit = -24
	c.UpperLimit = 24
	c.Velocity = -3
	c.MotorMaxForce = 16
	c.TargetPosition = -12
	c.ServoMaxForce = 16
	c.Speed = 12
	c.Parent = body
end
body.Anchored = true
local physicsService = game:GetService("PhysicsService")
physicsService:RegisterCollisionGroup("Ghost")
physicsService:CollisionGroupSetCollidable("Default", "Ghost", false)
PH.at(3, function() body.CFrame = body.CFrame + Vector3.new(-3, 0.5, 0) end)
PH.run()
