-- physics: frames=4 context=server tags=rod,constraints,solver-probe
local group = Instance.new("Folder", workspace)
local previousGravity = workspace.Gravity
workspace.Gravity = 0
local lane = 0
local function endpoints(fixed, reversed, gap, enabled)
    lane += 1
    local name = string.format("%s.%s.%.4f.%s", tostring(fixed), tostring(reversed), gap, tostring(enabled))
    local function part(x, anchored, label)
        local p = PH.part({
            Name = label, Position = Vector3.new(x, 80, 4 * lane), Size = Vector3.one,
            Anchored = anchored, CanCollide = false, CanTouch = false,
        }, group)
        if not anchored then p:SetNetworkOwner(nil) end
        PH.watch(p.AncestryChanged, name .. "." .. label .. ".parent", function(_, parent)
            return string.format("%s %.9g %.9g", if parent then parent.Name else "nil",
                p.Position.X, p.AssemblyLinearVelocity.X)
        end)
        PH.trace(p, name .. "." .. label)
        return p
    end
    local a = Instance.new("Attachment", part(0, fixed, "Left"))
    local b = Instance.new("Attachment", part(1 + gap, false, "Right"))
    a.Position, b.Position = Vector3.xAxis / 2, -Vector3.xAxis / 2
    local rod = Instance.new("RodConstraint")
    rod.Attachment0, rod.Attachment1 = if reversed then b else a, if reversed then a else b
    rod.Length, rod.Enabled, rod.Parent = 5, enabled, group
end
for _, fixed in {false, true} do
    for _, reversed in {false, true} do
        endpoints(fixed, reversed, 0, true)
        endpoints(fixed, reversed, 0.0001, true)
        endpoints(fixed, reversed, 0, false)
    end
end
PH.run(4)
group:Destroy()
workspace.Gravity = previousGravity
