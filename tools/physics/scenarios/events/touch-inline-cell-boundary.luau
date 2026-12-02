-- physics: frames=16 context=server tags=touch,query,filters studio-version=0.747
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local rows = {}
local function lane(label, frame, wallSize, home, centers)
	local wall = PH.part({ Name = label .. "Wall", Size = wallSize, CFrame = frame, Anchored = true })
	local body = PH.part({ Name = label .. "Body", Size = Vector3.one * 2, CFrame = frame * CFrame.new(home, 0, 0), CanCollide = false })
	body:SetNetworkOwner(nil)
	PH.watch(wall.Touched, label .. "-begin", function(hit) return hit == body end)
	PH.watch(wall.TouchEnded, label .. "-end", function(hit) return hit == body end)
	table.insert(rows, { label = label, wall = wall, body = body, frame = frame, home = body.CFrame, centers = centers })
end
lane("Origin", CFrame.new(0, 100, 0), Vector3.one * 2, 1.5, { 8.99, 9.01, 9.24, 9.29, 9.299, 9.301, 9.31, 9.39, 9.6, 10.1 })
lane("Offset", CFrame.new(3.75, 100, 128), Vector3.one * 2, 1.5, { 5.24, 5.26, 5.49, 5.54, 5.549, 5.551, 5.56, 5.64, 5.85, 6.35 })
local turned = CFrame.new(0, 100, 256) * CFrame.Angles(0, math.pi / 4, 0)
lane("Turned", turned, Vector3.one * 2, 1.5, { 13.30, 13.33, 13.71, 13.80, 13.90, 13.92, 14.02, 14.10, 14.3, 14.7 })
lane("Large", CFrame.new(-6, 100, 384), Vector3.one * 48, 23.5, { 29.0, 30.9, 31.31, 34, 38.99, 39.29, 39.299, 39.301, 39.31, 43 })
PH.trace(PH.part({ Name = "Reference", Position = Vector3.new(128, 180, 0) }))
for index = 1, 10 do
	PH.at(index + 2, function()
		for _, row in rows do
			row.body.CFrame = row.frame * CFrame.new(row.centers[index], 0, 0)
			PH.note(row.label .. "-out", tostring(table.find(row.wall:GetTouchingParts(), row.body) ~= nil))
			row.body.CFrame = row.home
			PH.note(row.label .. "-home", tostring(table.find(row.wall:GetTouchingParts(), row.body) ~= nil))
		end
	end)
end
PH.run()
