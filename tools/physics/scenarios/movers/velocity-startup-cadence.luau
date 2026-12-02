-- physics: frames=9 context=server tags=movers,velocity,legacy,stepping studio-version=0.747
-- Attach or change the same drive on already-moving parts in three measured speed bands.
local gravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local lane = 0
local x, y = Vector3.xAxis, Vector3.yAxis

local function cube(name, drift)
    lane += 1
    local body = PH.part({Name = name, Position = Vector3.new(0, 0, lane * 10), Size = Vector3.one}, group)
    body:SetNetworkOwner(nil)
    body.AssemblyLinearVelocity = y * drift
    PH.trace(body, name)
    return body
end

local function velocity(body, target, cap)
    local drive = Instance.new("LinearVelocity")
    drive.Attachment0 = Instance.new("Attachment", body)
    drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
    drive.RelativeTo, drive.LineDirection = Enum.ActuatorRelativeTo.World, x
    drive.MaxForce, drive.LineVelocity = cap, target
    drive.Parent = body
    return drive
end

local function arm(band, drift, ticks, kind)
    local body = cube(band .. "." .. kind, drift)
    if kind ~= "newBare" then
        -- Z impulse and travel distinguish one coarse start from two half or four fine starts.
        local clockForce = Instance.new("BodyForce")
        clockForce.Force = Vector3.zAxis * (24 * body.AssemblyMass)
        clockForce.Parent = body
    end
    local drive
    if kind == "changed" or kind == "reenabled" then
        drive = velocity(body, 0, 1e6)
        if kind == "reenabled" then PH.at(3, function() drive.Enabled = false end) end
    end
    PH.at(5, function()
        if kind == "position" then
            local actuator = Instance.new("BodyPosition")
            actuator.MaxForce = Vector3.new(1e6, 0, 0)
            actuator.Position = body.Position + x
            actuator.Parent = body
        elseif kind == "gyro" then
            local actuator = Instance.new("BodyGyro")
            actuator.CFrame = CFrame.Angles(math.rad(1), 0, 0)
            actuator.Parent = body
        elseif drive then
            drive.LineVelocity = 1
            if kind == "reenabled" then drive.Enabled = true end
        else
            local cap = if kind == "halfBudget" then 84/ticks elseif kind == "edgeBudget" then 180/ticks else 1e6
            drive = velocity(body, 1, cap)
        end
    end)
end

for _, row in {{"slow", 8, 4}, {"medium", 80, 2}, {"fast", 170, 1}} do
    for _, kind in {"new", "newBare", "halfBudget", "edgeBudget", "changed", "reenabled", "position", "gyro"} do
        arm(row[1], row[2], row[3], kind)
    end
end
cube("clock", 12)
PH.run()
group:Destroy()
workspace.Gravity = gravity
