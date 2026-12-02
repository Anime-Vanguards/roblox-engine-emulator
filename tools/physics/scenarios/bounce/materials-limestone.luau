-- physics: frames=103 context=server tags=bounce,material,restitution studio-version=0.747
-- Measure the first rebound for Limestone, Granite, Pavement, Brick, Pebble, Cobblestone, Rock, Sandstone, CorrodedMetal, DiamondPlate balls on matching surfaces.
game:GetService("Players").CharacterAutoLoads = false

local materials = {
	Enum.Material.Limestone,
	Enum.Material.Granite,
	Enum.Material.Pavement,
	Enum.Material.Brick,
	Enum.Material.Pebble,
	Enum.Material.Cobblestone,
	Enum.Material.Rock,
	Enum.Material.Sandstone,
	Enum.Material.CorrodedMetal,
	Enum.Material.DiamondPlate,
}

for lane, material in materials do
	local x = lane * 12
	PH.part({
		Name = "Floor" .. material.Name,
		Size = Vector3.new(10, 2, 10),
		Position = Vector3.new(x, -1, 0),
		Anchored = true,
		Material = material,
	})
	local ball = PH.part({
		Name = material.Name,
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(x, 15, 0),
		Material = material,
	})
	PH.note("elasticity-" .. material.Name, ball.CurrentPhysicalProperties.Elasticity)
	PH.trace(ball)
end

PH.run(103)
