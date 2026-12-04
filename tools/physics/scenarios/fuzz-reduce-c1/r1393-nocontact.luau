-- physics: frames=42 context=server tags=fuzz,reduction,composite,torsionspringconstraint,contact,chaotic studio-version=0.747
workspace.Gravity = 96
local body = PH.part({ Name = "body", Material = Enum.Material.Concrete })
body.Size = Vector3.new(1.5, 5, 2)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(5), math.rad(-45), 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.Rubber })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 1, 1) * CFrame.Angles(math.rad(-15), math.rad(-45), math.rad(5))
pivot:SetNetworkOwner(nil)
PH.trace(pivot, "pivot")
do
	local c = Instance.new("TorsionSpringConstraint")
	local first = Instance.new("Attachment", body)
	first.Orientation = Vector3.new(90, -15, -15)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Stiffness = 2000
	c.Damping = 96
	c.MaxTorque = 256
	c.LimitsEnabled = true
	c.MaxAngle = 30
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(4, 0, -2)
body.AssemblyAngularVelocity = Vector3.new(-2, 0.5, -2)
PH.run()
