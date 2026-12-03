-- physics: frames=80 context=loopback tags=ownership,replication
-- Trace a server-created moving part on both roles during the handoff-return ownership sequence.
--- server
local player = assert(game:GetService("Players"):GetPlayers()[1], "connected player required")

workspace.Gravity = 0

local body = PH.part({
	Name = "OwnerProbehandoffreturn",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 25, 0),
	CanCollide = false,
})

body:SetNetworkOwner(nil)

local function noteOwner(label)
	local owner = body:GetNetworkOwner()
	PH.note(label, if owner == player then "client" elseif owner == nil then "server" else "other")
	PH.note(label .. "-auto", body:GetNetworkOwnershipAuto())
end

PH.trace(body)

PH.at(4, function()
	body.AssemblyLinearVelocity = Vector3.new(4, 0, 0)
end)

PH.at(25, function()
	body:SetNetworkOwner(player)
	noteOwner("first")
end)

PH.at(50, function()
	body:SetNetworkOwner(nil)
	noteOwner("second")
end)

PH.run()



--- client
local body = assert(workspace:WaitForChild("OwnerProbehandoffreturn", 5), "body did not replicate")

PH.trace(body)

PH.run()
