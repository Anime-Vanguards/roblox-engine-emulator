-- physics: frames=94 context=server tags=friction,static-friction,threshold studio-version=0.747
-- Place three boxes within one percent of the predicted static-friction angle and measure downslope travel.
game:GetService("Players").CharacterAutoLoads = false

for lane, ratio in { 0.99, 1, 1.01 } do
	local ramp = CFrame.new(0, 15, lane * 14) * CFrame.Angles(0, 0, math.atan(0.5 * ratio))
	local surface = PhysicalProperties.new(1, 0.5, 0, 1, 1)
	PH.part({
		Name = "Ramp", Anchored = true, Size = Vector3.new(95, 2, 10),
		CFrame = ramp, CustomPhysicalProperties = surface,
	})
	local box = PH.part({
		Name = "Lane" .. lane, Size = Vector3.new(6, 1, 5),
		CFrame = ramp * CFrame.new(12, 1.5, 0), CustomPhysicalProperties = surface,
	})
	PH.trace(box)
	PH.at(90, function() PH.note("downslope-" .. lane, 12 - ramp:PointToObjectSpace(box.Position).X) end)
end

PH.run(94)
