-- physics: frames=32 context=server tags=movers,align-position
-- Resolve the velocity used by AlignPosition after a goal edit, activation or a velocity write.
local savedGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local x = Vector3.xAxis

local function cube(label, height)
	local p = PH.part({
		Name = label, Position = Vector3.new(0, height, 0), Size = Vector3.one,
		CanCollide = false, CanTouch = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
	}, group)
	p:SetNetworkOwner(nil)
	PH.trace(p, label)
	return p
end

cube("clock", 180).AssemblyLinearVelocity = 12*x
for i, operation in { "edit", "enable", "write" } do
	for j, speed in { -3, 0, 3 } do
		local p = cube(operation .. tostring(speed), 100 + 10*i + 2*j)
		local goal = p.Position + 5*x
		local drive = Instance.new("AlignPosition")
		drive.Mode = Enum.PositionAlignmentMode.OneAttachment
		drive.Responsiveness, drive.MaxVelocity, drive.MaxForce = 7, 100, 1e6
		drive.ApplyAtCenterOfMass = true
		drive.Position = if operation == "edit" then p.Position else goal
		drive.Enabled = operation ~= "enable"
		drive.Attachment0 = Instance.new("Attachment", p)
		drive.Parent = p
		PH.at(12, function()
			p.AssemblyLinearVelocity = speed*x
			if operation == "edit" then drive.Position = goal
			elseif operation == "enable" then drive.Enabled = true end
		end)
	end
end
PH.run()
group:Destroy()
workspace.Gravity = savedGravity
