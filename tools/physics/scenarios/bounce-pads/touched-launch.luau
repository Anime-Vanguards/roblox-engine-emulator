-- physics: frames=150 context=server tags=bounce-pad,touched,velocity-write,events
-- A jump pad: an anchored 6 x 0.4 x 6 plate on a floor whose Touched handler sets AssemblyLinearVelocity to 110 studs/s up, once per part. A block dropped from 6 studs at the start, a low-friction 2 x 1 x 2 sled sliding in at 30 studs/s from PH20 and a ball rolling in at 15 studs/s are each launched when they first touch the pad, then fall back and settle.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(60, 2, 40), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local pad = PH.part({ Name = "Pad", Size = V(6, 0.4, 6), CFrame = CFrame.new(0, 0.2, 0), Anchored = true, Material = Enum.Material.Neon })
local launched = {}
pad.Touched:Connect(function(hit)
	if hit.Anchored or launched[hit] then return end
	launched[hit] = true
	hit.AssemblyLinearVelocity = V(0, 110, 0)
end)
PH.watch(pad.Touched, "pad-touch")
local dropped = PH.part({ Name = "Dropped", Size = V(2, 2, 2), CFrame = CFrame.new(0, 7.4, -1.5) })
PH.trace(dropped)
local slider
PH.at(20, function()
	slider = PH.part({ Name = "Slider", Size = V(2, 1, 2), CFrame = CFrame.new(-14, 0.5, 1.5), CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.05, 0.5, 100, 1) })
	slider.AssemblyLinearVelocity = V(30, 0, 0)
	PH.trace(slider)
end)
local roller = PH.part({ Name = "Roller", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), CFrame = CFrame.new(0, 1, 16) })
roller.AssemblyLinearVelocity = V(0, 0, -15)
PH.trace(roller)
PH.run()
