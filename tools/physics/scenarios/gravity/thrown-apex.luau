-- physics: frames=78 context=server tags=gravity,free-flight,velocity studio-version=0.747
-- Follow the ascent and descent of a thrown block.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(3, 2, 1),
	CFrame = CFrame.new(0, 80, 0),
	CanCollide = false,
})

body.AssemblyLinearVelocity = Vector3.new(18, 42, -7)

body.AssemblyAngularVelocity = Vector3.new(0, 0, 0)

PH.trace(body)

PH.run(78)
