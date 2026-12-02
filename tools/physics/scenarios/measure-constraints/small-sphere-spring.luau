-- physics: frames=14 context=server tags=measurement,spring,impulse studio-version=0.747
-- Match the off-centre Ice sphere from spring seed 173 with centred and free-impulse controls.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 0

for index, setup in {
    { "centre", 0.2, 0, 64 }, { "small", 0.2, -0.5, 64 },
    { "weak", 0.2, -0.5, 1 }, { "large", 1, -0.5, 64 }, { "impulse", 0.2, 0, 0 },
} do
    local name, diameter, offset, maximum = table.unpack(setup)
    local origin = Vector3.new(0, 80, 32 * index)
    local ball = PH.part({
        Name = name, Shape = Enum.PartType.Ball, Size = Vector3.one * diameter,
        CFrame = CFrame.new(origin) * CFrame.Angles(math.rad(5), math.rad(30), 0),
        CanCollide = false, CanTouch = false, Material = Enum.Material.Ice,
    }, group)
    ball:SetNetworkOwner(nil)
    if name == "impulse" then
        PH.at(3, function()
            ball:ApplyImpulseAtPosition(Vector3.xAxis * ball.AssemblyMass * 12, ball.Position + Vector3.zAxis * 0.1)
        end)
    else
        local anchor = PH.part({
            Name = name .. "Anchor", Position = origin + Vector3.xAxis * 4,
            Size = Vector3.one, Anchored = true, CanCollide = false, CanTouch = false,
        }, group)
        local a = Instance.new("Attachment", ball)
        a.Position = Vector3.new(offset, 0, offset)
        local spring = Instance.new("SpringConstraint")
        spring.Attachment0 = a
        spring.Attachment1 = Instance.new("Attachment", anchor)
        spring.FreeLength, spring.Stiffness, spring.Damping, spring.MaxForce = 0.25, 2000, 96, maximum
        spring.MinLength, spring.MaxLength, spring.LimitsEnabled = 0.25, 97, true
        spring.Parent = ball
        ball.AssemblyLinearVelocity = Vector3.new(4, 0, 0.5)
        PH.at(4, function() spring.Enabled = false end)
    end
    PH.trace(ball, name)
end
PH.run(14)
group:Destroy()
workspace.Gravity = gravity
