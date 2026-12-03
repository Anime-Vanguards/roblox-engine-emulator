-- physics: frames=18 context=server tags=mass,impulse
-- Measure the accepted density and the velocity change from a fixed impulse.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
	CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0, 0, 1, 1),
})

PH.note("density", body.CurrentPhysicalProperties.Density)

PH.trace(body)

PH.at(5, function()
	body:ApplyImpulse(Vector3.new(12, 0, 0))
end)

PH.run()
