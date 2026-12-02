-- physics: frames=144 context=server tags=torsion,spring,stop,perf studio-version=0.747
-- A freely rotating paddle returns to its reference orientation and rebounds at its angular stop.
workspace.Gravity = 0
local origin = CFrame.new(0, 40, 0)
local reference = PH.part({ Name = "Support", Anchored = true, CFrame = origin, CanCollide = false })
local paddle = PH.part({ Name = "Paddle", Size = Vector3.new(0.5, 1, 4), CFrame = origin * CFrame.Angles(math.rad(24), 0, 0), CanCollide = false })
paddle:SetNetworkOwner(nil)
local spring = Instance.new("TorsionSpringConstraint")
spring.Attachment0 = Instance.new("Attachment", reference)
spring.Attachment1 = Instance.new("Attachment", paddle)
spring.Stiffness, spring.Damping, spring.MaxTorque = 24, 2, 60
spring.LimitsEnabled, spring.MaxAngle, spring.Restitution = true, 30, 0.5
spring.Parent = reference
PH.trace(paddle, "paddle")
PH.at(49, function() paddle.AssemblyAngularVelocity = Vector3.xAxis * 6 end)
PH.at(96, function() PH.note("angle", spring.CurrentAngle) end)
PH.run()
