-- physics: frames=72 context=server tags=filters,sleep studio-version=0.749
-- events/filter-sleep-property's balls released while still awake (before their first sleep check near frame 30): on
-- which frame does each freeze, by release frame and residue? Each ball pushes out of its wall once a frame and the
-- push shrinks each frame; Studio froze a ball released on frame 25 31 frames later at residue 1 and 32 at residue 2,
-- one released on frame 28 32 or more at both. Does the check that freezes it run every frame or every other frame, and
-- from the release or from the ball's birth?
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local service = game:GetService("PhysicsService")
local apart = "SleepEntryApart"
service:RegisterCollisionGroup(apart)
service:CollisionGroupSetCollidable(apart, "Default", false)
for index, frame in { 11, 14, 17, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29 } do
	local origin = CFrame.new(0, 100, index * 24)
	PH.part({ Name = "Wall" .. frame, Size = Vector3.new(2, 8, 8), CFrame = origin, Anchored = true })
	local ball = PH.part({ Name = "Body" .. frame, Size = Vector3.one * 2, CFrame = origin * CFrame.new(-1.5, 0, 0),
		Shape = Enum.PartType.Ball })
	ball.CollisionGroup = apart
	ball:SetNetworkOwner(nil)
	PH.trace(ball, "At" .. frame)
	PH.at(frame, function() ball.CollisionGroup = "Default" end)
end
for f = 36, 70 do PH.at(f, function() PH.note("awake", tostring(workspace:GetNumAwakeParts())) end) end
PH.run()
service:UnregisterCollisionGroup(apart)
