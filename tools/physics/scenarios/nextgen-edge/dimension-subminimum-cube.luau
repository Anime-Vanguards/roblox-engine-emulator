-- physics: frames=18 context=server tags=size,impulse
-- Measure the accepted dimensions and angular response to an off-centre impulse.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(0.001, 0.001, 0.001),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.note("size", body.Size)

PH.trace(body)

PH.at(5, function()
	body:ApplyImpulseAtPosition(Vector3.new(0, body.AssemblyMass, 0), body.Position + Vector3.new(body.Size.X / 2, 0, 0))
end)

PH.run()
