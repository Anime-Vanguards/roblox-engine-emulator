-- Humanoid:MoveTo: its arguments, WalkToPoint and WalkToPart, when MoveToFinished fires and with what. The Humanoids here have an anchored
-- root (the walk itself is physics)
P.sync()
local Run = game:GetService("RunService")
local Frame = 0
Run.PreSimulation:Connect(function()
	Frame += 1
end)
local Spot = 0
local function Wait(Frames)
	for _ = 1, Frames do
		task.wait()
	end
end
local function Vector(V)
	return P.f32s(V.X, V.Y, V.Z)
end
local function Rooted(Place)
	Spot += 40
	local M = Instance.new("Model")
	local H = Instance.new("Humanoid")
	H.Parent = M
	local R = Instance.new("Part")
	R.Name, R.Anchored, R.CanCollide, R.Position, R.Parent = "HumanoidRootPart", true, false, Vector3.new(1000 + Spot, 50, 1300), M
	M.Parent = Place or workspace
	return H
end

-- arguments
local Target = Instance.new("Part")
Target.Anchored = true
Target.CFrame = CFrame.new(5, 0, 5) * CFrame.Angles(0, math.pi / 2, 0)
local V = Vector3.new(1, 2, 3)
local Args = {
	{ "none", 0 }, { "nil", 1, nil }, { "str", 1, "a" }, { "num", 1, 5 }, { "table", 1, {} }, { "dict", 1, { a = 1 } }, { "instance", 1, workspace }, { "part", 1, Target }, { "cframe", 1, CFrame.new(1, 2, 3) },
	{ "vector2", 1, Vector2.one }, { "bool", 1, true }, { "vector", 1, V }, { "vector nil", 2, V, nil }, { "vector part", 2, V, Target }, { "vector folder", 2, V, workspace }, { "vector num", 2, V, 5 },
	{ "vector str", 2, V, "x" }, { "vector table", 2, V, {} }, { "bad both", 2, "a", 5 }, { "nil part", 2, nil, Target }, { "vector false", 2, V, false }, { "nan", 1, Vector3.new(0 / 0, 0, 0) }, { "inf", 1, Vector3.new(math.huge, 0, 0) },
}
for _, A in Args do
	local X = Instance.new("Humanoid") :: any
	X.WalkToPoint = Vector3.new(9, 9, 9)
	local R = P.try(function() return select("#", X:MoveTo(table.unpack(A, 3, 2 + A[2] :: any))) end)
	print("argument", A[1], R, Vector(X.WalkToPoint), X.WalkToPart == Target, Vector(X.MoveDirection))
end
print("self", P.try(function() (Instance.new("Humanoid") :: any).MoveTo(workspace, V) end), P.try(function() (Instance.new("Humanoid") :: any):moveTo(V) end))

-- how near
local function Reach(Title, Offset)
	local H = Rooted()
	Wait(3)
	local Got = "no"
	H.MoveToFinished:Connect(function(Reached)
		Got = tostring(Reached)
	end)
	H:MoveTo(H.RootPart.Position + Offset)
	Wait(3)
	print("reach", Title, Got)
	H.Parent:Destroy()
end
for _, D in { 0, 0.9, 0.99, 1, 1.01, 1.1, 2 } do
	Reach(`x {D}`, Vector3.new(D, 0, 0))
end
for _, D in { 0.7, 0.71 } do
	Reach(`x and z {D}`, Vector3.new(D, 0, D))
end
for _, D in { -50, -1, 0.9, 5, 100 } do
	Reach(`y {D}`, Vector3.new(0, D, 0))
	Reach(`y {D} x 0.9`, Vector3.new(0.9, D, 0))
end
Reach("nan", Vector3.new(0 / 0, 0, 0))

-- the events of one step
local function Step(Title, Do, Frames, Near)
	local H = Rooted()
	local X = Instance.new("Part")
	X.Anchored, X.CanCollide, X.Position, X.Parent = true, false, H.RootPart.Position + Vector3.new(40, 0, 0), workspace
	Wait(6)
	local Log = {}
	local From = Frame
	H.Changed:Connect(function(Key)
		if Key ~= "Parent" then
			table.insert(Log, `Changed {Key}`)
		end
	end)
	H.MoveToFinished:Connect(function(Reached)
		table.insert(Log, `MoveToFinished {Reached}`)
	end)
	if Near ~= "none" then
		H:MoveTo(H.RootPart.Position + Vector3.new(40, 0, 0), if Near == "part" then X else nil)
		Wait(4)
		table.clear(Log)
	end
	Do(H, X, H.RootPart)
	Wait(Frames or 4)
	print("step", Title, "|", table.concat(Log, ", "), "|", H.WalkToPart == X, if H.WalkToPart == X then Vector(H.WalkToPoint) else "")
	X:Destroy()
	H.Parent:Destroy()
end
Step("there", function(H, _, R) H:MoveTo(R.Position) end, 4, "none")
Step("there twice in a frame", function(H, _, R) H:MoveTo(R.Position) H:MoveTo(R.Position) end, 4, "none")
Step("there, then again", function(H, _, R) H:MoveTo(R.Position) Wait(3) H:MoveTo(R.Position) end, 4, "none")
Step("zero", function(H) H:MoveTo(Vector3.zero) end, 4, "none")
Step("a part twice", function(H, X) H:MoveTo(Vector3.one, X) H:MoveTo(Vector3.one, X) end, 4, "none")
Step("a part, then none", function(H, X) H:MoveTo(Vector3.one, X) H:MoveTo(Vector3.one) end, 4, "none")
Step("WalkToPoint there", function(H, _, R) H.WalkToPoint = R.Position end, 4, "none")
Step("WalkToPoint the same", function(H) H.WalkToPoint = Vector3.zero end, 4, "none")
Step("WalkToPart", function(H, _, R) H.WalkToPart = R end, 4, "none")
Step("Move, then WalkToPoint there", function(H, _, R) H:Move(Vector3.zero) H.WalkToPoint = R.Position end)
Step("MoveTo there, then Move", function(H, _, R) H:MoveTo(R.Position) H:Move(Vector3.zero) end)
Step("Move, then MoveTo there", function(H, _, R) H:Move(Vector3.zero) H:MoveTo(R.Position) end)
Step("EvaluateStateMachine off, there", function(H, _, R) H.EvaluateStateMachine = false H:MoveTo(R.Position) end)
Step("root moved there", function(_, _, R) R.CFrame += Vector3.new(40, 0, 0) end)
Step("root moved 1", function(_, _, R) R.CFrame += Vector3.new(1, 0, 0) end)
Step("root moved 0.01", function(_, _, R) R.Position += Vector3.new(0.01, 0, 0) end)
Step("root moved up", function(_, _, R) R.CFrame += Vector3.new(0, 5, 0) end)
Step("root turned", function(_, _, R) R.CFrame *= CFrame.Angles(0, 1, 0) end)
Step("root moved and back", function(_, _, R) R.CFrame += Vector3.new(5, 0, 0) R.CFrame -= Vector3.new(5, 0, 0) end)
Step("root CFrame the same", function(_, _, R) R.CFrame = R.CFrame end)
Step("root Size", function(_, _, R) R.Size = Vector3.new(5, 5, 5) end)
Step("PivotTo", function(H) H.Parent:PivotTo(H.Parent:GetPivot() + Vector3.new(5, 0, 0)) end)
Step("BulkMoveTo", function(_, _, R) workspace:BulkMoveTo({ R }, { R.CFrame + Vector3.new(5, 0, 0) }) end)
Step("root moved, then MoveTo", function(H, _, R) R.CFrame += Vector3.new(5, 0, 0) H:MoveTo(Vector3.zero) end)
Step("MoveTo there, then moved away", function(H, _, R) H:MoveTo(R.Position) R.CFrame += Vector3.new(30, 0, 0) end)
Step("root renamed", function(_, _, R) R.Name = "Body" end)
Step("root destroyed", function(_, _, R) R:Destroy() end)
Step("another root", function(H, _, R) local New = R:Clone() R.Name = "Body" New.Parent = H.Parent end)
Step("out and in, there", function(H, _, R) H:MoveTo(R.Position) local M = H.Parent M.Parent = nil Wait(2) M.Parent = workspace end)
Step("killed, there", function(H, _, R) H.BreakJointsOnDeath = false H:MoveTo(R.Position) H.Health = 0 end)
Step("part moved here", function(_, X, R) X.Position = R.Position end, 4, "part")
Step("part moved", function(_, X, R) X.Position = R.Position + Vector3.new(20, 0, 0) end, 4, "part")
Step("part turned", function(_, X) X.CFrame *= CFrame.Angles(0, math.pi, 0) end, 4, "part")
Step("part destroyed", function(_, X) X:Destroy() end, 4, "part")
Step("part unparented", function(_, X) X.Parent = nil end, 4, "part")
Step("part stored", function(_, X) X.Parent = game:GetService("ReplicatedStorage") end, 4, "part")
Step("WalkToPart nil", function(H) H.WalkToPart = nil end, 4, "part")

-- the clock: eight seconds while there is a root to step
local Clocks = 0
local function Clock(Title, Build, Do)
	Clocks += 1
	task.spawn(function()
		local H = Build()
		Wait(4)
		local From, Out = time(), nil
		H.MoveToFinished:Connect(function(Reached)
			local Seconds = time() - From
			Out = `{Reached} after {math.round(Seconds * 10) / 10}`
		end)
		Do(H)
		while not Out and time() - From < 13 do
			task.wait()
		end
		Clocks -= 1
		print("clock", Title, Out)
		H.Parent:Destroy()
	end)
	task.wait(0.05)
end
local function Root(H)
	local R = Instance.new("Part")
	R.Name, R.Anchored, R.CanCollide, R.Position, R.Parent = "HumanoidRootPart", true, false, Vector3.new(50, 50, 50), H.Parent
end
Clock("plain", Rooted, function(H) H:MoveTo(Vector3.zero) end)
Clock("nan", Rooted, function(H) H:MoveTo(Vector3.new(0 / 0, 0, 0)) end)
Clock("WalkToPoint", Rooted, function(H) H.WalkToPoint = Vector3.one end)
Clock("dies at 2 s", Rooted, function(H) H:MoveTo(Vector3.zero) task.wait(2) H.Health = 0 end)
Clock("anchored, WalkSpeed 0", Rooted, function(H) H.WalkSpeed = 0 H:MoveTo(Vector3.zero) end)
Clock("again at 2 s", Rooted, function(H) H:MoveTo(Vector3.zero) task.wait(2) H:MoveTo(Vector3.zero) end)
Clock("WalkToPoint at 2 s", Rooted, function(H) H:MoveTo(Vector3.zero) task.wait(2) H.WalkToPoint = Vector3.one end)
Clock("out for 2 s", Rooted, function(H) H:MoveTo(Vector3.zero) task.wait(1) local M = H.Parent M.Parent = nil task.wait(2) M.Parent = workspace end)
Clock("a root at 2 s", function()
	local M = Instance.new("Model")
	local H = Instance.new("Humanoid")
	H.Parent = M
	M.Parent = workspace
	return H
end, function(H) H:MoveTo(Vector3.zero) task.wait(2) Root(H) end)
Clock("Move at 2 s", Rooted, function(H) H:MoveTo(Vector3.zero) task.wait(2) H:Move(Vector3.zero) end)
Clock("stored", function() return Rooted(game:GetService("ReplicatedStorage")) end, function(H) H:MoveTo(Vector3.zero) end)
while Clocks > 0 do
	task.wait()
end
