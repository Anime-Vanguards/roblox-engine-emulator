-- physics: frames=126 context=server tags=assemblies,impact,weld studio-version=0.747
-- Drop a stepped Weld compound onto a floor and track both ends through impact.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(100, 2, 100),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local root = PH.part({
	Name = "Root",
	Size = Vector3.new(3, 3, 3),
	CFrame = CFrame.new(0, 13, 0),
	Material = Enum.Material.Wood,
})

local endPart = PH.part({
	Name = "EndPart",
	Size = Vector3.new(6, 2, 2),
	CFrame = CFrame.new(4, 15, 0),
	Material = Enum.Material.Metal,
})

local joint = Instance.new("Weld")
joint.Part0 = root
joint.Part1 = endPart
joint.C0 = root.CFrame:ToObjectSpace(endPart.CFrame)
joint.Parent = root

root.AssemblyAngularVelocity = Vector3.new(0, 0, 2.7)

PH.trace(root)
PH.trace(endPart)

PH.run(126)
