-- physics: frames=180 context=server tags=scale,model,hinge,motor,rope,constraints
-- A model holding a motor-driven hinge wheel and a rope pendulum on an anchored frame is scaled to 2 with Model:ScaleTo at PH60 and to 0.75 at PH120; attachment offsets, rope length and the parts all scale.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local model = Instance.new("Model")
local frame = PH.part({ Name = "Frame", Size = V(1, 1, 1), Position = V(0, 12, 0), Anchored = true, CanCollide = false }, model)
local wheel = PH.part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = V(0.5, 4, 4), Position = V(0, 12, 2), CanCollide = false }, model)
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0 = attach(frame, CFrame.new(0, 0, 2) * CFrame.Angles(0, math.pi / 2, 0))
hinge.Attachment1 = attach(wheel, CFrame.identity)
hinge.ActuatorType = Enum.ActuatorType.Motor
hinge.MotorMaxTorque = 100000
hinge.AngularVelocity = 3
hinge.Parent = frame
local bob = PH.part({ Name = "Bob", Size = V(1, 1, 1), Position = V(3, 9, -2), CanCollide = false }, model)
local rope = Instance.new("RopeConstraint")
rope.Attachment0 = attach(frame, CFrame.new(0, 0, -2))
rope.Attachment1 = attach(bob, CFrame.identity)
rope.Length = 5
rope.Parent = frame
model.PrimaryPart = frame
model.Parent = workspace
PH.trace(wheel)
PH.trace(bob)
PH.at(60, function() model:ScaleTo(2) end)
PH.at(61, function() PH.note("rope-length-2", rope.Length) end)
PH.at(120, function() model:ScaleTo(0.75) end)
PH.at(121, function() PH.note("rope-length-075", rope.Length) end)

PH.run()
