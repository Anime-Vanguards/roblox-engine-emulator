-- physics: frames=85 context=server tags=assemblies,weld,mutation studio-version=0.747
-- Break a spinning weld during free fall and trace the two independent bodies.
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

root.AssemblyAngularVelocity = Vector3.new(0, 0, 4)

PH.at(28, function()
	joint:Destroy()
	PH.note("split", root.AssemblyRootPart ~= tip.AssemblyRootPart)
end)

PH.run(85)
