-- physics: frames=56 context=server tags=measurement,hinge,ball-socket,universal,contact studio-version=0.747
-- Compare touching joint ends with collision on and off, then release the overlapping cubes.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 0
local scene = Instance.new("Folder", workspace)

local function lane(className, collision, z)
    local name = className .. (if collision then "-solid" else "-pass")
    local spacing = if className == "Loose" then 0.6 else 1
    local function cube(label, x)
        local part = PH.part({ Name = name .. label, Size = Vector3.one,
            CFrame = CFrame.new(x, 30, z), CanCollide = collision }, scene)
        part:SetNetworkOwner(nil)
        PH.trace(part, name .. label)
        return part
    end
    local left, right = cube("-left", 0), cube("-right", spacing)
    local joint, second
    if className ~= "Loose" then
        joint = Instance.new(className)
        joint.Attachment0 = Instance.new("Attachment", left)
        second = Instance.new("Attachment", right)
        joint.Attachment1, joint.Parent = second, left
        PH.at(10, function() joint.Enabled = false end)
        PH.at(24, function() joint.Enabled = true end)
        PH.at(36, function() joint.Attachment1 = nil end)
        PH.at(44, function() joint.Attachment1 = second end)
    end
    PH.at(20, function()
        left.CFrame, right.CFrame = CFrame.new(0, 30, z), CFrame.new(spacing, 30, z)
        for _, body in {left, right} do
            body.AssemblyLinearVelocity, body.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
        end
    end)
end

for i, className in {"HingeConstraint", "BallSocketConstraint", "UniversalConstraint", "Loose"} do
    lane(className, true, i * 16)
    lane(className, false, i * 16 + 6)
end
PH.run(56)
