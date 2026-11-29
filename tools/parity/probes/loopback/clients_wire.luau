-- parity: loopback clients=2
-- Instances on the wire between a server and two real clients (src/loopback/wire.rs, a session of several clients): an
-- instance only client 1 has (one it made itself), one in client 1's PlayerGui that the server passes on to client 2 alone and
-- to both, one in ReplicatedStorage, a server-only one, another player's Player; inside tables too, and as a call's results.
local Storage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local function Show(Value)
	if typeof(Value) == "Instance" then
		return "<" .. Value.Name .. ">"
	elseif type(Value) == "table" then
		local Keys = {}
		for Key, Item in Value do
			table.insert(Keys, tostring(Key) .. "=" .. Show(Item))
		end
		table.sort(Keys)
		return "{" .. table.concat(Keys, ",") .. "}"
	end
	return tostring(Value)
end
local function Pack(...)
	local Parts = { "n=" .. select("#", ...) }
	for Index = 1, select("#", ...) do
		table.insert(Parts, Show((select(Index, ...))))
	end
	return table.concat(Parts, " ")
end
--- server
Players.CharacterAutoLoads = false
local All = P.players()
local Wire = Instance.new("RemoteEvent")
Wire.Name = "Wire"
Wire.Parent = Storage
local Ask = Instance.new("RemoteFunction")
Ask.Name = "Ask"
Ask.Parent = Storage
local Shared = Instance.new("Folder")
Shared.Name = "Shared"
Shared.Parent = Storage
local Hidden = Instance.new("Folder")
Hidden.Name = "Hidden"
Hidden.Parent = game:GetService("ServerStorage")
local Gui = Instance.new("Folder")
Gui.Name = "GuiOne"
Gui.Parent = All[1]:WaitForChild("PlayerGui", 10)
local Got = {}
Wire.OnServerEvent:Connect(function(Player, Label, ...)
	table.insert(Got, Player.UserId .. " " .. Label .. " " .. Pack(...))
end)
Ask.OnServerInvoke = function(Player)
	return Gui, Shared, { gui = Gui, shared = Shared }, All[1]
end
P.meet("ready")
P.meet("sent")
-- (two clients' events arrive in either order: sorted)
table.sort(Got)
for _, Line in Got do
	print("got " .. Line)
end
Wire:FireClient(All[2], "to2", Gui, Shared, Hidden, { gui = Gui, shared = Shared, hidden = Hidden })
Wire:FireAllClients("toall", Gui, Shared, All[1], All[2])
P.meet("passed")
P.meet("asked")
--- client
local Mine = P.player()
local All = P.players()
local Wire = Storage:WaitForChild("Wire", 30)
local Ask = Storage:WaitForChild("Ask", 30)
local Received = {}
Wire.OnClientEvent:Connect(function(Label, ...)
	table.insert(Received, Label .. " " .. Pack(...))
end)
P.meet("ready")
if P.client == 1 then
	local Own = Instance.new("Part")
	Own.Name = "Own"
	Own.Anchored = true
	Own.Parent = workspace
	local Gui = Mine.PlayerGui:WaitForChild("GuiOne", 10)
	Wire:FireServer("own", Own, { own = Own, gui = Gui })
	Wire:FireServer("gui", Gui, Storage:FindFirstChild("Shared"))
else
	Wire:FireServer("other", All[1], All[2])
end
for _ = 1, 20 do
	task.wait()
end
P.meet("sent")
local Deadline = os.clock() + 20
while #Received < (if P.client == 2 then 2 else 1) and os.clock() < Deadline do
	task.wait()
end
for _, Line in Received do
	print("received " .. Line)
end
P.meet("passed")
print("asked " .. Pack(Ask:InvokeServer()))
P.meet("asked")
