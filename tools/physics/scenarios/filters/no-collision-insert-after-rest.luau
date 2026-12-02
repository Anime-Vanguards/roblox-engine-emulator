-- physics: frames=92 context=server tags=filters,constraint,can-collide studio-version=0.747
-- Enable a pair exclusion below a resting box and trace its fall.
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
constraint.Enabled = false
constraint.Parent = body

PH.at(40, function()
	constraint.Enabled = true
end)

PH.run(92)
