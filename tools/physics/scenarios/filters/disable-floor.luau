-- physics: frames=96 context=server tags=filters,can-collide,touch studio-version=0.747
-- Turn off collision on the support after landing and trace the box through the floor.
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

PH.at(40, function()
	floor.CanCollide = false
end)

PH.at(53, function()
	local touching = body:GetTouchingParts()
	if type(touching) == "table" then
		local names = {}
		for _, other in touching do table.insert(names, other.Name) end
		table.sort(names)
		PH.note("after-disable", table.concat(names, ","))
	else
		PH.note("after-disable", "unavailable")
	end
end)

PH.run(96)
