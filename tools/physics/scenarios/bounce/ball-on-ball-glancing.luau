-- physics: frames=65 context=server tags=bounce,ball,impact studio-version=0.747
-- Strike a free 2-stud ball at a lateral offset of 1.3 studs and trace both velocities.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local first = PH.part({
	Name = "First",
	Shape = Enum.PartType.Ball,
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(-6, 10, 1.3),
	Material = Enum.Material.Rubber,
})

local second = PH.part({
	Name = "Second",
	Shape = Enum.PartType.Ball,
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(2, 10, 0),
	Material = Enum.Material.Rubber,
})

first.AssemblyLinearVelocity = Vector3.new(28, 0, 0)

PH.trace(first)
PH.trace(second)

PH.run(65)
