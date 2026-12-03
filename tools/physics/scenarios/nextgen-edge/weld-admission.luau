-- physics: frames=3 context=server tags=weld,edit
-- Measure the first frame after a preconfigured weld enters Workspace with its endpoints already moving relative to one another.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
	RootPriority = 10,
})

local tip = PH.part({
	Name = "Tip",
	Size = Vector3.new(1, 1, 1),
	Position = Vector3.new(2, 60, 0),
	CanCollide = false,
})

local joint = Instance.new("WeldConstraint")
joint.Part0 = body
joint.Part1 = tip

PH.trace(body)

PH.trace(tip)

PH.at(2, function()
	tip.AssemblyLinearVelocity = Vector3.new(0, 5, 0)
end)

PH.at(3, function()
	joint.Parent = body
end)

PH.run()
