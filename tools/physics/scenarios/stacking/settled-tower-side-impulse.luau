-- physics: frames=156 context=server tags=stacking,stack,impulse,topple chaotic studio-version=0.747
-- Strike the top of a settled six-block stack sideways and measure which layers leave their starting positions.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(110, 2, 110),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local layers = {}
for i = 1, 6 do
	layers[i] = PH.part({
		Name = "Layer" .. i, Size = Vector3.new(3, 2, 3),
		Position = Vector3.new(0, i * 2 - 1, 0), Material = Enum.Material.Wood,
	})
	PH.trace(layers[i])
end
PH.at(65, function()
	local top = layers[6]
	top:ApplyImpulseAtPosition(top.AssemblyMass * Vector3.new(19, 0, 0), top.Position + Vector3.yAxis)
end)
PH.at(150, function()
	local loose = 0
	for _, piece in layers do
		if math.abs(piece.Position.X) > 1 then loose += 1 end
	end
	PH.note("displaced", loose)
end)

PH.run(156)
