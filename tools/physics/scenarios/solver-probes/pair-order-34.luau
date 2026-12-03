-- physics: frames=12 context=server tags=contact,determinism,solver-probe studio-version=0.747
-- Two boxes from a seeded pile (sizes 1 to 3, random tilts) created overlapping above a floor, box 3 created before
-- box 4. They fall together, so the contact's true impulse is zero and their sideways velocity and spin at
-- frame 1 are the solve's rounding noise (about 1e-9). Nextgen's bits depend on the order the two-body solve visits the
-- bodies: this scene and solver-probes/pair-order-43 have identical geometry
-- and give different, repeatable bits. In a fresh process the order is creation order.
workspace.Gravity = 196.2
PH.part({ Anchored = true, Size = Vector3.new(40, 2, 40), Position = Vector3.new(0, -1, 0) })
local r = Random.new(7)
local specs = {}
for i = 1, 4 do
	local size = Vector3.new(r:NextNumber(1, 3), r:NextNumber(1, 3), r:NextNumber(1, 3))
	local x, z = r:NextNumber(-2, 2), r:NextNumber(-2, 2)
	local ax, ay = r:NextNumber(0, 3), r:NextNumber(0, 3)
	specs[i] = { size = size, cf = CFrame.new(x, 3 + i * 2.5, z) * CFrame.Angles(ax, ay, 0) }
end
local boxes = {}
for _, i in { 3, 4 } do
	boxes[i] = PH.part({ Size = specs[i].size, CFrame = specs[i].cf })
end
PH.trace(boxes[3], "b3")
PH.trace(boxes[4], "b4")
PH.run(12)
