-- physics: frames=36 context=server tags=movers,align-orientation,look-at studio-version=0.747
-- Record the goal a look-at drive uses across CFrame, Mode, AlignType and parent writes.
local savedGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local origin = Vector3.new(0, 128, 0)
local target = origin + Vector3.new(3, 2, 1)
local second = origin + Vector3.new(-2, 1, 4)
local turn = CFrame.Angles(math.rad(30), 0, math.rad(20))
local look = Enum.AlignType.PrimaryAxisLookAt
local one = Enum.OrientationAlignmentMode.OneAttachment

local function arm(label, writes)
	local part = PH.part({
		Name = label, Position = origin, Size = 2*Vector3.one, CanCollide = false, CanTouch = false,
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
	}, group)
	part:SetNetworkOwner(nil)
	local attach = Instance.new("Attachment", part)
	local drive = Instance.new("AlignOrientation")
	drive.Attachment0 = attach
	drive.Responsiveness = 10
	for _, action in writes do
		if action == "mode" then drive.Mode = one
		elseif action == "frame" then drive.CFrame = turn
		elseif action == "look" then drive.LookAtPosition = target
		elseif action == "type" then drive.AlignType = look
		elseif action == "parent" then drive.Parent = part
		end
	end
	local function reads(stage)
		PH.note(label .. "." .. stage .. ".look", drive.LookAtPosition)
		PH.note(label .. "." .. stage .. ".frame", drive.CFrame.Position)
	end
	reads("initial")
	PH.trace(part, label)
	PH.at(15, function()
		drive.CFrame = CFrame.new(second) * turn
		reads("frameWrite")
	end)
	PH.at(25, function()
		drive.LookAtPosition = target
		reads("lookWrite")
	end)
end

arm("frameThenLook", { "mode", "frame", "look", "type", "parent" })
arm("lookThenFrame", { "mode", "look", "frame", "type", "parent" })
arm("modeFirst", { "mode", "look", "type", "parent" })
arm("modeLast", { "look", "mode", "type", "parent" })
arm("typeAfterParent", { "mode", "frame", "look", "parent", "type" })
arm("lookAfterParent", { "mode", "frame", "parent", "type", "look" })

local function twoEnds(label, offset, reaction)
	local parts = {}
	for side, position in { origin + offset, target + offset } do
		local part = PH.part({
			Name = label .. side, Position = position, Size = 2*Vector3.one, CanCollide = false, CanTouch = false,
			CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
		}, group)
		part:SetNetworkOwner(nil)
		parts[side] = part
		PH.trace(part, part.Name)
	end
	local c = Instance.new("AlignOrientation")
	c.Mode, c.AlignType = Enum.OrientationAlignmentMode.TwoAttachment, look
	c.Attachment0 = Instance.new("Attachment", parts[1])
	c.Attachment1 = Instance.new("Attachment", parts[2])
	c.Responsiveness, c.ReactionTorqueEnabled, c.Parent = 10, reaction, parts[1]
	PH.at(15, function() c.Attachment1.Position = Vector3.yAxis end)
end
twoEnds("oneWay", Vector3.new(12, 0, 0), false)
twoEnds("react", Vector3.new(24, 0, 0), true)

PH.run()
group:Destroy()
workspace.Gravity = savedGravity
