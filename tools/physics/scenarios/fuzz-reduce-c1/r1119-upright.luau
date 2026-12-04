-- physics: frames=42 context=server tags=fuzz,reduction,nocollisionconstraint studio-version=0.747
workspace.Gravity = 96
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Glass, CustomPhysicalProperties = PhysicalProperties.new(0.7, 1.2, 0, 1, 100) })
floor.Size = Vector3.new(40, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", Shape = Enum.PartType.Ball })
body.Size = Vector3.new(1, 1, 1)
body.CFrame = CFrame.new(0, 4, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
do
	local c = Instance.new("NoCollisionConstraint")
	c.Part0, c.Part1 = body, floor
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(4, 0.5, 0)
PH.run()
