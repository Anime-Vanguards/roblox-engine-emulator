-- physics: frames=58 context=client tags=movers,legacy,gains,velocity studio-version=0.747
-- Measure a default BodyGyro through target and spin changes, alongside three unit-speed drives.
local savedGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local x, y = Vector3.xAxis, Vector3.yAxis
local post = game:GetService("RunService").PostSimulation
PH.watch(post, "dt", function(dt) return string.format("%.9g", dt) end)

local function cube(label, height)
	local part = PH.part({ Name = label, Position = Vector3.new(0,height,0), Size = Vector3.one }, group)
	PH.trace(part, label)
	return part
end

local clock = cube("clock", 175)
clock.AssemblyLinearVelocity = x*12

local function gyro(label, height, p, d)
	local body = cube(label, height)
	local drive = Instance.new("BodyGyro")
	if p then drive.P, drive.D = p, d end
	drive.CFrame = CFrame.Angles(math.rad(1),0,0)
	drive.Parent = body
	PH.at(12, function() drive.CFrame = CFrame.Angles(math.rad(-4),0,0) end)
	PH.at(25, function() body.AssemblyAngularVelocity = 0.4*x end)
	PH.at(42, function() drive.CFrame = CFrame.Angles(math.rad(2),0,0) end)
end

gyro("default",    70)
gyro("explicit",   76, 3000, 500)
gyro("d16",        82, 3000, 16)
gyro("d240",       88, 3000, 240)
gyro("d384",       94, 3000, 384)
gyro("d700",      100, 3000, 700)
gyro("d1250",     106, 3000, 1250)
gyro("lowP",      112, 64,   500)
gyro("lowGain",   118, 64,   16)

local function velocity(label, height, class)
	local body = cube(label, height)
	local drive = Instance.new(class)
	local angular = class == "BodyAngularVelocity"
	if class == "LinearVelocity" then
		drive.Attachment0 = Instance.new("Attachment", body)
	end
	local function target(v)
		if angular then drive.AngularVelocity = v
		elseif class == "BodyVelocity" then drive.Velocity = v
		else drive.VectorVelocity = v end
	end
	target(x)
	drive.Parent = body
	PH.at(12, function() target(-x) end)
	PH.at(25, function()
		if angular then body.AssemblyAngularVelocity += y
		else body.AssemblyLinearVelocity += y end
	end)
	PH.at(42, function() target(0.5*x) end)
end

velocity("linear",          130, "LinearVelocity")
velocity("legacyLinear",    136, "BodyVelocity")
velocity("legacyAngular",   142, "BodyAngularVelocity")

PH.run()
group:Destroy()
workspace.Gravity = savedGravity
