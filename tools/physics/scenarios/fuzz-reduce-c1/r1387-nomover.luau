-- physics: frames=30 context=server tags=fuzz,reduction,composite,ropeconstraint,lineforce,contact,chaotic studio-version=0.747
workspace.Gravity = 96
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.SmoothPlastic })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", Material = Enum.Material.Metal })
body.Size = Vector3.new(1.5, 3, 0.5)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(5), math.rad(30), math.rad(30))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Glass, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 1, 1, 0) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 1, 0) * CFrame.Angles(0, math.rad(-45), 0)
local d1 = PH.part({ Name = "d1", ClassName = "TrussPart", Material = Enum.Material.Ice })
d1.Size = Vector3.new(2, 2, 2)
d1.CFrame = CFrame.new(-3, 4, -1) * CFrame.Angles(math.rad(30), math.rad(30), math.rad(90))
d1:SetNetworkOwner(nil)
local d2 = PH.part({ Name = "d2", ClassName = "TrussPart", Material = Enum.Material.Metal })
d2.Size = Vector3.new(2, 2, 2)
d2.CFrame = CFrame.new(0, 6, 2) * CFrame.Angles(math.rad(5), 0, 0)
d2:SetNetworkOwner(nil)
local d3 = PH.part({ Name = "d3", ClassName = "CornerWedgePart" })
d3.Size = Vector3.new(0.5, 5, 5)
d3.CFrame = CFrame.new(1, 8, -1) * CFrame.Angles(0, 0, math.rad(5))
d3:SetNetworkOwner(nil)
local d4 = PH.part({ Name = "d4", ClassName = "WedgePart", Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(0.7, 1.2, 1, 0, 1) })
d4.Size = Vector3.new(0.5, 3, 1)
d4.CFrame = CFrame.new(-3, 10, 2) * CFrame.Angles(math.rad(-45), math.rad(-45), math.rad(-15))
d4:SetNetworkOwner(nil)
PH.trace(d4, "d4")
do
	local c = Instance.new("RopeConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(-0.5, -0.5, 0)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Length = 0.5
	c.Restitution = 0
	c.WinchEnabled = false
	c.WinchTarget = 1
	c.WinchSpeed = 4
	c.WinchResponsiveness = 1
	c.WinchForce = 2000
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(4, 4, -2)
PH.run()
