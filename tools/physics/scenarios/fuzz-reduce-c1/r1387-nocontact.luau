-- physics: frames=30 context=server tags=fuzz,reduction,composite,ropeconstraint,lineforce,contact,chaotic studio-version=0.747
workspace.Gravity = 96
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", Material = Enum.Material.Metal })
body.Size = Vector3.new(1.5, 3, 0.5)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(5), math.rad(30), math.rad(30))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Glass, CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 1, 1, 0) })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 1, 0) * CFrame.Angles(0, math.rad(-45), 0)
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
do
	local c = Instance.new("LineForce")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0.5, 0, 0)
	first.Orientation = Vector3.new(0, -15, -45)
	c.Attachment0 = first
	c.Magnitude = 8
	c.MaxForce = 64
	c.InverseSquareLaw = false
	c.ReactionForceEnabled = false
	c.ApplyAtCenterOfMass = true
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(4, 4, -2)
PH.run()
