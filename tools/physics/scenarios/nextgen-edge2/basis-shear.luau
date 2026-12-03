-- physics: frames=18 context=client tags=client,transform,degenerate
-- Record the accepted axes of a finite, non-orthonormal transform and the response after release.

workspace.Gravity = 0

local body = PH.part({
	Name = "Box",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 20, 0),
	Anchored = true,
	CanCollide = false,
})

PH.trace(body)

PH.at(5, function()
	body.CFrame = CFrame.new(0, 20, 0, 1, 0.25, 0, 0, 1, 0, 0, 0, 1)
	PH.note("right", body.CFrame.RightVector)
	PH.note("up", body.CFrame.UpVector)
	PH.note("look", body.CFrame.LookVector)
end)

PH.at(7, function()
	body.Anchored = false
end)

PH.run()
