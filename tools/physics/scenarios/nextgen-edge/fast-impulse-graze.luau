-- physics: frames=18 context=server tags=impulse,contact
-- Launch a small cube at 1,200 studs/s toward a thin plate with a grazing overlap.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

PH.part({ Name = "Plate", Size = Vector3.new(2, 0.1, 4), Position = Vector3.new(0, 0, 0), Anchored = true })

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(1, 1, 1),
	Position = Vector3.new(1.45, 28, 0),
})

PH.trace(body)

PH.at(5, function()
	body:ApplyImpulse(Vector3.new(0, -1200 * body.AssemblyMass, 0))
end)

PH.run()
