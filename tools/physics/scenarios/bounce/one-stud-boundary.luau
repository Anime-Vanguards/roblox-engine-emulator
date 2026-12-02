-- physics: frames=32 context=server tags=bounce,threshold,restitution studio-version=0.747
-- Compare speeds immediately below and above 1 stud/s at two elasticities on the same simulation clock.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

for row, elasticity in { 0.25, 1 } do
	local material = PhysicalProperties.new(1, 0, elasticity, 1, 1)
	for column, speed in { 0.999, 1, 1.001, 2 } do
		local x, z = column * 7, row * 7
		PH.part({
			Name = "Floor", Size = Vector3.new(6, 2, 6), Anchored = true,
			Position = Vector3.new(x, -1, z), CustomPhysicalProperties = material,
		})
		local ball = PH.part({
			Name = "Ball" .. row .. "_" .. column, Shape = Enum.PartType.Ball,
			Size = Vector3.new(2, 2, 2), Position = Vector3.new(x, 1 + speed / 120, z),
			CustomPhysicalProperties = material,
		})
		ball.AssemblyLinearVelocity = Vector3.new(0, -speed, 0)
		PH.trace(ball)
		PH.at(25, function() PH.note("outgoing-" .. ball.Name, ball.AssemblyLinearVelocity.Y) end)
	end
end

PH.run(32)
