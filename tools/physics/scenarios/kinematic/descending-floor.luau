-- physics: frames=157 context=server tags=kinematic,cframe,platform studio-version=0.747
-- Lower a floor by repeated CFrame writes and trace the box's downward motion and the reported floor velocity.
game:GetService("Players").CharacterAutoLoads = false

local floor = PH.part({
	Name = "Floor",
	Size = Vector3.new(32, 2, 32),
	CFrame = CFrame.new(0, 19, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(0, 21, 0),
})

PH.trace(floor)
PH.trace(body)

for frame = 63, 130 do
	PH.at(frame, function() floor.CFrame -= Vector3.new(0, 0.14, 0) end)
end

PH.run(157)
