-- physics: frames=46 context=server tags=limits,destroy-height studio-version=0.747
-- Attempt to raise the destruction height from a server script and cross the effective boundary.
game:GetService("Players").CharacterAutoLoads = false

local ok = pcall(function() workspace.FallenPartsDestroyHeight = -40 end)
PH.note("write-accepted", ok)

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
