-- physics: frames=103 context=server tags=bounce,material,restitution studio-version=0.747
-- Measure the first rebound for Foil, Metal, Grass, LeafyGrass, Sand, Fabric, Snow, Mud, Ground, Asphalt balls on matching surfaces.
game:GetService("Players").CharacterAutoLoads = false

local materials = {
	Enum.Material.Foil,
	Enum.Material.Metal,
	Enum.Material.Grass,
	Enum.Material.LeafyGrass,
	Enum.Material.Sand,
	Enum.Material.Fabric,
	Enum.Material.Snow,
	Enum.Material.Mud,
	Enum.Material.Ground,
	Enum.Material.Asphalt,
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
