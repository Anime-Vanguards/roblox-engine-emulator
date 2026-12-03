-- physics: frames=20 context=server tags=transform,degenerate
-- Read the accepted axes of a finite, rank-deficient transform on an anchored part, then give it a regular pose before release.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
	Anchored = true,
})

PH.trace(body)

PH.at(8, function()
	body.CFrame = CFrame.new(0, 60, 0, 1, 1, 0, 0, 0, 0, 0, 0, 1)
	local cf = body.CFrame
	PH.note("right", cf.RightVector)
	PH.note("up", cf.UpVector)
	body.CFrame = CFrame.new(0, 60, 0)
	body.Anchored = false
end)

PH.run()
