-- physics: frames=150 context=client tags=quasi-games,client,cutscene,free-fall,overlap,bounce
-- Cut-down of cutscene-twin-thin-ground: the same two coincident 1-stud parts fall onto the same tilted plate made 1 stud thick (centre unchanged), separating the thin plate from the coincident pair. The coincident start is a float tie: which way the pair separates can turn on rounding.
local V = Vector3.new
workspace.Gravity = 196.2
local Ground = PH.part({ Name = "Ground", Anchored = true, CanCollide = true })
Ground.Size = V(48.42988, 1, 66.6476)
Ground.CFrame = CFrame.new(-6.17883, -0.2738, -6.03235, 0.99747, 0.06787, -0.02129, -0.06629, 0.99551, 0.06753, 0.02578, -0.06594, 0.99749)
local Twin1 = PH.part({ Name = "Twin1", Anchored = false, CanCollide = true })
Twin1.Size = V(1, 1, 1)
Twin1.CFrame = CFrame.new(-8.44788, 17.21729, -15.18848, 0.77436, 0.43759, -0.45703, -0.00248, 0.7244, 0.68938, 0.63274, -0.53269, 0.56203)
PH.trace(Twin1)
local Twin2 = PH.part({ Name = "Twin2", Anchored = false, CanCollide = true })
Twin2.Size = V(1, 1, 1)
Twin2.CFrame = CFrame.new(-8.44788, 17.21729, -15.18848, 0.77436, 0.43759, -0.45703, -0.00248, 0.7244, 0.68938, 0.63274, -0.53269, 0.56203)
PH.trace(Twin2)
PH.run()
