-- physics: frames=32 context=server tags=measurement,rod,cone studio-version=0.747
-- Vary rod length and moving-body size while gravity loads a cone, then recover a tilt from rest.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 0
PH.at(5, function() workspace.Gravity = 24 end)
PH.at(17, function() workspace.Gravity = 0 end)

for i, setup in { {2, 2}, {4, 2}, {8, 2}, {4, 1}, {4, 4} } do
    local length, size = setup[1], setup[2]
    local label = string.format("rod%d.cube%d", length, size)
    local origin = Vector3.new(0, 60, i * 15)
    local home = CFrame.new(origin + Vector3.xAxis * length)
    local anchor = PH.part({ Name = "Anchor", Position = origin, CanCollide = false, Anchored = true }, group)
    local body = PH.part({
        Name = label, Size = Vector3.one * size, CanCollide = false,
        CFrame = home * CFrame.Angles(0, 0, math.rad(16)), CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
    }, group)
    body:SetNetworkOwner(nil)
    local a, b = Instance.new("Attachment", anchor), Instance.new("Attachment", body)
    b.CFrame = CFrame.Angles(0, math.pi, 0)
    local rod = Instance.new("RodConstraint")
    rod.Attachment0, rod.Attachment1, rod.Length = a, b, length
    rod.LimitsEnabled, rod.LimitAngle0, rod.LimitAngle1 = true, 85, 15
    rod.Parent = anchor
    PH.trace(body, label)
    PH.at(17, function()
        body.CFrame = home * CFrame.Angles(0, 0, math.rad(45))
        body.AssemblyLinearVelocity, body.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
    end)
    local function read()
        local axis = (body.Position - origin).Unit
        local tangent = Vector3.zAxis:Cross(axis)
        PH.note(label .. ".cone", string.format("%.9g %.9g %.9g", body.AssemblyLinearVelocity:Dot(tangent),
            body.AssemblyAngularVelocity.Z, math.deg(math.acos(math.clamp(b.WorldAxis:Dot(-axis), -1, 1)))))
    end
    for frame = 2, 32 do PH.at(frame, read) end
end
PH.run(32)
group:Destroy()
workspace.Gravity = gravity
