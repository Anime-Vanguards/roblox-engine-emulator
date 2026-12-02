-- physics: frames=55 context=server tags=limits,destroy-height,weld studio-version=0.747
-- Drop a vertical welded pair across the destruction boundary and record each part's last visible frame.
game:GetService("Players").CharacterAutoLoads = false

local threshold = workspace.FallenPartsDestroyHeight
PH.note("threshold", threshold)

local lower = PH.part({
	Name = "Lower", CanCollide = false, Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, threshold + 7, 0),
})
local upper = PH.part({
	Name = "Upper", CanCollide = false, Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, threshold + 20, 0),
})

local joint = Instance.new("WeldConstraint")
joint.Part0 = lower
joint.Part1 = upper
joint.Parent = lower

PH.trace(lower)
PH.trace(upper)

PH.watch(lower.AncestryChanged, "lower-parent")
PH.watch(upper.AncestryChanged, "upper-parent")

PH.run(55)
