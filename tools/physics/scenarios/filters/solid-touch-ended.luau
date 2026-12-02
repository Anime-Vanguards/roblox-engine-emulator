-- physics: frames=88 context=server tags=filters,touched,touch-ended,query studio-version=0.747
-- Lift a settled box off the floor and compare Touched and TouchEnded with GetTouchingParts.
game:GetService("Players").CharacterAutoLoads = false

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

PH.watch(body.Touched, "touch")
PH.watch(body.TouchEnded, "end-touch")

PH.at(42, function()
	local touching = body:GetTouchingParts()
	if type(touching) == "table" then
		local names = {}
		for _, other in touching do table.insert(names, other.Name) end
		table.sort(names)
		PH.note("resting", table.concat(names, ","))
	else
		PH.note("resting", "unavailable")
	end
end)

PH.at(46, function()
	body.AssemblyLinearVelocity = Vector3.new(0, 42, 0)
end)

PH.at(52, function()
	local touching = body:GetTouchingParts()
	if type(touching) == "table" then
		local names = {}
		for _, other in touching do table.insert(names, other.Name) end
		table.sort(names)
		PH.note("airborne", table.concat(names, ","))
	else
		PH.note("airborne", "unavailable")
	end
end)

PH.run(88)
