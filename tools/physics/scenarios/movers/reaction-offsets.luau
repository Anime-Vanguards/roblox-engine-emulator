-- physics: frames=24 context=server tags=movers,align-position,line-force,reaction studio-version=0.747
-- Measure how offset attachments rotate both ends of a reacting alignment or line force.
local oldGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local y = Vector3.yAxis

local function endpoint(name, position)
	local part = PH.part({
		Name = name, Position = position, Size = 2*Vector3.one, CanCollide = false, CanTouch = false,
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
	}, group)
	part:SetNetworkOwner(nil)
	local attach = Instance.new("Attachment", part)
	attach.Position = y
	PH.trace(part, name)
	return part, attach
end

local function arm(label, height, class, center, reaction)
	local part, first = endpoint(label .. ".driven", Vector3.new(0, height, 0))
	local _, second = endpoint(label .. ".reference", Vector3.new(4, height, 0))
	local drive = Instance.new(class)
	drive.Attachment0, drive.Attachment1 = first, second
	if class == "AlignPosition" then
		drive.Mode = Enum.PositionAlignmentMode.TwoAttachment
		drive.MaxForce, drive.MaxVelocity, drive.Responsiveness = 16, 100, 10
	else
		drive.Magnitude = 16
	end
	drive.ApplyAtCenterOfMass, drive.ReactionForceEnabled = center, reaction
	drive.Parent = part
	PH.at(13, function() second.Position = -y end)
end

arm("position.center", 100, "AlignPosition", true, true)
arm("position.point",  106, "AlignPosition", false, true)
arm("position.oneWay", 112, "AlignPosition", true, false)
arm("line.center",     118, "LineForce", true, true)
arm("line.point",      124, "LineForce", false, true)
arm("line.oneWay",     130, "LineForce", true, false)

PH.run()
group:Destroy()
workspace.Gravity = oldGravity
