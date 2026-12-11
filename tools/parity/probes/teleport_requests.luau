-- TeleportService's requests on a server that reaches no network: what a failed request raises and fires, by where its options send
-- the player, how many requests a player may be asked for, and that a request under way refuses another. In r-engine the harness answers
-- as the network does there (Context.OnRequest).
P.sync()
local RunService = game:GetService("RunService")
if not RunService:IsServer() then
	print("a server's calls")
	return
end
local TS = game:GetService("TeleportService")
local Player = game:GetService("Players"):GetPlayers()[1] or Context.Join()
if Context then
	Context.OnRequest(function(Request)
		task.wait(0.02)
		local Options = Request.Options
		local Reserved = Options == nil and Request.Method ~= "TeleportAsync" or Options and Options:IsA("TeleportOptions") and (Options.ReservedServerAccessCode ~= "" or Options.ReservedServerId ~= "" or Options.ShouldReserveServer)
		return if Reserved then "HTTP unknown error (HttpError: ConnectFail)" else "Failed to send teleport authorization request"
	end)
end

local Lines = {}
local Seen
TS.TeleportInitFailed:Connect(function(Who, Result, Message, PlaceId, Options)
	Seen = Options
	table.insert(Lines, `TeleportInitFailed({if Who == Player then "the player" else typeof(Who)}, {Result}, {Message}, {PlaceId}, {typeof(Options)})`)
end)
Player.OnTeleport:Connect(function(State, PlaceId, SpawnName)
	table.insert(Lines, `OnTeleport({State}, {PlaceId}, "{SpawnName}")`)
end)
local function Options(Fields, Data)
	local Made = Instance.new("TeleportOptions")
	for Name, Value in Fields do
		(Made :: any)[Name] = Value
	end
	if Data ~= nil then
		Made:SetTeleportData(Data)
	end
	return Made
end
local function Ask(List, Given)
	local Ok, Message = pcall(function()
		return TS:TeleportAsync(123, List, Given)
	end)
	return `{Ok} {P.err(Message)}`
end
local function Run(Label, List, Given)
	table.clear(Lines)
	Seen = nil
	local Back = Ask(List, Given)
	for _ = 1, 5 do
		task.wait()
	end
	local Kept = ""
	if Seen then
		local Data = Seen:GetTeleportData()
		Kept = ` | the options themselves {Seen == Given}, data {if type(Data) == "table" then Data.x else Data}`
	end
	print(`{Label} | {Back} | {table.concat(Lines, " ; ")}{Kept}`)
end

-- (another probe's requests of this player answered, its count over)
task.wait(6)

-- where the options send the player: only a request for a reserved server fires the events
Run("access code", { Player }, Options({ ReservedServerAccessCode = "abc" }, { x = 5 }))
Run("reserved server id", { Player }, Options({ ReservedServerId = "abc" }, { x = 6 }))
Run("new reserved server", { Player }, Options({ ShouldReserveServer = true }, { x = 7 }))
task.wait(5.5)
Run("vip server", { Player }, Options({ VipServerId = "abc" }, { x = 8 }))
Run("server instance", { Player }, Options({ ServerInstanceId = "abc" }, { x = 9 }))
Run("no server", { Player }, Options({}))
Run("no options", { Player }, nil)
Run("another instance as options", { Player }, Instance.new("Folder"))

-- five requests, then refused until five seconds after the last answer
for Index = 1, 2 do
	Run("sixth and on " .. Index, { Player }, Options({ ReservedServerAccessCode = "abc" }))
end
task.wait(4)
Run("four seconds on", { Player }, nil)
task.wait(1.5)
for Index = 1, 5 do
	print("again " .. Index .. " | " .. Ask({ Player }, nil))
	task.wait(0.5)
end
print("again 6 | " .. Ask({ Player }, nil))
task.wait(5.5)
-- a refused call counts for nothing, and a player twice in a list counts twice
for _ = 1, 8 do
	Ask({}, nil)
	pcall(function()
		return TS:TeleportAsync(0, { Player })
	end)
end
Run("twice in the list", { Player, Player }, Options({ ReservedServerAccessCode = "abc" }))
for Index = 2, 4 do
	print("twice " .. Index .. " | " .. Ask({ Player, Player }, Options({ ReservedServerAccessCode = "abc" })))
end
task.wait(5.5)

-- a request under way
table.clear(Lines)
local Backs = {}
for Index = 1, 3 do
	task.spawn(function()
		Backs[Index] = Ask({ Player }, Options({ ReservedServerAccessCode = "abc" }))
	end)
end
while Backs[1] == nil do
	task.wait()
end
print(`three at once | {table.concat(Backs, " ; ")} | {#Lines} events`)

-- a thread that cannot yield raises, and its request is made
task.wait(5.5)
table.clear(Lines)
local Thread = coroutine.create(function()
	return setmetatable({}, { __index = function()
		return TS:TeleportAsync(123, { Player }, Options({ ReservedServerAccessCode = "abc" }))
	end}).Value
end)
local _, Message = coroutine.resume(Thread)
print(`cannot yield | {P.err(Message)} | then {Ask({ Player }, nil)}`)
task.wait(1)
print(`after it | {table.concat(Lines, " ; ")} | {Ask({ Player }, nil)}`)

-- ReserveServer is not held to a count
for _, Name in { "ReserveServer", "ReserveServerAsync" } do
	for Index = 1, 6 do
		local Ok, Message = pcall(function()
			return (TS :: any)[Name](TS, if Index == 1 then 0 else 123)
		end)
		print(`{Name} {Index} | {Ok} {P.err(Message)}`)
	end
end
