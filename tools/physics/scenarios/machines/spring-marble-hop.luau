-- physics: frames=120 context=server tags=torsion-spring,hinge,contact chaotic studio-version=0.747
-- A torsion spring turns a released paddle and lifts a marble through an overhead scoring zone.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new

PH.part({ Name = "Floor", Size = V(50, 1, 24), Position = V(0, -0.5, 0), Anchored = true })
local pin = PH.part({ Name = "Pin", Size = V(0.3, 0.3, 0.3), Position = V(0, 3, 0), Anchored = true, CanCollide = false })
local paddle = PH.part({ Name = "Paddle", Size = V(5.8, 0.5, 2.4), Position = V(2.9, 3, 0), Anchored = true })
local marble = PH.part({ Name = "Marble", Shape = Enum.PartType.Ball, Size = V(1.2, 1.2, 1.2), Position = V(4.5, 3.87, 0) })
local zone = PH.part({ Name = "ScoreZone", Size = V(40, 0.6, 14), Position = V(0, 7.6, 0), Anchored = true, CanCollide = false })

local function attachment(part, worldFrame)
	local result = Instance.new("Attachment")
	result.CFrame = part.CFrame:ToObjectSpace(worldFrame)
	result.Parent = part
	return result
end

local pivotFrame = pin.CFrame * CFrame.Angles(0, -math.pi / 2, 0)
local armPivot = attachment(paddle, pivotFrame)
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0 = attachment(pin, pivotFrame)
hinge.Attachment1 = armPivot
hinge.LimitsEnabled = true
hinge.LowerAngle, hinge.UpperAngle = -3, 34
hinge.Parent = pin

-- Both bearings share an axis. The spring's secondary axis sets its unloaded angle.
local spring = Instance.new("TorsionSpringConstraint")
spring.Attachment0 = attachment(pin, pivotFrame * CFrame.Angles(math.rad(50), 0, 0))
spring.Attachment1 = armPivot
spring.Stiffness, spring.Damping, spring.MaxTorque = 36000, 100, 50000
spring.Parent = pin

local active, scored, released = false, false, false
local startY, peak = marble.Position.Y, marble.Position.Y
PH.watch(zone.Touched, "zone-contact", function(part)
	if active and part == marble then scored = true end
	return part.Name
end)
PH.watch(marble.TouchEnded, "left-support", function(part)
	if active and part == paddle then released = true end
	return part.Name
end)
PH.at(15, function()
	active = true
	paddle.Anchored = false
	paddle:SetNetworkOwner(nil)
	marble:SetNetworkOwner(nil)
end)
for frame = 15, 120 do
	PH.at(frame, function() peak = math.max(peak, marble.Position.Y) end)
end
PH.trace(paddle, "paddle")
PH.trace(marble, "marble")
PH.at(120, function()
	PH.note("zone-hit", if scored then 1 else 0)
	PH.note("left-paddle", if released then 1 else 0)
	PH.note("marble-rise", peak - startY)
end)
PH.run(120)
