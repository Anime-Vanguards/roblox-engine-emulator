-- physics: frames=158 context=server tags=friction,spin,contact studio-version=0.747
-- Spin a sphere, a flat cylinder and a box about the floor normal and measure their remaining angular speeds.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(90, 2, 90),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1),
})

local ball = PH.part({
	Name = "Ball",
	Shape = Enum.PartType.Ball,
	Size = Vector3.new(4, 4, 4),
	CFrame = CFrame.new(-10, 2, 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1),
})

local disk = PH.part({
	Name = "Disk",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(2, 4, 4),
	CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1),
})

local box = PH.part({
	Name = "Box",
	Size = Vector3.new(3, 2, 3),
	CFrame = CFrame.new(10, 1, 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1),
})

PH.at(10, function()
	ball.AssemblyAngularVelocity = Vector3.new(0, 10, 0)
	disk.AssemblyAngularVelocity = Vector3.new(0, 10, 0)
	box.AssemblyAngularVelocity = Vector3.new(0, 10, 0)
end)

PH.trace(ball)
PH.trace(disk)
PH.trace(box)

PH.run(158)
