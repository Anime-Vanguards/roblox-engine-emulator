-- physics: frames=95 context=server tags=filters,can-collide,touch studio-version=0.747
-- Enable a floor before contact and trace the moving box as the floor catches it.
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

floor.CanCollide = false

PH.watch(body.Touched, "touch")
PH.watch(body.TouchEnded, "end-touch")

PH.at(6, function()
	floor.CanCollide = true
end)

PH.at(60, function()
	local touching = body:GetTouchingParts()
	if type(touching) == "table" then
		local names = {}
		for _, other in touching do table.insert(names, other.Name) end
		table.sort(names)
		PH.note("after-enable", table.concat(names, ","))
	else
		PH.note("after-enable", "unavailable")
	end
end)

PH.run(95)
