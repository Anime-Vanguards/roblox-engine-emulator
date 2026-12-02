-- physics: frames=14 context=server tags=filters,can-touch,query,tangency studio-version=0.747
-- Query two anchored sensors at exact face contact and at 0.01 stud of overlap with one touch listener.
game:GetService("Players").CharacterAutoLoads = false

local first = PH.part({
	Name = "First", Size = Vector3.new(2, 2, 2), Position = Vector3.new(0, 5, 0),
	Anchored = true, CanCollide = false,
})
local second = PH.part({
	Name = "Second", Size = Vector3.new(2, 2, 2), Position = Vector3.new(2, 5, 0),
	Anchored = true, CanCollide = false,
})
PH.trace(first)
PH.trace(second)
PH.watch(first.Touched, "touch")
local function report(label)
	for _, sensor in { first, second } do
		local touching = sensor:GetTouchingParts()
		PH.note(label .. "-" .. sensor.Name, if type(touching) == "table" then #touching else "unavailable")
	end
end
PH.at(2, function() report("tangent") end)
PH.at(4, function()
	second.Position = Vector3.new(1.99, 5, 0)
	report("overlap")
end)
PH.at(8, function()
	second.Position = Vector3.new(2.01, 5, 0)
	report("separate")
end)

PH.run(14)
