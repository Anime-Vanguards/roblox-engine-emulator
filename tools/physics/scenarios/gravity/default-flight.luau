-- physics: frames=76 context=server tags=gravity,free-flight studio-version=0.747
-- Trace a freely moving 2-stud-wide block under 196.2 studs/s² of gravity.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 196.2

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 100, 0),
	CanCollide = false,
})

PH.trace(body)

body.AssemblyLinearVelocity = Vector3.new(3, 12, -2)

PH.run(76)
