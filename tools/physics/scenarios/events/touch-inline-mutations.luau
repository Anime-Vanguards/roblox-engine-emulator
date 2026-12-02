-- physics: frames=32 context=server tags=touch,filters,query studio-version=0.747
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local rows = {}
local shift = CFrame.new(32, 0, 0)
for i, label in { "Ignored", "Sensor" } do
	local group = Instance.new("Folder")
	group.Name, group.Parent = label, workspace
	local other = Instance.new("Folder")
	other.Name, other.Parent = "Sibling", group
	local wall = PH.part({ Name = "Wall", Size = Vector3.one * 8, Position = Vector3.new(0, 100, i * 96), Anchored = true })
	local body = PH.part({ Name = "Body", Size = Vector3.one * 2, Position = wall.Position + Vector3.xAxis * .125,
		CanCollide = label == "Ignored" })
	wall.Parent, body.Parent = group, group
	body:SetNetworkOwner(nil)
	if label == "Ignored" then
		local ignore = Instance.new("NoCollisionConstraint")
		ignore.Part0, ignore.Part1, ignore.Parent = wall, body, group
	end
	PH.watch(wall.Touched, label .. "-wall-begin", function(hit) return hit == body end)
	PH.watch(wall.TouchEnded, label .. "-wall-end", function(hit) return hit == body end)
	PH.watch(body.Touched, label .. "-body-begin", function(hit) return hit == wall end)
	PH.watch(body.TouchEnded, label .. "-body-end", function(hit) return hit == wall end)
	table.insert(rows, { label = label, wall = wall, body = body, group = group, other = other })
end
PH.trace(PH.part({ Name = "Reference", Position = Vector3.new(128, 180, 0) }))
local function sample(row, stage)
	PH.note(row.label .. "-" .. stage, string.format("%s %s",
		tostring(table.find(row.wall:GetTouchingParts(), row.body) ~= nil),
		tostring(table.find(row.body:GetTouchingParts(), row.wall) ~= nil)))
end
local function edit(frame, fn)
	PH.at(frame, function()
		for _, row in rows do
			sample(row, "before")
			fn(row)
			sample(row, "after")
		end
	end)
end
edit(3, function(r) r.wall.CFrame = r.wall.CFrame end)
edit(5, function(r) r.body.Position += Vector3.xAxis * .125 end)
edit(7, function(r) r.body.CFrame *= CFrame.Angles(0, .05, 0) end)
edit(9, function(r)
	local here = r.wall.CFrame
	r.wall.CFrame = shift * here
	sample(r, "between")
	r.wall.CFrame = here
end)
edit(11, function(r)
	local here = r.body.CFrame
	r.body.CFrame = shift * here
	sample(r, "between")
	r.body.CFrame = here
end)
edit(13, function(r)
	r.wall.CFrame = shift * r.wall.CFrame
	sample(r, "between")
	r.body.CFrame = shift * r.body.CFrame
end)
edit(15, function(r)
	local back = shift:Inverse()
	r.body.CFrame = back * r.body.CFrame
	sample(r, "between")
	r.wall.CFrame = back * r.wall.CFrame
end)
edit(17, function(r)
	workspace:BulkMoveTo({ r.wall, r.body }, { shift * r.wall.CFrame, shift * r.body.CFrame })
end)
edit(19, function(r)
	r.wall.Parent = r.other
	sample(r, "between")
	r.wall.Parent = r.group
end)
edit(21, function(r)
	r.wall.Parent = nil
	sample(r, "between")
	r.wall.Parent = r.group
end)
edit(23, function(r)
	r.group.Parent = nil
	sample(r, "between")
	r.group.Parent = workspace
end)
edit(25, function(r) r.body.Size = r.body.Size end)
edit(27, function(r) r.body.Size += Vector3.one * .25 end)
edit(29, function(r) r.wall.Position += Vector3.yAxis * .25 end)
PH.run()
