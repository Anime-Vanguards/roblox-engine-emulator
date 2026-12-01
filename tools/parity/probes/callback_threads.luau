-- A BindableFunction's callback that yields and is resumed by a script (coroutine.resume, task.spawn, task.defer), what its invoker
-- gets and when; and whether a callback's or a handler's thread that a run left work queued on (task.delay or task.defer of itself)
-- or changed (setfenv(0)) goes to the next run, what the queued resumption then does, task.delay's and task.defer's refusal of
-- arguments for a thread that is not suspended, and which runs keep their thread when a run replaces the callback.
local LogService = game:GetService("LogService")
local ScriptContext = game:GetService("ScriptContext")
local Log = {}
local function Note(Text)
	table.insert(Log, Text)
end
local Out = LogService.MessageOut:Connect(function(Message, Kind)
	if string.find(Message, "parity-", 1, true) or string.find(Message, "coroutine", 1, true) then
		Note("out " .. Kind.Name .. " " .. P.err((string.gsub(Message, "\n", " / "))))
	end
end)
local Errs = ScriptContext.Error:Connect(function(Message)
	Note("scripterror " .. P.err(Message))
end)
local function Flush(Label)
	print(Label .. ": " .. table.concat(Log, " | "))
	table.clear(Log)
end
local function Show(...)
	local Count = select("#", ...)
	local Parts = {}
	for Index = 1, Count do
		local Value = select(Index, ...)
		local Kind = type(Value)
		if Kind == "thread" or Kind == "table" or Kind == "function" or Kind == "userdata" then
			table.insert(Parts, Kind)
		elseif Kind == "number" then
			table.insert(Parts, "num")
		else
			table.insert(Parts, P.err(tostring(Value)))
		end
	end
	return Count .. ":" .. table.concat(Parts, ",")
end
local function Bucket(Seconds)
	return tostring(math.floor(Seconds * 10 + 0.5) / 10)
end
-- thread ids by first appearance: "1 1 2" = the second run reused the first's thread, the third a new one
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

-- 1. A callback that yields (coroutine.yield, or task.wait for "early"), resumed by `Resume(Thread)` from the probe's thread
local F = Instance.new("BindableFunction")
local Saved, Prev
F.OnInvoke = function(Tag)
	local Me = coroutine.running()
	if Tag == "plain" then
		Note("plain reuse=" .. tostring(rawequal(Me, Prev)))
		return "plain"
	end
	Saved = Me
	local Back
	if Tag == "early" then
		Back = Show(task.wait(0.3))
	else
		Back = Show(coroutine.yield("parity-yielded-" .. Tag))
	end
	Note(Tag .. " callback-back " .. Back)
	if Tag == "err" or Tag == "spawnerr" then
		error("parity-late-error")
	elseif Tag == "wait" then
		task.wait()
		Note(Tag .. " callback-waited")
	end
	return "ret-" .. Tag
end
local function Run(Tag, Resume)
	P.sync()
	Saved = nil
	local Invoker = task.spawn(function()
		local Got = Show(pcall(F.Invoke, F, Tag))
		Note(Tag .. " invoker-got " .. Got)
	end)
	Note(Tag .. " started invoker=" .. coroutine.status(Invoker) .. " callback=" .. coroutine.status(Saved))
	task.defer(Note, Tag .. " deferred-before")
	Resume(Saved)
	Note(Tag .. " resumed invoker=" .. coroutine.status(Invoker) .. " callback=" .. coroutine.status(Saved))
	task.defer(Note, Tag .. " deferred-after")
	task.wait()
	Note(Tag .. " frame1 invoker=" .. coroutine.status(Invoker))
	task.wait(0.45)
	Note(Tag .. " later invoker=" .. coroutine.status(Invoker) .. " callback=" .. coroutine.status(Saved))
	Prev = Saved
	F:Invoke("plain")
	Flush("resume " .. Tag)
end
Run("native", function(Thread)
	Note("native resume-> " .. Show(coroutine.resume(Thread, "x")))
end)
Run("spawn", function(Thread)
	task.spawn(Thread, "x")
	Note("spawn done")
end)
-- (where the invoker goes on against work a deferred job queues before it, and work queued after)
Run("spawn2", function(Thread)
	task.defer(function()
		Note("spawn2 job")
		task.defer(Note, "spawn2 job-child")
	end)
	task.spawn(Thread, "x")
	Note("spawn2 status " .. coroutine.status(Thread))
end)
Run("spawnerr", function(Thread)
	task.spawn(Thread, "x")
end)
Run("defer", function(Thread)
	task.defer(Thread, "x")
end)
Run("err", function(Thread)
	Note("err resume-> " .. Show(coroutine.resume(Thread, "x")))
end)
Run("wait", function(Thread)
	Note("wait resume-> " .. Show(coroutine.resume(Thread, "x")))
end)
Run("close", function(Thread)
	Note("close -> " .. Show(coroutine.close(Thread)))
end)
Run("cancel", function(Thread)
	Note("cancel -> " .. Show(pcall(task.cancel, Thread)))
end)
Run("early", function(Thread)
	Note("early resume-> " .. Show(coroutine.resume(Thread, "x")))
end)
Run("nested", function(Thread)
	local G = Instance.new("BindableFunction")
	G.OnInvoke = function()
		return Show(coroutine.resume(Thread, "x"))
	end
	Note("nested resume-> " .. G:Invoke())
end)
Run("wrapped", function(Thread)
	Note("wrapped resume-> " .. coroutine.wrap(function()
		return Show(coroutine.resume(Thread, "x"))
	end)())
end)

-- 2. task.delay of its own thread, then return; b 0.1 s later waits 0.5 s
local Threads = {}
local function Waiting(Tag, Seconds)
	local Start = time()
	local Got = Show(pcall(task.wait, Seconds))
	return Tag .. " " .. Got .. " after " .. Bucket(time() - Start)
end
P.sync()
local F1 = Instance.new("BindableFunction")
F1.OnInvoke = function(Tag)
	local Me = coroutine.running()
	table.insert(Threads, Me)
	if Tag == "a" then
		task.delay(0.3, Me)
		return "a"
	elseif Tag == "b" then
		return Waiting("b", 0.5)
	end
	return Tag
end
Note("a=" .. tostring(F1:Invoke("a")))
task.wait(0.1)
Note("b=" .. tostring(F1:Invoke("b")))
Note("c=" .. tostring(F1:Invoke("c")))
task.wait(0.6)
Note("d=" .. tostring(F1:Invoke("d")))
Note("ids " .. Ids(Threads))
Flush("delay-wait")
table.clear(Threads)
-- 3. task.delay of its own thread, then return; b at once returns, the delay comes due between runs
P.sync()
local F2 = Instance.new("BindableFunction")
F2.OnInvoke = function(Tag)
	table.insert(Threads, coroutine.running())
	if Tag == "a" then
		task.delay(0.2, coroutine.running())
	end
	return Tag
end
F2:Invoke("a")
F2:Invoke("b")
local Status2 = coroutine.status(Threads[2])
task.wait(0.4)
F2:Invoke("c")
Note("ids " .. Ids(Threads) .. " status-b=" .. Status2 .. " status-after=" .. coroutine.status(Threads[2]))
Flush("delay-between")
table.clear(Threads)
-- 4. task.delay and task.defer given arguments for a running, a normal and a dead thread (each check on a fresh thread)
P.sync()
for _, Kind in { "delay", "defer" } do
	local function Queue(Thread)
		if Kind == "delay" then
			return P.try(task.delay, 5, Thread, "x")
		end
		return P.try(task.defer, Thread, "x")
	end
	local Running = Instance.new("BindableFunction")
	Running.OnInvoke = function()
		return Queue(coroutine.running())
	end
	Note("running " .. Kind .. "-args " .. Running:Invoke())
	local Normal = Instance.new("BindableFunction")
	local Outer
	Normal.OnInvoke = function()
		return Queue(Outer)
	end
	-- (a throwaway thread invokes, so a queue a check takes resumes nothing the probe needs)
	Outer = coroutine.create(function()
		Note("normal " .. Kind .. "-args " .. Normal:Invoke())
	end)
	coroutine.resume(Outer)
	local Dead = coroutine.create(function() end)
	coroutine.resume(Dead)
	Note("dead " .. Kind .. "-args " .. Queue(Dead))
end
task.wait(0.1)
Flush("args")
-- 5. task.delay of its own thread, then return; b at once coroutine.yields: the delay resumes b, and its invoker gets b's answer
P.sync()
local F3 = Instance.new("BindableFunction")
F3.OnInvoke = function(Tag)
	local Me = coroutine.running()
	table.insert(Threads, Me)
	if Tag == "a" then
		task.delay(0.2, Me)
		return "a"
	elseif Tag == "b" then
		local Start = time()
		local Back = Show(coroutine.yield())
		return "b back " .. Back .. " after " .. Bucket(time() - Start)
	end
	return Tag
end
F3:Invoke("a")
local Got3 = "none"
task.spawn(function()
	Got3 = tostring(F3:Invoke("b"))
end)
task.wait(0.4)
Note("b=" .. Got3 .. " ids " .. Ids(Threads))
Flush("delay-yield")
table.clear(Threads)
-- 6. task.defer of its own thread, then return; b at once waits 0.2 s
P.sync()
local F4 = Instance.new("BindableFunction")
F4.OnInvoke = function(Tag)
	local Me = coroutine.running()
	table.insert(Threads, Me)
	if Tag == "a" then
		task.defer(Me)
		return "a"
	elseif Tag == "b" then
		return Waiting("b", 0.2)
	end
	return Tag
end
F4:Invoke("a")
Note("b=" .. tostring(F4:Invoke("b")))
task.wait(0.3)
Note("c=" .. tostring(F4:Invoke("c")))
Note("ids " .. Ids(Threads))
Flush("defer-wait")
table.clear(Threads)
-- 7. setfenv(0) in a run, then return; the next run reads its globals
P.sync()
local F5 = Instance.new("BindableFunction")
F5.OnInvoke = function(Tag)
	table.insert(Threads, coroutine.running())
	local Seen = tostring(rawget(getfenv(0), "ParityMark"))
	if Tag == "a" then
		setfenv(0, setmetatable({ ParityMark = "a" }, { __index = getfenv(0) }))
	end
	return Tag .. ":" .. Seen
end
Note(F5:Invoke("a") .. " " .. F5:Invoke("b") .. " " .. F5:Invoke("c"))
Note("ids " .. Ids(Threads))
Flush("setfenv")
table.clear(Threads)
-- 8. a signal's handler: task.delay of its own thread, then return; b 0.1 s later waits 0.5 s
P.sync()
local E1 = Instance.new("BindableEvent")
E1.Event:Connect(function(Tag)
	local Me = coroutine.running()
	table.insert(Threads, Me)
	if Tag == "a" then
		task.delay(0.3, Me)
	elseif Tag == "b" then
		Note(Waiting("b", 0.5))
	end
end)
E1:Fire("a")
task.wait(0.1)
E1:Fire("b")
task.wait(0.8)
E1:Fire("c")
task.wait()
Note("ids " .. Ids(Threads))
Flush("handler-delay")
table.clear(Threads)
-- 9. a signal's handler: setfenv(0), then return
P.sync()
local E2 = Instance.new("BindableEvent")
E2.Event:Connect(function(Tag)
	table.insert(Threads, coroutine.running())
	Note(Tag .. ":" .. tostring(rawget(getfenv(0), "ParityMark")))
	if Tag == "a" then
		setfenv(0, setmetatable({ ParityMark = "a" }, { __index = getfenv(0) }))
	end
end)
E2:Fire("a")
task.wait()
E2:Fire("b")
task.wait()
Note("ids " .. Ids(Threads))
Flush("handler-setfenv")
table.clear(Threads)
-- 10. a BindableFunction whose callback a run replaces (and sets back, or sets again), or one set again outside a run
P.sync()
local G = Instance.new("BindableFunction")
local Tags = {}
local Main, Other
Other = function(Tag)
	table.insert(Threads, coroutine.running())
	table.insert(Tags, "o:" .. Tag)
	return Tag
end
Main = function(Tag)
	table.insert(Threads, coroutine.running())
	table.insert(Tags, Tag)
	if Tag == "replace" then
		G.OnInvoke = Other
	elseif Tag == "swap" then
		G.OnInvoke = Other
		G.OnInvoke = Main
	elseif Tag == "same" then
		G.OnInvoke = Main
	elseif Tag == "nil" then
		G.OnInvoke = nil
	end
	return Tag
end
G.OnInvoke = Main
G:Invoke("a")
G:Invoke("b")
G:Invoke("replace")
G:Invoke("o1")
G.OnInvoke = Main
G:Invoke("c")
G:Invoke("d")
G:Invoke("swap")
G:Invoke("e")
G:Invoke("same")
G:Invoke("f")
G.OnInvoke = Main
G:Invoke("g")
G:Invoke("nil")
G.OnInvoke = Main
G:Invoke("h")
G:Invoke("i")
Note("tags " .. table.concat(Tags, " "))
Note("ids " .. Ids(Threads))
Flush("replace")
table.clear(Threads)
-- 11. one function on two BindableFunctions, the second's set from a run of the first's
P.sync()
local H1, H2 = Instance.new("BindableFunction"), Instance.new("BindableFunction")
local function Both(Tag)
	table.insert(Threads, coroutine.running())
	if Tag == "set" then
		H2.OnInvoke = Both
	end
	return Tag
end
H1.OnInvoke = Both
H1:Invoke("a")
H1:Invoke("set")
H1:Invoke("b")
H2:Invoke("c")
H2:Invoke("d")
Note("ids " .. Ids(Threads))
Flush("second")
table.clear(Threads)
-- 12. the state a queued resumption leaves on a thread that cannot run when it comes due (task.defer clears it, task.delay does
-- not), and a callback's thread its own task.delay came due on while it was idle, reused after
P.sync()
local function Ended()
	local Thread = coroutine.create(function() end)
	coroutine.resume(Thread)
	return Thread
end
local D1, D2, D3 = Ended(), Ended(), Ended()
task.defer(D1)
task.delay(0, D2)
task.delay(5, D3)
task.cancel(D3)
task.wait(0.1)
Note("deferred " .. P.try(task.spawn, D1) .. " | delayed " .. P.try(task.spawn, D2) .. " | cancelled " .. P.try(task.spawn, D3))
local Later = Instance.new("BindableFunction")
Later.OnInvoke = function(Tag)
	table.insert(Threads, coroutine.running())
	if Tag == "a" then
		task.delay(0.05, coroutine.running())
	elseif Tag == "b" then
		return P.try(task.wait)
	end
	return Tag
end
Later:Invoke("a")
task.wait(0.2)
Note("b " .. Later:Invoke("b") .. " ids " .. Ids(Threads))
Flush("refused-states")
table.clear(Threads)
Out:Disconnect()
Errs:Disconnect()
