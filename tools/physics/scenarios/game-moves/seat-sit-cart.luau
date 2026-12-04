-- physics: frames=150 context=server tags=humanoid,seat,sit,cart,r6
-- An R6 rig is seated with Seat:Sit on an unanchored cart, which is then pushed at 10 studs/s and slides to rest.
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
local cart = PH.part({ Name = "Cart", Size = V(4, 1, 4), Position = V(0, 0.5, 0) })
local seat = PH.part({ ClassName = "Seat", Name = "Seat", Size = V(2, 1, 2), Position = V(0, 1.5, 0) })
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = cart, seat
weld.Parent = seat
local model, h, root = rig("Rider", V(4, 3, 0))
watchRig(model, h, "root")
PH.trace(cart)
PH.at(20, function() seat:Sit(h) end)
PH.at(60, function() cart.AssemblyLinearVelocity = V(10, 0, 0) end)
PH.at(149, function() PH.note("seated", tostring(h.SeatPart and h.SeatPart.Name)) end)

PH.run()
