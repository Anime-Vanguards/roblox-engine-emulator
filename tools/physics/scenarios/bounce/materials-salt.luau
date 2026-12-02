-- physics: frames=103 context=server tags=bounce,material,restitution studio-version=0.747
-- Measure the first rebound for Salt, Ice, Glacier, Glass, ForceField, Cardboard, Carpet, CeramicTiles, ClayRoofTiles, RoofShingles balls on matching surfaces.
game:GetService("Players").CharacterAutoLoads = false

local materials = {
	Enum.Material.Salt,
	Enum.Material.Ice,
	Enum.Material.Glacier,
	Enum.Material.Glass,
	Enum.Material.ForceField,
	Enum.Material.Cardboard,
	Enum.Material.Carpet,
	Enum.Material.CeramicTiles,
	Enum.Material.ClayRoofTiles,
	Enum.Material.RoofShingles,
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
