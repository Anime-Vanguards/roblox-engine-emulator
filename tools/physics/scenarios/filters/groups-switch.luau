-- physics: frames=85 context=server tags=filters,collision-groups studio-version=0.747
-- Disable collision between two registered groups after the box lands.
game:GetService("Players").CharacterAutoLoads = false

local physics = game:GetService("PhysicsService")
physics:RegisterCollisionGroup("BatchA")
physics:RegisterCollisionGroup("BatchB")
physics:CollisionGroupSetCollidable("BatchA", "BatchB", true)

local floor = PH.part({
	Name = "Floor",
	Size = Vector3.new(70, 2, 70),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 6, 0),
})

PH.trace(body)

floor.CollisionGroup = "BatchA"
body.CollisionGroup = "BatchB"
PH.note("pair-enabled", physics:CollisionGroupsAreCollidable("BatchA", "BatchB"))

PH.at(46, function()
	physics:CollisionGroupSetCollidable("BatchA", "BatchB", false)
	PH.note("after-switch", physics:CollisionGroupsAreCollidable("BatchA", "BatchB"))
end)

PH.at(63, function()
	local touching = body:GetTouchingParts()
	if type(touching) == "table" then
		local names = {}
		for _, other in touching do table.insert(names, other.Name) end
		table.sort(names)
		PH.note("touching", table.concat(names, ","))
	else
		PH.note("touching", "unavailable")
	end
end)

PH.run(85)

physics:UnregisterCollisionGroup("BatchA")
physics:UnregisterCollisionGroup("BatchB")
