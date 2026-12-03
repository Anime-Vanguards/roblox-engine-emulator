-- physics: frames=52 context=server tags=rope,constraints,cadence,solver-probe
-- The independent cubes beside each cable measure each end's free solve clock.
workspace.Gravity = 24
local group = Instance.new("Folder", workspace)
local index = 0
for _, speed in {48, 120, 240} do
    for _, reversed in {false, true} do
        for _, mode in {"free", "rope", "attach"} do
            index += 1
            local base = Vector3.new(index * 16, 200, 0)
            local function endpoint(side, offset, vx)
                local p = PH.part({Size=Vector3.one * side, Position=base + Vector3.xAxis * offset,
                    CanCollide=false, CustomPhysicalProperties=PhysicalProperties.new(1 / side^3, 0, 0)}, group)
                p:SetNetworkOwner(nil)
                p.AssemblyLinearVelocity = Vector3.new(vx, 0, speed)
                return p
            end
            local large, small = endpoint(4, 0, 0), endpoint(1, 5, 5)
            local label = string.format("%d.%s.%s.", speed, if reversed then "small0" else "large0", mode)
            PH.trace(large, label .. "large")
            PH.trace(small, label .. "small")
            if mode ~= "free" then
                local a, b = Instance.new("Attachment", large), Instance.new("Attachment", small)
                local rope = Instance.new("RopeConstraint")
                rope.Attachment0, rope.Attachment1 = if reversed then b else a, if reversed then a else b
                rope.Length = 1000
                if mode == "rope" then rope.Parent = group end
                PH.at(30, function()
                    rope.Length = (small.Position - large.Position).Magnitude + 0.065
                    if mode == "attach" then rope.Parent = group end
                    PH.note(label .. "length", string.format("%.9g", rope.Length))
                end)
            end
        end
    end
end
PH.run(52)
group:Destroy()
