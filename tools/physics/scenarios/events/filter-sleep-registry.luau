-- physics: frames=60 context=server tags=filters,sleep studio-version=0.749
-- events/filter-sleep-property with the ball let out of its wall by a PhysicsService registry write alone
-- (CollisionGroupSetCollidable on the ball's own group and the wall's, no property write on the ball): does a release
-- in the frame after the ball froze (GetNumAwakeParts still counting it) push out once a frame, and a later one take
-- the aligned release hold (4 a frame at residue 1, 2 at residue 2)?
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local service = game:GetService("PhysicsService")
local wall = "SleepRegistryWall"
service:RegisterCollisionGroup(wall)
local groups = {}
for index, frame in { 25, 28, 30, 31, 32, 33, 35, 38, 42, 48 } do
	local group = "SleepRegistry" .. frame
	service:RegisterCollisionGroup(group)
	service:CollisionGroupSetCollidable(group, wall, false)
	table.insert(groups, group)
	local origin = CFrame.new(0, 100, index * 24)
	local block = PH.part({ Name = "Wall" .. frame, Size = Vector3.new(2, 8, 8), CFrame = origin, Anchored = true })
	block.CollisionGroup = wall
	local ball = PH.part({ Name = "Body" .. frame, Size = Vector3.one * 2, CFrame = origin * CFrame.new(-1.5, 0, 0),
		Shape = Enum.PartType.Ball })
	ball.CollisionGroup = group
	ball:SetNetworkOwner(nil)
	PH.trace(ball, "At" .. frame)
	PH.at(frame, function() service:CollisionGroupSetCollidable(group, wall, true) end)
end
for f = 20, 50 do PH.at(f, function() PH.note("awake", tostring(workspace:GetNumAwakeParts())) end) end
PH.run()
for _, group in groups do service:UnregisterCollisionGroup(group) end
service:UnregisterCollisionGroup(wall)
