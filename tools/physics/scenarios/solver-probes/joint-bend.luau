-- physics: frames=30 context=server tags=constraints,hinge,cylindrical,position,solver-probe studio-version=0.747
-- Zero gravity. Unit cubes joined at their centres to anchored bases by a hinge or a cylindrical constraint along Z; at
-- frame 10 each base attachment is turned 5, 15, 30 or 60 degrees about X. Nextgen re-aligns the cube in the position
-- stage with no 3-degree cap: the first coarse correction is 2 tan(theta/2) scaled by a share near 250/251 that falls
-- slightly with the angle.
workspace.Gravity = 0
local edits = {}
local i = 0
for _, kind in { "Hinge", "Cylindrical" } do
	for _, angle in { 5, 15, 30, 60 } do
		i += 1
		local pos = Vector3.new(i * 4, 0, 0)
		local base = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = pos })
		local cube = PH.part({ CanCollide = false, Size = Vector3.one, Position = pos })
		local a0 = Instance.new("Attachment")
		a0.Axis, a0.SecondaryAxis = Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)
		a0.Parent = base
		local a1 = Instance.new("Attachment")
		a1.Axis, a1.SecondaryAxis = Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)
		a1.Parent = cube
		local joint = Instance.new(kind .. "Constraint")
		joint.Attachment0, joint.Attachment1 = a0, a1
		joint.Parent = cube
		PH.trace(cube, kind .. angle)
		edits[#edits + 1] = function() a0.CFrame = CFrame.Angles(math.rad(angle), 0, 0) * a0.CFrame end
	end
end
PH.at(10, function() for _, edit in edits do edit() end end)
PH.run(30)
