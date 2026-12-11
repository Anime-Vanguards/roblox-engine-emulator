-- parity: loopback players=2
-- A teleport that fails, seen from a server and from a teleported player's client (the capture's session reaches no network): the
-- events each side fires for each listed player, in their order, a list some of whose players may not be asked for (throttled, or a
-- request under way), and a list naming a player who left. A second player is in the server (the real engine's second client, which
-- runs nothing; r-engine's server's harness lets it in, Context.Join, and answers as the network does there, Context.OnRequest; the real
-- engine's job has no Context).
local TS = game:GetService("TeleportService")
local Players = game:GetService("Players")
local Lines = {}
local Names = {}
local function NameOf(Player)
	return Names[Player] or typeof(Player)
end
TS.TeleportInitFailed:Connect(function(Player, Result, Message, PlaceId, Options)
	table.insert(Lines, `TeleportInitFailed({NameOf(Player)}, {Result}, {Message}, {PlaceId}, {if typeof(Options) == "Instance" then Options.ReservedServerAccessCode else typeof(Options)})`)
end)
local function Watch(Player)
	Player.OnTeleport:Connect(function(State, PlaceId, SpawnName)
		table.insert(Lines, `OnTeleport({NameOf(Player)}, {State}, {PlaceId}, "{SpawnName}")`)
	end)
end
local function Code(Text)
	local Options = Instance.new("TeleportOptions")
	Options.ReservedServerAccessCode = Text
	return Options
end

--- server
local A = P.player()
if Context then
	Context.Join({ identity = { name = "Second" } })
	Context.OnRequest(function(Request)
		task.wait(0.02)
		return if Request.Options then "HTTP unknown error (HttpError: ConnectFail)" else "Failed to send teleport authorization request"
	end)
end
while #Players:GetPlayers() < 2 do
	task.wait()
end
local B
for _, Player in Players:GetPlayers() do
	if Player ~= A then
		B = Player
	end
end
Names[A], Names[B] = "A", "B"
Watch(A)
Watch(B)
local function Ask(Label, List, Options, Sorted)
	table.clear(Lines)
	local Ok, Message = pcall(function()
		return TS:TeleportAsync(123, List, Options)
	end)
	task.wait(1)
	-- (two requests under way at once are answered in either order)
	if Sorted then
		table.sort(Lines)
	end
	print(`{Label} | {Ok} {P.err(Message)} | {table.concat(Lines, " ; ")}`)
end
P.meet("ready")
Ask("both", { A, B }, Code("abc"))
P.meet("one")
task.wait(6)
for Index = 1, 5 do
	Ask("A " .. Index, { A }, nil)
end
Ask("A throttled", { A }, Code("abc"))
Ask("A throttled, and B", { A, B }, Code("abc"))
Ask("B, and A throttled", { B, A }, Code("abc"))
task.wait(7)
task.spawn(function()
	pcall(function()
		return TS:TeleportAsync(123, { A }, Code("first"))
	end)
end)
Ask("A under way, and B", { A, B }, Code("second"), true)
task.wait(7)
task.spawn(function()
	pcall(function()
		return TS:TeleportAsync(123, { A }, Code("first"))
	end)
end)
Ask("A under way", { A }, Code("second"))
P.meet("two")
task.wait(6)
B:Kick("bye")
task.wait(3)
print("B left", B.Parent)
Ask("departed", { B }, Code("abc"))
Ask("departed, no options", { B }, nil)
Ask("A and departed", { A, B }, Code("abc"))
P.meet("three")

--- client
Names[Players.LocalPlayer] = "A"
Watch(Players.LocalPlayer)
P.meet("ready")
for _, Stage in { "one", "two", "three" } do
	P.meet(Stage)
	task.wait(0.5)
	print(`{Stage} | {table.concat(Lines, " ; ")}`)
	table.clear(Lines)
end
