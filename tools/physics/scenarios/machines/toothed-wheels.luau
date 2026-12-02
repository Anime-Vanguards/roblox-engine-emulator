-- physics: frames=210 context=server tags=hinge,motor,gear chaotic studio-version=0.747
-- A driven eight-tooth wheel turns an unpowered neighbour through tooth contact.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local CF = CFrame.new

local function block(name, size, cf, anchored)
	return PH.part({ Name = name, Size = size, CFrame = cf, Anchored = anchored or false })
end

local function attachment(part, worldFrame)
	local a = Instance.new("Attachment")
	a.CFrame = part.CFrame:ToObjectSpace(worldFrame)
	a.Parent = part
	return a
end

local function joint(kind, first, second, firstFrame, secondFrame)
	local constraint = Instance.new(kind)
	constraint.Attachment0 = attachment(first, firstFrame)
	constraint.Attachment1 = attachment(second, secondFrame or firstFrame)
	constraint.Parent = first
	return constraint
end

local function weld(first, second)
	local link = Instance.new("WeldConstraint")
	link.Part0 = first
	link.Part1 = second
	link.Parent = first
end

local function gear(name, x, phase)
	local hub = block(name, V(2.5, 2.5, 1), CF(x, 6, 0))
	local contactTooth
	for i = 0, 7 do
		local pose = hub.CFrame * CFrame.Angles(0, 0, phase + i * math.pi / 4) * CF(2.1, 0, 0)
		local tooth = block("Tooth", V(1.7, 0.72, 1), pose)
		weld(hub, tooth)
		if i == 0 then contactTooth = tooth end
	end
	local pin = block("Bearing", V(0.2, 0.2, 0.2), hub.CFrame, true)
	pin.CanCollide = false
	return hub, joint("HingeConstraint", pin, hub, hub.CFrame * CFrame.Angles(0, -math.pi / 2, 0)), contactTooth
end
local driver, motor = gear("Drive", 0, 0)
local follower, bearing, tooth = gear("Follower", 5, math.pi / 8)
motor.ActuatorType, motor.AngularVelocity, motor.MotorMaxTorque = Enum.ActuatorType.Motor, 2.2, 80000
local rotation = 0
local lastAngle = bearing.CurrentAngle
for f = 1, 210 do PH.at(f, function()
	local angle = bearing.CurrentAngle
	rotation += math.rad((angle - lastAngle + 180) % 360 - 180)
	lastAngle = angle
end) end
PH.trace(driver, "driver")
PH.trace(follower, "follower")
PH.watch(tooth.Touched, "tooth-contact")

PH.at(210, function()
	PH.note("follower-turn", rotation)
end)
PH.run(210)
