-- physics: frames=150 context=server tags=motor6d,transform,animation,assemblies,com
-- A free body and a heavy arm joined by a Motor6D fall onto a floor; from PH20 to PH80 the script swings the arm with Motor6D.Transform every frame, moving the assembly's centre of mass while the body rests and slides.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(60, 2, 60), Position = V(0, -1, 0), Anchored = true, Material = Enum.Material.Ice })
local body = PH.part({ Name = "Body", Size = V(2, 2, 1), Position = V(0, 1.5, 0) })
local arm = PH.part({ Name = "Arm", Size = V(1, 3, 1), Position = V(1.5, 2, 0), CustomPhysicalProperties = PhysicalProperties.new(5, 0.3, 0.5) })
local motor = Instance.new("Motor6D")
motor.Part0, motor.Part1 = body, arm
motor.C0 = CFrame.new(1, 0.5, 0)
motor.C1 = CFrame.new(-0.5, 1, 0)
motor.Parent = body
PH.trace(body)
for f = 20, 80 do
	PH.at(f, function()
		motor.Transform = CFrame.Angles(0, 0, math.rad(150) * math.sin((f - 20) * math.pi / 30))
	end)
end
PH.at(81, function() PH.note("transform", tostring(motor.Transform)) end)

PH.run()
