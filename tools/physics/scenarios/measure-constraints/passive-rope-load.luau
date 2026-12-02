-- physics: frames=54 context=server tags=measurement,rope,cadence studio-version=0.747
-- The equal-mass pair falls and moves forward together. Cable tension acts along X.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0
local function arm(name, gap, speed, force, release, initiallyEnabled)
    lane += 1
    local function endPart(suffix, x, direction)
        local p = PH.part({
            Name = name .. suffix, Size = Vector3.one, Position = Vector3.new(x, 0, lane * 8),
            CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
        }, group)
        p:SetNetworkOwner(nil)
        p.AssemblyLinearVelocity = Vector3.zAxis * 12
        local point = Instance.new("Attachment", p)
        if force ~= 0 then
            local drive = Instance.new("VectorForce")
            drive.RelativeTo, drive.ApplyAtCenterOfMass = Enum.ActuatorRelativeTo.World, true
            drive.Force, drive.Attachment0, drive.Parent = Vector3.zero, point, p
            PH.at(9, function() drive.Force = Vector3.xAxis * (direction * force) end)
        end
        if speed ~= 0 then
            PH.at(9, function() p.AssemblyLinearVelocity += Vector3.xAxis * (direction * speed) end)
        end
        PH.trace(p, name .. suffix)
        return point
    end
    local a, b = endPart(".a", 0, -1), endPart(".b", gap, 1)
    local rope = Instance.new("RopeConstraint")
    rope.Enabled, rope.Length, rope.Attachment0, rope.Attachment1, rope.Parent = initiallyEnabled, 4, a, b, group
    PH.at(9, function() rope.Enabled = true end)
    if release then
        PH.at(release, function() rope.Enabled = false end)
        PH.at(36, function() rope.Enabled = true end)
    end
end
for _, gap in {3, 4, 4.01, 4.06, 4.1875, 4.19, 4.25, 5} do
    arm(string.format("gap%g", gap), gap, 0, 0, nil, false)
end
for _, release in {10, 14, 21, 29} do
    arm("release" .. release, 5, 0, 0, release, false)
end
arm("opening", 4, 2, 0, 17, false)
arm("lateCrossing", 3.75, 2, 0, 21, false)
arm("inward", 4, -2, 0, nil, false)
arm("force", 4, 0, 24, 17, false)
arm("freeForce", 0.5, 0, 24, 17, false)
arm("alreadyEnabled", 5, 0, 0, 17, true)
PH.run(54)
group:Destroy()
workspace.Gravity = gravity
