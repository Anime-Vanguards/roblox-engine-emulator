-- physics: frames=120 context=client tags=client,debris,collision-groups,velocity,burst
-- A playing client spawns twelve local shards on a 2-stud ring that fly out radially, land and settle on a local floor.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(80, 1, 80), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
PH.at(10, function()
	for k = 1, 12 do
		local angle = (k - 1) * math.pi / 6
		local shard = PH.part({ Name = "Shard" .. k, Size = V(0.6, 0.3, 0.9), CFrame = CFrame.new(math.cos(angle) * 2, 4, math.sin(angle) * 2) * CFrame.Angles(0, angle, 0.4), CanTouch = false })
		shard.AssemblyLinearVelocity = V(math.cos(angle) * 18, 22, math.sin(angle) * 18)
		shard.AssemblyAngularVelocity = V(3, 0, 5)
		PH.trace(shard)
	end
end)

PH.run()
