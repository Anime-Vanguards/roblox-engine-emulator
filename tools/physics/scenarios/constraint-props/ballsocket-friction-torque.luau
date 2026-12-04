-- physics: frames=150 context=server tags=ball-socket,friction-torque,constraint-props
-- Two ball-socket pendulums released from 60 degrees, with MaxFrictionTorque 0 and 40.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local tilt = CFrame.Angles(0, 0, math.rad(60))
for i, friction in { 0, 40 } do
	local z = -6 + 12 * (i - 1)
	local hook = PH.part({ Name = "Hook" .. i, Size = V(1, 1, 1), Position = V(0, 20, z), Anchored = true, CanCollide = false })
	local rodCF = CFrame.new(0, 20, z) * tilt * CFrame.new(0, -3, 0)
	local rod = PH.part({ Name = "Pendulum" .. friction, Size = V(0.5, 6, 0.5), CFrame = rodCF, CanCollide = false })
	local socket = Instance.new("BallSocketConstraint")
	socket.Attachment0 = attach(hook, CFrame.identity)
	socket.Attachment1 = attach(rod, CFrame.new(0, 3, 0))
	socket.MaxFrictionTorque = friction
	socket.Parent = hook
	PH.trace(rod)
end

PH.run()
