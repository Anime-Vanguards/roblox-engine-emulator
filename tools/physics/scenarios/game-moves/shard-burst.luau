-- physics: frames=120 context=server tags=debris,collision-groups,velocity,burst
-- Twelve small shards spawned at one point fly out radially in a self-ignoring collision group, land and settle on the floor.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(200, 1, 60), CFrame = CFrame.new(30, -0.5, 0), Anchored = true })
local PhysicsService = game:GetService("PhysicsService")
PhysicsService:RegisterCollisionGroup("CovShards")
PhysicsService:CollisionGroupSetCollidable("CovShards", "CovShards", false)
PH.at(10, function()
	for k = 1, 12 do
		local angle = (k - 1) * math.pi / 6
		local shard = PH.part({ Name = "Shard" .. k, Size = V(0.6, 0.3, 0.9), CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(0, angle, 0.4), CanTouch = false, CollisionGroup = "CovShards" })
		shard.AssemblyLinearVelocity = V(math.cos(angle) * 18, 22, math.sin(angle) * 18)
		shard.AssemblyAngularVelocity = V(3, 0, 5)
		PH.trace(shard)
	end
end)

PH.run()
PhysicsService:UnregisterCollisionGroup("CovShards")
