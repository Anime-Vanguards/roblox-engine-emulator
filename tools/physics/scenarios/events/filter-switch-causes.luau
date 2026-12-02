-- physics: frames=44 context=server tags=filters,touch,constraint studio-version=0.747
-- The local constraint and group registry change on separate frames. Each listener records only its partner.
game:GetService("Players").CharacterAutoLoads = false
workspace.Gravity = 0
local service = game:GetService("PhysicsService")
local group, later = "TouchSwitchGroup", "TouchSwitchLater"
for _, name in { group, later } do
	service:RegisterCollisionGroup(name)
	service:CollisionGroupSetCollidable(name, "Default", false)
end

local function lane(index, name, kind, clock, travel, watch)
	local rect = kind == "welded"
	local origin = CFrame.new(0, 100, index * 24)
	local fixed = PH.part({ Name = name .. "Wall", Size = if rect then Vector3.new(2.4, 0.6, 0.6) else Vector3.new(2, 8, 8),
		CFrame = origin, Anchored = true })
	local pose = if rect then origin * CFrame.new(0.15, 0.38, 0) * CFrame.Angles(0, 0, 0.12)
		else origin * CFrame.new(if travel then -3.75 else -1.5, 0, 0)
	local body = PH.part({ Name = name .. "Body", Size = if rect then fixed.Size else Vector3.one * 2, CFrame = pose,
		Shape = if rect then Enum.PartType.Block else Enum.PartType.Ball })
	if rect then
		for _, carrier in { fixed, body } do
			local marker = PH.part({ Name = name .. "Marker", Size = Vector3.one * 0.2,
				CFrame = carrier.CFrame * CFrame.new(0, 2, 0), Massless = true, CanCollide = false, CanTouch = false })
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1, weld.Parent = carrier, marker, carrier
		end
		body.RootPriority = 127
		PH.at(clock - 12, function() body.AssemblyAngularVelocity = Vector3.zAxis * -1 end)
	end
	body:SetNetworkOwner(nil)
	if kind == "group" then
		body.CollisionGroup = group
	else
		local c = Instance.new("NoCollisionConstraint")
		c.Part0, c.Part1, c.Parent = fixed, body, fixed
		if kind ~= "unchanged" then PH.at(clock, function() c.Enabled = false end) end
	end
	if travel then PH.at(clock - 9, function() body.AssemblyLinearVelocity = Vector3.xAxis * 30 end) end
	PH.trace(body, name)
	local function listen(part, other, side)
		for _, event in { "Touched", "TouchEnded" } do
			PH.watch(part[event], name .. "-" .. side .. "-" .. event, function(hit) return hit == other end)
		end
	end
	if watch ~= "body" then listen(fixed, body, "wall") end
	if watch ~= "wall" then listen(body, fixed, "body") end
	for _, ph in { clock - 1, clock, clock + 1, clock + 3 } do
		PH.at(ph, function()
			PH.note(name .. "-query", string.format("%s %s", tostring(table.find(fixed:GetTouchingParts(), body) ~= nil),
				tostring(table.find(body:GetTouchingParts(), fixed) ~= nil)))
		end)
	end
end

lane(1, "LocalFlight", "part", 11, true, "both")
lane(2, "LocalWall", "part", 11, true, "wall")
lane(3, "LocalBody", "part", 11, true, "body")
lane(4, "LocalStill", "part", 11, false, "both")
lane(5, "GroupFlight", "group", 21, true, "both")
lane(6, "GroupStill", "group", 21, false, "both")
lane(7, "Welded", "welded", 24, false, "both")
lane(8, "TogetherFlight", "part", 31, true, "both")
lane(9, "TogetherStill", "part", 31, false, "both")
lane(10, "Unchanged", "unchanged", 31, false, "both")
for index, kind in { "HingeConstraint", "BallSocketConstraint", "UniversalConstraint", "NoCollisionConstraint" } do
	local pos = Vector3.new(0, 100, -24 * index)
	local a = PH.part({ Anchored = true, Position = pos })
	local b = PH.part({ Position = pos + Vector3.xAxis * 6, RootPriority = 127 })
	local marker = PH.part({ Position = pos + Vector3.xAxis * 12 })
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1, weld.Parent = b, marker, b
	b:SetNetworkOwner(nil)
	local function endpoint(part)
		local attachment = Instance.new("Attachment", part)
		attachment.WorldCFrame = CFrame.new(pos)
		return attachment
	end
	local u, v, w = endpoint(a), endpoint(b), endpoint(marker)
	local c = Instance.new(kind)
	if kind == "NoCollisionConstraint" then c.Part0, c.Part1 = a, b else c.Attachment0, c.Attachment1 = u, v end
	c.Parent = a
	local function query(stage)
		PH.note(kind .. "-" .. stage, string.format("%s %s %s %s", tostring(a:CanCollideWith(b)), tostring(b:CanCollideWith(a)),
			tostring(a:CanCollideWith(marker)), tostring(marker:CanCollideWith(a))))
	end
	PH.at(4, function() query("direct") end)
	PH.at(14, function() c.Enabled = false; query("disabled") end)
	PH.at(15, function()
		if kind == "NoCollisionConstraint" then c.Part1 = marker else c.Attachment1 = w end
		c.Enabled = true
		query("retargeted")
	end)
end
PH.at(21, function() service:CollisionGroupSetCollidable(group, "Default", true) end)
PH.at(31, function() service:CollisionGroupSetCollidable(later, "Default", true) end)
PH.run(44)
service:UnregisterCollisionGroup(group)
service:UnregisterCollisionGroup(later)
