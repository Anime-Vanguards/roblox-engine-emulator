-- physics: frames=210 context=server tags=contact,sleep,flight studio-version=0.747
-- Each lane has no neighbors. Later, anchoring lanes one at a time identifies their contribution to the awake count.
workspace.Gravity = 0
local speeds = { 0, 0.1, 0.2, 0.30, 0.32, 0.329, 0.4, 1 }
PH.note("empty", workspace:GetNumAwakeParts())
local index = 0
for _, collide in { false, true } do
	for _, spin in { false, true } do
		for i, speed in speeds do
			index += 1
			local lane = index
			local label = (if collide then "on" else "off") .. (if spin then "Spin" else "Move") .. i
			local part = PH.part({ Anchored = true, CanCollide = collide, Size = Vector3.one * 2,
				Position = Vector3.new(0, 8, lane * 6) })
			PH.trace(part, label)
			PH.at(3, function()
				part.Anchored = false
				if spin then
					part.AssemblyAngularVelocity = Vector3.new(0, speed, 0)
				else
					part.AssemblyLinearVelocity = Vector3.new(speed, 0, 0)
				end
			end)
			PH.at(140 + 2 * lane, function() part.Anchored = true end)
		end
	end
end
local elapsed = 0
local count = PH.watch(game:GetService("RunService").PostSimulation, "awake", function(dt)
	elapsed += dt
	return string.format("%d %d %.9g", PH.frame(), workspace:GetNumAwakeParts(), elapsed)
end)
PH.run(210)
count:Disconnect()
