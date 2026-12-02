-- physics: frames=144 context=server tags=rope,chain,slack,perf studio-version=0.747
-- A sideways impulse draws the slack out of a hanging chain, then the top rope pays out.
workspace.Gravity = 12
local last = Instance.new("Attachment", PH.part({ Name = "Anchor", Anchored = true, Position = Vector3.new(0, 64, 0), CanCollide = false }))
for i = 1, 10 do
	local part = PH.part({
		Name = "Link" .. i, Size = Vector3.one, Position = Vector3.new(0, 64 - 1.5 * i, 0),
		CanCollide = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
	})
	part:SetNetworkOwner(nil)
	local attachment = Instance.new("Attachment", part)
	local rope = Instance.new("RopeConstraint")
	rope.Length, rope.Restitution = 1.6, 0
	rope.Attachment0, rope.Attachment1, rope.Parent = last, attachment, part
	last = attachment
	if i == 1 or i == 5 or i == 10 then PH.trace(part) end
	if i == 1 then PH.at(73, function() rope.Length = 2.4 end) end
	if i == 10 then
		PH.at(4, function() part:ApplyImpulse(Vector3.xAxis * 6 * part.AssemblyMass) end)
		PH.at(140, function() PH.note("tip-distance", rope.CurrentDistance) end)
	end
end
PH.run()
