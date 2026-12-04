-- physics: frames=60 context=server tags=bulk-move,cframe,edit,free-flight
-- Three falling parts are moved by Workspace:BulkMoveTo, first with FireCFrameChanged at PH15 and then with FireAllEvents at PH30.
local V = Vector3.new
local parts = {}
for i = 1, 3 do
	parts[i] = PH.part({ Name = "Part" .. i, Size = V(1, 1, 1), Position = V(i * 3, 40, 0), CanCollide = false })
	PH.trace(parts[i])
end
PH.at(2, function() parts[2].AssemblyLinearVelocity = V(0, 0, 4) end)
PH.at(15, function()
	local cfs = {}
	for i, p in parts do cfs[i] = p.CFrame * CFrame.new(0, 5, 0) * CFrame.Angles(0, 0.5, 0) end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end)
PH.at(30, function()
	local cfs = {}
	for i, p in parts do cfs[i] = p.CFrame + V(2, 0, 0) end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireAllEvents)
end)

PH.run()
