-- physics: frames=25 context=server tags=limits,phase,thin-wall studio-version=0.747
-- Compare two speeds at three starting clearances where the faster cube can stay on the near side of a thick wall.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

for row, speed in { 1920, 3840 } do
	for column, phase in { 0, 0.25, 0.8125 } do
		local z = (row * 3 + column) * 8
		PH.part({
			Name = "Wall", Size = Vector3.new(4, 12, 6), Position = Vector3.new(0, 6, z),
			Anchored = true, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 1, 1),
		})
		local cube = PH.part({
			Name = "Cube" .. row .. "_" .. column, Size = Vector3.new(1, 1, 1),
			Position = Vector3.new(-4.5 - phase * speed / 240, 6, z),
			CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 1, 1),
		})
		cube.AssemblyLinearVelocity = Vector3.new(speed, 0, 0)
		PH.trace(cube)
		PH.at(23, function() PH.note("passed-" .. cube.Name, cube.Position.X > 2.5) end)
	end
end

PH.run(25)
