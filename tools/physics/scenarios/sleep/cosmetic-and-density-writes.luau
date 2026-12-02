-- physics: frames=240 context=server tags=sleep,property,awake-count studio-version=0.747
-- Compare a colour write and a density write on the same sleeping box, sampling before and after each physics step.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(100, 2, 100),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(3, 2, 3),
	CFrame = CFrame.new(0, 1, 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.5, 0, 1, 1),
})

PH.trace(body)

PH.at(78, function()
	PH.note("before", workspace:GetNumAwakeParts())
	body.Color = Color3.fromRGB(20, 70, 120)
	PH.note("color-immediate", workspace:GetNumAwakeParts())
end)

PH.at(80, function()
	PH.note("color-after", workspace:GetNumAwakeParts())
end)

PH.at(155, function()
	body.CustomPhysicalProperties = PhysicalProperties.new(3, 0.5, 0, 1, 1)
	PH.note("density-immediate", workspace:GetNumAwakeParts())
end)

PH.at(157, function()
	PH.note("density-after", workspace:GetNumAwakeParts())
end)

PH.at(235, function()
	PH.note("settled", workspace:GetNumAwakeParts())
end)

PH.run(240)
