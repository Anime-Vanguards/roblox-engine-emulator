-- physics: frames=30 context=server tags=fuzz,reduction,composite,springconstraint,linearvelocity,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", Material = Enum.Material.Wood })
body.Size = Vector3.new(3, 2, 1.5)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(30), math.rad(5), math.rad(90))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.Wood })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 2, 0) * CFrame.Angles(math.rad(30), math.rad(30), math.rad(90))
pivot:SetNetworkOwner(nil)
PH.trace(pivot, "pivot")
do
	local c = Instance.new("SpringConstraint")
	local first = Instance.new("Attachment", body)
	first.Orientation = Vector3.new(5, 30, -45)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.FreeLength = 1
	c.Damping = 12
	c.Stiffness = 4
	c.MaxForce = 256
	c.LimitsEnabled = true
	c.MinLength = 0.25
	c.MaxLength = 2
	c.Parent = body
end
do
	local c = Instance.new("LinearVelocity")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, 0.5, 0.5)
	first.Orientation = Vector3.new(0, -15, 0)
	c.Attachment0 = first
	c.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	c.RelativeTo = Enum.ActuatorRelativeTo.World
	c.VectorVelocity = Vector3.new(8, 0.5, -3)
	c.LineVelocity = 0.5
	c.PlaneVelocity = Vector2.new(8, -12)
	c.MaxForce = 64
	c.ForceLimitsEnabled = false
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(4, 0, -8)
PH.run()
