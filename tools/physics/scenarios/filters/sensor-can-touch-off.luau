-- physics: frames=75 context=server tags=filters,can-touch,touched,touch-ended,query studio-version=0.747
-- Turn off CanTouch after connecting the sensor and query it during a crossing.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local sensor = PH.part({
	Name = "Sensor",
	Size = Vector3.new(6, 4, 4),
	CFrame = CFrame.new(0, 4, 0),
	Anchored = true,
	CanCollide = false,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(-8, 4, 0),
})

PH.trace(body)

PH.watch(sensor.Touched, "enter")
PH.watch(sensor.TouchEnded, "leave")

sensor.CanTouch = false

body.AssemblyLinearVelocity = Vector3.new(15, 0, 0)

PH.at(34, function()
	local touching = sensor:GetTouchingParts()
	if type(touching) == "table" then
		local names = {}
		for _, other in touching do table.insert(names, other.Name) end
		table.sort(names)
		PH.note("inside", table.concat(names, ","))
	else
		PH.note("inside", "unavailable")
	end
end)

PH.at(62, function()
	local touching = sensor:GetTouchingParts()
	if type(touching) == "table" then
		local names = {}
		for _, other in touching do table.insert(names, other.Name) end
		table.sort(names)
		PH.note("outside", table.concat(names, ","))
	else
		PH.note("outside", "unavailable")
	end
end)

PH.run(75)
