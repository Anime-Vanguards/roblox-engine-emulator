-- Where the deferred work of a thread a signal's Wait() resumed runs, against the same fire's handlers (one connected before
-- the waiters, one after), a second waiter and a task.wait thread: each of RunService's frame events, a property's Changed
-- (an engine event, deferred) and a BindableEvent. Each party notes itself, fires a BindableEvent (its handler notes
-- ev-<party>) and defers a thread (<party>-d).
local RunService = game:GetService("RunService")
P.sync()
local Log = {}
local function Note(Text)
	table.insert(Log, Text)
end
local Event = Instance.new("BindableEvent")
Event.Event:Connect(function(Tag)
	Note("ev-" .. Tag)
end)
local Acted = 0
local function Act(Tag)
	Acted += 1
	Note(Tag)
	Event:Fire(Tag)
	task.defer(Note, Tag .. "-d")
end
-- (until the case's parties have acted, then two frames for what they deferred)
local function Show(Label, Parties)
	local Frames = 0
	repeat
		task.wait()
		Frames += 1
	until Acted >= Parties or Frames >= 120
	task.wait()
	task.wait()
	print(Label .. " " .. table.concat(Log, " "))
end
local function Begin()
	P.sync()
	table.clear(Log)
	Acted = 0
end
-- the parties of one signal's fire: a handler, two waiters, a handler connected after them
local function Parties(Signal)
	Signal:Once(function()
		Act("old")
	end)
	for _, Tag in { "wa", "wb" } do
		task.spawn(function()
			Signal:Wait()
			Act(Tag)
		end)
	end
	Signal:Once(function()
		Act("new")
	end)
end

-- 1. each frame event
local Events = { "PreAnimation", "Stepped", "PreSimulation", "PostSimulation", "Heartbeat" }
if RunService:IsClient() then
	table.insert(Events, 1, "PreRender")
	table.insert(Events, 1, "RenderStepped")
end
for _, Name in Events do
	Begin()
	Parties(RunService[Name])
	Show(Name, 4)
end

-- 2. Heartbeat's parties beside a task.wait thread of the same frame (both begun at the Heartbeat before)
Begin()
RunService.Heartbeat:Once(function()
	Parties(RunService.Heartbeat)
	task.spawn(function()
		task.wait()
		Act("tw")
	end)
end)
Show("Heartbeat-and-task.wait", 5)

-- 3. a property a Heartbeat waiter writes: its Changed handler against the Heartbeat handler connected before the waiter
Begin()
local Value = Instance.new("IntValue")
Value.Changed:Connect(function(New)
	Note("changed" .. New)
end)
RunService.Heartbeat:Once(function()
	Note("old")
end)
task.spawn(function()
	RunService.Heartbeat:Wait()
	Note("wait")
	Value.Value = 1
	Acted += 1
end)
Show("Heartbeat-write", 1)

-- 4. an engine event's Wait (a property's Changed) and a BindableEvent's
Begin()
local Watched = Instance.new("IntValue")
Parties(Watched.Changed)
Watched.Value = 1
Note("set")
Show("Changed", 4)
Begin()
local Bindable = Instance.new("BindableEvent")
Parties(Bindable.Event)
Bindable:Fire()
Note("fired")
Show("BindableEvent", 4)
