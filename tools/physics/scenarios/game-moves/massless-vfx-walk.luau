-- physics: frames=180 context=server tags=humanoid,massless,weld,walk,r6
-- Two R6 rigs walk 30 studs with four heavy non-colliding effect parts welded to their torsos, Massless on one rig and not on the other.
local V = Vector3.new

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
	h.Parent = model
	model.PrimaryPart = root
	model.Parent = workspace
	return model, h, root, torso
end

local function watchRig(model, h, label)
	PH.traceModel(model, label)
	PH.traceHumanoid(h, label .. "-humanoid")
	PH.watch(h.StateChanged, label .. "-state", function(_, new) return new.Name end)
end

PH.part({ Name = "Floor", Size = V(200, 1, 60), CFrame = CFrame.new(30, -0.5, 0), Anchored = true })
for i, massless in { true, false } do
	local z = -8 + 16 * (i - 1)
	local model, h, root, torso = rig(if massless then "Massless" else "Massive", V(0, 3, z))
	for k = 1, 4 do
		local fx = PH.part({ Name = "Effect" .. k, Size = V(1, 1, 1), Position = torso.Position + V(0, (k - 2.5) * 0.5, 1), CanCollide = false, CanTouch = false, CanQuery = false, Massless = massless, CustomPhysicalProperties = PhysicalProperties.new(10, 0.3, 0.5) }, model)
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = torso, fx
		weld.Parent = fx
	end
	watchRig(model, h, if massless then "massless" else "massive")
	PH.at(20, function() h:MoveTo(V(30, 0, z)) end)
end

PH.run()
