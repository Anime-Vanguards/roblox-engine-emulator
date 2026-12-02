-- physics: frames=78 context=server tags=gravity,free-flight,velocity studio-version=0.747
-- Trace the angular velocity and orientation of a freely spinning rectangular part.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(3, 7, 2),
	CFrame = CFrame.new(0, 80, 0),
	CanCollide = false,
})

body.AssemblyLinearVelocity = Vector3.new(0, 0, 0)

body.AssemblyAngularVelocity = Vector3.new(0, 10, 0)

PH.trace(body)

PH.run(78)
