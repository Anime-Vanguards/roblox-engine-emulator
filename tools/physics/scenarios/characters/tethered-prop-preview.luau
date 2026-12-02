-- physics: frames=135 context=client tags=animation-constraint,weld,rope,accessory studio-version=0.747
-- A local mannequin raises a tethered prop, opens its grip and drops the prop through a gate. The rope catches it above the floor.

local V = Vector3.new
local model = Instance.new("Model")
model.Name = "DisplayRig"
local function limb(name, size, pos)
	return PH.part({ Name = name, Size = size, Position = pos, CanCollide = false }, model)
end
local function motor(name, first, second)
	local m = Instance.new("Motor6D")
	m.Name, m.Part0, m.Part1 = name, first, second
	m.C0 = first.CFrame:ToObjectSpace(second.CFrame)
	m.Parent = first
end
local function attachment(body, at)
	local a = Instance.new("Attachment")
	a.Position, a.Parent = at, body
	return a
end

local root = limb("HumanoidRootPart", V(2, 2, 1), V(0, 9, 0))
root.Anchored = true
local torso = limb("Torso", V(2, 2, 1), root.Position)
motor("RootJoint", root, torso)
motor("Neck", torso, limb("Head", V(2, 1, 1), V(0, 10.5, 0)))
motor("Left Shoulder", torso, limb("Left Arm", V(1, 2, 1), V(-1.5, 9, 0)))
for _, side in { -1, 1 } do
	local prefix = if side < 0 then "Left" else "Right"
	motor(prefix .. " Hip", torso, limb(prefix .. " Leg", V(1, 2, 1), V(0.5 * side, 7, 0)))
end
local arm = limb("Right Arm", V(1, 2, 1), V(1.5, 9, 0))
local shoulder = Instance.new("AnimationConstraint")
shoulder.Attachment0 = attachment(torso, V(1.5, 1, 0))
shoulder.Attachment1 = attachment(arm, V(0, 1, 0))
shoulder.IsKinematic = true
shoulder.MaxForce, shoulder.MaxTorque = 0, 0
shoulder.Parent = torso
local humanoid = Instance.new("Humanoid")
humanoid.RigType, humanoid.Parent = Enum.HumanoidRigType.R6, model
model.PrimaryPart, model.Parent = root, workspace

local wrist = attachment(arm, V(0, -1, 0))
local startingHand = wrist.WorldPosition
local prop = PH.part({ Name = "Prop", Shape = Enum.PartType.Ball, Size = V(0.8, 0.8, 0.8), Position = startingHand - V(0, 0.55, 0) })
local tether = Instance.new("RopeConstraint")
tether.Attachment0, tether.Attachment1 = wrist, attachment(prop, Vector3.zero)
tether.Length, tether.Parent = 3, prop
local grip = Instance.new("WeldConstraint")
grip.Part0, grip.Part1, grip.Parent = arm, prop, arm

local gate = PH.part({ Name = "Gate", Size = V(4, 0.18, 3), Position = V(3.6, 7.55, 0), Anchored = true, CanCollide = false })
local floor = PH.part({ Name = "Floor", Size = V(14, 0.5, 8), Position = V(2, 3, 0), Anchored = true })
local released, passed, hitFloor, handTravel = false, false, false, 0
PH.watch(gate.Touched, "gate", function(other)
	if released and other == prop then passed = true end
	return other.Name
end)
PH.watch(floor.Touched, "floor", function(other)
	if other == prop then hitFloor = true end
	return other.Name
end)
PH.watch(humanoid.StateChanged, "mannequin-state")
PH.trace(arm, "arm")
PH.trace(prop, "prop")

for frame = 10, 34 do
	PH.at(frame, function()
		shoulder.Transform = CFrame.Angles(0, 0, math.rad(75) * (frame - 10) / 24)
	end)
end
PH.at(48, function()
	handTravel = (wrist.WorldPosition - startingHand).Magnitude
	released = true
	grip:Destroy()
end)
PH.at(135, function()
	PH.note("hand-travel", handTravel)
	PH.note("gate-after-release", if passed then 1 else 0)
	PH.note("hang-distance", (prop.Position - wrist.WorldPosition).Magnitude)
	PH.note("clear-of-floor", if not hitFloor and prop.Position.Y > 5 then 1 else 0)
end)
PH.run(135)
