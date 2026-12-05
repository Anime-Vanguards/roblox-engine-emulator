-- physics: frames=120 context=server tags=legacy,friction,plane
-- The legacy part classes on a floor are pushed by velocity writes: the SkateboardPlatform and FlagStand (2 x 1 x 4, resting) get 25 studs/s along their length at PH10 and slide to rest, and the slider held by a deprecated Plane constraint to an anchored base gets (10, 10, 10) studs/s at PH10.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(80, 2, 40), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local bodies = {}
for i, class in { "SkateboardPlatform", "FlagStand" } do
	local p = PH.part({ ClassName = class, Name = class, Size = V(2, 1, 4), CFrame = CFrame.new((i - 1.5) * 10, 0.5, 0) })
	bodies[class] = p
	PH.trace(p)
end
local base = PH.part({ Name = "PlaneBase", Size = V(2, 2, 2), CFrame = CFrame.new(15, 0.5, 0), Anchored = true })
local slider = PH.part({ Name = "PlaneSlider", Size = V(1, 1, 1), CFrame = CFrame.new(15, 0.5, 4) })
local a0 = Instance.new("Attachment")
a0.Parent = base
local a1 = Instance.new("Attachment")
a1.CFrame = CFrame.new(0, 0, -4)
a1.Parent = slider
local plane = Instance.new("Plane")
plane.Attachment0, plane.Attachment1 = a0, a1
plane.Parent = base
PH.trace(slider)
PH.at(10, function()
	for _, p in bodies do p.AssemblyLinearVelocity = V(0, 0, 25) end
	slider.AssemblyLinearVelocity = V(10, 10, 10)
end)
PH.run()
