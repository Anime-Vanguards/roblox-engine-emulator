-- Prepended (after prelude.luau) to each side of a paired probe (probes/loopback/<name>.luau), in r-engine's loopback run and in
-- the real engine's play session alike: a server Script and the client's job run the same probe file, each with the other
-- side's section blanked out. These helpers give the two sides a meeting point and bring the server's lines to the client,
-- which prints both sides' lines (`server: ...`, then `client: ...`).
--
-- The server's half starts with the server, before the player joins: it makes the meeting remote and the lines' value in
-- ReplicatedStorage first, so they reach the client with the join. The client's half starts once the client runs scripts.
--
-- A probe of several clients (`clients=<n>` on its parity line; the runner sets __LoopbackClients above) has n real clients,
-- each running the client's half: P.client is a client's number, its player's UserId (the real session's clients are users 1
-- to n, joined in that order; r-engine's roster gives the same ids in that order). Each client's lines go to client 1, which prints
-- the server's, then each client's (`client1: ...`, `client2: ...`).
local __LoopbackPlayers = game:GetService("Players")
local __LoopbackStorage = game:GetService("ReplicatedStorage")
local __LoopbackRunService = game:GetService("RunService")
P.side = if __LoopbackRunService:IsServer() then "server" else "client"
P.clients = __LoopbackClients or 1
P.client = if P.side == "server" then nil elseif P.clients == 1 then 1 else __LoopbackPlayers.LocalPlayer.UserId

local __LoopbackSync, __LoopbackOut
local __LoopbackArrived = {}
if P.side == "server" then
	__LoopbackSync = Instance.new("RemoteEvent")
	__LoopbackSync.Name = "__LoopbackSync"
	__LoopbackSync.OnServerEvent:Connect(function(Player, Tag, Lines)
		if Tag == "__lines" then
			-- (a client's lines at its end, for client 1 to print)
			local Out = Instance.new("StringValue")
			Out.Name = "__LoopbackLines" .. Player.UserId
			Out.Value = Lines
			Out.Parent = __LoopbackStorage
			return
		end
		__LoopbackArrived[Tag] = (__LoopbackArrived[Tag] or 0) + 1
	end)
	__LoopbackSync.Parent = __LoopbackStorage
	__LoopbackOut = Instance.new("StringValue")
	__LoopbackOut.Name = "__LoopbackLines"
	__LoopbackOut.Parent = __LoopbackStorage
else
	__LoopbackSync = __LoopbackStorage:WaitForChild("__LoopbackSync", 30)
	if __LoopbackSync then
		__LoopbackSync.OnClientEvent:Connect(function(Tag)
			__LoopbackArrived[Tag] = true
		end)
	end
end

-- The player: the client's own, or the first to join the server (waited for)
function P.player()
	if P.side == "client" then
		return __LoopbackPlayers.LocalPlayer
	end
	local Player = __LoopbackPlayers:GetPlayers()[1]
	while not Player do
		__LoopbackPlayers.PlayerAdded:Wait()
		Player = __LoopbackPlayers:GetPlayers()[1]
	end
	return Player
end

-- Each client's player, by number (P.client): on the server once all have joined, on a client once it has them all
function P.players()
	local Deadline = os.clock() + 120
	local Players = {}
	repeat
		for _, Player in __LoopbackPlayers:GetPlayers() do
			if Player.UserId >= 1 and Player.UserId <= P.clients then
				Players[Player.UserId] = Player
			end
		end
		local Count = 0
		for _ in Players do
			Count += 1
		end
		if Count < P.clients then
			task.wait()
		end
	until Count >= P.clients or os.clock() > Deadline
	return Players
end

-- Both sides at the same point: each returns once the other has reached P.meet(Tag) too, at a resumption point (the frames
-- counted from here are comparable within a side, never across sides: the two run their own frames). With several clients the
-- server waits for every client (`Clients` of them: those still in the game), then tells them all.
function P.meet(Tag, Clients)
	assert(__LoopbackSync, "no meeting remote")
	local Deadline = os.clock() + 60
	if P.side == "client" then
		__LoopbackSync:FireServer(Tag)
		while not __LoopbackArrived[Tag] and os.clock() < Deadline do
			task.wait()
		end
	else
		while (__LoopbackArrived[Tag] or 0) < (Clients or P.clients) and os.clock() < Deadline do
			task.wait()
		end
		if P.clients == 1 then
			__LoopbackSync:FireClient(P.player(), Tag)
		else
			__LoopbackSync:FireAllClients(Tag)
		end
	end
	assert(__LoopbackArrived[Tag], "the other side never met at " .. tostring(Tag))
	P.sync()
end

-- The end of a side: the server publishes its lines; the client waits for them and prints both sides' lines with `print`
-- (with several clients, a client other than the first sends its lines to the server, and client 1 prints them after its own)
function __LoopbackFinish(Lines, Print)
	if P.side == "server" then
		__LoopbackOut.Value = if #Lines == 0 then "\n" else table.concat(Lines, "\n")
		return
	end
	if P.client ~= 1 then
		__LoopbackSync:FireServer("__lines", if #Lines == 0 then "\n" else table.concat(Lines, "\n"))
		return
	end
	local Out = __LoopbackStorage:WaitForChild("__LoopbackLines", 30)
	local Deadline = os.clock() + 90
	while Out and Out.Value == "" and os.clock() < Deadline do
		task.wait()
	end
	if not Out or Out.Value == "" then
		Print("server: (no lines)")
	elseif Out.Value ~= "\n" then
		for _, Line in string.split(Out.Value, "\n") do
			Print("server: " .. Line)
		end
	end
	local Prefix = if P.clients == 1 then "client: " else "client1: "
	for _, Line in Lines do
		Print(Prefix .. Line)
	end
	for Client = 2, P.clients do
		local Theirs = __LoopbackStorage:WaitForChild("__LoopbackLines" .. Client, 90)
		if not Theirs then
			Print("client" .. Client .. ": (no lines)")
		elseif Theirs.Value ~= "\n" then
			for _, Line in string.split(Theirs.Value, "\n") do
				Print("client" .. Client .. ": " .. Line)
			end
		end
	end
end
