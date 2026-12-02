-- physics: frames=522 context=server tags=humanoid,sleep,cost perf perf-cohorts=empty@21-90,one-walking@161-230,200-idle@321-390,one-of-200-walking@451-520 studio-version=0.747
local V = Vector3.new
PH.part({ Name = "Floor", Anchored = true, Size = V(420, 1, 200), Position = V(64, 31.5, 72),
	Material = Enum.Material.Concrete, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
local crowd = Instance.new("Folder", workspace)
local template = Instance.new("Model")
local function segment(name, size, offset, parent, joint)
	local part = PH.part({ Name = name, Size = size, Position = offset, CanCollide = name == "Head" or name == "Torso",
		TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, template)
	if parent then
		local motor = Instance.new("Motor6D")
		motor.Name, motor.Part0, motor.Part1 = joint, parent, part
		motor.C0, motor.Parent = parent.CFrame:ToObjectSpace(part.CFrame), parent
	end
	return part
end
local root = segment("HumanoidRootPart", V(2, 2, 1), Vector3.zero)
root.RootPriority = 127
template.PrimaryPart = root
local torso = segment("Torso", V(2, 2, 1), Vector3.zero, root, "RootJoint")
segment("Head", V(2, 1, 1), V(0, 1.5, 0), torso, "Neck")
for _, sign in { -1, 1 } do
	local side = if sign < 0 then "Left" else "Right"
	segment(side .. " Arm", V(1, 2, 1), V(sign * 1.5, 0, 0), torso, side .. " Shoulder")
	segment(side .. " Leg", V(1, 2, 1), V(sign * 0.5, -2, 0), torso, side .. " Hip")
end
local humanoid = Instance.new("Humanoid")
humanoid.RigType, humanoid.Parent = Enum.HumanoidRigType.R6, template

local function place(position)
	local rig = template:Clone()
	rig:PivotTo(CFrame.new(position))
	rig.Parent = crowd
	rig.PrimaryPart:SetNetworkOwner(nil)
	return rig
end

local walker, sleeper
PH.at(101, function()
	walker = place(V(0, 35, -12))
	walker.Humanoid:Move(Vector3.xAxis)
end)
PH.at(232, function()
	walker.Humanoid:Move(Vector3.zero)
	for i = 0, 198 do
		sleeper = place(V(math.floor(i / 20) * 8, 35, (i % 20) * 8))
	end
	template:Destroy()
end)
PH.at(392, function() walker.Humanoid:Move(Vector3.xAxis) end)

for _, last in { 90, 230, 390, 520 } do
	PH.at(last, function()
		PH.note("live", #crowd:GetChildren())
		PH.note("awake", workspace:GetNumAwakeParts())
		if walker then
			PH.note("walker-vx", walker.PrimaryPart.AssemblyLinearVelocity.X)
			PH.note("walker-x", walker.PrimaryPart.Position.X)
			PH.note("walker-floor", walker.Humanoid.FloorMaterial.Name)
		end
		if sleeper then
			PH.note("sleeper-speed", sleeper.PrimaryPart.AssemblyLinearVelocity.Magnitude)
			PH.note("sleeper-y", sleeper.PrimaryPart.Position.Y)
			PH.note("sleeper-floor", sleeper.Humanoid.FloorMaterial.Name)
		end
	end)
end
PH.run(522)
