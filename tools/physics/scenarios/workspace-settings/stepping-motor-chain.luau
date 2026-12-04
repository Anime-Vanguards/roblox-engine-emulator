-- physics: frames=150 context=server tags=stepping,hinge,motor,chain,workspace-settings
-- A fast hinge motor (30 rad/s) spins a crank that swings a three-link ball-socket chain; capture with --stepping Fixed and Adaptive to compare the chain.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local post = PH.part({ Name = "Post", Size = V(1, 1, 1), Position = V(0, 15, 0), Anchored = true, CanCollide = false })
local crank = PH.part({ Name = "Crank", Size = V(3, 0.5, 0.5), Position = V(1.5, 15, 1), CanCollide = false })
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0 = attach(post, CFrame.new(0, 0, 1) * CFrame.Angles(0, math.pi / 2, 0))
hinge.Attachment1 = attach(crank, CFrame.new(-1.5, 0, 0) * CFrame.Angles(0, math.pi / 2, 0))
hinge.ActuatorType = Enum.ActuatorType.Motor
hinge.MotorMaxTorque = 1e6
hinge.AngularVelocity = 30
hinge.Parent = post
PH.trace(crank)
local previous, offset = crank, CFrame.new(1.5, 0, 0)
for k = 1, 3 do
	local link = PH.part({ Name = "Link" .. k, Size = V(0.5, 2, 0.5), Position = V(3, 15 - 2 * k + 1, 1), CanCollide = false })
	local socket = Instance.new("BallSocketConstraint")
	socket.Attachment0 = attach(previous, offset)
	socket.Attachment1 = attach(link, CFrame.new(0, 1, 0))
	socket.Parent = link
	previous, offset = link, CFrame.new(0, -1, 0)
	PH.trace(link)
end

PH.run()
