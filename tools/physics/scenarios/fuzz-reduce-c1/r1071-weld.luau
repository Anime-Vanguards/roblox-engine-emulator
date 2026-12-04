-- physics: frames=6 context=server tags=fuzz,reduction,weldconstraint,assembly-pose
-- Reduction of fuzz seed 1071: a 1x0.2x0.2 cylinder at (0,0.5,0) rotated (0,90,-15) welded to a rotated unit cylinder ballast at (2,1,0), falling from rest under gravity 96; compares the body's pose at PH0 after the weld joins the assembly.
workspace.Gravity = 96
local body = PH.part({ Name = "body", Shape = Enum.PartType.Cylinder, CanCollide = false })
body.Size = Vector3.new(1, 0.2, 0.2)
body.CFrame = CFrame.new(0, 0.5, 0) * CFrame.Angles(0, math.rad(90), math.rad(-15))
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local ballast = PH.part({ Name = "ballast", Shape = Enum.PartType.Cylinder, CanCollide = false })
ballast.Size = Vector3.new(1, 1, 1)
ballast.CFrame = CFrame.new(2, 1, 0) * CFrame.Angles(math.rad(30), math.rad(-45), math.rad(90))
ballast:SetNetworkOwner(nil)
local c = Instance.new("WeldConstraint")
c.Part0, c.Part1 = body, ballast
c.Parent = body
PH.run()
