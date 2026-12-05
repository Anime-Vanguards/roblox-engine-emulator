-- physics: frames=120 context=server tags=legacy,impact,plane
-- Legacy part classes and the deprecated Plane constraint: a SkateboardPlatform and a FlagStand (2 x 1 x 4) dropped from 6 studs onto a floor with a spin, and a 1-stud slider held by a Plane constraint (the deprecated alias of PlaneConstraint) to an anchored base 4 studs away, falling under gravity.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(60, 2, 30), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local bodies = {}
for i, class in { "SkateboardPlatform", "FlagStand" } do
	local p = PH.part({ ClassName = class, Name = class, Size = V(2, 1, 4), CFrame = CFrame.new((i - 1.5) * 10, 6, 0) })
	bodies[class] = p
	PH.trace(p)
end
local base = PH.part({ Name = "PlaneBase", Size = V(2, 2, 2), CFrame = CFrame.new(15, 6, 0), Anchored = true })
local slider = PH.part({ Name = "PlaneSlider", Size = V(1, 1, 1), CFrame = CFrame.new(15, 6, 4) })
local a0 = Instance.new("Attachment")
a0.Parent = base
local a1 = Instance.new("Attachment")
a1.CFrame = CFrame.new(0, 0, -4)
a1.Parent = slider
local plane = Instance.new("Plane")
plane.Attachment0, plane.Attachment1 = a0, a1
plane.Parent = base
PH.trace(slider)
for _, p in bodies do p.AssemblyAngularVelocity = V(1, 3, 0.5) end
PH.run()
