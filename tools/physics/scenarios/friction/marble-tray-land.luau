-- physics: frames=40 context=server tags=friction,marble,bounce,spin
-- A 1.4-stud marble lands once on an anchored tray, 0.34 studs above it, moving 18.77 stud/s sideways and 21.86 down and spinning 7.42 rad/s against its travel (games/marble-switchback's marble at Studio's f118 state), then rolls out: the bounce's friction impulse sets its rolling speed.
local V = Vector3.new
local CF = CFrame.new
PH.part({ Name = "Endstop", Size = V(0.7, 10, 5), CFrame = CF(-14, 4, 0), Anchored = true })
PH.part({ Name = "Tray", Size = V(29, 1, 7), CFrame = CF(-1, -0.5, 0), Anchored = true })
local b = PH.part({ Name = "Marble", Shape = Enum.PartType.Ball, Size = V(1.4, 1.4, 1.4) })
b.CFrame = CFrame.new(-12.7369165, 1.04459739, 0, 0, 0, 0.845651126, 0.533736064)
b.AssemblyLinearVelocity = V(18.7707062, -21.8564415, 0)
b.AssemblyAngularVelocity = V(0, 0, 7.41814327)
PH.trace(b, "marble")
PH.run(40)
