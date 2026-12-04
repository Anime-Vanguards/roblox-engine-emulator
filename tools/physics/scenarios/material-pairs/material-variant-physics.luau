-- physics: frames=120 context=server tags=material-variant,custom-properties,friction,slide
-- A MaterialVariant with zero-friction custom physical properties is applied to one sliding Plastic box; a plain Plastic box slides beside it.
local V = Vector3.new
local MaterialService = game:GetService("MaterialService")

local variant = Instance.new("MaterialVariant")
variant.Name = "CovSlick"
variant.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0.5, 100, 1)
variant.Parent = MaterialService

PH.part({ Name = "Track", Size = V(80, 2, 20), Position = V(20, -1, 0), Anchored = true })
local slick = PH.part({ Name = "Slick", Size = V(2, 2, 2), Position = V(0, 1, -4), Material = Enum.Material.Plastic, MaterialVariant = "CovSlick" })
local plain = PH.part({ Name = "Plain", Size = V(2, 2, 2), Position = V(0, 1, 4), Material = Enum.Material.Plastic })
PH.trace(slick)
PH.trace(plain)
PH.at(10, function()
	slick.AssemblyLinearVelocity = V(15, 0, 0)
	plain.AssemblyLinearVelocity = V(15, 0, 0)
	PH.note("current-friction", slick.CurrentPhysicalProperties.Friction)
end)

PH.run()
variant:Destroy()
