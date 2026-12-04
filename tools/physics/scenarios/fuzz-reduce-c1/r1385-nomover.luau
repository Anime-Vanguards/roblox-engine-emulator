-- physics: frames=30 context=server tags=fuzz,reduction,composite,springconstraint,linearvelocity,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, CustomPhysicalProperties = PhysicalProperties.new(0.7, 1.2, 0, 50, 50) })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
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
local d1 = PH.part({ Name = "d1", Shape = Enum.PartType.Ball, Material = Enum.Material.Glass, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 0.25, 1, 100) })
d1.Size = Vector3.new(0.5, 0.5, 0.5)
d1.CFrame = CFrame.new(2, 5, -1) * CFrame.Angles(0, 0, math.rad(30))
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2", Material = Enum.Material.Concrete, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0.25, 50, 50) })
d2.Size = Vector3.new(2, 1.5, 0.5)
d2.CFrame = CFrame.new(-3, 7, 1) * CFrame.Angles(math.rad(30), math.rad(5), math.rad(-45))
d2:SetNetworkOwner(nil)
PH.trace(d2, "d2")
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
body.AssemblyLinearVelocity = Vector3.new(4, 0, -8)
PH.run()
