-- physics: frames=94 context=server tags=filters,groups,awake,sleep studio-version=0.747
-- Anchoring each singleton immediately withdraws its published awake contribution.
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local service = game:GetService("PhysicsService")
local neutral, unused = "WakeNeutral", "WakeUnused"
service:RegisterCollisionGroup(neutral)
service:RegisterCollisionGroup(unused)
service:CollisionGroupSetCollidable("Default", unused, false)
local parts = {}
local function lane(label, group, wallGroup, ignored, ghost, listen)
	local position = Vector3.new(0, 100, (#parts + 1) * 16)
	local body = PH.part({ Name = label, Position = position, Size = Vector3.one * 2, CanCollide = not ghost, CollisionGroup = group })
	body:SetNetworkOwner(nil)
	if wallGroup then
		local wall = PH.part({ Name = label .. "Wall", Position = position, Size = Vector3.one * 4, Anchored = true, CollisionGroup = wallGroup })
		if ignored then
			local joint = Instance.new("NoCollisionConstraint")
			joint.Part0, joint.Part1, joint.Parent = wall, body, wall
		end
		if listen then PH.watch(wall.Touched, label .. "-touch", function(hit) return hit == body end) end
	end
	table.insert(parts, body)
end
lane("DefaultFree", "Default", nil, false, false, false)
lane("NeutralFree", neutral, nil, false, false, false)
lane("NeutralIgnored", neutral, "Default", true, false, false)
lane("NeutralIgnoredWatched", neutral, "Default", true, false, true)
lane("NeutralSensor", neutral, "Default", false, true, false)
lane("NeutralSensorWatched", neutral, "Default", false, true, true)
lane("DefaultIgnored", "Default", neutral, true, false, false)
lane("NeutralUnrelated", neutral, neutral, true, false, true)
PH.trace(parts[1])
for _, frame in { 42, 90 } do
	PH.at(frame, function()
		PH.note("before-mask", workspace:GetNumAwakeParts())
		service:CollisionGroupSetCollidable("Default", unused, frame == 90)
		PH.note("after-mask", workspace:GetNumAwakeParts())
	end)
	PH.at(frame + 1, function()
		PH.note("after-step", workspace:GetNumAwakeParts())
		for _, part in parts do
			local before = workspace:GetNumAwakeParts()
			part.Anchored = true
			PH.note(part.Name .. "-awake", before - workspace:GetNumAwakeParts())
		end
	end)
end
PH.at(46, function()
	for _, part in parts do part.Anchored = false end
end)
PH.run()
service:UnregisterCollisionGroup(neutral)
service:UnregisterCollisionGroup(unused)
