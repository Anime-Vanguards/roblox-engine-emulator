-- physics: frames=140 context=client tags=alignment,release,clearance,contact studio-version=0.747
-- A local placement preview turns one bar to fit a slot. The turned bar reaches the tray while a broadside bar rests across a matching opening.

local V = Vector3.new
local function part(name, size, x, y, anchored)
	return PH.part({ Name = name, Size = size, Position = V(x, y, 0), Anchored = anchored })
end

local function fixture(label, x, yaw)
	local left = part(label .. "Left", V(3.6, 1, 10), x - 3, 1.5, true)
	part(label .. "Right", V(3.6, 1, 10), x + 3, 1.5, true)
	local tray = part(label .. "Tray", V(10, 0.6, 10), x, -2.3, true)
	local bar = part(label, V(5.8, 0.8, 1), x, 7, false)
	local attachment = Instance.new("Attachment", bar)

	local hold = Instance.new("AlignPosition")
	hold.Mode = Enum.PositionAlignmentMode.OneAttachment
	hold.Attachment0 = attachment
	hold.Position = bar.Position
	hold.MaxForce = 100000
	hold.Responsiveness = 35
	hold.Parent = bar

	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = attachment
	turn.CFrame = CFrame.Angles(0, yaw, 0)
	turn.MaxTorque = 100000
	turn.Responsiveness = 35
	turn.Parent = bar

	local result = { bar = bar, tray = false, edge = false, alignment = 0 }
	PH.watch(tray.Touched, label .. "-tray", function(other)
		if other == bar then result.tray = true end
		return other.Name
	end)
	PH.watch(left.Touched, label .. "-edge", function(other)
		if other == bar then result.edge = true end
		return other.Name
	end)
	PH.trace(bar, label)
	PH.at(60, function()
		result.alignment = math.abs(bar.CFrame.RightVector:Dot(Vector3.zAxis))
		turn:Destroy()
		hold:Destroy()
	end)
	return result
end

local broadside = fixture("Broadside", -7, 0)
local turned = fixture("Turned", 7, math.pi / 2)
PH.at(140, function()
	PH.note("turned-through", if turned.tray and turned.bar.Position.Y < 0 then 1 else 0)
	local onEdges = broadside.edge and not broadside.tray and broadside.bar.Position.Y > 2
	PH.note("broadside-held", if onEdges then 1 else 0)
	PH.note("turn-alignment", turned.alignment)
end)
PH.run(140)
