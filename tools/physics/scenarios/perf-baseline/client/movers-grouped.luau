-- physics: frames=120 context=client tags=perf,movers perf studio-version=0.747

local scene = Instance.new("Folder", workspace)
local count = 32
local groups = {}

local function mount(className, column, lane)
	local position = Vector3.new(12 * column, 1200, 24 * lane)
	local body = PH.part({
		Size = Vector3.new(2, 1.5, 1),
		Position = position,
		CanCollide = false,
		CanTouch = false,
	}, scene)
	if column == 1 then PH.trace(body, className) end
	local mover = Instance.new(className)
	if mover:IsA("Constraint") then
		mover.Attachment0 = Instance.new("Attachment", body)
	end
	mover.Parent = body
	return mover, body
end

for column = 1, count do
	local linear = mount("LinearVelocity", column, 1)
	linear.RelativeTo = Enum.ActuatorRelativeTo.World
	linear.MaxForce = 100000

	local position, positionedBody = mount("AlignPosition", column, 2)
	position.Mode = Enum.PositionAlignmentMode.OneAttachment
	position.MaxForce = 100000
	position.Responsiveness = 14

	local orientation = mount("AlignOrientation", column, 3)
	orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orientation.MaxTorque = 100000
	orientation.Responsiveness = 14

	local force, forcedBody = mount("VectorForce", column, 4)
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ApplyAtCenterOfMass = true

	local velocity = mount("BodyVelocity", column, 5)
	velocity.MaxForce = Vector3.one * 100000
	velocity.P = 1000

	local gyro = mount("BodyGyro", column, 6)
	gyro.MaxTorque = Vector3.one * 100000
	gyro.P = 1500
	gyro.D = 100

	groups[column] = {
		linear = linear, position = position, origin = positionedBody.Position,
		orientation = orientation, force = force, mass = forcedBody.AssemblyMass,
		velocity = velocity, gyro = gyro,
	}
end

local function drive(sign)
	local velocity = Vector3.new(12 * sign, 0, 0)
	local rotation = CFrame.Angles(0, sign * 0.8, sign * 0.35)
	for _, group in groups do
		group.linear.VectorVelocity = velocity
		group.position.Position = group.origin + Vector3.new(8 * sign, 1, 0)
		group.orientation.CFrame = rotation
		group.force.Force = Vector3.new(18 * sign, workspace.Gravity, 0) * group.mass
		group.velocity.Velocity = velocity
		group.gyro.CFrame = rotation
	end
end

drive(1)
PH.at(31, function() drive(-1) end)
PH.at(61, function() drive(1) end)
PH.at(91, function() drive(-1) end)
PH.note("bodies-per-class", count)
PH.run(120)
