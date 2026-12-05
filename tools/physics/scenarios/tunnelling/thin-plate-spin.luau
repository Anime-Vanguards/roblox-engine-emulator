-- physics: frames=40 context=client tags=tunnelling,thin-part,free-fall,spin
-- A 1-stud cube spinning at 17 rad/s falls at 24 stud/s onto a tilted ground plate 0.001 studs thick (quasi-games/cutscene-domain-exit's Twin2 at its f44 state), beside a copy that doesn't spin. Roblox lets the spinning cube through the plate at some creation residues and lands the other.
local V = Vector3.new
workspace.Gravity = 196.2
local Ground = PH.part({ Name = "Ground", Anchored = true, CanCollide = true })
Ground.Size = V(48.42988, 0.001, 66.6476)
Ground.CFrame = CFrame.new(-6.17883, -0.2738, -6.03235, 0.99747, 0.06787, -0.02129, -0.06629, 0.99551, 0.06753, 0.02578, -0.06594, 0.99749)
local Spin = PH.part({ Name = "Spin", Anchored = false, CanCollide = true, Size = V(1, 1, 1) })
Spin.CFrame = CFrame.new(-7.53053284, 1.84005094, -16.0021534, -0.585049274, -0.261781617, -0.209631441, 0.738404329)
Spin.AssemblyLinearVelocity = V(2.15476203, -23.6558704, -1.68396485)
Spin.AssemblyAngularVelocity = V(13.4782391, -0.0925020501, 11.0140085)
PH.trace(Spin)
local Still = PH.part({ Name = "Still", Anchored = false, CanCollide = true, Size = V(1, 1, 1) })
Still.CFrame = CFrame.new(-17.53053284, 1.84005094, -16.0021534, -0.585049274, -0.261781617, -0.209631441, 0.738404329)
Still.AssemblyLinearVelocity = V(2.15476203, -23.6558704, -1.68396485)
PH.trace(Still)
PH.run()
