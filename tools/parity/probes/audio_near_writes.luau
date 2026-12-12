-- Where GetAudibilityFor puts an emitter and a listener after writes that are no move of theirs in the tree: the part's CFrame,
-- then another property of the part, its Model, the emitter or the wire in the same frame, against a Parent write (read at once)
-- and the next frame's audio step.
P.sync()
local Count = P.frames()
local Folder = Instance.new("Folder")
Folder.Parent = workspace
local function Holder(Name, X, Parent)
	local Part = Instance.new("Part")
	Part.Anchored = true
	Part.Name = Name
	Part.CFrame = CFrame.new(X, 100, 0)
	Part.Parent = Parent or Folder
	return Part
end
local Model = Instance.new("Model")
Model.Parent = Folder
local EP = Holder("EP", 0)
local LP = Holder("LP", 10, Model)
local E = Instance.new("AudioEmitter")
E.Parent = EP
local Li = Instance.new("AudioListener")
Li.Parent = LP
local Pl = Instance.new("AudioPlayer")
Pl.Parent = EP
local Wire = Instance.new("Wire")
Wire.SourceInstance = Pl
Wire.TargetInstance = E
Wire.Parent = EP
for _, Object in { Pl, Wire, E, Li } do
	Object.Changed:Connect(function(Property)
		print(`  [{Count()}] {Object.ClassName}.Changed {Property}`)
	end)
end
task.wait()
task.wait()
local function Aud(Tag)
	print(`[{Count()}] {Tag}`, P.num(E:GetAudibilityFor(Li)), Wire.Connected, #E:GetConnectedWires("Input"))
end
Aud("start 10")
local Cases = {
	{ "nothing else", function() end },
	{ "part color", function() LP.Color = Color3.new(1, 0, 0) end },
	{ "part name", function() LP.Name = "Renamed" end },
	{ "part size", function() LP.Size = Vector3.new(2, 2, 2) end },
	{ "part collide", function() LP.CanCollide = false end },
	{ "cframe twice", function() LP.CFrame += Vector3.new(0, 0, 1e-3) end },
	{ "part position", function() LP.Position += Vector3.new(0, 0, 1e-3) end },
	{ "model name", function() Model.Name = "Holder" end },
	{ "folder name", function() Folder.Name = "Sounds" end },
	{ "listener name", function() Li.Name = "Ear" end },
	{ "emitter name", function() E.Name = "Mouth" end },
	{ "listener group and back", function() Li.AudioInteractionGroup = "a" Li.AudioInteractionGroup = "" end },
	{ "player volume", function() Pl.Volume = 0.25 end },
	{ "wire name", function() Wire.Name = "Cable" end },
	{ "wire written", function() Wire.TargetInstance = nil Wire.TargetInstance = E end },
	{ "attribute", function() LP:SetAttribute("A", 1) end },
	{ "model reparented", function() Model.Parent = workspace Model.Parent = Folder end },
	{ "part reparented", function() LP.Parent = Folder LP.Parent = Model end },
	{ "listener reparented", function() Li.Parent = Folder Li.Parent = LP end },
	{ "emitter part reparented", function() EP.Parent = Model EP.Parent = Folder end },
	{ "other part reparented", function() Holder("Other", 50).Parent = Model end },
	{ "child added to the part", function() Instance.new("Folder").Parent = LP end },
}
for Index, Case in Cases do
	LP.CFrame = CFrame.new(if Index % 2 == 1 then 20 else 40, 100, 0)
	Case[2]()
	Aud(Case[1])
	task.wait()
	Aud("  next frame")
end
-- an unanchored part the physics moves: read within the frame it moves and after
LP.CFrame = CFrame.new(20, 100, 0)
task.wait()
LP.Anchored = false
LP.AssemblyLinearVelocity = Vector3.new(60, 0, 0)
local RunService = game:GetService("RunService")
local Moves = {}
local Conns = {}
for _, Phase in { "PreSimulation", "PostSimulation", "Heartbeat" } do
	table.insert(Conns, RunService[Phase]:Connect(function()
		table.insert(Moves, { Phase, 4 / E:GetAudibilityFor(Li), (LP.Position - EP.Position).Magnitude })
	end))
end
for _ = 1, 8 do task.wait() end
for _, Conn in Conns do Conn:Disconnect() end
-- (only whether the sound's place is the part's, or behind it: the frames' lengths differ)
local Seen = {}
for Index = 7, 15 do
	local Move = Moves[Index]
	if Move then table.insert(Seen, `{Move[1]} {if math.abs(Move[2] - Move[3]) < 0.05 then "at the part" else "behind"}`) end
end
print("falling part", table.concat(Seen, " | "))
Folder:Destroy()
task.wait()
