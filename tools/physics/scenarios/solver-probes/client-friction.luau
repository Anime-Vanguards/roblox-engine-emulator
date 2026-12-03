-- physics: frames=40 context=client tags=contact,friction,solver-probe studio-version=0.747
-- Client-role copy of solver-probes/friction: the same scene simulated by a playing client.
-- Boxes launched at 30 studs/s. Nextgen friction is an isotropic cone: the sliding velocity loses mu * g * h per step
-- in its own direction, whatever the box's yaw; mu is the FrictionWeight average of both surfaces.
workspace.Gravity = 196.2
local function floor(z, friction, weight)
	PH.part({ Anchored = true, Size = Vector3.new(200, 2, 12), Position = Vector3.new(0, -1, z), CustomPhysicalProperties = PhysicalProperties.new(1, friction, 0, weight, 1) })
end
local lanes = {
	{ "mu0.2", 0.2, 0.2, 1, 0, 0 }, { "mu0.5", 0.5, 0.5, 1, 0, 0 }, { "mu0.8", 0.8, 0.8, 1, 0, 0 },
	{ "mix0.2on0.8w3", 0.2, 0.8, 3, 0, 0 }, { "dir30", 0.5, 0.5, 1, 30, 0 }, { "dir45", 0.5, 0.5, 1, 45, 0 }, { "dir45yaw45", 0.5, 0.5, 1, 45, 45 },
}
local boxes = {}
for i, lane in lanes do
	local z = (i - 4) * 40
	floor(z, lane[3], lane[4])
	local box = PH.part({ Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(-80, 1, z) * CFrame.Angles(0, math.rad(lane[6]), 0), CustomPhysicalProperties = PhysicalProperties.new(1, lane[2], 0, 1, 1) })
	PH.trace(box, lane[1])
	boxes[i] = { box, math.rad(lane[5]) }
end
PH.at(5, function()
	for _, b in boxes do b[1].AssemblyLinearVelocity = Vector3.new(30 * math.cos(b[2]), 0, 30 * math.sin(b[2])) end
end)
PH.run(40)
