-- physics: frames=3 context=server tags=size,inertia
-- Compare the mass, Z-axis inertia and off-centre impulse response of a subminimum rectangular part.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(0.001, 0.025, 0.1),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(2, function()
	PH.note("mass", body.Mass)
	PH.note("assembly-mass", body.AssemblyMass)
	PH.note("inertia-z", body:AngularAccelerationToTorque(Vector3.zAxis, Vector3.zero).Z)
	body:ApplyImpulseAtPosition(Vector3.yAxis * body.AssemblyMass, body.Position + Vector3.xAxis * (body.Size.X / 2))
end)

PH.run()
