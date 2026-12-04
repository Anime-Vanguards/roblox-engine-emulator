-- physics: frames=42 context=server tags=fuzz,reduction,rocketpropulsion
-- Reduction of fuzz seed 1046: an upright 2x2x2 block in zero gravity fires a RocketPropulsion (MaxThrust 16, MaxSpeed 12, ThrustP 1, ThrustD 0, MaxTorque 0) at an anchored target 4 studs along X and 1 up.
workspace.Gravity = 0
local body = PH.part({ Name = "body", CanCollide = false })
body.Size = Vector3.new(2, 2, 2)
body.CFrame = CFrame.new(0, 12, 0)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot", Anchored = true, CanCollide = false })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(4, 13, 0)
local c = Instance.new("RocketPropulsion")
c.Target = pivot
c.MaxThrust, c.MaxSpeed, c.TargetRadius, c.CartoonFactor = 16, 12, 0.25, 0.7
c.MaxTorque, c.ThrustP, c.ThrustD = Vector3.new(0, 0, 0), 1, 0
c.Parent = body
c:Fire()
PH.run()
