-- physics: frames=42 context=server tags=fuzz,reduction,composite,mutation,contact,edit-resize studio-version=0.747
workspace.Gravity = 96
local floor = PH.part({ Name = "floor", Anchored = true, Material = Enum.Material.Ice })
floor.Size = Vector3.new(60, 1, 40)
floor.CFrame = CFrame.new(0, -0.5, 0)
local body = PH.part({ Name = "body", Material = Enum.Material.SmoothPlastic })
body.Size = Vector3.new(1.5, 1, 1)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(30), math.rad(30), 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
PH.at(5, function() local p = PhysicalProperties.new(Enum.Material.SmoothPlastic) body.CustomPhysicalProperties = PhysicalProperties.new(p.Density * 3, p.Friction, p.Elasticity, p.FrictionWeight, p.ElasticityWeight) end)
PH.run()
