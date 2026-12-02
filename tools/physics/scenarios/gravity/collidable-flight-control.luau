-- physics: frames=86 context=server tags=gravity,free-flight,contact-control studio-version=0.747
-- Fall through empty space beside an identical noncolliding block and record their separation under the same clock.
game:GetService("Players").CharacterAutoLoads = false

local solid = PH.part({
	Name = "Solid",
	Size = Vector3.new(3, 2, 4),
	CFrame = CFrame.new(-4, 70, 0),
})

local ghost = PH.part({
	Name = "Ghost",
	Size = Vector3.new(3, 2, 4),
	CFrame = CFrame.new(4, 70, 0),
	CanCollide = false,
})

solid.AssemblyLinearVelocity = Vector3.new(0, 14, -3)

ghost.AssemblyLinearVelocity = Vector3.new(0, 14, -3)

PH.trace(solid)
PH.trace(ghost)

PH.at(78, function()
	PH.note("height-difference", solid.Position.Y - ghost.Position.Y)
end)

PH.run(86)
