-- physics: frames=75 context=server tags=limits,cylinder,containment,depenetration studio-version=0.747
-- Place two rotated boxes inside a long cylinder and measure how far they move toward its side and its end caps.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local cylinder = PH.part({
	Name = "Cylinder", Shape = Enum.PartType.Cylinder, Size = Vector3.new(40, 6, 6),
	CFrame = CFrame.new(5, 25, 0) * CFrame.Angles(math.rad(17), math.rad(29), math.rad(11)),
	Anchored = true,
})
for i, offset in { Vector3.new(-5, 0.8, 1.1), Vector3.new(5, -0.8, -1.1) } do
	local box = PH.part({
		Name = "Box" .. i, Size = Vector3.new(0.6, 0.8, 1),
		CFrame = cylinder.CFrame * CFrame.new(offset) * CFrame.Angles(0.3, -0.4, 0.6),
	})
	PH.trace(box)
	PH.watch(box.Touched, "contact-" .. i)
	PH.at(70, function()
		local center = cylinder.CFrame:PointToObjectSpace(box.Position)
		PH.note("radius-" .. i, math.sqrt(center.Y * center.Y + center.Z * center.Z))
		PH.note("axial-travel-" .. i, math.abs(center.X - offset.X))
	end)
end

PH.run(75)
