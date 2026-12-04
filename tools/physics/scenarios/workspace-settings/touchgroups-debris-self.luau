-- physics: frames=90 context=server tags=touch,collision-groups,touches-use-collision-groups,debris,workspace-settings
-- The game's debris idiom: shards in a self-ignoring group are spawned overlapping and fly through each other while a sensor part in the same group counts Touched and GetTouchingParts. Capture with --touches-use-collision-groups on and off.
local V = Vector3.new
local PhysicsService = game:GetService("PhysicsService")
PhysicsService:RegisterCollisionGroup("CovSelf")
PhysicsService:CollisionGroupSetCollidable("CovSelf", "CovSelf", false)

PH.part({ Name = "Floor", Size = V(60, 2, 60), Position = V(0, -1, 0), Anchored = true })
local sensor = PH.part({ Name = "Sensor", Size = V(4, 4, 4), Position = V(0, 6, 0), Anchored = true, CollisionGroup = "CovSelf" })
local touches = 0
sensor.Touched:Connect(function() touches += 1 end)
PH.at(10, function()
	for k = 1, 8 do
		local angle = (k - 1) * math.pi / 4
		local shard = PH.part({ Name = "Shard" .. k, Size = V(0.6, 0.3, 0.9), CFrame = CFrame.new(0, 6, 0) * CFrame.Angles(0, angle, 0.3), CollisionGroup = "CovSelf" })
		shard.AssemblyLinearVelocity = V(math.cos(angle) * 14, 16, math.sin(angle) * 14)
		if k <= 2 then PH.trace(shard) end
	end
end)
for _, ph in { 11, 13, 20, 40, 89 } do
	PH.at(ph, function()
		PH.note("touches", touches)
		PH.note("touching", #sensor:GetTouchingParts())
	end)
end

PH.run()
PhysicsService:UnregisterCollisionGroup("CovSelf")
