-- physics: frames=90 context=server tags=contact,sleep,solver-probe studio-version=0.747
-- Boxes gliding on a frictionless floor at 0.3 to 1 stud/s and balls spinning in place at 0.1 to 0.3 rad/s, all set at
-- frame 3. Nextgen puts a contact island to sleep about 31 frames after creation while it still moves slowly enough,
-- freezing it; faster ones stay awake.
workspace.Gravity = 196.2
local slick = PhysicalProperties.new(1, 0, 0, 100, 1)
local movers = {}
for i, speed in { 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 1 } do
	PH.part({ Anchored = true, Size = Vector3.new(30, 2, 8), Position = Vector3.new(0, -1, i * 10), CustomPhysicalProperties = slick })
	local box = PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(0, 1, i * 10), CustomPhysicalProperties = slick })
	PH.trace(box, "glide" .. speed)
	movers[#movers + 1] = function() box.AssemblyLinearVelocity = Vector3.new(speed, 0, 0) end
end
for i, spin in { 0.1, 0.15, 0.2, 0.25, 0.3 } do
	PH.part({ Anchored = true, Size = Vector3.new(8, 2, 8), Position = Vector3.new(40, -1, i * 10), CustomPhysicalProperties = slick })
	local ball = PH.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = Vector3.new(40, 1, i * 10), CustomPhysicalProperties = slick })
	PH.trace(ball, "spin" .. spin)
	movers[#movers + 1] = function() ball.AssemblyAngularVelocity = Vector3.new(0, spin, 0) end
end
PH.at(3, function() for _, move in movers do move() end end)
for f = 1, 90 do
	PH.at(f, function() PH.note("awake", workspace:GetNumAwakeParts()) end)
end
PH.run(90)
