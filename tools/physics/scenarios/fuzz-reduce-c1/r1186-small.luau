-- physics: frames=42 context=server tags=fuzz,reduction,weldconstraint studio-version=0.747
workspace.Gravity = 12
local body = PH.part({ Name = "body", ClassName = "WedgePart", CanCollide = false, Material = Enum.Material.Glass })
body.Size = Vector3.new(0.2, 20, 4)
body.CFrame = CFrame.new(0, 16, 0) * CFrame.Angles(0, math.rad(-45), math.rad(90))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", CanCollide = false, Material = Enum.Material.Concrete })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 16, 0) * CFrame.Angles(math.rad(-15), 0, math.rad(-45))
pivot:SetNetworkOwner(nil)
do
	local c = Instance.new("WeldConstraint")
	c.Part0, c.Part1 = body, pivot
	c.Parent = body
end
body.AssemblyLinearVelocity = Vector3.new(12, 0, 0.5)
body.AssemblyAngularVelocity = Vector3.new(0.5, -2, 0.5)
PH.run()
