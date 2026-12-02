-- physics: frames=32 context=server tags=touch,weld,filters studio-version=0.747
-- The sensor stays inside the wall while a third part joins and leaves its assembly.
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local lanes = {}
local function lane(label, x, sensorRoot, connected, moving, corner)
	local centre = Vector3.new(x, 100, 0)
	local wall = PH.part({ Name = label .. "Wall", Position = centre, Size = Vector3.one * 8, Anchored = true })
	local sensor = PH.part({ Name = label .. "Sensor", ClassName = if corner then "CornerWedgePart" else "Part",
		Position = centre + Vector3.xAxis * 0.125, Size = Vector3.one * 2, CanCollide = false, RootPriority = if sensorRoot then 127 else 0 })
	local mate = PH.part({ Name = label .. "Mate", Position = centre + Vector3.yAxis * 8, Size = Vector3.one, CanCollide = false,
		RootPriority = if sensorRoot then 0 else 127 })
	local endpoint = sensor
	if not connected then
		endpoint = PH.part({ Name = label .. "Other", Position = centre + Vector3.yAxis * 12, Size = Vector3.one, CanCollide = false })
		endpoint:SetNetworkOwner(nil)
	end
	local weld = Instance.new("WeldConstraint")
	weld.Enabled = false
	weld.Part0, weld.Part1, weld.Parent = endpoint, mate, endpoint
	sensor:SetNetworkOwner(nil)
	mate:SetNetworkOwner(nil)
	if moving then
		sensor.AssemblyLinearVelocity = Vector3.xAxis
		mate.AssemblyLinearVelocity = Vector3.xAxis
	end
	PH.trace(sensor, label)
	PH.watch(sensor.Touched, label .. "-sensor-begin", function(hit) return hit.Name end)
	PH.watch(sensor.TouchEnded, label .. "-sensor-end", function(hit) return hit.Name end)
	PH.watch(wall.Touched, label .. "-wall-begin", function(hit) return hit.Name end)
	PH.watch(wall.TouchEnded, label .. "-wall-end", function(hit) return hit.Name end)
	table.insert(lanes, { label = label, sensor = sensor, wall = wall, weld = weld })
end
lane("Root", 0, true, true, false, false)
lane("Follower", 24, false, true, false, false)
lane("Moving", 48, true, true, true, true)
lane("Unrelated", 72, false, false, false, false)

local function membership(item)
	return string.format("%s %s", tostring(table.find(item.sensor:GetTouchingParts(), item.wall) ~= nil),
		tostring(table.find(item.wall:GetTouchingParts(), item.sensor) ~= nil))
end
for _, frame in { 10, 11, 12, 19, 20, 21, 28, 29, 30 } do
	PH.at(frame, function()
		for _, item in lanes do
			PH.note(item.label .. "-before", membership(item))
			if frame == 11 or frame == 29 then item.weld.Enabled = true end
			if frame == 20 then item.weld.Enabled = false end
			PH.note(item.label .. "-after", membership(item))
		end
	end)
end
PH.run()
