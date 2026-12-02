-- physics: frames=5 context=server tags=touch,filters,query studio-version=0.747
workspace.Gravity = 0
local rows = {}
for i, props in {
	{ "Solid", true, true, true, true, false, false },
	{ "Mute", true, true, false, false, false, false },
	{ "Passive", false, true, true, true, false, false },
	{ "One", false, true, true, true, true, false },
	{ "Reverse", false, true, true, true, false, true },
	{ "BothOff", false, false, true, true, true, false },
	{ "BothWatched", false, false, true, true, true, true },
	{ "OtherMute", false, true, true, false, true, false },
} do
	local name, collideA, collideB, touchA, touchB, watchA, watchB = table.unpack(props)
	local centre = Vector3.new(12 * i, 60, 0)
	local a = PH.part({ Name = name .. "A", Size = Vector3.one * 2, Position = centre, Anchored = true, CanCollide = collideA, CanTouch = touchA })
	local b = PH.part({ Name = name .. "B", Size = Vector3.one * 2, Position = centre + Vector3.xAxis, Anchored = true, CanCollide = collideB, CanTouch = touchB })
	if watchA then PH.watch(a.Touched, a.Name) end
	if watchB then PH.watch(b.Touched, b.Name) end
	table.insert(rows, { name, a, b })
end
local function read(label)
	for _, pair in rows do
		PH.note(pair[1] .. "-" .. label, tostring(#pair[2]:GetTouchingParts()) .. "/" .. tostring(#pair[3]:GetTouchingParts()))
	end
end
read("created")
PH.at(1, function() read("initial") end)
PH.at(2, function()
	for _, pair in rows do pair[3].Position = pair[2].Position + Vector3.xAxis * 2 end
	read("tangent")
end)
PH.at(3, function()
	for _, pair in rows do pair[3].Position = pair[2].Position + Vector3.xAxis * 2.01 end
	read("gap")
end)
PH.at(4, function()
	for _, pair in rows do pair[3].Position = pair[2].Position + Vector3.xAxis * 1.99 end
	read("shallow")
end)
PH.trace(rows[1][2])
PH.run()
