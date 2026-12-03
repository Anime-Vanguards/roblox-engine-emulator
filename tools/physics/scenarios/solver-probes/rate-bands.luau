-- physics: frames=40 context=server tags=contact,stepping,solver-probe studio-version=0.747
-- Boxes of side 1, 2 and 4 on a frictionless floor given 30-160 studs/s at frame 3, and 2-stud balls spun at 40-100 rad/s.
-- Nextgen: a property write holds an island at a raised rate for about 60 fine steps; then speed bands 30(L+0.6) and
-- 90(L+0.6) studs/s and a rotation limit |w| h <= 0.774 rad pick 60/120/240 Hz. Rates show in the substep displacement.
workspace.Gravity = 196.2
local slick = PhysicalProperties.new(1, 0, 0, 100, 1)
local writes = {}
local row = 0
for _, side in { 1, 2, 4 } do
	for _, speed in { 30, 60, 100, 160 } do
		row += 1
		local z = row * 10
		PH.part({ Anchored = true, Size = Vector3.new(800, 2, 8), Position = Vector3.new(300, -1, z), CustomPhysicalProperties = slick })
		local box = PH.part({ Size = Vector3.new(side, side, side), Position = Vector3.new(0, side / 2, z), CustomPhysicalProperties = slick })
		PH.trace(box, "L" .. side .. "-v" .. speed)
		writes[#writes + 1] = function() box.AssemblyLinearVelocity = Vector3.new(speed, 0, 0) end
	end
end
for i, spin in { 40, 50, 90, 100 } do
	PH.part({ Anchored = true, Size = Vector3.new(8, 2, 8), Position = Vector3.new(-30, -1, i * 10), CustomPhysicalProperties = slick })
	local ball = PH.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = Vector3.new(-30, 1, i * 10), CustomPhysicalProperties = slick })
	PH.trace(ball, "spin" .. spin)
	writes[#writes + 1] = function() ball.AssemblyAngularVelocity = Vector3.new(0, spin, 0) end
end
PH.at(3, function() for _, write in writes do write() end end)
PH.run(40)
