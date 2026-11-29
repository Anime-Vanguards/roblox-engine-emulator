-- ContextActionService's bindings on a client: their order, the info tables, the Cancels of a bind and an unbind, the handler's thread
-- and errors (on a server nothing binds)
local CAS = game:GetService("ContextActionService")
local LogService = game:GetService("LogService")
local K = Enum.KeyCode.F1
local function Sink()
	return Enum.ContextActionResult.Sink
end
local function Show(Value)
	local Kind = typeof(Value)
	if Kind == "table" then
		local Parts = {}
		for Key, Item in Value do
			table.insert(Parts, `{tostring(Key)}={Show(Item)}`)
		end
		table.sort(Parts)
		return "{" .. table.concat(Parts, ", ") .. "}"
	elseif Kind == "string" then
		return `"{Value}"`
	elseif Kind == "number" then
		return P.num(Value)
	end
	return tostring(Value)
end
local function Order(Label)
	local Names = {}
	for Name, Info in CAS:GetAllBoundActionInfo() do
		table.insert(Names, `{Info.stackOrder}:{Name}@{Info.priorityLevel}`)
	end
	table.sort(Names, function(A, B)
		return tonumber(string.match(A, "%d+")) < tonumber(string.match(B, "%d+"))
	end)
	print(`{Label} | {table.concat(Names, " ")}`)
end
local function Bind(Name, Priority, Function, ...)
	local Inputs = table.pack(...)
	if Inputs.n == 0 then
		Inputs = { K, n = 1 }
	end
	local Ok, Problem
	if Priority then
		Ok, Problem = pcall(CAS.BindActionAtPriority, CAS, Name, Function or Sink, false, Priority, table.unpack(Inputs, 1, Inputs.n))
	else
		Ok, Problem = pcall(CAS.BindAction, CAS, Name, Function or Sink, false, table.unpack(Inputs, 1, Inputs.n))
	end
	if not Ok then
		print("bind", P.err(Problem))
	end
end
Bind("first")
if not game:GetService("RunService"):IsClient() then
	Order("a server")
	return
end
CAS:UnbindAllActions()
Bind("A") Bind("B") Bind("C") Bind("D")
Order("A B C D")
CAS:UnbindAction("B")
Order("less B")
Bind("A")
Order("A again")
Bind("E", 3000)
Bind("F", 1000)
Bind("G")
Bind("H", 2000)
Bind("I", 1000)
Bind("J", 1)
Order("E F G H I J")
Bind("E", 1)
Order("E to 1")
Bind("C", 3000)
Order("C to 3000")
CAS:UnbindAction("J")
CAS:UnbindAction("G")
Bind("B")
Order("less J and G, B again")
CAS:UnbindAllActions()
Order("none")

-- the Cancels
local Seen = {}
local function Describe(Input)
	local Index = table.find(Seen, Input)
	if not Index then
		table.insert(Seen, Input)
		Index = #Seen
	end
	return `{Input.ClassName} "{Input.Name}" #{Index} {Input.Parent} {Input.UserInputType.Name} {Input.UserInputState.Name} {Input.KeyCode.Name} ({Input.Position}) ({Input.Delta})`
end
local Main = coroutine.running()
local Last = nil
local function Make(Tag, Then)
	return function(...)
		local Name, State, Input = ...
		print(`  {Tag} {select("#", ...)} {Name} {State} {Describe(Input)} own thread {coroutine.running() ~= Main} another {coroutine.running() ~= Last} yieldable {coroutine.isyieldable()} caller {debug.info(2, "l")} bound {Show(CAS:GetBoundActionInfo(Name))}`)
		Last = coroutine.running()
		if Then then
			Then(Name, State, Input)
		end
		print(`  {Tag} returns`)
		return Enum.ContextActionResult.Sink
	end
end
Bind("A", nil, Make("a1"))
print("unbind") CAS:UnbindAction("A") print("unbound")
Bind("A", nil, Make("a2"))
print("rebind") Bind("A", nil, Make("a3")) print("rebound")
print("rebind at a priority") Bind("A", 3000, Make("a4")) print("rebound")
print("rebind to another key") Bind("A", nil, Make("a5"), Enum.KeyCode.F2) print("rebound")
print("cover") Bind("B", nil, Make("b"), Enum.KeyCode.F2) print("covered")
print("unbind all") CAS:UnbindAllActions() print("unbound all")
Bind("A", nil, Make("yields", function()
	task.wait()
	print("  resumed")
end))
print("unbind a handler that yields") CAS:UnbindAction("A") print("unbound")
task.wait(0.1)
-- what is deferred in a Cancel
Bind("A", nil, function()
	task.defer(print, "deferred by the handler")
	task.spawn(print, "spawned by the handler")
end)
task.defer(print, "deferred before")
CAS:UnbindAction("A")
task.defer(print, "deferred after")
P.sync()
P.sync()
-- errors
local Errors = {}
game:GetService("ScriptContext").Error:Connect(function(Message, Trace)
	table.insert(Errors, `Error {P.err(Message)} | trace {Trace ~= ""}`)
end)
LogService.MessageOut:Connect(function(Message, Kind)
	if Kind == Enum.MessageType.MessageError and not string.find(Message, "nimation") then
		table.insert(Errors, `log {P.err((string.gsub(Message, "\n.*", "")))}`)
	end
end)
local function Flush(Label)
	P.sync()
	P.sync()
	for _, Text in Errors do
		print(`{Label} | {Text}`)
	end
	table.clear(Errors)
end
Bind("A", nil, Make("errs", function()
	error("boom")
end))
print("unbind a handler that errors", pcall(CAS.UnbindAction, CAS, "A"))
Flush("unbind")
Bind("A", nil, Make("errs", function()
	error("boom", 0)
end))
Bind("A", nil, Make("after"))
Flush("rebind")
Order("after errors")
CAS:UnbindAllActions()
Bind("A", nil, Make("errs a table", function()
	error({ 1 })
end))
CAS:UnbindAction("A")
Flush("a table")
Bind("A", nil, Make("late", function()
	task.wait()
	error("late boom")
end))
CAS:UnbindAction("A")
task.wait(0.1)
Flush("late")
-- what a Cancel may do
Bind("A", nil, Make("binds it again", function(Name)
	Bind(Name, nil, Make("inner"))
end))
print("unbind a handler that binds its name") CAS:UnbindAction("A") print("unbound")
Order("after")
CAS:UnbindAllActions()
Bind("A", nil, Make("unbinds itself", function(Name)
	CAS:UnbindAction(Name)
end))
print("rebind a handler that unbinds its name") Bind("A", nil, Make("new")) print("rebound")
Order("after")
CAS:UnbindAllActions()
local Depth = 0
Bind("A", nil, Make("binds its name", function(Name)
	Depth += 1
	if Depth < 2 then
		Bind(Name, nil, Make("inner"))
	end
end))
print("rebind a handler that binds its name") Bind("A", nil, Make("outer")) print("rebound")
Order("after")
CAS:UnbindAllActions()
Bind("A", nil, Make("unbinds all", function()
	CAS:UnbindAllActions()
end))
print("cover a handler that unbinds all") Bind("B", nil, Make("b")) print("covered")
Order("after")
CAS:UnbindAllActions()
Bind("A", nil, Make("a"))
print("a bad key over it") Bind("B", nil, Sink, K, 5)
print("its name with a bad key") Bind("A", nil, Sink, K, 5)
print("an empty name over it") Bind("", nil, Sink, K)
Order("after")
CAS:UnbindAllActions()
-- handlers that are no functions
for _, Value in { newproxy(true), Enum.KeyCode, coroutine.create(Sink) } do
	Bind("N", nil, Value)
	print(`a {typeof(Value)}`, Show(CAS:GetBoundActionInfo("N")))
	Bind("N", nil, Value)
	CAS:UnbindAction("N")
	Flush("no function")
end
-- the info
CAS:BindAction("T", Sink, true, K, Enum.UserInputType.MouseButton1, "x")
print("info", Show(CAS:GetBoundActionInfo("T")))
CAS:SetTitle("T", "title") CAS:SetImage("T", "image") CAS:SetDescription("T", "text") CAS:SetPosition("T", UDim2.new(0, 1, 0, 2))
print("texts", Show(CAS:GetBoundActionInfo("T")))
local First, Second = CAS:GetBoundActionInfo("T"), CAS:GetBoundActionInfo("T")
print("two reads", First == Second, First.inputTypes == Second.inputTypes, table.isfrozen(First))
CAS:BindAction("T", Sink, false, K)
print("rebound", Show(CAS:GetBoundActionInfo("T")))
CAS:SetTitle("T", "title") CAS:SetTitle("T", "")
print("an empty title", Show(CAS:GetBoundActionInfo("T")))
CAS:SetTitle("T", "a\0b\255c")
print("a binary title", Show(CAS:GetBoundActionInfo("T")))
CAS:BindAction("a\0b", Sink, false, K)
print("a binary name", Show(CAS:GetAllBoundActionInfo()), Show(CAS:GetBoundActionInfo("a")))
CAS:UnbindAllActions()
CAS:BindAction("T", Sink, false)
print("no inputs", Show(CAS:GetBoundActionInfo("T")))
CAS:BindActionToInputTypes("U", Sink, false, K)
print("input types", Show(CAS:GetBoundActionInfo("U")))
CAS:UnbindAllActions()
