-- physics: frames=150 context=server tags=prismatic,limits,restitution,constraint-props
-- Two blocks fall along vertical prismatic rails onto their LowerLimit stop, with limit Restitution 0.7 and 0.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local vertical = CFrame.Angles(0, 0, math.pi / 2)
for i, restitution in { 0.7, 0 } do
	local z = -6 + 12 * (i - 1)
	local rail = PH.part({ Name = "Rail" .. i, Size = V(1, 1, 1), Position = V(0, 10, z), Anchored = true, CanCollide = false })
	local block = PH.part({ Name = "Block" .. i, Size = V(2, 2, 2), Position = V(0, 16, z), CanCollide = false })
	local slide = Instance.new("PrismaticConstraint")
	slide.Attachment0 = attach(rail, vertical)
	slide.Attachment1 = attach(block, vertical)
	slide.LimitsEnabled = true
	slide.LowerLimit = -4
	slide.UpperLimit = 8
	slide.Restitution = restitution
	slide.Parent = rail
	PH.trace(block)
end

PH.run()
