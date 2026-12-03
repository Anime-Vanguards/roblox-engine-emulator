-- physics: frames=112 context=server tags=no-collision,contacts,solver-probe
local group = Instance.new("Folder", workspace)
workspace.Gravity = 24
local lane = 0
for _, setup in {{4, 1.5}, {20, 1.5}, {72, 1.5}, {45, 4}, {55, 4}, {56, 4}, {57, 4}, {58, 4}, {71, 4}} do
    local at, height = setup[1], setup[2]
	for _, action in {"enable", "enableKick", "kick", "destroyFloor", "unchanged"} do
		lane += 1
		local base = Vector3.new(lane * 12, 125, 0)
		local floor = PH.part({Position=base, Size=Vector3.new(10,1,10), Anchored=true}, group)
		local block = PH.part({Position=base + Vector3.yAxis * height, Size=Vector3.one*2,
			CustomPhysicalProperties=PhysicalProperties.new(1,0.5,0)}, group)
		block:SetNetworkOwner(nil)
		local pair = Instance.new("NoCollisionConstraint")
		pair.Part0, pair.Part1, pair.Enabled = floor, block, false
		pair.Parent = block
		PH.at(at, function()
			if action == "enable" or action == "enableKick" then pair.Enabled = true end
			if action == "enableKick" or action == "kick" then block.AssemblyLinearVelocity = Vector3.xAxis end
			if action == "destroyFloor" then floor:Destroy() end
		end)
		PH.trace(block, action..at)
	end
end
PH.run(112)
group:Destroy()
