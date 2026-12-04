-- physics: frames=120 context=server tags=scale,model,weld,assemblies
-- A spinning three-part welded model is doubled in size with Model:ScaleTo in mid-air and lands on the floor.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(200, 1, 60), CFrame = CFrame.new(30, -0.5, 0), Anchored = true })
local model = Instance.new("Model")
local core = PH.part({ Name = "Core", Size = V(2, 1, 1), Position = V(0, 20, 0) }, model)
for _, offset in { V(1.5, 0.5, 0), V(-1.5, -0.5, 0) } do
	local fin = PH.part({ Name = "Fin", Size = V(1, 2, 1), Position = core.Position + offset }, model)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = core, fin
	weld.Parent = fin
end
model.PrimaryPart = core
model.Parent = workspace
PH.trace(core)
PH.at(2, function() core.AssemblyAngularVelocity = V(0, 0, 2) end)
PH.at(15, function() model:ScaleTo(2) end)
PH.at(16, function() PH.note("mass", core.AssemblyMass) end)

PH.run()
