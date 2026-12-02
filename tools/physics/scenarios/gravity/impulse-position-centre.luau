-- physics: frames=68 context=server tags=gravity,free-flight,impulse studio-version=0.747
-- Measure linear and angular response to ApplyImpulseAtPosition on a rectangular body.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 3, 5),
	CFrame = CFrame.new(0, 80, 0),
	CanCollide = false,
})

PH.trace(body)

PH.at(9, function()
	body:ApplyImpulseAtPosition(body.AssemblyMass * Vector3.new(12, 27, -2), body.AssemblyCenterOfMass)
end)

PH.run(68)
