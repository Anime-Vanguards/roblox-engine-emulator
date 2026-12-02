-- physics: frames=352 context=server tags=sleep,awake-count studio-version=0.747
-- Write horizontal velocity to a settled box and record when it wakes and sleeps again.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(95, 2, 95),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local body = PH.part({
	Name = "Body",
	Size = Vector3.new(3, 2, 3),
	CFrame = CFrame.new(0, 3.8, 0),
	Material = Enum.Material.Wood,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.6, 0, 1, 1),
})

PH.trace(body)

local function noteAwake(label)
	local count = workspace:GetNumAwakeParts()
	PH.note(label, count)
end

noteAwake("initial-awake")

PH.at(90, function()
	noteAwake("settling-awake")
end)

PH.at(209, function()
	noteAwake("before-awake")
end)

PH.at(210, function()
	body.AssemblyLinearVelocity = Vector3.new(16, 0, 0)
	noteAwake("write-awake")
end)

PH.at(211, function()
	noteAwake("next-awake")
end)

PH.at(225, function()
	noteAwake("after-awake")
end)

PH.at(350, function()
	noteAwake("final-awake")
end)

PH.run(352)
