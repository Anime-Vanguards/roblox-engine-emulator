-- physics: frames=30 context=client tags=fuzz,reduction,angularvelocity
-- Reduction of fuzz seed 1037: an upright CanCollide-false Ice 1.5x5x5 block in zero gravity, an AngularVelocity (World, 0,0,24, MaxTorque 4) on an attachment at its centre, spinning at 0.5 rad/s about Z from the start.
workspace.Gravity = 0
local body = PH.part({ Name = "body", CanCollide = false, Material = Enum.Material.Ice })
body.Size = Vector3.new(1.5, 5, 5)
body.CFrame = CFrame.new(0, 20, 0)
PH.trace(body, "body")
local c = Instance.new("AngularVelocity")
c.Attachment0 = Instance.new("Attachment", body)
c.RelativeTo = Enum.ActuatorRelativeTo.World
c.AngularVelocity = Vector3.new(0, 0, 24)
c.MaxTorque = 4
c.Parent = body
body.AssemblyAngularVelocity = Vector3.new(0, 0, 0.5)
PH.run()
