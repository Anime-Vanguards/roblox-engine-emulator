-- physics: frames=90 context=server tags=fuzz,reduction,composite,humanoid,contact,knockback studio-version=0.747
workspace.Gravity = 196.2
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Wood, CustomPhysicalProperties = PhysicalProperties.new(0.7, 1.2, 0.25, 100, 100) })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(15))
local crate = PH.part({ Name = "crate", ClassName = "TrussPart", Material = Enum.Material.SmoothPlastic, CustomPhysicalProperties = PhysicalProperties.new(5, 0.125, 0, 100, 0) })
crate.Size = Vector3.new(2, 6, 2)
crate.CFrame = CFrame.new(4, 1, 0) * CFrame.Angles(0, math.rad(-45), 0)
crate:SetNetworkOwner(nil)
PH.trace(crate, "crate")
PH.run()
