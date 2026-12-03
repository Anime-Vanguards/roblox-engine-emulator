-- physics: frames=28 context=server tags=movers,align-orientation
-- The unit cubes share inertia and incoming spin. Their rotation goals differ
-- in direction so the first torque and later transverse cap axes can be recovered.
local savedGravity = workspace.Gravity
workspace.Gravity = 24
local group = Instance.new("Folder", workspace)
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local spin = Vector3.new(2.5, 1.25, -1.75)
local function cube(label, index)
    local p = PH.part({
        Name = label, Position = Vector3.new(0, 100 + 3*index, 0), Size = Vector3.one,
        CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
    }, group)
    p:SetNetworkOwner(nil)
    p.AssemblyLinearVelocity = 12*X
    PH.trace(p, label)
    return p
end
cube("clock", 0)
local goals = { X, Y, Z, Vector3.new(1, 2, 4), Vector3.new(-4, 2, 1), Vector3.new(3, -1, 2) }
for i, goal in goals do
    for j, frame in { CFrame.identity, CFrame.Angles(0.35, -0.5, 0.25) } do
        local label = "axis" .. i .. ".frame" .. j
        local p = cube(label, 2*i+j)
        local att = Instance.new("Attachment", p)
        att.CFrame = frame
        local drive = Instance.new("AlignOrientation")
        drive.Mode = Enum.OrientationAlignmentMode.OneAttachment
        drive.AlignType = Enum.AlignType.AllAxes
        drive.Attachment0 = att
        drive.MaxTorque, drive.MaxAngularVelocity, drive.Responsiveness = 3, 100, 20
        drive.CFrame = CFrame.fromAxisAngle(goal.Unit, 0.4) * frame
        drive.Enabled, drive.Parent = false, p
        PH.at(9, function()
            p.AssemblyAngularVelocity = spin
            drive.Enabled = true
        end)
        PH.at(20, function()
            drive.CFrame = CFrame.fromAxisAngle((goal + Vector3.new(2, 3, -1)).Unit, -0.55) * frame
        end)
    end
end
PH.run()
group:Destroy()
workspace.Gravity = savedGravity
