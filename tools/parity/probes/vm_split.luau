-- parity: identity=4
-- Code at identity 4 (the capture's job, which the engine runs in a VM of its own, as Studio runs its command bar's and plugins'
-- code; r-engine's harness at --identity 4, in the DataModel's Studio VM) against a game script it makes, on one side of a play session:
-- each VM's own _G, shared and module copies (a chunk at its requirer's identity; failures and loads that yield each VM's own),
-- functions crossing Bindables (to handlers, waiters and callbacks, from an Actor too) as functions that raise, frozen library
-- tables, each VM's own math.random stream and unseeded Random sequence, chunk names per VM. Results go through attributes and
-- print at the end, sorted. Heap readings are left out (each client VM has a heap of its own; r-engine's share one Luau state).
local RS = game:GetService("ReplicatedStorage")
local IS_SERVER = game:GetService("RunService"):IsServer()
for _, Old in { "VmLog", "VmProbe", "VmEvent", "VmShared", "VmShared2", "VmChunkA", "VmChunkB", "VmFail", "VmSlow", "VmGame", "VmActor" } do
	local Found = RS:FindFirstChild(Old) or workspace:FindFirstChild(Old)
	if Found then
		Found:Destroy()
	end
end
local Log = Instance.new("Folder")
Log.Name = "VmLog"
Log.Parent = RS
local function show(...)
	local Parts = table.pack(...)
	for I = 1, Parts.n do
		local V = Parts[I]
		local Text = if type(V) == "string" then P.err(V) else tostring(V)
		Text = string.gsub(Text, "0x%x+", "ADDR")
		Text = string.gsub(Text, "\n", " | ")
		Parts[I] = Text
	end
	return table.concat(Parts, " ", 1, Parts.n)
end
local function put(Name, ...)
	Log:SetAttribute(Name, show(...))
end
local function waitFor(Name)
	local Since = os.clock()
	while not Log:GetAttribute(Name) and os.clock() - Since < 8 do
		task.wait()
	end
	return Log:GetAttribute(Name)
end

-- what this side puts where the other could reach it
_G.FromJob = function() return "called" end
_G.JobValue = "set by job"
shared.JobShared = "job shared"
local JobFunction = function() return "called" end
local Probe = Instance.new("BindableFunction")
Probe.Name = "VmProbe"
local InvokeCount = 0
Probe.OnInvoke = function(Arg)
	InvokeCount += 1
	local S = Instance.new("Script")
	put("InvokeIdentity4", pcall(function() S.RunContext = Enum.RunContext.Client end))
	put("InvokeSeesJobG", _G.JobValue)
	put("InvokeArg" .. InvokeCount, type(Arg), if type(Arg) == "function" then pcall(Arg) else Arg)
	return JobFunction, { f = JobFunction, n = 1, inner = { g = JobFunction } }, JobFunction
end
Probe.Parent = RS
local Reseed = Instance.new("BindableFunction")
Reseed.Name = "VmReseed"
Reseed.OnInvoke = function()
	math.randomseed(7)
	for _ = 1, 10 do
		math.random()
	end
	return math.random(1, 1000000)
end
Reseed.Parent = RS
local Waiter = Instance.new("BindableEvent")
Waiter.Name = "VmWaiter"
Waiter.Parent = RS
task.spawn(function()
	local Tag, Fn, Tb = Waiter.Event:Wait()
	put("JobWaitGot", Tag, type(Fn), pcall(Fn))
	put("JobWaitGotTable", type(Tb), type(Tb) == "table" and pcall(Tb.f))
end)
local Event = Instance.new("BindableEvent")
Event.Name = "VmEvent"
Event.Parent = RS
Event.Event:Connect(function(Tag, F, T)
	put("JobGot" .. Tag, type(F), rawequal(F, JobFunction), pcall(F))
	if Tag == "Back" then
		put("JobGotBackInfo", debug.info(F, "s"))
	end
	if type(T) == "table" then
		put("JobGotTable" .. Tag, type(T.f), pcall(T.f))
	end
end)

-- library writes from this side
local LIBS = { "string", "table", "math", "bit32", "buffer", "vector", "coroutine", "utf8", "os", "debug", "task", "Instance", "Vector3", "CFrame", "Color3", "UDim2", "Random", "TweenInfo", "Enum", "SharedTable" }
local Env = getfenv()
local Rows = {}
for _, Name in LIBS do
	local Lib = Env[Name]
	local Frozen = if type(Lib) == "table" then table.isfrozen(Lib) else "-"
	local W = pcall(function() Lib.VmMark = "job" end)
	local R = pcall(rawset, Lib, "VmMark2", "job")
	table.insert(Rows, Name .. ":" .. type(Lib) .. ":" .. tostring(Frozen) .. ":" .. tostring(W) .. ":" .. tostring(R))
end
put("JobLibs", table.concat(Rows, " "))
put("JobPatchUpper", pcall(function() string.upper = function() return "patched" end end))
put("JobStringMeta", pcall(function() return getmetatable("") end))
put("JobStringMetaWrite", pcall(function() getmetatable("").__index.VmMark3 = 1 end))

-- modules
local Shared = Instance.new("ModuleScript")
Shared.Name = "VmShared"
Shared.Source = [[
local Log = game:GetService("ReplicatedStorage").VmLog
local Loads = (Log:GetAttribute("SharedLoads") or 0) + 1
Log:SetAttribute("SharedLoads", Loads)
local S = Instance.new("Script")
local Ok = pcall(function() S.RunContext = Enum.RunContext.Client end)
Log:SetAttribute("SharedChunkIdentity4_" .. Loads, Ok)
Log:SetAttribute("SharedChunkSeesJobG_" .. Loads, tostring(_G.JobValue))
return { Loads = Loads }
]]
Shared.Parent = RS
local Shared2 = Instance.new("ModuleScript")
Shared2.Name = "VmShared2"
Shared2.Source = "return {}"
Shared2.Parent = RS
local TEXT = "return function() return debug.info(1, 's') end"
local ChunkA = Instance.new("ModuleScript")
ChunkA.Name = "VmChunkA"
ChunkA.Source = TEXT
ChunkA.Parent = RS
local ChunkB = Instance.new("ModuleScript")
ChunkB.Name = "VmChunkB"
ChunkB.Source = TEXT
ChunkB.Parent = RS
local Fail = Instance.new("ModuleScript")
Fail.Name = "VmFail"
Fail.Source = [[
local Log = game:GetService("ReplicatedStorage").VmLog
Log:SetAttribute("FailLoads", (Log:GetAttribute("FailLoads") or 0) + 1)
error("boom")
]]
Fail.Parent = RS
local Slow = Instance.new("ModuleScript")
Slow.Name = "VmSlow"
Slow.Source = [[
local Log = game:GetService("ReplicatedStorage").VmLog
Log:SetAttribute("SlowLoads", (Log:GetAttribute("SlowLoads") or 0) + 1)
task.wait(0.3)
return {}
]]
Slow.Parent = RS
local Mine = require(Shared)
Mine.MarkedByJob = true
local NameA = require(ChunkA)
put("JobChunkA", NameA())
put("JobFail", pcall(require, Fail))
task.spawn(function()
	local T = require(Slow)
	T.ByJob = true
	Log:SetAttribute("JobSlowDone", true)
end)

-- the game's script
local GAME = [[
local RS = game:GetService("ReplicatedStorage")
local Log = RS.VmLog
local function show(...)
	local Parts = table.pack(...)
	for I = 1, Parts.n do
		local V = Parts[I]
		local Text = if type(V) == "string" then V else tostring(V)
		Text = string.gsub(Text, "0x%x+", "ADDR")
		Text = string.gsub(Text, "\n", " | ")
		Parts[I] = Text
	end
	return table.concat(Parts, " ", 1, Parts.n)
end
local function put(Name, ...)
	Log:SetAttribute(Name, show(...))
end
local function waitFor(Name)
	local Since = os.clock()
	while not Log:GetAttribute(Name) and os.clock() - Since < 8 do
		task.wait()
	end
end
local SlowT = require(RS.VmSlow)
put("GameSlow", SlowT.ByJob)
put("GlobalCall", pcall(function() return _G.FromJob() end))
put("GlobalRead", _G.JobValue, shared.JobShared)
put("HandedCall", pcall(function() local F = RS.VmProbe:Invoke() return F() end))
local F, T, F3 = RS.VmProbe:Invoke(function() return "game arg" end)
put("HandedTypes", type(F), type(T), type(T.f), type(T.inner), type(T.inner.g), rawequal(F, F3), rawequal(F, T.f), rawequal(F, (RS.VmProbe:Invoke())))
put("NestedCall", pcall(T.f))
put("DeepCall", pcall(T.inner.g))
put("ForeignInfoS", pcall(debug.info, F, "s"))
put("ForeignInfoNA", pcall(debug.info, F, "na"))
put("ForeignInfoL", pcall(debug.info, F, "l"))
put("ForeignGetfenv", pcall(function() local E = getfenv(F) return type(E), E == getfenv(), rawget(E, "JobValue"), E and E.JobValue end))
put("ForeignSetfenv", pcall(setfenv, F, {}))
put("ForeignCallAfterSetfenv", pcall(F))
put("ForeignTostring", typeof(F), tostring(F) == tostring(F3))
put("ForeignTrace", xpcall(F, function(M) return tostring(M) .. " || " .. debug.traceback() end))
put("ForeignWrap", pcall(coroutine.wrap(F)))
put("ForeignSpawn", pcall(task.spawn, F))
put("ForeignLoadstring", pcall(function() return loadstring("return JobValue, _G.JobValue")() end))
put("SameTable", require(RS.VmShared).MarkedByJob == true)
put("GameChunkB", require(RS.VmChunkB)())
put("GameFail", pcall(require, RS.VmFail))
local Rows = {}
for _, Name in { "string", "table", "math", "bit32", "buffer", "vector", "coroutine", "utf8", "os", "debug", "task", "Instance", "Vector3", "CFrame", "Color3", "UDim2", "Random", "TweenInfo", "Enum", "SharedTable" } do
	local Lib = getfenv()[Name]
	local Frozen = if type(Lib) == "table" then table.isfrozen(Lib) else "-"
	local Seen = pcall(function() return Lib.VmMark end) and tostring((pcall(function() return Lib.VmMark end)) and Lib.VmMark) or "err"
	local Seen2 = if type(Lib) == "table" then tostring(rawget(Lib, "VmMark2")) else "-"
	table.insert(Rows, Name .. ":" .. tostring(Frozen) .. ":" .. Seen .. ":" .. Seen2)
end
put("GameLibs", table.concat(Rows, " "))
put("GameUpper", ("x"):upper(), string.upper("x"))
put("GameStringMeta", pcall(function() return getmetatable("") end))
put("GameStringMark", pcall(function() return getmetatable("").__index.VmMark3 end))
-- the other way
_G.FromGame = function() return "called" end
_G.GameValue = "set by game"
shared.GameShared = "game shared"
local GameFunction = function() return "called" end
local GameProbe = Instance.new("BindableFunction")
GameProbe.Name = "VmGameProbe"
GameProbe.OnInvoke = function() return GameFunction end
GameProbe.Parent = RS
RS.VmEvent.Event:Connect(function(Tag, G, Tb)
	put("GameGot" .. Tag, type(G), rawequal(G, GameFunction), pcall(G))
	if type(Tb) == "table" then
		put("GameGotTable" .. Tag, type(Tb.f), pcall(Tb.f))
	end
end)
require(RS.VmShared2).MarkedByGame = true
math.randomseed(42)
local C1, C2 = math.random(1, 1000000), math.random(1, 1000000)
math.randomseed(42)
local A1 = math.random(1, 1000000)
local JobDraw = RS.VmReseed:Invoke()
local A2 = math.random(1, 1000000)
math.randomseed(7)
for _ = 1, 10 do
	math.random()
end
put("GameRngSync", A1 == C1, A2 == C2, JobDraw == math.random(1, 1000000))
local GameReseed = Instance.new("BindableFunction")
GameReseed.Name = "VmGameReseed"
GameReseed.OnInvoke = function()
	math.randomseed(9)
	return math.random(1, 1000000)
end
GameReseed.Parent = RS
math.randomseed(42)
local B1 = math.random(1, 1000000)
Log:SetAttribute("Phase1", true)
waitFor("Phase2")
local B2 = math.random(1, 1000000)
local _ = B1 == C1 and B2 == C2 -- (frames pass between these draws: other game code may draw between)
RS.VmEvent:Fire("FromGame", GameFunction, { f = GameFunction })
RS.VmEvent:Fire("Back", F, { f = F })
RS.VmWaiter:Fire("FromGame", GameFunction, { f = GameFunction })
task.wait(0.2)
Log:SetAttribute("Done", true)
]]
local Game = Instance.new(if IS_SERVER then "Script" else "LocalScript")
Game.Name = "VmGame"
Game.Source = GAME
Game.Parent = if IS_SERVER then game:GetService("ServerScriptService") else game:GetService("ReplicatedFirst")

-- an Actor's script fires the event with a function of its own
local Actor = Instance.new("Actor")
Actor.Name = "VmActor"
local ActorScript = Instance.new("Script")
if not IS_SERVER then
	ActorScript.RunContext = Enum.RunContext.Client
end
ActorScript.Source = [[
local Log = game:GetService("ReplicatedStorage"):WaitForChild("VmLog")
local Since = os.clock()
while not Log:GetAttribute("Phase1") and os.clock() - Since < 8 do task.wait() end
game:GetService("ReplicatedStorage").VmEvent:Fire("FromActor", function() return "called" end, { f = function() return "called" end })
]]
ActorScript.Parent = Actor
Actor.Parent = workspace

waitFor("Phase1")
math.randomseed(7)
for _ = 1, 10 do
	math.random()
end
math.randomseed(43)
local J1, J2 = math.random(1, 1000000), math.random(1, 1000000)
math.randomseed(43)
local K1 = math.random(1, 1000000)
local GameDraw = RS.VmGameReseed:Invoke()
local K2 = math.random(1, 1000000)
put("JobRngSync", K1 == J1, K2 == J2)
put("GlobalCallBack", pcall(function() return _G.FromGame() end))
put("GlobalReadBack", _G.GameValue, shared.GameShared)
put("HandedCallBack", pcall(function() local G = RS.VmGameProbe:Invoke() return G() end))
put("SameTableBack", require(Shared2).MarkedByGame == true)
put("JobAfterGameUpper", ("x"):upper())
Event:Fire("FromJob", JobFunction, { f = JobFunction })
task.wait(0.2)
Log:SetAttribute("Phase2", true)
waitFor("Done")
local Names = {}
for Name in Log:GetAttributes() do
	table.insert(Names, Name)
end
table.sort(Names)
for _, Name in Names do
	print(Name, Log:GetAttribute(Name))
end
print("chunk held", NameA ~= nil)
Game:Destroy()
Actor:Destroy()
for _, Made in { Log, Probe, Reseed, Waiter, Event, Shared, Shared2, ChunkA, ChunkB, Fail, Slow } do
	Made:Destroy()
end
for _, Name in { "VmGameProbe", "VmGameReseed" } do
	local GP = RS:FindFirstChild(Name)
	if GP then
		GP:Destroy()
	end
end
_G.FromJob, _G.JobValue, shared.JobShared = nil, nil, nil
