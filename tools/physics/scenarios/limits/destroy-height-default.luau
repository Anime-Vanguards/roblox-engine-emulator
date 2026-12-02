-- physics: frames=46 context=server tags=limits,destroy-height studio-version=0.747
-- Cross the default destruction height in free fall and trace an anchored control.
game:GetService("Players").CharacterAutoLoads = false

local threshold = workspace.FallenPartsDestroyHeight
PH.note("threshold", threshold)

local body = PH.part({
	Name = "Body", CanCollide = false, Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, threshold + 10, 0),
})
local fixed = PH.part({
	Name = "Fixed", Anchored = true, Size = Vector3.new(1, 1, 1),
	Position = Vector3.new(8, threshold - 4, 0),
})
PH.trace(body)
PH.trace(fixed)
PH.watch(body.AncestryChanged, "body-parent")
PH.watch(body.Destroying, "body-destroying")

PH.run(46)
