-- physics: frames=66 context=server tags=shapes,rest,impact,cylinder,cornerwedge studio-version=0.747
-- Compare a cylinder set down on an anchored cornerwedge with a second cylinder striking the same shape.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "RestSupport",
	ClassName = "CornerWedgePart",
	Size = Vector3.new(6, 6, 6),
	CFrame = CFrame.new(-14, 0, 0) * CFrame.Angles(math.rad(180), 0, 0),
	Anchored = true,
})

PH.part({
	Name = "HitSupport",
	ClassName = "CornerWedgePart",
	Size = Vector3.new(6, 6, 6),
	CFrame = CFrame.new(14, 0, 0) * CFrame.Angles(math.rad(180), 0, 0),
	Anchored = true,
})

local rest = PH.part({
	Name = "Rest",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(-14, 4, 0),
})

local hit = PH.part({
	Name = "Hit",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(14, 10, 0),
})

hit.AssemblyLinearVelocity = Vector3.new(0.65, -12, 0.35)

PH.trace(rest)
PH.trace(hit)

PH.run(66)
