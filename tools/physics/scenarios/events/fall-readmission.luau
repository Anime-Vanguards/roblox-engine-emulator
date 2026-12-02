-- physics: frames=11 context=server tags=fallen,limits,assembly studio-version=0.747
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local storage = game:GetService("ReplicatedStorage")
local plane = workspace.FallenPartsDestroyHeight
local rows = {}
local function make(label, y, parent, anchored)
	local part = Instance.new("Part")
	part.Name, part.Size, part.Anchored, part.CanCollide = label, Vector3.one, anchored, false
	part.CFrame, part.Parent = CFrame.new(0, y, #rows * 16), parent
	if not anchored and parent == workspace then part:SetNetworkOwner(nil) end
	table.insert(rows, part)
	PH.watch(part.AncestryChanged, label .. "-parent", function(_, p) return if p then p.Name else "-" end)
	return part
end
local free = make("Free", 128, workspace, false)
local removed = make("Removed", 128, workspace, false)
local fallen = make("Fallen", plane - 1, workspace, false)
local stored = make("Stored", 128, storage, false)
local held = make("Anchored", 128, workspace, true)
local freeAfter = make("FreeAfter", 128, workspace, false)
local speed = Vector3.xAxis * 60
for _, p in { free, removed, fallen, freeAfter } do p.AssemblyLinearVelocity = speed end
local function read(stage)
	for _, p in rows do
		PH.note(p.Name .. "-" .. stage, string.format("%s %.9g %.9g", if p.Parent then p.Parent.Name else "-", p.Position.X, p.AssemblyLinearVelocity.X))
	end
end
local post = game:GetService("RunService").PostSimulation:Connect(function() read("post") end)
PH.at(3, function()
	removed.Parent = storage
	read("withdrawn")
end)
PH.at(6, function()
	read("before")
	local new = make("New", 128, workspace, false)
	free.CFrame = CFrame.new(0, 128, free.Position.Z)
	freeAfter.CFrame = CFrame.new(0,128,freeAfter.Position.Z)
	freeAfter.AssemblyLinearVelocity = speed
	held.Anchored = false
	held:SetNetworkOwner(nil)
	held.AssemblyLinearVelocity = speed
	for _, p in { removed, fallen, stored } do
		p.CFrame = CFrame.new(0, 128, p.Position.Z)
		p.Parent = workspace
		p:SetNetworkOwner(nil)
	end
	removed.AssemblyLinearVelocity, stored.AssemblyLinearVelocity, new.AssemblyLinearVelocity = speed, speed, speed
	read("admitted")
end)
PH.trace(PH.part({ Name = "Reference", Position = Vector3.new(128, 180, 0) }))
PH.run()
post:Disconnect()
