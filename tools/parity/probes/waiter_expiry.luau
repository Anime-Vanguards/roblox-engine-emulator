-- Where Debris lifetimes and WaitForChild waits end. Debris and WaitForChild's timeouts come due at one engine step right after the
-- task.wait / task.delay resumptions and before their deferred pass (Debris items by their due time), a lifetime of 0 or less at the
-- next step. A WaitForChild ends when a child takes the name (coming in with it, or renamed while a child: the child it had then is
-- the answer) or at that step, and its thread resumes at the next wait / delay / spawn resumptions, first there. A timeout of 0 or
-- less raises. Lines leave out the render step, whose cadence a client keeps apart (roblox-sim 0.747, client and server alike).
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
P.sync()
local Log = {}
local Frame = 0
local Recording = false
local Arm = {}
local Watch = {}
local function Mark(Point)
	local Kept = {}
	for _, Item in Watch do
		if Item.Parent == nil then
			table.insert(Log, Item.Name .. "-gone")
		else
			table.insert(Kept, Item)
		end
	end
	Watch = Kept
	if Recording then
		table.insert(Log, Point)
	end
end
local function Fire(Point)
	local Do = Arm[Point]
	if Do then
		Arm[Point] = nil
		Do(Point)
	end
end
local Connections = {
	RunService.PreAnimation:Connect(function()
		Frame += 1
		Mark("PA")
		Fire("PA")
	end),
	RunService.PostSimulation:Connect(function()
		Fire("PoS")
	end),
	RunService.Heartbeat:Connect(function()
		Mark("HB")
		Fire("HB")
		local Do = Arm.HBd
		if Do then
			Arm.HBd = nil
			task.defer(Do, "HBd")
		end
	end),
}
if RunService:IsClient() then
	table.insert(Connections, RunService.RenderStepped:Connect(function()
		Fire("RS")
	end))
end
local Parent
local function NewFolder(Name, Under)
	local Folder = Instance.new("Folder")
	Folder.Name = Name
	Folder.Parent = Under
	return Folder
end
local function Begin()
	Log = {}
	Arm = {}
	Watch = {}
	Parent = NewFolder("WaiterParent", workspace)
	RunService.Heartbeat:Wait()
	Recording = true
end
-- the log from its first `From` mark to its `Count`th PreAnimation after that
local function Finish(Seconds, From, Count)
	task.wait(Seconds)
	Recording = false
	Parent:Destroy()
	local Parts, On, Seen = {}, From == nil, 0
	for _, Entry in Log do
		On = On or Entry == From
		if On then
			table.insert(Parts, Entry)
			if Entry == "PA" then
				Seen += 1
				if Seen == Count then
					break
				end
			end
		end
	end
	return table.concat(Parts, " ")
end
local function Result(Child)
	if Child == nil then
		return "nil"
	end
	return Child.Name .. (if Child.Parent == Parent then "" else "(moved)")
end
local D = 3.5 / 60

-- 1. a task.delay, Debris items, timeouts and legacy waits of one length, called together
Begin()
local A, B = NewFolder("A", workspace), NewFolder("B", workspace)
Watch = { A, B }
task.delay(D, function()
	Mark("delay1")
	task.defer(Mark, "delay1-deferred")
end)
delay(D, function()
	Mark("legacy1")
end)
task.spawn(function()
	Mark("timeout1=" .. Result(Parent:WaitForChild("Missing", D)))
	task.defer(Mark, "timeout1-deferred")
end)
Debris:AddItem(A, D)
task.spawn(function()
	Mark("timeout2=" .. Result(Parent:WaitForChild("Missing", D)))
end)
Debris:AddItem(B, D)
task.delay(D, function()
	Mark("delay2")
end)
delay(D + 1 / 60, function()
	Mark("legacy-next")
end)
print("together | " .. Finish(D + 0.1, "legacy1", 3))

-- 2. a child added beside a timeout of the same length
for _, How in { "delay-before", "delay-after", "delay-deferred", "PostSimulation", "Heartbeat", "Heartbeat-deferred", "legacy", "PreAnimation-next" } do
	Begin()
	local function Add(At)
		Mark("add@" .. At)
		NewFolder("Child", Parent)
	end
	local function Then(Point)
		return function()
			Mark("delay")
			Arm[Point] = Add
		end
	end
	if How == "delay-before" then
		task.delay(D, function() Mark("delay") Add("delay") end)
	elseif How == "delay-deferred" then
		task.delay(D, function() Mark("delay") task.defer(Add, "delay-deferred") end)
	elseif How == "PostSimulation" then
		task.delay(D, function() Mark("delay") end)
		task.delay(D - 1 / 60, function() Arm.PoS = Add end)
	elseif How == "Heartbeat" then
		task.delay(D, Then("HB"))
	elseif How == "Heartbeat-deferred" then
		task.delay(D, Then("HBd"))
	elseif How == "legacy" then
		task.delay(D, function() Mark("delay") end)
		delay(D, function() Add("legacy") end)
	elseif How == "PreAnimation-next" then
		task.delay(D, Then("PA"))
	end
	local Got = "none"
	task.spawn(function()
		Got = Result(Parent:WaitForChild("Child", D))
	end)
	if How == "delay-after" then
		task.delay(D, function() Mark("delay") Add("delay") end)
	end
	Finish(D + 0.1)
	print("beside a timeout, added at " .. How .. ": " .. Got)
end

-- 3. a child that comes in, or a name that changes, a frame on: where the waits resume
local Points = { "PreAnimation", "PostSimulation", "delay", "delay-deferred", "Heartbeat", "Heartbeat-deferred", "legacy" }
if RunService:IsClient() then
	table.insert(Points, "RenderStepped")
end
for _, How in Points do
	Begin()
	task.spawn(function()
		Mark("wait=" .. Result(Parent:WaitForChild("Child", 1)))
	end)
	local function Add()
		Mark("add@" .. How)
		NewFolder("Child", Parent)
	end
	Arm.PA = function()
		if How == "PreAnimation" then
			Add()
		elseif How == "PostSimulation" then
			Arm.PoS = Add
		elseif How == "delay" then
			task.delay(0, Add)
		elseif How == "delay-deferred" then
			task.delay(0, function() task.defer(Add) end)
		elseif How == "Heartbeat" then
			Arm.HB = Add
		elseif How == "Heartbeat-deferred" then
			Arm.HBd = Add
		elseif How == "legacy" then
			delay(0, Add)
		elseif How == "RenderStepped" then
			Arm.RS = Add
		end
	end
	print("added at " .. How .. " | " .. Finish(0.15, "add@" .. How, 2))
end
for _, How in { "rename", "rename-and-move", "add-then-remove", "add-then-rename", "add-as-other-then-rename", "two-waits", "handlers" } do
	Begin()
	local Kid = NewFolder(if How == "rename" then "Other" else "Elsewhere", if How == "rename" then Parent else workspace)
	if How == "handlers" then
		Parent.ChildAdded:Connect(function(C) Mark("handler1:" .. C.Name) end)
	end
	task.spawn(function()
		Mark("wait=" .. Result(Parent:WaitForChild("Child", 0.5)))
		task.defer(Mark, "wait-deferred")
	end)
	if How == "two-waits" then
		task.spawn(function()
			Mark("wait2=" .. Result(Parent:WaitForChild("Child", 0.5)))
		end)
	elseif How == "handlers" then
		Parent.ChildAdded:Connect(function(C) Mark("handler2:" .. C.Name) end)
	end
	Arm.HB = function()
		Mark("act")
		task.defer(Mark, "before")
		if How == "rename" then
			Kid.Name = "Child"
		elseif How == "rename-and-move" then
			Kid.Name = "Child"
			Kid.Parent = Parent
		elseif How == "add-as-other-then-rename" then
			Kid.Name = "Other"
			Kid.Parent = Parent
			Kid.Name = "Child"
		else
			Kid.Name = "Child"
			Kid.Parent = Parent
			if How == "add-then-remove" then
				Kid.Parent = nil
			elseif How == "add-then-rename" then
				Kid.Name = "Other"
			end
		end
		task.defer(Mark, "after")
	end
	print(How .. " | " .. Finish(0.6, "act", 1))
	Kid:Destroy()
end

-- 4. timeouts: 0 or less raises; a tiny one ends at the next frame's step; one that is no number is none
for _, Case in { { "0", 0 }, { "-1", -1 }, { "nan", 0 / 0 }, { "tiny", 1e-9 }, { "huge", math.huge }, { "string", "0.05" } } do
	Begin()
	local Got = "waiting"
	task.spawn(function()
		local Ok, Child = pcall(function()
			return Parent:WaitForChild("Child", Case[2])
		end)
		Got = if Ok then Result(Child) else "error " .. P.err(Child)
		Mark("ended")
	end)
	Mark("called")
	local Timed = Finish(0.2, "called", 3)
	print("timeout " .. Case[1] .. ": " .. Got .. (if Got == "nil" then " | " .. Timed else ""))
end
Parent = NewFolder("WaiterParent", workspace)
NewFolder("Child", Parent)
for _, Timeout in { 0, -1 } do
	local Ok, Got = pcall(function()
		return Result(Parent:WaitForChild("Child", Timeout))
	end)
	print("an existing child, timeout " .. Timeout .. ": " .. (if Ok then Got else "error " .. P.err(Got)))
end
Parent:Destroy()

-- 5. Debris: a lifetime of 0 or less goes at the next step, never in the call; items go by their due time
for _, Point in { "call", "PostSimulation", "delay", "delay-deferred", "Heartbeat" } do
	Begin()
	local Item = NewFolder("Item", workspace)
	local function Go()
		Mark("add@" .. Point)
		table.insert(Watch, Item)
		Debris:AddItem(Item, if Point == "call" then -1 else 0)
		if Item.Parent == nil then
			Mark("in-call")
		end
	end
	if Point == "call" then
		Go()
	end
	Arm.PA = function()
		if Point == "PostSimulation" then
			Arm.PoS = Go
		elseif Point == "delay" then
			task.delay(0, Go)
		elseif Point == "delay-deferred" then
			task.delay(0, function() task.defer(Go) end)
		elseif Point == "Heartbeat" then
			Arm.HB = Go
		end
	end
	print("lifetime 0 from " .. Point .. " | " .. Finish(0.1, "add@" .. Point, 2))
end
Begin()
for _, Item in { { "First", D }, { "Second", D - 0.004 }, { "Third", D } } do
	local Folder = NewFolder(Item[1], workspace)
	Folder.Destroying:Connect(function()
		Mark(Item[1] .. "-destroying")
	end)
	Debris:AddItem(Folder, Item[2])
end
task.delay(D, Mark, "delay")
print("debris order | " .. Finish(D + 0.1, "delay", 1))
for _, Connection in Connections do
	Connection:Disconnect()
end
