-- physics: frames=144 context=server tags=spring,chain,perf studio-version=0.747
-- Eight suspended masses transmit a sideways displacement through damped springs.
workspace.Gravity = 12
local last = Instance.new("Attachment", PH.part({ Name = "Anchor", Anchored = true, Position = Vector3.new(0, 64, 0), CanCollide = false }))
for i = 1, 8 do
	local part = PH.part({
		Name = "Link" .. i, Size = Vector3.one, Position = Vector3.new(if i == 8 then 1.5 else 0, 64 - 2 * i, 0),
		CanCollide = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
	})
	part:SetNetworkOwner(nil)
	local attachment = Instance.new("Attachment", part)
	local spring = Instance.new("SpringConstraint")
	spring.Attachment0, spring.Attachment1 = last, attachment
	spring.FreeLength, spring.Stiffness, spring.Damping, spring.MaxForce = 2, 160, 8, 200
	spring.Parent = part
	last = attachment
	if i == 1 or i == 4 or i == 8 then PH.trace(part) end
	if i == 8 then
		PH.at(73, function() spring.FreeLength = 1 end)
		PH.at(140, function() PH.note("tip-length", spring.CurrentLength) end)
	end
end
PH.run()
