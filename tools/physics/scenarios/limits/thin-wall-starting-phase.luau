-- physics: frames=28 context=server tags=limits,thin-wall,phase studio-version=0.747
-- Vary starting clearance by fractions of a solver step and record which cubes clear each wall.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

for lane, speed in { 240, 480, 960 } do
	for offset, phase in { 0, 0.33, 0.67 } do
		local z = (lane * 3 + offset) * 7
		PH.part({
			Name = "Wall", Anchored = true, Size = Vector3.new(0.2, 12, 4),
			Position = Vector3.new(0, 5, z),
		})
		local cube = PH.part({
			Name = "Cube" .. lane .. "_" .. offset, Size = Vector3.new(1, 1, 1),
			Position = Vector3.new(-2.6 - phase * speed / 240, 5, z),
			CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 1, 1),
		})
		cube.AssemblyLinearVelocity = Vector3.new(speed, 0, 0)
		PH.trace(cube)
		PH.at(26, function() PH.note("cleared-" .. cube.Name, cube.Position.X > 0.6) end)
	end
end

PH.run(28)
