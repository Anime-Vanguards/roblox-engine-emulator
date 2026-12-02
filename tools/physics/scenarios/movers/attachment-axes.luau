-- physics: frames=45 context=server tags=movers,linear-velocity,attachments studio-version=0.747
local oldGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local fixed = PH.part({ Anchored = true, CanCollide = false, Position = Vector3.new(0, 40, 0) }, group)
local second = Instance.new("Attachment", fixed)
second.CFrame = CFrame.Angles(0, math.pi / 2, 0)
for i, relative in { Enum.ActuatorRelativeTo.World, Enum.ActuatorRelativeTo.Attachment0, Enum.ActuatorRelativeTo.Attachment1 } do
	for j, mode in { Enum.VelocityConstraintMode.Line, Enum.VelocityConstraintMode.Plane } do
		local name = relative.Name .. mode.Name
		local p = PH.part({ Name = name, CanCollide = false, Position = Vector3.new(5 * i, 50, 5 * j) }, group)
		p:SetNetworkOwner(nil)
		local first = Instance.new("Attachment", p)
		first.CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.pi / 2)
		local drive = Instance.new("LinearVelocity")
		drive.Attachment0, drive.Attachment1 = first, second
		drive.VelocityConstraintMode, drive.RelativeTo, drive.ForceLimitsEnabled = mode, relative, false
		drive.LineDirection, drive.LineVelocity = Vector3.zAxis, 3
		drive.PrimaryTangentAxis, drive.SecondaryTangentAxis = Vector3.zAxis, Vector3.xAxis
		drive.PlaneVelocity = Vector2.new(3, 2)
		drive.Parent = p
		PH.trace(p, name)
		PH.at(21, function()
			first.CFrame = CFrame.new(1, 0, 0)
		end)
	end
end
PH.at(21, function()
	second.CFrame = CFrame.identity
end)
PH.run()
group:Destroy()
workspace.Gravity = oldGravity
