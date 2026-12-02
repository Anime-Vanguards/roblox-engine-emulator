-- physics: frames=90 context=server tags=measurement,ball-socket,universal,joint-frame studio-version=0.747
-- Exercise the swing and twist stops together and start a universal joint with parallel secondary axes.
local group = Instance.new("Folder", workspace)
local oldGravity = workspace.Gravity
workspace.Gravity = 0

local function pair(label, x, kind, orientation)
	local base = PH.part({ Name = label .. "Base", Anchored = true, CanCollide = false, CFrame = CFrame.new(x, 32, 0) }, group)
	local moving = PH.part({ Name = label, CanCollide = false, Size = Vector3.new(2, 2, 2), CFrame = base.CFrame,
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0) }, group)
	moving:SetNetworkOwner(nil)
	local a, b = Instance.new("Attachment", base), Instance.new("Attachment", moving)
	b.CFrame = orientation
	local joint = Instance.new(kind)
	joint.Attachment0, joint.Attachment1 = a, b
	PH.trace(moving, label)
	return moving, joint, a, b
end

local ball, socket, a, b = pair("oblique", -6, "BallSocketConstraint", CFrame.Angles(0, 0, math.rad(10)))
socket.LimitsEnabled, socket.TwistLimitsEnabled = true, true
socket.UpperAngle, socket.TwistLowerAngle, socket.TwistUpperAngle = 30, -15, 25
socket.Restitution = 0.5
socket.Parent = ball
ball.AssemblyAngularVelocity = Vector3.new(4, 0, 3)

local cross, universal, c, d = pair("parallel", 6, "UniversalConstraint", CFrame.identity)
universal.Parent = cross
cross.AssemblyAngularVelocity = Vector3.new(1, 2, 3)

local function sample()
	PH.note("socket-axis-dot", a.WorldAxis:Dot(b.WorldAxis))
	PH.note("universal-secondary-dot", c.WorldSecondaryAxis:Dot(d.WorldSecondaryAxis))
end
PH.at(17, sample)
PH.at(40, function()
	socket.Enabled, universal.Enabled = false, false
	b.CFrame = CFrame.Angles(math.rad(35), 0, math.rad(20))
	d.CFrame = CFrame.Angles(math.pi/2, 0, 0)
end)
PH.at(50, function() socket.Enabled, universal.Enabled = true, true end)
PH.at(65, sample)
PH.at(89, sample)
PH.run(90)
group:Destroy()
workspace.Gravity = oldGravity
