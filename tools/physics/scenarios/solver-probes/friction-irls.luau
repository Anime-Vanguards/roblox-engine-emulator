-- physics: frames=20 context=server tags=contact,friction,solver-probe studio-version=0.747
-- 2-stud balls resting on floors of friction 0.2, 0.5 and 0.8 get 5, 20 or 60 studs/s at frame 3. Nextgen solves a sliding
-- contact's friction as an iteratively reweighted cone: in the first AL iteration it applies b / (1 + b h / (mu_t |slip|)) of
-- the bound b, then converges to b; how fast it converges shows in each step's result.
workspace.Gravity = 196.2
local writes = {}
local lanes = { { 0.2, 20 }, { 0.5, 20 }, { 0.8, 20 }, { 0.5, 5 }, { 0.5, 60 } }
for i, lane in lanes do
	local z = (i - 3) * 12
	local material = PhysicalProperties.new(1, lane[1], 0, 1, 1)
	PH.part({ Anchored = true, Size = Vector3.new(800, 2, 8), Position = Vector3.new(300, -1, z), CustomPhysicalProperties = material })
	local ball = PH.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = Vector3.new(0, 1, z), CustomPhysicalProperties = material })
	PH.trace(ball, "mu" .. lane[1] .. "-v" .. lane[2])
	writes[#writes + 1] = function() ball.AssemblyLinearVelocity = Vector3.new(lane[2], 0, 0) end
end
PH.at(3, function() for _, write in writes do write() end end)
PH.run(20)
