-- physics: frames=95 context=server tags=friction,weights,custom-properties studio-version=0.747
-- Measure deceleration with floor and body friction weights of 100 and 1.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(180, 2, 180),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1),
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(-30, 1, 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 1, 0, 1, 1),
})

PH.trace(body)

PH.at(6, function()
	body.AssemblyLinearVelocity = Vector3.new(32, 0, 0)
end)

PH.run(95)
