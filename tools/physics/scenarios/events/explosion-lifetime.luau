-- physics: frames=183 context=client tags=explosion,lifecycle studio-version=0.747
workspace.Gravity = 0
local run = game:GetService("RunService")
local store = game:GetService("ReplicatedStorage")
local elapsed = 0
local phase = run.PostSimulation:Connect(function(dt) elapsed += dt end)
local function blast(name, x)
	local target = PH.part({ Name = name .. "Target", Size = Vector3.one, Position = Vector3.new(x, 128, 0), Anchored = true })
	local e = Instance.new("Explosion")
	e.Name, e.Position, e.BlastPressure, e.BlastRadius = name, target.Position, 0, 3
	PH.watch(e.Hit, name .. "-hit", function(p) return p.Name end)
	PH.watch(e.AncestryChanged, name .. "-parent", function(_, parent)
		return string.format("%s %.4f", if parent then parent.Name else "-", elapsed)
	end)
	PH.watch(e.Destroying, name .. "-destroy")
	return e, target
end
local direct, witness = blast("Direct", 16)
local stored = blast("Stored", 48)
PH.trace(witness)
PH.at(3, function()
	direct.Parent, stored.Parent = workspace, store
end)
PH.at(7, function() stored.Parent = workspace end)
PH.at(179, function()
	PH.note("expired", tostring(direct.Parent == nil) .. "/" .. tostring(stored.Parent == nil))
	direct.Parent = workspace
end)
PH.at(182, function() PH.note("reparented", direct.Parent == workspace) end)
PH.run()
phase:Disconnect()
