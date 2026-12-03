-- physics: frames=12 context=server tags=property,recovery,degenerate
-- Read an invalid CFrame on an unparented part and restore finite state before admitting the body to Workspace.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = Instance.new("Part")
body.Name = "Recovered"
body.Size = Vector3.one * 2
body.CanCollide = false
body.CFrame = CFrame.new(0, 25, 0)

local accepted = pcall(function()
	body.CFrame = CFrame.new(math.huge, 25, 0)
end)
local value = body.CFrame.Position.X
PH.note("write-accepted", accepted)
PH.note("readback-class", if value ~= value then "nan" elseif math.abs(value) == math.huge then "infinite" else "finite")

body.CFrame = CFrame.new(0, 25, 0)
body.Parent = workspace

PH.trace(body)

PH.run()
