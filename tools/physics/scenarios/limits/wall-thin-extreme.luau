-- physics: frames=38 context=server tags=limits,speed,thin-wall studio-version=0.747
-- Track a one-stud cube crossing the plane of a 0.2-stud wall at 1600 studs/s.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

PH.part({
	Name = "Wall",
	Size = Vector3.new(0.2, 30, 30),
	CFrame = CFrame.new(0, 8, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(1, 1, 1),
	CFrame = CFrame.new(-10, 8, 0),
})

body.AssemblyLinearVelocity = Vector3.new(1600, 0, 0)

PH.trace(body)

PH.run(38)
