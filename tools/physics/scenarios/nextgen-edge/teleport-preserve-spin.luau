-- physics: frames=32 context=server tags=edit,flight
-- Rotate and teleport a spinning body while it falls.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(8, function()
	body.AssemblyAngularVelocity = Vector3.new(2, 1, 0)
end)

PH.at(16, function()
	body.CFrame = CFrame.new(5, 60, 2) * CFrame.Angles(0, 0, math.rad(90))
end)

PH.run()
