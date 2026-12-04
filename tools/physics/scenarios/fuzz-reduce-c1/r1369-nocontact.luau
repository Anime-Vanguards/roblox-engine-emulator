-- physics: frames=90 context=server tags=fuzz,reduction,composite,animationconstraint,contact,weldconstraint,chaotic studio-version=0.747
workspace.Gravity = 96
local body = PH.part({ Name = "body", ClassName = "TrussPart", Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(5, 0.5, 0, 0, 1) })
body.Size = Vector3.new(2, 2, 2)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(30), 0, math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.Rubber, CustomPhysicalProperties = PhysicalProperties.new(1, 1.2, 0.25, 50, 0) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 6, 1) * CFrame.Angles(math.rad(-45), math.rad(-15), 0)
pivot:SetNetworkOwner(nil)
PH.trace(pivot, "pivot")
local ballast = PH.part({ Name = "ballast", Material = Enum.Material.Concrete })
ballast.Size = Vector3.new(1, 1, 1)
ballast.CFrame = CFrame.new(2, 4.5, 0)
ballast:SetNetworkOwner(nil)
do
	local c = Instance.new("AnimationConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0, 0.5)
	first.Orientation = Vector3.new(-15, -15, -45)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.IsKinematic = true
	c.LinearStrength = 0.1
	c.AngularStrength = 1
	c.LinearDamping = 0
	c.AngularDamping = 0.9
	c.MaxForce = 256
	c.MaxTorque = 4
	c.Parent = body
end
do
	local c = Instance.new("WeldConstraint")
	c.Part0, c.Part1 = body, ballast
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(4, 0.5, 12)
PH.run()
