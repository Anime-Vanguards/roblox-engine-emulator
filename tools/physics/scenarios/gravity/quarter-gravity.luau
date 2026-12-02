-- physics: frames=76 context=server tags=gravity,free-flight studio-version=0.747
-- Trace a freely moving 0.2-stud-wide block under 49.05 studs/s² of gravity.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 49.05

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(0.2, 0.2, 0.2),
	CFrame = CFrame.new(4, 30, 2),
	CanCollide = false,
})

PH.trace(body)

body.AssemblyLinearVelocity = Vector3.new(3, 12, -2)

PH.run(76)
