-- physics: frames=52 context=server tags=contact,filter
-- Change both group memberships while preserving the collidable pair during contact.
game:GetService("Players").CharacterAutoLoads = false

local physics = game:GetService("PhysicsService")
physics:RegisterCollisionGroup("EdgeFloor")
physics:RegisterCollisionGroup("EdgeBox")

local floor = PH.part({
	Name = "Support",
	Size = Vector3.new(40, 2, 24),
	Position = Vector3.new(0, -1, 0),
	Anchored = true,
	CollisionGroup = "EdgeFloor",
})

local body = PH.part({
	Name = "Box",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 1, 0),
	CollisionGroup = "EdgeBox",
})

PH.trace(body)

PH.at(28, function()
	body.CollisionGroup = "EdgeFloor"
	floor.CollisionGroup = "EdgeBox"
end)

PH.at(32, function()
	floor.CollisionGroup = "EdgeFloor"
	body.CollisionGroup = "EdgeBox"
end)

PH.run()
body.CollisionGroup = "Default"
floor.CollisionGroup = "Default"
physics:UnregisterCollisionGroup("EdgeBox")
physics:UnregisterCollisionGroup("EdgeFloor")
