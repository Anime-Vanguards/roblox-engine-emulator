-- physics: frames=150 context=server tags=quasi-game,knockback,ragdoll,motor6d,ballsocket,touched,chain
-- Three units stand in a row, kept upright by AlignOrientation on their roots. At PH10 the first is ragdolled and knocked back by a velocity write on every part (Motor6Ds swapped for BallSocketConstraints with limb NoCollision). Any unit its parts touch is ragdolled and knocked back the same way, so the hit passes down the row. The units are Humanoid-free part models.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(120, 2, 40), Position = V(20, -1, 0), Anchored = true })

local units = {}
local function unit(index, position)
	local model = Instance.new("Model")
	model.Name = "Unit" .. index
	local motors, parts = {}, {}
	local function limb(label, size, offset, solid)
		local p = PH.part({ Name = label, Size = size, Position = position + offset, CanCollide = solid }, model)
		parts[#parts + 1] = p
		return p
	end
	local function motor(first, second)
		local m = Instance.new("Motor6D")
		m.Part0, m.Part1 = first, second
		m.C0 = first.CFrame:ToObjectSpace(second.CFrame)
		m.Parent = first
		motors[#motors + 1] = m
	end
	local root = limb("Root", V(2, 2, 1), V(0, 0, 0), false)
	local torso = limb("Torso", V(2, 2, 1), V(0, 0, 0), true)
	motor(root, torso)
	motor(torso, limb("Head", V(2, 1, 1), V(0, 1.5, 0), true))
	for _, side in { -1, 1 } do
		motor(torso, limb("Arm", V(1, 2, 1), V(side * 1.5, 0, 0), true))
		motor(torso, limb("Leg", V(1, 2, 1), V(side * 0.5, -2, 0), true))
	end
	local upright = Instance.new("AlignOrientation")
	upright.Mode = Enum.OrientationAlignmentMode.OneAttachment
	upright.Attachment0 = Instance.new("Attachment", root)
	upright.MaxTorque, upright.Responsiveness = 4000, 40
	upright.Parent = root
	model.Parent = workspace
	local u = { model = model, root = root, torso = torso, motors = motors, parts = parts, upright = upright, ragdolled = false }
	units[index] = u
	PH.traceModel(model, model.Name)
	return u
end

local function ragdoll(u, velocity)
	if u.ragdolled then return end
	u.ragdolled = true
	u.upright.Enabled = false
	for _, m in u.motors do
		local a0, a1 = Instance.new("Attachment", m.Part0), Instance.new("Attachment", m.Part1)
		a0.CFrame, a1.CFrame = m.C0, m.C1
		local socket = Instance.new("BallSocketConstraint")
		socket.Attachment0, socket.Attachment1 = a0, a1
		socket.LimitsEnabled, socket.UpperAngle = true, 70
		socket.Parent = m.Part0
		if m.Part0 ~= u.root then
			local nc = Instance.new("NoCollisionConstraint")
			nc.Part0, nc.Part1 = m.Part0, m.Part1
			nc.Parent = m.Part0
		end
		m:Destroy()
	end
	for _, p in u.parts do p.AssemblyLinearVelocity = velocity end
	PH.note(u.model.Name .. "-ragdoll", PH.frame())
end

for i = 1, 3 do unit(i, V(5 * (i - 1), 3, 0)) end
for i = 2, 3 do
	local u = units[i]
	for _, p in u.parts do
		p.Touched:Connect(function(other)
			for j = 1, i - 1 do
				if units[j].ragdolled and other:IsDescendantOf(units[j].model) then
					ragdoll(u, V(24, 5, 0))
					return
				end
			end
		end)
	end
end

PH.at(10, function() ragdoll(units[1], V(30, 6, 0)) end)

PH.run()
