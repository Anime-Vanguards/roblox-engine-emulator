-- physics: frames=24 context=server tags=measurement,rod,cone studio-version=0.747
-- Whether a rod's cone limit that never engages changes its motion. Each swing runs once without limits and once per pair
-- of cone angles too wide to engage (90, 170 and 180 degrees): Studio 0.749 keeps both cone rows on every solve
-- (measure-constraints/rod-cones), and the swings with limits match the one without only if a slack cone row adds nothing.
-- The 10 and 20 degree cones are crossed during a step (about frames 6 and 12): does Studio catch the crossing inside the
-- step that makes it, which only a row present and live while slack can do?
local group = Instance.new("Folder", workspace)
workspace.Gravity = 96

for i, cones in { false, {90, 90}, {170, 170}, {180, 180}, {170, 90}, {10, 180}, {20, 180} } do
    local label = cones and string.format("cone%d.%d", cones[1], cones[2]) or "free"
    local origin = Vector3.new(0, 60, i * 15)
    local anchor = PH.part({ Name = "Anchor", Position = origin, CanCollide = false, Anchored = true }, group)
    local body = PH.part({
        Name = label, Size = Vector3.one * 2, CanCollide = false,
        CFrame = CFrame.new(origin + Vector3.xAxis * 4) * CFrame.Angles(0, 0, math.rad(16)),
        CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
    }, group)
    body:SetNetworkOwner(nil)
    body.AssemblyLinearVelocity = Vector3.new(0, 6, 3)
    body.AssemblyAngularVelocity = Vector3.new(0.5, 0, 1)
    local a, b = Instance.new("Attachment", anchor), Instance.new("Attachment", body)
    b.CFrame = CFrame.Angles(0, math.pi, 0)
    local rod = Instance.new("RodConstraint")
    rod.Attachment0, rod.Attachment1, rod.Length = a, b, 4
    if cones then rod.LimitsEnabled, rod.LimitAngle0, rod.LimitAngle1 = true, cones[1], cones[2] end
    rod.Parent = anchor
    PH.trace(body, label)
end
PH.run(24)
group:Destroy()
