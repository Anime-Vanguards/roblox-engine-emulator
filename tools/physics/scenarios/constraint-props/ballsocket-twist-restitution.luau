-- physics: frames=120 context=server tags=ball-socket,twist,limits,restitution,constraint-props
-- A hanging bar on a ball socket with twist limits of -20..20 degrees (Restitution 0.6) is spun about its twist axis and rebounds off the stops.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local down = CFrame.Angles(0, 0, -math.pi / 2)
local hook = PH.part({ Name = "Hook", Size = V(1, 1, 1), Position = V(0, 20, 0), Anchored = true, CanCollide = false })
local bar = PH.part({ Name = "Bar", Size = V(3, 6, 0.5), Position = V(0, 17, 0), CanCollide = false })
local socket = Instance.new("BallSocketConstraint")
socket.Attachment0 = attach(hook, down)
socket.Attachment1 = attach(bar, CFrame.new(0, 3, 0) * down)
socket.LimitsEnabled = true
socket.UpperAngle = 45
socket.TwistLimitsEnabled = true
socket.TwistLowerAngle = -20
socket.TwistUpperAngle = 20
socket.Restitution = 0.6
socket.Parent = hook
PH.trace(bar)
PH.at(10, function() bar.AssemblyAngularVelocity = V(0, 4, 0) end)

PH.run()
