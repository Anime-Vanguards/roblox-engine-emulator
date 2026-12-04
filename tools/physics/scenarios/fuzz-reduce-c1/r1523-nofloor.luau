-- physics: frames=54 context=server tags=fuzz,reduction,composite,mutation,ropeconstraint,contact,edit-destroy-pivot,edit-teleport-absolute studio-version=0.747
workspace.Gravity = 196.2
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball })
body.Size = Vector3.new(3, 3, 3)
body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(-15), math.rad(-15), math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Concrete })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(2, 5, 0) * CFrame.Angles(math.rad(90), math.rad(30), math.rad(-15))
do
	local c = Instance.new("RopeConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0, -0.5)
	first.Orientation = Vector3.new(90, 0, 5)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Length = 4
	c.Restitution = 0.1
	c.WinchEnabled = false
	c.WinchTarget = 3
	c.WinchSpeed = 32
	c.WinchResponsiveness = 32
	c.WinchForce = 2000
	c.Parent = body
end
PH.at(5, function() body.CFrame = CFrame.new(-4, 0.6, 2) * CFrame.Angles(math.rad(-45), math.rad(90), 0) end)
PH.at(24, function() pivot:Destroy() end)
PH.run()
