-- physics: frames=65 context=server tags=gravity,free-flight,parenting,velocity studio-version=0.747
-- Write linear and angular velocity before parenting and trace the first simulated step.
game:GetService("Players").CharacterAutoLoads = false

local body = Instance.new("Part")
body.Name = "Body"
body.CanCollide = false
body.Size = Vector3.new(2, 4, 3)
body.Position = Vector3.new(0, 80, 0)

body.AssemblyLinearVelocity = Vector3.new(13, 23, -4)
body.AssemblyAngularVelocity = Vector3.new(2, -3, 6)
body.Parent = workspace

PH.trace(body)

PH.run(65)
