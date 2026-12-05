-- physics: frames=90 context=server tags=legacy,spin,plane
-- With no gravity, the SkateboardPlatform and FlagStand are thrown with spin (AssemblyLinearVelocity (0, 0, 8), AssemblyAngularVelocity (3, 5, 1)) and the slider on a deprecated Plane constraint gets (6, 6, 6) studs/s and a spin.
local V = Vector3.new
workspace.Gravity = 0
local bodies = {}
for i, class in { "SkateboardPlatform", "FlagStand" } do
	local p = PH.part({ ClassName = class, Name = class, Size = V(2, 1, 4), CFrame = CFrame.new((i - 1.5) * 10, 20, 0) })
	bodies[class] = p
	PH.trace(p)
end
local base = PH.part({ Name = "PlaneBase", Size = V(2, 2, 2), CFrame = CFrame.new(15, 20, 0), Anchored = true })
local slider = PH.part({ Name = "PlaneSlider", Size = V(1, 1, 1), CFrame = CFrame.new(15, 20, 4) })
local a0 = Instance.new("Attachment")
a0.Parent = base
local a1 = Instance.new("Attachment")
a1.CFrame = CFrame.new(0, 0, -4)
a1.Parent = slider
local plane = Instance.new("Plane")
plane.Attachment0, plane.Attachment1 = a0, a1
plane.Parent = base
PH.trace(slider)
for _, p in bodies do
	p.AssemblyLinearVelocity = V(0, 0, 8)
	p.AssemblyAngularVelocity = V(3, 5, 1)
end
slider.AssemblyLinearVelocity = V(6, 6, 6)
slider.AssemblyAngularVelocity = V(0, 4, 0)
PH.run()
