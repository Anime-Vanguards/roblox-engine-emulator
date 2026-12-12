-- Where an AudioListener that comes into the DataModel with its part is heard before the next audio step, and where one that left
-- with it is.
P.sync()
local function Holder(Name, X)
	local Part = Instance.new("Part")
	Part.Anchored, Part.Name, Part.CFrame = true, Name, CFrame.new(X, 100, 0)
	return Part
end
local EP = Holder("EP", 0)
EP.Parent = workspace
local E = Instance.new("AudioEmitter")
E.Parent = EP
task.wait()
task.wait()
local function Read(Li)
	local Heard = E:GetAudibilityFor(Li)
	return if Heard == 0 then "silent" else tostring(math.round(4 / Heard))
end
for _, Waits in { 0, 2 } do
	local LP, Li = Holder("LP", 20), Instance.new("AudioListener")
	Li.Parent = LP
	for _ = 1, Waits do task.wait() end
	LP.CFrame = CFrame.new(30, 100, 0)
	print(Waits, "outside", Read(Li))
	LP.Parent = workspace
	print(Waits, "in with its part", Read(Li))
	LP.CFrame = CFrame.new(40, 100, 0)
	print(Waits, "moved", Read(Li))
	task.wait()
	print(Waits, "next", Read(Li))
	LP.Parent = nil
	print(Waits, "out", Read(Li))
	LP.CFrame = CFrame.new(50, 100, 0)
	for _ = 1, 2 do task.wait() end
	LP.Parent = workspace
	print(Waits, "back", Read(Li))
	Li.Name = "Ear"
	print(Waits, "renamed", Read(Li))
	LP:Destroy()
end
EP:Destroy()
