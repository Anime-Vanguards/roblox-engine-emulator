-- physics: frames=150 context=server tags=tool,grip,humanoid,r6,equiptool
-- A code-built R6 NPC (Humanoid, no player) standing on a floor equips a Tool with a 1x4x1 Handle at PH10 through Humanoid:EquipTool, swings the right arm through Motor6D.Transform from PH30 to PH60, and drops the tool at PH90 by parenting it to workspace, so the RightGrip goes and the handle falls.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(60, 1, 60), Position = V(0, -0.5, 0), Anchored = true })
local model = Instance.new("Model")
model.Name = "Holder"
local position = V(0, 3.2, 0)
local motors = {}
local function limb(label, size, offset, solid)
	return PH.part({ Name = label, Size = size, Position = position + offset, CanCollide = solid }, model)
end
local function motor(label, first, second)
	local m = Instance.new("Motor6D")
	m.Name, m.Part0, m.Part1 = label, first, second
	m.C0 = first.CFrame:ToObjectSpace(second.CFrame)
	m.Parent = first
	motors[label] = m
end
local root = limb("HumanoidRootPart", V(2, 2, 1), V(0, 0, 0), false)
root.RootPriority = 127
local torso = limb("Torso", V(2, 2, 1), V(0, 0, 0), true)
motor("RootJoint", root, torso)
motor("Neck", torso, limb("Head", V(2, 1, 1), V(0, 1.5, 0), true))
for _, side in { -1, 1 } do
	local prefix = if side < 0 then "Left" else "Right"
	motor(prefix .. " Shoulder", torso, limb(prefix .. " Arm", V(1, 2, 1), V(side * 1.5, 0, 0), false))
	motor(prefix .. " Hip", torso, limb(prefix .. " Leg", V(1, 2, 1), V(side * 0.5, -2, 0), false))
end
local h = Instance.new("Humanoid")
h.RigType = Enum.HumanoidRigType.R6
h.Parent = model
model.PrimaryPart = root
model.Parent = workspace
PH.traceModel(model, "root")
PH.traceHumanoid(h, "humanoid")

local tool = Instance.new("Tool")
tool.Name = "Bat"
tool.GripPos = V(0, -1.5, 0)
local handle = PH.part({ Name = "Handle", Size = V(1, 4, 1), Position = V(5, 2, 5) }, tool)
tool.Parent = workspace
PH.trace(handle, "handle")

local function grip(label)
	PH.note(label, if model:FindFirstChild("Right Arm"):FindFirstChild("RightGrip") then "yes" else "no")
end
PH.at(10, function()
	h:EquipTool(tool)
	grip("grip")
end)
local shoulder = motors["Right Shoulder"]
for f = 30, 60 do
	PH.at(f, function() shoulder.Transform = CFrame.Angles(0, 0, math.rad(-150) * math.sin((f - 30) / 30 * math.pi)) end)
end
PH.at(90, function()
	tool.Parent = workspace
	grip("grip-after-drop")
end)
PH.run()
