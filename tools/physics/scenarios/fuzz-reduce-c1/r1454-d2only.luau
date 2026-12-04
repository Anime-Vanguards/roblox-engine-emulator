-- physics: frames=90 context=server tags=fuzz,reduction,composite,mutation,bodyvelocity,contact,edit-sleep-linear,edit-group,chaotic studio-version=0.747
workspace.Gravity = 96
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Wood })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(15))
local d2 = PH.part({ Name = "d2", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Rubber })
d2.Size = Vector3.new(0.5, 5, 5)
d2.CFrame = CFrame.new(3, 9, -2) * CFrame.Angles(math.rad(5), math.rad(30), 0)
d2:SetNetworkOwner(nil)
PH.trace(d2, "d2")
PH.run()
