-- parity: loopback
-- A server's PivotTo and ScaleTo after the join: what a client reads of the model's scale and stored pivot, its nested
-- model's too, and which Changed events it hears (an anchored model with no PrimaryPart, so the pivot is the stored one); and
-- how far a welded part follows its anchored one the client moves after the server's ScaleTo (the WeldConstraint's offset).
local function Where(Frame)
	local At = Frame.Position
	return string.format("%.3f,%.3f,%.3f", At.X, At.Y, At.Z)
end
local function Show(Model)
	local Inner = Model:FindFirstChild("Inner")
	print(`scale {P.num(Model:GetScale())} pivot {Where(Model:GetPivot())} stored {Where(Model.WorldPivot)} inner {P.num(Inner:GetScale())} {Where(Inner.WorldPivot)}`)
end
--- server
local function Part(Parent, At)
	local X = Instance.new("Part")
	X.Anchored, X.Size, X.CFrame, X.Parent = true, Vector3.new(2, 2, 2), CFrame.new(At), Parent
	return X
end
local Model = Instance.new("Model")
Model.Name = "Moved"
Part(Model, Vector3.new(0, 10, 0))
local Inner = Instance.new("Model")
Inner.Name = "Inner"
Part(Inner, Vector3.new(4, 10, 0))
Inner.WorldPivot = CFrame.new(4, 10, 0)
Inner.Parent = Model
Model.WorldPivot = CFrame.new(0, 10, 0)
local Held = Part(Model, Vector3.new(0, 10, 6))
Held.Name = "Held"
local Follower = Part(Model, Vector3.new(0, 14, 6))
Follower.Name, Follower.Anchored = "Follower", false
local Weld = Instance.new("WeldConstraint")
Weld.Part0, Weld.Part1, Weld.Parent = Held, Follower, Held
Model.Parent = workspace
P.meet("watching")
Model:PivotTo(CFrame.new(10, 20, 0))
Show(Model)
P.meet("pivoted")
Model:ScaleTo(3)
Show(Model)
P.meet("scaled")
--- client
local Model = workspace:WaitForChild("Moved", 30)
local Inner = Model:WaitForChild("Inner", 30)
local Heard = {}
for _, Watched in { Model, Inner } do
	Watched.Changed:Connect(function(Key)
		table.insert(Heard, `{Watched.Name} {Key}`)
	end)
end
local function Report()
	Show(Model)
	table.sort(Heard)
	print("heard", table.concat(Heard, "; "))
	table.clear(Heard)
end
Show(Model)
P.meet("watching")
P.meet("pivoted")
for _ = 1, 10 do
	task.wait()
end
Report()
P.meet("scaled")
for _ = 1, 10 do
	task.wait()
end
Report()
local Held, Follower = Model:WaitForChild("Held", 30), Model:WaitForChild("Follower", 30)
Held.CFrame = CFrame.new(100, 50, 0)
task.wait()
print("follows", Where(CFrame.new(Follower.Position - Held.Position)))
