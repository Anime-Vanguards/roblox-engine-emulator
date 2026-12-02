-- physics: frames=10 context=server tags=movers,velocity,legacy,startup studio-version=0.747
-- Free vertical travel identifies each body's physical clock independently of the driven X velocity.
local priorGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local x, y = Vector3.xAxis, Vector3.yAxis
local lane = 0

local function cube(label, speed, drift, angular)
    lane += 1
    local body = PH.part({ Name = label, Size = Vector3.one, Position = Vector3.new(0, 0, lane * 10) }, group)
    body:SetNetworkOwner(nil)
    body.AssemblyLinearVelocity = y * drift + (if angular then Vector3.zero else x * speed)
    if angular then body.AssemblyAngularVelocity = x * speed end
    PH.trace(body, label)
    return body
end

local function drive(class, body, target, cap)
    local actuator = Instance.new(class)
    if class == "LinearVelocity" then
        actuator.Attachment0 = Instance.new("Attachment", body)
        actuator.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
        actuator.LineDirection = x
        actuator.LineVelocity = target
        actuator.MaxForce = cap
    elseif class == "BodyVelocity" then
        actuator.Velocity = x * target
        actuator.MaxForce = Vector3.new(cap, 0, 0)
    else
        actuator.AngularVelocity = x * target
        actuator.MaxTorque = Vector3.new(cap, 0, 0)
    end
    actuator.Parent = body
    return actuator
end

local function arm(label, class, incoming, target, drift, cap, activation)
    local angular = class == "BodyAngularVelocity"
    local body = cube(label, incoming, drift, angular)
    local actuator
    if activation == "late" then
        PH.at(3, function() actuator = drive(class, body, target, cap) end)
    elseif activation == "change" then
        actuator = drive(class, body, incoming, cap)
        PH.at(3, function()
            if class == "LinearVelocity" then actuator.LineVelocity = target
            elseif angular then actuator.AngularVelocity = x * target
            else actuator.Velocity = x * target end
        end)
    else
        actuator = drive(class, body, target, cap)
    end
end

for _, row in {
    { "linear", "LinearVelocity" }, { "body", "BodyVelocity" }, { "angular", "BodyAngularVelocity" },
} do
    local name, class = row[1], row[2]
    arm(name .. ".unit", class, 0, 1, 8, 1e6)
    arm(name .. ".incoming", class, -2, 1, 8, 1e6)
    arm(name .. ".reversed", class, 3, -2, 8, 1e6)
    arm(name .. ".fast", class, 0, 1, 170, 1e6)
    arm(name .. ".late", class, 0, 1, 170, 1e6, "late")
    arm(name .. ".changed", class, 0, 1, 170, 1e6, "change")
end
for _, force in { 84, 140, 152, 166, 180 } do
    arm("cap" .. force, "LinearVelocity", 0, 1, 8, force)
end
cube("clock", 0, 12, false)
PH.run()
group:Destroy()
workspace.Gravity = priorGravity
