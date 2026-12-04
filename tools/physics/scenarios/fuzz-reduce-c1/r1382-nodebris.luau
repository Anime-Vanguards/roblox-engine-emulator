-- physics: frames=54 context=server tags=fuzz,reduction,composite,torsionspringconstraint,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Metal })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", ClassName = "TrussPart", Material = Enum.Material.Rubber })
body.Size = Vector3.new(2, 2, 2)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(30), math.rad(-45), math.rad(5))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.Concrete })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 4, 1) * CFrame.Angles(math.rad(90), math.rad(-15), 0)
pivot:SetNetworkOwner(nil)
PH.trace(pivot, "pivot")
do
	local c = Instance.new("TorsionSpringConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, -0.5, -0.5)
	first.Orientation = Vector3.new(90, 0, 30)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Stiffness = 2000
	c.Damping = 12
	c.MaxTorque = 256
	c.LimitsEnabled = false
	c.MaxAngle = 5
	c.Parent = body
end
PH.run()
