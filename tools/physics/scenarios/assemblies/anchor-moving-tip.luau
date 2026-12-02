-- physics: frames=85 context=server tags=assemblies,weld,mutation studio-version=0.747
-- Anchor the tip of a falling assembly and trace the motion of its former root.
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

PH.at(18, function()
	tip.Anchored = true
	PH.note("anchored-root", root.AssemblyRootPart.Name)
end)

PH.run(85)
