-- physics: frames=60 context=server tags=measurement,torsion,limits,cadence studio-version=0.747
-- Open an engaged angular stop at different ages. Common fall and drift measure the body's step rate.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0

local function arm(angle, edit, frame)
    lane += 1
    local name = string.format("%s%d_at%d", edit, angle, frame)
    local origin = Vector3.new(0, 0, lane * 4)
    local anchor = PH.part({Position = origin, Anchored = true, CanCollide = false}, group)
    local body = PH.part({
        Name = name, Size = Vector3.one * 2, CFrame = CFrame.new(origin) * CFrame.Angles(math.rad(angle), 0, 0),
        CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
    }, group)
    body:SetNetworkOwner(nil)
    body.AssemblyLinearVelocity = 12 * Vector3.zAxis
    local stop = Instance.new("TorsionSpringConstraint")
    stop.Stiffness, stop.Damping, stop.MaxTorque = 0, 0, 10000
    stop.MaxAngle, stop.LimitsEnabled, stop.Enabled = 25, true, false
    stop.Attachment0 = Instance.new("Attachment", anchor)
    stop.Attachment1 = Instance.new("Attachment", body)
    stop.Parent = group

    PH.at(9, function() stop.Enabled = true end)
    if edit ~= "stay" then
        PH.at(frame, function()
            if edit == "widen" then
                stop.MaxAngle = 180
            elseif edit == "limitsOff" then
                stop.LimitsEnabled = false
            elseif edit == "disable" then
                stop.Enabled = false
            elseif edit == "inward" then
                body.AssemblyAngularVelocity = -math.sign(angle) * Vector3.xAxis
            end
        end)
    end
    PH.trace(body, name)
end

for _, angle in {10, 55, 165, -165} do
    arm(angle, "stay", 0)
    for _, frame in {10, 16, 29} do
        for _, edit in {"widen", "limitsOff", "disable", "inward"} do
            arm(angle, edit, frame)
        end
    end
end

PH.run(60)
group:Destroy()
workspace.Gravity = oldGravity
