-- physics: frames=60 context=server tags=humanoid,turning studio-version=0.747
-- Exact head-on half-turns: standing R6 rigs facing -Z, +Z (two constructions), +X, -X and -Z (lookAt) are told at PH30 to
-- walk exactly backwards. Which way they spin, and how fast, shows Studio's tie-break for a turn of exactly pi.
local V = Vector3.new

local function makeRig(name, position, rotation)
	local m = Instance.new("Model")
	m.Name = name
	local function limb(label, size, offset, parent, joint)
		local part = PH.part({ Name = label, Size = size, Position = position + offset,
			CanCollide = label == "Torso" or label == "Head",
			TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, m)
		if parent then
			local motor = Instance.new("Motor6D")
			motor.Name, motor.Part0, motor.Part1 = joint, parent, part
			motor.C0 = parent.CFrame:ToObjectSpace(part.CFrame)
			motor.Parent = parent
		end
		return part
	end
	local root = limb("HumanoidRootPart", V(2, 2, 1), Vector3.zero)
	root.RootPriority = 127
	local torso = limb("Torso", V(2, 2, 1), Vector3.zero, root, "RootJoint")
	limb("Head", V(2, 1, 1), V(0, 1.5, 0), torso, "Neck")
	for _, sign in { -1, 1 } do
		local side = if sign < 0 then "Left" else "Right"
		limb(side .. " Arm", V(1, 2, 1), V(sign * 1.5, 0, 0), torso, side .. " Shoulder")
		limb(side .. " Leg", V(1, 2, 1), V(sign * 0.5, -2, 0), torso, side .. " Hip")
	end
	m.PrimaryPart = root
	m:PivotTo(rotation)
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R6
	h.Parent = m
	m.Parent = workspace
	root:SetNetworkOwner(nil)
	return h, root
end

PH.part({ Name = "Floor", Anchored = true, Size = V(120, 1, 30), Position = V(0, 0, 0),
	Material = Enum.Material.Concrete, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })

local lanes = {
	{ "nz", function(p) return CFrame.new(p) end, V(0, 0, 1) },
	{ "pz", function(p) return CFrame.new(p) * CFrame.Angles(0, math.pi, 0) end, V(0, 0, -1) },
	{ "pz-neg", function(p) return CFrame.new(p) * CFrame.Angles(0, -math.pi, 0) end, V(0, 0, -1) },
	{ "px", function(p) return CFrame.new(p) * CFrame.Angles(0, -math.pi / 2, 0) end, V(-1, 0, 0) },
	{ "nx", function(p) return CFrame.new(p) * CFrame.Angles(0, math.pi / 2, 0) end, V(1, 0, 0) },
	{ "nz-lookat", function(p) return CFrame.lookAt(p, p - Vector3.zAxis) end, V(0, 0, 1) },
}
for i, lane in lanes do
	local name, frame, away = lane[1], lane[2], lane[3]
	local p = V(i * 14 - 49, 3.5, 0)
	local h, root = makeRig(name, p, frame(p))
	PH.trace(root, name)
	PH.traceHumanoid(h, name .. "-h")
	PH.at(30, function() h:Move(away) end)
end
PH.run(60)
