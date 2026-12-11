-- parity: context=edit capture=studio identity=2
-- edit_points.luau line for line, run by r-engine at script identity 2 (`--identity 2`: an edit run whose code is a game script's)
-- and compared with that probe's capture. Studio's edit session runs no identity-2 code; where it runs deferred work is the
-- session's own, whoever's code waits on it, so a game script's code in r-engine's edit run gets a plugin's order. Keep the two
-- files alike below these six lines: which RunService events fire, a task.defer chain from each resumption point, deferred
-- events, timers due together and a deferred error, against the Heartbeats.
local RunService = game:GetService("RunService")
local ScriptContext = game:GetService("ScriptContext")
P.sync()

-- 1. which of RunService's events fire in an edit session
local Names = { "PreRender", "RenderStepped", "PreAnimation", "Stepped", "PreSimulation", "PostSimulation", "Heartbeat" }
local Fired, Watch = {}, {}
for _, Name in Names do
	Fired[Name] = false
	table.insert(Watch, RunService[Name]:Connect(function()
		Fired[Name] = true
	end))
end
task.wait(0.25)
for _, Connection in Watch do
	Connection:Disconnect()
end
local Parts = {}
for _, Name in Names do
	table.insert(Parts, Name .. "=" .. tostring(Fired[Name]))
end
print("fires " .. table.concat(Parts, ","))

-- the Heartbeats ("|") among what each case notes, from its first note to its last
local Log = {}
local function Note(Text)
	table.insert(Log, Text)
end
local Beat = RunService.Heartbeat:Connect(function()
	Note("|")
end)
local Ended = false
-- (until the case says it has ended, or for `Frames` frames)
local function Show(Label, Frames)
	local Since, Count = os.clock(), 0
	repeat
		task.wait()
		Count += 1
	until (if Frames then Count >= Frames else Ended) or os.clock() - Since > 2
	task.wait()
	local First, Last = nil, nil
	for Index, Entry in Log do
		if Entry ~= "|" then
			First = First or Index
			Last = Index
		end
	end
	print(Label .. " " .. (if First then table.concat(Log, " ", First, Last) else ""))
	table.clear(Log)
	Ended = false
end
-- a chain of six task.defer steps, begun where it is called
local function Chain()
	Note("c0")
	local Step = 0
	local function Next()
		Step += 1
		Note("c" .. Step)
		if Step < 6 then
			task.defer(Next)
		else
			Ended = true
		end
	end
	task.defer(Next)
end

-- 2. a chain from each resumption point
P.sync()
table.clear(Log)
Chain()
Show("from-resumption")
P.sync()
table.clear(Log)
task.spawn(function()
	task.wait()
	Chain()
end)
Show("from-wait")
P.sync()
table.clear(Log)
task.delay(0, Chain)
Show("from-delay")
P.sync()
table.clear(Log)
task.spawn(function()
	wait()
	Chain()
end)
Show("from-legacy-wait")
P.sync()
table.clear(Log)
delay(0, Chain)
Show("from-legacy-delay")
P.sync()
table.clear(Log)
spawn(Chain)
Show("from-legacy-spawn")
P.sync()
table.clear(Log)
task.defer(Chain)
Show("from-defer")
P.sync()
table.clear(Log)
local Event = Instance.new("BindableEvent")
Event.Event:Once(Chain)
Event:Fire()
Show("from-event")
P.sync()
table.clear(Log)
local Value = Instance.new("IntValue")
Value.Changed:Once(Chain)
Value.Value = 1
Show("from-changed")
for _, Name in { "Heartbeat", "RenderStepped", "PreRender" } do
	P.sync()
	table.clear(Log)
	RunService[Name]:Once(Chain)
	Show("from-" .. Name)
end
P.sync()
table.clear(Log)
RunService:BindToRenderStep("parity-edit-chain", 100, function()
	RunService:UnbindFromRenderStep("parity-edit-chain")
	Chain()
end)
Show("from-bindtorenderstep")

-- 3. the render step's points: a chain from a binding and from RenderStepped against that render step's RenderStepped (R) and
-- PreRender (P)
local Marking = false
local Render = {}
table.insert(Render, RunService.RenderStepped:Connect(function()
	if Marking then
		Note("R")
	end
end))
table.insert(Render, RunService.PreRender:Connect(function()
	if Marking then
		Note("P")
		Marking = false
	end
end))
P.sync()
table.clear(Log)
Marking = true
RunService:BindToRenderStep("parity-edit-marks", 100, function()
	RunService:UnbindFromRenderStep("parity-edit-marks")
	Chain()
end)
Show("bindtorenderstep-marks")
P.sync()
table.clear(Log)
Marking = true
RunService.RenderStepped:Once(Chain)
Show("renderstepped-marks")
for _, Connection in Render do
	Connection:Disconnect()
end

-- 4. deferred events: a chain of events, a handler that defers and fires, a property write from a deferred thread, a thread
-- waiting on a signal
P.sync()
table.clear(Log)
local E1, E2, E3 = Instance.new("BindableEvent"), Instance.new("BindableEvent"), Instance.new("BindableEvent")
E1.Event:Connect(function()
	Note("e1")
	E2:Fire()
end)
E2.Event:Connect(function()
	Note("e2")
	E3:Fire()
end)
E3.Event:Connect(function()
	Note("e3")
end)
Note("start")
E1:Fire()
Show("event-chain", 6)
P.sync()
table.clear(Log)
local F1, F2 = Instance.new("BindableEvent"), Instance.new("BindableEvent")
F1.Event:Connect(function()
	Note("f1")
	task.defer(Note, "f1-defer")
	F2:Fire()
end)
F2.Event:Connect(function()
	Note("f2")
end)
Note("start")
task.defer(function()
	Note("d")
	F1:Fire()
end)
F1:Fire()
Show("mixed", 6)
P.sync()
table.clear(Log)
local Counter = Instance.new("IntValue")
Counter.Changed:Connect(function(New)
	Note("changed" .. New)
	if New == 1 then
		task.defer(function()
			Note("defer-from-changed")
			Counter.Value = 2
		end)
	end
end)
Note("start")
Counter.Value = 1
Show("property", 6)
P.sync()
table.clear(Log)
local Signal = Instance.new("BindableEvent")
task.spawn(function()
	Signal.Event:Wait()
	Note("waiter")
	task.defer(Note, "waiter-defer")
end)
Signal.Event:Connect(function()
	Note("handler")
end)
Note("start")
task.defer(function()
	Note("d")
	task.spawn(Note, "spawned")
	Signal:Fire()
	Note("d-end")
end)
Show("spawn-and-wait", 6)

-- 5. timers due together, each deferring work
P.sync()
table.clear(Log)
task.spawn(function()
	task.wait()
	Note("wait-a")
	task.defer(function()
		Note("wait-a-d1")
		task.defer(Note, "wait-a-d2")
	end)
end)
task.delay(0, function()
	Note("delay-a")
	task.defer(Note, "delay-a-d1")
end)
task.spawn(function()
	task.wait()
	Note("wait-b")
	task.defer(Note, "wait-b-d1")
end)
task.delay(0, function()
	Note("delay-b")
	Ended = true
end)
Show("task-due-together")
P.sync()
table.clear(Log)
task.spawn(function()
	wait()
	Note("lwait-a")
	task.defer(function()
		Note("lwait-a-d1")
		task.defer(Note, "lwait-a-d2")
	end)
end)
delay(0, function()
	Note("ldelay-a")
	task.defer(Note, "ldelay-a-d1")
end)
task.spawn(function()
	wait()
	Note("lwait-b")
	task.defer(Note, "lwait-b-d1")
	Ended = true
end)
Show("legacy-due-together")

-- 6. a deferred handler's error: where ScriptContext.Error's handler runs
P.sync()
table.clear(Log)
local Failing = Instance.new("BindableEvent")
Failing.Event:Connect(function()
	Note("handler")
	error("parity-edit handler error")
end)
local Heard = ScriptContext.Error:Connect(function(Message)
	if string.find(Message, "parity%-edit") then
		Note("error")
		Ended = true
	end
end)
Failing:Fire()
Note("fired")
Show("handler-error")
P.sync()
table.clear(Log)
task.defer(function()
	Note("deferred")
	error("parity-edit deferred error")
end)
Show("deferred-error")
Heard:Disconnect()
Beat:Disconnect()

-- 7. a Heartbeat handler and a Heartbeat:Wait() begun at a task.wait resumption and in the pass after it: the Heartbeat each
-- first runs at (+0 that one, +1 the next)
P.sync()
local Count = 0
local Counter = RunService.Heartbeat:Connect(function()
	Count += 1
end)
local Seen = {}
task.spawn(function()
	task.wait()
	local At = Count
	RunService.Heartbeat:Once(function()
		table.insert(Seen, "resumption-handler+" .. (Count - At))
	end)
	task.spawn(function()
		RunService.Heartbeat:Wait()
		table.insert(Seen, "resumption-wait+" .. (Count - At))
	end)
	task.defer(function()
		RunService.Heartbeat:Once(function()
			table.insert(Seen, "pass-handler+" .. (Count - At))
		end)
		task.spawn(function()
			RunService.Heartbeat:Wait()
			table.insert(Seen, "pass-wait+" .. (Count - At))
		end)
	end)
end)
local Since = os.clock()
repeat
	task.wait()
until #Seen >= 4 or os.clock() - Since > 2
Counter:Disconnect()
table.sort(Seen)
print("connected-in-pass " .. table.concat(Seen, " "))

-- 8. where the tween step falls: a tween's value read by a binding (B), RenderStepped (R), PreRender (P) and Heartbeat (H)
-- handlers and its Changed handler (c), "*" where it moved since the read before, a run of one mark kept once, from its Play
-- to the third binding
P.sync()
local Number = Instance.new("NumberValue")
local Trace = {}
local Last, Binds = 0, 0
local function Read(Tag)
	if Binds > 2 then
		return
	end
	local Value = Number.Value
	local Entry = Tag .. (if Value ~= Last then "*" else "")
	Last = Value
	if Trace[#Trace] ~= Entry then
		table.insert(Trace, Entry)
	end
end
local Tracked = {
	Number.Changed:Connect(function()
		Read("c")
	end),
	RunService.RenderStepped:Connect(function()
		Read("R")
	end),
	RunService.PreRender:Connect(function()
		Read("P")
	end),
	RunService.Heartbeat:Connect(function()
		Read("H")
	end),
}
RunService:BindToRenderStep("parity-edit-tween", 100, function()
	Binds += 1
	Read("B")
end)
game:GetService("TweenService"):Create(Number, TweenInfo.new(1, Enum.EasingStyle.Linear), { Value = 1 }):Play()
Since = os.clock()
repeat
	task.wait()
until Binds > 2 or os.clock() - Since > 2
RunService:UnbindFromRenderStep("parity-edit-tween")
for _, Connection in Tracked do
	Connection:Disconnect()
end
print("tween-step " .. table.concat(Trace, " "))
