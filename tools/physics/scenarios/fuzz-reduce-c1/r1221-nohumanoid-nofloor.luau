-- physics: frames=54 context=server tags=fuzz,reduction,composite,rodconstraint,humanoid,contact studio-version=0.747
workspace.Gravity = 196.2
local crate = PH.part({ Name = "crate", Shape = Enum.PartType.Ball, Material = Enum.Material.Glass })
crate.Size = Vector3.new(1, 1, 1)
crate.CFrame = CFrame.new(4, 4, 0) * CFrame.Angles(0, math.rad(30), 0)
crate:SetNetworkOwner(nil)
PH.trace(crate, "crate")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.SmoothPlastic })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(8, 6, 1) * CFrame.Angles(math.rad(90), math.rad(90), 0)
pivot:SetNetworkOwner(nil)
PH.trace(pivot, "pivot")
do
	local c = Instance.new("RodConstraint")
	local first = Instance.new("Attachment", crate)
	first.Orientation = Vector3.new(5, 0, 0)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Length = 0.5
	c.LimitsEnabled = false
	c.LimitAngle0 = 15
	c.LimitAngle1 = 80
	c.Parent = crate
end
PH.run()
