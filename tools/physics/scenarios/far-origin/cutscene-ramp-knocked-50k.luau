-- physics: frames=150 context=client tags=far-origin,offset-com,cutscene,wedge,corner-wedge,weld,impulse
-- A cutscene beat staged 50,000 studs out on X and Z, client-side: a wedge ramp prop and a CornerWedge rest on a floor, and a crate (a 3-stud block with a 3 x 0.4 x 3 lid welded on top) sits beside them. At PH20 each is knocked loose by ApplyImpulseAtPosition at an upper corner, so they tip, tumble and slide to rest.
local V = Vector3.new
workspace.Gravity = 196.2
local O = V(50000, 100, 50000)
local function at(x, y, z) return CFrame.new(O + V(x, y, z)) end
PH.part({ Name = "Floor", Size = V(80, 2, 80), CFrame = at(0, -1, 0), Anchored = true })
local ramp = PH.part({ ClassName = "WedgePart", Name = "Ramp", Size = V(4, 3, 8), CFrame = at(-10, 1.5, 0) })
local corner = PH.part({ ClassName = "CornerWedgePart", Name = "CornerWedge", Size = V(3, 3, 3), CFrame = at(0, 1.5, 0) })
local crate = PH.part({ Name = "Crate", Size = V(3, 3, 3), CFrame = at(10, 1.5, 0) })
local lid = PH.part({ Name = "Lid", Size = V(3, 0.4, 3), CFrame = at(10, 3.2, 0) })
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = crate, lid
weld.Parent = crate
for _, p in { ramp, corner, crate, lid } do PH.trace(p) end
PH.at(20, function()
	for _, p in { ramp, corner, crate } do
		local top = p.CFrame * V(p.Size.X / 2, p.Size.Y / 2, -p.Size.Z / 2)
		p:ApplyImpulseAtPosition(V(18, 8, 10) * p.AssemblyMass, top)
	end
end)
PH.run()
