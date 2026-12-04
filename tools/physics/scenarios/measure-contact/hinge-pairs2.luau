-- physics: frames=16 context=server tags=contact,joints,spawn
-- Jointed overlap probe 2 (CONTACT-O): hinge-pairs showed Studio NextGen keeps no contact rows between a bed and a drum
-- joined by a HingeConstraint or BallSocketConstraint, at 0.925 and 0.1 overlap, while unjointed pairs at both depths
-- collide. These lanes ask which constraint classes do it, whether a disabled hinge still does, and whether two parts
-- joined only through a third body are filtered. Every lane overlaps 0.1 in free fall; bed length names the lane in
-- the trace's island mass (bed 1.365 * length, drum 9.896, link 0.7).
local V = Vector3.new
local CF = CFrame.new

local function attachment(part, worldFrame)
	local a = Instance.new("Attachment")
	a.CFrame = part.CFrame:ToObjectSpace(worldFrame)
	a.Parent = part
	return a
end

local lanes = {
	{ name = "rope", length = 5, joint = "RopeConstraint", centres = true },
	{ name = "spring", length = 5.5, joint = "SpringConstraint", centres = true },
	{ name = "rod", length = 6, joint = "RodConstraint", centres = true },
	{ name = "prismatic", length = 6.5, joint = "PrismaticConstraint" },
	{ name = "cylindrical", length = 7, joint = "CylindricalConstraint" },
	{ name = "universal", length = 7.5, joint = "UniversalConstraint" },
	{ name = "align-position", length = 8, joint = "AlignPosition" },
	{ name = "hinge-disabled", length = 8.5, joint = "HingeConstraint", disabled = true },
	{ name = "hinge-chain", length = 9, chain = true },
}
for lane, input in lanes do
	local start = CF((lane - 5) * 40, 100, 0)
	local bed = PH.part({ Name = input.name, Size = V(input.length, 0.65, 3), CFrame = start })
	local center = start * CF(1.8, -0.325 + 0.1 - 1, 0)
	local drum = PH.part({ Name = input.name .. "-drum", Shape = Enum.PartType.Cylinder, Size = V(4.5, 2, 2),
		CFrame = center * CFrame.Angles(0, math.pi / 2, 0) })
	if input.chain then
		-- bed - link - drum: a 1-stud cube beside the bed, hinged to both; the drum still overlaps the bed by 0.1.
		local link = PH.part({ Name = input.name .. "-link", Size = V(1, 1, 1), CFrame = start * CF(-input.length / 2 - 1, 0, 0) })
		for _, pair in { { bed, link }, { link, drum } } do
			local constraint = Instance.new("HingeConstraint")
			constraint.Attachment0 = attachment(pair[1], link.CFrame)
			constraint.Attachment1 = attachment(pair[2], link.CFrame)
			constraint.Parent = pair[1]
		end
	else
		local constraint = Instance.new(input.joint)
		if input.centres then
			constraint.Attachment0 = attachment(bed, bed.CFrame)
			constraint.Attachment1 = attachment(drum, drum.CFrame)
			local distance = (bed.Position - drum.Position).Magnitude
			if input.joint == "SpringConstraint" then constraint.FreeLength = distance else constraint.Length = distance end
		else
			constraint.Attachment0 = attachment(bed, drum.CFrame)
			constraint.Attachment1 = attachment(drum, drum.CFrame)
		end
		if input.disabled then constraint.Enabled = false end
		constraint.Parent = bed
	end
	PH.trace(bed, input.name)
	PH.trace(drum, input.name .. "-drum")
end
PH.run(16)
