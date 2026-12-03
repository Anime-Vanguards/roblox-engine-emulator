-- physics: frames=3 context=server tags=contact,edit
-- Lower the support under a settled box and record the retained velocity followed by the first fall.
game:GetService("Players").CharacterAutoLoads = false

local support = PH.part({
	Name = "Floor",
	Anchored = true,
	Size = Vector3.new(48, 2, 48),
	Position = Vector3.new(0, -1, 0),
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 1, 0),
})

local post = game:GetService("RunService").PostSimulation
for _ = 1, 36 do
	post:Wait()
end

PH.trace(body)

PH.at(2, function()
	support.CFrame = support.CFrame - Vector3.new(0, 0.4, 0)
end)

PH.run()
