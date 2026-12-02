-- physics: frames=64 context=server tags=measurement,hinge,attachments,assembly studio-version=0.747
-- Matched hinges use a stationary support or a welded follower with all three geometry flags off.
game:GetService("Players").CharacterAutoLoads = false
local scene = Instance.new("Folder", workspace)

local function part(name, position, anchored, hidden)
    return PH.part({ Name = name, Position = position, Size = Vector3.one, Anchored = anchored,
        CanCollide = false, CanTouch = false, CanQuery = not hidden }, scene)
end

local function measure(label, z, hidden, carried)
    local at = Vector3.new(0, 60, z)
    local base = part(label .. "Support", at, true, hidden)
    local spare = part(label .. "Spare", at + Vector3.new(1, 0.25, 0), true, hidden)
    local root = part(label .. "Root", carried and at - Vector3.xAxis or at, false, false)
    root.RootPriority = 127
    local endpoint = root
    if carried then
        endpoint = part(label .. "Follower", at, false, hidden)
        local weld = Instance.new("WeldConstraint")
        weld.Part0, weld.Part1, weld.Parent = root, endpoint, root
    end
    root:SetNetworkOwner(nil)
    local hinge = Instance.new("HingeConstraint")
    hinge.Attachment0 = Instance.new("Attachment", base)
    hinge.Attachment1 = Instance.new("Attachment", endpoint)
    hinge.Parent = root
    local nextAttachment = Instance.new("Attachment", spare)
    PH.trace(root, label .. "-root")
    if carried then PH.trace(endpoint, label .. "-follower") end
    local function read() PH.note(label .. "-active", hinge.Active and 1 or 0) end
    PH.at(2, read)
    PH.at(12, function() base.CFrame += Vector3.yAxis * 0.25 end)
    PH.at(24, function() hinge.Enabled = false end)
    PH.at(25, read)
    PH.at(28, function() hinge.Attachment0, hinge.Enabled = nextAttachment, true end)
    PH.at(30, read)
    PH.at(36, function() spare.AssemblyLinearVelocity = Vector3.xAxis end)
    PH.at(44, function() spare.AssemblyLinearVelocity = Vector3.zero end)
    PH.at(52, function() hinge.Attachment0 = nil end)
    PH.at(53, read)
end

measure("queryable", 0, false, false)
measure("hidden", 8, true, false)
measure("queryable-weld", 16, false, true)
measure("hidden-weld", 24, true, true)
PH.run(64)
