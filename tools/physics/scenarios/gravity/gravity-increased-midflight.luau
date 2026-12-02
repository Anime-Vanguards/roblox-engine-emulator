-- physics: frames=78 context=server tags=gravity,free-flight,property studio-version=0.747
-- Change gravity to 350 during a fall and record the change in acceleration.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 80, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(26, function()
	workspace.Gravity = 350
	PH.note("gravity", workspace.Gravity)
end)

PH.run(78)
