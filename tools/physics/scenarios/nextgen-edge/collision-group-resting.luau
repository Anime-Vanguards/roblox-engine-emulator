-- physics: frames=90 context=server tags=contact,filter
-- Move a resting box into a collision group that passes through its support, then restore its original group.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Anchored = true,
	Size = Vector3.new(48, 2, 48),
	Position = Vector3.new(0, -1, 0),
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 1, 0),
})

local physics = game:GetService("PhysicsService")
physics:RegisterCollisionGroup("FloorPass")
physics:CollisionGroupSetCollidable("Default", "FloorPass", false)

PH.trace(body)

PH.at(70, function()
	body.CollisionGroup = "FloorPass"
end)

PH.at(74, function()
	body.CollisionGroup = "Default"
end)

PH.run()
physics:UnregisterCollisionGroup("FloorPass")
