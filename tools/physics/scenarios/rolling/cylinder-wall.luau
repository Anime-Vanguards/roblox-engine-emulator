-- physics: frames=104 context=server tags=rolling,floor,cylinder studio-version=0.747
-- Roll a cylinder across a level floor into an anchored wall.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(190, 2, 190),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	Material = Enum.Material.Wood,
})

PH.part({
	Name = "Wall",
	Size = Vector3.new(3, 18, 40),
	CFrame = CFrame.new(20, 9, 0),
	Anchored = true,
	Material = Enum.Material.Concrete,
})

local body = PH.part({
	Name = "Body",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(4, 4, 4),
	CFrame = CFrame.new(-12, 2.01, 0) * CFrame.Angles(0, math.rad(90), 0),
	Material = Enum.Material.Wood,
})

body.AssemblyLinearVelocity = Vector3.new(28, 0, 0)

body.AssemblyAngularVelocity = Vector3.new(0, 0, -14)

PH.trace(body)

PH.run(104)
