-- physics: frames=164 context=client tags=cosmetic,hinge,vector-force,contact studio-version=0.747
-- A local outfit preview applies a gust to a hinged cape on an R6 mannequin. Its hem reaches the measuring gate and swings back after the gust ends.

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
local root = limb("HumanoidRootPart", V(2, 2, 1), V(0, 7, 0))
root.Anchored = true
local torso = limb("Torso", V(2, 2, 1), root.Position)
motor("RootJoint", root, torso)
motor("Neck", torso, limb("Head", V(2, 1, 1), V(0, 8.5, 0)))
for _, side in { -1, 1 } do
	local prefix = if side < 0 then "Left" else "Right"
	motor(prefix .. " Shoulder", torso, limb(prefix .. " Arm", V(1, 2, 1), V(1.5 * side, 7, 0)))
	motor(prefix .. " Hip", torso, limb(prefix .. " Leg", V(1, 2, 1), V(0.5 * side, 5, 0)))
end
local humanoid = Instance.new("Humanoid")
humanoid.RigType, humanoid.Parent = Enum.HumanoidRigType.R6, model
model.PrimaryPart, model.Parent = root, workspace

local function pivot(body, point)
	local a = Instance.new("Attachment")
	a.Position = body.CFrame:PointToObjectSpace(point)
	a.Parent = body
	return a
end
local z = 0.84
local predecessor = torso
local panels = {}
for i = 1, 3 do
	local seam = V(0, 7.9 - (i - 1) * 1.05, z)
	local panel = PH.part({ Name = "Panel" .. i, Size = V(1.65, 1.04, 0.14), Position = seam - V(0, 0.525, 0), CanCollide = false }, model)
	local joint = Instance.new("HingeConstraint")
	joint.Attachment0, joint.Attachment1 = pivot(predecessor, seam), pivot(panel, seam)
	joint.Parent = panel
	panels[i], predecessor = panel, panel
end
local hem = panels[3]
local force = Instance.new("VectorForce")
force.Attachment0 = pivot(hem, hem.Position)
force.ApplyAtCenterOfMass = true
force.RelativeTo = Enum.ActuatorRelativeTo.World
force.Force, force.Parent = Vector3.zero, hem

local gate = PH.part({ Name = "Gate", Size = V(3, 5, 0.15), Position = V(0, 6.4, z + 1.2), Anchored = true, CanCollide = false })
local reached, returned, peak = false, false, 0
PH.watch(gate.Touched, "measuring-gate", function(other)
	if other == hem then reached = true end
	return other.Name
end)
PH.watch(humanoid.StateChanged, "mannequin-state")
PH.trace(panels[1], "shoulder-panel")
PH.trace(hem, "hem")
PH.at(12, function() force.Force = V(0, 0, 600) * hem.AssemblyMass end)
PH.at(40, function() force.Force = Vector3.zero end)
local function measure()
	local travel = hem.Position.Z - z
	peak = math.max(peak, travel)
	if PH.frame() > 40 and reached and travel < 0.35 then returned = true end
end
for frame = 12, 164 do PH.at(frame, measure) end
PH.at(164, function()
	PH.note("hem-at-gate", if reached then 1 else 0)
	PH.note("hem-returned", if returned then 1 else 0)
	PH.note("peak-travel", peak)
end)
PH.run(164)
