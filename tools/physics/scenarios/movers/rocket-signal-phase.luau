-- physics: frames=10 context=loopback tags=movers,legacy,rocket,events studio-version=0.747
-- Record which listeners see a target-radius crossing around PostSimulation and Heartbeat.
local run = game:GetService("RunService")
local isServer = run:IsServer()
local group = Instance.new("Folder", workspace)
local part = PH.part({
	Name = if isServer then "ServerBody" else "ClientBody",
	Position = Vector3.new(if isServer then 0 else 1000, 170, 0),
	Size = Vector3.one*2, CanCollide = false, CanTouch = false,
}, group)
if isServer then part:SetNetworkOwner(nil) end
PH.trace(part, "body")
local rocket = Instance.new("RocketPropulsion", part)
rocket.TargetOffset, rocket.TargetRadius = part.Position - 100*Vector3.zAxis, 1
rocket.MaxSpeed, rocket.MaxThrust, rocket.CartoonFactor = 10, 16, 1
part.AssemblyLinearVelocity = -2*Vector3.zAxis
local start = part.Position.Z
local phase = "setup"
local function watch(label)
	return PH.watch(rocket.ReachedTarget, label, function()
		return phase .. " " .. tostring(part.Position.Z < start)
	end)
end
watch("before")
local removePost = watch("throughPre")
local removeBeat = watch("throughPost")
local post = run.PostSimulation:Connect(function()
	phase = "post"
	if PH.frame() == 4 then
		watch("fromPost")
		removePost:Disconnect()
	end
end)
local beat = run.Heartbeat:Connect(function()
	phase = "heartbeat"
	if PH.frame() == 4 then
		watch("fromHeartbeat")
		removeBeat:Disconnect()
	end
end)
for i = 1,10 do
	PH.at(i, function()
		phase = "pre"
		if i == 4 then
			start = part.Position.Z
			watch("fromPre")
			rocket.TargetRadius = 200
		end
	end)
end
rocket:Fire()
PH.run()
post:Disconnect()
beat:Disconnect()
group:Destroy()
