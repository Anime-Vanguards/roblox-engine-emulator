-- physics: frames=770 context=loopback clients=2 tags=loopback,ownership,sleep,awake-count
-- Workspace:GetNumAwakeParts on a playing client and on its server, frame by frame, for assemblies the server, this
-- client, another client and nobody but this client (local parts) own, each still (asleep about half a second after
-- birth) or drifting at 3 stud/s (awake) in zero gravity: 1 part for the server's, 2 for this client's, 4 for the other
-- client's and 8 for the local ones, so the count tells them apart. Then the drifting server part and the sleeping
-- 2-part group change owners. The client asks the server for each step through a RemoteEvent; the server's handler makes
-- the change and numbers it in an attribute, 50 frames apart. A step reaches the client a varying 3-6 frames later in
-- Studio's lockstep session (network time), so each side notes its own count from 2 frames before to 20 frames after
-- the step, then 40 frames after it (asleep or not): the server from the frame its handler ran, the client from the
-- frame the step's number arrived (a local part from the frame the client made it). The frame a part falls asleep
-- depends on when in the session it was made (30 or 31 frames counted), which this scene leaves to the sleep scenes.
--- server
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local V = Vector3.new
workspace.Gravity = 0
-- (the recording client names itself first: a session's player order is not its clients' order)
local recorder, other
PH.note("players", #Players:GetPlayers())
local roles = Instance.new("Folder")
roles.Name = "OwnershipRoles"
roles:SetAttribute("Step", 0)
roles.Parent = workspace
local tick, counts, steps = 0, {}, {}
local counting = RunService.PostSimulation:Connect(function()
	tick += 1
	counts[tick] = workspace:GetNumAwakeParts()
end)

-- `count` 1-stud cubes in a row along +x, welded to the first, at lane z: still, or drifting along +x at 3 stud/s
local function group(name, count, z, drift)
	local root
	for i = 1, count do
		local part = PH.part({ Name = name .. i, Size = V(1, 1, 1), Position = V(i * 1.5, 20, z) })
		if root then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1, weld.Parent = root, part, root
		else root = part end
	end
	if drift then root.AssemblyLinearVelocity = V(3, 0, 0) end
	return root
end
local owners = { server = false }
local made = {}
local actions = {
	["s-still"] = function() made.S1 = group("S1", 1, 0, false) made.S1:SetNetworkOwner(nil) end,
	["s-drift"] = function() made.S2 = group("S2", 1, 20, true) made.S2:SetNetworkOwner(nil) end,
	["c-still"] = function() made.C1 = group("C1", 2, 40, false) made.C1:SetNetworkOwner(recorder) end,
	["c-drift"] = function() made.C2 = group("C2", 2, 60, true) made.C2:SetNetworkOwner(recorder) end,
	["o-still"] = function() made.O1 = group("O1", 4, 80, false) made.O1:SetNetworkOwner(other) end,
	["o-drift"] = function() made.O2 = group("O2", 4, 100, true) made.O2:SetNetworkOwner(other) end,
}
local done = false
local remote = Instance.new("RemoteEvent")
remote.Name = "OwnershipAction"
local listening = remote.OnServerEvent:Connect(function(player, action, target, owner)
	if action == "hello" and not recorder then
		recorder = player
		for _, someone in Players:GetPlayers() do if someone ~= player then other = someone end end
		owners.recorder, owners.other = recorder, other
		for name, who in { Recorder = recorder, Other = other } do
			local value = Instance.new("ObjectValue")
			value.Name, value.Value, value.Parent = name, who, roles
		end
		return
	end
	if player ~= recorder then return end
	if action == "done" then done = true return end
	if action == "owner" then
		local who = owners[owner]
		made[target]:SetNetworkOwner(if who then who else nil)
		action = target .. ">" .. owner
	else
		actions[action]()
	end
	-- (the handler runs before the next frame's physics)
	table.insert(steps, { action, tick + 1 })
	roles:SetAttribute("Step", #steps)
end)
remote.Parent = workspace
PH.run()
local waited = 0
while (not done or #steps > 0 and tick < steps[#steps][2] + 40) and waited < 900 do task.wait() waited += 1 end
listening:Disconnect()
counting:Disconnect()
for _, step in steps do
	local around = {}
	for f = step[2] - 2, step[2] + 20 do table.insert(around, counts[f] or -1) end
	PH.note("server " .. step[1], table.concat(around, " ") .. " / " .. (counts[step[2] + 40] or -1))
end

--- client
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local V = Vector3.new
local roles = workspace:WaitForChild("OwnershipRoles", 15)
local remote = workspace:WaitForChild("OwnershipAction", 15)
-- (both are there when the client joins: nothing may wait before PH.run, where the birth witness times the client)
remote:FireServer("hello")
PH.note("initial", workspace:GetNumAwakeParts())
local tick, counts, arrivals = 0, {}, {}
local known = roles:GetAttribute("Step") or 0
local counting = RunService.PostSimulation:Connect(function()
	tick += 1
	counts[tick] = workspace:GetNumAwakeParts()
	local step = roles:GetAttribute("Step") or 0
	for n = known + 1, step do arrivals[n] = tick end
	known = math.max(known, step)
end)
local labels, locals = {}, {}
local function local8(z, drift)
	local root
	for i = 1, 8 do
		local part = PH.part({ Name = "L" .. z .. "_" .. i, Size = V(1, 1, 1), Position = V(i * 1.5, 20, z) })
		if root then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1, weld.Parent = root, part, root
		else root = part end
	end
	if drift then root.AssemblyLinearVelocity = V(3, 0, 0) end
end
local schedule = {
	{ 5, "s-still" }, { 55, "s-drift" }, { 105, "c-still" }, { 155, "c-drift" }, { 205, "o-still" }, { 255, "o-drift" },
	-- the drifting 1-part server group, then the sleeping 2-part client group, from owner to owner
	{ 405, "owner", "S2", "recorder" }, { 455, "owner", "S2", "other" }, { 505, "owner", "S2", "recorder" }, { 555, "owner", "S2", "server" },
	{ 605, "owner", "C1", "server" }, { 655, "owner", "C1", "recorder" }, { 705, "owner", "C1", "other" },
}
for _, entry in schedule do
	table.insert(labels, if entry[2] == "owner" then entry[3] .. ">" .. entry[4] else entry[2])
	PH.at(entry[1], function() remote:FireServer(table.unpack(entry, 2)) end)
end
-- (an action runs before its frame's physics: the frame's count is the next PostSimulation's)
for frame, made in { [305] = { "l-still", 120, false }, [355] = { "l-drift", 140, true } } do
	PH.at(frame, function() local8(made[2], made[3]) table.insert(locals, { made[1], tick + 1 }) end)
end
PH.run()
local function last()
	local latest = 0
	for _, at in arrivals do latest = math.max(latest, at) end
	for _, entry in locals do latest = math.max(latest, entry[2]) end
	return latest
end
local waited = 0
while (#arrivals < #labels or tick < last() + 40) and waited < 900 do task.wait() waited += 1 end
counting:Disconnect()
PH.note("roles", tostring(roles:WaitForChild("Recorder", 15).Value == Players.LocalPlayer) .. " "
	.. tostring(roles:WaitForChild("Other", 15).Value ~= nil and roles.Other.Value ~= Players.LocalPlayer))
local function around(at)
	local values = {}
	for f = at - 2, at + 20 do table.insert(values, counts[f] or -1) end
	return table.concat(values, " ") .. " / " .. (counts[at + 40] or -1)
end
for n, label in labels do PH.note("client " .. label, if arrivals[n] then around(arrivals[n]) else "never arrived") end
for _, entry in locals do PH.note("client " .. entry[1], around(entry[2])) end
remote:FireServer("done")
