-- parity: context=edit capture=studio
-- LogService.MessageOut and ScriptContext.Error in Studio's edit session, as a plugin's code gets them (captured by a local
-- plugin in a Studio edit session, script identity 5, by hand: README.md; r-engine runs it in its edit run context): when a logged
-- line reaches their handlers (against Heartbeat, deferred work and the logging call itself), with what text and MessageType,
-- how an error and its stack are logged, ScriptContext.Error's three arguments, and what GetLogHistory keeps of each case.
-- The probe logs through the environment's own print, warn and error: the harnesses that run it shadow print with a collector,
-- and only the real ones reach LogService. (Its lines are where the capture had them: an error's line number is compared, so
-- a change above the cases must keep every line below where it is.)
local RunService = game:GetService("RunService")
local LogService = game:GetService("LogService")
local ScriptContext = game:GetService("ScriptContext")
local Env = getfenv(1)
local RealPrint, RealWarn = Env.print, Env.warn
P.sync()

local Log = {}
local function Mark(Text)
	table.insert(Log, Text)
end
local Marks = {}
for _, Name in { "PreAnimation", "PreSimulation", "PostSimulation", "Heartbeat" } do
	table.insert(Marks, RunService[Name]:Connect(function()
		Mark("|" .. string.sub(Name, 1, 4))
	end))
end
-- the probe's own chunk name and lines made comparable, wherever they appear ("<chunk>:<n>:" as P.err writes it, "Script
-- '<chunk>', Line <n>" and "<chunk>, line <n>" as "<probe>" and the line in the probe)
local Escaped = string.gsub(P.chunk(), "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
local function Normal(Text)
	Text = P.err(tostring(Text))
	Text = string.gsub(Text, Escaped .. "([^%d\n]-)(%d+)", function(Between, Line)
		return "<probe>" .. Between .. "@" .. (tonumber(Line) - P.base)
	end)
	Text = string.gsub(Text, Escaped, "<probe>")
	return (string.gsub(Text, "0x%x+", "ADDR"))
end
local function Lines(Text)
	return table.concat(string.split(Normal(Text), "\n"), " / ")
end
local function Who(Script)
	if Script == nil then
		return "nil"
	elseif typeof(Script) == "Instance" then
		-- (Studio's edit session passes the Script the erring thread was started from, the plugin's own, where a harness runs
		-- the probe from a module of its own: which instance it is is not compared)
		return "Instance"
	end
	return typeof(Script)
end
-- while CaptureAll is set every line is kept (an error's stack lines and a value that is no string carry no marker)
local CaptureAll = false
local function Kept(Message)
	return CaptureAll or string.find(tostring(Message), "parity%-log") ~= nil
end
local Listener = LogService.MessageOut:Connect(function(Message, Kind, ...)
	if Kept(Message) then
		-- (MessageOut's third argument: an empty table for a line no LogService method logged; anything else is written out)
		local Count, Context = select("#", ...), ...
		local Extra = if Count == 1 and type(Context) == "table" and next(Context) == nil then "" else " args=" .. (Count + 2) .. ":" .. typeof(Context)
		Mark("out(" .. Kind.Name .. ":" .. Lines(Message) .. Extra .. ")")
	end
end)
local ErrorListener = ScriptContext.Error:Connect(function(Message, Trace, Script)
	if Kept(Message) then
		Mark("error(" .. Lines(Message) .. ";" .. Lines(Trace) .. ";" .. Who(Script) .. ")")
	end
end)
local function History()
	local Got, Entries = pcall(LogService.GetLogHistory, LogService)
	return if Got and type(Entries) == "table" then Entries else {}
end
local Seen = #History()
local function Flush(Label, Frames)
	for _ = 1, Frames or 3 do
		task.wait()
	end
	-- a frame boundary mark is only kept between entries that are not boundary marks (the frame count between the log and its
	-- delivery is what is compared, not how many idle frames the wait took)
	local Shown = table.clone(Log)
	while #Shown > 0 and string.sub(Shown[#Shown], 1, 1) == "|" do
		table.remove(Shown)
	end
	print(Label .. " " .. table.concat(Shown, ","))
	table.clear(Log)
	-- what the log history took meanwhile, in order
	local Entries = History()
	local Taken = {}
	for Index = Seen + 1, #Entries do
		local Entry = Entries[Index]
		if typeof(Entry) == "table" and type(Entry.message) == "string" and Kept(Entry.message) then
			table.insert(Taken, (if typeof(Entry.messageType) == "EnumItem" then Entry.messageType.Name else tostring(Entry.messageType)) .. ":" .. Lines(Entry.message) .. (if type(Entry.timestamp) == "number" then "" else " time=" .. type(Entry.timestamp)))
		end
	end
	Seen = #Entries
	print(Label .. " history " .. table.concat(Taken, ","))
end

-- 1. a warning: inside the call, after it, or later? before or after the deferred work queued beside it?
RealWarn("parity-log warn one")
Mark("after-call")
task.defer(Mark, "deferred")
local Event = Instance.new("BindableEvent")
Event.Event:Connect(function()
	Mark("event")
end)
Event:Fire()
Mark("end-of-step")
Flush("warn")

-- 2. a print alone, a print with several arguments and two warnings in a row, lines with a line break in them
RealPrint("parity-log print alone")
Mark("after-call")
Flush("print")
RealPrint("parity-log print", 1, nil, true)
RealWarn("parity-log warn two")
RealWarn("parity-log warn three")
Mark("after-calls")
Flush("print-and-warns")
RealPrint("parity-log print\nsecond line")
RealWarn("parity-log warn\nsecond line")
Flush("line-breaks")

-- 3. from a Heartbeat handler, and from a deferred thread
local Once
Once = RunService.Heartbeat:Connect(function()
	Once:Disconnect()
	RealWarn("parity-log from heartbeat")
	Mark("hb-after-call")
end)
Flush("from-heartbeat", 4)
task.defer(function()
	RealWarn("parity-log from defer")
	Mark("defer-after-call")
end)
Flush("from-defer")

-- 4. script errors in spawned threads: the error line, its stack, ScriptContext.Error, and every line logged with them
CaptureAll = true
task.spawn(error, "parity-log spawned error")
Mark("after-spawn")
Flush("spawned-error")
task.spawn(function()
	local Missing = nil
	return Missing["parity-log field"]
end)
Flush("index-error")
local function Inner()
	error("parity-log named error")
end
local function Outer()
	Inner()
end
task.spawn(Outer)
Flush("named-error")
task.spawn(function()
	error("parity-log level 0", 0)
end)
Flush("level-0")

-- 5. errors whose value is no string
for _, Case in {
	{ "table-error", { "parity-log table error" } },
	{ "table-empty", {} },
	{ "table-two", { "parity-log a", "parity-log b" } },
	{ "table-key", { Key = "parity-log value" } },
	{ "table-mixed", { 1, true } },
	{ "table-nested", { { "parity-log nested" } } },
	{ "table-tostring", setmetatable({}, { __tostring = function()
		return "parity-log tostring"
	end }) },
	{ "number-error", 5 },
	{ "boolean-error", true },
	{ "vector-error", Vector3.new(1, 2, 3) },
	{ "instance-error", workspace },
} do
	task.spawn(function()
		error(Case[2])
	end)
	Flush(Case[1])
end
task.spawn(function()
	error()
end)
Flush("nil-error")

-- 6. an error in an event handler, one in a deferred thread, and a LogService:Error no script caught
local Failing = Instance.new("BindableEvent")
Failing.Event:Connect(function()
	error("parity-log handler error")
end)
Failing:Fire()
Mark("after-fire")
Flush("handler-error")
task.defer(error, "parity-log deferred error")
Flush("deferred-error")
task.spawn(function()
	LogService:Error("parity-log log error")
end)
Mark("after-spawn")
Flush("log-error")

-- 7. engine messages: a failed Connect, and a LogService method's warning about its argument (it carries the stack), each in a
-- thread of its own (so the stack holds the probe's frames alone)
task.spawn(function()
	Event.Event:Connect(nil)
	Mark("after-connect")
end)
Flush("engine-message")
task.spawn(function()
	LogService:Info(true)
	Mark("after-info")
end)
Flush("argument-warning")
CaptureAll = false

-- 8. a warning logged inside a MessageOut handler (one level)
local Nested
Nested = LogService.MessageOut:Connect(function(Message)
	if Message == "parity-log outer" then
		RealWarn("parity-log inner")
		Mark("nested-after-call")
	end
end)
RealWarn("parity-log outer")
Flush("nested")
Nested:Disconnect()

Listener:Disconnect()
ErrorListener:Disconnect()
for _, Connection in Marks do
	Connection:Disconnect()
end
