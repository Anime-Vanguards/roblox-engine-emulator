-- physics: frames=84 context=server tags=gravity,free-flight,weld,impulse studio-version=0.747
-- Apply an off-centre impulse to a welded body with a massless offset block and sample the centre of mass.
game:GetService("Players").CharacterAutoLoads = false

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(3, 2, 2),
	CFrame = CFrame.new(0, 80, 0),
	CanCollide = false,
})

local weight = PH.part({
	Name = "Weight",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(4, 80, 0),
	CanCollide = false,
	CustomPhysicalProperties = PhysicalProperties.new(9, 0.3, 0.2, 1, 1),
	Massless = true,
})

local joint = Instance.new("WeldConstraint")
joint.Part0 = body
joint.Part1 = weight
joint.Parent = body

PH.trace(body)
PH.trace(weight)

PH.at(6, function()
	PH.note("mass", body.AssemblyMass)
	PH.note("centre-x", body.AssemblyCenterOfMass.X)
	body:ApplyImpulseAtPosition(body.AssemblyMass * Vector3.new(0, 17, 0), weight.Position)
end)

PH.run(84)
