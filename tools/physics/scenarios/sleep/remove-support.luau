-- physics: frames=336 context=server tags=sleep,anchored studio-version=0.747
-- Move a floor out from under a sleeping box and record the first unsupported frames.
game:GetService("Players").CharacterAutoLoads = false

local floor = PH.part({
	Name = "Floor",
	Size = Vector3.new(20, 2, 20),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 1.02, 0),
})

PH.trace(body)

PH.at(205, function()
	PH.note("before-awake", workspace:GetNumAwakeParts())
end)

PH.at(210, function()
	floor.CFrame += Vector3.new(45, 0, 0)
end)

PH.at(212, function()
	PH.note("after-awake", workspace:GetNumAwakeParts())
end)

PH.run(336)
