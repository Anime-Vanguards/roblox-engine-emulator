-- physics: frames=105 context=server tags=rolling,slope,cylinder studio-version=0.747
-- Aim a cylinder's axis down the ramp and trace how far it slides along the axis.
game:GetService("Players").CharacterAutoLoads = false

local ramp = PH.part({
	Name = "Ramp",
	Size = Vector3.new(120, 2, 30),
	CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(23)),
	Anchored = true,
})

local roller = PH.part({
	Name = "Roller", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, 3, 3),
	CFrame = ramp.CFrame * CFrame.new(18, 2.5, 0),
})
PH.trace(roller)

PH.run(105)
