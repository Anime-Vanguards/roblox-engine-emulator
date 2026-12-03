-- physics: frames=168 context=server tags=kart,lap,actuator
-- A seatless kart follows four scripted throttle and heading commands around a square lap.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local function ball(name, x, y, z, diameter)
	local p = block(name, x, y, z, Vector3.one * diameter)
	p.Shape = Enum.PartType.Ball
	return p
end

local function floor()
	return block("Floor", 0, -0.5, 0, V(140, 1, 100), true)
end

local function weld(first, second)
	local link = Instance.new("WeldConstraint")
	link.Part0 = first
	link.Part1 = second
	link.Parent = first
	return link
end

floor()
local body = block("Kart", -7, 1.05, -7, V(3, 0.8, 2))
for _, x in {-1, 1} do
	for _, z in {-1, 1} do
		local runner = ball("Runner", -7 + x, 0.65, -7 + z, 1.25)
		runner.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.05, 0)
		weld(body, runner)
	end
end
local center = Instance.new("Attachment", body)
local drive = Instance.new("LinearVelocity")
drive.Attachment0 = center
drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
drive.PrimaryTangentAxis = V(1, 0, 0)
drive.SecondaryTangentAxis = V(0, 0, 1)
drive.MaxForce = 9000
drive.Parent = body
local steering = Instance.new("AlignOrientation")
steering.Mode = Enum.OrientationAlignmentMode.OneAttachment
steering.Attachment0 = center
steering.MaxTorque = 6000
steering.Responsiveness = 14
steering.Parent = body
local inputs = {Vector2.new(21, 0), Vector2.new(0, 21), Vector2.new(-21, 0), Vector2.new(0, -21)}
for i, command in inputs do
	PH.at(1 + (i - 1) * 40, function()
		drive.PlaneVelocity = command
		steering.CFrame = CFrame.Angles(0, -math.atan2(command.Y, command.X), 0)
	end)
end
PH.at(161, function() drive.PlaneVelocity = Vector2.zero end)
PH.trace(body)
PH.run()
