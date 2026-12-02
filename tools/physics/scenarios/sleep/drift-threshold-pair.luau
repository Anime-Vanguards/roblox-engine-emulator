-- physics: frames=170 context=server tags=sleep,threshold studio-version=0.747
-- Give two frictionless boxes speeds just below and above the measured sleep boundary and trace which keeps moving.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(110, 2, 110),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 1, 1),
})

for lane, speed in { 0.32, 0.329 } do
	local box = PH.part({
		Name = "Lane" .. lane, Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(0, 1, lane * 6),
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 1, 1),
	})
	PH.trace(box)
	PH.at(65, function() box.AssemblyLinearVelocity = Vector3.new(speed, 0, 0) end)
end
for _, frame in { 60, 67, 110, 165 } do
	PH.at(frame, function() PH.note("awake", workspace:GetNumAwakeParts()) end)
end

PH.run(170)
