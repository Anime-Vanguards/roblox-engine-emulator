-- physics: frames=58 context=server tags=measurement,rope,participation studio-version=0.747
-- Four identical ropes vary which endpoint is excluded from collisions, touch and queries.
local group = Instance.new("Folder", workspace)
local gravity = workspace.Gravity
workspace.Gravity = 24
for lane, spec in {
    { "visible", true, true }, { "fixedHidden", false, true },
    { "freeHidden", true, false }, { "bothHidden", false, false },
} do
    local name, fixedVisible, freeVisible = table.unpack(spec)
    local function part(suffix, x, anchored, visible)
        local p = PH.part({
            Name = name .. suffix, Size = Vector3.one, Position = Vector3.new(x, 24, lane * 12),
            Anchored = anchored,
            CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
        }, group)
        p.CanCollide, p.CanTouch, p.CanQuery = visible, visible, visible
        PH.note(name .. suffix .. ".flags", tostring(p.CanCollide) .. " " .. tostring(p.CanTouch) .. " " .. tostring(p.CanQuery))
        if not anchored then p:SetNetworkOwner(nil) end
        return p, Instance.new("Attachment", p)
    end
    local fixed, a = part("Fixed", 0, true, fixedVisible)
    local other, alternate = part("Other", -2, true, fixedVisible)
    local load, b = part("Load", 5, false, freeVisible)
    load.AssemblyLinearVelocity = Vector3.new(0, -1, 0)
    local rope = Instance.new("RopeConstraint")
    rope.Enabled, rope.Length, rope.Attachment0, rope.Attachment1, rope.Parent = false, 4, a, b, fixed
    PH.trace(load, name)
    PH.at(12, function() rope.Enabled = true end)
    PH.at(24, function() fixed.CFrame += Vector3.xAxis end)
    PH.at(32, function() rope.Attachment0 = alternate end)
    PH.at(40, function() rope.Enabled = false end)
    PH.at(48, function() rope.Enabled = true end)
    PH.at(54, function() other.CFrame += Vector3.yAxis end)
    for frame = 2, 55 do
        PH.at(frame, function()
            PH.note(name .. ".rope", tostring(rope.Active) .. " " .. string.format("%.9g", rope.CurrentDistance))
        end)
    end
    PH.at(56, function() rope:Destroy() end)
end
PH.run(58)
group:Destroy()
workspace.Gravity = gravity
