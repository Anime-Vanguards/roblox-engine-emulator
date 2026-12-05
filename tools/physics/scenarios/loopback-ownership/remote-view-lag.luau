-- physics: frames=640 context=loopback clients=2 tags=loopback,ownership,replication,remote-view
-- How late each side shows a body another side simulates, frame by frame, and what a view does at a handover: the
-- measurement behind band scoring of remote views and the receive buffer. Three 1-stud cubes in zero gravity, made by the
-- server before the client joins, start drifting along +x at 3 stud/s under the server once the recording client names
-- itself. 30 frames later the server gives C to the recording client and O to the other client (which runs nothing): a
-- client keeps a body moving only when it was moving in its view when it got it. 220 frames after that the server takes
-- C back and gives S to the recording client, and 180 frames later it gives C back and takes S back; each change comes
-- before that frame's physics. Each body is traced on both sides; an owner's own trace is a straight line, so a view's
-- lag reads as the owner's frame with the same x (O's owner is not traced: the server's view of O is the reference for
-- the client's). Three more lanes show what a new owner starts from: R is given to the recording client in the handler
-- that starts the others, still at rest in its view, with the server's velocity write in the same handler; W drifts under
-- the server and gets a new velocity (6 stud/s) in the handler that gives it to the recording client at +30; V is given
-- to it at +30 like C and gets the server's velocity write (6 stud/s) at +100. The server numbers the start and each
-- change in an attribute, the client notes the frame each number reaches it (cross-check only).
--- server
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local V = Vector3.new
workspace.Gravity = 0
local roles = Instance.new("Folder")
roles.Name = "LagRoles"
roles:SetAttribute("Step", 0)
roles.Parent = workspace
local made = {}
for i, name in { "S", "C", "O", "R", "W", "V" } do
	made[name] = PH.trace(PH.part({ Name = "Lag" .. name, Size = V(1, 1, 1), Position = V(0, 20, (i - 1) * 20),
		CanCollide = false, CanTouch = false }), name)
	made[name]:SetNetworkOwner(nil)
end
-- (the recording client names itself first: a session's player order is not its clients' order)
local owners = {}
local tick, start, steps = 0, nil, {}
local remote = Instance.new("RemoteEvent")
remote.Name = "LagHello"
local listening = remote.OnServerEvent:Connect(function(player)
	if owners.recorder then return end
	owners.recorder = player
	for _, someone in Players:GetPlayers() do if someone ~= player then owners.other = someone end end
	for _, part in made do part.AssemblyLinearVelocity = V(3, 0, 0) end
	made.R:SetNetworkOwner(owners.recorder)
	-- (the handler runs before the next frame's physics)
	start = tick + 1
	table.insert(steps, start)
	roles:SetAttribute("Step", #steps)
end)
remote.Parent = workspace
local handovers = {
	[30] = { C = "recorder", O = "other", W = "recorder", V = "recorder" }, [100] = {},
	[250] = { C = "server", S = "recorder" }, [430] = { C = "recorder", S = "server" },
}
local writes = { [30] = "W", [100] = "V" }
local stepping = RunService.PreSimulation:Connect(function()
	tick += 1
	local due = start and handovers[tick - start]
	if not due then return end
	local written = writes[tick - start]
	if written then made[written].AssemblyLinearVelocity = V(6, 0, 0) end
	for name, who in due do made[name]:SetNetworkOwner(owners[who]) end
	table.insert(steps, tick)
	roles:SetAttribute("Step", #steps)
end)
PH.run()
listening:Disconnect()
stepping:Disconnect()
PH.note("steps", table.concat(steps, " "))

--- client
local RunService = game:GetService("RunService")
-- (all of it is there when the client joins: nothing may wait before PH.run, where the birth witness times the client)
local roles = workspace:WaitForChild("LagRoles", 15)
local remote = workspace:WaitForChild("LagHello", 15)
for _, name in { "S", "C", "O", "R", "W", "V" } do PH.trace(workspace:WaitForChild("Lag" .. name, 15), name) end
remote:FireServer("hello")
local tick, known, arrivals = 0, 0, {}
local counting = RunService.PostSimulation:Connect(function()
	tick += 1
	local step = roles:GetAttribute("Step") or 0
	for n = known + 1, step do arrivals[n] = tick end
	known = math.max(known, step)
end)
PH.run()
counting:Disconnect()
local list = {}
for n = 1, known do table.insert(list, arrivals[n] or "-") end
PH.note("arrivals", table.concat(list, " "))
