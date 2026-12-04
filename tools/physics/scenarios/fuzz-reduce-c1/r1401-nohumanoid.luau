-- physics: frames=90 context=server tags=fuzz,reduction,composite,rodconstraint,humanoid,contact studio-version=0.747
workspace.Gravity = 96
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Metal, CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 0, 100, 1) })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local crate = PH.part({ Name = "crate", ClassName = "TrussPart", Material = Enum.Material.Glass })
crate.Size = Vector3.new(2, 6, 2)
crate.CFrame = CFrame.new(4, 4, 0) * CFrame.Angles(math.rad(-15), math.rad(-15), 0)
crate:SetNetworkOwner(nil)
PH.trace(crate, "crate")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false, Material = Enum.Material.Wood })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(8, 4, 0) * CFrame.Angles(math.rad(-45), math.rad(-15), math.rad(-45))
do
	local c = Instance.new("RodConstraint")
	local first = Instance.new("Attachment", crate)
	first.Position = Vector3.new(0, 0.5, 0)
	first.Orientation = Vector3.new(0, -45, 5)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Length = 5
	c.LimitsEnabled = true
	c.LimitAngle0 = 45
	c.LimitAngle1 = 80
	c.Parent = crate
end
PH.run()
