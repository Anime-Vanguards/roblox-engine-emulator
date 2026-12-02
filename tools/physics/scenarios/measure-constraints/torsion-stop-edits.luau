-- physics: frames=42 context=server tags=measurement,torsion,limits,cadence studio-version=0.747
-- The same resting angle encounters a stop through three different property edits.
local group = Instance.new("Folder", workspace)
local previousGravity = workspace.Gravity
workspace.Gravity = 24
local lane = 0
local function arm(edit, angle)
    lane += 1
    local name = edit .. string.format("%g", angle)
    local origin = Vector3.new(0, 0, lane * 6)
    local anchor = PH.part({Position = origin, Anchored = true, CanCollide = false}, group)
    local body = PH.part({
        Name = name, Size = Vector3.one * 2, CFrame = CFrame.new(origin) * CFrame.Angles(math.rad(angle), 0, 0),
        CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0), CanCollide = false, CanTouch = false,
    }, group)
    body:SetNetworkOwner(nil)
    body.AssemblyLinearVelocity = Vector3.zAxis * 12
    local stop = Instance.new("TorsionSpringConstraint")
    stop.Stiffness, stop.Damping, stop.MaxTorque = 0, 0, 10000
    stop.MaxAngle, stop.LimitsEnabled, stop.Enabled = if edit == "angle" then 180 else 25, edit ~= "limits", edit ~= "enabled"
    stop.Attachment0, stop.Attachment1 = Instance.new("Attachment", anchor), Instance.new("Attachment", body)
    stop.Parent = group
    PH.at(9, function()
        if edit == "angle" then stop.MaxAngle = 25
        elseif edit == "limits" then stop.LimitsEnabled = true
        elseif edit == "enabled" then stop.Enabled = true end
    end)
    PH.trace(body, name)
end
for _, edit in {"enabled", "limits", "angle"} do
    for _, angle in {25, 28, 55, 80, 120, 165, -120} do arm(edit, angle) end
end
arm("unchanged", 25)
PH.run(42)
group:Destroy()
workspace.Gravity = previousGravity
