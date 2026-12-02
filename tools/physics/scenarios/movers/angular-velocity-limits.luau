-- physics: frames=44 context=server tags=movers,angular-velocity,torque studio-version=0.747
-- Resolve the torque axes for a compound angular-velocity target and an off-axis disturbance.
local savedGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local box = Vector3.one * 2
local density = PhysicalProperties.new(1, 0, 0)
local target = Vector3.new(2, 3, 4)
local turn = CFrame.Angles(0.31, -0.22, 0.41)

local function body(label, pos, size, anchored)
	local part = PH.part({
		Name = label, Position = pos, Size = size, Anchored = anchored, CanCollide = false, CanTouch = false,
		CustomPhysicalProperties = density,
	}, group)
	if not anchored then
		part:SetNetworkOwner(nil)
		PH.trace(part, label)
	end
	return part
end

local function arm(label, height, mode, size, spin, free)
	local a = body(label, Vector3.new(0, height, 0), size, false)
	local first = Instance.new("Attachment", a)
	first.CFrame = turn
	local b = body(label .. ".ref", Vector3.new(5, height, 0), size, not free)
	local second = Instance.new("Attachment", b)
	second.CFrame = turn
	local drive = Instance.new("AngularVelocity")
	drive.RelativeTo = Enum.ActuatorRelativeTo[mode]
	drive.Attachment0, drive.Attachment1 = first, second
	drive.AngularVelocity, drive.MaxTorque = target, 16
	drive.ReactionTorqueEnabled, drive.Parent = free, a
	a.AssemblyAngularVelocity = spin
	PH.at(15, function() a.AssemblyAngularVelocity += Vector3.new(-2, 4, -1) end)
	PH.at(24, function()
		first.CFrame = first.CFrame * CFrame.Angles(0.4, 0.2, -0.15)
		second.CFrame = second.CFrame * CFrame.Angles(-0.2, 0.3, 0.25)
	end)
	PH.at(33, function() drive.AngularVelocity = Vector3.new(-4, 1, 2) end)
end

arm("world",       100, "World",       box, Vector3.zero, false)
arm("worldKick",   108, "World",       box, Vector3.new(1, -3, 0.5), false)
arm("first",       116, "Attachment0", box, Vector3.zero, false)
arm("second",      124, "Attachment1", box, Vector3.zero, false)
arm("react",       132, "Attachment1", box, Vector3.zero, true)
arm("rectangle",   140, "Attachment1", Vector3.new(2, 4, 6), Vector3.zero, false)
local clock = body("clock", Vector3.new(0, 180, 0), box, false)
clock.AssemblyLinearVelocity = Vector3.xAxis * 12
PH.watch(game:GetService("RunService").PostSimulation, "dt", function(dt) return string.format("%.9g", dt) end)

PH.run()
group:Destroy()
workspace.Gravity = savedGravity
