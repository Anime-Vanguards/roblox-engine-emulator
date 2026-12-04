-- physics: frames=100 context=server tags=sleep,wake,cframe,position,pivot,edit,moved-load
-- Moved-load rule (CORE-O): sleeping 2-stud boxes are lifted at PH75 by one script write. Nine rest on the anchored floor: CFrame, Position and PivotTo writes, each by 0.1, 0.5 and 2 studs. Three more rest on a sleeping box (itself on the floor) and are lifted 0.5 stud by each write kind. Each moved box's position is noted right after the write and at the next PostSimulation.
local V = Vector3.new
local run = game:GetService("RunService")

PH.part({ Name = "Floor", Size = V(90, 2, 20), Position = V(0, -1, 0), Anchored = true })
local writes = {
	CFrame = function(box, lift) box.CFrame = box.CFrame + V(0, lift, 0) end,
	Position = function(box, lift) box.Position = box.Position + V(0, lift, 0) end,
	PivotTo = function(box, lift) box:PivotTo(box:GetPivot() + V(0, lift, 0)) end,
}
local lanes = {}
local x = -40
for _, kind in { "CFrame", "Position", "PivotTo" } do
	for _, lift in { 0.1, 0.5, 2 } do
		table.insert(lanes, { kind, lift, PH.part({ Name = kind .. "Floor" .. lift, Size = V(2, 2, 2), Position = V(x, 1, 0) }) })
		x += 6.5
	end
end
for _, kind in { "CFrame", "Position", "PivotTo" } do
	local support = PH.part({ Name = kind .. "Support", Size = V(2, 2, 2), Position = V(x, 1, 0) })
	PH.trace(support)
	table.insert(lanes, { kind, 0.5, PH.part({ Name = kind .. "OnBox0.5", Size = V(2, 2, 2), Position = V(x, 3, 0) }) })
	x += 6.5
end
for _, lane in lanes do PH.trace(lane[3]) end
local function note(label, box)
	local p = box.Position
	PH.note(label .. " " .. box.Name, string.format("%.9g %.9g %.9g", p.X, p.Y, p.Z))
end

PH.at(75, function()
	for _, lane in lanes do
		writes[lane[1]](lane[3], lane[2])
		note("written", lane[3])
	end
	run.PostSimulation:Once(function() for _, lane in lanes do note("postsim", lane[3]) end end)
end)

PH.run()
