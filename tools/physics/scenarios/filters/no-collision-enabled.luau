-- physics: frames=92 context=server tags=filters,constraint,can-collide studio-version=0.747
-- Drop a box through its excluded floor pair.
game:GetService("Players").CharacterAutoLoads = false

local floor = PH.part({
	Name = "Floor",
	Size = Vector3.new(70, 2, 70),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 6, 0),
})

PH.trace(body)

local constraint = Instance.new("NoCollisionConstraint")
constraint.Part0 = floor
constraint.Part1 = body
constraint.Parent = body

PH.run(92)
