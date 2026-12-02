-- physics: frames=112 context=server tags=friction,impulse,slide studio-version=0.747
-- Push a resting box sideways on Concrete and track how far it travels.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(180, 2, 180),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	Material = Enum.Material.Concrete,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 1, 3),
	CFrame = CFrame.new(-25, 0.5, 0),
	Material = Enum.Material.Concrete,
})

PH.trace(body)

PH.at(32, function()
	body:ApplyImpulse(body.AssemblyMass * Vector3.new(24, 0, 0))
end)

PH.run(112)
