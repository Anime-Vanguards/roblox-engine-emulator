-- physics: frames=270 context=server tags=humanoid,crowd,contacts,r6 perf chaotic studio-version=0.747
-- Two groups of 25 walkers converge from opposite sides and pass through the crossing.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local CF = CFrame.new

local function block(name, size, cf, anchored)
	return PH.part({ Name = name, Size = size, CFrame = cf, Anchored = anchored or false })
end

local function rig(name, position)
	local model = Instance.new("Model")
	model.Name = name
	local function limb(label, size, offset, solid)
		return PH.part({ Name = label, Size = size, Position = position + offset, CanCollide = solid }, model)
	end
	local function motor(label, first, second)
		local m = Instance.new("Motor6D")
		m.Name, m.Part0, m.Part1 = label, first, second
		m.C0 = first.CFrame:ToObjectSpace(second.CFrame)
		m.Parent = first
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
	h.UseJumpPower, h.JumpPower = true, 50
	h.Parent = model
	model.PrimaryPart = root
	model.Parent = workspace
	return model, h, root
end

block("Floor", V(120, 1, 80), CF(0, -0.5, 0), true)

local people = {}
for i = 1, 50 do
	local side = if i <= 25 then -1 else 1
	local j = (i - 1) % 25
	local x, z = side * (13 + math.floor(j / 5) * 2.8), ((j % 5) - 2) * 2.85 + side * 0.45
	local model, h, root = rig("Walker" .. i, V(x, 3.2, z))
	table.insert(people, { root, side })
	if i == 1 or i == 26 then
		PH.traceModel(model, "leader-" .. i)
		PH.traceHumanoid(h, "humanoid-" .. i)
		PH.watch(h.StateChanged, "state-" .. i)
	end
	PH.at(18, function() h:MoveTo(V(-side * 22, 0, z + side * 1.6)) end)
end

PH.at(270, function()
	local crossed = 0
	for _, person in people do if person[1].Position.X * person[2] < 0 then crossed += 1 end end
	PH.note("crossed", crossed)
end)
PH.run(270)
