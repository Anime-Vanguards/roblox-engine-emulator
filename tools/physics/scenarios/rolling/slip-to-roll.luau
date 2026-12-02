-- physics: frames=163 context=server tags=rolling,slip,spin studio-version=0.747
-- Give a ball and a cylinder equal linear speeds and zero spin and compare their transition into rolling.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(160, 2, 160),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1),
})

local ball = PH.part({
	Name = "Ball",
	Shape = Enum.PartType.Ball,
	Size = Vector3.new(4, 4, 4),
	CFrame = CFrame.new(-30, 2, 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1),
})

local wheel = PH.part({
	Name = "Wheel",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(3, 4, 4),
	CFrame = CFrame.new(-30, 2, 10) * CFrame.Angles(0, math.rad(90), 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1),
})

PH.at(10, function()
	ball.AssemblyLinearVelocity = Vector3.new(16, 0, 0)
	wheel.AssemblyLinearVelocity = Vector3.new(16, 0, 0)
end)

PH.trace(ball)
PH.trace(wheel)

PH.run(163)
