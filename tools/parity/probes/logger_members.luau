-- A Logger from LogService:GetLogger in a playing client and a server: every member its class and Object's list, read and
-- written; IsA and GetPropertyChangedSignal; the child loggers GetLogger makes; what MessageOut gets from Info, Warn and Error
-- (not Output's: its print line counts as the probe's own in r-engine, not in the capture; src/tests.rs logger_output_lines_*).
local LogService = game:GetService("LogService")
P.sync()
local Escaped = string.gsub(P.chunk(), "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
local function Normal(Text)
	Text = string.gsub(Text, "Script '" .. Escaped .. "', Line (%d+)", function(Line)
		return "Script '<probe>', Line @" .. (tonumber(Line) - P.base)
	end)
	return (string.gsub(Text, "0x%x+", "ADDR"))
end
local function Describe(Value, Depth)
	Depth = Depth or 0
	local Kind = typeof(Value)
	if Kind == "table" then
		if Depth > 4 then
			return "{...}"
		end
		local Keys = {}
		for Key, Item in Value do
			table.insert(Keys, tostring(Key) .. ":" .. typeof(Key) .. "=" .. Describe(Item, Depth + 1))
		end
		table.sort(Keys)
		return (if table.isfrozen(Value) then "frozen" else "") .. "{" .. table.concat(Keys, ",") .. "}"
	elseif Kind == "number" then
		return P.num(Value)
	elseif Kind == "string" then
		return string.format("%q", Normal(Value))
	end
	return Kind .. ":" .. Normal(tostring(Value))
end
local function Try(Label, Function, ...)
	print(Label .. ": " .. P.try(Function, ...))
end
local function Kind(Value)
	return typeof(Value) .. " " .. Normal(tostring(Value))
end

local Root = LogService:GetLogger("ParityRoot")

-- 1. every member name, read (the dump's Logger and Object members, lower-case twins, an Instance's members)
local Names = {
	"ClassName", "className", "Changed", "GetPropertyChangedSignal", "getPropertyChangedSignal", "IsA", "isA",
	"FullPath", "Name", "Error", "GetLogger", "Info", "Log", "Output", "Warn", "MessageOut",
	"fullPath", "name", "getLogger", "output", "info", "Parent", "Destroy", "GetFullName", "Clone", "Archivable", "Debug",
}
for _, Name in Names do
	Try("read " .. Name, function()
		return Kind(Root[Name])
	end)
end
Try("read 5", function()
	return Kind(Root[5])
end)

-- 2. properties and writes
Try("root", function()
	return typeof(Root), tostring(Root), Root.Name, Root.FullPath, Root.ClassName
end)
for _, Name in { "Name", "FullPath", "ClassName", "Info", "Nope" } do
	Try("write " .. Name, function()
		Root[Name] = "x"
		return Root.Name
	end)
end

-- 3. IsA and GetPropertyChangedSignal
for _, Class in { "Logger", "Object", "Instance", "Nope", "logger" } do
	Try("IsA " .. Class, function()
		return Root:IsA(Class)
	end)
end
Try("isA Logger", function()
	return Root:isA("Logger")
end)
Try("IsA()", function()
	return Root:IsA()
end)
Try("IsA(5)", function()
	return Root:IsA(5)
end)
Try("IsA no self", function()
	return Root.IsA(nil, "Logger")
end)
Try("IsA on LogService", function()
	return Root.IsA(LogService, "LogService")
end)
for _, Property in { "Name", "FullPath", "ClassName", "Nope", "Info" } do
	Try("GetPropertyChangedSignal " .. Property, function()
		local Signal = Root:GetPropertyChangedSignal(Property)
		return Kind(Signal), rawequal(Signal, Root:GetPropertyChangedSignal(Property)), Signal == Root:GetPropertyChangedSignal(Property)
	end)
end
Try("GetPropertyChangedSignal()", function()
	return Kind(Root:GetPropertyChangedSignal())
end)
Try("Changed", function()
	local Connection = Root.Changed:Connect(function() end)
	local Connected = Connection.Connected
	Connection:Disconnect()
	return Kind(Root.Changed), Connected
end)

-- 4. child loggers
local Child = Root:GetLogger("child")
Try("child", function()
	return Kind(Child), Child.Name, Child.FullPath, Child.ClassName
end)
Try("child again", function()
	return rawequal(Child, Root:GetLogger("child")), Child == Root:GetLogger("child")
end)
Try("child through LogService root", function()
	return rawequal(Child, LogService:GetLogger("ParityRoot"):GetLogger("child"))
end)
Try("LogService full path", function()
	local Other = LogService:GetLogger("ParityRoot.child")
	return rawequal(Child, Other), Other.Name, Other.FullPath
end)
Try("LogService child name", function()
	return rawequal(Child, LogService:GetLogger("child"))
end)
Try("grandchild", function()
	local Leaf = Child:GetLogger("leaf")
	return Leaf.Name, Leaf.FullPath, rawequal(Leaf, Root:GetLogger("child"):GetLogger("leaf"))
end)
Try("dotted child", function()
	local Dotted = Root:GetLogger("a.b")
	return Dotted.Name, Dotted.FullPath, rawequal(Dotted, Root:GetLogger("a"):GetLogger("b"))
end)
Try("LogService dotted", function()
	local Dotted = LogService:GetLogger("x.y")
	return Dotted.Name, Dotted.FullPath, rawequal(Dotted, LogService:GetLogger("x"):GetLogger("y"))
end)
for _, Case in { { "empty", "" }, { "space", " " }, { "dot", "." }, { "dots", "a..b" }, { "lead", ".a" }, { "trail", "a." }, { "number", 5 }, { "float", 1.5 } } do
	local Label, Name = Case[1], Case[2]
	Try("child name " .. Label, function()
		local Made = Root:GetLogger(Name)
		return Made.Name, Made.FullPath, rawequal(Made, Root)
	end)
end
Try("LogService empty name", function()
	local Made = LogService:GetLogger("")
	return Made.Name, Made.FullPath
end)
Try("GetLogger()", function()
	return Kind(Root:GetLogger())
end)
Try("GetLogger(nil)", function()
	return Kind(Root:GetLogger(nil))
end)
Try("GetLogger({})", function()
	return Kind(Root:GetLogger({}))
end)
Try("GetLogger(true)", function()
	return Kind(Root:GetLogger(true))
end)
Try("GetLogger no self", function()
	return Kind(Root.GetLogger(nil, "x"))
end)
Try("GetLogger on LogService", function()
	return Kind(Root.GetLogger(LogService, "x"))
end)
Try("Output no self", function()
	return Root.Output(nil, "x")
end)
Try("Output()", function()
	return Root:Output()
end)

-- 5. what each method logs: LogService.MessageOut's arguments, and each logger's own MessageOut
local Seen = {}
local Listener = LogService.MessageOut:Connect(function(...)
	local Message, Type, Context = ...
	if string.find(Message, "PARITYLOG", 1, true) then
		table.insert(Seen, "service " .. Type.Name .. "[" .. Normal(Message) .. "] n=" .. select("#", ...) .. " ctx=" .. Describe(Context))
	end
end)
local Own = {}
for _, Case in { { "root", Root }, { "child", Child } } do
	local Label, Logger = Case[1], Case[2]
	local Ok, Error = pcall(function()
		table.insert(Own, Logger.MessageOut:Connect(function(...)
			local Message, Type, Context = ...
			table.insert(Seen, Label .. " " .. tostring(Type) .. "[" .. Normal(tostring(Message)) .. "] n=" .. select("#", ...) .. " ctx=" .. Describe(Context))
		end))
	end)
	if not Ok then
		print("connect " .. Label .. ": error " .. P.err(Error))
	end
end
local function Flush(Label)
	for _ = 1, 3 do
		task.wait()
	end
	table.sort(Seen)
	print(Label .. " " .. #Seen)
	for _, Line in Seen do
		print("  " .. Line)
	end
	table.clear(Seen)
end
for _, Method in { "Info", "Warn", "Error" } do
	Try("root " .. Method, function()
		return Root[Method](Root, "PARITYLOG root " .. Method)
	end)
	Flush("logged root " .. Method)
	Try("child " .. Method, function()
		return Child[Method](Child, "PARITYLOG child " .. Method)
	end)
	Flush("logged child " .. Method)
end
Try("child Info with context", function()
	return Child:Info("PARITYLOG child {k}", { k = true })
end)
Flush("logged child context")
Listener:Disconnect()
for _, Connection in Own do
	Connection:Disconnect()
end
