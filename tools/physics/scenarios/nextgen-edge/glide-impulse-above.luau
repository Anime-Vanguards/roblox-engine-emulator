-- physics: frames=80 context=server tags=sleep,impulse
-- Give a frictionless free cube a 0.322 stud/s impulse and trace whether it keeps moving.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(7, function()
	body:ApplyImpulse(Vector3.new(body.AssemblyMass * 0.322, 0, 0))
end)

PH.run()
