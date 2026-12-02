-- physics: frames=170 context=server tags=friction,spin studio-version=0.747
-- Trace the loss of spin of an upright cylinder on a surface with friction 0.02.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(80, 2, 80),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.02, 0, 1, 1),
})

local body = PH.part({
	Name = "Body",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(2, 3, 3),
	CFrame = CFrame.new(0, 1.01, 0) * CFrame.Angles(0, 0, math.rad(90)),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.02, 0, 1, 1),
})

body.AssemblyAngularVelocity = Vector3.new(0, 18, 0)

PH.trace(body)

PH.run(170)
