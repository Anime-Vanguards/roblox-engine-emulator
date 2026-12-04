-- physics: frames=18 context=server tags=fuzz,reduction,spin,angularvelocity
-- The lone r1199 rod (2x200x2 TrussPart, gravity 24, velocity (4, 0.5, -2), spin (0.5, 0.5, -2)) with an AngularVelocity of MaxTorque 0 attached, so Studio's solver trace has an island to log; it should move exactly like r1199-rod.
workspace.Gravity = 24
local body = PH.part({ Name = "body", ClassName = "TrussPart", Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(1, 1.2, 0.8, 100, 0) })
body.Size = Vector3.new(2, 200, 2)
body.CFrame = CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(-15), math.rad(30), math.rad(-45))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local row = Instance.new("AngularVelocity")
row.Attachment0 = Instance.new("Attachment", body)
row.AngularVelocity = Vector3.zero
row.MaxTorque = 0
row.Parent = body
body.AssemblyLinearVelocity = Vector3.new(4, 0.5, -2)
body.AssemblyAngularVelocity = Vector3.new(0.5, 0.5, -2)
PH.run()
