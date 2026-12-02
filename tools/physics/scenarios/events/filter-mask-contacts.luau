-- physics: frames=42 context=server tags=filters,touch,groups studio-version=0.747
-- Hold the pairs in geometric overlap while writing used, unused and unchanged group masks.
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local service = game:GetService("PhysicsService")
local neutral, alpha, beta = "SwitchNeutral", "SwitchAlpha", "SwitchBeta"
for _, group in { neutral, alpha, beta } do service:RegisterCollisionGroup(group) end
service:CollisionGroupSetCollidable(alpha, beta, false)
service:CollisionGroupSetCollidable("Default", alpha, false)

local count = 0
local function marker(part)
	local pin = PH.part({ Name = "Marker", Position = part.Position + Vector3.yAxis * 5, Size = Vector3.one * 0.2,
		Massless = true, CanCollide = false, CanTouch = false, CanQuery = true })
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1, joint.Parent = part, pin, part
end

local function probe(wallGroup, bodyGroup, shape, wallWeld, bodyWeld, spin, label)
	count += 1
	local centre = Vector3.new(0, 100, count * 16)
	local wall = PH.part({ Name = label .. "Wall", Position = centre, Size = Vector3.one * 8, Anchored = true })
	local body = PH.part({ Name = label .. "Body", Position = centre + Vector3.xAxis * 0.125,
		Size = Vector3.one * 2, Shape = Enum.PartType[shape], RootPriority = 127 })
	wall.CollisionGroup, body.CollisionGroup = wallGroup, bodyGroup
	if wallWeld then marker(wall) end
	if bodyWeld then marker(body) end
	body:SetNetworkOwner(nil)
	local ignore = Instance.new("NoCollisionConstraint")
	ignore.Part0, ignore.Part1, ignore.Parent = wall, body, wall
	PH.trace(body, label)
	PH.watch(wall.Touched, label .. "-begin", function(other) return other == body end)
	PH.watch(wall.TouchEnded, label .. "-end", function(other) return other == body end)
	if spin then PH.at(4, function() body.AssemblyAngularVelocity = Vector3.zAxis end) end
	for _, ph in { 9, 11, 19, 21, 25, 27, 35, 37, 41 } do
		PH.at(ph, function() PH.note(label .. "-overlap", if table.find(wall:GetTouchingParts(), body) then 1 else 0) end)
	end
end

for _, group in { "Default", neutral } do
	for _, shape in { "Block", "Ball" } do
		for _, welded in { false, true } do
			for _, spin in { false, true } do
				local label = group .. "-" .. shape .. (if welded then "-weld" else "-solo") .. (if spin then "-spin" else "-still")
				probe(group, group, shape, welded, welded, spin, label)
			end
		end
	end
end

for _, wallGroup in { "Default", neutral } do
	for _, bodyGroup in { "Default", neutral } do
		for _, wallWeld in { false, true } do
			for _, bodyWeld in { false, true } do
				if wallGroup ~= bodyGroup or wallWeld ~= bodyWeld then
					local label = wallGroup .. (if wallWeld then "W" else "S") .. "-" .. bodyGroup .. (if bodyWeld then "W" else "S")
					probe(wallGroup, bodyGroup, "Block", wallWeld, bodyWeld, false, label)
				end
			end
		end
	end
end

PH.at(10, function() service:CollisionGroupSetCollidable(alpha, beta, true) end)
PH.at(20, function() service:CollisionGroupSetCollidable("Default", alpha, true) end)
PH.at(26, function() service:CollisionGroupSetCollidable("Default", alpha, true) end)
PH.at(36, function() service:CollisionGroupSetCollidable("Default", alpha, false) end)
PH.run(42)
for _, group in { neutral, alpha, beta } do service:UnregisterCollisionGroup(group) end
