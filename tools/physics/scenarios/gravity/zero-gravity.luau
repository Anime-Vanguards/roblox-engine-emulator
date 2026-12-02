-- physics: frames=76 context=server tags=gravity,free-flight studio-version=0.747
-- Trace a freely moving 8-stud-wide block under 0 studs/s² of gravity.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(8, 1, 2),
	CFrame = CFrame.new(3, 6, 12),
	CanCollide = false,
})

PH.trace(body)

body.AssemblyLinearVelocity = Vector3.new(3, 12, -2)

PH.run(76)
