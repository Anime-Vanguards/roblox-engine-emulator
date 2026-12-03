-- physics: frames=3 context=server tags=contact,filter,touch
-- Change the support group once and observe both contact queries and callback sequences.
game:GetService("Players").CharacterAutoLoads = false

local physics = game:GetService("PhysicsService")
physics:RegisterCollisionGroup("EdgeFloor")
physics:RegisterCollisionGroup("EdgeBox")

physics:CollisionGroupSetCollidable("Default", "EdgeBox", false)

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

local endpoints = { floor, body }
for _, endpoint in endpoints do
	PH.watch(endpoint.Touched, endpoint.Name .. "-began")
	PH.watch(endpoint.TouchEnded, endpoint.Name .. "-ended")
end

local function noteTouching(checkpoint)
	for _, endpoint in endpoints do
		local names = {}
		for _, other in endpoint:GetTouchingParts() do
			table.insert(names, other.Name)
		end
		table.sort(names)
		PH.note(checkpoint .. "-" .. endpoint.Name, table.concat(names, ","))
	end
end

PH.trace(body)
PH.at(2, function()
	noteTouching("before")
	floor.CollisionGroup = "Default"
	noteTouching("after")
end)
PH.at(3, function()
	noteTouching("next")
end)

PH.run()
body.CollisionGroup = "Default"
physics:UnregisterCollisionGroup("EdgeBox")
physics:UnregisterCollisionGroup("EdgeFloor")
