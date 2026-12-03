-- physics: frames=32 context=server tags=rope,constraints,solver-probe
-- With gravity off, the only change in radial speed comes from the rope.
local group = Instance.new("Folder", workspace)
workspace.Gravity = 0
local lane = 0
for _, reversed in {false, true} do
	for _, gap in {4.75, 4.99, 5, 5.05, 5.2} do
		for _, launch in {-5, 0, 5} do
			for _, restitution in {0, 0.5} do
				lane += 1
				local x = lane * 3
				local anchor = PH.part({Position=Vector3.new(x, 100, 0), Size=Vector3.one, Anchored=true, CanCollide=false}, group)
				local load = PH.part({Position=Vector3.new(x, 100, gap), Size=Vector3.one, CanCollide=false,
					CustomPhysicalProperties=PhysicalProperties.new(1, 0, 0)}, group)
				load:SetNetworkOwner(nil)
				local u, v = Instance.new("Attachment", anchor), Instance.new("Attachment", load)
				local rope = Instance.new("RopeConstraint")
				rope.Attachment0, rope.Attachment1 = if reversed then v else u, if reversed then u else v
				rope.Length, rope.Restitution = 5, restitution
				rope.Parent = group
				PH.at(8, function() load.AssemblyLinearVelocity = Vector3.zAxis * launch end)
				PH.trace(load, string.format("%s.%.2f.%d.%.1f", if reversed then "load0" else "load1", gap, launch, restitution))
			end
		end
	end
end
PH.run(32)
group:Destroy()
