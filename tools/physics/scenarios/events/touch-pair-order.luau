-- physics: frames=16 context=server tags=touch,order studio-version=0.747
workspace.Gravity = 0
local ball = PH.part({ Name = "Moving", Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Position = Vector3.new(-4, 20, 0), CanCollide = false })
ball:SetNetworkOwner(nil)
local function watch(signal, source)
	PH.watch(signal, "dispatch", function(other) return source .. "/" .. other.Name end)
end
for _, name in { "First", "Second", "Third" } do
	local sensor = PH.part({ Name = name, Position = Vector3.new(0, 20, 0), Size = Vector3.one * 2, Anchored = true, CanCollide = false })
	watch(sensor.Touched, name .. "-begin")
	watch(sensor.TouchEnded, name .. "-end")
	if name == "First" then watch(sensor.Touched, "First-later-listener") end
end
watch(ball.Touched, "moving-begin")
watch(ball.TouchEnded, "moving-end")
PH.at(2, function() ball.AssemblyLinearVelocity = Vector3.new(36, 0, 0) end)
PH.at(8, function()
	local list = {}
	for _, part in ball:GetTouchingParts() do table.insert(list, part.Name) end
	PH.note("query-order", table.concat(list, ","))
end)
PH.trace(ball)
PH.run()
