-- physics: frames=200 context=server tags=contact,sleep,solver-probe studio-version=0.747
-- Boxes gliding on frictionless floors at 0.318 to 0.33 studs/s from frame 3, and two boxes slowing from 0.8 studs/s on
-- floors of friction 0.001 and 0.002. Nextgen: a steady glide sleeps at 0.32 and stays awake at 0.322 (checked about
-- 0.5 s in); the check repeats, and slowing boxes sleep a few steps after passing about 0.31-0.32 studs/s.
workspace.Gravity = 196.2
local writes = {}
local i = 0
local function lane(friction, speed, label)
	i += 1
	local z = i * 8
	local material = PhysicalProperties.new(1, friction, 0, 100, 1)
	PH.part({ Anchored = true, Size = Vector3.new(400, 2, 6), Position = Vector3.new(150, -1, z), CustomPhysicalProperties = material })
	local box = PH.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(0, 1, z), CustomPhysicalProperties = material })
	PH.trace(box, label)
	writes[#writes + 1] = function() box.AssemblyLinearVelocity = Vector3.new(speed, 0, 0) end
end
for _, speed in { 0.318, 0.32, 0.322, 0.325, 0.33 } do lane(0, speed, "glide" .. speed) end
lane(0.001, 0.8, "slow-mu0.001")
lane(0.002, 0.8, "slow-mu0.002")
PH.at(3, function() for _, write in writes do write() end end)
for f = 1, 200 do
	PH.at(f, function() PH.note("awake", workspace:GetNumAwakeParts()) end)
end
PH.run(200)
