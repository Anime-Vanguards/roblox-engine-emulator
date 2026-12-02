-- physics: frames=280 context=server tags=drop,cylinder,rest,scale studio-version=0.747
-- Drop small and large horizontal cylinders from the same bottom clearance and compare residual motion after contact.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(120, 2, 120),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

for lane, side in { 0.2, 1, 4 } do
	local part = PH.part({
		Name = "Cylinder" .. lane, Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(side, side, side), Position = Vector3.new(lane * 14, 12 + side * 0.5, 0),
		CustomPhysicalProperties = PhysicalProperties.new(1, 0.5, 0.45, 1, 1),
	})
	PH.trace(part)
	PH.at(260, function() PH.note("speed-" .. lane, part.AssemblyLinearVelocity.Magnitude) end)
end

PH.run(280)
