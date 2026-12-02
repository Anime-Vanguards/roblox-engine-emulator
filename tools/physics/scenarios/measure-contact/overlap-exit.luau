-- physics: frames=32 context=server tags=contact,penetration,shapes studio-version=0.747
-- Measure the first separation and final face for a body contained in an anchored slab.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 0

local material = PhysicalProperties.new(1, 0, 0, 1, 1)
local poses = {
	{ "zero", CFrame.identity },
	{ "quarter", CFrame.new(0, 0, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0) },
	{ "half", CFrame.new(0, 0, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1) },
	{ "plus", CFrame.Angles(0, 1e-6, 0) },
	{ "minus", CFrame.Angles(0, -1e-6, 0) },
}
local lanes = 0

local function measure(slabName, slabSize, side, verticalOffset, shape, pose, bodyFirst)
	local column = lanes % 8
	local row = math.floor(lanes / 8)
	lanes += 1
	local center = Vector3.new((column - 3) * 48, 0, (row - 2) * 48)
	local slab = { Anchored = true, Size = slabSize, CFrame = CFrame.new(center), CustomPhysicalProperties = material }
	local props = {
		Size = Vector3.one * side, CFrame = CFrame.new(center + Vector3.new(0, verticalOffset, 0)) * pose[2],
		CustomPhysicalProperties = material,
	}
	if shape == "Wedge" or shape == "CornerWedge" then
		props.ClassName = shape .. "Part"
	else
		props.Shape = Enum.PartType[shape]
	end
	if not bodyFirst then PH.part(slab) end
	local body = PH.part(props)
	if bodyFirst then PH.part(slab) end
	local order = if bodyFirst then "body" else "slab"
	PH.trace(body, slabName .. "-" .. shape .. "-" .. pose[1] .. "-" .. order)
end

-- The original deep box was six studs above the wide slab's center. Include its centered control.
for _, slab in {
	{ "wide-offset", Vector3.new(16, 48, 16), 4, 6 },
	{ "wide", Vector3.new(16, 48, 16), 4, 0 },
	{ "narrow", Vector3.new(8, 24, 24), 2, 0 },
} do
	for _, bodyFirst in { false, true } do
		for _, pose in poses do
			measure(slab[1], slab[2], slab[3], slab[4], "Block", pose, bodyFirst)
		end
		if slab[4] == 0 then
			for _, shape in { "Ball", "Cylinder", "Wedge", "CornerWedge" } do
				measure(slab[1], slab[2], slab[3], 0, shape, poses[1], bodyFirst)
			end
		end
	end
end
PH.run(32)
