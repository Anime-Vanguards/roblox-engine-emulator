-- physics: frames=30 context=server tags=fuzz,reduction,composite,torsionspringconstraint,contact,chaotic studio-version=0.747
workspace.Gravity = 96
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Concrete })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", ClassName = "WedgePart", CustomPhysicalProperties = PhysicalProperties.new(5, 0.5, 0, 100, 1) })
body.Size = Vector3.new(1, 1.5, 3)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(30))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.Glass })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 2, 0) * CFrame.Angles(0, math.rad(-45), 0)
pivot:SetNetworkOwner(nil)
PH.trace(pivot, "pivot")
do
	local c = Instance.new("TorsionSpringConstraint")
	local first = Instance.new("Attachment", body)
	first.Orientation = Vector3.new(-15, -15, 5)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Stiffness = 16
	c.Damping = 12
	c.MaxTorque = 2000
	c.LimitsEnabled = false
	c.MaxAngle = 15
	c.Parent = body
end
PH.run()
