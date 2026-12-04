-- physics: frames=12 context=server tags=fuzz,reduction,alignposition studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", ClassName = "TrussPart", CanCollide = false, Material = Enum.Material.Metal, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 0.25, 0, 50) })
body.Size = Vector3.new(2, 100, 2)
body.CFrame = CFrame.new(0, 12, 0) * CFrame.Angles(math.rad(5), math.rad(30), math.rad(30))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.Ice })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 12, 1) * CFrame.Angles(math.rad(-45), math.rad(5), math.rad(30))
pivot:SetNetworkOwner(nil)
do
	local c = Instance.new("AlignPosition")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, -0.5, 0)
	first.Orientation = Vector3.new(30, -45, -45)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Mode = Enum.PositionAlignmentMode.TwoAttachment
	c.Position = Vector3.new(-3, 0, -3)
	c.MaxVelocity = 4
	c.MaxForce = 2000
	c.Responsiveness = 4
	c.RigidityEnabled = false
	c.ApplyAtCenterOfMass = false
	c.Parent = body
end
PH.run()
