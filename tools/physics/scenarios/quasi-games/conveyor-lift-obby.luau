-- physics: frames=270 context=server tags=quasi-game,conveyor,prismatic,servo,spinner,hinge,moving-platform,obby
-- An obby segment: three crates drop onto an anchored conveyor (AssemblyLinearVelocity 10 studs/s) that feeds a lift platform on a PrismaticConstraint servo; the lift rises 8 studs at PH180, once the crates have arrived. A motor-driven spinner bar sweeps the conveyor, and a script-moved anchored platform slides under a fourth crate (it does not carry it).
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(120, 2, 60), Position = V(0, -1, 0), Anchored = true })
local belt = PH.part({ Name = "Belt", Size = V(24, 1, 6), Position = V(-6, 1.5, 0), Anchored = true, Material = Enum.Material.Fabric })
belt.AssemblyLinearVelocity = V(10, 0, 0)

-- Lift: platform on a vertical prismatic servo above an anchored base at the belt's end.
local base = PH.part({ Name = "LiftBase", Size = V(6, 1, 6), Position = V(9, 0.5, 0), Anchored = true, CanCollide = false })
local lift = PH.part({ Name = "Lift", Size = V(6, 1, 6), Position = V(9, 1.5, 0) })
local a0, a1 = Instance.new("Attachment", base), Instance.new("Attachment", lift)
a0.Orientation, a1.Orientation = V(0, 0, 90), V(0, 0, 90)
local slider = Instance.new("PrismaticConstraint")
slider.Attachment0, slider.Attachment1 = a0, a1
slider.ActuatorType = Enum.ActuatorType.Servo
slider.ServoMaxForce, slider.Speed, slider.TargetPosition = 2e5, 6, 1
slider.LimitsEnabled, slider.LowerLimit, slider.UpperLimit = true, 0.5, 10
slider.Parent = base
PH.trace(lift)

-- Spinner: a bar on a vertical motor hinge, low enough to clip the crates' tops as it sweeps over the belt.
local hub = PH.part({ Name = "Hub", Size = V(1, 1, 1), Position = V(-4, 4.5, 0), Anchored = true, CanCollide = false })
local bar = PH.part({ Name = "Bar", Size = V(0.6, 0.6, 9), Position = V(-4, 3.6, 0) })
local h0, h1 = Instance.new("Attachment", hub), Instance.new("Attachment", bar)
h1.Position = V(0, 0.9, 0)
h0.Orientation, h1.Orientation = V(0, 0, 90), V(0, 0, 90)
local spin = Instance.new("HingeConstraint")
spin.Attachment0, spin.Attachment1 = h0, h1
spin.ActuatorType = Enum.ActuatorType.Motor
spin.AngularVelocity, spin.MotorMaxTorque = 2.5, 1e6
spin.Parent = hub
PH.trace(bar)

for i, f in { 5, 25, 45 } do
	PH.at(f, function()
		local crate = PH.part({ Name = "Crate" .. i, Size = V(1.6, 1.6, 1.6), Position = V(-15, 4.5, -1.5 + 1.5 * (i - 1)), Material = Enum.Material.Wood })
		PH.trace(crate)
	end)
end
PH.at(180, function() slider.TargetPosition = 9 end)

-- Moving platform: an anchored part moved by CFrame every frame, with a crate resting on it.
local mover = PH.part({ Name = "Mover", Size = V(6, 1, 6), Position = V(0, 1, 18), Anchored = true })
local rider = PH.part({ Name = "Rider", Size = V(1.6, 1.6, 1.6), Position = V(0, 2.3, 18) })
PH.trace(rider)
for f = 20, 200 do
	PH.at(f, function() mover.CFrame = CFrame.new(8 * math.sin((f - 20) * math.pi / 90), 1, 18) end)
end

PH.run()
