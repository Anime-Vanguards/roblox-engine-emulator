-- PathfindingService:CreatePath and a Path: what it is as an instance, its members before a computation, CreatePath's agent
-- parameters (the cast to a dictionary, the copy's errors, the known entries' casts in their order) and the deprecated EmptyCutoff
P.sync()
local PS = game:GetService("PathfindingService")
local function T(Label, F, ...)
	print(Label .. " | " .. P.try(F, ...))
end
local p = PS:CreatePath()
T("path", function() return p.ClassName, p.Name, p.Parent, p.Archivable, p.Status, typeof(p), tostring(p), p:GetFullName(), p:IsA("Path") end)
T("each its own", function() return PS:CreatePath() == PS:CreatePath(), PS.CreatePath == PS.CreatePath end)
T("new", function() return Instance.new("Path") end)
T("fromExisting", function() return Instance.fromExisting(p) end)
T("clone", function() return p:Clone() end)
T("clone archivable", function() local q = PS:CreatePath() q.Archivable = true return q:Clone() end)
T("clone of its parent", function() local F, d = Instance.new("Folder"), PS:CreatePath() d.Parent = F Instance.new("Folder").Parent = F return #F:Clone():GetChildren() end)
T("parent", function() local q = PS:CreatePath() q.Parent = workspace local N = q:GetFullName() local Found = workspace:FindFirstChildOfClass("Path") == q q:Destroy() return N, Found, q.Parent, q.Status, #q:GetWaypoints() end)
T("child", function() local F = Instance.new("Folder") F.Parent = p return p:FindFirstChildOfClass("Folder") == F end)
T("name and attribute", function() local q = PS:CreatePath() q.Name = "Route" q:SetAttribute("A", 1) q:AddTag("t") return q.Name, q:GetAttribute("A"), q:HasTag("t") end)
T("waypoints", function() local W = p:GetWaypoints() return typeof(W), #W, next(W), getmetatable(W), table.isfrozen(W), W == p:GetWaypoints() end)
T("point coordinates", function() return typeof(p:GetPointCoordinates()), #p:GetPointCoordinates() end)
T("extra arguments", function() return #p:GetWaypoints(1, 2), #p:GetPointCoordinates({}) end)
T("signals", function() return p.Blocked, p.Unblocked, p:GetPropertyChangedSignal("Status") end)
T("camelCase", function() return p.status, #p:getWaypoints(), p.blocked, p.unblocked, PS:createPath().ClassName end)
T("no member", function() return p.Waypoints end)
T("call a property", function() return p:Status() end)
T("write a method", function() p.ComputeAsync = 1 end)
T("write an event", function() p.Blocked = 1 end)
for _, Case in { { "item", Enum.PathStatus.Success }, { "number", 5 }, { "name", "Success" }, { "other name", "x" }, { "nil", nil }, { "table", {} }, { "vector", Vector3.one }, { "other enum", Enum.Material.Grass } } do
	T("write Status " .. Case[1], function() p.Status = Case[2] end)
end
T("Status modified", function() return p:IsPropertyModified("Status") end)
T("Status reset", function() return p:ResetPropertyToDefault("Status") end)
T("Status styled", function() return p:GetStyled("Status") end)
T("method names", function() return debug.info(PS.CreatePath, "n"), debug.info(p.ComputeAsync, "n"), debug.info(p.GetWaypoints, "s"), debug.info(p.CheckOcclusionAsync, "n") end)
T("no self", function() return PS.CreatePath() end)
T("another self", function() return PS.CreatePath(workspace) end)
T("path no self", function() return p.GetWaypoints() end)
T("path another self", function() return p.GetWaypoints(workspace) end)
T("compute no self", function() return p.ComputeAsync() end)
T("find another self", function() return PS.FindPathAsync(workspace, Vector3.zero, Vector3.one) end)
T("self as an argument", function() return PS.CreatePath(PS, {}).ClassName, #p.GetWaypoints(p) end)

-- CheckOcclusionAsync of a path with no waypoints answers -1 at once, after its argument's cast
T("occlusion none", function() return p:CheckOcclusionAsync() end)
for _, V in { 0, 1, -1, 100, 1.5, 0 / 0, math.huge, 1e10, true, "1", "x", "", " 5", "\t5", "-5", "1.5", "5a", "1e3", "0x10", "99999999999", "5\0" } do
	T("occlusion " .. typeof(V) .. " " .. P.text(tostring(V)), function() return p:CheckOcclusionAsync(V) end)
end
for _, Case in { { "fn", print }, { "vector", Vector3.one }, { "instance", workspace }, { "enum", Enum.Material.Grass }, { "buffer", buffer.create(1) }, { "thread", coroutine.running() }, { "array", {} }, { "dictionary", { a = 1 } } } do
	T("occlusion " .. Case[1], function() return p:CheckOcclusionAsync(Case[2]) end)
end

-- the argument
local function C(Label, ...)
	local Args = table.pack(...)
	print("create " .. Label .. " | " .. P.try(function() return PS:CreatePath(table.unpack(Args, 1, Args.n)).ClassName end))
end
local Cyclic = {}
Cyclic.a = Cyclic
C("none")
C("nil", nil)
for _, Case in { { "string", "a" }, { "empty string", "" }, { "number", 1 }, { "true", true }, { "instance", workspace }, { "vector", Vector3.one }, { "enum", Enum.PathStatus.Success },
	{ "function", print }, { "thread", coroutine.running() }, { "buffer", buffer.create(1) }, { "newproxy", newproxy(true) }, { "array", { 1, 2 } }, { "empty", {} },
	{ "array and key", { 1, a = 2 } }, { "number key", { [1.5] = 2 } }, { "sparse", { [5] = 1 } }, { "instance key", { [workspace] = 1 } }, { "boolean key", { [true] = 1 } },
	{ "thread key", { [coroutine.running()] = 1 } }, { "function key", { [print] = 1 } }, { "table key", { [{}] = 1 } }, { "cyclic", Cyclic },
	{ "array and boolean key", { 1, [true] = 1 } }, { "boolean key and cyclic", { [true] = Cyclic } }, { "nested boolean key", { Unknown = { [true] = 1 } } },
	{ "nested cyclic", { Unknown = { a = Cyclic } } }, { "nested array and key", { Unknown = { 1, a = 2 } } }, { "thread value", { Unknown = coroutine.running() } },
	{ "newproxy value", { Unknown = newproxy() } }, { "buffer value", { Unknown = buffer.create(1) } }, { "path value", { Unknown = p } },
	{ "metatable", setmetatable({ AgentRadius = 2 }, { __index = function() return "x" end }) },
	{ "__index", setmetatable({}, { __index = function() return "x" end }) }, { "__iter", setmetatable({ AgentRadius = 5 }, { __iter = function() return next, { AgentRadius = "x" } end }) },
	{ "__len", setmetatable({ AgentRadius = 5 }, { __len = function() return 5 end }) }, { "frozen", table.freeze({ AgentRadius = 5 }) },
	{ "cyclic before its entries", { a = Cyclic, AgentRadius = "x" } }, { "key before its entries", { [true] = 1, AgentRadius = "x" } } } do
	C(Case[1], Case[2])
end
C("extra argument", {}, 5)
C("nil and more", nil, 5)
for _, Depth in { 100, 140, 145, 146, 147, 148, 149, 150, 151, 160 } do
	local Deep = {}
	local At = Deep
	for _ = 2, Depth do
		At.a = {}
		At = At.a
	end
	C("dictionaries " .. Depth .. " deep", Deep)
end
local Values = { { "5", 5 }, { "0", 0 }, { "-1", -1 }, { "nan", 0 / 0 }, { "inf", math.huge }, { "'x'", "x" }, { "'5'", "5" }, { "'5a'", "5a" }, { "' 5'", " 5" }, { "'0x'", "0x" }, { "'.5'", ".5" },
	{ "'.'", "." }, { "'-'", "-" }, { "'e5'", "e5" }, { "'1e'", "1e" }, { "'nanx'", "nanx" }, { "'-inf'", "-inf" }, { "'in'", "in" }, { "'true'", "true" }, { "'FALSE'", "FALSE" }, { "'true '", "true " },
	{ "''", "" }, { "true", true }, { "{}", {} }, { "{1}", { 1 } }, { "{W=1}", { W = 1 } }, { "{W='x'}", { W = "x" } }, { "{W='5'}", { W = "5" } }, { "{W=true}", { W = true } }, { "{W=nan}", { W = 0 / 0 } },
	{ "{W={}}", { W = {} } }, { "{[7]={}}", { [7] = {} } }, { "{[1.5]='x'}", { [1.5] = "x" } }, { "{['']='x'}", { [""] = "x" } }, { "{['%d']='x'}", { ["%d"] = "x" } }, { "{[vector]='x'}", { [Vector3.one] = "x" } },
	{ "{[enum]='x'}", { [Enum.Material.Grass] = "x" } }, { "{[instance]='x'}", { [workspace] = "x" } }, { "{W=thread}", { W = coroutine.running() } }, { "{1,W='x'}", { 1, W = "x" } },
	{ "{B='x',A='x'}", { B = "x", A = "x" } }, { "{SupportPartialPath='x'}", { SupportPartialPath = "x" } }, { "{SupportPartialPath={}}", { SupportPartialPath = {} } },
	{ "{SupportPartialPath=1}", { SupportPartialPath = 1 } }, { "{SupportPartialPath='True'}", { SupportPartialPath = "True" } }, { "fn", print }, { "instance", workspace }, { "vector", Vector3.one },
	{ "enum", Enum.Material.Grass }, { "thread", coroutine.running() }, { "newproxy", newproxy() }, { "buffer", buffer.create(1) } }
for _, Key in { "AgentRadius", "AgentHeight", "AgentCanJump", "AgentCanClimb", "WaypointSpacing", "Costs", "PathSettings", "AgentMaxSlope", "agentRadius", "Unknown" } do
	for _, Value in Values do
		C(Key .. "=" .. Value[1], { [Key] = Value[2] })
	end
end
-- two bad entries: which is cast first
local Keys = { "AgentRadius", "AgentHeight", "AgentCanJump", "AgentCanClimb", "WaypointSpacing", "Costs", "PathSettings" }
local function Bad(Key, First)
	if Key == "Costs" or Key == "PathSettings" then
		return if First then 5 else "x"
	end
	return if First then Vector3.one else {}
end
for I = 1, #Keys do
	for J = I + 1, #Keys do
		C(Keys[I] .. " and " .. Keys[J], { [Keys[I]] = Bad(Keys[I], true), [Keys[J]] = Bad(Keys[J], false) })
	end
end
C("a cost and AgentRadius", { Costs = { W = "x" }, AgentRadius = {} })
C("a cost and WaypointSpacing", { Costs = { W = "x" }, WaypointSpacing = {} })
C("a cost and PathSettings", { Costs = { W = "x" }, PathSettings = 5 })

-- EmptyCutoff
local Events = {}
PS.Changed:Connect(function(Name) table.insert(Events, Name) end)
T("cutoff", function() return PS.EmptyCutoff, PS.emptyCutoff end)
for _, Case in { { "1", 1 }, { "'x'", "x" }, { "{}", {} }, { "nil", nil }, { "fn", print } } do
	T("cutoff write " .. Case[1], function() PS.EmptyCutoff = Case[2] return PS.EmptyCutoff end)
end
T("cutoff signal", function() return PS:GetPropertyChangedSignal("EmptyCutoff") end)
T("cutoff modified", function() return PS:IsPropertyModified("EmptyCutoff") end)
task.wait()
task.wait()
print("cutoff events", #Events)
