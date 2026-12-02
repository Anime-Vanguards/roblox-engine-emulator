-- physics: frames=31 context=server tags=touch,order,filters studio-version=0.747
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local service = game:GetService("PhysicsService")
local unused = "AdmissionUnused"
service:RegisterCollisionGroup(unused)
local rows, walls, bodies = {}, {}, {}
for i = 1, 6 do
	local row = { wall = PH.part({ Name = "Wall" .. i, Anchored = true, Size = Vector3.one * 8,
		Position = Vector3.new(0, 100, i * 64) }) }
	rows[i], walls[i] = row, row.wall
end
for _, i in { 3, 6, 2, 5, 1, 4 } do
	local row = rows[i]
	row.body = PH.part({ Name = "Body" .. i, CanCollide = false, Size = Vector3.one * 2,
		Position = row.wall.Position + Vector3.xAxis * .125 })
	row.body:SetNetworkOwner(nil)
	bodies[i] = row.body
	for _, side in { "wall", "body" } do
		local part = row[side]
		local id = tostring(i) .. string.sub(side, 1, 1)
		PH.watch(part.Touched, "begin", function() return id end)
		PH.watch(part.TouchEnded, "end", function() return id end)
	end
end
PH.trace(PH.part({ Name = "Reference", Position = Vector3.new(128, 180, 0) }))
local function replace(parts, order)
	for _, which in {1, 2, 3, 4, 5, 6} do parts[which].Parent = nil end
	for _, which in order do parts[which].Parent = workspace end
end
local function mask(frame, enabled)
	PH.at(frame, function() service:CollisionGroupSetCollidable("Default", unused, enabled) end)
end
mask(5, false)
PH.at(9, function() replace(walls, { 4, 2, 6, 1, 5, 3 }) end)
mask(13, true)
PH.at(17, function() replace(bodies, { 2, 5, 3, 1, 4, 6 }) end)
mask(21, false)
PH.at(25, function()
	for _, i in { 1, 2, 3, 4, 5, 6 } do walls[i].Parent, bodies[i].Parent = nil, nil end
	for _, i in { 6, 3, 1, 5, 2, 4 } do walls[i].Parent, bodies[i].Parent = workspace, workspace end
end)
mask(29, true)
PH.run()
service:UnregisterCollisionGroup(unused)
