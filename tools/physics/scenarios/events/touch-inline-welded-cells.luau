-- physics: frames=24 context=server tags=touch,query,filters studio-version=0.747
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local rows = {}
for i, label in { "Single", "WeldSolid", "WeldTouch", "WeldVisual", "MovingWeld" } do
	local frame = CFrame.new(0, 100, i * 96)
	local home = frame * CFrame.new(1.5, 0, 0)
	local wall = PH.part({ Name = label .. "Wall", Size = Vector3.one * 2, CFrame = frame, Anchored = true })
	local body = PH.part({ Name = label .. "Body", Size = Vector3.one * 2, CFrame = home, CanCollide = false })
	if label ~= "Single" then
		local moving = label == "MovingWeld"
		local endpoint = if moving then body else wall
		local link = PH.part({ Name = label .. "Marker", Size = Vector3.one * 2,
			CFrame = endpoint.CFrame * CFrame.new(if moving then -32 else 32, 0, 0),
			CanCollide = label == "WeldSolid", CanTouch = label ~= "WeldVisual", CanQuery = false })
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = endpoint, link, endpoint
	end
	body:SetNetworkOwner(nil)
	PH.watch(wall.Touched, label .. "-begin", function(hit) return hit == body end)
	PH.watch(wall.TouchEnded, label .. "-end", function(hit) return hit == body end)
	table.insert(rows, {label = label, wall = wall, body = body, frame = frame, home = home})
end
PH.trace(PH.part({ Name = "Reference", Position = Vector3.new(128, 180, 0) }))
for index, distance in { 9.299, 9.301, 18, 27, 35, 41.299, 41.301, 52 } do
	PH.at(index + 2, function()
		for _, r in rows do
			r.body.CFrame = r.frame * CFrame.new(distance, 0, 0)
			r.body.CFrame = r.home
		end
	end)
end
PH.at(13, function()
	for _, r in rows do
		workspace:BulkMoveTo({r.body}, {r.frame * CFrame.new(65, 0, 0)})
		workspace:BulkMoveTo({r.body}, {r.home})
	end
end)
PH.at(15, function()
	local offset = CFrame.new(64, 0, 0)
	for _, r in rows do
		workspace:BulkMoveTo({r.wall, r.body}, {offset * r.frame, offset * r.home})
		workspace:BulkMoveTo({r.wall, r.body}, {r.frame, r.home})
	end
end)
PH.at(18, function()
	for _, r in rows do PH.note(r.label, tostring(table.find(r.wall:GetTouchingParts(), r.body) ~= nil)) end
end)
PH.run()
