-- physics: frames=76 context=server tags=gravity,free-flight studio-version=0.747
-- Trace a freely moving 4-stud-wide block under 400 studs/s² of gravity.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 400

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(4, 7, 3),
	CFrame = CFrame.new(-4, 190, 2),
	CanCollide = false,
})

PH.trace(body)

body.AssemblyLinearVelocity = Vector3.new(3, 12, -2)

PH.run(76)
