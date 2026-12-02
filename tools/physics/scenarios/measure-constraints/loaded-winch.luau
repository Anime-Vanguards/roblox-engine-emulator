-- physics: frames=48 context=server tags=measurement,rope,winch,contact studio-version=0.747
-- Compare cable take-up on an empty pan, a pan carrying loose cargo and the same cargo welded to its pan.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 196.2

local function block(name, x, y, size, anchored)
    local part = PH.part({ Name = name, Position = Vector3.new(x, y, 0), Size = size, Anchored = anchored }, group)
    if not anchored then part:SetNetworkOwner(nil) end
    return part
end

for i, label in { "bare", "loose", "welded" } do
    local x = 20 * i
    local hook = block("Hook", x, 17, Vector3.one, true)
    local pan = block("Pan", x, 3, Vector3.new(5, 0.6, 5), false)
    local a, b = Instance.new("Attachment", hook), Instance.new("Attachment", pan)
    b.Position = Vector3.yAxis * 2.5
    local rope = Instance.new("RopeConstraint")
    rope.Attachment0, rope.Attachment1, rope.Length = a, b, 11.5
    rope.WinchEnabled, rope.WinchForce, rope.WinchSpeed, rope.WinchTarget = true, 100000, 6, 11.5
    rope.Parent = hook
    if label ~= "bare" then
        local cargo = block("Cargo", x + 0.1, 4.22, Vector3.one * 1.8, false)
        if label == "welded" then
            local weld = Instance.new("WeldConstraint")
            weld.Part0, weld.Part1, weld.Parent = pan, cargo, pan
        end
        PH.trace(cargo, label .. ".cargo")
    end
    PH.trace(pan, label .. ".pan")
    PH.at(9, function() rope.WinchTarget = 4.5 end)
    local function read()
        PH.note(label .. ".cable", string.format("%.9g %.9g %.9g", rope.Length, rope.CurrentDistance, pan.AssemblyLinearVelocity.Y))
    end
    read()
    for frame = 2, 48 do PH.at(frame, read) end
end
PH.run(48)
group:Destroy()
workspace.Gravity = oldGravity
