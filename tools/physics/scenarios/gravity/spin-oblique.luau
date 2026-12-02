-- physics: frames=78 context=server tags=gravity,free-flight,velocity studio-version=0.747
-- Trace the angular velocity and orientation of a freely spinning rectangular part.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(1, 3, 7),
	CFrame = CFrame.new(0, 80, 0) * CFrame.Angles(math.rad(27), math.rad(30), math.rad(-15)),
	CanCollide = false,
})

body.AssemblyLinearVelocity = Vector3.new(5, 8, 2)

body.AssemblyAngularVelocity = Vector3.new(7, -4, 9)

PH.trace(body)

PH.run(78)
