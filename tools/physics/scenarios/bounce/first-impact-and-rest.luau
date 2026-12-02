-- physics: frames=165 context=server tags=bounce,restitution,settling studio-version=0.747
-- Compare two balls' first rebound speeds and measure how closely their resting heights agree.
game:GetService("Players").CharacterAutoLoads = false

for i, elasticity in { 0, 0.55 } do
	local x = i * 12
	local properties = PhysicalProperties.new(1, 0.35, elasticity, 1, 1)
	PH.part({
		Name = "Floor" .. i, Size = Vector3.new(10, 2, 10), Position = Vector3.new(x, -1, 0),
		Anchored = true, CustomPhysicalProperties = properties,
	})
	local ball = PH.part({
		Name = "Ball" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(x, 8, 0), CustomPhysicalProperties = properties,
	})
	ball.AssemblyLinearVelocity = Vector3.new(0, -12, 0)
	PH.trace(ball)
	PH.watch(ball.Touched, "touch-" .. i)
	PH.watch(ball.TouchEnded, "leave-" .. i)

	local previous = -12
	local reported = false
	for frame = 2, 42 do
		PH.at(frame, function()
			local current = ball.AssemblyLinearVelocity.Y
			if not reported and current - previous > 8 then
				PH.note("incoming-" .. i, previous)
				PH.note("outgoing-" .. i, current)
				reported = true
			end
			previous = current
		end)
	end
	PH.at(160, function() PH.note("rest-y-" .. i, ball.Position.Y) end)
end

PH.run(165)
