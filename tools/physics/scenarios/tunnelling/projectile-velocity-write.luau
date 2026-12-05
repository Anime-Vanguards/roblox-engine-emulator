-- physics: frames=80 context=server tags=tunnelling,high-speed,projectile,velocity-write
-- A launcher fires four projectiles by script: each is created at the muzzle at PH5, PH15, PH25 and PH35, aimed 4 degrees up and given AssemblyLinearVelocity along its look vector at 150, 400, 900 and 1600 studs/s. Under gravity they arc to an anchored target wall 0.5 studs thick, 60 studs away, then fall to the floor. The fastest moves 27 studs a frame.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(160, 2, 60), CFrame = CFrame.new(40, -1, 0), Anchored = true })
PH.part({ Name = "Target", Size = V(0.5, 30, 30), CFrame = CFrame.new(60.25, 15, 0), Anchored = true })
PH.part({ Name = "Launcher", Size = V(2, 2, 18), CFrame = CFrame.new(-2, 5, 0), Anchored = true, CanCollide = false })
local shots = { { 5, 150, "Bolt", V(0.4, 0.4, 2) }, { 15, 400, "Ball", V(0.6, 0.6, 0.6) }, { 25, 900, "Bolt", V(0.4, 0.4, 2) }, { 35, 1600, "Bolt", V(0.4, 0.4, 2) } }
for k, shot in shots do
	local frame, speed, kind, size = shot[1], shot[2], shot[3], shot[4]
	PH.at(frame, function()
		local aim = CFrame.new(0, 5, (k - 2.5) * 4) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(math.rad(4), 0, 0)
		local p = PH.part({ Name = "Shot" .. k, Size = size, CFrame = aim, Shape = kind == "Ball" and Enum.PartType.Ball or Enum.PartType.Block })
		p.AssemblyLinearVelocity = aim.LookVector * speed
		PH.trace(p)
	end)
end
PH.run()
