-- physics: frames=352 context=server tags=sleep,awake-count studio-version=0.747
-- Enlarge a sleeping box into the floor and check its height, center position and awake count after the write.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(95, 2, 95),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

PH.note("creation-phase", math.round(workspace.DistributedGameTime * 240) % 4)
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
	PH.note("height-before", body.Size.Y)
	noteAwake("before-awake")
end)

PH.at(210, function()
	body.Size = Vector3.new(3, 3.5, 3)
	PH.note("height-written", body.Size.Y)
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
