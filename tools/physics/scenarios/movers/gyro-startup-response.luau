-- physics: frames=10 context=server tags=movers,legacy,gains,stepping studio-version=0.747
-- Create one-axis gyros on moving cubes; transverse travel identifies the physical starts.
local saved = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local x, y, z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local lane = 0

local function cube(label, speed)
    lane += 1
    local body = PH.part({Name = label, Position = z * (lane * 8), Size = Vector3.one}, group)
    body:SetNetworkOwner(nil)
    body.AssemblyLinearVelocity = y * speed
    PH.trace(body, label)
    return body
end

-- Columns are target degrees, initial spin in rad/s, P, D and the optional acceleration cap.
local cases = {
    {"default", 1, 0, 3000, 500}, {"negative", -1, 0, 3000, 500},
    {"small", 0.125, 0, 3000, 500}, {"large", 4, 0, 3000, 500},
    {"spring", 1, 0, 3000, 0}, {"d16", 1, 0, 3000, 16},
    {"d240", 1, 0, 3000, 240}, {"d384", 1, 0, 3000, 384},
    {"d700", 1, 0, 3000, 700}, {"lowP", 1, 0, 64, 500},
    {"brake", 0, 0.125, 0, 500}, {"brakeNegative", 0, -0.125, 0, 500},
    {"ahead", 1, 0.125, 3000, 500}, {"opposed", 1, -0.125, 3000, 500},
    {"cap", 1, 0, 3000, 500, 16},
}
for _, band in {{"slow", 8}, {"medium", 80}, {"fast", 170}} do
    for _, row in cases do
        local body = cube(band[1] .. "." .. row[1], band[2])
        local witness = Instance.new("BodyForce")
        witness.Force, witness.Parent = z * (24 * body.AssemblyMass), body
        PH.at(5, function()
            body.AssemblyAngularVelocity = x * row[3]
            local gyro = Instance.new("BodyGyro")
            gyro.P, gyro.D = row[4], row[5]
            gyro.MaxTorque = x * (row[6] or 1e6)
            gyro.CFrame = body.CFrame * CFrame.Angles(math.rad(row[2]), 0, 0)
            gyro.Parent = body
        end)
    end
end
cube("clock", 12)
PH.run()
group:Destroy()
workspace.Gravity = saved
