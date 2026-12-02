-- physics: frames=87 context=server tags=assemblies,pivot,weld studio-version=0.747
-- Move and turn a falling model with PivotTo and check the welded tip's local offset.
game:GetService("Players").CharacterAutoLoads = false

local model = Instance.new("Model")
model.Name = "Carrier"
model.Parent = workspace

local root = PH.part({
	Name = "Root",
	Size = Vector3.new(3, 3, 3),
	CFrame = CFrame.new(0, 50, 0),
	CanCollide = false,
}, model)

local tip = PH.part({
	Name = "Tip",
	Size = Vector3.new(2, 1, 2),
	CFrame = CFrame.new(3, 51, 0),
	CanCollide = false,
}, model)

local joint = Instance.new("WeldConstraint")
joint.Part0 = root
joint.Part1 = tip
joint.Parent = root

model.PrimaryPart = root
PH.traceModel(model, "Root")
PH.trace(tip)

PH.at(23, function()
	model:PivotTo(CFrame.new(36, 68, 0) * CFrame.Angles(0, math.rad(65), 0))
	PH.note("tip-offset", root.CFrame:PointToObjectSpace(tip.Position).Magnitude)
end)

PH.run(87)
