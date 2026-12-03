-- physics: frames=12 context=server tags=contact,penetration,solver-probe
-- Fresh contacts on cylinder caps at a 0.3-stud penetration. With zero friction the first
-- angular impulse measures the horizontal position of a single normal contact.
workspace.Gravity = 196.2

local cap = Vector3.new(1.6, 1.9, 1.9)
local box = Vector3.new(1.9, 1.6, 1.9)
local shelf = Vector3.new(9, 0.5, 9)
local material = PhysicalProperties.new(1, 0, 0, 1, 1)

local function body(name, size, isCap, anchored, base, offset)
    local halfHeight = (if isCap then size.X else size.Y) * 0.5
    local center = base + offset + Vector3.yAxis * (if anchored then -halfHeight else halfHeight - 0.3)
    return PH.part({
        Name = name,
        Shape = if isCap then Enum.PartType.Cylinder else Enum.PartType.Block,
        Size = size,
        CFrame = CFrame.new(center) * (if isCap then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity),
        CustomPhysicalProperties = material,
        Anchored = anchored,
    })
end

local function pair(name, z, moving, movingCap, fixed, fixedCap, offset)
    local base = Vector3.new(0, 0, z)
    body("Support", fixed, fixedCap, true, base, Vector3.zero)
    PH.trace(body(name, moving, movingCap, false, base, offset), name)
end

pair("CoaxialCaps", 0, cap, true, cap, true, Vector3.zero)
pair("OffsetCaps", 12, cap, true, cap, true, Vector3.new(0.24, 0, -0.36))
pair("CapOnShelf", 24, cap, true, shelf, false, Vector3.zero)
pair("CapOnBox", 36, cap, true, box, false, Vector3.new(0.18, 0, 0))
pair("BoxOnCap", 48, box, false, cap, true, Vector3.new(0.18, 0, 0))
pair("BoxOnBox", 60, box, false, box, false, Vector3.new(0.18, 0, 0))

PH.run(12)
