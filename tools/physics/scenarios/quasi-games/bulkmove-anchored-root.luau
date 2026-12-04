-- physics: frames=120 context=server tags=quasi-games,kinematic,bulk-move,anchored,motor6d,assemblies
-- Four models (anchored root, three unanchored non-colliding parts on Motor6Ds) walk a path with a right-angle turn at 8-16 studs/s, all moved by one workspace:BulkMoveTo with FireCFrameChanged each frame.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(200, 1, 200), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local roots, limbs = {}, {}
for i = 1, 4 do
	local model = Instance.new("Model")
	model.Name = "Mover" .. i
	local root = PH.part({ Name = "Root", Size = V(2, 2, 1), CFrame = CFrame.new(0, 3, -6 + 4 * (i - 1)), Anchored = true, CanCollide = false }, model)
	for k, offset in { V(0, 1.5, 0), V(1.5, 0, 0), V(0, -2, 0) } do
		local limb = PH.part({ Name = "Limb" .. k, Size = V(1, 1, 1), CFrame = root.CFrame + offset, CanCollide = false }, model)
		local m = Instance.new("Motor6D")
		m.Part0, m.Part1 = root, limb
		m.C0 = root.CFrame:ToObjectSpace(limb.CFrame)
		m.Parent = root
		if k == 2 then limbs[i] = limb end
	end
	model.PrimaryPart = root
	model.Parent = workspace
	roots[i] = root
	PH.trace(root, "root" .. i)
	PH.trace(limbs[i], "limb" .. i)
end
local function along(distance, lane)
	if distance <= 30 then
		return CFrame.lookAlong(V(distance, 3, lane), V(1, 0, 0))
	end
	return CFrame.lookAlong(V(30 - lane, 3, lane + distance - 30), V(0, 0, 1))
end
for frame = 1, 120 do
	PH.at(frame, function()
		local frames = {}
		for i = 1, 4 do frames[i] = along((6 + 2 * i) * frame / 60, -6 + 4 * (i - 1)) end
		workspace:BulkMoveTo(roots, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

PH.run()
