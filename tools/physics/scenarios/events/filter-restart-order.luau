-- physics: frames=99 context=server tags=filters,touch,groups,sleep studio-version=0.747
-- The mask names no physical pair. Watch the order in which still and spinning overlaps restart.
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local service = game:GetService("PhysicsService")
local run = game:GetService("RunService")
local neutral, unused = "OrderNeutral", "OrderUnused"
service:RegisterCollisionGroup(neutral)
service:RegisterCollisionGroup(unused)
service:CollisionGroupSetCollidable("Default", unused, false)

local lanes = {}
local function lane(label, wallGroup, bodyGroup)
	local centre = Vector3.new(0, 100, (#lanes + 1) * 16)
	local wall = PH.part({ Name = label .. "Wall", Position = centre, Size = Vector3.one * 8, Anchored = true })
	local body = PH.part({ Name = label, Position = centre + Vector3.xAxis * 0.125, Size = Vector3.one * 2 })
	wall.CollisionGroup, body.CollisionGroup = wallGroup, bodyGroup
	body:SetNetworkOwner(nil)
	local ignore = Instance.new("NoCollisionConstraint")
	ignore.Part0, ignore.Part1, ignore.Parent = wall, body, wall
	PH.watch(wall.Touched, label .. "-begin", function(other) return other == body end)
	PH.watch(wall.TouchEnded, label .. "-end", function(other) return other == body end)
	PH.trace(body, label)
	table.insert(lanes, body)
end
lane("First", "Default", "Default")
lane("Second", "Default", "Default")
lane("Third", "Default", "Default")
lane("Fourth", "Default", "Default")
lane("NeutralBody", "Default", neutral)
lane("NeutralWall", neutral, "Default")

PH.at(4, function()
	lanes[1].AssemblyAngularVelocity = Vector3.zAxis
	lanes[3].AssemblyAngularVelocity = Vector3.zAxis
end)
PH.at(49, function()
	lanes[1].AssemblyAngularVelocity = Vector3.zero
	lanes[2].AssemblyAngularVelocity = Vector3.zAxis
	lanes[3].AssemblyAngularVelocity = Vector3.zero
	lanes[4].AssemblyAngularVelocity = Vector3.zAxis
end)

local watch = {}
local function write(frame, enabled)
	watch[frame - 1], watch[frame], watch[frame + 1] = true, true, true
	PH.at(frame, function()
		PH.note("awake-before", workspace:GetNumAwakeParts())
		service:CollisionGroupSetCollidable("Default", unused, enabled)
		PH.note("awake-after", workspace:GetNumAwakeParts())
	end)
end
write(10, true)
write(39, false)
write(44, false)
write(90, true)
write(96, false)
local post = run.PostSimulation:Connect(function()
	if watch[PH.frame()] then PH.note("awake-post", workspace:GetNumAwakeParts()) end
end)
PH.run()
post:Disconnect()
service:UnregisterCollisionGroup(neutral)
service:UnregisterCollisionGroup(unused)
