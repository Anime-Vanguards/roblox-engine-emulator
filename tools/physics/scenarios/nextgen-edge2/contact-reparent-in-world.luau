-- physics: frames=34 context=server tags=contact,lifecycle,touch
-- Measure contact continuity when a sliding body moves between Workspace parents.
game:GetService("Players").CharacterAutoLoads = false

local folder = Instance.new("Folder", workspace)

local floor = PH.part({
	Name = "Support",
	Size = Vector3.new(40, 2, 24),
	Position = Vector3.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Box",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 1, 0),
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

PH.at(4, function()
	body.AssemblyLinearVelocity = Vector3.new(8, 0, 0)
end)

PH.at(14, function()
	noteTouching("before-14")
	body.Parent = folder
	noteTouching("after-14")
end)

PH.at(15, function()
	noteTouching("before-15")
	body.Parent = workspace
	noteTouching("after-15")
end)

PH.at(16, function() noteTouching("next-15") end)

PH.run()
