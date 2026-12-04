-- physics: frames=180 context=client tags=perf,debris,velocity,burst perf chaotic
-- The game's client hit-effect debris at scale: five local bursts of 20 shards (CanTouch and CanQuery off) start on a 3-stud ring, fly out every 10 frames and settle on a local floor; Debris removes all but the traced shards after two seconds.
local V = Vector3.new
local Debris = game:GetService("Debris")

local scene = Instance.new("Folder")
scene.Parent = workspace
PH.part({ Name = "Floor", Size = V(200, 1, 200), CFrame = CFrame.new(0, -0.5, 0), Anchored = true }, scene)
for burst = 1, 5 do
	PH.at(10 * burst, function()
		local origin = V(-24 + 12 * (burst - 1), 3, 0)
		for k = 1, 20 do
			local angle = (k - 1) * math.pi / 10
			local shard = PH.part({
				Name = "Shard" .. burst .. "_" .. k, Size = V(0.6, 0.3, 0.9),
				CFrame = CFrame.new(origin + V(math.cos(angle) * 3, 0, math.sin(angle) * 3)) * CFrame.Angles(0, -angle, 0.4),
				CanTouch = false, CanQuery = false,
			}, scene)
			shard.AssemblyLinearVelocity = V(math.cos(angle) * (10 + k), 18 + k % 5 * 2, math.sin(angle) * (10 + k))
			shard.AssemblyAngularVelocity = V(3, k % 3, 5)
			if k == 1 then PH.trace(shard) else Debris:AddItem(shard, 2) end
		end
	end)
end
PH.at(179, function() PH.note("left", #scene:GetChildren()) end)

PH.run()
