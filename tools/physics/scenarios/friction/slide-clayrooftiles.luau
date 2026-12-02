-- physics: frames=66 context=server tags=friction,material,slide studio-version=0.747
-- Launch ClayRoofTiles at 30 studs/s across 43 material lanes and compare its displacement and remaining speed.
game:GetService("Players").CharacterAutoLoads = false

local surfaces = Enum.Material:GetEnumItems()
table.sort(surfaces, function(a, b) return a.Value < b.Value end)
local lane = 0
for _, material in surfaces do
	if material == Enum.Material.Air or material == Enum.Material.Water then continue end
	lane += 1
	local z = lane * 6
	local floor = PH.part({
		Name = "Floor" .. material.Name,
		Size = Vector3.new(170, 2, 5),
		Position = Vector3.new(0, -1, z),
		Anchored = true,
		Material = material,
	})
	local slider = PH.part({
		Name = material.Name,
		Size = Vector3.new(3, 1, 2),
		Position = Vector3.new(-40, 0.5, z),
		Material = Enum.Material.ClayRoofTiles,
	})
	PH.note("floor-" .. material.Name, floor.Material.Name)
	PH.note("slider-" .. material.Name, slider.Material.Name)
	PH.trace(slider)
	PH.at(8, function()
		slider.AssemblyLinearVelocity = Vector3.new(30, 0, 0)
	end)
end

PH.run(66)
