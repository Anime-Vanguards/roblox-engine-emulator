-- physics: frames=29 context=server tags=gravity,free-flight,stepping studio-version=0.747
-- Drop four collidable cubes on one clock and compare the per-frame displacement at equal launch velocity.
game:GetService("Players").CharacterAutoLoads = false

for lane, size in { 0.2, 1, 8, 50 } do
	local cube = PH.part({
		Name = "Size" .. lane, Size = Vector3.new(size, size, size),
		Position = Vector3.new(lane * 72, 90, 0),
	})
	cube.AssemblyLinearVelocity = Vector3.new(10, -5, 0)
	PH.trace(cube)
	PH.note("side-" .. lane, size)
end

PH.run(29)
