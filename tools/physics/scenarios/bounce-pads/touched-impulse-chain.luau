-- physics: frames=200 context=server tags=bounce-pad,touched,impulse,events
-- Two launch pads 40 studs apart. Their Touched handlers call ApplyImpulse with mass x (40, 100, 0) on the first pad and mass x (-25, 80, 0) on the second, once per pad per part. A block and a ball dropped onto the first pad are thrown onto the second, thrown back, and land on the floor between the two.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(90, 2, 30), CFrame = CFrame.new(20, -1, 0), Anchored = true })
local function launchPad(name, x, push)
	local pad = PH.part({ Name = name, Size = V(6, 0.4, 14), CFrame = CFrame.new(x, 0.2, 0), Anchored = true, Material = Enum.Material.Neon })
	local done = {}
	pad.Touched:Connect(function(hit)
		if hit.Anchored or done[hit] then return end
		done[hit] = true
		hit:ApplyImpulse(push * hit.AssemblyMass)
	end)
	PH.watch(pad.Touched, name .. "-touch")
end
launchPad("PadA", 0, V(40, 100, 0))
launchPad("PadB", 41, V(-25, 80, 0))
local block = PH.part({ Name = "Block", Size = V(2, 2, 2), CFrame = CFrame.new(0, 5, -3) })
local ball = PH.part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), CFrame = CFrame.new(0, 8, 3) })
PH.trace(block)
PH.trace(ball)
PH.run()
