-- physics: frames=32 context=server tags=touch,query,filters studio-version=0.747
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local rows = {}
for i, label in { "Origin", "Offset", "Turned" } do
	local pose = CFrame.new(if i == 2 then 3.75 else 0, 100, i * 96)
	if label == "Turned" then pose *= CFrame.Angles(0, math.pi / 4, 0) end
	local wall = PH.part({ Name = label .. "Wall", Size = Vector3.one * 2, CFrame = pose, Anchored = true })
	local home = pose * CFrame.new(1.5, 0, 0)
	local body = PH.part({ Name = label .. "Body", Size = Vector3.one * 2, CFrame = home, CanCollide = false })
	body:SetNetworkOwner(nil)
	PH.watch(wall.Touched, label .. "-begin", function(hit) return hit == body end)
	PH.watch(wall.TouchEnded, label .. "-end", function(hit) return hit == body end)
	table.insert(rows, { label = label, wall = wall, body = body, pose = pose, home = home })
end
PH.trace(PH.part({ Name = "Reference", Position = Vector3.new(128, 180, 0) }))
local function note(r)
	PH.note(r.label, tostring(table.find(r.wall:GetTouchingParts(), r.body) ~= nil))
end
for i, gap in { -.01, 0, .001, .005, .01, .02, .05, .1, .2, .4, .8, 1, 2, 4, 8, 16, 32 } do
	PH.at(i + 2, function()
		for _, r in rows do
			r.body.CFrame = r.pose * CFrame.new(2 + gap, 0, 0)
			note(r)
			r.body.CFrame = r.home
		end
	end)
end
PH.at(21, function()
	for _, r in rows do
		workspace:BulkMoveTo({r.body}, {r.pose * CFrame.new(34, 0, 0)})
		note(r)
		workspace:BulkMoveTo({r.body}, {r.home})
	end
end)
PH.at(23, function()
	for _, r in rows do
		local delta = CFrame.new(16, 0, 0)
		workspace:BulkMoveTo({r.wall, r.body}, {delta * r.pose, delta * r.home})
		note(r)
		workspace:BulkMoveTo({r.wall, r.body}, {r.pose, r.home})
	end
end)
PH.at(27, function()
	for _, r in rows do r.body.CFrame = r.pose * CFrame.new(34, 0, 0); note(r) end
end)
PH.at(29, function()
	for _, r in rows do r.body.CFrame = r.home; note(r) end
end)
PH.run()
