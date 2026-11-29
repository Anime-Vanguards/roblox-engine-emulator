-- A Path's ComputeAsync and PathfindingService's FindPathAsync, ComputeRawPathAsync and ComputeSmoothPathAsync: their arguments'
-- casts and errors, the longest request, the refusal to wait where a thread cannot yield, what a computation without a route
-- leaves, when it answers (a 10 Hz step, two frames or more later) and where in the frame
P.sync()
local RunService = game:GetService("RunService")
local PS = game:GetService("PathfindingService")
local o, f = Vector3.new(0, 5000, 0), Vector3.new(20, 5000, 0)
local Beats = 0
local BeatTime
RunService.Heartbeat:Connect(function()
	Beats += 1
	BeatTime = time()
end)
-- a call in a thread of its own: its error or answer, and whether it waited
local function A(Label, F)
	local Result
	task.spawn(function()
		Result = P.try(F)
	end)
	local Waited = Result == nil
	while not Result do
		task.wait()
	end
	print(Label .. " | " .. (if Waited then "waited " else "at once ") .. Result)
end
local p = PS:CreatePath()
for _, Case in { { "none" }, { "one", o }, { "nil first", nil, f }, { "string first", "a", f }, { "both", "a", {} }, { "nil and bad", nil, {} }, { "bad and nil", {}, nil }, { "number", 5, f },
	{ "Vector2", Vector2.one, f }, { "CFrame", CFrame.new(), f }, { "instance", workspace, f }, { "Vector3int16", Vector3int16.new(1, 2, 3), f }, { "boolean", true, f }, { "function", o, print },
	{ "UDim2", UDim2.new(), f }, { "Color3", Color3.new(), f }, { "buffer", buffer.create(1), f }, { "thread", coroutine.running(), f }, { "newproxy", newproxy(), f }, { "enum", Enum.Material.Grass, f },
	{ "dictionary", { a = 1 }, f }, { "signal", workspace.Changed, f }, { "Rect", Rect.new(0, 0, 0, 0), f }, { "waypoint", PathWaypoint.new(o), f }, { "an Enum", Enum.Material, f } } do
	A("compute " .. Case[1], function() p:ComputeAsync(Case[2], Case[3]) end)
	A("find " .. Case[1], function() PS:FindPathAsync(Case[2], Case[3]) end)
end
-- a string of three parts is a Vector3: one 5,000 studs out asks for too long a path, one that reads as 0 does not
local Near = Vector3.zero
for _, S in { "5000, 0, 0", "5000,0,0", "5000 0 0", "{5000, 0, 0}", "5000, 0", "5000", "5000, 0, 0, 0", "", "a, b, c", "5e3, 0, 0", " 5000 , 0 , 0 ", "5000;0;0", "inf, 0, 0", "nan, 0, 0", "5000, , 0",
	"0x1388, 0, 0", "Vector3.new(5000, 0, 0)" } do
	local Result = "waits"
	local Thread = task.spawn(function()
		Result = P.try(function() p:ComputeAsync(S, Near) end)
	end)
	print("string [" .. S .. "] | " .. Result)
	pcall(task.cancel, Thread)
end
for _, Case in { { "x 3000", Vector3.new(3000, 0, 0) }, { "x 3000.001", Vector3.new(3000.001, 0, 0) }, { "2000 2000 1000", Vector3.new(2000, 2000, 1000) }, { "2000 2000 1000.5", Vector3.new(2000, 2000, 1000.5) },
	{ "z -3000", Vector3.new(0, 0, -3000) }, { "z -3000.5", Vector3.new(0, 0, -3000.5) }, { "1e30", Vector3.new(1e30, 0, 0) }, { "inf", Vector3.new(math.huge, 0, 0) }, { "nan", Vector3.new(0 / 0, 0, 0) },
	{ "inf and nan", Vector3.new(math.huge, 0 / 0, 0) }, { "1e20 and nan", Vector3.new(1e20, 0 / 0, 0) } } do
	local Result = "waits"
	local Thread = task.spawn(function()
		Result = P.try(function() p:ComputeAsync(Near, Case[2]) end)
	end)
	print("length " .. Case[1] .. " | " .. Result)
	pcall(task.cancel, Thread)
end
for _, Member in { "ComputeRawPathAsync", "ComputeSmoothPathAsync" } do
	for _, Case in { { "none" }, { "two", o, f }, { "nil nil string", nil, nil, "x" }, { "string", "a", f, 200 }, { "both", "a", {}, "x" }, { "third", o, f, "x" }, { "third table", o, f, {} }, { "third function", o, f, print },
		{ "third '5a' too long", o, Near, "5a" }, { "third true too long", o, Near, true }, { "too long", o, Near, 200 }, { "too long and third", o, Near, "x" } } do
		A(Member .. " " .. Case[1], function() PS[Member](PS, Case[2], Case[3], Case[4]) end)
	end
end
-- where the thread cannot yield
local function Sorted(Label, F)
	local Line
	table.sort({ 2, 1 }, function(X, Y)
		if not Line then
			Line = P.try(F)
		end
		return X < Y
	end)
	print("refused " .. Label .. " | " .. Line)
end
Sorted("compute", function() p:ComputeAsync(o, f) end)
Sorted("compute bad", function() p:ComputeAsync("a", f) end)
Sorted("compute too long", function() p:ComputeAsync(o, Near) end)
Sorted("find", function() PS:FindPathAsync(o, f) end)
Sorted("raw", function() PS:ComputeRawPathAsync(o, f, 5) end)
Sorted("smooth", function() PS:ComputeSmoothPathAsync(o, f, 5) end)
Sorted("occlusion", function() return p:CheckOcclusionAsync(1) end)
-- a computation without a route
local Events = {}
p.Changed:Connect(function(Name) table.insert(Events, Name) end)
p:GetPropertyChangedSignal("Status"):Connect(function() table.insert(Events, "Status") end)
p.Blocked:Connect(function() table.insert(Events, "Blocked") end)
p.Unblocked:Connect(function() table.insert(Events, "Unblocked") end)
A("no route", function() p:ComputeAsync(o, f) end)
print("after", p.Status, #p:GetWaypoints(), #p:GetPointCoordinates(), p:CheckOcclusionAsync(1))
A("extra argument", function() p:ComputeAsync(o, f, 5) end)
A("again", function() p:ComputeAsync(o, f) end)
print("results", select("#", p:ComputeAsync(o, f)), select("#", PS:FindPathAsync(o, f)))
pcall(function() p:ComputeAsync("a", f) end)
pcall(function() p:ComputeAsync(o, Near) end)
print("after errors", p.Status, #p:GetWaypoints())
A("NaN", function() p:ComputeAsync(Vector3.new(0 / 0, 0, 0), f) end)
A("the same point", function() p:ComputeAsync(o, o) end)
for _, Member in { "FindPathAsync", "ComputeRawPathAsync", "ComputeSmoothPathAsync" } do
	A(Member, function()
		local Found = PS[Member](PS, o, f, 200)
		return Found.ClassName, Found.Name, Found.Parent, Found.Status, #Found:GetWaypoints(), Found == PS[Member](PS, o, f, 200)
	end)
end
A("raw 0", function() return PS:ComputeRawPathAsync(o, f, 0).Status, PS:ComputeRawPathAsync(o, f, -1).Status, PS:ComputeRawPathAsync(o, f, 0 / 0).Status, PS:ComputeRawPathAsync(o, f, "200").Status end)
local Gone = PS:CreatePath()
Gone:Destroy()
A("destroyed", function() Gone:ComputeAsync(o, f) return Gone.Status, #Gone:GetWaypoints() end)
local Going = PS:CreatePath()
A("destroyed while it waits", function()
	task.defer(Going.Destroy, Going)
	Going:ComputeAsync(o, f)
end)
local Cancelled = task.spawn(function()
	p:ComputeAsync(o, f)
	print("a cancelled thread ran")
end)
print("waiting", coroutine.status(Cancelled))
task.cancel(Cancelled)
print("cancelled", coroutine.status(Cancelled))
A("coroutine", function()
	local Ended
	local Thread = coroutine.create(function()
		p:ComputeAsync(o, f)
		Ended = true
		coroutine.yield("more")
	end)
	local Ok, Value = coroutine.resume(Thread)
	task.wait(0.3)
	return Ok, Value, Ended, coroutine.status(Thread)
end)
A("pcall", function() return pcall(p.ComputeAsync, p, o, f) end)
A("an error after", function()
	p:ComputeAsync(o, f)
	error("raised")
end)
print("events", table.concat(Events, " "))
-- when: one call after another takes a step each, 6 frames; a call made at any frame 2 to 7
local function Took(F)
	local From = Beats
	F()
	return Beats - From
end
p:ComputeAsync(o, f)
local Least, Most = math.huge, 0
for _ = 1, 10 do
	local Frames = Took(function() p:ComputeAsync(o, f) end)
	Least, Most = math.min(Least, Frames), math.max(Most, Frames)
end
print("in a row", Least >= 4, Most <= 8)
Least, Most = math.huge, 0
for Index = 1, 24 do
	for _ = 1, Index % 6 do
		RunService.Heartbeat:Wait()
	end
	local Frames = Took(function() PS:FindPathAsync(o, f) end)
	Least, Most = math.min(Least, Frames), math.max(Most, Frames)
end
print("at any frame", Least >= 1 and Least <= 3, Most >= 5 and Most <= 9)
-- the calls of one frame resume together, in the order they were made
for Round = 1, 2 do
	local Order, At = {}, {}
	RunService.Heartbeat:Wait()
	for Index, F in { function() p:ComputeAsync(o, f) end, function() PS:FindPathAsync(o, f) end, function() PS:ComputeRawPathAsync(o, f, 5) end, function() Gone:ComputeAsync(o, f) end, function() p:ComputeAsync(f, o) end } do
		task.spawn(function()
			F()
			table.insert(Order, Index)
			At[Beats] = true
		end)
	end
	task.wait(0.3)
	local Frames = 0
	for _ in At do
		Frames += 1
	end
	print("together", table.concat(Order, " "), Frames)
end
-- where in the frame: after the Heartbeat before it and before the frame's wait() resumptions and PreAnimation, time() still the
-- last frame's; what it defers after those resumptions
local Since = {}
local Frames, WithWait, Before, Deferred, Spawned, Times = 0, 0, true, true, true, true
RunService.Heartbeat:Connect(function()
	table.clear(Since)
end)
RunService.PreAnimation:Connect(function()
	local Done = table.find(Since, "done")
	if not Done then
		return
	end
	Frames += 1
	local Wait = table.find(Since, "wait")
	local Defer = table.find(Since, "defer")
	Spawned = Spawned and Since[Done + 1] == "spawn"
	if Wait then
		WithWait += 1
		Before = Before and Done < Wait
	end
	for Index, Name in Since do
		if Name ~= "defer" and Index > Defer then
			Deferred = false
		end
	end
end)
local Stop = false
for Index = 1, 4 do
	task.spawn(function()
		for _ = 1, Index do
			task.wait()
		end
		while not Stop do
			wait()
			table.insert(Since, "wait")
		end
	end)
end
for _ = 1, 8 do
	p:ComputeAsync(o, f)
	table.insert(Since, "done")
	Times = Times and time() == BeatTime
	task.spawn(table.insert, Since, "spawn")
	task.defer(table.insert, Since, "defer")
	task.wait(0.05)
end
Stop = true
print("frame", Frames, WithWait > 0, "before wait", Before, "spawned at once", Spawned, "deferred after", Deferred, "time", Times)
