-- physics: frames=15 context=server tags=measurement,torsion,limits studio-version=0.747
-- A force at the centre rotates with each body. Its displacement and impulse record intermediate angles.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0

local function arm(edit, angle, magnitude, legacy)
    lane += 1
    local name = string.format("%s%dv%d%s", edit, angle, magnitude, if legacy then "body" else "")
    local origin = Vector3.xAxis * (lane * 5)
    local body = PH.part({
        Name = name, Size = Vector3.one * 2, CFrame = CFrame.new(origin) * CFrame.Angles(math.rad(angle), 0, 0),
        CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
    }, group)
    body:SetNetworkOwner(nil)
    body.AssemblyLinearVelocity = Vector3.xAxis * 12
    local a = Instance.new("Attachment", body)
    if edit == "spin" then
        body.AssemblyAngularVelocity = Vector3.xAxis * 12
    else
        local anchor = PH.part({Position = origin, Anchored = true, CanCollide = false, CanTouch = false}, group)
        local stop = Instance.new("TorsionSpringConstraint")
        stop.Stiffness, stop.Damping, stop.MaxTorque = 0, 0, 10000
        stop.MaxAngle = if edit == "angle" then 180 else 25
        stop.LimitsEnabled, stop.Enabled = edit ~= "limits", edit ~= "enabled"
        stop.Attachment0, stop.Attachment1 = Instance.new("Attachment", anchor), a
        stop.Parent = group
        PH.at(9, function()
            if edit == "angle" then stop.MaxAngle = 25
            elseif edit == "limits" then stop.LimitsEnabled = true
            elseif edit == "enabled" then stop.Enabled = true end
        end)
    end
    local drive
    if legacy then
        drive = Instance.new("BodyThrust")
        drive.Location = Vector3.zero
    else
        drive = Instance.new("VectorForce")
        drive.Attachment0, drive.RelativeTo, drive.ApplyAtCenterOfMass = a, Enum.ActuatorRelativeTo.Attachment0, true
    end
    drive.Force = Vector3.zero
    drive.Parent = body
    PH.at(9, function() drive.Force = body.AssemblyMass * magnitude * Vector3.yAxis end)
    PH.at(13, function() drive.Force = Vector3.zero end)
    PH.trace(body, name)
end

for _, edit in {"enabled", "limits", "angle", "spin"} do
    local angles = if edit == "spin" then {0, 37} else {-165, 35, 55, 80, 120, 165}
    for _, angle in angles do
        for _, magnitude in {-240, 0, 240} do arm(edit, angle, magnitude, false) end
    end
end
for _, edit in {"enabled", "spin"} do
    for _, magnitude in {-240, 240} do arm(edit, 165, magnitude, true) end
end
PH.run(15)
group:Destroy()
workspace.Gravity = oldGravity
