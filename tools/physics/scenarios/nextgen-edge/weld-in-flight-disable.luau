-- physics: frames=36 context=server tags=weld,edit
-- Join two differently moving parts during free flight and disable the weld eight frames later.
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

PH.at(3, function()
	tip.AssemblyLinearVelocity = Vector3.new(0, 5, 0)
end)

PH.at(10, function()
	joint.Parent = body
end)

PH.at(18, function()
	joint.Enabled = false
end)

PH.run()
