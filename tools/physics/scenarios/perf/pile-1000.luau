-- physics: frames=300 context=server tags=perf,pile,contact perf chaotic studio-version=0.747
-- Drop 1000 boxes in layers and measure pile height, awake parts and RMS speed.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(80, 2, 80),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.65, 0, 1, 1),
})

local boxes = table.create(1000)
for i = 1, 1000 do
	local index = i - 1
	local col = index % 10
	local row = math.floor(index / 10) % 10
	local layer = math.floor(index / 100)
	local shift = ((layer % 2) - 0.5) * 0.42
	local box = PH.part({
		Name = "Box" .. i, Size = Vector3.new(2, 2, 2),
		CFrame = CFrame.new((col - 4.5) * 2.1 + shift, 8 + layer * 2.5, (row - 4.5) * 2.1 - shift)
			* CFrame.Angles(0, math.rad((i % 7) - 3), 0),
		CustomPhysicalProperties = PhysicalProperties.new(1, 0.65, 0, 1, 1),
	})
	boxes[i] = box
end
for _, i in { 1, 333, 666, 1000 } do PH.trace(boxes[i]) end

local function summarize()
	local totalY, sumSpeedSquared, highest = 0, 0, -math.huge
	for _, box in boxes do
		local y = box.Position.Y
		local velocity = box.AssemblyLinearVelocity
		totalY += y
		sumSpeedSquared += velocity:Dot(velocity)
		highest = math.max(highest, y)
	end
	PH.note("mean-y", totalY / #boxes)
	PH.note("highest", highest)
	PH.note("rms-speed", math.sqrt(sumSpeedSquared / #boxes))
	PH.note("awake", workspace:GetNumAwakeParts())
end
for _, frame in { 1, 45, 120, 210, 299 } do PH.at(frame, summarize) end

PH.run(300)
