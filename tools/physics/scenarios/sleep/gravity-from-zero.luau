-- physics: frames=165 context=server tags=sleep,gravity,awake-count studio-version=0.747
-- Turn gravity on under a sleeping unsupported cube, then write a velocity and compare when the cube starts to fall.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

PH.note("creation-phase", math.round(workspace.DistributedGameTime * 240) % 4)
local cube = PH.part({
	Name = "Cube", Size = Vector3.new(2, 2, 2), Position = Vector3.new(0, 60, 0),
})
PH.trace(cube)
local function report(label)
	PH.note(label .. "-awake", workspace:GetNumAwakeParts())
	PH.note(label .. "-y", cube.Position.Y)
end
PH.at(80, function() report("asleep") end)
PH.at(85, function() workspace.Gravity = 80 end)
PH.at(87, function() report("gravity") end)
PH.at(114, function() report("before-write") end)
PH.at(115, function() cube.AssemblyLinearVelocity = Vector3.new(3, 0, 0) end)
PH.at(133, function() report("after-write") end)

PH.run(165)
