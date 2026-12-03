-- physics: frames=52 context=server tags=contact,filter,touch
-- Change the group-pair collision flag during contact.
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

local endpoints = { floor, body }
for _, endpoint in endpoints do
	PH.watch(endpoint.Touched, endpoint.Name .. "-began")
	PH.watch(endpoint.TouchEnded, endpoint.Name .. "-ended")
end

local function noteTouching(checkpoint)
	for _, endpoint in endpoints do
		local ok, touching = pcall(function() return endpoint:GetTouchingParts() end)
		local label = checkpoint .. "-" .. endpoint.Name
		if ok and type(touching) == "table" then
			local names = {}
			for _, other in touching do table.insert(names, other.Name) end
			table.sort(names)
			PH.note(label, table.concat(names, ","))
		else
			PH.note(label, "unavailable")
		end
	end
end

PH.trace(body)

PH.at(28, function()
	noteTouching("before-28")
	physics:CollisionGroupSetCollidable("EdgeFloor", "EdgeBox", false)
	noteTouching("after-28")
end)

PH.at(32, function()
	noteTouching("before-32")
	physics:CollisionGroupSetCollidable("EdgeFloor", "EdgeBox", true)
	noteTouching("after-32")
end)

PH.at(29, function() noteTouching("next-28") end)

PH.at(33, function() noteTouching("next-32") end)

PH.run()
body.CollisionGroup = "Default"
floor.CollisionGroup = "Default"
physics:UnregisterCollisionGroup("EdgeBox")
physics:UnregisterCollisionGroup("EdgeFloor")
