-- physics: frames=210 context=server tags=explosion studio-version=0.747
workspace.Gravity = 0
local run = game:GetService("RunService")
local store = game:GetService("ReplicatedStorage")
local phase = "setup"
local state = {}
local function make(name, x, parent)
	local box = PH.part({ Name = name .. "Box", Position = Vector3.new(x + 2, 128, 0), Size = Vector3.one * 2 })
	box:SetNetworkOwner(nil)
	local group = Instance.new("Folder")
	group.Name, group.Parent = name .. "Group", parent
	local e = Instance.new("Explosion")
	e.Name, e.Position, e.BlastPressure, e.BlastRadius = name, box.Position - Vector3.xAxis * 2, 0, 4
	local function hit(p, distance) return string.format("%s %.6g %s", p.Name, distance, phase) end
	PH.watch(e.Hit, name .. "-early", hit)
	PH.watch(e.AncestryChanged, name .. "-parent", function(_, p) return if p then p.Name else "-" end)
	PH.watch(e.Destroying, name .. "-destroying")
	table.insert(state, { e, group, hit })
	return box
end
local box = make("Direct", 0, workspace)
make("Removed", 20, workspace)
make("Ancestor", 40, store)
make("Reenter", 60, workspace)
make("Late", 80, workspace)
state[3][1].Parent = state[3][2]
PH.trace(box)
local pre = run.PreSimulation:Connect(function() phase = "pre" end)
local post = run.PostSimulation:Connect(function() phase = "post" end)
local beat = run.Heartbeat:Connect(function() phase = "heartbeat" end)
PH.at(3, function()
	phase = "placing"
	for i, row in state do
		local e, group = row[1], row[2]
		if i == 3 then group.Parent = workspace else e.Parent = group end
		if i == 2 then e.Parent = nil end
		if i == 5 then PH.watch(e.Hit, "Late-after-parent", row[3]) end
	end
	task.defer(function() phase = "deferred" end)
	phase = "placed"
end)
PH.at(5, function() state[4][1].Parent = store end)
PH.at(6, function() state[4][1].Parent = workspace end)
for _, f in { 4, 9, 60, 120, 180, 209 } do
	PH.at(f, function()
		local p = state[1][1].Parent
		PH.note("direct-parent", if p then p.Name else "-")
	end)
end
PH.run()
pre:Disconnect()
post:Disconnect()
beat:Disconnect()
