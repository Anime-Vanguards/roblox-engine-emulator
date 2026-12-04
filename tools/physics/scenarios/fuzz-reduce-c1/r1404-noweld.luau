-- physics: frames=90 context=server tags=fuzz,reduction,composite,rodconstraint,bodyangularvelocity,weldconstraint studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body", ClassName = "CornerWedgePart", CanCollide = false })
body.Size = Vector3.new(1.5, 3, 1.5)
body.CFrame = CFrame.new(0, 16, 0) * CFrame.Angles(math.rad(5), 0, math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Ice })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 16, 0) * CFrame.Angles(math.rad(-45), math.rad(-45), math.rad(-15))
local ballast = PH.part({ Name = "ballast", ClassName = "CornerWedgePart", CanCollide = false, Material = Enum.Material.Rubber })
ballast.Size = Vector3.new(1, 1, 1)
ballast.CFrame = CFrame.new(2, 16.5, 0) * CFrame.Angles(math.rad(-15), math.rad(5), math.rad(-15))
ballast:SetNetworkOwner(nil)
do
	local c = Instance.new("RodConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(0, 0, 0.5)
	first.Orientation = Vector3.new(0, 0, 90)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Length = 0.5
	c.LimitsEnabled = true
	c.LimitAngle0 = 30
	c.LimitAngle1 = 80
	c.Parent = body
end
do
	local c = Instance.new("BodyAngularVelocity")
	c.AngularVelocity = Vector3.new(-12, 8, 2)
	c.MaxTorque = Vector3.new(64, 2000, 16)
	c.P = 12
	c.Parent = body
end
body.AssemblyAngularVelocity = Vector3.new(-2, -2, 0)
PH.run()
