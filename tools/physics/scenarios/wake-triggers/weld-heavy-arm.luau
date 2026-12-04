-- physics: frames=130 context=server tags=sleep,wake,weld,assemblies
-- At PH75 a heavy non-colliding arm is welded to a sleeping box so the assembly's centre of mass lies past the box's edge; it tips if woken.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(30, 2, 20), Position = V(0, -1, 0), Anchored = true })
local box = PH.part({ Name = "Box", Size = V(2, 2, 2), Position = V(0, 1, 0) })
PH.trace(box)

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function()
	local arm = PH.part({ Name = "Arm", Size = V(4, 1, 1), Position = V(3, 1.5, 0), CanCollide = false, CustomPhysicalProperties = PhysicalProperties.new(5, 0.3, 0.5) })
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = box, arm
	weld.Parent = box
	PH.trace(arm)
end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
