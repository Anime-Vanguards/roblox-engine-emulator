-- physics: frames=30 context=server tags=fuzz,reduction,composite,torsionspringconstraint,alignorientation,contact,chaotic studio-version=0.747
workspace.Gravity = 196.2
local body = PH.part({ Name = "body", ClassName = "TrussPart", Material = Enum.Material.Metal })
body.Size = Vector3.new(2, 2, 2)
body.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(0, math.rad(90), math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Concrete })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 1, 1) * CFrame.Angles(math.rad(30), 0, math.rad(-45))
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
do
	local c = Instance.new("AlignOrientation")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0, -0.5)
	first.Orientation = Vector3.new(5, -45, 0)
	c.Attachment0 = first
	c.Mode = Enum.OrientationAlignmentMode.OneAttachment
	c.CFrame = CFrame.Angles(math.rad(80), math.rad(45), 0)
	c.MaxAngularVelocity = 1
	c.MaxTorque = 256
	c.Responsiveness = 4
	c.RigidityEnabled = true
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(4, -2, 0)
PH.run()
