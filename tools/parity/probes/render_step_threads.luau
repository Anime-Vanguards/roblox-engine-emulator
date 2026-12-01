-- The thread a RunService:BindToRenderStep callback (a client's) and a BindToSimulation one run on, call to call: what it sees
-- above it, whether a call that returned leaves its thread for the next (and after a yield, an error, a second binding of the
-- same function, an unbind and a new bind, a task.delay of its own thread), and the memory category each call starts with.
local RunService = game:GetService("RunService")
local ScriptContext = game:GetService("ScriptContext")
local Start = debug.getmemorycategory()
local function Cat()
	local Value = debug.getmemorycategory()
	return if Value == Start then "start" else Value
end
local Log = {}
local function Note(Text)
	table.insert(Log, Text)
end
local Errors = 0
local Errs = ScriptContext.Error:Connect(function(Message)
	if string.find(Message, "parity-", 1, true) then
		Errors += 1
	else
		Note("scripterror " .. P.err(Message))
	end
end)
local function Flush(Label)
	print(Label .. ": " .. table.concat(Log, " | "))
	table.clear(Log)
end
local function Ids(List)
	local Seen, Parts = {}, {}
	for _, Thread in List do
		local Id
		for Index, Other in Seen do
			if rawequal(Other, Thread) then
				Id = Index
				break
			end
		end
		if not Id then
			table.insert(Seen, Thread)
			Id = #Seen
		end
		table.insert(Parts, tostring(Id))
	end
	return table.concat(Parts, " ")
end
local function Until(Done)
	repeat
		task.wait()
	until Done()
	task.wait()
end
-- 1. BindToSimulation: one function bound twice, the second call yields; its binder's category at each call
P.sync()
local Sims, SimCats, SimRuns = {}, {}, 0
local SimConnections = {}
local function Sim()
	SimRuns += 1
	if SimRuns > 8 then
		return
	end
	table.insert(Sims, coroutine.running())
	table.insert(SimCats, Cat())
	debug.setmemorycategory("parity-sim-inside")
	if SimRuns == 2 then
		task.wait()
	elseif SimRuns == 8 then
		for _, Connection in SimConnections do
			Connection:Disconnect()
		end
	end
end
debug.setmemorycategory("parity-sim-binder")
local SimOk, SimError = pcall(function()
	table.insert(SimConnections, RunService:BindToSimulation(Sim))
	table.insert(SimConnections, RunService:BindToSimulation(Sim))
end)
if SimOk then
	Until(function()
		return SimRuns >= 8
	end)
	Note("ids " .. Ids(Sims) .. " cats " .. table.concat(SimCats, " "))
else
	Note("bind error " .. P.err(SimError))
end
Flush("simulation")
-- 2. two BindToSimulation functions, each returning: one thread for both
P.sync()
local Two, TwoRuns, TwoConnections = {}, 0, {}
local function First()
	TwoRuns += 1
	if TwoRuns <= 6 then
		table.insert(Two, coroutine.running())
	end
end
local function Second()
	TwoRuns += 1
	if TwoRuns <= 6 then
		table.insert(Two, coroutine.running())
	end
end
table.insert(TwoConnections, RunService:BindToSimulation(First))
table.insert(TwoConnections, RunService:BindToSimulation(Second))
Until(function()
	return TwoRuns >= 6
end)
for _, Connection in TwoConnections do
	Connection:Disconnect()
end
Note("ids " .. Ids(Two))
Flush("simulation-two")
if RunService:IsClient() then
	-- 3. one binding over eight calls: the third yields (task.wait), the fifth raises; its binder's category moves before the third
	P.sync()
	local Threads, Cats = {}, {}
	local Count, First, Waited = 0, nil, nil
	local Binder
	Binder = coroutine.create(function()
		debug.setmemorycategory("parity-binder")
		RunService:BindToRenderStep("ParityThreads", 100, function(Dt)
			Count += 1
			if Count > 8 then
				return
			end
			local Me = coroutine.running()
			Threads[Count] = Me
			Cats[Count] = Cat()
			if Count == 1 then
				local S2, L2 = debug.info(2, "sl")
				local S3 = debug.info(3, "s")
				First = "yieldable=" .. tostring(coroutine.isyieldable()) .. " info2=" .. tostring(S2) .. " " .. tostring(L2) .. " info3=" .. tostring(S3) .. " dt=" .. type(Dt) .. " trace=" .. P.trace(debug.traceback())
			end
			debug.setmemorycategory("parity-inside-" .. Count)
			if Count == 2 then
				coroutine.resume(Binder)
			elseif Count == 3 then
				task.wait()
				Waited = Cat()
			elseif Count == 5 then
				error("parity-bind-error")
			elseif Count == 8 then
				RunService:UnbindFromRenderStep("ParityThreads")
			end
		end)
		coroutine.yield()
		debug.setmemorycategory("parity-binder2")
		coroutine.yield()
	end)
	coroutine.resume(Binder)
	Until(function()
		return Count >= 8 and Waited ~= nil
	end)
	local Status = {}
	for _, Thread in Threads do
		table.insert(Status, coroutine.status(Thread))
	end
	Note("first " .. First)
	Note("cats " .. table.concat(Cats, " "))
	Note("waited " .. Waited .. " errors " .. Errors)
	Note("ids " .. Ids(Threads))
	Note("status " .. table.concat(Status, " "))
	Note("resume-first " .. tostring((coroutine.resume(Threads[1]))))
	Flush("bind")
	-- 4. one function bound twice, then unbound and bound again
	P.sync()
	local Shared, Runs = {}, 0
	local Phase = 1
	local function Twice()
		Runs += 1
		if Runs > 6 then
			return
		end
		table.insert(Shared, coroutine.running())
		if Runs == 4 then
			RunService:UnbindFromRenderStep("ParityShared1")
			RunService:UnbindFromRenderStep("ParityShared2")
			Phase = 2
		elseif Runs == 6 then
			RunService:UnbindFromRenderStep("ParityShared1")
			Phase = 3
		end
	end
	RunService:BindToRenderStep("ParityShared1", 200, Twice)
	RunService:BindToRenderStep("ParityShared2", 201, Twice)
	Until(function()
		return Phase == 2
	end)
	RunService:BindToRenderStep("ParityShared1", 200, Twice)
	Until(function()
		return Phase == 3
	end)
	Note("ids " .. Ids(Shared))
	Flush("shared")
	-- 5. one function bound by two threads of categories of their own
	P.sync()
	local Both, BothCats, BothRuns = {}, {}, 0
	local function ByTwo()
		BothRuns += 1
		if BothRuns > 4 then
			return
		end
		table.insert(Both, coroutine.running())
		table.insert(BothCats, Cat())
		debug.setmemorycategory("parity-both-inside")
		if BothRuns == 4 then
			RunService:UnbindFromRenderStep("ParityX")
			RunService:UnbindFromRenderStep("ParityY")
		end
	end
	coroutine.resume(coroutine.create(function()
		debug.setmemorycategory("parity-bx")
		RunService:BindToRenderStep("ParityX", 300, ByTwo)
	end))
	coroutine.resume(coroutine.create(function()
		debug.setmemorycategory("parity-by")
		RunService:BindToRenderStep("ParityY", 301, ByTwo)
	end))
	Until(function()
		return BothRuns >= 4
	end)
	Note("ids " .. Ids(Both) .. " cats " .. table.concat(BothCats, " "))
	Flush("binders")
end
if RunService:IsClient() then
	-- 6. two render-step functions, each returning: one thread for both; a BindableFunction's new callback has its own, a new
	-- binding's function later the same
	P.sync()
	local Pooled, PoolRuns = {}, 0
	local function A()
		PoolRuns += 1
		if PoolRuns <= 6 then
			table.insert(Pooled, coroutine.running())
		end
		if PoolRuns == 6 then
			RunService:UnbindFromRenderStep("ParityA")
			RunService:UnbindFromRenderStep("ParityB")
		end
	end
	RunService:BindToRenderStep("ParityA", 1, A)
	RunService:BindToRenderStep("ParityB", 2, function()
		PoolRuns += 1
		if PoolRuns <= 6 then
			table.insert(Pooled, coroutine.running())
		end
		if PoolRuns == 6 then
			RunService:UnbindFromRenderStep("ParityA")
			RunService:UnbindFromRenderStep("ParityB")
		end
	end)
	Until(function()
		return PoolRuns >= 6
	end)
	local G = Instance.new("BindableFunction")
	G.OnInvoke = function()
		return coroutine.running()
	end
	local Callback = G:Invoke()
	local Later
	RunService:BindToRenderStep("ParityC", 1, function()
		if not Later then
			Later = coroutine.running()
			RunService:UnbindFromRenderStep("ParityC")
		end
	end)
	Until(function()
		return Later ~= nil
	end)
	Note("ids " .. Ids(Pooled) .. " callback-as-A " .. tostring(rawequal(Callback, Pooled[1])) .. " new-binding-as-A " .. tostring(rawequal(Later, Pooled[1])))
	Flush("two-functions")
	-- 7. a render-step function and a simulation function, each returning: the same thread (their first four and two calls)
	P.sync()
	local Rs, Ss = {}, {}
	local SimConnection
	RunService:BindToRenderStep("ParityR", 1, function()
		if #Rs < 4 then
			table.insert(Rs, coroutine.running())
		elseif #Ss >= 2 then
			RunService:UnbindFromRenderStep("ParityR")
		end
	end)
	SimConnection = RunService:BindToSimulation(function()
		if #Ss < 2 then
			table.insert(Ss, coroutine.running())
		elseif #Rs >= 4 then
			SimConnection:Disconnect()
		end
	end)
	Until(function()
		return #Rs >= 4 and #Ss >= 2
	end)
	task.wait()
	RunService:UnbindFromRenderStep("ParityR")
	SimConnection:Disconnect()
	Note("render " .. Ids(Rs) .. " simulation " .. Ids(Ss) .. " shared " .. tostring(rawequal(Rs[1], Ss[1])))
	Flush("render-and-simulation")
end
if RunService:IsClient() then
	-- 8. a call's task.delay of its own thread: the next call reuses the thread, and its task.wait refuses
	P.sync()
	local Delayed, DelayRuns, Second = {}, 0, nil
	RunService:BindToRenderStep("ParityDelay", 100, function()
		DelayRuns += 1
		if DelayRuns > 3 then
			return
		end
		local Me = coroutine.running()
		table.insert(Delayed, Me)
		if DelayRuns == 1 then
			task.delay(0.1, Me)
		elseif DelayRuns == 2 then
			local Got = table.pack(pcall(task.wait, 0.3))
			Second = "ok=" .. tostring(Got[1]) .. " " .. (if type(Got[2]) == "string" then Got[2] else type(Got[2]))
		elseif DelayRuns == 3 then
			RunService:UnbindFromRenderStep("ParityDelay")
		end
	end)
	Until(function()
		return DelayRuns >= 3
	end)
	task.wait(0.3)
	Note("ids " .. Ids(Delayed) .. " second " .. Second)
	Flush("delay")
end
Errs:Disconnect()
