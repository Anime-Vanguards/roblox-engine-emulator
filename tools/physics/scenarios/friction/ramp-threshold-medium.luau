-- physics: frames=90 context=server tags=friction,static-friction,ramp studio-version=0.747
-- Bracket the angle at which a resting box starts to slide with friction 0.45.
game:GetService("Players").CharacterAutoLoads = false

local contact = PhysicalProperties.new(1, 0.45, 0, 1, 1)
for lane, degrees in { 16, 20, 23, 25, 28, 32 } do
	local ramp = CFrame.new(0, 0, 16 * lane) * CFrame.Angles(0, 0, math.rad(degrees))
	PH.part({
		Name = "Ramp", Anchored = true, Size = Vector3.new(120, 2, 12),
		CFrame = ramp, CustomPhysicalProperties = contact,
	})
	local box = PH.part({
		Name = "Slope" .. degrees, Size = Vector3.new(3, 1, 3),
		CFrame = ramp * CFrame.new(24, 1.5, 0), CustomPhysicalProperties = contact,
	})
	PH.trace(box)
	PH.at(86, function()
		PH.note("downhill-" .. degrees, 24 - ramp:PointToObjectSpace(box.Position).X)
	end)
end

PH.run(90)
