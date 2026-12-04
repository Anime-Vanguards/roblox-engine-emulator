-- physics: frames=16 context=server tags=contact,joints,spawn
-- Jointed overlap probe (CONTACT-O): in vehicles/rolling-drum-cart, Studio's island
-- has no unilateral rows while the hinged drums overlap the bed by 0.925 in free fall. Each lane is a bed and one drum
-- in free fall, far apart, with a distinct bed length so the trace's island mass names the lane. Hinged lanes at
-- 0.925 and 0.1 overlap separate a joint filter from a depth filter; unjointed lanes are the controls; the ball
-- socket lane asks whether any constraint filters the pair.
local V = Vector3.new
local CF = CFrame.new

local function attachment(part, worldFrame)
	local a = Instance.new("Attachment")
	a.CFrame = part.CFrame:ToObjectSpace(worldFrame)
	a.Parent = part
	return a
end

-- bed mass 1.365 * length (plastic 0.7, 0.65 x 3 section); drum 9.896.
local lanes = {
	{ name = "hinge-deep", length = 5, overlap = 0.925, joint = "HingeConstraint" },
	{ name = "hinge-shallow", length = 5.5, overlap = 0.1, joint = "HingeConstraint" },
	{ name = "free-shallow", length = 6, overlap = 0.1 },
	{ name = "free-deep", length = 6.5, overlap = 0.925 },
	{ name = "ball-deep", length = 7, overlap = 0.925, joint = "BallSocketConstraint" },
}
for lane, input in lanes do
	local start = CF((lane - 3) * 40, 100, 0)
	local bed = PH.part({ Name = input.name, Size = V(input.length, 0.65, 3), CFrame = start })
	-- Drum top at the bed's bottom face (y -0.325) plus the overlap; radius 1.
	local center = start * CF(1.8, -0.325 + input.overlap - 1, 0)
	local drum = PH.part({ Name = input.name .. "-drum", Shape = Enum.PartType.Cylinder, Size = V(4.5, 2, 2),
		CFrame = center * CFrame.Angles(0, math.pi / 2, 0) })
	if input.joint then
		local constraint = Instance.new(input.joint)
		constraint.Attachment0 = attachment(bed, drum.CFrame)
		constraint.Attachment1 = attachment(drum, drum.CFrame)
		constraint.Parent = bed
	end
	PH.trace(bed, input.name)
	PH.trace(drum, input.name .. "-drum")
end
PH.run(16)
