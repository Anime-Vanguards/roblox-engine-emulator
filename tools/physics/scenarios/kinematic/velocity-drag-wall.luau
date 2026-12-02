-- physics: frames=103 context=server tags=kinematic,velocity,drag studio-version=0.747
-- Drive a box with a velocity write every frame against a wall.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(100, 2, 100),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

PH.part({
	Name = "Wall",
	Size = Vector3.new(2, 14, 20),
	CFrame = CFrame.new(11, 7, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(3, 2, 3),
	CFrame = CFrame.new(0, 1, 0),
})

PH.trace(body)

for frame = 9, 70 do
	PH.at(frame, function()
		body.AssemblyLinearVelocity = Vector3.new(18, body.AssemblyLinearVelocity.Y, 0)
	end)
end

PH.run(103)
