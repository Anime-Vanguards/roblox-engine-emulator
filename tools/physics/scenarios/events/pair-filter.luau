-- physics: frames=20 context=server tags=filters,touch studio-version=0.747
workspace.Gravity = 0
local physics = game:GetService("PhysicsService")
local group = "ProbeEventsGroup"
physics:RegisterCollisionGroup(group)
physics:CollisionGroupSetCollidable(group, "Default", false)
local canReadGroups, useGroups = pcall(function() return workspace.TouchesUseCollisionGroups end)
PH.note("touch-groups", if canReadGroups then tostring(useGroups) else "unavailable")
local rows = {}
for i, name in { "Control", "Groups", "Suppressed", "Disabled", "Stored" } do
	local x = i * 18
	local fixed = PH.part({ Name = name .. "Wall", Position = Vector3.new(x, 100, 0), Size = Vector3.new(2, 8, 8), Anchored = true })
	local ball = PH.part({ Name = name .. "Ball", Position = Vector3.new(x - 3.75, 100, 0), Size = Vector3.one * 2, Shape = Enum.PartType.Ball })
	ball:SetNetworkOwner(nil)
	if name == "Groups" then ball.CollisionGroup = group end
	local constraint
	if name == "Suppressed" or name == "Disabled" or name == "Stored" then
		constraint = Instance.new("NoCollisionConstraint")
		constraint.Part0, constraint.Part1 = fixed, ball
		constraint.Enabled = name ~= "Disabled"
		constraint.Parent = if name == "Stored" then game:GetService("ReplicatedStorage") else workspace
	end
	PH.watch(ball.Touched, name .. "-begin")
	PH.watch(ball.TouchEnded, name .. "-end")
	PH.trace(ball)
	table.insert(rows, { name = name, ball = ball, fixed = fixed, c = constraint })
end
for _, n in { 1, 5, 8, 12, 16, 20 } do
	PH.at(n, function()
		for _, row in rows do
			PH.note(row.name, string.format("%s %d %d %d", tostring(row.ball:CanCollideWith(row.fixed)), #row.ball:GetNoCollisionConstraints(), #row.fixed:GetTouchingParts(), #row.ball:GetTouchingParts()))
		end
	end)
end
PH.at(2, function()
	for _, row in rows do row.ball.AssemblyLinearVelocity = Vector3.new(30, 0, 0) end
end)
PH.at(11, function()
	rows[3].c.Enabled = false
	rows[4].c.Enabled = true
	physics:CollisionGroupSetCollidable(group, "Default", true)
end)
PH.run()
physics:UnregisterCollisionGroup(group)
