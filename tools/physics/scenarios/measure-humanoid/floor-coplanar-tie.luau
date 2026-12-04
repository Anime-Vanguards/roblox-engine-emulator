-- physics: frames=40 context=server tags=humanoid,floor,sensor
-- An R6 stands where a small pad lies flush in a wide floor: both top faces at Y=0, root over the pad's centre.
-- Each lane changes one thing: which part was made first, the pad's class, and which part holds which material.
-- FloorMaterial names the part the floor sensor picked; a downward ray beside it names the part a raycast picks.
local template = Instance.new("Model")
template.Name = "Rig"
local function part(name, size, offset, solid)
	return PH.part({ Name = name, Size = size, Position = Vector3.new(0, 3, 0) + offset,
		CanCollide = solid, Material = Enum.Material.Plastic }, template)
end
local function motor(name, parent, child)
	local joint = Instance.new("Motor6D")
	joint.Name = name
	joint.Part0, joint.Part1 = parent, child
	joint.C0 = parent.CFrame:ToObjectSpace(child.CFrame)
	joint.Parent = parent
end
local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.zero, false)
root.RootPriority = 127
local torso = part("Torso", Vector3.new(2, 2, 1), Vector3.zero, true)
motor("RootJoint", root, torso)
motor("Neck", torso, part("Head", Vector3.new(2, 1, 1), Vector3.new(0, 1.5, 0), true))
for side, sign in { Left = -1, Right = 1 } do
	motor(side .. " Shoulder", torso, part(side .. " Arm", Vector3.new(1, 2, 1), Vector3.new(1.5 * sign, 0, 0), false))
	motor(side .. " Hip", torso, part(side .. " Leg", Vector3.new(1, 2, 1), Vector3.new(.5 * sign, -2, 0), false))
end
Instance.new("Humanoid").Parent = template
template.PrimaryPart = root

-- lane: { pad first?, pad class, pad material, wide material }
local lanes = {
	{ false, "SpawnLocation", Enum.Material.Plastic, Enum.Material.Concrete },
	{ true, "SpawnLocation", Enum.Material.Plastic, Enum.Material.Concrete },
	{ false, "Part", Enum.Material.Plastic, Enum.Material.Concrete },
	{ true, "Part", Enum.Material.Plastic, Enum.Material.Concrete },
	{ false, "Part", Enum.Material.Concrete, Enum.Material.Plastic },
	{ true, "Part", Enum.Material.Concrete, Enum.Material.Plastic },
	{ false, "Part", Enum.Material.Grass, Enum.Material.Slate },
	{ true, "Part", Enum.Material.Grass, Enum.Material.Slate },
}
for index, lane in lanes do
	local centre = Vector3.new((index - 1) * 400, 0, 0)
	local function pad()
		PH.part({ ClassName = lane[2], Name = "pad", Anchored = true, Size = Vector3.new(3, 1, 3),
			Position = centre - Vector3.new(0, .5, 0), Material = lane[3] })
	end
	local function wide()
		PH.part({ Name = "wide", Anchored = true, Size = Vector3.new(256, 1, 128),
			Position = centre - Vector3.new(0, .5, 0), Material = lane[4] })
	end
	if lane[1] then pad() wide() else wide() pad() end
	local model = template:Clone()
	model.Name = "lane" .. index
	model:PivotTo(CFrame.new(centre + Vector3.new(0, 3, 0)))
	model.Parent = workspace
	PH.traceHumanoid(model.Humanoid, "lane" .. index)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model }
	for _, frame in { 1, 10, 20, 39 } do
		PH.at(frame, function()
			local ray = workspace:Raycast(model.PrimaryPart.Position, -Vector3.yAxis * 10, params)
			PH.note("ray" .. index, if ray then ray.Instance.Name .. "/" .. ray.Material.Name else "nil")
		end)
	end
end
PH.run()
