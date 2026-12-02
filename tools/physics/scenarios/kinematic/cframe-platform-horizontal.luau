-- physics: frames=99 context=server tags=kinematic,platform,cframe studio-version=0.747
-- Move an anchored platform in horizontal steps and trace the box resting on it.
game:GetService("Players").CharacterAutoLoads = false

local platform = PH.part({
	Name = "Platform",
	Size = Vector3.new(28, 2, 14),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 1, 0),
})

PH.trace(platform)
PH.trace(body)

for frame = 15, 70 do
	PH.at(frame, function()
		platform.CFrame += Vector3.new(0.13, 0, 0)
	end)
end

PH.run(99)
