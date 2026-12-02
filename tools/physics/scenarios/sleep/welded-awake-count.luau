-- physics: frames=118 context=server tags=sleep,awake-count,weld studio-version=0.747
-- Move one welded pair in zero gravity and compare the reported awake count with the two traced parts.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

PH.note("creation-phase", math.round(workspace.DistributedGameTime * 240) % 4)
local root = PH.part({
	Name = "Root",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 5, 0),
})

local other = PH.part({
	Name = "Other",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(2, 5, 0),
})

local joint = Instance.new("WeldConstraint")
joint.Part0 = root
joint.Part1 = other
joint.Parent = root

PH.trace(root)
PH.trace(other)

PH.at(63, function()
	PH.note("before", workspace:GetNumAwakeParts())
end)

PH.at(64, function()
	root.AssemblyLinearVelocity = Vector3.new(5, 0, 0)
end)

PH.at(75, function()
	PH.note("moving", workspace:GetNumAwakeParts())
end)

PH.run(118)
