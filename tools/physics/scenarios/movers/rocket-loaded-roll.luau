-- physics: frames=24 context=server tags=movers,legacy,rocket,torque studio-version=0.747
-- Measure loaded roll, low-speed drag and the pose observed by a ReachedTarget handler.
local oldGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local axis = Vector3.zAxis

local function arm(label, height, speed, initial, spin, load, fire)
	local origin = Vector3.new(0, height, 0)
	local part = PH.part({
		Name = label, Position = origin, Size = 2*Vector3.one, CanCollide = false, CanTouch = false,
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
	}, group)
	part:SetNetworkOwner(nil)

	local torque = Instance.new("Torque", part)
	torque.Attachment0 = Instance.new("Attachment", part)
	torque.RelativeTo = Enum.ActuatorRelativeTo.World
	torque.Torque = Vector3.zero
	local rocket = Instance.new("RocketPropulsion", part)
	rocket.TargetOffset, rocket.TargetRadius = origin - 100*axis, 1
	rocket.MaxSpeed, rocket.MaxThrust, rocket.CartoonFactor = speed, 16, 1
	rocket.TurnP, rocket.TurnD = 0, 128

	PH.trace(part, label)
	PH.at(3, function()
		part.AssemblyAngularVelocity = spin*axis
		part.AssemblyLinearVelocity = -initial*axis
		if fire then rocket:Fire() end
	end)
	PH.at(7, function() torque.Torque = load*axis end)
	PH.at(17, function() torque.Torque = Vector3.zero end)
	return part, rocket
end

arm("roll",      100, 30,   0,   3,  0, true)
arm("rollLoad",  106, 30,   0,   3, 16, true)
arm("loadOnly",  112, 30,   0,   3, 16, false)
arm("zero",      118,  0, 0.2,   0,  0, true)
arm("quarter",   124, 0.25, 0.2, 0,  0, true)
arm("half",      130, 0.5, 0.2,  0,  0, true)
local one, oneRocket = arm("one", 136, 1, 0.2, 0, 0, true)
local entering, enteringRocket = arm("entering", 142, 1, 0.2, 0, 0, true)

local phase = "setup"
local starts = {}
local function watchEntry(part, rocket)
	PH.watch(rocket.ReachedTarget, part.Name .. ".reached", function()
		return phase .. " " .. tostring(part.Position.Z < starts[part])
	end)
end
watchEntry(one, oneRocket)
watchEntry(entering, enteringRocket)
local run = game:GetService("RunService")
local post = run.PostSimulation:Connect(function() phase = "post" end)
local heart = run.Heartbeat:Connect(function() phase = "heartbeat" end)
for frame = 1, 24 do
	PH.at(frame, function()
		phase = "pre"
		starts[one], starts[entering] = one.Position.Z, entering.Position.Z
	end)
end
PH.at(20, function()
	oneRocket.TargetRadius = 200
	enteringRocket.TargetOffset = entering.Position - 0.1801*axis
	enteringRocket.TargetRadius = 0.18
end)

PH.run()
post:Disconnect()
heart:Disconnect()
group:Destroy()
workspace.Gravity = oldGravity
