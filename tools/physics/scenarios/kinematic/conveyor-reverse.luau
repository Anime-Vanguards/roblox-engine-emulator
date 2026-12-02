-- physics: frames=110 context=server tags=kinematic,conveyor,anchored studio-version=0.747
-- Set an anchored belt's surface velocity to -15 studs/s, then stop it, and track its load.
game:GetService("Players").CharacterAutoLoads = false

local belt = PH.part({
	Name = "Belt",
	Size = Vector3.new(110, 2, 24),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	Material = Enum.Material.Rubber,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(3, 2, 3),
	CFrame = CFrame.new(0, 1, 0),
	Material = Enum.Material.Rubber,
})

PH.trace(body)
PH.trace(belt)

PH.at(12, function()
	belt.AssemblyLinearVelocity = Vector3.new(-15, 0, 0)
end)

PH.at(75, function()
	belt.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
end)

PH.run(110)
