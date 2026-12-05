-- physics: frames=30 context=server tags=tunnelling,high-speed,thin-part,block
-- Four 1-stud blocks fly with no gravity at 900 studs/s (15 studs a frame) into anchored walls 0.05, 0.2, 1 and 4 studs thick, one wall per lane, with each wall's near face 20 studs ahead. Which walls hold the block shows the thickness the step needs to catch a fast block.
local V = Vector3.new
workspace.Gravity = 0
for i, thick in { 0.05, 0.2, 1, 4 } do
	local z = (i - 2.5) * 10
	PH.part({ Name = "Wall" .. i, Size = V(thick, 8, 8), CFrame = CFrame.new(20 + thick / 2, 4, z), Anchored = true })
	local block = PH.part({ Name = "Block" .. i, Size = V(1, 1, 1), CFrame = CFrame.new(0, 4, z) })
	block.AssemblyLinearVelocity = V(900, 0, 0)
	PH.trace(block)
end
PH.run()
