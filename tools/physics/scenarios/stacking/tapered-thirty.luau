-- physics: frames=165 context=server tags=stacking,stack,rest,mass-ratio studio-version=0.747
-- Place thirty wide slabs in a tapered tower and check whether each slab stays above the one supporting it.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor", Size = Vector3.new(70, 2, 70), Position = Vector3.new(0, -1, 0), Anchored = true,
})

local blocks = {}
for level = 1, 30 do
	local width = 20 + (30 - level) * 0.5
	local density = 4 * 0.92 ^ (level - 1)
	local block = PH.part({
		Name = "Layer" .. level, Size = Vector3.new(width, 1.5, width),
		Position = Vector3.new(0, (level - 0.5) * 1.5, 0),
		CustomPhysicalProperties = PhysicalProperties.new(density, 0.9, 0, 1, 1),
	})
	blocks[level] = block
	if level == 1 or level == 15 or level == 30 then PH.trace(block) end
end
PH.at(160, function()
	local offSupport = 0
	local minGap = math.huge
	for level = 2, #blocks do
		local lower, upper = blocks[level - 1], blocks[level]
		local center = lower.CFrame:PointToObjectSpace(upper.Position)
		minGap = math.min(minGap, center.Y)
		if center.Y < 0.75 or math.abs(center.X) > lower.Size.X / 2 or math.abs(center.Z) > lower.Size.Z / 2 then
			offSupport += 1
		end
	end
	PH.note("off-support", offSupport)
	PH.note("min-center-gap", minGap)
	PH.note("top-y", blocks[30].Position.Y)
end)

PH.run(165)
