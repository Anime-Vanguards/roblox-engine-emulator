-- physics: frames=85 context=server tags=assemblies,weld,mutation studio-version=0.747
-- Teleport the non-root tip during flight and measure the root's resulting motion.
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

PH.at(28, function()
	tip.CFrame = CFrame.new(-15, 56, 7) * CFrame.Angles(0.25, 0, 0.5)
end)

PH.run(85)
