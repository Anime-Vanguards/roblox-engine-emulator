-- physics: frames=85 context=server tags=assemblies,weld,mutation studio-version=0.747
-- Raise the tip's root priority during flight and check which part owns the assembly.
game:GetService("Players").CharacterAutoLoads = false

local root = PH.part({
	Name = "Root",
	Size = Vector3.new(3, 3, 3),
	CFrame = CFrame.new(0, 65, 0),
	CanCollide = false,
	RootPriority = 4,
})

local tip = PH.part({
	Name = "Tip",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(3, 65, 0),
	CanCollide = false,
})

local joint = Instance.new("WeldConstraint")
joint.Part0 = root
joint.Part1 = tip
joint.Parent = root

PH.trace(root)
PH.trace(tip)

root.AssemblyAngularVelocity = Vector3.new(0, 3, 0)

PH.at(4, function()
	PH.note("old-root", root.AssemblyRootPart.Name)
end)

PH.at(26, function()
	tip.RootPriority = 80
end)

PH.at(28, function()
	PH.note("new-root", root.AssemblyRootPart.Name)
end)

PH.run(85)
