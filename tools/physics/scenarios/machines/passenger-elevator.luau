-- physics: frames=215 context=server tags=elevator,prismatic,humanoid,cargo chaotic studio-version=0.747
-- A powered elevator raises a standing passenger and two free crates together.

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

local function watchRig(model, h)
	PH.traceModel(model, "root")
	PH.traceHumanoid(h, "humanoid")
	PH.watch(h.StateChanged, "state")
end

local function attachment(part, worldFrame)
	local a = Instance.new("Attachment")
	a.CFrame = part.CFrame:ToObjectSpace(worldFrame)
	a.Parent = part
	return a
end

local function joint(kind, first, second, firstFrame, secondFrame)
	local constraint = Instance.new(kind)
	constraint.Attachment0 = attachment(first, firstFrame)
	constraint.Attachment1 = attachment(second, secondFrame or firstFrame)
	constraint.Parent = first
	return constraint
end

local alongY = CFrame.Angles(0, 0, math.pi / 2)

local rail = block("Guide", V(0.3, 0.3, 0.3), CF(0, 2, 0), true)
rail.CanCollide = false
local deck = block("Platform", V(12, 1, 10), rail.CFrame)
local lift = joint("PrismaticConstraint", rail, deck, rail.CFrame * alongY)
lift.ActuatorType, lift.Speed, lift.ServoMaxForce = Enum.ActuatorType.Servo, 8, 2000000
local crates = {}
for _, side in { -1, 1 } do
	local crate = block("Crate" .. side, V(2, 2, 2), CF(side * 3.5, 3.75, 0))
	crate:SetNetworkOwner(nil)
	table.insert(crates, crate)
end
local model, h, root = rig("Passenger", V(0, 5.55, 0))
root:SetNetworkOwner(nil)
watchRig(model, h)
PH.trace(deck, "deck")
PH.trace(crates[1], "crate")
PH.at(8, function() lift.TargetPosition = 13 end)

PH.at(215, function()
	local raised = 0
	for _, c in crates do if c.Position.Y > 15 then raised += 1 end end
	PH.note("deck-travel", deck.Position.Y - 2)
	PH.note("crates-up", raised)
	PH.note("rider-rise", root.Position.Y - 5.55)
end)
PH.run(215)
