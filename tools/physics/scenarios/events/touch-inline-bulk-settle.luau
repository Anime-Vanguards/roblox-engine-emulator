-- physics: frames=12 context=server tags=touch,query
-- L8 EVENTS probe: when a BulkMoveTo-moved unanchored welded assembly is filed again for its touches. Each lane's 2-stud block
-- rests 1.5 studs into an anchored 2-stud wall. At PH5 BulkMoveTo moves the block 65 studs out, the lane does something, and
-- BulkMoveTo moves it back. Welded lanes carry a marker 32 studs away (events/touch-inline-welded-cells MovingWeld).
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local other = PH.part({ Name = "Other", Size = Vector3.one, Position = Vector3.new(0, 300, 0), Anchored = true })
local rows = {}
local cases = { "nothing", "write", "query", "read", "lone-nothing", "lone-write" }
for i, label in cases do
	local frame = CFrame.new(0, 100, i * 96)
	local home = frame * CFrame.new(1.5, 0, 0)
	local wall = PH.part({ Name = label .. "Wall", Size = Vector3.one * 2, CFrame = frame, Anchored = true })
	local body = PH.part({ Name = label .. "Body", Size = Vector3.one * 2, CFrame = home, CanCollide = false })
	if not label:find("^lone") then
		local marker = PH.part({ Name = label .. "Marker", Size = Vector3.one * 2, CFrame = home * CFrame.new(-32, 0, 0),
			CanCollide = false, CanQuery = false })
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = body, marker, body
	end
	body:SetNetworkOwner(nil)
	PH.watch(wall.Touched, label .. "-begin", function(hit) return hit == body end)
	PH.watch(wall.TouchEnded, label .. "-end", function(hit) return hit == body end)
	table.insert(rows, { label = label, body = body, frame = frame, home = home })
end
PH.trace(PH.part({ Name = "Reference", Position = Vector3.new(128, 180, 0) }))
PH.at(5, function()
	for _, r in rows do
		workspace:BulkMoveTo({ r.body }, { r.frame * CFrame.new(65, 0, 0) })
		if r.label:find("write") then other.Transparency = 0.5 - other.Transparency end
		if r.label == "query" then workspace:GetPartBoundsInBox(CFrame.new(0, 300, 0), Vector3.one) end
		if r.label == "read" then local _ = r.body.CFrame end
		workspace:BulkMoveTo({ r.body }, { r.home })
	end
end)
PH.at(8, function()
	for _, r in rows do PH.note(r.label, tostring(#r.body:GetTouchingParts())) end
end)
PH.run()
