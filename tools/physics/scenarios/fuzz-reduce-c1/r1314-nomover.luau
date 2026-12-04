-- physics: frames=30 context=server tags=fuzz,reduction,composite,torsionspringconstraint,alignorientation,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Glass, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 0, 1, 0) })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", ClassName = "TrussPart", Material = Enum.Material.Metal })
body.Size = Vector3.new(2, 2, 2)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(0, math.rad(90), math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Concrete })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 1, 1) * CFrame.Angles(math.rad(30), 0, math.rad(-45))
local d1 = PH.part({ Name = "d1", CustomPhysicalProperties = PhysicalProperties.new(1, 0.125, 0.25, 100, 0) })
d1.Size = Vector3.new(1, 5, 0.5)
d1.CFrame = CFrame.new(3, 4, -2) * CFrame.Angles(math.rad(-15), 0, math.rad(-45))
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2", ClassName = "WedgePart", Material = Enum.Material.Ice })
d2.Size = Vector3.new(1, 1.5, 0.5)
d2.CFrame = CFrame.new(3, 6, -1) * CFrame.Angles(0, math.rad(-15), 0)
d2:SetNetworkOwner(nil)
PH.trace(d2, "d2")
do
	local c = Instance.new("TorsionSpringConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0, -0.5)
	first.Orientation = Vector3.new(90, 90, 30)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Stiffness = 16
	c.Damping = 32
	c.MaxTorque = 16
	c.LimitsEnabled = false
	c.MaxAngle = 80
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(4, -2, 0)
PH.run()
