-- physics: frames=240 context=server tags=tray,hinge,mixed-cargo perf chaotic studio-version=0.747
-- A servo tips a tray of eighty mixed parcels past its lip into a catch pan.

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

local function ball(name, size, position, anchored)
	return PH.part({
		Name = name, Shape = Enum.PartType.Ball, Size = V(size, size, size),
		Position = position, Anchored = anchored or false,
	})
end

local function arrivals(sensor, cargo)
	local seen = {}
	PH.watch(sensor.Touched, "arrival", function(other)
		if cargo[other] then seen[other] = true end
		return other.Name
	end)
	return function()
		local count = 0
		for _ in seen do count += 1 end
		return count
	end
end

local pin = block("Bearing", V(0.3, 0.3, 0.3), CF(-14, 12, 0), true)
pin.CanCollide = false
local tray = block("Tray", V(15, 0.6, 12), CF(-7, 12, 0))
local motor = joint("HingeConstraint", pin, tray, pin.CFrame * CFrame.Angles(0, -math.pi / 2, 0))
motor.ActuatorType, motor.AngularSpeed, motor.ServoMaxTorque = Enum.ActuatorType.Servo, 1.5, 4000000
local catch = block("Catch", V(46, 1, 32), CF(12, -0.5, 0), true)
local all = {}
for i = 0, 79 do
	local x, z = -12 + (i % 8) * 1.5, (math.floor(i / 8) % 5 - 2) * 1.8
	local pos = V(x, 13.15 + math.floor(i / 40) * 1.5, z)
	local p = if i % 2 == 0 then ball("Ball" .. i, 1.25, pos) else block("Box" .. i, V(1.25, 1.25, 1.25), CF(pos))
	p:SetNetworkOwner(nil)
	all[p] = true
	if i == 0 or i == 79 then PH.trace(p, "sample-" .. i) end
end
PH.at(12, function() motor.TargetAngle = -45 end)
local received = arrivals(catch, all)
PH.trace(tray, "tray")

PH.at(240, function()
	PH.note("caught", received())
	PH.note("tray-angle", motor.CurrentAngle)
end)
PH.run(240)
