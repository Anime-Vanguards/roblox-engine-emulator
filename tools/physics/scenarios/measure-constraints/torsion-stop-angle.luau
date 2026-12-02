-- physics: frames=23 context=server tags=measurement,torsion,limits studio-version=0.747
-- Gravity and forward translation measure the physical interval independently of rotation.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0
local function arm(name, angle, side, density, spin, restitution, maximum)
    lane += 1
    local origin = Vector3.new(0, 0, lane * 6)
    local fixed = PH.part({ Name = name .. "Anchor", Position = origin, Anchored = true, CanCollide = false }, group)
    local body = PH.part({
        Name = name, Size = Vector3.one * side, CFrame = CFrame.new(origin) * CFrame.Angles(math.rad(angle), 0, 0),
        CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0), CanCollide = false, CanTouch = false,
    }, group)
    body:SetNetworkOwner(nil)
    body.AssemblyLinearVelocity = Vector3.zAxis * 12
    local stop = Instance.new("TorsionSpringConstraint")
    stop.Stiffness, stop.Damping, stop.MaxTorque = 0, 0, maximum
    stop.LimitsEnabled, stop.MaxAngle, stop.Restitution = true, 25, restitution
    stop.Attachment0 = Instance.new("Attachment", fixed)
    stop.Attachment1 = Instance.new("Attachment", body)
    stop.Enabled, stop.Parent = false, body
    PH.at(9, function()
        if spin ~= 0 then body.AssemblyAngularVelocity = Vector3.xAxis * spin end
        stop.Enabled = true
    end)
    for frame = 9, 15 do
        PH.at(frame, function() PH.note(name .. ".angle", stop.CurrentAngle) end)
    end
    PH.trace(body, name)
end
for _, angle in {25, 25.5, 26, 26.125, 27, 28, 35, 55, 80, 120, 165, -28, -80} do
    arm(string.format("a%g", angle), angle, 2, 1, 0, 0, 10000)
end
for _, props in {{1, 1}, {2, 0.125}, {2, 3}, {4, 1}} do
    local side, density = table.unpack(props)
    arm(string.format("s%g.d%g", side, density), 35, side, density, 0, 0, 10000)
end
arm("opening", 28, 2, 1, 3, 0, 10000)
arm("bounce", 28, 2, 1, 3, 0.75, 10000)
arm("closing", 28, 2, 1, -3, 0, 10000)
arm("zeroCap", 35, 2, 1, 0, 0, 0)
PH.run(23)
group:Destroy()
workspace.Gravity = gravity
