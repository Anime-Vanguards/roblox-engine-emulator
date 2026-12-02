-- physics: frames=100 context=server tags=gravity,free-flight,stepping studio-version=0.747
-- Launch four cube sizes upward and use horizontal travel to measure the step size on either side of the apex.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 196.2

for i, size in { 0.2, 1, 3, 8 } do
	local cube = PH.part({
		Name = "Size" .. i, Size = Vector3.new(size, size, size),
		Position = Vector3.new(0, 12, i * 14),
	})
	cube.AssemblyLinearVelocity = Vector3.new(6, 124, 0)
	PH.trace(cube)
	PH.note("size-" .. i, size)
end

PH.run(100)
