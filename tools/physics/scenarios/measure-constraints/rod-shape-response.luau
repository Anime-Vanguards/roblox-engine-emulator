-- physics: frames=11 context=server tags=measurement,rod,inertia studio-version=0.747
-- Axis impulse controls measure the same shapes' inertia independently of each offset rod.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 0
local shapes = {
    {"cube", Enum.PartType.Block, Vector3.one},
    {"long", Enum.PartType.Block, Vector3.new(3, 1, 0.75)},
    {"tall", Enum.PartType.Block, Vector3.new(0.75, 2.5, 1.5)},
    {"flat", Enum.PartType.Block, Vector3.new(2.5, 0.5, 3)},
    {"ball", Enum.PartType.Ball, Vector3.one * 1.5},
    {"barrel", Enum.PartType.Cylinder, Vector3.new(3, 1.5, 1.5)},
    {"disc", Enum.PartType.Cylinder, Vector3.new(0.5, 2, 2)},
}
local left = Vector3.new(0.13, 0.31, -0.22)
local right = Vector3.new(-0.2, 0.17, 0.38)
local rotA, rotB = CFrame.Angles(0.43, -0.37, 0.62), CFrame.Angles(-0.52, 0.71, -0.24)
local function body(name, shape, position, rot, density)
    local p = PH.part({
        Name = name, CFrame = CFrame.new(position) * rot, CanCollide = false, CanTouch = false,
        CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0),
    }, group)
    p.Shape = shape[2]
    p.Size = shape[3]
    p:SetNetworkOwner(nil)
    PH.trace(p, name)
    return p
end
local function vector(v) return string.format("%.9g %.9g %.9g", v.X, v.Y, v.Z) end
for i, shape in shapes do
    for axis, direction in {Vector3.xAxis, Vector3.yAxis, Vector3.zAxis} do
        local name = shape[1] .. "I" .. axis
        local p = body(name, shape, Vector3.new(i * 5, 20, axis * 5), CFrame.identity, 1)
        PH.at(3, function()
            p:ApplyAngularImpulse(direction * p.AssemblyMass)
            PH.note(name .. ".kick", vector(p.AssemblyAngularVelocity))
        end)
    end
end
local lane = 0
local function pair(shapeA, shapeB, rotated, reverse, density, centred)
    lane += 1
    local name = string.format("pair%02d", lane)
    local origin = Vector3.new((lane % 5) * 7, 0, math.floor(lane / 5) * 4)
    local function endpoint(suffix, shape, anchor, rotation, offset, rho)
        local p = body(name .. suffix, shape, anchor - rotation:VectorToWorldSpace(offset), rotation, rho)
        local at = Instance.new("Attachment", p)
        at.Position = offset
        PH.note(name .. suffix .. ".props", string.format("%s %.9g %s %s", shape[1], p.AssemblyMass, vector(p.Size), vector(offset)))
        return p, at
    end
    local a, u = endpoint("a", shapeA, origin, if rotated then rotA else CFrame.identity, if centred then Vector3.zero else left, density)
    local b, v = endpoint("b", shapeB, origin + Vector3.xAxis * 3, if rotated then rotB else CFrame.identity, if centred then Vector3.zero else right, 1)
    local rod = Instance.new("RodConstraint")
    rod.Attachment0 = if reverse then v else u
    rod.Attachment1 = if reverse then u else v
    rod.Length, rod.Parent = 5, a
    PH.at(8, function() b.AssemblyLinearVelocity += Vector3.xAxis * 8 end)
end
for i, shape in shapes do
    local partner = shapes[i % #shapes + 1]
    pair(shape, partner, false, false, 1, false)
    pair(shape, partner, true, false, 1, false)
    pair(shape, partner, true, true, 1, false)
    pair(shape, partner, true, false, 3, false)
    pair(shape, partner, true, false, 3, true)
end
PH.run(11)
group:Destroy()
workspace.Gravity = oldGravity
