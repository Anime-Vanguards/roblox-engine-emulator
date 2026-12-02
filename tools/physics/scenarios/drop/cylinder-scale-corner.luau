-- physics: frames=142 context=server tags=drop,scale,height,cylinder chaotic studio-version=0.747
-- Drop 0.2- and 200-stud cylinders at the plate corner, each from 0.65 and 55 studs of bottom clearance.
game:GetService("Players").CharacterAutoLoads = false

local inputs = {
	{ name = "SmallLow", size = 0.2, gap = 0.65 },
	{ name = "SmallHigh", size = 0.2, gap = 55 },
	{ name = "LargeLow", size = 200, gap = 0.65 },
	{ name = "LargeHigh", size = 200, gap = 55 },
}
for lane, input in inputs do
	local laneZ = (lane - 1) * 950
	PH.part({
		Name = "Floor" .. input.name, Size = Vector3.new(450, 2, 450),
		Position = Vector3.new(0, -1, laneZ), Anchored = true,
	})
	local size = Vector3.new(input.size, input.size, input.size)
	local edgeOffset = if size.X < 3 then 225 - size.X * 0.35 else 225 + size.X * 0.13
	local body = PH.part({
		Name = input.name, Shape = Enum.PartType.Cylinder,
		Size = size,
		CFrame = CFrame.new(edgeOffset, size.Y * 0.5 + input.gap, laneZ + edgeOffset) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Wood,
	})
	PH.trace(body)
	PH.watch(body.Touched, "contact-" .. input.name)
end

PH.run(142)
