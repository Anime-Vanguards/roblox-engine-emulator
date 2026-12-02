-- physics: frames=210 context=server tags=contact,sleep,gravity studio-version=0.747
workspace.Gravity = 196.2
PH.note("empty", workspace:GetNumAwakeParts())
local floor = PH.part({ Anchored = true, Size = Vector3.new(12, 2, 12), Position = Vector3.new(0, -1, 0) })
local grounded = PH.part({ Size = Vector3.one * 2, Position = Vector3.yAxis })
PH.trace(grounded, "grounded")
PH.at(65, function() workspace.Gravity = 98.1 end)
PH.at(92, function()
	grounded:Destroy()
	floor:Destroy()
	workspace.Gravity = 0
end)
PH.at(98, function()
	for i, collide in { false, true } do
		for mode = 1, 3 do
			local label = (if collide then "on" else "off") .. ({ "Rest", "Move", "Spin" })[mode]
			local p = PH.part({ CanCollide = collide, Size = Vector3.one * 2,
				Position = Vector3.new(0, 40, (3 * i + mode) * 8) })
			if mode == 2 then p.AssemblyLinearVelocity = Vector3.new(0.2, 0, 0) end
			if mode == 3 then p.AssemblyAngularVelocity = Vector3.new(0, 0.2, 0) end
			PH.trace(p, label)
		end
	end
end)
PH.at(170, function() workspace.Gravity = 24 end)
local elapsed = 0
local count = PH.watch(game:GetService("RunService").PostSimulation, "awake", function(dt)
	elapsed += dt
	return string.format("%d %d %.9g %.9g", PH.frame(), workspace:GetNumAwakeParts(), elapsed, workspace.Gravity)
end)
PH.run(210)
count:Disconnect()
