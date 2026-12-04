-- physics: frames=150 context=server tags=quasi-game,debris,burst,collision-groups,map,wedge,cylinder,truss
-- An ability burst on a small map: at PH10, 32 debris shards (blocks, wedges, balls) in a self-ignoring collision group and 4 heavy chunks in Default fly out from one point into anchored ramps, a cylinder pillar, a truss and a tilted slab. Half the shards are destroyed at PH110, as an ability's cleanup would.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(120, 2, 120), Position = V(0, -1, 0), Anchored = true })
PH.part({ Name = "RampE", ClassName = "WedgePart", Size = V(10, 4, 8), CFrame = CFrame.new(14, 2, 0) * CFrame.Angles(0, math.rad(-90), 0), Anchored = true })
PH.part({ Name = "RampN", ClassName = "WedgePart", Size = V(12, 3, 6), CFrame = CFrame.new(0, 1.5, -13), Anchored = true })
PH.part({ Name = "Pillar", Shape = Enum.PartType.Cylinder, Size = V(10, 3, 3), CFrame = CFrame.new(-9, 5, 6) * CFrame.Angles(0, 0, math.rad(90)), Anchored = true })
PH.part({ Name = "Truss", ClassName = "TrussPart", Size = V(2, 10, 2), Position = V(6, 5, 11), Anchored = true })
PH.part({ Name = "Slab", Size = V(10, 1, 8), CFrame = CFrame.new(-12, 2, -8) * CFrame.Angles(math.rad(20), math.rad(35), 0), Anchored = true, Material = Enum.Material.Slate })

local PhysicsService = game:GetService("PhysicsService")
PhysicsService:RegisterCollisionGroup("QuasiShards")
PhysicsService:CollisionGroupSetCollidable("QuasiShards", "QuasiShards", false)

local shards = {}
PH.at(10, function()
	for k = 1, 32 do
		local yaw, pitch = (k - 1) * (2 * math.pi / 32), 0.25 + 0.5 * ((k * 7) % 5) / 4
		local props = { Name = "Shard" .. k, Size = V(0.8, 0.5, 1.1), CFrame = CFrame.new(0, 3, 0) * CFrame.Angles(pitch, yaw, 0), CollisionGroup = "QuasiShards", CanTouch = false }
		if k % 3 == 0 then props.ClassName = "WedgePart" elseif k % 3 == 1 then props.Shape = Enum.PartType.Ball; props.Size = V(0.7, 0.7, 0.7) end
		local shard = PH.part(props)
		local speed = 20 + 6 * (k % 4)
		shard.AssemblyLinearVelocity = V(math.cos(yaw) * speed * math.cos(pitch), speed * math.sin(pitch) + 8, math.sin(yaw) * speed * math.cos(pitch))
		shard.AssemblyAngularVelocity = V(4 * math.sin(k), 6, 4 * math.cos(k))
		shards[k] = shard
		PH.trace(shard)
	end
	for k = 1, 4 do
		local yaw = (k - 0.5) * math.pi / 2
		local chunk = PH.part({ Name = "Chunk" .. k, Size = V(2, 1.6, 2.4), CFrame = CFrame.new(math.cos(yaw), 3.5, math.sin(yaw)) * CFrame.Angles(0, yaw, 0.3), Material = Enum.Material.Rock })
		chunk.AssemblyLinearVelocity = V(math.cos(yaw) * 16, 14, math.sin(yaw) * 16)
		PH.trace(chunk)
	end
end)

PH.at(110, function()
	for k = 2, 32, 2 do shards[k]:Destroy() end
end)

PH.run()
PhysicsService:UnregisterCollisionGroup("QuasiShards")
