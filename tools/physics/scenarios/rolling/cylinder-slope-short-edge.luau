-- physics: frames=132 context=server tags=rolling,slope,cylinder studio-version=0.747
-- Roll a cylinder down a 15-degree ramp and off its end.
game:GetService("Players").CharacterAutoLoads = false

local ramp = CFrame.Angles(0, 0, math.rad(15))

PH.part({
	Name = "Ramp", Anchored = true, Size = Vector3.new(26, 2, 26),
	CFrame = ramp, Material = Enum.Material.Wood,
})
local roller = PH.part({
	Name = "Roller", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 4, 4),
	CFrame = ramp * CFrame.new(4, 3.02, 0) * CFrame.Angles(0, math.rad(90), 0),
	Material = Enum.Material.Wood,
})
PH.trace(roller)

PH.run(132)
