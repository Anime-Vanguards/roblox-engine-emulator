-- physics: frames=32 context=server tags=filters,touch,groups studio-version=0.747
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local service = game:GetService("PhysicsService")
local unused = "OrderUnused"
service:RegisterCollisionGroup(unused)
service:CollisionGroupSetCollidable("Default", unused, false)
local root = Instance.new("Folder")
root.Name, root.Parent = "TouchOrder", workspace
local lanes, labels = {}, {}
local function place(lane, column)
	local point = Vector3.new(0, 100, column * 32)
	lane.wall.Position = point
	lane.body.Position = point + Vector3.xAxis * 0.125
end
for n = 1, 6 do
	local label = tostring(n)
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = label, root
	local wall = PH.part({ Name = "Wall", Size = Vector3.one * 8, Anchored = true })
	local body = PH.part({ Name = "Body", Size = Vector3.one * 2 })
	wall.Parent, body.Parent = folder, folder
	local lane = { folder = folder, wall = wall, body = body }
	lanes[n], labels[wall], labels[body] = lane, label .. "w", label .. "b"
	place(lane, n)
	body:SetNetworkOwner(nil)
	local ignore = Instance.new("NoCollisionConstraint")
	ignore.Part0, ignore.Part1, ignore.Parent = wall, body, folder
	PH.watch(wall.Touched, "begin", function(other) return if other == body then label else "unexpected" end)
	PH.watch(wall.TouchEnded, "end", function(other) return if other == body then label else "unexpected" end)
end
PH.trace(PH.part({ Name = "Reference", Position = Vector3.new(128, 100, 0) }))
local overlap = OverlapParams.new()
overlap.FilterType, overlap.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { root }
local function order(parts)
	local names = {}
	for _, p in parts do if labels[p] then table.insert(names, labels[p]) end end
	return table.concat(names, " ")
end
local function mask(frame, enabled)
	PH.at(frame, function()
		PH.note("children", order(root:GetDescendants()))
		PH.note("grid", order(workspace:GetPartBoundsInBox(CFrame.new(0, 100, 112), Vector3.new(12, 12, 256), overlap)))
		service:CollisionGroupSetCollidable("Default", unused, enabled)
	end)
end
mask(5, true)
mask(9, false)
PH.at(12, function()
	for i, lane in lanes do place(lane, 7 - i) end
end)
mask(16, true)
PH.at(20, function()
	for _, lane in lanes do lane.folder.Parent = nil end
	for i = #lanes, 1, -1 do lanes[i].folder.Parent = root end
end)
mask(25, false)
mask(30, true)
PH.run()
service:UnregisterCollisionGroup(unused)
