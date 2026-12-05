-- physics: frames=30 context=server tags=triage,mechanisms,lift,prismatic,limits,load
-- Studio: a platform resting on its prismatic LowerLimit 0 holds y 1.00000 with no load and under one lying cylinder; with a second cylinder stacked on the first at zero gap it dips at most 0.00023 below the limit, and the first cylinder stays on it (the second rolls off and is not traced).
local V = Vector3.new
local function frameAt(pos, axis)
	axis = axis.Unit
	local ref = if math.abs(axis.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis
	local z = axis:Cross(ref).Unit
	return CFrame.fromMatrix(pos, axis, z:Cross(axis).Unit, z)
end
local function part(name, pos, size, anchored, shape, collide)
	local p = PH.part({ Name = name, Anchored = anchored, CanCollide = collide, Shape = shape })
	p.Size = size
	p.CFrame = CFrame.new(pos)
	return p
end
local function att(p, pos, axis)
	local a = Instance.new("Attachment")
	a.CFrame = p.CFrame:ToObjectSpace(frameAt(pos, axis))
	a.Parent = p
	return a
end
workspace.Gravity = 196.2
part("Floor", V(0, -0.5, 60), V(240, 1, 240), true, Enum.PartType.Block, true)
local function lane(name, z, loads)
	local guide = part(name .. "Guide", V(0, 1, z), V(1, 1, 1), true, Enum.PartType.Block, false)
	local platform = part(name .. "Platform", V(0, 1, z), V(4, 0.5, 4), false, Enum.PartType.Block, true)
	PH.trace(platform, name .. "-platform")
	local slide = Instance.new("PrismaticConstraint")
	slide.Attachment0, slide.Attachment1 = att(guide, V(0, 1, z), Vector3.yAxis), att(platform, V(0, 1, z), Vector3.yAxis)
	slide.LimitsEnabled = true
	slide.LowerLimit = 0
	slide.UpperLimit = 8
	slide.Restitution = 0
	slide.Parent = guide
	if loads >= 1 then
		local load1 = part(name .. "Load1", V(0.5, 2.25, z + 1), V(2, 2, 2), false, Enum.PartType.Cylinder, true)
		load1.CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.3, 0.5)
		PH.trace(load1, name .. "-load1")
	end
	if loads >= 2 then
		local load2 = part(name .. "Load2", V(-1, 4.25, z + 1), V(2, 2, 2), false, Enum.PartType.Cylinder, true)
		load2.CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.3, 0.5)
	end
end
lane("Stacked", 0, 2)
lane("One", 60, 1)
lane("Empty", 120, 0)
PH.run()
