-- physics: frames=67 context=server tags=friction,tangent studio-version=0.747
-- Launch three identical sliders at equal speed along X, Z and the diagonal and compare tangential velocity loss.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(180, 2, 180),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.2, 0, 1, 1),
})

for lane, direction in { Vector3.xAxis, Vector3.zAxis, Vector3.new(1, 0, 1).Unit } do
	local body = PH.part({
		Name = "Lane" .. lane, Size = Vector3.new(3, 1, 3),
		Position = Vector3.new(lane * 25 - 70, 0.5, -30),
		CustomPhysicalProperties = PhysicalProperties.new(1, 0.2, 0, 1, 1),
	})
	PH.at(6, function() body.AssemblyLinearVelocity = direction * 38 end)
	PH.trace(body)
end

PH.run(67)
